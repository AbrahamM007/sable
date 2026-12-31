import Foundation

struct OllamaToolCall: Codable, Sendable {
    struct FunctionCall: Codable, Sendable {
        let name: String
        let arguments: [String: JSONValue]
    }
    let function: FunctionCall
}

enum JSONValue: Codable, Hashable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let o = try? c.decode([String: JSONValue].self) { self = .object(o) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else { self = .null }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .number(let n): try c.encode(n)
        case .bool(let b):   try c.encode(b)
        case .object(let o): try c.encode(o)
        case .array(let a):  try c.encode(a)
        case .null:          try c.encodeNil()
        }
    }

    var stringValue: String {
        switch self {
        case .string(let s): return s
        case .number(let n): return n.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(n)) : String(n)
        case .bool(let b):   return b ? "true" : "false"
        case .null:          return ""
        default:
            if let data = try? JSONEncoder().encode(self), let s = String(data: data, encoding: .utf8) {
                return s
            }
            return ""
        }
    }
}

struct OllamaStreamChunk: Sendable {
    var deltaContent: String = ""
    var deltaThinking: String = ""
    var toolCalls: [OllamaToolCall] = []
    var done: Bool = false
    var evalCount: Int = 0
    var evalDurationNs: Int64 = 0
}

struct OllamaAgentResponse: Sendable {
    var content: String
    var thinking: String
    var toolCalls: [OllamaToolCall]
}

actor OllamaClient {
    static let shared = OllamaClient()

    private var baseURL = URL(string: "http://127.0.0.1:11434")!
    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 600
        cfg.timeoutIntervalForResource = 3600
        self.session = URLSession(configuration: cfg)
    }

    private func candidateBaseURLs() -> [URL] {
        var urls: [URL] = []
        if let envHost = ProcessInfo.processInfo.environment["OLLAMA_HOST"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envHost.isEmpty {
            var normalized = envHost
            if !normalized.hasPrefix("http://") && !normalized.hasPrefix("https://") {
                normalized = "http://\(normalized)"
            }
            normalized = normalized.replacingOccurrences(of: "0.0.0.0", with: "127.0.0.1")
            if let u = URL(string: normalized) { urls.append(u) }
        }
        urls.append(baseURL)
        for fallback in ["http://127.0.0.1:11434", "http://localhost:11434"] {
            if let u = URL(string: fallback), !urls.contains(u) {
                urls.append(u)
            }
        }
        return urls
    }

    nonisolated static func locateOllamaAppPath() -> String? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let appPaths = [
            "/Applications/Ollama.app",
            "\(home)/Applications/Ollama.app"
        ]
        return appPaths.first { fm.fileExists(atPath: $0) }
    }

    nonisolated static func locateOllamaBinary() -> String? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let candidates = [
            "/Applications/Ollama.app/Contents/Resources/ollama",
            "\(home)/Applications/Ollama.app/Contents/Resources/ollama",
            "/opt/homebrew/bin/ollama",
            "/usr/local/bin/ollama",
            "\(home)/.local/bin/ollama"
        ]
        return candidates.first { fm.isExecutableFile(atPath: $0) }
    }

    nonisolated static func isInstalledLocally() -> Bool {
        locateOllamaAppPath() != nil || locateOllamaBinary() != nil
    }

    func isHealthy() async -> Bool {
        for candidate in candidateBaseURLs() {
            var req = URLRequest(url: candidate.appendingPathComponent("api/tags"))
            req.timeoutInterval = 2.0
            do {
                let (_, resp) = try await session.data(for: req)
                if (resp as? HTTPURLResponse)?.statusCode == 200 {
                    baseURL = candidate
                    return true
                }
            } catch {
                continue
            }
        }
        return false
    }

    func ensureDaemonRunning() async -> Bool {
        if await isHealthy() { return true }

        // 1. Prefer launching official Ollama.app in the background if installed
        if let appPath = Self.locateOllamaAppPath() {
            let openProc = Process()
            openProc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            openProc.arguments = ["-ga", appPath]
            openProc.standardOutput = Pipe()
            openProc.standardError = Pipe()
            try? openProc.run()
            for _ in 0..<25 {
                try? await Task.sleep(for: .milliseconds(400))
                if await isHealthy() { return true }
            }
        }

        // 2. Fallback: start `ollama serve` directly from CLI binary
        if let bin = Self.locateOllamaBinary() {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: bin)
            proc.arguments = ["serve"]
            var env = ProcessInfo.processInfo.environment
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            env["HOME"] = home
            env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:\(home)/.local/bin:/usr/bin:/bin"
            proc.environment = env
            proc.standardOutput = Pipe()
            proc.standardError = Pipe()
            try? proc.run()
            for _ in 0..<30 {
                try? await Task.sleep(for: .milliseconds(400))
                if await isHealthy() { return true }
            }
        }
        return false
    }

    /// One-click in-app Ollama installer for fresh Macs (downloads official Ollama.app directly, zero Homebrew needed).
    func installOllamaDirectly(onStatus: @escaping @Sendable (String) async -> Void) async -> Bool {
        if await ensureDaemonRunning() { return true }

        let fm = FileManager.default
        let tmpZip = fm.temporaryDirectory.appendingPathComponent("Ollama-darwin-\(UUID().uuidString.prefix(6)).zip")
        defer { try? fm.removeItem(at: tmpZip) }

        await onStatus("Downloading local AI runtime (Ollama)…")
        let dl = Process()
        dl.executableURL = URL(fileURLWithPath: "/usr/bin/curl")
        dl.arguments = ["-fsSL", "https://ollama.com/download/Ollama-darwin.zip", "-o", tmpZip.path]
        dl.standardOutput = Pipe()
        dl.standardError = Pipe()
        do {
            try dl.run()
            dl.waitUntilExit()
        } catch {
            return false
        }
        guard dl.terminationStatus == 0, fm.fileExists(atPath: tmpZip.path) else {
            return false
        }

        await onStatus("Installing Ollama into Applications…")
        let destRoot = fm.isWritableFile(atPath: "/Applications")
            ? "/Applications"
            : fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true).path
        try? fm.createDirectory(atPath: destRoot, withIntermediateDirectories: true)

        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unzip.arguments = ["-xk", tmpZip.path, destRoot]
        unzip.standardOutput = Pipe()
        unzip.standardError = Pipe()
        do {
            try unzip.run()
            unzip.waitUntilExit()
        } catch {
            return false
        }
        guard unzip.terminationStatus == 0 else { return false }

        await onStatus("Starting local AI server…")
        return await ensureDaemonRunning()
    }

    func listModels() async throws -> [OllamaModelInfo] {
        let url = baseURL.appendingPathComponent("api/tags")
        let (data, _) = try await session.data(from: url)

        struct Resp: Decodable {
            struct M: Decodable {
                struct Details: Decodable {
                    let parameter_size: String?
                    let quantization_level: String?
                    let family: String?
                }
                let name: String
                let size: Int64?
                let details: Details?
            }
            let models: [M]?
        }

        let decoded = try JSONDecoder().decode(Resp.self, from: data)
        return (decoded.models ?? []).map { m in
            OllamaModelInfo(
                name: m.name,
                sizeBytes: m.size ?? 0,
                parameterSize: m.details?.parameter_size ?? "—",
                quantization: m.details?.quantization_level ?? "—",
                family: m.details?.family ?? "local"
            )
        }
    }

    func runningModels() async -> [String] {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/ps"))
        req.timeoutInterval = 2.5
        guard let (data, _) = try? await session.data(for: req) else { return [] }
        struct Resp: Decodable {
            struct M: Decodable { let name: String }
            let models: [M]?
        }
        return ((try? JSONDecoder().decode(Resp.self, from: data))?.models ?? []).map(\.name)
    }

    /// Smart Unified Memory Handoff: quickly release all loaded LLM weights from GPU/RAM (never hangs if Ollama is asleep)
    func unloadAllModels() async {
        let loaded = await runningModels()
        for model in loaded {
            var req = URLRequest(url: baseURL.appendingPathComponent("api/generate"))
            req.httpMethod = "POST"
            req.timeoutInterval = 3.0
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let body: [String: Any] = ["model": model, "keep_alive": 0]
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
            _ = try? await session.data(for: req)
        }
    }

    func streamChat(
        model: String,
        systemPrompt: String,
        messages: [ChatMessage],
        think: Bool? = nil,
        temperature: Double? = nil,
        numCtx: Int? = nil,
        onChunk: @escaping @Sendable (OllamaStreamChunk) async -> Void
    ) async throws {
        var apiMessages: [[String: Any]] = []
        if !systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            apiMessages.append(["role": "system", "content": systemPrompt])
        }
        for msg in messages {
            var fullText = msg.content
            let textAttachments = msg.attachments.filter { !$0.extractedText.isEmpty }
            if !textAttachments.isEmpty {
                let block = textAttachments.map { att in
                    "\n\n--- ATTACHED FILE: \(att.fileName) ---\n\(att.extractedText.prefix(14_000))\n--- END FILE ---"
                }.joined()
                fullText += block
            }

            var entry: [String: Any] = [
                "role": msg.role.rawValue,
                "content": fullText
            ]
            let allImages = msg.imagePaths + msg.attachments.filter { $0.kind == .image }.map(\.path)
            if !allImages.isEmpty {
                let uniqueImgs = Array(Set(allImages))
                let b64 = uniqueImgs.compactMap { path -> String? in
                    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
                    return data.base64EncodedString()
                }
                if !b64.isEmpty {
                    entry["images"] = b64
                }
            }
            apiMessages.append(entry)
        }

        var payload: [String: Any] = [
            "model": model,
            "messages": apiMessages,
            "stream": true
        ]
        if let think {
            payload["think"] = think
        }
        var options: [String: Any] = [:]
        if let temperature { options["temperature"] = temperature }
        if let numCtx { options["num_ctx"] = numCtx }
        if !options.isEmpty {
            payload["options"] = options
        }

        let payloadData = try JSONSerialization.data(withJSONObject: payload)
        do {
            try await streamRawChat(payloadData: payloadData, onChunk: onChunk)
        } catch {
            // Some non-thinking models return HTTP 400 when `think` is provided; retry cleanly without `think`
            if think != nil {
                payload.removeValue(forKey: "think")
                let fallbackData = try JSONSerialization.data(withJSONObject: payload)
                try await streamRawChat(payloadData: fallbackData, onChunk: onChunk)
            } else {
                throw error
            }
        }
    }

    /// Streams raw pre-serialized `/api/chat` JSON payload (supports `tools`, `think`, and multi-step execution)
    func streamRawChat(
        payloadData: Data,
        onChunk: @escaping @Sendable (OllamaStreamChunk) async -> Void
    ) async throws {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/chat"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = payloadData

        let (bytes, response) = try await session.bytes(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw NSError(domain: "Ollama", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Ollama returned HTTP \(http.statusCode)"])
        }

        struct RawLine: Decodable {
            struct Msg: Decodable {
                let content: String?
                let thinking: String?
                let tool_calls: [OllamaToolCall]?
            }
            let message: Msg?
            let done: Bool?
            let eval_count: Int?
            let eval_duration: Int64?
        }

        for try await line in bytes.lines {
            guard !line.isEmpty, let data = line.data(using: .utf8) else { continue }
            if let parsed = try? JSONDecoder().decode(RawLine.self, from: data) {
                let chunk = OllamaStreamChunk(
                    deltaContent: parsed.message?.content ?? "",
                    deltaThinking: parsed.message?.thinking ?? "",
                    toolCalls: parsed.message?.tool_calls ?? [],
                    done: parsed.done ?? false,
                    evalCount: parsed.eval_count ?? 0,
                    evalDurationNs: parsed.eval_duration ?? 0
                )
                await onChunk(chunk)
            }
        }
    }

    /// Non-streaming tool-enabled chat turn for the Autonomous Agent Runtime
    func agentTurn(payloadData: Data) async throws -> OllamaAgentResponse {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/chat"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = payloadData

        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            let errText = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw NSError(domain: "Ollama", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: errText])
        }

        struct Resp: Decodable {
            struct Msg: Decodable {
                let content: String?
                let thinking: String?
                let tool_calls: [OllamaToolCall]?
            }
            let message: Msg?
        }

        let decoded = try JSONDecoder().decode(Resp.self, from: data)
        var rawContent = decoded.message?.content ?? ""
        var thinking = decoded.message?.thinking ?? ""

        // Extract inline <think>...</think> if model embeds reasoning tags in content
        if let start = rawContent.range(of: "<think>"), let end = rawContent.range(of: "</think>") {
            let extracted = String(rawContent[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !extracted.isEmpty {
                thinking = thinking.isEmpty ? extracted : (thinking + "\n" + extracted)
            }
            rawContent.removeSubrange(start.lowerBound..<end.upperBound)
            rawContent = rawContent.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return OllamaAgentResponse(
            content: rawContent,
            thinking: thinking,
            toolCalls: decoded.message?.tool_calls ?? []
        )
    }

    func pullModel(
        name: String,
        onProgress: @escaping @Sendable (Double, String) async -> Void
    ) async throws {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/pull"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["name": name, "stream": true])

        let (bytes, _) = try await session.bytes(for: req)
        struct PullLine: Decodable {
            let status: String?
            let completed: Int64?
            let total: Int64?
        }

        for try await line in bytes.lines {
            guard !line.isEmpty, let data = line.data(using: .utf8),
                  let parsed = try? JSONDecoder().decode(PullLine.self, from: data) else { continue }
            let status = parsed.status ?? "Downloading…"
            let frac: Double
            if let c = parsed.completed, let t = parsed.total, t > 0 {
                frac = Double(c) / Double(t)
            } else if status == "success" {
                frac = 1.0
            } else {
                frac = 0.05
            }
            await onProgress(frac, status)
        }
    }
}

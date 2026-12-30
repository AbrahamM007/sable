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

    private let baseURL = URL(string: "http://127.0.0.1:11434")!
    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 600
        cfg.timeoutIntervalForResource = 3600
        self.session = URLSession(configuration: cfg)
    }

    func isHealthy() async -> Bool {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/tags"))
        req.timeoutInterval = 2.0
        do {
            let (_, resp) = try await session.data(for: req)
            return (resp as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }

    func ensureDaemonRunning() async -> Bool {
        if await isHealthy() { return true }
        // Attempt to start local ollama serve quietly
        let candidates = ["/opt/homebrew/bin/ollama", "/usr/local/bin/ollama"]
        if let bin = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: bin)
            proc.arguments = ["serve"]
            proc.standardOutput = Pipe()
            proc.standardError = Pipe()
            try? proc.run()
            for _ in 0..<12 {
                try? await Task.sleep(for: .milliseconds(300))
                if await isHealthy() { return true }
            }
        }
        return false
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
        let url = baseURL.appendingPathComponent("api/ps")
        guard let (data, _) = try? await session.data(from: url) else { return [] }
        struct Resp: Decodable {
            struct M: Decodable { let name: String }
            let models: [M]?
        }
        return ((try? JSONDecoder().decode(Resp.self, from: data))?.models ?? []).map(\.name)
    }

    /// Smart 24 GB Unified Memory Handoff: immediately release all loaded LLM weights from GPU/RAM
    func unloadAllModels() async {
        let loaded = await runningModels()
        for model in loaded {
            var req = URLRequest(url: baseURL.appendingPathComponent("api/generate"))
            req.httpMethod = "POST"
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

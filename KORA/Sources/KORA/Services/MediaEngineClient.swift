import Foundation

struct MediaProgressEvent: Sendable {
    var phase: String
    var progress: Double
    var step: Int?
    var totalSteps: Int?
    var message: String
    var imageResult: GeneratedImageResult?
    var videoResult: GeneratedVideoResult?
}

struct GeneratedImageResult: Codable, Sendable {
    let path: String
    let width: Int
    let height: Int
    let seed: Int
    let steps: Int
    let modelId: String
    let durationSec: Double

    enum CodingKeys: String, CodingKey {
        case path, width, height, seed, steps
        case modelId = "model_id"
        case durationSec = "duration_sec"
    }
}

struct GeneratedVideoResult: Codable, Sendable {
    let path: String
    let thumbnailPath: String
    let width: Int
    let height: Int
    let numFrames: Int
    let fps: Int
    let seed: Int
    let steps: Int
    let modelId: String
    let durationSec: Double

    enum CodingKeys: String, CodingKey {
        case path, width, height, fps, seed, steps
        case thumbnailPath = "thumbnail_path"
        case numFrames = "num_frames"
        case modelId = "model_id"
        case durationSec = "duration_sec"
    }
}

struct EngineHealthInfo: Codable, Sendable {
    let status: String
    let mlxAvailable: Bool
    let mpsAvailable: Bool
    let loadedImageModel: String?
    let loadedVideoModel: String?
    let busy: Bool?
    let busyTask: String?
    let memoryPercent: Double?

    enum CodingKeys: String, CodingKey {
        case status, busy
        case mlxAvailable = "mlx_available"
        case mpsAvailable = "mps_available"
        case loadedImageModel = "loaded_image_model"
        case loadedVideoModel = "loaded_video_model"
        case busyTask = "busy_task"
        case memoryPercent = "memory_percent"
    }
}

actor MediaEngineClient {
    static let shared = MediaEngineClient()

    private let baseURL = URL(string: "http://127.0.0.1:8742")!
    private let session: URLSession
    private let controlSession: URLSession
    private var serverProcess: Process?

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 7200
        cfg.timeoutIntervalForResource = 86400 * 7
        self.session = URLSession(configuration: cfg)

        let ctrlCfg = URLSessionConfiguration.ephemeral
        ctrlCfg.timeoutIntervalForRequest = 5
        ctrlCfg.timeoutIntervalForResource = 12
        self.controlSession = URLSession(configuration: ctrlCfg)
    }

    func locateEngineDirectory() -> URL? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let appSupportEngine = home.appendingPathComponent("Library/Application Support/Sable/engine", isDirectory: true)
        syncBundledEngineScripts(to: appSupportEngine)

        var candidates: [URL] = []

        // 1. Standard permanent Application Support engine (used by DMG & /Applications installs)
        candidates.append(appSupportEngine)
        // 2. Sibling next to Sable.app (dev workspace build)
        let appDir = Bundle.main.bundleURL.deletingLastPathComponent()
        candidates.append(appDir.appendingPathComponent("engine"))
        // 3. Inside bundle Info.plist custom path if configured and non-empty
        if let custom = Bundle.main.object(forInfoDictionaryKey: "KORAEngineDirectory") as? String,
           !custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            candidates.append(URL(fileURLWithPath: custom))
        }
        // 4. Inside Resources/engine
        if let res = Bundle.main.resourceURL {
            candidates.append(res.appendingPathComponent("engine"))
        }
        // 5. Current working directory / home repo installs
        let cwd = URL(fileURLWithPath: fm.currentDirectoryPath)
        candidates.append(cwd.appendingPathComponent("engine"))
        candidates.append(cwd.deletingLastPathComponent().appendingPathComponent("engine"))
        candidates.append(home.appendingPathComponent("Sable/engine"))
        candidates.append(home.appendingPathComponent("sable/engine"))

        for dir in candidates {
            let serverFile = dir.appendingPathComponent("server.py").path
            let venvPython = dir.appendingPathComponent(".venv/bin/python").path
            if fm.fileExists(atPath: serverFile) && fm.isExecutableFile(atPath: venvPython) {
                return dir
            }
        }
        return nil
    }

    /// Keep ~/Library/Application Support/Sable/engine synced with scripts bundled inside Sable.app (preserves .venv & models).
    private func syncBundledEngineScripts(to destDir: URL) {
        let fm = FileManager.default
        guard let bundledEngine = Bundle.main.resourceURL?.appendingPathComponent("engine", isDirectory: true),
              fm.fileExists(atPath: bundledEngine.appendingPathComponent("server.py").path) else {
            return
        }
        try? fm.createDirectory(at: destDir, withIntermediateDirectories: true)
        let filesToSync = ["server.py", "image_engine.py", "video_engine.py", "browser_engine.py", "pyproject.toml", "uv.lock"]
        for name in filesToSync {
            let src = bundledEngine.appendingPathComponent(name)
            let dst = destDir.appendingPathComponent(name)
            guard fm.fileExists(atPath: src.path) else { continue }
            if let data = try? Data(contentsOf: src) {
                try? data.write(to: dst, options: .atomic)
            }
        }
    }

    private func locateUvBinary() -> String? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let uvCandidates = [
            "\(home)/.local/bin/uv",
            "\(home)/.cargo/bin/uv",
            "/opt/homebrew/bin/uv",
            "/usr/local/bin/uv"
        ]
        return uvCandidates.first { fm.isExecutableFile(atPath: $0) }
    }

    /// First-time DMG auto-bootstrap if a brand-new Mac has `uv` installed and no engine `.venv` yet.
    private func bootstrapBundledEngineIfPossible() -> URL? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let destDir = home.appendingPathComponent("Library/Application Support/Sable/engine", isDirectory: true)
        syncBundledEngineScripts(to: destDir)
        guard fm.fileExists(atPath: destDir.appendingPathComponent("pyproject.toml").path),
              let uvBin = locateUvBinary() else { return nil }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: uvBin)
        proc.arguments = ["sync"]
        proc.currentDirectoryURL = destDir
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return nil
        }

        let venvPython = destDir.appendingPathComponent(".venv/bin/python").path
        return fm.isExecutableFile(atPath: venvPython) ? destDir : nil
    }

    /// Full one-click in-app engine setup (installs uv if missing, provisions MLX/MPS Python environment + Chromium, boots server).
    func setupEngineAutomatically(onStatus: @escaping @Sendable (String) async -> Void) async -> Bool {
        if await ensureRunning() { return true }

        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let destDir = home.appendingPathComponent("Library/Application Support/Sable/engine", isDirectory: true)
        syncBundledEngineScripts(to: destDir)
        guard fm.fileExists(atPath: destDir.appendingPathComponent("pyproject.toml").path) else {
            return false
        }

        var uvBin = locateUvBinary()
        if uvBin == nil {
            await onStatus("Installing fast Python engine manager (uv)…")
            let installUv = Process()
            installUv.executableURL = URL(fileURLWithPath: "/bin/zsh")
            installUv.arguments = ["-lc", "curl -LsSf https://astral.sh/uv/install.sh | sh"]
            var env = ProcessInfo.processInfo.environment
            env["HOME"] = home.path
            installUv.environment = env
            installUv.standardOutput = Pipe()
            installUv.standardError = Pipe()
            try? installUv.run()
            installUv.waitUntilExit()
            uvBin = locateUvBinary()
        }

        guard let uv = uvBin else { return false }

        await onStatus("Provisioning Apple Silicon image, video & browser engine…")
        let syncProc = Process()
        syncProc.executableURL = URL(fileURLWithPath: uv)
        syncProc.arguments = ["sync"]
        syncProc.currentDirectoryURL = destDir
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = home.path
        env["PATH"] = "\(home.path)/.local/bin:\(home.path)/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        syncProc.environment = env
        syncProc.standardOutput = Pipe()
        syncProc.standardError = Pipe()
        do {
            try syncProc.run()
            syncProc.waitUntilExit()
        } catch {
            return false
        }
        guard syncProc.terminationStatus == 0 else { return false }

        await onStatus("Installing local Chromium browser for Studio…")
        let pwProc = Process()
        pwProc.executableURL = URL(fileURLWithPath: uv)
        pwProc.arguments = ["run", "playwright", "install", "chromium"]
        pwProc.currentDirectoryURL = destDir
        pwProc.environment = env
        pwProc.standardOutput = Pipe()
        pwProc.standardError = Pipe()
        try? pwProc.run()
        pwProc.waitUntilExit()

        await onStatus("Starting local Apple Silicon media engine…")
        return await ensureRunning()
    }

    func health() async -> EngineHealthInfo? {
        var req = URLRequest(url: baseURL.appendingPathComponent("health"))
        req.timeoutInterval = 2.0
        guard let (data, resp) = try? await controlSession.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200 else {
            return nil
        }
        return try? JSONDecoder().decode(EngineHealthInfo.self, from: data)
    }

    func ensureRunning() async -> Bool {
        if await health() != nil { return true }
        guard let engineDir = locateEngineDirectory() ?? bootstrapBundledEngineIfPossible() else { return false }

        let pythonBin = engineDir.appendingPathComponent(".venv/bin/python")
        let serverPy = engineDir.appendingPathComponent("server.py")

        let proc = Process()
        proc.executableURL = pythonBin
        proc.arguments = [serverPy.path]
        proc.currentDirectoryURL = engineDir
        var env = ProcessInfo.processInfo.environment
        env["PYTHONUNBUFFERED"] = "1"
        env["PYTORCH_ENABLE_MPS_FALLBACK"] = "1"
        env["KORA_ENGINE_PORT"] = "8742"
        proc.environment = env

        let logURL = KORAVault.shared.rootURL.appendingPathComponent("media_engine.log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        if let fh = try? FileHandle(forWritingTo: logURL) {
            proc.standardOutput = fh
            proc.standardError = fh
        }

        do {
            try proc.run()
            self.serverProcess = proc
        } catch {
            return false
        }

        for _ in 0..<30 {
            try? await Task.sleep(for: .milliseconds(300))
            if await health() != nil { return true }
        }
        return false
    }

    func shutdown() {
        if let proc = serverProcess, proc.isRunning {
            proc.terminate()
        }
        serverProcess = nil
    }

    func listModels() async -> (images: [MediaModelInfo], videos: [MediaModelInfo]) {
        var req = URLRequest(url: baseURL.appendingPathComponent("models"))
        req.timeoutInterval = 8.0
        guard let (data, _) = try? await controlSession.data(for: req) else {
            return ([], [])
        }
        struct Resp: Decodable {
            let images: [MediaModelInfo]
            let videos: [MediaModelInfo]
        }
        guard let decoded = try? JSONDecoder().decode(Resp.self, from: data) else {
            return ([], [])
        }
        return (decoded.images, decoded.videos)
    }

    func unloadAll() async {
        var req = URLRequest(url: baseURL.appendingPathComponent("unload"))
        req.httpMethod = "POST"
        req.timeoutInterval = 8.0
        _ = try? await controlSession.data(for: req)
    }

    func cancelImage() async {
        var req = URLRequest(url: baseURL.appendingPathComponent("image/cancel"))
        req.httpMethod = "POST"
        req.timeoutInterval = 3.0
        _ = try? await controlSession.data(for: req)
    }

    func generateImage(
        modelId: String,
        prompt: String,
        width: Int,
        height: Int,
        steps: Int,
        guidance: Double,
        seed: Int?,
        imagePath: String? = nil,
        imagePaths: [String] = [],
        imageStrength: Double = 0.55,
        referenceMode: String = "inspo",
        onEvent: @escaping @Sendable (MediaProgressEvent) async -> Void
    ) async throws -> GeneratedImageResult {
        var payload: [String: Any] = [
            "model_id": modelId,
            "prompt": prompt,
            "width": width,
            "height": height,
            "steps": steps,
            "guidance": guidance,
            "image_strength": imageStrength,
            "reference_mode": referenceMode
        ]
        if let seed { payload["seed"] = seed }
        if !imagePaths.isEmpty {
            payload["image_paths"] = imagePaths
            payload["image_path"] = imagePaths.first
        } else if let imagePath, !imagePath.isEmpty {
            payload["image_path"] = imagePath
            payload["image_paths"] = [imagePath]
        }

        let finalEvent = try await streamSSE(path: "generate/image", payload: payload, onEvent: onEvent)
        guard let result = finalEvent.imageResult else {
            throw NSError(domain: "MediaEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: finalEvent.message])
        }
        return result
    }

    func generateVideo(
        modelId: String,
        prompt: String,
        negativePrompt: String,
        width: Int,
        height: Int,
        numFrames: Int,
        steps: Int,
        guidance: Double,
        seed: Int?,
        imagePath: String?,
        onEvent: @escaping @Sendable (MediaProgressEvent) async -> Void
    ) async throws -> GeneratedVideoResult {
        var payload: [String: Any] = [
            "model_id": modelId,
            "prompt": prompt,
            "negative_prompt": negativePrompt,
            "width": width,
            "height": height,
            "num_frames": numFrames,
            "steps": steps,
            "guidance": guidance
        ]
        if let seed { payload["seed"] = seed }
        if let imagePath, !imagePath.isEmpty { payload["image_path"] = imagePath }

        let finalEvent = try await streamSSE(path: "generate/video", payload: payload, onEvent: onEvent)
        guard let result = finalEvent.videoResult else {
            throw NSError(domain: "MediaEngine", code: 3, userInfo: [NSLocalizedDescriptionKey: finalEvent.message])
        }
        return result
    }

    func probeVideo(path: String) async throws -> VideoProbeInfo {
        var req = URLRequest(url: baseURL.appendingPathComponent("video/probe"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["video_path": path])

        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            let err = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw NSError(domain: "MediaEngine", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: err])
        }
        return try JSONDecoder().decode(VideoProbeInfo.self, from: data)
    }

    func cancelOutpaint() async {
        var req = URLRequest(url: baseURL.appendingPathComponent("outpaint/cancel"))
        req.httpMethod = "POST"
        req.timeoutInterval = 3.0
        _ = try? await controlSession.data(for: req)
    }

    func outpaintVideo(
        sourceVideoPath: String,
        prompt: String,
        negativePrompt: String,
        expandLeft: Double,
        expandRight: Double,
        expandTop: Double,
        expandBottom: Double,
        fullVideo: Bool,
        maxSeconds: Double?,
        targetFPS: Double,
        chunkFrames: Int,
        maxLongEdge: Int,
        steps: Int,
        guidance: Double,
        featherPx: Int,
        preserveOriginal: Bool,
        preserveAudio: Bool,
        seed: Int?,
        onEvent: @escaping @Sendable (MediaProgressEvent) async -> Void
    ) async throws -> GeneratedVideoResult {
        var payload: [String: Any] = [
            "source_video_path": sourceVideoPath,
            "prompt": prompt,
            "negative_prompt": negativePrompt,
            "expand_left": expandLeft,
            "expand_right": expandRight,
            "expand_top": expandTop,
            "expand_bottom": expandBottom,
            "full_video": fullVideo,
            "target_fps": targetFPS,
            "chunk_frames": chunkFrames,
            "max_long_edge": maxLongEdge,
            "steps": steps,
            "guidance": guidance,
            "feather_px": featherPx,
            "preserve_original": preserveOriginal,
            "preserve_audio": preserveAudio
        ]
        if let maxSeconds { payload["max_seconds"] = maxSeconds }
        if let seed { payload["seed"] = seed }

        let finalEvent = try await streamSSE(path: "outpaint/video", payload: payload, onEvent: onEvent)
        guard let result = finalEvent.videoResult else {
            throw NSError(domain: "MediaEngine", code: 4, userInfo: [NSLocalizedDescriptionKey: finalEvent.message])
        }
        return result
    }

    // MARK: - Codex Web Search & Live Browser Automation
    func webSearch(query: String, maxResults: Int = 8) async throws -> [WebSearchResultItem] {
        struct Resp: Decodable { let results: [WebSearchResultItem] }
        let data = try await postJSON(path: "web/search", payload: ["query": query, "max_results": maxResults])
        return try JSONDecoder().decode(Resp.self, from: data).results
    }

    func browserState() async throws -> BrowserSnapshot {
        let (data, _) = try await session.data(from: baseURL.appendingPathComponent("browser/state"))
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserSetHeaded(_ headed: Bool) async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/mode", payload: ["headed": headed])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserOpen(url: String) async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/open", payload: ["url": url])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserBack() async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/back", payload: [:])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserReload() async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/reload", payload: [:])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserMoveCursor(
        elementId: Int? = nil,
        text: String? = nil,
        selector: String? = nil,
        x: Int? = nil,
        y: Int? = nil
    ) async throws -> BrowserSnapshot {
        var body: [String: Any] = [:]
        if let elementId { body["element_id"] = elementId }
        if let text, !text.isEmpty { body["text"] = text }
        if let selector, !selector.isEmpty { body["selector"] = selector }
        if let x { body["x"] = x }
        if let y { body["y"] = y }
        let data = try await postJSON(path: "browser/move", payload: body)
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserClick(
        elementId: Int? = nil,
        text: String? = nil,
        selector: String? = nil,
        x: Int? = nil,
        y: Int? = nil
    ) async throws -> BrowserSnapshot {
        var body: [String: Any] = [:]
        if let elementId { body["element_id"] = elementId }
        if let text, !text.isEmpty { body["text"] = text }
        if let selector, !selector.isEmpty { body["selector"] = selector }
        if let x { body["x"] = x }
        if let y { body["y"] = y }
        let data = try await postJSON(path: "browser/click", payload: body)
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserType(
        content: String,
        elementId: Int? = nil,
        text: String? = nil,
        selector: String? = nil,
        x: Int? = nil,
        y: Int? = nil,
        pressEnter: Bool = true
    ) async throws -> BrowserSnapshot {
        var body: [String: Any] = [
            "content": content,
            "press_enter": pressEnter,
            "clear_first": true
        ]
        if let elementId { body["element_id"] = elementId }
        if let text, !text.isEmpty { body["text"] = text }
        if let selector, !selector.isEmpty { body["selector"] = selector }
        if let x { body["x"] = x }
        if let y { body["y"] = y }
        let data = try await postJSON(path: "browser/type", payload: body)
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserScroll(deltaY: Int) async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/scroll", payload: ["delta_y": deltaY])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    func browserExtract(mode: String = "summary", selector: String = "") async throws -> BrowserSnapshot {
        let data = try await postJSON(path: "browser/extract", payload: ["mode": mode, "selector": selector])
        return try JSONDecoder().decode(BrowserSnapshot.self, from: data)
    }

    private func postJSON(path: String, payload: [String: Any]) async throws -> Data {
        var req = URLRequest(url: baseURL.appendingPathComponent(path))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            let err = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw NSError(domain: "MediaEngine", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: err])
        }
        return data
    }

    func downloadModel(
        modelId: String,
        kind: String,
        onEvent: @escaping @Sendable (MediaProgressEvent) async -> Void
    ) async throws {
        _ = try await streamSSE(
            path: "models/download",
            payload: ["model_id": modelId, "kind": kind],
            onEvent: onEvent
        )
    }

    private func streamSSE(
        path: String,
        payload: [String: Any],
        onEvent: @escaping @Sendable (MediaProgressEvent) async -> Void
    ) async throws -> MediaProgressEvent {
        var req = URLRequest(url: baseURL.appendingPathComponent(path))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (bytes, response) = try await session.bytes(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw NSError(domain: "MediaEngine", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Engine returned HTTP \(http.statusCode)"])
        }

        struct RawEvent: Decodable {
            let phase: String?
            let progress: Double?
            let step: Int?
            let total_steps: Int?
            let message: String?
            let result: DataOrResult?

            enum DataOrResult: Decodable {
                case image(GeneratedImageResult)
                case video(GeneratedVideoResult)

                init(from decoder: Decoder) throws {
                    if let vid = try? GeneratedVideoResult(from: decoder) {
                        self = .video(vid)
                    } else {
                        let img = try GeneratedImageResult(from: decoder)
                        self = .image(img)
                    }
                }
            }
        }

        var lastEvent = MediaProgressEvent(phase: "error", progress: 0, message: "No response from media engine.")
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data: ") else { continue }
            let jsonStr = String(line.dropFirst(6))
            guard let data = jsonStr.data(using: .utf8),
                  let raw = try? JSONDecoder().decode(RawEvent.self, from: data) else { continue }

            var imgRes: GeneratedImageResult?
            var vidRes: GeneratedVideoResult?
            if case .image(let r) = raw.result { imgRes = r }
            if case .video(let r) = raw.result { vidRes = r }

            let ev = MediaProgressEvent(
                phase: raw.phase ?? "working",
                progress: raw.progress ?? 0,
                step: raw.step,
                totalSteps: raw.total_steps,
                message: raw.message ?? "",
                imageResult: imgRes,
                videoResult: vidRes
            )
            lastEvent = ev
            await onEvent(ev)
            if ev.phase == "error" {
                throw NSError(domain: "MediaEngine", code: 500, userInfo: [NSLocalizedDescriptionKey: ev.message])
            }
        }
        return lastEvent
    }
}

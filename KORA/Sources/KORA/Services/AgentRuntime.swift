import Foundation

struct ToolExecutionOutput: Sendable {
    let text: String
    let mediaPath: String?
}

enum AgentRuntime {
    static func toolSchemas(for enabled: [AgentToolID]) -> [[String: Any]] {
        enabled.map { tool in
            switch tool {
            case .listDirectory:
                return schema(
                    name: "list_directory",
                    description: "List files and folders inside the agent workspace or a relative subdirectory.",
                    properties: ["path": ["type": "string", "description": "Relative path inside workspace (use '.' for workspace root)."]],
                    required: ["path"]
                )
            case .readFile:
                return schema(
                    name: "read_file",
                    description: "Read the UTF-8 contents of a file inside the agent workspace.",
                    properties: ["path": ["type": "string", "description": "Relative or absolute path to the file."]],
                    required: ["path"]
                )
            case .writeFile:
                return schema(
                    name: "write_file",
                    description: "Create or overwrite a text file inside the agent workspace.",
                    properties: [
                        "path": ["type": "string", "description": "Relative path inside workspace."],
                        "content": ["type": "string", "description": "Complete text content to write."]
                    ],
                    required: ["path", "content"]
                )
            case .searchFiles:
                return schema(
                    name: "search_files",
                    description: "Search for a text query across files in the workspace.",
                    properties: ["query": ["type": "string", "description": "Substring or pattern to search for."]],
                    required: ["query"]
                )
            case .runShell:
                return schema(
                    name: "run_shell",
                    description: "Run a local macOS zsh command inside the agent workspace directory.",
                    properties: ["command": ["type": "string", "description": "Shell command to execute."]],
                    required: ["command"]
                )
            case .generateImage:
                return schema(
                    name: "generate_image",
                    description: "Generate a high-resolution image locally on Apple Silicon using KORA Image Studio (FLUX.2 Klein MLX).",
                    properties: [
                        "prompt": ["type": "string", "description": "Detailed visual prompt describing the image."],
                        "width": ["type": "integer", "description": "Width in pixels (e.g. 1024)."],
                        "height": ["type": "integer", "description": "Height in pixels (e.g. 1024)."]
                    ],
                    required: ["prompt"]
                )
            case .generateVideo:
                return schema(
                    name: "generate_video",
                    description: "Generate a short video clip locally on Apple Silicon using KORA Video Lab (Wan 2.1 / LTX-Video).",
                    properties: [
                        "prompt": ["type": "string", "description": "Cinematic motion prompt for the video."]
                    ],
                    required: ["prompt"]
                )
            case .systemInfo:
                return schema(
                    name: "system_info",
                    description: "Read local Mac hardware specs, unified memory usage, date/time, and workspace path.",
                    properties: [:],
                    required: []
                )
            }
        }
    }

    private static func schema(name: String, description: String, properties: [String: Any], required: [String]) -> [String: Any] {
        [
            "type": "function",
            "function": [
                "name": name,
                "description": description,
                "parameters": [
                    "type": "object",
                    "properties": properties,
                    "required": required
                ]
            ]
        ]
    }

    static func executeTool(
        name: String,
        arguments: [String: JSONValue],
        workspacePath: String,
        onGeneratedImage: @escaping @Sendable (GeneratedImageResult, String) async -> Void,
        onGeneratedVideo: @escaping @Sendable (GeneratedVideoResult, String) async -> Void
    ) async -> ToolExecutionOutput {
        let workspaceURL = URL(fileURLWithPath: (workspacePath as NSString).expandingTildeInPath)

        switch name {
        case "list_directory":
            let rel = arguments["path"]?.stringValue ?? "."
            let target = resolvePath(rel, base: workspaceURL)
            do {
                let items = try FileManager.default.contentsOfDirectory(atPath: target.path).sorted()
                let preview = items.prefix(80).joined(separator: "\n")
                return ToolExecutionOutput(text: items.isEmpty ? "(empty directory)" : preview, mediaPath: nil)
            } catch {
                return ToolExecutionOutput(text: "Error listing directory: \(error.localizedDescription)", mediaPath: nil)
            }

        case "read_file":
            let rel = arguments["path"]?.stringValue ?? ""
            let target = resolvePath(rel, base: workspaceURL)
            do {
                let content = try String(contentsOf: target, encoding: .utf8)
                let clipped = content.count > 12_000 ? String(content.prefix(12_000)) + "\n…[truncated]" : content
                return ToolExecutionOutput(text: clipped, mediaPath: nil)
            } catch {
                return ToolExecutionOutput(text: "Error reading file: \(error.localizedDescription)", mediaPath: nil)
            }

        case "write_file":
            let rel = arguments["path"]?.stringValue ?? ""
            let content = arguments["content"]?.stringValue ?? ""
            let target = resolvePath(rel, base: workspaceURL)
            do {
                try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                try content.write(to: target, atomically: true, encoding: .utf8)
                return ToolExecutionOutput(text: "Wrote \(content.utf8.count) bytes to \(target.path)", mediaPath: nil)
            } catch {
                return ToolExecutionOutput(text: "Error writing file: \(error.localizedDescription)", mediaPath: nil)
            }

        case "search_files":
            let query = arguments["query"]?.stringValue ?? ""
            guard !query.isEmpty else { return ToolExecutionOutput(text: "Empty query.", mediaPath: nil) }
            let output = runProcess(executable: "/usr/bin/grep", args: ["-rn", "-I", "--max-count=3", query, "."], cwd: workspaceURL, timeoutSec: 10)
            let clipped = output.count > 8000 ? String(output.prefix(8000)) + "\n…[truncated]" : output
            return ToolExecutionOutput(text: clipped.isEmpty ? "No matches found for '\(query)'." : clipped, mediaPath: nil)

        case "run_shell":
            let cmd = arguments["command"]?.stringValue ?? ""
            guard !cmd.isEmpty else { return ToolExecutionOutput(text: "Empty command.", mediaPath: nil) }
            let output = runProcess(executable: "/bin/zsh", args: ["-lc", cmd], cwd: workspaceURL, timeoutSec: 25)
            let clipped = output.count > 10_000 ? String(output.prefix(10_000)) + "\n…[truncated]" : output
            return ToolExecutionOutput(text: clipped.isEmpty ? "(command exited with no output)" : clipped, mediaPath: nil)

        case "system_info":
            let snap = SystemTelemetry.snapshot()
            let iso = ISO8601DateFormatter().string(from: Date())
            let summary = """
            Chip: \(snap.chipName) (\(snap.cpuCores) cores)
            Unified Memory: \(String(format: "%.1f / %.1f GB", snap.usedMemoryGB, snap.totalMemoryGB))
            Thermal State: \(snap.thermalState)
            Timestamp: \(iso)
            Workspace: \(workspaceURL.path)
            """
            return ToolExecutionOutput(text: summary, mediaPath: nil)

        case "generate_image":
            let prompt = arguments["prompt"]?.stringValue ?? ""
            let w = Int(arguments["width"]?.stringValue ?? "1024") ?? 1024
            let h = Int(arguments["height"]?.stringValue ?? "1024") ?? 1024
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                return ToolExecutionOutput(text: "Media engine offline. Ensure engine/.venv is installed.", mediaPath: nil)
            }
            // Free LLM VRAM cleanly before loading diffusion weights, Ollama will reload automatically on next turn
            await OllamaClient.shared.unloadAllModels()
            do {
                let res = try await MediaEngineClient.shared.generateImage(
                    modelId: "flux2-klein-4b",
                    prompt: prompt,
                    width: w,
                    height: h,
                    steps: 4,
                    guidance: 1.0,
                    seed: nil,
                    imagePath: nil,
                    imageStrength: 0.55,
                    onEvent: { _ in }
                )
                await onGeneratedImage(res, prompt)
                await MediaEngineClient.shared.unloadAll()
                return ToolExecutionOutput(
                    text: "Generated \(res.width)x\(res.height) image in \(res.durationSec)s (seed \(res.seed)) at \(res.path)",
                    mediaPath: res.path
                )
            } catch {
                return ToolExecutionOutput(text: "Image generation failed: \(error.localizedDescription)", mediaPath: nil)
            }

        case "generate_video":
            let prompt = arguments["prompt"]?.stringValue ?? ""
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                return ToolExecutionOutput(text: "Media engine offline.", mediaPath: nil)
            }
            await OllamaClient.shared.unloadAllModels()
            do {
                let res = try await MediaEngineClient.shared.generateVideo(
                    modelId: "wan2.1-t2v-1.3b",
                    prompt: prompt,
                    negativePrompt: "",
                    width: 480,
                    height: 320,
                    numFrames: 17,
                    steps: 18,
                    guidance: 5.0,
                    seed: nil,
                    imagePath: nil,
                    onEvent: { _ in }
                )
                await onGeneratedVideo(res, prompt)
                await MediaEngineClient.shared.unloadAll()
                return ToolExecutionOutput(
                    text: "Generated \(res.numFrames)-frame video (\(res.width)x\(res.height)) in \(res.durationSec)s at \(res.path)",
                    mediaPath: res.path
                )
            } catch {
                return ToolExecutionOutput(text: "Video generation failed: \(error.localizedDescription)", mediaPath: nil)
            }

        default:
            return ToolExecutionOutput(text: "Unknown tool: \(name)", mediaPath: nil)
        }
    }

    private static func resolvePath(_ path: String, base: URL) -> URL {
        if path.hasPrefix("/") || path.hasPrefix("~") {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        return base.appendingPathComponent(path).standardizedFileURL
    }

    private static func runProcess(executable: String, args: [String], cwd: URL, timeoutSec: TimeInterval) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = args
        proc.currentDirectoryURL = cwd

        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe

        do {
            try proc.run()
        } catch {
            return "Failed to launch process: \(error.localizedDescription)"
        }

        let deadline = Date().addingTimeInterval(timeoutSec)
        while proc.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if proc.isRunning {
            proc.terminate()
            return "Command timed out after \(Int(timeoutSec))s."
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}

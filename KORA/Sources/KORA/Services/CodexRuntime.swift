import Foundation

struct CodexToolResult: Sendable {
    let modelObservation: String
    let eventKind: CodexEventKind
    let eventTitle: String
    let eventBody: String
    let eventDetail: String
    let browserSnapshot: BrowserSnapshot?
    let modifiedFile: String?
    var generatedImagePath: String? = nil
}

enum CodexRuntime {
    static func systemPrompt(
        workspacePath: String,
        inspoImagePaths: [String] = [],
        visualInspoBrief: String = "",
        outputDirective: String = ""
    ) -> String {
        var inspoSection = ""
        if !inspoImagePaths.isEmpty {
            let fileList = inspoImagePaths.enumerated().map { idx, p in
                "  [\(idx + 1)] \(URL(fileURLWithPath: p).lastPathComponent) — \(p)"
            }.joined(separator: "\n")
            inspoSection = """

            USER INSPIRATION IMAGES (\(inspoImagePaths.count) attached — USE AS VISUAL INSPO):
            \(fileList)

            \(visualInspoBrief)
            """
        }

        let trimmedDirective = outputDirective.trimmingCharacters(in: .whitespacesAndNewlines)
        let outputSection = trimmedDirective.isEmpty ? "" : """

        STRICT USER OUTPUT INSTRUCTIONS (FOLLOW EXACTLY):
        \(trimmedDirective)
        """

        return """
        You are Sable Studio, an elite local autonomous creative & software engineer and live web browser operator running 100% on-device via Ollama & Apple Silicon MLX.
        Workspace directory: \(workspacePath)\(inspoSection)\(outputSection)

        You have FULL direct access to:
        1. FILE, FOLDER & TERMINAL TOOLS: list_files, read_file, write_file, edit_file, create_directory, delete_path, move_path, search_code, run_terminal.
        2. LIVE WEB & BROWSER CURSOR TOOLS: web_search, browser_open, browser_move_cursor, browser_click, browser_type, browser_scroll, browser_extract.
        3. VISUAL INSPO & IMAGE CREATION TOOLS: inspect_inspo_image, generate_image.

        HOW TO USE INSPIRATION IMAGES & HONOR OUTPUT INSTRUCTIONS:
        - STRICTLY produce the output exactly how the user instructed (format, style, aesthetic, file type, or generated visuals).
        - Draw colors, mood, composition, typography, materials, and visual direction directly from the user's attached inspiration images.
        - Call `inspect_inspo_image` (by 1-based `image_index` or `path`) whenever you need closer visual details from any specific inspo image.
        - Call `generate_image` (with `use_inspo_images: true`) whenever the user wants you to create or output images inspired by their attached moodboard!

        HOW TO OPERATE WEBSITES LIKE A PRO:
        - Use `web_search` to discover relevant URLs, then `browser_open` to view any website in the live Chromium browser.
        - Every browser action returns numbered visible interactive elements like `[12] <button> "Search" @ (812, 212)` plus page text.
        - Use `browser_move_cursor` to hover menus/buttons, `browser_click` (by `element_id`, visible `text`, `selector`, or `x`/`y` coordinates) to click buttons/links, `browser_type` to type into inputs, and `browser_scroll` to explore further down the page.
        - Use `browser_extract` with mode `summary`, `tables`, `links`, or `selector` to grab clean structured data from the website.
        - If a website presents a CAPTCHA or login wall, stop and inform the user clearly so they can handle it directly.

        HOW TO CODE LIKE CODEX:
        - Inspect files before editing (`list_files`, `read_file`, `search_code`), make surgical edits (`edit_file` or `write_file`), and verify your changes by running commands/tests via `run_terminal`.
        - Be concise, accurate, and show concrete results (extracted data, file paths, generated images, or verified outputs).
        """
    }

    static var toolSchemas: [[String: Any]] {
        [
            schema(
                name: "web_search",
                description: "Search the live web using DuckDuckGo and return titles, URLs, and snippets.",
                properties: [
                    "query": ["type": "string", "description": "Search query string."]
                ],
                required: ["query"]
            ),
            schema(
                name: "browser_open",
                description: "Open a URL in KORA's live Chromium browser. Returns page title, readable text, and numbered interactive buttons/links/inputs with (x, y) coordinates.",
                properties: [
                    "url": ["type": "string", "description": "Full URL to open (e.g. https://news.ycombinator.com)."]
                ],
                required: ["url"]
            ),
            schema(
                name: "browser_move_cursor",
                description: "Smoothly glide the visible cursor to hover over an element or (x, y) position on the current webpage.",
                properties: [
                    "element_id": ["type": "integer", "description": "Numbered element ID from the browser element list."],
                    "text": ["type": "string", "description": "Visible text of element to hover."],
                    "x": ["type": "integer", "description": "Viewport X coordinate (0-1280)."],
                    "y": ["type": "integer", "description": "Viewport Y coordinate (0-800)."]
                ],
                required: []
            ),
            schema(
                name: "browser_click",
                description: "Move the visible cursor to a button, link, or coordinate on the webpage and click it.",
                properties: [
                    "element_id": ["type": "integer", "description": "Numbered element ID from the browser element list."],
                    "text": ["type": "string", "description": "Visible button or link text to click."],
                    "selector": ["type": "string", "description": "Optional CSS selector."],
                    "x": ["type": "integer", "description": "Optional viewport X coordinate."],
                    "y": ["type": "integer", "description": "Optional viewport Y coordinate."]
                ],
                required: []
            ),
            schema(
                name: "browser_type",
                description: "Click an input field or search box, type text into it, and optionally press Enter.",
                properties: [
                    "content": ["type": "string", "description": "Text to type."],
                    "element_id": ["type": "integer", "description": "Numbered input element ID."],
                    "text": ["type": "string", "description": "Placeholder or label text of the input."],
                    "selector": ["type": "string", "description": "Optional CSS selector."],
                    "press_enter": ["type": "boolean", "description": "Whether to press Enter after typing (default true)."]
                ],
                required: ["content"]
            ),
            schema(
                name: "browser_scroll",
                description: "Scroll the current webpage down (positive delta_y, e.g. 550) or up (negative delta_y, e.g. -550).",
                properties: [
                    "delta_y": ["type": "integer", "description": "Vertical scroll pixels (positive = down, negative = up)."]
                ],
                required: ["delta_y"]
            ),
            schema(
                name: "browser_extract",
                description: "Extract structured data from the current webpage: main text ('summary'), HTML tables ('tables'), all links ('links'), or a custom CSS selector ('selector').",
                properties: [
                    "mode": ["type": "string", "description": "One of: summary, tables, links, selector."],
                    "selector": ["type": "string", "description": "CSS selector when mode is 'selector'."]
                ],
                required: ["mode"]
            ),
            schema(
                name: "list_files",
                description: "List files and directories inside the local project workspace (or any target directory). Set recursive=true to inspect nested folders.",
                properties: [
                    "path": ["type": "string", "description": "Relative or absolute directory path ('.' for workspace root)."],
                    "recursive": ["type": "boolean", "description": "Whether to recursively list nested subfolders (default false)."]
                ],
                required: ["path"]
            ),
            schema(
                name: "read_file",
                description: "Read a local file with line numbers.",
                properties: [
                    "path": ["type": "string", "description": "Relative or absolute path to file."]
                ],
                required: ["path"]
            ),
            schema(
                name: "edit_file",
                description: "Surgically replace an exact target string in an existing file with replacement text.",
                properties: [
                    "path": ["type": "string", "description": "Path to file to edit."],
                    "target": ["type": "string", "description": "Exact existing text to replace."],
                    "replacement": ["type": "string", "description": "New text to insert in place of target."]
                ],
                required: ["path", "target", "replacement"]
            ),
            schema(
                name: "write_file",
                description: "Create a new file (automatically creating any missing parent folders) or overwrite an existing file in the workspace.",
                properties: [
                    "path": ["type": "string", "description": "Relative or absolute path to file."],
                    "content": ["type": "string", "description": "Full file contents."]
                ],
                required: ["path", "content"]
            ),
            schema(
                name: "create_directory",
                description: "Create a new folder (and any intermediate parent folders) in the workspace or at an absolute path.",
                properties: [
                    "path": ["type": "string", "description": "Relative or absolute folder path to create."]
                ],
                required: ["path"]
            ),
            schema(
                name: "delete_path",
                description: "Delete a file or folder (recursively) inside the workspace or at a specified path.",
                properties: [
                    "path": ["type": "string", "description": "Relative or absolute path of the file or folder to delete."]
                ],
                required: ["path"]
            ),
            schema(
                name: "move_path",
                description: "Move or rename a file or folder from source to destination.",
                properties: [
                    "source": ["type": "string", "description": "Current file or folder path."],
                    "destination": ["type": "string", "description": "New file or folder path."]
                ],
                required: ["source", "destination"]
            ),
            schema(
                name: "search_code",
                description: "Search across files in the local workspace for a keyword or pattern.",
                properties: [
                    "query": ["type": "string", "description": "Search pattern."]
                ],
                required: ["query"]
            ),
            schema(
                name: "run_terminal",
                description: "Run a local zsh command inside the workspace (npm, npx, node, python3, git, swift, mkdir, mv, rm, tests, builds, etc.).",
                properties: [
                    "command": ["type": "string", "description": "Shell command to run."]
                ],
                required: ["command"]
            ),
            schema(
                name: "inspect_inspo_image",
                description: "Closely inspect one of the user's attached inspiration images (by 1-based image_index or file path) to answer a specific visual design, color, layout, typography, or style question.",
                properties: [
                    "image_index": ["type": "integer", "description": "1-based index of the attached inspiration image (e.g. 1, 2, 3…)."],
                    "path": ["type": "string", "description": "Optional explicit file path to an image."],
                    "question": ["type": "string", "description": "Specific visual detail you want extracted from this inspiration image."]
                ],
                required: ["question"]
            ),
            schema(
                name: "generate_image",
                description: "Generate a studio-quality image locally on Apple Silicon MLX, optionally conditioned on the user's attached inspiration images as visual inspo.",
                properties: [
                    "prompt": ["type": "string", "description": "Detailed description of the exact image to generate, following the user's instructions and visual style."],
                    "width": ["type": "integer", "description": "Image width in pixels (default 1024)."],
                    "height": ["type": "integer", "description": "Image height in pixels (default 1024)."],
                    "use_inspo_images": ["type": "boolean", "description": "Whether to condition generation on the user's attached inspiration images (default true)."]
                ],
                required: ["prompt"]
            ),
        ]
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

    /// Fallback parser in case a local coding model emits a ```json {"name": ..., "arguments": ...}``` block in plain text
    static func parseFallbackToolCalls(from content: String) -> [OllamaToolCall] {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains("\"name\"") && trimmed.contains("\"arguments\"") else { return [] }
        // Extract JSON object between first { and last }
        guard let first = trimmed.firstIndex(of: "{"), let last = trimmed.lastIndex(of: "}") else { return [] }
        let slice = String(trimmed[first...last])
        guard let data = slice.data(using: .utf8) else { return [] }

        struct RawCall: Decodable {
            let name: String
            let arguments: [String: JSONValue]
        }
        if let single = try? JSONDecoder().decode(RawCall.self, from: data) {
            return [OllamaToolCall(function: .init(name: single.name, arguments: single.arguments))]
        }
        return []
    }

    static func executeTool(
        name: String,
        arguments: [String: JSONValue],
        workspacePath: String,
        inspoImagePaths: [String] = [],
        ollamaModels: [OllamaModelInfo] = [],
        preferredModel: String = "",
        onGeneratedImage: (@Sendable (GeneratedImageResult, String) async -> Void)? = nil
    ) async -> CodexToolResult {
        let workspaceURL = URL(fileURLWithPath: (workspacePath as NSString).expandingTildeInPath)

        switch name {
        case "web_search":
            let query = arguments["query"]?.stringValue ?? ""
            guard !query.isEmpty else {
                return CodexToolResult(modelObservation: "Empty query.", eventKind: .error, eventTitle: "WEB SEARCH", eventBody: "Empty query", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                return CodexToolResult(modelObservation: "Local browser engine offline.", eventKind: .error, eventTitle: "WEB SEARCH", eventBody: "Local engine offline", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            do {
                let items = try await MediaEngineClient.shared.webSearch(query: query)
                let formatted = items.enumerated().map { idx, r in
                    "[\(idx + 1)] \(r.title)\n    URL: \(r.url)\n    \(r.snippet)"
                }.joined(separator: "\n\n")
                let body = formatted.isEmpty ? "No results found for '\(query)'." : formatted
                return CodexToolResult(
                    modelObservation: "Web search results for '\(query)':\n\n\(body)",
                    eventKind: .webSearch,
                    eventTitle: "WEB SEARCH · \(query)",
                    eventBody: body,
                    eventDetail: "\(items.count) results",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Web search failed: \(error.localizedDescription)", eventKind: .error, eventTitle: "WEB SEARCH FAILED", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "browser_open":
            let url = arguments["url"]?.stringValue ?? ""
            return await runBrowserTool(title: "OPEN · \(url)") {
                try await MediaEngineClient.shared.browserOpen(url: url)
            }

        case "browser_move_cursor":
            let eid = intArg(arguments["element_id"])
            let text = arguments["text"]?.stringValue
            let selector = arguments["selector"]?.stringValue
            let x = intArg(arguments["x"])
            let y = intArg(arguments["y"])
            return await runBrowserTool(title: "MOVE CURSOR") {
                try await MediaEngineClient.shared.browserMoveCursor(elementId: eid, text: text, selector: selector, x: x, y: y)
            }

        case "browser_click":
            let eid = intArg(arguments["element_id"])
            let text = arguments["text"]?.stringValue
            let selector = arguments["selector"]?.stringValue
            let x = intArg(arguments["x"])
            let y = intArg(arguments["y"])
            return await runBrowserTool(title: "CLICK ELEMENT") {
                try await MediaEngineClient.shared.browserClick(elementId: eid, text: text, selector: selector, x: x, y: y)
            }

        case "browser_type":
            let content = arguments["content"]?.stringValue ?? ""
            let eid = intArg(arguments["element_id"])
            let text = arguments["text"]?.stringValue
            let selector = arguments["selector"]?.stringValue
            let x = intArg(arguments["x"])
            let y = intArg(arguments["y"])
            let enter: Bool
            if case .bool(let b) = arguments["press_enter"] { enter = b } else { enter = true }
            return await runBrowserTool(title: "TYPE · \"\(content.prefix(28))\"") {
                try await MediaEngineClient.shared.browserType(content: content, elementId: eid, text: text, selector: selector, x: x, y: y, pressEnter: enter)
            }

        case "browser_scroll":
            let dy = intArg(arguments["delta_y"]) ?? 520
            return await runBrowserTool(title: dy >= 0 ? "SCROLL DOWN" : "SCROLL UP") {
                try await MediaEngineClient.shared.browserScroll(deltaY: dy)
            }

        case "browser_extract":
            let mode = arguments["mode"]?.stringValue ?? "summary"
            let sel = arguments["selector"]?.stringValue ?? ""
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                return CodexToolResult(modelObservation: "Browser engine offline.", eventKind: .error, eventTitle: "EXTRACT DATA", eventBody: "Engine offline", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            do {
                let snap = try await MediaEngineClient.shared.browserExtract(mode: mode, selector: sel)
                let extracted = snap.extracted ?? snap.textPreview
                let clipped = extracted.count > 10_000 ? String(extracted.prefix(10_000)) + "\n…[truncated]" : extracted
                return CodexToolResult(
                    modelObservation: "Extracted (\(mode)) from \(snap.url):\n\n\(clipped)",
                    eventKind: .dataExtracted,
                    eventTitle: "DATA GRABBED · \(mode.uppercased())",
                    eventBody: clipped.isEmpty ? "(no text extracted)" : clipped,
                    eventDetail: snap.url,
                    browserSnapshot: snap,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Extract failed: \(error.localizedDescription)", eventKind: .error, eventTitle: "EXTRACT FAILED", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "list_files":
            let rel = arguments["path"]?.stringValue ?? "."
            let recursive: Bool
            if case .bool(let b) = arguments["recursive"] { recursive = b } else { recursive = false }
            let target = resolvePath(rel, base: workspaceURL)
            do {
                let items: [String]
                if recursive {
                    items = listRecursive(at: target)
                } else {
                    items = try FileManager.default.contentsOfDirectory(atPath: target.path)
                        .filter { !$0.hasPrefix(".") || $0 == ".env" }
                        .sorted()
                }
                let out = items.prefix(150).joined(separator: "\n")
                return CodexToolResult(
                    modelObservation: out.isEmpty ? "(empty directory at \(target.path))" : "Contents of \(target.path):\n\(out)",
                    eventKind: .terminal,
                    eventTitle: "LIST · \(rel)",
                    eventBody: out.isEmpty ? "(empty directory)" : out,
                    eventDetail: "\(items.count) items",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Error listing \(target.path): \(error.localizedDescription)", eventKind: .error, eventTitle: "LIST FILES", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "read_file":
            let rel = arguments["path"]?.stringValue ?? ""
            let target = resolvePath(rel, base: workspaceURL)
            do {
                let content = try String(contentsOf: target, encoding: .utf8)
                let lines = content.components(separatedBy: "\n")
                let numbered = lines.prefix(350).enumerated().map { "\($0.offset + 1): \($0.element)" }.joined(separator: "\n")
                let obs = lines.count > 350 ? numbered + "\n…[\(lines.count - 350) more lines]" : numbered
                return CodexToolResult(
                    modelObservation: obs,
                    eventKind: .codeEdit,
                    eventTitle: "READ · \(target.lastPathComponent)",
                    eventBody: String(obs.prefix(2400)),
                    eventDetail: "\(lines.count) lines",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Read error: \(error.localizedDescription)", eventKind: .error, eventTitle: "READ FILE", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "edit_file":
            let rel = arguments["path"]?.stringValue ?? ""
            let targetText = arguments["target"]?.stringValue ?? ""
            let replacement = arguments["replacement"]?.stringValue ?? ""
            let fileURL = resolvePath(rel, base: workspaceURL)
            do {
                let original = try String(contentsOf: fileURL, encoding: .utf8)
                guard original.contains(targetText) else {
                    return CodexToolResult(modelObservation: "Target string not found in \(fileURL.path). Read the file first to match exact text.", eventKind: .error, eventTitle: "EDIT FAILED · \(fileURL.lastPathComponent)", eventBody: "Exact target text not found.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
                }
                let updated = original.replacingOccurrences(of: targetText, with: replacement)
                try updated.write(to: fileURL, atomically: true, encoding: .utf8)
                let diffText = makeSimpleDiff(removed: targetText, added: replacement)
                return CodexToolResult(
                    modelObservation: "Edited \(fileURL.path) successfully.",
                    eventKind: .codeEdit,
                    eventTitle: "PATCHED · \(fileURL.lastPathComponent)",
                    eventBody: diffText,
                    eventDetail: fileURL.path,
                    browserSnapshot: nil,
                    modifiedFile: fileURL.path
                )
            } catch {
                return CodexToolResult(modelObservation: "Edit error: \(error.localizedDescription)", eventKind: .error, eventTitle: "EDIT FILE", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "write_file":
            let rel = arguments["path"]?.stringValue ?? ""
            let content = arguments["content"]?.stringValue ?? ""
            let fileURL = resolvePath(rel, base: workspaceURL)
            do {
                try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try content.write(to: fileURL, atomically: true, encoding: .utf8)
                let preview = content.components(separatedBy: "\n").prefix(28).map { "+ \($0)" }.joined(separator: "\n")
                return CodexToolResult(
                    modelObservation: "Wrote \(content.utf8.count) bytes to \(fileURL.path).",
                    eventKind: .codeEdit,
                    eventTitle: "WROTE · \(fileURL.lastPathComponent)",
                    eventBody: preview,
                    eventDetail: fileURL.path,
                    browserSnapshot: nil,
                    modifiedFile: fileURL.path
                )
            } catch {
                return CodexToolResult(modelObservation: "Write error: \(error.localizedDescription)", eventKind: .error, eventTitle: "WRITE FILE", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "create_directory":
            let rel = arguments["path"]?.stringValue ?? ""
            guard !rel.isEmpty else {
                return CodexToolResult(modelObservation: "Missing folder path.", eventKind: .error, eventTitle: "CREATE FOLDER", eventBody: "Missing folder path.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            let dirURL = resolvePath(rel, base: workspaceURL)
            do {
                try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
                return CodexToolResult(
                    modelObservation: "Created folder at \(dirURL.path).",
                    eventKind: .codeEdit,
                    eventTitle: "CREATED FOLDER · \(dirURL.lastPathComponent)",
                    eventBody: dirURL.path,
                    eventDetail: dirURL.path,
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Create folder error: \(error.localizedDescription)", eventKind: .error, eventTitle: "CREATE FOLDER", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "delete_path":
            let rel = arguments["path"]?.stringValue ?? ""
            guard !rel.isEmpty else {
                return CodexToolResult(modelObservation: "Missing path to delete.", eventKind: .error, eventTitle: "DELETE", eventBody: "Missing path.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            let targetURL = resolvePath(rel, base: workspaceURL)
            let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
            // Safety guard: never allow deleting /, ~, or /Users
            if targetURL.path == "/" || targetURL.path == home || targetURL.path == "/Users" || targetURL.path == "/Applications" {
                return CodexToolResult(modelObservation: "Refused to delete protected root path: \(targetURL.path)", eventKind: .error, eventTitle: "DELETE BLOCKED", eventBody: "Protected system/home root cannot be deleted.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            do {
                try FileManager.default.removeItem(at: targetURL)
                return CodexToolResult(
                    modelObservation: "Deleted \(targetURL.path).",
                    eventKind: .codeEdit,
                    eventTitle: "DELETED · \(targetURL.lastPathComponent)",
                    eventBody: "- \(targetURL.path)",
                    eventDetail: targetURL.path,
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Delete error: \(error.localizedDescription)", eventKind: .error, eventTitle: "DELETE", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "move_path":
            let srcRel = arguments["source"]?.stringValue ?? ""
            let dstRel = arguments["destination"]?.stringValue ?? ""
            guard !srcRel.isEmpty, !dstRel.isEmpty else {
                return CodexToolResult(modelObservation: "Missing source or destination path.", eventKind: .error, eventTitle: "MOVE", eventBody: "Missing source or destination.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            let srcURL = resolvePath(srcRel, base: workspaceURL)
            let dstURL = resolvePath(dstRel, base: workspaceURL)
            do {
                try FileManager.default.createDirectory(at: dstURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                if FileManager.default.fileExists(atPath: dstURL.path) {
                    try FileManager.default.removeItem(at: dstURL)
                }
                try FileManager.default.moveItem(at: srcURL, to: dstURL)
                return CodexToolResult(
                    modelObservation: "Moved \(srcURL.path) → \(dstURL.path).",
                    eventKind: .codeEdit,
                    eventTitle: "MOVED · \(dstURL.lastPathComponent)",
                    eventBody: "\(srcURL.path) → \(dstURL.path)",
                    eventDetail: dstURL.path,
                    browserSnapshot: nil,
                    modifiedFile: dstURL.path
                )
            } catch {
                return CodexToolResult(modelObservation: "Move error: \(error.localizedDescription)", eventKind: .error, eventTitle: "MOVE", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }

        case "search_code":
            let q = arguments["query"]?.stringValue ?? ""
            let out = runShell(executable: "/usr/bin/grep", args: ["-rn", "-I", "--max-count=3", q, "."], cwd: workspaceURL, timeout: 15)
            let clipped = String(out.prefix(6000))
            return CodexToolResult(
                modelObservation: clipped.isEmpty ? "No matches for '\(q)'." : clipped,
                eventKind: .terminal,
                eventTitle: "SEARCH · \(q)",
                eventBody: clipped.isEmpty ? "No matches found." : clipped,
                eventDetail: workspaceURL.lastPathComponent,
                browserSnapshot: nil,
                modifiedFile: nil
            )

        case "run_terminal":
            let cmd = arguments["command"]?.stringValue ?? ""
            let out = runShell(executable: "/bin/zsh", args: ["-lc", cmd], cwd: workspaceURL, timeout: 120)
            let clipped = String(out.prefix(8000))
            return CodexToolResult(
                modelObservation: clipped.isEmpty ? "(command exited with no output)" : clipped,
                eventKind: .terminal,
                eventTitle: "$ \(cmd.prefix(64))",
                eventBody: clipped.isEmpty ? "(exit 0 · no output)" : clipped,
                eventDetail: workspaceURL.lastPathComponent,
                browserSnapshot: nil,
                modifiedFile: nil
            )

        case "inspect_inspo_image":
            let question = arguments["question"]?.stringValue ?? "Describe the visual style, colors, layout, and key inspiration details."
            let idx = intArg(arguments["image_index"])
            let explicitPath = arguments["path"]?.stringValue
            let targetPath: String?
            if let explicitPath, !explicitPath.isEmpty {
                targetPath = resolvePath(explicitPath, base: workspaceURL).path
            } else if let idx, idx >= 1, idx <= inspoImagePaths.count {
                targetPath = inspoImagePaths[idx - 1]
            } else {
                targetPath = inspoImagePaths.first
            }

            guard let imgPath = targetPath else {
                return CodexToolResult(
                    modelObservation: "No inspiration image is attached at that index.",
                    eventKind: .error,
                    eventTitle: "INSPECT INSPO IMAGE",
                    eventBody: "No inspiration image found to inspect.",
                    eventDetail: "",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            }

            let analysis = await VisionInspoService.inspectSingleImage(
                path: imgPath,
                question: question,
                ollamaModels: ollamaModels,
                preferredModel: preferredModel
            )
            return CodexToolResult(
                modelObservation: analysis,
                eventKind: .inspoBrief,
                eventTitle: "INSPECTED · \(URL(fileURLWithPath: imgPath).lastPathComponent)",
                eventBody: analysis,
                eventDetail: question,
                browserSnapshot: nil,
                modifiedFile: nil,
                generatedImagePath: imgPath
            )

        case "generate_image":
            let prompt = arguments["prompt"]?.stringValue ?? ""
            guard !prompt.isEmpty else {
                return CodexToolResult(modelObservation: "Empty image prompt.", eventKind: .error, eventTitle: "GENERATE IMAGE", eventBody: "Empty prompt.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            let width = intArg(arguments["width"]) ?? 1024
            let height = intArg(arguments["height"]) ?? 1024
            let useInspo: Bool
            if case .bool(let b) = arguments["use_inspo_images"] { useInspo = b } else { useInspo = !inspoImagePaths.isEmpty }
            let refs = useInspo ? inspoImagePaths : []

            await OllamaClient.shared.unloadAllModels()
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                return CodexToolResult(modelObservation: "Local MLX media engine is offline.", eventKind: .error, eventTitle: "GENERATE IMAGE", eventBody: "Local MLX media engine offline.", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
            }
            do {
                let res = try await MediaEngineClient.shared.generateImage(
                    modelId: "flux2-klein-4b",
                    prompt: prompt,
                    width: width,
                    height: height,
                    steps: 4,
                    guidance: 1.0,
                    seed: nil,
                    imagePaths: refs,
                    imageStrength: 0.55,
                    referenceMode: "inspo"
                ) { _ in }
                await onGeneratedImage?(res, prompt)
                await MediaEngineClient.shared.unloadAll()
                let refNote = refs.isEmpty ? "" : " using \(refs.count) inspo image(s)"
                return CodexToolResult(
                    modelObservation: "Generated image saved at \(res.path) (\(res.width)×\(res.height), \(String(format: "%.1fs", res.durationSec)))\(refNote).",
                    eventKind: .generatedImage,
                    eventTitle: "GENERATED IMAGE\(refs.isEmpty ? "" : " · \(refs.count) INSPO")",
                    eventBody: prompt,
                    eventDetail: "\(res.width)×\(res.height) · \(String(format: "%.1fs", res.durationSec))",
                    browserSnapshot: nil,
                    modifiedFile: res.path,
                    generatedImagePath: res.path
                )
            } catch {
                return CodexToolResult(
                    modelObservation: "Image generation failed: \(error.localizedDescription)",
                    eventKind: .error,
                    eventTitle: "GENERATE IMAGE FAILED",
                    eventBody: error.localizedDescription,
                    eventDetail: "",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            }

        default:
            return CodexToolResult(modelObservation: "Unknown tool: \(name)", eventKind: .error, eventTitle: "UNKNOWN TOOL", eventBody: name, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
        }
    }

    private static func runBrowserTool(
        title: String,
        action: () async throws -> BrowserSnapshot
    ) async -> CodexToolResult {
        let ready = await MediaEngineClient.shared.ensureRunning()
        guard ready else {
            return CodexToolResult(modelObservation: "Local browser engine offline.", eventKind: .error, eventTitle: title, eventBody: "Engine offline", eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
        }
        do {
            let snap = try await action()
            let obs = formatBrowserObservation(snap)
            return CodexToolResult(
                modelObservation: obs,
                eventKind: .browserAction,
                eventTitle: snap.lastAction,
                eventBody: "URL: \(snap.url)\nTitle: \(snap.title)\nCursor: (\(snap.cursorX), \(snap.cursorY)) · \(snap.elements.count) interactive elements",
                eventDetail: snap.url,
                browserSnapshot: snap,
                modifiedFile: nil
            )
        } catch {
            return CodexToolResult(modelObservation: "Browser error: \(error.localizedDescription)", eventKind: .error, eventTitle: "\(title) FAILED", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
        }
    }

    private static func formatBrowserObservation(_ snap: BrowserSnapshot) -> String {
        let elLines = snap.elements.prefix(40).map { el -> String in
            let kind = el.type.isEmpty ? el.tag : "\(el.tag)[type=\(el.type)]"
            let label = el.label.isEmpty ? "(unlabeled)" : "\"\(el.label)\""
            return "[\(el.id)] <\(kind)> \(label) @ (\(el.x), \(el.y))"
        }.joined(separator: "\n")

        let excerpt = String(snap.textPreview.prefix(2400))
        return """
        BROWSER STATE:
        URL: \(snap.url)
        Title: \(snap.title)
        Cursor: (\(snap.cursorX), \(snap.cursorY))
        Action: \(snap.lastAction)

        INTERACTIVE ELEMENTS (use element_id, text, or x/y to click/move/type):
        \(elLines.isEmpty ? "(none detected in current viewport)" : elLines)

        VISIBLE PAGE TEXT:
        \(excerpt)
        """
    }

    private static func makeSimpleDiff(removed: String, added: String) -> String {
        let remLines = removed.components(separatedBy: "\n").prefix(16).map { "- \($0)" }
        let addLines = added.components(separatedBy: "\n").prefix(16).map { "+ \($0)" }
        return (remLines + addLines).joined(separator: "\n")
    }

    private static func intArg(_ val: JSONValue?) -> Int? {
        guard let val else { return nil }
        switch val {
        case .number(let n): return Int(n.rounded())
        case .string(let s): return Int(s.trimmingCharacters(in: .whitespaces))
        default: return nil
        }
    }

    private static func listRecursive(at target: URL) -> [String] {
        var found: [String] = []
        if let enumerator = FileManager.default.enumerator(
            at: target,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for case let url as URL in enumerator {
                let relPath = url.path.replacingOccurrences(of: target.path + "/", with: "")
                if relPath.contains("node_modules/") || relPath.hasPrefix(".git/") { continue }
                found.append(relPath)
                if found.count >= 180 { break }
            }
        }
        return found.sorted()
    }

    private static func resolvePath(_ path: String, base: URL) -> URL {
        if path.hasPrefix("/") || path.hasPrefix("~") {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        return base.appendingPathComponent(path).standardizedFileURL
    }

    private static func runShell(executable: String, args: [String], cwd: URL, timeout: TimeInterval) -> String {
        let fm = FileManager.default
        if !fm.fileExists(atPath: cwd.path) {
            try? fm.createDirectory(at: cwd, withIntermediateDirectories: true)
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = args
        proc.currentDirectoryURL = cwd

        // Ensure Finder-launched Sable.app has full developer PATH (node, npm, npx, python3, uv, brew, git, bun, nvm)
        var env = ProcessInfo.processInfo.environment
        let home = fm.homeDirectoryForCurrentUser.path
        env["HOME"] = home
        var pathParts = [
            "/opt/homebrew/bin",
            "/opt/homebrew/sbin",
            "/usr/local/bin",
            "\(home)/.local/bin",
            "\(home)/.cargo/bin",
            "\(home)/.bun/bin",
            "\(home)/.volta/bin",
            "\(home)/.asdf/shims",
            "\(home)/.fnm/current/bin"
        ]
        // Include latest nvm node version if installed
        let nvmRoot = "\(home)/.nvm/versions/node"
        if let versions = try? fm.contentsOfDirectory(atPath: nvmRoot).sorted(), let latest = versions.last {
            pathParts.insert("\(nvmRoot)/\(latest)/bin", at: 0)
        }
        if let existingPath = env["PATH"], !existingPath.isEmpty {
            pathParts.append(existingPath)
        }
        pathParts.append(contentsOf: ["/usr/bin", "/bin", "/usr/sbin", "/sbin"])
        env["PATH"] = pathParts.joined(separator: ":")
        proc.environment = env

        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        do { try proc.run() } catch { return "Failed to run: \(error.localizedDescription)" }
        let deadline = Date().addingTimeInterval(timeout)
        while proc.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.05) }
        if proc.isRunning { proc.terminate(); return "Command timed out after \(Int(timeout))s." }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let out = String(data: data, encoding: .utf8) ?? ""
        if proc.terminationStatus != 0 && out.isEmpty {
            return "(command exited with status \(proc.terminationStatus))"
        }
        return out
    }
}

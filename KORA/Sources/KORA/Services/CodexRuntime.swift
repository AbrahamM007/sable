import Foundation

struct CodexToolResult: Sendable {
    let modelObservation: String
    let eventKind: CodexEventKind
    let eventTitle: String
    let eventBody: String
    let eventDetail: String
    let browserSnapshot: BrowserSnapshot?
    let modifiedFile: String?
}

enum CodexRuntime {
    static func systemPrompt(workspacePath: String) -> String {
        """
        You are KORA CODEX, an elite local autonomous software engineer and live web browser operator running 100% on-device via Ollama.
        Workspace directory: \(workspacePath)

        You have direct access to:
        1. CODE & TERMINAL TOOLS: list_files, read_file, edit_file, write_file, search_code, run_terminal.
        2. LIVE WEB & BROWSER CURSOR TOOLS: web_search, browser_open, browser_move_cursor, browser_click, browser_type, browser_scroll, browser_extract.

        HOW TO OPERATE WEBSITES LIKE A PRO:
        - Use `web_search` to discover relevant URLs, then `browser_open` to view any website in the live Chromium browser.
        - Every browser action returns numbered visible interactive elements like `[12] <button> "Search" @ (812, 212)` plus page text.
        - Use `browser_move_cursor` to hover menus/buttons, `browser_click` (by `element_id`, visible `text`, `selector`, or `x`/`y` coordinates) to click buttons/links, `browser_type` to type into inputs, and `browser_scroll` to explore further down the page.
        - Use `browser_extract` with mode `summary`, `tables`, `links`, or `selector` to grab clean structured data from the website.
        - If a website presents a CAPTCHA or login wall, stop and inform the user clearly so they can handle it directly.

        HOW TO CODE LIKE CODEX:
        - Inspect files before editing (`list_files`, `read_file`, `search_code`), make surgical edits (`edit_file` or `write_file`), and verify your changes by running commands/tests via `run_terminal`.
        - Be concise, accurate, and show concrete results (extracted data, file paths, or verified outputs).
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
                description: "List files and directories inside the local project workspace.",
                properties: [
                    "path": ["type": "string", "description": "Relative directory path ('.' for workspace root)."]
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
                description: "Create a new file or overwrite an existing file in the workspace.",
                properties: [
                    "path": ["type": "string", "description": "Path to file."],
                    "content": ["type": "string", "description": "Full file contents."]
                ],
                required: ["path", "content"]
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
                description: "Run a local zsh command inside the workspace (git, python, swift, npm, tests, etc.).",
                properties: [
                    "command": ["type": "string", "description": "Shell command to run."]
                ],
                required: ["command"]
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
        workspacePath: String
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
            let target = resolvePath(rel, base: workspaceURL)
            do {
                let items = try FileManager.default.contentsOfDirectory(atPath: target.path)
                    .filter { !$0.hasPrefix(".") || $0 == ".env" }
                    .sorted()
                let out = items.prefix(100).joined(separator: "\n")
                return CodexToolResult(
                    modelObservation: out.isEmpty ? "(empty directory)" : out,
                    eventKind: .terminal,
                    eventTitle: "LIST · \(rel)",
                    eventBody: out.isEmpty ? "(empty directory)" : out,
                    eventDetail: "\(items.count) items",
                    browserSnapshot: nil,
                    modifiedFile: nil
                )
            } catch {
                return CodexToolResult(modelObservation: "Error: \(error.localizedDescription)", eventKind: .error, eventTitle: "LIST FILES", eventBody: error.localizedDescription, eventDetail: "", browserSnapshot: nil, modifiedFile: nil)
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

        case "search_code":
            let q = arguments["query"]?.stringValue ?? ""
            let out = runShell(executable: "/usr/bin/grep", args: ["-rn", "-I", "--max-count=3", q, "."], cwd: workspaceURL, timeout: 10)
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
            let out = runShell(executable: "/bin/zsh", args: ["-lc", cmd], cwd: workspaceURL, timeout: 30)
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

    private static func resolvePath(_ path: String, base: URL) -> URL {
        if path.hasPrefix("/") || path.hasPrefix("~") {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        return base.appendingPathComponent(path).standardizedFileURL
    }

    private static func runShell(executable: String, args: [String], cwd: URL, timeout: TimeInterval) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = args
        proc.currentDirectoryURL = cwd
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        do { try proc.run() } catch { return "Failed to run: \(error.localizedDescription)" }
        let deadline = Date().addingTimeInterval(timeout)
        while proc.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.05) }
        if proc.isRunning { proc.terminate(); return "Command timed out after \(Int(timeout))s." }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}

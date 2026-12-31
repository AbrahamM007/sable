import AppKit
import SwiftUI
import WebKit

// MARK: - Rich Block-Level Editorial Markdown, Callouts, Tables, Offline Diagrams & Autonomous Generative UI
struct RichMarkdownView: View {
    let text: String
    var isStreaming: Bool = false
    var onOpenArtifact: ((CanvasArtifact) -> Void)? = nil
    var onOpenFile: ((String) -> Void)? = nil

    private enum CalloutKind: String {
        case note, tip, important, warning, caution, quote

        var label: String {
            switch self {
            case .note:      return "Note"
            case .tip:       return "Tip"
            case .important: return "Key insight"
            case .warning:   return "Heads up"
            case .caution:   return "Caution"
            case .quote:     return "Excerpt"
            }
        }

        var symbol: String {
            switch self {
            case .note:      return "info"
            case .tip:       return "lightbulb.fill"
            case .important: return "bookmark.fill"
            case .warning:   return "exclamationmark.triangle.fill"
            case .caution:   return "exclamationmark.octagon.fill"
            case .quote:     return "quote.opening"
            }
        }

        var color: Color {
            switch self {
            case .note:      return KORATheme.oakDeep
            case .tip:       return KORATheme.statusEmerald
            case .important: return KORATheme.espresso
            case .warning:   return KORATheme.thermalAmber
            case .caution:   return KORATheme.alertCrimson
            case .quote:     return KORATheme.oakDeep
            }
        }

        var surfaceFill: Color {
            switch self {
            case .note:      return KORATheme.tileOak.opacity(0.55)
            case .tip:       return KORATheme.tileSage.opacity(0.72)
            case .important: return KORATheme.tileOak.opacity(0.70)
            case .warning:   return KORATheme.tileClay.opacity(0.65)
            case .caution:   return KORATheme.tileClay.opacity(0.82)
            case .quote:     return KORATheme.plasterTint
            }
        }
    }

    private enum Block: Identifiable {
        case heading(id: Int, level: Int, text: String)
        case paragraph(id: Int, text: String)
        case callout(id: Int, kind: CalloutKind, body: String)
        case table(id: Int, headers: [String], rows: [[String]], raw: String)
        case list(id: Int, ordered: Bool, items: [ListItem])
        case divider(id: Int)
        case code(id: Int, language: String, content: String)
        case diagram(id: Int, source: String, closed: Bool)
        case liveUI(id: Int, isSVG: Bool, title: String, source: String, closed: Bool)
        case filePill(id: Int, path: String)

        var id: Int {
            switch self {
            case .heading(let id, _, _),
                 .paragraph(let id, _),
                 .callout(let id, _, _),
                 .table(let id, _, _, _),
                 .list(let id, _, _),
                 .divider(let id),
                 .code(let id, _, _),
                 .diagram(let id, _, _),
                 .liveUI(let id, _, _, _, _),
                 .filePill(let id, _):
                return id
            }
        }
    }

    private struct ListItem: Identifiable {
        let id: Int
        let indexLabel: String
        let text: String
        let checked: Bool?
    }

    var body: some View {
        let blocks = parseBlocks(text)
        VStack(alignment: .leading, spacing: 12) {
            ForEach(blocks) { block in
                switch block {
                case .heading(_, let level, let title):
                    headingView(level: level, title: title)

                case .paragraph(_, let body):
                    inlineTextView(body)

                case .callout(_, let kind, let body):
                    calloutBoxView(kind: kind, body: body)

                case .table(_, let headers, let rows, let raw):
                    RichTableCard(headers: headers, rows: rows, rawMarkdown: raw) {
                        onOpenArtifact?(CanvasArtifact(
                            title: headers.first ?? "Data Table",
                            subtitle: "\(rows.count) rows · \(headers.count) columns",
                            kind: .table,
                            content: raw
                        ))
                    }

                case .list(_, let ordered, let items):
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(items) { item in
                            HStack(alignment: .top, spacing: 11) {
                                if let checked = item.checked {
                                    Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(checked ? KORATheme.statusEmerald : KORATheme.inkMuted)
                                        .padding(.top, 2)
                                } else if ordered {
                                    Text(item.indexLabel)
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(KORATheme.oakDeep)
                                        .padding(.horizontal, 6.5)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(KORATheme.tileOak.opacity(0.68)))
                                        .padding(.top, 1)
                                } else {
                                    Circle()
                                        .fill(KORATheme.oakWarm)
                                        .frame(width: 5.5, height: 5.5)
                                        .padding(.top, 7.5)
                                }
                                inlineTextView(item.text)
                            }
                        }
                    }
                    .padding(.leading, 4)

                case .divider:
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [KORATheme.oakLight.opacity(0.75), KORATheme.hairline, .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 1)
                        .padding(.vertical, 6)

                case .filePill(_, let path):
                    Button {
                        onOpenFile?(path)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "doc.text")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(KORATheme.espresso)
                                .frame(width: 28, height: 28)
                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(KORATheme.tileOak))
                            Text(URL(fileURLWithPath: path).lastPathComponent)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text("Open viewer ↗")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KORATheme.oakDeep)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                case .diagram(_, let source, let closed):
                    if !closed && isStreaming {
                        StreamingVisualPlaceholder(label: "Drawing diagram…", lineCount: source.components(separatedBy: "\n").count)
                    } else {
                        InlineDiagramCard(mermaidSource: source) {
                            onOpenArtifact?(CanvasArtifact(
                                title: "Diagram",
                                subtitle: "Vector canvas",
                                kind: .mermaid,
                                content: source,
                                language: "mermaid"
                            ))
                        }
                    }

                case .liveUI(_, let isSVG, let title, let source, let closed):
                    if !closed && isStreaming {
                        StreamingVisualPlaceholder(label: "Crafting interactive view…", lineCount: source.components(separatedBy: "\n").count)
                    } else {
                        InlineWebArtifactCard(isSVG: isSVG, title: title, source: source) {
                            onOpenArtifact?(CanvasArtifact(
                                title: title,
                                subtitle: isSVG ? "Vector graphic" : "Interactive display",
                                kind: isSVG ? .svg : .html,
                                content: source,
                                language: isSVG ? "svg" : "html"
                            ))
                        }
                    }

                case .code(_, let language, let content):
                    EnhancedCodeSlabView(language: language, code: content) {
                        onOpenArtifact?(CanvasArtifact(
                            title: language.isEmpty ? "Code Artifact" : "\(language.uppercased()) Artifact",
                            subtitle: "\(content.components(separatedBy: "\n").count) lines",
                            kind: .code,
                            content: content,
                            language: language
                        ))
                    }
                }
            }
        }
    }

    // MARK: - Block Views
    @ViewBuilder
    private func headingView(level: Int, title: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if level <= 2 {
                Text(attributedInline(title))
                    .font(KORATheme.serif(level == 1 ? 23 : 18.5, weight: .regular))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .textSelection(.enabled)
            } else {
                Text(attributedInline(title))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .textSelection(.enabled)
            }
            if level == 1 {
                WoodGrainStrip(height: 2.5)
                    .frame(width: 56)
            } else if level == 2 {
                Rectangle()
                    .fill(KORATheme.hairline)
                    .frame(height: 1)
            }
        }
        .padding(.top, level == 1 ? 8 : 6)
    }

    private func inlineTextView(_ raw: String) -> some View {
        Text(attributedInline(raw))
            .font(.system(size: 14, weight: .regular))
            .lineSpacing(5.2)
            .foregroundStyle(KORATheme.inkPrimary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func calloutBoxView(kind: CalloutKind, body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(kind.color.opacity(0.14))
                    .frame(width: 28, height: 28)
                Image(systemName: kind.symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(kind.color)
            }
            .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                Text(kind.label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(kind.color)
                inlineTextView(body)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(kind.surfaceFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(kind.color.opacity(0.16), lineWidth: 1)
        )
    }

    private func attributedInline(_ raw: String) -> AttributedString {
        if let parsed = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return parsed
        }
        return AttributedString(raw)
    }

    // MARK: - Block-Level Markdown Parser
    private func parseBlocks(_ raw: String) -> [Block] {
        let lines = raw.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var blocks: [Block] = []
        var i = 0
        var nextId = 0

        func bumpId() -> Int { defer { nextId += 1 }; return nextId }

        while i < lines.count {
            let line = lines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                i += 1
                continue
            }

            // 0. Inline [[OPEN_FILE:/path/to/file]] directive
            if trimmed.hasPrefix("[[OPEN_FILE:") && trimmed.hasSuffix("]]") {
                let inner = String(trimmed.dropFirst(12).dropLast(2)).trimmingCharacters(in: .whitespaces)
                if !inner.isEmpty {
                    blocks.append(.filePill(id: bumpId(), path: (inner as NSString).expandingTildeInPath))
                }
                i += 1
                continue
            }

            // 1. Fenced code / mermaid / kora-ui / html / svg
            if trimmed.hasPrefix("```") {
                let fenceMeta = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                let metaParts = fenceMeta.split(separator: " ", maxSplits: 1)
                let lang = (metaParts.first.map(String.init) ?? "").lowercased()
                let customTitle = metaParts.count > 1 ? String(metaParts[1]).trimmingCharacters(in: .whitespaces) : ""

                i += 1
                var codeLines: [String] = []
                var closed = false
                while i < lines.count {
                    if lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                        closed = true
                        i += 1
                        break
                    }
                    codeLines.append(lines[i])
                    i += 1
                }
                let content = codeLines.joined(separator: "\n")

                if lang == "mermaid" || lang == "diagram" || lang == "mmd" || lang == "flowchart" || ((lang.isEmpty || lang == "text" || lang == "txt") && looksLikeMermaid(content)) {
                    blocks.append(.diagram(id: bumpId(), source: content, closed: closed))
                } else if lang == "svg" {
                    blocks.append(.liveUI(id: bumpId(), isSVG: true, title: customTitle.isEmpty ? "Vector Graphic" : customTitle, source: content, closed: closed))
                } else if (lang == "table" || lang == "markdown" || lang == "md" || lang == "text" || lang.isEmpty),
                          let parsedTable = parsePureMarkdownTable(content) {
                    blocks.append(.table(id: bumpId(), headers: parsedTable.headers, rows: parsedTable.rows, raw: content))
                } else if lang == "sable-ui" || lang == "kora-ui" || lang == "widget" || lang == "ui" || (lang == "html" && (content.contains("<") && content.count > 35)) {
                    let resolvedTitle = customTitle.isEmpty ? extractHTMLTitle(content) ?? "Custom Display" : customTitle
                    blocks.append(.liveUI(id: bumpId(), isSVG: false, title: resolvedTitle, source: content, closed: closed))
                } else {
                    blocks.append(.code(id: bumpId(), language: lang, content: content))
                }
                continue
            }

            // 2. Horizontal Rule
            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                blocks.append(.divider(id: bumpId()))
                i += 1
                continue
            }

            // 3. Headings (#, ##, ###)
            if trimmed.hasPrefix("#") {
                let hashes = trimmed.prefix { $0 == "#" }.count
                if hashes >= 1 && hashes <= 4 {
                    let rest = trimmed.dropFirst(hashes)
                    if rest.first == " " {
                        let title = rest.trimmingCharacters(in: .whitespaces)
                        blocks.append(.heading(id: bumpId(), level: min(hashes, 3), text: title))
                        i += 1
                        continue
                    }
                }
            }

            // 4. Callouts & Blockquotes (> ...)
            if trimmed.hasPrefix(">") {
                var quoteLines: [String] = []
                while i < lines.count {
                    let qt = lines[i].trimmingCharacters(in: .whitespaces)
                    if qt.hasPrefix(">") {
                        var content = String(qt.dropFirst())
                        if content.hasPrefix(" ") { content = String(content.dropFirst()) }
                        quoteLines.append(content)
                        i += 1
                    } else {
                        break
                    }
                }
                var kind: CalloutKind = .quote
                if let first = quoteLines.first {
                    let upper = first.uppercased()
                    let tagMap: [(String, CalloutKind)] = [
                        ("[!NOTE]", .note),
                        ("[!TIP]", .tip),
                        ("[!IMPORTANT]", .important),
                        ("[!WARNING]", .warning),
                        ("[!CAUTION]", .caution),
                    ]
                    for (tag, k) in tagMap {
                        if upper.hasPrefix(tag) {
                            kind = k
                            let remainder = String(first.dropFirst(tag.count)).trimmingCharacters(in: .whitespaces)
                            quoteLines.removeFirst()
                            if !remainder.isEmpty { quoteLines.insert(remainder, at: 0) }
                            break
                        }
                    }
                }
                blocks.append(.callout(id: bumpId(), kind: kind, body: quoteLines.joined(separator: "\n")))
                continue
            }

            // 4.5. Raw HTML <table>...</table> block emitted inline by local models
            if trimmed.lowercased().hasPrefix("<table") {
                let rawStart = i
                var htmlLines: [String] = []
                while i < lines.count {
                    htmlLines.append(lines[i])
                    if lines[i].lowercased().contains("</table>") {
                        i += 1
                        break
                    }
                    i += 1
                }
                let rawHTML = htmlLines.joined(separator: "\n")
                if let parsed = parseHTMLTable(rawHTML) {
                    blocks.append(.table(id: bumpId(), headers: parsed.headers, rows: parsed.rows, raw: parsed.markdown))
                } else {
                    blocks.append(.liveUI(id: bumpId(), isSVG: false, title: "Table", source: rawHTML, closed: true))
                }
                _ = rawStart
                continue
            }

            // 5. Markdown Table (| a | b | followed by | --- | --- |, allowing optional blank line before separator)
            if trimmed.contains("|"), let sepIdx = tableSeparatorIndex(after: i, in: lines) {
                let rawStart = i
                let headers = splitTableRow(trimmed)
                i = sepIdx + 1
                var rows: [[String]] = []
                while i < lines.count {
                    let rt = lines[i].trimmingCharacters(in: .whitespaces)
                    if rt.isEmpty || !rt.contains("|") { break }
                    if isTableSeparator(rt) {
                        i += 1
                        continue
                    }
                    let cells = splitTableRow(rt)
                    if !cells.isEmpty {
                        rows.append(cells)
                    }
                    i += 1
                }
                if !headers.isEmpty {
                    let rawTable = lines[rawStart..<i].joined(separator: "\n")
                    blocks.append(.table(id: bumpId(), headers: headers, rows: rows, raw: rawTable))
                    continue
                }
            }

            // 6. Lists (Bulleted, Checklists, or Numbered)
            if isUnorderedListLine(trimmed) || isOrderedListLine(trimmed) {
                let ordered = isOrderedListLine(trimmed)
                var items: [ListItem] = []
                var itemIdx = 1
                while i < lines.count {
                    let lt = lines[i].trimmingCharacters(in: .whitespaces)
                    if ordered && isOrderedListLine(lt) {
                        if let dot = lt.firstIndex(of: ".") {
                            let numStr = String(lt[..<dot])
                            let body = String(lt[lt.index(after: dot)...]).trimmingCharacters(in: .whitespaces)
                            let formattedIdx = (Int(numStr).map { String(format: "%02d", $0) }) ?? numStr
                            items.append(ListItem(id: itemIdx, indexLabel: formattedIdx, text: body, checked: nil))
                            itemIdx += 1
                            i += 1
                            continue
                        }
                    } else if !ordered && isUnorderedListLine(lt) {
                        var body = String(lt.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                        var checked: Bool? = nil
                        if body.hasPrefix("[x] ") || body.hasPrefix("[X] ") {
                            checked = true
                            body = String(body.dropFirst(4))
                        } else if body.hasPrefix("[ ] ") {
                            checked = false
                            body = String(body.dropFirst(4))
                        }
                        items.append(ListItem(id: itemIdx, indexLabel: "•", text: body, checked: checked))
                        itemIdx += 1
                        i += 1
                        continue
                    }
                    break
                }
                blocks.append(.list(id: bumpId(), ordered: ordered, items: items))
                continue
            }

            // 7. Standard Paragraph
            var paraLines: [String] = []
            while i < lines.count {
                let pt = lines[i].trimmingCharacters(in: .whitespaces)
                if pt.isEmpty || pt.hasPrefix("```") || pt.hasPrefix("#") || pt.hasPrefix(">")
                    || pt.hasPrefix("[[OPEN_FILE:")
                    || pt.lowercased().hasPrefix("<table")
                    || pt == "---" || pt == "***"
                    || isUnorderedListLine(pt) || isOrderedListLine(pt)
                    || (pt.contains("|") && tableSeparatorIndex(after: i, in: lines) != nil) {
                    break
                }
                paraLines.append(lines[i])
                i += 1
            }
            if !paraLines.isEmpty {
                blocks.append(.paragraph(id: bumpId(), text: paraLines.joined(separator: "\n")))
            } else {
                blocks.append(.paragraph(id: bumpId(), text: lines[i]))
                i += 1
            }
        }

        return blocks
    }

    private func extractHTMLTitle(_ html: String) -> String? {
        guard let start = html.range(of: "<title>", options: .caseInsensitive),
              let end = html.range(of: "</title>", options: .caseInsensitive, range: start.upperBound..<html.endIndex) else {
            return nil
        }
        let t = String(html[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : String(t.prefix(40))
    }

    private func looksLikeMermaid(_ content: String) -> Bool {
        let firstLine = content
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first(where: { !$0.isEmpty && !$0.hasPrefix("%%") }) ?? ""
        let lower = firstLine.lowercased()
        let starters = [
            "flowchart ", "flowchart\n", "graph ", "sequencediagram", "classdiagram",
            "statediagram", "erdiagram", "gantt", "pie", "mindmap", "timeline",
            "gitgraph", "journey", "quadrantchart", "xychart-beta", "c4context", "sankey-beta"
        ]
        return starters.contains { lower.hasPrefix($0) || lower == $0.trimmingCharacters(in: .whitespaces) }
    }

    private func tableSeparatorIndex(after headerIndex: Int, in lines: [String]) -> Int? {
        if headerIndex + 1 < lines.count && isTableSeparator(lines[headerIndex + 1]) {
            return headerIndex + 1
        }
        // Tolerate a single blank line between header and separator (emitted by some local LLMs)
        if headerIndex + 2 < lines.count,
           lines[headerIndex + 1].trimmingCharacters(in: .whitespaces).isEmpty,
           isTableSeparator(lines[headerIndex + 2]) {
            return headerIndex + 2
        }
        return nil
    }

    private func parsePureMarkdownTable(_ content: String) -> (headers: [String], rows: [[String]])? {
        let lines = content.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard lines.count >= 2, lines[0].contains("|"), isTableSeparator(lines[1]) else { return nil }
        let headers = splitTableRow(lines[0])
        guard !headers.isEmpty else { return nil }
        var rows: [[String]] = []
        for idx in 2..<lines.count {
            let ln = lines[idx]
            if isTableSeparator(ln) { continue }
            guard ln.contains("|") else { return nil }
            rows.append(splitTableRow(ln))
        }
        return (headers, rows)
    }

    private func parseHTMLTable(_ html: String) -> (headers: [String], rows: [[String]], markdown: String)? {
        guard let trRegex = try? NSRegularExpression(pattern: #"<tr\b[^>]*>([\s\S]*?)</tr>"#, options: [.caseInsensitive]),
              let cellRegex = try? NSRegularExpression(pattern: #"<(th|td)\b[^>]*>([\s\S]*?)</\1>"#, options: [.caseInsensitive]),
              let tagStripRegex = try? NSRegularExpression(pattern: #"<[^>]+>"#, options: []) else {
            return nil
        }

        let nsHTML = html as NSString
        let trMatches = trRegex.matches(in: html, range: NSRange(location: 0, length: nsHTML.length))
        guard !trMatches.isEmpty else { return nil }

        func cleanCell(_ raw: String) -> String {
            let noBr = raw.replacingOccurrences(of: #"<br\s*/?>"#, with: " ", options: .regularExpression)
            let stripped = tagStripRegex.stringByReplacingMatches(
                in: noBr,
                range: NSRange(location: 0, length: (noBr as NSString).length),
                withTemplate: ""
            )
            return stripped
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&nbsp;", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var headers: [String] = []
        var rows: [[String]] = []
        for (idx, trMatch) in trMatches.enumerated() {
            let rowInner = nsHTML.substring(with: trMatch.range(at: 1))
            let nsRow = rowInner as NSString
            let cells = cellRegex.matches(in: rowInner, range: NSRange(location: 0, length: nsRow.length))
            guard !cells.isEmpty else { continue }
            let isHeaderRow = idx == 0 || nsRow.substring(with: cells[0].range(at: 1)).lowercased() == "th"
            let vals = cells.map { cleanCell(nsRow.substring(with: $0.range(at: 2))) }
            if headers.isEmpty && isHeaderRow {
                headers = vals
            } else {
                rows.append(vals)
            }
        }
        guard !headers.isEmpty else { return nil }
        let headerLine = "| " + headers.joined(separator: " | ") + " |"
        let sepLine = "| " + headers.map { _ in "---" }.joined(separator: " | ") + " |"
        let bodyLines = rows.map { r in
            let padded = (0..<headers.count).map { $0 < r.count ? r[$0] : "" }
            return "| " + padded.joined(separator: " | ") + " |"
        }
        let md = ([headerLine, sepLine] + bodyLines).joined(separator: "\n")
        return (headers, rows, md)
    }

    private func isTableSeparator(_ line: String) -> Bool {
        let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let dashChars = CharacterSet(charactersIn: "-–—─═")
        let hasDash = t.unicodeScalars.contains { dashChars.contains($0) }
        let hasDivider = t.contains("|") || t.contains("+") || t.contains("┼")
        guard hasDash && hasDivider else { return false }
        let allowed = CharacterSet(charactersIn: "|+-: \t–—─═┼├┤┬┴")
        return t.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    private func splitTableRow(_ line: String) -> [String] {
        var s = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("|") { s.removeFirst() }
        if s.hasSuffix("|") && !s.hasSuffix("\\|") { s.removeLast() }
        let placeholder = "\u{0007}"
        let protected = s.replacingOccurrences(of: "\\|", with: placeholder)
        return protected
            .components(separatedBy: "|")
            .map { $0.replacingOccurrences(of: placeholder, with: "|").trimmingCharacters(in: .whitespaces) }
    }

    private func isUnorderedListLine(_ trimmed: String) -> Bool {
        trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("• ")
    }

    private func isOrderedListLine(_ trimmed: String) -> Bool {
        guard let dot = trimmed.firstIndex(of: ".") else { return false }
        let prefix = trimmed[..<dot]
        guard !prefix.isEmpty && prefix.count <= 3 && prefix.allSatisfy(\.isNumber) else { return false }
        let after = trimmed.index(after: dot)
        return after < trimmed.endIndex && trimmed[after] == " "
    }
}

// MARK: - Live Streaming Placeholder while AI Codes a Custom Display or Diagram
private struct StreamingVisualPlaceholder: View {
    let label: String
    let lineCount: Int

    var body: some View {
        HStack(spacing: 12) {
            TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 6)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                Text("Writing \(max(1, lineCount)) lines — will appear live once ready")
                    .font(.system(size: 11))
                    .foregroundStyle(KORATheme.inkMuted)
            }
            Spacer()
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(KORATheme.tileOak.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
    }
}

// MARK: - Rich Structured Data Table Card (Cross-macOS Deterministic Column Layout)
struct RichTableCard: View {
    let headers: [String]
    let rows: [[String]]
    let rawMarkdown: String
    var onExpand: (() -> Void)? = nil

    @State private var copied = false

    private var columnWidths: [CGFloat] {
        let count = max(1, headers.count)
        return (0..<count).map { cIdx in
            let headerLen = cIdx < headers.count ? stripMarkdownLength(headers[cIdx]) : 6
            let maxRowLen = rows.reduce(0) { acc, row in
                guard cIdx < row.count else { return acc }
                return max(acc, stripMarkdownLength(row[cIdx]))
            }
            let chars = max(headerLen, maxRowLen)
            let est = CGFloat(chars) * 7.6 + 32
            return min(280, max(116, est))
        }
    }

    private func stripMarkdownLength(_ raw: String) -> Int {
        raw.replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "`", with: "")
            .count
    }

    private func attributedCell(_ raw: String) -> AttributedString {
        if let parsed = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return parsed
        }
        return AttributedString(raw)
    }

    var body: some View {
        let widths = columnWidths
        let totalTableWidth = widths.reduce(0, +)

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "tablecells")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KORATheme.oakDeep)
                Text("Table · \(rows.count) row\(rows.count == 1 ? "" : "s")")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkSecondary)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(rawMarkdown, forType: .string)
                    withAnimation(KORATheme.springSnappy) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        withAnimation(KORATheme.springSnappy) { copied = false }
                    }
                } label: {
                    Text(copied ? "Copied" : "Copy")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(copied ? KORATheme.statusEmerald : KORATheme.inkSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(KORATheme.graphite))
                }
                .buttonStyle(.plain)

                if let onExpand {
                    Button(action: onExpand) {
                        Text("Open view ↗")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(KORATheme.plasterTint)

            Divider().overlay(KORATheme.hairline)

            ScrollView(.horizontal, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    // Header Row
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(Array(headers.enumerated()), id: \.offset) { cIdx, h in
                            Text(attributedCell(h))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(KORATheme.espresso)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(width: widths[cIdx], alignment: .leading)
                        }
                    }
                    .frame(minWidth: totalTableWidth, alignment: .leading)
                    .background(KORATheme.tileOak.opacity(0.36))

                    Divider().overlay(KORATheme.hairline)

                    // Data Rows
                    ForEach(Array(rows.enumerated()), id: \.offset) { rIdx, row in
                        HStack(alignment: .top, spacing: 0) {
                            ForEach(0..<headers.count, id: \.self) { cIdx in
                                let cell = cIdx < row.count ? row[cIdx] : ""
                                Text(attributedCell(cell))
                                    .font(.system(size: 12.5, weight: cIdx == 0 ? .medium : .regular))
                                    .foregroundStyle(cIdx == 0 ? KORATheme.inkPrimary : KORATheme.inkSecondary)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .frame(width: widths[cIdx], alignment: .leading)
                            }
                        }
                        .frame(minWidth: totalTableWidth, alignment: .leading)
                        .background(rIdx % 2 == 0 ? KORATheme.graphite : KORATheme.plasterTint.opacity(0.55))

                        if rIdx < rows.count - 1 {
                            Divider().overlay(KORATheme.hairline.opacity(0.65))
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .background(KORATheme.graphite)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
        )
    }
}

// MARK: - Enhanced Code Slab with Line Numbers & Viewer Launch
struct EnhancedCodeSlabView: View {
    let language: String
    let code: String
    var onOpenInViewer: (() -> Void)? = nil

    @State private var copied = false

    private var lines: [String] {
        code.components(separatedBy: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Circle().fill(KORATheme.oakWarm).frame(width: 6, height: 6)
                Text(language.isEmpty ? "Code" : language.capitalized)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                Text("· \(lines.count) lines")
                    .font(.system(size: 11))
                    .foregroundStyle(KORATheme.inkMuted)
                Spacer()

                if let onOpenInViewer {
                    Button(action: onOpenInViewer) {
                        Text("Open view ↗")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    withAnimation(KORATheme.springSnappy) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        withAnimation(KORATheme.springSnappy) { copied = false }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 10))
                        Text(copied ? "Copied" : "Copy")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(copied ? KORATheme.statusEmerald : KORATheme.inkSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(KORATheme.graphite))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(KORATheme.plasterTint)

            Divider().overlay(KORATheme.hairline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .trailing, spacing: 3) {
                        ForEach(1...max(1, lines.count), id: \.self) { n in
                            Text("\(n)")
                                .font(KORATheme.codeFont(11))
                                .foregroundStyle(KORATheme.inkMuted.opacity(0.6))
                        }
                    }
                    Text(code)
                        .font(KORATheme.codeFont(12))
                        .lineSpacing(3)
                        .foregroundStyle(KORATheme.inkPrimary)
                        .textSelection(.enabled)
                }
                .padding(14)
            }
        }
        .background(KORATheme.void.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
        )
    }
}

// MARK: - Inline Offline Mermaid Diagram Card
struct InlineDiagramCard: View {
    let mermaidSource: String
    var onOpenInViewer: (() -> Void)? = nil
    @State private var showSource = false
    @State private var diagramHeight: CGFloat = 290

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Circle().fill(KORATheme.oakDeep).frame(width: 6, height: 6)
                Text("Diagram")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                Spacer()
                Button(showSource ? "Preview" : "Source") {
                    withAnimation(KORATheme.springSnappy) { showSource.toggle() }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(KORATheme.inkSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(KORATheme.graphite))
                .buttonStyle(.plain)

                if let onOpenInViewer {
                    Button(action: onOpenInViewer) {
                        Text("Expand ↗")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(KORATheme.plasterTint)

            Divider().overlay(KORATheme.hairline)

            if showSource {
                Text(mermaidSource)
                    .font(KORATheme.codeFont(11))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .textSelection(.enabled)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KORATheme.graphite)
            } else {
                OfflineMermaidWebView(source: mermaidSource) { h in
                    let clamped = max(180, min(560, h + 16))
                    if abs(clamped - diagramHeight) > 10 {
                        withAnimation(KORATheme.springFluid) {
                            diagramHeight = clamped
                        }
                    }
                }
                .frame(height: diagramHeight)
                .background(KORATheme.graphite)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
        )
    }
}

// MARK: - Inline Auto-Sized Custom Coded Generative UI Card
struct InlineWebArtifactCard: View {
    let isSVG: Bool
    var title: String = "Custom Display"
    let source: String
    var onOpenInViewer: (() -> Void)? = nil
    @State private var showSource = false
    @State private var contentHeight: CGFloat = 280

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .lineLimit(1)
                Spacer()
                Button(showSource ? "Preview" : "Code") {
                    withAnimation(KORATheme.springSnappy) { showSource.toggle() }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(KORATheme.inkSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(KORATheme.graphite))
                .buttonStyle(.plain)

                if let onOpenInViewer {
                    Button(action: onOpenInViewer) {
                        Text("Open view ↗")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(KORATheme.plasterTint)

            Divider().overlay(KORATheme.hairline)

            if showSource {
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(source)
                        .font(KORATheme.mono(11))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .textSelection(.enabled)
                        .padding(12)
                }
                .frame(maxHeight: 280)
                .background(KORATheme.void)
            } else {
                SandboxedArtifactWebView(
                    html: isSVG ? wrapSVG(source) : SableWebThemes.wrapHTML(source, includeResizeBridge: true),
                    injectMermaid: source.lowercased().contains("mermaid"),
                    onMeasuredHeight: { h in
                        let clamped = max(140, min(520, h))
                        if abs(clamped - contentHeight) > 8 {
                            withAnimation(KORATheme.springFluid) {
                                contentHeight = clamped
                            }
                        }
                    }
                )
                .frame(height: contentHeight)
                .background(KORATheme.void)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(KORATheme.hairlineStrong, lineWidth: 1)
        )
    }

    private func wrapSVG(_ svg: String) -> String {
        """
        <!doctype html><html><head><style>
        html,body{margin:0;padding:18px;background:#FAF8F4;color:#231F1B;display:flex;align-items:center;justify-content:center;box-sizing:border-box;}
        svg{max-width:100%;height:auto;}
        </style></head><body>\(svg)</body></html>
        """
    }
}

// MARK: - Shared Wood-on-Concrete HTML Theme & Bundled Offline Mermaid Loader
enum SableWebThemes {
    static let bundledMermaidJS: String? = {
        let fm = FileManager.default
        var candidates: [URL] = []
        if let res = Bundle.main.url(forResource: "mermaid.min", withExtension: "js") {
            candidates.append(res)
        }
        if let resDir = Bundle.main.resourceURL {
            candidates.append(resDir.appendingPathComponent("mermaid.min.js"))
        }
        candidates.append(
            Bundle.main.bundleURL
                .deletingLastPathComponent()
                .appendingPathComponent("assets/mermaid.min.js")
        )
        candidates.append(
            URL(fileURLWithPath: fm.currentDirectoryPath)
                .appendingPathComponent("assets/mermaid.min.js")
        )
        for url in candidates where fm.fileExists(atPath: url.path) {
            if let js = try? String(contentsOf: url, encoding: .utf8), !js.isEmpty {
                return js
            }
        }
        return nil
    }()

    static func wrapHTML(_ raw: String, includeResizeBridge: Bool = true) -> String {
        let sableBaseCSS = """
        <style id="__sable_base">
        :root {
          --sable-bg: #FAF8F4;
          --sable-concrete: #F1EDE6;
          --sable-surface: #FFFFFF;
          --sable-oak: #9E734B;
          --sable-oak-soft: #E8E1D5;
          --sable-walnut: #3E2D20;
          --sable-sage: #557C64;
          --sable-border: rgba(35,31,27,0.10);
          --sable-ink: #231F1B;
          --sable-muted: #655C52;
        }
        * { box-sizing: border-box; }
        html, body {
          margin: 0; padding: 16px;
          background: var(--sable-bg);
          color: var(--sable-ink);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        table {
          width: 100%;
          border-collapse: collapse;
          background: var(--sable-surface);
          border-radius: 12px;
          overflow: hidden;
          border: 1px solid var(--sable-border);
          font-size: 13px;
        }
        th {
          background: #EFE7DB;
          color: var(--sable-walnut);
          text-align: left;
          font-weight: 600;
          padding: 10px 13px;
          border-bottom: 1px solid var(--sable-border);
        }
        td {
          padding: 9px 13px;
          border-bottom: 1px solid rgba(35,31,27,0.06);
          vertical-align: top;
        }
        tr:nth-child(even) td { background: #FAF8F4; }
        tr:last-child td { border-bottom: none; }
        svg { max-width: 100%; height: auto; }
        </style>
        """
        let resizeScript = includeResizeBridge ? """
        <script>
        (function(){
          function report(){
            var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
            if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.koraHeight) {
              window.webkit.messageHandlers.koraHeight.postMessage(h);
            }
          }
          window.addEventListener('load', function(){ setTimeout(report, 60); setTimeout(report, 260); });
          if (typeof ResizeObserver !== 'undefined') {
            new ResizeObserver(report).observe(document.body);
          }
        })();
        </script>
        """ : ""

        if raw.lowercased().contains("<html") {
            var out = raw
            if let headClose = out.range(of: "</head>", options: .caseInsensitive) {
                out.insert(contentsOf: sableBaseCSS, at: headClose.lowerBound)
            }
            if !resizeScript.isEmpty {
                if let bodyClose = out.range(of: "</body>", options: .caseInsensitive) {
                    out.insert(contentsOf: resizeScript, at: bodyClose.lowerBound)
                } else {
                    out += resizeScript
                }
            }
            return out
        }
        return "<!doctype html><html><head><meta charset=\"utf-8\">\(sableBaseCSS)</head><body>\(raw)\(resizeScript)</body></html>"
    }
}

// MARK: - Offline Mermaid WKWebView (Direct WKUserScript Injection — Works 100% Offline on Every Mac!)
struct OfflineMermaidWebView: NSViewRepresentable {
    let source: String
    var onMeasuredHeight: ((CGFloat) -> Void)? = nil

    func makeNSView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(context.coordinator, name: "sableDiagramHeight")
        // Inject bundled mermaid.min.js directly via WKUserScript — zero file:// origin/sandbox blocks on any Mac!
        if let mermaidJS = SableWebThemes.bundledMermaidJS {
            let userScript = WKUserScript(source: mermaidJS, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            cfg.userContentController.addUserScript(userScript)
        }
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.setValue(false, forKey: "drawsBackground")
        loadDiagram(into: web)
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {
        context.coordinator.onMeasuredHeight = onMeasuredHeight
        if context.coordinator.lastSource != source {
            context.coordinator.lastSource = source
            loadDiagram(into: web)
        }
    }

    static func dismantleNSView(_ nsView: WKWebView, coordinator: Coordinator) {
        nsView.configuration.userContentController.removeScriptMessageHandler(forName: "sableDiagramHeight")
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(lastSource: source, onMeasuredHeight: onMeasuredHeight)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var lastSource: String
        var onMeasuredHeight: ((CGFloat) -> Void)?

        init(lastSource: String, onMeasuredHeight: ((CGFloat) -> Void)?) {
            self.lastSource = lastSource
            self.onMeasuredHeight = onMeasuredHeight
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "sableDiagramHeight", let num = message.body as? NSNumber else { return }
            let h = CGFloat(num.doubleValue)
            DispatchQueue.main.async { [weak self] in
                self?.onMeasuredHeight?(h)
            }
        }
    }

    private func loadDiagram(into web: WKWebView) {
        let jsonData = (try? JSONSerialization.data(withJSONObject: [source])) ?? Data("[\"\"]".utf8)
        let jsonArrayLiteral = String(data: jsonData, encoding: .utf8) ?? "[\"\"]"

        let html = """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8" />
        <style>
          * { box-sizing: border-box; }
          html, body {
            margin: 0; padding: 18px;
            background: #FAF8F4;
            color: #231F1B;
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
            display: flex; align-items: center; justify-content: center;
            min-height: 160px;
            overflow: auto;
          }
          #diagram { width: 100%; display: flex; justify-content: center; align-items: center; }
          #diagram svg { max-width: 100%; height: auto; display: block; }
          .err {
            width: 100%;
            font-family: ui-monospace, SFMono-Regular, monospace;
            font-size: 11.5px;
            line-height: 1.5;
            color: #655C52;
            background: #F1EDE6;
            white-space: pre-wrap;
            padding: 14px;
            border: 1px solid rgba(35,31,27,0.12);
            border-radius: 10px;
          }
          .err-title {
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
            font-size: 12px;
            font-weight: 600;
            color: #3E2D20;
            margin-bottom: 6px;
          }
        </style>
        </head>
        <body>
        <div id="diagram"></div>
        <script>
        (async function() {
          const raw = (\(jsonArrayLiteral))[0] || '';
          const container = document.getElementById('diagram');

          function reportHeight() {
            const rect = container.getBoundingClientRect();
            const h = Math.max(rect.height + 36, document.body.scrollHeight, 180);
            if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.sableDiagramHeight) {
              window.webkit.messageHandlers.sableDiagramHeight.postMessage(h);
            }
          }

          function cleanPass1(src) {
            let s = src.replace(/\\r\\n/g, '\\n').trim();
            s = s.replace(/^```(?:mermaid|diagram|mmd)?\\s*/i, '').replace(/```\\s*$/i, '').trim();
            if (/^mermaid\\s*$/im.test(s.split('\\n')[0] || '')) {
              s = s.split('\\n').slice(1).join('\\n').trim();
            }
            s = s.replace(/[\\u201C\\u201D]/g, '"').replace(/[\\u2018\\u2019]/g, "'");
            s = s.replace(/\\u2192|\\u2794|\\u21D2/g, '-->');
            s = s.replace(/<br\\s*\\/?>/gi, '<br/>');
            return s;
          }

          function cleanPass2(src) {
            // Auto-quote unquoted node labels containing parentheses, slashes, colons, or ampersands
            return src.split('\\n').map(function(line) {
              const t = line.trim();
              if (!t || t.startsWith('%%') || /^(flowchart|graph|subgraph|end|style|classDef|class|linkStyle|direction)\\b/i.test(t)) {
                return line;
              }
              return line.replace(/([A-Za-z0-9_]+)\\[([^\\]"\\n]+)\\]/g, function(m, id, label) {
                if (/[():,&\\/]/.test(label)) {
                  return id + '["' + label.replace(/"/g, "'").trim() + '"]';
                }
                return m;
              });
            }).join('\\n');
          }

          if (typeof mermaid === 'undefined') {
            container.innerHTML = '<div class="err"><div class="err-title">Diagram source</div>' + raw.replace(/</g, '&lt;') + '</div>';
            reportHeight();
            return;
          }

          mermaid.initialize({
            startOnLoad: false,
            theme: 'base',
            securityLevel: 'loose',
            suppressErrorRendering: true,
            themeVariables: {
              darkMode: false,
              background: '#FAF8F4',
              primaryColor: '#F1EDE6',
              primaryTextColor: '#231F1B',
              primaryBorderColor: '#C5B6A2',
              lineColor: '#9E734B',
              secondaryColor: '#EAE1D3',
              tertiaryColor: '#FAF8F4',
              edgeLabelBackground: '#FAF8F4',
              clusterBkg: '#F4F0E8',
              clusterBorder: '#D2C5B3',
              fontFamily: '-apple-system, BlinkMacSystemFont, SF Pro Text, sans-serif',
              fontSize: '13px'
            }
          });

          const pass1 = cleanPass1(raw);
          const attempts = [pass1, cleanPass2(pass1)];
          let rendered = false;

          for (let idx = 0; idx < attempts.length; idx++) {
            try {
              const res = await mermaid.render('sable_mmd_' + Date.now() + '_' + idx, attempts[idx]);
              container.innerHTML = res.svg;
              if (res.bindFunctions) { res.bindFunctions(container); }
              rendered = true;
              break;
            } catch (e) {
              // Try next sanitizer pass
            }
          }

          if (!rendered) {
            container.innerHTML = '<div class="err"><div class="err-title">Diagram source</div>' + raw.replace(/</g, '&lt;') + '</div>';
          }
          setTimeout(reportHeight, 50);
          setTimeout(reportHeight, 220);
        })();
        </script>
        </body>
        </html>
        """
        web.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - Live HTML/SVG Sandboxed Artifact WKWebView with Auto-Height Bridge
struct SandboxedArtifactWebView: NSViewRepresentable {
    let html: String
    var injectMermaid: Bool = false
    var onMeasuredHeight: ((CGFloat) -> Void)? = nil

    func makeNSView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(context.coordinator, name: "koraHeight")
        if injectMermaid, let mermaidJS = SableWebThemes.bundledMermaidJS {
            let userScript = WKUserScript(source: mermaidJS, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            cfg.userContentController.addUserScript(userScript)
        }
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.setValue(false, forKey: "drawsBackground")
        web.loadHTMLString(html, baseURL: nil)
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {
        context.coordinator.onMeasuredHeight = onMeasuredHeight
        if context.coordinator.lastHTML != html {
            context.coordinator.lastHTML = html
            web.loadHTMLString(html, baseURL: nil)
        }
    }

    static func dismantleNSView(_ nsView: WKWebView, coordinator: Coordinator) {
        nsView.configuration.userContentController.removeScriptMessageHandler(forName: "koraHeight")
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(lastHTML: html, onMeasuredHeight: onMeasuredHeight)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var lastHTML: String
        var onMeasuredHeight: ((CGFloat) -> Void)?

        init(lastHTML: String, onMeasuredHeight: ((CGFloat) -> Void)?) {
            self.lastHTML = lastHTML
            self.onMeasuredHeight = onMeasuredHeight
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "koraHeight", let num = message.body as? NSNumber else { return }
            let h = CGFloat(num.doubleValue)
            DispatchQueue.main.async { [weak self] in
                self?.onMeasuredHeight?(h)
            }
        }
    }
}

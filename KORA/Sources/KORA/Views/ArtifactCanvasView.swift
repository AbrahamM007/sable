import AppKit
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Claude / ChatGPT-Style Slide-Over Artifact & Native File Viewer Pane
struct ArtifactCanvasView: View {
    @Environment(AppState.self) private var state
    @State private var showSourceMode: Bool = false
    @State private var copied: Bool = false

    var body: some View {
        if let artifact = state.activeCanvasArtifact {
            VStack(spacing: 0) {
                viewerHeader(artifact: artifact)
                Divider().overlay(KORATheme.hairline)

                if state.canvasArtifacts.count > 1 {
                    artifactTabStrip(activeId: artifact.id)
                    Divider().overlay(KORATheme.hairline)
                }

                // Main Viewer Body
                viewerContent(artifact: artifact)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KORATheme.void)
            }
            .background(KORATheme.obsidian.opacity(0.95))
        }
    }

    private func viewerHeader(artifact: CanvasArtifact) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    TelemetryLED(color: badgeColor(artifact.kind), size: 5)
                    Text(artifact.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1)
                }
                Text(artifact.subtitle)
                    .font(KORATheme.mono(9.5))
                    .foregroundStyle(KORATheme.inkMuted)
                    .lineLimit(1)
            }

            Spacer()

            if supportsPreviewToggle(artifact.kind) {
                HStack(spacing: 2) {
                    togglePill("PREVIEW", active: !showSourceMode) { showSourceMode = false }
                    togglePill("SOURCE", active: showSourceMode) { showSourceMode = true }
                }
                .padding(2)
                .background(KORATheme.void)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(KORATheme.hairline, lineWidth: 1))
            }

            if !artifact.content.isEmpty {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(artifact.content, forType: .string)
                    withAnimation(KORATheme.springSnappy) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        withAnimation(KORATheme.springSnappy) { copied = false }
                    }
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11))
                        .foregroundStyle(copied ? KORATheme.statusEmerald : KORATheme.inkSecondary)
                        .frame(width: 26, height: 26)
                        .background(KORATheme.titanium.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Copy contents")
            }

            if let path = artifact.filePath {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .frame(width: 26, height: 26)
                        .background(KORATheme.titanium.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Reveal in Finder")

                Button {
                    NSWorkspace.shared.open(URL(fileURLWithPath: path))
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .frame(width: 26, height: 26)
                        .background(KORATheme.titanium.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Open in default macOS app")
            } else if !artifact.content.isEmpty {
                Button {
                    saveArtifactToDisk(artifact)
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .frame(width: 26, height: 26)
                        .background(KORATheme.titanium.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Save artifact to file…")
            }

            Button {
                withAnimation(KORATheme.springFluid) {
                    state.closeCanvasViewer()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .frame(width: 26, height: 26)
                    .background(KORATheme.titanium)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .help("Close Viewer")
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(KORATheme.obsidian)
    }

    private func artifactTabStrip(activeId: UUID) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(state.canvasArtifacts) { item in
                    let active = item.id == activeId
                    Button {
                        withAnimation(KORATheme.springSnappy) {
                            state.activeCanvasArtifact = item
                            showSourceMode = false
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle().fill(badgeColor(item.kind)).frame(width: 5, height: 5)
                            Text(item.title)
                                .font(KORATheme.mono(9.5, weight: active ? .semibold : .regular))
                                .foregroundStyle(active ? KORATheme.inkPrimary : KORATheme.inkMuted)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(active ? KORATheme.titaniumHover : KORATheme.titanium.opacity(0.40))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(active ? KORATheme.hairlineStrong : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(KORATheme.void.opacity(0.7))
    }

    @ViewBuilder
    private func viewerContent(artifact: CanvasArtifact) -> some View {
        switch artifact.kind {
        case .mermaid:
            if showSourceMode {
                sourceScrollView(artifact.content)
            } else {
                OfflineMermaidWebView(source: artifact.content)
            }

        case .html:
            if showSourceMode {
                sourceScrollView(artifact.content)
            } else {
                let raw = artifact.content
                let themed: String = raw.lowercased().contains("<html") ? raw : """
                <!doctype html><html><head><meta charset="utf-8"><style>
                *{box-sizing:border-box;}
                html,body{margin:0;padding:22px;background:#FAF8F4;color:#231F1B;font-family:-apple-system,BlinkMacSystemFont,"SF Pro Text",sans-serif;-webkit-font-smoothing:antialiased;}
                </style></head><body>\(raw)</body></html>
                """
                SandboxedArtifactWebView(html: themed)
            }

        case .svg:
            if showSourceMode {
                sourceScrollView(artifact.content)
            } else {
                let wrapped = """
                <!doctype html><html><head><style>
                html,body{margin:0;padding:24px;background:#FAF8F4;color:#231F1B;display:flex;align-items:center;justify-content:center;min-height:100vh;box-sizing:border-box;}
                svg{max-width:100%;max-height:90vh;height:auto;}
                </style></head><body>\(artifact.content)</body></html>
                """
                SandboxedArtifactWebView(html: wrapped)
            }

        case .pdf:
            if let path = artifact.filePath {
                NativePDFViewer(fileURL: URL(fileURLWithPath: path))
            } else {
                sourceScrollView(artifact.content)
            }

        case .image:
            if let path = artifact.filePath, let img = NSImage(contentsOfFile: path) {
                ScrollView([.horizontal, .vertical]) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

        case .markdown, .table:
            if showSourceMode {
                sourceScrollView(artifact.content)
            } else {
                ScrollView {
                    RichMarkdownView(text: artifact.content)
                        .padding(22)
                }
            }

        case .code, .localFile:
            sourceScrollView(artifact.content)
        }
    }

    private func sourceScrollView(_ text: String) -> some View {
        let lines = text.components(separatedBy: "\n")
        return ScrollView([.vertical, .horizontal]) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .trailing, spacing: 3) {
                    ForEach(1...max(1, lines.count), id: \.self) { n in
                        Text("\(n)")
                            .font(KORATheme.mono(11))
                            .foregroundStyle(KORATheme.inkMuted.opacity(0.6))
                    }
                }
                Text(text)
                    .font(KORATheme.mono(12))
                    .lineSpacing(3)
                    .foregroundStyle(KORATheme.inkPrimary)
                    .textSelection(.enabled)
            }
            .padding(18)
        }
    }

    private func togglePill(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(KORATheme.mono(8.5, weight: active ? .bold : .medium))
                .foregroundStyle(active ? KORATheme.void : KORATheme.inkMuted)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(active ? KORATheme.chromeLight : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }

    private func supportsPreviewToggle(_ kind: CanvasArtifactKind) -> Bool {
        [.mermaid, .html, .svg, .markdown, .table].contains(kind)
    }

    private func badgeColor(_ kind: CanvasArtifactKind) -> Color {
        switch kind {
        case .mermaid:   return KORATheme.telemetryCyan
        case .html, .svg:return KORATheme.statusEmerald
        case .pdf:       return KORATheme.thermalAmber
        case .image:     return KORATheme.chromeLight
        case .table:     return KORATheme.telemetryCyan
        default:         return KORATheme.inkSecondary
        }
    }

    private func saveArtifactToDisk(_ artifact: CanvasArtifact) {
        let panel = NSSavePanel()
        let ext: String
        switch artifact.kind {
        case .html:    ext = "html"
        case .svg:     ext = "svg"
        case .mermaid: ext = "mmd"
        case .markdown, .table: ext = "md"
        default:       ext = artifact.language.isEmpty ? "txt" : artifact.language
        }
        panel.nameFieldStringValue = "kora_artifact.\(ext)"
        if panel.runModal() == .OK, let url = panel.url {
            try? artifact.content.write(to: url, atomically: true, encoding: .utf8)
            state.notify("Saved \(url.lastPathComponent)")
        }
    }
}

// MARK: - Native Apple PDFKit Viewer
struct NativePDFViewer: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = NSColor(red: 0.918, green: 0.898, blue: 0.863, alpha: 1.0)
        view.document = PDFDocument(url: fileURL)
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != fileURL {
            view.document = PDFDocument(url: fileURL)
        }
    }
}

import SwiftUI

struct CommandPaletteView: View {
    @Environment(AppState.self) private var state
    @State private var query: String = ""
    @FocusState private var isFocused: Bool

    private struct ActionItem: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let symbol: String
        let shortcut: String
        let run: () -> Void
    }

    private var actions: [ActionItem] {
        var list: [ActionItem] = [
            ActionItem(id: "studio.chat",   title: "Ask", subtitle: "Everyday conversation, visuals & documents", symbol: "bubble.left", shortcut: "⌘1") {
                state.activeStudio = .chat
            },
            ActionItem(id: "studio.codex",  title: "Studio", subtitle: "Multi-agent projects, web browsing & agent vault", symbol: "square.grid.2x2", shortcut: "⌘2") {
                state.activeStudio = .codex
            },
            ActionItem(id: "studio.image",  title: "Imagine", subtitle: "Create still images privately on your Mac", symbol: "photo.artframe", shortcut: "⌘3") {
                state.activeStudio = .image
            },
            ActionItem(id: "studio.video",  title: "Motion", subtitle: "Create video clips on-device", symbol: "film", shortcut: "⌘4") {
                state.videoLabMode = .synthesize
                state.activeStudio = .video
            },
            ActionItem(id: "studio.outpaint", title: "Expand a Video", subtitle: "Widen or extend any video seamlessly", symbol: "arrow.up.left.and.arrow.down.right", shortcut: "") {
                state.videoLabMode = .outpaint
                state.activeStudio = .video
            },
            ActionItem(id: "studio.agents", title: "Helpers", subtitle: "Custom local assistants", symbol: "person.2", shortcut: "⌘5") {
                state.activeStudio = .agents
            },
            ActionItem(id: "studio.vault",  title: "Library", subtitle: "Local models, storage & memory", symbol: "books.vertical", shortcut: "⌘6") {
                state.activeStudio = .vault
            },
            ActionItem(id: "new.chat",      title: "New Conversation", subtitle: "Start a fresh page in Ask", symbol: "plus.bubble", shortcut: "⌘N") {
                state.activeStudio = .chat
                state.newConversation()
            },
            ActionItem(id: "flush.ram",     title: "Free Local Memory", subtitle: "Unload idle models from Mac memory", symbol: "arrow.triangle.2.circlepath", shortcut: "⇧⌘M") {
                Task { await state.flushAllUnifiedMemory() }
            },
            ActionItem(id: "replay.boot",   title: "Replay Opening Screen", subtitle: "View the Sable opening animation", symbol: "sun.max", shortcut: "") {
                withAnimation(KORATheme.springCinema) {
                    state.showLaunchSequence = true
                }
            },
        ]

        for m in state.ollamaModels {
            list.append(ActionItem(
                id: "model.\(m.name)",
                title: "Use Model · \(m.name)",
                subtitle: String(format: "%.1f GB · %@", m.sizeGB, m.parameterSize),
                symbol: "cube",
                shortcut: ""
            ) {
                state.selectedChatModel = m.name
                state.notify("Active LLM: \(m.name)")
            })
        }

        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return list }
        return list.filter {
            $0.title.lowercased().contains(q) || $0.subtitle.lowercased().contains(q)
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.18, green: 0.15, blue: 0.12).opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture { close() }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundStyle(KORATheme.inkMuted)
                    TextField("Jump to studio, model, or command…", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .focused($isFocused)
                        .onSubmit {
                            if let first = actions.first {
                                first.run()
                                close()
                            }
                        }
                    Text("ESC")
                        .font(KORATheme.mono(9.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkMuted)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(KORATheme.titanium.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)

                Divider().overlay(KORATheme.hairline)

                ScrollView {
                    LazyVStack(spacing: 3) {
                        ForEach(actions) { item in
                            Button {
                                item.run()
                                close()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: item.symbol)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(KORATheme.inkSecondary)
                                        .frame(width: 20)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(KORATheme.inkPrimary)
                                        Text(item.subtitle)
                                            .font(KORATheme.mono(10))
                                            .foregroundStyle(KORATheme.inkMuted)
                                    }
                                    Spacer()
                                    if !item.shortcut.isEmpty {
                                        Text(item.shortcut)
                                            .font(KORATheme.mono(10))
                                            .foregroundStyle(KORATheme.inkMuted)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                }
                .frame(maxHeight: 320)
            }
            .frame(width: 520)
            .monolithCard(radius: 14, fill: KORATheme.obsidian, elevated: true)
            .shadow(color: Color(red: 0.22, green: 0.17, blue: 0.12).opacity(0.18), radius: 36, y: 18)
            .offset(y: -40)
        }
        .onAppear {
            isFocused = true
        }
        .onExitCommand {
            close()
        }
    }

    private func close() {
        withAnimation(KORATheme.springSnappy) {
            state.showCommandPalette = false
        }
    }
}

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ChatStudioView: View {
    @Environment(AppState.self) private var state
    @Namespace private var modeNS
    @State private var showHistoryDrawer: Bool = false
    @State private var showSystemPromptPopover: Bool = false
    @State private var showAutoPoolPopover: Bool = false
    @State private var isDropTargeted: Bool = false
    @FocusState private var isComposerFocused: Bool

    private var greetingHeadline: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning." }
        if hour < 17 { return "Good afternoon." }
        return "Good evening."
    }

    var body: some View {
        @Bindable var bindable = state

        HStack(spacing: 0) {
            // Optional Slide-Out History Drawer (Hidden by default for pure editorial gallery calm!)
            if showHistoryDrawer {
                historyDrawer
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            // Main Canvas + Optional Slide-Over File / Artifact Viewer (Zero native splitter seams!)
            HStack(spacing: 14) {
                ZStack(alignment: .bottom) {
                    VStack(spacing: 0) {
                        // Subtle floating top utility strip (no boxy bars!)
                        chatUtilityBar

                        if let conv = state.activeConversation, !conv.messages.isEmpty {
                            ScrollViewReader { proxy in
                                ScrollView {
                                    LazyVStack(alignment: .leading, spacing: 22) {
                                        ForEach(conv.messages) { msg in
                                            let isActivelyStreaming = state.isStreamingChat && msg.id == conv.messages.last?.id
                                            ChatMessageSlab(
                                                message: msg,
                                                isStreaming: isActivelyStreaming,
                                                activeExecutionNote: isActivelyStreaming ? state.activeChatExecutionNote : nil,
                                                onOpenArtifact: { art in state.openArtifact(art) },
                                                onOpenFile: { path in state.openLocalFileInViewer(path: path) }
                                            )
                                            .id(msg.id)
                                        }
                                        Color.clear.frame(height: 150)
                                    }
                                    .padding(.horizontal, 36)
                                    .padding(.top, 10)
                                    .frame(maxWidth: 820)
                                    .frame(maxWidth: .infinity)
                                }
                                .onChange(of: conv.messages.last?.content) { _, _ in
                                    if let lastId = conv.messages.last?.id {
                                        proxy.scrollTo(lastId, anchor: .bottom)
                                    }
                                }
                                .onChange(of: conv.messages.count) { _, _ in
                                    if let lastId = conv.messages.last?.id {
                                        withAnimation(KORATheme.springFluid) {
                                            proxy.scrollTo(lastId, anchor: .bottom)
                                        }
                                    }
                                }
                            }
                        } else {
                            editorialWelcomeCanvas
                        }
                    }

                    // Soft cast-concrete bottom fade scrim so scrolled text never collides harshly with composer
                    VStack(spacing: 0) {
                        LinearGradient(
                            colors: [
                                KORATheme.void.opacity(0.0),
                                KORATheme.void.opacity(0.86),
                                KORATheme.void
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 54)
                        .allowsHitTesting(false)

                        KORATheme.void
                            .frame(height: 76)
                            .allowsHitTesting(false)
                    }
                    .allowsHitTesting(false)

                    // Floating Mercer-Street-Style Composer Pill above Cast White Concrete
                    composerDeck(bindable: _bindable)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    if isDropTargeted {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(KORATheme.oakDeep, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                            .background(KORATheme.tileOak.opacity(0.45))
                            .overlay(
                                VStack(spacing: 10) {
                                    EditorialInkArt(kind: .archWindow, inkColor: KORATheme.espresso, size: 54)
                                    Text("Drop to attach & open in Sable")
                                        .font(KORATheme.serif(20, weight: .regular))
                                        .foregroundStyle(KORATheme.inkPrimary)
                                }
                            )
                            .padding(24)
                    }
                }
                .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                    handleFileDrop(providers: providers)
                }

                // Slide-Over Native Document & Interactive Canvas Viewer
                if state.activeCanvasArtifact != nil {
                    ArtifactCanvasView()
                        .frame(width: 520)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.08), radius: 22, y: 8)
                        .padding(.trailing, 18)
                        .padding(.bottom, 18)
                        .padding(.top, 4)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Subtle Floating Utility Row
    private var chatUtilityBar: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(KORATheme.springFluid) {
                    showHistoryDrawer.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 11))
                    Text("History")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(showHistoryDrawer ? Color(red: 0.98, green: 0.97, blue: 0.95) : KORATheme.inkSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(showHistoryDrawer ? KORATheme.espresso : KORATheme.graphite.opacity(0.88)))
                .overlay(Capsule().strokeBorder(showHistoryDrawer ? Color.clear : KORATheme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)

            // Automatic Multi-Model Pool Indicator (Zero Manual Picking!)
            Button {
                showAutoPoolPopover.toggle()
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.ollamaOnline ? KORATheme.statusEmerald : KORATheme.alertCrimson)
                        .frame(width: 6, height: 6)
                    let count = state.chatCapableModels.count
                    Text(count > 1 ? "Auto · \(count) models" : "Auto")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(KORATheme.graphite.opacity(0.90)))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showAutoPoolPopover, arrowEdge: .bottom) {
                AutoModelPoolPopover {
                    showAutoPoolPopover = false
                    withAnimation(KORATheme.springFluid) { state.activeStudio = .vault }
                }
                .environment(state)
            }

            Button {
                showSystemPromptPopover.toggle()
            } label: {
                Text("Tone")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(KORATheme.graphite.opacity(0.85)))
                    .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showSystemPromptPopover, arrowEdge: .bottom) {
                SystemDirectivePopover().environment(state)
            }

            Button {
                withAnimation(KORATheme.springSnappy) {
                    state.autoVisualDisplayEnabled.toggle()
                }
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(state.autoVisualDisplayEnabled ? KORATheme.oakDeep : KORATheme.inkMuted.opacity(0.5))
                        .frame(width: 6, height: 6)
                    Text("Smart visuals")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(state.autoVisualDisplayEnabled ? KORATheme.inkPrimary : KORATheme.inkMuted)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(state.autoVisualDisplayEnabled ? KORATheme.tileOak : KORATheme.graphite.opacity(0.75)))
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                pickFileForViewer()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "doc")
                        .font(.system(size: 11))
                    Text("Open file")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(KORATheme.inkSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(KORATheme.graphite.opacity(0.85)))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)

            if !state.canvasArtifacts.isEmpty {
                Button {
                    withAnimation(KORATheme.springFluid) {
                        if state.activeCanvasArtifact != nil {
                            state.closeCanvasViewer()
                        } else {
                            state.activeCanvasArtifact = state.canvasArtifacts.first
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.split.2x1")
                            .font(.system(size: 11))
                        Text("Viewer (\(state.canvasArtifacts.count))")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(state.activeCanvasArtifact != nil ? Color(red: 0.98, green: 0.97, blue: 0.95) : KORATheme.inkPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(state.activeCanvasArtifact != nil ? KORATheme.espresso : KORATheme.tileOak))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 8)
    }

    // MARK: - SIGNATURE MERCER-STREET × WOOD-ON-WHITE-CONCRETE EDITORIAL WELCOME CANVAS
    private var editorialWelcomeCanvas: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                // Big Warm Serif Editorial Greeting
                VStack(alignment: .leading, spacing: 4) {
                    Text(greetingHeadline)
                        .font(KORATheme.serif(36, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text("Private, calm, and running right here on your Mac.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(KORATheme.inkSecondary)
                }
                .padding(.top, 8)

                // HERO FEATURE CARD: Real Procedural Honeyed White-Oak Timber Panel on White Concrete!
                ZStack {
                    WoodSurfaceView(tone: .paleOak, cornerRadius: 28)
                        .shadow(color: Color(red: 0.24, green: 0.17, blue: 0.11).opacity(0.14), radius: 22, y: 10)

                    HStack(alignment: .center, spacing: 24) {
                        VStack(alignment: .leading, spacing: 14) {
                            // Crisp white floating badge (Mercer Street "OUT OF THE OVEN" pill vibe!)
                            HStack(spacing: 6) {
                                Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                                Text("PRIVATE · ON THIS MAC")
                                    .font(.system(size: 10, weight: .semibold))
                                    .tracking(1.0)
                                    .foregroundStyle(KORATheme.espresso)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.white.opacity(0.92)))

                            Spacer(minLength: 6)

                            Text("Quiet thoughts,\nbeautifully arranged.")
                                .font(KORATheme.serif(30, weight: .regular))
                                .lineSpacing(2)
                                .foregroundStyle(KORATheme.espresso)

                            Text("Ask anything, drop a PDF or note, or let Sable design interactive charts and diagrams on the fly.")
                                .font(.system(size: 13))
                                .lineSpacing(3)
                                .foregroundStyle(KORATheme.walnutDeep.opacity(0.85))
                                .frame(maxWidth: 400, alignment: .leading)
                        }

                        Spacer()

                        // Hand-drawn minimalist pen-and-ink architectural window illustration on wood!
                        EditorialInkArt(kind: .archWindow, inkColor: KORATheme.espresso, size: 128)
                            .padding(.trailing, 8)
                    }
                    .padding(28)
                }
                .frame(height: 224)

                // Curated Editorial Menu Rows (Exact Mercer Street Card + Tinted Icon Tile + Circular + Rhythm!)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Start with an idea")
                            .font(KORATheme.serif(20, weight: .regular))
                            .foregroundStyle(KORATheme.inkPrimary)
                        Spacer()
                        Text("4 suggestions")
                            .font(.system(size: 11.5))
                            .foregroundStyle(KORATheme.inkMuted)
                    }

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        editorialSuggestionCard(
                            sketch: .botanicalBranch,
                            tileColor: KORATheme.tileSage,
                            title: "Plan a calm trip",
                            subtitle: "A 4-day Kyoto architecture, ceramics & coffee guide",
                            prompt: "Plan a calm, curated 4-day Kyoto itinerary focused on architecture, quiet coffee houses, and gardens"
                        )
                        editorialSuggestionCard(
                            sketch: .studioCompass,
                            tileColor: KORATheme.tileOak,
                            title: "Visualize an idea",
                            subtitle: "Interactive compound interest growth over 20 years",
                            prompt: "Help me understand how compound interest grows over 20 years with an interactive visual calculator"
                        )
                        editorialSuggestionCard(
                            sketch: .ceramicVessel,
                            tileColor: KORATheme.tileClay,
                            title: "Focus timer",
                            subtitle: "A quiet minimalist timer right inside this page",
                            prompt: "Build a quiet minimalist focus timer I can use right here while I work"
                        )
                        editorialSuggestionCard(
                            sketch: .motionRibbon,
                            tileColor: KORATheme.tileStone,
                            title: "Compare clearly",
                            subtitle: "Side-by-side breakdown with clear takeaways",
                            prompt: "Compare pour-over coffee, espresso, and cold brew across flavor, caffeine, and craft"
                        )
                    }
                }

                Color.clear.frame(height: 116)
            }
            .padding(.horizontal, 36)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
    }

    private func editorialSuggestionCard(
        sketch: EditorialSketchKind,
        tileColor: Color,
        title: String,
        subtitle: String,
        prompt: String
    ) -> some View {
        Button {
            state.chatDraft = prompt
            state.sendChatMessage()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(tileColor)
                        .frame(width: 60, height: 60)
                    EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 42)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)

                // Crisp circular + action button (Mercer Street signature!)
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KORATheme.espresso)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(KORATheme.void))
                    .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .padding(14)
            .monolithCard(radius: 22, fill: KORATheme.graphite)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Optional Slide-Out History Drawer
    private var historyDrawer: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Conversations")
                    .font(KORATheme.serif(16, weight: .regular))
                    .foregroundStyle(KORATheme.inkPrimary)
                Spacer()
                Button {
                    withAnimation(KORATheme.springSnappy) { state.newConversation() }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KORATheme.espresso)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(KORATheme.void))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(state.conversations) { conv in
                        let selected = conv.id == state.activeConversationId
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(conv.title)
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .regular))
                                    .foregroundStyle(selected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkPrimary)
                                    .lineLimit(1)
                                Text(conv.modelName)
                                    .font(.system(size: 10))
                                    .foregroundStyle(selected ? Color.white.opacity(0.65) : KORATheme.inkMuted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if state.conversations.count > 1 {
                                Button {
                                    withAnimation(KORATheme.springSnappy) { state.deleteConversation(conv.id) }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(selected ? Color.white.opacity(0.7) : KORATheme.inkMuted)
                                }
                                .buttonStyle(.plain)
                                .opacity(selected ? 1.0 : 0.0)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selected ? KORATheme.espresso : Color.clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(KORATheme.springSnappy) {
                                state.activeConversationId = conv.id
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
            }
        }
        .frame(width: 224)
        .monolithCard(radius: 22, fill: KORATheme.graphite, elevated: true)
        .padding(.leading, 16)
        .padding(.bottom, 16)
        .padding(.top, 4)
    }

    // MARK: - Floating Mercer-Street Composer Bar
    private func composerDeck(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 8) {
            if !state.pendingChatAttachments.isEmpty || !state.attachedImagePaths.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(state.pendingChatAttachments) { att in
                            FileAttachmentChip(attachment: att, onTap: {
                                state.openLocalFileInViewer(path: att.path)
                            }, onRemove: {
                                state.pendingChatAttachments.removeAll { $0.id == att.id }
                            })
                        }
                        ForEach(state.attachedImagePaths, id: \.self) { path in
                            FileAttachmentChip(
                                attachment: ChatAttachment(path: path, fileName: URL(fileURLWithPath: path).lastPathComponent, kind: .image),
                                onTap: { state.openLocalFileInViewer(path: path) },
                                onRemove: { state.attachedImagePaths.removeAll { $0 == path } }
                            )
                        }
                    }
                }
            }

            HStack(alignment: .center, spacing: 10) {
                Button {
                    pickAttachments()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KORATheme.espresso)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(KORATheme.void))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Attach any PDF, document, code file, or image")

                ZStack(alignment: .leading) {
                    if state.chatDraft.isEmpty {
                        Text("Ask Sable anything, or drop a file…")
                            .font(.system(size: 14))
                            .foregroundStyle(KORATheme.inkMuted)
                            .padding(.leading, 2)
                            .allowsHitTesting(false)
                    }
                    TextField("", text: bindable.chatDraft, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1...6)
                        .focused($isComposerFocused)
                        .padding(.vertical, 6)
                        .onSubmit {
                            state.sendChatMessage()
                        }
                }

                // Tactile Instant | Deep Mode Capsule inside Composer
                HStack(spacing: 2) {
                    ForEach(ChatResponseMode.allCases) { mode in
                        let active = state.chatResponseMode == mode
                        Button {
                            withAnimation(KORATheme.springSnappy) {
                                state.chatResponseMode = mode
                            }
                        } label: {
                            HStack(spacing: 4.5) {
                                Image(systemName: mode.symbol)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(mode.title)
                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                            }
                            .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background {
                                if active {
                                    Capsule()
                                        .fill(mode == .highReasoning ? KORATheme.oakDeep : KORATheme.espresso)
                                        .matchedGeometryEffect(id: "ChatModePill", in: modeNS)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .help(mode == .instant ? "Instant: fast, direct reply with no thinking delay" : "Deep: high reasoning with live thought process & local tool execution")
                    }
                }
                .padding(3)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

                if state.isStreamingChat {
                    Button {
                        state.stopChatStreaming()
                    } label: {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white)
                                .frame(width: 8, height: 8)
                            Text("Stop")
                                .font(.system(size: 12.5, weight: .medium))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(KORATheme.cedarAccent))
                    }
                    .buttonStyle(.plain)
                } else {
                    let canSend = !state.chatDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !state.pendingChatAttachments.isEmpty
                    Button {
                        state.sendChatMessage()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.99, green: 0.98, blue: 0.96))
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(canSend ? KORATheme.espresso : KORATheme.inkMuted.opacity(0.35)))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSend)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(KORATheme.graphite)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.11), radius: 22, y: 10)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 22)
        .frame(maxWidth: 780)
        .frame(maxWidth: .infinity)
    }

    private func pickAttachments() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK {
            state.attachLocalFiles(urls: panel.urls)
        }
    }

    private func pickFileForViewer() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK, let url = panel.url {
            state.openLocalFileInViewer(path: url.path)
        }
    }

    private func handleFileDrop(providers: [NSItemProvider]) -> Bool {
        var matched = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            matched = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                Task { @MainActor in
                    state.attachLocalFiles(urls: [url])
                }
            }
        }
        return matched
    }
}

private struct FileAttachmentChip: View {
    let attachment: ChatAttachment
    let onTap: () -> Void
    var onRemove: (() -> Void)? = nil

    private var iconName: String {
        switch attachment.kind {
        case .image: return "photo"
        case .pdf:   return "doc.richtext"
        case .code:  return "chevron.left.forwardslash.chevron.right"
        default:     return "doc.text"
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onTap) {
                HStack(spacing: 8) {
                    if attachment.kind == .image, let img = NSImage(contentsOfFile: attachment.path) {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 26, height: 26)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    } else {
                        Image(systemName: iconName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.espresso)
                            .frame(width: 26, height: 26)
                            .background(KORATheme.tileOak)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(attachment.fileName)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .lineLimit(1)
                        Text("Open in viewer")
                            .font(.system(size: 9.5))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                }
            }
            .buttonStyle(.plain)

            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .monolithCard(radius: 14, fill: KORATheme.graphite)
    }
}

private struct ChatMessageSlab: View {
    let message: ChatMessage
    var isStreaming: Bool = false
    var activeExecutionNote: String? = nil
    let onOpenArtifact: (CanvasArtifact) -> Void
    let onOpenFile: (String) -> Void
    @State private var expandThinking = false
    @State private var expandedTraceId: UUID? = nil

    var body: some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 80)
                VStack(alignment: .trailing, spacing: 8) {
                    if !message.attachments.isEmpty || !message.imagePaths.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(message.attachments) { att in
                                FileAttachmentChip(attachment: att) { onOpenFile(att.path) }
                            }
                            ForEach(message.imagePaths, id: \.self) { path in
                                FileAttachmentChip(
                                    attachment: ChatAttachment(path: path, fileName: URL(fileURLWithPath: path).lastPathComponent, kind: .image)
                                ) { onOpenFile(path) }
                            }
                        }
                    }
                    // Bold Mercer-Street Deep Espresso User Pill!
                    Text(message.content)
                        .font(.system(size: 14))
                        .lineSpacing(4)
                        .foregroundStyle(Color(red: 0.985, green: 0.978, blue: 0.968))
                        .textSelection(.enabled)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(KORATheme.espresso)
                        )
                        .shadow(color: Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.14), radius: 12, y: 5)
                }
            }
        } else {
            // Crisp Gallery White Editorial Card resting on Cast White Concrete!
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    KORAMark(size: 16, revealProgress: 1.0, showDatumDot: false)
                    Text("Sable")
                        .font(KORATheme.serif(13.5, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    if let mode = message.responseMode {
                        HStack(spacing: 4) {
                            Image(systemName: mode.symbol)
                                .font(.system(size: 9, weight: .semibold))
                            Text(mode == .highReasoning ? "Deep" : "Instant")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(mode == .highReasoning ? KORATheme.oakDeep : KORATheme.inkSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(mode == .highReasoning ? KORATheme.tileOak.opacity(0.75) : KORATheme.plasterTint))
                    }
                    if let m = message.modelName {
                        let reasonSuffix = message.routingReason.map { " · \($0)" } ?? ""
                        Text("Auto: \(m)\(reasonSuffix)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(KORATheme.inkMuted)
                            .lineLimit(1)
                    }
                    Spacer()

                    Button {
                        onOpenArtifact(CanvasArtifact(
                            title: "Page",
                            subtitle: "Sable Canvas",
                            kind: .markdown,
                            content: message.content,
                            language: "markdown"
                        ))
                    } label: {
                        Text("Open view ↗")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                    }
                    .buttonStyle(.plain)

                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(message.content, forType: .string)
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 6)
                }

                if !message.thinking.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            withAnimation(KORATheme.springSnappy) { expandThinking.toggle() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: expandThinking ? "chevron.down" : "chevron.right")
                                    .font(.system(size: 9, weight: .semibold))
                                Text("Thought process")
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                        }
                        .buttonStyle(.plain)

                        if expandThinking {
                            Text(message.thinking)
                                .font(.system(size: 12))
                                .lineSpacing(4)
                                .foregroundStyle(KORATheme.inkSecondary)
                                .textSelection(.enabled)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(KORATheme.void)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }

                if !message.executionTraces.isEmpty || activeExecutionNote != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(message.executionTraces) { trace in
                                    let isOpen = expandedTraceId == trace.id
                                    Button {
                                        withAnimation(KORATheme.springSnappy) {
                                            expandedTraceId = isOpen ? nil : trace.id
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: trace.succeeded ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                                .font(.system(size: 10))
                                                .foregroundStyle(trace.succeeded ? KORATheme.statusEmerald : KORATheme.alertCrimson)
                                            Text(trace.toolName.replacingOccurrences(of: "_", with: " ").capitalized)
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundStyle(KORATheme.inkPrimary)
                                            Text(String(format: "%.1fs", trace.durationSec))
                                                .font(.system(size: 10))
                                                .monospacedDigit()
                                                .foregroundStyle(KORATheme.inkMuted)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(isOpen ? KORATheme.tileSage : KORATheme.tileSage.opacity(0.6)))
                                        .overlay(Capsule().strokeBorder(isOpen ? KORATheme.statusEmerald.opacity(0.35) : Color.clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }

                                if let note = activeExecutionNote {
                                    HStack(spacing: 6) {
                                        TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 5)
                                        Text(note)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(KORATheme.oakDeep)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(KORATheme.tileOak.opacity(0.75)))
                                }
                            }
                        }

                        if let openId = expandedTraceId,
                           let trace = message.executionTraces.first(where: { $0.id == openId }) {
                            VStack(alignment: .leading, spacing: 4) {
                                if !trace.inputSummary.isEmpty {
                                    Text(trace.inputSummary)
                                        .font(KORATheme.codeFont(10.5))
                                        .foregroundStyle(KORATheme.oakDeep)
                                }
                                Text(trace.outputSummary)
                                    .font(KORATheme.codeFont(11))
                                    .foregroundStyle(KORATheme.inkSecondary)
                                    .textSelection(.enabled)
                                    .lineLimit(12)
                            }
                            .padding(11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.plasterTint))
                        }
                    }
                }

                if message.content.isEmpty && message.thinking.isEmpty && activeExecutionNote == nil {
                    HStack(spacing: 8) {
                        TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 5.5)
                        Text(message.responseMode == .highReasoning ? "Reasoning deeply…" : "Responding…")
                            .font(.system(size: 12.5))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .padding(.vertical, 4)
                } else if !message.content.isEmpty {
                    RichMarkdownView(
                        text: message.content,
                        isStreaming: isStreaming,
                        onOpenArtifact: onOpenArtifact,
                        onOpenFile: onOpenFile
                    )
                }
            }
            .padding(22)
            .monolithCard(radius: 24, fill: KORATheme.graphite, elevated: true)
        }
    }
}

private struct AutoModelPoolPopover: View {
    @Environment(AppState.self) private var state
    let onOpenLibrary: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Automatic routing")
                    .font(KORATheme.serif(18, weight: .regular))
                    .foregroundStyle(KORATheme.inkPrimary)
                Text("Sable automatically picks the best local model on your Mac for every message based on Instant or Deep mode and your task.")
                    .font(.system(size: 12))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Ready in your pool (\(state.chatCapableModels.count))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkMuted)

                ForEach(state.chatCapableModels) { model in
                    HStack(spacing: 8) {
                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                        Text(model.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KORATheme.inkPrimary)
                        Spacer()
                        Text(String(format: "%.1f GB", model.sizeGB))
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(KORATheme.plasterTint))
                }
            }

            HStack {
                if state.missingModelsCount > 0 {
                    Text("\(state.missingModelsCount) more available")
                        .font(.system(size: 11.5))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                Spacer()
                Button("Open Library") {
                    onOpenLibrary()
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(18)
        .frame(width: 310)
        .background(KORATheme.graphite)
    }
}

private struct SystemDirectivePopover: View {
    @Environment(AppState.self) private var state
    @State private var draft: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Voice & Tone")
                .font(KORATheme.serif(16, weight: .regular))
                .foregroundStyle(KORATheme.inkPrimary)

            HStack(spacing: 6) {
                ForEach(SystemPromptPreset.presets) { preset in
                    Button(preset.name) {
                        draft = preset.prompt
                        state.updateActiveSystemPrompt(preset.prompt)
                    }
                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                }
            }

            TextEditor(text: $draft)
                .font(.system(size: 12))
                .scrollContentBackground(.hidden)
                .padding(10)
                .background(KORATheme.void)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                .frame(height: 125)
                .onChange(of: draft) { _, newValue in
                    state.updateActiveSystemPrompt(newValue)
                }
        }
        .padding(18)
        .frame(width: 460)
        .background(KORATheme.graphite)
        .onAppear {
            draft = state.activeConversation?.systemPrompt ?? SystemPromptPreset.presets[0].prompt
        }
    }
}

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct CodexStudioView: View {
    @Environment(AppState.self) private var state
    @Namespace private var monitorNS
    @Namespace private var modeNS

    @State private var workspaceFiles: [String] = []
    @State private var previewFileContent: String = ""
    @State private var previewFileName: String = ""
    @State private var previewImageFilePath: String? = nil
    @State private var vaultSearch: String = ""
    @State private var selectedVaultAgentId: UUID? = nil
    @State private var showForgeSpecialistSheet: Bool = false
    @State private var isInspoDropTargeted: Bool = false
    @State private var showOutputDirectiveField: Bool = false
    @State private var lightboxImagePath: String? = nil

    var body: some View {
        @Bindable var bindable = state

        // Clean spaced floating gallery cards over Cast White Concrete (zero ugly native HSplitView seam!)
        HStack(spacing: 16) {
            // LEFT FLOATING CARD: Studio Console
            VStack(spacing: 0) {
                codexHeader
                Divider().overlay(KORATheme.hairline)

                codexTimeline

                codexComposer(bindable: _bindable)
            }
            .frame(minWidth: 440, idealWidth: 490, maxWidth: 540)
            .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
            .overlay {
                if isInspoDropTargeted {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(KORATheme.oakDeep, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                        .background(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(KORATheme.tileOak.opacity(0.68))
                        )
                        .overlay(
                            VStack(spacing: 10) {
                                EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 52)
                                Text("Drop unlimited inspo images")
                                    .font(KORATheme.serif(20, weight: .regular))
                                    .foregroundStyle(KORATheme.inkPrimary)
                                Text("Sable Studio will study them all as visual inspiration")
                                    .font(.system(size: 12))
                                    .foregroundStyle(KORATheme.inkSecondary)
                            }
                        )
                        .allowsHitTesting(false)
                }
            }
            .onDrop(of: [.fileURL], isTargeted: $isInspoDropTargeted) { providers in
                handleInspoDrop(providers: providers)
            }

            // RIGHT FLOATING CARD: Plan | Browser | Vault | Files
            VStack(spacing: 0) {
                monitorTabHeader
                Divider().overlay(KORATheme.hairline)

                switch state.codexMonitorTab {
                case .plan:
                    liveDevPlanBoard
                case .browser:
                    liveBrowserMonitor(bindable: _bindable)
                case .vault:
                    agentVaultGallery
                case .files:
                    workspaceInspector
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .padding(.top, 4)
        .sheet(isPresented: $showForgeSpecialistSheet) {
            ForgeVaultAgentSheet()
                .environment(state)
        }
        .sheet(isPresented: Binding(
            get: { lightboxImagePath != nil },
            set: { if !$0 { lightboxImagePath = nil } }
        )) {
            if let path = lightboxImagePath {
                InspoLightboxSheet(imagePath: path) {
                    lightboxImagePath = nil
                }
            }
        }
        .onAppear {
            refreshWorkspaceListing()
        }
        .onChange(of: state.codexWorkspacePath) { _, _ in
            refreshWorkspaceListing()
        }
    }

    // MARK: - Studio Top Header (Team | Solo, Session, Model, Workspace)
    private var codexHeader: some View {
        HStack(spacing: 8) {
            // Team / Solo Capsule Switch
            HStack(spacing: 2) {
                ForEach(CodexExecutionMode.allCases) { mode in
                    let active = state.codexMode == mode
                    Button {
                        withAnimation(KORATheme.springSnappy) { state.codexMode = mode }
                    } label: {
                        Text(mode.title)
                            .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5.5)
                            .background {
                                if active {
                                    Capsule()
                                        .fill(KORATheme.espresso)
                                        .matchedGeometryEffect(id: "CodexModePill", in: modeNS)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(KORATheme.plasterTint))
            .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            .help("Team: Builds a live plan & invents specialists. Solo: Direct single-agent run.")

            // Session Switcher
            Menu {
                Button("New mission") { state.newCodexSession() }
                Divider()
                ForEach(state.codexSessions) { s in
                    Button(s.title) { state.selectCodexSession(s.id) }
                }
            } label: {
                HStack(spacing: 5) {
                    Text(state.activeCodexSession?.title ?? "New mission")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Spacer()

            Button {
                pickCodexWorkspace()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "folder")
                        .font(.system(size: 10.5))
                    Text(URL(fileURLWithPath: state.codexWorkspacePath).lastPathComponent)
                        .font(.system(size: 11.5, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundStyle(KORATheme.inkSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Workspace: \(state.codexWorkspacePath)")

            SableCircleButton(systemName: "plus", size: 28) {
                state.newCodexSession()
            }
            .help("New mission")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Execution Timeline / Editorial Empty State
    private var codexTimeline: some View {
        Group {
            if let session = state.activeCodexSession, !session.events.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(session.events) { ev in
                                CodexEventCard(event: ev) { path in
                                    lightboxImagePath = path
                                }
                                .id(ev.id)
                            }

                            if state.isCodexRunning {
                                HStack(spacing: 9) {
                                    TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 5.5)
                                    Text("\(state.activeCodexAgentName ?? "Sable Studio") is working · \(state.activeCodexAgentSpecialty ?? "Studio")")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(KORATheme.inkSecondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(KORATheme.tileOak.opacity(0.55)))
                                .padding(.top, 4)
                                .id("codex_running_indicator")
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: session.events.count) { _, _ in
                        if let lastId = session.events.last?.id {
                            withAnimation(KORATheme.springFluid) {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Full-Width Architectural Wood Hero Card
                        ZStack {
                            WoodSurfaceView(tone: .paleOak, cornerRadius: 22)
                                .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.12), radius: 16, y: 7)

                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 5) {
                                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                                        Text(state.codexMode == .team ? "Multi-agent studio" : "Solo operator")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(KORATheme.espresso)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color.white.opacity(0.88)))

                                    Text("Sable Studio")
                                        .font(KORATheme.serif(24, weight: .regular))
                                        .foregroundStyle(KORATheme.espresso)

                                    Text("Describe a goal & drop unlimited inspo images — Sable plans, invents specialists, writes code, creates visuals, and browses live.")
                                        .font(.system(size: 12))
                                        .lineSpacing(2.5)
                                        .foregroundStyle(KORATheme.walnutDeep.opacity(0.85))
                                }

                                Spacer(minLength: 4)

                                EditorialInkArt(kind: .studioCompass, inkColor: KORATheme.espresso, size: 76)
                            }
                            .padding(20)
                        }

                        // Starter Missions (Mercer Street Rhythm!)
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Try a mission")

                            SableStarterRow(
                                sketch: .studioCompass,
                                tileColor: KORATheme.tileOak,
                                title: "Research & design a report",
                                subtitle: "Research Apple Silicon MLX online, build a benchmark script, and craft an HTML report.",
                                badge: "Team"
                            ) {
                                state.codexPromptDraft = "Research Apple Silicon MLX performance online, design a sleek monochrome HTML benchmark report, write a Python script to measure my M4, and verify it runs."
                                state.sendCodexPrompt()
                            }

                            SableStarterRow(
                                sketch: .botanicalBranch,
                                tileColor: KORATheme.tileSage,
                                title: "Browse live & extract facts",
                                subtitle: "Open Hacker News, click the top AI story, extract key facts, and save a clean brief.",
                                badge: "Live web"
                            ) {
                                state.codexPromptDraft = "Open https://news.ycombinator.com, click into the top AI story, extract key technical facts, and save an executive brief markdown file in my workspace."
                                state.sendCodexPrompt()
                            }

                            SableStarterRow(
                                sketch: .archWindow,
                                tileColor: KORATheme.tileClay,
                                title: "Audit local workspace",
                                subtitle: "Inspect project files, diagram the architecture in markdown, and run verification checks.",
                                badge: "Project"
                            ) {
                                state.codexPromptDraft = "Audit the project in my workspace, design an architecture diagram in markdown, and run verification checks in the terminal."
                                state.sendCodexPrompt()
                            }
                        }
                    }
                    .padding(18)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Floating Rounded Pill Composer + Unlimited Inspo Moodboard Strip
    private func codexComposer(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 8) {
            if !state.pinnedVaultAgentIds.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Text("Recruited:")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.inkMuted)
                        ForEach(Array(state.pinnedVaultAgentIds), id: \.self) { pid in
                            if let a = state.vaultAgent(for: pid) {
                                HStack(spacing: 5) {
                                    Circle().fill(accentColor(a.accentToken)).frame(width: 6, height: 6)
                                    Text(a.name)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(KORATheme.inkPrimary)
                                    Button {
                                        state.togglePinVaultAgent(pid)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundStyle(KORATheme.inkMuted)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }

            // Unlimited Inspo Images Moodboard Strip
            if !state.codexInspoImagePaths.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Image(systemName: "photo.stack")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(KORATheme.oakDeep)
                            Text("Inspo · \(state.codexInspoImagePaths.count) image\(state.codexInspoImagePaths.count == 1 ? "" : "s")")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KORATheme.inkPrimary)
                        }
                        Spacer()
                        Button {
                            state.sendStudioInspoToImagine()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 9.5))
                                Text("Open in Imagine")
                            }
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                        }
                        .buttonStyle(.plain)
                        .help("Carry all inspo images into Imagine")

                        Button("Clear") {
                            withAnimation(KORATheme.springSnappy) {
                                state.clearCodexInspoImages()
                            }
                        }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkMuted)
                        .buttonStyle(.plain)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 8) {
                            ForEach(Array(state.codexInspoImagePaths.enumerated()), id: \.element) { idx, path in
                                ZStack(alignment: .topTrailing) {
                                    Button {
                                        lightboxImagePath = path
                                    } label: {
                                        ZStack(alignment: .bottomLeading) {
                                            if let img = NSImage(contentsOfFile: path) {
                                                Image(nsImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 54, height: 54)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            } else {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(KORATheme.tileStone)
                                                    .frame(width: 54, height: 54)
                                                    .overlay(Image(systemName: "photo").foregroundStyle(KORATheme.inkMuted))
                                            }
                                            Text("\(idx + 1)")
                                                .font(.system(size: 8.5, weight: .bold))
                                                .monospacedDigit()
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 4.5)
                                                .padding(.vertical, 1)
                                                .background(Capsule().fill(KORATheme.espresso.opacity(0.82)))
                                                .padding(3)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(KORATheme.hairlineStrong.opacity(0.6), lineWidth: 1)
                                    )

                                    Button {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.removeCodexInspoImage(path)
                                        }
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 7.5, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, height: 16)
                                            .background(Circle().fill(KORATheme.espresso.opacity(0.88)))
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 4, y: -4)
                                }
                                .padding(.top, 4)
                                .padding(.trailing, 4)
                            }

                            // Trailing "+ Add" tile so adding unlimited images is always one click away
                            Button {
                                pickCodexInspoImages()
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Add")
                                        .font(.system(size: 9.5, weight: .medium))
                                }
                                .foregroundStyle(KORATheme.oakDeep)
                                .frame(width: 54, height: 54)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(KORATheme.tileOak.opacity(0.55))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(KORATheme.oakWarm.opacity(0.8), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                )
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 4)
                            .help("Add more inspiration images (unlimited)")
                        }
                    }
                    .frame(height: 62)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(KORATheme.plasterTint.opacity(0.78))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(KORATheme.hairline, lineWidth: 1)
                )
                .padding(.horizontal, 14)
                .padding(.top, 4)
            }

            // Optional Output Rules / Instructions Bar
            if showOutputDirectiveField || !state.codexOutputDirective.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(KORATheme.oakDeep)
                    TextField(
                        "Output rules — tell Sable exactly how to format, style, or build the output…",
                        text: bindable.codexOutputDirective
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundStyle(KORATheme.inkPrimary)

                    if !state.codexOutputDirective.isEmpty {
                        Button {
                            state.codexOutputDirective = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(KORATheme.inkMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(KORATheme.tileOak.opacity(0.36))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(KORATheme.oakWarm.opacity(0.45), lineWidth: 1)
                )
                .padding(.horizontal, 14)
            }

            VStack(spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    // Add Unlimited Inspo Images Button
                    Button {
                        pickCodexInspoImages()
                    } label: {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(state.codexInspoImagePaths.isEmpty ? KORATheme.espresso : KORATheme.oakDeep)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(state.codexInspoImagePaths.isEmpty ? KORATheme.graphite : KORATheme.tileOak))
                            .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help("Add unlimited inspiration images (pick multiple or drag & drop)")

                    ZStack(alignment: .leading) {
                        if state.codexPromptDraft.isEmpty {
                            Text(
                                state.codexInspoImagePaths.isEmpty
                                ? (state.codexMode == .team
                                    ? "Give your team a mission, or drop inspo images…"
                                    : "Give Solo Studio a task, or drop inspo images…")
                                : "Tell Sable exactly what to create using your \(state.codexInspoImagePaths.count) inspo image(s)…"
                            )
                                .font(.system(size: 13))
                                .foregroundStyle(KORATheme.inkMuted)
                                .padding(.leading, 2)
                                .allowsHitTesting(false)
                        }
                        TextField("", text: bindable.codexPromptDraft, axis: .vertical)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .lineLimit(1...5)
                            .padding(.vertical, 6)
                            .padding(.leading, 2)
                            .onSubmit {
                                state.sendCodexPrompt()
                            }
                    }

                    if state.isCodexRunning {
                        Button {
                            state.stopCodex()
                        } label: {
                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white)
                                    .frame(width: 8, height: 8)
                                Text("Stop")
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true, accent: KORATheme.cedarAccent))
                    } else {
                        let canSend = !state.codexPromptDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            || !state.codexInspoImagePaths.isEmpty
                        Button {
                            state.sendCodexPrompt()
                        } label: {
                            HStack(spacing: 6) {
                                Text(state.codexMode == .team ? "Launch team" : "Run")
                                Image(systemName: "arrow.up")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                        .disabled(!canSend)
                    }
                }

                // Subtle Composer Utility Bar: Paste Inspo + Output Rules toggle
                HStack(spacing: 8) {
                    Button {
                        state.pasteCodexInspoImages()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.clipboard")
                                .font(.system(size: 9.5))
                            Text("Paste image")
                        }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(KORATheme.graphite))
                        .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help("Paste image from clipboard into inspo board")

                    Button {
                        withAnimation(KORATheme.springSnappy) {
                            showOutputDirectiveField.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 9.5))
                            Text("Output rules")
                            if !state.codexOutputDirective.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Circle()
                                    .fill(KORATheme.oakDeep)
                                    .frame(width: 5, height: 5)
                            }
                        }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(showOutputDirectiveField ? KORATheme.oakDeep : KORATheme.inkSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(showOutputDirectiveField ? KORATheme.tileOak : KORATheme.graphite))
                        .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help("Set explicit output format, style, or deliverable rules")

                    Spacer()

                    Text("Drop unlimited images anytime")
                        .font(.system(size: 10))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                .padding(.horizontal, 2)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(KORATheme.plasterTint)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
            )
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            .padding(.top, 2)
        }
    }

    // MARK: - Right Monitor Header (Plan | Browser | Vault | Files)
    private var monitorTabHeader: some View {
        HStack(spacing: 10) {
            HStack(spacing: 3) {
                ForEach(CodexMonitorTab.allCases) { tab in
                    let active = state.codexMonitorTab == tab
                    Button {
                        withAnimation(KORATheme.springSnappy) {
                            state.codexMonitorTab = tab
                            if tab == .files { refreshWorkspaceListing() }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 10.5, weight: .medium))
                            Text(tab.title)
                                .font(.system(size: 12, weight: active ? .semibold : .medium))
                            if tab == .vault && !state.agentVault.isEmpty {
                                Text("\(state.agentVault.count)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(active ? KORATheme.oakLight : KORATheme.oakDeep)
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(active ? Color.white.opacity(0.16) : KORATheme.tileOak))
                            }
                        }
                        .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 6.5)
                        .background {
                            if active {
                                Capsule()
                                    .fill(KORATheme.espresso)
                                    .matchedGeometryEffect(id: "CodexMonitorTab", in: monitorNS)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3.5)
            .background(Capsule().fill(KORATheme.plasterTint))
            .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

            Spacer()

            if state.codexMonitorTab == .browser {
                SableChip(
                    title: "Element tags",
                    symbol: state.showBrowserElementTags ? "tag.fill" : "tag",
                    isSelected: state.showBrowserElementTags,
                    activeFill: KORATheme.oakDeep
                ) {
                    withAnimation(KORATheme.springSnappy) { state.showBrowserElementTags.toggle() }
                }

                SableChip(
                    title: state.browserHeadedWindow ? "Window open" : "Show window",
                    symbol: "macwindow",
                    isSelected: state.browserHeadedWindow,
                    activeFill: KORATheme.statusEmerald
                ) {
                    state.codexToggleHeadedWindow()
                }
            } else if state.codexMonitorTab == .vault {
                Button {
                    showForgeSpecialistSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("New specialist")
                    }
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - TAB 1: LIVE DEV PLAN & ASSEMBLED SQUAD BOARD
    private var liveDevPlanBoard: some View {
        Group {
            if let plan = state.activeCodexSession?.devPlan {
                let doneCount = plan.tasks.filter { $0.status == .done }.count
                let totalCount = max(1, plan.tasks.count)
                let progress = Double(doneCount) / Double(totalCount)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Plan Overview & Progress Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Active plan")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(KORATheme.oakDeep)
                                    Text(plan.title)
                                        .font(KORATheme.serif(20, weight: .regular))
                                        .foregroundStyle(KORATheme.inkPrimary)
                                    Text(plan.summary)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(KORATheme.inkSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(doneCount) / \(plan.tasks.count)")
                                        .font(KORATheme.serif(22, weight: .regular))
                                        .monospacedDigit()
                                        .foregroundStyle(doneCount == plan.tasks.count ? KORATheme.statusEmerald : KORATheme.inkPrimary)
                                    Text("completed")
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.inkMuted)
                                }
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(KORATheme.obsidian)
                                    Capsule()
                                        .fill(doneCount == plan.tasks.count ? KORATheme.statusEmerald : KORATheme.oakDeep)
                                        .frame(width: max(8, geo.size.width * progress))
                                        .animation(KORATheme.springFluid, value: progress)
                                }
                            }
                            .frame(height: 5)
                        }
                        .padding(18)
                        .monolithCard(radius: 20, fill: KORATheme.plasterTint)

                        // Assembled Specialist Squad
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Assembled team") {
                                if !plan.newlyInventedAgentIds.isEmpty {
                                    Text("\(plan.newlyInventedAgentIds.count) newly invented")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(KORATheme.oakDeep)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(KORATheme.tileOak))
                                }
                            }

                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                ForEach(plan.selectedAgentIds, id: \.self) { aid in
                                    if let agent = state.vaultAgent(for: aid) {
                                        let isWorking = state.isCodexRunning && state.activeCodexAgentName == agent.name
                                        let isInvented = plan.newlyInventedAgentIds.contains(aid)
                                        let agentDone = plan.tasks.filter { $0.assignedAgentId == aid }.allSatisfy { $0.status == .done }

                                        VStack(alignment: .leading, spacing: 7) {
                                            HStack(spacing: 7) {
                                                TelemetryLED(
                                                    color: isWorking ? KORATheme.cedarAccent : (agentDone ? KORATheme.statusEmerald : KORATheme.inkMuted),
                                                    pulsing: isWorking,
                                                    size: 5.5
                                                )
                                                Text(agent.name)
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundStyle(KORATheme.inkPrimary)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(isInvented ? "New" : "Vault")
                                                    .font(.system(size: 10, weight: .semibold))
                                                    .foregroundStyle(isInvented ? KORATheme.oakDeep : KORATheme.inkSecondary)
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 2.5)
                                                    .background(Capsule().fill(isInvented ? KORATheme.tileOak : KORATheme.plasterTint))
                                            }

                                            HStack(spacing: 6) {
                                                Text(agent.specialty)
                                                    .font(.system(size: 10.5, weight: .semibold))
                                                    .foregroundStyle(accentColor(agent.accentToken))
                                                Text("· \(agent.preferredTools.count) tools")
                                                    .font(.system(size: 10.5))
                                                    .foregroundStyle(KORATheme.inkMuted)
                                            }

                                            Text(agent.tagline)
                                                .font(.system(size: 11.5))
                                                .foregroundStyle(KORATheme.inkSecondary)
                                                .lineLimit(2)
                                        }
                                        .padding(14)
                                        .background(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .fill(isWorking ? KORATheme.tileOak.opacity(0.42) : KORATheme.plasterTint.opacity(0.75))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .strokeBorder(isWorking ? KORATheme.oakWarm : KORATheme.hairline, lineWidth: isWorking ? 1.5 : 1)
                                        )
                                        .onTapGesture {
                                            selectedVaultAgentId = agent.id
                                            withAnimation(KORATheme.springSnappy) { state.codexMonitorTab = .vault }
                                        }
                                    }
                                }
                            }
                        }

                        // Execution Roadmap
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Execution roadmap")
                            ForEach(plan.tasks) { task in
                                DevPlanTaskCard(task: task)
                            }
                        }

                        // Handoffs
                        if !plan.handoffs.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                SableSectionHeader("Team handoffs")
                                ForEach(plan.handoffs) { h in
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(h.taskId)
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(KORATheme.statusEmerald)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(KORATheme.tileSage))
                                            Text("\(h.fromAgent) → \(h.toAgent)")
                                                .font(.system(size: 11.5, weight: .semibold))
                                                .foregroundStyle(KORATheme.inkPrimary)
                                        }
                                        Text(h.summary)
                                            .font(.system(size: 12))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                            .lineLimit(3)
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            } else {
                // Inspiring Editorial Studio Blueprint Overview (Zero Blank White Void!)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Live team board")
                                .font(KORATheme.serif(26, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text("When you launch a mission, Sable coordinates your local specialists step by step right here.")
                                .font(.system(size: 13))
                                .foregroundStyle(KORATheme.inkSecondary)
                        }
                        .padding(.top, 6)

                        // 3-Stage Architectural Blueprint Cards
                        HStack(spacing: 12) {
                            studioBlueprintStep(
                                number: "01",
                                sketch: .archWindow,
                                tileColor: KORATheme.tileOak,
                                title: "Drafts a plan",
                                body: "Breaks complex goals into clear, ordered tasks with dependencies."
                            )
                            studioBlueprintStep(
                                number: "02",
                                sketch: .studioCompass,
                                tileColor: KORATheme.tileSage,
                                title: "Invents specialists",
                                body: "Creates tailored roles like ML Engineer or Designer and saves them to your Vault."
                            )
                            studioBlueprintStep(
                                number: "03",
                                sketch: .motionRibbon,
                                tileColor: KORATheme.tileClay,
                                title: "Acts & browses",
                                body: "Edits files, runs local checks, and clicks through live websites with a visible cursor."
                            )
                        }

                        // Saved Vault Specialists Preview
                        VStack(alignment: .leading, spacing: 12) {
                            SableSectionHeader(
                                "Your specialist vault",
                                subtitle: state.agentVault.isEmpty ? "Specialists invented during missions are archived here" : "Tap Recruit to include a specialist in your next mission"
                            ) {
                                Button("Forge specialist") {
                                    showForgeSpecialistSheet = true
                                }
                                .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                            }

                            if state.agentVault.isEmpty {
                                HStack(spacing: 14) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .fill(KORATheme.tileStone)
                                            .frame(width: 52, height: 52)
                                        EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 34)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Your Vault is ready")
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(KORATheme.inkPrimary)
                                        Text("Launch any Team mission on the left — every specialist Sable invents is permanently saved here.")
                                            .font(.system(size: 12))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(16)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KORATheme.plasterTint))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                            } else {
                                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                    ForEach(state.agentVault.prefix(4)) { agent in
                                        let pinned = state.pinnedVaultAgentIds.contains(agent.id)
                                        HStack(spacing: 10) {
                                            Circle()
                                                .fill(accentColor(agent.accentToken))
                                                .frame(width: 8, height: 8)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(agent.name)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundStyle(KORATheme.inkPrimary)
                                                    .lineLimit(1)
                                                Text(agent.specialty)
                                                    .font(.system(size: 10.5))
                                                    .foregroundStyle(KORATheme.inkMuted)
                                            }
                                            Spacer()
                                            SableCircleButton(
                                                systemName: pinned ? "checkmark" : "plus",
                                                size: 26,
                                                active: pinned,
                                                activeColor: KORATheme.espresso
                                            ) {
                                                withAnimation(KORATheme.springSnappy) {
                                                    state.togglePinVaultAgent(agent.id)
                                                }
                                            }
                                        }
                                        .padding(12)
                                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(pinned ? KORATheme.tileOak.opacity(0.5) : KORATheme.plasterTint))
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                                    }
                                }
                            }
                        }
                    }
                    .padding(24)
                }
            }
        }
    }

    private func studioBlueprintStep(number: String, sketch: EditorialSketchKind, tileColor: Color, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(tileColor)
                        .frame(width: 44, height: 44)
                    EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 30)
                }
                Spacer()
                Text(number)
                    .font(KORATheme.serif(16, weight: .regular))
                    .foregroundStyle(KORATheme.inkMuted)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                Text(body)
                    .font(.system(size: 11.5))
                    .lineSpacing(2.5)
                    .foregroundStyle(KORATheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 164, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KORATheme.plasterTint.opacity(0.72)))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
    }

    // MARK: - TAB 3: AGENT VAULT GALLERY
    private var agentVaultGallery: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12))
                        .foregroundStyle(KORATheme.inkMuted)
                    TextField("Search specialists by name, craft, or skill…", text: $vaultSearch)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.inkPrimary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

                Text("\(state.agentVault.count) saved")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(KORATheme.inkMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().overlay(KORATheme.hairline)

            let filtered = state.agentVault.filter { a in
                let q = vaultSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if q.isEmpty { return true }
                return a.name.lowercased().contains(q)
                    || a.specialty.lowercased().contains(q)
                    || a.tagline.lowercased().contains(q)
                    || a.skills.joined(separator: " ").lowercased().contains(q)
            }

            if filtered.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(KORATheme.tileOak)
                            .frame(width: 78, height: 78)
                        EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 52)
                    }
                    Text(state.agentVault.isEmpty ? "No specialists saved yet" : "No matching specialists")
                        .font(KORATheme.serif(22, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text("Every specialist Sable invents for a mission is permanently stored here so your team grows smarter over time.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)
                    Button("Forge first specialist") {
                        showForgeSpecialistSheet = true
                    }
                    .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filtered) { agent in
                            let isPinned = state.pinnedVaultAgentIds.contains(agent.id)
                            let isExpanded = selectedVaultAgentId == agent.id

                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .top, spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(accentColor(agent.accentToken).opacity(0.14))
                                            .frame(width: 40, height: 40)
                                        Circle()
                                            .fill(accentColor(agent.accentToken))
                                            .frame(width: 10, height: 10)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 8) {
                                            Text(agent.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(KORATheme.inkPrimary)
                                            Text(agent.specialty)
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(accentColor(agent.accentToken))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2.5)
                                                .background(Capsule().fill(accentColor(agent.accentToken).opacity(0.12)))
                                        }
                                        Text(agent.tagline)
                                            .font(.system(size: 12))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                    }

                                    Spacer()

                                    Button {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.togglePinVaultAgent(agent.id)
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: isPinned ? "checkmark" : "plus")
                                                .font(.system(size: 10, weight: .bold))
                                            Text(isPinned ? "Recruited" : "Recruit")
                                        }
                                    }
                                    .buttonStyle(MonolithButtonStyle(prominent: isPinned, compact: true))

                                    SableCircleButton(systemName: isExpanded ? "chevron.up" : "chevron.down", size: 28) {
                                        withAnimation(KORATheme.springSnappy) {
                                            selectedVaultAgentId = isExpanded ? nil : agent.id
                                        }
                                    }
                                }

                                HStack(spacing: 6) {
                                    ForEach(agent.skills.prefix(4), id: \.self) { skill in
                                        Text(skill)
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Capsule().fill(KORATheme.plasterTint))
                                    }
                                    Spacer()
                                    Text("\(agent.missionsCompleted) missions")
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.inkMuted)
                                }

                                if let origin = agent.inventedForMission, !origin.isEmpty {
                                    Text("Invented for · \(origin)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.inkMuted)
                                        .lineLimit(1)
                                }

                                if isExpanded {
                                    Divider().overlay(KORATheme.hairline)

                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("System instructions")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                        Text(agent.systemPrompt)
                                            .font(.system(size: 12))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                            .textSelection(.enabled)
                                            .padding(12)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.plasterTint))

                                        HStack {
                                            Text("Tools: \(agent.preferredTools.joined(separator: ", "))")
                                                .font(.system(size: 11))
                                                .foregroundStyle(KORATheme.inkMuted)
                                                .lineLimit(2)
                                            Spacer()
                                            Button("Remove") {
                                                withAnimation(KORATheme.springSnappy) {
                                                    state.deleteVaultAgent(agent.id)
                                                }
                                            }
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(KORATheme.alertCrimson)
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(isPinned ? KORATheme.tileOak.opacity(0.45) : KORATheme.plasterTint.opacity(0.6))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(isPinned ? KORATheme.oakWarm : KORATheme.hairline, lineWidth: 1)
                            )
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    // MARK: - TAB 2: LIVE INTERACTIVE CHROMIUM MONITOR
    private func liveBrowserMonitor(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SableCircleButton(systemName: "chevron.left", size: 30) {
                    state.codexBrowserBack()
                }
                SableCircleButton(systemName: "arrow.clockwise", size: 30) {
                    state.codexBrowserReload()
                }

                HStack(spacing: 7) {
                    Image(systemName: state.isBrowserBusy ? "circle.dotted" : "lock.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(state.isBrowserBusy ? KORATheme.cedarAccent : KORATheme.inkMuted)
                    TextField("Enter a URL (e.g. https://news.ycombinator.com)…", text: bindable.browserURLInput)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .onSubmit {
                            state.codexNavigate(url: state.browserURLInput)
                        }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

                Button("Go") {
                    state.codexNavigate(url: state.browserURLInput)
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider().overlay(KORATheme.hairline)

            ZStack {
                if let snap = state.browserSnapshot,
                   !snap.screenshotPath.isEmpty,
                   let nsImg = NSImage(contentsOfFile: snap.screenshotPath) {
                    GeometryReader { geo in
                        let aspect = Double(max(1, snap.viewportWidth)) / Double(max(1, snap.viewportHeight))
                        let maxW = max(120, geo.size.width - 32)
                        let maxH = max(120, geo.size.height - 32)
                        let renderW = (maxW / maxH > aspect) ? (maxH * aspect) : maxW
                        let renderH = renderW / aspect
                        let scaleX = renderW / Double(max(1, snap.viewportWidth))
                        let scaleY = renderH / Double(max(1, snap.viewportHeight))

                        ZStack(alignment: .topLeading) {
                            Image(nsImage: nsImg)
                                .resizable()
                                .interpolation(.high)
                                .frame(width: renderW, height: renderH)
                                .id(snap.timestamp)

                            if state.showBrowserElementTags {
                                ForEach(snap.elements.prefix(35)) { el in
                                    let ex = Double(el.x) * scaleX
                                    let ey = Double(el.y) * scaleY
                                    Text("\(el.id)")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 4.5)
                                        .padding(.vertical, 1.5)
                                        .background(Capsule().fill(KORATheme.cedarAccent.opacity(0.92)))
                                        .position(x: max(10, min(renderW - 10, ex)), y: max(8, min(renderH - 8, ey)))
                                        .allowsHitTesting(false)
                                }
                            }

                            let cx = Double(snap.cursorX) * scaleX
                            let cy = Double(snap.cursorY) * scaleY
                            ZStack {
                                Circle()
                                    .stroke(KORATheme.cedarAccent, lineWidth: 2)
                                    .frame(width: 22, height: 22)
                                Circle()
                                    .fill(KORATheme.cedarAccent)
                                    .frame(width: 5, height: 5)
                            }
                            .position(x: cx, y: cy)
                            .animation(KORATheme.springFluid, value: cx)
                            .animation(KORATheme.springFluid, value: cy)
                            .allowsHitTesting(false)
                        }
                        .frame(width: renderW, height: renderH)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(KORATheme.hairlineStrong, lineWidth: 1)
                        )
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.12), radius: 20, y: 10)
                        .contentShape(Rectangle())
                        .onTapGesture { loc in
                            let vx = Int((loc.x / scaleX).rounded())
                            let vy = Int((loc.y / scaleY).rounded())
                            state.codexClickAt(x: vx, y: vy)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    VStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(KORATheme.tileSage)
                                .frame(width: 80, height: 80)
                            EditorialInkArt(kind: .botanicalBranch, inkColor: KORATheme.espresso, size: 52)
                        }
                        Text("Live browser ready")
                            .font(KORATheme.serif(22, weight: .regular))
                            .foregroundStyle(KORATheme.inkPrimary)
                        Text("Watch Sable move its cursor, click links, and gather data from live websites here.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(KORATheme.inkSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 360)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider().overlay(KORATheme.hairline)

            HStack(spacing: 10) {
                TelemetryLED(
                    color: state.browserSnapshot != nil ? KORATheme.statusEmerald : KORATheme.inkMuted,
                    pulsing: state.isBrowserBusy || state.isCodexRunning,
                    size: 5.5
                )
                if let driver = state.activeCodexAgentName, state.isCodexRunning {
                    Text(driver)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KORATheme.oakDeep)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(KORATheme.tileOak))
                }
                Text(state.browserSnapshot?.lastAction ?? "Browser standing by")
                    .font(.system(size: 11.5))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .lineLimit(1)

                Spacer()

                if let snap = state.browserSnapshot {
                    Text("Cursor \(snap.cursorX), \(snap.cursorY) · \(snap.elements.count) controls")
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(KORATheme.inkMuted)
                }

                SableCircleButton(systemName: "chevron.up", size: 26) {
                    state.codexBrowserScroll(-480)
                }
                SableCircleButton(systemName: "chevron.down", size: 26) {
                    state.codexBrowserScroll(480)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
        }
    }

    // MARK: - TAB 4: WORKSPACE FILE INSPECTOR
    private var workspaceInspector: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Files")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Spacer()
                    SableCircleButton(systemName: "arrow.clockwise", size: 26) {
                        refreshWorkspaceListing()
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider().overlay(KORATheme.hairline)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        if let mods = state.activeCodexSession?.modifiedFiles, !mods.isEmpty {
                            Text("Modified by team")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KORATheme.oakDeep)
                                .padding(.horizontal, 10)
                                .padding(.top, 6)
                                .padding(.bottom, 2)
                            ForEach(mods, id: \.self) { path in
                                workspaceFileRow(name: URL(fileURLWithPath: path).lastPathComponent, fullPath: path, highlight: true)
                            }
                            Divider().overlay(KORATheme.hairline).padding(.vertical, 6)
                        }

                        ForEach(workspaceFiles, id: \.self) { item in
                            let full = URL(fileURLWithPath: state.codexWorkspacePath).appendingPathComponent(item).path
                            workspaceFileRow(name: item, fullPath: full, highlight: false)
                        }
                    }
                    .padding(10)
                }
            }
            .frame(width: 224)
            .background(KORATheme.plasterTint.opacity(0.45))

            Divider().overlay(KORATheme.hairline)

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(previewFileName.isEmpty ? "Preview" : previewFileName)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)

                Divider().overlay(KORATheme.hairline)

                if let imgPath = previewImageFilePath, let nsImg = NSImage(contentsOfFile: imgPath) {
                    VStack {
                        Image(nsImage: nsImg)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .padding(20)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if previewFileContent.isEmpty {
                    VStack(spacing: 8) {
                        Spacer()
                        Text("Select a file to inspect its contents")
                            .font(.system(size: 12.5))
                            .foregroundStyle(KORATheme.inkMuted)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView([.vertical, .horizontal]) {
                        Text(previewFileContent)
                            .font(KORATheme.codeFont(11.5))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .textSelection(.enabled)
                            .padding(16)
                    }
                }
            }
        }
    }

    private func workspaceFileRow(name: String, fullPath: String, highlight: Bool) -> some View {
        let selected = previewFileName == name
        return Button {
            let ext = URL(fileURLWithPath: fullPath).pathExtension.lowercased()
            if VisionInspoService.supportedImageExtensions.contains(ext) {
                previewFileName = name
                previewImageFilePath = fullPath
                previewFileContent = ""
            } else if let text = try? String(contentsOfFile: fullPath, encoding: .utf8) {
                previewFileName = name
                previewImageFilePath = nil
                previewFileContent = String(text.prefix(16_000))
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: highlight ? "pencil.circle.fill" : "doc.text")
                    .font(.system(size: 11))
                    .foregroundStyle(selected ? KORATheme.oakLight : (highlight ? KORATheme.statusEmerald : KORATheme.inkMuted))
                Text(name)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkPrimary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(selected ? KORATheme.espresso : Color.clear))
        }
        .buttonStyle(.plain)
    }

    private func accentColor(_ token: String) -> Color {
        switch token.lowercased() {
        case "emerald": return KORATheme.statusEmerald
        case "amber":   return KORATheme.thermalAmber
        case "chrome":  return KORATheme.espresso
        default:        return KORATheme.oakDeep
        }
    }

    private func refreshWorkspaceListing() {
        let items = (try? FileManager.default.contentsOfDirectory(atPath: state.codexWorkspacePath)) ?? []
        workspaceFiles = items.filter { !$0.hasPrefix(".") }.sorted()
    }

    private func pickCodexWorkspace() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url {
            state.codexWorkspacePath = url.path
            refreshWorkspaceListing()
        }
    }

    private func pickCodexInspoImages() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .folder]
        panel.message = "Select as many inspiration images (or folders of images) as you like"
        if panel.runModal() == .OK {
            state.addCodexInspoImages(urls: panel.urls)
        }
    }

    private func handleInspoDrop(providers: [NSItemProvider]) -> Bool {
        var matched = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            matched = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                Task { @MainActor in
                    state.addCodexInspoImages(urls: [url])
                }
            }
        }
        return matched
    }
}

// MARK: - Live Dev Plan Task Card
private struct DevPlanTaskCard: View {
    let task: DevPlanTask
    @State private var showDeliverable = false

    private var statusColor: Color {
        switch task.status {
        case .queued:  return KORATheme.inkMuted
        case .working: return KORATheme.cedarAccent
        case .done:    return KORATheme.statusEmerald
        case .failed:  return KORATheme.alertCrimson
        }
    }

    private var statusLabel: String {
        switch task.status {
        case .queued:  return "Queued"
        case .working: return "Working"
        case .done:    return "Done"
        case .failed:  return "Failed"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                TelemetryLED(color: statusColor, pulsing: task.status == .working, size: 5.5)

                Text(task.id)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(KORATheme.oakDeep)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))

                Text(task.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .lineLimit(1)

                Spacer()

                if !task.dependsOn.isEmpty {
                    Text("after \(task.dependsOn.joined(separator: ", "))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(KORATheme.inkMuted)
                }

                Text(statusLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(statusColor)
            }

            HStack(spacing: 8) {
                Text(task.assignedAgentName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KORATheme.graphite))

                Text(task.assignedSpecialty)
                    .font(.system(size: 11))
                    .foregroundStyle(KORATheme.inkMuted)

                if let dt = task.durationSec {
                    Text(String(format: "· %.1fs", dt))
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(KORATheme.inkMuted)
                }

                Spacer()

                if !task.outputSummary.isEmpty {
                    Button(showDeliverable ? "Hide output" : "View output") {
                        withAnimation(KORATheme.springSnappy) { showDeliverable.toggle() }
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KORATheme.oakDeep)
                    .buttonStyle(.plain)
                }
            }

            Text(task.description)
                .font(.system(size: 12))
                .foregroundStyle(KORATheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if showDeliverable && !task.outputSummary.isEmpty {
                Text(task.outputSummary)
                    .font(.system(size: 11.5))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .textSelection(.enabled)
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(task.status == .working ? KORATheme.tileOak.opacity(0.45) : KORATheme.plasterTint.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(task.status == .working ? KORATheme.oakWarm : KORATheme.hairline, lineWidth: 1)
        )
    }
}

// MARK: - Codex Timeline Event Card
private struct CodexEventCard: View {
    let event: CodexEvent
    var onPreviewImage: ((String) -> Void)? = nil
    @State private var expanded: Bool = true

    private var accent: Color {
        switch event.kind {
        case .userPrompt:     return KORATheme.espresso
        case .inspoBrief:     return KORATheme.oakDeep
        case .planCreated:    return KORATheme.oakDeep
        case .agentInvented:  return KORATheme.oakDeep
        case .handoff:        return KORATheme.statusEmerald
        case .thought:        return KORATheme.inkMuted
        case .codeEdit:       return KORATheme.statusEmerald
        case .terminal:       return KORATheme.inkSecondary
        case .webSearch:      return KORATheme.oakDeep
        case .browserAction:  return KORATheme.cedarAccent
        case .dataExtracted:  return KORATheme.thermalAmber
        case .generatedImage: return KORATheme.oakDeep
        case .answer:         return KORATheme.espresso
        case .error:          return KORATheme.alertCrimson
        }
    }

    var body: some View {
        if event.kind == .userPrompt {
            HStack {
                Spacer(minLength: 36)
                VStack(alignment: .trailing, spacing: 7) {
                    if !event.imagePaths.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(event.imagePaths, id: \.self) { path in
                                    Button {
                                        onPreviewImage?(path)
                                    } label: {
                                        if let img = NSImage(contentsOfFile: path) {
                                            Image(nsImage: img)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 48, height: 48)
                                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                        .strokeBorder(KORATheme.hairlineStrong.opacity(0.6), lineWidth: 1)
                                                )
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .frame(maxWidth: 340, alignment: .trailing)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(event.body)
                            .font(.system(size: 13.5))
                            .foregroundStyle(Color(red: 0.99, green: 0.98, blue: 0.96))
                            .textSelection(.enabled)

                        if !event.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 9.5))
                                Text("Output: \(event.detail)")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundStyle(KORATheme.oakLight)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.11)))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KORATheme.espresso))
                    .shadow(color: Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.14), radius: 10, y: 4)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Circle().fill(accent).frame(width: 6.5, height: 6.5)

                    if let agentName = event.agentName {
                        Text(agentName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(accent.opacity(0.12)))
                    }

                    Text(event.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1)

                    if let coord = event.cursorCoord {
                        Text(coord)
                            .font(.system(size: 10.5))
                            .monospacedDigit()
                            .foregroundStyle(KORATheme.oakDeep)
                    }
                    if let dt = event.durationSec {
                        Text(String(format: "· %.1fs", dt))
                            .font(.system(size: 10.5))
                            .monospacedDigit()
                            .foregroundStyle(KORATheme.inkMuted)
                    }

                    Spacer()

                    if event.kind == .dataExtracted {
                        Button("Copy") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(event.body, forType: .string)
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KORATheme.oakDeep)
                        .buttonStyle(.plain)
                    }

                    if event.kind != .answer && event.kind != .generatedImage {
                        Button {
                            withAnimation(KORATheme.springSnappy) { expanded.toggle() }
                        } label: {
                            Image(systemName: expanded ? "chevron.down" : "chevron.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(KORATheme.inkMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Render color swatches for Visual Inspo Briefs
                if event.kind == .inspoBrief && !event.detail.isEmpty {
                    let hexes = event.detail.split(separator: " ").map(String.init).filter { $0.hasPrefix("#") && $0.count == 7 }
                    if !hexes.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(hexes, id: \.self) { hex in
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(colorFromHex(hex))
                                        .frame(width: 11, height: 11)
                                        .overlay(Circle().strokeBorder(KORATheme.hairlineStrong, lineWidth: 0.6))
                                    Text(hex)
                                        .font(KORATheme.codeFont(9.5))
                                        .foregroundStyle(KORATheme.inkSecondary)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(KORATheme.graphite))
                            }
                        }
                    }
                }

                if event.kind == .generatedImage, let firstPath = event.imagePaths.first, let nsImg = NSImage(contentsOfFile: firstPath) {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            onPreviewImage?(firstPath)
                        } label: {
                            Image(nsImage: nsImg)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 280)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(KORATheme.hairline, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)

                        HStack {
                            Text(event.body)
                                .font(.system(size: 11.5))
                                .foregroundStyle(KORATheme.inkSecondary)
                                .lineLimit(2)
                            Spacer()
                            Button("Reveal") {
                                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: firstPath)])
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .buttonStyle(.plain)
                        }
                    }
                } else if expanded || event.kind == .answer {
                    if event.kind == .answer || event.kind == .inspoBrief {
                        StructuredMarkdownView(text: event.body)
                    } else if event.kind == .codeEdit {
                        diffView(event.body)
                    } else {
                        Text(event.body)
                            .font(KORATheme.codeFont(11))
                            .foregroundStyle(KORATheme.inkSecondary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(11)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill((event.kind == .answer || event.kind == .planCreated || event.kind == .inspoBrief || event.kind == .generatedImage) ? KORATheme.tileOak.opacity(0.32) : KORATheme.plasterTint.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(KORATheme.hairline, lineWidth: 1)
            )
            .onAppear {
                if event.kind == .thought || event.kind == .browserAction {
                    expanded = false
                }
            }
        }
    }

    private func colorFromHex(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let val = UInt64(cleaned, radix: 16) else { return KORATheme.tileOak }
        let r = Double((val >> 16) & 0xFF) / 255.0
        let g = Double((val >> 8) & 0xFF) / 255.0
        let b = Double(val & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    private func diffView(_ raw: String) -> some View {
        VStack(alignment: .leading, spacing: 2.5) {
            ForEach(Array(raw.components(separatedBy: "\n").prefix(28).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(KORATheme.codeFont(11))
                    .foregroundStyle(
                        line.hasPrefix("+") ? KORATheme.statusEmerald :
                        line.hasPrefix("-") ? KORATheme.alertCrimson :
                        KORATheme.inkSecondary
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .textSelection(.enabled)
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
    }
}

// MARK: - Manual Specialist Forge Sheet
private struct ForgeVaultAgentSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var specialty = "AI & ML"
    @State private var tagline = ""
    @State private var systemPrompt = "You are a thoughtful specialist inside Sable Studio."
    @State private var skillsText = "Python, MLX, Benchmarking"
    @State private var accent = "cyan"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create a specialist")
                .font(KORATheme.serif(22, weight: .regular))
                .foregroundStyle(KORATheme.inkPrimary)

            HStack(spacing: 10) {
                TextField("Name (e.g. ML Engineer)", text: $name)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))

                TextField("Specialty", text: $specialty)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .frame(width: 135)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))
            }

            TextField("Short summary of what they do best", text: $tagline)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))

            TextField("Skills (comma-separated)", text: $skillsText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))

            SablePromptWell(text: $systemPrompt, placeholder: "Instructions for this specialist…", height: 96)

            HStack {
                ForEach([("cyan", "Oak"), ("emerald", "Sage"), ("amber", "Ochre"), ("chrome", "Espresso")], id: \.0) { tok, label in
                    SableChip(title: label, isSelected: accent == tok) { accent = tok }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                Button("Save to vault") {
                    let skills = skillsText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                    let agent = VaultAgent(
                        name: name.isEmpty ? "Custom Specialist" : name,
                        specialty: specialty.isEmpty ? "Specialist" : specialty,
                        tagline: tagline.isEmpty ? "Custom specialist saved in your Vault" : tagline,
                        systemPrompt: systemPrompt,
                        skills: skills.isEmpty ? ["Local Autonomy"] : skills,
                        preferredTools: CodexOrchestrator.allToolNames,
                        accentToken: accent,
                        inventedForMission: "Created by you"
                    )
                    state.addCustomVaultAgent(agent)
                    dismiss()
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(24)
        .frame(width: 500)
        .background(KORATheme.graphite)
    }
}

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct CodexStudioView: View {
    @Environment(AppState.self) private var state
    @Namespace private var lensNS
    @Namespace private var modeNS

    @State private var workspaceFiles: [String] = []
    @State private var previewFileContent: String = ""
    @State private var previewFileName: String = ""
    @State private var previewImageFilePath: String? = nil
    @State private var vaultSearch: String = ""
    @State private var selectedVaultAgentId: UUID? = nil
    @State private var showForgeSpecialistSheet: Bool = false
    @State private var isInspoDropTargeted: Bool = false
    @State private var showOriginalPrompts: Bool = false
    @State private var lightboxImagePath: String? = nil

    private var activeSession: CodexSession? { state.activeCodexSession }

    private var hasActiveProject: Bool {
        guard let s = activeSession else { return false }
        return s.devPlan != nil || !s.events.isEmpty || !s.projectBullets.isEmpty || !s.inspoImagePaths.isEmpty
    }

    var body: some View {
        @Bindable var bindable = state

        // ONE Unified Floating Studio Monolith Canvas (zero split side-chat seam!)
        VStack(spacing: 0) {
            unifiedTopBar
            Divider().overlay(KORATheme.hairline)

            ZStack {
                switch state.codexMonitorTab {
                case .plan:
                    unifiedProjectCanvas(bindable: _bindable)
                case .browser:
                    liveBrowserMonitor(bindable: _bindable)
                case .files:
                    workspaceInspector
                case .vault:
                    agentVaultGallery
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
        .overlay {
            if isInspoDropTargeted {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(KORATheme.oakDeep, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(KORATheme.tileOak.opacity(0.66))
                    )
                    .overlay(
                        VStack(spacing: 10) {
                            EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 56)
                            Text("Drop images for your project")
                                .font(KORATheme.serif(22, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text("Unlimited inspiration images — organized straight into Project Context")
                                .font(.system(size: 12.5))
                                .foregroundStyle(KORATheme.inkSecondary)
                        }
                    )
                    .allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isInspoDropTargeted) { providers in
            handleInspoDrop(providers: providers)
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
        .onChange(of: state.activeCodexSession?.modifiedFiles.count) { _, _ in
            refreshWorkspaceListing()
        }
    }

    // MARK: - Unified Slim Top Project Header
    private var unifiedTopBar: some View {
        HStack(spacing: 10) {
            // Project Switcher Menu
            Menu {
                Button {
                    state.newCodexSession()
                } label: {
                    Label("New Project", systemImage: "plus")
                }
                if !state.codexSessions.isEmpty {
                    Divider()
                    ForEach(state.codexSessions) { s in
                        Button {
                            state.selectCodexSession(s.id)
                        } label: {
                            Text(s.title)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.isCodexRunning ? KORATheme.cedarAccent : KORATheme.statusEmerald)
                        .frame(width: 6.5, height: 6.5)
                    Text(activeSession?.title ?? "New Project")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkMuted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6.5)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Project Folder Pill (Auto Downloads vs Chosen Folder)
            HStack(spacing: 4) {
                Button {
                    pickCodexWorkspace()
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: state.codexWorkspacePath.isEmpty ? "folder.badge.plus" : "folder.fill")
                            .font(.system(size: 10.5))
                            .foregroundStyle(KORATheme.oakDeep)
                        Text(folderDisplayLabel)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(KORATheme.inkSecondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6.5)
                    .background(Capsule().fill(KORATheme.plasterTint))
                    .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help(
                    state.codexWorkspacePath.isEmpty
                    ? "Creates a new folder in Downloads automatically, or click to choose an existing folder"
                    : "Project folder: \(state.codexWorkspacePath) (click to switch folder)"
                )

                if !state.codexWorkspacePath.isEmpty && FileManager.default.fileExists(atPath: state.codexWorkspacePath) {
                    SableCircleButton(systemName: "arrow.up.right", size: 26) {
                        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: state.codexWorkspacePath)
                    }
                    .help("Open project folder in Finder")
                }
            }

            Spacer()

            // Center Workspace Lens Pills (Project | Browser | Files | Team Vault)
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
                            if tab == .files, let count = activeSession?.modifiedFiles.count, count > 0 {
                                Text("\(count)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(active ? KORATheme.oakLight : KORATheme.oakDeep)
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(active ? Color.white.opacity(0.16) : KORATheme.tileOak))
                            } else if tab == .browser && state.isBrowserBusy {
                                Circle().fill(KORATheme.cedarAccent).frame(width: 5.5, height: 5.5)
                            } else if tab == .vault && !state.agentVault.isEmpty {
                                Text("\(state.agentVault.count)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(active ? KORATheme.oakLight : KORATheme.inkMuted)
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(active ? Color.white.opacity(0.16) : KORATheme.graphite))
                            }
                        }
                        .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 6.5)
                        .background {
                            if active {
                                Capsule()
                                    .fill(KORATheme.espresso)
                                    .matchedGeometryEffect(id: "StudioLensTab", in: lensNS)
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

            // Right Controls: Team/Solo + Contextual Action + New Project
            if state.codexMonitorTab == .browser {
                SableChip(
                    title: "Tags",
                    symbol: state.showBrowserElementTags ? "tag.fill" : "tag",
                    isSelected: state.showBrowserElementTags,
                    activeFill: KORATheme.oakDeep
                ) {
                    withAnimation(KORATheme.springSnappy) { state.showBrowserElementTags.toggle() }
                }
                SableChip(
                    title: state.browserHeadedWindow ? "Window" : "Pop out",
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
            } else {
                // Compact Team | Solo Switch
                HStack(spacing: 2) {
                    ForEach(CodexExecutionMode.allCases) { mode in
                        let active = state.codexMode == mode
                        Button {
                            withAnimation(KORATheme.springSnappy) { state.codexMode = mode }
                        } label: {
                            Text(mode.title)
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                                .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background {
                                    if active {
                                        Capsule()
                                            .fill(KORATheme.espresso)
                                            .matchedGeometryEffect(id: "StudioModePill", in: modeNS)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                .help("Team: Multi-agent specialist project. Solo: Single direct agent.")
            }

            SableCircleButton(systemName: "plus", size: 28) {
                state.newCodexSession()
            }
            .help("New project (auto-creates a fresh folder in Downloads)")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    private var folderDisplayLabel: String {
        if state.codexWorkspacePath.isEmpty {
            return "Auto · Downloads"
        }
        let url = URL(fileURLWithPath: state.codexWorkspacePath)
        let parent = url.deletingLastPathComponent().lastPathComponent
        if parent == "Downloads" {
            return "Downloads / \(url.lastPathComponent)"
        }
        return url.lastPathComponent
    }

    // MARK: - UNIFIED PROJECT CANVAS (Welcome OR Active All-in-One Workspace + Clean Floating Dock)
    private func unifiedProjectCanvas(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            if hasActiveProject, let session = activeSession {
                HStack(spacing: 0) {
                    // LEFT PANE (~36%): Project Context (Bullet Breakdown + All Context Images + Deliverables)
                    projectContextPane(session: session)
                        .frame(minWidth: 320, idealWidth: 375, maxWidth: 420)
                        .background(KORATheme.plasterTint.opacity(0.38))

                    Divider().overlay(KORATheme.hairline)

                    // RIGHT PANE (~64%): Live Working Banner + Assembled Team + Incremental Process Roadmap + Summary
                    liveProcessAndTeamPane(session: session)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                unifiedEmptyWelcome
            }

            Divider().overlay(KORATheme.hairline)

            // ONE Clean Bottom Input Dock (zero leftover sent images, zero output-rules clutter!)
            unifiedComposerBar(bindable: bindable)
        }
    }

    // MARK: - Spacious Editorial Welcome Canvas (Brand-New Project)
    private var unifiedEmptyWelcome: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                // Hero Wood-on-Concrete Card
                ZStack {
                    WoodSurfaceView(tone: .paleOak, cornerRadius: 24)
                        .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.12), radius: 20, y: 8)

                    HStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                HStack(spacing: 5) {
                                    Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                                    Text(state.codexMode == .team ? "MULTI-AGENT STUDIO" : "SOLO STUDIO")
                                        .font(.system(size: 10, weight: .semibold))
                                        .tracking(0.8)
                                        .foregroundStyle(KORATheme.espresso)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.white.opacity(0.90)))

                                Button {
                                    pickCodexWorkspace()
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: state.codexWorkspacePath.isEmpty ? "folder.badge.plus" : "folder.fill")
                                            .font(.system(size: 10))
                                        Text(
                                            state.codexWorkspacePath.isEmpty
                                            ? "Auto-creates folder in Downloads · Change"
                                            : "Saving in \(URL(fileURLWithPath: state.codexWorkspacePath).lastPathComponent)"
                                        )
                                        .font(.system(size: 10.5, weight: .medium))
                                    }
                                    .foregroundStyle(KORATheme.walnutDeep)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white.opacity(0.68)))
                                }
                                .buttonStyle(.plain)
                            }

                            Text("Start a project.")
                                .font(KORATheme.serif(32, weight: .regular))
                                .foregroundStyle(KORATheme.espresso)

                            Text("Describe what you want to build and drop any inspiration images. Sable organizes your brief, assembles a specialist team, and builds step by step — continuing smoothly whenever you add follow-ups.")
                                .font(.system(size: 13))
                                .lineSpacing(3)
                                .foregroundStyle(KORATheme.walnutDeep.opacity(0.88))
                                .frame(maxWidth: 520, alignment: .leading)
                        }

                        Spacer(minLength: 8)

                        EditorialInkArt(kind: .studioCompass, inkColor: KORATheme.espresso, size: 112)
                            .padding(.trailing, 8)
                    }
                    .padding(28)
                }

                // Three Starter Projects in a Clean Horizontal Grid
                VStack(alignment: .leading, spacing: 12) {
                    SableSectionHeader("Try a project")

                    HStack(spacing: 12) {
                        starterProjectCard(
                            sketch: .archWindow,
                            tileColor: KORATheme.tileOak,
                            title: "Design a landing page",
                            subtitle: "Create a tactile editorial website with clean HTML, CSS, and interactive components."
                        ) {
                            state.codexPromptDraft = "Design and build a minimalist editorial landing page for a boutique ceramic & coffee studio in a single clean HTML/CSS/JS project, and verify it renders cleanly."
                            state.sendCodexPrompt()
                        }

                        starterProjectCard(
                            sketch: .botanicalBranch,
                            tileColor: KORATheme.tileSage,
                            title: "Research & write a brief",
                            subtitle: "Browse live websites, extract key facts, and save a polished markdown report."
                        ) {
                            state.codexPromptDraft = "Open https://news.ycombinator.com, explore the top AI stories, extract key technical takeaways, and write a clean executive brief markdown file in my project folder."
                            state.sendCodexPrompt()
                        }

                        starterProjectCard(
                            sketch: .studioCompass,
                            tileColor: KORATheme.tileClay,
                            title: "Build a Python tool",
                            subtitle: "Write clean scripts, test them locally in terminal, and document how to run them."
                        ) {
                            state.codexPromptDraft = "Create a clean Python script that benchmarks my Apple Silicon Mac's CPU and matrix performance, run it to verify real results, and generate a sleek HTML report."
                            state.sendCodexPrompt()
                        }
                    }
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 30)
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
        }
    }

    private func starterProjectCard(sketch: EditorialSketchKind, tileColor: Color, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(tileColor)
                            .frame(width: 46, height: 46)
                        EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 32)
                    }
                    Spacer()
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KORATheme.espresso)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .lineSpacing(2.5)
                        .foregroundStyle(KORATheme.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KORATheme.plasterTint.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - LEFT PANE: PROJECT CONTEXT (Bullets of Everything You Said + All Sent Images + Deliverables)
    private func projectContextPane(session: CodexSession) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Project Overview & Progress Header
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Project context")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(0.5)
                            .foregroundStyle(KORATheme.oakDeep)
                        Spacer()
                        if let plan = session.devPlan, !plan.tasks.isEmpty {
                            let done = plan.tasks.filter { $0.status == .done }.count
                            Text("\(done) of \(plan.tasks.count) done")
                                .font(.system(size: 11, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(done == plan.tasks.count ? KORATheme.statusEmerald : KORATheme.inkSecondary)
                        }
                    }

                    Text(session.devPlan?.title ?? session.title)
                        .font(KORATheme.serif(21, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let summary = session.devPlan?.summary, !summary.isEmpty {
                        Text(summary)
                            .font(.system(size: 12))
                            .lineSpacing(2.5)
                            .foregroundStyle(KORATheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let plan = session.devPlan, !plan.tasks.isEmpty {
                        let done = plan.tasks.filter { $0.status == .done }.count
                        let frac = Double(done) / Double(max(1, plan.tasks.count))
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(KORATheme.obsidian)
                                Capsule()
                                    .fill(done == plan.tasks.count ? KORATheme.statusEmerald : KORATheme.oakDeep)
                                    .frame(width: max(8, geo.size.width * frac))
                                    .animation(KORATheme.springFluid, value: frac)
                            }
                        }
                        .frame(height: 5)
                        .padding(.top, 2)
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(KORATheme.graphite))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))

                // 1. Bullet Breakdown of Everything You Told Sable
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("What you asked for")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(KORATheme.inkPrimary)
                        Spacer()
                        if !session.userPrompts.isEmpty {
                            Button(showOriginalPrompts ? "Hide prompts" : "Messages (\(session.userPrompts.count))") {
                                withAnimation(KORATheme.springSnappy) {
                                    showOriginalPrompts.toggle()
                                }
                            }
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .buttonStyle(.plain)
                        }
                    }

                    let bullets = session.projectBullets.isEmpty
                        ? session.userPrompts.map { CodexOrchestrator.compactBullet(from: $0) }
                        : session.projectBullets

                    if !bullets.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(bullets.enumerated()), id: \.offset) { _, bullet in
                                HStack(alignment: .top, spacing: 9) {
                                    Circle()
                                        .fill(KORATheme.oakDeep)
                                        .frame(width: 5, height: 5)
                                        .padding(.top, 6)
                                    Text(bullet)
                                        .font(.system(size: 12))
                                        .lineSpacing(2.5)
                                        .foregroundStyle(KORATheme.inkPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(13)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(KORATheme.graphite))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }

                    if showOriginalPrompts && !session.userPrompts.isEmpty {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(Array(session.userPrompts.enumerated()), id: \.offset) { idx, msg in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(idx == 0 ? "Initial prompt" : "Follow-up #\(idx)")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(KORATheme.inkMuted)
                                    Text(msg)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(KORATheme.inkSecondary)
                                        .textSelection(.enabled)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.tileOak.opacity(0.32)))
                            }
                        }
                    }
                }

                // 2. Context & Inspiration Images (All Images You Sent Move Here!)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: "photo.stack")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KORATheme.oakDeep)
                            Text("Inspo & reference images")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(KORATheme.inkPrimary)
                        }
                        Spacer()
                        if !session.inspoImagePaths.isEmpty {
                            Text("\(session.inspoImagePaths.count)")
                                .font(.system(size: 10.5, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.oakDeep)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(KORATheme.tileOak))
                        }
                        Button {
                            pickContextImagesDirectly()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(KORATheme.espresso)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(KORATheme.graphite))
                                .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .help("Add more inspo images directly to Project Context")
                    }

                    let validImgs = session.inspoImagePaths.filter { FileManager.default.fileExists(atPath: $0) }
                    if validImgs.isEmpty {
                        Button {
                            pickContextImagesDirectly()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 14))
                                    .foregroundStyle(KORATheme.oakDeep)
                                Text("Drop or add unlimited inspo images")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(KORATheme.inkMuted)
                                Spacer()
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.graphite))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(KORATheme.hairlineStrong.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 7),
                                    GridItem(.flexible(), spacing: 7),
                                    GridItem(.flexible(), spacing: 7)
                                ],
                                spacing: 7
                            ) {
                                ForEach(Array(validImgs.enumerated()), id: \.element) { idx, path in
                                    ZStack(alignment: .topTrailing) {
                                        Button {
                                            lightboxImagePath = path
                                        } label: {
                                            ZStack(alignment: .bottomLeading) {
                                                if let img = NSImage(contentsOfFile: path) {
                                                    Image(nsImage: img)
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(height: 76)
                                                        .frame(maxWidth: .infinity)
                                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                } else {
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .fill(KORATheme.tileStone)
                                                        .frame(height: 76)
                                                }
                                                Text("\(idx + 1)")
                                                    .font(.system(size: 8.5, weight: .bold))
                                                    .monospacedDigit()
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 4.5)
                                                    .padding(.vertical, 1)
                                                    .background(Capsule().fill(KORATheme.espresso.opacity(0.82)))
                                                    .padding(4)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(KORATheme.hairline, lineWidth: 1)
                                        )

                                        Button {
                                            withAnimation(KORATheme.springSnappy) {
                                                state.removeCodexContextImage(path)
                                            }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 7.5, weight: .bold))
                                                .foregroundStyle(.white)
                                                .frame(width: 17, height: 17)
                                                .background(Circle().fill(KORATheme.espresso.opacity(0.86)))
                                        }
                                        .buttonStyle(.plain)
                                        .padding(4)
                                    }
                                }
                            }

                            // Extracted Dominant Color Swatches
                            if !session.dominantPalette.isEmpty {
                                HStack(spacing: 6) {
                                    Text("Palette")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(KORATheme.inkMuted)
                                    ForEach(session.dominantPalette.prefix(6), id: \.self) { hex in
                                        Circle()
                                            .fill(colorFromHex(hex))
                                            .frame(width: 14, height: 14)
                                            .overlay(Circle().strokeBorder(KORATheme.hairlineStrong.opacity(0.6), lineWidth: 0.8))
                                            .help(hex)
                                    }
                                    Spacer()
                                    Button("Imagine ↗") {
                                        state.sendStudioInspoToImagine()
                                    }
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(KORATheme.oakDeep)
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(11)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(KORATheme.graphite))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }
                }

                // 3. Files & Deliverables in Project Folder
                if !session.modifiedFiles.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Created in project")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Spacer()
                            if !session.workspacePath.isEmpty {
                                Button("Open folder ↗") {
                                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: session.workspacePath)
                                }
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(KORATheme.oakDeep)
                                .buttonStyle(.plain)
                            }
                        }

                        VStack(spacing: 5) {
                            ForEach(session.modifiedFiles.prefix(8), id: \.self) { path in
                                let name = URL(fileURLWithPath: path).lastPathComponent
                                let isImg = VisionInspoService.supportedImageExtensions.contains(URL(fileURLWithPath: path).pathExtension.lowercased())
                                Button {
                                    if isImg {
                                        lightboxImagePath = path
                                    } else {
                                        openFileInInspector(name: name, fullPath: path)
                                        withAnimation(KORATheme.springSnappy) { state.codexMonitorTab = .files }
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: isImg ? "photo" : "doc.text.fill")
                                            .font(.system(size: 11))
                                            .foregroundStyle(KORATheme.statusEmerald)
                                        Text(name)
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(KORATheme.inkPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundStyle(KORATheme.inkMuted)
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
    }

    // MARK: - RIGHT PANE: LIVE WORKING STAGE + ASSEMBLED TEAM + INCREMENTAL PROCESS ROADMAP
    private func liveProcessAndTeamPane(session: CodexSession) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // 1. LIVE ACTIVE WORK INDICATOR (Wood Hero Banner while working!)
                    if state.isCodexRunning {
                        liveWorkingHeroCard
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // 2. ASSEMBLED TEAM STRIP
                    if let plan = session.devPlan, !plan.selectedAgentIds.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Assembled team") {
                                Text("\(plan.selectedAgentIds.count) specialist\(plan.selectedAgentIds.count == 1 ? "" : "s")")
                                    .font(.system(size: 11))
                                    .foregroundStyle(KORATheme.inkMuted)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(plan.selectedAgentIds, id: \.self) { aid in
                                        if let agent = state.vaultAgent(for: aid) {
                                            assembledTeamCard(agent: agent, plan: plan)
                                        }
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }

                    // 3. INCREMENTAL PROCESS ROADMAP (With Live Nested Tool Actions per Task!)
                    if let plan = session.devPlan, !plan.tasks.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Process") {
                                let done = plan.tasks.filter { $0.status == .done }.count
                                if done == plan.tasks.count && !state.isCodexRunning {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 11))
                                        Text("All steps complete")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundStyle(KORATheme.statusEmerald)
                                }
                            }

                            VStack(spacing: 10) {
                                ForEach(plan.tasks) { task in
                                    let taskEvents = session.events.filter {
                                        $0.taskId == task.id && $0.kind != .handoff && $0.kind != .thought
                                    }
                                    let isActiveTask = state.isCodexRunning && (state.activeCodexTaskId == task.id || task.status == .working)
                                    ProcessStepCard(
                                        task: task,
                                        activityEvents: taskEvents,
                                        isActiveNow: isActiveTask,
                                        liveActionText: isActiveTask ? state.activeCodexLiveAction : "",
                                        onPreviewImage: { path in lightboxImagePath = path },
                                        onOpenBrowser: {
                                            withAnimation(KORATheme.springSnappy) { state.codexMonitorTab = .browser }
                                        }
                                    )
                                    .id(task.id)
                                }
                            }
                        }
                    } else if !session.events.isEmpty {
                        // Solo mode clean activity list
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Activity")
                            ForEach(session.events.filter { $0.kind != .userPrompt && $0.kind != .thought }) { ev in
                                InlineActivityRow(event: ev, onPreviewImage: { lightboxImagePath = $0 })
                            }
                        }
                    }

                    // 4. GENERATED IMAGES GALLERY (if Studio created any images!)
                    let generatedImgPaths = session.events
                        .filter { $0.kind == .generatedImage }
                        .flatMap(\.imagePaths)
                        .filter { FileManager.default.fileExists(atPath: $0) }
                    if !generatedImgPaths.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Generated visuals")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(generatedImgPaths, id: \.self) { path in
                                        if let img = NSImage(contentsOfFile: path) {
                                            Button {
                                                lightboxImagePath = path
                                            } label: {
                                                Image(nsImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 180, height: 180)
                                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                            .strokeBorder(KORATheme.hairline, lineWidth: 1)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 5. LATEST DELIVERABLE SUMMARY CARD
                    if let latestAnswer = session.events.last(where: { $0.kind == .answer }) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(KORATheme.statusEmerald)
                                Text(latestAnswer.title.capitalized)
                                    .font(KORATheme.serif(17, weight: .regular))
                                    .foregroundStyle(KORATheme.inkPrimary)
                                Spacer()
                                if !session.workspacePath.isEmpty {
                                    Button("Reveal folder") {
                                        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: session.workspacePath)
                                    }
                                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                                }
                            }
                            StructuredMarkdownView(text: latestAnswer.body)
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KORATheme.tileOak.opacity(0.28)))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(KORATheme.oakWarm.opacity(0.35), lineWidth: 1))
                        .id("latest_summary_card")
                    }
                }
                .padding(22)
            }
            .onChange(of: state.activeCodexTaskId) { _, newTaskId in
                if let tid = newTaskId {
                    withAnimation(KORATheme.springFluid) {
                        proxy.scrollTo(tid, anchor: .center)
                    }
                }
            }
            .onChange(of: session.events.count) { _, _ in
                if !state.isCodexRunning && session.events.last?.kind == .answer {
                    withAnimation(KORATheme.springFluid) {
                        proxy.scrollTo("latest_summary_card", anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Live Active Working Hero Banner
    private var liveWorkingHeroCard: some View {
        ZStack {
            WoodSurfaceView(tone: .paleOak, cornerRadius: 20)
                .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.11), radius: 14, y: 6)

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.88))
                        .frame(width: 44, height: 44)
                    TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 8)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(state.activeCodexAgentName ?? "Sable Studio")
                            .font(KORATheme.serif(17, weight: .regular))
                            .foregroundStyle(KORATheme.espresso)
                        if let spec = state.activeCodexAgentSpecialty, !spec.isEmpty {
                            Text(spec)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(KORATheme.espresso)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(Color.white.opacity(0.85)))
                        }
                    }

                    Text(state.activeCodexLiveAction.isEmpty ? "Working through your project…" : state.activeCodexLiveAction)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(KORATheme.walnutDeep)
                        .lineLimit(2)
                }

                Spacer()

                // Live Browser Preview Pip if an agent just browsed a site
                if let snap = state.browserSnapshot,
                   !snap.screenshotPath.isEmpty,
                   let img = NSImage(contentsOfFile: snap.screenshotPath) {
                    Button {
                        withAnimation(KORATheme.springSnappy) { state.codexMonitorTab = .browser }
                    } label: {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.85), lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Watch live browser")
                }

                Button {
                    state.stopCodex()
                } label: {
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 2).fill(Color.white).frame(width: 8, height: 8)
                        Text("Stop")
                    }
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true, accent: KORATheme.espresso))
            }
            .padding(16)
        }
    }

    private func assembledTeamCard(agent: VaultAgent, plan: CodexDevPlan) -> some View {
        let isWorking = state.isCodexRunning && state.activeCodexAgentName == agent.name
        let myTasks = plan.tasks.filter { $0.assignedAgentId == agent.id }
        let activeTask = myTasks.first(where: { $0.status == .working })
        let allDone = !myTasks.isEmpty && myTasks.allSatisfy { $0.status == .done }

        return Button {
            selectedVaultAgentId = agent.id
            withAnimation(KORATheme.springSnappy) { state.codexMonitorTab = .vault }
        } label: {
            HStack(spacing: 10) {
                TelemetryLED(
                    color: isWorking ? KORATheme.cedarAccent : (allDone ? KORATheme.statusEmerald : KORATheme.inkMuted),
                    pulsing: isWorking,
                    size: 6
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(agent.name)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .lineLimit(1)
                        Text(agent.specialty)
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(accentColor(agent.accentToken))
                    }
                    Text(
                        isWorking
                        ? (activeTask.map { "On \($0.id) · \($0.title)" } ?? "Working now…")
                        : (allDone ? "Done · \(myTasks.count) task\(myTasks.count == 1 ? "" : "s")" : "Ready · \(myTasks.count) task\(myTasks.count == 1 ? "" : "s")")
                    )
                    .font(.system(size: 10.5))
                    .foregroundStyle(isWorking ? KORATheme.oakDeep : KORATheme.inkMuted)
                    .lineLimit(1)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .frame(minWidth: 185, maxWidth: 250, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isWorking ? KORATheme.tileOak.opacity(0.55) : KORATheme.plasterTint.opacity(0.8))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isWorking ? KORATheme.oakDeep.opacity(0.75) : KORATheme.hairline, lineWidth: isWorking ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - CLEAN BOTTOM COMPOSER BAR (Staged images clear into Context on Send, zero output-rules clutter!)
    private func unifiedComposerBar(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 8) {
            // Only show PENDING images attached for the message being typed right now (they fly into Project Context on send!)
            if !state.codexStagedImagePaths.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Text("Sending with message:")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(KORATheme.inkMuted)

                        ForEach(state.codexStagedImagePaths, id: \.self) { path in
                            HStack(spacing: 6) {
                                if let img = NSImage(contentsOfFile: path) {
                                    Image(nsImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 24, height: 24)
                                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                }
                                Text(URL(fileURLWithPath: path).lastPathComponent)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(KORATheme.inkPrimary)
                                    .lineLimit(1)
                                    .frame(maxWidth: 120)
                                Button {
                                    withAnimation(KORATheme.springSnappy) {
                                        state.removeCodexStagedImage(path)
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(KORATheme.inkMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.6)))
                        }
                    }
                    .padding(.horizontal, 22)
                }
            }

            HStack(alignment: .center, spacing: 10) {
                Button {
                    pickStagedImages()
                } label: {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(KORATheme.espresso)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Attach unlimited inspiration images (moves into Project Context when sent)")

                Button {
                    state.pasteCodexStagedImages()
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Paste image from clipboard")

                ZStack(alignment: .leading) {
                    if state.codexPromptDraft.isEmpty {
                        Text(
                            hasActiveProject
                            ? "Tell your team what to add, tweak, or build next (won't redo completed steps)…"
                            : "Describe your project, or drop inspo images anywhere…"
                        )
                            .font(.system(size: 13.5))
                            .foregroundStyle(KORATheme.inkMuted)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                    }
                    TextField("", text: bindable.codexPromptDraft, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1...4)
                        .padding(.vertical, 6)
                        .padding(.leading, 4)
                        .onSubmit {
                            state.sendCodexPrompt()
                        }
                }

                if state.isCodexRunning {
                    Button {
                        state.stopCodex()
                    } label: {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2).fill(Color.white).frame(width: 8, height: 8)
                            Text("Stop")
                        }
                    }
                    .buttonStyle(MonolithButtonStyle(prominent: true, compact: true, accent: KORATheme.cedarAccent))
                } else {
                    let canSend = !state.codexPromptDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || !state.codexStagedImagePaths.isEmpty
                    Button {
                        state.sendCodexPrompt()
                    } label: {
                        HStack(spacing: 6) {
                            Text(hasActiveProject ? "Send update" : (state.codexMode == .team ? "Start project" : "Run"))
                            Image(systemName: "arrow.up")
                                .font(.system(size: 10.5, weight: .bold))
                        }
                    }
                    .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                    .disabled(!canSend)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(KORATheme.plasterTint))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(KORATheme.hairlineStrong.opacity(0.5), lineWidth: 1))
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(KORATheme.graphite)
    }

    // MARK: - LENS 2: LIVE INTERACTIVE CHROMIUM BROWSER
    private func liveBrowserMonitor(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SableCircleButton(systemName: "chevron.left", size: 30) { state.codexBrowserBack() }
                SableCircleButton(systemName: "arrow.clockwise", size: 30) { state.codexBrowserReload() }

                HStack(spacing: 7) {
                    Image(systemName: state.isBrowserBusy ? "circle.dotted" : "lock.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(state.isBrowserBusy ? KORATheme.cedarAccent : KORATheme.inkMuted)
                    TextField("Enter a URL (e.g. https://news.ycombinator.com)…", text: bindable.browserURLInput)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .onSubmit { state.codexNavigate(url: state.browserURLInput) }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(Capsule().fill(KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

                Button("Go") { state.codexNavigate(url: state.browserURLInput) }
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
                                Circle().stroke(KORATheme.cedarAccent, lineWidth: 2).frame(width: 22, height: 22)
                                Circle().fill(KORATheme.cedarAccent).frame(width: 5, height: 5)
                            }
                            .position(x: cx, y: cy)
                            .animation(KORATheme.springFluid, value: cx)
                            .animation(KORATheme.springFluid, value: cy)
                            .allowsHitTesting(false)
                        }
                        .frame(width: renderW, height: renderH)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairlineStrong, lineWidth: 1))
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
                        Text("When your team researches live websites, watch the cursor click and extract data right here.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(KORATheme.inkSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 380)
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
                SableCircleButton(systemName: "chevron.up", size: 26) { state.codexBrowserScroll(-480) }
                SableCircleButton(systemName: "chevron.down", size: 26) { state.codexBrowserScroll(480) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
        }
    }

    // MARK: - LENS 3: PROJECT FOLDER & FILE INSPECTOR
    private var workspaceInspector: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(state.codexWorkspacePath.isEmpty ? "No folder yet" : URL(fileURLWithPath: state.codexWorkspacePath).lastPathComponent)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .lineLimit(1)
                    Spacer()
                    SableCircleButton(systemName: "arrow.clockwise", size: 26) { refreshWorkspaceListing() }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider().overlay(KORATheme.hairline)

                if state.codexWorkspacePath.isEmpty {
                    VStack(spacing: 10) {
                        Spacer()
                        Text("A project folder will be created in Downloads when you start, or choose an existing folder.")
                            .font(.system(size: 12))
                            .foregroundStyle(KORATheme.inkMuted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                        Button("Choose folder…") { pickCodexWorkspace() }
                            .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            if let mods = activeSession?.modifiedFiles, !mods.isEmpty {
                                Text("Created / updated")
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
            }
            .frame(width: 248)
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
                        Text("Select a file to preview its contents")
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
            openFileInInspector(name: name, fullPath: fullPath)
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

    private func openFileInInspector(name: String, fullPath: String) {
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
    }

    // MARK: - LENS 4: TEAM VAULT GALLERY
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
                    Text("Every specialist Sable creates for your projects is archived here for reuse.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)
                    Button("Create specialist") { showForgeSpecialistSheet = true }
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
                                        withAnimation(KORATheme.springSnappy) { state.togglePinVaultAgent(agent.id) }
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
                                    Text("\(agent.missionsCompleted) projects")
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.inkMuted)
                                }

                                if isExpanded {
                                    Divider().overlay(KORATheme.hairline)
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(agent.systemPrompt)
                                            .font(.system(size: 12))
                                            .foregroundStyle(KORATheme.inkSecondary)
                                            .textSelection(.enabled)
                                            .padding(12)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.plasterTint))

                                        HStack {
                                            Spacer()
                                            Button("Remove") {
                                                withAnimation(KORATheme.springSnappy) { state.deleteVaultAgent(agent.id) }
                                            }
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(KORATheme.alertCrimson)
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(isPinned ? KORATheme.tileOak.opacity(0.45) : KORATheme.plasterTint.opacity(0.6)))
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(isPinned ? KORATheme.oakWarm : KORATheme.hairline, lineWidth: 1))
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    // MARK: - Helpers
    private func accentColor(_ token: String) -> Color {
        switch token.lowercased() {
        case "emerald": return KORATheme.statusEmerald
        case "amber":   return KORATheme.thermalAmber
        case "chrome":  return KORATheme.espresso
        default:        return KORATheme.oakDeep
        }
    }

    private func colorFromHex(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let val = UInt64(cleaned, radix: 16) else { return KORATheme.tileOak }
        return Color(
            red: Double((val >> 16) & 0xFF) / 255.0,
            green: Double((val >> 8) & 0xFF) / 255.0,
            blue: Double(val & 0xFF) / 255.0
        )
    }

    private func refreshWorkspaceListing() {
        guard !state.codexWorkspacePath.isEmpty else {
            workspaceFiles = []
            return
        }
        let items = (try? FileManager.default.contentsOfDirectory(atPath: state.codexWorkspacePath)) ?? []
        workspaceFiles = items.filter { !$0.hasPrefix(".") }.sorted()
    }

    private func pickCodexWorkspace() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.message = "Choose an existing project folder (or cancel to auto-create one in Downloads)"
        if panel.runModal() == .OK, let url = panel.url {
            state.setCustomCodexWorkspace(url.path)
            refreshWorkspaceListing()
        }
    }

    private func pickStagedImages() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .folder]
        panel.message = "Select as many inspiration images (or folders) as you like"
        if panel.runModal() == .OK {
            state.addCodexStagedImages(urls: panel.urls)
        }
    }

    private func pickContextImagesDirectly() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .folder]
        panel.message = "Add inspiration images directly into Project Context"
        if panel.runModal() == .OK {
            state.addCodexContextImagesDirectly(urls: panel.urls)
        }
    }

    private func handleInspoDrop(providers: [NSItemProvider]) -> Bool {
        var matched = false
        let alreadyActive = hasActiveProject
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            matched = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                Task { @MainActor in
                    if alreadyActive {
                        state.addCodexContextImagesDirectly(urls: [url])
                    } else {
                        state.addCodexStagedImages(urls: [url])
                    }
                }
            }
        }
        return matched
    }
}

// MARK: - Unified Process Step Card (With Nested Live Activity Steps!)
private struct ProcessStepCard: View {
    let task: DevPlanTask
    let activityEvents: [CodexEvent]
    let isActiveNow: Bool
    let liveActionText: String
    let onPreviewImage: (String) -> Void
    let onOpenBrowser: () -> Void

    @State private var expanded: Bool = false

    private var statusColor: Color {
        switch task.status {
        case .queued:  return KORATheme.inkMuted
        case .working: return KORATheme.cedarAccent
        case .done:    return KORATheme.statusEmerald
        case .failed:  return KORATheme.alertCrimson
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                // Status Icon
                if task.status == .done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(KORATheme.statusEmerald)
                } else if isActiveNow || task.status == .working {
                    TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 7)
                } else {
                    Circle()
                        .strokeBorder(KORATheme.inkMuted.opacity(0.55), lineWidth: 1.5)
                        .frame(width: 14, height: 14)
                }

                Text(task.id)
                    .font(.system(size: 10.5, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(KORATheme.oakDeep)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(KORATheme.tileOak.opacity(0.75)))

                Text(task.title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .lineLimit(1)

                if task.isFollowUp {
                    Text("Follow-up")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(KORATheme.statusEmerald)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(KORATheme.tileSage.opacity(0.75)))
                }

                Spacer()

                Text(task.assignedAgentName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KORATheme.graphite))

                if let dt = task.durationSec {
                    Text(String(format: "%.1fs", dt))
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(KORATheme.inkMuted)
                }

                if !activityEvents.isEmpty || !task.outputSummary.isEmpty {
                    Button {
                        withAnimation(KORATheme.springSnappy) { expanded.toggle() }
                    } label: {
                        Image(systemName: (expanded || isActiveNow) ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Live Working Pulse Row when this step is executing right now!
            if isActiveNow && !liveActionText.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(KORATheme.cedarAccent)
                    Text(liveActionText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KORATheme.oakDeep)
                    Spacer()
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(KORATheme.graphite))
            }

            // Nested Live Activity Steps & Output
            if expanded || isActiveNow {
                if !activityEvents.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(activityEvents) { ev in
                            InlineActivityRow(
                                event: ev,
                                onPreviewImage: onPreviewImage,
                                onOpenBrowser: ev.kind == .browserAction ? onOpenBrowser : nil
                            )
                        }
                    }
                }

                if !task.outputSummary.isEmpty && task.status == .done {
                    Text(task.outputSummary)
                        .font(.system(size: 12))
                        .lineSpacing(2.5)
                        .foregroundStyle(KORATheme.inkSecondary)
                        .textSelection(.enabled)
                        .padding(11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
                }
            }
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isActiveNow ? KORATheme.tileOak.opacity(0.45) : KORATheme.plasterTint.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(isActiveNow ? KORATheme.oakDeep.opacity(0.65) : KORATheme.hairline, lineWidth: isActiveNow ? 1.5 : 1)
        )
    }
}

// MARK: - Compact Inline Activity Row Inside Each Process Task
private struct InlineActivityRow: View {
    let event: CodexEvent
    var onPreviewImage: ((String) -> Void)? = nil
    var onOpenBrowser: (() -> Void)? = nil
    @State private var showBody: Bool = false

    private var iconName: String {
        switch event.kind {
        case .codeEdit:       return "doc.text.fill"
        case .terminal:       return "terminal"
        case .webSearch:      return "magnifyingglass"
        case .browserAction:  return "cursorarrow.click"
        case .dataExtracted:  return "tablecells"
        case .inspoBrief:     return "eye"
        case .generatedImage: return "photo"
        case .error:          return "exclamationmark.triangle.fill"
        default:              return "circle.fill"
        }
    }

    private var iconColor: Color {
        switch event.kind {
        case .codeEdit:       return KORATheme.statusEmerald
        case .browserAction:  return KORATheme.cedarAccent
        case .error:          return KORATheme.alertCrimson
        default:              return KORATheme.oakDeep
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: iconName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: 16)
                Text(event.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .lineLimit(1)
                if let dt = event.durationSec {
                    Text(String(format: "%.1fs", dt))
                        .font(.system(size: 10))
                        .monospacedDigit()
                        .foregroundStyle(KORATheme.inkMuted)
                }
                Spacer()
                if let onOpenBrowser {
                    Button("View browser") { onOpenBrowser() }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(KORATheme.oakDeep)
                        .buttonStyle(.plain)
                }
                if !event.body.isEmpty {
                    Button(showBody ? "Hide" : "Details") {
                        withAnimation(KORATheme.springSnappy) { showBody.toggle() }
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(KORATheme.inkMuted)
                    .buttonStyle(.plain)
                }
            }

            if event.kind == .generatedImage, let path = event.imagePaths.first, let img = NSImage(contentsOfFile: path) {
                Button { onPreviewImage?(path) } label: {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 140, height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if showBody && !event.body.isEmpty {
                Text(event.body)
                    .font(KORATheme.codeFont(10.5))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .textSelection(.enabled)
                    .lineLimit(18)
                    .padding(9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(KORATheme.plasterTint))
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
    }
}

// MARK: - Manual Specialist Forge Sheet
private struct ForgeVaultAgentSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var specialty = "DESIGN"
    @State private var tagline = ""
    @State private var systemPrompt = "You are a thoughtful specialist inside Sable Studio."
    @State private var skillsText = "Design, Coding, Verification"
    @State private var accent = "cyan"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create a specialist")
                .font(KORATheme.serif(22, weight: .regular))
                .foregroundStyle(KORATheme.inkPrimary)

            HStack(spacing: 10) {
                TextField("Name (e.g. UI Designer)", text: $name)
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
                        specialty: specialty.isEmpty ? "SPECIALIST" : specialty.uppercased(),
                        tagline: tagline.isEmpty ? "Custom specialist saved in your Vault" : tagline,
                        systemPrompt: systemPrompt,
                        skills: skills.isEmpty ? ["Craft", "Execution"] : skills,
                        preferredTools: CodexOrchestrator.allToolNames,
                        accentToken: accent
                    )
                    state.addCustomVaultAgent(agent)
                    dismiss()
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(24)
        .frame(width: 480)
        .background(KORATheme.graphite)
    }
}

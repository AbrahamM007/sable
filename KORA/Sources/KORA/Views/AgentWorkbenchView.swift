import AppKit
import SwiftUI

struct AgentWorkbenchView: View {
    @Environment(AppState.self) private var state
    @State private var showNewAgentSheet = false

    var body: some View {
        @Bindable var bindable = state

        HStack(spacing: 16) {
            agentRosterSidebar
                .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)

            VStack(spacing: 0) {
                if let agent = state.selectedAgent {
                    agentConfigHeader(agent: agent)
                    Divider().overlay(KORATheme.hairline)
                }

                executionTraceStage

                goalInputBar(bindable: _bindable)
            }
            .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .padding(.top, 4)
        .sheet(isPresented: $showNewAgentSheet) {
            NewAgentSheet()
                .environment(state)
        }
    }

    private func avatarStyle(for agent: AgentProfile) -> (EditorialSketchKind, Color) {
        let lower = agent.name.lowercased()
        if lower.contains("architect") || lower.contains("system") {
            return (.archWindow, KORATheme.tileOak)
        } else if lower.contains("research") || lower.contains("analyst") {
            return (.botanicalBranch, KORATheme.tileSage)
        } else if lower.contains("creative") || lower.contains("design") {
            return (.ceramicVessel, KORATheme.tileClay)
        }
        return (.studioCompass, KORATheme.tileStone)
    }

    // MARK: - Left Helper Roster & Recent Runs
    private var agentRosterSidebar: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Helpers")
                    .font(KORATheme.serif(20, weight: .regular))
                    .foregroundStyle(KORATheme.inkPrimary)
                Spacer()
                SableCircleButton(systemName: "plus", size: 30) {
                    showNewAgentSheet = true
                }
                .help("Create custom helper")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider().overlay(KORATheme.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(state.agents) { agent in
                        let selected = agent.id == state.selectedAgentId
                        let (sketch, tileColor) = avatarStyle(for: agent)
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(selected ? Color.white.opacity(0.14) : tileColor)
                                    .frame(width: 44, height: 44)
                                EditorialInkArt(
                                    kind: sketch,
                                    inkColor: selected ? KORATheme.oakLight : KORATheme.espresso,
                                    size: 30
                                )
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(agent.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkPrimary)
                                    .lineLimit(1)
                                Text(agent.role)
                                    .font(.system(size: 11))
                                    .foregroundStyle(selected ? Color.white.opacity(0.70) : KORATheme.inkSecondary)
                                    .lineLimit(1)
                                Text("\(agent.enabledTools.count) abilities")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(selected ? KORATheme.oakLight : KORATheme.oakDeep)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(selected ? KORATheme.espresso : KORATheme.plasterTint.opacity(0.65))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(selected ? Color.clear : KORATheme.hairline, lineWidth: 1)
                        )
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(selected ? 0.14 : 0.02), radius: selected ? 10 : 3, y: selected ? 4 : 1)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(KORATheme.springSnappy) {
                                state.selectedAgentId = agent.id
                            }
                        }
                    }

                    if !state.agentRuns.isEmpty {
                        Text("Recent runs")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(KORATheme.inkMuted)
                            .padding(.top, 16)
                            .padding(.bottom, 4)
                            .padding(.horizontal, 6)

                        ForEach(state.agentRuns.prefix(12)) { run in
                            let selected = run.id == state.activeRunId
                            VStack(alignment: .leading, spacing: 3) {
                                Text(run.goal)
                                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                                    .foregroundStyle(selected ? KORATheme.inkPrimary : KORATheme.inkSecondary)
                                    .lineLimit(1)
                                HStack {
                                    Text(run.agentName)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(KORATheme.inkMuted)
                                    Spacer()
                                    Text("\(run.steps.count) steps")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(KORATheme.oakDeep)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(selected ? KORATheme.tileOak.opacity(0.6) : Color.clear)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(KORATheme.springSnappy) {
                                    state.activeRunId = run.id
                                }
                            }
                        }
                    }
                }
                .padding(12)
            }
        }
        .frame(width: 276)
    }

    // MARK: - Active Helper Configuration & Abilities Strip
    private func agentConfigHeader(agent: AgentProfile) -> some View {
        let (sketch, tileColor) = avatarStyle(for: agent)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(tileColor)
                        .frame(width: 42, height: 42)
                    EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 28)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(agent.name)
                        .font(KORATheme.serif(19, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text(agent.role)
                        .font(.system(size: 12))
                        .foregroundStyle(KORATheme.inkSecondary)
                }

                Spacer()

                // Model Selector Pill
                Menu {
                    ForEach(state.ollamaModels) { model in
                        Button(model.name) {
                            updateSelectedAgent { $0.modelName = model.name }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                        Text(agent.modelName)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KORATheme.inkPrimary)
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

                // Workspace Picker Pill
                Button {
                    pickWorkspaceFolder()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                            .font(.system(size: 11))
                        Text(URL(fileURLWithPath: agent.workspacePath).lastPathComponent)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(KORATheme.inkSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6.5)
                    .background(Capsule().fill(KORATheme.plasterTint))
                    .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Folder: \(agent.workspacePath)")
            }

            // Calm Title-Case Interactive Abilities Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(AgentToolID.allCases) { tool in
                        let armed = agent.enabledTools.contains(tool)
                        Button {
                            withAnimation(KORATheme.springSnappy) {
                                updateSelectedAgent { profile in
                                    if let idx = profile.enabledTools.firstIndex(of: tool) {
                                        profile.enabledTools.remove(at: idx)
                                    } else {
                                        profile.enabledTools.append(tool)
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(armed ? KORATheme.statusEmerald : KORATheme.inkMuted.opacity(0.35))
                                    .frame(width: 5.5, height: 5.5)
                                Image(systemName: tool.symbol)
                                    .font(.system(size: 10.5))
                                Text(tool.displayName)
                                    .font(.system(size: 11.5, weight: armed ? .medium : .regular))
                            }
                            .foregroundStyle(armed ? KORATheme.inkPrimary : KORATheme.inkMuted)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(armed ? KORATheme.tileOak.opacity(0.6) : KORATheme.plasterTint.opacity(0.65)))
                            .overlay(Capsule().strokeBorder(armed ? KORATheme.oakWarm.opacity(0.55) : KORATheme.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
    }

    // MARK: - Live Execution Trace / Editorial Helper Canvas
    private var executionTraceStage: some View {
        Group {
            if let run = state.activeRun {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            TelemetryLED(
                                color: state.isAgentRunning ? KORATheme.cedarAccent : KORATheme.statusEmerald,
                                pulsing: state.isAgentRunning,
                                size: 6.5
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(run.agentName)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(KORATheme.oakDeep)
                                Text(run.goal)
                                    .font(KORATheme.serif(18, weight: .regular))
                                    .foregroundStyle(KORATheme.inkPrimary)
                            }
                            Spacer()
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(KORATheme.tileOak.opacity(0.42)))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))

                        ForEach(run.steps) { step in
                            AgentStepCard(step: step)
                                .transition(.opacity.combined(with: .offset(y: 6)))
                        }

                        if state.isAgentRunning {
                            HStack(spacing: 8) {
                                TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 5.5)
                                Text("\(run.agentName) is working through local tools…")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(KORATheme.inkSecondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(KORATheme.plasterTint))
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: 860)
                    .frame(maxWidth: .infinity)
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        let current = state.selectedAgent
                        let (sketch, _) = current.map { avatarStyle(for: $0) } ?? (.archWindow, KORATheme.tileOak)

                        // Warm Architectural Wood Hero Card
                        ZStack {
                            WoodSurfaceView(tone: .paleOak, cornerRadius: 24)
                                .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.12), radius: 18, y: 8)

                            HStack(spacing: 22) {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 6) {
                                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                                        Text("\(current?.enabledTools.count ?? 0) local abilities armed")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(KORATheme.espresso)
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white.opacity(0.88)))

                                    Text(current?.name ?? "Autonomous Helpers")
                                        .font(KORATheme.serif(28, weight: .regular))
                                        .foregroundStyle(KORATheme.espresso)

                                    Text("Delegate multi-step file reading, writing, local scripts, or image & video creation — all privately on your Mac.")
                                        .font(.system(size: 13))
                                        .lineSpacing(3)
                                        .foregroundStyle(KORATheme.walnutDeep.opacity(0.85))
                                        .frame(maxWidth: 430, alignment: .leading)
                                }

                                Spacer()

                                EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 108)
                                    .padding(.trailing, 8)
                            }
                            .padding(26)
                        }

                        // Starter Missions (Mercer Street Card Rhythm!)
                        VStack(alignment: .leading, spacing: 10) {
                            SableSectionHeader("Suggested tasks")

                            SableStarterRow(
                                sketch: .archWindow,
                                tileColor: KORATheme.tileOak,
                                title: "Summarize this workspace",
                                subtitle: "Audit project files and write a clear architecture overview in markdown."
                            ) {
                                state.agentGoalDraft = "Audit this workspace and summarize its architecture in a markdown brief"
                                state.launchAgentRun()
                            }

                            SableStarterRow(
                                sketch: .studioCompass,
                                tileColor: KORATheme.tileSage,
                                title: "Benchmark your Apple M4",
                                subtitle: "Write and run a quick Python script measuring local matrix multiply speed."
                            ) {
                                state.agentGoalDraft = "Write and run a Python benchmark measuring Apple M4 matrix multiply speed"
                                state.launchAgentRun()
                            }

                            SableStarterRow(
                                sketch: .ceramicVessel,
                                tileColor: KORATheme.tileClay,
                                title: "Create a gallery concept image",
                                subtitle: "Art-direct and generate a sunlit concrete & timber architectural still."
                            ) {
                                state.agentGoalDraft = "Generate a sunlit architectural concept image of white concrete and warm oak"
                                state.launchAgentRun()
                            }
                        }
                    }
                    .padding(28)
                    .frame(maxWidth: 780)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Floating Rounded Pill Goal Composer
    private func goalInputBar(bindable: Bindable<AppState>) -> some View {
        HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                if state.agentGoalDraft.isEmpty {
                    Text("Ask \(state.selectedAgent?.name ?? "your helper") to complete a task…")
                        .font(.system(size: 13.5))
                        .foregroundStyle(KORATheme.inkMuted)
                        .padding(.leading, 6)
                        .allowsHitTesting(false)
                }
                TextField("", text: bindable.agentGoalDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .padding(.vertical, 6)
                    .padding(.leading, 6)
                    .onSubmit {
                        state.launchAgentRun()
                    }
            }

            if state.isAgentRunning {
                Button {
                    state.stopAgent()
                } label: {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(Color.white).frame(width: 8, height: 8)
                        Text("Stop")
                    }
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true, accent: KORATheme.cedarAccent))
            } else {
                let canRun = !state.agentGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                Button {
                    state.launchAgentRun()
                } label: {
                    HStack(spacing: 6) {
                        Text("Run")
                        Image(systemName: "arrow.up")
                            .font(.system(size: 10.5, weight: .bold))
                    }
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                .disabled(!canRun)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(KORATheme.plasterTint))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1))
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
        .padding(.top, 8)
    }

    private func updateSelectedAgent(_ mutate: (inout AgentProfile) -> Void) {
        guard let idx = state.agents.firstIndex(where: { $0.id == state.selectedAgentId }) else { return }
        mutate(&state.agents[idx])
        state.persistVault()
    }

    private func pickWorkspaceFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url {
            updateSelectedAgent { $0.workspacePath = url.path }
        }
    }
}

private struct AgentStepCard: View {
    let step: AgentStep
    @State private var expanded: Bool = true

    private var accentColor: Color {
        switch step.kind {
        case .thought:    return KORATheme.inkMuted
        case .toolCall:   return KORATheme.oakDeep
        case .toolResult: return KORATheme.statusEmerald
        case .answer:     return KORATheme.espresso
        case .error:      return KORATheme.alertCrimson
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Circle()
                    .fill(accentColor)
                    .frame(width: 7, height: 7)
                Text(step.title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)

                if let dt = step.durationSec {
                    Text(String(format: "· %.2fs", dt))
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(KORATheme.inkMuted)
                }

                Spacer()

                if step.kind != .answer {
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

            if expanded || step.kind == .answer {
                if step.kind == .answer {
                    StructuredMarkdownView(text: step.body)
                        .padding(.top, 2)
                } else {
                    Text(step.body)
                        .font(KORATheme.codeFont(11))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(11)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.graphite))
                }

                if let mediaPath = step.mediaPath, mediaPath.hasSuffix(".png"), let img = NSImage(contentsOfFile: mediaPath) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairlineStrong, lineWidth: 1))
                        .padding(.top, 4)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(step.kind == .answer ? KORATheme.tileOak.opacity(0.32) : KORATheme.plasterTint.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(KORATheme.hairline, lineWidth: 1)
        )
        .onAppear {
            if step.kind == .thought { expanded = false }
        }
    }
}

private struct NewAgentSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var role = ""
    @State private var systemPrompt = "You are a thoughtful local helper running privately on this Mac."
    @State private var selectedTools: Set<AgentToolID> = [.listDirectory, .readFile, .writeFile, .systemInfo]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create a helper")
                .font(KORATheme.serif(22, weight: .regular))
                .foregroundStyle(KORATheme.inkPrimary)

            TextField("Name (e.g. Writing Editor)", text: $name)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))

            TextField("Short role subtitle", text: $role)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline))

            SablePromptWell(text: $systemPrompt, placeholder: "Instructions for this helper…", height: 92)

            SableSectionHeader("Abilities")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(AgentToolID.allCases) { tool in
                    let on = selectedTools.contains(tool)
                    Button {
                        if on { selectedTools.remove(tool) } else { selectedTools.insert(tool) }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: tool.symbol)
                                .font(.system(size: 11))
                            Text(tool.displayName)
                                .font(.system(size: 12, weight: on ? .semibold : .regular))
                            Spacer()
                            if on {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(KORATheme.statusEmerald)
                            }
                        }
                        .foregroundStyle(on ? KORATheme.inkPrimary : KORATheme.inkMuted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(on ? KORATheme.tileOak.opacity(0.6) : KORATheme.plasterTint))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(KORATheme.hairline))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                Button("Create helper") {
                    let profile = AgentProfile(
                        name: name.isEmpty ? "Custom Helper" : name,
                        role: role.isEmpty ? "Local personal assistant" : role,
                        systemPrompt: systemPrompt,
                        modelName: state.selectedChatModel,
                        enabledTools: Array(selectedTools),
                        workspacePath: FileManager.default.homeDirectoryForCurrentUser.path
                    )
                    state.agents.append(profile)
                    state.selectedAgentId = profile.id
                    state.persistVault()
                    dismiss()
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(24)
        .frame(width: 460)
        .background(KORATheme.graphite)
    }
}

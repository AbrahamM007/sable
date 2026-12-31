import SwiftUI

struct MainWorkspaceView: View {
    @Environment(AppState.self) private var state
    @Namespace private var navNamespace

    var body: some View {
        ZStack {
            // Tactile cast architectural white concrete GPU backdrop
            MetalAtmosphereView(
                mode: state.isAnyInferenceActive ? .activeInference : .ambientChassis,
                intensity: state.isAnyInferenceActive ? 0.95 : 0.72
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                floatingEditorialHeader

                // Calm one-click Local AI reconnect / setup banner (ONLY shown if Ollama is offline after boot)
                if !state.showLaunchSequence && (!state.ollamaOnline || state.isSettingUpLocalAI) {
                    localAISetupBanner
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Active Space Canvas (full-bleed on textured white concrete)
                ZStack {
                    switch state.activeStudio {
                    case .chat:
                        ChatStudioView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    case .codex:
                        CodexStudioView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    case .image:
                        ImageStudioView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    case .video:
                        VideoLabView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    case .agents:
                        AgentWorkbenchView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    case .vault:
                        ModelVaultView()
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(KORATheme.springFluid, value: state.activeStudio)
            }

            // Floating Quick Search Palette (⌘K)
            if state.showCommandPalette {
                CommandPaletteView()
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(50)
            }

            // Interactive Editorial Sable Walkthrough Overlay
            if state.showWalkthrough {
                WalkthroughSheetView()
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(55)
            }

            // Mercer-Street-Style Deep Espresso Floating Toast / Status Pill
            if let toast = state.toastMessage {
                VStack {
                    Spacer()
                    HStack(spacing: 10) {
                        Circle()
                            .fill(KORATheme.cedarAccent)
                            .frame(width: 8, height: 8)
                        Text(toast)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(KORATheme.espresso))
                    .shadow(color: Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.24), radius: 18, y: 8)
                    .padding(.bottom, 26)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(60)
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Airy Borderless Editorial Header (Mercer Street Capsule Rhythm)
    private var floatingEditorialHeader: some View {
        HStack(spacing: 14) {
            // Left: Clearance for macOS traffic lights + Sable sculptural wood emblem & serif wordmark
            HStack(spacing: 9) {
                KORAMark(size: 24, revealProgress: 1.0, showDatumDot: true)
                Text("Sable")
                    .font(KORATheme.serif(20, weight: .regular))
                    .tracking(0.4)
                    .foregroundStyle(KORATheme.inkPrimary)
            }
            .padding(.leading, 74)

            Spacer()

            // Center: Floating Capsule Studio Pill Bar (Active = Deep Espresso, Inactive = Crisp White)
            HStack(spacing: 6) {
                ForEach(KORAStudio.allCases) { studio in
                    HeaderStudioPill(
                        studio: studio,
                        isSelected: state.activeStudio == studio,
                        namespace: navNamespace
                    ) {
                        withAnimation(KORATheme.springFluid) {
                            state.activeStudio = studio
                        }
                    }
                }
            }
            .padding(4)
            .background(
                Capsule()
                    .fill(KORATheme.obsidian.opacity(0.75))
                    .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
            )

            Spacer()

            // Right: Crisp White Circular Gallery Icon Buttons
            HStack(spacing: 8) {
                if state.isAnyInferenceActive {
                    HStack(spacing: 6) {
                        TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 5)
                        Text("Working")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(KORATheme.espresso))
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                }

                Button {
                    withAnimation(KORATheme.springFluid) {
                        state.activeStudio = .chat
                        state.newConversation()
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.06), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .help("New conversation (⌘N)")

                Button {
                    state.openWalkthrough()
                } label: {
                    Image(systemName: "questionmark")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.06), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .help("Sable Walkthrough & Guide")

                Button {
                    withAnimation(KORATheme.springSnappy) {
                        state.showCommandPalette.toggle()
                    }
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                        .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.06), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .help("Quick search (⌘K)")
            }
            .padding(.trailing, 20)
        }
        .frame(height: 62)
    }

    private var localAISetupBanner: some View {
        let installed = OllamaClient.isInstalledLocally()
        return HStack(spacing: 12) {
            TelemetryLED(
                color: state.isSettingUpLocalAI ? KORATheme.cedarAccent : KORATheme.thermalAmber,
                pulsing: state.isSettingUpLocalAI,
                size: 6
            )

            VStack(alignment: .leading, spacing: 2) {
                if state.isSettingUpLocalAI {
                    Text(state.localAISetupStatus.isEmpty ? "Setting up local AI engine…" : state.localAISetupStatus)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                } else if installed {
                    Text("Local AI server is asleep")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text("Start Ollama locally so Ask, Studio, and Helpers can connect right away.")
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkSecondary)
                } else {
                    Text("One-time local AI setup needed on this Mac")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text("Sable can automatically install and start the local AI runtime (Ollama + Apple Silicon engine) with one click.")
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkSecondary)
                }
            }

            Spacer()

            if !state.isSettingUpLocalAI {
                Button(installed ? "Connect now" : "Set up automatically") {
                    state.runOneClickLocalSetup()
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(KORATheme.tileOak.opacity(0.65)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.oakWarm.opacity(0.55), lineWidth: 1))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

private struct HeaderStudioPill: View {
    let studio: KORAStudio
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(studio.title)
                .font(.system(size: 12.5, weight: isSelected ? .medium : .regular))
                .foregroundStyle(isSelected ? Color(red: 0.99, green: 0.98, blue: 0.96) : (isHovered ? KORATheme.inkPrimary : KORATheme.inkSecondary))
                .padding(.horizontal, 15)
                .padding(.vertical, 7)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(KORATheme.espresso)
                            .shadow(color: Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.22), radius: 8, y: 3)
                            .matchedGeometryEffect(id: "ActiveStudioCapsule", in: namespace)
                    } else if isHovered {
                        Capsule()
                            .fill(KORATheme.graphite.opacity(0.85))
                    } else {
                        Capsule()
                            .fill(KORATheme.graphite.opacity(0.55))
                    }
                }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("\(studio.fullTitle) (⌘\(studio.shortcutKey))")
    }
}

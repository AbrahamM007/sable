import AppKit
import AVFoundation
import AVKit
import SwiftUI
import UniformTypeIdentifiers

struct VideoLabView: View {
    @Environment(AppState.self) private var state
    @Namespace private var modeNamespace

    @State private var player: AVPlayer? = nil
    @State private var loopEnabled: Bool = true
    @State private var loopObserver: NSObjectProtocol? = nil
    @State private var compareOriginal: Bool = false
    @State private var isDropTargeted: Bool = false
    @State private var showModelPopover: Bool = false

    private struct VideoPreset: Identifiable {
        let id: String
        let label: String
        let detail: String
        let w: Int
        let h: Int
        let frames: Int
        let ratioW: CGFloat
        let ratioH: CGFloat
    }

    private let presets: [VideoPreset] = [
        VideoPreset(id: "fast",     label: "Quick",    detail: "320p", w: 480, h: 320, frames: 17, ratioW: 3, ratioH: 2),
        VideoPreset(id: "cinema",   label: "Cinema",   detail: "480p", w: 640, h: 384, frames: 25, ratioW: 16, ratioH: 10),
        VideoPreset(id: "vertical", label: "Vertical", detail: "9:16", w: 320, h: 480, frames: 17, ratioW: 2, ratioH: 3),
    ]

    private let motionPrompts: [(String, String)] = [
        ("Ocean mist", "Slow cinematic dolly shot across volcanic sea cliffs as silver ocean mist drifts over calm dark water at twilight, gentle 24fps film grain"),
        ("Studio macro", "Slow-motion rotation of a handmade ceramic vessel on white oak under warm window light, soft architectural shadows"),
        ("Sunlit atrium", "Quiet morning sunlight sweeping across a minimalist white concrete atrium with tall timber shadows, smooth slow pan"),
    ]

    private let outpaintPrompts: [(String, String)] = [
        ("Natural match", "Seamlessly extend the surrounding environment outward with identical lighting, color grade, perspective, lens grain, and coherent camera motion"),
        ("Warm evening", "Extend into a calm warm evening backdrop with natural architectural depth, gentle bokeh, and matching camera motion"),
        ("Open horizon", "Expand the horizon smoothly into sweeping natural landscape and soft atmospheric light matching the source footage"),
    ]

    var body: some View {
        @Bindable var bindable = state

        HStack(spacing: 16) {
            VStack(spacing: 0) {
                modeSegmentedHeader

                if state.videoLabMode == .synthesize {
                    synthesizeControlDeck(bindable: _bindable)
                } else {
                    outpaintControlDeck(bindable: _bindable)
                }
            }
            .frame(width: 356)
            .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)

            VStack(spacing: 14) {
                monitorStage
                    .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
                if !state.generatedVideos.isEmpty {
                    videoReel
                        .monolithCard(radius: 22, fill: KORATheme.graphite)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .padding(.top, 4)
        .onAppear {
            loadPlayerForSelected()
        }
        .onChange(of: state.selectedVideoId) { _, _ in
            compareOriginal = false
            loadPlayerForSelected()
        }
        .onChange(of: compareOriginal) { _, _ in
            loadPlayerForSelected()
        }
        .onDisappear {
            cleanupPlayer()
        }
    }

    // MARK: - Top Mode Switch (Create | Expand)
    private var modeSegmentedHeader: some View {
        HStack(spacing: 4) {
            ForEach(VideoLabMode.allCases) { mode in
                let active = state.videoLabMode == mode
                Button {
                    withAnimation(KORATheme.springSnappy) {
                        state.videoLabMode = mode
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: mode == .synthesize ? "film" : "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                        Text(mode.title)
                            .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                    }
                    .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if active {
                            Capsule()
                                .fill(KORATheme.espresso)
                                .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.18), radius: 8, y: 3)
                                .matchedGeometryEffect(id: "VideoLabModePill", in: modeNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Capsule().fill(KORATheme.plasterTint))
        .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - EXPAND (OUTPAINT) Control Deck (Wan 2.1 VACE 1.3B)
    private func outpaintControlDeck(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Warm Wood-Tinted Engine Banner
                    ZStack {
                        WoodSurfaceView(tone: .paleOak, cornerRadius: 18)
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.white.opacity(0.75))
                                    .frame(width: 38, height: 38)
                                EditorialInkArt(kind: .motionRibbon, inkColor: KORATheme.espresso, size: 26)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Wan 2.1 VACE")
                                    .font(KORATheme.serif(15.5, weight: .regular))
                                    .foregroundStyle(KORATheme.espresso)
                                HStack(spacing: 5) {
                                    let vaceCached = state.videoModels.first(where: { $0.id == "wan2.1-vace-1.3b" })?.installed ?? false
                                    Circle()
                                        .fill(vaceCached ? KORATheme.statusEmerald : KORATheme.thermalAmber)
                                        .frame(width: 6, height: 6)
                                    Text("Full-length streaming expansion")
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.walnutDeep.opacity(0.82))
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                    }

                    // Source Video Picker / Drop Slot
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Source video") {
                            if state.outpaintSourcePath != nil {
                                Button("Change") { pickSourceVideo() }
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(KORATheme.oakDeep)
                                    .buttonStyle(.plain)
                            }
                        }

                        SableDropSlot(
                            title: state.outpaintProbe.map { URL(fileURLWithPath: $0.path).lastPathComponent } ?? "Drop or choose a clip",
                            subtitle: state.outpaintProbe.map { "\($0.width)×\($0.height) · \(String(format: "%.0f", $0.fps)) fps · \(String(format: "%.1fs", $0.durationSec))" } ?? "MP4 or MOV — full video supported",
                            symbol: "film.stack",
                            previewImagePath: state.outpaintProbe?.previewPath,
                            tileColor: KORATheme.tileClay,
                            isTargeted: isDropTargeted,
                            onPick: { pickSourceVideo() }
                        )
                        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                            handleVideoDrop(providers: providers)
                        }
                    }

                    // Aspect Expansion Presets
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Quick framing")
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                            ForEach(OutpaintAspectPreset.allCases) { preset in
                                Button {
                                    withAnimation(KORATheme.springSnappy) {
                                        state.applyOutpaintPreset(preset)
                                    }
                                } label: {
                                    Text(preset.rawValue)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(KORATheme.inkPrimary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(KORATheme.plasterTint))
                                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Directional Canvas Expansion Sliders
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Expand edges")
                        expansionSlider(label: "Left", symbol: "arrow.left", value: bindable.outpaintExpandLeft)
                        expansionSlider(label: "Right", symbol: "arrow.right", value: bindable.outpaintExpandRight)
                        expansionSlider(label: "Top", symbol: "arrow.up", value: bindable.outpaintExpandTop)
                        expansionSlider(label: "Bottom", symbol: "arrow.down", value: bindable.outpaintExpandBottom)
                    }

                    // Scene Continuation Prompt
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Scene continuation", subtitle: "Optional — blank matches automatically")

                        SablePromptWell(
                            text: bindable.outpaintPrompt,
                            placeholder: "Describe what fills the newly expanded edges…",
                            height: 82
                        )

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(outpaintPrompts, id: \.0) { label, text in
                                    SableChip(title: label, symbol: "sparkle") {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.outpaintPrompt = text
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Length & Quality Controls
                    VStack(alignment: .leading, spacing: 12) {
                        SableSectionHeader("Duration & finish")

                        HStack(spacing: 6) {
                            SableChip(
                                title: fullVideoLabel,
                                symbol: "infinity",
                                isSelected: state.outpaintFullVideo
                            ) {
                                withAnimation(KORATheme.springSnappy) { state.outpaintFullVideo = true }
                            }
                            SableChip(
                                title: "Test \(Int(state.outpaintTestSeconds))s",
                                isSelected: !state.outpaintFullVideo
                            ) {
                                withAnimation(KORATheme.springSnappy) { state.outpaintFullVideo = false }
                            }
                        }

                        if !state.outpaintFullVideo {
                            VStack(alignment: .leading, spacing: 6) {
                                SableSectionHeader("Test length") {
                                    SableStepper(
                                        value: Binding(
                                            get: { Int(state.outpaintTestSeconds) },
                                            set: { state.outpaintTestSeconds = Double($0) }
                                        ),
                                        range: 2...30,
                                        suffix: "sec"
                                    )
                                }
                                SableSlider(value: bindable.outpaintTestSeconds, range: 2...30, step: 1)
                            }
                        }

                        HStack(spacing: 6) {
                            fpsPill(label: "10 fps", fps: 10)
                            fpsPill(label: "16 fps", fps: 16)
                            fpsPill(label: "24 fps", fps: 24)
                        }

                        HStack(spacing: 6) {
                            qualityPill(label: "512 px", dim: 512)
                            qualityPill(label: "640 px", dim: 640)
                            qualityPill(label: "832 px", dim: 832)
                        }

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Steps")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(KORATheme.inkSecondary)
                                SableStepper(value: bindable.outpaintSteps, range: 8...35)
                            }
                            Spacer()
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Seam blend")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(KORATheme.inkSecondary)
                                SableStepper(value: bindable.outpaintFeatherPx, range: 0...24, step: 2, suffix: "px")
                            }
                        }

                        HStack(spacing: 8) {
                            vfxTogglePill(title: "Lock original", isOn: bindable.outpaintPreserveOriginal)
                            vfxTogglePill(title: "Keep audio", isOn: bindable.outpaintPreserveAudio)
                        }
                    }

                    if let probe = state.outpaintProbe, state.outpaintFullVideo {
                        let estChunks = max(1, Int(ceil((probe.durationSec * state.outpaintTargetFPS) / 24.0)))
                        Text("Streams \(estChunks) seamless chunks directly to MP4 · scene-cut aware · audio synced")
                            .font(.system(size: 11))
                            .foregroundStyle(KORATheme.inkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }

            // Anchored Bottom Action Dock
            VStack(spacing: 0) {
                Divider().overlay(KORATheme.hairline)
                let canOutpaint = state.outpaintSourcePath != nil
                    && !state.isGeneratingVideo
                    && (state.outpaintExpandLeft + state.outpaintExpandRight + state.outpaintExpandTop + state.outpaintExpandBottom > 0.01)

                Button {
                    state.runVideoOutpaint()
                } label: {
                    HStack(spacing: 8) {
                        if state.isGeneratingVideo {
                            TelemetryLED(color: KORATheme.oakLight, pulsing: true, size: 5)
                            Text("Expanding video…")
                        } else {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(state.outpaintFullVideo ? "Expand entire video" : "Expand \(Int(state.outpaintTestSeconds))s preview")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                .disabled(!canOutpaint)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(KORATheme.graphite)
        }
    }

    private func expansionSlider(label: String, symbol: String, value: Binding<Double>) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(KORATheme.oakDeep)
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(KORATheme.inkSecondary)
            }
            .frame(width: 62, alignment: .leading)

            SableSlider(value: value, range: 0...1.0, step: 0.05)

            Text("+\(Int((value.wrappedValue * 100).rounded()))%")
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(value.wrappedValue > 0.01 ? KORATheme.inkPrimary : KORATheme.inkMuted)
                .frame(width: 42, alignment: .trailing)
        }
    }

    private var fullVideoLabel: String {
        guard let probe = state.outpaintProbe else { return "Full video" }
        let totalSec = Int(probe.durationSec.rounded())
        let m = totalSec / 60
        let s = totalSec % 60
        return String(format: "Full (%d:%02d)", m, s)
    }

    private func fpsPill(label: String, fps: Double) -> some View {
        let selected = abs(state.outpaintTargetFPS - fps) < 0.5
        return Button {
            withAnimation(KORATheme.springSnappy) { state.outpaintTargetFPS = fps }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? KORATheme.espresso : KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(selected ? Color.clear : KORATheme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func qualityPill(label: String, dim: Int) -> some View {
        let selected = state.outpaintMaxLongEdge == dim
        return Button {
            withAnimation(KORATheme.springSnappy) { state.outpaintMaxLongEdge = dim }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? KORATheme.espresso : KORATheme.plasterTint))
                .overlay(Capsule().strokeBorder(selected ? Color.clear : KORATheme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func vfxTogglePill(title: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(KORATheme.springSnappy) { isOn.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isOn.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12))
                    .foregroundStyle(isOn.wrappedValue ? KORATheme.statusEmerald : KORATheme.inkMuted)
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(isOn.wrappedValue ? KORATheme.inkPrimary : KORATheme.inkMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Capsule().fill(isOn.wrappedValue ? KORATheme.tileSage.opacity(0.65) : KORATheme.plasterTint))
            .overlay(Capsule().strokeBorder(isOn.wrappedValue ? KORATheme.statusEmerald.opacity(0.25) : KORATheme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - CREATE (SYNTHESIZE) Control Deck (T2V & I2V)
    private func synthesizeControlDeck(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Warm Wood Model Selector Card (Button + Popover so macOS keeps the wood surface!)
                    Button {
                        showModelPopover.toggle()
                    } label: {
                        ZStack {
                            WoodSurfaceView(tone: .paleOak, cornerRadius: 18)
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.white.opacity(0.76))
                                        .frame(width: 40, height: 40)
                                    EditorialInkArt(kind: .motionRibbon, inkColor: KORATheme.espresso, size: 28)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(shortVideoModelName)
                                        .font(KORATheme.serif(15.5, weight: .regular))
                                        .foregroundStyle(KORATheme.espresso)
                                        .lineLimit(1)
                                    HStack(spacing: 5) {
                                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                                        Text("Apple Silicon · On-device")
                                            .font(.system(size: 11))
                                            .foregroundStyle(KORATheme.walnutDeep.opacity(0.82))
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(KORATheme.espresso.opacity(0.75))
                                    .frame(width: 26, height: 26)
                                    .background(Circle().fill(Color.white.opacity(0.68)))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                        }
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showModelPopover, arrowEdge: .bottom) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Video model")
                                .font(KORATheme.serif(16, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                                .padding(.horizontal, 6)
                                .padding(.bottom, 2)
                            ForEach(availableSynthModels) { m in
                                let active = m.id == state.selectedVideoModelId
                                Button {
                                    state.selectedVideoModelId = m.id
                                    if let w = m.defaultWidth { state.videoWidth = w }
                                    if let h = m.defaultHeight { state.videoHeight = h }
                                    if let f = m.defaultFrames { state.videoFrames = f }
                                    state.videoSteps = m.defaultSteps
                                    showModelPopover = false
                                } label: {
                                    HStack(spacing: 10) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(m.name)
                                                .font(.system(size: 12.5, weight: .semibold))
                                                .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkPrimary)
                                            Text(m.installed ? "Ready on your Mac" : "Downloads on first use")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(active ? KORATheme.oakLight : KORATheme.inkMuted)
                                        }
                                        Spacer()
                                        if active {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(KORATheme.oakLight)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(active ? KORATheme.espresso : KORATheme.plasterTint))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(14)
                        .frame(width: 290)
                        .background(KORATheme.graphite)
                    }

                    // Scene & Motion Prompt Well + Mood Chips
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Scene & motion")

                        SablePromptWell(
                            text: bindable.videoPrompt,
                            placeholder: "Describe camera movement, subject motion, lighting, and atmosphere…",
                            height: 110
                        )

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(motionPrompts, id: \.0) { label, prompt in
                                    SableChip(title: label, symbol: "sparkle") {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.videoPrompt = prompt
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Optional Starting Frame Drop Slot
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Starting frame", subtitle: "Optional image-to-video guide")

                        SableDropSlot(
                            title: state.videoReferenceImagePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Add a starting image",
                            subtitle: state.videoReferenceImagePath != nil ? "Uses LTX-Video I2V" : "Animates any photo smoothly",
                            symbol: "photo.on.rectangle.angled",
                            previewImagePath: state.videoReferenceImagePath,
                            tileColor: KORATheme.tileOak,
                            onPick: { pickStartFrame() },
                            onClear: { state.videoReferenceImagePath = nil }
                        )
                    }

                    // Visual Proportional Format Cards
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Format") {
                            Text("\(state.videoWidth) × \(state.videoHeight)")
                                .font(.system(size: 11, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.inkSecondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(KORATheme.plasterTint))
                        }

                        HStack(spacing: 8) {
                            ForEach(presets) { p in
                                let selected = state.videoWidth == p.w && state.videoHeight == p.h && state.videoFrames == p.frames
                                SableAspectTile(
                                    label: p.label,
                                    detail: p.detail,
                                    widthRatio: p.ratioW,
                                    heightRatio: p.ratioH,
                                    isSelected: selected
                                ) {
                                    withAnimation(KORATheme.springSnappy) {
                                        state.videoWidth = p.w
                                        state.videoHeight = p.h
                                        state.videoFrames = p.frames
                                    }
                                }
                            }
                        }
                    }

                    // Detail & Length Controls (SableStepper + SableSlider)
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 7) {
                            SableSectionHeader("Detail") {
                                SableStepper(value: bindable.videoSteps, range: 8...35, suffix: "steps")
                            }
                            SableSlider(
                                value: Binding(
                                    get: { Double(state.videoSteps) },
                                    set: { state.videoSteps = Int($0.rounded()) }
                                ),
                                range: 8...35,
                                step: 1
                            )
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            SableSectionHeader("Length") {
                                SableStepper(value: bindable.videoFrames, range: 9...33, step: 4, suffix: "frames")
                            }
                            SableSlider(
                                value: Binding(
                                    get: { Double(state.videoFrames) },
                                    set: { state.videoFrames = Int($0.rounded()) }
                                ),
                                range: 9...33,
                                step: 4
                            )
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }

            // Anchored Bottom Action Dock
            VStack(spacing: 0) {
                Divider().overlay(KORATheme.hairline)
                let canRender = !state.isGeneratingVideo && !state.videoPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                Button {
                    state.generateVideo()
                } label: {
                    HStack(spacing: 8) {
                        if state.isGeneratingVideo {
                            TelemetryLED(color: KORATheme.oakLight, pulsing: true, size: 5)
                            Text("Creating clip…")
                        } else {
                            Image(systemName: "film")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Create clip")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                .disabled(!canRender)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(KORATheme.graphite)
        }
    }

    // MARK: - Studio Monitor Stage (Progress / Interactive Outpaint Canvas / Video Player)
    private var monitorStage: some View {
        ZStack {
            if state.isGeneratingVideo {
                VStack(spacing: 22) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(state.videoLabMode == .outpaint ? "Expanding your video" : "Creating motion clip")
                                .font(KORATheme.serif(20, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Spacer()
                            Text("\(Int(state.videoProgress * 100))%")
                                .font(.system(size: 14, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.oakDeep)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(KORATheme.obsidian)
                                Capsule()
                                    .fill(LinearGradient(colors: [KORATheme.oakWarm, KORATheme.espresso], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(10, geo.size.width * state.videoProgress))
                                    .animation(KORATheme.springFluid, value: state.videoProgress)
                            }
                        }
                        .frame(height: 6)

                        Text(state.videoPhaseText.isEmpty ? "Preparing Apple Silicon video engine…" : state.videoPhaseText)
                            .font(.system(size: 12))
                            .foregroundStyle(KORATheme.inkSecondary)
                    }
                    .padding(24)
                    .frame(width: 460)
                    .monolithCard(radius: 22, fill: KORATheme.plasterTint, elevated: true)

                    if state.videoLabMode == .outpaint {
                        Button {
                            state.cancelVideoOutpaint()
                        } label: {
                            HStack(spacing: 7) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(KORATheme.cedarAccent)
                                    .frame(width: 9, height: 9)
                                Text(state.isCancellingOutpaint ? "Saving finished portion…" : "Stop & save rendered so far")
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: false))
                        .disabled(state.isCancellingOutpaint)
                    }

                    Text("Streams directly to disk in steady memory — safe for multi-minute clips.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(KORATheme.inkMuted)
                }
            } else if state.videoLabMode == .outpaint, let probe = state.outpaintProbe, state.selectedVideo?.sourceVideoPath != probe.path {
                OutpaintFramingViewport(
                    probe: probe,
                    expandLeft: state.outpaintExpandLeft,
                    expandRight: state.outpaintExpandRight,
                    expandTop: state.outpaintExpandTop,
                    expandBottom: state.outpaintExpandBottom,
                    maxLongEdge: state.outpaintMaxLongEdge
                )
            } else if let item = state.selectedVideo, let player {
                VStack(spacing: 16) {
                    // Warm Sculpted Cinema Gallery Mat around Video Player
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(KORATheme.espresso)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(KORATheme.oakDeep.opacity(0.28), lineWidth: 1)
                            )

                        VideoPlayer(player: player)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .padding(8)

                        if item.sourceVideoPath != nil {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(compareOriginal ? KORATheme.thermalAmber : KORATheme.oakLight)
                                    .frame(width: 6, height: 6)
                                Text(compareOriginal ? "Original video" : "Expanded · Wan VACE")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.99, green: 0.98, blue: 0.96))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(KORATheme.espresso.opacity(0.84)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                            .padding(18)
                        }
                    }
                    .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.16), radius: 24, y: 12)
                    .padding(.horizontal, 22)
                    .padding(.top, 20)

                    // Refined Metadata & Action Bar
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.prompt)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(KORATheme.inkPrimary)
                                .lineLimit(1)
                            Text("\(item.width) × \(item.height) · \(item.numFrames) frames at \(item.fps) fps · \(String(format: "%.1fs", item.durationSec))")
                                .font(.system(size: 11.5))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.inkMuted)
                        }

                        Spacer()

                        if item.sourceVideoPath != nil {
                            Button {
                                withAnimation(KORATheme.springSnappy) { compareOriginal.toggle() }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "rectangle.on.rectangle")
                                        .font(.system(size: 11))
                                    Text(compareOriginal ? "Show expanded" : "Compare original")
                                }
                            }
                            .buttonStyle(MonolithButtonStyle(prominent: compareOriginal, compact: true))
                        }

                        Button {
                            state.sendClipToOutpaint(item)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.system(size: 10.5))
                                Text("Expand")
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))

                        SableCircleButton(systemName: "repeat", size: 32, active: loopEnabled, activeColor: KORATheme.oakDeep) {
                            loopEnabled.toggle()
                        }
                        .help("Loop playback")

                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: item.filePath)])
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "folder")
                                    .font(.system(size: 11))
                                Text("Reveal")
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))

                        SableCircleButton(systemName: "xmark", size: 32) {
                            withAnimation(KORATheme.springSnappy) {
                                state.selectedVideoId = nil
                            }
                        }
                        .help("Clear stage")
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 18)
                }
            } else {
                VStack(spacing: 18) {
                    ZStack {
                        WoodSurfaceView(tone: .paleOak, cornerRadius: 28)
                            .frame(width: 248, height: 152)
                            .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.14), radius: 22, y: 10)
                        EditorialInkArt(kind: .motionRibbon, inkColor: KORATheme.espresso, size: 96)
                    }
                    Text(state.videoLabMode == .outpaint ? "Expand any video." : "Bring scenes to life.")
                        .font(KORATheme.serif(28, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text(
                        state.videoLabMode == .outpaint
                        ? "Drop a vertical or cropped clip to widen it seamlessly across its entire length."
                        : "Create short cinematic motion clips privately on your Mac."
                    )
                        .font(.system(size: 13))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)

                    if state.videoLabMode == .outpaint {
                        Button("Choose a video…") {
                            pickSourceVideo()
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                        .padding(.top, 4)
                    }
                }
                .padding(32)
                .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                    handleVideoDrop(providers: providers)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Tactile Video Reel
    private var videoReel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(state.generatedVideos) { item in
                    let selected = state.selectedVideo?.id == item.id
                    Button {
                        withAnimation(KORATheme.springSnappy) {
                            state.selectedVideoId = selected ? nil : item.id
                        }
                    } label: {
                        ZStack(alignment: .bottomTrailing) {
                            if let thumb = NSImage(contentsOfFile: item.thumbnailPath) {
                                Image(nsImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 108, height: 68)
                                    .clipped()
                            } else {
                                Rectangle()
                                    .fill(KORATheme.plasterTint)
                                    .frame(width: 108, height: 68)
                            }
                            HStack(spacing: 4) {
                                if item.sourceVideoPath != nil {
                                    Text("Expanded")
                                        .font(.system(size: 8.5, weight: .semibold))
                                        .foregroundStyle(KORATheme.oakLight)
                                }
                                Text("\(item.numFrames)f")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(KORATheme.espresso.opacity(0.82)))
                            .padding(5)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .padding(3)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(selected ? KORATheme.espresso : KORATheme.hairline, lineWidth: selected ? 2 : 1)
                        )
                        .scaleEffect(selected ? 1.03 : 1.0)
                        .animation(KORATheme.springSnappy, value: selected)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(height: 96)
    }

    // MARK: - Player & File Helpers
    private func loadPlayerForSelected() {
        cleanupPlayer()
        guard let item = state.selectedVideo else { return }
        let targetPath = (compareOriginal ? item.sourceVideoPath : nil) ?? item.filePath
        guard FileManager.default.fileExists(atPath: targetPath) else { return }

        let url = URL(fileURLWithPath: targetPath)
        let avItem = AVPlayerItem(url: url)
        let p = AVPlayer(playerItem: avItem)
        self.player = p
        p.play()

        loopObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: avItem,
            queue: .main
        ) { _ in
            Task { @MainActor in
                if self.loopEnabled {
                    p.seek(to: .zero)
                    p.play()
                }
            }
        }
    }

    private func cleanupPlayer() {
        player?.pause()
        if let obs = loopObserver {
            NotificationCenter.default.removeObserver(obs)
            loopObserver = nil
        }
        player = nil
    }

    private var availableSynthModels: [MediaModelInfo] {
        let filtered = state.videoModels.filter { !($0.supportsOutpaint ?? false) }
        if !filtered.isEmpty { return filtered }
        return [
            MediaModelInfo(id: "wan2.1-t2v-1.3b", name: "Wan 2.1 · 1.3B (Apple Silicon MPS)", subtitle: "Fluid 480p motion", repoId: "Wan-AI/Wan2.1-T2V-1.3B-Diffusers", estRamGB: 12.5, estDiskGB: 7.8, installed: false, diskGB: 0, loaded: false, recommended: true, defaultSteps: 20, defaultGuidance: nil, supportsI2V: false, supportsOutpaint: false, defaultWidth: 480, defaultHeight: 320, defaultFrames: 17, fps: 16),
            MediaModelInfo(id: "ltx-video-2b", name: "LTX-Video · 2B DiT (T2V & I2V)", subtitle: "Text & Image to Video", repoId: "Lightricks/LTX-Video", estRamGB: 13.5, estDiskGB: 9.4, installed: false, diskGB: 0, loaded: false, recommended: false, defaultSteps: 20, defaultGuidance: nil, supportsI2V: true, supportsOutpaint: false, defaultWidth: 512, defaultHeight: 320, defaultFrames: 25, fps: 24)
        ]
    }

    private var shortVideoModelName: String {
        let full = availableSynthModels.first(where: { $0.id == state.selectedVideoModelId })?.name ?? "Wan 2.1 · 1.3B"
        return full.components(separatedBy: "(").first?.trimmingCharacters(in: .whitespaces) ?? full
    }

    private func pickStartFrame() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .webP]
        if panel.runModal() == .OK, let url = panel.url {
            state.videoReferenceImagePath = url.path
            state.selectedVideoModelId = "ltx-video-2b"
        }
    }

    private func pickSourceVideo() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, .movie]
        if panel.runModal() == .OK, let url = panel.url {
            state.selectOutpaintSource(path: url.path)
        }
    }

    private func handleVideoDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            let ext = url.pathExtension.lowercased()
            guard ["mp4", "mov", "m4v", "webm", "avi"].contains(ext) else { return }
            Task { @MainActor in
                state.videoLabMode = .outpaint
                state.selectOutpaintSource(path: url.path)
            }
        }
        return true
    }
}

// MARK: - Live Interactive Outpaint Framing Diagram Viewport
private struct OutpaintFramingViewport: View {
    let probe: VideoProbeInfo
    let expandLeft: Double
    let expandRight: Double
    let expandTop: Double
    let expandBottom: Double
    let maxLongEdge: Int

    private var totalWFactor: Double { 1.0 + expandLeft + expandRight }
    private var totalHFactor: Double { 1.0 + expandTop + expandBottom }

    private var estimatedTargetSize: (Int, Int) {
        let rawW = Double(probe.width) * totalWFactor
        let rawH = Double(probe.height) * totalHFactor
        let scale = Double(maxLongEdge) / max(rawW, rawH)
        let w = max(256, Int((rawW * scale / 16.0).rounded()) * 16)
        let h = max(256, Int((rawH * scale / 16.0).rounded()) * 16)
        return (w, h)
    }

    var body: some View {
        VStack(spacing: 16) {
            let (tw, th) = estimatedTargetSize
            let areaGain = Int(((totalWFactor * totalHFactor - 1.0) * 100.0).rounded())
            HStack(spacing: 10) {
                Text("\(probe.width) × \(probe.height)")
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(KORATheme.inkSecondary)
                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(KORATheme.oakDeep)
                Text("\(tw) × \(th)")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(KORATheme.inkPrimary)
                Text("+\(max(0, areaGain))% new canvas")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(KORATheme.oakDeep)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KORATheme.tileOak))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(KORATheme.plasterTint))
            .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

            GeometryReader { geo in
                let maxW = max(120, geo.size.width - 56)
                let maxH = max(120, geo.size.height - 20)
                let targetAspect = (Double(probe.width) * totalWFactor) / max(1.0, Double(probe.height) * totalHFactor)
                let boxW = (maxW / maxH > targetAspect) ? (maxH * targetAspect) : maxW
                let boxH = boxW / targetAspect

                let innerW = boxW / totalWFactor
                let innerH = boxH / totalHFactor
                let offsetX = boxW * (expandLeft / totalWFactor)
                let offsetY = boxH * (expandTop / totalWFactor)

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(KORATheme.plasterTint)
                        .overlay(
                            Canvas { ctx, size in
                                let step: CGFloat = 20
                                var path = Path()
                                var x: CGFloat = step
                                while x < size.width {
                                    path.move(to: CGPoint(x: x, y: 0))
                                    path.addLine(to: CGPoint(x: x, y: size.height))
                                    x += step
                                }
                                var y: CGFloat = step
                                while y < size.height {
                                    path.move(to: CGPoint(x: 0, y: y))
                                    path.addLine(to: CGPoint(x: size.width, y: y))
                                    y += step
                                }
                                ctx.stroke(path, with: .color(KORATheme.oakWarm.opacity(0.24)), lineWidth: 1)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(KORATheme.hairlineStrong.opacity(0.6), lineWidth: 1)
                        )

                    if let nsImg = NSImage(contentsOfFile: probe.previewPath) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: innerW, height: innerH)
                            .clipped()
                            .overlay(
                                Rectangle()
                                    .strokeBorder(
                                        KORATheme.espresso.opacity(0.8),
                                        style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                                    )
                            )
                            .offset(x: offsetX, y: offsetY)
                            .animation(KORATheme.springFluid, value: offsetX)
                            .animation(KORATheme.springFluid, value: innerW)
                    }

                    Text("Expanded region")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(KORATheme.oakDeep)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(KORATheme.graphite.opacity(0.92)))
                        .padding(10)
                }
                .frame(width: boxW, height: boxH)
                .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.14), radius: 24, y: 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Text("Dashed border marks your original footage · The grid around it will be generated seamlessly.")
                .font(.system(size: 11.5))
                .foregroundStyle(KORATheme.inkMuted)
        }
        .padding(.vertical, 20)
    }
}

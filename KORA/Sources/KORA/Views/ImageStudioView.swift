import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ImageStudioView: View {
    @Environment(AppState.self) private var state
    @Namespace private var refModeNS
    @State private var revealedImageId: UUID? = nil
    @State private var isDropTargeted: Bool = false
    @State private var lightboxImagePath: String? = nil

    private struct AspectPreset: Identifiable {
        let id: String
        let label: String
        let detail: String
        let w: Int
        let h: Int
        let ratioW: CGFloat
        let ratioH: CGFloat
    }

    private let aspectPresets: [AspectPreset] = [
        AspectPreset(id: "1:1",  label: "Square",   detail: "1:1",  w: 1024, h: 1024, ratioW: 1,  ratioH: 1),
        AspectPreset(id: "16:9", label: "Wide",     detail: "16:9", w: 1280, h: 720,  ratioW: 16, ratioH: 9),
        AspectPreset(id: "4:3",  label: "Classic",  detail: "4:3",  w: 1152, h: 864,  ratioW: 4,  ratioH: 3),
        AspectPreset(id: "3:4",  label: "Portrait", detail: "3:4",  w: 864,  h: 1152, ratioW: 3,  ratioH: 4),
        AspectPreset(id: "9:16", label: "Tall",     detail: "9:16", w: 720,  h: 1280, ratioW: 9,  ratioH: 16),
        AspectPreset(id: "fast", label: "Quick",    detail: "768",  w: 768,  h: 768,  ratioW: 1,  ratioH: 1),
    ]

    private let editorialPrompts: [(String, String)] = [
        ("Still life", "A handmade ceramic tea bowl and brushed brass spoon resting on pale white oak over cast concrete, soft morning window shadows, tactile editorial photography, 85mm lens"),
        ("Architecture", "Sunlit minimalist white concrete pavilion framed by warm timber slats overlooking a misty coastal garden, quiet Japanese architectural photography, medium format"),
        ("Portrait", "Warm natural-light editorial portrait of a sculptor in an airy plaster studio, gentle linen textures, soft Leica 50mm bokeh, timeless gallery aesthetic"),
    ]

    var body: some View {
        @Bindable var bindable = state

        HStack(spacing: 16) {
            // Left Tactile Studio Control Card
            controlDeck(bindable: _bindable)
                .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)

            // Right Gallery Stage & Filmstrip Card
            VStack(spacing: 14) {
                darkroomStage
                    .monolithCard(radius: 26, fill: KORATheme.graphite, elevated: true)
                if !state.generatedImages.isEmpty {
                    filmstripGallery
                        .monolithCard(radius: 22, fill: KORATheme.graphite)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .padding(.top, 4)
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(KORATheme.oakDeep, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(KORATheme.tileOak.opacity(0.62))
                    )
                    .overlay(
                        VStack(spacing: 10) {
                            EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 54)
                            Text("Drop unlimited inspo images")
                                .font(KORATheme.serif(22, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text("Sable will blend them as visual inspiration while following your prompt")
                                .font(.system(size: 12.5))
                                .foregroundStyle(KORATheme.inkSecondary)
                        }
                    )
                    .padding(24)
                    .allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleInspoDrop(providers: providers)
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
        .onChange(of: state.selectedImageId) { _, newId in
            guard !state.isGeneratingImage else { return }
            revealedImageId = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                revealedImageId = newId
            }
        }
        .onChange(of: state.isGeneratingImage) { wasGenerating, isNowGenerating in
            if wasGenerating && !isNowGenerating, let currentId = state.selectedImage?.id {
                revealedImageId = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                    revealedImageId = currentId
                }
            }
        }
        .onAppear {
            revealedImageId = state.selectedImage?.id
        }
    }

    // MARK: - Left Tactile Control Deck
    private func controlDeck(bindable: Bindable<AppState>) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    // Clean Wood-Grain Studio Header Card (automatic best-engine routing, zero model jargon)
                    ZStack {
                        WoodSurfaceView(tone: .paleOak, cornerRadius: 18)
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.white.opacity(0.76))
                                    .frame(width: 40, height: 40)
                                EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 28)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Imagine")
                                    .font(KORATheme.serif(17, weight: .regular))
                                    .foregroundStyle(KORATheme.espresso)
                                    .lineLimit(1)
                                HStack(spacing: 5) {
                                    Circle().fill(thermalIndicatorColor).frame(width: 6, height: 6)
                                    Text(headerStatusLabel)
                                        .font(.system(size: 11))
                                        .foregroundStyle(KORATheme.walnutDeep.opacity(0.86))
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                    }

                    // Prompt Well + Floating Inspiration Chips
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Prompt")

                        SablePromptWell(
                            text: bindable.imagePrompt,
                            placeholder: "Describe what you imagine — subject, light, material, mood…",
                            height: 118
                        )

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(editorialPrompts, id: \.0) { label, prompt in
                                    SableChip(title: label, symbol: "sparkle") {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.imagePrompt = prompt
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Visual Proportional Aspect Ratio Grid
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Format") {
                            Text("\(state.imageWidth) × \(state.imageHeight)")
                                .font(.system(size: 11, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.inkSecondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(KORATheme.plasterTint))
                        }

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            ForEach(aspectPresets) { preset in
                                let selected = state.imageWidth == preset.w && state.imageHeight == preset.h
                                SableAspectTile(
                                    label: preset.label,
                                    detail: preset.detail,
                                    widthRatio: preset.ratioW,
                                    heightRatio: preset.ratioH,
                                    isSelected: selected
                                ) {
                                    withAnimation(KORATheme.springSnappy) {
                                        state.imageWidth = preset.w
                                        state.imageHeight = preset.h
                                    }
                                }
                            }
                        }
                    }

                    // Quality (Steps) with Mercer-Street Circular Stepper + Bespoke Tactile Slider
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Detail") {
                            SableStepper(value: bindable.imageSteps, range: 1...24, suffix: "steps")
                        }

                        SableSlider(
                            value: Binding(
                                get: { Double(state.imageSteps) },
                                set: { state.imageSteps = Int($0.rounded()) }
                            ),
                            range: 1...24,
                            step: 1
                        )
                    }

                    // Seed Pill + Circular Random Button
                    VStack(alignment: .leading, spacing: 8) {
                        SableSectionHeader("Seed") {
                            Button("Randomize") {
                                withAnimation(KORATheme.springSnappy) {
                                    state.imageSeedText = ""
                                }
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .buttonStyle(.plain)
                        }

                        HStack(spacing: 8) {
                            TextField("Random each time", text: bindable.imageSeedText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12.5))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.inkPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(KORATheme.plasterTint)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(KORATheme.hairline, lineWidth: 1)
                                )

                            SableCircleButton(systemName: "shuffle", size: 34) {
                                state.imageSeedText = "\(Int.random(in: 100_000...999_999_999))"
                            }
                            .help("Pick a fixed seed")
                        }
                    }

                    // Unlimited Inspiration Images Moodboard
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader(
                            "Inspo images",
                            subtitle: state.referenceImagePaths.isEmpty
                                ? "Add unlimited photos as visual inspiration"
                                : "\(state.referenceImagePaths.count) image\(state.referenceImagePaths.count == 1 ? "" : "s") guiding style & vibe"
                        ) {
                            if !state.referenceImagePaths.isEmpty {
                                Button("Clear") {
                                    withAnimation(KORATheme.springSnappy) {
                                        state.clearImageStudioInspo()
                                    }
                                }
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(KORATheme.oakDeep)
                                .buttonStyle(.plain)
                            }
                        }

                        if state.referenceImagePaths.isEmpty {
                            HStack(spacing: 8) {
                                Button {
                                    pickReferenceImages()
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                .fill(KORATheme.tileOak)
                                                .frame(width: 44, height: 44)
                                            Image(systemName: "photo.stack")
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundStyle(KORATheme.espresso)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Add inspo photos")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(KORATheme.inkPrimary)
                                            Text("Unlimited · drop or pick multiple")
                                                .font(.system(size: 11))
                                                .foregroundStyle(KORATheme.inkMuted)
                                        }
                                        Spacer()
                                        Image(systemName: "plus")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(KORATheme.espresso)
                                            .frame(width: 26, height: 26)
                                            .background(Circle().fill(KORATheme.graphite))
                                            .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                                    }
                                    .padding(11)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(KORATheme.plasterTint)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(KORATheme.hairline, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)

                                SableCircleButton(systemName: "doc.on.clipboard", size: 36) {
                                    state.pasteImageStudioInspo()
                                }
                                .help("Paste image from clipboard")
                            }
                        } else {
                            VStack(spacing: 10) {
                                ScrollView(.vertical, showsIndicators: true) {
                                    LazyVGrid(
                                        columns: [
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8)
                                        ],
                                        spacing: 8
                                    ) {
                                        ForEach(Array(state.referenceImagePaths.enumerated()), id: \.element) { idx, path in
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
                                                            .font(.system(size: 9, weight: .bold))
                                                            .monospacedDigit()
                                                            .foregroundStyle(.white)
                                                            .padding(.horizontal, 5)
                                                            .padding(.vertical, 1.5)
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
                                                        state.removeImageStudioInspo(path)
                                                    }
                                                } label: {
                                                    Image(systemName: "xmark")
                                                        .font(.system(size: 8, weight: .bold))
                                                        .foregroundStyle(.white)
                                                        .frame(width: 18, height: 18)
                                                        .background(Circle().fill(KORATheme.espresso.opacity(0.88)))
                                                }
                                                .buttonStyle(.plain)
                                                .padding(4)
                                            }
                                        }
                                    }
                                    .padding(2)
                                }
                                .frame(maxHeight: state.referenceImagePaths.count > 6 ? 184 : 168)

                                HStack(spacing: 8) {
                                    Button {
                                        pickReferenceImages()
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "plus")
                                                .font(.system(size: 10, weight: .bold))
                                            Text("Add more")
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))

                                    Button {
                                        state.pasteImageStudioInspo()
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "doc.on.clipboard")
                                                .font(.system(size: 10))
                                            Text("Paste")
                                        }
                                    }
                                    .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                                }
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(KORATheme.plasterTint)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(KORATheme.hairline, lineWidth: 1)
                            )

                            // Inspo vs Direct Edit Mode Switch
                            HStack(spacing: 2) {
                                ForEach(ImageReferenceMode.allCases) { mode in
                                    let active = state.imageReferenceMode == mode
                                    Button {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.imageReferenceMode = mode
                                        }
                                    } label: {
                                        Text(mode.title)
                                            .font(.system(size: 11, weight: active ? .semibold : .medium))
                                            .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                            .background {
                                                if active {
                                                    Capsule()
                                                        .fill(KORATheme.espresso)
                                                        .matchedGeometryEffect(id: "ImgRefMode", in: refModeNS)
                                                }
                                            }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(3)
                            .background(Capsule().fill(KORATheme.plasterTint))
                            .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))

                            Text(state.imageReferenceMode.subtitle)
                                .font(.system(size: 10.5))
                                .foregroundStyle(KORATheme.inkMuted)
                                .fixedSize(horizontal: false, vertical: true)

                            if state.imageReferenceMode == .inspo {
                                HStack {
                                    SableChip(
                                        title: "Vision style fusion",
                                        symbol: state.imageUseVisionInspo ? "eye.fill" : "eye.slash",
                                        isSelected: state.imageUseVisionInspo,
                                        activeFill: KORATheme.oakDeep
                                    ) {
                                        withAnimation(KORATheme.springSnappy) {
                                            state.imageUseVisionInspo.toggle()
                                        }
                                    }
                                    Spacer()
                                }
                            }

                            if state.imageReferenceMode == .img2img {
                                VStack(alignment: .leading, spacing: 6) {
                                    SableSectionHeader("Influence") {
                                        Text("\(Int((state.referenceImageStrength * 100).rounded()))%")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(KORATheme.inkPrimary)
                                    }
                                    SableSlider(value: bindable.referenceImageStrength, range: 0.15...0.95)
                                }
                                .padding(.top, 2)
                            }
                        }
                    }
                }
                .padding(20)
            }

            // Anchored Bottom Action Dock
            VStack(spacing: 0) {
                Divider().overlay(KORATheme.hairline)
                if state.isGeneratingImage {
                    HStack(spacing: 8) {
                        HStack(spacing: 8) {
                            TelemetryLED(color: state.imageCooldownSeconds > 0 ? KORATheme.thermalAmber : KORATheme.oakLight, pulsing: true, size: 5)
                            Text(state.imageCooldownSeconds > 0 ? "Cooling GPU (\(state.imageCooldownSeconds)s)…" : "Creating image…")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(Color(red: 0.99, green: 0.98, blue: 0.96))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .padding(.horizontal, 14)
                        .background(Capsule().fill(KORATheme.espresso.opacity(0.88)))

                        Button {
                            state.cancelImageGeneration()
                        } label: {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KORATheme.alertCrimson)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(KORATheme.tileClay.opacity(0.75)))
                                .overlay(Circle().strokeBorder(KORATheme.alertCrimson.opacity(0.28), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .help("Stop image generation")
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                } else {
                    let canCreate = !state.imagePrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    Button {
                        state.generateImage()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text("Create image")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                    .disabled(!canCreate)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                }
            }
            .background(KORATheme.graphite)
        }
        .frame(width: 344)
    }

    private var thermalIndicatorColor: Color {
        switch state.telemetry.thermalState {
        case "CRITICAL": return KORATheme.alertCrimson
        case "ELEVATED": return KORATheme.thermalAmber
        case "WARM":     return KORATheme.oakDeep
        default:         return KORATheme.statusEmerald
        }
    }

    private var headerStatusLabel: String {
        switch state.telemetry.thermalState {
        case "CRITICAL": return "Mac very hot · cooling between renders"
        case "ELEVATED": return "Mac running hot · pacing GPU"
        case "WARM":     return "Private · Mac warming up"
        default:         return "Private · On-device"
        }
    }

    // MARK: - Gallery Stage
    private var darkroomStage: some View {
        ZStack {
            if state.isGeneratingImage {
                VStack(spacing: 24) {
                    ZStack {
                        Circle()
                            .stroke(KORATheme.obsidian, lineWidth: 5)
                            .frame(width: 96, height: 96)
                        Circle()
                            .trim(from: 0, to: max(0.05, state.imageProgress))
                            .stroke(
                                LinearGradient(colors: [KORATheme.oakWarm, KORATheme.espresso], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .frame(width: 96, height: 96)
                            .rotationEffect(.degrees(-90))
                            .animation(KORATheme.springFluid, value: state.imageProgress)
                        Text("\(Int(state.imageProgress * 100))%")
                            .font(KORATheme.serif(22, weight: .regular))
                            .monospacedDigit()
                            .foregroundStyle(KORATheme.inkPrimary)
                    }

                    VStack(spacing: 8) {
                        Text(state.imagePhaseText.isEmpty ? "Developing your image…" : state.imagePhaseText)
                            .font(KORATheme.serif(18, weight: .regular))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .multilineTextAlignment(.center)

                        Text(state.imageDetailStatus.isEmpty ? "Running privately on Apple Silicon" : state.imageDetailStatus)
                            .font(.system(size: 12))
                            .foregroundStyle(
                                (state.telemetry.thermalState == "ELEVATED" || state.telemetry.thermalState == "CRITICAL")
                                    ? KORATheme.thermalAmber
                                    : KORATheme.inkMuted
                            )
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 400)

                        HStack(spacing: 10) {
                            if state.imageCooldownSeconds > 0 {
                                Button("Render now") {
                                    state.skipImageCooldown()
                                }
                                .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                            }
                            Button("Cancel") {
                                state.cancelImageGeneration()
                            }
                            .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                        }
                        .padding(.top, 6)
                    }
                }
            } else if let item = state.selectedImage, let nsImg = NSImage(contentsOfFile: item.filePath) {
                VStack(spacing: 16) {
                    // Warm Tactile Gallery Mat around Generated Artwork
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(KORATheme.plasterTint)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(KORATheme.hairline, lineWidth: 1)
                            )

                        Image(nsImage: nsImg)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(0.16), radius: 24, y: 12)
                            .modifier(ShutterRevealModifier(revealed: revealedImageId == item.id))
                            .padding(16)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 20)

                    // Refined Editorial Metadata & Tactile Action Row
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.prompt)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(KORATheme.inkPrimary)
                                .lineLimit(1)
                            Text("\(item.width) × \(item.height) · \(item.steps) steps · Seed \(item.seed) · \(String(format: "%.1fs", item.durationSec))")
                                .font(.system(size: 11.5))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.inkMuted)
                        }

                        Spacer()

                        Button {
                            state.sendImageToVideoLab(item)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "film")
                                    .font(.system(size: 11))
                                Text("Animate")
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))

                        SableCircleButton(systemName: "doc.on.doc", size: 32) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.writeObjects([nsImg])
                            state.notify("Copied image to clipboard")
                        }
                        .help("Copy image")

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
                                state.selectedImageId = nil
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
                        EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 92)
                    }
                    Text("Imagine anything.")
                        .font(KORATheme.serif(28, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                    Text("Describe a scene on the left — Sable creates it privately on your Mac.")
                        .font(.system(size: 13))
                        .foregroundStyle(KORATheme.inkSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Tactile Filmstrip Gallery
    private var filmstripGallery: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(state.generatedImages) { item in
                    let selected = state.selectedImage?.id == item.id
                    Button {
                        withAnimation(KORATheme.springSnappy) {
                            state.selectedImageId = selected ? nil : item.id
                        }
                    } label: {
                        if let img = NSImage(contentsOfFile: item.filePath) {
                            Image(nsImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 68, height: 68)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .padding(3)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(selected ? KORATheme.espresso : KORATheme.hairline, lineWidth: selected ? 2 : 1)
                                )
                                .scaleEffect(selected ? 1.04 : 1.0)
                                .animation(KORATheme.springSnappy, value: selected)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(height: 96)
    }

    private func pickReferenceImages() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .folder]
        panel.message = "Select as many inspiration images (or folders of images) as you like"
        if panel.runModal() == .OK {
            state.addImageStudioInspo(urls: panel.urls)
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
                    state.addImageStudioInspo(urls: [url])
                }
            }
        }
        return matched
    }
}

// MARK: - Shared Full-Size Inspo Image Lightbox Sheet
struct InspoLightboxSheet: View {
    let imagePath: String
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(URL(fileURLWithPath: imagePath).lastPathComponent)
                    .font(KORATheme.serif(16, weight: .regular))
                    .foregroundStyle(KORATheme.inkPrimary)
                    .lineLimit(1)
                Spacer()
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: imagePath)])
                }
                .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                SableCircleButton(systemName: "xmark", size: 28, action: onDismiss)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)

            Divider().overlay(KORATheme.hairline)

            ZStack {
                KORATheme.plasterTint
                if let img = NSImage(contentsOfFile: imagePath) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(20)
                } else {
                    Text("Unable to load image")
                        .font(.system(size: 13))
                        .foregroundStyle(KORATheme.inkMuted)
                }
            }
        }
        .frame(minWidth: 640, idealWidth: 780, minHeight: 500, idealHeight: 620)
        .background(KORATheme.graphite)
    }
}

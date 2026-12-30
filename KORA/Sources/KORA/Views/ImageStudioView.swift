import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ImageStudioView: View {
    @Environment(AppState.self) private var state
    @State private var revealedImageId: UUID? = nil
    @State private var showModelPopover: Bool = false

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
        .onChange(of: state.selectedImageId) { _, newId in
            revealedImageId = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                revealedImageId = newId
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
                    // Compact Wood-Grain Model Header Card (Button + Popover so macOS preserves the real wood card!)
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
                                    EditorialInkArt(kind: .ceramicVessel, inkColor: KORATheme.espresso, size: 28)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(shortModelName)
                                        .font(KORATheme.serif(16, weight: .regular))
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
                            .padding(.vertical, 11)
                        }
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showModelPopover, arrowEdge: .bottom) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Image model")
                                .font(KORATheme.serif(16, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                                .padding(.horizontal, 6)
                                .padding(.bottom, 2)
                            ForEach(availableImageModels) { m in
                                let active = m.id == state.selectedImageModelId
                                Button {
                                    state.selectedImageModelId = m.id
                                    state.imageSteps = m.defaultSteps
                                    if let g = m.defaultGuidance { state.imageGuidance = g }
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
                        .frame(width: 280)
                        .background(KORATheme.graphite)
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

                    // Reference Image Drop Slot
                    VStack(alignment: .leading, spacing: 10) {
                        SableSectionHeader("Reference image", subtitle: "Optional style or composition guide")

                        SableDropSlot(
                            title: state.referenceImagePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Choose a photo",
                            subtitle: state.referenceImagePath != nil ? "Guiding composition" : "PNG, JPG, or WebP",
                            symbol: "photo.on.rectangle.angled",
                            previewImagePath: state.referenceImagePath,
                            tileColor: KORATheme.tileOak,
                            onPick: { pickReferenceImage() },
                            onClear: { state.referenceImagePath = nil }
                        )

                        if state.referenceImagePath != nil {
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
                .padding(20)
            }

            // Anchored Bottom Action Dock
            VStack(spacing: 0) {
                Divider().overlay(KORATheme.hairline)
                let canCreate = !state.isGeneratingImage && !state.imagePrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                Button {
                    state.generateImage()
                } label: {
                    HStack(spacing: 8) {
                        if state.isGeneratingImage {
                            TelemetryLED(color: KORATheme.oakLight, pulsing: true, size: 5)
                            Text("Creating image…")
                        } else {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text("Create image")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                }
                .buttonStyle(MonolithButtonStyle(prominent: true, compact: false))
                .disabled(!canCreate)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(KORATheme.graphite)
        }
        .frame(width: 344)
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

                    VStack(spacing: 6) {
                        Text(state.imagePhaseText.isEmpty ? "Developing your image…" : state.imagePhaseText)
                            .font(KORATheme.serif(18, weight: .regular))
                            .foregroundStyle(KORATheme.inkPrimary)
                        Text("Running privately on Apple Silicon")
                            .font(.system(size: 12))
                            .foregroundStyle(KORATheme.inkMuted)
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

    private var availableImageModels: [MediaModelInfo] {
        if !state.imageModels.isEmpty { return state.imageModels }
        return [
            MediaModelInfo(id: "flux2-klein-4b", name: "FLUX.2 Klein 4B · MLX 4-bit", subtitle: "Open-access 4-step", repoId: "black-forest-labs/FLUX.2-klein-4B", estRamGB: 6.4, estDiskGB: 4.3, installed: true, diskGB: 4.3, loaded: false, recommended: true, defaultSteps: 4, defaultGuidance: 1.0, supportsI2V: nil, supportsOutpaint: nil, defaultWidth: nil, defaultHeight: nil, defaultFrames: nil, fps: nil)
        ]
    }

    private var shortModelName: String {
        let full = availableImageModels.first(where: { $0.id == state.selectedImageModelId })?.name ?? "FLUX.2 Klein 4B"
        return full.components(separatedBy: "·").first?.trimmingCharacters(in: .whitespaces) ?? full
    }

    private func pickReferenceImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .webP]
        if panel.runModal() == .OK, let url = panel.url {
            state.referenceImagePath = url.path
        }
    }
}

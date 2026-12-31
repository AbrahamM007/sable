import SwiftUI

struct ModelVaultView: View {
    @Environment(AppState.self) private var state
    @State private var customTag: String = ""
    @State private var showOtherSizes: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Hardware Memory & Engine Overview Card
                hardwareSummaryCard

                // Active Download Progress Banner
                if let pulling = state.pullingModelId {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            TelemetryLED(color: KORATheme.cedarAccent, pulsing: true, size: 6)
                            if state.isDownloadingAll && state.downloadAllTotal > 0 {
                                Text("Downloading \(state.downloadAllIndex) of \(state.downloadAllTotal) · \(pulling)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(KORATheme.inkPrimary)
                            } else {
                                Text("Downloading \(pulling)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(KORATheme.inkPrimary)
                            }
                            Spacer()
                            Text("\(Int(state.pullProgress * 100))%")
                                .font(.system(size: 13, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(KORATheme.oakDeep)
                            Button("Cancel") {
                                state.cancelDownloads()
                            }
                            .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(KORATheme.obsidian)
                                Capsule()
                                    .fill(LinearGradient(colors: [KORATheme.oakWarm, KORATheme.espresso], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(8, geo.size.width * state.pullProgress))
                                    .animation(KORATheme.springFluid, value: state.pullProgress)
                            }
                        }
                        .frame(height: 5)
                        Text(state.pullStatus)
                            .font(.system(size: 11.5))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .padding(18)
                    .monolithCard(radius: 20, fill: KORATheme.graphite, elevated: true)
                }

                // Section 1: Installed Local Language Models
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Language models")
                                .font(KORATheme.serif(22, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text("Sable automatically routes Instant and Deep tasks across all installed models")
                                .font(.system(size: 12))
                                .foregroundStyle(KORATheme.inkMuted)
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            TextField("Add an Ollama tag (e.g. llama3.2-vision)", text: $customTag)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12))
                                .foregroundStyle(KORATheme.inkPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .frame(width: 260)
                                .background(Capsule().fill(KORATheme.graphite))
                                .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
                            Button("Download") {
                                let t = customTag.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !t.isEmpty else { return }
                                customTag = ""
                                state.pullOllamaModel(t)
                            }
                            .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                            .disabled(state.pullingModelId != nil || customTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(state.ollamaModels) { model in
                            let isChatPool = state.chatCapableModels.contains(where: { $0.id == model.id })
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Text(model.name)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(KORATheme.inkPrimary)
                                        if isChatPool {
                                            Text("Auto pool")
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(KORATheme.statusEmerald)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2.5)
                                                .background(Capsule().fill(KORATheme.tileSage))
                                        } else {
                                            Text("Utility")
                                                .font(.system(size: 10.5, weight: .medium))
                                                .foregroundStyle(KORATheme.inkMuted)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2.5)
                                                .background(Capsule().fill(KORATheme.plasterTint))
                                        }
                                    }
                                    Text("\(model.parameterSize) · \(model.quantization) · \(String(format: "%.1f GB", model.sizeGB))")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(KORATheme.inkMuted)
                                }
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(isChatPool ? KORATheme.statusEmerald : KORATheme.inkMuted.opacity(0.6))
                            }
                            .padding(16)
                            .monolithCard(radius: 20, fill: KORATheme.graphite)
                        }
                    }

                    // Hardware-Auto-Matched Recommendations
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("Auto-matched for your Mac")
                                .font(KORATheme.serif(19, weight: .regular))
                                .foregroundStyle(KORATheme.inkPrimary)
                            Text(state.telemetry.hardwareTier.badgeTitle)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(KORATheme.oakDeep)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(KORATheme.tileOak))
                        }
                        Text(state.telemetry.hardwareTier.summaryNote)
                            .font(.system(size: 12))
                            .foregroundStyle(KORATheme.inkMuted)
                    }
                    .padding(.top, 8)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(state.recommendedOllamaModelsForThisMac) { item in
                            curatedModelCard(item: item, isAutoMatched: true)
                        }
                    }

                    // Expandable Other Sizes (e.g., 2–4 GB compact models on big Macs, or 12B–32B models on smaller Macs)
                    let others = state.otherCuratedOllamaModels
                    if !others.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                withAnimation(KORATheme.springSnappy) {
                                    showOtherSizes.toggle()
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: showOtherSizes ? "chevron.down" : "chevron.right")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(KORATheme.oakDeep)
                                    Text(
                                        state.telemetry.hardwareTier == .compact
                                            ? "Larger models for 16–48 GB Macs (\(others.count))"
                                            : "Other sizes — including 2–4 GB ultra-light models (\(others.count))"
                                    )
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(KORATheme.inkSecondary)
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.plasterTint))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            if showOtherSizes {
                                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                                    ForEach(others) { item in
                                        curatedModelCard(item: item, isAutoMatched: false)
                                    }
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                }

                // Section 2: On-Device Image & Video Models
                VStack(alignment: .leading, spacing: 12) {
                    Text("Image models")
                        .font(KORATheme.serif(22, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)

                    ForEach(state.imageModels) { model in
                        mediaModelRow(model: model, kind: "image")
                    }

                    Text("Video models")
                        .font(KORATheme.serif(22, weight: .regular))
                        .foregroundStyle(KORATheme.inkPrimary)
                        .padding(.top, 10)

                    ForEach(state.videoModels) { model in
                        mediaModelRow(model: model, kind: "video")
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            Task { await state.refreshAllEngines() }
        }
    }

    private var hardwareSummaryCard: some View {
        ZStack {
            WoodSurfaceView(tone: .paleOak, cornerRadius: 26)
                .shadow(color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(0.14), radius: 18, y: 8)

            HStack(spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle().fill(KORATheme.statusEmerald).frame(width: 6, height: 6)
                        Text(state.telemetry.hardwareTier.badgeTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(KORATheme.espresso)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(Color.white.opacity(0.88)))

                    Text(state.telemetry.chipName)
                        .font(KORATheme.serif(26, weight: .regular))
                        .foregroundStyle(KORATheme.espresso)

                    Text("\(state.telemetry.cpuCores) cores · \(String(format: "%.0f GB", state.telemetry.totalMemoryGB)) unified memory · Specs auto-detected")
                        .font(.system(size: 12.5))
                        .foregroundStyle(KORATheme.walnutDeep.opacity(0.85))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 12) {
                    MemoryGaugeBar(
                        usedGB: state.telemetry.usedMemoryGB,
                        totalGB: state.telemetry.totalMemoryGB
                    )
                    HStack(spacing: 8) {
                        if state.missingModelsCount > 0 {
                            Button {
                                state.downloadAllMissingModels()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.system(size: 11.5))
                                    Text(
                                        state.isDownloadingAll
                                        ? "Downloading (\(state.downloadAllIndex)/\(state.downloadAllTotal))…"
                                        : String(format: "Install matched pack (%d · ~%.0f GB)", state.missingModelsCount, state.missingModelsEstGB)
                                    )
                                }
                            }
                            .buttonStyle(MonolithButtonStyle(prominent: true, compact: true, accent: KORATheme.cedarAccent))
                            .disabled(state.pullingModelId != nil)
                        } else {
                            HStack(spacing: 5) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(KORATheme.statusEmerald)
                                Text("All models ready")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(KORATheme.espresso)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.white.opacity(0.88)))
                        }

                        Button("Walkthrough") {
                            state.openWalkthrough()
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))

                        Button("Refresh") {
                            Task { await state.refreshAllEngines() }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))

                        Button("Free memory") {
                            Task { await state.flushAllUnifiedMemory() }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                    }
                }
            }
            .padding(24)
        }
    }

    private func curatedModelCard(item: CuratedOllamaModel, isAutoMatched: Bool) -> some View {
        let installed = state.ollamaModels.contains { $0.name == item.tag }
        let fitsThisMac = item.fits(totalMemoryGB: state.telemetry.totalMemoryGB)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    if isAutoMatched {
                        Text("Best fit")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(KORATheme.statusEmerald)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(KORATheme.tileSage.opacity(0.8)))
                    } else if !fitsThisMac {
                        Text("\(Int(item.minRamGB)) GB+ Mac")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(KORATheme.thermalAmber)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(KORATheme.tileClay.opacity(0.75)))
                    }
                }
                Text(item.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(KORATheme.inkSecondary)
                    .lineLimit(2)
                HStack(spacing: 5) {
                    ForEach(item.capabilities.prefix(2), id: \.self) { cap in
                        Text(cap.capitalized)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(KORATheme.tileOak.opacity(0.6)))
                    }
                    Text(String(format: "~%.1f GB RAM", item.estRamGB))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(fitsThisMac ? KORATheme.inkMuted : KORATheme.thermalAmber)
                }
            }
            Spacer()
            if installed {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(KORATheme.statusEmerald)
                    Text("Installed")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(KORATheme.statusEmerald)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(KORATheme.tileSage.opacity(0.7)))
            } else {
                Button("Install") {
                    state.pullOllamaModel(item.tag)
                }
                .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                .disabled(state.pullingModelId != nil)
            }
        }
        .padding(16)
        .monolithCard(radius: 20, fill: KORATheme.graphite)
    }

    private func mediaModelRow(model: MediaModelInfo, kind: String) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(kind == "image" ? KORATheme.tileOak : KORATheme.tileClay)
                    .frame(width: 46, height: 46)
                EditorialInkArt(
                    kind: kind == "image" ? .ceramicVessel : .motionRibbon,
                    inkColor: KORATheme.espresso,
                    size: 30
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(model.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(KORATheme.inkPrimary)
                    if model.recommended && (kind == "image" || state.telemetry.hardwareTier.recommendsVideoPack) {
                        Text("Recommended")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(KORATheme.tileOak))
                    }
                    if kind == "video" && !state.telemetry.hardwareTier.recommendsVideoPack {
                        Text("Best on 16 GB+")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(KORATheme.thermalAmber)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(KORATheme.tileClay.opacity(0.75)))
                    }
                    if model.loaded {
                        Text("In memory")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(KORATheme.thermalAmber)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(KORATheme.tileClay))
                    }
                }
                Text(model.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(KORATheme.inkSecondary)
                Text("\(model.repoId) · ~\(String(format: "%.1f GB", model.estRamGB)) memory · \(model.installed ? String(format: "%.2f GB on disk", model.diskGB) : String(format: "~%.1f GB download", model.estDiskGB))")
                    .font(.system(size: 11))
                    .foregroundStyle(KORATheme.inkMuted)
            }

            Spacer()

            if model.installed {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(KORATheme.statusEmerald)
                    Text("Ready")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(KORATheme.statusEmerald)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(KORATheme.tileSage.opacity(0.7)))
            } else {
                Button("Download") {
                    state.downloadMediaModel(id: model.id, kind: kind)
                }
                .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                .disabled(state.pullingModelId != nil)
            }
        }
        .padding(16)
        .monolithCard(radius: 20, fill: KORATheme.graphite)
    }
}

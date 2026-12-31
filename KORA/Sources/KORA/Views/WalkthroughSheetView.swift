import SwiftUI

// MARK: - Interactive Editorial Wood-on-Concrete Sable Walkthrough
struct WalkthroughSheetView: View {
    @Environment(AppState.self) private var state
    @State private var currentIndex: Int = 0

    private struct StepSlide: Identifiable {
        let id: Int
        let badge: String
        let title: String
        let subtitle: String
        let sketch: EditorialSketchKind
        let tileColor: Color
        let studio: KORAStudio?
        let shortcut: String?
        let points: [(icon: String, heading: String, detail: String)]
        let tip: String
    }

    private var slides: [StepSlide] {
        let tier = state.telemetry.hardwareTier
        let ramText = String(format: "%.0f GB", state.telemetry.totalMemoryGB)
        let packNote = tier == .compact
            ? "Compact 2–4 GB RAM models auto-selected so your \(ramText) MacBook stays cool and snappy."
            : "Sable auto-detects your \(state.telemetry.chipName) (\(ramText)) and matches the best local models automatically."

        return [
            StepSlide(
                id: 0,
                badge: "WELCOME TO SABLE",
                title: "Private AI, tuned to your Mac.",
                subtitle: packNote,
                sketch: .archWindow,
                tileColor: KORATheme.tileOak,
                studio: .vault,
                shortcut: nil,
                points: [
                    ("cpu", "Specs auto-detected", "\(state.telemetry.chipName) · \(ramText) unified memory → \(tier.badgeTitle)."),
                    ("sparkles", "Zero model guesswork", "Just type what you want in any tab—Sable silently picks the best local engine for every task."),
                    ("lock.shield", "100% private & offline", "Your chats, folders, inspo photos, and generated art stay on your Mac forever.")
                ],
                tip: "First time here? Click “Open Library” below and hit “Install matched pack” once so Sable downloads the right models for your Mac’s RAM."
            ),
            StepSlide(
                id: 1,
                badge: "ASK · ⌘1",
                title: "Everyday answers, diagrams & live views.",
                subtitle: "A calm thinking space that automatically turns complex answers into tables, offline diagrams, and interactive displays.",
                sketch: .botanicalBranch,
                tileColor: KORATheme.tileSage,
                studio: .chat,
                shortcut: "⌘1",
                points: [
                    ("bolt.fill", "Instant vs. Deep mode", "Use Instant for fast everyday replies, or switch to Deep when you want thorough reasoning and tool use."),
                    ("doc.text", "Drop any file or photo", "Drag in PDFs, screenshots, or code—Sable reads them locally and opens them in the slide-over Viewer."),
                    ("tablecells", "Smart Visuals", "Keep “Smart visuals” on to get crisp comparison tables, offline flowcharts, and interactive calculators automatically.")
                ],
                tip: "Click “Open view ↗” on any table, diagram, or code card to inspect it side-by-side or save it to disk."
            ),
            StepSlide(
                id: 2,
                badge: "STUDIO · ⌘2",
                title: "One unified project room with a full team.",
                subtitle: "Give Studio a brief and unlimited inspo images—Sable assembles specialists, builds real files, and follows up without redoing finished work.",
                sketch: .studioCompass,
                tileColor: KORATheme.tileOak,
                studio: .codex,
                shortcut: "⌘2",
                points: [
                    ("photo.stack", "Unlimited inspo context", "Drop or paste as many reference images as you want. They move cleanly into Project Context with auto-extracted color palettes."),
                    ("folder.badge.plus", "Automatic project folders", "New projects automatically create a clean folder in ~/Downloads—or pick an existing folder to edit files right in place."),
                    ("arrow.triangle.branch", "Smart incremental follow-ups", "Send a second message to tweak or add features; Studio remembers completed steps and only runs what’s new.")
                ],
                tip: "Watch the right panel to see the assembled team, active step, live tool calls, and every created file."
            ),
            StepSlide(
                id: 3,
                badge: "IMAGINE · ⌘3",
                title: "On-device art & unlimited moodboards.",
                subtitle: "Create high-res studio artwork privately on Apple Silicon using pure prompts or unlimited visual inspiration.",
                sketch: .ceramicVessel,
                tileColor: KORATheme.tileClay,
                studio: .image,
                shortcut: "⌘3",
                points: [
                    ("photo.on.rectangle.angled", "Inspo vs. Direct Edit", "Drop unlimited photos to blend their style & vibe while your prompt leads—or switch to Direct Edit to transform an image."),
                    ("aspectratio", "Visual format tiles & filmstrip", "Pick Square, Wide, Portrait, or Quick formats, then browse, copy, reveal, or animate any image from the filmstrip."),
                    ("thermometer.medium", "Built-in thermal & GPU care", "Back-to-back renders automatically clear GPU cache and tell you clearly if your Mac needs a brief cooldown.")
                ],
                tip: "Click “Animate” under any finished image to send it straight into Motion as a starting frame."
            ),
            StepSlide(
                id: 4,
                badge: "MOTION · ⌘4",
                title: "Generate & expand video right on your Mac.",
                subtitle: "Turn text or still frames into smooth clips, or seamlessly widen existing videos into 16:9, 21:9, or 9:16.",
                sketch: .motionRibbon,
                tileColor: KORATheme.tileStone,
                studio: .video,
                shortcut: "⌘4",
                points: [
                    ("film", "Create & Image-to-Video", "Describe a scene or load a starting frame from Imagine to animate it locally."),
                    ("arrow.up.left.and.arrow.down.right", "Expand any clip", "Switch to Expand, drop a video, choose a widescreen or vertical preset, and Sable fills in the edges while keeping original audio."),
                    ("memorychip", "Best on 16 GB+ Macs", "Video generation uses more unified memory; on 8 GB MacBooks, Ask, Studio, and Imagine are your fastest daily tools.")
                ],
                tip: "You can stop a long video expansion anytime—Sable saves the rendered portion cleanly."
            ),
            StepSlide(
                id: 5,
                badge: "HELPERS & LIBRARY · ⌘5 / ⌘6",
                title: "Custom assistants, auto-packs & shortcuts.",
                subtitle: "Build reusable local Helpers, manage your specs-matched models, and jump anywhere in one keystroke.",
                sketch: .archWindow,
                tileColor: KORATheme.tileSage,
                studio: .agents,
                shortcut: "⌘5",
                points: [
                    ("person.2", "Helpers (⌘5)", "Create reusable assistants equipped with local file, terminal, web search, and image tools."),
                    ("books.vertical", "Library (⌘6)", "Auto-matches models to your Mac’s RAM (including 2–4 GB models for 8 GB MacBooks) and lets you free memory in one click."),
                    ("command", "Essential shortcuts", "⌘1–⌘6 switch spaces · ⌘K opens Quick Search · ⌘N starts a new Ask page · Updating Sable never deletes your models.")
                ],
                tip: "Reopen this walkthrough anytime from the “?” button in the top-right bar or by pressing ⌘K → “Walkthrough”."
            ),
        ]
    }

    private var activeSlide: StepSlide {
        slides[min(max(0, currentIndex), slides.count - 1)]
    }

    var body: some View {
        ZStack {
            Color(red: 0.16, green: 0.13, blue: 0.10).opacity(0.36)
                .ignoresSafeArea()
                .onTapGesture {
                    state.markWalkthroughCompleted()
                }

            VStack(spacing: 0) {
                // Top Wood-Grain Hero Banner
                ZStack {
                    WoodSurfaceView(tone: .paleOak, cornerRadius: 0)
                    HStack(alignment: .center, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(activeSlide.badge)
                                    .font(.system(size: 10, weight: .semibold))
                                    .tracking(1.0)
                                    .foregroundStyle(KORATheme.espresso)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color.white.opacity(0.90)))

                                Text("Step \(currentIndex + 1) of \(slides.count)")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(KORATheme.walnutDeep.opacity(0.8))
                            }

                            Text(activeSlide.title)
                                .font(KORATheme.serif(26, weight: .regular))
                                .foregroundStyle(KORATheme.espresso)

                            Text(activeSlide.subtitle)
                                .font(.system(size: 13))
                                .lineSpacing(3)
                                .foregroundStyle(KORATheme.walnutDeep.opacity(0.86))
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 10)

                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color.white.opacity(0.68))
                                .frame(width: 84, height: 84)
                            EditorialInkArt(kind: activeSlide.sketch, inkColor: KORATheme.espresso, size: 58)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 24)
                }
                .frame(height: 158)
                .overlay(alignment: .topTrailing) {
                    Button {
                        state.markWalkthroughCompleted()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(KORATheme.espresso)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Color.white.opacity(0.85)))
                    }
                    .buttonStyle(.plain)
                    .padding(14)
                    .help("Close Walkthrough")
                }

                // Step Content Body
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(activeSlide.points.enumerated()), id: \.offset) { _, pt in
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(activeSlide.tileColor)
                                    .frame(width: 38, height: 38)
                                Image(systemName: pt.icon)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(KORATheme.espresso)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(pt.heading)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(KORATheme.inkPrimary)
                                Text(pt.detail)
                                    .font(.system(size: 12.5))
                                    .lineSpacing(3)
                                    .foregroundStyle(KORATheme.inkSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(KORATheme.plasterTint.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(KORATheme.hairline, lineWidth: 1))
                    }

                    // Pro Tip Callout
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(KORATheme.oakDeep)
                            .padding(.top, 2)
                        Text(activeSlide.tip)
                            .font(.system(size: 12))
                            .lineSpacing(2.5)
                            .foregroundStyle(KORATheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(KORATheme.tileOak.opacity(0.45)))
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 20)

                Divider().overlay(KORATheme.hairline)

                // Footer Navigation + Progress Dots
                HStack(spacing: 12) {
                    // Step Dots
                    HStack(spacing: 6) {
                        ForEach(slides) { s in
                            Button {
                                withAnimation(KORATheme.springSnappy) {
                                    currentIndex = s.id
                                }
                            } label: {
                                Capsule()
                                    .fill(s.id == currentIndex ? KORATheme.espresso : KORATheme.hairlineStrong)
                                    .frame(width: s.id == currentIndex ? 22 : 7, height: 7)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer()

                    if let targetStudio = activeSlide.studio {
                        Button {
                            state.activeStudio = targetStudio
                            state.markWalkthroughCompleted()
                        } label: {
                            HStack(spacing: 5) {
                                Text(currentIndex == 0 ? "Open Library" : "Open \(targetStudio.title)")
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10.5, weight: .semibold))
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                    }

                    if currentIndex > 0 {
                        Button("Back") {
                            withAnimation(KORATheme.springSnappy) {
                                currentIndex = max(0, currentIndex - 1)
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: false, compact: true))
                    }

                    if currentIndex < slides.count - 1 {
                        Button("Next") {
                            withAnimation(KORATheme.springSnappy) {
                                currentIndex = min(slides.count - 1, currentIndex + 1)
                            }
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                    } else {
                        Button("Start using Sable") {
                            state.markWalkthroughCompleted()
                        }
                        .buttonStyle(MonolithButtonStyle(prominent: true, compact: true))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 15)
                .background(KORATheme.graphite)
            }
            .frame(width: 680)
            .background(KORATheme.graphite)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(KORATheme.hairlineStrong.opacity(0.65), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.24), radius: 36, y: 14)
        }
    }
}

import AppKit
import SwiftUI

// MARK: - Real Procedural Wood-Grain Architectural Surface (White Oak / Honeyed Oak / Smoked Walnut)
enum WoodTone {
    case paleOak
    case honeyOak
    case smokedWalnut
}

struct WoodSurfaceView: View {
    var tone: WoodTone = .paleOak
    var cornerRadius: CGFloat = 24

    var body: some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            let colors: [Color]
            let fiberColor: Color
            switch tone {
            case .paleOak:
                colors = [
                    Color(red: 0.918, green: 0.855, blue: 0.776),
                    Color(red: 0.867, green: 0.776, blue: 0.675),
                    Color(red: 0.824, green: 0.718, blue: 0.604)
                ]
                fiberColor = Color(red: 0.45, green: 0.32, blue: 0.20)
            case .honeyOak:
                colors = [
                    Color(red: 0.835, green: 0.710, blue: 0.576),
                    Color(red: 0.745, green: 0.592, blue: 0.443),
                    Color(red: 0.659, green: 0.494, blue: 0.349)
                ]
                fiberColor = Color(red: 0.30, green: 0.19, blue: 0.11)
            case .smokedWalnut:
                colors = [
                    Color(red: 0.255, green: 0.192, blue: 0.145),
                    Color(red: 0.176, green: 0.133, blue: 0.102),
                    Color(red: 0.122, green: 0.094, blue: 0.075)
                ]
                fiberColor = Color(red: 0.04, green: 0.02, blue: 0.01)
            }

            ctx.fill(
                Path(rect),
                with: .linearGradient(
                    Gradient(colors: colors),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: size.width, y: size.height)
                )
            )

            // Organic horizontal timber grain striations
            let lines = max(24, Int(size.height / 4.2))
            for i in 0..<lines {
                let t = CGFloat(i) / CGFloat(lines)
                let y = t * size.height
                let wave = sin(t * .pi * 6.0 + CGFloat(i % 5) * 0.6) * 4.5
                var p = Path()
                p.move(to: CGPoint(x: -10, y: y))
                p.addQuadCurve(
                    to: CGPoint(x: size.width + 10, y: y + wave),
                    control: CGPoint(x: size.width * 0.48, y: y - wave * 1.2)
                )
                let alpha = (i % 5 == 0) ? 0.11 : ((i % 2 == 0) ? 0.055 : 0.03)
                ctx.stroke(p, with: .color(fiberColor.opacity(alpha)), lineWidth: (i % 7 == 0) ? 1.4 : 0.8)
            }

            // Subtle satin studio sheen across upper edge
            ctx.fill(
                Path(rect),
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.22), Color.clear, Color.black.opacity(0.06)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

// MARK: - Editorial Pen-and-Ink Line Illustrations (Mercer Street Style, Zero Generic AI Clipart)
enum EditorialSketchKind {
    case archWindow
    case botanicalBranch
    case studioCompass
    case ceramicVessel
    case motionRibbon
}

struct EditorialInkArt: View {
    let kind: EditorialSketchKind
    var inkColor: Color = KORATheme.espresso
    var size: CGFloat = 76

    var body: some View {
        Canvas { ctx, s in
            let w = s.width
            let h = s.height
            let stroke = StrokeStyle(lineWidth: max(1.3, w * 0.022), lineCap: .round, lineJoin: .round)
            let fine = StrokeStyle(lineWidth: max(0.9, w * 0.014), lineCap: .round, lineJoin: .round)

            switch kind {
            case .archWindow:
                // Architectural sunlit window arch + warm horizon lines
                var arch = Path()
                arch.move(to: CGPoint(x: w * 0.22, y: h * 0.86))
                arch.addLine(to: CGPoint(x: w * 0.22, y: h * 0.42))
                arch.addArc(center: CGPoint(x: w * 0.50, y: h * 0.42), radius: w * 0.28, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                arch.addLine(to: CGPoint(x: w * 0.78, y: h * 0.86))
                arch.closeSubpath()
                ctx.stroke(arch, with: .color(inkColor), style: stroke)

                // Inner architectural depth reveal
                var inner = Path()
                inner.move(to: CGPoint(x: w * 0.30, y: h * 0.86))
                inner.addLine(to: CGPoint(x: w * 0.30, y: h * 0.44))
                inner.addArc(center: CGPoint(x: w * 0.52, y: h * 0.44), radius: w * 0.22, startAngle: .degrees(180), endAngle: .degrees(20), clockwise: false)
                ctx.stroke(inner, with: .color(inkColor.opacity(0.65)), style: fine)

                // Sun circle + diagonal louver hatching
                let sun = Path(ellipseIn: CGRect(x: w * 0.43, y: h * 0.32, width: w * 0.16, height: w * 0.16))
                ctx.stroke(sun, with: .color(inkColor), style: fine)
                var base = Path()
                base.move(to: CGPoint(x: w * 0.10, y: h * 0.86))
                base.addLine(to: CGPoint(x: w * 0.90, y: h * 0.86))
                ctx.stroke(base, with: .color(inkColor), style: stroke)
                for i in 0..<4 {
                    var hatch = Path()
                    let y = h * (0.60 + CGFloat(i) * 0.065)
                    hatch.move(to: CGPoint(x: w * 0.34, y: y))
                    hatch.addLine(to: CGPoint(x: w * 0.68, y: y - h * 0.05))
                    ctx.stroke(hatch, with: .color(inkColor.opacity(0.45)), style: fine)
                }

            case .botanicalBranch:
                // Fine-line olive/oak botanical sprig
                var stem = Path()
                stem.move(to: CGPoint(x: w * 0.20, y: h * 0.84))
                stem.addQuadCurve(to: CGPoint(x: w * 0.80, y: h * 0.18), control: CGPoint(x: w * 0.44, y: h * 0.46))
                ctx.stroke(stem, with: .color(inkColor), style: stroke)

                let leaves: [(CGPoint, CGPoint, CGPoint)] = [
                    (CGPoint(x: w * 0.34, y: h * 0.66), CGPoint(x: w * 0.16, y: h * 0.54), CGPoint(x: w * 0.28, y: h * 0.46)),
                    (CGPoint(x: w * 0.44, y: h * 0.56), CGPoint(x: w * 0.66, y: h * 0.62), CGPoint(x: w * 0.64, y: h * 0.48)),
                    (CGPoint(x: w * 0.56, y: h * 0.42), CGPoint(x: w * 0.38, y: h * 0.26), CGPoint(x: w * 0.52, y: h * 0.24)),
                    (CGPoint(x: w * 0.68, y: h * 0.30), CGPoint(x: w * 0.86, y: h * 0.36), CGPoint(x: w * 0.84, y: h * 0.24)),
                ]
                for (basePt, tip, ctrl) in leaves {
                    var leaf = Path()
                    leaf.move(to: basePt)
                    leaf.addQuadCurve(to: tip, control: ctrl)
                    leaf.addQuadCurve(to: basePt, control: CGPoint(x: (basePt.x + tip.x) * 0.5, y: max(basePt.y, tip.y) + h * 0.04))
                    ctx.stroke(leaf, with: .color(inkColor), style: fine)
                }

            case .studioCompass:
                // Minimal drafting compass / architectural arcs
                let outer = Path(ellipseIn: CGRect(x: w * 0.16, y: h * 0.16, width: w * 0.68, height: h * 0.68))
                ctx.stroke(outer, with: .color(inkColor), style: stroke)
                let inner = Path(ellipseIn: CGRect(x: w * 0.30, y: h * 0.30, width: w * 0.40, height: h * 0.40))
                ctx.stroke(inner, with: .color(inkColor.opacity(0.6)), style: fine)
                var needle = Path()
                needle.move(to: CGPoint(x: w * 0.50, y: h * 0.10))
                needle.addLine(to: CGPoint(x: w * 0.50, y: h * 0.90))
                needle.move(to: CGPoint(x: w * 0.10, y: h * 0.50))
                needle.addLine(to: CGPoint(x: w * 0.90, y: h * 0.50))
                ctx.stroke(needle, with: .color(inkColor.opacity(0.55)), style: fine)
                var diag = Path()
                diag.move(to: CGPoint(x: w * 0.28, y: h * 0.72))
                diag.addLine(to: CGPoint(x: w * 0.72, y: h * 0.28))
                ctx.stroke(diag, with: .color(inkColor), style: stroke)

            case .ceramicVessel:
                // Hand-sketched minimalist ceramic studio vessel
                var vase = Path()
                vase.move(to: CGPoint(x: w * 0.38, y: h * 0.22))
                vase.addLine(to: CGPoint(x: w * 0.62, y: h * 0.22))
                vase.addCurve(to: CGPoint(x: w * 0.74, y: h * 0.62), control1: CGPoint(x: w * 0.60, y: h * 0.38), control2: CGPoint(x: w * 0.78, y: h * 0.45))
                vase.addQuadCurve(to: CGPoint(x: w * 0.64, y: h * 0.84), control: CGPoint(x: w * 0.72, y: h * 0.78))
                vase.addLine(to: CGPoint(x: w * 0.36, y: h * 0.84))
                vase.addQuadCurve(to: CGPoint(x: w * 0.26, y: h * 0.62), control: CGPoint(x: w * 0.28, y: h * 0.78))
                vase.addCurve(to: CGPoint(x: w * 0.38, y: h * 0.22), control1: CGPoint(x: w * 0.22, y: h * 0.45), control2: CGPoint(x: w * 0.40, y: h * 0.38))
                ctx.stroke(vase, with: .color(inkColor), style: stroke)
                let rim = Path(ellipseIn: CGRect(x: w * 0.38, y: h * 0.18, width: w * 0.24, height: h * 0.08))
                ctx.stroke(rim, with: .color(inkColor), style: fine)
                // Shading strokes
                for i in 0..<3 {
                    var sh = Path()
                    let x = w * (0.56 + CGFloat(i) * 0.045)
                    sh.move(to: CGPoint(x: x, y: h * 0.48))
                    sh.addQuadCurve(to: CGPoint(x: x - w * 0.03, y: h * 0.74), control: CGPoint(x: x + w * 0.04, y: h * 0.62))
                    ctx.stroke(sh, with: .color(inkColor.opacity(0.42)), style: fine)
                }

            case .motionRibbon:
                // Kinetic sculptural cinema wave ribbon
                var wave1 = Path()
                wave1.move(to: CGPoint(x: w * 0.14, y: h * 0.62))
                wave1.addCurve(to: CGPoint(x: w * 0.86, y: h * 0.38), control1: CGPoint(x: w * 0.38, y: h * 0.16), control2: CGPoint(x: w * 0.62, y: h * 0.84))
                ctx.stroke(wave1, with: .color(inkColor), style: stroke)

                var wave2 = Path()
                wave2.move(to: CGPoint(x: w * 0.14, y: h * 0.74))
                wave2.addCurve(to: CGPoint(x: w * 0.86, y: h * 0.50), control1: CGPoint(x: w * 0.38, y: h * 0.28), control2: CGPoint(x: w * 0.62, y: h * 0.96))
                ctx.stroke(wave2, with: .color(inkColor.opacity(0.6)), style: fine)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Sculptural Sable Wood-on-Concrete Mark
struct KORAMark: View {
    var size: CGFloat = 28
    var revealProgress: CGFloat = 1.0
    var showDatumDot: Bool = true

    var body: some View {
        Canvas { ctx, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let p = max(0, min(1, revealProgress))
            let slide = (1 - p) * w * 0.14

            let upperRect = CGRect(
                x: w * 0.08 - slide,
                y: h * 0.16,
                width: w * 0.66,
                height: h * 0.30
            )
            let upperPath = Path(roundedRect: upperRect, cornerRadius: upperRect.height * 0.5)
            ctx.fill(
                upperPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.85, green: 0.75, blue: 0.63).opacity(Double(p)),
                        Color(red: 0.70, green: 0.55, blue: 0.40).opacity(Double(p))
                    ]),
                    startPoint: CGPoint(x: upperRect.minX, y: upperRect.minY),
                    endPoint: CGPoint(x: upperRect.maxX, y: upperRect.maxY)
                )
            )

            let lowerRect = CGRect(
                x: w * 0.26 + slide,
                y: h * 0.54,
                width: w * 0.66,
                height: h * 0.30
            )
            let lowerPath = Path(roundedRect: lowerRect, cornerRadius: lowerRect.height * 0.5)
            ctx.fill(
                lowerPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.42, green: 0.31, blue: 0.22).opacity(Double(p)),
                        Color(red: 0.18, green: 0.13, blue: 0.10).opacity(Double(p))
                    ]),
                    startPoint: CGPoint(x: lowerRect.minX, y: lowerRect.minY),
                    endPoint: CGPoint(x: lowerRect.maxX, y: lowerRect.maxY)
                )
            )

            if showDatumDot && p > 0.55 {
                let r = max(1.4, upperRect.height * 0.16)
                let dotRect = CGRect(
                    x: upperRect.minX + upperRect.height * 0.5 - r,
                    y: upperRect.midY - r,
                    width: r * 2,
                    height: r * 2
                )
                ctx.fill(
                    Path(ellipseIn: dotRect),
                    with: .color(KORATheme.graphite.opacity(Double((p - 0.55) / 0.45)))
                )
            }
        }
        .frame(width: size, height: size)
    }
}

struct WoodGrainStrip: View {
    var height: CGFloat = 3

    var body: some View {
        LinearGradient(
            colors: [
                KORATheme.oakLight,
                KORATheme.oakWarm,
                KORATheme.oakDeep
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(height: height)
        .clipShape(Capsule())
    }
}

struct TelemetryLED: View {
    var color: Color
    var pulsing: Bool = false
    var size: CGFloat = 6

    @State private var pulsePhase = false

    var body: some View {
        ZStack {
            if pulsing {
                Circle()
                    .fill(color.opacity(pulsePhase ? 0.08 : 0.32))
                    .frame(width: size * 2.5, height: size * 2.5)
                    .scaleEffect(pulsePhase ? 1.25 : 0.85)
            }
            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .frame(width: size * 2.2, height: size * 2.2)
        .onAppear {
            guard pulsing else { return }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulsePhase = true
            }
        }
        .onChange(of: pulsing) { _, isPulsing in
            if isPulsing {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    pulsePhase = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.25)) {
                    pulsePhase = false
                }
            }
        }
    }
}

// MARK: - Mercer Street Pill Button Style (Deep Espresso or Warm White Capsule)
struct MonolithButtonStyle: ButtonStyle {
    var prominent: Bool = false
    var compact: Bool = false
    var accent: Color? = nil
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let baseProminent = accent ?? KORATheme.espresso
        let hoverProminent = accent?.opacity(0.88) ?? KORATheme.walnutDeep
        let fill: Color = {
            if !isEnabled {
                return prominent ? KORATheme.tileStone : KORATheme.plasterTint
            }
            if prominent {
                return isHovered ? hoverProminent : baseProminent
            }
            return isHovered ? KORATheme.titaniumHover : KORATheme.graphite
        }()

        let fg: Color = {
            if !isEnabled {
                return KORATheme.inkMuted
            }
            return prominent ? Color(red: 0.985, green: 0.978, blue: 0.968) : KORATheme.inkPrimary
        }()

        configuration.label
            .font(.system(size: compact ? 12 : 13.5, weight: .medium))
            .foregroundStyle(fg)
            .padding(.horizontal, compact ? 14 : 20)
            .padding(.vertical, compact ? 7.5 : 11)
            .background(Capsule().fill(fill))
            .overlay(
                Capsule()
                    .strokeBorder(
                        prominent ? Color.clear : KORATheme.hairlineStrong.opacity(isEnabled ? 0.6 : 0.3),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(isEnabled ? (prominent ? 0.16 : 0.04) : 0.0),
                radius: prominent ? 12 : 5,
                y: prominent ? 5 : 2
            )
            .scaleEffect(configuration.isPressed && isEnabled ? 0.97 : 1.0)
            .animation(KORATheme.springSnappy, value: configuration.isPressed)
            .animation(.easeOut(duration: 0.15), value: isHovered)
            .onHover { isHovered = $0 }
    }
}

// MARK: - Bespoke Sable Tactile Slider (Replaces Generic macOS Ticked Sliders)
struct SableSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    var trackFill: Color = KORATheme.oakDeep

    @State private var isHovered = false
    @State private var isDragging = false

    private var normalized: Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return min(1, max(0, (value - range.lowerBound) / span))
    }

    var body: some View {
        GeometryReader { geo in
            let thumbSize: CGFloat = 18
            let trackWidth = max(1, geo.size.width - thumbSize)
            let thumbX = trackWidth * normalized

            ZStack(alignment: .leading) {
                // Recessed warm concrete groove
                Capsule()
                    .fill(KORATheme.obsidian)
                    .overlay(
                        Capsule()
                            .strokeBorder(KORATheme.hairlineStrong.opacity(0.45), lineWidth: 0.8)
                    )
                    .frame(height: 6)
                    .padding(.horizontal, thumbSize * 0.5)

                // Filled tactile oak-to-espresso progress bar
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [KORATheme.oakWarm, trackFill],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(6, thumbX + thumbSize * 0.5), height: 6)
                    .padding(.leading, thumbSize * 0.5)

                // Sculpted gallery white & espresso circular thumb
                ZStack {
                    Circle()
                        .fill(KORATheme.graphite)
                        .shadow(
                            color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(isDragging ? 0.24 : 0.15),
                            radius: isDragging ? 7 : 4,
                            y: 2
                        )
                    Circle()
                        .strokeBorder(isDragging || isHovered ? KORATheme.espresso : KORATheme.oakDeep.opacity(0.65), lineWidth: 1.8)
                    Circle()
                        .fill(KORATheme.espresso)
                        .frame(width: 5, height: 5)
                }
                .frame(width: thumbSize, height: thumbSize)
                .scaleEffect(isDragging ? 1.16 : (isHovered ? 1.07 : 1.0))
                .offset(x: thumbX)
                .animation(KORATheme.springSnappy, value: isDragging)
                .animation(.easeOut(duration: 0.14), value: isHovered)
            }
            .frame(height: 24)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        isDragging = true
                        let raw = (gesture.location.x - thumbSize * 0.5) / trackWidth
                        let clamped = min(1, max(0, Double(raw)))
                        var next = range.lowerBound + clamped * (range.upperBound - range.lowerBound)
                        if let step, step > 0 {
                            next = (next / step).rounded() * step
                            next = min(range.upperBound, max(range.lowerBound, next))
                        }
                        value = next
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
            .onHover { isHovered = $0 }
        }
        .frame(height: 24)
    }
}

// MARK: - Mercer-Street Tactile Circular Stepper (–  value  +)
struct SableStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step: Int = 1
    var suffix: String = ""

    var body: some View {
        HStack(spacing: 8) {
            stepperButton(systemName: "minus", enabled: value - step >= range.lowerBound) {
                value = max(range.lowerBound, value - step)
            }

            Text(suffix.isEmpty ? "\(value)" : "\(value) \(suffix)")
                .font(.system(size: 12.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(KORATheme.inkPrimary)
                .frame(minWidth: suffix.isEmpty ? 28 : 54)

            stepperButton(systemName: "plus", enabled: value + step <= range.upperBound) {
                value = min(range.upperBound, value + step)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Capsule().fill(KORATheme.plasterTint))
        .overlay(Capsule().strokeBorder(KORATheme.hairline, lineWidth: 1))
    }

    private func stepperButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(KORATheme.springSnappy) { action() }
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(enabled ? KORATheme.espresso : KORATheme.inkMuted.opacity(0.45))
                .frame(width: 24, height: 24)
                .background(Circle().fill(enabled ? KORATheme.graphite : Color.clear))
                .overlay(Circle().strokeBorder(enabled ? KORATheme.hairline : Color.clear, lineWidth: 1))
                .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(enabled ? 0.06 : 0), radius: 3, y: 1)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

// MARK: - Sculpted Warm-Concrete Prompt Well (Replaces Raw Gray TextEditor Boxes)
struct SablePromptWell: View {
    @Binding var text: String
    var placeholder: String
    var height: CGFloat = 114

    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(placeholder)
                    .font(.system(size: 13))
                    .lineSpacing(3.5)
                    .foregroundStyle(KORATheme.inkMuted)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .allowsHitTesting(false)
            }

            TextEditor(text: $text)
                .font(.system(size: 13))
                .lineSpacing(3.5)
                .foregroundStyle(KORATheme.inkPrimary)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.never)
                .focused($isFocused)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
        }
        .frame(height: height)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isFocused ? KORATheme.graphite : KORATheme.plasterTint)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    isFocused ? KORATheme.oakWarm : KORATheme.hairlineStrong.opacity(0.55),
                    lineWidth: isFocused ? 1.5 : 1
                )
        )
        .shadow(
            color: Color(red: 0.22, green: 0.16, blue: 0.10).opacity(isFocused ? 0.08 : 0.02),
            radius: isFocused ? 12 : 4,
            y: isFocused ? 4 : 1
        )
        .animation(KORATheme.springSnappy, value: isFocused)
    }
}

// MARK: - Calm Editorial Section Header (Replaces Screaming ALL-CAPS Developer Labels)
struct SableSectionHeader<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: () -> Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(KORATheme.inkPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(KORATheme.inkMuted)
                }
            }
            Spacer()
            trailing()
        }
    }
}

// MARK: - Mercer-Street Tactile Circular Icon Button
struct SableCircleButton: View {
    let systemName: String
    var size: CGFloat = 32
    var active: Bool = false
    var activeColor: Color = KORATheme.espresso
    var action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(active ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.espresso)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(active ? activeColor : (isHovered ? KORATheme.titaniumHover : KORATheme.plasterTint))
                )
                .overlay(
                    Circle()
                        .strokeBorder(active ? Color.clear : KORATheme.hairlineStrong.opacity(0.55), lineWidth: 1)
                )
                .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(isHovered || active ? 0.10 : 0.03), radius: 5, y: 2)
                .scaleEffect(isHovered ? 1.04 : 1.0)
                .animation(.easeOut(duration: 0.14), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Visual Proportional Aspect Ratio Tile (Draws Actual Frame Proportions!)
struct SableAspectTile: View {
    let label: String
    let detail: String
    let widthRatio: CGFloat
    let heightRatio: CGFloat
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let maxEdge: CGFloat = 20
        let scale = maxEdge / max(widthRatio, heightRatio)
        let boxW = max(9, widthRatio * scale)
        let boxH = max(9, heightRatio * scale)

        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                        .strokeBorder(
                            isSelected ? KORATheme.oakLight : KORATheme.espresso.opacity(0.55),
                            lineWidth: 1.5
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                .fill(isSelected ? KORATheme.oakWarm.opacity(0.24) : KORATheme.tileOak.opacity(0.45))
                        )
                        .frame(width: boxW, height: boxH)
                }
                .frame(height: 22)

                VStack(spacing: 1) {
                    Text(label)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isSelected ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.inkPrimary)
                    Text(detail)
                        .font(.system(size: 9.5))
                        .foregroundStyle(isSelected ? KORATheme.oakLight.opacity(0.85) : KORATheme.inkMuted)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isSelected ? KORATheme.espresso : (isHovered ? KORATheme.titaniumHover : KORATheme.plasterTint))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isSelected ? Color.clear : KORATheme.hairline, lineWidth: 1)
            )
            .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(isSelected ? 0.16 : 0.02), radius: isSelected ? 10 : 3, y: isSelected ? 4 : 1)
            .animation(KORATheme.springSnappy, value: isSelected)
            .animation(.easeOut(duration: 0.14), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Tactile Choice Chip Pill (Calm Title Case)
struct SableChip: View {
    let title: String
    var symbol: String? = nil
    var isSelected: Bool = false
    var activeFill: Color = KORATheme.espresso
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 10, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
            }
            .foregroundStyle(isSelected ? Color(red: 0.99, green: 0.98, blue: 0.96) : (isHovered ? KORATheme.inkPrimary : KORATheme.inkSecondary))
            .padding(.horizontal, 12)
            .padding(.vertical, 6.5)
            .background(
                Capsule()
                    .fill(isSelected ? activeFill : (isHovered ? KORATheme.titaniumHover : KORATheme.plasterTint))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : KORATheme.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Tactile Media / File Drop Slot (Replaces Generic Dashed Gray Boxes)
struct SableDropSlot: View {
    let title: String
    let subtitle: String
    let symbol: String
    var previewImagePath: String? = nil
    var tileColor: Color = KORATheme.tileOak
    var isTargeted: Bool = false
    var onPick: () -> Void
    var onClear: (() -> Void)? = nil

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 11) {
            Button(action: onPick) {
                HStack(spacing: 11) {
                    if let path = previewImagePath, let img = NSImage(contentsOfFile: path) {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 42, height: 36)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(tileColor)
                                .frame(width: 38, height: 38)
                            Image(systemName: symbol)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(KORATheme.espresso)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(KORATheme.inkPrimary)
                            .lineLimit(1)
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(KORATheme.inkMuted)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)
                }
            }
            .buttonStyle(.plain)

            if let onClear, previewImagePath != nil {
                Button(action: onClear) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(KORATheme.graphite))
                        .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(KORATheme.espresso)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(KORATheme.graphite))
                    .overlay(Circle().strokeBorder(KORATheme.hairline, lineWidth: 1))
                    .allowsHitTesting(false)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isTargeted ? KORATheme.tileOak.opacity(0.65) : (isHovered ? KORATheme.titaniumHover.opacity(0.75) : KORATheme.plasterTint))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    isTargeted ? KORATheme.oakDeep : KORATheme.hairlineStrong.opacity(0.5),
                    style: previewImagePath == nil ? StrokeStyle(lineWidth: 1.1, dash: [5, 4]) : StrokeStyle(lineWidth: 1)
                )
        )
        .onHover { isHovered = $0 }
    }
}

// MARK: - Editorial Starter Mission Row (Mercer Street Card + Tinted Ink Tile + Circular +)
struct SableStarterRow: View {
    let sketch: EditorialSketchKind
    let tileColor: Color
    let title: String
    let subtitle: String
    var badge: String? = nil
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(tileColor)
                        .frame(width: 52, height: 52)
                    EditorialInkArt(kind: sketch, inkColor: KORATheme.espresso, size: 36)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(KORATheme.inkPrimary)
                        if let badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(KORATheme.oakDeep)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(KORATheme.tileOak.opacity(0.65)))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(KORATheme.inkSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)

                Image(systemName: "plus")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isHovered ? Color(red: 0.99, green: 0.98, blue: 0.96) : KORATheme.espresso)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(isHovered ? KORATheme.espresso : KORATheme.plasterTint))
                    .overlay(Circle().strokeBorder(isHovered ? Color.clear : KORATheme.hairline, lineWidth: 1))
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isHovered ? KORATheme.graphite : KORATheme.plasterTint.opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(isHovered ? KORATheme.hairlineStrong.opacity(0.65) : KORATheme.hairline, lineWidth: 1)
            )
            .shadow(color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(isHovered ? 0.06 : 0.015), radius: isHovered ? 12 : 4, y: isHovered ? 4 : 1)
            .animation(.easeOut(duration: 0.16), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct MemoryGaugeBar: View {
    var usedGB: Double
    var totalGB: Double

    private var ratio: Double {
        guard totalGB > 0 else { return 0 }
        return min(1.0, max(0.0, usedGB / totalGB))
    }

    private var barColor: Color {
        if ratio > 0.85 { return KORATheme.alertCrimson }
        if ratio > 0.70 { return KORATheme.thermalAmber }
        return KORATheme.oakDeep
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text("Memory")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KORATheme.inkMuted)
                Text(String(format: "%.1f of %.0f GB", usedGB, totalGB))
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(KORATheme.inkPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(KORATheme.hairlineStrong.opacity(0.45))
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(4, geo.size.width * ratio))
                        .animation(KORATheme.springFluid, value: ratio)
                }
            }
            .frame(width: 120, height: 4.5)
        }
    }
}

struct ShutterRevealModifier: ViewModifier {
    var revealed: Bool

    func body(content: Content) -> some View {
        content
            .mask(
                GeometryReader { geo in
                    Rectangle()
                        .frame(height: revealed ? geo.size.height : 0)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            )
            .scaleEffect(revealed ? 1.0 : 1.02)
            .opacity(revealed ? 1.0 : 0.2)
            .animation(.spring(response: 0.58, dampingFraction: 0.86), value: revealed)
    }
}

struct StructuredMarkdownView: View {
    let text: String
    var isStreaming: Bool = false
    var onOpenArtifact: ((CanvasArtifact) -> Void)? = nil
    var onOpenFile: ((String) -> Void)? = nil

    var body: some View {
        RichMarkdownView(text: text, isStreaming: isStreaming, onOpenArtifact: onOpenArtifact, onOpenFile: onOpenFile)
    }
}

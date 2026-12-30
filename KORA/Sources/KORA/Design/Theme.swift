import SwiftUI

enum KORATheme {
    // MARK: - Architectural White Concrete + Real Wood + Deep Espresso Contrast
    // Concrete stays crisp, cool-warm architectural matte white so Wood & Espresso POP unmistakably!
    static let void          = Color(red: 0.945, green: 0.937, blue: 0.922) // #F1EFEA Cast White Concrete
    static let obsidian      = Color(red: 0.922, green: 0.912, blue: 0.894) // #EBE9E4 Architectural Stone
    static let graphite      = Color(red: 1.000, green: 0.998, blue: 0.994) // #FFFEFD Crisp Gallery White Card
    static let titanium      = Color(red: 0.945, green: 0.929, blue: 0.902) // #F1EDE6 Soft Warm Concrete Pill
    static let titaniumHover = Color(red: 0.906, green: 0.878, blue: 0.835) // #E7E0D5 Brushed Pale Oak Hover

    // MARK: - Signature Wood & Espresso Palette (Mercer Street Contrast × Wood on White Concrete)
    static let espresso      = Color(red: 0.102, green: 0.082, blue: 0.071) // #1A1512 Deep Espresso-Walnut (active pills & floating dock)
    static let oakLight      = Color(red: 0.894, green: 0.812, blue: 0.714) // #E4CFB6 Sunlit Natural White Oak
    static let oakWarm       = Color(red: 0.761, green: 0.608, blue: 0.455) // #C29B74 Rich Honeyed Oak
    static let oakDeep       = Color(red: 0.545, green: 0.392, blue: 0.259) // #8B6442 Aged Architectural Oak
    static let walnutDeep    = Color(red: 0.165, green: 0.125, blue: 0.098) // #2A2019 Smoked Walnut
    static let cedarAccent   = Color(red: 0.620, green: 0.290, blue: 0.220) // #9E4A38 Warm Terracotta-Cedar CTA
    static let plasterTint   = Color(red: 0.965, green: 0.957, blue: 0.945) // #F6F4F1 Gallery Canvas

    // Soft tinted icon tiles (inspired by editorial café cards, harmonized to wood/stone/botanicals)
    static let tileOak       = Color(red: 0.933, green: 0.882, blue: 0.824) // #EEE1D2
    static let tileSage      = Color(red: 0.882, green: 0.914, blue: 0.886) // #E1E9E2
    static let tileClay      = Color(red: 0.945, green: 0.878, blue: 0.847) // #F1E0D8
    static let tileStone     = Color(red: 0.906, green: 0.902, blue: 0.886) // #E7E6E2

    // MARK: - Hairlines & Shadows
    static let hairline       = Color(red: 0.14, green: 0.11, blue: 0.09).opacity(0.07)
    static let hairlineStrong = Color(red: 0.14, green: 0.11, blue: 0.09).opacity(0.14)
    static let specularTop    = Color.white.opacity(0.95)
    static let chromeLight    = Color(red: 0.102, green: 0.082, blue: 0.071) // Deep Espresso active pill fill

    // MARK: - Editorial Espresso & Stone Ink
    static let inkPrimary   = Color(red: 0.102, green: 0.082, blue: 0.071) // #1A1512 Crisp Espresso Ink
    static let inkSecondary = Color(red: 0.380, green: 0.345, blue: 0.314) // #615850 Warm Taupe
    static let inkMuted     = Color(red: 0.565, green: 0.529, blue: 0.494) // #90877E Concrete Stone

    // MARK: - Accent Status Pigments
    static let telemetryCyan = Color(red: 0.620, green: 0.365, blue: 0.240) // Warm Cedar-Oak Accent
    static let statusEmerald = Color(red: 0.298, green: 0.482, blue: 0.369) // Botanical Eucalyptus Sage
    static let thermalAmber  = Color(red: 0.761, green: 0.506, blue: 0.220) // Warm Ochre
    static let alertCrimson  = Color(red: 0.667, green: 0.235, blue: 0.212) // Deep Terracotta

    // MARK: - Motion Curves
    static let springFluid   = Animation.spring(response: 0.38, dampingFraction: 0.85)
    static let springSnappy  = Animation.spring(response: 0.25, dampingFraction: 0.82)
    static let springCinema  = Animation.spring(response: 0.72, dampingFraction: 0.88)

    // MARK: - Editorial Typography
    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func codeFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

struct MonolithCardModifier: ViewModifier {
    var radius: CGFloat = 20
    var fill: Color = KORATheme.graphite
    var elevated: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        elevated ? KORATheme.hairlineStrong.opacity(0.6) : KORATheme.hairline,
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color(red: 0.16, green: 0.12, blue: 0.08).opacity(elevated ? 0.08 : 0.035),
                radius: elevated ? 22 : 10,
                y: elevated ? 8 : 4
            )
    }
}

extension View {
    func monolithCard(radius: CGFloat = 20, fill: Color = KORATheme.graphite, elevated: Bool = false) -> some View {
        modifier(MonolithCardModifier(radius: radius, fill: fill, elevated: elevated))
    }

    func instrumentLabel() -> some View {
        self
            .font(.system(size: 11, weight: .semibold, design: .default))
            .tracking(0.3)
            .foregroundStyle(KORATheme.inkMuted)
    }
}

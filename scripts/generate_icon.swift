import AppKit
import CoreGraphics
import Foundation

// Renders a chic, architectural "Wood on White Concrete" macOS App Icon for SABLE
// Cast matte off-white concrete squircle, subtle mineral plaster texture,
// and a sculptural honeyed white-oak wooden S-ribbon emblem casting warm gallery daylight shadow.

func superellipsePath(in rect: CGRect, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let minX = rect.minX, minY = rect.minY, maxX = rect.maxX, maxY = rect.maxY
    let r = radius
    let k: CGFloat = 0.55228475 * 1.12

    path.move(to: CGPoint(x: minX + r, y: minY))
    path.addLine(to: CGPoint(x: maxX - r, y: minY))
    path.addCurve(
        to: CGPoint(x: maxX, y: minY + r),
        control1: CGPoint(x: maxX - r * (1 - k), y: minY),
        control2: CGPoint(x: maxX, y: minY + r * (1 - k))
    )
    path.addLine(to: CGPoint(x: maxX, y: maxY - r))
    path.addCurve(
        to: CGPoint(x: maxX - r, y: maxY),
        control1: CGPoint(x: maxX, y: maxY - r * (1 - k)),
        control2: CGPoint(x: maxX - r * (1 - k), y: maxY)
    )
    path.addLine(to: CGPoint(x: minX + r, y: maxY))
    path.addCurve(
        to: CGPoint(x: minX, y: maxY - r),
        control1: CGPoint(x: minX + r * (1 - k), y: maxY),
        control2: CGPoint(x: minX, y: maxY - r * (1 - k))
    )
    path.addLine(to: CGPoint(x: minX, y: minY + r))
    path.addCurve(
        to: CGPoint(x: minX + r, y: minY),
        control1: CGPoint(x: minX, y: minY + r * (1 - k)),
        control2: CGPoint(x: minX + r * (1 - k), y: minY)
    )
    path.closeSubpath()
    return path
}

func drawWoodFill(in ctx: CGContext, rect: CGRect, lightWood: Bool, size: Int) {
    let cs = CGColorSpaceCreateDeviceRGB()
    let colors: [CGColor] = lightWood
        ? [
            CGColor(red: 0.85, green: 0.75, blue: 0.63, alpha: 1.0), // sunlit pale white oak
            CGColor(red: 0.73, green: 0.58, blue: 0.43, alpha: 1.0), // honeyed oak midtone
            CGColor(red: 0.59, green: 0.44, blue: 0.30, alpha: 1.0), // warm cedar edge
        ]
        : [
            CGColor(red: 0.63, green: 0.47, blue: 0.33, alpha: 1.0), // warm smoked oak
            CGColor(red: 0.47, green: 0.33, blue: 0.22, alpha: 1.0), // rich walnut
            CGColor(red: 0.34, green: 0.24, blue: 0.16, alpha: 1.0), // deep architectural timber
        ]
    let grad = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: [0.0, 0.52, 1.0])!
    ctx.drawLinearGradient(
        grad,
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY),
        options: []
    )

    // Delicate organic wood grain fibers
    if size >= 64 {
        let fiberCount = min(size / 5, 90)
        for i in 0..<fiberCount {
            let t = CGFloat(i) / CGFloat(fiberCount)
            let y = rect.minY + t * rect.height
            let wave = sin(t * .pi * 5.0) * (rect.height * 0.015)
            let darkAlpha = (i % 4 == 0) ? 0.10 : 0.04
            ctx.setStrokeColor(CGColor(red: 0.22, green: 0.14, blue: 0.08, alpha: darkAlpha))
            ctx.setLineWidth(max(0.6, CGFloat(size) / 680.0))
            ctx.move(to: CGPoint(x: rect.minX - 10, y: y))
            ctx.addQuadCurve(
                to: CGPoint(x: rect.maxX + 10, y: y + wave),
                control: CGPoint(x: rect.midX, y: y - wave * 1.4)
            )
            ctx.strokePath()
        }
    }
}

func renderIcon(size: Int) -> CGImage {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    let pad = s * 0.092
    let iconRect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let cornerRadius = iconRect.width * 0.228
    let squircle = superellipsePath(in: iconRect, radius: cornerRadius)

    // 1. Soft architectural grounding shadow
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.016),
        blur: s * 0.036,
        color: CGColor(red: 0.16, green: 0.13, blue: 0.10, alpha: 0.28)
    )
    ctx.addPath(squircle)
    ctx.setFillColor(CGColor(red: 0.94, green: 0.92, blue: 0.89, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to cast-concrete squircle
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // 2. Cast Matte Off-White Concrete Base (sunlit top-left to warm travertine bottom-right)
    let concreteColors = [
        CGColor(red: 0.975, green: 0.965, blue: 0.948, alpha: 1.0), // sunlit limewash white
        CGColor(red: 0.942, green: 0.925, blue: 0.898, alpha: 1.0), // cast warm concrete
        CGColor(red: 0.895, green: 0.870, blue: 0.835, alpha: 1.0), // architectural stone shadow
    ] as CFArray
    let concreteGrad = CGGradient(colorsSpace: colorSpace, colors: concreteColors, locations: [0.0, 0.52, 1.0])!
    ctx.drawLinearGradient(
        concreteGrad,
        start: CGPoint(x: iconRect.minX, y: iconRect.maxY),
        end: CGPoint(x: iconRect.maxX, y: iconRect.minY),
        options: []
    )

    // 3. Subtle mineral plaster / concrete micro-speckle texture (deterministic hash)
    if size >= 128 {
        ctx.saveGState()
        let count = min(size * 3, 2400)
        for i in 0..<count {
            let h1 = sin(Double(i) * 12.9898) * 43758.5453
            let h2 = sin(Double(i) * 78.233 + 1.7) * 43758.5453
            let rx = CGFloat(h1 - floor(h1))
            let ry = CGFloat(h2 - floor(h2))
            let px = iconRect.minX + rx * iconRect.width
            let py = iconRect.minY + ry * iconRect.height
            let dotS = max(0.8, s / 700.0)
            let isLight = (i % 3 == 0)
            ctx.setFillColor(
                isLight
                ? CGColor(red: 1.0, green: 0.99, blue: 0.97, alpha: 0.35)
                : CGColor(red: 0.45, green: 0.40, blue: 0.34, alpha: 0.055)
            )
            ctx.fill(CGRect(x: px, y: py, width: dotS, height: dotS))
        }
        ctx.restoreGState()
    }

    // 4. Delicate recessed architectural concrete frame line
    let wellInset = iconRect.width * 0.072
    let wellRect = iconRect.insetBy(dx: wellInset, dy: wellInset)
    let wellPath = superellipsePath(in: wellRect, radius: wellRect.width * 0.175)
    ctx.saveGState()
    ctx.addPath(wellPath)
    ctx.setStrokeColor(CGColor(red: 0.35, green: 0.30, blue: 0.24, alpha: 0.09))
    ctx.setLineWidth(max(1.0, s * 0.0022))
    ctx.strokePath()
    ctx.restoreGState()

    // 5. Sculptural Wooden Emblem: Two interlocking curved white-oak & smoked-walnut architectural forms
    // Evoking an understated, sculptural "S" / gallery timber monolith resting on white concrete
    let cx = iconRect.midX
    let cy = iconRect.midY
    let w = iconRect.width
    let h = iconRect.height

    // Lower-right smoked walnut architectural timber slab (grounded)
    let lowerRect = CGRect(
        x: cx - w * 0.16,
        y: cy - h * 0.255,
        width: w * 0.44,
        height: h * 0.215
    )
    let lowerPill = CGPath(roundedRect: lowerRect, cornerWidth: lowerRect.height * 0.5, cornerHeight: lowerRect.height * 0.5, transform: nil)

    // Upper-left honeyed white oak architectural timber slab (offset diagonally, clean concrete breathing gap)
    let upperRect = CGRect(
        x: cx - w * 0.28,
        y: cy + h * 0.04,
        width: w * 0.44,
        height: h * 0.215
    )
    let upperPill = CGPath(roundedRect: upperRect, cornerWidth: upperRect.height * 0.5, cornerHeight: upperRect.height * 0.5, transform: nil)

    // Draw Lower Smoked Walnut Timber with soft gallery sunlight shadow cast down-right
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: s * 0.012, height: -s * 0.022),
        blur: s * 0.034,
        color: CGColor(red: 0.24, green: 0.17, blue: 0.11, alpha: 0.26)
    )
    ctx.addPath(lowerPill)
    ctx.setFillColor(CGColor(red: 0.45, green: 0.32, blue: 0.21, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(lowerPill)
    ctx.clip()
    drawWoodFill(in: ctx, rect: lowerRect, lightWood: false, size: size)
    ctx.restoreGState()

    // Draw Upper Honeyed White Oak Timber with lifted gallery shadow
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: s * 0.014, height: -s * 0.026),
        blur: s * 0.040,
        color: CGColor(red: 0.24, green: 0.17, blue: 0.11, alpha: 0.25)
    )
    ctx.addPath(upperPill)
    ctx.setFillColor(CGColor(red: 0.76, green: 0.61, blue: 0.45, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(upperPill)
    ctx.clip()
    drawWoodFill(in: ctx, rect: upperRect, lightWood: true, size: size)
    ctx.restoreGState()

    // Crisp sunlit top bevel catch on both wooden forms
    ctx.saveGState()
    ctx.addPath(upperPill)
    ctx.setStrokeColor(CGColor(red: 1.0, green: 0.98, blue: 0.94, alpha: 0.52))
    ctx.setLineWidth(max(0.8, s * 0.0022))
    ctx.strokePath()

    ctx.addPath(lowerPill)
    ctx.setStrokeColor(CGColor(red: 0.95, green: 0.88, blue: 0.78, alpha: 0.26))
    ctx.setLineWidth(max(0.8, s * 0.002))
    ctx.strokePath()
    ctx.restoreGState()

    // Quiet concrete inlay pinhole on upper oak piece (architectural hardware detail)
    let dotR = w * 0.020
    let dotCenter = CGPoint(x: upperRect.minX + upperRect.height * 0.5, y: upperRect.midY)
    ctx.setFillColor(CGColor(red: 0.955, green: 0.940, blue: 0.915, alpha: 0.94))
    ctx.fillEllipse(in: CGRect(x: dotCenter.x - dotR, y: dotCenter.y - dotR, width: dotR * 2, height: dotR * 2))

    // 6. Outer Concrete Chamfer Bevel Rim
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.setLineWidth(max(1.0, s * 0.005))
    ctx.replacePathWithStrokedPath()
    ctx.clip()

    let rimColors = [
        CGColor(red: 1.00, green: 0.99, blue: 0.98, alpha: 0.85),
        CGColor(red: 0.80, green: 0.76, blue: 0.70, alpha: 0.45),
        CGColor(red: 0.62, green: 0.57, blue: 0.50, alpha: 0.42),
    ] as CFArray
    let rimGrad = CGGradient(colorsSpace: colorSpace, colors: rimColors, locations: [0.0, 0.5, 1.0])!
    ctx.drawLinearGradient(
        rimGrad,
        start: CGPoint(x: iconRect.minX, y: iconRect.maxY),
        end: CGPoint(x: iconRect.maxX, y: iconRect.minY),
        options: []
    )
    ctx.restoreGState()

    return ctx.makeImage()!
}

func savePNG(_ image: CGImage, to url: URL) throws {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 1)
    }
    try data.write(to: url)
}

let fm = FileManager.default
let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let iconsetDir = outDir.appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconsetDir)
try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in specs {
    let img = renderIcon(size: px)
    try savePNG(img, to: iconsetDir.appendingPathComponent(name))
}

let previewImg = renderIcon(size: 1024)
try savePNG(previewImg, to: outDir.appendingPathComponent("AppIconPreview.png"))
print("Generated Sable Wood-on-Concrete iconset in \(iconsetDir.path)")

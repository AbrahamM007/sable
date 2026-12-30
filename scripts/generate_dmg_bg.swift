import AppKit
import CoreGraphics
import Foundation

// Renders a 2x Retina (1320x880 px -> 660x440 pt) Wood-on-White-Concrete decorated macOS DMG installer backdrop for Sable.

let logicalW: CGFloat = 660
let logicalH: CGFloat = 440
let scale: CGFloat = 2.0
let pixelW = Int(logicalW * scale)
let pixelH = Int(logicalH * scale)

let version = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "2.1.0"
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dmg_background.png"

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: pixelW,
    pixelsHigh: pixelH,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!
rep.size = NSSize(width: logicalW, height: logicalH)

NSGraphicsContext.saveGraphicsState()
let baseCtx = NSGraphicsContext(bitmapImageRep: rep)!
let ctx = baseCtx.cgContext
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

// Use top-left flipped coordinates so layout matches Finder window positions directly!
ctx.translateBy(x: 0, y: logicalH)
ctx.scaleBy(x: 1, y: -1)
let flippedNS = NSGraphicsContext(cgContext: ctx, flipped: true)
NSGraphicsContext.current = flippedNS

let cs = CGColorSpaceCreateDeviceRGB()

// 1. Cast Matte Off-White Concrete Gallery Backdrop
let bgColors = [
    CGColor(red: 0.968, green: 0.958, blue: 0.940, alpha: 1.0),
    CGColor(red: 0.945, green: 0.929, blue: 0.902, alpha: 1.0),
    CGColor(red: 0.918, green: 0.896, blue: 0.865, alpha: 1.0),
] as CFArray
let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0])!
ctx.drawLinearGradient(
    bgGrad,
    start: CGPoint(x: 0, y: 0),
    end: CGPoint(x: logicalW, y: logicalH),
    options: []
)

// Subtle architectural mineral plaster speckle
for i in 0..<2600 {
    let h1 = sin(Double(i) * 12.9898) * 43758.5453
    let h2 = sin(Double(i) * 78.233 + 1.3) * 43758.5453
    let rx = CGFloat(h1 - floor(h1))
    let ry = CGFloat(h2 - floor(h2))
    let isLight = (i % 3 == 0)
    ctx.setFillColor(
        isLight
        ? CGColor(red: 1.0, green: 0.99, blue: 0.97, alpha: 0.38)
        : CGColor(red: 0.42, green: 0.36, blue: 0.30, alpha: 0.045)
    )
    ctx.fill(CGRect(x: rx * logicalW, y: ry * logicalH, width: 1.1, height: 1.1))
}

// 2. Top Architectural Honeyed White-Oak Timber Header Card
let bannerRect = CGRect(x: 24, y: 20, width: logicalW - 48, height: 96)
let bannerPath = CGPath(roundedRect: bannerRect, cornerWidth: 20, cornerHeight: 20, transform: nil)

ctx.saveGState()
ctx.setShadow(
    offset: CGSize(width: 0, height: 8),
    blur: 18,
    color: CGColor(red: 0.22, green: 0.16, blue: 0.10, alpha: 0.14)
)
ctx.addPath(bannerPath)
ctx.setFillColor(CGColor(red: 0.87, green: 0.78, blue: 0.68, alpha: 1.0))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(bannerPath)
ctx.clip()
let woodColors = [
    CGColor(red: 0.922, green: 0.858, blue: 0.780, alpha: 1.0),
    CGColor(red: 0.867, green: 0.776, blue: 0.675, alpha: 1.0),
    CGColor(red: 0.818, green: 0.712, blue: 0.598, alpha: 1.0),
] as CFArray
let woodGrad = CGGradient(colorsSpace: cs, colors: woodColors, locations: [0.0, 0.5, 1.0])!
ctx.drawLinearGradient(
    woodGrad,
    start: CGPoint(x: bannerRect.minX, y: bannerRect.minY),
    end: CGPoint(x: bannerRect.maxX, y: bannerRect.maxY),
    options: []
)
// Organic horizontal wood grain striations
for i in 0..<28 {
    let t = CGFloat(i) / 28.0
    let y = bannerRect.minY + t * bannerRect.height
    let wave = sin(t * .pi * 5.0 + CGFloat(i % 4) * 0.6) * 3.5
    ctx.setStrokeColor(CGColor(red: 0.42, green: 0.30, blue: 0.18, alpha: (i % 5 == 0) ? 0.11 : 0.045))
    ctx.setLineWidth((i % 7 == 0) ? 1.2 : 0.75)
    ctx.move(to: CGPoint(x: bannerRect.minX - 6, y: y))
    ctx.addQuadCurve(
        to: CGPoint(x: bannerRect.maxX + 6, y: y + wave),
        control: CGPoint(x: bannerRect.midX, y: y - wave * 1.2)
    )
    ctx.strokePath()
}
// Satin top edge sheen
let sheenGrad = CGGradient(
    colorsSpace: cs,
    colors: [CGColor(red: 1, green: 1, blue: 1, alpha: 0.24), CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawLinearGradient(
    sheenGrad,
    start: CGPoint(x: 0, y: bannerRect.minY),
    end: CGPoint(x: 0, y: bannerRect.midY),
    options: []
)
ctx.restoreGState()

// Border hairline on timber card
ctx.addPath(bannerPath)
ctx.setStrokeColor(CGColor(red: 0.35, green: 0.25, blue: 0.16, alpha: 0.12))
ctx.setLineWidth(1.0)
ctx.strokePath()

// 3. Sable Sculptural Two-Bar Wood Mark inside banner (left)
let markX: CGFloat = 50
let markY: CGFloat = 46
let markS: CGFloat = 44
let upperBar = CGPath(roundedRect: CGRect(x: markX, y: markY + 5, width: markS * 0.68, height: markS * 0.31), cornerWidth: 7, cornerHeight: 7, transform: nil)
let lowerBar = CGPath(roundedRect: CGRect(x: markX + markS * 0.26, y: markY + 23, width: markS * 0.68, height: markS * 0.31), cornerWidth: 7, cornerHeight: 7, transform: nil)

ctx.saveGState()
ctx.addPath(lowerBar)
ctx.setFillColor(CGColor(red: 0.18, green: 0.13, blue: 0.10, alpha: 1.0))
ctx.fillPath()
ctx.addPath(upperBar)
ctx.setFillColor(CGColor(red: 0.99, green: 0.98, blue: 0.96, alpha: 0.92))
ctx.fillPath()
ctx.setFillColor(CGColor(red: 0.62, green: 0.45, blue: 0.29, alpha: 1.0))
ctx.fillEllipse(in: CGRect(x: markX + 5.5, y: markY + 9.5, width: 4.5, height: 4.5))
ctx.restoreGState()

// Helper for drawing text in flipped coordinates cleanly
func drawText(_ text: String, at point: CGPoint, font: NSFont, color: NSColor, align: NSTextAlignment = .left, maxWidth: CGFloat = 500) {
    let para = NSMutableParagraphStyle()
    para.alignment = align
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: para
    ]
    let str = NSAttributedString(string: text, attributes: attrs)
    let size = str.size()
    let rect: CGRect
    switch align {
    case .center:
        rect = CGRect(x: point.x - maxWidth / 2, y: point.y, width: maxWidth, height: size.height + 6)
    case .right:
        rect = CGRect(x: point.x - maxWidth, y: point.y, width: maxWidth, height: size.height + 6)
    default:
        rect = CGRect(x: point.x, y: point.y, width: maxWidth, height: size.height + 6)
    }
    str.draw(in: rect)
}

let espressoColor = NSColor(red: 0.145, green: 0.118, blue: 0.098, alpha: 1.0)
let walnutColor = NSColor(red: 0.290, green: 0.220, blue: 0.165, alpha: 0.88)
let mutedColor = NSColor(red: 0.400, green: 0.355, blue: 0.310, alpha: 0.88)

let serifTitle = NSFont(name: "NewYork-Regular", size: 30)
    ?? NSFont(name: "Georgia", size: 30)
    ?? NSFont.systemFont(ofSize: 30, weight: .regular)
drawText("Sable", at: CGPoint(x: 108, y: 37), font: serifTitle, color: espressoColor)
drawText(
    "Private On-Device Apple Silicon AI Studio",
    at: CGPoint(x: 109, y: 74),
    font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
    color: walnutColor
)

// Crisp White Floating Version Pill (top-right inside wood banner)
let pillRect = CGRect(x: logicalW - 196, y: 52, width: 146, height: 30)
let pillPath = CGPath(roundedRect: pillRect, cornerWidth: 15, cornerHeight: 15, transform: nil)
ctx.addPath(pillPath)
ctx.setFillColor(CGColor(red: 1.0, green: 0.995, blue: 0.985, alpha: 0.92))
ctx.fillPath()
// Emerald status dot
ctx.setFillColor(CGColor(red: 0.28, green: 0.56, blue: 0.40, alpha: 1.0))
ctx.fillEllipse(in: CGRect(x: pillRect.minX + 13, y: pillRect.midY - 3.5, width: 7, height: 7))
drawText(
    "v\(version) · LATEST",
    at: CGPoint(x: pillRect.minX + 27, y: pillRect.minY + 7.5),
    font: NSFont.systemFont(ofSize: 11, weight: .semibold),
    color: espressoColor
)

// 4. Two Architectural Gallery Pedestal Wells framing Sable.app (left) and Applications (right)
let leftCenter = CGPoint(x: 180, y: 242)
let rightCenter = CGPoint(x: 480, y: 242)
let wellW: CGFloat = 172
let wellH: CGFloat = 176

for (idx, center) in [leftCenter, rightCenter].enumerated() {
    let rect = CGRect(x: center.x - wellW / 2, y: center.y - wellH / 2, width: wellW, height: wellH)
    let path = CGPath(roundedRect: rect, cornerWidth: 26, cornerHeight: 26, transform: nil)

    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: 6),
        blur: 16,
        color: CGColor(red: 0.20, green: 0.15, blue: 0.10, alpha: 0.06)
    )
    ctx.addPath(path)
    ctx.setFillColor(
        idx == 0
        ? CGColor(red: 0.992, green: 0.988, blue: 0.980, alpha: 0.85)
        : CGColor(red: 0.980, green: 0.972, blue: 0.958, alpha: 0.72)
    )
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path)
    if idx == 1 {
        ctx.setLineDash(phase: 0, lengths: [6, 5])
        ctx.setStrokeColor(CGColor(red: 0.62, green: 0.45, blue: 0.29, alpha: 0.42))
        ctx.setLineWidth(1.5)
    } else {
        ctx.setStrokeColor(CGColor(red: 0.20, green: 0.15, blue: 0.10, alpha: 0.09))
        ctx.setLineWidth(1.0)
    }
    ctx.strokePath()
    ctx.restoreGState()
}

// 5. Sculpted Curved Drag Arrow between Pedestals
ctx.saveGState()
let arrowY: CGFloat = 232
let startX: CGFloat = 282
let endX: CGFloat = 376
ctx.setStrokeColor(CGColor(red: 0.56, green: 0.40, blue: 0.26, alpha: 0.82))
ctx.setLineWidth(2.4)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)

ctx.move(to: CGPoint(x: startX, y: arrowY + 4))
ctx.addQuadCurve(
    to: CGPoint(x: endX, y: arrowY + 4),
    control: CGPoint(x: (startX + endX) / 2, y: arrowY - 22)
)
ctx.strokePath()

// Arrowhead
ctx.move(to: CGPoint(x: endX - 10, y: arrowY - 5))
ctx.addLine(to: CGPoint(x: endX + 1, y: arrowY + 4))
ctx.addLine(to: CGPoint(x: endX - 10, y: arrowY + 12))
ctx.strokePath()
ctx.restoreGState()

drawText(
    "Drag to install",
    at: CGPoint(x: logicalW / 2, y: 256),
    font: NSFont.systemFont(ofSize: 12, weight: .semibold),
    color: espressoColor,
    align: .center,
    maxWidth: 150
)

// 6. Calm Footer Note (Reassuring Users that Updating Keeps All AI Models)
let footerPill = CGRect(x: 92, y: 374, width: logicalW - 184, height: 34)
let footerPath = CGPath(roundedRect: footerPill, cornerWidth: 17, cornerHeight: 17, transform: nil)
ctx.addPath(footerPath)
ctx.setFillColor(CGColor(red: 0.992, green: 0.988, blue: 0.980, alpha: 0.78))
ctx.fillPath()
ctx.addPath(footerPath)
ctx.setStrokeColor(CGColor(red: 0.20, green: 0.15, blue: 0.10, alpha: 0.08))
ctx.setLineWidth(1.0)
ctx.strokePath()

drawText(
    "Drag Sable into Applications · Updating preserves all AI models & history",
    at: CGPoint(x: logicalW / 2, y: 383),
    font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
    color: mutedColor,
    align: .center,
    maxWidth: logicalW - 200
)

NSGraphicsContext.restoreGraphicsState()

guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode DMG background PNG\n", stderr)
    exit(1)
}
try pngData.write(to: URL(fileURLWithPath: outPath))
print("Generated decorated DMG background (\(pixelW)x\(pixelH) @2x) at \(outPath)")

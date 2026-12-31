import AppKit
import Foundation
import ImageIO

struct InspoImageMetadata: Sendable {
    let index: Int
    let path: String
    let fileName: String
    let width: Int
    let height: Int
    let orientation: String
    let dominantHexColors: [String]
    let toneSummary: String

    var compactLine: String {
        let palette = dominantHexColors.isEmpty ? "n/a" : dominantHexColors.joined(separator: ", ")
        return "Image #\(index) (\(fileName), \(width)×\(height) \(orientation)): tone=\(toneSummary), palette=[\(palette)]"
    }
}

struct InspoAnalysisResult: Sendable {
    let brief: String
    let metadata: [InspoImageMetadata]
    let usedVisionModel: String?
    let dominantPalette: [String]
}

enum VisionInspoService {
    static let supportedImageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "webp", "heic", "heif", "gif", "tiff", "tif", "bmp"
    ]

    /// Find the best installed Ollama vision-capable model that fits this Mac's memory comfortably.
    static func bestVisionModel(from models: [OllamaModelInfo]) -> String? {
        let totalGB = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0
        let tier = HardwareTier.detect(totalMemoryGB: totalGB)
        let priorities: [String]
        switch tier {
        case .compact:
            priorities = [
                "qwen2.5vl:3b", "gemma3:4b", "moondream", "minicpm-v",
                "qwen2.5vl", "gemma3", "llama3.2-vision", "llava"
            ]
        case .balanced:
            priorities = [
                "qwen2.5vl:7b", "qwen2.5vl:3b", "gemma3:4b", "qwen2.5vl", "qwen3-vl",
                "llama3.2-vision", "gemma3:12b", "gemma3", "minicpm-v", "llava", "moondream"
            ]
        case .studio, .pro:
            priorities = [
                "qwen2.5vl:7b", "qwen2.5vl", "qwen3-vl", "qwen2-vl", "qwen2.5-vl",
                "gemma3:27b", "gemma3:12b", "gemma3:4b", "gemma3",
                "llama3.2-vision", "pixtral", "minicpm-v", "llava",
                "bakllava", "moondream", "granite3.2-vision", "mistral-small3.1"
            ]
        }
        for pref in priorities {
            if let hit = models.first(where: {
                let lower = $0.name.lowercased()
                return lower.hasPrefix(pref) || lower.contains(pref)
            }) {
                return hit.name
            }
        }
        return nil
    }

    static func isVisionCapable(modelName: String) -> Bool {
        let lower = modelName.lowercased()
        let markers = ["vl", "vision", "gemma3", "llava", "minicpm-v", "moondream", "pixtral", "bakllava"]
        return markers.contains { lower.contains($0) }
    }

    /// Collect all valid image file paths from dropped/picked URLs (even expanding folders of images!).
    static func collectImagePaths(from urls: [URL]) -> [String] {
        let fm = FileManager.default
        var collected: [String] = []
        var seen = Set<String>()

        func addIfImage(_ url: URL) {
            let path = url.path
            guard !seen.contains(path) else { return }
            let ext = url.pathExtension.lowercased()
            if supportedImageExtensions.contains(ext), fm.fileExists(atPath: path) {
                seen.insert(path)
                collected.append(path)
            }
        }

        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                if let enumerator = fm.enumerator(
                    at: url,
                    includingPropertiesForKeys: [.isRegularFileKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]
                ) {
                    for case let child as URL in enumerator {
                        addIfImage(child)
                    }
                }
            } else {
                addIfImage(url)
            }
        }
        return collected
    }

    /// Save an image currently on the macOS pasteboard (either file URLs or raw bitmap image) into local Vault storage.
    @MainActor
    static func importImagesFromPasteboard() -> [String] {
        let pb = NSPasteboard.general
        // 1. Check copied file URLs first
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !urls.isEmpty {
            let found = collectImagePaths(from: urls)
            if !found.isEmpty { return found }
        }
        // 2. Check raw pasted image (e.g. screenshot or copied web image)
        if let img = NSImage(pasteboard: pb),
           let tiff = img.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let pngData = rep.representation(using: .png, properties: [:]) {
            let inspoDir = KORAVault.shared.rootURL.appendingPathComponent("inspo", isDirectory: true)
            try? FileManager.default.createDirectory(at: inspoDir, withIntermediateDirectories: true)
            let fileURL = inspoDir.appendingPathComponent("pasted_\(UUID().uuidString.prefix(8)).png")
            if (try? pngData.write(to: fileURL, options: .atomic)) != nil {
                return [fileURL.path]
            }
        }
        return []
    }

    /// Fast downscaled JPEG base64 encoding for Ollama vision calls (keeps memory & latency super low even for 4K images).
    static func base64ForVision(path: String, maxDimension: CGFloat = 1024) -> String? {
        let url = URL(fileURLWithPath: path)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            guard let data = try? Data(contentsOf: url) else { return nil }
            return data.base64EncodedString()
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxDimension),
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImg = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary) else {
            guard let data = try? Data(contentsOf: url) else { return nil }
            return data.base64EncodedString()
        }

        let rep = NSBitmapImageRep(cgImage: cgImg)
        if let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.80]) {
            return jpeg.base64EncodedString()
        }
        if let png = rep.representation(using: .png, properties: [:]) {
            return png.base64EncodedString()
        }
        return nil
    }

    /// Fast deterministic visual DNA (dimensions, dominant hex palette, brightness & warmth) — works 100% locally with zero model load!
    static func extractMetadata(path: String, index: Int) -> InspoImageMetadata {
        let url = URL(fileURLWithPath: path)
        let name = url.lastPathComponent

        var width = 0
        var height = 0
        var palette: [String] = []
        var tone = "balanced"

        if let src = CGImageSourceCreateWithURL(url as CFURL, nil) {
            if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
                width = (props[kCGImagePropertyPixelWidth] as? Int) ?? 0
                height = (props[kCGImagePropertyPixelHeight] as? Int) ?? 0
            }

            // Downsample to 48px thumbnail for instant dominant color & tone sampling
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 48
            ]
            if let thumb = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) {
                if width == 0 { width = thumb.width }
                if height == 0 { height = thumb.height }
                let sampled = samplePaletteAndTone(from: thumb)
                palette = sampled.hexes
                tone = sampled.tone
            }
        }

        let orientation: String
        if width > 0 && height > 0 {
            let ratio = Double(width) / Double(height)
            if ratio > 1.15 { orientation = "landscape" }
            else if ratio < 0.85 { orientation = "portrait" }
            else { orientation = "square" }
        } else {
            orientation = "unknown"
        }

        return InspoImageMetadata(
            index: index,
            path: path,
            fileName: name,
            width: width,
            height: height,
            orientation: orientation,
            dominantHexColors: palette,
            toneSummary: tone
        )
    }

    private static func samplePaletteAndTone(from cgImage: CGImage) -> (hexes: [String], tone: String) {
        let w = cgImage.width
        let h = cgImage.height
        guard w > 0, h > 0 else { return ([], "balanced") }

        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * w
        var pixels = [UInt8](repeating: 0, count: h * bytesPerRow)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return ([], "balanced")
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        // Quantize RGB into 5-bit buckets (32-step bins) to find distinct dominant swatches
        var counts: [Int: (rSum: Int, gSum: Int, bSum: Int, count: Int)] = [:]
        var totalLum: Double = 0
        var totalWarmth: Double = 0
        var validPixels: Double = 0

        for i in stride(from: 0, to: pixels.count, by: 4) {
            let a = pixels[i + 3]
            if a < 40 { continue }
            let r = Int(pixels[i])
            let g = Int(pixels[i + 1])
            let b = Int(pixels[i + 2])

            let qr = r >> 5
            let qg = g >> 5
            let qb = b >> 5
            let key = (qr << 10) | (qg << 5) | qb
            var cur = counts[key] ?? (0, 0, 0, 0)
            cur.rSum += r
            cur.gSum += g
            cur.bSum += b
            cur.count += 1
            counts[key] = cur

            totalLum += (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255.0
            totalWarmth += Double(r - b) / 255.0
            validPixels += 1
        }

        guard validPixels > 0 else { return ([], "balanced") }
        let avgLum = totalLum / validPixels
        let avgWarmth = totalWarmth / validPixels

        let lumDesc = avgLum > 0.68 ? "light & airy" : (avgLum < 0.34 ? "dark & moody" : "mid-tone")
        let tempDesc = avgWarmth > 0.06 ? "warm" : (avgWarmth < -0.06 ? "cool" : "neutral")
        let tone = "\(lumDesc), \(tempDesc)"

        let sorted = counts.values.sorted { $0.count > $1.count }
        var hexes: [String] = []
        var pickedRGB: [(Int, Int, Int)] = []

        for bucket in sorted {
            let r = bucket.rSum / bucket.count
            let g = bucket.gSum / bucket.count
            let b = bucket.bSum / bucket.count
            // Avoid near-duplicate swatches
            let tooClose = pickedRGB.contains { pr, pg, pb in
                abs(pr - r) + abs(pg - g) + abs(pb - b) < 55
            }
            if !tooClose {
                pickedRGB.append((r, g, b))
                hexes.append(String(format: "#%02X%02X%02X", r, g, b))
                if hexes.count >= 5 { break }
            }
        }
        return (hexes, tone)
    }

    /// Analyze an UNLIMITED number of inspiration images in clean batches of 4 and synthesize a rich Visual Inspiration Brief.
    static func analyzeInspoBoard(
        imagePaths: [String],
        goal: String,
        outputDirective: String,
        ollamaModels: [OllamaModelInfo],
        preferredModel: String,
        onStatus: (@Sendable (String) async -> Void)? = nil
    ) async -> InspoAnalysisResult {
        let validPaths = imagePaths.filter { FileManager.default.fileExists(atPath: $0) }
        guard !validPaths.isEmpty else {
            return InspoAnalysisResult(brief: "", metadata: [], usedVisionModel: nil, dominantPalette: [])
        }

        let metas = validPaths.enumerated().map { idx, path in
            extractMetadata(path: path, index: idx + 1)
        }

        // Aggregate overall palette across all inspo images
        var paletteOrder: [String] = []
        var paletteSeen = Set<String>()
        for m in metas {
            for hex in m.dominantHexColors where !paletteSeen.contains(hex) {
                paletteSeen.insert(hex)
                paletteOrder.append(hex)
                if paletteOrder.count >= 8 { break }
            }
            if paletteOrder.count >= 8 { break }
        }

        let metaBlock = metas.map(\.compactLine).joined(separator: "\n")

        // Pick a vision model: prefer the user's selected model if vision-capable, otherwise best installed vision model
        let visionModel: String? = isVisionCapable(modelName: preferredModel)
            ? preferredModel
            : bestVisionModel(from: ollamaModels)

        guard let vModel = visionModel else {
            let fallbackBrief = """
            VISUAL INSPIRATION METADATA (\(validPaths.count) image(s)):
            \(metaBlock)

            Note: No local vision engine is installed yet, so palette hex codes, dimensions, and tones were extracted directly from the image pixels. Use these exact colors, orientations, and attached image paths as inspiration while following the user's instructions.
            """
            return InspoAnalysisResult(
                brief: fallbackBrief,
                metadata: metas,
                usedVisionModel: nil,
                dominantPalette: paletteOrder
            )
        }

        // Batch unlimited images cleanly into chunks of 4 so 1, 10, or 100 images never blow RAM or context
        let batchSize = 4
        let totalBatches = Int(ceil(Double(validPaths.count) / Double(batchSize)))
        var batchSummaries: [String] = []

        for batchIdx in 0..<totalBatches {
            if Task.isCancelled { break }
            let start = batchIdx * batchSize
            let end = min(validPaths.count, start + batchSize)
            let slicePaths = Array(validPaths[start..<end])
            let sliceMetas = Array(metas[start..<end])

            if totalBatches == 1 {
                await onStatus?("Studying \(validPaths.count) inspo image(s)…")
            } else {
                await onStatus?("Studying inspo batch \(batchIdx + 1)/\(totalBatches) (\(slicePaths.count) images)…")
            }

            let b64Images = slicePaths.compactMap { base64ForVision(path: $0, maxDimension: 1024) }
            guard !b64Images.isEmpty else { continue }

            let sliceMetaLines = sliceMetas.map(\.compactLine).joined(separator: "\n")
            let outputLine = outputDirective.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? ""
                : "\nUSER OUTPUT INSTRUCTIONS: \(outputDirective)"

            let visionPrompt = """
            Analyze these \(slicePaths.count) inspiration image(s) (Images #\(start + 1) to #\(end) of \(validPaths.count)) for the user's goal.

            USER GOAL: \(goal)\(outputLine)

            MEASURED PIXEL METADATA:
            \(sliceMetaLines)

            Provide a concrete, actionable visual inspiration breakdown covering:
            1. **Visual Aesthetic & Mood**: overall style, atmosphere, era, art direction.
            2. **Color Palette & Lighting**: background, surfaces, ink/text, accent colors (referencing measured hexes where helpful), lighting/shadows.
            3. **Layout, Composition & Typography**: grid rhythm, spacing, card/border styling, type hierarchy, visual motifs.
            4. **Per-Image Highlights**: 1 crisp sentence per image (#\(start + 1)...#\(end)) noting the exact elements worth borrowing as inspiration.
            Keep it concise, concrete, and directly usable by a designer/engineer/creator.
            """

            let payload: [String: Any] = [
                "model": vModel,
                "stream": false,
                "messages": [
                    [
                        "role": "system",
                        "content": "You are an eagle-eyed Creative Director analyzing visual inspiration images to extract exact, actionable design, style, color, layout, and subject cues."
                    ],
                    [
                        "role": "user",
                        "content": visionPrompt,
                        "images": b64Images
                    ]
                ]
            ]

            if let data = try? JSONSerialization.data(withJSONObject: payload),
               let resp = try? await OllamaClient.shared.agentTurn(payloadData: data),
               !resp.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                batchSummaries.append("### Batch \(batchIdx + 1) (Images #\(start + 1)–#\(end))\n\(resp.content)")
            } else {
                batchSummaries.append("### Batch \(batchIdx + 1) (Metadata)\n\(sliceMetaLines)")
            }
        }

        let finalBrief: String
        if batchSummaries.count <= 1 {
            let core = batchSummaries.first ?? metaBlock
            finalBrief = """
            VISUAL INSPIRATION BRIEF (\(validPaths.count) image(s)):
            Dominant extracted palette: \(paletteOrder.joined(separator: ", "))

            \(core)
            """
        } else {
            // Synthesize multi-batch unlimited inspo observations into one cohesive Master Brief
            await onStatus?("Synthesizing unified moodboard direction across all \(validPaths.count) images…")
            let combined = batchSummaries.joined(separator: "\n\n")
            let synthModel = preferredModel.isEmpty ? vModel : preferredModel
            let synthPayload: [String: Any] = [
                "model": synthModel,
                "stream": false,
                "messages": [
                    [
                        "role": "system",
                        "content": "Merge multiple visual inspiration batch analyses into ONE crisp, cohesive Master Visual Direction Brief so a creative/engineering team can faithfully execute the unified aesthetic."
                    ],
                    [
                        "role": "user",
                        "content": "USER GOAL: \(goal)\nTOTAL INSPO IMAGES: \(validPaths.count)\nEXTRACTED PALETTE: \(paletteOrder.joined(separator: ", "))\n\nBATCH ANALYSES:\n\(combined)"
                    ]
                ]
            ]
            if let data = try? JSONSerialization.data(withJSONObject: synthPayload),
               let resp = try? await OllamaClient.shared.agentTurn(payloadData: data),
               !resp.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                finalBrief = """
                MASTER VISUAL INSPIRATION BRIEF (\(validPaths.count) images):
                Dominant extracted palette: \(paletteOrder.joined(separator: ", "))

                \(resp.content)

                IMAGE CATALOG:
                \(metaBlock)
                """
            } else {
                finalBrief = """
                VISUAL INSPIRATION BRIEF (\(validPaths.count) images):
                Dominant extracted palette: \(paletteOrder.joined(separator: ", "))

                \(combined)
                """
            }
        }

        return InspoAnalysisResult(
            brief: finalBrief,
            metadata: metas,
            usedVisionModel: vModel,
            dominantPalette: paletteOrder
        )
    }

    /// Targeted deep inspection of a single inspo image (invoked by Studio agents via `inspect_inspo_image`).
    static func inspectSingleImage(
        path: String,
        question: String,
        ollamaModels: [OllamaModelInfo],
        preferredModel: String
    ) async -> String {
        guard FileManager.default.fileExists(atPath: path) else {
            return "Image file not found at \(path)."
        }
        let meta = extractMetadata(path: path, index: 1)
        let visionModel: String? = isVisionCapable(modelName: preferredModel)
            ? preferredModel
            : bestVisionModel(from: ollamaModels)

        guard let vModel = visionModel,
              let b64 = base64ForVision(path: path, maxDimension: 1280) else {
            return "Image metadata: \(meta.compactLine). (No local vision model installed for pixel-level Q&A.)"
        }

        let payload: [String: Any] = [
            "model": vModel,
            "stream": false,
            "messages": [
                [
                    "role": "user",
                    "content": "Inspect this inspiration image carefully and answer: \(question)\n\nMeasured metadata: \(meta.compactLine)",
                    "images": [b64]
                ]
            ]
        ]

        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let resp = try? await OllamaClient.shared.agentTurn(payloadData: data),
           !resp.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "[\(meta.fileName) · \(meta.width)×\(meta.height) · palette \(meta.dominantHexColors.joined(separator: ", "))]\n\(resp.content)"
        }
        return "Image metadata: \(meta.compactLine)."
    }

    /// Distill a tight 1-2 sentence visual style cue from unlimited inspo images for Image Generation (Imagine),
    /// ensuring the user's explicit prompt stays the primary creative directive.
    static func distillStyleForImageGen(
        imagePaths: [String],
        userPrompt: String,
        ollamaModels: [OllamaModelInfo]
    ) async -> String? {
        let validPaths = imagePaths.filter { FileManager.default.fileExists(atPath: $0) }
        guard !validPaths.isEmpty, let vModel = bestVisionModel(from: ollamaModels) else {
            return nil
        }

        // Sample evenly up to 8 images (in at most 2 batches of 4) so Imagine stays fast even with 30+ inspo images
        let sampled: [String]
        if validPaths.count <= 8 {
            sampled = validPaths
        } else {
            let step = Double(validPaths.count - 1) / 7.0
            sampled = (0..<8).map { validPaths[Int((Double($0) * step).rounded())] }
        }

        var notes: [String] = []
        for start in stride(from: 0, to: sampled.count, by: 4) {
            let end = min(sampled.count, start + 4)
            let b64s = sampled[start..<end].compactMap { base64ForVision(path: $0, maxDimension: 768) }
            guard !b64s.isEmpty else { continue }

            let payload: [String: Any] = [
                "model": vModel,
                "stream": false,
                "messages": [
                    [
                        "role": "system",
                        "content": "Extract ONLY the shared visual style DNA (color palette, lighting, texture, medium, lens/art direction, mood) in 25 words or fewer as comma-separated visual descriptors. Do NOT invent new subjects that contradict the user's prompt."
                    ],
                    [
                        "role": "user",
                        "content": "User wants to generate: \"\(userPrompt)\". Summarize the visual style/aesthetic inspiration from these reference images in <= 25 words:",
                        "images": b64s
                    ]
                ]
            ]
            if let data = try? JSONSerialization.data(withJSONObject: payload),
               let resp = try? await OllamaClient.shared.agentTurn(payloadData: data) {
                let cleaned = resp.content
                    .replacingOccurrences(of: "\n", with: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty { notes.append(cleaned) }
            }
        }

        guard !notes.isEmpty else { return nil }
        return String(notes.joined(separator: "; ").prefix(280))
    }
}

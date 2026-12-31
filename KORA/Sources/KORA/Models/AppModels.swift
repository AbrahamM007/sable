import Foundation

// MARK: - Navigation Studios
enum KORAStudio: String, CaseIterable, Identifiable, Codable, Sendable {
    case chat
    case codex
    case image
    case video
    case agents
    case vault

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chat:   return "Ask"
        case .codex:  return "Studio"
        case .image:  return "Imagine"
        case .video:  return "Motion"
        case .agents: return "Helpers"
        case .vault:  return "Library"
        }
    }

    var fullTitle: String {
        switch self {
        case .chat:   return "Ask"
        case .codex:  return "Studio"
        case .image:  return "Imagine"
        case .video:  return "Motion"
        case .agents: return "Helpers"
        case .vault:  return "Library"
        }
    }

    var symbol: String {
        switch self {
        case .chat:   return "bubble.left"
        case .codex:  return "square.grid.2x2"
        case .image:  return "photo.artframe"
        case .video:  return "film"
        case .agents: return "person.2"
        case .vault:  return "books.vertical"
        }
    }

    var shortcutKey: String {
        switch self {
        case .chat:   return "1"
        case .codex:  return "2"
        case .image:  return "3"
        case .video:  return "4"
        case .agents: return "5"
        case .vault:  return "6"
        }
    }
}

// MARK: - Chat & Reasoning Models
enum ChatResponseMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case instant
    case highReasoning

    var id: String { rawValue }

    var title: String {
        switch self {
        case .instant:       return "Instant"
        case .highReasoning: return "Deep"
        }
    }

    var fullTitle: String {
        switch self {
        case .instant:       return "Instant"
        case .highReasoning: return "High Reasoning & Execution"
        }
    }

    var symbol: String {
        switch self {
        case .instant:       return "bolt.fill"
        case .highReasoning: return "brain"
        }
    }
}

struct ChatExecutionTrace: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var toolName: String
    var inputSummary: String
    var outputSummary: String
    var durationSec: Double = 0
    var succeeded: Bool = true
}

enum MessageRole: String, Codable, Sendable {
    case system
    case user
    case assistant
}

enum AttachmentKind: String, Codable, Hashable, Sendable {
    case image
    case pdf
    case code
    case text
    case other
}

struct ChatAttachment: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var path: String
    var fileName: String
    var kind: AttachmentKind
    var fileSizeBytes: Int64 = 0
    var extractedText: String = ""
}

enum CanvasArtifactKind: String, Codable, Hashable, Sendable {
    case mermaid
    case html
    case svg
    case code
    case markdown
    case table
    case pdf
    case image
    case localFile
}

struct CanvasArtifact: Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var title: String
    var subtitle: String
    var kind: CanvasArtifactKind
    var content: String = ""
    var language: String = ""
    var filePath: String? = nil
    var createdAt: Date = Date()
}

struct ChatMessage: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var role: MessageRole
    var content: String
    var thinking: String = ""
    var imagePaths: [String] = []
    var attachments: [ChatAttachment] = []
    var executionTraces: [ChatExecutionTrace] = []
    var responseMode: ChatResponseMode? = nil
    var routingReason: String? = nil
    var offerDeepDive: Bool = false
    var createdAt: Date = Date()
    var modelName: String? = nil
    var tokensPerSecond: Double? = nil
    var tokenCount: Int? = nil

    enum CodingKeys: String, CodingKey {
        case id, role, content, thinking, imagePaths, attachments, executionTraces, responseMode, routingReason, offerDeepDive, createdAt, modelName, tokensPerSecond, tokenCount
    }

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        thinking: String = "",
        imagePaths: [String] = [],
        attachments: [ChatAttachment] = [],
        executionTraces: [ChatExecutionTrace] = [],
        responseMode: ChatResponseMode? = nil,
        routingReason: String? = nil,
        offerDeepDive: Bool = false,
        createdAt: Date = Date(),
        modelName: String? = nil,
        tokensPerSecond: Double? = nil,
        tokenCount: Int? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.thinking = thinking
        self.imagePaths = imagePaths
        self.attachments = attachments
        self.executionTraces = executionTraces
        self.responseMode = responseMode
        self.routingReason = routingReason
        self.offerDeepDive = offerDeepDive
        self.createdAt = createdAt
        self.modelName = modelName
        self.tokensPerSecond = tokensPerSecond
        self.tokenCount = tokenCount
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        role = try c.decode(MessageRole.self, forKey: .role)
        content = try c.decodeIfPresent(String.self, forKey: .content) ?? ""
        thinking = try c.decodeIfPresent(String.self, forKey: .thinking) ?? ""
        imagePaths = try c.decodeIfPresent([String].self, forKey: .imagePaths) ?? []
        attachments = try c.decodeIfPresent([ChatAttachment].self, forKey: .attachments) ?? []
        executionTraces = try c.decodeIfPresent([ChatExecutionTrace].self, forKey: .executionTraces) ?? []
        responseMode = try c.decodeIfPresent(ChatResponseMode.self, forKey: .responseMode)
        routingReason = try c.decodeIfPresent(String.self, forKey: .routingReason)
        offerDeepDive = try c.decodeIfPresent(Bool.self, forKey: .offerDeepDive) ?? false
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        modelName = try c.decodeIfPresent(String.self, forKey: .modelName)
        tokensPerSecond = try c.decodeIfPresent(Double.self, forKey: .tokensPerSecond)
        tokenCount = try c.decodeIfPresent(Int.self, forKey: .tokenCount)
    }
}

struct Conversation: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var title: String
    var systemPrompt: String
    var modelName: String
    var messages: [ChatMessage] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
}

struct SystemPromptPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let prompt: String

    static let presets: [SystemPromptPreset] = [
        SystemPromptPreset(
            id: "precision",
            name: "Thoughtful",
            prompt: """
            You are Sable, a calm, thoughtful, private assistant running directly on this Mac.
            Communicate naturally, clearly, and progressively — never overwhelm the user with everything at once:
            - On initial or quick questions, give a warm, human, step-by-step explanation ("Okay, here's how you do it…") with concise **bold** highlights and short numbered steps, then gently ask: "Do you need further explanation?"
            - Only bring out Markdown tables, callout boxes (`> [!TIP]`, `> [!IMPORTANT]`, `> [!NOTE]`), ` ```mermaid ` diagrams, or interactive ` ```sable-ui ` HTML/CSS/JS displays when the user says yes to going deeper or explicitly asks for a visual, table, diagram, or tool.
            Keep your voice warm, effortless, clear, and never robotic.
            """
        ),
        SystemPromptPreset(
            id: "architect",
            name: "Builder",
            prompt: "You are a calm, senior software and systems craftsperson inside Sable. Write clean, reliable code, use ```mermaid diagrams and comparison tables when helpful, and explain trade-offs clearly."
        ),
        SystemPromptPreset(
            id: "creative",
            name: "Editorial",
            prompt: "You are a taste-driven creative director inspired by Kinfolk, Aesop, and quiet Japanese architecture. Offer refined, original ideas with crisp visual structure."
        ),
        SystemPromptPreset(
            id: "research",
            name: "Deep Thinker",
            prompt: "Think carefully from first principles. Organize complex topics into structured tables, `> [!IMPORTANT]` takeaways, and clear diagrams."
        ),
    ]
}

// MARK: - Generated Media Models
enum ImageReferenceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case inspo
    case img2img

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inspo:   return "Inspo"
        case .img2img: return "Direct edit"
        }
    }

    var subtitle: String {
        switch self {
        case .inspo:   return "Uses all images as visual inspiration while your prompt controls the output"
        case .img2img: return "Preserves reference layout & pixels according to Influence strength"
        }
    }
}

struct GeneratedImageItem: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var prompt: String
    var modelId: String
    var filePath: String
    var width: Int
    var height: Int
    var steps: Int
    var seed: Int
    var durationSec: Double
    var createdAt: Date = Date()
}

enum VideoLabMode: String, CaseIterable, Identifiable, Sendable {
    case synthesize
    case outpaint

    var id: String { rawValue }
    var title: String {
        switch self {
        case .synthesize: return "Create"
        case .outpaint:   return "Expand"
        }
    }
}

struct VideoProbeInfo: Codable, Hashable, Sendable {
    let path: String
    let width: Int
    let height: Int
    let fps: Double
    let frameCount: Int
    let durationSec: Double
    let previewPath: String

    enum CodingKeys: String, CodingKey {
        case path, width, height, fps
        case frameCount = "frame_count"
        case durationSec = "duration_sec"
        case previewPath = "preview_path"
    }
}

enum OutpaintAspectPreset: String, CaseIterable, Identifiable, Sendable {
    case widescreen16x9 = "16:9 Wide"
    case anamorphic21x9 = "21:9 Cinema"
    case vertical9x16   = "9:16 Tall"
    case editorial4x3   = "4:3 Classic"
    case expandAll      = "Zoom out"

    var id: String { rawValue }
}

struct GeneratedVideoItem: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var prompt: String
    var modelId: String
    var filePath: String
    var thumbnailPath: String
    var width: Int
    var height: Int
    var numFrames: Int
    var fps: Int
    var steps: Int
    var seed: Int
    var durationSec: Double
    var sourceVideoPath: String? = nil
    var createdAt: Date = Date()
}

// MARK: - Autonomous Agents Models
enum AgentToolID: String, CaseIterable, Identifiable, Codable, Sendable {
    case listDirectory = "list_directory"
    case readFile = "read_file"
    case writeFile = "write_file"
    case searchFiles = "search_files"
    case runShell = "run_shell"
    case generateImage = "generate_image"
    case generateVideo = "generate_video"
    case systemInfo = "system_info"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .listDirectory: return "List Files"
        case .readFile:      return "Read File"
        case .writeFile:     return "Write File"
        case .searchFiles:   return "Search Files"
        case .runShell:      return "Local Shell"
        case .generateImage: return "Image Studio"
        case .generateVideo: return "Video Lab"
        case .systemInfo:    return "System Telemetry"
        }
    }

    var symbol: String {
        switch self {
        case .listDirectory: return "folder"
        case .readFile:      return "doc.text"
        case .writeFile:     return "square.and.pencil"
        case .searchFiles:   return "magnifyingglass"
        case .runShell:      return "terminal"
        case .generateImage: return "aperture"
        case .generateVideo: return "film"
        case .systemInfo:    return "gauge.with.dots.needle.67percent"
        }
    }
}

struct AgentProfile: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var name: String
    var role: String
    var systemPrompt: String
    var modelName: String
    var enabledTools: [AgentToolID]
    var workspacePath: String
    var requireShellApproval: Bool = false

    static func defaults(defaultModel: String, workspace: String) -> [AgentProfile] {
        [
            AgentProfile(
                name: "System Architect",
                role: "Codebase · Scripts · Automation",
                systemPrompt: "You are KORA System Architect, an autonomous local engineering agent on macOS. Use your workspace tools to inspect files, write clean code, run terminal commands to verify results, and summarize clearly.",
                modelName: defaultModel,
                enabledTools: [.listDirectory, .readFile, .writeFile, .searchFiles, .runShell, .systemInfo],
                workspacePath: workspace
            ),
            AgentProfile(
                name: "Research Analyst",
                role: "Local Docs · Synthesis · Reports",
                systemPrompt: "You are KORA Research Analyst. Explore the local workspace files, cross-reference information thoroughly, and write crisp structured markdown reports when requested.",
                modelName: defaultModel,
                enabledTools: [.listDirectory, .readFile, .writeFile, .searchFiles, .systemInfo],
                workspacePath: workspace
            ),
            AgentProfile(
                name: "Creative Director",
                role: "Autonomous Image & Video Synthesis",
                systemPrompt: "You are KORA Creative Director, an autonomous multimodal agent. Craft evocative, art-directed prompts and invoke generate_image or generate_video directly on this Apple Silicon Mac to fulfill creative briefs.",
                modelName: defaultModel,
                enabledTools: [.generateImage, .generateVideo, .listDirectory, .writeFile, .systemInfo],
                workspacePath: workspace
            ),
        ]
    }
}

enum AgentStepKind: String, Codable, Sendable {
    case thought
    case toolCall
    case toolResult
    case answer
    case error
}

struct AgentStep: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var kind: AgentStepKind
    var title: String
    var body: String
    var toolName: String? = nil
    var durationSec: Double? = nil
    var mediaPath: String? = nil
    var timestamp: Date = Date()
}

struct AgentRun: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var agentId: UUID
    var agentName: String
    var goal: String
    var steps: [AgentStep] = []
    var isCompleted: Bool = false
    var createdAt: Date = Date()
}

// MARK: - Model Vault & System Telemetry Models
struct OllamaModelInfo: Identifiable, Codable, Hashable, Sendable {
    var id: String { name }
    let name: String
    let sizeBytes: Int64
    let parameterSize: String
    let quantization: String
    let family: String

    var sizeGB: Double { Double(sizeBytes) / 1_073_741_824.0 }
}

struct MediaModelInfo: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String
    let subtitle: String
    let repoId: String
    let estRamGB: Double
    let estDiskGB: Double
    let installed: Bool
    let diskGB: Double
    let loaded: Bool
    let recommended: Bool
    let defaultSteps: Int
    let defaultGuidance: Double?
    let supportsI2V: Bool?
    let supportsOutpaint: Bool?
    let defaultWidth: Int?
    let defaultHeight: Int?
    let defaultFrames: Int?
    let fps: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, subtitle, installed, loaded, recommended, fps
        case repoId = "repo_id"
        case estRamGB = "est_ram_gb"
        case estDiskGB = "est_disk_gb"
        case diskGB = "disk_gb"
        case defaultSteps = "default_steps"
        case defaultGuidance = "default_guidance"
        case supportsI2V = "supports_i2v"
        case supportsOutpaint = "supports_outpaint"
        case defaultWidth = "default_width"
        case defaultHeight = "default_height"
        case defaultFrames = "default_frames"
    }
}

enum HardwareTier: String, CaseIterable, Codable, Hashable, Sendable {
    case compact   // 8–12 GB unified memory (e.g. 8 GB MacBook Air/Pro)
    case balanced  // 13–20 GB unified memory (e.g. 16 GB / 18 GB Mac)
    case studio    // 21–36 GB unified memory (e.g. 24 GB / 32 GB / 36 GB Mac)
    case pro       // 37 GB+ unified memory (e.g. 48 GB / 64 GB / 128 GB Mac Studio/Max)

    static func detect(totalMemoryGB: Double) -> HardwareTier {
        if totalMemoryGB <= 12.5 { return .compact }
        if totalMemoryGB <= 20.5 { return .balanced }
        if totalMemoryGB <= 37.0 { return .studio }
        return .pro
    }

    var badgeTitle: String {
        switch self {
        case .compact:  return "Compact · 8 GB Optimized"
        case .balanced: return "Balanced · 16 GB Class"
        case .studio:   return "Studio · 24 GB+ Class"
        case .pro:      return "Max Studio · 48 GB+ Class"
        }
    }

    var summaryNote: String {
        switch self {
        case .compact:
            return "Auto-tuned for 8 GB MacBooks — picks crisp 2–4 GB RAM models so everything stays fast and responsive."
        case .balanced:
            return "Auto-tuned for 16 GB Apple Silicon — blends fast 3–5 GB models with capable 7–8B reasoning and vision."
        case .studio:
            return "Auto-tuned for 24 GB+ Apple Silicon — unlocks deep 12B–14B reasoning, vision, image & video creation."
        case .pro:
            return "Auto-tuned for 48 GB+ Apple Silicon — unlocks frontier 27B–32B local models alongside full studio media."
        }
    }

    /// Maximum comfortable active model weight size (in GB) before heavy swap pressure.
    var maxComfortableModelGB: Double {
        switch self {
        case .compact:  return 4.2
        case .balanced: return 8.5
        case .studio:   return 14.0
        case .pro:      return 28.0
        }
    }

    var defaultImageResolution: Int {
        switch self {
        case .compact: return 768
        default:       return 1024
        }
    }

    var recommendsVideoPack: Bool {
        self != .compact
    }
}

struct CuratedOllamaModel: Identifiable, Sendable {
    let id: String
    let name: String
    let tag: String
    let subtitle: String
    let estGB: Double
    let estRamGB: Double
    let minRamGB: Double
    let capabilities: [String]
    let recommendedFor: Set<HardwareTier>

    func fits(totalMemoryGB: Double) -> Bool {
        totalMemoryGB + 0.5 >= minRamGB
    }

    func isRecommended(for tier: HardwareTier) -> Bool {
        recommendedFor.contains(tier)
    }

    static func recommendedCatalog(for tier: HardwareTier) -> [CuratedOllamaModel] {
        catalog.filter { $0.recommendedFor.contains(tier) }
    }

    static func otherCatalog(for tier: HardwareTier) -> [CuratedOllamaModel] {
        catalog.filter { !$0.recommendedFor.contains(tier) }
    }

    static let catalog: [CuratedOllamaModel] = [
        // MARK: Compact 2–4 GB RAM Models (Ideal for 8 GB MacBooks & ultra-fast everyday work)
        CuratedOllamaModel(
            id: "qwen3:4b",
            name: "Qwen 3 · 4B",
            tag: "qwen3:4b",
            subtitle: "Best all-around brain for 8 GB Macs — smart reasoning, tools & Studio",
            estGB: 2.6,
            estRamGB: 3.1,
            minRamGB: 8,
            capabilities: ["REASONING", "STUDIO", "8 GB FIT"],
            recommendedFor: [.compact]
        ),
        CuratedOllamaModel(
            id: "llama3.2:3b",
            name: "Llama 3.2 · 3B",
            tag: "llama3.2:3b",
            subtitle: "Featherweight instant replies & everyday chat using ~2.4 GB RAM",
            estGB: 2.0,
            estRamGB: 2.4,
            minRamGB: 8,
            capabilities: ["INSTANT", "CHAT", "8 GB FIT"],
            recommendedFor: [.compact]
        ),
        CuratedOllamaModel(
            id: "qwen2.5-coder:3b",
            name: "Qwen 2.5 Coder · 3B",
            tag: "qwen2.5-coder:3b",
            subtitle: "Snappy coding, scripts & debugging in ~2.3 GB RAM",
            estGB: 1.9,
            estRamGB: 2.3,
            minRamGB: 8,
            capabilities: ["CODE", "INSTANT", "8 GB FIT"],
            recommendedFor: [.compact]
        ),
        CuratedOllamaModel(
            id: "gemma3:4b",
            name: "Gemma 3 · 4B",
            tag: "gemma3:4b",
            subtitle: "Warm editorial writing, ideas & built-in image understanding (~3.8 GB RAM)",
            estGB: 3.3,
            estRamGB: 3.8,
            minRamGB: 8,
            capabilities: ["WRITING", "VISION", "8 GB FIT"],
            recommendedFor: [.compact, .balanced]
        ),
        CuratedOllamaModel(
            id: "qwen2.5vl:3b",
            name: "Qwen 2.5 VL · 3B",
            tag: "qwen2.5vl:3b",
            subtitle: "Compact photo analysis, OCR & inspo moodboard reading (~3.7 GB RAM)",
            estGB: 3.2,
            estRamGB: 3.7,
            minRamGB: 8,
            capabilities: ["VISION", "OCR", "8 GB FIT"],
            recommendedFor: [.compact]
        ),
        CuratedOllamaModel(
            id: "deepseek-r1:1.5b",
            name: "DeepSeek-R1 · 1.5B",
            tag: "deepseek-r1:1.5b",
            subtitle: "Ultra-light step-by-step math & logic in under 2 GB RAM",
            estGB: 1.1,
            estRamGB: 1.8,
            minRamGB: 8,
            capabilities: ["MATH", "LIGHTWEIGHT", "8 GB FIT"],
            recommendedFor: [.compact]
        ),
        CuratedOllamaModel(
            id: "phi4-mini",
            name: "Phi-4 Mini · 3.8B",
            tag: "phi4-mini",
            subtitle: "Compact STEM reasoning & structured summaries in ~3.0 GB RAM",
            estGB: 2.5,
            estRamGB: 3.0,
            minRamGB: 8,
            capabilities: ["LOGIC", "COMPACT", "8 GB FIT"],
            recommendedFor: []
        ),

        // MARK: Balanced 5–6 GB Models (Ideal for 16 GB+ Macs)
        CuratedOllamaModel(
            id: "qwen3:8b",
            name: "Qwen 3 · 8B",
            tag: "qwen3:8b",
            subtitle: "Balanced reasoning, everyday answers & local tool execution",
            estGB: 5.2,
            estRamGB: 6.2,
            minRamGB: 16,
            capabilities: ["REASONING", "EXECUTION", "GENERAL"],
            recommendedFor: [.balanced, .studio, .pro]
        ),
        CuratedOllamaModel(
            id: "qwen2.5-coder:7b",
            name: "Qwen 2.5 Coder · 7B",
            tag: "qwen2.5-coder:7b",
            subtitle: "Fast dedicated coding, debugging & software architecture",
            estGB: 4.7,
            estRamGB: 5.6,
            minRamGB: 16,
            capabilities: ["CODE", "INSTANT"],
            recommendedFor: [.balanced, .studio, .pro]
        ),
        CuratedOllamaModel(
            id: "llama3.1:8b",
            name: "Llama 3.1 · 8B",
            tag: "llama3.1:8b",
            subtitle: "Ultra-fast natural conversation & instant everyday replies",
            estGB: 4.9,
            estRamGB: 5.8,
            minRamGB: 16,
            capabilities: ["INSTANT", "CHAT"],
            recommendedFor: [.balanced, .studio, .pro]
        ),
        CuratedOllamaModel(
            id: "qwen2.5vl:7b",
            name: "Qwen 2.5 VL · 7B",
            tag: "qwen2.5vl:7b",
            subtitle: "Sharp photo analysis, OCR & screenshot understanding",
            estGB: 6.0,
            estRamGB: 7.0,
            minRamGB: 16,
            capabilities: ["VISION", "OCR"],
            recommendedFor: [.balanced, .studio, .pro]
        ),
        CuratedOllamaModel(
            id: "deepseek-r1:8b",
            name: "DeepSeek-R1 · 8B",
            tag: "deepseek-r1:8b",
            subtitle: "Pure chain-of-thought math, proofs & analytical logic",
            estGB: 4.9,
            estRamGB: 5.8,
            minRamGB: 16,
            capabilities: ["MATH", "DEEP REASONING"],
            recommendedFor: [.balanced, .studio, .pro]
        ),

        // MARK: Studio 24 GB+ Models
        CuratedOllamaModel(
            id: "qwen3:14b",
            name: "Qwen 3 · 14B",
            tag: "qwen3:14b",
            subtitle: "Deep frontier reasoning & complex Studio teams for 24 GB+ Macs",
            estGB: 9.3,
            estRamGB: 11.0,
            minRamGB: 24,
            capabilities: ["DEEP REASONING", "EXECUTION", "CODE"],
            recommendedFor: [.studio, .pro]
        ),
        CuratedOllamaModel(
            id: "gemma3:12b",
            name: "Gemma 3 · 12B",
            tag: "gemma3:12b",
            subtitle: "Editorial writing, creative nuance & multimodal vision for 24 GB+ Macs",
            estGB: 8.1,
            estRamGB: 9.8,
            minRamGB: 24,
            capabilities: ["WRITING", "VISION"],
            recommendedFor: [.studio, .pro]
        ),

        // MARK: Max Studio 48 GB+ Models
        CuratedOllamaModel(
            id: "qwen3:32b",
            name: "Qwen 3 · 32B",
            tag: "qwen3:32b",
            subtitle: "Flagship local reasoning & coding powerhouse for 48 GB+ Macs",
            estGB: 20.2,
            estRamGB: 23.0,
            minRamGB: 48,
            capabilities: ["FLAGSHIP", "DEEP REASONING", "CODE"],
            recommendedFor: [.pro]
        ),
        CuratedOllamaModel(
            id: "gemma3:27b",
            name: "Gemma 3 · 27B",
            tag: "gemma3:27b",
            subtitle: "Studio-grade editorial writing & vision for 48 GB+ Macs",
            estGB: 17.4,
            estRamGB: 20.0,
            minRamGB: 48,
            capabilities: ["WRITING", "VISION", "FLAGSHIP"],
            recommendedFor: [.pro]
        ),
    ]
}

struct SystemSnapshot: Sendable {
    var chipName: String = "Apple Silicon"
    var cpuCores: Int = 10
    var totalMemoryGB: Double = 24.0
    var usedMemoryGB: Double = 8.0
    var thermalState: String = "NOMINAL"

    var hardwareTier: HardwareTier {
        HardwareTier.detect(totalMemoryGB: totalMemoryGB)
    }
}

// MARK: - Local Codex & Live Browser Operator Models
struct WebSearchResultItem: Identifiable, Codable, Hashable, Sendable {
    var id: String { url }
    let title: String
    let url: String
    let snippet: String
}

struct BrowserElementInfo: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let tag: String
    let type: String
    let role: String
    let label: String
    let href: String
    let x: Int
    let y: Int
    let w: Int
    let h: Int
}

struct BrowserSnapshot: Codable, Hashable, Sendable {
    let url: String
    let title: String
    let headed: Bool
    let cursorX: Int
    let cursorY: Int
    let lastAction: String
    let viewportWidth: Int
    let viewportHeight: Int
    let screenshotPath: String
    let timestamp: Double
    let elements: [BrowserElementInfo]
    let textPreview: String
    let extracted: String?

    enum CodingKeys: String, CodingKey {
        case url, title, headed, timestamp, elements, extracted
        case cursorX = "cursor_x"
        case cursorY = "cursor_y"
        case lastAction = "last_action"
        case viewportWidth = "viewport_width"
        case viewportHeight = "viewport_height"
        case screenshotPath = "screenshot_path"
        case textPreview = "text_preview"
    }
}

enum CodexMonitorTab: String, CaseIterable, Identifiable, Sendable {
    case plan
    case browser
    case files
    case vault

    var id: String { rawValue }
    var title: String {
        switch self {
        case .plan:    return "Project"
        case .browser: return "Browser"
        case .files:   return "Files"
        case .vault:   return "Team Vault"
        }
    }

    var symbol: String {
        switch self {
        case .plan:    return "square.grid.2x2"
        case .browser: return "globe"
        case .files:   return "folder"
        case .vault:   return "person.3"
        }
    }
}

enum CodexExecutionMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case team
    case solo

    var id: String { rawValue }
    var title: String {
        switch self {
        case .team: return "Team"
        case .solo: return "Solo"
        }
    }
}

struct VaultAgent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var name: String
    var specialty: String       // e.g. "AI / ML", "UI DESIGN", "WEB OPS", "SYSTEMS", "QA"
    var tagline: String
    var systemPrompt: String
    var skills: [String]
    var preferredTools: [String]
    var accentToken: String = "cyan" // cyan | emerald | amber | chrome
    var inventedForMission: String? = nil
    var missionsCompleted: Int = 0
    var createdAt: Date = Date()
}

enum DevPlanTaskStatus: String, Codable, Sendable {
    case queued
    case working
    case done
    case failed
}

struct DevPlanTask: Identifiable, Codable, Hashable, Sendable {
    var id: String              // e.g. "T1", "T2"
    var title: String
    var description: String
    var assignedAgentId: UUID
    var assignedAgentName: String
    var assignedSpecialty: String
    var dependsOn: [String] = []
    var status: DevPlanTaskStatus = .queued
    var outputSummary: String = ""
    var durationSec: Double? = nil
    var isFollowUp: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, title, description, assignedAgentId, assignedAgentName, assignedSpecialty, dependsOn, status, outputSummary, durationSec, isFollowUp
    }

    init(
        id: String,
        title: String,
        description: String,
        assignedAgentId: UUID,
        assignedAgentName: String,
        assignedSpecialty: String,
        dependsOn: [String] = [],
        status: DevPlanTaskStatus = .queued,
        outputSummary: String = "",
        durationSec: Double? = nil,
        isFollowUp: Bool = false
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.assignedAgentId = assignedAgentId
        self.assignedAgentName = assignedAgentName
        self.assignedSpecialty = assignedSpecialty
        self.dependsOn = dependsOn
        self.status = status
        self.outputSummary = outputSummary
        self.durationSec = durationSec
        self.isFollowUp = isFollowUp
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        assignedAgentId = try c.decode(UUID.self, forKey: .assignedAgentId)
        assignedAgentName = try c.decode(String.self, forKey: .assignedAgentName)
        assignedSpecialty = try c.decodeIfPresent(String.self, forKey: .assignedSpecialty) ?? "SPECIALIST"
        dependsOn = try c.decodeIfPresent([String].self, forKey: .dependsOn) ?? []
        status = try c.decodeIfPresent(DevPlanTaskStatus.self, forKey: .status) ?? .queued
        outputSummary = try c.decodeIfPresent(String.self, forKey: .outputSummary) ?? ""
        durationSec = try c.decodeIfPresent(Double.self, forKey: .durationSec)
        isFollowUp = try c.decodeIfPresent(Bool.self, forKey: .isFollowUp) ?? false
    }
}

struct TeamHandoff: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var fromAgent: String
    var toAgent: String
    var taskId: String
    var summary: String
    var timestamp: Date = Date()
}

struct CodexDevPlan: Codable, Hashable, Sendable {
    var title: String
    var summary: String
    var selectedAgentIds: [UUID]
    var newlyInventedAgentIds: [UUID]
    var tasks: [DevPlanTask]
    var handoffs: [TeamHandoff] = []
    var createdAt: Date = Date()
}

enum CodexEventKind: String, Codable, Sendable {
    case userPrompt
    case inspoBrief
    case planCreated
    case agentInvented
    case handoff
    case thought
    case codeEdit
    case terminal
    case webSearch
    case browserAction
    case dataExtracted
    case generatedImage
    case answer
    case error
}

struct CodexEvent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var kind: CodexEventKind
    var title: String
    var body: String
    var detail: String = ""
    var agentName: String? = nil
    var agentSpecialty: String? = nil
    var taskId: String? = nil
    var durationSec: Double? = nil
    var screenshotPath: String? = nil
    var cursorCoord: String? = nil
    var imagePaths: [String] = []
    var timestamp: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, kind, title, body, detail, agentName, agentSpecialty, taskId, durationSec, screenshotPath, cursorCoord, imagePaths, timestamp
    }

    init(
        id: UUID = UUID(),
        kind: CodexEventKind,
        title: String,
        body: String,
        detail: String = "",
        agentName: String? = nil,
        agentSpecialty: String? = nil,
        taskId: String? = nil,
        durationSec: Double? = nil,
        screenshotPath: String? = nil,
        cursorCoord: String? = nil,
        imagePaths: [String] = [],
        timestamp: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.body = body
        self.detail = detail
        self.agentName = agentName
        self.agentSpecialty = agentSpecialty
        self.taskId = taskId
        self.durationSec = durationSec
        self.screenshotPath = screenshotPath
        self.cursorCoord = cursorCoord
        self.imagePaths = imagePaths
        self.timestamp = timestamp
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try c.decode(CodexEventKind.self, forKey: .kind)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        agentName = try c.decodeIfPresent(String.self, forKey: .agentName)
        agentSpecialty = try c.decodeIfPresent(String.self, forKey: .agentSpecialty)
        taskId = try c.decodeIfPresent(String.self, forKey: .taskId)
        durationSec = try c.decodeIfPresent(Double.self, forKey: .durationSec)
        screenshotPath = try c.decodeIfPresent(String.self, forKey: .screenshotPath)
        cursorCoord = try c.decodeIfPresent(String.self, forKey: .cursorCoord)
        imagePaths = try c.decodeIfPresent([String].self, forKey: .imagePaths) ?? []
        timestamp = try c.decodeIfPresent(Date.self, forKey: .timestamp) ?? Date()
    }
}

struct CodexSession: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var title: String
    var workspacePath: String
    var modelName: String
    var devPlan: CodexDevPlan? = nil
    var events: [CodexEvent] = []
    var modifiedFiles: [String] = []
    var inspoImagePaths: [String] = []
    var outputDirective: String = ""
    var projectBullets: [String] = []
    var userPrompts: [String] = []
    var analyzedImagePaths: [String] = []
    var cachedVisualBrief: String = ""
    var dominantPalette: [String] = []
    var hasCustomWorkspace: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, title, workspacePath, modelName, devPlan, events, modifiedFiles, inspoImagePaths, outputDirective, projectBullets, userPrompts, analyzedImagePaths, cachedVisualBrief, dominantPalette, hasCustomWorkspace, createdAt, updatedAt
    }

    init(
        id: UUID = UUID(),
        title: String,
        workspacePath: String,
        modelName: String,
        devPlan: CodexDevPlan? = nil,
        events: [CodexEvent] = [],
        modifiedFiles: [String] = [],
        inspoImagePaths: [String] = [],
        outputDirective: String = "",
        projectBullets: [String] = [],
        userPrompts: [String] = [],
        analyzedImagePaths: [String] = [],
        cachedVisualBrief: String = "",
        dominantPalette: [String] = [],
        hasCustomWorkspace: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.workspacePath = workspacePath
        self.modelName = modelName
        self.devPlan = devPlan
        self.events = events
        self.modifiedFiles = modifiedFiles
        self.inspoImagePaths = inspoImagePaths
        self.outputDirective = outputDirective
        self.projectBullets = projectBullets
        self.userPrompts = userPrompts
        self.analyzedImagePaths = analyzedImagePaths
        self.cachedVisualBrief = cachedVisualBrief
        self.dominantPalette = dominantPalette
        self.hasCustomWorkspace = hasCustomWorkspace
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "New Project"
        workspacePath = try c.decodeIfPresent(String.self, forKey: .workspacePath) ?? ""
        modelName = try c.decodeIfPresent(String.self, forKey: .modelName) ?? "qwen3:8b"
        devPlan = try c.decodeIfPresent(CodexDevPlan.self, forKey: .devPlan)
        events = try c.decodeIfPresent([CodexEvent].self, forKey: .events) ?? []
        modifiedFiles = try c.decodeIfPresent([String].self, forKey: .modifiedFiles) ?? []
        inspoImagePaths = try c.decodeIfPresent([String].self, forKey: .inspoImagePaths) ?? []
        outputDirective = try c.decodeIfPresent(String.self, forKey: .outputDirective) ?? ""
        projectBullets = try c.decodeIfPresent([String].self, forKey: .projectBullets) ?? []
        userPrompts = try c.decodeIfPresent([String].self, forKey: .userPrompts) ?? []
        analyzedImagePaths = try c.decodeIfPresent([String].self, forKey: .analyzedImagePaths) ?? []
        cachedVisualBrief = try c.decodeIfPresent(String.self, forKey: .cachedVisualBrief) ?? ""
        dominantPalette = try c.decodeIfPresent([String].self, forKey: .dominantPalette) ?? []
        hasCustomWorkspace = try c.decodeIfPresent(Bool.self, forKey: .hasCustomWorkspace) ?? false
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }
}

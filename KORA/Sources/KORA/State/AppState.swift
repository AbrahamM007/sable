import AppKit
import Foundation
import PDFKit
import SwiftUI

@MainActor
@Observable
final class AppState {
    // MARK: - Launch & Navigation
    var showLaunchSequence: Bool = true
    var activeStudio: KORAStudio = .chat
    var showCommandPalette: Bool = false
    var showWalkthrough: Bool = false
    var toastMessage: String? = nil

    private static let walkthroughSeenKey = "sable.hasSeenWalkthrough.v25"

    func markWalkthroughCompleted() {
        UserDefaults.standard.set(true, forKey: Self.walkthroughSeenKey)
        withAnimation(KORATheme.springFluid) {
            showWalkthrough = false
        }
    }

    func openWalkthrough() {
        withAnimation(KORATheme.springFluid) {
            showWalkthrough = true
        }
    }

    // MARK: - Hardware & Engine Telemetry
    var telemetry: SystemSnapshot = SystemTelemetry.snapshot()
    var ollamaOnline: Bool = false
    var mediaEngineOnline: Bool = false
    var isSettingUpLocalAI: Bool = false
    var localAISetupStatus: String = ""
    var loadedImageModel: String? = nil
    var loadedVideoModel: String? = nil
    var bootChecks: [(label: String, detail: String, ready: Bool)] = [
        ("SILICON", "PROBING APPLE SILICON…", false),
        ("LLM CORE", "LINKING LOCAL OLLAMA DAEMON…", false),
        ("MEDIA LAB", "BOOTING MLX / MPS PIPELINE…", false),
        ("AGENT BUS", "ARMING LOCAL SANDBOX TOOLS…", false),
    ]

    // MARK: - Model Catalogs
    var ollamaModels: [OllamaModelInfo] = []
    var imageModels: [MediaModelInfo] = []
    var videoModels: [MediaModelInfo] = []
    var pullingModelId: String? = nil
    var pullProgress: Double = 0
    var pullStatus: String = ""
    var isDownloadingAll: Bool = false
    var downloadAllIndex: Int = 0
    var downloadAllTotal: Int = 0
    private var downloadTask: Task<Void, Never>? = nil

    // MARK: - Chat Studio & Canvas Viewer State
    var conversations: [Conversation] = []
    var activeConversationId: UUID? = nil
    var selectedChatModel: String = "qwen3:8b"
    var chatResponseMode: ChatResponseMode = .instant
    var chatDraft: String = ""
    var attachedImagePaths: [String] = []
    var pendingChatAttachments: [ChatAttachment] = []
    var canvasArtifacts: [CanvasArtifact] = []
    var activeCanvasArtifact: CanvasArtifact? = nil
    var autoVisualDisplayEnabled: Bool = true
    var isStreamingChat: Bool = false
    var activeChatExecutionNote: String? = nil
    var liveTokensPerSec: Double = 0
    private var chatTask: Task<Void, Never>? = nil

    // MARK: - Image Studio State
    var imagePrompt: String = ""
    var selectedImageModelId: String = "flux2-klein-4b"
    var imageWidth: Int = 1024
    var imageHeight: Int = 1024
    var imageSteps: Int = 4
    var imageGuidance: Double = 1.0
    var imageSeedText: String = ""
    var referenceImagePaths: [String] = []
    var imageReferenceMode: ImageReferenceMode = .inspo
    var imageUseVisionInspo: Bool = true
    var referenceImageStrength: Double = 0.55
    var isGeneratingImage: Bool = false
    var imageProgress: Double = 0
    var imagePhaseText: String = ""
    var imageDetailStatus: String = ""
    var imageCooldownSeconds: Int = 0
    var lastImageFinishedAt: Date? = nil
    var generatedImages: [GeneratedImageItem] = []
    var selectedImageId: UUID? = nil
    private var imageTask: Task<Void, Never>? = nil
    private var skipCooldownRequested: Bool = false

    // MARK: - Video Lab State
    var videoLabMode: VideoLabMode = .synthesize
    var videoPrompt: String = ""
    var videoNegativePrompt: String = ""
    var selectedVideoModelId: String = "wan2.1-t2v-1.3b"
    var videoWidth: Int = 480
    var videoHeight: Int = 320
    var videoFrames: Int = 17
    var videoSteps: Int = 18
    var videoGuidance: Double = 5.0
    var videoSeedText: String = ""
    var videoReferenceImagePath: String? = nil
    var isGeneratingVideo: Bool = false
    var videoProgress: Double = 0
    var videoPhaseText: String = ""
    var generatedVideos: [GeneratedVideoItem] = []
    var selectedVideoId: UUID? = nil

    // MARK: - Video Outpainting (Wan 2.1 VACE 1.3B) State
    var outpaintSourcePath: String? = nil
    var outpaintProbe: VideoProbeInfo? = nil
    var outpaintPrompt: String = ""
    var outpaintExpandLeft: Double = 0.30
    var outpaintExpandRight: Double = 0.30
    var outpaintExpandTop: Double = 0.0
    var outpaintExpandBottom: Double = 0.0
    var outpaintFullVideo: Bool = true
    var outpaintTestSeconds: Double = 4.0
    var outpaintTargetFPS: Double = 16.0
    var outpaintChunkFrames: Int = 29
    var outpaintMaxLongEdge: Int = 640
    var outpaintSteps: Int = 16
    var outpaintGuidance: Double = 5.0
    var outpaintFeatherPx: Int = 12
    var outpaintPreserveOriginal: Bool = true
    var outpaintPreserveAudio: Bool = true
    var outpaintSeedText: String = ""
    var isCancellingOutpaint: Bool = false

    // MARK: - Agent Workbench State
    var agents: [AgentProfile] = []
    var selectedAgentId: UUID? = nil
    var agentRuns: [AgentRun] = []
    var activeRunId: UUID? = nil
    var agentGoalDraft: String = ""
    var isAgentRunning: Bool = false
    private var agentTask: Task<Void, Never>? = nil

    // MARK: - Local Codex, Multi-Agent Orchestrator & Agent Vault State
    var codexMode: CodexExecutionMode = .team
    var codexSessions: [CodexSession] = []
    var activeCodexSessionId: UUID? = nil
    var codexModelName: String = "qwen3:8b"
    var codexWorkspacePath: String = ""
    var codexPromptDraft: String = ""
    var codexStagedImagePaths: [String] = []
    var isCodexRunning: Bool = false
    var codexMonitorTab: CodexMonitorTab = .plan
    var agentVault: [VaultAgent] = []
    var pinnedVaultAgentIds: Set<UUID> = []
    var activeCodexAgentName: String? = nil
    var activeCodexAgentSpecialty: String? = nil
    var activeCodexTaskId: String? = nil
    var activeCodexLiveAction: String = ""
    var browserSnapshot: BrowserSnapshot? = nil
    var browserURLInput: String = ""
    var showBrowserElementTags: Bool = true
    var browserHeadedWindow: Bool = false
    var isBrowserBusy: Bool = false
    private var codexTask: Task<Void, Never>? = nil

    private var telemetryTimer: Task<Void, Never>? = nil

    var isAnyInferenceActive: Bool {
        isStreamingChat || isGeneratingImage || isGeneratingVideo || isAgentRunning || isCodexRunning
    }

    var activeCodexSession: CodexSession? {
        codexSessions.first { $0.id == activeCodexSessionId }
    }

    var activeConversation: Conversation? {
        conversations.first { $0.id == activeConversationId }
    }

    var selectedAgent: AgentProfile? {
        agents.first { $0.id == selectedAgentId }
    }

    var activeRun: AgentRun? {
        agentRuns.first { $0.id == activeRunId }
    }

    var selectedImage: GeneratedImageItem? {
        guard let id = selectedImageId else { return nil }
        return generatedImages.first { $0.id == id }
    }

    var selectedVideo: GeneratedVideoItem? {
        guard let id = selectedVideoId else { return nil }
        return generatedVideos.first { $0.id == id }
    }

    init() {
        loadVault()
        startTelemetryLoop()
    }

    // MARK: - Vault Persistence
    private func loadVault() {
        let vault = KORAVault.shared
        conversations = vault.load([Conversation].self, from: "conversations.json") ?? []
        generatedImages = vault.load([GeneratedImageItem].self, from: "images.json") ?? []
        generatedVideos = vault.load([GeneratedVideoItem].self, from: "videos.json") ?? []
        agents = vault.load([AgentProfile].self, from: "agents.json") ?? []
        agentRuns = vault.load([AgentRun].self, from: "agent_runs.json") ?? []
        codexSessions = vault.load([CodexSession].self, from: "codex_sessions.json") ?? []
        agentVault = vault.load([VaultAgent].self, from: "agent_vault.json") ?? []

        if conversations.isEmpty {
            let initial = Conversation(
                title: "New Session",
                systemPrompt: SystemPromptPreset.presets[0].prompt,
                modelName: selectedChatModel
            )
            conversations = [initial]
        } else {
            // Upgrade empty initial sessions from older builds to the rich editorial system directive
            for i in conversations.indices where conversations[i].messages.isEmpty {
                conversations[i].systemPrompt = SystemPromptPreset.presets[0].prompt
            }
        }
        activeConversationId = conversations.first?.id

        if codexSessions.isEmpty {
            let initialCodex = CodexSession(
                title: "New Project",
                workspacePath: "",
                modelName: codexModelName
            )
            codexSessions = [initialCodex]
        }
        activeCodexSessionId = codexSessions.first?.id
        if let active = codexSessions.first {
            // Migrate legacy empty sessions pointing at raw home dir to auto-folder mode
            let homePath = FileManager.default.homeDirectoryForCurrentUser.path
            if active.events.isEmpty && active.workspacePath == homePath && !active.hasCustomWorkspace {
                codexSessions[0].workspacePath = ""
                codexWorkspacePath = ""
            } else {
                codexWorkspacePath = active.workspacePath
            }
        }
        codexStagedImagePaths = []

        if agents.isEmpty {
            let defaultWorkspace = FileManager.default.homeDirectoryForCurrentUser.path
            agents = AgentProfile.defaults(defaultModel: selectedChatModel, workspace: defaultWorkspace)
        }
        selectedAgentId = agents.first?.id
        activeRunId = nil
        selectedImageId = nil
        selectedVideoId = nil
    }

    func persistVault() {
        let vault = KORAVault.shared
        vault.save(conversations, to: "conversations.json")
        vault.save(generatedImages, to: "images.json")
        vault.save(generatedVideos, to: "videos.json")
        vault.save(agents, to: "agents.json")
        vault.save(agentRuns, to: "agent_runs.json")
        vault.save(codexSessions, to: "codex_sessions.json")
        vault.save(agentVault, to: "agent_vault.json")
    }

    // MARK: - Boot Sequence & Engine Discovery
    func runBootSequence() async {
        telemetry = SystemTelemetry.snapshot()
        let tier = telemetry.hardwareTier
        let memStr = String(format: "%.0f GB UNIFIED", telemetry.totalMemoryGB)
        bootChecks[0] = ("SILICON", "\(telemetry.chipName.uppercased()) · \(memStr) · \(tier.badgeTitle.uppercased())", true)

        // Auto-tune default image canvas resolution for 8 GB MacBooks on fresh installs
        if tier == .compact && generatedImages.isEmpty && imageWidth == 1024 && imageHeight == 1024 {
            imageWidth = tier.defaultImageResolution
            imageHeight = tier.defaultImageResolution
        }

        try? await Task.sleep(for: .milliseconds(220))
        let ollamaReady = await OllamaClient.shared.ensureDaemonRunning()
        ollamaOnline = ollamaReady
        if ollamaReady, let models = try? await OllamaClient.shared.listModels() {
            ollamaModels = models
            let bestDefault = pickBestDefaultModel(from: models)
            if !models.contains(where: { $0.name == selectedChatModel }) {
                selectedChatModel = bestDefault
            }
            for i in agents.indices {
                if !models.contains(where: { $0.name == agents[i].modelName }) {
                    agents[i].modelName = bestDefault
                }
            }
            if !models.contains(where: { $0.name == codexModelName }) {
                codexModelName = bestDefault
            }
            bootChecks[1] = ("LLM CORE", "OLLAMA READY · \(models.count) LOCAL MODELS", true)
        } else {
            bootChecks[1] = ("LLM CORE", "OLLAMA STANDBY · START DAEMON", false)
        }

        try? await Task.sleep(for: .milliseconds(220))
        let mediaReady = await MediaEngineClient.shared.ensureRunning()
        mediaEngineOnline = mediaReady
        if mediaReady {
            await refreshMediaModels()
            bootChecks[2] = ("MEDIA LAB", "APPLE MLX + MPS ENGINE · ONLINE", true)
        } else {
            bootChecks[2] = ("MEDIA LAB", "MLX ENGINE STANDBY", false)
        }

        try? await Task.sleep(for: .milliseconds(200))
        bootChecks[3] = ("AGENT BUS", "8 LOCAL TOOLS ARMED · ZERO CLOUD", true)

        try? await Task.sleep(for: .milliseconds(650))
        withAnimation(KORATheme.springCinema) {
            showLaunchSequence = false
            if !UserDefaults.standard.bool(forKey: Self.walkthroughSeenKey) {
                showWalkthrough = true
            }
        }
    }

    /// Picks the strongest installed Ollama model that fits comfortably within this Mac's detected RAM tier.
    func pickBestDefaultModel(from models: [OllamaModelInfo]) -> String {
        let chatPool = models.filter { m in
            let l = m.name.lowercased()
            return !l.contains("embed") && !l.contains("rerank") && !l.hasSuffix("-base") && !l.contains("-base:")
        }
        guard !chatPool.isEmpty else { return selectedChatModel }
        let tier = telemetry.hardwareTier
        let comfortable = chatPool.filter { $0.sizeGB <= tier.maxComfortableModelGB + 0.4 }
        let pool = comfortable.isEmpty ? chatPool : comfortable

        let prefs: [String]
        switch tier {
        case .compact:
            prefs = ["qwen3:4b", "llama3.2:3b", "gemma3:4b", "phi4-mini", "qwen2.5-coder:3b", "qwen3:1.7b", "deepseek-r1:1.5b", "qwen3:8b", "llama3.1:8b"]
        case .balanced:
            prefs = ["qwen3:8b", "llama3.1:8b", "qwen2.5-coder:7b", "gemma3:4b", "qwen3:4b", "deepseek-r1:8b", "llama3.2:3b"]
        case .studio:
            prefs = ["qwen3:14b", "qwen3:8b", "gemma3:12b", "qwen2.5-coder:7b", "llama3.1:8b", "qwen3:4b"]
        case .pro:
            prefs = ["qwen3:32b", "qwen3:14b", "gemma3:27b", "qwen3:8b", "gemma3:12b", "llama3.1:8b"]
        }
        for pref in prefs {
            if let hit = pool.first(where: { $0.name.lowercased().hasPrefix(pref) || $0.name.lowercased().contains(pref) }) {
                return hit.name
            }
        }
        return pool[0].name
    }

    func ensureOllamaConnected() async -> Bool {
        let ready = await OllamaClient.shared.ensureDaemonRunning()
        ollamaOnline = ready
        if ready, let models = try? await OllamaClient.shared.listModels() {
            ollamaModels = models
            if !models.contains(where: { $0.name == selectedChatModel }) {
                if let qwen3 = models.first(where: { $0.name.contains("qwen3") }) {
                    selectedChatModel = qwen3.name
                } else if let first = models.first {
                    selectedChatModel = first.name
                }
            }
        }
        return ready
    }

    /// One-click in-app setup & repair for Ollama + Apple Silicon Media Engine (for fresh DMG installs or offline engines).
    func runOneClickLocalSetup() {
        guard !isSettingUpLocalAI else { return }
        isSettingUpLocalAI = true
        localAISetupStatus = "Checking local AI services…"

        Task {
            // 1. Connect or install Ollama
            if !(await OllamaClient.shared.ensureDaemonRunning()) {
                if OllamaClient.isInstalledLocally() {
                    localAISetupStatus = "Starting local AI server…"
                    _ = await OllamaClient.shared.ensureDaemonRunning()
                } else {
                    _ = await OllamaClient.shared.installOllamaDirectly { msg in
                        await MainActor.run { self.localAISetupStatus = msg }
                    }
                }
            }
            _ = await ensureOllamaConnected()

            // 2. Connect or provision Apple Silicon Media Engine (MLX + PyTorch MPS + Chromium)
            if await MediaEngineClient.shared.health() == nil {
                localAISetupStatus = "Starting Apple Silicon image & studio engine…"
                let started = await MediaEngineClient.shared.ensureRunning()
                if !started {
                    _ = await MediaEngineClient.shared.setupEngineAutomatically { msg in
                        await MainActor.run { self.localAISetupStatus = msg }
                    }
                }
            }

            await refreshAllEngines()
            isSettingUpLocalAI = false
            localAISetupStatus = ""

            if ollamaOnline {
                if ollamaModels.isEmpty {
                    notify("Local AI connected! Open Library (⌘6) → Download all to pull models.")
                } else {
                    notify("Local AI connected and ready (\(ollamaModels.count) local models)")
                }
            } else {
                notify("Could not start Ollama automatically — open Ollama from Applications or run install.sh")
            }
        }
    }

    func refreshAllEngines() async {
        telemetry = SystemTelemetry.snapshot()
        let wasOffline = !ollamaOnline
        ollamaOnline = await OllamaClient.shared.isHealthy()
        if !ollamaOnline && OllamaClient.isInstalledLocally() {
            ollamaOnline = await OllamaClient.shared.ensureDaemonRunning()
        }
        if ollamaOnline, let models = try? await OllamaClient.shared.listModels() {
            ollamaModels = models
            if wasOffline || !models.contains(where: { $0.name == selectedChatModel }) {
                if let qwen3 = models.first(where: { $0.name.contains("qwen3") }) {
                    selectedChatModel = qwen3.name
                } else if let first = models.first {
                    selectedChatModel = first.name
                }
            }
        }
        if let health = await MediaEngineClient.shared.health() {
            mediaEngineOnline = true
            loadedImageModel = health.loadedImageModel
            loadedVideoModel = health.loadedVideoModel
            await refreshMediaModels()
        } else {
            mediaEngineOnline = false
        }
    }

    func refreshMediaModels() async {
        let res = await MediaEngineClient.shared.listModels()
        if !res.images.isEmpty { imageModels = res.images }
        if !res.videos.isEmpty { videoModels = res.videos }
    }

    func flushAllUnifiedMemory() async {
        await OllamaClient.shared.unloadAllModels()
        await MediaEngineClient.shared.unloadAll()
        loadedImageModel = nil
        loadedVideoModel = nil
        telemetry = SystemTelemetry.snapshot()
        notify("Unified memory flushed — all weights unloaded")
    }

    private func startTelemetryLoop() {
        telemetryTimer?.cancel()
        telemetryTimer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.0))
                guard let self else { break }
                self.telemetry = SystemTelemetry.snapshot()

                let isUp = await OllamaClient.shared.isHealthy()
                let transitionedUp = !self.ollamaOnline && isUp
                self.ollamaOnline = isUp
                if isUp && (transitionedUp || self.ollamaModels.isEmpty) {
                    if let models = try? await OllamaClient.shared.listModels() {
                        self.ollamaModels = models
                        if !models.contains(where: { $0.name == self.selectedChatModel }) {
                            if let qwen3 = models.first(where: { $0.name.contains("qwen3") }) {
                                self.selectedChatModel = qwen3.name
                            } else if let first = models.first {
                                self.selectedChatModel = first.name
                            }
                        }
                    }
                }

                if let health = await MediaEngineClient.shared.health() {
                    let mediaJustCameUp = !self.mediaEngineOnline
                    self.mediaEngineOnline = true
                    self.loadedImageModel = health.loadedImageModel
                    self.loadedVideoModel = health.loadedVideoModel
                    if mediaJustCameUp || self.imageModels.isEmpty {
                        await self.refreshMediaModels()
                    }
                } else {
                    self.mediaEngineOnline = false
                }
            }
        }
    }

    func notify(_ text: String) {
        withAnimation(KORATheme.springSnappy) {
            toastMessage = text
        }
        Task {
            try? await Task.sleep(for: .seconds(3.0))
            if self.toastMessage == text {
                withAnimation(KORATheme.springSnappy) {
                    self.toastMessage = nil
                }
            }
        }
    }

    // MARK: - Chat Studio Actions
    func newConversation() {
        let conv = Conversation(
            title: "New Session",
            systemPrompt: SystemPromptPreset.presets[0].prompt,
            modelName: selectedChatModel
        )
        conversations.insert(conv, at: 0)
        activeConversationId = conv.id
        persistVault()
    }

    func deleteConversation(_ id: UUID) {
        conversations.removeAll { $0.id == id }
        if conversations.isEmpty {
            newConversation()
        } else if activeConversationId == id {
            activeConversationId = conversations.first?.id
        }
        persistVault()
    }

    func updateActiveSystemPrompt(_ prompt: String) {
        guard let idx = conversations.firstIndex(where: { $0.id == activeConversationId }) else { return }
        conversations[idx].systemPrompt = prompt
        persistVault()
    }

    func stopChatStreaming() {
        chatTask?.cancel()
        chatTask = nil
        isStreamingChat = false
    }

    // MARK: - Chat Canvas Viewer & Local File Attachments
    func openArtifact(_ artifact: CanvasArtifact) {
        withAnimation(KORATheme.springFluid) {
            if let existing = canvasArtifacts.first(where: { $0.filePath != nil && $0.filePath == artifact.filePath }) {
                activeCanvasArtifact = existing
            } else if let existing = canvasArtifacts.first(where: { $0.filePath == nil && $0.kind == artifact.kind && $0.content == artifact.content }) {
                activeCanvasArtifact = existing
            } else {
                canvasArtifacts.insert(artifact, at: 0)
                if canvasArtifacts.count > 18 { canvasArtifacts = Array(canvasArtifacts.prefix(18)) }
                activeCanvasArtifact = artifact
            }
        }
    }

    func closeCanvasViewer() {
        activeCanvasArtifact = nil
    }

    func openLocalFileInViewer(path: String) {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else {
            notify("File no longer exists at path")
            return
        }
        let ext = url.pathExtension.lowercased()
        let name = url.lastPathComponent

        if ["png", "jpg", "jpeg", "webp", "heic", "gif", "tiff"].contains(ext) {
            openArtifact(CanvasArtifact(title: name, subtitle: "Local Image · \(ext.uppercased())", kind: .image, filePath: path))
        } else if ext == "pdf" {
            let pages = PDFDocument(url: url)?.pageCount ?? 0
            openArtifact(CanvasArtifact(title: name, subtitle: "PDF Document · \(pages) pages", kind: .pdf, filePath: path))
        } else if ext == "svg" {
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            openArtifact(CanvasArtifact(title: name, subtitle: "Vector SVG", kind: .svg, content: text, language: "svg", filePath: path))
        } else if ext == "html" || ext == "htm" {
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            openArtifact(CanvasArtifact(title: name, subtitle: "Local HTML", kind: .html, content: text, language: "html", filePath: path))
        } else if ext == "md" || ext == "markdown" {
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            openArtifact(CanvasArtifact(title: name, subtitle: "Markdown Document", kind: .markdown, content: text, language: "markdown", filePath: path))
        } else {
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? "(Binary file — click arrow icon to open in macOS)"
            let lineCount = text.components(separatedBy: "\n").count
            openArtifact(CanvasArtifact(title: name, subtitle: "\(ext.isEmpty ? "FILE" : ext.uppercased()) · \(lineCount) lines", kind: .localFile, content: String(text.prefix(60_000)), language: ext, filePath: path))
        }
    }

    func attachLocalFiles(urls: [URL]) {
        for url in urls {
            let path = url.path
            let ext = url.pathExtension.lowercased()
            let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int64) ?? 0
            let name = url.lastPathComponent

            if ["png", "jpg", "jpeg", "webp", "heic"].contains(ext) {
                let att = ChatAttachment(path: path, fileName: name, kind: .image, fileSizeBytes: size)
                pendingChatAttachments.append(att)
            } else if ext == "pdf" {
                let doc = PDFDocument(url: url)
                let extracted = doc?.string ?? ""
                let att = ChatAttachment(
                    path: path,
                    fileName: name,
                    kind: .pdf,
                    fileSizeBytes: size,
                    extractedText: String(extracted.prefix(24_000))
                )
                pendingChatAttachments.append(att)
                openLocalFileInViewer(path: path)
            } else {
                let codeExts: Set<String> = ["swift", "py", "js", "ts", "tsx", "jsx", "json", "html", "css", "sh", "zsh", "rs", "go", "c", "cpp", "h", "yaml", "yml", "toml", "sql"]
                let kind: AttachmentKind = codeExts.contains(ext) ? .code : .text
                let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
                let att = ChatAttachment(
                    path: path,
                    fileName: name,
                    kind: kind,
                    fileSizeBytes: size,
                    extractedText: String(text.prefix(24_000))
                )
                pendingChatAttachments.append(att)
                openLocalFileInViewer(path: path)
            }
        }
    }

    func sendChatMessage() {
        let prompt = chatDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (!prompt.isEmpty || !pendingChatAttachments.isEmpty), !isStreamingChat else { return }

        if activeConversationId == nil || !conversations.contains(where: { $0.id == activeConversationId }) {
            newConversation()
        }
        guard let convIdx = conversations.firstIndex(where: { $0.id == activeConversationId }) else { return }

        let effectivePrompt = prompt.isEmpty ? "Inspect and summarize the attached file(s)." : prompt

        // Automatically detect local file paths mentioned in the user's message, attach them for the LLM, and open them in the Viewer!
        let detectedURLs = detectExistingLocalFileURLs(in: effectivePrompt)
        if !detectedURLs.isEmpty {
            let existingPaths = Set(pendingChatAttachments.map(\.path))
            let newURLs = detectedURLs.filter { !existingPaths.contains($0.path) }
            if !newURLs.isEmpty {
                attachLocalFiles(urls: newURLs)
            }
        }

        let userMsg = ChatMessage(
            role: .user,
            content: effectivePrompt,
            imagePaths: attachedImagePaths,
            attachments: pendingChatAttachments
        )
        let mode = chatResponseMode
        let routed = routeBestLocalModel(
            for: effectivePrompt,
            attachments: pendingChatAttachments,
            imagePaths: attachedImagePaths,
            mode: mode
        )
        let model = routed.model
        let routingReason = routed.reason
        selectedChatModel = model

        let previousAssistantOfferedDeepDive = conversations[convIdx].messages
            .last(where: { $0.role == .assistant })?.offerDeepDive ?? false
        let wantsDeepVisuals = detectWantsDeepVisuals(
            prompt: effectivePrompt,
            previousAssistantOfferedDeepDive: previousAssistantOfferedDeepDive
        )

        conversations[convIdx].messages.append(userMsg)
        if conversations[convIdx].messages.count == 1 {
            conversations[convIdx].title = String(effectivePrompt.prefix(38))
        }
        conversations[convIdx].modelName = model
        conversations[convIdx].updatedAt = Date()

        let assistantMsg = ChatMessage(
            role: .assistant,
            content: "",
            responseMode: mode,
            routingReason: routingReason,
            offerDeepDive: !wantsDeepVisuals,
            modelName: model
        )
        conversations[convIdx].messages.append(assistantMsg)
        let convId = conversations[convIdx].id
        let assistantId = assistantMsg.id
        let history = Array(conversations[convIdx].messages.dropLast())
        let baseSysPrompt = conversations[convIdx].systemPrompt
        let visualPrompt: String
        if wantsDeepVisuals && autoVisualDisplayEnabled {
            visualPrompt = baseSysPrompt + "\n\n" + Self.autonomousDisplayDirective
        } else if !wantsDeepVisuals {
            visualPrompt = baseSysPrompt + "\n\n" + Self.progressiveConversationalDirective
        } else {
            visualPrompt = baseSysPrompt
        }
        let sysPrompt: String
        switch mode {
        case .instant:
            sysPrompt = visualPrompt + "\n\nMODE: INSTANT. Reply directly, crisply, and without unnecessary preamble."
        case .highReasoning:
            sysPrompt = visualPrompt + """

            MODE: HIGH REASONING & EXECUTION.
            Think thoroughly from first principles before answering. You also have live local tools (`run_shell`, `web_search`, `read_file`, `write_file`, `list_directory`, `search_files`, `system_info`) in workspace `\(codexWorkspacePath)`.
            Use tools whenever executing code, verifying calculations, checking live web facts, or inspecting/creating local files will make your answer genuinely more accurate or useful—otherwise reason deeply and deliver a thorough, polished response.
            """
        }
        let workspacePath = codexWorkspacePath.isEmpty
            ? FileManager.default.homeDirectoryForCurrentUser.path
            : codexWorkspacePath

        chatDraft = ""
        attachedImagePaths = []
        pendingChatAttachments = []
        isStreamingChat = true
        activeChatExecutionNote = nil
        liveTokensPerSec = 0
        persistVault()

        chatTask = Task {
            // Auto-reconnect Ollama if it was asleep or just started
            if !ollamaOnline || ollamaModels.isEmpty {
                _ = await ensureOllamaConnected()
            }
            let effectiveModel: String
            if ollamaModels.contains(where: { $0.name == model }) {
                effectiveModel = model
            } else {
                let reRouted = routeBestLocalModel(
                    for: effectivePrompt,
                    attachments: userMsg.attachments,
                    imagePaths: userMsg.imagePaths,
                    mode: mode
                )
                effectiveModel = reRouted.model
            }

            // Smart 24GB handoff: unload heavy media pipelines if currently occupying RAM
            if loadedImageModel != nil || loadedVideoModel != nil {
                await MediaEngineClient.shared.unloadAll()
                loadedImageModel = nil
                loadedVideoModel = nil
            }

            let start = Date()
            var approxTokens = 0

            do {
                if mode == .instant {
                    var inInlineThink = false
                    var rawBuffer = ""
                    try await OllamaClient.shared.streamChat(
                        model: effectiveModel,
                        systemPrompt: sysPrompt,
                        messages: history,
                        think: false,
                        temperature: 0.6
                    ) { chunk in
                        await MainActor.run {
                            guard let cIdx = self.conversations.firstIndex(where: { $0.id == convId }),
                                  let mIdx = self.conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) else { return }

                            if !chunk.deltaThinking.isEmpty {
                                self.conversations[cIdx].messages[mIdx].thinking += chunk.deltaThinking
                            }

                            if !chunk.deltaContent.isEmpty {
                                rawBuffer += chunk.deltaContent
                                if rawBuffer.contains("<think>") {
                                    inInlineThink = true
                                    let cleaned = rawBuffer.replacingOccurrences(of: "<think>", with: "")
                                    if let closeRange = cleaned.range(of: "</think>") {
                                        let thinkPart = String(cleaned[..<closeRange.lowerBound])
                                        let answerPart = String(cleaned[closeRange.upperBound...])
                                        self.conversations[cIdx].messages[mIdx].thinking = thinkPart.trimmingCharacters(in: .whitespacesAndNewlines)
                                        self.conversations[cIdx].messages[mIdx].content = answerPart.trimmingCharacters(in: .whitespacesAndNewlines)
                                        inInlineThink = false
                                    } else {
                                        self.conversations[cIdx].messages[mIdx].thinking = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
                                    }
                                } else if !inInlineThink {
                                    self.conversations[cIdx].messages[mIdx].content += chunk.deltaContent
                                }
                                approxTokens += 1
                                let dt = max(0.05, Date().timeIntervalSince(start))
                                self.liveTokensPerSec = Double(approxTokens) / dt
                            }

                            if chunk.done {
                                if chunk.evalDurationNs > 0 && chunk.evalCount > 0 {
                                    let tps = Double(chunk.evalCount) / (Double(chunk.evalDurationNs) / 1_000_000_000.0)
                                    self.conversations[cIdx].messages[mIdx].tokensPerSecond = tps
                                    self.conversations[cIdx].messages[mIdx].tokenCount = chunk.evalCount
                                    self.liveTokensPerSec = tps
                                }
                                self.conversations[cIdx].updatedAt = Date()
                            }
                        }
                    }
                } else {
                    // HIGH REASONING & EXECUTION: Live streaming thinking + autonomous local tool execution loop
                    var thread: [[String: Any]] = [["role": "system", "content": sysPrompt]]
                    for msg in history {
                        var fullText = msg.content
                        let textAttachments = msg.attachments.filter { !$0.extractedText.isEmpty }
                        if !textAttachments.isEmpty {
                            fullText += textAttachments.map { att in
                                "\n\n--- ATTACHED FILE: \(att.fileName) ---\n\(att.extractedText.prefix(14_000))\n--- END FILE ---"
                            }.joined()
                        }
                        var entry: [String: Any] = ["role": msg.role.rawValue, "content": fullText]
                        let allImages = msg.imagePaths + msg.attachments.filter { $0.kind == .image }.map(\.path)
                        if !allImages.isEmpty {
                            let b64 = Array(Set(allImages)).compactMap { path -> String? in
                                guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
                                return data.base64EncodedString()
                            }
                            if !b64.isEmpty { entry["images"] = b64 }
                        }
                        thread.append(entry)
                    }

                    var tools = AgentRuntime.toolSchemas(for: [.listDirectory, .readFile, .writeFile, .searchFiles, .runShell, .systemInfo])
                    tools.append([
                        "type": "function",
                        "function": [
                            "name": "web_search",
                            "description": "Search the live web for up-to-date facts, docs, or benchmarks.",
                            "parameters": [
                                "type": "object",
                                "properties": [
                                    "query": ["type": "string", "description": "Search query"]
                                ],
                                "required": ["query"]
                            ]
                        ]
                    ])

                    var toolsSupported = true
                    var thinkSupported = true

                    for step in 1...4 {
                        if Task.isCancelled { break }
                        var turnToolCalls: [OllamaToolCall] = []
                        var turnContent = ""
                        var inInlineThink = false
                        var rawBuffer = ""

                        func runStreamTurn() async throws {
                            var payload: [String: Any] = [
                                "model": effectiveModel,
                                "messages": thread,
                                "stream": true,
                                "options": [
                                    "temperature": 0.4,
                                    "num_ctx": 16384
                                ]
                            ]
                            if thinkSupported { payload["think"] = true }
                            if toolsSupported { payload["tools"] = tools }
                            let payloadData = try JSONSerialization.data(withJSONObject: payload)
                            try await OllamaClient.shared.streamRawChat(payloadData: payloadData) { chunk in
                                await MainActor.run {
                                    guard let cIdx = self.conversations.firstIndex(where: { $0.id == convId }),
                                          let mIdx = self.conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) else { return }

                                    if !chunk.toolCalls.isEmpty {
                                        turnToolCalls.append(contentsOf: chunk.toolCalls)
                                    }

                                    if !chunk.deltaThinking.isEmpty {
                                        if step > 1 && self.conversations[cIdx].messages[mIdx].thinking.last != "\n" && !self.conversations[cIdx].messages[mIdx].thinking.isEmpty && rawBuffer.isEmpty && turnContent.isEmpty {
                                            self.conversations[cIdx].messages[mIdx].thinking += "\n\n"
                                        }
                                        self.conversations[cIdx].messages[mIdx].thinking += chunk.deltaThinking
                                    }

                                    if !chunk.deltaContent.isEmpty {
                                        turnContent += chunk.deltaContent
                                        rawBuffer += chunk.deltaContent
                                        if rawBuffer.contains("<think>") {
                                            inInlineThink = true
                                            let cleaned = rawBuffer.replacingOccurrences(of: "<think>", with: "")
                                            if let closeRange = cleaned.range(of: "</think>") {
                                                let thinkPart = String(cleaned[..<closeRange.lowerBound])
                                                let answerPart = String(cleaned[closeRange.upperBound...])
                                                self.conversations[cIdx].messages[mIdx].thinking = thinkPart.trimmingCharacters(in: .whitespacesAndNewlines)
                                                self.conversations[cIdx].messages[mIdx].content = answerPart.trimmingCharacters(in: .whitespacesAndNewlines)
                                                inInlineThink = false
                                            } else {
                                                self.conversations[cIdx].messages[mIdx].thinking = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
                                            }
                                        } else if !inInlineThink {
                                            self.conversations[cIdx].messages[mIdx].content += chunk.deltaContent
                                        }
                                        approxTokens += 1
                                        let dt = max(0.05, Date().timeIntervalSince(start))
                                        self.liveTokensPerSec = Double(approxTokens) / dt
                                    }

                                    if chunk.done {
                                        if chunk.evalDurationNs > 0 && chunk.evalCount > 0 {
                                            let tps = Double(chunk.evalCount) / (Double(chunk.evalDurationNs) / 1_000_000_000.0)
                                            self.conversations[cIdx].messages[mIdx].tokensPerSecond = tps
                                            self.conversations[cIdx].messages[mIdx].tokenCount = chunk.evalCount
                                            self.liveTokensPerSec = tps
                                        }
                                        self.conversations[cIdx].updatedAt = Date()
                                    }
                                }
                            }
                        }

                        do {
                            try await runStreamTurn()
                        } catch {
                            // Graceful fallback if the active model doesn't support tool calling or `think`
                            if toolsSupported {
                                toolsSupported = false
                                do {
                                    try await runStreamTurn()
                                } catch {
                                    if thinkSupported {
                                        thinkSupported = false
                                        try await runStreamTurn()
                                    } else {
                                        throw error
                                    }
                                }
                            } else if thinkSupported {
                                thinkSupported = false
                                try await runStreamTurn()
                            } else {
                                throw error
                            }
                        }

                        if turnToolCalls.isEmpty {
                            break
                        }

                        // Record assistant tool_calls turn in thread
                        var serializedCalls: [[String: Any]] = []
                        for tc in turnToolCalls {
                            var argDict: [String: Any] = [:]
                            for (k, v) in tc.function.arguments { argDict[k] = v.stringValue }
                            serializedCalls.append(["function": ["name": tc.function.name, "arguments": argDict]])
                        }
                        thread.append(["role": "assistant", "content": turnContent, "tool_calls": serializedCalls])

                        // Clear any partial pre-tool text so the final verified answer renders cleanly
                        if let cIdx = conversations.firstIndex(where: { $0.id == convId }),
                           let mIdx = conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) {
                            conversations[cIdx].messages[mIdx].content = ""
                        }

                        for tc in turnToolCalls {
                            if Task.isCancelled { break }
                            let toolName = tc.function.name
                            let inputSummary = tc.function.arguments
                                .map { "\($0.key): \($0.value.stringValue)" }
                                .sorted()
                                .joined(separator: " · ")

                            activeChatExecutionNote = "Executing \(toolName.replacingOccurrences(of: "_", with: " "))…"
                            let t0 = Date()
                            let resultText: String
                            var ok = true

                            if toolName == "web_search" {
                                let q = tc.function.arguments["query"]?.stringValue ?? ""
                                let ready = await MediaEngineClient.shared.ensureRunning()
                                if ready, let hits = try? await MediaEngineClient.shared.webSearch(query: q, maxResults: 5) {
                                    resultText = hits.enumerated().map { idx, item in
                                        "[\(idx + 1)] \(item.title)\nURL: \(item.url)\n\(item.snippet)"
                                    }.joined(separator: "\n\n")
                                } else {
                                    ok = false
                                    resultText = "Web search unavailable while media engine is offline."
                                }
                            } else {
                                let out = await AgentRuntime.executeTool(
                                    name: toolName,
                                    arguments: tc.function.arguments,
                                    workspacePath: workspacePath,
                                    onGeneratedImage: { _, _ in },
                                    onGeneratedVideo: { _, _ in }
                                )
                                resultText = out.text
                            }

                            let dt = Date().timeIntervalSince(t0)
                            let trace = ChatExecutionTrace(
                                toolName: toolName,
                                inputSummary: inputSummary,
                                outputSummary: String(resultText.prefix(1200)),
                                durationSec: dt,
                                succeeded: ok
                            )
                            if let cIdx = conversations.firstIndex(where: { $0.id == convId }),
                               let mIdx = conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) {
                                withAnimation(KORATheme.springSnappy) {
                                    conversations[cIdx].messages[mIdx].executionTraces.append(trace)
                                }
                            }
                            thread.append(["role": "tool", "content": String(resultText.prefix(8000))])
                        }
                        activeChatExecutionNote = nil
                    }
                }
            } catch {
                if !Task.isCancelled {
                    if let cIdx = conversations.firstIndex(where: { $0.id == convId }),
                       let mIdx = conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) {
                        conversations[cIdx].messages[mIdx].content += "\n\n[Local Engine Error: \(error.localizedDescription)]"
                    }
                }
            }
            activeChatExecutionNote = nil
            isStreamingChat = false
            // Automatically register rich artifacts & open custom coded displays / files in Canvas Viewer
            if let cIdx = conversations.firstIndex(where: { $0.id == convId }),
               let mIdx = conversations[cIdx].messages.firstIndex(where: { $0.id == assistantId }) {
                let finalContent = conversations[cIdx].messages[mIdx].content
                autoProcessResponseVisuals(finalContent)
                // If the response already includes a table, diagram, or interactive widget, don't duplicate the deep-dive prompt pills
                if finalContent.contains("```mermaid")
                    || finalContent.contains("```sable-ui")
                    || finalContent.contains("```kora-ui")
                    || finalContent.contains("\n| ---")
                    || finalContent.contains("\n|---") {
                    conversations[cIdx].messages[mIdx].offerDeepDive = false
                }
            }
            persistVault()
        }
    }

    // MARK: - Intelligent Hardware-Aware Local Multi-Model Auto-Router
    var chatCapableModels: [OllamaModelInfo] {
        ollamaModels.filter { m in
            let lower = m.name.lowercased()
            if lower.contains("embed") || lower.contains("rerank") || lower.hasSuffix("-base") || lower.contains("-base:") {
                return false
            }
            return true
        }
    }

    /// Pool filtered to models that fit comfortably in this Mac's RAM (falls back to all chat models if none are small enough).
    private var hardwareFittedChatPool: [OllamaModelInfo] {
        let all = chatCapableModels
        let limit = telemetry.hardwareTier.maxComfortableModelGB + 0.5
        let fitted = all.filter { $0.sizeGB <= limit }
        return fitted.isEmpty ? all : fitted
    }

    func routeBestLocalModel(
        for prompt: String,
        attachments: [ChatAttachment],
        imagePaths: [String],
        mode: ChatResponseMode
    ) -> (model: String, reason: String) {
        let pool = hardwareFittedChatPool
        guard !pool.isEmpty else {
            return (selectedChatModel, mode == .instant ? "Fast reply" : "Deep reasoning")
        }

        let tier = telemetry.hardwareTier

        func firstMatch(_ prefixes: [String]) -> String? {
            for pref in prefixes {
                if let hit = pool.first(where: { $0.name.lowercased().hasPrefix(pref) || $0.name.lowercased().contains(pref) }) {
                    return hit.name
                }
            }
            return nil
        }

        let lower = prompt.lowercased()
        let hasImages = !imagePaths.isEmpty || attachments.contains { $0.kind == .image }
        let hasCodeFiles = attachments.contains { $0.kind == .code }
        let hasPDF = attachments.contains { $0.kind == .pdf }

        // 1. Vision / Photo / Screenshot Analysis (hardware-tiered)
        if hasImages {
            let visionPrefs: [String] = tier == .compact
                ? ["qwen2.5vl:3b", "gemma3:4b", "moondream", "minicpm-v", "qwen2.5vl", "gemma3", "llama3.2-vision", "llava"]
                : ["qwen2.5vl:7b", "qwen2.5vl", "qwen2-vl", "gemma3:27b", "gemma3:12b", "gemma3:4b", "gemma3", "llama3.2-vision", "llava", "minicpm-v"]
            if let v = firstMatch(visionPrefs) {
                return (v, "Vision")
            }
        }

        let executionHints = [
            "search the web", "look up", "latest ", "current ", "today's", "news ",
            "run ", "execute", "benchmark", "my files", "in my workspace", "open file",
            "read file", "create a file", "write a file", "terminal", "shell", "folder"
        ]
        let needsExecution = executionHints.contains { lower.contains($0) }

        let codingHints = [
            "code", "swift", "python", "javascript", "typescript", "html", "css", "sql",
            "rust", "react", "function", "script", "bug", "debug", "refactor", "compile",
            "algorithm", "regex", "api", "json", "bash", "zsh", "xcode", "git", "class ", "struct "
        ]
        let isCoding = hasCodeFiles || codingHints.contains { lower.contains($0) }

        let mathLogicHints = [
            "prove", "proof", "calculate", "equation", "formula", "integral", "derivative",
            "probability", "statistics", "compound interest", "finance", "optimize",
            "analyze", "compare", "trade-off", "architecture", "step by step", "strategy", "matrix"
        ]
        let isMathOrAnalysis = hasPDF || mathLogicHints.contains { lower.contains($0) }

        let writingHints = [
            "write ", "draft ", "essay", "email", "letter", "story", "poem", "itinerary",
            "plan a ", "trip", "brainstorm", "summarize", "rewrite", "tone", "caption", "blog"
        ]
        let isWriting = writingHints.contains { lower.contains($0) }

        // Compact 8 GB MacBook routing (2–4 GB RAM models prioritized for smooth zero-swap speed)
        if tier == .compact {
            switch mode {
            case .instant:
                if isCoding {
                    let m = firstMatch(["qwen2.5-coder:3b", "qwen2.5-coder", "qwen3:4b", "llama3.2:3b", "phi4-mini"]) ?? pool[0].name
                    return (m, "Fast code")
                }
                if isWriting {
                    let m = firstMatch(["gemma3:4b", "llama3.2:3b", "qwen3:4b", "phi4-mini"]) ?? pool[0].name
                    return (m, "Writing & ideas")
                }
                if isMathOrAnalysis {
                    let m = firstMatch(["qwen3:4b", "phi4-mini", "deepseek-r1:1.5b", "llama3.2:3b"]) ?? pool[0].name
                    return (m, "Quick analysis")
                }
                let m = firstMatch(["llama3.2:3b", "qwen3:4b", "gemma3:4b", "phi4-mini", "qwen2.5"]) ?? pool[0].name
                return (m, "Fast reply")

            case .highReasoning:
                if needsExecution {
                    let m = firstMatch(["qwen3:4b", "qwen2.5-coder:3b", "llama3.2:3b", "phi4-mini"]) ?? pool[0].name
                    return (m, "Reasoning & tools")
                }
                if isCoding {
                    let m = firstMatch(["qwen3:4b", "qwen2.5-coder:3b", "phi4-mini", "deepseek-r1:1.5b"]) ?? pool[0].name
                    return (m, "Deep code")
                }
                if isMathOrAnalysis {
                    let m = firstMatch(["qwen3:4b", "deepseek-r1:1.5b", "phi4-mini", "gemma3:4b"]) ?? pool[0].name
                    return (m, "Deep analysis")
                }
                if isWriting {
                    let m = firstMatch(["gemma3:4b", "qwen3:4b", "llama3.2:3b"]) ?? pool[0].name
                    return (m, "Deep writing")
                }
                let m = firstMatch(["qwen3:4b", "deepseek-r1:1.5b", "phi4-mini", "gemma3:4b", "llama3.2:3b"]) ?? pool[0].name
                return (m, "Deep reasoning")
            }
        }

        // 16 GB / 24 GB / 48 GB+ routing (with compact fallbacks if user only installed light models)
        switch mode {
        case .instant:
            if isCoding {
                let m = firstMatch(["qwen2.5-coder:7b", "qwen2.5-coder:3b", "qwen2.5-coder", "deepseek-coder", "codellama", "qwen3:8b", "qwen3:4b", "llama3.1:8b", "gemma3:12b"]) ?? pool[0].name
                return (m, "Fast code")
            }
            if isWriting {
                let m = firstMatch(["gemma3:12b", "gemma3:4b", "gemma3", "llama3.1:8b", "llama3.2:3b", "llama3.2", "qwen3:8b", "qwen3:4b"]) ?? pool[0].name
                return (m, "Writing & ideas")
            }
            if isMathOrAnalysis {
                let m = firstMatch(["qwen3:8b", "qwen3:4b", "llama3.1:8b", "gemma3:12b", "qwen3:14b", "phi4-mini"]) ?? pool[0].name
                return (m, "Quick analysis")
            }
            let m = firstMatch(["llama3.1:8b", "llama3.2:3b", "llama3.2", "qwen3:8b", "qwen3:4b", "gemma3:12b", "gemma3:4b", "qwen2.5"]) ?? pool[0].name
            return (m, "Fast reply")

        case .highReasoning:
            if needsExecution {
                let m = firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen3:4b", "qwen3", "qwen2.5-coder:7b", "qwen2.5-coder:3b", "llama3.1:8b", "llama3.2:3b"]) ?? pool[0].name
                return (m, "Reasoning & tools")
            }
            if isCoding {
                let m = firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen2.5-coder:7b", "qwen3:4b", "qwen2.5-coder:3b", "deepseek-r1:8b", "gemma3:12b"]) ?? pool[0].name
                return (m, "Deep code")
            }
            if isMathOrAnalysis {
                let m = firstMatch(["qwen3:32b", "qwen3:14b", "deepseek-r1:8b", "deepseek-r1", "qwen3:8b", "qwen3:4b", "gemma3:12b", "phi4-mini"]) ?? pool[0].name
                return (m, "Deep analysis")
            }
            if isWriting {
                let m = firstMatch(["gemma3:27b", "qwen3:32b", "qwen3:14b", "gemma3:12b", "qwen3:8b", "gemma3:4b", "qwen3:4b", "llama3.1:8b"]) ?? pool[0].name
                return (m, "Deep writing")
            }
            let m = firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "deepseek-r1:8b", "gemma3:27b", "gemma3:12b", "qwen3:4b", "llama3.1:8b", "llama3.2:3b"]) ?? pool[0].name
            return (m, "Deep reasoning")
        }
    }

    /// Silently chooses the strongest hardware-fitted local model for Studio (Team or Solo).
    func routeBestStudioModel(for prompt: String, inspoPaths: [String], mode: CodexExecutionMode) -> String {
        let pool = hardwareFittedChatPool
        guard !pool.isEmpty else { return codexModelName }

        func firstMatch(_ prefixes: [String]) -> String? {
            for pref in prefixes {
                if let hit = pool.first(where: { $0.name.lowercased().hasPrefix(pref) || $0.name.lowercased().contains(pref) }) {
                    return hit.name
                }
            }
            return nil
        }

        let lower = prompt.lowercased()
        let isCoding = ["code", "swift", "python", "html", "css", "js", "ts", "react", "script", "bug", "debug", "refactor", "app", "website", "benchmark", "api"].contains { lower.contains($0) }
        let isDesignOrCreative = !inspoPaths.isEmpty || ["design", "layout", "ui", "editorial", "brand", "aesthetic", "poster", "report", "visual", "moodboard", "inspo"].contains { lower.contains($0) }

        if telemetry.hardwareTier == .compact {
            if isCoding {
                return firstMatch(["qwen3:4b", "qwen2.5-coder:3b", "phi4-mini", "llama3.2:3b"]) ?? pool[0].name
            }
            if isDesignOrCreative {
                return firstMatch(["qwen3:4b", "gemma3:4b", "llama3.2:3b"]) ?? pool[0].name
            }
            return firstMatch(["qwen3:4b", "llama3.2:3b", "gemma3:4b", "phi4-mini"]) ?? pool[0].name
        }

        if mode == .team {
            return firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen3:4b", "qwen3", "qwen2.5-coder:7b", "llama3.1:8b", "gemma3:12b"]) ?? pool[0].name
        }
        if isCoding {
            return firstMatch(["qwen3:32b", "qwen3:14b", "qwen2.5-coder:7b", "qwen3:8b", "qwen3:4b", "qwen2.5-coder:3b", "qwen3", "llama3.1:8b"]) ?? pool[0].name
        }
        if isDesignOrCreative {
            return firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "gemma3:27b", "gemma3:12b", "gemma3:4b", "qwen3:4b", "llama3.1:8b"]) ?? pool[0].name
        }
        return firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen3:4b", "llama3.1:8b", "gemma3:12b", "llama3.2:3b"]) ?? pool[0].name
    }

    /// Silently chooses the best local image engine for the prompt & inspo references.
    func routeBestImageModel(for prompt: String, refPaths: [String], refMode: ImageReferenceMode) -> (modelId: String, guidance: Double, steps: Int) {
        let installedIds = Set(imageModels.filter(\.installed).map(\.id))
        let lower = prompt.lowercased()

        // Multi-image inspo conditioning always uses FLUX.2 Klein Edit for native visual reference attention
        if !refPaths.isEmpty && refMode == .inspo {
            return ("flux2-klein-4b", 1.0, imageSteps)
        }

        // Typography / signage / poster / ultra-photoreal text prompts benefit from Z-Image Turbo when installed
        let wantsTypographyOrPhoto = ["typography", "text ", "word ", "sign", "poster", "logo", "label", "magazine cover", "book cover", "billboard", "lettering", "photorealistic", "portrait photo"].contains { lower.contains($0) }
        if wantsTypographyOrPhoto && installedIds.contains("z-image-turbo-4bit") {
            let tunedSteps = imageSteps <= 4 ? 6 : imageSteps
            return ("z-image-turbo-4bit", 0.0, tunedSteps)
        }

        if installedIds.contains("flux2-klein-4b") {
            return ("flux2-klein-4b", 1.0, imageSteps)
        }
        if let firstInstalled = imageModels.first(where: \.installed) {
            return (firstInstalled.id, firstInstalled.defaultGuidance ?? 1.0, imageSteps)
        }
        return ("flux2-klein-4b", 1.0, imageSteps)
    }

    /// Silently chooses the best local video engine (image-to-video when a starting frame is set, otherwise best installed T2V).
    func routeBestVideoModel(for prompt: String, startFramePath: String?) -> String {
        if let frame = startFramePath, !frame.isEmpty, FileManager.default.fileExists(atPath: frame) {
            return "ltx-video-2b"
        }
        let synthInstalled = videoModels.filter { !($0.supportsOutpaint ?? false) && $0.installed }
        if synthInstalled.contains(where: { $0.id == "wan2.1-t2v-1.3b" }) {
            return "wan2.1-t2v-1.3b"
        }
        if let first = synthInstalled.first {
            return first.id
        }
        return "wan2.1-t2v-1.3b"
    }

    /// Silently chooses the best hardware-fitted local tool-using model for a Helper run.
    func routeBestHelperModel(for goal: String, agent: AgentProfile) -> String {
        let pool = hardwareFittedChatPool
        guard !pool.isEmpty else { return selectedChatModel }

        func firstMatch(_ prefixes: [String]) -> String? {
            for pref in prefixes {
                if let hit = pool.first(where: { $0.name.lowercased().hasPrefix(pref) || $0.name.lowercased().contains(pref) }) {
                    return hit.name
                }
            }
            return nil
        }

        let lower = (goal + " " + agent.role).lowercased()
        if telemetry.hardwareTier == .compact {
            if lower.contains("code") || lower.contains("script") || lower.contains("architect") || lower.contains("python") || lower.contains("swift") {
                return firstMatch(["qwen3:4b", "qwen2.5-coder:3b", "phi4-mini", "llama3.2:3b"]) ?? pool[0].name
            }
            return firstMatch(["qwen3:4b", "llama3.2:3b", "gemma3:4b", "phi4-mini"]) ?? pool[0].name
        }
        if lower.contains("code") || lower.contains("script") || lower.contains("architect") || lower.contains("python") || lower.contains("swift") {
            return firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen2.5-coder:7b", "qwen3:4b", "qwen2.5-coder:3b", "llama3.1:8b"]) ?? pool[0].name
        }
        return firstMatch(["qwen3:32b", "qwen3:14b", "qwen3:8b", "qwen3:4b", "llama3.1:8b", "gemma3:12b", "llama3.2:3b"]) ?? pool[0].name
    }

    /// Determines whether the user explicitly asked for tables/diagrams/visuals or accepted a previous "Do you need further explanation?" offer.
    private func detectWantsDeepVisuals(prompt: String, previousAssistantOfferedDeepDive: Bool) -> Bool {
        let lower = prompt.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        let explicitVisualKeywords = [
            "table", "diagram", "mermaid", "chart", "graph", "flowchart",
            "visual", "visualize", "interactive", "calculator", "timer",
            "dashboard", "widget", "simulator", "timeline", "deep dive",
            "go deeper", "explain further", "full breakdown", "detailed breakdown",
            "show me a", "build a quiet", "build a ", "create a tool", "compare in a table"
        ]
        if explicitVisualKeywords.contains(where: { lower.contains($0) }) {
            return true
        }

        if previousAssistantOfferedDeepDive {
            let clean = lower.trimmingCharacters(in: CharacterSet.punctuationCharacters.union(.whitespacesAndNewlines))
            let followUpTriggers = [
                "yes", "yeah", "yep", "yup", "sure", "please", "ok", "okay",
                "yes please", "more", "tell me more", "go ahead", "continue",
                "more detail", "more details", "explain more", "break it down",
                "elaborate", "further", "show more", "go on"
            ]
            if followUpTriggers.contains(clean) || followUpTriggers.contains(where: { lower.hasPrefix($0 + " ") || lower.hasPrefix($0 + ",") }) {
                return true
            }
        }

        return false
    }

    private static let progressiveConversationalDirective = """
    PROGRESSIVE CONVERSATIONAL STYLE (SABLE):
    Keep this first reply calm, human, clear, and easy to digest — NEVER dump everything at once:
    1. Walk through the essentials conversationally (e.g. "Okay, here's how you build/do it…" with 3–5 concise numbered steps or short bullets and light **bold** highlights).
    2. Do NOT emit Markdown tables, ` ```mermaid ` diagrams, `> [!CALLOUT]` boxes, or ` ```sable-ui ` interactive HTML displays on this turn.
    3. Keep it focused and practical so the user isn't overwhelmed.
    4. End with one brief, friendly question offering to go deeper — for example: "Do you need further explanation? I can break this down with a table, diagram, or interactive view if you'd like."
    5. If the user explicitly asked to open an existing local file, you may still emit `[[OPEN_FILE:/absolute/path/to/file]]`.
    """

    private static let autonomousDisplayDirective = """
    DEEP EXPLANATION & VISUAL PRESENTATION ENGINE (SABLE):
    The user asked to go deeper or requested a visual/interactive view. Now bring out Sable's full editorial richness:
    1. **Editorial Clarity**: Use crisp headings (`##`, `###`), **bold** key phrases, numbered steps, and decorated callout boxes (`> [!IMPORTANT]`, `> [!TIP]`, `> [!NOTE]`, `> [!WARNING]`) for takeaways.
    2. **Tables**: Whenever comparing items, plans, choices, pros/cons, schedules, or numbers, emit a clean Markdown table.
    3. **Diagrams (` ```mermaid `)**: Whenever explaining a process, timeline, architecture, or relationship, include a clean ` ```mermaid ` diagram (quote labels containing parentheses or brackets).
    4. **Custom Coded Displays (` ```sable-ui Title Here `)**: Whenever an interactive visualization, calculator, chart, timeline, timer, visual card layout, or dashboard shines best, code it inside a self-contained ` ```sable-ui Short Title ` fenced block using warm light-mode Wood-on-White-Concrete HTML/CSS/JS (background `#FAF8F4`, concrete surface `#F1EDE6`, borders `rgba(35,31,27,0.10)`, espresso ink `#231F1B`, honeyed oak accent `#9E734B`, eucalyptus sage `#557C64`). Keep all CSS, SVG, and JavaScript 100% inline and self-contained — NEVER import external CDN scripts or stylesheets so displays work offline on every Mac. Do NOT explain the HTML code; Sable renders it live automatically!
    5. **Open Local Files**: To open an existing local file in Sable's native PDF/Image/Document Viewer, emit a line `[[OPEN_FILE:/absolute/path/to/file]]`.
    """

    private func detectExistingLocalFileURLs(in text: String) -> [URL] {
        // Match ~/... or /Users/... paths cleanly
        let pattern = #"(?:~|/Users)/[^\s"'`<>|]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        var urls: [URL] = []
        for match in regex.matches(in: text, range: range) {
            guard let r = Range(match.range, in: text) else { continue }
            var raw = String(text[r])
            while let last = raw.last, [".", ",", ";", ")", "]", "?", "!"].contains(last) {
                raw.removeLast()
            }
            let expanded = (raw as NSString).expandingTildeInPath
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: expanded, isDirectory: &isDir), !isDir.boolValue {
                urls.append(URL(fileURLWithPath: expanded))
            }
        }
        return urls
    }

    private func autoProcessResponseVisuals(_ content: String) {
        let lines = content.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var i = 0
        var latestAutoOpen: CanvasArtifact? = nil

        while i < lines.count {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("[[OPEN_FILE:") && trimmed.hasSuffix("]]") {
                let rawPath = String(trimmed.dropFirst(12).dropLast(2)).trimmingCharacters(in: .whitespaces)
                let expanded = (rawPath as NSString).expandingTildeInPath
                if FileManager.default.fileExists(atPath: expanded) {
                    openLocalFileInViewer(path: expanded)
                }
                i += 1
                continue
            }

            if trimmed.hasPrefix("```") {
                let meta = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                let parts = meta.split(separator: " ", maxSplits: 1)
                let lang = (parts.first.map(String.init) ?? "").lowercased()
                let title = parts.count > 1 ? String(parts[1]).trimmingCharacters(in: .whitespaces) : ""
                i += 1
                var bodyLines: [String] = []
                while i < lines.count && !lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    bodyLines.append(lines[i])
                    i += 1
                }
                if i < lines.count { i += 1 }
                let body = bodyLines.joined(separator: "\n")

                if lang == "sable-ui" || lang == "kora-ui" || lang == "widget" || lang == "ui" || (lang == "html" && body.count > 120) {
                    let art = CanvasArtifact(
                        title: title.isEmpty ? "Custom Interactive Display" : title,
                        subtitle: "Autonomous Generative UI",
                        kind: .html,
                        content: body,
                        language: "html"
                    )
                    if !canvasArtifacts.contains(where: { $0.content == body }) {
                        canvasArtifacts.insert(art, at: 0)
                    }
                    latestAutoOpen = art
                } else if lang == "svg" && body.count > 60 {
                    let art = CanvasArtifact(
                        title: title.isEmpty ? "Vector Graphic" : title,
                        subtitle: "Autonomous SVG",
                        kind: .svg,
                        content: body,
                        language: "svg"
                    )
                    if !canvasArtifacts.contains(where: { $0.content == body }) {
                        canvasArtifacts.insert(art, at: 0)
                    }
                } else if (lang == "mermaid" || lang == "diagram") && !body.isEmpty {
                    let art = CanvasArtifact(
                        title: title.isEmpty ? "Architecture Diagram" : title,
                        subtitle: "Mermaid Vector Canvas",
                        kind: .mermaid,
                        content: body,
                        language: "mermaid"
                    )
                    if !canvasArtifacts.contains(where: { $0.content == body }) {
                        canvasArtifacts.insert(art, at: 0)
                    }
                }
                continue
            }
            i += 1
        }

        if canvasArtifacts.count > 18 {
            canvasArtifacts = Array(canvasArtifacts.prefix(18))
        }
        // Automatically glide open the Canvas Viewer when the AI autonomously coded a rich custom interactive display!
        if let autoArt = latestAutoOpen {
            openArtifact(autoArt)
        }
    }

    // MARK: - Image Studio Actions
    func addImageStudioInspo(urls: [URL]) {
        let paths = VisionInspoService.collectImagePaths(from: urls)
        addImageStudioInspoPaths(paths)
    }

    func addImageStudioInspoPaths(_ paths: [String]) {
        guard !paths.isEmpty else { return }
        var added = 0
        for p in paths where !referenceImagePaths.contains(p) {
            referenceImagePaths.append(p)
            added += 1
        }
        if added > 0 {
            notify("Added \(added) inspo image\(added == 1 ? "" : "s") (\(referenceImagePaths.count) total)")
        }
    }

    func pasteImageStudioInspo() {
        let pasted = VisionInspoService.importImagesFromPasteboard()
        if pasted.isEmpty {
            notify("No image found in clipboard")
        } else {
            addImageStudioInspoPaths(pasted)
        }
    }

    func removeImageStudioInspo(_ path: String) {
        referenceImagePaths.removeAll { $0 == path }
    }

    func clearImageStudioInspo() {
        referenceImagePaths.removeAll()
    }

    func skipImageCooldown() {
        skipCooldownRequested = true
        imageCooldownSeconds = 0
    }

    func cancelImageGeneration() {
        skipCooldownRequested = false
        imageCooldownSeconds = 0
        imageTask?.cancel()
        imageTask = nil
        isGeneratingImage = false
        imageProgress = 0
        imagePhaseText = "Cancelled"
        imageDetailStatus = ""
        Task {
            await MediaEngineClient.shared.cancelImage()
        }
        notify("Stopped image generation")
    }

    func generateImage() {
        let prompt = imagePrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isGeneratingImage else { return }

        telemetry = SystemTelemetry.snapshot()
        isGeneratingImage = true
        skipCooldownRequested = false
        imageCooldownSeconds = 0
        imageProgress = 0.03
        imagePhaseText = referenceImagePaths.isEmpty
            ? "Preparing Apple Silicon image studio…"
            : "Preparing \(referenceImagePaths.count) inspo image(s)…"

        let memRatio = telemetry.totalMemoryGB > 0 ? (telemetry.usedMemoryGB / telemetry.totalMemoryGB) : 0
        switch telemetry.thermalState {
        case "CRITICAL":
            imageDetailStatus = "Your Mac is very hot — taking a brief thermal breather so the GPU stays responsive"
        case "ELEVATED":
            imageDetailStatus = "Your Mac is running hot from consecutive renders — pacing GPU heat cleanly"
        case "WARM":
            imageDetailStatus = memRatio > 0.82
                ? "Mac is warm · clearing unified memory before rendering"
                : "Running privately on Apple Silicon (Mac is warm)"
        default:
            imageDetailStatus = memRatio > 0.82
                ? "Clearing unified memory (\(Int(memRatio * 100))% used) for clean back-to-back rendering"
                : "Running privately on Apple Silicon"
        }

        let seedVal = Int(imageSeedText.trimmingCharacters(in: .whitespaces))
        let refPaths = referenceImagePaths.filter { FileManager.default.fileExists(atPath: $0) }
        let refMode = imageReferenceMode
        let routed = routeBestImageModel(for: prompt, refPaths: refPaths, refMode: refMode)
        selectedImageModelId = routed.modelId
        let modelId = routed.modelId
        let w = imageWidth
        let h = imageHeight
        let steps = routed.steps
        let guidance = routed.guidance
        let useVisionInspo = imageUseVisionInspo
        let refStrength = referenceImageStrength
        let modelsSnapshot = ollamaModels
        let justRenderedRecently = lastImageFinishedAt.map { Date().timeIntervalSince($0) < 35 } ?? false

        imageTask?.cancel()
        imageTask = Task {
            defer {
                self.isGeneratingImage = false
                self.imageCooldownSeconds = 0
                self.skipCooldownRequested = false
                self.imageTask = nil
            }

            // Brief transparent thermal cooldown ONLY when back-to-back renders push the Mac into hot thermal states
            let snap = SystemTelemetry.snapshot()
            self.telemetry = snap
            if justRenderedRecently && (snap.thermalState == "ELEVATED" || snap.thermalState == "CRITICAL") {
                let waitSecs = snap.thermalState == "CRITICAL" ? 6 : 4
                for remaining in stride(from: waitSecs, through: 1, by: -1) {
                    if Task.isCancelled || self.skipCooldownRequested { break }
                    self.imageCooldownSeconds = remaining
                    self.imageProgress = 0.02
                    self.imagePhaseText = "Cooling Apple Silicon GPU (\(remaining)s)…"
                    self.imageDetailStatus = snap.thermalState == "CRITICAL"
                        ? "Your Mac is very hot after back-to-back renders — brief cooldown prevents stalls"
                        : "Your Mac is hot after consecutive renders — short breather keeps renders fast"
                    try? await Task.sleep(for: .seconds(1))
                }
                self.imageCooldownSeconds = 0
                if Task.isCancelled { return }
            }

            var effectivePrompt = prompt

            // Optional Vision Inspo Style Fusion: study unlimited inspo images locally while keeping user's prompt dominant
            if !refPaths.isEmpty && refMode == .inspo && useVisionInspo && ollamaOnline {
                imageProgress = 0.05
                imagePhaseText = "Studying \(refPaths.count) inspo image(s) for style & palette…"
                if let styleCue = await VisionInspoService.distillStyleForImageGen(
                    imagePaths: refPaths,
                    userPrompt: prompt,
                    ollamaModels: modelsSnapshot
                ) {
                    effectivePrompt = "\(prompt). Visual style inspired by reference moodboard: \(styleCue)"
                }
                if Task.isCancelled { return }
            }

            // Quick unified memory handoff: free any loaded Ollama LLM before MLX diffusion (2.5s bounded timeout)
            if ollamaOnline {
                imagePhaseText = "Clearing unified memory for Apple Silicon diffusion…"
                await OllamaClient.shared.unloadAllModels()
            }
            if Task.isCancelled { return }

            let online = await MediaEngineClient.shared.ensureRunning()
            mediaEngineOnline = online
            guard online else {
                imagePhaseText = "Media engine offline."
                imageDetailStatus = "Could not connect to the local Apple Silicon engine."
                notify("Could not start local MLX media engine.")
                return
            }

            do {
                let res = try await MediaEngineClient.shared.generateImage(
                    modelId: modelId,
                    prompt: effectivePrompt,
                    width: w,
                    height: h,
                    steps: steps,
                    guidance: guidance,
                    seed: seedVal,
                    imagePaths: refPaths,
                    imageStrength: refStrength,
                    referenceMode: refMode.rawValue
                ) { ev in
                    await MainActor.run {
                        self.imageProgress = ev.progress
                        self.imagePhaseText = ev.message
                        let liveSnap = SystemTelemetry.snapshot()
                        self.telemetry = liveSnap
                        if ev.phase == "waiting" {
                            self.imageDetailStatus = "Previous GPU render is finishing its memory cleanup — starting automatically"
                        } else if ev.phase == "memory" {
                            self.imageDetailStatus = "Reclaiming Apple Silicon GPU memory for stable back-to-back renders"
                        } else if liveSnap.thermalState == "ELEVATED" || liveSnap.thermalState == "CRITICAL" {
                            self.imageDetailStatus = "Mac is running hot — Apple Silicon is throttling slightly while rendering"
                        } else {
                            self.imageDetailStatus = "Running privately on Apple Silicon"
                        }
                    }
                }

                if Task.isCancelled { return }

                let item = GeneratedImageItem(
                    prompt: prompt,
                    modelId: res.modelId,
                    filePath: res.path,
                    width: res.width,
                    height: res.height,
                    steps: res.steps,
                    seed: res.seed,
                    durationSec: res.durationSec
                )
                generatedImages.insert(item, at: 0)
                loadedImageModel = res.modelId
                lastImageFinishedAt = Date()
                // Unlock Imagine UI immediately BEFORE revealing the new image or refreshing disk cache metadata!
                isGeneratingImage = false
                selectedImageId = item.id
                imageDetailStatus = ""
                persistVault()

                let refSummary = refPaths.isEmpty ? "" : " from \(refPaths.count) inspo"
                notify("Created \(res.width)×\(res.height)\(refSummary) in \(String(format: "%.1fs", res.durationSec))")

                // Refresh HF cache inventory asynchronously without ever blocking the next back-to-back render
                Task { [weak self] in
                    await self?.refreshMediaModels()
                }
            } catch is CancellationError {
                imagePhaseText = "Cancelled"
                imageDetailStatus = ""
            } catch {
                if !Task.isCancelled {
                    notify("Image error: \(error.localizedDescription)")
                    imagePhaseText = error.localizedDescription
                    imageDetailStatus = ""
                }
            }
        }
    }

    func sendImageToVideoLab(_ item: GeneratedImageItem) {
        videoReferenceImagePath = item.filePath
        videoPrompt = item.prompt
        selectedVideoModelId = "ltx-video-2b"
        withAnimation(KORATheme.springFluid) {
            activeStudio = .video
        }
        notify("Loaded image into Motion as starting frame")
    }

    // MARK: - Video Lab Actions
    func generateVideo() {
        let prompt = videoPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isGeneratingVideo else { return }

        isGeneratingVideo = true
        videoProgress = 0.02
        videoPhaseText = "Preparing Apple Silicon motion studio…"

        let seedVal = Int(videoSeedText.trimmingCharacters(in: .whitespaces))
        let refImg = videoReferenceImagePath
        let modelId = routeBestVideoModel(for: prompt, startFramePath: refImg)
        selectedVideoModelId = modelId
        let neg = videoNegativePrompt
        let w = videoWidth
        let h = videoHeight
        let frames = videoFrames
        let steps = videoSteps
        let guidance = videoGuidance

        Task {
            await OllamaClient.shared.unloadAllModels()

            let online = await MediaEngineClient.shared.ensureRunning()
            mediaEngineOnline = online
            guard online else {
                isGeneratingVideo = false
                notify("Media engine offline.")
                return
            }

            do {
                let res = try await MediaEngineClient.shared.generateVideo(
                    modelId: modelId,
                    prompt: prompt,
                    negativePrompt: neg,
                    width: w,
                    height: h,
                    numFrames: frames,
                    steps: steps,
                    guidance: guidance,
                    seed: seedVal,
                    imagePath: refImg
                ) { ev in
                    await MainActor.run {
                        self.videoProgress = ev.progress
                        self.videoPhaseText = ev.message
                    }
                }

                let item = GeneratedVideoItem(
                    prompt: prompt,
                    modelId: res.modelId,
                    filePath: res.path,
                    thumbnailPath: res.thumbnailPath,
                    width: res.width,
                    height: res.height,
                    numFrames: res.numFrames,
                    fps: res.fps,
                    steps: res.steps,
                    seed: res.seed,
                    durationSec: res.durationSec
                )
                generatedVideos.insert(item, at: 0)
                selectedVideoId = item.id
                loadedVideoModel = res.modelId
                persistVault()
                await refreshMediaModels()
                notify("Rendered \(res.numFrames)-frame MP4 in \(String(format: "%.1fs", res.durationSec))")
            } catch {
                notify("Video render error: \(error.localizedDescription)")
                videoPhaseText = error.localizedDescription
            }

            isGeneratingVideo = false
        }
    }

    // MARK: - AI Video Outpainting (Wan 2.1 VACE 1.3B) Actions
    func selectOutpaintSource(path: String) {
        outpaintSourcePath = path
        selectedVideoId = nil
        Task {
            let online = await MediaEngineClient.shared.ensureRunning()
            mediaEngineOnline = online
            guard online else {
                notify("Media engine offline — unable to inspect video.")
                return
            }
            do {
                let info = try await MediaEngineClient.shared.probeVideo(path: path)
                outpaintProbe = info
                // Automatically suggest a smart expansion if vertical vs widescreen
                if info.height > info.width {
                    applyOutpaintPreset(.widescreen16x9)
                } else {
                    applyOutpaintPreset(.anamorphic21x9)
                }
                notify("Loaded \(info.width)×\(info.height) clip (\(String(format: "%.1fs", info.durationSec)))")
            } catch {
                notify("Could not read video: \(error.localizedDescription)")
            }
        }
    }

    func sendClipToOutpaint(_ item: GeneratedVideoItem) {
        withAnimation(KORATheme.springFluid) {
            videoLabMode = .outpaint
        }
        if outpaintPrompt.isEmpty {
            outpaintPrompt = item.prompt
        }
        selectOutpaintSource(path: item.filePath)
    }

    func applyOutpaintPreset(_ preset: OutpaintAspectPreset) {
        let srcW = Double(outpaintProbe?.width ?? 480)
        let srcH = Double(outpaintProbe?.height ?? 320)
        let srcAspect = srcW / max(1.0, srcH)

        func setTargetAspect(_ target: Double) {
            if target > srcAspect + 0.02 {
                // Expand horizontally (Left + Right)
                let neededTotalW = target / srcAspect
                let side = min(1.0, max(0.05, (neededTotalW - 1.0) / 2.0))
                outpaintExpandLeft = (side * 20).rounded() / 20
                outpaintExpandRight = (side * 20).rounded() / 20
                outpaintExpandTop = 0.0
                outpaintExpandBottom = 0.0
            } else if target < srcAspect - 0.02 {
                // Expand vertically (Top + Bottom)
                let neededTotalH = srcAspect / target
                let side = min(1.0, max(0.05, (neededTotalH - 1.0) / 2.0))
                outpaintExpandLeft = 0.0
                outpaintExpandRight = 0.0
                outpaintExpandTop = (side * 20).rounded() / 20
                outpaintExpandBottom = (side * 20).rounded() / 20
            } else {
                // Already at target aspect — gently zoom out uniformly
                outpaintExpandLeft = 0.20
                outpaintExpandRight = 0.20
                outpaintExpandTop = 0.20
                outpaintExpandBottom = 0.20
            }
        }

        switch preset {
        case .widescreen16x9: setTargetAspect(16.0 / 9.0)
        case .anamorphic21x9: setTargetAspect(21.0 / 9.0)
        case .vertical9x16:   setTargetAspect(9.0 / 16.0)
        case .editorial4x3:   setTargetAspect(4.0 / 3.0)
        case .expandAll:
            outpaintExpandLeft = 0.25
            outpaintExpandRight = 0.25
            outpaintExpandTop = 0.25
            outpaintExpandBottom = 0.25
        }
    }

    func cancelVideoOutpaint() {
        guard isGeneratingVideo else { return }
        isCancellingOutpaint = true
        videoPhaseText = "Finishing current chunk & saving rendered footage…"
        Task {
            await MediaEngineClient.shared.cancelOutpaint()
        }
    }

    func runVideoOutpaint() {
        guard let sourcePath = outpaintSourcePath, !isGeneratingVideo else { return }

        isGeneratingVideo = true
        isCancellingOutpaint = false
        videoProgress = 0.01
        videoPhaseText = "Preparing full-video expansion on Apple Silicon…"

        let prompt = outpaintPrompt
        let neg = videoNegativePrompt
        let el = outpaintExpandLeft
        let er = outpaintExpandRight
        let et = outpaintExpandTop
        let eb = outpaintExpandBottom
        let fullVid = outpaintFullVideo
        let maxSec: Double? = fullVid ? nil : outpaintTestSeconds
        let fps = outpaintTargetFPS
        let chunkF = outpaintChunkFrames
        let maxDim = outpaintMaxLongEdge
        let steps = outpaintSteps
        let guidance = outpaintGuidance
        let feather = outpaintFeatherPx
        let preserveOrig = outpaintPreserveOriginal
        let keepAudio = outpaintPreserveAudio
        let seedVal = Int(outpaintSeedText.trimmingCharacters(in: .whitespaces))

        Task {
            await OllamaClient.shared.unloadAllModels()

            let online = await MediaEngineClient.shared.ensureRunning()
            mediaEngineOnline = online
            guard online else {
                isGeneratingVideo = false
                notify("Media engine offline.")
                return
            }

            do {
                let res = try await MediaEngineClient.shared.outpaintVideo(
                    sourceVideoPath: sourcePath,
                    prompt: prompt,
                    negativePrompt: neg,
                    expandLeft: el,
                    expandRight: er,
                    expandTop: et,
                    expandBottom: eb,
                    fullVideo: fullVid,
                    maxSeconds: maxSec,
                    targetFPS: fps,
                    chunkFrames: chunkF,
                    maxLongEdge: maxDim,
                    steps: steps,
                    guidance: guidance,
                    featherPx: feather,
                    preserveOriginal: preserveOrig,
                    preserveAudio: keepAudio,
                    seed: seedVal
                ) { ev in
                    await MainActor.run {
                        self.videoProgress = ev.progress
                        self.videoPhaseText = ev.message
                    }
                }

                let labelPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "Outpainted \(URL(fileURLWithPath: sourcePath).lastPathComponent)"
                    : prompt
                let item = GeneratedVideoItem(
                    prompt: labelPrompt,
                    modelId: res.modelId,
                    filePath: res.path,
                    thumbnailPath: res.thumbnailPath,
                    width: res.width,
                    height: res.height,
                    numFrames: res.numFrames,
                    fps: res.fps,
                    steps: res.steps,
                    seed: res.seed,
                    durationSec: res.durationSec,
                    sourceVideoPath: sourcePath
                )
                generatedVideos.insert(item, at: 0)
                selectedVideoId = item.id
                loadedVideoModel = res.modelId
                persistVault()
                await refreshMediaModels()
                let clipDur = Double(res.numFrames) / Double(max(1, res.fps))
                notify("Outpainted \(String(format: "%.1fs", clipDur)) video (\(res.width)×\(res.height))")
            } catch {
                notify("Video outpaint error: \(error.localizedDescription)")
                videoPhaseText = error.localizedDescription
            }

            isGeneratingVideo = false
            isCancellingOutpaint = false
        }
    }

    // MARK: - Autonomous Agent Workbench Actions
    func stopAgent() {
        agentTask?.cancel()
        agentTask = nil
        isAgentRunning = false
    }

    func launchAgentRun() {
        let goal = agentGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty, !isAgentRunning, let agent = selectedAgent else { return }

        let run = AgentRun(agentId: agent.id, agentName: agent.name, goal: goal)
        agentRuns.insert(run, at: 0)
        activeRunId = run.id
        let runId = run.id
        agentGoalDraft = ""
        isAgentRunning = true
        persistVault()

        let initialResolvedModel = routeBestHelperModel(for: goal, agent: agent)

        agentTask = Task {
            if !ollamaOnline || ollamaModels.isEmpty {
                _ = await ensureOllamaConnected()
            }
            let resolvedModel = ollamaModels.contains(where: { $0.name == initialResolvedModel })
                ? initialResolvedModel
                : routeBestHelperModel(for: goal, agent: agent)

            let schemas = AgentRuntime.toolSchemas(for: agent.enabledTools)
            var thread: [[String: Any]] = [
                ["role": "system", "content": agent.systemPrompt + "\n\nWorkspace directory: \(agent.workspacePath)\nUse the provided tools step-by-step when needed, then deliver a clear final answer."],
                ["role": "user", "content": goal]
            ]

            let maxIterations = 8
            for iter in 1...maxIterations {
                if Task.isCancelled { break }
                let turnStart = Date()
                do {
                    var reqPayload: [String: Any] = [
                        "model": resolvedModel,
                        "messages": thread,
                        "stream": false
                    ]
                    if !schemas.isEmpty {
                        reqPayload["tools"] = schemas
                    }
                    let payloadData = try JSONSerialization.data(withJSONObject: reqPayload)
                    let resp = try await OllamaClient.shared.agentTurn(payloadData: payloadData)
                    let dt = Date().timeIntervalSince(turnStart)

                    if !resp.thinking.isEmpty {
                        appendAgentStep(
                            runId: runId,
                            step: AgentStep(kind: .thought, title: "REASONING · STEP \(iter)", body: resp.thinking, durationSec: dt)
                        )
                    }

                    if resp.toolCalls.isEmpty {
                        let finalBody = resp.content.isEmpty ? "(Completed with no additional text)" : resp.content
                        appendAgentStep(
                            runId: runId,
                            step: AgentStep(kind: .answer, title: "FINAL SYNTHESIS", body: finalBody, durationSec: dt)
                        )
                        markAgentRunComplete(runId: runId)
                        break
                    }

                    // Append assistant message with tool_calls for context continuity
                    var assistantObj: [String: Any] = ["role": "assistant", "content": resp.content]
                    var serializedCalls: [[String: Any]] = []
                    for tc in resp.toolCalls {
                        var argDict: [String: Any] = [:]
                        for (k, v) in tc.function.arguments {
                            argDict[k] = v.stringValue
                        }
                        serializedCalls.append([
                            "function": [
                                "name": tc.function.name,
                                "arguments": argDict
                            ]
                        ])
                    }
                    assistantObj["tool_calls"] = serializedCalls
                    thread.append(assistantObj)

                    for tc in resp.toolCalls {
                        if Task.isCancelled { break }
                        let argSummary = tc.function.arguments
                            .map { "\($0.key): \($0.value.stringValue)" }
                            .sorted()
                            .joined(separator: "\n")

                        appendAgentStep(
                            runId: runId,
                            step: AgentStep(
                                kind: .toolCall,
                                title: "INVOKE · \(tc.function.name.uppercased())",
                                body: argSummary.isEmpty ? "{}" : argSummary,
                                toolName: tc.function.name
                            )
                        )

                        let t0 = Date()
                        let out = await AgentRuntime.executeTool(
                            name: tc.function.name,
                            arguments: tc.function.arguments,
                            workspacePath: agent.workspacePath,
                            onGeneratedImage: { res, prompt in
                                await MainActor.run {
                                    let item = GeneratedImageItem(
                                        prompt: prompt,
                                        modelId: res.modelId,
                                        filePath: res.path,
                                        width: res.width,
                                        height: res.height,
                                        steps: res.steps,
                                        seed: res.seed,
                                        durationSec: res.durationSec
                                    )
                                    self.generatedImages.insert(item, at: 0)
                                    self.selectedImageId = item.id
                                    self.persistVault()
                                }
                            },
                            onGeneratedVideo: { res, prompt in
                                await MainActor.run {
                                    let item = GeneratedVideoItem(
                                        prompt: prompt,
                                        modelId: res.modelId,
                                        filePath: res.path,
                                        thumbnailPath: res.thumbnailPath,
                                        width: res.width,
                                        height: res.height,
                                        numFrames: res.numFrames,
                                        fps: res.fps,
                                        steps: res.steps,
                                        seed: res.seed,
                                        durationSec: res.durationSec
                                    )
                                    self.generatedVideos.insert(item, at: 0)
                                    self.selectedVideoId = item.id
                                    self.persistVault()
                                }
                            }
                        )
                        let toolDt = Date().timeIntervalSince(t0)

                        appendAgentStep(
                            runId: runId,
                            step: AgentStep(
                                kind: .toolResult,
                                title: "RESULT · \(tc.function.name.uppercased())",
                                body: out.text,
                                toolName: tc.function.name,
                                durationSec: toolDt,
                                mediaPath: out.mediaPath
                            )
                        )

                        thread.append([
                            "role": "tool",
                            "content": out.text
                        ])
                    }
                } catch {
                    appendAgentStep(
                        runId: runId,
                        step: AgentStep(kind: .error, title: "EXECUTION HALTED", body: error.localizedDescription)
                    )
                    break
                }
            }

            isAgentRunning = false
            persistVault()
        }
    }

    private func appendAgentStep(runId: UUID, step: AgentStep) {
        guard let idx = agentRuns.firstIndex(where: { $0.id == runId }) else { return }
        withAnimation(KORATheme.springFluid) {
            agentRuns[idx].steps.append(step)
        }
        persistVault()
    }

    private func markAgentRunComplete(runId: UUID) {
        guard let idx = agentRuns.firstIndex(where: { $0.id == runId }) else { return }
        agentRuns[idx].isCompleted = true
        persistVault()
    }

    // MARK: - Studio Project, Auto-Folder & Context Actions
    func newCodexSession() {
        let session = CodexSession(
            title: "New Project",
            workspacePath: "",
            modelName: codexModelName,
            hasCustomWorkspace: false
        )
        codexSessions.insert(session, at: 0)
        activeCodexSessionId = session.id
        codexWorkspacePath = ""
        codexStagedImagePaths = []
        codexPromptDraft = ""
        withAnimation(KORATheme.springSnappy) {
            codexMonitorTab = .plan
        }
        persistVault()
    }

    func selectCodexSession(_ id: UUID) {
        activeCodexSessionId = id
        codexStagedImagePaths = []
        if let session = codexSessions.first(where: { $0.id == id }) {
            codexWorkspacePath = session.workspacePath
        }
    }

    func setCustomCodexWorkspace(_ path: String) {
        if activeCodexSessionId == nil || !codexSessions.contains(where: { $0.id == activeCodexSessionId }) {
            newCodexSession()
        }
        guard let idx = codexSessions.firstIndex(where: { $0.id == activeCodexSessionId }) else { return }
        codexSessions[idx].workspacePath = path
        codexSessions[idx].hasCustomWorkspace = true
        codexWorkspacePath = path
        persistVault()

        let folderName = URL(fileURLWithPath: path).lastPathComponent
        let existingCount = ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? [])
            .filter { !$0.hasPrefix(".") }.count
        if existingCount > 0 {
            notify("Opened existing folder: \(folderName) (\(existingCount) item\(existingCount == 1 ? "" : "s"))")
        } else {
            notify("Project folder set to \(folderName)")
        }
    }

    /// Automatically creates a clean, unique project folder inside ~/Downloads for brand-new projects.
    private func createAutoDownloadsFolder(for prompt: String) -> String {
        let fm = FileManager.default
        let downloads = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Downloads", isDirectory: true)

        let stopWords: Set<String> = [
            "a", "an", "the", "me", "my", "for", "to", "of", "in", "on", "with", "and", "or",
            "build", "create", "make", "design", "write", "please", "pls", "can", "you", "want",
            "i", "need", "help", "let", "lets", "new", "project", "use", "using", "this", "that", "it"
        ]
        let cleaned = prompt
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 && !stopWords.contains($0) }

        let baseSlug: String
        if cleaned.isEmpty {
            baseSlug = "Sable-Project"
        } else {
            baseSlug = cleaned.prefix(4).map { $0.capitalized }.joined(separator: "-")
        }

        var candidate = downloads.appendingPathComponent(baseSlug, isDirectory: true)
        var suffix = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = downloads.appendingPathComponent("\(baseSlug)-\(suffix)", isDirectory: true)
            suffix += 1
        }
        try? fm.createDirectory(at: candidate, withIntermediateDirectories: true)
        return candidate.path
    }

    func addCodexStagedImages(urls: [URL]) {
        let paths = VisionInspoService.collectImagePaths(from: urls)
        addCodexStagedPaths(paths)
    }

    func addCodexStagedPaths(_ paths: [String]) {
        guard !paths.isEmpty else { return }
        var added = 0
        for p in paths where !codexStagedImagePaths.contains(p) {
            codexStagedImagePaths.append(p)
            added += 1
        }
        if added > 0 {
            notify("Attached \(added) image\(added == 1 ? "" : "s") — send to move into Project Context")
        }
    }

    func pasteCodexStagedImages() {
        let pasted = VisionInspoService.importImagesFromPasteboard()
        if pasted.isEmpty {
            notify("No image found in clipboard")
        } else {
            addCodexStagedPaths(pasted)
        }
    }

    func removeCodexStagedImage(_ path: String) {
        codexStagedImagePaths.removeAll { $0 == path }
    }

    func addCodexContextImagesDirectly(urls: [URL]) {
        let paths = VisionInspoService.collectImagePaths(from: urls)
        guard !paths.isEmpty else { return }
        if activeCodexSessionId == nil || !codexSessions.contains(where: { $0.id == activeCodexSessionId }) {
            newCodexSession()
        }
        guard let idx = codexSessions.firstIndex(where: { $0.id == activeCodexSessionId }) else { return }
        var added = 0
        for p in paths where !codexSessions[idx].inspoImagePaths.contains(p) {
            codexSessions[idx].inspoImagePaths.append(p)
            added += 1
        }
        if added > 0 {
            persistVault()
            notify("Added \(added) image\(added == 1 ? "" : "s") to Project Context")
        }
    }

    func removeCodexContextImage(_ path: String) {
        guard let idx = codexSessions.firstIndex(where: { $0.id == activeCodexSessionId }) else { return }
        codexSessions[idx].inspoImagePaths.removeAll { $0 == path }
        codexSessions[idx].analyzedImagePaths.removeAll { $0 == path }
        persistVault()
    }

    func sendStudioInspoToImagine() {
        let allImgs = (activeCodexSession?.inspoImagePaths ?? []) + codexStagedImagePaths
        guard !allImgs.isEmpty else { return }
        addImageStudioInspoPaths(allImgs)
        withAnimation(KORATheme.springFluid) {
            activeStudio = .image
        }
    }

    func stopCodex() {
        codexTask?.cancel()
        codexTask = nil
        isCodexRunning = false
        activeCodexAgentName = nil
        activeCodexAgentSpecialty = nil
        activeCodexTaskId = nil
        activeCodexLiveAction = ""
    }

    // MARK: - Agent Vault Management
    func togglePinVaultAgent(_ id: UUID) {
        if pinnedVaultAgentIds.contains(id) {
            pinnedVaultAgentIds.remove(id)
        } else {
            pinnedVaultAgentIds.insert(id)
        }
    }

    func addCustomVaultAgent(_ agent: VaultAgent) {
        agentVault.insert(agent, at: 0)
        persistVault()
        notify("Stored \(agent.name) in Agent Vault")
    }

    func deleteVaultAgent(_ id: UUID) {
        agentVault.removeAll { $0.id == id }
        pinnedVaultAgentIds.remove(id)
        persistVault()
    }

    func vaultAgent(for id: UUID) -> VaultAgent? {
        agentVault.first { $0.id == id }
    }

    func codexNavigate(url: String) {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isBrowserBusy = true
        Task {
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else { isBrowserBusy = false; notify("Browser engine offline"); return }
            do {
                let snap = try await MediaEngineClient.shared.browserOpen(url: trimmed)
                browserSnapshot = snap
                browserURLInput = snap.url
                browserHeadedWindow = snap.headed
            } catch {
                notify("Browser error: \(error.localizedDescription)")
            }
            isBrowserBusy = false
        }
    }

    func codexBrowserBack() {
        isBrowserBusy = true
        Task {
            if let snap = try? await MediaEngineClient.shared.browserBack() {
                browserSnapshot = snap
                browserURLInput = snap.url
            }
            isBrowserBusy = false
        }
    }

    func codexBrowserReload() {
        isBrowserBusy = true
        Task {
            if let snap = try? await MediaEngineClient.shared.browserReload() {
                browserSnapshot = snap
                browserURLInput = snap.url
            }
            isBrowserBusy = false
        }
    }

    func codexBrowserScroll(_ deltaY: Int) {
        isBrowserBusy = true
        Task {
            if let snap = try? await MediaEngineClient.shared.browserScroll(deltaY: deltaY) {
                browserSnapshot = snap
            }
            isBrowserBusy = false
        }
    }

    func codexClickAt(x: Int, y: Int) {
        isBrowserBusy = true
        Task {
            if let snap = try? await MediaEngineClient.shared.browserClick(x: x, y: y) {
                browserSnapshot = snap
                browserURLInput = snap.url
            }
            isBrowserBusy = false
        }
    }

    func codexToggleHeadedWindow() {
        let next = !browserHeadedWindow
        isBrowserBusy = true
        Task {
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else { isBrowserBusy = false; return }
            do {
                let snap = try await MediaEngineClient.shared.browserSetHeaded(next)
                browserSnapshot = snap
                browserHeadedWindow = snap.headed
                notify(snap.headed ? "Opened live visible Chromium window" : "Switched to embedded KORA viewport")
            } catch {
                notify("Could not switch browser mode: \(error.localizedDescription)")
            }
            isBrowserBusy = false
        }
    }

    func sendCodexPrompt() {
        let rawPrompt = codexPromptDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let stagedPaths = codexStagedImagePaths.filter { FileManager.default.fileExists(atPath: $0) }
        guard (!rawPrompt.isEmpty || !stagedPaths.isEmpty), !isCodexRunning else { return }

        let prompt = rawPrompt.isEmpty
            ? "Use the attached inspiration image(s) for this project."
            : rawPrompt

        if activeCodexSessionId == nil || !codexSessions.contains(where: { $0.id == activeCodexSessionId }) {
            newCodexSession()
        }
        guard let idx = codexSessions.firstIndex(where: { $0.id == activeCodexSessionId }) else { return }

        // 1. Move staged images immediately OUT of the chat bar → into Project Context!
        for p in stagedPaths where !codexSessions[idx].inspoImagePaths.contains(p) {
            codexSessions[idx].inspoImagePaths.append(p)
        }
        codexStagedImagePaths = []

        // 2. Auto-create a dedicated project folder in ~/Downloads if this is a brand-new project without a chosen folder
        let homePath = FileManager.default.homeDirectoryForCurrentUser.path
        if codexSessions[idx].workspacePath.isEmpty
            || (!codexSessions[idx].hasCustomWorkspace && codexSessions[idx].workspacePath == homePath && codexSessions[idx].devPlan == nil) {
            let autoFolder = createAutoDownloadsFolder(for: prompt)
            codexSessions[idx].workspacePath = autoFolder
            codexWorkspacePath = autoFolder
            notify("Created folder in Downloads: \(URL(fileURLWithPath: autoFolder).lastPathComponent)")
        } else {
            codexWorkspacePath = codexSessions[idx].workspacePath
        }

        let allContextImages = codexSessions[idx].inspoImagePaths.filter { FileManager.default.fileExists(atPath: $0) }
        let mode = codexMode
        let model = routeBestStudioModel(for: prompt, inspoPaths: allContextImages, mode: mode)
        codexModelName = model

        let sessionId = codexSessions[idx].id
        if codexSessions[idx].events.isEmpty && codexSessions[idx].title == "New Project" {
            codexSessions[idx].title = String(prompt.prefix(44))
        }
        codexSessions[idx].modelName = model
        codexSessions[idx].userPrompts.append(prompt)
        codexSessions[idx].updatedAt = Date()

        // Immediately reflect what the user asked in the Context bullets while Lead Architect refines them
        let quickBullet = CodexOrchestrator.compactBullet(from: prompt)
        if !codexSessions[idx].projectBullets.contains(quickBullet) {
            codexSessions[idx].projectBullets.append(quickBullet)
        }

        appendCodexEvent(
            sessionId: sessionId,
            event: CodexEvent(
                kind: .userPrompt,
                title: "PROJECT UPDATE",
                body: prompt,
                imagePaths: stagedPaths
            )
        )

        let workspace = codexSessions[idx].workspacePath
        let modelsSnapshot = ollamaModels
        codexPromptDraft = ""
        isCodexRunning = true
        activeCodexLiveAction = "Getting started…"
        persistVault()

        if mode == .team {
            withAnimation(KORATheme.springSnappy) {
                codexMonitorTab = .plan
            }
            runCodexTeamMission(
                sessionId: sessionId,
                goal: prompt,
                model: model,
                workspace: workspace,
                allContextImages: allContextImages,
                modelsSnapshot: modelsSnapshot
            )
            return
        }

        // SOLO MODE: Stateful single-agent continuation with incremental inspo analysis
        let priorEvents = codexSessions.first(where: { $0.id == sessionId })?.events.dropLast().suffix(12) ?? []

        codexTask = Task {
            if !ollamaOnline || ollamaModels.isEmpty {
                activeCodexLiveAction = "Connecting to local AI server…"
                _ = await ensureOllamaConnected()
            }
            let soloModel = ollamaModels.contains(where: { $0.name == model })
                ? model
                : routeBestStudioModel(for: prompt, inspoPaths: allContextImages, mode: .solo)
            let soloModelsSnapshot = ollamaModels.isEmpty ? modelsSnapshot : ollamaModels

            if loadedImageModel != nil || loadedVideoModel != nil {
                await MediaEngineClient.shared.unloadAll()
                loadedImageModel = nil
                loadedVideoModel = nil
            }

            let visualBrief = await analyzeOnlyNewInspoImages(
                sessionId: sessionId,
                allContextImages: allContextImages,
                goal: prompt,
                model: soloModel,
                modelsSnapshot: soloModelsSnapshot
            )

            var thread: [[String: Any]] = [
                [
                    "role": "system",
                    "content": CodexRuntime.systemPrompt(
                        workspacePath: workspace,
                        inspoImagePaths: allContextImages,
                        visualInspoBrief: visualBrief,
                        outputDirective: ""
                    )
                ]
            ]
            for ev in priorEvents {
                if ev.kind == .userPrompt {
                    thread.append(["role": "user", "content": ev.body])
                } else if ev.kind == .answer {
                    thread.append(["role": "assistant", "content": ev.body])
                }
            }

            var userTurn: [String: Any] = ["role": "user", "content": prompt]
            if !allContextImages.isEmpty && VisionInspoService.isVisionCapable(modelName: soloModel) {
                let directImgs = allContextImages.prefix(4).compactMap { VisionInspoService.base64ForVision(path: $0, maxDimension: 1024) }
                if !directImgs.isEmpty { userTurn["images"] = directImgs }
            }
            thread.append(userTurn)

            activeCodexAgentName = "Sable Solo"
            activeCodexAgentSpecialty = "STUDIO"
            activeCodexLiveAction = "Working on your request…"
            await runSingleAgentToolLoop(
                sessionId: sessionId,
                model: soloModel,
                workspace: workspace,
                thread: &thread,
                schemas: CodexRuntime.toolSchemas,
                agentName: "Sable Solo",
                agentSpecialty: "STUDIO",
                taskId: nil,
                inspoImagePaths: allContextImages,
                modelsSnapshot: soloModelsSnapshot,
                maxSteps: 12,
                emitFinalAnswerEvent: true
            )
            activeCodexAgentName = nil
            activeCodexAgentSpecialty = nil
            activeCodexTaskId = nil
            activeCodexLiveAction = ""
            isCodexRunning = false
            persistVault()
        }
    }

    /// Analyzes ONLY newly added inspiration images (never re-analyzing already-studied images!) and caches palette & brief on the session.
    private func analyzeOnlyNewInspoImages(
        sessionId: UUID,
        allContextImages: [String],
        goal: String,
        model: String,
        modelsSnapshot: [OllamaModelInfo]
    ) async -> String {
        guard let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }) else { return "" }
        let alreadyAnalyzed = Set(codexSessions[sIdx].analyzedImagePaths)
        let newlyAdded = allContextImages.filter { !alreadyAnalyzed.contains($0) }

        if newlyAdded.isEmpty {
            return codexSessions[sIdx].cachedVisualBrief
        }

        activeCodexAgentName = "Visual Director"
        activeCodexAgentSpecialty = "INSPO"
        activeCodexLiveAction = "Studying \(newlyAdded.count) new inspo image\(newlyAdded.count == 1 ? "" : "s")…"

        let inspoStart = Date()
        let analysis = await VisionInspoService.analyzeInspoBoard(
            imagePaths: newlyAdded,
            goal: goal,
            outputDirective: "",
            ollamaModels: modelsSnapshot,
            preferredModel: model
        ) { status in
            await MainActor.run {
                self.activeCodexLiveAction = status
            }
        }

        if let idx = codexSessions.firstIndex(where: { $0.id == sessionId }) {
            for p in newlyAdded where !codexSessions[idx].analyzedImagePaths.contains(p) {
                codexSessions[idx].analyzedImagePaths.append(p)
            }
            for hex in analysis.dominantPalette where !codexSessions[idx].dominantPalette.contains(hex) {
                codexSessions[idx].dominantPalette.append(hex)
                if codexSessions[idx].dominantPalette.count >= 8 { break }
            }
            if codexSessions[idx].cachedVisualBrief.isEmpty {
                codexSessions[idx].cachedVisualBrief = analysis.brief
            } else {
                codexSessions[idx].cachedVisualBrief += "\n\nADDITIONAL INSPIRATION IMAGES:\n" + analysis.brief
            }
            persistVault()
        }

        appendCodexEvent(
            sessionId: sessionId,
            event: CodexEvent(
                kind: .inspoBrief,
                title: "STUDIED \(newlyAdded.count) INSPO IMAGE\(newlyAdded.count == 1 ? "" : "S")",
                body: analysis.brief,
                detail: analysis.dominantPalette.joined(separator: " "),
                agentName: "Visual Director",
                agentSpecialty: "INSPO",
                durationSec: Date().timeIntervalSince(inspoStart),
                imagePaths: newlyAdded
            )
        )
        if analysis.usedVisionModel == nil {
            notify("Extracted color palettes from \(newlyAdded.count) image(s)")
        }

        return codexSessions.first(where: { $0.id == sessionId })?.cachedVisualBrief ?? analysis.brief
    }

    private func runCodexTeamMission(
        sessionId: UUID,
        goal: String,
        model: String,
        workspace: String,
        allContextImages: [String],
        modelsSnapshot: [OllamaModelInfo]
    ) {
        let vaultSnapshot = agentVault
        let pinnedSnapshot = pinnedVaultAgentIds

        codexTask = Task {
            if !ollamaOnline || ollamaModels.isEmpty {
                activeCodexLiveAction = "Connecting to local AI server…"
                _ = await ensureOllamaConnected()
            }
            let liveModel = ollamaModels.contains(where: { $0.name == model })
                ? model
                : routeBestStudioModel(for: goal, inspoPaths: allContextImages, mode: .team)
            let liveModelsSnapshot = ollamaModels.isEmpty ? modelsSnapshot : ollamaModels

            if loadedImageModel != nil || loadedVideoModel != nil {
                await MediaEngineClient.shared.unloadAll()
                loadedImageModel = nil
                loadedVideoModel = nil
            }

            // PHASE 0: Study ONLY newly added inspiration images (skips already-studied ones!)
            let visualBrief = await analyzeOnlyNewInspoImages(
                sessionId: sessionId,
                allContextImages: allContextImages,
                goal: goal,
                model: liveModel,
                modelsSnapshot: liveModelsSnapshot
            )

            if Task.isCancelled {
                stopCodex()
                return
            }

            // PHASE 1: Decide between NEW PROJECT PLAN vs. SMART FOLLOW-UP DELTA TASKS!
            let existingPlan = codexSessions.first(where: { $0.id == sessionId })?.devPlan
            let isContinuation = (existingPlan != nil && !(existingPlan?.tasks.isEmpty ?? true))

            var tasksToExecute: [DevPlanTask] = []
            var activePlan: CodexDevPlan

            if isContinuation, let prevPlan = existingPlan {
                // SMART CONTINUATION — NEVER REDO ALREADY COMPLETED TASKS!
                activeCodexAgentName = "Lead Architect"
                activeCodexAgentSpecialty = "PLANNING UPDATE"
                activeCodexLiveAction = "Planning next steps (keeping completed work)…"

                let allBullets = codexSessions.first(where: { $0.id == sessionId })?.projectBullets ?? []
                let followUp = await CodexOrchestrator.planFollowUpTasks(
                    followUpGoal: goal,
                    model: liveModel,
                    workspacePath: workspace,
                    existingPlan: prevPlan,
                    existingVault: vaultSnapshot,
                    allContextBullets: allBullets,
                    inspoImagePaths: allContextImages,
                    visualInspoBrief: visualBrief
                )

                if Task.isCancelled { stopCodex(); return }

                for invented in followUp.newlyInventedAgents {
                    if !agentVault.contains(where: { $0.id == invented.id }) {
                        agentVault.insert(invented, at: 0)
                    }
                    appendCodexEvent(
                        sessionId: sessionId,
                        event: CodexEvent(
                            kind: .agentInvented,
                            title: "ADDED SPECIALIST TO TEAM",
                            body: "\(invented.name) (\(invented.specialty))\n\(invented.tagline)",
                            detail: "\(invented.preferredTools.count) tools",
                            agentName: invented.name,
                            agentSpecialty: invented.specialty
                        )
                    )
                }

                // Append ONLY the new delta tasks onto the living project plan!
                if let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }),
                   var updatedPlan = codexSessions[sIdx].devPlan {
                    for aid in followUp.addedAgentIds where !updatedPlan.selectedAgentIds.contains(aid) {
                        updatedPlan.selectedAgentIds.append(aid)
                    }
                    for nid in followUp.newlyInventedAgents.map(\.id) where !updatedPlan.newlyInventedAgentIds.contains(nid) {
                        updatedPlan.newlyInventedAgentIds.append(nid)
                    }
                    updatedPlan.tasks.append(contentsOf: followUp.newTasks)
                    withAnimation(KORATheme.springFluid) {
                        codexSessions[sIdx].devPlan = updatedPlan
                        // Replace the raw quick bullet with the crisp synthesized follow-up bullet(s)
                        if !followUp.newContextBullets.isEmpty {
                            let quick = CodexOrchestrator.compactBullet(from: goal)
                            codexSessions[sIdx].projectBullets.removeAll { $0 == quick }
                            for b in followUp.newContextBullets where !codexSessions[sIdx].projectBullets.contains(b) {
                                codexSessions[sIdx].projectBullets.append(b)
                            }
                        }
                    }
                    activePlan = updatedPlan
                } else {
                    activePlan = prevPlan
                }
                tasksToExecute = followUp.newTasks
                persistVault()
            } else {
                // BRAND NEW PROJECT — Draft full roadmap & assemble specialist team
                activeCodexAgentName = "Lead Architect"
                activeCodexAgentSpecialty = "PLANNING"
                activeCodexLiveAction = "Breaking down project & assembling specialist team…"

                let planStart = Date()
                let planned = await CodexOrchestrator.createDevPlan(
                    goal: goal,
                    model: liveModel,
                    workspacePath: workspace,
                    existingVault: vaultSnapshot,
                    pinnedAgentIds: pinnedSnapshot,
                    inspoImagePaths: allContextImages,
                    visualInspoBrief: visualBrief,
                    outputDirective: ""
                )
                let planDt = Date().timeIntervalSince(planStart)

                if Task.isCancelled { stopCodex(); return }

                for invented in planned.newlyInventedAgents {
                    if !agentVault.contains(where: { $0.id == invented.id }) {
                        agentVault.insert(invented, at: 0)
                    }
                    appendCodexEvent(
                        sessionId: sessionId,
                        event: CodexEvent(
                            kind: .agentInvented,
                            title: "ASSEMBLED SPECIALIST",
                            body: "\(invented.name) (\(invented.specialty))\n\(invented.tagline)",
                            detail: "\(invented.preferredTools.count) tools",
                            agentName: invented.name,
                            agentSpecialty: invented.specialty
                        )
                    )
                }

                if let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }) {
                    withAnimation(KORATheme.springFluid) {
                        codexSessions[sIdx].devPlan = planned.plan
                        codexSessions[sIdx].title = planned.plan.title
                        if !planned.contextBullets.isEmpty {
                            codexSessions[sIdx].projectBullets = planned.contextBullets
                        }
                    }
                }
                activePlan = planned.plan
                tasksToExecute = planned.plan.tasks
                persistVault()

                let taskLines = planned.plan.tasks.map { "[\($0.id)] \($0.title) → \($0.assignedAgentName)" }.joined(separator: "\n")
                appendCodexEvent(
                    sessionId: sessionId,
                    event: CodexEvent(
                        kind: .planCreated,
                        title: "PROJECT PLAN · \(planned.plan.title.uppercased())",
                        body: "\(planned.plan.summary)\n\n\(taskLines)",
                        detail: "\(planned.plan.selectedAgentIds.count) agents · \(planned.plan.tasks.count) tasks",
                        agentName: "Lead Architect",
                        agentSpecialty: "ORCHESTRATOR",
                        durationSec: planDt
                    )
                )
            }

            // PHASE 2: Execute ONLY the queued/new tasks (preserving ALL already-completed handoffs!)
            var completedHandoffs: [TeamHandoff] = activePlan.handoffs
            var newHandoffsThisRun: [TeamHandoff] = []
            var participatedAgentIds = Set<UUID>()

            for (offset, task) in tasksToExecute.enumerated() {
                if Task.isCancelled { break }
                guard let specialist = agentVault.first(where: { $0.id == task.assignedAgentId }) else { continue }
                participatedAgentIds.insert(specialist.id)

                activeCodexAgentName = specialist.name
                activeCodexAgentSpecialty = specialist.specialty
                activeCodexTaskId = task.id
                activeCodexLiveAction = "\(task.id): \(task.title)…"
                updateDevPlanTask(sessionId: sessionId, taskId: task.id, status: .working, output: nil, duration: nil)

                let taskStart = Date()
                let sysPrompt = CodexOrchestrator.specialistSystemPrompt(
                    agent: specialist,
                    workspacePath: workspace,
                    plan: activePlan,
                    task: task,
                    priorHandoffs: completedHandoffs,
                    inspoImagePaths: allContextImages,
                    visualInspoBrief: visualBrief,
                    outputDirective: ""
                )
                let continuationNote = isContinuation
                    ? "\n\nIMPORTANT: This is a follow-up update on an ongoing project. Inspect existing files in \(workspace) and build directly on completed work—do NOT redo earlier completed steps."
                    : ""
                var thread: [[String: Any]] = [
                    ["role": "system", "content": sysPrompt],
                    ["role": "user", "content": "Execute Task \(task.id): \(task.title)\n\n\(task.description)\(continuationNote)"]
                ]
                let schemas = CodexOrchestrator.toolSchemas(filteredBy: specialist.preferredTools)

                let taskResult = await runSingleAgentToolLoop(
                    sessionId: sessionId,
                    model: liveModel,
                    workspace: workspace,
                    thread: &thread,
                    schemas: schemas,
                    agentName: specialist.name,
                    agentSpecialty: specialist.specialty,
                    taskId: task.id,
                    inspoImagePaths: allContextImages,
                    modelsSnapshot: liveModelsSnapshot,
                    maxSteps: 14,
                    emitFinalAnswerEvent: false
                )
                let taskDt = Date().timeIntervalSince(taskStart)

                let summary = taskResult.isEmpty ? "Completed \(task.title)." : taskResult
                updateDevPlanTask(sessionId: sessionId, taskId: task.id, status: .done, output: summary, duration: taskDt)

                let nextAgentName = (offset + 1 < tasksToExecute.count)
                    ? tasksToExecute[offset + 1].assignedAgentName
                    : "Lead Architect"
                let handoff = TeamHandoff(
                    fromAgent: specialist.name,
                    toAgent: nextAgentName,
                    taskId: task.id,
                    summary: summary
                )
                completedHandoffs.append(handoff)
                newHandoffsThisRun.append(handoff)
                appendDevPlanHandoff(sessionId: sessionId, handoff: handoff)

                appendCodexEvent(
                    sessionId: sessionId,
                    event: CodexEvent(
                        kind: .handoff,
                        title: "COMPLETED \(task.id) · \(specialist.name)",
                        body: summary,
                        agentName: specialist.name,
                        agentSpecialty: specialist.specialty,
                        taskId: task.id,
                        durationSec: taskDt
                    )
                )
            }

            // Increment missionsCompleted on participating Vault agents
            for aid in participatedAgentIds {
                if let vIdx = agentVault.firstIndex(where: { $0.id == aid }) {
                    agentVault[vIdx].missionsCompleted += 1
                }
            }
            persistVault()

            // PHASE 3: Crisp Summary grounded in REAL files actually on disk (never hallucinated!)
            if !Task.isCancelled && !newHandoffsThisRun.isEmpty {
                activeCodexAgentName = "Lead Architect"
                activeCodexAgentSpecialty = "WRAPPING UP"
                activeCodexTaskId = nil
                activeCodexLiveAction = "Verifying files on disk & summarizing…"
                let synthStart = Date()
                let handoffsText = newHandoffsThisRun.map { "### \($0.taskId) (\($0.fromAgent))\n\($0.summary)" }.joined(separator: "\n\n")
                let realFilesOnDisk = scanRealWorkspaceFiles(workspace)
                let realFilesBlock = realFilesOnDisk.isEmpty
                    ? "(Folder is currently empty — 0 files on disk)"
                    : realFilesOnDisk.joined(separator: "\n")
                let synthPayload: [String: Any] = [
                    "model": liveModel,
                    "stream": false,
                    "messages": [
                        [
                            "role": "system",
                            "content": "You are Sable Studio Lead Architect. Give the user a clean, concise, truthful summary of what was built or updated. CRITICAL: ONLY cite files that appear in REAL FILES ON DISK below — NEVER invent or claim files that are not actually on disk!"
                        ],
                        [
                            "role": "user",
                            "content": "USER REQUEST: \(goal)\nPROJECT FOLDER: \(workspace)\n\nREAL FILES ON DISK RIGHT NOW:\n\(realFilesBlock)\n\nCOMPLETED STEPS:\n\(handoffsText)"
                        ]
                    ]
                ]
                var finalSummary = handoffsText
                if let data = try? JSONSerialization.data(withJSONObject: synthPayload),
                   let resp = try? await OllamaClient.shared.agentTurn(payloadData: data),
                   !resp.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    finalSummary = resp.content
                }
                appendCodexEvent(
                    sessionId: sessionId,
                    event: CodexEvent(
                        kind: .answer,
                        title: isContinuation ? "UPDATE COMPLETE" : "PROJECT READY · \(activePlan.title.uppercased())",
                        body: finalSummary,
                        agentName: "Lead Architect",
                        agentSpecialty: "SUMMARY",
                        durationSec: Date().timeIntervalSince(synthStart)
                    )
                )
            }

            activeCodexAgentName = nil
            activeCodexAgentSpecialty = nil
            activeCodexTaskId = nil
            activeCodexLiveAction = ""
            isCodexRunning = false
            persistVault()
        }
    }

    private func scanRealWorkspaceFiles(_ workspace: String) -> [String] {
        guard !workspace.isEmpty else { return [] }
        let rootURL = URL(fileURLWithPath: workspace)
        var results: [String] = []
        if let enumerator = FileManager.default.enumerator(
            at: rootURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) {
            for case let url as URL in enumerator {
                let rel = url.path.replacingOccurrences(of: rootURL.path + "/", with: "")
                if rel.contains("node_modules/") || rel.hasPrefix(".git/") { continue }
                results.append(rel)
                if results.count >= 80 { break }
            }
        }
        return results.sorted()
    }

    private func humanActionLabel(for toolName: String, arguments: [String: JSONValue]) -> String {
        switch toolName {
        case "write_file":
            let f = arguments["path"]?.stringValue ?? "file"
            return "Writing \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "edit_file":
            let f = arguments["path"]?.stringValue ?? "file"
            return "Updating \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "create_directory":
            let f = arguments["path"]?.stringValue ?? "folder"
            return "Creating folder \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "delete_path":
            let f = arguments["path"]?.stringValue ?? "item"
            return "Deleting \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "move_path":
            let f = arguments["destination"]?.stringValue ?? "item"
            return "Moving to \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "read_file":
            let f = arguments["path"]?.stringValue ?? "file"
            return "Reading \(URL(fileURLWithPath: f).lastPathComponent)…"
        case "list_files":
            return "Inspecting project folder…"
        case "search_code":
            return "Searching project files…"
        case "run_terminal":
            return "Running verification command…"
        case "web_search":
            let q = arguments["query"]?.stringValue ?? ""
            return q.isEmpty ? "Searching the web…" : "Searching: \(q.prefix(38))…"
        case "browser_open":
            let u = arguments["url"]?.stringValue ?? ""
            return "Opening \(u.prefix(40))…"
        case "browser_click":
            return "Clicking element in live browser…"
        case "browser_type":
            return "Typing into live browser…"
        case "browser_scroll":
            return "Scrolling webpage…"
        case "browser_extract":
            return "Extracting page data…"
        case "inspect_inspo_image":
            return "Studying inspiration image closely…"
        case "generate_image":
            return "Creating visual asset from inspo…"
        default:
            return "Running \(toolName.replacingOccurrences(of: "_", with: " "))…"
        }
    }

    @discardableResult
    private func runSingleAgentToolLoop(
        sessionId: UUID,
        model: String,
        workspace: String,
        thread: inout [[String: Any]],
        schemas: [[String: Any]],
        agentName: String,
        agentSpecialty: String,
        taskId: String? = nil,
        inspoImagePaths: [String] = [],
        modelsSnapshot: [OllamaModelInfo] = [],
        maxSteps: Int,
        emitFinalAnswerEvent: Bool
    ) async -> String {
        var finalOutput = ""
        var executedAnyTool = false
        var nudgedOnce = false

        for step in 1...maxSteps {
            if Task.isCancelled { break }
            let turnStart = Date()
            do {
                let reqPayload: [String: Any] = [
                    "model": model,
                    "messages": thread,
                    "tools": schemas,
                    "stream": false,
                    "options": [
                        "num_ctx": 32768,
                        "num_predict": 4096,
                        "temperature": 0.3
                    ]
                ]
                let payloadData = try JSONSerialization.data(withJSONObject: reqPayload)
                let resp = try await OllamaClient.shared.agentTurn(payloadData: payloadData)
                let dt = Date().timeIntervalSince(turnStart)

                if !resp.thinking.isEmpty {
                    appendCodexEvent(
                        sessionId: sessionId,
                        event: CodexEvent(
                            kind: .thought,
                            title: "REASONING · STEP \(step)",
                            body: resp.thinking,
                            agentName: agentName,
                            agentSpecialty: agentSpecialty,
                            taskId: taskId,
                            durationSec: dt
                        )
                    )
                }

                var toolCalls = resp.toolCalls
                if toolCalls.isEmpty {
                    toolCalls = CodexRuntime.parseFallbackToolCalls(from: resp.content)
                }

                if toolCalls.isEmpty {
                    let trimmed = resp.content.trimmingCharacters(in: .whitespacesAndNewlines)
                    // If the agent didn't execute ANY tool yet and returned empty output, nudge it once to actually run tools!
                    if !executedAnyTool && !nudgedOnce && (trimmed.isEmpty || trimmed.count < 40) {
                        nudgedOnce = true
                        thread.append(["role": "assistant", "content": trimmed])
                        thread.append([
                            "role": "user",
                            "content": "You have NOT executed any tool calls yet. You have FULL permission to call list_files, create_directory, write_file, edit_file, delete_path, move_path, and run_terminal inside \(workspace). Call the appropriate tool(s) NOW to actually create or update the files on disk."
                        ])
                        continue
                    }

                    finalOutput = trimmed.isEmpty ? "(Completed)" : resp.content
                    if emitFinalAnswerEvent {
                        appendCodexEvent(
                            sessionId: sessionId,
                            event: CodexEvent(
                                kind: .answer,
                                title: "STUDIO RESPONSE",
                                body: finalOutput,
                                agentName: agentName,
                                agentSpecialty: agentSpecialty,
                                taskId: taskId,
                                durationSec: dt
                            )
                        )
                    }
                    break
                }

                executedAnyTool = true

                var assistantObj: [String: Any] = ["role": "assistant", "content": resp.content]
                var serializedCalls: [[String: Any]] = []
                for tc in toolCalls {
                    var argDict: [String: Any] = [:]
                    for (k, v) in tc.function.arguments {
                        argDict[k] = v.stringValue
                    }
                    serializedCalls.append([
                        "function": ["name": tc.function.name, "arguments": argDict]
                    ])
                }
                assistantObj["tool_calls"] = serializedCalls
                thread.append(assistantObj)

                for tc in toolCalls {
                    if Task.isCancelled { break }
                    activeCodexLiveAction = humanActionLabel(for: tc.function.name, arguments: tc.function.arguments)
                    let t0 = Date()
                    let result = await CodexRuntime.executeTool(
                        name: tc.function.name,
                        arguments: tc.function.arguments,
                        workspacePath: workspace,
                        inspoImagePaths: inspoImagePaths,
                        ollamaModels: modelsSnapshot,
                        preferredModel: model,
                        onGeneratedImage: { res, imgPrompt in
                            await MainActor.run {
                                let item = GeneratedImageItem(
                                    prompt: imgPrompt,
                                    modelId: res.modelId,
                                    filePath: res.path,
                                    width: res.width,
                                    height: res.height,
                                    steps: res.steps,
                                    seed: res.seed,
                                    durationSec: res.durationSec
                                )
                                self.generatedImages.insert(item, at: 0)
                                self.selectedImageId = item.id
                                self.persistVault()
                            }
                        }
                    )
                    let toolDt = Date().timeIntervalSince(t0)

                    if let snap = result.browserSnapshot {
                        browserSnapshot = snap
                        browserURLInput = snap.url
                        browserHeadedWindow = snap.headed
                    }
                    if let mod = result.modifiedFile,
                       let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }),
                       !codexSessions[sIdx].modifiedFiles.contains(mod) {
                        codexSessions[sIdx].modifiedFiles.insert(mod, at: 0)
                    }

                    let eventImages: [String] = result.generatedImagePath.map { [$0] } ?? []
                    appendCodexEvent(
                        sessionId: sessionId,
                        event: CodexEvent(
                            kind: result.eventKind,
                            title: result.eventTitle,
                            body: result.eventBody,
                            detail: result.eventDetail,
                            agentName: agentName,
                            agentSpecialty: agentSpecialty,
                            taskId: taskId,
                            durationSec: toolDt,
                            screenshotPath: result.browserSnapshot?.screenshotPath,
                            cursorCoord: result.browserSnapshot.map { "(\($0.cursorX), \($0.cursorY))" },
                            imagePaths: eventImages
                        )
                    )

                    thread.append([
                        "role": "tool",
                        "content": result.modelObservation
                    ])
                    finalOutput = result.eventBody
                }
            } catch {
                appendCodexEvent(
                    sessionId: sessionId,
                    event: CodexEvent(
                        kind: .error,
                        title: "STEP ERROR",
                        body: error.localizedDescription,
                        agentName: agentName,
                        agentSpecialty: agentSpecialty,
                        taskId: taskId
                    )
                )
                break
            }
        }
        return finalOutput
    }

    private func updateDevPlanTask(sessionId: UUID, taskId: String, status: DevPlanTaskStatus, output: String?, duration: Double?) {
        guard let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }),
              let tIdx = codexSessions[sIdx].devPlan?.tasks.firstIndex(where: { $0.id == taskId }) else { return }
        withAnimation(KORATheme.springSnappy) {
            codexSessions[sIdx].devPlan?.tasks[tIdx].status = status
            if let output { codexSessions[sIdx].devPlan?.tasks[tIdx].outputSummary = output }
            if let duration { codexSessions[sIdx].devPlan?.tasks[tIdx].durationSec = duration }
        }
        persistVault()
    }

    private func appendDevPlanHandoff(sessionId: UUID, handoff: TeamHandoff) {
        guard let sIdx = codexSessions.firstIndex(where: { $0.id == sessionId }) else { return }
        withAnimation(KORATheme.springFluid) {
            codexSessions[sIdx].devPlan?.handoffs.append(handoff)
        }
        persistVault()
    }

    private func appendCodexEvent(sessionId: UUID, event: CodexEvent) {
        guard let idx = codexSessions.firstIndex(where: { $0.id == sessionId }) else { return }
        withAnimation(KORATheme.springFluid) {
            codexSessions[idx].events.append(event)
            codexSessions[idx].updatedAt = Date()
        }
        persistVault()
    }

    // MARK: - Model Vault Downloads (Auto-Matched to This Mac's Specs)
    var recommendedOllamaModelsForThisMac: [CuratedOllamaModel] {
        CuratedOllamaModel.recommendedCatalog(for: telemetry.hardwareTier)
    }

    var otherCuratedOllamaModels: [CuratedOllamaModel] {
        CuratedOllamaModel.otherCatalog(for: telemetry.hardwareTier)
    }

    var missingCuratedOllamaModels: [CuratedOllamaModel] {
        recommendedOllamaModelsForThisMac.filter { item in
            !ollamaModels.contains { $0.name == item.tag }
        }
    }

    var missingImageModels: [MediaModelInfo] {
        let tier = telemetry.hardwareTier
        return imageModels.filter { model in
            guard !model.installed else { return false }
            if tier == .compact {
                // On 8 GB Macs, only include the primary lightweight image engine in the auto pack
                return model.recommended || model.id == "flux2-klein-4b"
            }
            return true
        }
    }

    var missingVideoModels: [MediaModelInfo] {
        guard telemetry.hardwareTier.recommendsVideoPack else { return [] }
        return videoModels.filter { !$0.installed }
    }

    var missingModelsCount: Int {
        missingCuratedOllamaModels.count + missingImageModels.count + missingVideoModels.count
    }

    var missingModelsEstGB: Double {
        let ollamaGB = missingCuratedOllamaModels.reduce(0.0) { $0 + $1.estGB }
        let imgGB = missingImageModels.reduce(0.0) { $0 + $1.estDiskGB }
        let vidGB = missingVideoModels.reduce(0.0) { $0 + $1.estDiskGB }
        return ollamaGB + imgGB + vidGB
    }

    func cancelDownloads() {
        downloadTask?.cancel()
        downloadTask = nil
        isDownloadingAll = false
        pullingModelId = nil
        downloadAllIndex = 0
        downloadAllTotal = 0
        notify("Stopped remaining downloads")
    }

    func downloadAllMissingModels() {
        guard pullingModelId == nil, !isDownloadingAll else { return }

        struct QueueItem: Sendable {
            let id: String
            let label: String
            let kind: String // "ollama" | "image" | "video"
        }

        var queue: [QueueItem] = []
        for item in missingCuratedOllamaModels {
            queue.append(QueueItem(id: item.tag, label: item.name, kind: "ollama"))
        }
        for item in missingImageModels {
            queue.append(QueueItem(id: item.id, label: item.name, kind: "image"))
        }
        for item in missingVideoModels {
            queue.append(QueueItem(id: item.id, label: item.name, kind: "video"))
        }

        guard !queue.isEmpty else {
            notify("All library models are already installed")
            return
        }

        isDownloadingAll = true
        downloadAllTotal = queue.count
        downloadAllIndex = 0

        downloadTask = Task {
            var completed = 0
            for (idx, item) in queue.enumerated() {
                if Task.isCancelled { break }
                downloadAllIndex = idx + 1
                pullingModelId = item.label
                pullProgress = 0.02
                pullStatus = "Preparing \(item.label) (\(idx + 1) of \(queue.count))…"

                do {
                    if item.kind == "ollama" {
                        try await OllamaClient.shared.pullModel(name: item.id) { frac, status in
                            await MainActor.run {
                                self.pullProgress = frac
                                self.pullStatus = status
                            }
                        }
                        if let models = try? await OllamaClient.shared.listModels() {
                            ollamaModels = models
                        }
                    } else {
                        let ready = await MediaEngineClient.shared.ensureRunning()
                        if ready {
                            try await MediaEngineClient.shared.downloadModel(modelId: item.id, kind: item.kind) { ev in
                                await MainActor.run {
                                    self.pullProgress = ev.progress
                                    self.pullStatus = ev.message
                                }
                            }
                            await refreshMediaModels()
                        }
                    }
                    completed += 1
                } catch {
                    if Task.isCancelled { break }
                    notify("Skipped \(item.label): \(error.localizedDescription)")
                }
            }

            let wasCancelled = Task.isCancelled
            isDownloadingAll = false
            pullingModelId = nil
            downloadAllIndex = 0
            downloadAllTotal = 0
            downloadTask = nil
            await refreshAllEngines()
            if !wasCancelled {
                notify("Downloaded \(completed) of \(queue.count) models locally")
            }
        }
    }

    func pullOllamaModel(_ tag: String) {
        guard pullingModelId == nil else { return }
        pullingModelId = tag
        pullProgress = 0.02
        pullStatus = "Connecting to Ollama registry…"

        downloadTask = Task {
            do {
                try await OllamaClient.shared.pullModel(name: tag) { frac, status in
                    await MainActor.run {
                        self.pullProgress = frac
                        self.pullStatus = status
                    }
                }
                await refreshAllEngines()
                notify("Installed \(tag) locally")
            } catch {
                if !Task.isCancelled {
                    notify("Pull failed: \(error.localizedDescription)")
                }
            }
            pullingModelId = nil
            downloadTask = nil
        }
    }

    func downloadMediaModel(id: String, kind: String) {
        guard pullingModelId == nil else { return }
        pullingModelId = id
        pullProgress = 0.04
        pullStatus = "Downloading Apple Silicon weights…"

        downloadTask = Task {
            let ready = await MediaEngineClient.shared.ensureRunning()
            guard ready else {
                pullingModelId = nil
                downloadTask = nil
                notify("Media engine offline.")
                return
            }
            do {
                try await MediaEngineClient.shared.downloadModel(modelId: id, kind: kind) { ev in
                    await MainActor.run {
                        self.pullProgress = ev.progress
                        self.pullStatus = ev.message
                    }
                }
                await refreshMediaModels()
                notify("Cached \(id) locally")
            } catch {
                if !Task.isCancelled {
                    notify("Download failed: \(error.localizedDescription)")
                }
            }
            pullingModelId = nil
            downloadTask = nil
        }
    }
}

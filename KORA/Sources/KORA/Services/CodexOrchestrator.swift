import Foundation

struct PlannedSquadResult: Sendable {
    let plan: CodexDevPlan
    let newlyInventedAgents: [VaultAgent]
}

enum CodexOrchestrator {
    static let allToolNames: [String] = [
        "web_search", "browser_open", "browser_move_cursor", "browser_click",
        "browser_type", "browser_scroll", "browser_extract",
        "list_files", "read_file", "edit_file", "write_file", "search_code", "run_terminal",
        "inspect_inspo_image", "generate_image"
    ]

    static func toolSchemas(filteredBy allowed: [String]) -> [[String: Any]] {
        let allowedSet = Set(allowed.map { $0.lowercased() })
        guard !allowedSet.isEmpty else { return CodexRuntime.toolSchemas }
        let matched = CodexRuntime.toolSchemas.filter { item in
            guard let fn = item["function"] as? [String: Any],
                  let name = fn["name"] as? String else { return false }
            return allowedSet.contains(name.lowercased())
        }
        return matched.isEmpty ? CodexRuntime.toolSchemas : matched
    }

    static func specialistSystemPrompt(
        agent: VaultAgent,
        workspacePath: String,
        plan: CodexDevPlan,
        task: DevPlanTask,
        priorHandoffs: [TeamHandoff],
        inspoImagePaths: [String] = [],
        visualInspoBrief: String = "",
        outputDirective: String = ""
    ) -> String {
        let handoffBlock: String
        if priorHandoffs.isEmpty {
            handoffBlock = "(You are the first specialist starting this phase.)"
        } else {
            handoffBlock = priorHandoffs.map { h in
                "[\(h.taskId) · \(h.fromAgent)]:\n\(h.summary)"
            }.joined(separator: "\n\n")
        }

        var inspoSection = ""
        if !inspoImagePaths.isEmpty {
            let fileList = inspoImagePaths.enumerated().map { idx, p in
                "  [\(idx + 1)] \(URL(fileURLWithPath: p).lastPathComponent) — \(p)"
            }.joined(separator: "\n")
            inspoSection = """

            USER INSPIRATION IMAGES (\(inspoImagePaths.count) attached — USE AS VISUAL INSPO):
            \(fileList)

            \(visualInspoBrief.isEmpty ? "(Use inspect_inspo_image to examine any attached inspiration image in detail.)" : visualInspoBrief)
            """
        }

        let trimmedDirective = outputDirective.trimmingCharacters(in: .whitespacesAndNewlines)
        let outputSection = trimmedDirective.isEmpty ? "" : """

        STRICT USER OUTPUT INSTRUCTIONS (FOLLOW EXACTLY):
        \(trimmedDirective)
        """

        return """
        You are \(agent.name) (\(agent.specialty)), a specialist agent in Sable Studio working locally on Apple Silicon.
        Role directive: \(agent.systemPrompt)
        Workspace: \(workspacePath)

        OVERALL MISSION PLAN: \(plan.title)
        STRATEGY: \(plan.summary)\(inspoSection)\(outputSection)

        TEAM HANDOFFS FROM EARLIER SPECIALISTS:
        \(handoffBlock)

        YOUR ASSIGNED TASK (\(task.id)): \(task.title)
        INSTRUCTIONS: \(task.description)

        EXECUTION RULES:
        - STRICTLY honor how the user asked for the output (exact format, aesthetic, structure, file type, or visual style). Never ignore the user's explicit output instructions.
        - When user inspiration images are attached, draw directly from their colors, layout rhythm, typography, lighting, textures, and mood. Call `inspect_inspo_image` (passing `image_index` 1..\(max(1, inspoImagePaths.count))) whenever you want closer visual details from a specific inspo photo.
        - If the user wants generated visual artwork/images inspired by the moodboard, invoke `generate_image` (with `use_inspo_images: true`) directly on Apple Silicon!
        - Use your armed local Code, Terminal, Web Search, and Live Chromium Browser tools directly to accomplish your task—do not just describe what you would do.
        - When browsing websites, use web_search -> browser_open -> browser_move_cursor/browser_click/browser_type -> browser_extract to inspect and gather real data.
        - When coding, inspect files first, make clean edits or create files, and test them with run_terminal.
        - When finished, output a crisp, concrete handoff summary stating exact files created/modified, images generated, data extracted, and key findings for the next specialist agent.
        """
    }

    /// Calls the local Ollama model in JSON mode to create a structured Dev Plan,
    /// select existing Agent Vault specialists, and INVENT new bespoke specialists for the task.
    static func createDevPlan(
        goal: String,
        model: String,
        workspacePath: String,
        existingVault: [VaultAgent],
        pinnedAgentIds: Set<UUID>,
        inspoImagePaths: [String] = [],
        visualInspoBrief: String = "",
        outputDirective: String = ""
    ) async -> PlannedSquadResult {
        let vaultDesc: String
        if existingVault.isEmpty {
            vaultDesc = "(Vault is currently empty — invent the ideal specialist agents for this mission!)"
        } else {
            vaultDesc = existingVault.map { a in
                let pinned = pinnedAgentIds.contains(a.id) ? " [USER PINNED - MUST INCLUDE]" : ""
                return "- \(a.name) (\(a.specialty)): \(a.tagline)\(pinned)"
            }.joined(separator: "\n")
        }

        let plannerSystem = """
        You are Sable Studio Lead Architect. Given a user mission (and any attached inspiration images & output instructions), design a concise, actionable multi-agent Dev Plan.
        You may reuse matching agents from the Agent Vault AND you should INVENT bespoke new specialist agents whenever the mission needs domain expertise (for example: "Visual Art Director", "UI Design Architect", "AI/ML Engineer", "Web Recon Specialist", "Systems QA Verifier", "Creative Strategist", etc.).

        Available tools you can assign to specialists:
        web_search, browser_open, browser_move_cursor, browser_click, browser_type, browser_scroll, browser_extract, list_files, read_file, edit_file, write_file, search_code, run_terminal, inspect_inspo_image, generate_image

        Respond ONLY with valid JSON matching this exact schema:
        {
          "plan_title": "Short crisp mission title (3-6 words)",
          "architecture_summary": "1-2 sentence technical & creative approach",
          "agents": [
            {
              "name": "Agent Name (e.g. Visual Art Director)",
              "specialty": "Short 1-2 word badge (e.g. UI DESIGN, ART DIR, AI / ML, WEB OPS, SYSTEMS, QA)",
              "tagline": "One-line capability summary",
              "system_prompt": "Detailed expert persona and methodology for this specialist",
              "skills": ["Skill 1", "Skill 2", "Skill 3"],
              "tools": ["tool_name_1", "tool_name_2"],
              "accent": "cyan | emerald | amber | chrome",
              "reuse_existing": false
            }
          ],
          "tasks": [
            {
              "id": "T1",
              "title": "Short imperative task title",
              "description": "Concrete instructions for what this agent must produce or verify, honoring the user's inspo images and exact output instructions",
              "agent_name": "Exact name matching one of the agents above",
              "depends_on": []
            }
          ]
        }

        Rules:
        - Create 2 to 4 complementary specialist agents and 2 to 5 ordered concrete tasks.
        - If a Vault agent is marked [USER PINNED - MUST INCLUDE], include them with reuse_existing: true.
        - When inspiration images are attached, give design/creative specialists `inspect_inspo_image` (and `generate_image` if the user wants visual/image outputs) and make sure tasks explicitly translate the inspiration palette, mood, and composition into the deliverables.
        - Every task MUST respect the user's exact output instructions and requested deliverable format.
        - Keep tasks crisp, non-overlapping, and ordered so downstream tasks build on earlier ones.
        """

        var inspoBlock = ""
        if !inspoImagePaths.isEmpty {
            let names = inspoImagePaths.enumerated().map { "[\($0.offset + 1)] \(URL(fileURLWithPath: $0.element).lastPathComponent)" }.joined(separator: ", ")
            inspoBlock = """

            ATTACHED INSPIRATION IMAGES (\(inspoImagePaths.count)): \(names)
            \(visualInspoBrief)
            """
        }
        let trimmedDirective = outputDirective.trimmingCharacters(in: .whitespacesAndNewlines)
        let outputBlock = trimmedDirective.isEmpty ? "" : "\n\nEXPLICIT USER OUTPUT INSTRUCTIONS (MUST OBEY):\n\(trimmedDirective)"

        let userMsg = """
        USER MISSION:
        \(goal)\(outputBlock)\(inspoBlock)

        WORKSPACE: \(workspacePath)

        EXISTING AGENT VAULT:
        \(vaultDesc)
        """

        let payload: [String: Any] = [
            "model": model,
            "format": "json",
            "stream": false,
            "messages": [
                ["role": "system", "content": plannerSystem],
                ["role": "user", "content": userMsg]
            ]
        ]

        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let resp = try? await OllamaClient.shared.agentTurn(payloadData: data),
           let parsed = parsePlanJSON(resp.content, goal: goal, existingVault: existingVault) {
            return parsed
        }

        // Resilient intelligent fallback if the local model failed to return valid JSON
        return fallbackPlan(goal: goal, existingVault: existingVault, hasInspoImages: !inspoImagePaths.isEmpty)
    }

    private struct RawPlanDTO: Decodable {
        struct RawAgent: Decodable {
            let name: String
            let specialty: String?
            let tagline: String?
            let system_prompt: String?
            let skills: [String]?
            let tools: [String]?
            let accent: String?
            let reuse_existing: Bool?
        }
        struct RawTask: Decodable {
            let id: String?
            let title: String
            let description: String?
            let agent_name: String?
            let depends_on: [String]?
        }
        let plan_title: String?
        let architecture_summary: String?
        let agents: [RawAgent]?
        let tasks: [RawTask]?
    }

    private static func parsePlanJSON(_ rawText: String, goal: String, existingVault: [VaultAgent]) -> PlannedSquadResult? {
        guard let first = rawText.firstIndex(of: "{"), let last = rawText.lastIndex(of: "}") else { return nil }
        let jsonSlice = String(rawText[first...last])
        guard let data = jsonSlice.data(using: .utf8),
              let dto = try? JSONDecoder().decode(RawPlanDTO.self, from: data),
              let rawAgents = dto.agents, !rawAgents.isEmpty,
              let rawTasks = dto.tasks, !rawTasks.isEmpty else {
            return nil
        }

        var selectedIds: [UUID] = []
        var inventedAgents: [VaultAgent] = []
        var byLowerName: [String: VaultAgent] = [:]

        for ra in rawAgents.prefix(5) {
            let cleanName = ra.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanName.isEmpty else { continue }
            let key = cleanName.lowercased()

            if let existing = existingVault.first(where: { $0.name.lowercased() == key }) {
                selectedIds.append(existing.id)
                byLowerName[key] = existing
            } else {
                let validTools = (ra.tools ?? []).filter { allToolNames.contains($0) }
                let chosenTools = validTools.isEmpty ? allToolNames : validTools
                let accent = ["cyan", "emerald", "amber", "chrome"].contains((ra.accent ?? "").lowercased())
                    ? (ra.accent ?? "cyan").lowercased()
                    : pickAccent(for: ra.specialty ?? cleanName)
                let newAgent = VaultAgent(
                    name: cleanName,
                    specialty: (ra.specialty ?? "SPECIALIST").uppercased(),
                    tagline: ra.tagline ?? "Bespoke specialist invented for \(String(goal.prefix(44)))",
                    systemPrompt: ra.system_prompt ?? "You are \(cleanName), an elite local specialist.",
                    skills: (ra.skills?.isEmpty == false) ? Array(ra.skills!.prefix(4)) : ["Autonomy", "Local Tools"],
                    preferredTools: chosenTools,
                    accentToken: accent,
                    inventedForMission: String(goal.prefix(64)),
                    missionsCompleted: 0
                )
                inventedAgents.append(newAgent)
                selectedIds.append(newAgent.id)
                byLowerName[key] = newAgent
            }
        }

        guard let fallbackAgent = byLowerName.values.first else { return nil }

        var tasks: [DevPlanTask] = []
        for (idx, rt) in rawTasks.prefix(6).enumerated() {
            let tid = (rt.id?.isEmpty == false) ? rt.id! : "T\(idx + 1)"
            let assigned = byLowerName[(rt.agent_name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] ?? fallbackAgent
            tasks.append(
                DevPlanTask(
                    id: tid,
                    title: rt.title,
                    description: rt.description ?? rt.title,
                    assignedAgentId: assigned.id,
                    assignedAgentName: assigned.name,
                    assignedSpecialty: assigned.specialty,
                    dependsOn: rt.depends_on ?? [],
                    status: .queued
                )
            )
        }

        let plan = CodexDevPlan(
            title: dto.plan_title?.isEmpty == false ? dto.plan_title! : String(goal.prefix(42)),
            summary: dto.architecture_summary?.isEmpty == false ? dto.architecture_summary! : "Coordinated local multi-agent execution plan.",
            selectedAgentIds: selectedIds,
            newlyInventedAgentIds: inventedAgents.map(\.id),
            tasks: tasks
        )
        return PlannedSquadResult(plan: plan, newlyInventedAgents: inventedAgents)
    }

    private static func pickAccent(for specialty: String) -> String {
        let s = specialty.lowercased()
        if s.contains("ml") || s.contains("ai") || s.contains("web") || s.contains("data") || s.contains("research") {
            return "cyan"
        }
        if s.contains("design") || s.contains("ui") || s.contains("ux") || s.contains("creative") {
            return "amber"
        }
        if s.contains("qa") || s.contains("test") || s.contains("verify") || s.contains("sys") || s.contains("eng") {
            return "emerald"
        }
        return "chrome"
    }

    private static func fallbackPlan(goal: String, existingVault: [VaultAgent], hasInspoImages: Bool = false) -> PlannedSquadResult {
        let lower = goal.lowercased()
        var invented: [VaultAgent] = []
        var selectedIds: [UUID] = []

        func getOrInvent(name: String, specialty: String, tagline: String, prompt: String, skills: [String], tools: [String], accent: String) -> VaultAgent {
            if let found = existingVault.first(where: { $0.name.lowercased() == name.lowercased() }) {
                selectedIds.append(found.id)
                return found
            }
            let a = VaultAgent(
                name: name,
                specialty: specialty,
                tagline: tagline,
                systemPrompt: prompt,
                skills: skills,
                preferredTools: tools,
                accentToken: accent,
                inventedForMission: String(goal.prefix(64))
            )
            invented.append(a)
            selectedIds.append(a.id)
            return a
        }

        let needsWeb = lower.contains("web") || lower.contains("site") || lower.contains("search") || lower.contains("http") || lower.contains("scrape") || lower.contains("research")
        let needsDesign = hasInspoImages || lower.contains("design") || lower.contains("ui") || lower.contains("css") || lower.contains("app") || lower.contains("web") || lower.contains("image") || lower.contains("visual")
        let needsML = lower.contains("ml") || lower.contains("ai") || lower.contains("model") || lower.contains("data") || lower.contains("python")

        var tasks: [DevPlanTask] = []
        if needsWeb {
            let webAgent = getOrInvent(
                name: "Web Recon Specialist",
                specialty: "WEB OPS",
                tagline: "Live web search, browser cursor navigation & structured scraping",
                prompt: "You specialize in searching the live web, navigating sites with Chromium cursor tools, clicking through pages, and extracting accurate structured data.",
                skills: ["Web Search", "Browser Cursor", "Data Extraction"],
                tools: ["web_search", "browser_open", "browser_move_cursor", "browser_click", "browser_type", "browser_scroll", "browser_extract"],
                accent: "cyan"
            )
            tasks.append(DevPlanTask(id: "T1", title: "Research & gather live web data", description: "Search and browse relevant sites to extract concrete facts/data for: \(goal)", assignedAgentId: webAgent.id, assignedAgentName: webAgent.name, assignedSpecialty: webAgent.specialty))
        }

        if needsML {
            let mlAgent = getOrInvent(
                name: "AI/ML Engineer",
                specialty: "AI / ML",
                tagline: "Local ML architecture, Python modeling & quantitative analysis",
                prompt: "You are an AI/ML systems engineer designing clean Python/MLX pipelines, benchmarks, and data workflows.",
                skills: ["Machine Learning", "Python", "Benchmarking"],
                tools: ["list_files", "read_file", "edit_file", "write_file", "search_code", "run_terminal"],
                accent: "cyan"
            )
            let dep = tasks.last.map { [$0.id] } ?? []
            tasks.append(DevPlanTask(id: "T\(tasks.count + 1)", title: "Implement core AI/ML & logic", description: "Build the core engineering/ML implementation for: \(goal)", assignedAgentId: mlAgent.id, assignedAgentName: mlAgent.name, assignedSpecialty: mlAgent.specialty, dependsOn: dep))
        }

        if needsDesign {
            let designAgent = getOrInvent(
                name: "Design Systems Architect",
                specialty: "UI DESIGN",
                tagline: "Translates visual inspiration into high-craft interfaces, visuals & layout systems",
                prompt: "You craft refined, taste-driven designs and visual deliverables faithful to the user's inspiration images and exact output instructions.",
                skills: ["Visual Craft", "Moodboard Translation", "Typography"],
                tools: ["inspect_inspo_image", "generate_image", "list_files", "read_file", "edit_file", "write_file"],
                accent: "amber"
            )
            let dep = tasks.last.map { [$0.id] } ?? []
            tasks.append(DevPlanTask(id: "T\(tasks.count + 1)", title: "Translate visual inspo & craft deliverables", description: "Study the user's inspiration images and craft the requested visual/UI deliverables strictly matching their output instructions for: \(goal)", assignedAgentId: designAgent.id, assignedAgentName: designAgent.name, assignedSpecialty: designAgent.specialty, dependsOn: dep))
        }

        let qaAgent = getOrInvent(
            name: "Systems Verifier",
            specialty: "QA & OPS",
            tagline: "End-to-end execution, terminal verification & final synthesis",
            prompt: "You rigorously test deliverables in the local terminal, inspect files, verify outputs match the user's exact instructions, and summarize final results.",
            skills: ["Verification", "Terminal", "Code Audit"],
            tools: ["list_files", "read_file", "search_code", "run_terminal", "inspect_inspo_image"],
            accent: "emerald"
        )
        let dep = tasks.last.map { [$0.id] } ?? []
        tasks.append(DevPlanTask(id: "T\(tasks.count + 1)", title: "Verify deliverables & synthesize report", description: "Validate all created files, visuals, or extracted data and confirm the output matches the user's exact instructions for: \(goal)", assignedAgentId: qaAgent.id, assignedAgentName: qaAgent.name, assignedSpecialty: qaAgent.specialty, dependsOn: dep))

        let plan = CodexDevPlan(
            title: String(goal.prefix(42)),
            summary: "Multi-agent collaborative dev plan with invented domain specialists.",
            selectedAgentIds: selectedIds,
            newlyInventedAgentIds: invented.map(\.id),
            tasks: tasks
        )
        return PlannedSquadResult(plan: plan, newlyInventedAgents: invented)
    }
}

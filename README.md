# Sable — Private On-Device Apple Silicon AI

**Sable** is a native macOS AI studio built for Apple Silicon (Swift 6 + Metal + MLX + PyTorch MPS + Ollama) with a warm **Wood on White Concrete** editorial interface. Everything runs 100% locally on your Mac—zero cloud APIs, zero telemetry.

---

## Easiest Install & Update (Latest `v2.5.0` — One Command)

Works on **any** Apple Silicon Mac (fresh install **or** update — **no Homebrew or Xcode needed**, automatically installs & connects Ollama + the Apple Silicon engine, clears macOS Gatekeeper warnings, and keeps 100% of your downloaded AI models & history):

```zsh
curl -fsSL https://raw.githubusercontent.com/AbrahamM007/sable/main/install.sh | zsh
```

---

## Or Download the Decorated macOS Installer (`.dmg`)

### **[Download Sable v2.5.0 for Apple Silicon (.dmg)](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.5.0-AppleSilicon.dmg)**

**Signed & Notarized by Apple** — opens cleanly on any Apple Silicon Mac (8 GB, 16 GB, 24 GB, or 48 GB+) with zero Gatekeeper warnings.

1. Open **`Sable-2.5.0-AppleSilicon.dmg`** and drag **Sable** into **Applications**, then open **Sable**.
2. If Ollama or the local AI engine isn't installed yet on that Mac, click **"Set up automatically"** right inside Sable’s top banner — Sable installs & connects Ollama and the Apple Silicon engine for you in one click.
3. Open **Library (`⌘6`)** and click **Install matched pack** — Sable auto-detects your Mac's chip & RAM (including compact 2–4 GB models for 8 GB MacBooks) and downloads the ideal set automatically.

> **Updating from an older version? Your AI models & history stay 100% intact.**
> Updating only replaces `/Applications/Sable.app`. Your downloaded AI models (`~/.ollama/models` & `~/.cache/huggingface`) and all conversations, generated media, inspo boards, and Agent Vault data (`~/Library/Application Support/KORA`) live separately and are never deleted.

---

## Versions (Newest First)

| Version | Status | Download | Highlights |
| :--- | :--- | :--- | :--- |
| **[`v2.5.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.5.0)** | **Latest · Best** | [Sable-2.5.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.5.0-AppleSilicon.dmg) | **Auto-Detected Hardware Tiers, 8 GB MacBook 2–4 GB Models & Interactive Walkthrough**: automatically detects your Mac’s chip & RAM (`Compact 8 GB`, `Balanced 16 GB`, `Studio 24 GB+`, `Max 48 GB+`), adds compact 2–4 GB models (`qwen3:4b`, `llama3.2:3b`, `qwen2.5-coder:3b`, `gemma3:4b`, `qwen2.5vl:3b`, `deepseek-r1:1.5b`, `phi4-mini`), auto-routes to hardware-fitted models across every tab, and adds an interactive in-app **Walkthrough** (`?` button). |
| **[`v2.4.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.4.0)** | Previous | [Sable-2.4.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.4.0-AppleSilicon.dmg) | Smooth back-to-back Imagine renders with live thermal/cooldown feedback + direct `WKUserScript` offline Mermaid diagrams and deterministic cross-Mac tables (Apple Notarized). |
| **[`v2.3.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.3.0)** | Previous | [Sable-2.3.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.3.0-AppleSilicon.dmg) | Full Studio filesystem & terminal engine (`list_files`, `read_file`, `write_file`, `edit_file`, `create_directory`, `delete_path`, `move_path`, `search_code`, `run_terminal`), macOS folder permission descriptions, and real-disk summary grounding. |
| **[`v2.2.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.2.0)** | Previous | Source tag | Unified Single-Screen Studio, Project Context panel, smart incremental follow-ups, auto-created Downloads folders, bulletproof Ollama auto-connect, and zero-dependency `curl \| zsh` installer. |
| **[`v2.1.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.1.0)** | Previous | Source tag | Unlimited inspo images in Studio & Imagine, silent auto-routing across all tabs, and decorated Wood-on-Concrete DMG installer. |
| **[`v2.0.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.0.0)** | Previous | Source tag | Initial Sable release with Ask, Studio, Imagine, Motion, Helpers, and Library. |

---

---

## Quick Walkthrough — How to Use Sable

1. **First Setup (`Library · ⌘6`)**: Sable detects your Mac’s unified memory automatically—on an **8 GB MacBook** it picks fast **2–4 GB RAM** models (`Qwen 3 4B`, `Llama 3.2 3B`, `Qwen 2.5 Coder 3B`, `Gemma 3 4B`, `Qwen 2.5 VL 3B`, `DeepSeek-R1 1.5B`); on **16 GB / 24 GB / 48 GB+ Macs** it unlocks deeper 7B–32B models and video pipelines. Click **Install matched pack** once.
2. **Ask (`⌘1`)**: Everyday chat with **Instant** (fast) and **Deep** (reasoning + tools) modes. Drag in PDFs, images, or code; keep **Smart visuals** enabled for automatic tables, offline diagrams, and interactive widgets.
3. **Studio (`⌘2`)**: Your unified project workspace. Drop **unlimited inspo images** into the composer (they move cleanly into **Project Context** with auto-extracted palettes). New projects automatically create a folder in `~/Downloads`, or pick an existing folder to edit files directly. Follow-up prompts continue incrementally without redoing finished work.
4. **Imagine (`⌘3`)**: Generate art privately on Apple Silicon. Add unlimited inspo photos (**Inspo** blends style while your prompt leads; **Direct edit** transforms the reference), pick an aspect preset, or click **Animate** to send any result into Motion.
5. **Motion (`⌘4`)**: Create video clips from text or a starting frame, or switch to **Expand** to widen existing videos into `16:9`, `21:9`, or `9:16` while preserving audio (best on 16 GB+ Macs).
6. **Helpers (`⌘5`)**: Create reusable local assistants with access to web search, files, terminal, and image generation.
7. **In-App Guide (`?`)**: Click the **`?`** button in the top-right header anytime (or press `⌘K` → **Walkthrough**) to open the interactive tour.

## Spaces Included

- **Ask (`⌘1`)** — Local chat with **Instant** and **Deep** modes, silent auto-routing, rich editorial formatting, offline Mermaid diagrams, autonomous live interactive visuals, and a native PDF/image/code viewer.
- **Studio (`⌘2`)** — One unified multi-agent project workspace with a dedicated **Project Context** brief, **unlimited inspiration images**, automatic project folders in `~/Downloads`, smart incremental follow-ups, live progress & team tracking, on-device image creation, and a live Chromium browser operator.
- **Imagine (`⌘3`)** — Native Apple Silicon 4-bit MLX image generation with **unlimited inspo images**, multi-image conditioning, visual aspect tiles, and a gallery filmstrip.
- **Motion (`⌘4`)** — On-device video generation, starting-frame animation, and full-length streaming AI video expansion.
- **Helpers (`⌘5`)** — Custom local tool-using autonomous assistants with automatic routing.
- **Library (`⌘6`)** — Unified memory telemetry, smart memory handoff, and one-click **Download all**.

## Build & Sign Locally (Optional Apple Developer ID Notarization)

```zsh
# Standard local build + decorated DMG
./scripts/build_dmg.sh

# Signed & Apple-notarized DMG (zero Gatekeeper warnings on any Mac)
SABLE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
SABLE_NOTARY_PROFILE="sable-notary" \
./scripts/build_dmg.sh
```

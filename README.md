# Sable — Private On-Device Apple Silicon AI

**Sable** is a native macOS AI studio built for Apple Silicon (Swift 6 + Metal + MLX + PyTorch MPS + Ollama) with a warm **Wood on White Concrete** editorial interface. Everything runs 100% locally on your Mac—zero cloud APIs, zero telemetry.

---

## Easiest Install & Update (Latest `v2.4.0` — One Command)

Works on **any** Apple Silicon Mac (fresh install **or** update — **no Homebrew or Xcode needed**, automatically installs & connects Ollama + the Apple Silicon engine, clears macOS Gatekeeper warnings, and keeps 100% of your downloaded AI models & history):

```zsh
curl -fsSL https://raw.githubusercontent.com/AbrahamM007/sable/main/install.sh | zsh
```

---

## Or Download the Decorated macOS Installer (`.dmg`)

### **[Download Sable v2.4.0 for Apple Silicon (.dmg)](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.4.0-AppleSilicon.dmg)**

1. Open **`Sable-2.4.0-AppleSilicon.dmg`** and drag **Sable** into **Applications**.
2. If macOS shows a Gatekeeper warning (until notarized with an Apple Developer ID), run once in Terminal:
   ```zsh
   xattr -cr /Applications/Sable.app && open /Applications/Sable.app
   ```
3. If Ollama or the local AI engine isn't installed yet on that Mac, click **"Set up automatically"** right inside Sable’s top banner — Sable installs & connects Ollama and the Apple Silicon engine for you in one click.
4. Open **Library (`⌘6`)** and click **Download all** once to pull your local AI models.

> **Updating from an older version? Your AI models & history stay 100% intact.**
> Updating only replaces `/Applications/Sable.app`. Your downloaded AI models (`~/.ollama/models` & `~/.cache/huggingface`) and all conversations, generated media, inspo boards, and Agent Vault data (`~/Library/Application Support/KORA`) live separately and are never deleted.

---

## Versions (Newest First)

| Version | Status | Download | Highlights |
| :--- | :--- | :--- | :--- |
| **[`v2.4.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.4.0)** | **Latest · Best** | [Sable-2.4.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.4.0-AppleSilicon.dmg) | **Smooth back-to-back Imagine renders + cross-Mac Diagrams & Tables**: eliminates consecutive image generation stalls (bounded MLX GPU cache, automatic callback/memory cleanup, non-blocking UI unlock, instant Stop/Cancel, and live Apple Silicon thermal/cooldown status feedback) + direct `WKUserScript` offline Mermaid injection (zero sandbox/origin blocks on any Mac) with 2-pass auto-sanitization and deterministic cross-macOS Markdown & HTML table rendering. |
| **[`v2.3.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.3.0)** | Previous | [Sable-2.3.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.3.0-AppleSilicon.dmg) | Full Studio filesystem & terminal engine (`list_files`, `read_file`, `write_file`, `edit_file`, `create_directory`, `delete_path`, `move_path`, `search_code`, `run_terminal`), macOS folder permission descriptions, and real-disk summary grounding. |
| **[`v2.2.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.2.0)** | Previous | Source tag | Unified Single-Screen Studio, Project Context panel, smart incremental follow-ups, auto-created Downloads folders, bulletproof Ollama auto-connect, and zero-dependency `curl \| zsh` installer. |
| **[`v2.1.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.1.0)** | Previous | Source tag | Unlimited inspo images in Studio & Imagine, silent auto-routing across all tabs, and decorated Wood-on-Concrete DMG installer. |
| **[`v2.0.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.0.0)** | Previous | Source tag | Initial Sable release with Ask, Studio, Imagine, Motion, Helpers, and Library. |

---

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

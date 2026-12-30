# Sable — Private On-Device Apple Silicon AI

**Sable** is a native macOS AI studio built for Apple Silicon (Swift 6 + Metal + MLX + PyTorch MPS + Ollama) with a warm **Wood on White Concrete** editorial interface. Everything runs 100% locally on your Mac—zero cloud APIs, zero telemetry.

---

## Download Latest (`v2.1.0` — Decorated macOS Installer)

### **[Download Sable v2.1.0 for Apple Silicon (.dmg · 5.3 MB)](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.1.0-AppleSilicon.dmg)**

1. Open **`Sable-2.1.0-AppleSilicon.dmg`** and drag **Sable** into **Applications**.
2. On first launch, right-click **Sable** in Applications → **Open** (or allow in *System Settings → Privacy & Security*).
3. Open **Library (`⌘6`)** and click **Download all** to pull your local AI engines once.

> **Updating from an older version? Your AI models & history stay 100% intact.**
> Dragging the new **Sable** over `/Applications/Sable.app` (choosing **Replace**) only updates the app itself. Your downloaded AI models (`~/.ollama/models` & `~/.cache/huggingface`) and all conversations, generated media, inspo boards, and Agent Vault data (`~/Library/Application Support/KORA`) live separately and are never deleted.

---

## Versions (Newest First)

| Version | Status | Download | Highlights |
| :--- | :--- | :--- | :--- |
| **[`v2.1.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.1.0)** | **Latest · Best** | [Sable-2.1.0-AppleSilicon.dmg](https://github.com/AbrahamM007/sable/raw/main/releases/Sable-2.1.0-AppleSilicon.dmg) | **Decorated drag-to-Applications DMG**, **Unlimited Inspo Images** in Studio & Imagine (multi-select, folders, drag & drop, clipboard paste), multi-image visual conditioning & batched vision analysis, explicit **Output rules**, and **silent auto-routing** across every tab (zero model names or pickers). |
| **[`v2.0.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.0.0)** | Previous | Source tag | Initial Sable release with Ask, Studio, Imagine, Motion (including full-video expansion), Helpers, and Library. |

---

## Terminal Install / Full First-Time Setup (Optional)

If you are setting up a brand-new Mac without Ollama or `uv` installed yet, this single command installs dependencies, builds Sable, and preserves any existing AI models:

```zsh
git clone https://github.com/AbrahamM007/sable.git && cd sable && chmod +x install.sh && ./install.sh
```

To update an existing source checkout:

```zsh
cd sable && git pull origin main && ./install.sh
```

To install the older `v2.0.0` release:

```zsh
git clone --branch v2.0.0 https://github.com/AbrahamM007/sable.git && cd sable && chmod +x install.sh && ./install.sh
```

---

## Spaces Included

- **Ask (`⌘1`)** — Local chat with two effortless modes (**Instant** and **Deep** reasoning & local execution), automatic silent routing, rich editorial formatting, offline Mermaid diagrams, autonomous live interactive visuals, and a native PDF/image/code viewer.
- **Studio (`⌘2`)** — Multi-agent local studio with **unlimited inspiration images**, explicit **Output rules**, a Live Dev Plan board, dynamic specialist agent invention archived in your **Agent Vault**, on-device image creation, and a live Chromium browser operator with visible cursor clicks & web extraction.
- **Imagine (`⌘3`)** — Native Apple Silicon 4-bit MLX image generation with **unlimited inspo images** (multi-image conditioning + automatic moodboard sheets + vision style fusion), visual aspect tiles, and a gallery filmstrip.
- **Motion (`⌘4`)** — On-device video generation, starting-frame animation, and full-length streaming AI video expansion.
- **Helpers (`⌘5`)** — Custom local tool-using autonomous assistants with automatic routing.
- **Library (`⌘6`)** — Unified memory telemetry, smart memory handoff, and one-click **Download all** for your local AI pool.

## Rebuild App or DMG Locally

```zsh
./scripts/build_app.sh
./scripts/build_dmg.sh
```

# Sable — Private On-Device Apple Silicon AI

**Sable** is a native macOS AI studio built for Apple Silicon (Swift 6 + Metal + MLX + PyTorch MPS + Ollama) with a warm **Wood on White Concrete** editorial interface. Everything runs 100% locally on your Mac—zero cloud APIs, zero telemetry.

---

## Versions (Newest First)

| Version | Status | Highlights |
| :--- | :--- | :--- |
| **[`v2.1.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.1.0)** | **Latest · Recommended** | **Unlimited Inspo Images** in both Studio & Imagine (multi-select, folders, drag & drop, clipboard paste), multi-image visual conditioning & batched vision brief analysis, explicit **Output rules**, and **zero-clutter silent auto-routing** across every tab so Sable automatically picks the best local engine for your scenario without showing model names or pickers. |
| **[`v2.0.0`](https://github.com/AbrahamM007/sable/releases/tag/v2.0.0)** | Previous | Initial Sable release with Ask, Studio, Imagine, Motion (including full-video expansion), Helpers, and Library. |

---

## Easy Install (Latest `v2.1.0`)

**Requirements:** Apple Silicon Mac (M1–M4, 16 GB+ unified memory recommended), macOS 15+, Xcode Command Line Tools (`xcode-select --install`).

### New Install (One Command)

```zsh
git clone https://github.com/AbrahamM007/sable.git && cd sable && chmod +x install.sh && ./install.sh
```

Once Sable opens, go to **Library (`⌘6`)** and click **Download all** to pull your local AI engines once.

### Update / Renew Existing Install (Keeps All Your AI Models!)

```zsh
cd sable && git pull origin main && ./install.sh
```

> **Your downloaded AI models & history are 100% safe when updating.**
> Updating only rebuilds `/Applications/Sable.app`. Your local models (`~/.ollama/models` and `~/.cache/huggingface`) and all conversations, generated media, and Agent Vault data (`~/Library/Application Support/KORA`) are stored separately and are never deleted.

### Install a Specific Older Version (Optional)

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

## Rebuild Locally After Edits

```zsh
./scripts/build_app.sh
```

# Sable — Private On-Device Apple Silicon AI

**Sable** is a native macOS AI studio built for Apple Silicon (Swift 6 + Metal + MLX + PyTorch MPS + Ollama) with a warm **Wood on White Concrete** editorial interface. Everything runs 100% locally on your Mac—zero cloud APIs, zero telemetry.

## Spaces Included

- **Ask (`⌘1`)** — Local chat with two effortless modes (**Instant** and **Deep** reasoning & local execution), automatic multi-model task routing, rich editorial formatting, offline Mermaid diagrams, autonomous live interactive visuals, and a native PDF/image/code viewer.
- **Studio (`⌘2`)** — Multi-agent local Codex with a Live Dev Plan board, dynamic specialist agent invention archived in your **Agent Vault**, and a live Chromium browser operator with visible cursor clicks & web extraction.
- **Imagine (`⌘3`)** — Native Apple Silicon 4-bit MLX image generation (`FLUX.2 Klein 4B`, `Z-Image Turbo`, `FLUX.1 Schnell`) with visual aspect tiles, reference images, and gallery filmstrip.
- **Motion (`⌘4`)** — On-device video generation (`Wan 2.1`, `LTX-Video`) and full-length streaming AI video outpainting (`Wan 2.1 VACE 1.3B`).
- **Helpers (`⌘5`)** — Custom local tool-using autonomous assistants.
- **Library (`⌘6`)** — Unified memory telemetry, smart memory handoff, and one-click **Download all** for your local model pool.

## Install on Any Apple Silicon Mac

Requirements: Apple Silicon Mac (M1–M4, 16 GB+ unified memory recommended), macOS 15+, Xcode Command Line Tools (`xcode-select --install`).

```zsh
git clone https://github.com/AbrahamM007/sable.git
cd sable
chmod +x install.sh
./install.sh
```

Once Sable opens, go to **Library (`⌘6`)** and click **Download all** to pull your local language, image, and video models.

## Rebuild After Edits

```zsh
./scripts/build_app.sh
```

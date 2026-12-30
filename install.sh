#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION="2.1.0"

echo "▸ Installing / Updating Sable v${VERSION} on Apple Silicon…"
echo "  (Your downloaded AI models and history are stored separately and will NOT be deleted.)"

# 0. Gracefully stop any running Sable app or local media engine so the new version loads cleanly
if pgrep -x "Sable" >/dev/null 2>&1; then
  echo "▸ Closing running Sable app for clean update…"
  osascript -e 'tell application "Sable" to quit' >/dev/null 2>&1 || true
  sleep 1
  pkill -x "Sable" >/dev/null 2>&1 || true
fi
if pgrep -f "engine/server.py" >/dev/null 2>&1; then
  echo "▸ Restarting local AI media engine…"
  pkill -f "engine/server.py" >/dev/null 2>&1 || true
  sleep 1
fi

# 1. Ensure Xcode Command Line Tools (Swift) are available
if ! command -v swift >/dev/null 2>&1; then
  echo "✗ Swift toolchain not found. Install Xcode Command Line Tools first:"
  echo "    xcode-select --install"
  exit 1
fi

# 2. Ensure Homebrew / Ollama / uv
if ! command -v ollama >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "▸ Installing Ollama via Homebrew…"
    brew install ollama
  else
    echo "▸ Please install Ollama from https://ollama.com/download and re-run ./install.sh"
    exit 1
  fi
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "▸ Installing uv Python package manager…"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

# 3. Provision / update local Apple Silicon AI Engine (MLX, PyTorch MPS, Playwright Chromium)
echo "▸ Syncing local AI engine in $ROOT/engine…"
cd "$ROOT/engine"
uv sync
uv run playwright install chromium

# 4. Build Sable.app and install into /Applications
echo "▸ Building Sable v${VERSION}…"
chmod +x "$ROOT/scripts/build_app.sh"
"$ROOT/scripts/build_app.sh"

echo "▸ Installing Sable.app into /Applications (preserving all models & history)…"
rm -rf /Applications/Sable.app
cp -R "$ROOT/Sable.app" /Applications/Sable.app

# 5. Start Ollama in background if not running
if ! curl -sf http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
  echo "▸ Starting local Ollama daemon…"
  nohup ollama serve >/tmp/sable_ollama.log 2>&1 &
  sleep 2
fi

echo ""
echo "✓ Sable v${VERSION} is installed in /Applications/Sable.app!"
echo "  All previously downloaded AI models and your history were kept intact."
echo "  Opening Sable now…"
open /Applications/Sable.app

#!/bin/zsh
set -euo pipefail

VERSION="2.2.0"
REPO_URL="https://github.com/AbrahamM007/sable.git"
DMG_URL="https://github.com/AbrahamM007/sable/raw/main/releases/Sable-${VERSION}-AppleSilicon.dmg"
ENGINE_DIR="$HOME/Library/Application Support/Sable/engine"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║   Sable v${VERSION} — Private Apple Silicon AI Installer     ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo "  Your downloaded AI models & history are NEVER deleted."
echo ""

# 0. Gracefully stop any running Sable app or local media engine so the update loads cleanly
if pgrep -x "Sable" >/dev/null 2>&1; then
  echo "▸ Closing running Sable app for clean update…"
  osascript -e 'tell application "Sable" to quit' >/dev/null 2>&1 || true
  sleep 1
  pkill -x "Sable" >/dev/null 2>&1 || true
fi
if pgrep -f "engine/server.py" >/dev/null 2>&1; then
  echo "▸ Stopping previous local media engine…"
  pkill -f "engine/server.py" >/dev/null 2>&1 || true
  sleep 1
fi

# 1. Detect if running inside a local Sable checkout or piped from curl
ROOT=""
if [ -n "${0:-}" ] && [ -f "$0" ]; then
  CANDIDATE="$(cd "$(dirname "$0")" && pwd)"
  if [ -f "$CANDIDATE/engine/server.py" ]; then
    ROOT="$CANDIDATE"
  fi
fi

# 2. Install / Update Sable.app into /Applications
mkdir -p "$HOME/Applications"
APP_DEST="/Applications/Sable.app"
if [ ! -w "/Applications" ]; then
  APP_DEST="$HOME/Applications/Sable.app"
fi

if [ -n "$ROOT" ] && [ "${SABLE_BUILD_FROM_SOURCE:-0}" = "1" ] && command -v swift >/dev/null 2>&1; then
  echo "▸ Building Sable v${VERSION} from local source…"
  SABLE_PORTABLE_BUNDLE=1 SABLE_VERSION="$VERSION" "$ROOT/scripts/build_app.sh"
  rm -rf "$APP_DEST"
  cp -R "$ROOT/Sable.app" "$APP_DEST"
elif [ -n "$ROOT" ] && [ -f "$ROOT/releases/Sable-${VERSION}-AppleSilicon.dmg" ]; then
  echo "▸ Installing Sable v${VERSION} from local release DMG…"
  MOUNT_OUT="$(hdiutil attach -readonly -nobrowse -noverify "$ROOT/releases/Sable-${VERSION}-AppleSilicon.dmg")"
  MP="$(echo "$MOUNT_OUT" | awk -F'\t' '/\/Volumes\// {print $NF}' | tail -n 1)"
  rm -rf "$APP_DEST"
  cp -R "$MP/Sable.app" "$APP_DEST"
  hdiutil detach "$MP" -quiet || hdiutil detach "$MP" -force -quiet
elif [ -n "$ROOT" ] && command -v swift >/dev/null 2>&1; then
  echo "▸ Building Sable v${VERSION} from source…"
  SABLE_PORTABLE_BUNDLE=1 SABLE_VERSION="$VERSION" "$ROOT/scripts/build_app.sh"
  rm -rf "$APP_DEST"
  cp -R "$ROOT/Sable.app" "$APP_DEST"
else
  echo "▸ Downloading Sable v${VERSION} for Apple Silicon…"
  TMP_DMG="$(mktemp /tmp/Sable-${VERSION}-XXXXXX.dmg)"
  curl -fsSL "$DMG_URL" -o "$TMP_DMG"
  MOUNT_OUT="$(hdiutil attach -readonly -nobrowse -noverify "$TMP_DMG")"
  MP="$(echo "$MOUNT_OUT" | awk -F'\t' '/\/Volumes\// {print $NF}' | tail -n 1)"
  rm -rf "$APP_DEST"
  cp -R "$MP/Sable.app" "$APP_DEST"
  hdiutil detach "$MP" -quiet || hdiutil detach "$MP" -force -quiet
  rm -f "$TMP_DMG"
fi

# Clear macOS Gatekeeper quarantine flag so Sable opens immediately with zero warnings
xattr -cr "$APP_DEST" 2>/dev/null || true
echo "✓ Installed Sable v${VERSION} at $APP_DEST"

# 3. Ensure Ollama is installed (direct official download — NO Homebrew required!)
OLLAMA_APP=""
if [ -d "/Applications/Ollama.app" ]; then
  OLLAMA_APP="/Applications/Ollama.app"
elif [ -d "$HOME/Applications/Ollama.app" ]; then
  OLLAMA_APP="$HOME/Applications/Ollama.app"
fi

if [ -z "$OLLAMA_APP" ] && ! command -v ollama >/dev/null 2>&1; then
  echo "▸ Downloading & installing Ollama (local AI runtime)…"
  TMP_OLLAMA="$(mktemp /tmp/Ollama-darwin-XXXXXX.zip)"
  curl -fsSL "https://ollama.com/download/Ollama-darwin.zip" -o "$TMP_OLLAMA"
  if [ -w "/Applications" ]; then
    ditto -xk "$TMP_OLLAMA" "/Applications"
    OLLAMA_APP="/Applications/Ollama.app"
  else
    ditto -xk "$TMP_OLLAMA" "$HOME/Applications"
    OLLAMA_APP="$HOME/Applications/Ollama.app"
  fi
  rm -f "$TMP_OLLAMA"
  echo "✓ Installed Ollama at $OLLAMA_APP"
fi

# 4. Start Ollama and VERIFY it is listening on port 11434
ollama_ready() {
  curl -sf --max-time 2 http://127.0.0.1:11434/api/tags >/dev/null 2>&1 \
    || curl -sf --max-time 2 http://localhost:11434/api/tags >/dev/null 2>&1
}

if ! ollama_ready; then
  echo "▸ Starting local Ollama server…"
  if [ -n "$OLLAMA_APP" ]; then
    open -ga "$OLLAMA_APP" >/dev/null 2>&1 || true
  elif command -v ollama >/dev/null 2>&1; then
    nohup ollama serve >/tmp/sable_ollama.log 2>&1 &
  fi

  for i in {1..30}; do
    if ollama_ready; then
      break
    fi
    sleep 0.5
  done

  # Fallback: launch CLI binary inside Ollama.app if GUI app didn't bind yet
  if ! ollama_ready && [ -x "/Applications/Ollama.app/Contents/Resources/ollama" ]; then
    nohup /Applications/Ollama.app/Contents/Resources/ollama serve >/tmp/sable_ollama.log 2>&1 &
    for i in {1..20}; do
      if ollama_ready; then break; fi
      sleep 0.5
    done
  fi
fi

if ollama_ready; then
  echo "✓ Ollama server is online and connected."
else
  echo "⚠ Ollama is still starting up — Sable will connect automatically as soon as it is ready."
fi

# 5. Ensure uv + permanent Apple Silicon Media Engine (~/Library/Application Support/Sable/engine)
if ! command -v uv >/dev/null 2>&1; then
  echo "▸ Installing uv Python package manager…"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
fi

echo "▸ Syncing Apple Silicon image, video & browser engine…"
mkdir -p "$ENGINE_DIR"
SRC_ENGINE="$APP_DEST/Contents/Resources/engine"
if [ -n "$ROOT" ] && [ -f "$ROOT/engine/server.py" ]; then
  SRC_ENGINE="$ROOT/engine"
fi
for f in server.py image_engine.py video_engine.py browser_engine.py pyproject.toml uv.lock; do
  if [ -f "$SRC_ENGINE/$f" ]; then
    cp "$SRC_ENGINE/$f" "$ENGINE_DIR/$f"
  fi
done

cd "$ENGINE_DIR"
uv sync
uv run playwright install chromium

echo ""
echo "✓ Sable v${VERSION} is completely ready!"
echo "  • App: $APP_DEST"
echo "  • Local AI models & history: preserved intact"
echo "  Opening Sable now…"
open "$APP_DEST"

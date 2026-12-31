#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKG="$ROOT/KORA"
APP="$ROOT/Sable.app"
MODCACHE="$ROOT/.module-cache"
VERSION="${SABLE_VERSION:-2.5.1}"
BUILD_NUM="${SABLE_BUILD_NUMBER:-8}"
PORTABLE="${SABLE_PORTABLE_BUNDLE:-0}"
ENGINE_DIR="${SABLE_ENGINE_DIR:-$ROOT/engine}"
SIGN_ID="${SABLE_SIGN_IDENTITY:--}"
mkdir -p "$MODCACHE" "$ROOT/assets"

if [ ! -f "$ROOT/assets/AppIcon.icns" ] || [ "${SABLE_REGEN_ICON:-0}" = "1" ]; then
  echo "▸ Generating Sable Wood-on-Concrete app icon…"
  swift -module-cache-path "$MODCACHE" "$ROOT/scripts/generate_icon.swift" "$ROOT/assets"
  iconutil -c icns "$ROOT/assets/AppIcon.iconset" -o "$ROOT/assets/AppIcon.icns"
fi

echo "▸ Building Sable v${VERSION} native macOS executable (Swift 6 Release)…"
TMPDIR="$MODCACHE" CLANG_MODULE_CACHE_PATH="$MODCACHE" swift build \
  --disable-sandbox \
  --package-path "$PKG" \
  -c release \
  -Xswiftc -module-cache-path -Xswiftc "$MODCACHE"

BIN="$PKG/.build/arm64-apple-macosx/release/KORA"
if [ ! -f "$BIN" ]; then
  BIN="$PKG/.build/release/KORA"
fi

echo "▸ Assembling Sable.app bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/engine"

cp "$BIN" "$APP/Contents/MacOS/Sable"
chmod +x "$APP/Contents/MacOS/Sable"
cp "$ROOT/assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
if [ -f "$ROOT/assets/mermaid.min.js" ]; then
  cp "$ROOT/assets/mermaid.min.js" "$APP/Contents/Resources/mermaid.min.js"
fi

# Bundle lightweight Python media engine sources so drag-to-Applications DMG installs stay self-contained
for f in server.py image_engine.py video_engine.py browser_engine.py pyproject.toml uv.lock; do
  if [ -f "$ROOT/engine/$f" ]; then
    cp "$ROOT/engine/$f" "$APP/Contents/Resources/engine/$f"
  fi
done

ENGINE_PLIST_ENTRY=""
if [ "$PORTABLE" != "1" ]; then
  ENGINE_PLIST_ENTRY="    <key>KORAEngineDirectory</key>
    <string>${ENGINE_DIR}</string>"
fi

cat > "$APP/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>Sable</string>
    <key>CFBundleExecutable</key>
    <string>Sable</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>local.sable.studio</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Sable</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUM}</string>
${ENGINE_PLIST_ENTRY}
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.productivity</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsLocalNetworking</key>
        <true/>
    </dict>
    <key>NSLocalNetworkUsageDescription</key>
    <string>Sable connects exclusively to your private local AI services running on this Mac.</string>
    <key>NSDownloadsFolderUsageDescription</key>
    <string>Sable Studio creates and manages your project folders inside Downloads.</string>
    <key>NSDesktopFolderUsageDescription</key>
    <string>Sable Studio reads and edits project folders you choose on your Desktop.</string>
    <key>NSDocumentsFolderUsageDescription</key>
    <string>Sable Studio reads and edits project folders you choose in Documents.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

if [ "$SIGN_ID" = "-" ]; then
  echo "▸ Ad-hoc signing Sable.app…"
  codesign --force --deep --sign - "$APP"
else
  echo "▸ Signing Sable.app with Developer ID: ${SIGN_ID}…"
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_ID" "$APP"
fi

codesign --verify --deep --strict "$APP"
echo "✓ Built $APP (v${VERSION}) successfully!"

#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKG="$ROOT/KORA"
APP="$ROOT/Sable.app"
MODCACHE="$ROOT/.module-cache"
ENGINE_DIR="${SABLE_ENGINE_DIR:-$ROOT/engine}"
mkdir -p "$MODCACHE" "$ROOT/assets"

echo "▸ Generating Sable Wood-on-Concrete app icon…"
swift -module-cache-path "$MODCACHE" "$ROOT/scripts/generate_icon.swift" "$ROOT/assets"
iconutil -c icns "$ROOT/assets/AppIcon.iconset" -o "$ROOT/assets/AppIcon.icns"

echo "▸ Building Sable native macOS executable (Swift 6 Release)…"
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
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/Sable"
chmod +x "$APP/Contents/MacOS/Sable"
cp "$ROOT/assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
if [ -f "$ROOT/assets/mermaid.min.js" ]; then
  cp "$ROOT/assets/mermaid.min.js" "$APP/Contents/Resources/mermaid.min.js"
fi

# Bundle lightweight Python media engine sources so drag-to-Applications DMG installs stay self-contained
mkdir -p "$APP/Contents/Resources/engine"
for f in server.py image_engine.py video_engine.py browser_engine.py pyproject.toml uv.lock; do
  if [ -f "$ROOT/engine/$f" ]; then
    cp "$ROOT/engine/$f" "$APP/Contents/Resources/engine/$f"
  fi
done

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
    <string>2.1.0</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>KORAEngineDirectory</key>
    <string>${ENGINE_DIR}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.productivity</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsLocalNetworking</key>
        <true/>
    </dict>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "▸ Ad-hoc signing Sable.app…"
codesign --force --deep --sign - "$APP"

echo "✓ Built $APP successfully!"

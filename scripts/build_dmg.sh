#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODCACHE="$ROOT/.module-cache"
VERSION="${SABLE_VERSION:-2.5.1}"
APP="$ROOT/Sable.app"
OUT_DIR="$ROOT/releases"
DMG_NAME="Sable-${VERSION}-AppleSilicon.dmg"
FINAL_DMG="$OUT_DIR/$DMG_NAME"
TMP_DMG="/tmp/Sable-${VERSION}-rw.dmg"
STAGE_DIR="/tmp/sable_dmg_stage_$$"
VOL_NAME="Sable ${VERSION}"
BG_IMG="$ROOT/assets/dmg_background.png"
SIGN_ID="${SABLE_SIGN_IDENTITY:--}"
NOTARY_PROFILE="${SABLE_NOTARY_PROFILE:-}"

mkdir -p "$MODCACHE" "$ROOT/assets" "$OUT_DIR"

# Build portable Sable.app bundle (no personal machine paths in Info.plist!)
if [ "${SABLE_SKIP_BUILD:-0}" != "1" ]; then
  SABLE_PORTABLE_BUNDLE=1 SABLE_VERSION="$VERSION" SABLE_SIGN_IDENTITY="$SIGN_ID" "$ROOT/scripts/build_app.sh"
fi

echo "▸ Rendering Wood-on-Concrete Retina DMG installer artwork…"
swift -module-cache-path "$MODCACHE" "$ROOT/scripts/generate_dmg_bg.swift" "$BG_IMG" "$VERSION"

echo "▸ Preparing decorated DMG staging folder…"
rm -rf "$STAGE_DIR" "$TMP_DMG" "$FINAL_DMG"
mkdir -p "$STAGE_DIR/.background"

cp -R "$APP" "$STAGE_DIR/Sable.app"
ln -s /Applications "$STAGE_DIR/Applications"
cp "$BG_IMG" "$STAGE_DIR/.background/background.png"
if [ -f "$ROOT/assets/AppIcon.icns" ]; then
  cp "$ROOT/assets/AppIcon.icns" "$STAGE_DIR/.VolumeIcon.icns"
fi

echo "▸ Creating read-write disk image…"
hdiutil create \
  -volname "$VOL_NAME" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDRW \
  -fs HFS+ \
  "$TMP_DMG" >/dev/null

echo "▸ Mounting disk image to apply Finder window decoration…"
MOUNT_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$TMP_DMG")"
MOUNT_POINT="$(echo "$MOUNT_OUT" | awk -F'\t' '/\/Volumes\// {print $NF}' | tail -n 1)"

if [ -n "$MOUNT_POINT" ] && [ -d "$MOUNT_POINT" ]; then
  if command -v SetFile >/dev/null 2>&1 && [ -f "$MOUNT_POINT/.VolumeIcon.icns" ]; then
    SetFile -c icnC "$MOUNT_POINT/.VolumeIcon.icns" 2>/dev/null || true
    SetFile -a C "$MOUNT_POINT" 2>/dev/null || true
  fi

  osascript <<EOF || echo "  (Note: Finder AppleScript decoration skipped)"
tell application "Finder"
    tell disk "${VOL_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {180, 140, 840, 580}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 112
        set text size of viewOptions to 13
        set background picture of viewOptions to file ".background:background.png"
        set position of item "Sable.app" of container window to {180, 234}
        set position of item "Applications" of container window to {480, 234}
        close
        open
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF

  sync
  sleep 1
  hdiutil detach "$MOUNT_POINT" -quiet || hdiutil detach "$MOUNT_POINT" -force -quiet
fi

echo "▸ Compressing final release DMG…"
hdiutil convert "$TMP_DMG" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -o "$FINAL_DMG" >/dev/null

rm -rf "$STAGE_DIR" "$TMP_DMG"

# Optional Apple Developer ID DMG signing & notarization
if [ "$SIGN_ID" != "-" ]; then
  echo "▸ Signing DMG with Developer ID: ${SIGN_ID}…"
  codesign --force --timestamp --sign "$SIGN_ID" "$FINAL_DMG"
  if [ -n "$NOTARY_PROFILE" ]; then
    echo "▸ Submitting DMG to Apple Notarization (profile: $NOTARY_PROFILE)…"
    xcrun notarytool submit "$FINAL_DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$FINAL_DMG"
    echo "✓ DMG notarized & stapled by Apple!"
  fi
fi

SIZE="$(du -sh "$FINAL_DMG" | awk '{print $1}')"
echo "✓ Built decorated installer: $FINAL_DMG ($SIZE)"

#!/bin/sh
# Builds build/Dockling.app, with the Claude Code plugin inside it.
set -e
cd "$(dirname "$0")/.."
swift build -c release --scratch-path .build/app
BIN=$(swift build -c release --scratch-path .build/app --show-bin-path)
APP=build/Dockling.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/claude-plugin/bin"
cp "$BIN/Dockling" "$APP/Contents/MacOS/Dockling"
cp -R Plugin/. "$APP/Contents/Resources/claude-plugin/"
cp "$BIN/dockling-hook" "$APP/Contents/Resources/claude-plugin/bin/"
cp LICENSE NOTICE.md "$APP/Contents/Resources/"

ICONS=$(mktemp -d)/Dockling.iconset
mkdir -p "$ICONS"
for size in 16 32 128 256 512; do
  "$BIN/dockling-preview" icon --size $size --out "$ICONS/icon_${size}x${size}.png" >/dev/null &
  "$BIN/dockling-preview" icon --size $((size * 2)) --out "$ICONS/icon_${size}x${size}@2x.png" >/dev/null &
done
wait
iconutil -c icns "$ICONS" -o "$APP/Contents/Resources/Dockling.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>dev.jcmn.dockling</string>
  <key>CFBundleName</key><string>Dockling</string>
  <key>CFBundleExecutable</key><string>Dockling</string>
  <key>CFBundleIconFile</key><string>Dockling</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>Copyright (c) 2026 jcmn.dev. MIT License. Not affiliated with Anthropic.</string>
</dict></plist>
PLIST
# Signed for this Mac only. Sharing it needs a Developer ID and notarisation.
codesign --force --sign - "$APP/Contents/Resources/claude-plugin/bin/dockling-hook"
codesign --force --sign - "$APP"
echo "Built $APP"

#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION="$(tr -d '\n\r' < "$ROOT/VERSION")"
BUILD_ARCH="${BUILD_ARCH:-$(uname -m)}"
SIGNING_IDENTITY="${SIGNING_IDENTITY:--}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Invalid VERSION' >&2; exit 1; }
[[ "$BUILD_ARCH" == arm64 || "$BUILD_ARCH" == x86_64 ]] || { echo 'Unsupported BUILD_ARCH' >&2; exit 1; }
APP="$ROOT/LocalFlow.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -swift-version 5 -target "$BUILD_ARCH-apple-macosx13.0" \
  "$ROOT/Source/HotKey.swift" "$ROOT/Source/Backend.swift" "$ROOT/Source/Privacy.swift" "$ROOT/Source/Overlay.swift" "$ROOT/Source/App.swift" "$ROOT/Source/main.swift" \
  -o "$APP/Contents/MacOS/LocalFlow" \
  -framework AppKit -framework SwiftUI -framework AVFoundation -framework ApplicationServices -framework ServiceManagement -framework Carbon
cp "$ROOT/Backend/worker.py" "$ROOT/Backend/setup.sh" "$ROOT/Backend/requirements.txt" "$APP/Contents/Resources/"
cp "$ROOT/Assets/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ROOT/LICENSE" "$ROOT/THIRD_PARTY_NOTICES.txt" "$APP/Contents/Resources/"
cp -R "$ROOT/LICENSES" "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>LocalFlow</string>
  <key>CFBundleIdentifier</key><string>com.localflow.dictation</string>
  <key>CFBundleName</key><string>LocalFlow</string>
  <key>CFBundleDisplayName</key><string>LocalFlow</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>7</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>LocalFlow records while you hold your dictation key, then transcribes locally on your Mac.</string>
</dict></plist>
PLIST
signing_args=(--force --sign "$SIGNING_IDENTITY" --options runtime --entitlements "$ROOT/Source/LocalFlow.entitlements" --identifier com.localflow.dictation)
if [[ "$SIGNING_IDENTITY" != - ]]; then signing_args+=(--timestamp); fi
codesign "${signing_args[@]}" "$APP"
echo "Built $APP"

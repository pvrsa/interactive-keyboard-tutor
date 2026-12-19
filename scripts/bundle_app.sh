#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# Fallback to MacOSX26.5.sdk when CommandLineTools defaults to MacOSX27.0.sdk without SwiftUIMacros plugin.
if [[ -z "${SDKROOT:-}" ]]; then
  CURRENT_SDK="$(xcrun --show-sdk-path 2>/dev/null || true)"
  if [[ "$CURRENT_SDK" == *"CommandLineTools/SDKs/MacOSX27"* || "$CURRENT_SDK" == *"CommandLineTools/SDKs/MacOSX.sdk"* ]]; then
    if [[ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]]; then
      export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
    fi
  fi
fi

echo "Building Interactive Keyboard Tutor in release configuration..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/KeyboardHelper"
if [[ ! -x "$BIN_PATH" ]]; then
  echo "Error: release binary not found at $BIN_PATH" >&2
  exit 1
fi

APP_BUNDLE="$ROOT_DIR/Interactive Keyboard Tutor.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/KeyboardHelper"
chmod +x "$MACOS_DIR/KeyboardHelper"

if [[ -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
  cp "$ROOT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>Interactive Keyboard Tutor</string>
    <key>CFBundleExecutable</key>
    <string>KeyboardHelper</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.pvrsa.interactive-keyboard-tutor</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Interactive Keyboard Tutor</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "Ad-hoc signing Interactive Keyboard Tutor.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Bundled successfully at: $APP_BUNDLE"

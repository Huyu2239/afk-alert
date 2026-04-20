#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-debug}"
APP_NAME="AFKAlertApp"
APP_BUNDLE_NAME="${APP_BUNDLE_NAME:-AFK Alert.app}"
APP_BUNDLE_PATH="${APP_BUNDLE_PATH:-$ROOT_DIR/dist/$APP_BUNDLE_NAME}"
APP_BUNDLE_IDENTIFIER="${APP_BUNDLE_IDENTIFIER:-dev.afkalert.app}"
APP_VERSION="${APP_VERSION:-0.1.0}"
APP_BUILD_NUMBER="${APP_BUILD_NUMBER:-1}"
CAMERA_USAGE_DESCRIPTION="${CAMERA_USAGE_DESCRIPTION:-AFK Alert uses the camera only to detect whether a face is present for auto-lock decisions.}"

if [[ -n "${BUILD_HOME:-}" ]]; then
  mkdir -p "$BUILD_HOME"
  export HOME="$BUILD_HOME"
fi

if [[ -n "${SDKROOT:-}" ]]; then
  export SDKROOT
fi

echo "Building $APP_NAME..."
swift build --disable-sandbox --configuration "$CONFIGURATION" --product "$APP_NAME"

BUILD_OUTPUT_DIR="$(swift build --disable-sandbox --configuration "$CONFIGURATION" --show-bin-path)"
EXECUTABLE_PATH="$BUILD_OUTPUT_DIR/$APP_NAME"

if [[ ! -x "$EXECUTABLE_PATH" ]]; then
  echo "error: executable not found at $EXECUTABLE_PATH" >&2
  exit 1
fi

echo "Creating app bundle at $APP_BUNDLE_PATH..."
rm -rf "$APP_BUNDLE_PATH"
mkdir -p "$APP_BUNDLE_PATH/Contents/MacOS" "$APP_BUNDLE_PATH/Contents/Resources"

cp "$EXECUTABLE_PATH" "$APP_BUNDLE_PATH/Contents/MacOS/$APP_NAME"

cat > "$APP_BUNDLE_PATH/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>AFK Alert</string>
  <key>CFBundleExecutable</key>
  <string>AFKAlertApp</string>
  <key>CFBundleIdentifier</key>
  <string>${APP_BUNDLE_IDENTIFIER}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>AFK Alert</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${APP_VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${APP_BUILD_NUMBER}</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSCameraUsageDescription</key>
  <string>${CAMERA_USAGE_DESCRIPTION}</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

plutil -lint "$APP_BUNDLE_PATH/Contents/Info.plist" >/dev/null

echo "Done: $APP_BUNDLE_PATH"

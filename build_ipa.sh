#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "Error: Xcode (with iPhoneOS SDK) is required to compile an iOS .ipa."
  echo "Install Xcode from the Mac App Store, then run:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  exit 1
fi

DERIVED_DATA="$SCRIPT_DIR/build/DerivedData"
PAYLOAD_DIR="$SCRIPT_DIR/build/Payload"
IPA_PATH="$SCRIPT_DIR/build/ExpenseTracker-unsigned.ipa"

rm -rf "$DERIVED_DATA" "$PAYLOAD_DIR" "$IPA_PATH"
mkdir -p "$PAYLOAD_DIR"

echo "Building ExpenseTracker (Release, iphoneos, unsigned for Sideloadly)..."
xcodebuild \
  -project ExpenseTracker.xcodeproj \
  -scheme ExpenseTracker \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  AD_HOC_CODE_SIGNING_ALLOWED=YES \
  build

APP_PATH="$DERIVED_DATA/Build/Products/Release-iphoneos/ExpenseTracker.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Error: Built .app not found at $APP_PATH"
  exit 1
fi

cp -R "$APP_PATH" "$PAYLOAD_DIR/ExpenseTracker.app"
(cd "$SCRIPT_DIR/build" && zip -qry "$IPA_PATH" Payload)

echo "Done! Drag and drop into Sideloadly:"
echo "  $IPA_PATH"

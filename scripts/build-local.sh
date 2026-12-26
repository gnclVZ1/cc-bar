#!/bin/bash
# Release build of this customised copy, ad-hoc signed. Does not install anything.
# In-app updates are off in the code (AppUpdater.inAppUpdatesEnabled); see docs/LOCAL_CHANGES.md.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
OUT="$PWD/build-local"
APP="$OUT/Build/Products/Release/CCBar.app"
xcodebuild -project ccbar.xcodeproj -scheme ccbar -configuration Release \
  -destination 'platform=macOS' -derivedDataPath "$OUT" -onlyUsePackageVersionsFromResolvedFile \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO -quiet build
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
for part in "$SPARKLE"/Versions/B/XPCServices/*.xpc; do
  [[ -d "$part" ]] || continue
  codesign --force --sign - --options runtime --timestamp=none --preserve-metadata=entitlements "$part"
done
for part in "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app" "$SPARKLE"; do
  codesign --force --sign - --options runtime --timestamp=none "$part"
done
codesign --force --sign - --entitlements CCBar.entitlements --options runtime --timestamp=none "$APP"
codesign --verify --deep --strict "$APP"
echo "$APP"

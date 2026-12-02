#!/bin/bash
# Builds a Developer ID signed, notarized and stapled WindowWeaver DMG.
#
# One-time setup (see docs/RELEASE.md):
#   xcrun notarytool store-credentials WindowWeaver --apple-id <apple id> --team-id HUA8TA8398
#
# Usage: scripts/release.sh            -> build/release/WindowWeaver-<version>.dmg
#        SKIP_NOTARIZE=1 scripts/release.sh   (signed DMG only, for a quick check)
set -euo pipefail

cd "$(dirname "$0")/.."

PROJECT=WindowWeaverr.xcodeproj
SCHEME=WindowWeaverr
APP_NAME=WindowWeaver
NOTARY_PROFILE="${NOTARY_PROFILE:-WindowWeaver}"
OUT=build/release

VERSION=$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release -showBuildSettings 2>/dev/null \
    | awk -F' = ' '/ MARKETING_VERSION /{print $2; exit}')
DMG="$OUT/$APP_NAME-$VERSION.dmg"

echo "==> WindowWeaver $VERSION"
rm -rf "$OUT"
mkdir -p "$OUT"

echo "==> Archiving"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -archivePath "$OUT/$APP_NAME.xcarchive" -allowProvisioningUpdates archive -quiet

echo "==> Exporting with Developer ID"
xcodebuild -exportArchive -archivePath "$OUT/$APP_NAME.xcarchive" \
    -exportOptionsPlist scripts/ExportOptions.plist -exportPath "$OUT/export" \
    -allowProvisioningUpdates -quiet

BUILT_APP=$(find "$OUT/export" -maxdepth 1 -name '*.app' | head -n 1)
STAGE="$OUT/dmg"
mkdir -p "$STAGE"
ditto "$BUILT_APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"

echo "==> Verifying signature"
codesign --verify --deep --strict --verbose=2 "$STAGE/$APP_NAME.app"
codesign -dvv "$STAGE/$APP_NAME.app" 2>&1 | grep -E 'Authority=Developer ID Application|TeamIdentifier' \
    || { echo "error: app is not signed with a Developer ID Application certificate"; exit 1; }

echo "==> Creating DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG" -quiet
IDENTITY=$(codesign -dvv "$STAGE/$APP_NAME.app" 2>&1 | awk -F= '/^Authority=Developer ID Application/{print $2; exit}')
codesign --sign "$IDENTITY" --timestamp "$DMG"

if [[ "${SKIP_NOTARIZE:-0}" == 1 ]]; then
    echo "==> Skipping notarization: $DMG"
    exit 0
fi

echo "==> Notarizing (this can take a few minutes)"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG"

echo "==> Gatekeeper check"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"

shasum -a 256 "$DMG"
echo "==> Done: $DMG"

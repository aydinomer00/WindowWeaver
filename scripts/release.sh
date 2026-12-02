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
SIGN_INFO=$(codesign -dvv "$STAGE/$APP_NAME.app" 2>&1)
IDENTITY=$(sed -n 's/^Authority=\(Developer ID Application: .*\)$/\1/p' <<<"$SIGN_INFO" | head -n 1)
[[ -n "$IDENTITY" ]] || { echo "error: app is not signed with a Developer ID Application certificate"; exit 1; }
echo "Signed by: $IDENTITY"

if [[ "${SKIP_NOTARIZE:-0}" != 1 ]]; then
    # Notarize and staple the app itself, so it passes Gatekeeper offline
    # whether or not the DMG around it is signed.
    echo "==> Notarizing the app (this can take a few minutes)"
    ditto -c -k --keepParent "$STAGE/$APP_NAME.app" "$OUT/$APP_NAME.zip"
    xcrun notarytool submit "$OUT/$APP_NAME.zip" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$STAGE/$APP_NAME.app"
    rm "$OUT/$APP_NAME.zip"
    echo "==> Gatekeeper check (app)"
    spctl --assess --type execute --verbose=2 "$STAGE/$APP_NAME.app"
fi

echo "==> Creating DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG" -quiet

# Xcode may use a cloud-managed certificate that is not in the local keychain.
# Then the DMG stays unsigned; the stapled app inside still passes Gatekeeper.
DMG_SIGNED=0
if security find-identity -v -p codesigning | grep -qF "$IDENTITY"; then
    codesign --sign "$IDENTITY" --timestamp "$DMG"
    DMG_SIGNED=1
else
    echo "note: '$IDENTITY' is not in the keychain, leaving the DMG unsigned"
fi

if [[ "${SKIP_NOTARIZE:-0}" != 1 && "$DMG_SIGNED" == 1 ]]; then
    echo "==> Notarizing the DMG"
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
    spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
fi

shasum -a 256 "$DMG"
echo "==> Done: $DMG"

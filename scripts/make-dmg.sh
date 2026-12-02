#!/bin/bash
# Package a built ViePhoto.app into a versioned DMG and verify it.
#
#   ./scripts/build.sh Release && ./scripts/make-dmg.sh [path/to/ViePhoto.app]
#
# Without signing variables the app keeps the ad-hoc signature from build.sh: it runs, but
# Gatekeeper asks the user to confirm on first open. With both variables set, the app and the
# DMG are signed with Developer ID (hardened runtime), notarized and stapled:
#
#   DEVELOPER_ID="Developer ID Application: Name (TEAMID)" NOTARY_PROFILE=viephoto ./scripts/make-dmg.sh
#
# (create the profile once with: xcrun notarytool store-credentials viephoto)
source "$(dirname "$0")/environment.sh"
trap 'echo "ERROR: make-dmg.sh failed at line $LINENO" >&2' ERR

app="${1:-$VIEPHOTO_BUILD_ROOT/DerivedData/Build/Products/Release/ViePhoto.app}"
[[ -d "$app" ]] || { echo "ERROR: $app not found; run ./scripts/build.sh Release first" >&2; exit 1; }
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
build="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Contents/Info.plist")"
# Outside the synced Documents folder, like the build products.
out="${VIEPHOTO_DIST_DIR:-$VIEPHOTO_BUILD_ROOT/dist}"
dmg="$out/ViePhoto-$version-$build.dmg"
mkdir -p "$out"
[[ ! -e "$dmg" ]] || { echo "ERROR: $dmg already exists; remove it or bump CURRENT_PROJECT_VERSION" >&2; exit 1; }

staging="$(mktemp -d "${TMPDIR:-/tmp}/viephoto-dmg.XXXXXX")"
mount=""
cleanup() {
  [[ -n "$mount" ]] && { hdiutil detach -quiet "$mount" 2>/dev/null || true; rmdir "$mount" 2>/dev/null || true; }
  rm -rf "${staging:?}"
}
trap cleanup EXIT

ditto "$app" "$staging/ViePhoto.app"
ln -s /Applications "$staging/Applications"

if [[ -n "${DEVELOPER_ID:-}" ]]; then
  [[ -n "${NOTARY_PROFILE:-}" ]] || { echo "ERROR: set NOTARY_PROFILE together with DEVELOPER_ID" >&2; exit 1; }
  echo "Signing with $DEVELOPER_ID"
  codesign --force --timestamp --options runtime --sign "$DEVELOPER_ID" "$staging/ViePhoto.app/Contents/Frameworks/ViePhotoCore.framework"
  codesign --force --timestamp --options runtime --sign "$DEVELOPER_ID" "$staging/ViePhoto.app"
  signature="Developer ID, notarized"
else
  signature="ad-hoc (not notarized)"
fi
codesign --verify --deep --strict "$staging/ViePhoto.app"

hdiutil create -quiet -volname "ViePhoto $version" -srcfolder "$staging" -format UDZO -fs HFS+ "$dmg"

if [[ -n "${DEVELOPER_ID:-}" ]]; then
  codesign --force --timestamp --sign "$DEVELOPER_ID" "$dmg"
  xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$dmg"
  spctl --assess --type open --context context:primary-signature -v "$dmg"
fi

# Verify the image and the app inside it.
hdiutil verify -quiet "$dmg"
mount="$(mktemp -d "${TMPDIR:-/tmp}/viephoto-mount.XXXXXX")"
hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$mount" "$dmg"
codesign --verify --deep --strict "$mount/ViePhoto.app"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$mount/ViePhoto.app/Contents/Info.plist")" == "$build" ]]
[[ -L "$mount/Applications" ]]
hdiutil detach -quiet "$mount"; rmdir "$mount"; mount=""

(cd "$out" && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")
echo "DMG: $dmg"
echo "Signature: $signature"
echo "SHA-256: $(cut -d' ' -f1 "$dmg.sha256")"

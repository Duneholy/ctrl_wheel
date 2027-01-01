#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=dist/CtrlWheel.app
codesign --verify --strict "$app"
for arch in arm64 x86_64; do lipo -archs "$app/Contents/MacOS/CtrlWheel" | grep -qw "$arch"; done
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
volume=$(mktemp -d "$PWD/dist/.dmg.XXXXXX")
trap 'rm -rf "$volume"' EXIT
ditto "$app" "$volume/CtrlWheel.app"
cp "mac/Install CtrlWheel.command" "$volume/"
ln -s /Applications "$volume/Applications"
dmg="dist/CtrlWheel-$version.dmg"
hdiutil create -quiet -ov -format UDZO -volname CtrlWheel -srcfolder "$volume" "$dmg"
hdiutil verify "$dmg"

identity=${CODESIGN_IDENTITY:--}
if [[ $identity == - ]]; then
    echo "warning: $dmg is ad-hoc signed and not distributable" >&2
elif [[ -z ${NOTARY_PROFILE:-} ]]; then
    echo "warning: NOTARY_PROFILE is not set; $dmg is signed but not notarized" >&2
else
    codesign --force --sign "$identity" --timestamp "$dmg"
    xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$dmg"
    spctl -a -t open --context context:primary-signature -v "$dmg"
fi

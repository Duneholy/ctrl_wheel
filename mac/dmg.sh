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
hdiutil create -quiet -ov -format UDZO -volname CtrlWheel -srcfolder "$volume" "dist/CtrlWheel-$version.dmg"
hdiutil verify "dist/CtrlWheel-$version.dmg"

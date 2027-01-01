#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p dist
work=$(mktemp -d "$PWD/dist/.build.XXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/CtrlWheel.app"
resources="$app/Contents/Resources"
binary="$app/Contents/MacOS/CtrlWheel"
icons="$work/CtrlWheel.iconset"
mkdir -p "$resources" "$app/Contents/MacOS" "$icons"
cp mac/Info.plist "$app/Contents/"
cp assets/ctrlwheel-tray.png "$resources/"
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" assets/ctrlwheel.png --out "$icons/icon_${n}x${n}.png" >/dev/null
    sips -z "$((2*n))" "$((2*n))" assets/ctrlwheel.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$resources/CtrlWheel.icns"

if [[ ${1:-} == --dev ]]; then
    blood --frozen build --dev -o "$binary"
else
    blood --frozen build --release --target arm64-apple-darwin -o "$work/arm64"
    blood --frozen build --release --target x86_64-apple-darwin -o "$work/x86_64"
    lipo -create "$work/arm64" "$work/x86_64" -output "$binary"
    for arch in arm64 x86_64; do lipo -archs "$binary" | grep -qw "$arch"; done
fi

identity=${CODESIGN_IDENTITY:--}
if [[ $identity == - ]]; then
    echo "warning: ad-hoc signature; set CODESIGN_IDENTITY to a Developer ID for a distributable build" >&2
    codesign --force --sign - --timestamp=none "$app"
else
    codesign --force --sign "$identity" --options runtime --timestamp "$app"
fi
codesign --verify --strict "$app"
if [[ -d dist/CtrlWheel.app ]]; then mv dist/CtrlWheel.app "$work/old.app"; fi
mv "$app" dist/CtrlWheel.app
echo "Built $PWD/dist/CtrlWheel.app"

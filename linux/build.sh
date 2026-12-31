#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(awk -F'"' '/^    version:/ {print $2}' package.blood)
dir="CtrlWheel-$version-linux"
mkdir -p "dist/$dir"
pkg-config --exists gtk+-3.0 xtst x11
includes=$(pkg-config --cflags-only-I gtk+-3.0 xtst x11 | sed -E 's/-I//g; s/ +$//; s/ +/:/g')
export CPATH="$includes${CPATH:+:$CPATH}"
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
blood --frozen build --release -o "dist/$dir/CtrlWheel"
cp LICENSE assets/ctrlwheel.png "dist/$dir/"
tar -C dist -czf "dist/$dir.tar.gz" "$dir/CtrlWheel" "$dir/ctrlwheel.png" "$dir/LICENSE"

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(awk -F'"' '/^    version:/ {print $2}' package.blood)
dir="CtrlWheel-$version-linux"
mkdir -p "dist/$dir"
# Blood invokes cc in an isolated environment. Use pkg-config for GTK's system headers.
mkdir -p dist/native
cc -std=gnu11 -O2 -Wall -Werror -fPIC $(pkg-config --cflags gtk+-3.0 xtst x11) -c linux/GTK.c -o dist/native/GTK.o
ar rcs dist/native/libctrlwheel_gtk.a dist/native/GTK.o
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
blood --frozen build --release -o "dist/$dir/CtrlWheel"
cp LICENSE assets/ctrlwheel.png "dist/$dir/"
tar -C dist -czf "dist/$dir.tar.gz" "$dir/CtrlWheel" "$dir/ctrlwheel.png" "$dir/LICENSE"

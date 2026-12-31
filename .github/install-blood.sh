#!/usr/bin/env bash
set -euo pipefail
version=$(awk -F'"' '/^    toolchain:/ {print $2}' package.blood)
base="https://github.com/anomalyco/blood/releases/download/v$version"
archive="blood-$version-$1.tar.gz"
cd "$RUNNER_TEMP"
curl --retry 3 -fsSL "$base/$archive" -o "$archive"
curl --retry 3 -fsSL "$base/SHA256SUMS.txt" -o SHA256SUMS.txt
grep "  $archive$" SHA256SUMS.txt | shasum -a 256 -c -
mkdir blood-bin
tar -xzf "$archive" -C blood-bin
echo "$RUNNER_TEMP/blood-bin" >> "$GITHUB_PATH"

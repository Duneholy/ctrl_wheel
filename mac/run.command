#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$HOME/.local/bin:$PATH"
if [[ ! -x dist/CtrlWheel.app/Contents/MacOS/CtrlWheel ]]; then
    blood pkg fetch
    mac/build.sh
fi
open "$PWD/dist/CtrlWheel.app"

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest=/Applications/CtrlWheel.app
codesign --verify --strict CtrlWheel.app
if [[ -e "$dest" ]]; then
    echo "Quit CtrlWheel from the menu bar before replacing the installed version."
    read -r -p "Replace CtrlWheel and keep a backup in ~/Downloads? [y/N] " answer
    [[ "$answer" == y || "$answer" == Y ]] || exit 0
    if pgrep -x CtrlWheel >/dev/null; then echo "CtrlWheel is still running."; exit 1; fi
fi
work=$(mktemp -d /Applications/.CtrlWheel.XXXXXX)
trap 'rm -rf "$work"' EXIT
ditto CtrlWheel.app "$work/CtrlWheel.app"
codesign --verify --strict "$work/CtrlWheel.app"
if [[ -e "$dest" ]]; then
    backup=$(mktemp -d "$HOME/Downloads/CtrlWheel-backup.XXXXXX")
    mv "$dest" "$backup/"
    echo "Backup saved in $backup"
fi
if ! mv "$work/CtrlWheel.app" "$dest"; then
    if [[ -n ${backup:-} ]]; then mv "$backup/CtrlWheel.app" "$dest"; fi
    exit 1
fi
open "$dest"

#!/usr/bin/env bash
# Run only under xvfb-run, with an isolated home directory.
set -euo pipefail
export HOME
HOME=$(mktemp -d)
export G_DEBUG=fatal-criticals
./CtrlWheel --smoke-test
./CtrlWheel &
app=$!
trap 'kill "$app" 2>/dev/null || true' EXIT
xev -event keyboard > "$HOME/events" &
viewer=$!
sleep 1
kill -0 "$app"
window=$(xdotool search --name 'Event Tester' | head -1)
xdotool windowfocus "$window" mousemove 640 500
printf 'name,qty\napple,2' | xclip -in -selection clipboard
sleep .4
xdotool key ctrl+v
sleep .3
count() { grep -c 'keysym 0x76, v)' "$HOME/events" || true; }
test "$(count)" = 2
xdotool keydown ctrl keydown v
sleep .55
xdotool search --onlyvisible --name '^CtrlWheel$'
xdotool key Escape keyup v keyup ctrl
sleep .25
test "$(count)" = 2
xdotool keydown ctrl keydown v
sleep .55
xdotool mousemove 640 408 keyup v keyup ctrl
sleep .1
test "$(xclip -o -selection clipboard)" = $'name\tqty\napple\t2'
sleep .6
test "$(xclip -o -selection clipboard)" = $'name,qty\napple,2'
test "$(count)" = 4
xdotool keydown ctrl keydown v
sleep .55
xdotool mousemove 640 316 keyup v keyup ctrl
sleep .1
printf 'newer' | xclip -in -selection clipboard
sleep .6
test "$(xclip -o -selection clipboard)" = newer
test "$(count)" = 6
kill "$viewer" "$app"
wait "$app"
trap - EXIT

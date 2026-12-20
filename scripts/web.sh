#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
scripts/validate.sh
PATH="$PWD/.tools:$PATH" godot --headless --export-release Web build/web/index.html >build/export.log 2>&1 || { tail -50 build/export.log; exit 1; }
if grep 'ERROR:' build/export.log; then exit 1; fi
test -s build/web/index.wasm
# Silence any previous session before the engine download begins.
sed -i '/<script src="index\.js">/e cat web/audio.html' build/web/index.html
grep -q "embervale.audioOwner" build/web/index.html
# Native form fields keep Safari's keyboard and password handling available.
# Matchmaking rejects stale client exports before accepting any commands.
cp art/display.ttf web/peerjs.min.js web/PEERJS-LICENSE.txt web/PEERJS-DEPS.txt docs/FONT_LICENSE.txt build/web/
PATH="$PWD/.tools:$PATH" godot --headless -s scripts/notices.gd
PATH="$PWD/.tools:$PATH" godot --headless -s scripts/room_crests.gd
version=$(sha256sum build/web/index.pck web/rooms.js | sha256sum | cut -c1-20)
sed "s/EV-BUILD/EV-$version/" web/rooms.js >build/web/rooms.js
sed -i -e '/<\/body>/e cat web/maps.html web/report.html web/credits.html web/rooms.html' build/web/index.html
sed -i "s/rooms.js\"/rooms.js?v=$version\"/" build/web/index.html
python3 scripts/check_notices.py

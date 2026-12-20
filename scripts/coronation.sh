#!/bin/bash
# Local review only. No uploads or copies into build/web.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.tools:$PATH"
mkdir -p build/film build/stills build/review
scene=cinema/coronation.tscn
shots=cinema/coronation.json
if [[ ${1:-} != --encode-only ]]; then
  godot --audio-driver Dummy --resolution 390x844 --fixed-fps 2 "$scene" -- "$shots" 2 stills
  godot --audio-driver Dummy --fixed-fps 24 --write-movie build/film/crown.avi "$scene" -- "$shots" 24
fi
duration=$(python3 -c 'import json; print(sum(s["seconds"] for s in json.load(open("cinema/coronation.json"))["shots"]))')
ffmpeg -y -loglevel error -i build/film/crown.avi -stream_loop -1 -i audio/battle.ogg \
  -map 0:v -map 1:a -t "$duration" -c:v libx264 -preset fast -crf 16 -pix_fmt yuv420p \
  -c:a aac -b:a 192k -af "volume=8dB,afade=in:d=0.5,afade=out:st=$((duration-2)):d=2" \
  -movflags +faststart build/review/Embervale.mp4
for shot in farm:00-007:3.5 breach:01-007:7.9 escort:02-005:10.5 defense:04-004:18 victory:06-001:23.5; do
  IFS=: read -r name still second <<< "$shot"
  cp "build/stills/$still.png" "build/review/phone-$name.png"
  ffmpeg -y -loglevel error -ss "$second" -i build/review/Embervale.mp4 -frames:v 1 "build/review/desktop-$name.png"
done

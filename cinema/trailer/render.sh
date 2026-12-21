#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export PATH="$PWD/.tools:$PATH"
mkdir -p build/trailer
if [[ ${1:-} != --encode-only ]]; then
  runner=()
  if [[ -z ${DISPLAY:-} ]]; then runner=(xvfb-run -a -s "-screen 0 1920x1080x24"); fi
  for name in start rally war end; do
    scene=stage
    if [[ $name == end ]]; then scene=coronation; fi
    "${runner[@]}" godot --audio-driver Dummy --resolution 1280x720 --fixed-fps 24 \
      --write-movie "build/trailer/$name.avi" "cinema/$scene.tscn" -- "cinema/trailer/$name.json" 24
  done
fi
python3 cinema/trailer/edit.py

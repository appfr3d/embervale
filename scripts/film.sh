#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.tools:$PATH"
mkdir -p build
shot=${1:-cinema/valley.json}
fps=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["fps"])' "$shot")
runner=()
if [[ -z "${DISPLAY:-}" ]]; then runner=(xvfb-run -a -s '-screen 0 1440x900x24 -nolisten tcp'); fi
"${runner[@]}" godot --fixed-fps "$fps" --write-movie build/capture.avi cinema/stage.tscn -- "$shot"

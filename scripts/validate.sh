#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.tools:$PATH"
godot --version | grep '^4\.7\.2\.stable'
mkdir -p build
touch build/.gdignore
godot --headless --editor --import >build/import.log 2>&1
godot --headless --quit-after 3 2>&1 | tee build/start.log
if grep -E 'ERROR:|SCRIPT ERROR' build/{import,start}.log; then exit 1; fi

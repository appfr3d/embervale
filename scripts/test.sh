#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/validate.sh
export PATH="$PWD/.tools:$PATH"
for test in suite bridges defenses gates conquest regroup raid workloads mobile production career recovery realms frontier online crown demolition cartography mixer cues score strike spacing picking interface idle orders groups formation formations tactic mend recruits research industry warden thorn wind scouting stone lesson scenario campaign exiles mission first_siege; do
  timeout 60 godot --headless -s "tests/$test.gd" 2>&1 | tee "build/$test.log"
  grep -q 'ALL PASSED' "build/$test.log"
  if grep -E 'ERROR:|SCRIPT ERROR' "build/$test.log"; then exit 1; fi
done
timeout 60 godot --headless --fixed-fps 30 cinema/stage.tscn -- cinema/valley.json 2>&1 | tee build/preflight.log
if grep -E 'ERROR:|SCRIPT ERROR' build/preflight.log; then exit 1; fi
timeout 60 godot --headless --fixed-fps 30 cinema/stage.tscn -- cinema/siege.json 2>&1 | tee build/siege-preflight.log
if grep -E 'ERROR:|SCRIPT ERROR' build/siege-preflight.log; then exit 1; fi

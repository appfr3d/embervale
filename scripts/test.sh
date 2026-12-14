#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/validate.sh
PATH="$PWD/.tools:$PATH" timeout 60 godot --headless -s tests/suite.gd 2>&1 | tee build/test.log
grep -q 'ALL PASSED' build/test.log
if grep -E 'ERROR:|SCRIPT ERROR' build/test.log; then exit 1; fi

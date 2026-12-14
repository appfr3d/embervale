#!/bin/bash
cd "$(dirname "$0")/.." || exit 1
exec python3 -m http.server "${PORT:-3000}" --bind 0.0.0.0 --directory build/web

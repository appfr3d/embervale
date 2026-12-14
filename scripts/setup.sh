#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.7.2
base=https://github.com/godotengine/godot-builds/releases/download/$version-stable/Godot_v$version-stable
templates=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable
mkdir -p .tools "$templates"
if ! (PATH="$PWD/.tools:$PATH"; godot --version | grep -q '^4\.7\.2\.stable'); then
  curl -fLSs --retry 3 "${base}_linux.x86_64.zip" -o .tools/engine.zip
  unzip -o .tools/engine.zip -d .tools
  ln -sf Godot_v$version-stable_linux.x86_64 .tools/godot
fi
if [[ ! -s "$templates/web_nothreads_release.zip" ]]; then
  curl -fLSs --retry 3 "${base}_export_templates.tpz" -o .tools/templates.tpz
  echo "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  .tools/templates.tpz" | sha256sum -c -
  unzip -jo .tools/templates.tpz 'templates/web*.zip' -d "$templates"
fi

#!/bin/bash
# Exports the Aseprite sources in art/src/ to the PNGs the game loads: every layer (hidden ones too) of
# art/src/<group>[_<part>].aseprite becomes art/<group>/<layer>.png at the canvas size. Run after saving a
# source; ARGS: source names to export only those (e.g. tools/export_art.sh stillglass fish).
set -euo pipefail
cd "$(dirname "$0")/.."
ASE="${ASEPRITE:-$HOME/Library/Application Support/Steam/steamapps/common/Aseprite/Aseprite.app/Contents/MacOS/aseprite}"
if [ ! -x "$ASE" ]; then echo "Aseprite not found: set ASEPRITE=/path/to/aseprite" >&2; exit 1; fi
names=("$@")
if [ ${#names[@]} -eq 0 ]; then
  for f in art/src/*.aseprite; do names+=("$(basename "$f" .aseprite)"); done
fi
for n in "${names[@]}"; do
  group="${n%%_*}"
  mkdir -p "art/$group"
  "$ASE" -b --all-layers "art/src/$n.aseprite" --split-layers --save-as "art/$group/{layer}.png"
  echo "exported $n -> art/$group/"
done

#!/bin/bash
# Every screen at every device shape (DeviceSim's list), into one contact sheet per screen: a playthrough (the
# tuning, the card, Odile's note, typing with the phone keyboard up, the report) and tools/shapes.gd (the lake,
# the pages, the map, the menu, the call, a busy report). Quiet windows, off the screen. Takes a few minutes.
#   tools/shapes.sh [out dir] [device keys...]     default out: /tmp/merrimoon-shapes, every device
#   PARTS=shapes (or playthrough) runs only that half. Test what the change can break: a text or one-screen
#   change wants one or two devices and one part, not the whole sweep.
# Needs Python 3 with Pillow for the sheets.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
OUT=${1:-/tmp/merrimoon-shapes}
shift || true
WANT="$*"
rm -rf "$OUT"
mkdir -p "$OUT"
QUIET=(--path . --audio-driver Dummy --position 9000,9000 --disable-vsync)
"$GODOT" --headless --path . -s tools/devices.gd 2>/dev/null | grep '^DEVICE ' | while read -r _ key w h; do
	if [ -n "$WANT" ] && [[ " $WANT " != *" $key "* ]]; then
		continue
	fi
	echo "== $key (${w}x${h})"
	mkdir -p "$OUT/$key"
	if [ "${PARTS:-all}" != shapes ]; then
		MERRIMOON_DEVICE=$key OUT="$OUT/$key/" SPEED=4 "$GODOT" "${QUIET[@]}" --resolution "${w}x${h}" \
			-s tools/playthrough.gd >"$OUT/$key/playthrough.log" 2>&1 || echo "   playthrough failed: $OUT/$key/playthrough.log"
	fi
	if [ "${PARTS:-all}" != playthrough ]; then
		MERRIMOON_DEVICE=$key OUT="$OUT/$key/" SPEED=4 "$GODOT" "${QUIET[@]}" --resolution "${w}x${h}" \
			-s tools/shapes.gd >"$OUT/$key/shapes.log" 2>&1 || echo "   shapes failed: $OUT/$key/shapes.log"
	fi
	grep -h "SCRIPT ERROR" -A1 "$OUT/$key/"*.log | head -4 || true
done
python3 -I tools/shapes_sheet.py "$OUT"
echo "sheets in $OUT/sheets"

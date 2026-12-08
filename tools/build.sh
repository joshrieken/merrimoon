#!/bin/bash
# A playtest build: macOS and Windows exported (release), zipped and named by version, in build/. The version is
# project.godot's application/config/version; bump it before a build that goes out, so a bug report says which.
#   tools/build.sh            both
#   tools/build.sh macOS      one (macOS, Windows or Web, as export_presets.cfg names them)
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
WANT=${*:-macOS Windows}
mkdir -p build
for p in $WANT; do
	low=$(echo "$p" | tr '[:upper:]' '[:lower:]')
	rm -rf "build/$low"
	mkdir -p "build/$low"
	echo "== $p $VERSION"
	"$GODOT" --headless --path . --export-release "$p" >"build/$low.log" 2>&1 || { tail -20 "build/$low.log"; exit 1; }
	grep -E "ERROR" "build/$low.log" | grep -v "resources still in use" | head -5 || true
	out="build/Merrimoon-$VERSION-$low.zip"
	rm -f "$out"
	case $p in
	macOS) cp "build/macos/Merrimoon.zip" "$out" ;;
	*) (cd "build/$low" && zip -qr "../Merrimoon-$VERSION-$low.zip" .) ;;
	esac
	echo "   $out ($(du -h "$out" | cut -f1))"
done

#!/bin/sh
# The whole check, before a commit: format, lint, compile, tests (PORT.md "Code checks"). Needs gdtoolkit 4
# (pip install "gdtoolkit==4.*"). Exits non-zero at the first step that fails.
#   tools/check.sh          check only
#   tools/check.sh --fix    format the code first
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
DIRS="scripts screens tests tools"
if [ "$1" = "--fix" ]; then
	gdformat --line-length 120 $DIRS
fi
echo "== format"
gdformat --check --line-length 120 $DIRS
echo "== lint"
gdlint $DIRS
echo "== compile"
if "$GODOT" --headless --path . --quit-after 5 2>&1 | grep -A1 "SCRIPT ERROR"; then
	exit 1
fi
echo "== tests"
out=$("$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gexit 2>&1)
echo "$out" | grep -E "Passing Tests|Failing Tests" || true
if echo "$out" | grep -qE "Failing Tests|SCRIPT ERROR"; then
	echo "$out" | grep -E "\[Failed\]|SCRIPT ERROR" -A2
	exit 1
fi
echo "all good"

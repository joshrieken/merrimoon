#!/bin/sh
# Puts the web demo up at https://merrimoon.lowcalcalzonezone.com/play/ (behind a password; deploy/web/).
#   tools/publish_web.sh            export the Web build, upload it and the server files, (re)start the server
# The first time, set the password on the server before anyone visits (the script stops until it's set):
#   ssh -t deploy@207.244.249.148 /opt/merrimoon-play/set-password.sh
# Nothing here is a release of the web game; it touches only /opt/merrimoon-play on the server.
set -eu
cd "$(dirname "$0")/.."
SERVER=deploy@207.244.249.148
DIR=/opt/merrimoon-play
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}

echo "== export"
/bin/rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --path . --export-release Web build/web/index.html >/dev/null 2>&1
test -s build/web/index.pck || { echo "The export failed (no build/web/index.pck)."; exit 1; }
du -sh build/web

echo "== upload"
ssh "$SERVER" "mkdir -p $DIR/site"
rsync -a deploy/web/compose.yaml deploy/web/nginx.conf deploy/web/set-password.sh "$SERVER:$DIR/"
rsync -a --delete --exclude .playwright-mcp build/web/ "$SERVER:$DIR/site/"

if ! ssh "$SERVER" "test -s $DIR/htpasswd"; then
    echo "No password yet. Set one, then run this again:"
    echo "  ssh -t $SERVER $DIR/set-password.sh"
    exit 1
fi

echo "== start"
ssh "$SERVER" "cd $DIR && docker compose up -d --quiet-pull 2>&1 | tail -2"
code=$(curl -s -o /dev/null -w '%{http_code}' https://merrimoon.lowcalcalzonezone.com/play/)
echo "https://merrimoon.lowcalcalzonezone.com/play/ answers $code (401 = asking for the password, as it should)"

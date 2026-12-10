#!/bin/sh
# Sets the web demo's password (the name is "merrimoon"). Run on the server in /opt/merrimoon-play; it asks for the
# password twice without showing it, writes ./htpasswd (bcrypt), which nginx reads, and reloads nginx.
set -eu
cd "$(dirname "$0")"
stty -echo
printf "New password: "; read -r pw; printf "\n"
printf "Again: "; read -r again; printf "\n"
stty echo
[ -n "$pw" ] || { echo "Empty: nothing changed."; exit 1; }
[ "$pw" = "$again" ] || { echo "They differ: nothing changed."; exit 1; }
printf '%s' "$pw" | docker run --rm -i httpd:2.4-alpine htpasswd -niB merrimoon > htpasswd.new
mv htpasswd.new htpasswd
chmod 644 htpasswd
docker compose exec -T play nginx -s reload >/dev/null 2>&1 || true
echo "Password set. The name to type is: merrimoon"

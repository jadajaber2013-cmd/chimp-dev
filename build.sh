#!/usr/bin/env bash
# Builds both versions of the app from index.html (the dev source).
#   client.html            - the client version, to open locally
#   publish/chimp-dev.html - Chimp Dev, ready to publish as an artifact
#   publish/client.html    - ChimpChamp (client), ready to publish as an artifact
# The publish copies drop the outer <html>/<head>/<body> tags, which the artifact viewer adds itself.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p publish

strip_page() {
  sed -E '/^<!doctype html>$/d; /^<html lang="en">$/d; /^<\/?head>$/d; /^<meta charset="utf-8">$/d; /^<meta name="viewport"/d; /^<body>$/d; /^<\/body>$/d; /^<\/html>$/d'
}
to_client() {
  sed -e "s|^const APP_MODE = 'dev';|const APP_MODE = 'client';|" -e 's|<title>Chimp Dev</title>|<title>ChimpChamp</title>|'
}

grep -q "^const APP_MODE = 'dev';" index.html || { echo "index.html must have APP_MODE = 'dev'"; exit 1; }
to_client < index.html > client.html
strip_page < index.html > publish/chimp-dev.html
to_client < index.html | strip_page > publish/client.html
# Published copies carry their pictures and food list inside the page (see embed.js).
node embed.js publish/chimp-dev.html
node embed.js publish/client.html
echo "built: client.html, publish/chimp-dev.html, publish/client.html"
grep -o "<title>[^<]*</title>\|const APP_MODE = '[a-z]*'" client.html publish/*.html
# Client repo (../Client) gets the client page as index.html, plus its pictures and food list.
C="../Client"; mkdir -p "$C"
cp client.html "$C/index.html"; cp foods.json "$C/"; rm -rf "$C/assets"; cp -r assets "$C/"
echo "copied client to $C"
# The client repo's page carries its pictures and food list inside it too, so it works even when only index.html is downloaded.
node embed.js "$C/index.html"
# app.html is Chimp Dev as one file with everything inside, to open straight from a download.
cp index.html app.html; node embed.js app.html

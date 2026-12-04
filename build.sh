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
# app.html is Chimp Dev as one file with everything inside, to open straight from a download.
cp index.html app.html; node embed.js app.html

# The ChimpChamp website (the Client repo, put online by Cloudflare Pages):
#   /            landing page with the promo video and the Download button (site/landing.html)
#   /app/        the client app, installable, with its pictures and food list inside
#   /api/chat    the AI server that keeps the Gemini key secret (site/functions/api/chat.js)
C="../Client"
mkdir -p "$C/app" "$C/functions/api" "$C/icons" "$C/img"
cp site/landing.html "$C/index.html"
cp site/sw.js site/manifest.webmanifest "$C/"
cp site/functions/api/chat.js "$C/functions/api/"
cp site/icons/* "$C/icons/"; cp site/img/* "$C/img/"
cp ../Video/chimpchamp-promo.mp4 "$C/promo.mp4"
sed -e 's|^<title>ChimpChamp</title>$|<title>ChimpChamp</title>\n<link rel="manifest" href="/manifest.webmanifest">\n<link rel="apple-touch-icon" href="/icons/apple-touch-icon.png">\n<meta name="apple-mobile-web-app-capable" content="yes">\n<script>if ("serviceWorker" in navigator \&\& location.protocol === "https:") navigator.serviceWorker.register("/sw.js").catch(() => {});</script>|' client.html > "$C/app/index.html"
grep -q 'rel="manifest"' "$C/app/index.html" || { echo "install tags missing from app page"; exit 1; }
node embed.js "$C/app/index.html"
cp "$C/app/index.html" "$C/ChimpChamp.html"
echo "website built in $C"

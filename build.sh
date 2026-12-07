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

# The ChimpChamp website (the Client repo; Cloudflare runs "npx wrangler deploy" on every push):
#   public/          what visitors get: landing page (site/landing.html), the app in public/app/, icons, pictures, promo video
#   worker.js        serves public/ and runs Chimp's AI at /api/chat (functions/api/chat.js, Cloudflare Workers AI)
#   wrangler.jsonc   Cloudflare settings, including the AI binding
C="../Client"; P="$C/public"
mkdir -p "$P/app" "$P/icons" "$P/img" "$C/functions/api"
cp site/landing.html "$P/index.html"
cp site/sw.js site/manifest.webmanifest "$P/"
cp site/icons/* "$P/icons/"; cp site/img/* "$P/img/"
cp ../Video/chimpchamp-promo.mp4 "$P/promo.mp4"
cp site/functions/api/chat.js "$C/functions/api/"
cp site/worker.js site/wrangler.jsonc "$C/"
sed -e 's|^<title>ChimpChamp</title>$|<title>ChimpChamp</title>\n<link rel="manifest" href="/manifest.webmanifest">\n<link rel="apple-touch-icon" href="/icons/apple-touch-icon.png">\n<meta name="apple-mobile-web-app-capable" content="yes">\n<script>if ("serviceWorker" in navigator \&\& location.protocol === "https:") navigator.serviceWorker.register("/sw.js").catch(() => {});</script>|' client.html > "$P/app/index.html"
grep -q 'rel="manifest"' "$P/app/index.html" || { echo "install tags missing from app page"; exit 1; }
# QR code visitors go to the download page first (see site/app-head.html). Only the /app/ page gets this.
sed -i '/<link rel="manifest"/r site/app-head.html' "$P/app/index.html"
node embed.js "$P/app/index.html"
# backup copy of the food list next to the app, in case a browser skips the one inside the page
cp foods.json "$P/app/foods.json"
cp "$P/app/index.html" "$P/ChimpChamp.html"
echo "website built in $C"

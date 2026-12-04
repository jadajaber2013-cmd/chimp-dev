# Chimp Dev (ChimpChamp developer version)

ChimpChamp is a fitness app for teen student-athletes, made for an MYP Personal Project. Chimp is the AI coach.

- **To use the app, open `app.html`.** It has all its pictures and the food list inside, so it works on its own.
- `index.html` is the source for the whole app (Chimp Dev mode). It needs the `assets` folder and `foods.json` next to it.
- Run `bash build.sh` to make the client version and the publish copies. It also copies the client into `../Client`, which is its own repo.
- `publish/chimp-dev.html` is the single-file page published as a Claude artifact.
- `site/` is the website: the landing page, install files, icons, and `functions/api/chat.js` (the AI server, Cloudflare Workers AI). `build.sh` puts it together in `../Client`, which Cloudflare Pages puts online. Setup steps are in the Client README.
- `foods.json` is the food database (USDA SR Legacy); food photos are from Wikimedia Commons under free licences.

Chimp's AI, cloud save and voice messages work only when the page runs as a Claude artifact. Opened anywhere else, Chimp uses built-in offline replies.

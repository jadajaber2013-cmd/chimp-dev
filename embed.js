// Embeds every picture in assets/ and the food list (foods.json) into a built page, so the published
// artifact is one self-contained file that loads its images everywhere, including the Claude phone app.
// Usage: node embed.js <page.html>   (edits the file in place)
const fs = require('fs'), path = require('path');
const page = process.argv[2];
const dir = __dirname;
const types = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg' };
const assets = {};
for (const name of fs.readdirSync(path.join(dir, 'assets')).sort()) {
  const t = types[path.extname(name).toLowerCase()]; if (!t) continue;
  assets[name] = `data:${t};base64,` + fs.readFileSync(path.join(dir, 'assets', name)).toString('base64');
}
const foodsFile = path.join(dir, 'foods.json');
const foods = fs.existsSync(foodsFile) ? fs.readFileSync(foodsFile, 'utf8') : 'null';
const js = (v) => (typeof v === 'string' ? v : JSON.stringify(v)).replace(/</g, '\\u003c');
const block = `<script>window.EMBED_ASSETS=${js(assets)};window.FOOD_DB_INLINE=${js(foods)};</script>\n`;
let html = fs.readFileSync(page, 'utf8');
const at = html.indexOf('<script>\n// \'dev\'');
if (at < 0) throw new Error('main script not found in ' + page);
html = html.slice(0, at) + block + html.slice(at);
fs.writeFileSync(page, html);
console.log(`embedded ${Object.keys(assets).length} pictures + foods.json into ${path.basename(page)}: ${(fs.statSync(page).size / 1048576).toFixed(2)} MB`);

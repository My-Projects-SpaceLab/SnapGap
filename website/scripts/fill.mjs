// Fills {{KEY}} in the pages from site.config.json, and writes public/app-ads.txt.
// The page sources are in pages/; the filled pages are written next to index.html for Vite.
import fs from "node:fs";
const cfg = JSON.parse(fs.readFileSync("site.config.json", "utf8"));
for (const f of fs.readdirSync("pages")) {
  let s = fs.readFileSync("pages/" + f, "utf8");
  s = s.replace(/\{\{(\w+)\}\}/g, (m, k) => (k in cfg ? String(cfg[k]) : m));
  fs.writeFileSync(f, s);
}
// app-ads.txt: Google's authorised seller line for AdMob (must be at the root of the website)
fs.writeFileSync("public/app-ads.txt", `google.com, ${cfg.ADMOB_PUBLISHER_ID}, DIRECT, f08c47fec0942fa0\n`);
console.log("pages filled, app-ads.txt written");

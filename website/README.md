# SnapGap website

A home page (three.js galaxy), a Privacy Policy, Terms of Service and `app-ads.txt`.

- **Fill in** `site.config.json`: your contact email, the developer name, and the game links once they exist.
- **Build:** `npm install`, then `npm run build`. The site is in `dist/`.
- **Try it locally:** `npm run build`, then `npx vite preview`, and open http://localhost:4173.
- **Page sources** are in `pages/`. `{{KEY}}` is replaced from `site.config.json`. Don't edit the copies made in this folder.
- `app-ads.txt` is written from `ADMOB_PUBLISHER_ID`. It must be at the root of the domain that you list as the developer website on Google Play.

Hosting (free, with the root of a domain, so app-ads.txt works): Cloudflare Pages, Netlify or Vercel.
Connect the GitHub repo with root directory `website`, build command `npm run build`, and output `dist`.

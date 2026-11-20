# Release and packaging checklist (reference)

Owner rule: nothing is pushed, uploaded, deployed or announced without the owner. Prepare the kit, stop, let the owner (or an explicit instruction) run the manual steps. Tebex and the Cfx portal are manual (browser, Cloudflare check needs the owner).

## 0. Before packaging

1. Reviewer GO (fresh Claude reviewer) on the branch `script/ghiaccio_<name>`; tests green (`lua tests/run.lua`, `npm run build`).
2. Installed and owner-tested in game on GhiaccioTest (esx, qb, qbox). Untested items listed in `docs/SPIKE.md`.
3. Pre-release security audit done (`references/security-audit.md`).
3b. Version bumped in `fxmanifest.lua` (and `S.VERSION`, `web/package.json`), CHANGELOG entry (English, bullet list per area), README it+en updated. Cfx rejects a re-upload with the same fxmanifest version: even doc-only changes bump (HUD 1.0.1 was docs only).
4. No forbidden content in the package: `node_modules`, `tests`, `tools`, `docs`, `src`, `.git*`, `package*.json`, `vite.config.*`, `tsconfig*`, `PLAN*.md`, `*.log/*.map/*.bak/*.tmp`, `.blend`, DDS/FBX sources, `_props_src`, `dev-assets`. (Escrow_ignore lists tools/tests/docs, but the customer zip omits them.)

## 1. Zip

Use the product's `tools/release-<name>.ps1` (model: `ghiaccio_pack_hud/tools/release-hud.ps1`):
- reads version from `fxmanifest.lua` (`^version '...'`), refuses a pre-release (`-`) version;
- builds web only with `-Build` or if `web/dist/index.html` is missing (`npm ci` + `npm run build`);
- copies runtime files only into `dist-release/_staging/<name>/`: manifest, configs, READMEs, CHANGELOG, LICENSES, adapters, bridge, client, server, shared, locales, `web/dist`, assets, `stream`, and an empty `data/.gitkeep`;
- fails on forbidden files and on manifest references (ui_page, shared/server/client/files blocks) missing from staging;
- writes `dist-release/<name>_v<version>.zip` with .NET `ZipArchive` (NOT `Compress-Archive`: PS 5.1 writes `\` in entry names), top-level folder = resource name.
Copy the zip to `D:/Lavori/FiveM/InVendita/`, update `InVendita/LEGGIMI.txt` (product, version, price EUR/USD, Tebex package, Cfx asset, SHA256), move the old zip to `InVendita/_old/`. `dist-release/` and `*.zip` are git-ignored.

Multi-resource product (radio + `ghiaccio_radio_props`): both folders in one zip, props start BEFORE the script (documented), props resource has only manifest + `stream/` (no escrow_ignore needed). Unverified: whether the Cfx portal accepts two resources in one asset; fallback is moving props into `stream/` of the main resource with `data_file 'DLC_ITYP_REQUEST'`.

## 2. Cfx.re (portal.cfx.re, Assets > Upload; Keymaster)

- Asset name = resource folder name; one asset per product; new versions are uploaded to the SAME asset.
- Description one paragraph in English ("... by GhiaccioScripts. ... Cfx.re Asset Escrow, open config.").
- Escrow processes client/server/shared; check the escrowed build on a server with the GRANTED asset (start order: dependencies, framework, props, script). Console must print framework / inventory / storage.
- Post in Cfx Releases: 48 h between posts, no sale promo wording, no asking for reviews, Yes/No feature table rows; buy link choice (site vs Tebex) is an owner decision, our default is the site.
- Browser upload limit 10 MB for media: big videos go via YouTube.

## 3. Tebex (creator.tebex.io, manual)

- Package title `Ghiaccio <Name>`, category Script, store currency USD with Italy regional override EUR; Description in HTML (source mode): what it does, frameworks, requirements, Protection (Asset Escrow), Delivery (Granted Assets on Cfx account), Support and updates free on Discord, line `Prezzo / Price`.
- Link the Cfx asset (asset-grant option), cover image = `thumb_en.png`, video = YouTube.
- Discord action "assign role" `<Product> Owner` (role must exist first; dropdown can be cached: known issue).
- Packages to date: WE 7800950, HUD 7812381, Radio 7821544, Multichar 7821548; bundles and Ghiaccio Pass in category 3506784 / 3506792 (see memory). Tebex Plugin API key = game-server secret, never the webstore private key.
- Prices: WE 20 EUR / 22.99 USD, HUD 25 / 28.99, Radio 15 / 17.99, Multichar 25 / 29.99.

## 4. Site, docs, bot (branch `release/<name>`, then merge + push by the owner)

- `ghiaccio_site` (Vercel; does NOT auto-deploy on push: `npx vercel@latest --prod`): `site.config.ts` set `<NAME>_PACKAGE_ID` and `<NAME>_YOUTUBE_ID` (remove `TODO_TEBEX_URL`), product page `/scripts/ghiaccio-<name>`, docs `/docs/<name>/overview` (NOT `/docs/<name>`: 404). `npm run lint && npm run build`.
- `ghiaccio_docs` (private repo, GitBook en/ + it/ spaces, `gitbook-docs.yaml`): replace `TODO_TEBEX_SLUG`; buy links point to the site.
- `ghiaccio_bot`: `config/server.json` `packageId`, `packageBundles` map; run `scripts/reseed.js` / `/setup` to create the `<Product> Owner` role, rank it under the Tebex bot role; restart bot (`start-bot.cmd`).
- Release post: `node scripts/post-release.js <name> <version> <notes.md>` (`--no-ping` optional); notes: bold headline, bullets, `15 EUR / $17.99 - https://ghiaccio-site.vercel.app/scripts/ghiaccio-<name>`, docs link, "Support and updates: free, here on Discord".
- Tag the repo `<name>-vX.Y.Z`; push branches + tag only after the owner OKs. Radio repo currently has no remote.

## 5. After the release

Real test purchase with a 100% coupon (site `/admin/coupons`): Cfx grant, Discord role, `/claim`, ticket product select. Updates are free for life (Keymaster). Refunds only when the script is broken and unfixable; tickets answered within 48 h. YouTube description includes the CC0 CREDITS from the promo.

## Promo media

Fable agents build promo videos from the REAL NUI captured in mock mode (animated graphics only) into `D:/Lavori/FiveM/ghiaccio_media/<name>_promo/out` (16x9 + 9x16, IT + EN, thumbs, CREDITS.txt, CC0 audio). Reviewer GO, owner uploads. Do not show features the product does not have (battery glyph on radio prop screen was flagged).

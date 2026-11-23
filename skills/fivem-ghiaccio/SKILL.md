---
name: fivem-ghiaccio
description: Conventions for building commercial FiveM / Cfx.re resources for the GhiaccioScripts brand (ESX, QBCore, Qbox, standalone; NUI React/Vite; oxmysql; Cfx Asset Escrow; Tebex). Use ONLY when creating, reviewing, fixing, packaging or releasing a FiveM resource or GhiaccioScripts product (fxmanifest.lua, Lua client/server scripts, NUI, bridges, escrow_ignore, Cfx portal, Tebex). Not for Roblox, Unity or generic web work.
---

# fivem-ghiaccio: how WE build FiveM resources

Mined from D:/Lavori/FiveM (ghiaccio_hud, ghiaccio_radio, ghiaccio_echo, ghiaccio_bodycam, ghiaccio_multichar, ghiaccio_weaponeditor, ghiaccio_oxdesigner). Newest and cleanest reference: **ghiaccio_echo** (`ghiaccio_pack_echo/ghiaccio_echo`), then radio, then hud. When in doubt, open the same file in echo and copy the pattern. Do not invent a different structure.

Details live in `references/`:
- `references/skeleton-and-bridges.md` full manifest, folder tree, bridge/adapter contract, config split, locales, DB.
- `references/nui-and-esc.md` NUI messaging, Vite/CSP, mock mode, the ESC guard code.
- `references/security-and-performance.md` request dispatcher, validation checklist, rate limits, loops, resmon.
- `references/release-checklist.md` packaging, escrow, Cfx portal, Tebex, site, docs, Discord, versioning.
- `references/pitfalls.md` bugs we actually hit, with the cause. Read before reviewing or debugging.
- `references/security-audit.md` pre-release security audit checklist (dupes, backdoors, HTTP handlers, integer wrap). Run before every sale zip.

## PRIORITY #1: resmon as low as possible (owner rule, 2026-11-23)

Every script we build has, as its main goal, the **lowest possible resmon on BOTH client and server** and very high optimization. This beats features and convenience: if a feature costs resmon, make it event-driven, cheaper, optional (config off by default) or drop it.
- Design for 0.00 ms at rest on client AND server: no idle threads, no polling when an event, state bag, export or callback exists. Prefer events/state bags > slow polling > fast polling.
- Every loop must justify its Wait; the longest Wait that still feels right. `Wait(0)` only while drawing/disabling controls, and only while that UI is open.
- Server: no per-tick loops over all players unless unavoidable; time-slice, cache, batch DB writes, latent events for big payloads, no work for players who are not involved.
- Client: cache natives and player ped/vehicle, distance checks before expensive natives, NUI messages only on change, no per-frame allocations/string building.
- Every spec (`docs/plans/<name>.md`) states client + server resmon targets; every reviewer pass checks for loops/polling/GC churn as NO-GO items; README "Performance" lists measured `resmon 1` numbers (client and server).
- See "Performance rules" below and `references/security-and-performance.md`.

## Brand and wording (hard rules)

- Brand: **GhiaccioScripts** or **Ghiaccio Scripts**. NEVER "Ghiaccio FiveM Scripts", "GHIACCIO FIVEM SCRIPTS", "Ghiaccio . FiveM Scripts".
- fxmanifest `author 'GhiaccioScripts'` (WE and OX still say "Ghiaccio Developments": legacy, fix when touched).
- Product names: "Ghiaccio HUD", "Ghiaccio Radio", "Ghiaccio Echo", "Ghiaccio Multichar", "Ghiaccio Weapon Editor". Resource folder `ghiaccio_<name>`.
- Public "where to buy" links (Discord, docs, release notes, videos, FAQ, marketing) ALWAYS go to `https://ghiaccio-site.vercel.app` product pages, never to Tebex (customers must be able to use discount codes on the site). Tebex URLs/package ids only in internal config.
- Prices always shown in EUR and USD (e.g. 15 EUR / $17.99). Never claim features the script does not have (every README has a "What it does NOT do" section; bodycam does not record video, say so).
- Language: it + en for locales, README.md (it) + README.en.md, CHANGELOG.md in English. Code comments are English (older files mix Italian; new code English).
- No secrets, tokens, webhooks, IPs, customer data in the repo. A leaked secret in `.env.example` happened once: rotate and revert.

## Resource skeleton (one resource = one folder, one git branch `script/ghiaccio_<name>`)

```
ghiaccio_<name>/
  fxmanifest.lua  config.lua  config_server.lua  CHANGELOG.md  README.md  README.en.md
  bridge/init.lua  bridge/{client,server}/{esx,qbcore,qbox,standalone}.lua  bridge/server/inventory.lua
  adapters/<thing>/<impl>.lua      -- third-party integrations (voice, fuel, status, seatbelt)
  shared/{util,schema,...}.lua     -- pure helpers, event names, limits, version
  server/ratelimit.lua db.lua db/migrate.lua db/migrations/001_init.lua ... exports.lua main.lua
  client/net.lua nui.lua state.lua ... exports.lua main.lua
  locales/it.lua en.lua
  web/ (Vite + React + TS: src/, public/, dist/ committed, tests/, tools/)
  tests/ (pure Lua: run.lua, mocks.lua, sim/)   docs/ (SPIKE.md, plans/, screens/)
```

Manifest header (copy from echo):

```lua
fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'ghiaccio_echo'
author 'GhiaccioScripts'
description 'Ghiaccio Echo: ... per ESX, QBCore, Qbox e standalone'   -- Italian one-liner, ends with the framework list
version '1.0.0'                                                       -- bump on EVERY Cfx upload
ui_page 'web/dist/index.html'
```

Rules:
- Global namespace table per resource with a short prefix: `GEC` (echo), `GHUD`, `GWE`; `Config` shared; `Locales`.
- Script order: `shared_scripts` (config, locales, util, schema, `bridge/init.lua`) then bridges, then modules, `main.lua` **last** (comment `-- last`).
- `config_server.lua` is a SERVER script (never replicated). `config.lua` is shared and downloaded by every player.
- Optional deps are NOT in the manifest: use `exports.oxmysql` / `GetResourceState`. Only a hard dependency gets `dependency 'x'` (radio: pma-voice).
- `escrow_ignore` always: `config.lua`, `config_server.lua`, `bridge/**/*`, `adapters/**/*`, `locales/*`, `tools/**/*`, `tests/**/*`, `docs/**/*` (+ `data/*`, `stream/**/*`, `LICENSES/*` when present). client/server/shared stay encrypted.
- `files { 'web/dist/**/*' }`. Never put non-asset files in `stream/` (they get streamed).

## Framework bridge pattern

One detect function, one registry, identical interface per framework; core code never calls `exports['qb-core']` directly.

```lua
B.order = { 'qbox', 'qbcore', 'esx' }   -- Qbox `provide`s qb-core: check it BEFORE QBCore
B.resources = { qbox = 'qbx_core', qbcore = 'qb-core', esx = 'es_extended' }
-- Config.Framework = 'auto' | 'esx' | 'qbcore' | 'qbox' | 'standalone'; forced-but-missing -> standalone + warning
function B.current() ... GEC.Bridges[side][name] or GEC.Bridges[side].standalone end
```

- Server bridge interface: `name, license(src), isAdmin(src), inGroup(src, g), getName(src), getJob(src), onJobChange(fn), onLogout(fn), registerUsable(item, fn)`.
- Client bridge: `init(emit)`, events `loaded | unloaded | dead`, `isLoaded()`, `isDead()`.
- Resolve the framework object on each call (`pcall(exports.es_extended.getSharedObject)`): the framework may start after us.
- Standalone must always work: ACE only, FiveM name, no job. Admin = ACE `ghiaccio_<name>.admin` OR `Config.AdminGroups`, decided on the server.
- Inventory (`ox | qb | qs | esx | none`) and target (`ox | qb | none`) are separate auto-detected backends with the same `Config.X = 'auto'` pattern. State honestly what is NOT TESTED (qs-inventory).
- Third-party voice/fuel/status/seatbelt: `adapters/` using only the other resource's exports and events, never modify it (pma-voice rule).

## Config and locales

- Config is documented inline: every key has a comment with allowed values. Defaults: `Config.Locale = 'it'`, `Config.Framework = 'auto'`, `Config.Debug = false`.
- Commands + default keys in one table; `''` disables; no numpad defaults (owner rule); register with `RegisterKeyMapping` so players rebind. Keys already used by our products: F4 F5 (radio), F7 (hud), HOME/F9/F10/END (bodycam, shelved), PAGEUP (echo scanner). Check before assigning.
- Everything configurable by the server dev (config) AND per player where it makes sense (settings in KVP or DB).
- Locales: `Locales.it` / `Locales.en`, flat keys `['err.rate_limited']`, identical key sets (a test `t_locales.lua` compares them). Server returns error CODES, client maps `err.<code>` to text.
- Webhook URLs, secrets, API keys: `config_server.lua` or a convar, never `config.lua`.

## Database

- oxmysql optional via `exports.oxmysql` wrapped in a promise with 10 s timeout (`GEC.DB.query/execute/scalar/insert`), `Config.Database = 'auto' | true | false`; false or missing means KVP fallback. Never `@oxmysql/lib/MySQL.lua` in the manifest.
- Tables auto-created by a Lua migration runner: `server/db/migrations/NNN_name.lua`, table `ghiaccio_<name>_migrations(version, name, applied_at)`, idempotent, `CREATE TABLE IF NOT EXISTS`, utf8mb4, InnoDB. No manual SQL file required for customers.
- Always parameterised queries (`?`), never string-concatenate player input. Serialize writes (lock) when using await storage.
- File writes: verify by re-reading, not by the return of `SaveResourceFile`.

## NUI (summary; see reference)

React 18 + TypeScript + Vite, no UI library, single bundle, `base: './'`, `dist/` committed (customers have no node). One I/O module `nui.ts` (`post(name, payload)`, mock outside FiveM). Lua sends `{action, data}` via `SendNUIMessage`; NUI callbacks always answer `{ ok = true, ... }` or `{ ok = false, error = '<localized>' }`. Build adds a strict CSP meta. Wait for a NUI `ready` handshake before sending state. Every NUI close must go through the ESC guard (pitfall #1, it bit us in HUD, WE, MC, radio and echo).

## Security rules (summary; checklist in reference)

1. The server decides everything: permission, distance, item, job, cooldown. Never trust a client-sent identity, coordinates, amounts or ids.
2. One request event per resource: `ghiaccio_<name>:req (reqId, name, payload)` answered on `:res (reqId, ok, valueOrCode)`. Dispatcher order: **rate limit -> payload shape -> permission -> action**, handler in `pcall`.
3. Rate limit BEFORE any other check (even unknown actions), config-driven `{ window = s, max = n }`, cleared on `playerDropped`.
4. Validate types with `isFinite/isInt`, clamp ranges, `cleanText(s, max)`, reject NaN/inf/-0, cap JSON depth/size BEFORE decode, cap collection sizes.
5. Rejections logged server-side with per-player budget, never forwarded to Discord (flood of rejects must not erase the audit log). `noMentions()` on text sent to webhooks.
6. Identity from server (`GetPlayerIdentifierByType(src,'license')`), never from payload.
7. Admin/staff via ACE `ghiaccio_<name>.admin|staff` or `Config.AdminGroups`, checked each call.
8. Requires OneSync? Say so; disable the resource with a console warning if absent.

## Performance rules (summary)

- Targets measured with `resmon 1`: idle on foot <= 0.02 ms, in vehicle <= 0.06 ms (HUD); radio/echo 0.00 ms at rest (no thread when nothing active); echo scanner <= 0.08 ms; replay <= 0.60 ms.
- Threads exist only while needed (start on open/enter, die on close/leave). Never `Wait(0)` unless drawing or disabling controls. Typical waits: loop 300 ms, nav 500 ms, slow 2000 ms, vehicle 100 ms.
- Protect every loop iteration with a guard (`GHUD.guard(name, fn)` = pcall, log max 1 error per name per 10 s) so one error never kills the loop.
- Server heavy work is time-sliced (`Wait(0)` each tick, budget ms per tick), with memory budgets and ordered degradation. Use `os.nanotime` for slice timing.
- Cache natives; no per-frame string building; avoid GC churn in hot paths. Release models/dicts/entities after use; clean up on `onResourceStop` and `playerDropped`.

## Testing

Pure-Lua tests that run offline: `lua tests/run.lua`, `lua tests/sim/run.lua`, plus `t_manifest` (manifest refs exist), `t_locales`, `t_contract` (schema events). NUI: `npm run build` (= `tsc --noEmit && vite build`). In-game checks that cannot be automated go in `docs/SPIKE.md` as numbered items for the owner; say clearly "untested in-game" in reports.

## Workflow around a product

Spec in `docs/plans/<name>.md` (Opus) -> build (Sonnet) -> reviewer pass (NO-GO items fixed, repeat until GO) -> install on GhiaccioTest (`D:/Lavori/FiveM/GhiaccioTest/server-esx|qb|qbox`, back up cfg first, `server.cfg.bak_<name>_<date>`) -> owner in-game test -> release (see reference). No push/release/upload/site deploy without the owner. Commits local on `script/ghiaccio_<name>`; message style `fix(<name>): ...`, `release(<name>): vX.Y.Z ...`. Only the main session merges, commits or pushes; subagents report.

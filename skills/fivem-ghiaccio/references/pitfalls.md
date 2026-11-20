# Pitfalls we actually hit (reference)

Each item: symptom, cause, rule. Source commits are in the product repos under D:/Lavori/FiveM/ghiaccio_pack*.

1. **Esc opens the GTA pause menu/map while a NUI is open** (HUD, WE, MC, radio, echo). Esc closes the NUI on key down, the game then handles press/release. Rule: ESC guard (disable 199/200 while open and until released + 500 ms). See `nui-and-esc.md`.
2. **Native BOOL compares** (HUD 3dab007): `IsRadarHidden() == true` is never true because natives return 1/0. Rule: `U.nativeBool` everywhere (radar, engine, pause, death, ACE).
3. **Loop killed by one error**: unprotected `CreateThread` loops died silently. Rule: `GHUD.guard(name, fn)` per iteration, bridge listeners in `pcall`, log max 1 per 10 s.
4. **State lost after relog/logout**: radar off at logout never re-enabled, vehicle/cruise state stale. Rule: a `Life` handler on `unloaded` closes UIs and resets state; on `loaded` re-reads everything. Multichar: relog resets bucket 0.
5. **Secrets in shared config**: webhook in `config.lua` is downloadable by every player (WE abf1ede); Tebex secret leaked via `.env.example`. Rule: secrets in `config_server.lua`/convar/.env (git-ignored), `.env.example` empty.
6. **Rate limit after validation**: players could flood unknown actions and push the audit log out of the ring (WE ef1f2a5). Rule: rate limit first, rejects in a separate budgeted file.
7. **Non-asset files in `stream/`** (HUD 3f44769): `README.md`/`.gitkeep` got streamed. Rule: only `.ydr/.ytd/.ytyp/.yft` etc. in `stream/`; instructions go in `docs/`. FiveM loads `stream/` without declaration. `LoadResourceFile` cannot see stream files client-side: detect with `RequestStreamedTextureDict` and a 5 s timeout.
8. **Animations re-issued every frame** (radio): `TaskPlayAnim` each frame = animation never visible. Rule: anim state machine (play once, check `IsEntityPlayingAnim`, stop on release); prop attaches to the bone of the hand the clip moves (left 60309 for `random@arrests`, right 28422 for phone-style clips).
9. **No feedback = "feature does not work"**: radio with a weapon looked broken because the anim was off. Rule: always give audible/visual feedback (click, TX indicator) even when an animation is suppressed.
10. **Third-party state left dirty**: pma-voice `radioActive` state bag stuck after a refused press or talk-delay gate (radio fd30b9a, da763b8). Rule: when gating another resource's input, never half-start; undo on every early return. Check the customer's fork (GhiaccioTest pma fork has `radioDelay = 750`, a PTT delay below that never transmits). Prefer a cooldown (`Config.Ptt.cooldown = 750`).
11. **Death flag never cleared**: death event without revive kept the radio blocked. Rule: safety exit (clear after 5 s alive), clear on character change; configurable detection `Config.Death` mode `event | export | statebag`.
12. **Saves trusted from the API return**: `SaveResourceFile` return does not prove it saved (WE 9577ace). Rule: re-read and compare. Concurrent writes with await storage lose updates: serialize with a lock.
13. **`os` absent client-side** (MC 2556580): use arithmetic dates client-side, `os.time` only on the server.
14. **Qbox is detected as QBCore** because it `provide`s `qb-core`. Rule: order qbox, qbcore, esx; rival resources (esx_multicharacter) detected via `GetResourcePath` since `provide` hides them.
15. **Cursor not visible on first join** (MC): focus before the NUI is ready. Rule: re-assert focus after `ready`, retry ready on transient errors.
16. **Customer package contained dev files / missing files**: manifest referencing files absent from the zip. Rule: release script validates every manifest reference against staging and forbids dev files.
17. **Same version re-upload rejected by Cfx**: bump version every upload.
18. **Tebex/Cfx links in public text**: owner rule, always the site (discount codes).
19. **Unverified natives/timecycles/outline shaders**: values marked "verify in-game" ship as documented `docs/SPIKE.md` items; never claim they work. Prop offsets tuned for one model (`prop_cs_hand_radio`) break on others.
20. **`stream/` or props zipped with build sources**: `.blend`, DDS, FBX, `_props_src` stay out of the sale zip.
21. **Feature claims the product cannot keep**: FiveM cannot record/stream video (bodycam = telemetry tiles + spectate cam, OneSync culling ~1500 m). State limits in README "does NOT do" and in marketing.
22. **Texture/geometry details on props**: Sollumz 2.9 exports native binary; each prop = body + screen materials (emissive), origin at body base so hand offsets need tuning.
23. **Server-side hot paths GC**: echo sampling caused GC spikes (max slice 7 ms at 128 players). Reuse tables, yield every tick and per sample.
24. **Review habit**: reviewer found a NO-GO with 9-10 fixes on bodycam and echo before GO; plan for two review rounds. "Untested in-game" must appear in every hand-off.

## Inconsistencies across repos (variant we chose)

- `author`: WE/OX "Ghiaccio Developments" vs newer "GhiaccioScripts" -> **GhiaccioScripts**.
- Comment language: older Italian (WE, MC, HUD commits), newer English -> **English** in code, Italian/English in locales and README.
- Events: HUD/WE many named events vs radio/bodycam/echo single req/res -> **single req/res dispatcher**.
- Rate limit config: HUD per-event keys; echo per request name, same `{window,max}` shape -> **per request name**.
- `web/dist`: HUD `.gitignore` contains `dist/` yet `web/dist` is committed (force-added); echo has no resource-level `.gitignore` -> **commit `web/dist`**, make the ignore pattern `/dist-release/` not `dist/`.
- NUI source in zip: README says "to edit the NUI see `web/`" but only `dist/` ships -> **do not promise NUI source in the README unless it ships**.
- Admin groups: HUD `{ 'admin', 'superadmin' }` vs echo `{ 'admin', 'god' }` -> **keep both names in ACE docs**, default `{ 'admin', 'god' }` for new products.

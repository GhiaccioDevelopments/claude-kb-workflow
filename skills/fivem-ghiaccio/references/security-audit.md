# Pre-release security audit (reference)

Run this on the final branch before building the sale zip. Every item is a yes/no; any "no" is a NO-GO until fixed or consciously documented. Ideas are general FiveM hardening practice; wording is ours.

## A. Net events and server authority
- [ ] Every `RegisterNetEvent` / `RegisterServerEvent` handler is reachable only through the single req/res dispatcher (or has its own rate limit, shape check and permission check).
- [ ] No event lets a client name the target player, amount, item, account, job, grade or price and have the server apply it unchecked.
- [ ] Server never calls `load`, `loadstring`, `assert(load(...))`, `os.execute`, `io.popen` or `PerformHttpRequest` on client-supplied strings or URLs.
- [ ] Events fired by the server to clients carry no secrets (webhook, license of others, config_server values).
- [ ] No debug/test commands or events left in (`Config.Debug` gates them; `src ~= 0 and not isAdmin` on console-or-admin commands).

## B. Money, items, progression (dupe and exploit review)
- [ ] Any money/item/XP grant happens once, server side, after the condition is verified there (item present, distance, cooldown, job on duty).
- [ ] Remove-then-add order: take the cost first, give the reward only if the take succeeded; no reward in a callback that can fire twice.
- [ ] Idempotency: a repeated or replayed request (same reqId, same item) cannot pay twice; per-source cooldowns and `maxPerHour` caps exist.
- [ ] Amounts: integers only, `> 0`, upper-bounded; reject NaN, inf, negative, strings that coerce to numbers.
- [ ] Lua integer wrap-around and float precision: sums and multiplications of user-influenced numbers are clamped before use, values stored in DB columns fit their type (INT overflow wraps or errors silently).
- [ ] Race conditions: two parallel requests for the same stack (await-based DB or inventory calls) are serialised with a lock or a per-player "busy" flag.
- [ ] Death, disconnect, logout and resource restart mid-action leave no half-granted state.

## C. HTTP and external surfaces
- [ ] No `SetHttpHandler` exposed without authentication, method check, body size cap and a path allow-list; it never serves files outside the resource or returns config.
- [ ] Outbound `PerformHttpRequest` only to fixed hosts we control or to the webhook in server config; responses treated as untrusted data.
- [ ] Webhook text goes through `noMentions` and a length cap; rejected events never reach Discord.
- [ ] NUI: CSP meta present in `dist/index.html`, no `eval`, no remote scripts/fonts, no `innerHTML` with player text, callbacks validate their payload on the Lua side.

## D. Data and storage
- [ ] All SQL parameterised (`?`); table/column names never built from player input.
- [ ] KVP keys derived from server-known ids only; sizes capped; JSON decode preceded by a size/depth cap.
- [ ] Files written by the resource live under its own folder, names generated server-side (no path traversal via player strings).
- [ ] Personal data (license, names) is logged only where needed and visible only to admins.

## E. Backdoor and supply-chain scan (code we ship or vendor)
- [ ] Grep the release tree for: `load(`, `loadstring`, `PerformHttpRequest` to unknown hosts, `base64`/long hex blobs, `string.char` chains, `GetConvar` of unexpected names, `TriggerServerEvent` to other resources, `_G[` writes, `SetResourceKvp` of code.
- [ ] Vendored libs and fonts listed with licences (`LICENSES/`, `THIRD_PARTY.md`); no minified third-party code of unknown origin in `web/dist` beyond our own bundle.
- [ ] No leftover `.env`, tokens, API keys, webhook URLs, IPs or customer data anywhere in the zip (`grep -rniE 'discord(app)?\.com/api/webhooks|api[_-]?key|secret|token'`).

## F. Natives and framework use
- [ ] Every native and export used was checked against current Cfx docs or the dependency's source/version (pma-voice 7.0.1 verified for radio). Do not guess a name or signature; unverified ones are marked in `docs/SPIKE.md`.
- [ ] Framework calls resolved per call and wrapped in `pcall`; Qbox checked before QBCore; standalone path works with ACE only.
- [ ] Ped and entity handles cached outside hot loops (`PlayerPedId()` once per tick, not per call); no `Wait(0)` unless drawing or disabling controls.

## G. Evidence to attach to the NO-GO/GO report
List: tests run (abuse test count), grep commands and their empty output, items consciously left open, and "untested in-game" items. A reviewer (not the author) signs the GO.

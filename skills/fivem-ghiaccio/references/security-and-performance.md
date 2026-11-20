# Security and performance (reference)

## One request event, one dispatcher

Schema (shared): `S.EVENTS = { req = 'ghiaccio_<name>:req', res = 'ghiaccio_<name>:res', ... }`. Server dispatcher (echo `server/main.lua`):

```lua
RegisterNetEvent(EV.req, function(reqId, name, payload)
    local src = tonumber(source)
    if not src or src <= 0 or not U.isInt(reqId) or type(name) ~= 'string' then return end
    local handler = H[name]
    if not handler then return reject(src, name, 'unknown') end
    local function reply(ok, value) TriggerClientEvent(EV.res, src, reqId, ok, value) end
    if not GEC.ready then return reply(false, 'not_ready') end
    if not GEC.active then return reply(false, 'onesync_off') end
    if not GEC.RateLimit.allow(src, name) then reject(src, name, 'rate_limited'); return reply(false, 'rate_limited') end
    if type(payload) ~= 'table' then payload = {} end
    local ok, res, err = pcall(handler, src, payload)
    if not ok then GEC.warn(('error in %s: %s'):format(name, tostring(res))); return reply(false, 'invalid') end
    if res == nil then reject(src, name, err); return reply(false, err or 'invalid') end
    reply(true, res)
end)
```

Handlers: `H.name = function(src, payload) -> resultTable | nil, errorCode`. Error codes are short snake_case strings (`invalid rate_limited db disabled no_permission no_item not_found too_far expired`) that map to `err.<code>` locale keys.

Older products (HUD) register several named events with a per-event limit; new products use the single req/res dispatcher. Use the dispatcher.

## Sliding-window rate limit (server/ratelimit.lua)

`R.allow(src, name)` reads `Config.RateLimit[name] = { window = s, max = n }`, default 5 per 5 s, sliding window per player and name, `R.clear(src)` on `playerDropped`. Apply it before shape/permission checks and also to unknown actions.

## Validation checklist (every handler)

- `type(x) == 'number' and U.isFinite(x)`; `U.isInt` for ids; clamp with `U.clamp`; reject `NaN`, `inf`, `-0` edge cases and negative limits.
- Strings: `U.cleanText(s, max)` (strips control chars, trims, UTF-8-safe cut). For logs/webhooks `U.noMentions` (neutralises `@` and backticks); webhook text in a code block; player names without quotes/pipes so log lines cannot be forged.
- Tables: cap size, depth (JSON depth <= 6 checked BEFORE decode), total bytes (`too_large` before decode), unknown keys dropped, missing keys defaulted. Output of a validator is always complete and independent of the input (hud `shared/validate.lua`: invalid leaf = default, layout never rejected for one field).
- Coordinates from the client are hints: re-check distance server-side using `GetEntityCoords(GetPlayerPed(src))`, check routing bucket, check the entity exists (`DoesEntityExist`), use state bags/server natives when OneSync allows.
- Permission, item, job, grade, duty, cooldown: server only. Client-side checks are UX, never authority.
- Identity: `GetPlayerIdentifierByType(src, 'license')`; never trust an id in the payload (WE audit: forged identity test).
- Escalation: a player must not apply fields outside what their role allows (WE: `applyPreset` writes only fields present in the preset meta block; presets capped per author and total).
- Per-source cooldowns on anything that creates server data (echo `perSourceCooldown = 60`, `maxPerHour`).
- Broadcast only to players who still hold the permission.
- Reject log: `data/logs/rejects_*.log` with a per-player and a global budget; rejected events never go to Discord.
- Writes serialized by a lock; recover from truncated `.tmp`/backup files.
- Secrets: `Config.Secret = ''` generated once and kept in KVP; redaction noise deterministic from it.
- Game events (`weaponDamageEvent`, `explosionEvent`) handled in `pcall`, with `Config.Debug` gated warnings.
- Client NPC reports (solo play) are accepted only when validated server-side and switchable (`clientNpcReports`).

Abuse test file per product (`tests/abuse_test.lua`, WE had 97 checks): forged identity, escalation, NaN/-0, hostile imports, path traversal, flood, log forgery.

## Performance

Targets (verify with `resmon 1` in game and write the numbers into README "Performance"; say "to measure" until done):

| Product | Target |
|---|---|
| HUD on foot idle | <= 0.02 ms; in vehicle <= 0.06 ms |
| Radio idle | 0.00 ms (no thread) |
| Echo client rest | 0.00 ms; scanner <= 0.08 ms; armed poll <= 0.01 ms; replay <= 0.60 ms |
| Echo server | 1 Hz ambient / 4 Hz zones, 128 players slice max ~7 ms, avg ~2.4 ms |

Loop waits (HUD): on-foot 300 ms, nav 500 ms, slow tick 2000 ms, vehicle loop 100 ms only inside a vehicle, crash detection `Wait(50)` only in a vehicle. `Wait(0)` only for draw/disable-controls loops that die when the UI closes.

Patterns:
- Thread lifetime tied to state: started on enter/open, loop condition checks the state, exits and sets `running = false`.
- Guard each iteration: `while running and GHUD.guard('name', tick) do Wait(100) end`.
- Debounce saves (`DEBOUNCE_MS` + `Wait(200)` loop) instead of saving per change.
- Hidden UI sends nothing; accumulate diffs and flush on show. NUI messages only on change (diff), not every tick.
- Server time-slicing: do N units, `Wait(0)`, repeat; budget in `Config.Budget.buildSliceMs`; memory budget with ordered degradation (NPCs out -> zones 2 Hz -> ambient 0.5 Hz -> refuse and log).
- Latent sends for large payloads: `TriggerLatentClientEvent(ev, src, Config.Budget.latentBps, ...)`.
- Reduce GC churn in sampling (reused tables, packed strings); measure with the 128-player simulator.
- Release: `SetModelAsNoLongerNeeded`, `RemoveAnimDict`, delete props/entities, `SetEntityAsNoLongerNeeded`, remove blips/cams; handle `onResourceStop` and `playerDropped`, character logout (multichar: relog resets everything).
- Streaming dictionary checks: `RequestStreamedTextureDict` with a 5 s timeout, never `LoadResourceFile` for stream files on the client.

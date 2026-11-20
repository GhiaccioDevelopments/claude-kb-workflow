# Skeleton, bridges, config, DB (reference)

Canonical example: `D:/Lavori/FiveM/ghiaccio_pack_echo/ghiaccio_echo`.

## Full manifest layout (echo, trimmed)

```lua
shared_scripts { 'config.lua','locales/it.lua','locales/en.lua','shared/util.lua','shared/schema.lua','shared/codec.lua','bridge/init.lua' }
server_scripts {
    'config_server.lua',
    'bridge/server/esx.lua','bridge/server/qbcore.lua','bridge/server/qbox.lua','bridge/server/standalone.lua',
    'bridge/server/inventory.lua','bridge/server/target.lua',
    'server/ratelimit.lua','server/db.lua','server/db/migrate.lua','server/db/migrations/001_init.lua',
    -- ...modules...
    'server/exports.lua','server/main.lua', -- last
}
client_scripts {
    'bridge/client/esx.lua','bridge/client/qbcore.lua','bridge/client/qbox.lua','bridge/client/standalone.lua',
    'client/net.lua','client/nui.lua','client/state.lua', -- ...modules...
    'client/exports.lua','client/main.lua', -- last
}
files { 'web/dist/**/*' }
escrow_ignore { 'config.lua','config_server.lua','bridge/**/*','locales/*','tools/**/*','tests/**/*','docs/**/*' }
```

Variants: radio adds `adapters/voice/pmavoice(_server).lua`, `stream/**/*` in escrow_ignore and `dependency 'pma-voice'`; hud adds `adapters/**/*`, `data/*`, `LICENSES/*` and `files { 'assets/minimap/*.png' }`. A comment block under the header states dependencies (hard vs optional) and required `server.cfg` lines (radio: `setr voice_enableRadioAnim 0`).

## Bridge registry (shared, loaded after the config)

```lua
GEC.Bridges = GEC.Bridges or { server = {}, client = {} }
B.order = { 'qbox', 'qbcore', 'esx' }            -- Qbox declares provide 'qb-core': BEFORE QBCore
function B.detect()
    local want = Config.Framework
    if want == 'standalone' then return 'standalone', false end
    if want and want ~= 'auto' then
        if B.resources[want] and GetResourceState(B.resources[want]) ~= 'missing' then return want, false end
        return 'standalone', true                 -- forced but missing -> warn
    end
    for _, name in ipairs(B.order) do if running(B.resources[name]) then return name, false end end
    return 'standalone', false
end
```

Per-framework server bridge (ESX example): `getName` via `xPlayer.getName()`, `getJob` from `xPlayer.job` (ESX ignores duty by design: `onduty = nil`), `onJobChange` on `esx:setJob`, `onLogout` on `esx:playerLogout`, `registerUsable` via `RegisterUsableItem`. Always `pcall` framework calls and return `nil` on failure. Standalone bridge returns neutral values (see echo `bridge/server/standalone.lua`).

Bridge listener errors are isolated: `B.emit` runs each listener in `pcall` and prints at most one error per 10 s.

ACE: `add_ace group.admin ghiaccio_<name>.admin allow` is documented in the README install section. Helper:

```lua
function B.inAceGroup(src, name)
    if type(src) ~= 'number' or src <= 0 or type(name) ~= 'string' or name == '' then return false end
    return GEC.Util.nativeBool(IsPlayerAceAllowed(tostring(src), 'group.' .. name))
end
```

## Native BOOL gotcha

FiveM natives return `1/0` or `true/false` depending on the path. Never `IsRadarHidden() == true`. Use the shared helper everywhere:

```lua
function U.nativeBool(v) return v == true or (type(v) == 'number' and v ~= 0) end
```

## Inventory backend

`Config.Inventory = 'auto' | 'ox' | 'qb' | 'qs' | 'esx' | 'none'`; `GEC.Inventory.hasItem(src, item)` with a `backends` table and an `autodetect` function; recent qb-inventory exports `HasItem`, old forks fall back to the framework player object. The README states: "add your own inventory: add an entry to `backends` and a detection line in `autodetect`". Item names configurable (`Config.Scanner.item`); every item option has `requireItem = false` default and a mode without an item.

## Config split

| File | Side | Content |
|---|---|---|
| `config.lua` | shared (sent to every client) | locale, framework, commands/keys, visuals, behavior. NO secrets |
| `config_server.lua` | server only | DB mode, secrets (`Config.Secret = ''` generated once in KVP), webhooks, `Config.AdminGroups`, `Config.RateLimit`, budgets, departments |

Rate-limit table example (hud): `saveLayout = { window = 15, max = 3 }`, `carSync = { window = 3, max = 12 }`. A missing rule defaults to `{ window = 5, max = 5 }`.

Webhook rule: webhook URL in `config.lua` is downloadable by every player (WE bug). Use `config_server.lua` or a convar (`gwe_webhook`), keep a compat warning if found in the shared config.

## Migrations

```lua
GEC.Migrations[#GEC.Migrations + 1] = { version = 1, name = 'init', up = function() return { 'CREATE TABLE IF NOT EXISTS ...' } end }
-- runner: creates ghiaccio_<name>_migrations, applies pending in version order, inserts (version,name,applied_at); idempotent
```

Without oxmysql the script uses KVP (`SetResourceKvp`) and prints the active storage at startup: `framework | inventory | target | storage | OneSync`.

## Exports and local events

`server/exports.lua` / `client/exports.lua` expose a small documented API (README "Exports and events"). Exports that hit the DB are threaded with a callback. Local (non-net) events for integrations are listed in `S.LOCAL_EVENTS` in `shared/schema.lua` together with `S.EVENTS` (net), `S.ACE*` and `S.VERSION`.

## Cross-product integration

Products detect each other via `GetResourceState` and optional exports (echo uses ghiaccio_bodycam evidence and ghiaccio_radio callsign when running). Never a hard dependency between our products.

## Logging

`GEC.log(...)` prints `^5[ghiaccio_x]^7`, `GEC.warn(...)` `^3[ghiaccio_x] WARNING:^7`; errors in loops `^1[ghiaccio_x] error in <name>:^7`. Startup prints one summary line. `Config.Debug = false` by default.

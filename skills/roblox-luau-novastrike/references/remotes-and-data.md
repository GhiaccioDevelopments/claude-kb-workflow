# Remotes, validation and data (details)

## Handler checklist (copy for each new remote)
```lua
R.Thing.OnServerEvent:Connect(function(player, id, amount)
	if typeof(id) ~= "string" or not Config.Items[id] then return end   -- unknown id: drop silently
	if typeof(amount) ~= "number" or amount ~= amount then return end   -- NaN guard
	amount = math.clamp(math.floor(amount), 0, MAX)
	local p = Store.get(player); if not p or Store.isReadonly(player) then return end
	-- check state (InMatch / leader / team / alive), mutate, then:
	Store.markDirty(player)
end)
```
- `OnServerInvoke` returns `ok, errorMessage` (Italian message for the UI toast); never yield on client-controlled values.
- Send explicit payloads to clients (`HitConfirm`, `FireFX`); do not replicate server tables wholesale.
- Remotes live in `ReplicatedStorage.Remotes` (Studio only, not in Git): a new remote must be created in Studio and listed in the PR and apply notes.

## Combat (reference implementation)
- Client sends `Combat.Fire(tool, cameraPos, dirs[])`. Server: fire-rate bucket (`FireRate`, #14), `ShotValidator.validate` (#16), re-raycast from a clamped origin (<= 10 studs from head), damage through `applyDamage`, friendly fire blocked.
- ADS spread is 0 unless airborne/slide/dive; `WeaponData.RECOIL_SCALE`. Damage is Fortnite-like with per-category headshot multipliers.
- Test hook: attribute `DevDamage` on a character or bot (Studio only).

## Profile
Shape (from `defaults()`): Level, XP, Coins (NC), Owned {id=true}, Equipped {cat=id}, RankedModes {mode -> record}, Stats, Weapons, Pass, Missions, Crates, Dupes, LBRewards, Daily, Packs/PacksOn, Streak. Advantage packs never apply in ranked.
- A failed load makes a readonly session (no save). Autosave and BindToClose live inside PlayerData; do not add your own DataStore calls.
- Pure helpers in `Shared` (`DailyRewards`, `Streak`, `Trade`, `Crates`) take `p` and `now` as arguments, so specs drive time (`D0 = 20000 * 86400`).

## L1 spec pattern
```lua
local S = require("../harness/spec")
local Source = require("../harness/source")
local function load() return Source.sharedRequire({}, Source.sharedFolder())({ __shared = "DailyRewards" }) end
S.test("daily: claims once per day", function()
	local D = load(); local p = {}
	S.expect(D.loginState(p, D0).canClaim, "claimable")
	S.eq(D.claimLogin(p, D0 + 5000), nil, "idempotent")
end)
```
Server modules: use `tests/harness/server.luau` and `playerdata.luau` (fake services and clock).

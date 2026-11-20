---
name: roblox-luau-novastrike
description: Conventions for writing Luau and working in Roblox Studio on the NOVA STRIKE shooter (repo D:/Lavori/Roblox/NovaStrike). Use for any Roblox, Luau, Rojo, Studio MCP or NOVA STRIKE task - new modules, remotes, damage/economy/data code, UI, maps, Studio live-apply. Not for non-Roblox work.
---

# NOVA STRIKE Luau conventions

Repo: `D:/Lavori/Roblox/NovaStrike` (private GhiaccioDevelopments/NovaStrike). Owner writes Italian. The repo's own `CLAUDE.md`, `docs/AI_WORKFLOW.md`, `docs/ARCHITECTURE.md`, `docs/DEPLOYMENT.md` and `.claude/skills/*` (`implement-issue`, `verify-gameplay`, `prepare-release`, `roblox-audit`) are the source of truth for process. This skill adds code idioms and pitfalls; it does not replace them. Read the repo `CLAUDE.md` first.

## 1. Style (match the surrounding code)

- Comments and UI strings in Italian; docs English; commits `<type>(#N): <summary>`.
- **No type annotations, no new `--!strict`/`--!nonstrict`** (0 scripts use them; repo CLAUDE.md forbids adding). Do not "improve" this. Validate with `typeof`/`type` at runtime. Third-party roblox-* skills show typed/--!strict examples: strip the annotations when you adapt them.
- Compact one-line statements are allowed (`selene.toml` allows `multiple_statements`). Tabs. Do not reformat lines you did not change; never run `stylua` without `--check`.
- Modules: table named after the file, `local M = {}` ... `return M`; aliases like `local R = Remotes.X`.
- Gameplay is config-driven: modes, weapons, ranks, items, crates, pass, missions are tables in `ReplicatedStorage/Shared`. Add data there, not magic numbers in scripts.
- Pure logic goes in `Shared` (or a pure server module taking dependencies as arguments, e.g. `ShotValidator.validate(d, headPos, origin, dirs, blocked)`) so Lune can unit-test it.
- Use `table.clone`, `task.spawn/wait/delay`, generalized iteration `for k, v in t do`. No `wait()`, no `spawn()`.
- Never hard-code asset ids you did not get from the owner or a vetted source.

## 2. Architecture map

Rojo layout (`default.project.json`, `src/` mirrors the DataModel). Suffix: `*.server.luau` Script, `*.client.luau` LocalScript, `*.luau` ModuleScript, `init.*.luau` folder-as-script.
- `ReplicatedStorage/Shared`: GameConfig, WeaponData, CombatConfig, Ranks, Stance, Items, Crates, BattlePass, BattleRoyale, Missions, DailyRewards, Streak, Trade, Mythic, Exotic, Emotes, Storm, Spread, Damage...
- `ServerScriptService`: `LobbyServer`, `CombatServer`, `SettingsServer` (entry Scripts).
- `ServerStorage/Server`: PlayerData (ProfileStore-backed; `PlayerData/ProfileStore.luau` is vendored, never edit), Matchmaker, MatchRunner, Maps, Bots, Revive, RebootVan, ShotValidator, FireRate, StormService, Inventory, Trades, Admin, Leaderboards, DailyServer...
- `ServerStorage/DevTools`: Studio-only builders (MapKit, BRMapBuilder, WeaponImporter, ArmoryBuilder, WeaponShots).
- `StarterPlayer/StarterPlayerScripts`: `LobbyClient/*`, `CombatClient/*` (Movement, Viewmodel, HUD, MatchHUD, Teamplay, TouchControls...), `SettingsClient`, `TradeClient`, `EmoteClient`, `AdminClient`.
- **Not in Git (Studio only):** maps, lobby, weapon Tools, `ReplicatedStorage.Remotes`, Lighting, game settings. Scripts depend on them by name; check Studio before assuming.
- Server modules share state via the module cache (one instance per server) and Bindables `EnterArena`/`LeftArena`. Some modules run loops at require time (PlayerData autosave, Matchmaker queue, Revive bleed).
- UI is built in code with `UIKit` (`UI.new/frame/label/tween/fit`); no StarterGui assets. Responsive via `UI.fit`; phone rule viewport Y < 620. Palette: the owner replaced the muted graphite look (2026-10-24, PR #154) with vivid indigo/violet + FredokaOne; keep it readable, not neon-on-black.
- Currency "soldi" = NovaCoin (NC), the only currency.

## 3. Remote and security rules (never trust the client)

1. The server owns parties, matches, damage, currency, ownership, XP, ranks, data. The client only renders and sends intents.
2. Every `OnServerEvent`/`OnServerInvoke` handler re-validates every argument: `typeof(x) == "string"`, numbers checked for NaN (`n ~= n`) and clamped, ids looked up in `Config.Items[...]` (reject unknown), userIds resolved with `Players:GetPlayerByUserId`, and the caller's state checked (in match, leader, team, alive).
3. Never accept prices, damage, amounts, rewards or target instances from the client. Send an id; the server looks up the value.
4. Purchases: check -> deduct -> grant with **no yield in between** (atomic within one server).
5. Abuse limits: server-side `FireRate` token bucket per weapon (capacity 3, refills rpm/60 per second, a token is spent only on an accepted shot), `ShotValidator` (origin visible from head, pellet cone, stacked pellets), friendly fire blocked by MatchId + Team.
6. Admin/staff: `Admin.isOwner(plr)` / `Admin.isAdmin(plr)` on the server for every command; hiding a tab in the client is not security.
7. Movement and position are client-owned (known gap AUD-014); do not build features that assume they are trustworthy.
8. Studio-only hooks (`DevDamage`, `DevStorm`, `ForceTouch`, bot fill) must be gated by `RunService:IsStudio()`.
9. Never write DataStores outside a test store without owner approval; `Config.storeName(base, isStudio)` picks the Studio store name.

Pattern from `Trades.luau`:
```lua
function CMD.offer(player, itemId, n)
	if typeof(itemId) ~= "string" or not Config.Items[itemId] or typeof(n) ~= "number" or n ~= n then return false, "Offerta non valida" end
	n = math.floor(n)
	local have = (Store.get(player).Dupes or {})[itemId] or 0
	if n < 0 or n > have then return false, "Non hai abbastanza doppioni" end
```
More in `references/remotes-and-data.md`.

## 4. Data persistence

- `ServerStorage.Server.PlayerData` wraps the vendored ProfileStore (session lock, `StartSessionAsync`, `EndSession`, PR #226). Profile defaults in `defaults()`, every field validated/migrated on load.
- API: `Store.load/get/markDirty/save/release/isReadonly`. A failed load makes the session **readonly**: never save over real data. `Store.get(player)` can be nil: guard it.
- New profile field: add to `defaults()`, to the merge/validate path, and to an L1 spec; old saves must keep loading.
- Robux products go through `ProcessReceipt` (win-streak recovery, #213); grant idempotently.

## 5. Performance

- No per-frame server work for idle systems; match loops poll 0.1-0.2 s in their own coroutine. Avoid workspace-wide `DescendantAdded` trackers (TD-12).
- Client render code runs in `onRender` (priority Camera+1): no allocations, cache instances, no `FindFirstChild` chains per frame.
- Preload **instances**, not id strings: `ContentProvider:PreloadAsync` on mesh id strings gives false failures.
- Map parts: every part `CanCollide` + `CanQuery` except those named "Water"; `MapKit.validate(map)` checks it.
- Disconnect connections and destroy instances on match/overlay teardown (`ctx.on` has no unsubscribe, TD-09).

## 6. Tooling and tests

- `rokit install` (rojo 7.7.1, selene, stylua, luau-lsp, lune). Offline only: `rojo build default.project.json -o NovaStrike.rbxl`. **Never `rojo serve` / `rojo upload`.**
- `selene src` (report-only), `stylua --check src`, type check via `rojo sourcemap` + `luau-lsp analyze`.
- Tests: `lune run tests [observe] [filter]`; specs in `tests/specs/*.spec.luau`, harness in `tests/harness`. `S.test` must pass; `S.xfail` = known bug, the fix PR flips it to `S.test`. New logic needs an L1 spec.
- CI runs lint, stylua, luau-lsp and the blocking `tests.yml`.

## 7. Workflow rules that affect code work

- One issue = one branch (`<type>/<N>-<slug>`) = one worktree in `D:/Lavori/Roblox/NovaStrike-worktrees/<N>-<slug>` = one PR (`Fixes #N`). Main checkout stays on main. Never force-push or push to main.
- Merge: Claude may self-merge (`gh pr ready N`, `gh pr merge N --merge`) when CI is green, code PRs have an independent reviewer and Studio QA GO. PRs changing safety rules, `.claude/settings.json` permissions or hooks stay owner-merged (repo CLAUDE.md wins over the older memory note that included governance PRs). Only the main session merges, commits or pushes; subagents report.
- Merge is not live apply is not publish. Standing owner OK (2026-10-21): after merge + QA GO run 09B live apply without asking. **Publishing the place is always the owner's**; tell them it is ready to publish. Never Play/Start Server in the live Team Create session; runtime tests only in the offline `.rbxl` copy (`game.GameId == 0`). Never enable `HttpService.HttpEnabled`. (owner standing OK, 2026-10-21; overrides repo CLAUDE.md's per-change "apply" for merged + QA'd changes).
- Git reaches Studio only via `tools/studio-sync` (08B copy, 09B live); never hand-paste Git-managed sources. Details: `references/studio-mcp.md`.
- Token frugality is a standing owner request: grep ranges, small payloads, short reports.

## 8. Top pitfalls (full table in `references/pitfalls.md`)

- Toolbox assets can hide backdoors (`require(91638724979309)`): never insert without owner approval.
- Prone/dive/slide body is in collision group `OmniLow`; shot origin = camera, so check the eye position against walls (#121).
- A frozen state (`Frozen`, anchored HRP) must be cleared on every exit path, including match end (#139 "can't shoot").
- `pcall` the calls that feed the lobby so one error does not leave it dead (#141).
- Studio `execute_luau` on the Client has a separate require cache; command-bar `require()` of a server module is a separate instance.

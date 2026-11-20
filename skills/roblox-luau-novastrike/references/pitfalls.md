# Pitfalls and fixes (from merged PRs and owner notes)

| Symptom | Cause | Fix / rule |
|---|---|---|
| Shoot/walk through walls from first person when prone/slide/dive (#120, PR #121) | Body parts in `OmniLow` (no collision); only HRP collides; camera = shot origin sits ahead of HRP | `Movement.keepBodyOut` pose-extent rays; eye-position cast in `updateCamera`; slide/dive end at walls |
| "Can't shoot" in Poligono (#139, PR #140) | BR end `setFrozen` froze already-released players; `Frozen` never cleared; GameMenu left open | Clear freeze on every exit path; close menus on match end; guaranteed HUD teardown on return to lobby (#177) |
| Lobby dead after a server error (#141) | Unguarded calls in the lobby pipeline | `pcall` the feeding calls; clean BR state when there is no map |
| Match HUD visible in lobby (#160) | HUD not forced off outside matches | Default HUD off in lobby |
| Default camera ignores mouse sensitivity in first person | Roblox ignores `MouseDeltaSensitivity` in FP | Own Scriptable camera in `CombatClient` |
| Humanoid re-forces torso `CanCollide` | Engine behaviour | Collision group `OmniLow` (client-only) for a lying body; never HipHeight 0 |
| White/unloaded weapon textures in first person | Viewmodel destroyed all part children including SurfaceAppearance | Strip only joints; importer `clean()` removes white Decals, Neon to plastic |
| False preload failures | `PreloadAsync` on mesh id strings | Preload instances |
| Weapon changes missing on pedestals | Armory displays are static copies | Re-run `DevTools.ArmoryBuilder` after changing Weapons |
| Mythic skins cover the sight in ADS (#179, #204) | Decor on the sight axis | Drop pieces behind the rear sight in first person; check pistols too |
| ADS sight off the shot ray (#205, #208) | Wrong per-weapon aim point | Measure the aim point per weapon (Kar98k, Micro Uzi, RPG-7, Benelli, M1887, Magnum fixed) |
| Lobby avatars misplaced or half clones (#176) | Placement by assumed size | Place by real bounding box, fixed height, feet on pedestal |
| Old saves lose keybinds after a key change | Duplicate keys | `Schema.fixDuplicateKeys` migration pattern |
| Match maps far from origin, BR island leaking (#183) | Map placement | Matches near the origin; BR island only for its players |
| Crate duplicates refunded as NC | Economy | Duplicates go to `p.Dupes`, tradeable same-server only |
| Backdoored Toolbox models | `require(<id>)` inside assets | No Toolbox assets without owner approval; rejected: "realistic weapons - pack" 79450094735093, R870 137548148169000 |
| Touch UI on PC | Touch detection too loose | Touch controls only when touch and no mouse/keyboard/gamepad; `ForceTouch` attribute is Studio-only |
| Selene noise | Pre-existing lints | CI selene is report-only; do not fix unrelated lints in your diff |

## Review habit
Review per area with parallel agents, then verify every finding before fixing (owner note 2026-10-23). Report truthfully: never say a check or playtest passed unless it ran.

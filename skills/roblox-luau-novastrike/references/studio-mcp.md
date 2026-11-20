# Studio MCP, live apply and publish

## Rules (repo docs/AI_WORKFLOW.md section 5, docs/DEPLOYMENT.md)
- Hook `.claude/hooks/studio-lock.sh` takes a lock (in the shared .git dir) on any state-changing `mcp__Roblox_Studio__*` tool. Read-only tools (`script_read/grep/search`, `search_game_tree`, `inspect_instance`, `get_console_output`, `screen_capture`, `get_studio_state`, `list_roblox_studios`) always pass. Check with `bash .claude/hooks/studio-lock.sh status`. Lock is stale after 30 min. One operator, sequential. Haiku never touches live Studio.
- Name the window first (`list_roblox_studios`, `get_studio_state`). Offline copy = `GameId == 0`: edit and Play only there. The live session is read-only except for the apply the owner has approved.
- The offline copy is saved only via File > Save As a NEW file (`D:/Backups/NovaStrike/NovaStrike_test_<issue>.rbxl`), never over the verified backup `NovaStrike_2026-10-18.rbxl`. Saving is the owner's click.

## Git to Studio (studio-sync)
- `python tools/studio-sync/sync.py hashes <rev> --summary` (Git) vs pasting `tools/studio-sync/hash.luau` (Studio, read-only): equal first lines mean Studio matches that commit.
- `sync.py plan --target copy|live --base <studio sha> --head <sha> --out .studio-sync/<name>`, then paste `preflight.luau`, `part*.luau`, `apply.luau`. FAIL/ABORTED/MISMATCH = stop and report. Never edit expected hashes.
- Large scripts are split by `--chunk`; parts over 30 KB go through the `ServerStorage._SyncBuf` StringValue (outside `_SyncParts`). Small updates: apply diffparts hunks in one `execute_luau` call with per-file hash checks.
- Live apply needs the live place open. After it report "live = main <sha>, N scripts, list hash" and say the owner must publish. Publishing is owner only.
- Studio-only content (maps via `MapKit.buildAll()`, `BRMapBuilder.build({replace=true})`, new remotes) must also be built live and reported with its validate result or fingerprint.

## Token-frugal payloads
- `script_grep` / `script_read` with ranges, not whole scripts. `execute_luau`: return a compact string or JSON, never dump a tree; one call per logical step, loop on the Luau side.
- Big new module: iterate on a non-Git draft module with `multi_edit` patches, then build the sync part from the draft Source and hash-check it against the manifest.
- Server console: `LogService:GetLogHistory()` is cleaner than `get_console_output`.

## Testing tricks
- Mouse coordinates = screenshot y - 58 (top inset); move, wait 200 ms, then click. Synthetic mouse moves cannot test mouse-look. Use keyboard input; server `Humanoid:MoveTo` does not drive a client-owned character.
- `execute_luau` on the Client has a separate require cache; command-bar `require()` of a server module gives a separate instance (inspect through remotes).
- `screen_capture` is black when the Studio window is minimized: restore it with `ShowWindow(h, 4)`. SurfaceGuis, PointLights and DOF do not show in edit captures. The Studio client is throttled to about 15 FPS.
- To win duels in QA: server loop setting `DevDamage` on Team 2 bots. Temporary profile edits in the copy must be reverted and re-hashed.
- WedgePart high side is +Z. Do not call two-player flows (trades, reboot cards) tested without two real accounts; say so in the report.
- Image pipeline: screen_capture, crop with PIL, serve from a 127.0.0.1 http.server, `upload_image`. Uploads need owner approval.

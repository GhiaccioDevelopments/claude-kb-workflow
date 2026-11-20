# NUI pattern (reference)

Stack: React 18 + TypeScript + Vite 5, no UI library, one bundle. `web/package.json` scripts: `dev`, `build` (`tsc --noEmit && vite build`), `typecheck`, and generators (`sounds`, `textures`, `strings`). `web/dist/` is COMMITTED and shipped (customers do not build). `web/src/`, `package.json`, `node_modules` never ship.

`web/src` layout (echo): `main.tsx App.tsx nui.ts store.ts types.ts i18n.ts format.ts mock.ts sound.ts strings.generated.ts`, folders `hud/ panels/ replay/ ui/ styles/`. HUD adds `tests/` for the web side.

## Lua -> NUI and NUI -> Lua

```lua
function N.send(action, data) SendNUIMessage({ action = action, data = data or {} }) end
-- NUI callbacks always answer { ok = true, ... } or { ok = false, error = '<localized text>' }
```

```ts
// web/src/nui.ts: single I/O point; outside FiveM it uses the mock (lazy chunk)
export const inFiveM = typeof window !== 'undefined' && typeof window.GetParentResourceName === 'function'
export async function post(name: string, payload: object = {}): Promise<Reply> {
  if (!inFiveM) return (await import('./mock.ts')).handle(name, payload)
  try {
    const r = await fetch(`https://${window.GetParentResourceName!()}/${name}`, { method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(payload) })
    return (await r.json()) as Reply
  } catch { return { ok: false, error: 'io' } }
}
```

- Mock mode (`mock.ts` + `dev-assets/` served only by the dev server) lets us run and screenshot the real NUI in a browser for docs, promos and Tebex media. Never include `dev-assets` in dist.
- `ready` handshake: NUI posts `ready` on mount; Lua sends state only after it (bodycam fix). Retry `ready` on transient failure (multichar 1.0.2).
- Client side: `client/net.lua` = request/response over the single server event with an 8 s timeout, callback `cb(result)` or `cb(nil, code)`; `N.errorText(code)` maps to `GEC.T('err.'..code)`.
- Strings: NUI i18n from `Config.Locale` or the player's own setting; `strings.generated.ts` is generated from the Lua locales (`npm run strings`) so keys never drift.
- Fonts: bundle latin subsets (Inter, JetBrains Mono, Oxanium, Archivo) with OFL licences in `LICENSES/`. No external CDN. No `backdrop-filter` (removed after a perf/visual problem in multichar).
- Branding in NUIs: GhiaccioScripts frost-star logo only where it fits; `Config.Branding` / `Config.Logo` let the customer replace it.

## CSP (added at build by a Vite plugin)

```ts
export const CSP = ["default-src 'self'", "script-src 'self'", "style-src 'self' 'unsafe-inline'",
  "img-src 'self' data: blob: https://nui-img", "font-src 'self' data:", "connect-src 'self' https:",
  "object-src 'none'", "base-uri 'none'", "form-action 'none'", "frame-src 'none'"].join('; ')
```

`connect-src https:` because the resource can be renamed (`https://<resource>/<callback>`). `assetsInlineLimit: 0`, `base: './'`.

## Focus and input

- `SetNuiFocus(on, on)` + `SetNuiFocusKeepInput(false)` for full-screen panels; overlays never take focus. Radio uses KeepInput so PTT works with the UI open (owner choice).
- First open: re-assert focus after `ready` (multichar cursor bug: cursor invisible on first join).
- Text field focus: `N.inputFocus = true` then `DisableAllControlActions(0)` in the loop.
- While a panel is open block attack/aim/weapon wheel/pause with a `BLOCKED` control list every frame; the loop thread exists only while focused.

## ESC guard (mandatory for every NUI with focus)

Symptom: Esc closes the NUI AND opens the GTA pause menu/map. Cause: the UI closes on key down, controls are no longer disabled when the game handles the press/release. Fix used in HUD 1.1.1, WE 2.0.1, MC 1.0.1/1.0.2, radio 1.1.0, echo:

```lua
local escUntil, escRunning = 0, false
function GHUD.EscGuard()
    escUntil = GetGameTimer() + 500                       -- keep guard 500 ms after close
    if escRunning then return end
    escRunning = true
    CreateThread(function()
        while uiOpen() or GetGameTimer() < escUntil do
            DisableControlAction(0, 199, true)            -- pause
            DisableControlAction(0, 200, true)            -- esc / back
            if IsDisabledControlPressed(0, 200) or IsDisabledControlPressed(0, 199) then
                escUntil = math.max(escUntil, GetGameTimer() + 500)   -- until released
            end
            if IsPauseMenuActive() then SetPauseMenuActive(false) end
            Wait(0)
        end
        escRunning = false                                -- 0.00 ms at rest: thread only exists while needed
    end)
end
```

Echo's variant only closes the pause menu if the Esc is ours (`GetGameTimer() - escSeenAt < 400`), otherwise another script's pause menu is left alone (multichar: "ESC of someone else's UI must not open our custom pause menu", 500 ms debounce). Test file: `tests/t_escguard.lua`.

## UI behavior we promise in docs

Esc closes the UI; no hover-triggered previews (explicit Preview/Stop buttons); UI closes on death/cuff/item loss if configured; focus restored after replay/camera; no hardcoded Italian in NUI (always i18n).

# ROB RUSH — Cheat Hub

External client-side hub for **ROB RUSH** (Polsia Studio, place `134478737307892`).
Single-file Lua, custom GUI, built against the live place dump so the remotes and
payloads match what the game actually sends.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua"))()
```

**If that throws `attempt to call a nil value` on line 1**, the fetch came back empty —
raw.githubusercontent rate-limits, and most executors return `nil` from `HttpGet` instead
of erroring. Load `loader.lua` instead: it retries each mirror, rejects error pages, and
only compiles a real body.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/loader.lua"))()
```

`INSERT` toggles the UI (`END` unloads). The menu is **Rayfield Gen2**, loaded at
runtime from `https://sirius.menu/gen2`, so the interface stays current without a
rebuild. If Rayfield cannot load, the hub still runs headless on its default config.

Rayfield builds its interface in code — no marketplace model, no icon asset ids passed,
so there is nothing static for an anti-cheat to fingerprint. Secure mode
(`getgenv().RAYFIELD_SECURE`) turns on automatically when the executor has file access,
which caches the fonts and chrome locally. Set `getgenv().ROBRUSH_SECURE = false` before
loading if you want it off while debugging.

## Tabs

Sidebar layout, seven tabs.

### Aimbot
- **Enable aimbot** — camera aim with FOV, smoothing, max distance, team check, visible-only.
- **Aim key** — bindable, held to aim.
- **Hitbox** — Head / Torso / Pelvis / Random. Passes the part directly into the shot payload, so the server's own damage model treats it as a headshot.
- **Silent aim** — rewrites the `hitInstance` and `hitPos` arguments inside the `Combat:FireServer("shoot", ...)` call. The game still does its own ammo check, cooldown, muzzle flash, recoil and sound; only the target is swapped. No visual camera movement.
- **Wallbang** — silent aim through geometry. Off by default.
- **Sync aim remote** — also fires `Combat:FireServer("aim", model, dir, origin)` so the server's aim state stays consistent with what you are hitting.
- **Auto fire** / **Triggerbot** — with configurable delays.
- **Test shot** — one instant manual shot at the current best target.

### Visuals
Player ESP (box, name, health bar, distance, role, weapon, tracer, skeleton, highlight),
car ESP (label from the `CarKey` attribute + `CarData`), loot ESP, proximity-prompt ESP,
crosshair, FOV circle, fullbright.

The player ESP is colour-coded: **white** while real geometry sits between you and them,
**green** the instant you have line of sight. *Wall check* toggles it. Every character is
excluded from the ray filter, so another player standing in front of your target does not
count as cover — only the map does. Checks are staggered, one per player per 150 ms, and
only run for players already on screen.

#### Performance
The render pass is rate-limited (default 30 Hz, slider 10–60) and skips anything past
*ESP max distance*. Role/weapon labels, car data and `CollectionService` tags are cached
instead of re-read every frame, and the proximity-prompt scan is chunked across ticks.
With *Auto quality drop* on, a pass that costs more than 8 ms drops skeletons and tracers
for two seconds so the game keeps its framerate.

### Vehicle
Speed multiplier with hard cap, jump key, fly (camera-relative), auto-flip,
ram-damage spoof (multiplies the `chassisVelocity` handed to `CarAction:FireServer("hit", ...)`),
and buttons for flip / boost / ram nearest.

### Player
WalkSpeed, JumpPower, infinite jump, noclip, BodyVelocity fly, freeze,
teleport to nearest car, teleport to spawn, teleport to any player.

### Exploits
Auto-loot of `ProximityPrompt`s inside a radius (with verb filter), optional "any prompt"
mode, remote spy console, and manual buttons for the dev remotes the client never calls
(`RRSetMoney`, `RRGiveCash`, `RRGiveItem`, `RRUnlockAll`, `RRCheatTest`, `RRAdmin`,
`RRPulse`, `RRBackup`). Those are probe-only on purpose — firing them blind is a coin
flip, so it is your click, not an automatic loop.

### Settings
Menu toggle key and panic key (both rebindable — *Menu toggle key* writes straight into the
Gen2 window setting, so one press toggles once), watermark toggle, reopen UI, rejoin, unload.

## Anti-cheat notes

The game ships `RRACGuardEvent`, which pushes `"lock"` / `"blocked"` / `"clear"` to the
client and tracks `RRACStrikes` / `RRACStage` / `RRACAt` attributes. While a lock is
active **every** automated action in this hub pauses itself (`isACLocked()`), which is the
same thing the real client does — the server already stopped accepting your inputs.

Default configuration is conservative:

- aimbot is **visible-only**
- silent aim is **off**, wallbang is **off**
- no remote is fired on a timer
- no crash/exploit remotes are touched unless you press them

Turn the aggressive stuff on deliberately.

## Build

```bash
python build.py "path/to/luau-compile.exe"   # concatenates src/ -> dist/RobRush.lua and parses it
python test/run.py                           # loads the build against a Roblox mock
```

`src/` is the source of truth, in this order:

```
00_globals   services, RR state, cfg defaults, helpers
10_ui        rayfield gen2 window + tab adapters, overlay watermark/crosshair
15_net       remote cache, interceptor registry, __namecall hook, spy
20_esp       player / car / loot ESP, render loop
30_combat    targeting, camera aim, silent aim, triggerbot
40_vehicle   speed, jump, fly, flip, ram
50_player    movement mods, teleports
60_misc      AC listener, auto-loot, remote probes
70_main      pages, wiring, lifecycle
```

Source files are concatenated into a single chunk, so a `local` declared in one file is
visible to every file after it. Keep declaration order in mind when adding code.

## Files

- `RobRush.lua` — the built, distributable hub (this is what the loadstring pulls).
- `dist/RobRush.lua` — same build output from `build.py`.
- `src/` — modular sources.
- `test/` — Roblox API mock + smoke runner.

import os, subprocess, sys

ROOT = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(ROOT)
DIST = os.path.join(PROJ, "dist", "RobRush.lua")
MOCK = os.path.join(ROOT, "mock.lua")
OUT = os.path.join(ROOT, "combined.lua")
LUAU = r"C:\Users\Rafi\AppData\Local\Temp\opencode\luau\luau\luau.exe"

with open(MOCK, "r", encoding="utf-8") as f:
    mock = f.read()
with open(DIST, "r", encoding="utf-8") as f:
    cheat = f.read()

tail = """
__drainQueue(4000)

local function tick(n)
    local fired = 0
    for i = 1, n do
        local hb = RunService.Heartbeat
        local rs = RunService.RenderStepped
        if hb and hb.__fire then hb.__fire(0.033) fired = fired + 1 end
        if rs and rs.__fire then rs.__fire(0.033) fired = fired + 1 end
        __drainQueue(400)
    end
    return fired
end

print('boot ticks: ' .. tick(3))

-- turn everything on and tick again
RR.cfg.esp.players = true
RR.cfg.esp.box = true
RR.cfg.esp.name = true
RR.cfg.esp.health = true
RR.cfg.esp.dist = true
RR.cfg.esp.role = true
RR.cfg.esp.weapon = true
RR.cfg.esp.tracer = true
RR.cfg.esp.skeleton = true
RR.cfg.esp.highlight = true
RR.cfg.esp.cars = true
RR.cfg.esp.loot = true
RR.cfg.esp.prompts = true
RR.cfg.esp.fullbright = true
RR.setFullbright(true)
RR.cfg.aim.enabled = true
RR.cfg.aim.silent = true
RR.cfg.aim.triggerbot = true
RR.cfg.aim.camera = true
RR.cfg.veh.speed = true
RR.cfg.veh.fly = false
RR.cfg.ply.walk = true
RR.cfg.ply.jump = true
RR.cfg.ply.noclip = true
RR.cfg.ply.fly = true
RR.cfg.misc.autoLoot = true
RR.cfg.misc.promptAll = false

print('deep ticks: ' .. tick(5))
print('manual shot -> ' .. tostring(select(2, RR.manualShot())))
print('probe -> ' .. tostring(RR.probe('RRSetMoney')))
print('tp -> ' .. tostring(select(2, RR.teleportTo(Vector3.new(0, 20, 0)))))
print('flip -> ' .. tostring(select(2, RR.flipCar())))
print('ram -> ' .. tostring(select(2, RR.ramNearest())))
print('remotes -> ' .. tostring(#RR.logRemotes()))

-- rayfield wiring checks
local C = MockRayfield.counts
print('rayfield window: ' .. tostring(MockRayfield.window.props and MockRayfield.window.props.name))
print('tabs=' .. tostring(C.CreateTab)
    .. ' toggles=' .. tostring(C.CreateToggle)
    .. ' sliders=' .. tostring(C.CreateSlider)
    .. ' dropdowns=' .. tostring(C.CreateDropdown)
    .. ' keybinds=' .. tostring(C.CreateKeybind)
    .. ' buttons=' .. tostring(C.CreateButton)
    .. ' texts=' .. tostring(C.CreateText)
    .. ' sections=' .. tostring(C.CreateSection)
    .. ' consoles=' .. tostring(C.CreateConsole))

local t = MockRayfield.find('Enable aimbot')
if t and t.props.callback then t.props.callback(true) end
print('toggle wired -> cfg.aim.enabled=' .. tostring(RR.cfg.aim.enabled))

local kb = MockRayfield.find('Aim key')
if kb and kb.props.onChanged then kb.props.onChanged(Enum.KeyCode.X) end
print('keybind wired -> cfg.aim.key=' .. tostring(RR.cfg.aim.key))

local sl = MockRayfield.find('FOV')
if sl and sl.props.callback then sl.props.callback(321) end
print('slider wired -> cfg.aim.fov=' .. tostring(RR.cfg.aim.fov))

local dd = MockRayfield.find('Hitbox')
if dd and dd.props.callback then dd.props.callback('Torso') end
print('dropdown wired -> cfg.aim.part=' .. tostring(RR.cfg.aim.part))

-- menu toggle key rebind: cfg and the live gen2 setting must move together
local mk = MockRayfield.find('Menu toggle key')
if mk and mk.props.onChanged then mk.props.onChanged(Enum.KeyCode.F2) end
local live = MockRayfield.window.settings.toggleKeybind
local okKey = RR.cfg.misc.menuKey == Enum.KeyCode.F2 and live == Enum.KeyCode.F2
print('menu key wired -> cfg=' .. tostring(RR.cfg.misc.menuKey.Name)
    .. ' gen2=' .. tostring(live and live.Name) .. ' ok=' .. tostring(okKey))
if not okKey then error('menu key rebind did not reach the window') end

local pk = MockRayfield.find('Panic key (unload)')
if pk and pk.props.onChanged then pk.props.onChanged(Enum.KeyCode.P) end
print('panic key wired -> cfg=' .. tostring(RR.cfg.misc.panicKey.Name))

RR.notify('notify test', 'ok')
print('notify called -> ' .. tostring(C.Notify))

-- wall check: white when hidden, green when visible
RR.cfg.esp.players = true
RR.cfg.esp.visCheck = true
RR.cfg.esp.box = true
MockWall = false
tick(3)
local oc = RR.espCache.players[OtherPlayer]
print('seen open -> ' .. tostring(oc and oc.seen))
if oc and oc.box and oc.box.Color then
    print(string.format('open box R=%.2f G=%.2f', oc.box.Color.R, oc.box.Color.G))
end
MockWall = true
if oc then oc.visAt = nil end
tick(3)
print('seen walled -> ' .. tostring(oc and oc.seen))
if oc and oc.box and oc.box.Color then
    print(string.format('walled box R=%.2f G=%.2f', oc.box.Color.R, oc.box.Color.G))
end
MockWall = false

RR.cfg.ply.fly = false
tick(2)

-- config: save, mutate, reload, enum round-trip
RR.cfg.aim.key = Enum.KeyCode.G
RR.cfg.aim.fov = 133
RR.cfg.esp.rate = 45
RR.cfg.misc.menuKey = Enum.KeyCode.F4
local savedOk = RR.config.save(true)

print('config save -> ' .. tostring(savedOk) .. ' hasFile=' .. tostring(RR.config.hasFile()))
-- enum must be written as a plain string; anything else means pack() walked
-- into an Enum object and the next inject will throw on decode.
local rawCfg = readfile(RR.config.path)
print('enum in file -> ' .. tostring(rawCfg:match('"key"%s*:%s*"([^"]*)"')))
if not rawCfg:find('"Enum:KeyCode:G"', 1, true) then error('enum not packed as a string') end
if rawCfg:find('Enum.KeyCode', 1, true) then error('tostring leaked into the config file') end
RR.cfg.aim.key = Enum.KeyCode.C
RR.cfg.aim.fov = 1
RR.cfg.esp.rate = 5
RR.cfg.misc.menuKey = Enum.KeyCode.Insert
local loadOk = RR.config.load(nil, true)
print('config load -> ' .. tostring(loadOk)
    .. ' fov=' .. tostring(RR.cfg.aim.fov)
    .. ' rate=' .. tostring(RR.cfg.esp.rate)
    .. ' key=' .. tostring(RR.cfg.aim.key.Name)
    .. ' menu=' .. tostring(RR.cfg.misc.menuKey.Name))
if not (loadOk and RR.cfg.aim.fov == 133 and RR.cfg.esp.rate == 45
        and RR.cfg.aim.key == Enum.KeyCode.G and RR.cfg.misc.menuKey == Enum.KeyCode.F4) then
    error('config round-trip failed')
end

-- corrupt file must not blow up or scramble live settings
writefile(RR.config.path, "{not json")
local badOk = RR.config.load(nil, true)
print('corrupt load -> ' .. tostring(badOk) .. ' fov kept=' .. tostring(RR.cfg.aim.fov))
if badOk or RR.cfg.aim.fov ~= 133 then error('corrupt config was applied') end

-- reset restores factory values
RR.config.reset()
print('reset -> fov=' .. tostring(RR.cfg.aim.fov) .. ' rate=' .. tostring(RR.cfg.esp.rate)
    .. ' key=' .. tostring(RR.cfg.aim.key))
if RR.cfg.aim.fov ~= 160 or RR.cfg.esp.rate ~= 30 then error('reset did not restore defaults') end

-- slots
RR.cfg.esp.rate = 55
RR.config.save("farm", true)
local slots = RR.config.slots()
print('slots -> ' .. table.concat(slots, ","))
if #slots ~= 1 or slots[1] ~= "farm" then error('slot listing wrong') end
RR.cfg.esp.rate = 7
RR.config.load("farm", true)
print('slot load -> rate=' .. tostring(RR.cfg.esp.rate))
if RR.cfg.esp.rate ~= 55 then error('slot load failed') end

print('config delete -> ' .. tostring(RR.config.delete("farm")))
if RR.config.hasFile("farm") then error('delete left the slot behind') end
if #RR.config.slots() ~= 0 then error('slots still lists a deleted file') end
print('slots after delete -> ' .. tostring(#RR.config.slots()))

-- persist: loader must carry the live config and the hub url
local q = __queued()
print('persist queued -> ' .. tostring(q ~= nil) .. ' via=' .. tostring(RR.persist.via))
if not q then error('queue_on_teleport was never armed') end
if not q:find('RobRush.cfg.json', 1, true) then error('loader does not write config') end
if not q:find(RR.cfg.misc.hubUrl, 1, true) then error('loader does not fetch the hub') end
if not q:find('fov', 1, true) then error('loader snapshot is empty') end
if q:find('RR.alive') then error('loader depends on the dead instance') end
-- the queued chunk runs in the NEXT game where the file api may not exist.
-- an unguarded pcall(writefile, ...) there is "attempt to call a nil value" on line 1.
if not q:find('if CFG and typeof(writefile)', 1, true) then
    error('loader writes the config without a typeof guard - dies in the new game')
end
-- and it must actually run. simulate the empty environment: no writefile,
-- HttpGet fails once, then the hub source arrives.
do
    local savedWrite, savedGet, savedLs = writefile, game.HttpGet, loadstring
    writefile = nil
    local tries = 0
    game.HttpGet = function()
        tries = tries + 1
        if tries < 3 then error('place still loading') end
        return string.rep('--', 26000) .. string.char(10) .. 'LOADED = true'
    end
    local chunk = assert(savedLs(q), 'queued loader does not compile')
    local ran = pcall(chunk)
    game.HttpGet, writefile, loadstring = savedGet, savedWrite, savedLs
    if not ran then error('queued loader errored in an empty environment') end
    if not LOADED then error('queued loader never reached the hub') end
    LOADED = nil
    print('loader in empty env -> ok after ' .. tries .. ' fetches')
end

RR.cfg.misc.reExec = false
RR.persist.setEnabled(false)
if RR.persist.via ~= nil then error('disable did not clear') end

-- gun: no recoil / no spread / rapid fire
local gf, wcfg = __gunfeel, __weaponCfg
print('gun modules -> ok=' .. tostring(RR.gun.ok))
if not RR.gun.ok then error('gun module never bound to GunFeel') end

RR.cfg.gun.noRecoil = false
RR.cfg.gun.noSpread = false
RR.cfg.gun.rapid = false
RR.gun.apply()
if gf.SPREAD_EASE ~= 0.9 then error('spread ease not restored') end
local back = gf.recoilStep()
if back.X == 0 and back.Y == 0 then error('recoilStep was left stubbed') end

RR.cfg.gun.noRecoil = true
RR.cfg.gun.noSpread = true
RR.cfg.gun.rapid = true
RR.cfg.gun.fireRate = 0.03
RR.gun.apply()
print('no recoil -> step=' .. tostring(gf.recoilStep()) .. ' ease=' .. tostring(gf.SPREAD_EASE)
    .. ' off=' .. #gf.data().recoil.off)
if gf.SPREAD_EASE ~= 0 then error('no spread did not zero SPREAD_EASE') end
local step = gf.recoilStep()
if step.X ~= 0 or step.Y ~= 0 then error('recoilStep still returns kick') end
if #gf.data().recoil.off ~= 2 then error('recoil pattern not flattened') end
if gf.data().recoil.bullet ~= 0 then error('bullet randomness not zeroed') end
print('rapid fire -> cd=' .. tostring(wcfg.rc556_m1.rr.cd) .. ' rpm=' .. tostring(wcfg.rc556_m1.rpm))
if math.abs(wcfg.rc556_m1.rr.cd - 0.03) > 1e-9 then error('fire interval not applied') end
if math.abs(wcfg.rc556_m1.rpm - 2000) > 0.5 then error('rpm not synced to fire interval') end

-- new weapon equipped later must also come up without recoil
gf.setWeapon({ rr = { recoil = { off = { 1, 2, 3, 4 }, bullet = 0.5 } } })
if #gf.data().recoil.off ~= 2 then error('setWeapon hook did not tame the new weapon') end

-- quick reload: magazine timer + the three shotgun shell stages
RR.cfg.gun.quickReload = true
RR.gun.apply()
print('quick reload -> t=' .. tostring(wcfg.rc556_m1.reloadTime)
    .. ' cast=' .. tostring(wcfg.harris500.shells.castTime))
if wcfg.rc556_m1.reloadTime >= 0.5 then error('magazine reloadTime not shortened') end
if wcfg.harris500.shells.castTime >= 0.5 then error('shell cast stage not shortened') end
RR.cfg.gun.quickReload = false
RR.gun.apply()
if wcfg.rc556_m1.reloadTime ~= 2.467 then error('reloadTime not restored') end
if wcfg.harris500.shells.castTime ~= 0.917 then error('shell cast stage not restored') end

-- auto reload: tap reload on the last round, never after the mag is empty
RR.cfg.gun.autoReload = true
if not RR.gun.ensureAutoReload() then error('auto reload never armed') end
LP:SetAttribute("RRWeaponSlot", 0)
LP:SetAttribute("RREq_weapon_0", "rc556_m1")
local hudEl = __hud
hudEl.set("ammoFrac", 10 / 30)
__drainQueue(20)
if __reloadCalls() ~= 0 then error('auto reload fired with rounds still in the mag') end
hudEl.set("ammoFrac", 1 / 30)
__drainQueue(20)
print('auto reload -> fires=' .. tostring(__reloadCalls()))
if __reloadCalls() ~= 1 then error('auto reload did not tap reload on the last round') end
hudEl.set("ammoFrac", 1 / 30)
__drainQueue(20)
if __reloadCalls() ~= 1 then error('auto reload spammed inside the cooldown') end
RR.cfg.gun.autoReload = false

RR.cfg.gun.rapid = false
RR.cfg.gun.noRecoil = false
RR.gun.apply()
print('rapid off -> cd=' .. tostring(wcfg.rc556_m1.rr.cd))
if math.abs(wcfg.rc556_m1.rr.cd - 60 / 660) > 1e-9 then error('original cadence not restored') end
local restored = gf.data().recoil
if #restored.off < 4 or restored.bullet ~= 0.5 then error('recoil table not restored') end

RR_Destroy()
__drainQueue(500)
print('MOCK OK')
"""

with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    f.write(mock + "\n" + cheat + tail)

r = subprocess.run([LUAU, OUT], capture_output=True, text=True, timeout=180)
print(r.stdout.strip())
print(r.stderr.strip())
print("rc:", r.returncode)

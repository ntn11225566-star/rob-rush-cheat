-- ============================================================================
-- GUN — no recoil / no spread / rapid fire / quick reload / auto reload
-- ============================================================================
-- Everything here lives in client modules under ReplicatedStorage/RobRushWeapons:
--   GunFeel : camera kick, viewmodel kick, spread accumulator (purely visual)
--   Config  : per-weapon table read live on every shot. rr.cd is the cadence
--             gate, reloadTime is the only delay in the reload path, and the
--             shotgun shell stages are shells.preTime/castTime/postTime.
--   Hud     : Hud.set("ammoFrac", ammo/mag) every frame — the cheapest way to
--             read the magazine without touching CombatClient's locals.
-- require() hands back the same cached table the running CombatClient holds, so
-- overwriting a field here is what the next shot sees.
RR.gun = {
    ok = false, cfg = nil, gunfeel = nil, hud = nil, orig = nil,
    recoilOrig = {}, cdOrig = {}, reloadOrig = {},
    lastReload = 0, armed = false,
}

local RS = ReplicatedStorage
local VIM = game:GetService("VirtualInputManager")

local RELOAD_FAST = 0.05 -- not 0: Hud divides by reloadTime for the progress bar

local function mod(name)
    local folder = RS:FindFirstChild("RobRushWeapons")
    if not folder then return nil end
    local node = folder:FindFirstChild(name)
    if not node then return nil end
    local ok, value = pcall(require, node)
    return (ok and type(value) == "table") and value or nil
end

-- recoil tables live in RRData and are shared with the live weapon entry, so a
-- zeroed table stays zeroed across weapon swaps. keep the original to undo.
local function tame(gunfeel)
    local data = gunfeel.data and gunfeel.data()
    local recoil = data and data.recoil
    if type(recoil) ~= "table" then return end
    if not RR.gun.recoilOrig[recoil] then
        RR.gun.recoilOrig[recoil] = {
            off = recoil.off, bullet = recoil.bullet, cum = recoil.cum,
            boundY = recoil.boundY, thrY = recoil.thrY, attack = recoil.attack,
        }
    end
    recoil.off = { 0, 0 }
    recoil.bullet = 0
    recoil.cum = 0
    recoil.boundY = 0
    recoil.thrY = 0
    recoil.attack = 0
end

local function untame()
    for recoil, saved in pairs(RR.gun.recoilOrig) do
        for k, v in pairs(saved) do recoil[k] = v end
    end
    RR.gun.recoilOrig = {}
end

-- reload path is `playOver(anim, reloadTime); task.delay(reloadTime, refill)`
-- for magazines, and three timed stages for shell-by-shell shotguns.
local function quickReloadOn(config)
    for id, w in pairs(config) do
        if type(w) == "table" and type(w.reloadTime) == "number" then
            local saved = RR.gun.reloadOrig[id]
            if not saved then
                saved = { t = w.reloadTime, shells = nil }
                if type(w.shells) == "table" then
                    saved.shells = {
                        preTime = w.shells.preTime,
                        castTime = w.shells.castTime,
                        postTime = w.shells.postTime,
                    }
                end
                RR.gun.reloadOrig[id] = saved
            end
            w.reloadTime = RELOAD_FAST
            if type(w.shells) == "table" then
                w.shells.preTime = 0
                w.shells.castTime = RELOAD_FAST
                w.shells.postTime = 0
            end
        end
    end
end

local function quickReloadOff()
    for id, saved in pairs(RR.gun.reloadOrig) do
        local w = RR.gun.cfg and RR.gun.cfg[id]
        if type(w) == "table" then
            w.reloadTime = saved.t
            if type(w.shells) == "table" and saved.shells then
                w.shells.preTime = saved.shells.preTime
                w.shells.castTime = saved.shells.castTime
                w.shells.postTime = saved.shells.postTime
            end
        end
    end
    RR.gun.reloadOrig = {}
end

-- the game's own reload entry point. LS_TouchInput.Reload is what CombatClient
-- listens to on mobile; on PC there is no event, so send the R key instead.
local function pressReload()
    local fired = false
    pcall(function()
        local node = RS:FindFirstChild("LS_TouchInput")
        if not node then return end
        local ev = require(node).Reload
        if ev and ev.Fire then ev:Fire() fired = true end
    end)
    if fired then return true end
    if UIS:GetFocusedTextBox() then return false end
    pcall(function()
        VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
    end)
    return true
end

-- CombatClient pushes ammoFrac (ammo/mag) every frame. wrapping Hud.set is the
-- only way to see the magazine without reimplementing its locals, and it is one
-- branch per frame. the tap happens at one round left, never at zero, so the
-- empty-magazine path (dry click + 0.2s delay) never runs.
function RR.gun.ensureAutoReload()
    if RR.gun.armed then return true end
    local hud = RR.gun.hud or mod("Hud")
    if not hud or type(hud.set) ~= "function" then return false end
    RR.gun.hud = hud
    RR.gun.armed = true

    local function magOf()
        local config = RR.gun.cfg
        if not config then return nil end
        local slot = LP:GetAttribute("RRWeaponSlot")
        local id = LP:GetAttribute("RREq_weapon_" .. tostring(slot or 0))
        local w = id and config[id]
        return (type(w) == "table" and type(w.mag) == "number") and w.mag or nil
    end

    local original = hud.set
    hud.set = function(key, value, ...)
        if key == "ammoFrac" and RR.alive and RR.cfg.gun.autoReload
            and type(value) == "number" then
            local mag = magOf()
            if mag and mag > 1 and value > 0 and value <= (1 / mag) + 0.0005
                and os.clock() - RR.gun.lastReload > 0.5 then
                RR.gun.lastReload = os.clock()
                task.spawn(pressReload)
            end
        end
        return original(key, value, ...)
    end
    return true
end

function RR.gun.apply()
    local gunfeel = RR.gun.gunfeel or mod("GunFeel")
    local config = RR.gun.cfg or mod("Config")
    RR.gun.gunfeel, RR.gun.cfg = gunfeel, config
    RR.gun.ok = gunfeel ~= nil
    if not gunfeel then return false end

    local cfg = RR.cfg.gun

    if not RR.gun.orig then
        RR.gun.orig = {
            ease = gunfeel.SPREAD_EASE,
            recoilStep = gunfeel.recoilStep,
            kickShot = gunfeel.kickShot,
            pointKick = gunfeel.pointKick,
            bodyKick = gunfeel.bodyKick,
            setWeapon = gunfeel.setWeapon,
        }
    end
    local o = RR.gun.orig

    -- ---- no spread: computeShot multiplies the accumulator by SPREAD_EASE -----
    gunfeel.SPREAD_EASE = cfg.noSpread and 0 or o.ease

    -- ---- no recoil: the four things CombatClient applies to the camera --------
    if cfg.noRecoil then
        gunfeel.recoilStep = function() return Vector2.zero end
        gunfeel.kickShot = function() end
        gunfeel.pointKick = function() end
        gunfeel.bodyKick = function() end
        if o.setWeapon then
            gunfeel.setWeapon = function(w)
                o.setWeapon(w)
                tame(gunfeel)
            end
        end
        tame(gunfeel)
    else
        gunfeel.recoilStep = o.recoilStep
        gunfeel.kickShot = o.kickShot
        gunfeel.pointKick = o.pointKick
        gunfeel.bodyKick = o.bodyKick
        gunfeel.setWeapon = o.setWeapon
        untame()
    end

    if config then
        -- ---- fire rate: rr.cd is the only gate the client checks --------------
        for id, w in pairs(config) do
            if type(w) == "table" and type(w.rr) == "table" and type(w.rr.cd) == "number" then
                if cfg.rapid then
                    RR.gun.cdOrig[id] = RR.gun.cdOrig[id] or w.rr.cd
                    w.rr.cd = cfg.fireRate
                    w.rpm = 60 / cfg.fireRate
                elseif RR.gun.cdOrig[id] then
                    w.rr.cd = RR.gun.cdOrig[id]
                    w.rpm = 60 / w.rr.cd
                    RR.gun.cdOrig[id] = nil
                end
            end
        end

        -- ---- quick reload: shrink the reload timers --------------------------
        if cfg.quickReload then
            quickReloadOn(config)
        else
            quickReloadOff()
        end
    end

    return true
end

-- Config is built at require time, so one pass covers every weapon; retry only
-- while the module tree is still missing (early inject).
task.spawn(function()
    local n = 0
    while RR.alive and not RR.gun.ok and n < 60 do
        n = n + 1
        if RR.gun.apply() then break end
        task.wait(0.5)
    end
    if RR.alive and RR.cfg.gun.autoReload then RR.gun.ensureAutoReload() end
end)

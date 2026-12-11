-- ============================================================================
-- GUN — no recoil / no spread / rapid fire
-- ============================================================================
-- All three live in client modules under ReplicatedStorage/RobRushWeapons:
--   GunFeel : camera kick, viewmodel kick, spread accumulator (purely visual)
--   Config  : per-weapon table, read live on every shot (rr.cd = the cadence gate)
-- require() returns the same cached table the running CombatClient already holds,
-- so overwriting a field here is what the next shot sees.
RR.gun = { ok = false, cfg = nil, gunfeel = nil, orig = nil, recoilOrig = {}, cdOrig = {} }

local RS = ReplicatedStorage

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

    -- ---- fire rate: rr.cd is the only gate the client checks ------------------
    if config then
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
end)

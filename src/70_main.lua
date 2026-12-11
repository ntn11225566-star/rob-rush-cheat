-- ============================================================================
-- MAIN — pages, wiring, lifecycle
-- ============================================================================
local UI = RR.UI

-- fullbright -----------------------------------------------------------------
local fbSaved = nil
function RR.setFullbright(state)
    if state then
        if not fbSaved then
            fbSaved = {
                Brightness = Lighting.Brightness,
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
                FogEnd = Lighting.FogEnd,
                ClockTime = Lighting.ClockTime,
            }
        end
        Lighting.Brightness = 3
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        Lighting.FogEnd = 100000
        Lighting.ClockTime = 14
    elseif fbSaved then
        Lighting.Brightness = fbSaved.Brightness
        Lighting.Ambient = fbSaved.Ambient
        Lighting.OutdoorAmbient = fbSaved.OutdoorAmbient
        Lighting.FogEnd = fbSaved.FogEnd
        Lighting.ClockTime = fbSaved.ClockTime
        fbSaved = nil
    end
end

-- ============================================================================
-- AIMBOT PAGE
-- ============================================================================
local aimPage = UI.pages.aim
UI.Section(aimPage, "targeting")
UI.Toggle(aimPage, "Enable aimbot", RR.cfg.aim.enabled, function(v) RR.cfg.aim.enabled = v end)
UI.Keybind(aimPage, "Aim key", RR.cfg.aim.key, function(k) RR.cfg.aim.key = k end)
UI.Cycler(aimPage, "Hitbox", { "Head", "Torso", "Pelvis", "Random" }, RR.cfg.aim.part, function(v) RR.cfg.aim.part = v end)
UI.Slider(aimPage, "FOV", 20, 600, RR.cfg.aim.fov, 0, "px", function(v) RR.cfg.aim.fov = v end)
UI.Slider(aimPage, "Smoothing", 1, 30, RR.cfg.aim.smooth, 1, "", function(v) RR.cfg.aim.smooth = v end)
UI.Slider(aimPage, "Max distance", 50, 1500, RR.cfg.aim.maxDist, 0, "m", function(v) RR.cfg.aim.maxDist = v end)
UI.Toggle(aimPage, "Visible only", RR.cfg.aim.visible, function(v) RR.cfg.aim.visible = v end)
UI.Toggle(aimPage, "Team check", RR.cfg.aim.teamCheck, function(v) RR.cfg.aim.teamCheck = v end)

UI.Section(aimPage, "silent aim")
UI.Toggle(aimPage, "Silent aim", RR.cfg.aim.silent, function(v)
    RR.cfg.aim.silent = v
    if v then RR.installHook() end
end)
UI.Slider(aimPage, "Silent FOV", 40, 900, RR.cfg.aim.silentFov, 0, "px", function(v) RR.cfg.aim.silentFov = v end)
UI.Toggle(aimPage, "Wallbang (through walls)", RR.cfg.aim.wallbang, function(v) RR.cfg.aim.wallbang = v end)
UI.Toggle(aimPage, "Sync aim remote", RR.cfg.aim.sendAim, function(v) RR.cfg.aim.sendAim = v end)

UI.Section(aimPage, "automation")
UI.Toggle(aimPage, "Auto fire", RR.cfg.aim.autoFire, function(v) RR.cfg.aim.autoFire = v end)
UI.Slider(aimPage, "Fire delay", 0.03, 1, RR.cfg.aim.fireDelay, 2, "s", function(v) RR.cfg.aim.fireDelay = v end)
UI.Toggle(aimPage, "Triggerbot", RR.cfg.aim.triggerbot, function(v) RR.cfg.aim.triggerbot = v end)
UI.Slider(aimPage, "Trigger delay", 0.02, 0.5, RR.cfg.aim.triggerDelay, 2, "s", function(v) RR.cfg.aim.triggerDelay = v end)
UI.Button(aimPage, "Test shot (instant)", function()
    local ok, msg = RR.manualShot()
    RR.notify(msg, ok and "ok" or "error")
end)

-- ============================================================================
-- WEAPON PAGE (gun mods)
-- ============================================================================
UI.Section(aimPage, "weapon")
UI.Toggle(aimPage, "No recoil", RR.cfg.gun.noRecoil, function(v)
    RR.cfg.gun.noRecoil = v
    if not RR.gun.apply() then RR.notify("gun modules not loaded yet", "warn") end
end)
UI.Toggle(aimPage, "No spread", RR.cfg.gun.noSpread, function(v)
    RR.cfg.gun.noSpread = v
    if not RR.gun.apply() then RR.notify("gun modules not loaded yet", "warn") end
end)
UI.Toggle(aimPage, "Rapid fire", RR.cfg.gun.rapid, function(v)
    RR.cfg.gun.rapid = v
    if not RR.gun.apply() then RR.notify("gun modules not loaded yet", "warn") end
end)
UI.Slider(aimPage, "Fire interval", 0.01, 0.5, RR.cfg.gun.fireRate, 3, "s", function(v)
    RR.cfg.gun.fireRate = v
    if RR.cfg.gun.rapid then RR.gun.apply() end
end)
UI.Label(aimPage, "Fire interval is the cooldown the client checks per shot. "
    .. "0.03 = ~33 shots/sec. Only the client gate is removed - the server still owns hit validation.")
UI.Toggle(aimPage, "Quick reload", RR.cfg.gun.quickReload, function(v)
    RR.cfg.gun.quickReload = v
    if not RR.gun.apply() then RR.notify("gun modules not loaded yet", "warn") end
end)
UI.Toggle(aimPage, "Auto reload", RR.cfg.gun.autoReload, function(v)
    RR.cfg.gun.autoReload = v
    if v then
        if not RR.gun.ensureAutoReload() then RR.notify("waiting for the Combat remote", "warn") end
    end
end)
UI.Label(aimPage, "Quick reload zeroes reloadTime (magazine guns) and the three "
    .. "shell stages. Auto reload taps R one round early, so the empty path never runs.")

-- ============================================================================
-- VISUALS PAGE
-- ============================================================================
local visPage = UI.pages.visuals
UI.Section(visPage, "players")
UI.Toggle(visPage, "Player ESP", RR.cfg.esp.players, function(v) RR.cfg.esp.players = v end)
UI.Toggle(visPage, "Wall check (white / green)", RR.cfg.esp.visCheck, function(v) RR.cfg.esp.visCheck = v end)
UI.Toggle(visPage, "Box", RR.cfg.esp.box, function(v) RR.cfg.esp.box = v end)
UI.Toggle(visPage, "Name", RR.cfg.esp.name, function(v) RR.cfg.esp.name = v end)
UI.Toggle(visPage, "Health bar", RR.cfg.esp.health, function(v) RR.cfg.esp.health = v end)
UI.Toggle(visPage, "Distance", RR.cfg.esp.dist, function(v) RR.cfg.esp.dist = v end)
UI.Toggle(visPage, "Role", RR.cfg.esp.role, function(v) RR.cfg.esp.role = v end)
UI.Toggle(visPage, "Weapon", RR.cfg.esp.weapon, function(v) RR.cfg.esp.weapon = v end)
UI.Toggle(visPage, "Tracer", RR.cfg.esp.tracer, function(v) RR.cfg.esp.tracer = v end)
UI.Toggle(visPage, "Skeleton", RR.cfg.esp.skeleton, function(v) RR.cfg.esp.skeleton = v end)
UI.Toggle(visPage, "Highlight", RR.cfg.esp.highlight, function(v) RR.cfg.esp.highlight = v end)

UI.Section(visPage, "world")
UI.Toggle(visPage, "Car ESP", RR.cfg.esp.cars, function(v) RR.cfg.esp.cars = v end)
UI.Toggle(visPage, "Loot ESP", RR.cfg.esp.loot, function(v) RR.cfg.esp.loot = v end)
UI.Toggle(visPage, "Prompt ESP", RR.cfg.esp.prompts, function(v) RR.cfg.esp.prompts = v end)
UI.Toggle(visPage, "Crosshair", RR.cfg.esp.crosshair, function(v) RR.cfg.esp.crosshair = v end)
UI.Toggle(visPage, "Fullbright", RR.cfg.esp.fullbright, function(v)
    RR.cfg.esp.fullbright = v
    RR.setFullbright(v)
end)

UI.Section(visPage, "performance")
UI.Slider(visPage, "ESP refresh rate", 10, 60, RR.cfg.esp.rate, 0, "hz", function(v)
    RR.cfg.esp.rate = math.floor(v)
end)
UI.Slider(visPage, "ESP max distance", 100, 5000, RR.cfg.esp.maxDist, 0, " studs", function(v)
    RR.cfg.esp.maxDist = math.floor(v)
end)
UI.Toggle(visPage, "Auto quality drop", RR.cfg.esp.adaptive, function(v) RR.cfg.esp.adaptive = v end)
UI.Label(visPage, "Auto quality drop skips skeletons and tracers for a couple of seconds whenever a pass costs more than 8ms.")

-- ============================================================================
-- VEHICLE PAGE
-- ============================================================================
local vehPage = UI.pages.vehicle
UI.Section(vehPage, "speed")
UI.Toggle(vehPage, "Speed boost", RR.cfg.veh.speed, function(v) RR.cfg.veh.speed = v end)
UI.Slider(vehPage, "Multiplier", 1, 6, RR.cfg.veh.mult, 1, "x", function(v) RR.cfg.veh.mult = v end)
UI.Slider(vehPage, "Max speed", 50, 800, RR.cfg.veh.maxSpeed, 0, "", function(v) RR.cfg.veh.maxSpeed = v end)

UI.Section(vehPage, "movement")
UI.Toggle(vehPage, "Jump", RR.cfg.veh.jump, function(v) RR.cfg.veh.jump = v end)
UI.Keybind(vehPage, "Jump key", RR.cfg.veh.jumpKey, function(k) RR.cfg.veh.jumpKey = k end)
UI.Slider(vehPage, "Jump power", 20, 300, RR.cfg.veh.jumpPower, 0, "", function(v) RR.cfg.veh.jumpPower = v end)
UI.Toggle(vehPage, "Fly", RR.cfg.veh.fly, function(v) RR.cfg.veh.fly = v end)
UI.Slider(vehPage, "Fly speed", 20, 400, RR.cfg.veh.flySpeed, 0, "", function(v) RR.cfg.veh.flySpeed = v end)
UI.Toggle(vehPage, "Auto flip", RR.cfg.veh.autoFlip, function(v) RR.cfg.veh.autoFlip = v end)

UI.Section(vehPage, "damage")
UI.Toggle(vehPage, "Ram damage spoof", RR.cfg.veh.ramDamage, function(v)
    RR.cfg.veh.ramDamage = v
    if v then RR.installHook() end
end)
UI.Slider(vehPage, "Ram multiplier", 2, 100, RR.cfg.veh.ramMult, 0, "x", function(v) RR.cfg.veh.ramMult = v end)
UI.Button(vehPage, "Flip car now", function()
    local ok, msg = RR.flipCar()
    RR.notify(msg, ok and "ok" or "error")
end)
UI.Button(vehPage, "Boost car forward", function()
    local ok, msg = RR.boostCar()
    RR.notify(msg, ok and "ok" or "error")
end)
UI.Button(vehPage, "Ram nearest player", function()
    local ok, msg = RR.ramNearest()
    RR.notify(msg, ok and "ok" or "error")
end)

-- ============================================================================
-- PLAYER PAGE
-- ============================================================================
local plyPage = UI.pages.player
UI.Section(plyPage, "movement")
UI.Toggle(plyPage, "Walk speed", RR.cfg.ply.walk, function(v) RR.cfg.ply.walk = v end)
UI.Slider(plyPage, "Speed", 16, 200, RR.cfg.ply.walkSpeed, 0, "", function(v) RR.cfg.ply.walkSpeed = v end)
UI.Toggle(plyPage, "Jump power", RR.cfg.ply.jump, function(v) RR.cfg.ply.jump = v end)
UI.Slider(plyPage, "Jump", 50, 300, RR.cfg.ply.jumpPower, 0, "", function(v) RR.cfg.ply.jumpPower = v end)
UI.Toggle(plyPage, "Infinite jump", RR.cfg.ply.infJump, function(v) RR.cfg.ply.infJump = v end)
UI.Toggle(plyPage, "Noclip", RR.cfg.ply.noclip, function(v) RR.cfg.ply.noclip = v end)

UI.Section(plyPage, "fly")
UI.Toggle(plyPage, "Fly", RR.cfg.ply.fly, function(v) RR.cfg.ply.fly = v end)
UI.Slider(plyPage, "Fly speed", 20, 300, RR.cfg.ply.flySpeed, 0, "", function(v) RR.cfg.ply.flySpeed = v end)
UI.Toggle(plyPage, "Freeze", RR.cfg.ply.freeze, function(v) RR.cfg.ply.freeze = v end)

UI.Section(plyPage, "teleport")
UI.Button(plyPage, "Teleport to nearest car", function()
    local ok, msg = RR.teleportToCar()
    RR.notify(msg, ok and "ok" or "error")
end)
UI.Button(plyPage, "Teleport to safe spot (spawn)", function()
    local ok, err = RR.teleportTo(Vector3.new(0, 20, 0))
    RR.notify(ok and "teleported" or err, ok and "ok" or "error")
end)

-- ============================================================================
-- PLAYERS PAGE
-- ============================================================================
local plrPage = UI.pages.players
UI.Section(plrPage, "online players")

local pickedPlayer = nil
local playerPick = UI.Dropdown(plrPage, "Pick a player", {}, function(pick)
    pickedPlayer = pick
end)

UI.Button(plrPage, "Teleport to selected", function()
    if not pickedPlayer then
        RR.notify("pick a player first", "warn")
        return
    end
    local ok, err = RR.teleportToPlayer(pickedPlayer)
    RR.notify(ok and ("teleported to " .. pickedPlayer) or err, ok and "ok" or "error")
end)

UI.Button(plrPage, "Refresh list", function()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then list[#list + 1] = plr.Name end
    end
    pcall(function() playerPick:Refresh(list) end)
    RR.notify(#list .. " players listed", "ok")
end)

local function rebuildPlayerList()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then list[#list + 1] = plr.Name end
    end
    local stillThere = false
    for _, n in ipairs(list) do
        if n == pickedPlayer then stillThere = true end
    end
    if not stillThere then pickedPlayer = nil end
    pcall(function() playerPick:Refresh(list) end)
end

Players.PlayerAdded:Connect(function() task.defer(rebuildPlayerList) end)
Players.PlayerRemoving:Connect(function() task.defer(rebuildPlayerList) end)
task.defer(rebuildPlayerList)

-- ============================================================================
-- EXPLOITS PAGE
-- ============================================================================
local expPage = UI.pages.exploits
UI.Section(expPage, "loot")
UI.Toggle(expPage, "Auto loot prompts", RR.cfg.misc.autoLoot, function(v) RR.cfg.misc.autoLoot = v end)
UI.Slider(expPage, "Loot radius", 4, 40, RR.cfg.misc.lootRadius, 0, "m", function(v) RR.cfg.misc.lootRadius = v end)
UI.Slider(expPage, "Loot delay", 0.1, 2, RR.cfg.misc.lootDelay, 2, "s", function(v) RR.cfg.misc.lootDelay = v end)
UI.Toggle(expPage, "Any prompt (risky)", RR.cfg.misc.promptAll, function(v) RR.cfg.misc.promptAll = v end)

UI.Section(expPage, "anti-cheat")
UI.Button(expPage, "Destroy AC banner", function()
    local ok = RR.hideACBanner()
    RR.notify(ok and "banner destroyed" or "banner not found", ok and "ok" or "warn")
end)
UI.Label(expPage, "Strikes / stage are tracked on the watermark. Locked = server paused your actions.")

UI.Section(expPage, "remote probes")
UI.Label(expPage, "These are dev remotes no client script calls. Firing them is a coin flip - watch the console.")
for _, probe in ipairs(RR.probeList) do
    UI.Button(expPage, "Probe " .. probe.name, function()
        RR.probe(probe.name)
    end)
end
UI.Button(expPage, "Dump remote list to console", function()
    RR.logRemotes()
end)

UI.Section(expPage, "remote spy")
UI.Toggle(expPage, "Enable spy", false, function(v)
    RR.setSpy(v)
    if v then RR.attachSpyAll() end
end)
local spyConsole, spyAdd = UI.Console(expPage, 150)
RR.spyConsole = spyAdd
UI.Label(expPage, "Spy logs RemoteEvent traffic into the box above (client-bound events).")

-- ============================================================================
-- SETTINGS PAGE
-- ============================================================================
local setPage = UI.pages.misc
UI.Section(setPage, "hotkeys")
UI.Keybind(setPage, "Menu toggle key", RR.cfg.misc.menuKey, function(k)
    RR.setMenuKey(k)
end, { isMenuToggle = true })
UI.Keybind(setPage, "Panic key (unload)", RR.cfg.misc.panicKey, function(k)
    RR.cfg.misc.panicKey = k
end)
UI.Label(setPage, "Menu toggle hides/shows the window. Panic unloads the whole cheat.")

UI.Section(setPage, "interface")
UI.Toggle(setPage, "Watermark", RR.cfg.misc.watermark, function(v) RR.cfg.misc.watermark = v end)
UI.Button(setPage, "Reopen UI", function()
    RR.showUI()
end)
UI.Button(setPage, "Rejoin server", function()
    RR.persist.apply() -- some executors drop the queue between teleports
    pcall(function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
    end)
end)
UI.Button(setPage, "Unload cheat", function()
    if RR_Destroy then RR_Destroy() end
end, COL_RED)
UI.Label(setPage, "ROB RUSH cheat v" .. RR.version .. " - built for the current live place.")

UI.Section(setPage, "config (survives rejoin)")

local slotName = RR.cfg.misc.configName or ""
if slotName == "" then slotName = RR.config.slots()[1] or "" end

local slotInput = UI.Input(setPage, "config name", slotName, "farm / pvp / main", function(v)
    slotName = tostring(v or "")
    RR.cfg.misc.configName = slotName -- lands in RR.cfg so it survives a rejoin too
end)

local slotDrop = UI.Dropdown(setPage, "saved slots", RR.config.slots(), function(v)
    slotName = tostring(v or "")
    RR.cfg.misc.configName = slotName
    if slotInput and slotInput.Set then pcall(function() slotInput:Set(slotName, true) end) end
end, slotName ~= "" and slotName or nil)

local function currentSlot()
    -- gen2's Input only commits on focus-lost, and clicking Save is not a
    -- guaranteed blur (touch, keyboard-driven clicks). read the live TextBox so
    -- a typed name is never silently lost; committed value is the fallback.
    local live = slotInput and slotInput.input and slotInput.input.Text
    if type(live) == "string" and live ~= "" then
        slotName = live
    elseif slotInput and slotInput.value and slotInput.value ~= "" then
        slotName = tostring(slotInput.value)
    end
    return RR.config.cleanSlot and RR.config.cleanSlot(slotName) or nil
end

local function syncSlots()
    local list = RR.config.slots()
    if slotDrop and slotDrop.Refresh then pcall(function() slotDrop:Refresh(list) end) end
    return list
end
RR.refreshSlots = syncSlots

UI.Button(setPage, "Save config", function()
    local slot = currentSlot()
    if not slot then
        RR.notify("type a config name first (letters, numbers, _ -)", "warn")
        return
    end
    RR.config.name = slot
    RR.cfg.misc.configName = slot
    if RR.config.save(slot) then
        RR.config.save(nil, true) -- mirror to the auto-load file so rejoin keeps it
        syncSlots()
        if slotDrop and slotDrop.Set then pcall(function() slotDrop:Set(slot, true) end) end
    end
end)

UI.Button(setPage, "Load config", function()
    local slot = currentSlot()
    if not slot then
        RR.notify("pick or type a slot name first", "warn")
        return
    end
    if not RR.config.load(slot) then
        if not RR.config.hasFile(slot) then RR.notify("no config named '" .. slot .. "'", "warn") end
        return
    end
    RR.config.name = slot
    RR.cfg.misc.configName = slot
    -- widgets were built from the old RR.cfg. only a fresh inject puts the
    -- loaded values on screen, so re-run the hub.
    RR.reload("loaded " .. slot)
end)

UI.Button(setPage, "Delete slot", function()
    local slot = currentSlot()
    if not slot then return end
    if RR.config.delete(slot) then
        local list = syncSlots()
        slotName = list[1] or ""
        if slotInput and slotInput.Set then pcall(function() slotInput:Set(slotName, true) end) end
        if slotDrop and slotDrop.Set then pcall(function() slotDrop:Set(slotName, true) end) end
    end
end, COL_RED)

UI.Button(setPage, "Reset to defaults", function()
    RR.config.reset()
end)

UI.Label(setPage, (RR.config.hasFS and ("saves to " .. RR.config.path .. " next to the executor")
    or "executor has NO file api - config cannot be saved"))

-- one click tells you exactly which call the executor is missing, so "config
-- broken" stops being a guess.
UI.Button(setPage, "Diagnose config", function()
    local fs, list, del = RR.config.supported()
    local io = RR.config.io or {}
    local parts = {
        "writefile=" .. tostring(io.write ~= nil),
        "readfile=" .. tostring(io.read ~= nil),
        "isfile=" .. tostring(io.isfile ~= nil),
        "listfiles=" .. tostring(io.listfiles ~= nil),
        "delfile=" .. tostring(io.delfile ~= nil),
        "makefolder=" .. tostring(typeof(makefolder) == "function"),
    }
    local probe = "RobRush.probe.json"
    local okW = io.write and pcall(io.write, probe, "1") or false
    local okR = okW and io.read and pcall(io.read, probe) or false
    if io.delfile then pcall(io.delfile, probe) end
    local verdict = (fs and list and del) and "file api ok"
        or "degraded: no list/delete"
    local msg = verdict .. " | " .. table.concat(parts, " ")
        .. " | roundtrip=" .. tostring(okW and okR)
        .. " | lastError=" .. tostring(RR.config.lastError or "none")
    warn("[RobRush config] " .. msg)
    RR.notify(msg, io.write and "ok" or "error")
end)
UI.Label(setPage, RR.config.status and RR.config.status() or "")

UI.Section(setPage, "auto re-execute (survives teleport)")
UI.Toggle(setPage, "Re-execute after teleport", RR.cfg.misc.reExec, function(v)
    local ok = RR.persist.setEnabled(v)
    if v and not ok then
        RR.notify("executor has no queue_on_teleport - cannot re-exec on teleport", "warn")
    end
end)
UI.Button(setPage, "Re-arm now", function()
    local ok = RR.persist.apply()
    RR.notify(ok and ("armed via " .. tostring(RR.persist.via)) or "no queue_on_teleport support", ok and "ok" or "error")
end)
UI.Label(setPage, (RR.persist.available() and ("executor: " .. tostring(RR.persist.via or "idle")) or "executor: no queue_on_teleport")
    .. " - the loader saves your config, so settings land in the next place too.")

-- ============================================================================
-- LIFECYCLE
-- ============================================================================
function RR_Destroy()
    if not RR.alive then return end
    RR.alive = false
    pcall(RR.uninstallHook)
    for _, c in ipairs(RR.connections) do
        pcall(function() c:Disconnect() end)
    end
    RR.connections = {}
    pcall(function() RR.setFullbright(false) end)
    pcall(function()
        if RR.car and RR.car.chassis then
            local parts = RR.car.chassis.Parent
        end
    end)
    pcall(function()
        local function kill(obj)
            if typeof(obj) == "table" then
                for _, sub in pairs(obj) do kill(sub) end
            elseif typeof(obj) == "userdata" then
                pcall(function() obj:Remove() end)
            end
        end
        kill(RR.espCache)
        if RR.gui then RR.gui:Destroy() end
    end)
    pcall(RR.unloadUI)
    GENV.RR = nil
    GENV.RR_Destroy = nil
    print("[RobRush] unloaded")
end
GENV.RR_Destroy = RR_Destroy

-- startup toast --------------------------------------------------------------
task.delay(0.6, function()
    local keyName = RR.cfg.misc.menuKey and RR.cfg.misc.menuKey.Name or "INSERT"
    RR.notify("loaded - " .. keyName .. " toggles the menu", "ok")
end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    -- gen2 already toggles on this key; only step in when there is no window
    if not RR.window and input.KeyCode == RR.cfg.misc.menuKey then
        RR.toggleUI()
    elseif input.KeyCode == RR.cfg.misc.panicKey then
        if RR_Destroy then RR_Destroy() end
    end
end)

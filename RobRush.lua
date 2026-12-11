--[[
    ROB RUSH - external cheat hub
    loadstring(game:HttpGet("https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua"))()
    ui: rayfield gen2 (https://sirius.menu/gen2)
    insert or rayfield's menu key = toggle, end = unload
]]

-- ==== 00_globals.lua ==========================================================
--[[ ==========================================================================
        ██████╗  ██████╗ ██████╗     ██████╗ ██╗   ██╗███████╗██╗  ██╗
        ██╔══██╗██╔═══██╗██╔══██╗    ██╔══██╗██║   ██║██╔════╝██║  ██║
        ██████╔╝██║   ██║██████╔╝    ██████╔╝██║   ██║███████╗███████║
        ██╔══██╗██║   ██║██╔══██╗    ██╔══██╗██║   ██║╚════██║██╔══██║
        ██║  ██║╚██████╔╝██████╔╝    ██║  ██║╚██████╔╝███████║██║  ██║
        ╚═╝  ╚═╝ ╚═════╝ ╚═════╝     ╚═╝  ╚═╝ ╚═════╝ ╚══════╝╚═╝  ╚═╝
        ROB RUSH — cheat v1.0 — by Mahi
        aimbot / silent aim / esp / vehicle mods / auto loot / remote spy
   ========================================================================== ]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
local GENV = (typeof(getgenv) == "function" and getgenv()) or _G

if GENV.RR_Destroy then
    pcall(GENV.RR_Destroy)
end

local RR = {
    version = "1.0",
    alive = true,
    ac = { lockedUntil = 0, blockedAt = 0 },
    lastShot = 0,
    lastPunch = 0,
    fps = 0,
}
GENV.RR = RR

-- ============================================================================
-- CONFIG — every default lives here. tweak away.
-- ============================================================================
RR.cfg = {
    aim = {
        enabled = false,
        key = Enum.KeyCode.C,
        silent = false,
        silentFov = 220,
        camera = true,
        fov = 160,
        drawFov = true,
        smooth = 6,
        part = "Head",
        visible = true,
        wallbang = false,
        autoFire = false,
        fireDelay = 0.12,
        triggerbot = false,
        triggerDelay = 0.08,
        sendAim = true,
        predict = 0.02,
        maxDist = 700,
        teamCheck = false,
        punch = false,
    },
    esp = {
        players = false,
        box = true,
        name = true,
        health = true,
        dist = true,
        role = true,
        weapon = true,
        tracer = false,
        skeleton = false,
        highlight = false,
        cars = false,
        loot = false,
        prompts = false,
        crosshair = true,
        fullbright = false,
        visCheck = true,
        rate = 30,
        maxDist = 1200,
        adaptive = true,
        fov = 70,
        clock = -1,
    },
    veh = {
        speed = false,
        mult = 1.8,
        maxSpeed = 300,
        jump = false,
        jumpKey = Enum.KeyCode.X,
        jumpPower = 90,
        fly = false,
        flySpeed = 120,
        ramDamage = false,
        ramMult = 30,
        autoFlip = false,
    },
    ply = {
        walk = false,
        walkSpeed = 30,
        jump = false,
        jumpPower = 70,
        infJump = false,
        noclip = false,
        fly = false,
        flySpeed = 70,
        freeze = false,
    },
    gun = {
        noRecoil = false,
        noSpread = false,
        rapid = false,
        fireRate = 0.03,
        quickReload = false,
        autoReload = false,
    },
    misc = {
        autoLoot = false,
        lootRadius = 14,
        lootDelay = 0.35,
        promptAll = false,
        spy = false,
        watermark = true,
        menuKey = Enum.KeyCode.Insert,
        panicKey = Enum.KeyCode.End,
        reExec = true,
        configName = "",
        hubUrl = "https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
    },
}

-- ============================================================================
-- EXECUTOR CAPABILITIES
-- ============================================================================
local hasDraw = false
pcall(function()
    local d = Drawing.new("Square")
    d:Remove()
    hasDraw = true
end)

local hasHook = (typeof(hookmetamethod) == "function") and (typeof(getnamecallmethod) == "function") and (typeof(getrawmetatable) == "function")
local fireProximityPrompt = (typeof(fireproximityprompt) == "function") and fireproximityprompt or nil
local setClipboard = (typeof(setclipboard) == "function") and setclipboard or nil

local ACCENT = Color3.fromRGB(255, 122, 24)
local COL_BG = Color3.fromRGB(13, 13, 17)
local COL_PANEL = Color3.fromRGB(19, 19, 25)
local COL_ELEMENT = Color3.fromRGB(28, 28, 36)
local COL_ELEMENT2 = Color3.fromRGB(36, 36, 46)
local COL_TEXT = Color3.fromRGB(235, 235, 245)
local COL_DIM = Color3.fromRGB(130, 130, 145)
local COL_RED = Color3.fromRGB(255, 82, 82)
local COL_BLUE = Color3.fromRGB(82, 148, 255)
local COL_GREEN = Color3.fromRGB(90, 220, 130)

-- ============================================================================
-- HELPERS
-- ============================================================================
function RR.notify(text, kind)
    print("[RobRush] " .. tostring(text))
end

local function getChar(plr)
    plr = plr or LP
    local char = plr.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return char, hum, hrp
end
RR.getChar = getChar

local function remote(name)
    if not RR.remotes then RR.remotes = {} end
    local cached = RR.remotes[name]
    if cached and cached.Parent then return cached end
    local ok, found = pcall(function()
        return ReplicatedStorage:FindFirstChild(name, true)
    end)
    if ok and found then
        RR.remotes[name] = found
        return found
    end
    return nil
end
RR.remote = remote

local function round(n, d)
    d = d or 0
    local m = 10 ^ d
    return math.floor(n * m + 0.5) / m
end

local function describe(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "Instance" then
        return v.Name .. " (" .. v.ClassName .. ")"
    elseif t == "Vector3" then
        return string.format("V3(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
    elseif t == "CFrame" then
        local p = v.Position
        return string.format("CF(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
    elseif t == "table" then
        if depth > 1 then return "{...}" end
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = tostring(k) .. "=" .. describe(val, depth + 1)
            if #parts > 5 then break end
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "boolean" or t == "number" then
        return tostring(v)
    elseif t == "string" then
        if #v > 40 then return v:sub(1, 40) .. "..." end
        return v
    elseif t == "nil" then
        return "nil"
    end
    return tostring(v)
end
RR.describe = describe

local function w2s(pos)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local v, onScreen = cam:WorldToViewportPoint(pos)
    if v.Z <= 0 then return nil end
    return { x = v.X, y = v.Y, z = v.Z, onScreen = onScreen }
end
RR.w2s = w2s

-- allocation-free w2s. the esp pass calls this thousands of times a second and
-- every call used to build a fresh table - that alone was feeding the gc.
local function w2sInto(out, pos)
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local v, onScreen = cam:WorldToViewportPoint(pos)
    if v.Z <= 0 then return false end
    out.x, out.y, out.z, out.onScreen = v.X, v.Y, v.Z, onScreen
    return true
end
RR.w2sInto = w2sInto

local function getRoleName(plr)
    local role = plr:GetAttribute("RRRole")
    if role == "Police" then return "POLICE", COL_BLUE end
    if role == "Criminal" then return "CRIMINAL", COL_RED end
    return nil
end
RR.getRoleName = getRoleName

local function isACLocked()
    return os.clock() < (RR.ac.lockedUntil or 0)
end
RR.isACLocked = isACLocked

-- ==== 05_config.lua ===========================================================
-- ============================================================================
-- CONFIG — persist RR.cfg so settings survive a rejoin
-- ============================================================================
-- Loaded before the UI builds (05 runs before 10), so every widget comes up on
-- the saved value instead of being flipped afterwards. Load/Reset at runtime
-- therefore apply on the next inject by design.
RR.config = { path = "RobRush.cfg.json", slot = nil, lastError = nil, name = "" }

local HS = game:GetService("HttpService")
local ENV = (typeof(getgenv) == "function" and getgenv()) or _G
local hasFS = (typeof(writefile) == "function") and (typeof(readfile) == "function")
local canList = typeof(isfile) == "function"
local canDelete = typeof(delfile) == "function"

-- some executors only expose the file api on getgenv(), not as a global read.
-- pick whichever side actually answers.
if not hasFS then
    hasFS = (typeof(ENV.writefile) == "function") and (typeof(ENV.readfile) == "function")
end
if not canList then canList = typeof(ENV.isfile) == "function" end
if not canDelete then canDelete = typeof(ENV.delfile) == "function" end

local wfile = typeof(writefile) == "function" and writefile or ENV.writefile
local rfile = typeof(readfile) == "function" and readfile or ENV.readfile
local ifile = typeof(isfile) == "function" and isfile or ENV.isfile
local dfile = typeof(delfile) == "function" and delfile or ENV.delfile
local lfiles = typeof(listfiles) == "function" and listfiles or ENV.listfiles

-- resolved handles, so callers (diagnose UI) use the same source the config
-- module picked instead of the bare globals, which some executors leave empty.
RR.config.io = { write = wfile, read = rfile, isfile = ifile, delfile = dfile, listfiles = lfiles }

RR.config.hasFS = hasFS

local function cleanSlot(slot)
    if type(slot) ~= "string" then return nil end
    local name = slot:gsub("[^%w_%-]", "")
    if name == "" then return nil end
    return name:sub(1, 32)
end

local function pathFor(slot)
    local name = cleanSlot(slot)
    if name then return "RobRush.cfg." .. name .. ".json" end
    return RR.config.path
end
RR.config.cleanSlot = cleanSlot

-- Never touch .EnumType: on a real EnumItem it is the Enum object itself, which
-- has no .Name and cannot be concatenated. tostring(item) is the one stable
-- read and yields exactly "Enum.KeyCode.F2".
local function isEnumItem(v)
    if typeof(v) == "EnumItem" then return true end
    -- harness fakes enums as plain tables; match the same tostring shape
    if type(v) ~= "table" or type(v.Name) ~= "string" then return false end
    return tostring(v):match("^Enum%.[%w_]+%.") ~= nil
end

local function pack(value)
    if isEnumItem(value) then
        local kind, key = tostring(value):match("^Enum%.([%w_]+)%.([%w_]+)$")
        if kind then return "Enum:" .. kind .. ":" .. key end
        return value.Name
    end
    return value
end

local function unpackValue(value)
    if type(value) == "string" then
        local enumType, key = value:match("^Enum:(%w+):(%w+)$")
        if enumType then
            local ok, item = pcall(function() return Enum[enumType][key] end)
            return (ok and item) or nil -- looked like an enum but was not one
        end
    end
    return value
end

-- Walks the shape of the defaults, never the file. a stale config cannot add
-- keys that no longer exist, and a wrong type is dropped instead of applied.
-- enum items are tables under the hood, so they must be checked first or the
-- walk will try to recurse into them.
local function apply(dst, src)
    for k, v in pairs(dst) do
        if type(v) == "table" and not isEnumItem(v) then
            if type(src[k]) == "table" then apply(v, src[k]) end
        else
            local incoming = src[k]
            if incoming ~= nil and type(incoming) ~= "table" then
                local converted = unpackValue(incoming)
                if converted ~= nil and typeof(converted) == typeof(v) then
                    dst[k] = converted
                end
            end
        end
    end
end

local function flatten()
    local out = {}
    for section, values in pairs(RR.cfg) do
        if type(values) == "table" then
            local flat = {}
            for k, v in pairs(values) do flat[k] = pack(v) end
            out[section] = flat
        end
    end
    return out
end

-- pristine snapshot, taken before anything can touch RR.cfg. never let a bad
-- value in RR.cfg take the whole hub down at load time: a missing default
-- snapshot only costs the "reset" button, not the cheat.
RR.config.flatten = flatten
local okDefaults, defaultsOrErr = pcall(function() return HS:JSONEncode(flatten()) end)
local defaults = okDefaults and defaultsOrErr or "{}"
if not okDefaults then
    RR.config.lastError = tostring(defaultsOrErr)
end

-- current cfg as a json string, or nil. persist uses this so the loader and the
-- config file can never disagree about enum encoding.
function RR.config.encode()
    local ok, json = pcall(function() return HS:JSONEncode(flatten()) end)
    return ok and json or nil
end

function RR.config.save(slot, silent)
    if type(slot) == "boolean" then slot, silent = nil, slot end
    if not hasFS then
        if not silent then RR.notify("executor has no file access - cannot save", "warn") end
        return false
    end
    local ok, json = pcall(function() return HS:JSONEncode(flatten()) end)
    if not ok then
        RR.config.lastError = tostring(json)
        if not silent then RR.notify("could not encode config", "error") end
        return false
    end
    local file = pathFor(slot)
    local wrote, err = pcall(wfile, file, json)
    -- some executors accept writefile and silently drop the bytes. read it back
    -- so a "saved" toast never lies.
    if wrote and typeof(rfile) == "function" then
        local okBack, back = pcall(rfile, file)
        if not okBack or back ~= json then
            wrote = false
            err = "write did not persist (" .. tostring(okBack and "content mismatch" or back) .. ")"
        end
    end
    if not wrote then RR.config.lastError = tostring(err) end
    if wrote then RR.config.slot = cleanSlot(slot) end
    if not silent then
        RR.notify(wrote and ("saved " .. file) or ("save failed: " .. tostring(err)),
            wrote and "ok" or "error")
    end
    return wrote
end

function RR.config.load(slot, silent)
    if type(slot) == "boolean" then slot, silent = nil, slot end
    if not hasFS then
        if not silent then RR.notify("executor has no file access - cannot load", "warn") end
        return false
    end
    local file = pathFor(slot)
    if canList then
        local ok, present = pcall(ifile, file)
        if not ok or present ~= true then
            if not silent then RR.notify("no config at " .. file, "warn") end
            return false
        end
    end
    local ok, raw = pcall(rfile, file)
    if not ok or type(raw) ~= "string" or #raw == 0 then
        if not silent then RR.notify("could not read " .. file, "error") end
        return false
    end
    local decodedOk, data = pcall(function() return HS:JSONDecode(raw) end)
    if not decodedOk or type(data) ~= "table" then
        RR.config.lastError = tostring(data)
        if not silent then RR.notify("config file is corrupt", "error") end
        return false
    end
    apply(RR.cfg, data)
    RR.config.loaded = true
    RR.config.slot = cleanSlot(slot)
    if not silent then RR.notify("loaded " .. file .. " - applies on next inject", "ok") end
    return true
end

function RR.config.delete(slot)
    if not (hasFS and canDelete) then return false end
    local name = cleanSlot(slot)
    if not name then return false end
    local file = pathFor(name)
    local ok = pcall(dfile, file)
    if ok then RR.notify("deleted " .. file, "ok") end
    return ok
end

function RR.config.reset()
    local ok, data = pcall(function() return HS:JSONDecode(defaults) end)
    if not ok or type(data) ~= "table" then return false end
    apply(RR.cfg, data)
    RR.notify("defaults restored - applies on next inject", "ok")
    return true
end

-- one line the Settings page shows so a save/load is never silent.
function RR.config.status()
    local parts = {}
    parts[#parts + 1] = hasFS and ("file api ok") or ("NO file api - cannot save")
    if RR.config.name and RR.config.name ~= "" then
        parts[#parts + 1] = "slot: " .. RR.config.name
    end
    local list = RR.config.slots()
    parts[#parts + 1] = #list > 0 and (#list .. " saved: " .. table.concat(list, ", ")) or "no saved configs"
    return table.concat(parts, "  |  ")
end

function RR.config.hasFile(slot)
    if not hasFS then return false end
    local file = pathFor((type(slot) == "string" and slot) or nil)
    if canList then
        local ok, exists = pcall(ifile, file)
        return ok and exists == true
    end
    return pcall(rfile, file)
end

RR.config.supported = function() return hasFS, canList, canDelete end

function RR.config.slots()
    if not hasFS or typeof(lfiles) ~= "function" then return {} end
    local ok, files = pcall(lfiles)
    if not ok or type(files) ~= "table" then return {} end
    local out = {}
    for _, f in ipairs(files) do
        local slot = tostring(f):match("RobRush%.cfg%.([%w_%-]+)%.json$")
        if slot then out[#out + 1] = slot end
    end
    return out
end

pcall(function() RR.config.load(nil, true) end)
-- ==== 10_ui.lua ===============================================================
-- ============================================================================
-- UI — Rayfield Gen2 backend
-- the rest of the hub talks to UI.Toggle / UI.Slider / UI.Button etc. so the
-- backend can be swapped without touching any feature module.
-- ============================================================================
local UI = { pages = {}, tabs = {}, active = "aim" }
RR.UI = UI

local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(parent, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return new("UIStroke", {
        Color = color or Color3.fromRGB(48, 48, 62),
        Thickness = thickness or 1,
        Transparency = transparency or 0,
    }, parent)
end

local function dummyHandle()
    return setmetatable({}, {
        __index = function()
            return function() end
        end,
    })
end

local function stubPage()
    return setmetatable({}, {
        __index = function()
            return function() return dummyHandle() end
        end,
    })
end

-- ============================================================================
-- OVERLAY — watermark + crosshair stay hand-drawn, they are not part of the
-- menu (rayfield has no element that tracks fps / AC state)
-- ============================================================================
local guiParent = (typeof(gethui) == "function" and gethui()) or LP:WaitForChild("PlayerGui")
local gui = new("ScreenGui", {
    Name = "RobRushOverlay",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
}, guiParent)
RR.gui = gui

local watermark = new("Frame", {
    Name = "Watermark",
    Position = UDim2.new(0, 14, 0, 12),
    Size = UDim2.new(0, 210, 0, 26),
    BackgroundColor3 = COL_BG,
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    ZIndex = 40,
}, gui)
corner(watermark, 6)
stroke(watermark, Color3.fromRGB(45, 45, 58), 1, 0.3)
local wmLabel = new("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 8, 0, 0),
    Size = UDim2.new(1, -12, 1, 0),
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = COL_TEXT,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "ROB RUSH | ...",
    ZIndex = 41,
}, watermark)

local crossContainer = new("Frame", {
    Name = "Crosshair",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0, 40, 0, 40),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 30,
}, gui)
local crossParts = {}
for _, def in ipairs({
    { UDim2.new(0.5, -1, 0, 4), UDim2.new(0, 2, 0, 10) },
    { UDim2.new(0.5, -1, 1, -14), UDim2.new(0, 2, 0, 10) },
    { UDim2.new(0, 4, 0.5, -1), UDim2.new(0, 10, 0, 2) },
    { UDim2.new(1, -14, 0.5, -1), UDim2.new(0, 10, 0, 2) },
    { UDim2.new(0.5, -1, 0.5, -1), UDim2.new(0, 2, 0, 2) },
}) do
    local f = new("Frame", {
        Position = def[1],
        Size = def[2],
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        ZIndex = 31,
    }, crossContainer)
    stroke(f, Color3.new(0, 0, 0), 1, 0.5)
    crossParts[#crossParts + 1] = f
end
RR.crossContainer = crossContainer

-- ============================================================================
-- RAYFIELD LOAD
-- secure mode = no marketplace asset ids for an AC to fingerprint. needs file
-- access to cache, so it only turns on when the executor can actually do it.
-- set getgenv().ROBRUSH_SECURE = false before loading to force it off
-- ============================================================================
local RF
do
    local env = GENV
    local wantSecure = env.ROBRUSH_SECURE
    if wantSecure == nil then
        wantSecure = (typeof(getcustomasset) == "function") and (typeof(writefile) == "function")
    end
    if wantSecure then
        env.RAYFIELD_SECURE = true
    end
    local ok, lib = pcall(function()
        local compile = loadstring or load
        return compile(game:HttpGet("https://sirius.menu/gen2"))()
    end)
    if ok and type(lib) == "table" and lib.CreateWindow then
        RF = lib
    else
        warn("[ROBRUSH] rayfield gen2 failed to load - running without a menu")
    end
end

local window
if RF then
    local ok, w = pcall(function()
        return RF:CreateWindow({
            name = "ROB RUSH",
            subtitle = "hub v" .. RR.version,
            sidebarLayout = true,
            theme = "ember",
            showName = "ROB RUSH",
        })
    end)
    if ok then window = w end
end
RR.window = window

-- menu key -------------------------------------------------------------------
-- gen2 owns the toggle (it listens on window.settings.toggleKeybind), so we
-- push our key into its setting instead of connecting a second InputBegan and
-- toggling twice on one press.
function RR.setMenuKey(key)
    if not key then return end
    RR.cfg.misc.menuKey = key
    local w = RR.window
    if not w then return end
    pcall(function()
        if w.settings then w.settings.toggleKeybind = key end
        if w.SaveSettings then w:SaveSettings() end
    end)
end

-- key resolution order: our config file > gen2's own saved key > default.
do
    local saved = nil
    if window then
        pcall(function() saved = window.settings and window.settings.toggleKeybind end)
    end
    if RR.config.loaded then
        RR.setMenuKey(RR.cfg.misc.menuKey) -- config file is the source of truth
    elseif saved and saved ~= Enum.KeyCode.K and saved ~= Enum.KeyCode.Unknown then
        RR.cfg.misc.menuKey = saved
    else
        RR.setMenuKey(RR.cfg.misc.menuKey)
    end
end

-- notifications --------------------------------------------------------------
local baseNotify = RR.notify
function RR.notify(text, kind)
    baseNotify(text, kind)
    if not window then return end
    local title = "ROB RUSH"
    if kind == "error" then
        title = "error"
    elseif kind == "warn" then
        title = "warning"
    elseif kind == "ok" then
        title = "ok"
    end
    pcall(function()
        window:Notify({ title = title, content = tostring(text), duration = 4 })
    end)
end

function RR.showUI()
    if window then pcall(function() window:Show() end) end
end

function RR.toggleUI()
    if window then pcall(function() window:ToggleHide() end) end
end

function RR.unloadUI()
    if window then pcall(function() window:Unload() end) end
end

-- ============================================================================
-- TABS
-- ============================================================================
local TAB_DEFS = {
    { key = "aim", name = "Aimbot" },
    { key = "visuals", name = "Visuals" },
    { key = "vehicle", name = "Vehicle" },
    { key = "player", name = "Player" },
    { key = "players", name = "Players" },
    { key = "exploits", name = "Exploits" },
    { key = "misc", name = "Settings" },
}

for _, def in ipairs(TAB_DEFS) do
    local page
    if window then
        local ok, tab = pcall(function()
            return window:CreateTab({ name = def.name })
        end)
        if ok then page = tab end
    end
    page = page or stubPage()
    UI.pages[def.key] = page
    UI.tabs[def.key] = page
end

-- ============================================================================
-- ELEMENT ADAPTERS
-- every one degrades to a no-op when rayfield is missing, so the cheat still
-- runs headless with its default config.
-- ============================================================================
function UI.Section(page, title)
    local el
    if page and page.CreateSection then
        local ok, made = pcall(function() page:CreateSection({ name = title }) end)
        if ok then el = made end
    end
    return el or dummyHandle()
end

function UI.Label(page, text)
    local el
    if page and page.CreateText then
        local ok, made = pcall(function() page:CreateText({ text = tostring(text) }) end)
        if ok then el = made end
    end
    return el or dummyHandle()
end

function UI.Toggle(page, name, default, callback)
    if not (page and page.CreateToggle) then return dummyHandle() end
    local ok, el = pcall(function()
        return page:CreateToggle({
            name = name,
            value = default == true,
            callback = function(v)
                if callback then pcall(callback, v == true) end
            end,
        })
    end)
    return (ok and el) or dummyHandle()
end

function UI.Slider(page, name, minv, maxv, default, decimals, suffix, callback)
    if not (page and page.CreateSlider) then return dummyHandle() end
    local step = 10 ^ -(decimals or 0)
    local ok, el = pcall(function()
        return page:CreateSlider({
            name = name,
            range = { minv, maxv },
            increment = step,
            value = default,
            suffix = (suffix ~= nil and suffix ~= "") and suffix or nil,
            callback = function(v)
                if callback then pcall(callback, v) end
            end,
        })
    end)
    return (ok and el) or dummyHandle()
end

function UI.Dropdown(page, name, options, callback, default)
    if not (page and page.CreateDropdown) then return dummyHandle() end
    local ok, el = pcall(function()
        return page:CreateDropdown({
            name = name,
            options = options or {},
            value = default,
            callback = function(v)
                local pick = type(v) == "table" and v[1] or v
                if callback then pcall(callback, pick) end
            end,
        })
    end)
    return (ok and el) or dummyHandle()
end

function UI.Cycler(page, name, options, default, callback)
    return UI.Dropdown(page, name, options, callback, default)
end

-- gen2 spells this CreateInput; CreateText is a read-only label so it cannot be
-- used here. Element exposes :Set(value).
function UI.Input(page, name, default, placeholder, callback)
    local el
    if page and page.CreateInput then
        local ok, made = pcall(function()
            return page:CreateInput({
                name = name,
                value = tostring(default or ""),
                placeholder = placeholder,
                callback = function(v)
                    if callback then pcall(callback, tostring(v or "")) end
                end,
            })
        end)
        if ok then el = made end
    end
    el = el or dummyHandle()
    if type(el) ~= "table" or el.Set == nil then
        local stub = el
        el = setmetatable({}, {
            __index = function(_, k)
                if k == "Set" then return function() end end
                return stub[k]
            end,
        })
    end
    return el
end

function UI.Keybind(page, name, default, callback, opts)
    if not (page and page.CreateKeybind) then return dummyHandle() end
    local props = {
        name = name,
        value = default,
        onChanged = function(k)
            if callback then pcall(callback, k) end
        end,
    }
    if opts then
        for k, v in pairs(opts) do
            if props[k] == nil then props[k] = v end
        end
    end
    local ok, el = pcall(function()
        return page:CreateKeybind(props)
    end)
    return (ok and el) or dummyHandle()
end

function UI.Button(page, name, callback, color)
    if not (page and page.CreateButton) then return dummyHandle() end
    local ok, el = pcall(function()
        return page:CreateButton({
            name = name,
            callback = function()
                if callback then pcall(callback) end
            end,
        })
    end)
    return (ok and el) or dummyHandle()
end

function UI.Console(page, height)
    if not (page and page.CreateConsole) then
        return dummyHandle(), function() end
    end
    local ok, con = pcall(function()
        return page:CreateConsole({
            name = "spy",
            height = height or 150,
            follow = true,
            maxLines = 200,
        })
    end)
    if not ok or not con then
        return dummyHandle(), function() end
    end
    return con, function(text)
        pcall(function() con:Append(tostring(text)) end)
    end
end

-- keep the old name alive, a couple of modules still reach for it
UI.notify = RR.notify

-- ==== 15_net.lua ==============================================================
-- ============================================================================
-- NETWORK LAYER — remote cache + argument interceptors
-- one hookmetamethod for the whole hub, everything else registers here
-- ============================================================================
local remoteCache = {}
RR.remoteCache = remoteCache

function RR.getRemote(name, timeout)
    if remoteCache[name] then return remoteCache[name] end
    local found
    local ok = pcall(function()
        found = ReplicatedStorage:FindFirstChild(name, true)
    end)
    if ok and found then
        remoteCache[name] = found
        return found
    end
    -- some remotes live under player / character
    pcall(function()
        found = LP:FindFirstChild(name, true)
    end)
    if found then
        remoteCache[name] = found
        return found
    end
    if timeout then
        local started = os.clock()
        while os.clock() - started < timeout do
            task.wait(0.25)
            local ok2, f2 = pcall(function() return ReplicatedStorage:FindFirstChild(name, true) end)
            if ok2 and f2 then
                remoteCache[name] = f2
                return f2
            end
        end
    end
    return nil
end

-- interceptors ---------------------------------------------------------------
-- kept as an ordered list for display, but dispatch goes through a per-remote
-- map. the old hook scanned the whole array for every FireServer in the game,
-- and allocated an args table before it even knew if it cared.
RR.interceptors = {}
local hookMap = {}

function RR.addInterceptor(remote, fn, label)
    RR.interceptors[#RR.interceptors + 1] = {
        remote = remote,
        fn = fn,
        label = label or tostring(remote),
    }
    local list = hookMap[remote]
    if not list then
        list = {}
        hookMap[remote] = list
    end
    list[#list + 1] = fn
end

local function runInterceptors(list, args)
    for i = 1, #list do
        local ok, newArgs = pcall(list[i], args)
        if ok and type(newArgs) == "table" then
            args = newArgs
        end
    end
    return args
end

-- namecall hook --------------------------------------------------------------
RR.hookState = { installed = false, original = nil, busy = false }
local hookBusy = false

function RR.installHook()
    if RR.hookState.installed then return true end
    if not hasHook then return false end
    local ok = pcall(function()
        local mt = getrawmetatable(game)
        if not mt then error("no metatable") end
        local original = mt.__namecall
        RR.hookState.original = original
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            -- hot path: anything that is not a hooked FireServer leaves without
            -- touching the varargs, so ordinary method calls stay cheap
            if hookBusy then return original(self, ...) end
            if getnamecallmethod() ~= "FireServer" then return original(self, ...) end
            local list = hookMap[self]
            if not list then return original(self, ...) end

            local args = { ... }
            local n = select("#", ...)
            hookBusy = true
            local newArgs = runInterceptors(list, args)
            hookBusy = false
            if newArgs ~= args then
                return original(self, table.unpack(newArgs, 1, n))
            end
            return original(self, ...)
        end)
        setreadonly(mt, true)
    end)
    RR.hookState.installed = ok
    return ok
end

function RR.uninstallHook()
    if not RR.hookState.installed then return end
    pcall(function()
        local mt = getrawmetatable(game)
        setreadonly(mt, false)
        mt.__namecall = RR.hookState.original
        setreadonly(mt, true)
    end)
    RR.hookState.installed = false
end

-- fire helper that bypasses our own interceptor ------------------------------
function RR.fire(remote, ...)
    if not remote then return end
    local args = { ... }
    local n = select("#", ...)
    hookBusy = true
    local ok, err = pcall(function() remote:FireServer(table.unpack(args, 1, n)) end)
    hookBusy = false
    if not ok then RR.notify("fire failed: " .. tostring(err), "error") end
end

-- remote spy -----------------------------------------------------------------
RR.spyLog = {}
local spyOn = false

function RR.setSpy(state)
    spyOn = state and true or false
    if spyOn and not RR.hookState.installed then RR.installHook() end
end
RR.isSpying = function() return spyOn end

function RR.spyPush(name, args)
    local parts = {}
    for i = 1, math.min(#args, 6) do
        parts[#parts + 1] = RR.describe(args[i])
    end
    local line = string.format("%s(%s)", name, table.concat(parts, ", "))
    table.insert(RR.spyLog, 1, line)
    while #RR.spyLog > 120 do table.remove(RR.spyLog) end
    if RR.spyConsole and spyOn then
        pcall(RR.spyConsole, line)
    end
end

-- global spy of every RemoteEvent/RemoteFunction (registered from 70_main) ---
function RR.attachSpyAll()
    if RR.spyAttached then return end
    RR.spyAttached = true
    local function hookRemote(obj)
        if not (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) then return end
        if obj:GetAttribute("RRSpyHooked") then return end
        obj:SetAttribute("RRSpyHooked", true)
        local name = obj.Name
        if obj:IsA("RemoteEvent") then
            local conn
            conn = obj.OnClientEvent:Connect(function(...)
                if spyOn then RR.spyPush("<< " .. name, { ... }) end
            end)
            RR.track(conn)
        end
    end
    pcall(function()
        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do hookRemote(d) end
        ReplicatedStorage.DescendantAdded:Connect(function(d) pcall(hookRemote, d) end)
    end)
end

RR.connections = {}
function RR.track(conn)
    RR.connections[#RR.connections + 1] = conn
    return conn
end

-- ==== 16_persist.lua ==========================================================
-- ============================================================================
-- PERSIST - re-execute the hub after a teleport (Looty Sands <-> Looty Bay)
-- ============================================================================
-- A place change kills this VM, so nothing in memory survives. Executors give
-- us queue_on_teleport: text handed to the executor that runs in the new game.
-- The loader below writes the live config to disk, drops the stale instance
-- (getgenv survives teleports on most executors) and re-executes the hub.
RR.persist = { via = nil }

local function findQueue()
    local candidates = {
        { name = "queue_on_teleport", fn = typeof(queue_on_teleport) == "function" and queue_on_teleport },
        { name = "queueonteleport", fn = typeof(queueonteleport) == "function" and queueonteleport },
        { name = "syn.queue_on_teleport", fn = typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport },
        { name = "fluxus.queue_on_teleport", fn = typeof(fluxus) == "table" and typeof(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport },
        { name = "genv.queue_on_teleport", fn = type(GENV.queue_on_teleport) == "function" and GENV.queue_on_teleport },
    }
    for _, c in ipairs(candidates) do
        if c.fn then return c.fn, c.name end
    end
    return nil, nil
end

function RR.persist.available()
    return (findQueue()) ~= nil
end

-- The queued chunk is compiled and run by the executor in the NEXT game, where
-- the environment can be emptier than the one we armed in: a bare
-- "pcall(writefile, ...)" then dies with "attempt to call a nil value" on line 1
-- (writefile is not a global there) and the hub never reloads. So the loader has
-- to be nil-safe, retry the fetch while the new place is still loading, and
-- never reference a file api or HttpGet without a typeof guard.
local function buildLoader()
    -- one encoder for both paths (config file + loader), so the enum format can
    -- never drift between what save() writes and what the loader writes.
    local flat = RR.config.encode and RR.config.encode() or nil
    local q = string.format

    local lines = {
        "local URL = " .. q("%q", RR.cfg.misc.hubUrl),
        "local CFG = " .. (flat and q("%q", flat) or "nil"),
        "if CFG and typeof(writefile) == 'function' then pcall(writefile, "
            .. q("%q", RR.config.path) .. ", CFG) end",
        "for _ = 1, 60 do",
        "    local bust = URL .. '?v=' .. tostring(os.time())",
        "    local got, body = pcall(function() return game:HttpGet(bust, true) end)",
        "    local chunk = got and body or nil",
        "    if not chunk and typeof(request) == 'function' then",
        "        local rok, res = pcall(function() return request({ Url = bust, Method = 'GET' }) end)",
        "        if rok and type(res) == 'table' then chunk = res.Body end",
        "    end",
        "    if type(chunk) == 'string' and #chunk > 50000 then",
        "        local compile = loadstring or load",
        "        local fn = compile and compile(chunk) or nil",
        "        if fn then",
        "            local ran = pcall(fn)",
        "            if ran then return end",
        "        end",
        "    end",
        "    pcall(function() task.wait(0.5) end)",
        "end",
        "warn('[RobRush] teleport reload gave up after 30s')",
    }
    return table.concat(lines, "\n")
end

function RR.persist.apply()
    local queue, name = findQueue()
    if not queue then RR.persist.via = nil return false end
    local ok = pcall(queue, buildLoader())
    RR.persist.via = ok and name or nil
    return ok
end

function RR.persist.setEnabled(state)
    RR.cfg.misc.reExec = state == true
    if not RR.cfg.misc.reExec then RR.persist.via = nil return false end
    return RR.persist.apply()
end

-- Rebuild the hub in place: drop the old instance, fetch ourselves again. The
-- widgets read RR.cfg when they are created, so this is the only way a loaded
-- config shows up without the player rejoining.
-- order matters: fetch+compile BEFORE destroying, so a dead url leaves the
-- running hub intact instead of killing the cheat on a failed reload.
function RR.reload(reason)
    if RR.reloading then return end
    RR.reloading = true
    task.defer(function()
        local url = RR.cfg.misc.hubUrl
        local compile = loadstring or load
        local ok, err = pcall(function()
            local chunk = game:HttpGet(url)
            if type(chunk) ~= "string" or #chunk < 50000 then
                error("hub fetch returned nothing")
            end
            local fn = compile(chunk)
            if not fn then error("could not compile hub") end
            RR.notify(reason or "reloading", "ok")
            if RR_Destroy then pcall(RR_Destroy) end
            fn()
        end)
        RR.reloading = false
        if not ok then
            warn("[RobRush] reload failed: " .. tostring(err))
            RR.notify("reload failed - hub left running", "error")
        end
    end)
end

-- Arm at inject. queue_on_teleport is per-executor: some persist it for every
-- teleport, some fire it once, so the Rejoin/teleport paths re-arm too.
if RR.cfg.misc.reExec then
    RR.persist.apply()
end
-- ==== 18_gun.lua ==============================================================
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

-- ==== 20_esp.lua ==============================================================
-- ============================================================================
-- ESP
-- ============================================================================
local espCache = { players = {}, cars = {}, loot = {}, prompts = {} }
RR.espCache = espCache

local function ensureText(cache, key)
    if not hasDraw then return nil end
    local t = cache[key]
    if not t then
        t = Drawing.new("Text")
        t.Center = true
        t.Outline = true
        t.OutlineColor = Color3.new(0, 0, 0)
        t.Font = 2
        t.Size = 13
        t.Visible = false
        cache[key] = t
    end
    return t
end

local function ensureSquare(cache, key, filled)
    if not hasDraw then return nil end
    local s = cache[key]
    if not s then
        s = Drawing.new("Square")
        s.Thickness = 1
        s.Filled = filled and true or false
        s.Visible = false
        cache[key] = s
    end
    return s
end

local function ensureLine(cache, key)
    if not hasDraw then return nil end
    local l = cache[key]
    if not l then
        l = Drawing.new("Line")
        l.Thickness = 1
        l.Visible = false
        cache[key] = l
    end
    return l
end

local function hide(t)
    if t then t.Visible = false end
end

local function clearCache(cache)
    for _, obj in pairs(cache) do
        if typeof(obj) == "Instance" then
            pcall(function() obj:Destroy() end)
        elseif typeof(obj) == "table" then
            for _, sub in pairs(obj) do
                if typeof(sub) == "userdata" or typeof(sub) == "table" then
                    pcall(function() sub:Remove() end)
                end
            end
        else
            pcall(function() obj:Remove() end)
        end
    end
end

-- scratch tables - reused every pass instead of building a new one per call
local boxScratch = {}
local boneA, boneB = {}, {}

-- prompt registry -------------------------------------------------------------
-- workspace:GetDescendants() on a live map is a one-frame hitch of 100ms+ and
-- used to run every two seconds. the scan now walks the tree in slices and
-- DescendantAdded keeps the list current afterwards, so nothing ever blocks.
local promptSet = {}
local promptList = {}
RR.promptCache = promptList

local function promptAdd(p)
    if promptSet[p] then return end
    promptSet[p] = true
    promptList[#promptList + 1] = p
end

local function promptPrune()
    local write = 1
    for read = 1, #promptList do
        local p = promptList[read]
        if p.Parent then
            promptList[write] = p
            write = write + 1
        else
            promptSet[p] = nil
        end
    end
    for i = #promptList, write, -1 do promptList[i] = nil end
end

local promptScan
local SCAN_SLICE = 300

local function scanStep()
    local scan = promptScan
    if not scan then return end
    local queue, budget = scan.queue, SCAN_SLICE
    while budget > 0 and scan.head <= #queue do
        local inst = queue[scan.head]
        scan.head = scan.head + 1
        budget = budget - 1
        if inst:IsA("ProximityPrompt") then
            promptAdd(inst)
        else
            local ok, kids = pcall(inst.GetChildren, inst)
            if ok then
                for i = 1, #kids do queue[#queue + 1] = kids[i] end
            end
        end
    end
    if scan.head > #queue then
        promptScan = nil
        promptPrune()
    end
end

function RR.refreshPrompts()
    promptScan = { queue = { workspace }, head = 1 }
    return promptList
end

RR.track(workspace.DescendantAdded:Connect(function(d)
    if d:IsA("ProximityPrompt") then
        promptAdd(d)
    end
end))

local function promptPos(p)
    local parent = p.Parent
    if not parent then return nil end
    if parent:IsA("Attachment") then return parent.WorldPosition end
    if parent:IsA("BasePart") then return parent.Position end
    if parent:IsA("Model") then
        local ok, pivot = pcall(function() return parent:GetPivot().Position end)
        if ok then return pivot end
    end
    return nil
end
RR.promptPos = promptPos

-- raycast --------------------------------------------------------------------
local rayParams = RaycastParams.new()
pcall(function()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
end)
rayParams.IgnoreWater = true

local rayFilter = {}

function RR.isVisible(part, origin)
    if not part then return false end
    local char = LP.Character
    rayFilter[1] = char
    rayParams.FilterDescendantsInstances = rayFilter
    local from = origin or workspace.CurrentCamera.CFrame.Position
    local dest = part.Position
    local ok, res = pcall(workspace.Raycast, workspace, from, dest - from, rayParams)
    if not ok then return false end
    if not res then return true end
    return res.Instance:IsDescendantOf(part.Parent)
end

-- wall check -----------------------------------------------------------------
-- one raycast can't tell "behind a wall" from "behind another player", so every
-- character is excluded from the filter. whatever the ray still hits is world
-- geometry, and that is the only thing that counts as a wall.
local VIS_HIDDEN = Color3.fromRGB(240, 240, 240)
local VIS_SEEN = Color3.fromRGB(90, 220, 130)
local VIS_INTERVAL = 0.15

local visFilter = RaycastParams.new()
pcall(function()
    visFilter.FilterType = Enum.RaycastFilterType.Exclude
end)
visFilter.IgnoreWater = true
local visFilterAt = 0

local function refreshVisFilter()
    local now = os.clock()
    if now - visFilterAt < 0.5 then return end
    visFilterAt = now
    local list = {}
    local char = LP.Character
    if char then list[#list + 1] = char end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local c = plr.Character
            if c then list[#list + 1] = c end
        end
    end
    if RR.findMyCar then
        local ok, car = pcall(RR.findMyCar)
        if ok and car and car.chassis and car.chassis.Parent then
            list[#list + 1] = car.chassis.Parent
        end
    end
    pcall(function() visFilter.FilterDescendantsInstances = list end)
end

local VIS_PARTS = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }

-- the same four parts were looked up by name on every probe. characters only
-- change on respawn, so resolve them once and keep them.
local function visPartsOf(char, cache)
    if cache.visChar == char and cache.visParts then return cache.visParts end
    local list = {}
    for i = 1, #VIS_PARTS do
        local part = char:FindFirstChild(VIS_PARTS[i])
        if part and part:IsA("BasePart") then list[#list + 1] = part end
    end
    cache.visChar, cache.visParts = char, list
    return list
end

local function seenThroughWorld(char, cache)
    local now = os.clock()
    if not cache.visAt then
        -- stagger so 30 players don't all raycast on the same frame
        cache.visAt = now - math.random() * VIS_INTERVAL
    end
    if now - cache.visAt < VIS_INTERVAL and cache.vis ~= nil then
        return cache.vis
    end
    cache.visAt = now
    refreshVisFilter()
    local cam = workspace.CurrentCamera
    if not cam then return true end
    local camPos = cam.CFrame.Position
    local parts = visPartsOf(char, cache)
    local seen = false
    for i = 1, #parts do
        local pos = parts[i].Position
        local ok, res = pcall(workspace.Raycast, workspace, camPos, pos - camPos, visFilter)
        if not ok or not res then
            seen = true
            break
        end
    end
    cache.vis = seen
    return seen
end

-- drawing helpers ------------------------------------------------------------
local function drawBox(cache, key, minX, minY, maxX, maxY, color, thickness)
    local box = ensureSquare(cache, key)
    if not box then return end
    box.Visible = true
    box.Position = Vector2.new(minX, minY)
    box.Size = Vector2.new(math.max(maxX - minX, 1), math.max(maxY - minY, 1))
    box.Color = color
    box.Thickness = thickness or 1
    box.Transparency = 1
end
RR.drawBox = drawBox

local function modelScreenBounds(model)
    local ok, cf, size = pcall(model.GetBoundingBox, model)
    if not ok or not cf then return nil end
    local minX, minY, maxX, maxY
    for ix = -0.5, 0.5, 1 do
        for iy = -0.5, 0.5, 1 do
            for iz = -0.5, 0.5, 1 do
                local world = cf * Vector3.new(size.X * ix, size.Y * iy, size.Z * iz)
                if w2sInto(boxScratch, world) and boxScratch.onScreen then
                    local sx, sy = boxScratch.x, boxScratch.y
                    minX = minX and math.min(minX, sx) or sx
                    maxX = maxX and math.max(maxX, sx) or sx
                    minY = minY and math.min(minY, sy) or sy
                    maxY = maxY and math.max(maxY, sy) or sy
                end
            end
        end
    end
    if not minX then return nil end
    return minX, minY, maxX, maxY
end

-- skeleton map ---------------------------------------------------------------
local skelPairs = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}
local skelR6 = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
}

local SKEL_KEYS = {}
for i = 1, 16 do SKEL_KEYS[i] = "skel" .. i end

-- 14 bone pairs meant 28 FindFirstChild calls per player per frame. the rig only
-- changes when the character respawns, so resolve it once and cache the parts.
local function bonesOf(char, cache)
    if cache.boneChar == char and cache.bones then return cache.bones end
    local pairsToUse = char:FindFirstChild("UpperTorso") and skelPairs or skelR6
    local list = {}
    for i = 1, #pairsToUse do
        local pair = pairsToUse[i]
        local a = char:FindFirstChild(pair[1])
        local b = char:FindFirstChild(pair[2])
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
            list[#list + 1] = a
            list[#list + 1] = b
        end
    end
    cache.boneChar, cache.bones = char, list
    return list
end

local function drawSkeleton(char, cache, color)
    local bones = bonesOf(char, cache)
    local index = 0
    for i = 1, #bones, 2 do
        local a, b = bones[i], bones[i + 1]
        if w2sInto(boneA, a.Position) and boneA.onScreen
            and w2sInto(boneB, b.Position) and boneB.onScreen then
            index = index + 1
            local line = ensureLine(cache, SKEL_KEYS[index])
            if line then
                line.Visible = true
                line.From = Vector2.new(boneA.x, boneA.y)
                line.To = Vector2.new(boneB.x, boneB.y)
                line.Color = color
                line.Thickness = 1
                line.Transparency = 0.35
            end
        end
    end
    for i = index + 1, 16 do hide(cache[SKEL_KEYS[i]]) end
end

-- highlight helper ----------------------------------------------------------
local function setHighlight(instance, state, fill, outline)
    if not state then
        local existing = instance:FindFirstChild("RRHighlight")
        if existing then existing:Destroy() end
        return
    end
    local hl = instance:FindFirstChild("RRHighlight")
    if not hl then
        hl = Instance.new("Highlight")
        hl.Name = "RRHighlight"
        hl.Parent = instance
    end
    hl.FillColor = fill or Color3.fromRGB(255, 122, 24)
    hl.OutlineColor = outline or Color3.new(1, 1, 1)
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0.2
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
end
RR.setHighlight = setHighlight

-- player esp ----------------------------------------------------------------
local function getCachePlayer(plr)
    local cache = espCache.players[plr]
    if not cache then
        cache = {}
        espCache.players[plr] = cache
    end
    return cache
end

local function hidePlayerCache(cache)
    hide(cache.box)
    hide(cache.name)
    hide(cache.role)
    hide(cache.weapon)
    hide(cache.dist)
    hide(cache.healthBg)
    hide(cache.healthFill)
    hide(cache.tracer)
    for i = 1, 16 do hide(cache[SKEL_KEYS[i]]) end
end

local cfgOnPlayers = function()
    return RR.cfg.esp.players
end
RR.cfgOnPlayers = cfgOnPlayers

local function updatePlayerESP(plr, camPos, lite)
    if plr == LP then return end
    local cache = getCachePlayer(plr)
    local char, hum, hrp = getChar(plr)
    if not RR.cfg.esp.players or not char or not hum or hum.Health <= 0 then
        hidePlayerCache(cache)
        if char then setHighlight(char, false) end
        return
    end

    local dist = 0
    if hrp then
        dist = (camPos - hrp.Position).Magnitude
        if dist > (RR.cfg.esp.maxDist or 1200) then
            hidePlayerCache(cache)
            return
        end
    end

    local minX, minY, maxX, maxY = modelScreenBounds(char)
    if not minX then
        hidePlayerCache(cache)
        return
    end

    local now = os.clock()
    local roleText, roleColor = cache.roleText, cache.roleColor
    if not cache.roleAt or now - cache.roleAt > 1 then
        cache.roleAt = now
        roleText, roleColor = getRoleName(plr)
        cache.roleText, cache.roleColor = roleText, roleColor
    end

    local color = VIS_HIDDEN
    local seen = true
    if RR.cfg.esp.visCheck then
        seen = seenThroughWorld(char, cache)
        color = seen and VIS_SEEN or VIS_HIDDEN
    else
        color = roleColor or VIS_HIDDEN
    end

    if RR.cfg.esp.box then
        drawBox(cache, "box", minX, minY, maxX, maxY, color, 1)
    else
        hide(cache.box)
    end

    local boxW = maxX - minX
    local boxH = maxY - minY

    if RR.cfg.esp.health then
        local bg = ensureSquare(cache, "healthBg", true)
        local fill = ensureSquare(cache, "healthFill", true)
        if bg and fill then
            local barX = minX - 6
            local barW = 3
            bg.Visible = true
            bg.Position = Vector2.new(barX, minY)
            bg.Size = Vector2.new(barW, boxH)
            bg.Color = Color3.fromRGB(20, 20, 20)
            bg.Transparency = 0.35
            fill.Visible = true
            local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            fill.Position = Vector2.new(barX, minY + boxH * (1 - frac))
            fill.Size = Vector2.new(barW, boxH * frac)
            fill.Color = Color3.fromRGB(80, 220, 100):Lerp(Color3.fromRGB(255, 60, 60), 1 - frac)
            fill.Transparency = 0.1
        end
    else
        hide(cache.healthBg)
        hide(cache.healthFill)
    end

    if RR.cfg.esp.name then
        local text = ensureText(cache, "name")
        if text then
            text.Visible = true
            local suffix = RR.cfg.esp.dist and ("  [" .. math.floor(dist) .. "m]") or ""
            text.Text = plr.DisplayName .. suffix
            text.Color = color
            text.Position = Vector2.new((minX + maxX) / 2, minY - 15)
            text.Size = 13
        end
    else
        hide(cache.name)
    end

    local extraY = minY - 30
    if RR.cfg.esp.role and roleText then
        local role = ensureText(cache, "role")
        if role then
            role.Visible = true
            role.Text = roleText
            role.Color = roleColor
            role.Size = 11
            role.Position = Vector2.new((minX + maxX) / 2, extraY)
            extraY = extraY - 13
        end
    else
        hide(cache.role)
    end

    if RR.cfg.esp.weapon then
        local weaponName = cache.weaponName
        if not cache.weaponAt or now - cache.weaponAt > 0.5 then
            cache.weaponAt = now
            local tool = char:FindFirstChildWhichIsA("Tool")
            weaponName = tool and tool.Name or nil
            -- guns are hand-held models, tag them by name
            if not weaponName then
                local kids = char:GetChildren()
                for i = 1, #kids do
                    local child = kids[i]
                    if child:IsA("Model") and child.Name:find("_M") then
                        weaponName = child.Name
                        break
                    end
                end
            end
            cache.weaponName = weaponName
        end
        if weaponName then
            local wp = ensureText(cache, "weapon")
            if wp then
                wp.Visible = true
                wp.Text = weaponName
                wp.Color = Color3.fromRGB(220, 200, 160)
                wp.Size = 10
                wp.Position = Vector2.new((minX + maxX) / 2, extraY)
            end
        else
            hide(cache.weapon)
        end
    else
        hide(cache.weapon)
    end

    if RR.cfg.esp.dist and not RR.cfg.esp.name then
        local dtxt = ensureText(cache, "dist")
        if dtxt then
            dtxt.Visible = true
            dtxt.Text = math.floor(dist) .. "m"
            dtxt.Color = Color3.fromRGB(200, 200, 210)
            dtxt.Size = 11
            dtxt.Position = Vector2.new((minX + maxX) / 2, maxY + 14)
        end
    else
        hide(cache.dist)
    end

    if RR.cfg.esp.tracer and not lite then
        local tracer = ensureLine(cache, "tracer")
        if tracer then
            local vp = workspace.CurrentCamera.ViewportSize
            tracer.Visible = true
            tracer.From = Vector2.new(vp.X / 2, vp.Y)
            tracer.To = Vector2.new((minX + maxX) / 2, maxY)
            tracer.Color = color
            tracer.Thickness = 1
            tracer.Transparency = 0.45
        end
    else
        hide(cache.tracer)
    end

    if RR.cfg.esp.skeleton and not lite then
        drawSkeleton(char, cache, color)
    else
        for i = 1, 16 do hide(cache[SKEL_KEYS[i]]) end
    end

    if RR.cfg.esp.highlight then
        local fill = RR.cfg.esp.visCheck and color or (roleColor or ACCENT)
        setHighlight(char, true, fill, color)
    elseif cache.hl then
        setHighlight(char, false)
    end
    cache.hl = RR.cfg.esp.highlight
    cache.seen = seen
end

-- car esp -------------------------------------------------------------------
local carDataCache = nil
local carDataAttempted = false
local function getCarData()
    if carDataAttempted then return carDataCache end
    carDataAttempted = true
    pcall(function()
        local RS = ReplicatedStorage
        local rsc = RS:FindFirstChild("RobRushCars")
        local cd = rsc and rsc:FindFirstChild("CarData")
        if cd then carDataCache = require(cd) end
    end)
    return carDataCache
end

local function carLabel(model)
    local key = model:GetAttribute("CarKey")
    if not key then
        local heli = model:GetAttribute("RRHeliName")
        if heli then return tostring(heli), "heli" end
        return nil
    end
    local data = getCarData()
    local name = data and data[key] and data[key].Name or tostring(key)
    return name, "car"
end

local carColors = {
    heli = Color3.fromRGB(120, 255, 200),
    car = Color3.fromRGB(120, 200, 255),
}

local carSeen = {}

local function updateCarESP(camPos)
    if not RR.cfg.esp.cars then
        for _, cache in pairs(espCache.cars) do
            hide(cache.box)
            hide(cache.text)
        end
        return
    end
    local cars = workspace:FindFirstChild("Cars")
    if not cars then return end
    table.clear(carSeen)
    local kids = cars:GetChildren()
    for i = 1, #kids do
        local model = kids[i]
        local cache = espCache.cars[model]
        if model:IsA("Model") and model:FindFirstChild("Chassis") then
            local label, kind = carLabel(model)
            if label then
                carSeen[model] = true
                if not cache then
                    cache = {}
                    espCache.cars[model] = cache
                end
                local pivot = model:GetPivot().Position
                local dist = (camPos - pivot).Magnitude
                if dist < 500 then
                    local minX, minY, maxX, maxY = modelScreenBounds(model)
                    if minX then
                        local color = carColors[kind] or carColors.car
                        drawBox(cache, "box", minX, minY, maxX, maxY, color, 1)
                        local text = ensureText(cache, "text")
                        if text then
                            local driver = ""
                            local seat = model:FindFirstChild("DriverSeat", true)
                            if seat and seat:IsA("VehicleSeat") and seat.Occupant then
                                local driverChar = seat.Occupant.Parent
                                local plr = driverChar and Players:GetPlayerFromCharacter(driverChar)
                                if plr then driver = " [" .. plr.DisplayName .. "]" end
                            end
                            text.Visible = true
                            text.Text = label .. driver .. "  " .. math.floor(dist) .. "m"
                            text.Color = color
                            text.Size = 12
                            text.Position = Vector2.new((minX + maxX) / 2, minY - 14)
                        end
                    elseif cache then
                        hide(cache.box)
                        hide(cache.text)
                    end
                elseif cache then
                    hide(cache.box)
                    hide(cache.text)
                end
            end
        elseif cache then
            hide(cache.box)
            hide(cache.text)
        end
    end
    for model, cache in pairs(espCache.cars) do
        if not carSeen[model] then
            hide(cache.box)
            hide(cache.text)
        end
    end
end

-- loot esp ------------------------------------------------------------------
local function lootLabel(inst)
    if inst:GetAttribute("RRLoot") ~= nil then
        local v = inst:GetAttribute("RRLoot")
        if typeof(v) == "string" and #v > 0 and #v < 24 then
            return "LOOT: " .. v
        end
    end
    if CollectionService:HasTag(inst, "RRSafe") then return "SAFE" end
    if CollectionService:HasTag(inst, "RRLootNode") then return "LOOT" end
    return nil
end

local function lootPosition(inst)
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then
        local ok, pivot = pcall(inst.GetPivot, inst)
        if ok and pivot then return pivot.Position end
    end
    return nil
end

-- CollectionService:GetTagged builds a fresh array every call - at 30 passes a
-- second with two tags that is a lot of garbage. one refresh per second is
-- plenty for loot that does not move.
local tagCache = { at = 0, safe = {}, node = {} }
local function refreshTags(now)
    if now - tagCache.at < 1 then return end
    tagCache.at = now
    tagCache.safe = CollectionService:GetTagged("RRSafe")
    tagCache.node = CollectionService:GetTagged("RRLootNode")
end

local lootSeen = {}
local lootScratch = {}

local function updateLootESP(camPos)
    if not RR.cfg.esp.loot and not RR.cfg.esp.prompts then
        for _, cache in pairs(espCache.loot) do hide(cache.text) end
        for _, cache in pairs(espCache.prompts) do hide(cache.text) end
        return
    end
    if RR.cfg.esp.loot then
        refreshTags(os.clock())
        table.clear(lootSeen)
        local function handle(list)
            for i = 1, #list do
                local inst = list[i]
                if not lootSeen[inst] and inst.Parent then
                    lootSeen[inst] = true
                    local label = lootLabel(inst)
                    local pos = label and lootPosition(inst)
                    if pos then
                        local dist = (camPos - pos).Magnitude
                        if dist <= 300 then
                            local cache = espCache.loot[inst]
                            if w2sInto(lootScratch, pos) and lootScratch.onScreen then
                                if not cache then
                                    cache = {}
                                    espCache.loot[inst] = cache
                                end
                                local text = ensureText(cache, "text")
                                if text then
                                    text.Visible = true
                                    text.Text = label .. "  " .. math.floor(dist) .. "m"
                                    text.Color = Color3.fromRGB(255, 215, 90)
                                    text.Size = 11
                                    text.Position = Vector2.new(lootScratch.x, lootScratch.y)
                                end
                            elseif cache then
                                hide(cache.text)
                            end
                        elseif cache then
                            hide(cache.text)
                        end
                    end
                end
            end
        end
        handle(tagCache.safe)
        handle(tagCache.node)
    else
        for _, cache in pairs(espCache.loot) do hide(cache.text) end
    end

    if RR.cfg.esp.prompts then
        local shown = 0
        local list = RR.promptCache
        for i = 1, #list do
            if shown >= 30 then break end
            local prompt = list[i]
            if prompt.Enabled and prompt.Parent then
                local pos = promptPos(prompt)
                if pos then
                    local dist = (camPos - pos).Magnitude
                    if dist <= 150 and w2sInto(lootScratch, pos) and lootScratch.onScreen then
                        local cache = espCache.prompts[prompt]
                        if not cache then
                            cache = {}
                            espCache.prompts[prompt] = cache
                        end
                        local text = ensureText(cache, "text")
                        if text then
                            text.Visible = true
                            text.Text = "[" .. prompt.ActionText .. "] " .. prompt.ObjectText
                            text.Color = Color3.fromRGB(120, 255, 190)
                            text.Size = 10
                            text.Position = Vector2.new(lootScratch.x, lootScratch.y - 12)
                        end
                        shown = shown + 1
                    end
                end
            end
        end
    else
        for _, cache in pairs(espCache.prompts) do hide(cache.text) end
    end
end

-- fov circle / crosshair ----------------------------------------------------
local fovCircle = nil
if hasDraw then
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1.5
        fovCircle.NumSides = 64
        fovCircle.Color = ACCENT
        fovCircle.Filled = false
        fovCircle.Transparency = 0.65
        fovCircle.Visible = false
    end)
end

local function updateOverlay()
    local cam = workspace.CurrentCamera
    if fovCircle then
        local show = RR.cfg.aim.enabled and RR.cfg.aim.drawFov
        fovCircle.Visible = show
        if show then
            local vp = cam.ViewportSize
            fovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
            fovCircle.Radius = RR.cfg.aim.fov
            fovCircle.Color = isACLocked() and COL_RED or ACCENT
        end
    end
    crossContainer.Visible = RR.cfg.esp.crosshair and true or false
end

-- main loop -----------------------------------------------------------------
-- one pass, ticked at cfg.esp.rate instead of every rendered frame. the whole
-- pass is timed; if it blows the frame budget the expensive layers (skeleton,
-- tracers) drop out for a couple of seconds so the game stays responsive.
local espAccum, fpsAccum, fpsFrames, wmAccum = 0, 0, 0, 0
local liteUntil = 0
local lastCross = nil

pcall(RR.refreshPrompts)

local function espPass(camPos, lite)
    if promptScan then scanStep() end
    updateOverlay()

    local players = Players:GetPlayers()
    for i = 1, #players do
        local plr = players[i]
        if plr ~= LP then
            updatePlayerESP(plr, camPos, lite)
        elseif espCache.players[plr] then
            hidePlayerCache(espCache.players[plr])
        end
    end

    updateCarESP(camPos)
    updateLootESP(camPos)
end

RunService.RenderStepped:Connect(function(dt)
    if not RR.alive then return end
    fpsAccum = fpsAccum + dt
    fpsFrames = fpsFrames + 1
    if fpsAccum >= 0.5 then
        RR.fps = math.floor(fpsFrames / fpsAccum + 0.5)
        fpsAccum, fpsFrames = 0, 0
    end

    -- watermark
    wmAccum = wmAccum + dt
    if wmAccum >= 0.25 then
        wmAccum = 0
        local locked = isACLocked()
        local status = locked and "LOCKED" or "OK"
        wmLabel.Text = string.format("ROB RUSH | %d fps | AC: %s", RR.fps or 0, status)
        wmLabel.TextColor3 = locked and COL_RED or COL_TEXT
        watermark.Visible = RR.cfg.misc.watermark
        local col = locked and COL_RED or Color3.new(1, 1, 1)
        if col ~= lastCross then
            lastCross = col
            for i = 1, #crossParts do
                crossParts[i].BackgroundColor3 = col
            end
        end
    end

    local rate = RR.cfg.esp.rate or 30
    if rate <= 0 then return end
    espAccum = espAccum + dt
    local step = 1 / rate
    if espAccum < step then return end
    espAccum = 0

    local cam = workspace.CurrentCamera
    if not cam then return end   -- keep last frames on screen, skip the pass

    local lite = os.clock() < liteUntil
    local started = os.clock()
    local ok, err = pcall(espPass, cam.CFrame.Position, lite)
    if not ok then
        warn("[ROBRUSH] esp pass: " .. tostring(err))
    end
    if RR.cfg.esp.adaptive then
        if os.clock() - started > 0.008 then
            liteUntil = os.clock() + 2
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    local cache = espCache.players[plr]
    if cache then
        clearCache(cache)
        espCache.players[plr] = nil
    end
end)

-- ==== 30_combat.lua ===========================================================
-- ============================================================================
-- COMBAT — camera aim, silent aim (namecall rewrite), triggerbot, autofire
-- ============================================================================
local VIM = game:GetService("VirtualInputManager")

RR.aim = { target = nil, pos = nil, part = nil, screen = nil, visible = false, mode = "none" }

local PART_NAMES = { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" }

local function aimPartOf(char)
    local mode = RR.cfg.aim.part
    if mode == "Head" then
        return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    elseif mode == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    elseif mode == "Pelvis" then
        return char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    end
    local list = {}
    for _, n in ipairs(PART_NAMES) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then list[#list + 1] = p end
    end
    if #list == 0 then return nil end
    return list[math.random(1, #list)]
end

local function roleOf(plr)
    return plr:GetAttribute("RRRole")
end
RR.roleOf = roleOf

local function aliveLocal()
    local _, hum = getChar()
    return hum and hum.Health > 0
end

local targetScratch = {}
local myRoleCache = { at = 0, value = nil }

function RR.getTarget(fovPixels, needVisible)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local camPos = cam.CFrame.Position

    local now = os.clock()
    if now - myRoleCache.at > 1 then
        myRoleCache.at = now
        myRoleCache.value = roleOf(LP)
    end
    local myRole = myRoleCache.value

    local best, bestScore = nil, math.huge
    local maxDist = RR.cfg.aim.maxDist or 700
    local fov = fovPixels or 200
    local players = Players:GetPlayers()

    for i = 1, #players do
        local plr = players[i]
        if plr ~= LP then
            local char, hum, hrp = getChar(plr)
            if char and hum and hrp and hum.Health > 0 then
                local skip = false
                if RR.cfg.aim.teamCheck and myRole and roleOf(plr) == myRole then skip = true end
                if char:GetAttribute("RRState") == "Dead" then skip = true end
                if not skip then
                    local dist = (camPos - hrp.Position).Magnitude
                    if dist <= maxDist then
                        local part = aimPartOf(char)
                        if part and w2sInto(targetScratch, part.Position) then
                            local dx, dy = targetScratch.x - cx, targetScratch.y - cy
                            local score = math.sqrt(dx * dx + dy * dy)
                            if score <= fov and score < bestScore then
                                local visible = RR.isVisible(part, camPos)
                                if (not needVisible) or visible then
                                    bestScore = score
                                    best = {
                                        plr = plr,
                                        char = char,
                                        hum = hum,
                                        hrp = hrp,
                                        part = part,
                                        pos = part.Position,
                                        screen = { x = targetScratch.x, y = targetScratch.y, onScreen = targetScratch.onScreen },
                                        dist = dist,
                                        visible = visible,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- clicking -------------------------------------------------------------------
function RR.pressMouse()
    if typeof(mouse1press) == "function" and typeof(mouse1release) == "function" then
        mouse1press()
        task.delay(0.03, function()
            pcall(mouse1release)
        end)
        return true
    end
    local ok = pcall(function()
        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
    end)
    task.delay(0.03, function()
        pcall(function() VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0) end)
    end)
    return ok
end

-- silent aim interceptor -----------------------------------------------------
local lastSilentSync = 0
local function silentRewrite(args)
    local cfg = RR.cfg.aim
    if not cfg.silent then return args end
    if args[1] ~= "shoot" then return args end
    if isACLocked() then return args end

    local t = RR.aim.silentTarget
    if not t then return args end
    if not t.visible and not cfg.wallbang then return args end
    if cfg.teamCheck and roleOf(LP) and roleOf(t.plr) == roleOf(LP) then return args end

    local newArgs = {}
    for i = 1, #args do newArgs[i] = args[i] end
    if type(args[3]) == "table" then
        local positions, instances = {}, {}
        for i = 1, #args[3] do
            positions[i] = t.pos
            instances[i] = t.part
        end
        newArgs[3] = positions
        newArgs[4] = instances
    else
        newArgs[3] = t.pos
        newArgs[4] = t.part
    end

    if cfg.sendAim then
        local now = os.clock()
        if now - lastSilentSync > 0.25 then
            lastSilentSync = now
            local remote = RR.getRemote("Combat")
            local cam = workspace.CurrentCamera
            if remote and cam and t.char then
                local origin = cam.CFrame.Position
                local dir = (t.pos - origin)
                if dir.Magnitude > 0.01 then
                    task.defer(function()
                        RR.fire(remote, "aim", t.char, dir.Unit, origin)
                    end)
                end
            end
        end
    end
    return newArgs
end

task.spawn(function()
    local combat = RR.getRemote("Combat", 30)
    if combat then
        RR.combatRemote = combat
        RR.addInterceptor(combat, silentRewrite, "Combat.silent")
    end
end)

-- camera aim -----------------------------------------------------------------
local function aimAt(dt)
    local cfg = RR.cfg.aim
    local t = RR.aim.target
    if not t or not cfg.camera then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local goal = CFrame.lookAt(cam.CFrame.Position, t.pos)
    local speed = math.clamp(cfg.smooth, 0.5, 40)
    local alpha = 1 - math.exp(-speed * dt)
    cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

if RR.hasHook or true then
    RunService:BindToRenderStep("RRAimApply", Enum.RenderPriority.Camera.Value + 1, function(dt)
        if not RR.alive then return end
        if not RR.aim.target or not RR.cfg.aim.camera then return end
        pcall(aimAt, dt)
    end)
end

-- per-frame targeting --------------------------------------------------------
-- one render callback for targeting and the target marker. this used to be two
-- separate RenderStepped connections, both scanning the player list every frame.
local triggerAccum = 0
local lastShot = 0

-- aim target marker (drawn through Drawing if present) -----------------------
local marker = nil
if hasDraw then
    pcall(function()
        marker = Drawing.new("Circle")
        marker.Thickness = 1.5
        marker.NumSides = 24
        marker.Radius = 7
        marker.Filled = false
        marker.Color = Color3.fromRGB(255, 122, 24)
        marker.Transparency = 0.8
        marker.Visible = false
    end)
end

RunService.RenderStepped:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.aim
    RR.aim.target = nil
    RR.aim.silentTarget = nil

    local wantCamera = cfg.enabled
    local wantSilent = cfg.silent or cfg.triggerbot
    if wantCamera or wantSilent then
        local holding = wantCamera and aliveLocal() and UIS:IsKeyDown(cfg.key)

        -- camera target sticks to crosshair fov, silent target uses its own radius
        if wantCamera then
            RR.aim.target = RR.getTarget(cfg.fov, cfg.visible)
        end
        if wantSilent then
            local needVis = not cfg.wallbang
            RR.aim.silentTarget = RR.getTarget(cfg.silentFov, needVis)
        end

        if wantCamera and holding and RR.aim.target then
            RR.aim.mode = "camera"
            if cfg.autoFire and os.clock() - lastShot >= cfg.fireDelay then
                lastShot = os.clock()
                RR.pressMouse()
            end
        else
            RR.aim.mode = "none"
        end

        -- triggerbot: only when not already auto-firing
        if cfg.triggerbot and not cfg.autoFire then
            triggerAccum = triggerAccum + dt
            if triggerAccum >= 0.02 then
                triggerAccum = 0
                local t = RR.aim.silentTarget or RR.aim.target
                if t and (t.visible or cfg.wallbang) and not isACLocked() then
                    if os.clock() - lastShot >= cfg.triggerDelay then
                        lastShot = os.clock()
                        RR.pressMouse()
                    end
                end
            end
        end
    else
        RR.aim.mode = "none"
    end

    -- marker
    if marker then
        local t = RR.aim.target or RR.aim.silentTarget
        if t and t.screen then
            marker.Visible = true
            marker.Position = Vector2.new(t.screen.x, t.screen.y)
            marker.Color = t.visible and Color3.fromRGB(255, 122, 24) or Color3.fromRGB(255, 70, 70)
        else
            marker.Visible = false
        end
    end
end)

-- manual shot (used by the "test shot" button) -------------------------------
function RR.manualShot()
    local remote = RR.getRemote("Combat")
    if not remote then return false, "no Combat remote" end
    local t = RR.getTarget(RR.cfg.aim.silentFov, not RR.cfg.aim.wallbang)
    if not t then return false, "no target" end
    local cam = workspace.CurrentCamera
    local origin = cam.CFrame.Position
    RR.fire(remote, "shoot", origin, t.pos, t.part, nil)
    return true, "fired at " .. t.plr.Name
end

-- ==== 40_vehicle.lua ==========================================================
-- ============================================================================
-- VEHICLE — speed, jump, fly, flip, ram damage
-- ============================================================================
local CarsFolder = workspace:WaitForChild("Cars", 30)

RR.car = { model = nil, chassis = nil, seat = nil, data = nil }

local function localHumanoid()
    local _, hum = getChar()
    return hum
end

local carCache = { at = 0, hum = nil, model = nil, chassis = nil }

function RR.findMyCar()
    local hum = localHumanoid()
    if not hum then
        carCache.hum, carCache.model, carCache.chassis = nil, nil, nil
        return nil
    end

    local now = os.clock()
    if carCache.hum == hum and now - carCache.at < 0.25 then
        return carCache.model, carCache.chassis
    end

    local model, chassis

    -- humanoid.SeatPart is one property read. the old version walked every car
    -- in the folder and ran a recursive FindFirstChild("DriverSeat") on each,
    -- sixty times a second, whether or not you were even in a vehicle.
    local seat = hum.SeatPart
    if seat and seat:IsA("BasePart") then
        local node = seat
        for _ = 1, 6 do
            node = node.Parent
            if not node then break end
            local c = node:FindFirstChild("Chassis")
            if c and c:IsA("BasePart") then
                model, chassis = node, c
                break
            end
        end
    end

    if not model and CarsFolder then
        for _, m in ipairs(CarsFolder:GetChildren()) do
            if m:IsA("Model") then
                local s = m:FindFirstChild("DriverSeat", true)
                if s and s:IsA("VehicleSeat") and s.Occupant == hum then
                    local c = m:FindFirstChild("Chassis")
                    if c and c:IsA("BasePart") then
                        model, chassis = m, c
                        break
                    end
                end
            end
        end
    end

    carCache.at, carCache.hum = now, hum
    carCache.model, carCache.chassis = model, chassis
    return model, chassis
end

-- ram damage interceptor ------------------------------------------------------
local ramMult = 30
task.spawn(function()
    local carAction = RR.getRemote("CarAction", 30)
    if not carAction then return end
    RR.carActionRemote = carAction
    RR.addInterceptor(carAction, function(args)
        if args[1] ~= "hit" then return args end
        if not RR.cfg.veh.ramDamage then return args end
        local vel = args[4]
        if typeof(vel) == "Vector3" then
            local newArgs = {}
            for i = 1, #args do newArgs[i] = args[i] end
            newArgs[4] = vel * (RR.cfg.veh.ramMult or ramMult)
            return newArgs
        end
        return args
    end, "CarAction.ram")
end)

-- jump -----------------------------------------------------------------------
local jumpQueued = false
UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == RR.cfg.veh.jumpKey and RR.cfg.veh.jump then
        jumpQueued = true
    end
end)

-- main loop ------------------------------------------------------------------
local flipAccum = 0
local idleAccum = 0
local wasFlipped = false

RunService.Heartbeat:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.veh
    local active = cfg.fly or cfg.speed or cfg.jump or cfg.autoFlip

    if not active then
        -- nothing running: keep the car readout fresh at 4hz instead of doing
        -- seat lookups and velocity math every frame for no reason
        idleAccum = idleAccum + dt
        if idleAccum < 0.25 then return end
        idleAccum = 0
        local model, chassis = RR.findMyCar()
        RR.car.model, RR.car.chassis = model, chassis
        return
    end
    idleAccum = 0

    local model, chassis = RR.findMyCar()
    RR.car.model = model
    RR.car.chassis = chassis
    if not (model and chassis) then return end

    local vel = chassis.AssemblyLinearVelocity

    if cfg.fly then
        local cam = workspace.CurrentCamera
        local dir = cam.CFrame.LookVector
        local vertical = 0
        if UIS:IsKeyDown(Enum.KeyCode.Space) then vertical = vertical + 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vertical = vertical - 1 end
        local target = (dir * cfg.flySpeed) + Vector3.new(0, vertical * cfg.flySpeed * 0.7, 0)
        chassis.AssemblyLinearVelocity = chassis.AssemblyLinearVelocity:Lerp(target, math.clamp(dt * 8, 0, 1))
        chassis.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    else
        if cfg.speed then
            local horizontal = Vector3.new(vel.X, 0, vel.Z)
            local speed = horizontal.Magnitude
            if speed > 1 then
                local boosted = math.min(speed * cfg.mult, cfg.maxSpeed)
                local factor = boosted / speed
                chassis.AssemblyLinearVelocity = Vector3.new(vel.X * factor, vel.Y, vel.Z * factor)
            end
        end
        if jumpQueued then
            jumpQueued = false
            chassis.AssemblyLinearVelocity = Vector3.new(vel.X, cfg.jumpPower, vel.Z)
        end
    end

    if cfg.autoFlip then
        flipAccum = flipAccum + dt
        if flipAccum >= 1 then
            flipAccum = 0
            local up = chassis.CFrame.UpVector
            local flipped = up.Y < 0.25
            if flipped and not wasFlipped then
                local remote = RR.getRemote("CarAction")
                if remote then
                    RR.fire(remote, "flip", model)
                    RR.notify("auto-flip sent", "ok")
                end
            end
            wasFlipped = flipped
        end
    end
end)

function RR.flipCar()
    local model = RR.car.model or select(1, RR.findMyCar())
    if not model then return false, "not in a car" end
    local remote = RR.getRemote("CarAction")
    if not remote then return false, "no CarAction remote" end
    RR.fire(remote, "flip", model)
    return true, "flip sent"
end

function RR.boostCar()
    local _, chassis = RR.findMyCar()
    if not chassis then return false, "not in a car" end
    local cam = workspace.CurrentCamera
    chassis.AssemblyLinearVelocity = cam.CFrame.LookVector * RR.cfg.veh.maxSpeed
    return true, "boosted"
end

function RR.ramNearest()
    local model, chassis = RR.findMyCar()
    if not model or not chassis then return false, "not in a car" end
    local myPos = chassis.Position
    local best, bestDist = nil, math.huge
    for _, inst in ipairs(CollectionService:GetTagged("RRCharacter")) do
        if inst ~= LP.Character then
            local hrp = inst:FindFirstChild("HumanoidRootPart")
            local hum = inst:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local d = (hrp.Position - myPos).Magnitude
                if d < bestDist and d < 250 then
                    best, bestDist = inst, d
                end
            end
        end
    end
    if not best then return false, "no target nearby" end
    local remote = RR.getRemote("CarAction")
    if not remote then return false, "no CarAction remote" end
    local dir = (best.HumanoidRootPart.Position - myPos)
    local vel = Vector3.new(dir.X, 0, dir.Z).Unit * RR.cfg.veh.maxSpeed
    RR.fire(remote, "hit", model, best, vel)
    return true, "rammed " .. best.Name
end

-- ==== 50_player.lua ===========================================================
-- ============================================================================
-- PLAYER — walk speed, jump, infinite jump, noclip, fly, freeze
-- ============================================================================
local flyBV, flyBG = nil, nil

local function clearFly()
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
end

-- character parts are walked with GetDescendants, which is not free. a rig only
-- changes on respawn, so keep the list for half a second instead of rebuilding
-- it sixty times a second.
local partCache = { char = nil, at = 0, list = {} }

local function charParts(char)
    local now = os.clock()
    if partCache.char == char and now - partCache.at < 0.5 then
        return partCache.list
    end
    local t = {}
    local ok, desc = pcall(char.GetDescendants, char)
    if ok then
        for i = 1, #desc do
            local p = desc[i]
            if p:IsA("BasePart") then t[#t + 1] = p end
        end
    end
    partCache.char, partCache.at, partCache.list = char, now, t
    return t
end

local function applyHumanoid(hum)
    if not hum then return end
    if RR.cfg.ply.walk then
        hum.WalkSpeed = RR.cfg.ply.walkSpeed
    end
    if RR.cfg.ply.jump then
        hum.UseJumpPower = true
        hum.JumpPower = RR.cfg.ply.jumpPower
    end
end

local noclipAccum = 0

RunService.Heartbeat:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.ply
    if not (cfg.walk or cfg.jump or cfg.noclip or cfg.freeze or cfg.fly) then
        if flyBV or flyBG then clearFly() end
        return
    end

    local char, hum, hrp = getChar()
    if not (char and hum and hrp) then
        clearFly()
        return
    end

    if cfg.walk then
        if math.abs(hum.WalkSpeed - cfg.walkSpeed) > 0.1 then hum.WalkSpeed = cfg.walkSpeed end
    end
    if cfg.jump then
        hum.UseJumpPower = true
        if math.abs(hum.JumpPower - cfg.jumpPower) > 0.1 then hum.JumpPower = cfg.jumpPower end
    end

    if cfg.noclip then
        noclipAccum = noclipAccum + dt
        if noclipAccum >= 0.1 then
            noclipAccum = 0
            local parts = charParts(char)
            for i = 1, #parts do
                local p = parts[i]
                if p.CanCollide then p.CanCollide = false end
            end
        end
    end

    if cfg.freeze then
        hrp.Anchored = true
    elseif hrp.Anchored and (cfg.freeze == false) and RR.freezeWasOn then
        hrp.Anchored = false
    end
    RR.freezeWasOn = cfg.freeze

    if cfg.fly then
        local cam = workspace.CurrentCamera
        if not flyBV or flyBV.Parent ~= hrp then
            clearFly()
            flyBV = Instance.new("BodyVelocity")
            flyBV.Name = "RRFly"
            flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
            flyBV.Velocity = Vector3.new(0, 0, 0)
            flyBV.Parent = hrp
            flyBG = Instance.new("BodyGyro")
            flyBG.Name = "RRFlyGyro"
            flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
            flyBG.P = 2000
            flyBG.D = 200
            flyBG.CFrame = hrp.CFrame
            flyBG.Parent = hrp
        end
        local dir = cam.CFrame.LookVector
        local move = Vector3.new(0, 0, 0)
        if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + dir end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - dir end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end
        if move.Magnitude > 0.01 then
            flyBV.Velocity = move.Unit * cfg.flySpeed
        else
            flyBV.Velocity = Vector3.new(0, 0, 0)
        end
        flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
    else
        if flyBV then clearFly() end
    end
end)

-- infinite jump --------------------------------------------------------------
UIS.JumpRequest:Connect(function()
    if not RR.alive then return end
    if not RR.cfg.ply.infJump then return end
    local _, hum = getChar()
    if hum and hum.Health > 0 then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- respawn handling -----------------------------------------------------------
local function onChar(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        applyHumanoid(hum)
    end
end

LP.CharacterAdded:Connect(function(char)
    clearFly()
    task.defer(onChar, char)
end)

if LP.Character then
    task.defer(onChar, LP.Character)
end

-- teleports ------------------------------------------------------------------
function RR.teleportTo(pos)
    local char, _, hrp = getChar()
    if not hrp then return false, "no character" end
    if typeof(pos) ~= "Vector3" then return false, "bad position" end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    return true, "teleported"
end

function RR.teleportToCar()
    local cars = workspace:FindFirstChild("Cars")
    if not cars then return false, "no Cars folder" end
    local best, bestDist
    local _, _, hrp = getChar()
    if not hrp then return false, "no character" end
    for _, model in ipairs(cars:GetChildren()) do
        if model:IsA("Model") and model:FindFirstChild("Chassis") then
            local seat = model:FindFirstChild("DriverSeat", true)
            local d = (model:GetPivot().Position - hrp.Position).Magnitude
            if not (bestDist and d >= bestDist) then
                best, bestDist = model, d
            end
        end
    end
    if not best then return false, "no car found" end
    local ok, err = RR.teleportTo(best:GetPivot().Position)
    if ok then
        local seat = best:FindFirstChild("DriverSeat", true)
        if seat then
            local remote = RR.getRemote("CarAction")
            if remote then RR.fire(remote, "sit", best) end
        end
    end
    return ok, err
end

function RR.teleportToPlayer(name)
    local target
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and (plr.Name:lower():find(name:lower(), 1, true) or plr.DisplayName:lower():find(name:lower(), 1, true)) then
            target = plr
            break
        end
    end
    if not target then return false, "player not found" end
    local _, _, hrp = getChar(target)
    if not hrp then return false, "target has no character" end
    return RR.teleportTo(hrp.Position)
end

-- ==== 60_misc.lua =============================================================
-- ============================================================================
-- MISC — anti-cheat listener, auto loot, remote probes
-- ============================================================================
RR.ac = RR.ac or { lockedUntil = 0, blockedAt = 0, strikes = 0, stage = 0 }

-- AC listener ----------------------------------------------------------------
task.spawn(function()
    local guard = RR.getRemote("RRACGuardEvent", 30)
    if not guard then return end
    RR.acRemote = guard
    RR.track(guard.OnClientEvent:Connect(function(kind, seconds)
        if kind == "lock" or kind == "blocked" then
            if type(seconds) == "number" then
                RR.ac.lockedUntil = os.clock() + seconds
            end
            if kind == "blocked" then
                RR.ac.blockedAt = os.clock()
                RR.notify("server blocked an action", "warn")
            end
        elseif kind == "clear" then
            RR.ac.lockedUntil = 0
        end
    end))
end)

RR.track(LP:GetAttributeChangedSignal("RRACStrikes"):Connect(function()
    local v = LP:GetAttribute("RRACStrikes")
    RR.ac.strikes = tonumber(v) or 0
    if RR.ac.strikes > 0 then
        RR.notify("AC strikes: " .. tostring(RR.ac.strikes), "warn")
    end
end))
RR.track(LP:GetAttributeChangedSignal("RRACStage"):Connect(function()
    RR.ac.stage = tonumber(LP:GetAttribute("RRACStage")) or 0
end))

function RR.hideACBanner()
    local gui = LP:FindFirstChild("PlayerGui")
    local banner = gui and gui:FindFirstChild("RRACGuardBanner")
    if banner then
        banner.Enabled = false
        banner:Destroy()
        return true
    end
    return false
end

-- auto loot ------------------------------------------------------------------
local LOOT_WORDS = { "loot", "take", "grab", "steal", "search", "collect", "rob", "open", "pick" }

local function isLootPrompt(prompt)
    local action = (prompt.ActionText or ""):lower()
    local object = (prompt.ObjectText or ""):lower()
    for _, w in ipairs(LOOT_WORDS) do
        if action:find(w, 1, true) or object:find(w, 1, true) then return true end
    end
    return RR.cfg.misc.promptAll
end

local lootAccum = 0
local lastPromptUse = 0

RunService.Heartbeat:Connect(function(dt)
    if not RR.alive then return end
    if not (RR.cfg.misc.autoLoot or RR.cfg.misc.promptAll) then return end
    if isACLocked() then return end
    lootAccum = lootAccum + dt
    if lootAccum < 0.2 then return end
    lootAccum = 0
    if os.clock() - lastPromptUse < RR.cfg.misc.lootDelay then return end

    local _, _, hrp = getChar()
    if not hrp then return end
    local radius = RR.cfg.misc.lootRadius
    local best, bestDist
    for _, prompt in ipairs(RR.promptCache) do
        if prompt.Enabled and prompt.Parent then
            local pos = RR.promptPos(prompt)
            if pos then
                local d = (pos - hrp.Position).Magnitude
                if d <= radius and (not bestDist or d < bestDist) then
                    if isLootPrompt(prompt) then
                        best, bestDist = prompt, d
                    end
                end
            end
        end
    end
    if best and fireProximityPrompt then
        local ok = pcall(fireProximityPrompt, best)
        if ok then
            lastPromptUse = os.clock()
        end
    end
end)

-- remote probes --------------------------------------------------------------
local PROBES = {
    { name = "RRSetMoney", args = function() return 999999999 end },
    { name = "RRGiveCash", args = function() return 1000000 end },
    { name = "RRGiveItem", args = function() return "key", 5 end },
    { name = "RRUnlockAll", args = function() return true end },
    { name = "RRCheatTest", args = function() return "test" end },
    { name = "RRAdmin", args = function() return "give" end },
    { name = "RRPulse", args = function() return "hello" end },
    { name = "RRBackup", args = function() return "ask" end },
}

function RR.probe(name)
    local remote = RR.getRemote(name, 3)
    if not remote then
        RR.notify(name .. ": remote not found", "error")
        return false
    end
    local args = {}
    for _, p in ipairs(PROBES) do
        if p.name == name then args = p.args() end
    end
    if args == nil then args = {} end
    local ok, err = pcall(function()
        remote:FireServer(args)
    end)
    if ok then
        RR.notify(name .. ": fired", "ok")
        return true
    end
    RR.notify(name .. ": " .. tostring(err), "error")
    return false
end

RR.probeList = PROBES

-- response logger: prints every remote the server touches --------------------
function RR.logRemotes()
    local list = {}
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            list[#list + 1] = d.Name
        end
    end
    table.sort(list)
    RR.notify("remotes: " .. table.concat(list, ", "))
    return list
end

-- ==== 70_main.lua =============================================================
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

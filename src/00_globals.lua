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

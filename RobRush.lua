--[[
    ROB RUSH - external cheat hub
    loadstring(game:HttpGet("https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua"))()
    insert = toggle ui, end = unload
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
    misc = {
        autoLoot = false,
        lootRadius = 14,
        lootDelay = 0.35,
        promptAll = false,
        spy = false,
        watermark = true,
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

-- ==== 10_ui.lua ===============================================================
-- ============================================================================
-- UI FRAMEWORK
-- ============================================================================
local UI = { pages = {}, tabs = {}, active = nil }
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

local function padding(parent, p)
    return new("UIPadding", {
        PaddingTop = UDim.new(0, p),
        PaddingBottom = UDim.new(0, p),
        PaddingLeft = UDim.new(0, p),
        PaddingRight = UDim.new(0, p),
    }, parent)
end

local guiParent = (typeof(gethui) == "function" and gethui()) or LP:WaitForChild("PlayerGui")
local gui = new("ScreenGui", {
    Name = "RobRushUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 640,
}, guiParent)
RR.gui = gui

-- notification system --------------------------------------------------------
local notifHolder = new("Frame", {
    Name = "Notifs",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 14),
    Size = UDim2.new(0, 300, 1, -28),
    BackgroundTransparency = 1,
    ZIndex = 1000,
}, gui)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, notifHolder)

local baseNotify = RR.notify
local function notify(text, kind)
    baseNotify(text, kind)
    local color = ACCENT
    if kind == "warn" then color = Color3.fromRGB(255, 190, 70) end
    if kind == "error" then color = COL_RED end
    if kind == "ok" then color = COL_GREEN end
    local frame = new("Frame", {
        BackgroundColor3 = COL_PANEL,
        BackgroundTransparency = 0.06,
        Size = UDim2.new(1, 0, 0, 34),
        AutomaticSize = Enum.AutomaticSize.Y,
        ClipsDescendants = true,
        ZIndex = 1001,
    }, notifHolder)
    corner(frame, 8)
    stroke(frame, Color3.fromRGB(45, 45, 58))
    new("Frame", {
        BackgroundColor3 = color,
        Size = UDim2.new(0, 3, 1, 0),
        BorderSizePixel = 0,
        ZIndex = 1002,
    }, frame)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 0, 0),
        Size = UDim2.new(1, -42, 1, 0),
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextColor3 = COL_TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Text = tostring(text),
        ZIndex = 1002,
    }, frame)
    task.delay(6, function()
        TweenService:Create(frame, TweenInfo.new(0.35), {
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 0, 0, 34),
        }):Play()
        task.wait(0.4)
        if frame then frame:Destroy() end
    end)
end
RR.notify = notify

-- main window ---------------------------------------------------------------
local W = 660
local H = 460
local window = new("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0, W, 0, H),
    BackgroundColor3 = COL_BG,
    BackgroundTransparency = 0.03,
    ClipsDescendants = false,
    ZIndex = 50,
}, gui)
RR.window = window
corner(window, 12)
stroke(window, Color3.fromRGB(52, 52, 68), 1, 0.15)

local topbar = new("Frame", {
    Name = "Topbar",
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = COL_PANEL,
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
    ZIndex = 51,
}, window)
corner(topbar, 12)
new("Frame", {
    Size = UDim2.new(0, 3, 0, 20),
    Position = UDim2.new(0, 14, 0.5, -10),
    BackgroundColor3 = ACCENT,
    BorderSizePixel = 0,
    ZIndex = 52,
}, topbar)
new("TextLabel", {
    Name = "Title",
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 24, 0, 0),
    Size = UDim2.new(0, 220, 1, 0),
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextColor3 = COL_TEXT,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "ROB RUSH",
    ZIndex = 52,
}, topbar)
new("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 104, 0, 0),
    Size = UDim2.new(0, 90, 1, 0),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = ACCENT,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "cheat v" .. RR.version,
    ZIndex = 52,
}, topbar)

local function topButton(text, xoff, color, cb)
    local b = new("TextButton", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, xoff, 0.5, -10),
        Size = UDim2.new(0, 20, 0, 20),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = color,
        Text = text,
        AutoButtonColor = false,
        ZIndex = 52,
    }, topbar)
    b.MouseEnter:Connect(function() b.TextColor3 = Color3.new(1, 1, 1) end)
    b.MouseLeave:Connect(function() b.TextColor3 = color end)
    b.MouseButton1Click:Connect(cb)
    return b
end

topButton("−", -32, COL_DIM, function()
    window.Visible = false
end)
topButton("×", -12, COL_DIM, function()
    pcall(function() RR_Destroy() end)
end)

-- dragging ------------------------------------------------------------------
do
    local dragging = false
    local dragStart, startPos
    topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- sidebar -------------------------------------------------------------------
local sidebar = new("Frame", {
    Name = "Sidebar",
    Position = UDim2.new(0, 0, 0, 38),
    Size = UDim2.new(0, 150, 1, -38),
    BackgroundColor3 = COL_PANEL,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
    ZIndex = 51,
}, window)
corner(sidebar, 10)
new("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sidebar)

local content = new("Frame", {
    Name = "Content",
    Position = UDim2.new(0, 158, 0, 46),
    Size = UDim2.new(1, -168, 1, -56),
    BackgroundTransparency = 1,
    ZIndex = 51,
}, window)

local tabDefs = {
    { key = "aim", label = "Aimbot" },
    { key = "visuals", label = "Visuals" },
    { key = "vehicle", label = "Vehicle" },
    { key = "player", label = "Player" },
    { key = "exploits", label = "Exploits" },
    { key = "players", label = "Players" },
    { key = "misc", label = "Settings" },
}

local function selectTab(key)
    for _, p in pairs(UI.pages) do p.Visible = false end
    for _, t in pairs(UI.tabs) do
        t.Button.BackgroundColor3 = COL_ELEMENT
        t.Button.BackgroundTransparency = 0.55
        t.Label.TextColor3 = COL_DIM
        t.Indicator.BackgroundTransparency = 1
    end
    local page = UI.pages[key]
    local tab = UI.tabs[key]
    if page then page.Visible = true end
    if tab then
        tab.Button.BackgroundColor3 = COL_ELEMENT2
        tab.Button.BackgroundTransparency = 0.1
        tab.Label.TextColor3 = COL_TEXT
        tab.Indicator.BackgroundTransparency = 0
    end
    UI.active = key
end

for i, def in ipairs(tabDefs) do
    local btn = new("TextButton", {
        Name = "Tab_" .. def.key,
        LayoutOrder = i,
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = COL_ELEMENT,
        BackgroundTransparency = 0.55,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        ZIndex = 52,
    }, sidebar)
    corner(btn, 7)
    local ind = new("Frame", {
        Position = UDim2.new(0, 5, 0.5, -7),
        Size = UDim2.new(0, 3, 0, 14),
        BackgroundColor3 = ACCENT,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 53,
    }, btn)
    corner(ind, 2)
    local lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -16, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL_DIM,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = def.label,
        ZIndex = 53,
    }, btn)
    btn.MouseEnter:Connect(function()
        if UI.active ~= def.key then btn.BackgroundTransparency = 0.3 end
    end)
    btn.MouseLeave:Connect(function()
        if UI.active ~= def.key then btn.BackgroundTransparency = 0.55 end
    end)
    btn.MouseButton1Click:Connect(function() selectTab(def.key) end)

    local page = new("ScrollingFrame", {
        Name = "Page_" .. def.key,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = ACCENT,
        ScrollBarImageTransparency = 0.4,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 52,
    }, content)
    new("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, page)

    UI.pages[def.key] = page
    UI.tabs[def.key] = { Button = btn, Label = lbl, Indicator = ind }
end

-- components ----------------------------------------------------------------
local order = 0
local function nextOrder()
    order = order + 1
    return order
end

function UI.Section(page, text)
    local frame = new("Frame", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
    }, page)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 2, 0, 8),
        Size = UDim2.new(1, 0, 0, 14),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = ACCENT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = string.upper(text),
    }, frame)
    new("Frame", {
        Position = UDim2.new(0, 2, 1, -2),
        Size = UDim2.new(1, -4, 0, 1),
        BackgroundColor3 = Color3.fromRGB(40, 40, 52),
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
    }, frame)
    return frame
end

function UI.Label(page, text)
    local frame = new("Frame", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
    }, page)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = COL_DIM,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Text = text,
    }, frame)
    return frame
end

local function baseRow(page, height)
    local row = new("Frame", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, 0, 0, height or 28),
        BackgroundColor3 = COL_ELEMENT,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 53,
    }, page)
    corner(row, 6)
    return row
end

function UI.Toggle(page, text, default, callback)
    local row = baseRow(page, 28)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -60, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL_TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
        ZIndex = 54,
    }, row)
    local track = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.new(0, 34, 0, 18),
        BackgroundColor3 = Color3.fromRGB(45, 45, 58),
        BorderSizePixel = 0,
        ZIndex = 54,
    }, row)
    corner(track, 9)
    local knob = new("Frame", {
        Position = UDim2.new(0, 2, 0.5, -7),
        Size = UDim2.new(0, 14, 0, 14),
        BackgroundColor3 = Color3.fromRGB(170, 170, 185),
        BorderSizePixel = 0,
        ZIndex = 55,
    }, track)
    corner(knob, 7)
    local state = default and true or false
    local comp = { value = state }

    local function render(anim)
        local info = TweenInfo.new(anim and 0.14 or 0, Enum.EasingStyle.Quad)
        TweenService:Create(knob, info, {
            Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 185),
        }):Play()
        TweenService:Create(track, info, {
            BackgroundColor3 = state and ACCENT or Color3.fromRGB(45, 45, 58),
        }):Play()
    end
    render(false)

    local btn = new("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = "",
        ZIndex = 56,
    }, row)
    btn.MouseButton1Click:Connect(function()
        state = not state
        comp.value = state
        render(true)
        if callback then pcall(callback, state) end
    end)
    function comp.Set(v, fire)
        state = v and true or false
        comp.value = state
        render(true)
        if fire and callback then pcall(callback, state) end
    end
    return comp
end

function UI.Slider(page, text, minv, maxv, default, decimals, suffix, callback)
    local row = baseRow(page, 40)
    local label = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 4),
        Size = UDim2.new(1, -80, 0, 14),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL_TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
        ZIndex = 54,
    }, row)
    local valueLbl = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -78, 0, 4),
        Size = UDim2.new(0, 68, 0, 14),
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = ACCENT,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = "",
        ZIndex = 54,
    }, row)
    local track = new("Frame", {
        Position = UDim2.new(0, 10, 0, 27),
        Size = UDim2.new(1, -20, 0, 4),
        BackgroundColor3 = Color3.fromRGB(46, 46, 60),
        BorderSizePixel = 0,
        ZIndex = 54,
    }, row)
    corner(track, 2)
    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        ZIndex = 55,
    }, track)
    corner(fill, 2)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 10, 0, 10),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
        ZIndex = 56,
    }, track)
    corner(knob, 5)

    local value = default
    local dragging = false
    local comp = { value = default }

    local function fmt(v)
        local out = decimals and decimals > 0 and string.format("%." .. decimals .. "f", v) or tostring(math.floor(v + 0.5))
        return out .. (suffix or "")
    end

    local function render()
        local alpha = (value - minv) / math.max(maxv - minv, 0.00001)
        alpha = math.clamp(alpha, 0, 1)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        valueLbl.Text = fmt(value)
        comp.value = value
    end
    render()

    local function setFromX(x)
        local abs = track.AbsolutePosition.X
        local size = math.max(track.AbsoluteSize.X, 1)
        local alpha = math.clamp((x - abs) / size, 0, 1)
        local raw = minv + (maxv - minv) * alpha
        if decimals and decimals > 0 then
            local m = 10 ^ decimals
            raw = math.floor(raw * m + 0.5) / m
        else
            raw = math.floor(raw + 0.5)
        end
        if raw ~= value then
            value = raw
            render()
            if callback then pcall(callback, value) end
        end
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    function comp.Set(v, fire)
        value = math.clamp(v, minv, maxv)
        render()
        if fire and callback then pcall(callback, value) end
    end
    return comp
end

function UI.Cycler(page, text, options, default, callback)
    local row = baseRow(page, 28)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -140, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL_TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
        ZIndex = 54,
    }, row)
    local btn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.new(0, 120, 0, 20),
        BackgroundColor3 = COL_ELEMENT2,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 54,
    }, row)
    corner(btn, 5)
    local lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 1, 0),
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = ACCENT,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = "",
        ZIndex = 55,
    }, btn)
    local comp = { value = default }
    btn.MouseButton1Click:Connect(function()
        local idx = 1
        for i, opt in ipairs(options) do
            if opt == comp.value then idx = i break end
        end
        idx = idx % #options + 1
        comp.value = options[idx]
        lbl.Text = tostring(comp.value) .. "  v"
        if callback then pcall(callback, comp.value) end
    end)
    lbl.Text = tostring(default) .. "  v"
    function comp.Set(v, fire)
        comp.value = v
        lbl.Text = tostring(v) .. "  v"
        if fire and callback then pcall(callback, v) end
    end
    return comp
end

function UI.Keybind(page, text, default, callback)
    local row = baseRow(page, 28)
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -140, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL_TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
        ZIndex = 54,
    }, row)
    local btn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.new(0, 90, 0, 20),
        BackgroundColor3 = COL_ELEMENT2,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 54,
    }, row)
    corner(btn, 5)
    local lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 1, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = ACCENT,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = default.Name,
        ZIndex = 55,
    }, btn)
    local comp = { value = default }
    local capture = nil
    btn.MouseButton1Click:Connect(function()
        lbl.Text = "press key..."
        capture = function(key)
            comp.value = key
            lbl.Text = key.Name
            if callback then pcall(callback, key) end
        end
    end)
    UIS.InputBegan:Connect(function(input)
        if capture and input.UserInputType == Enum.UserInputType.Keyboard then
            capture(input.KeyCode)
            capture = nil
        end
    end)
    function comp.Set(v, fire)
        comp.value = v
        lbl.Text = v.Name
        if fire and callback then pcall(callback, v) end
    end
    return comp
end

function UI.Button(page, text, callback, color)
    local btn = new("TextButton", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = color or COL_ELEMENT2,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        ZIndex = 53,
    }, page)
    corner(btn, 6)
    local lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = COL_TEXT,
        Text = text,
        ZIndex = 54,
    }, btn)
    btn.MouseEnter:Connect(function() lbl.TextColor3 = Color3.new(1, 1, 1) end)
    btn.MouseLeave:Connect(function() lbl.TextColor3 = COL_TEXT end)
    btn.MouseButton1Click:Connect(function()
        if callback then pcall(callback) end
    end)
    return btn
end

function UI.Console(page, height)
    local frame = new("Frame", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, 0, 0, height or 160),
        BackgroundColor3 = Color3.fromRGB(9, 9, 12),
        BorderSizePixel = 0,
        ZIndex = 53,
    }, page)
    corner(frame, 6)
    stroke(frame, Color3.fromRGB(38, 38, 50), 1, 0.2)
    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 1, -8),
        Position = UDim2.new(0, 4, 0, 4),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = ACCENT,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 54,
    }, frame)
    new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    local lines = 0
    local function add(text, color)
        lines = lines + 1
        local lbl = new("TextLabel", {
            LayoutOrder = lines,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 13),
            Font = Enum.Font.Code,
            TextSize = 10,
            TextColor3 = color or Color3.fromRGB(170, 220, 170),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = tostring(text),
            ZIndex = 55,
        }, scroll)
        local connection
        connection = scroll.ChildAdded:Connect(function(child)
            if child == lbl then
                task.wait()
                scroll.CanvasPosition = Vector2.new(0, scroll.AbsoluteCanvasSize.Y)
                connection:Disconnect()
            end
        end)
        if lines > 400 then
            local first = scroll:FindFirstChildWhichIsA("TextLabel")
            if first then first:Destroy() end
        end
    end
    return frame, add
end

selectTab("aim")

-- watermark -----------------------------------------------------------------
local watermark = new("Frame", {
    Name = "Watermark",
    Position = UDim2.new(0, 14, 0, 12),
    Size = UDim2.new(0, 190, 0, 26),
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

-- crosshair -----------------------------------------------------------------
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
RR.interceptors = {}

function RR.addInterceptor(remote, fn, label)
    RR.interceptors[#RR.interceptors + 1] = {
        remote = remote,
        fn = fn,
        label = label or tostring(remote),
    }
end

local function runInterceptors(remote, args)
    for _, entry in ipairs(RR.interceptors) do
        if entry.remote == remote then
            local ok, newArgs = pcall(entry.fn, args)
            if ok and type(newArgs) == "table" then
                args = newArgs
            end
        end
    end
    return args
end

-- namecall hook --------------------------------------------------------------
RR.hookState = { installed = false, original = nil, busy = false }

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
            local method = getnamecallmethod()
            if method == "FireServer" and not RR.hookState.busy and #RR.interceptors > 0 then
                local n = select("#", ...)
                if n > 0 then
                    local args = { ... }
                    local target = nil
                    for _, entry in ipairs(RR.interceptors) do
                        if entry.remote == self then target = true break end
                    end
                    if target then
                        RR.hookState.busy = true
                        local newArgs = runInterceptors(self, args)
                        RR.hookState.busy = false
                        if newArgs ~= args then
                            return original(self, table.unpack(newArgs, 1, n))
                        end
                    end
                end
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
    RR.hookState.busy = true
    local ok, err = pcall(function() remote:FireServer(table.unpack(args, 1, n)) end)
    RR.hookState.busy = false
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

-- prompt cache ---------------------------------------------------------------
RR.promptCache = {}
function RR.refreshPrompts()
    local list = {}
    pcall(function()
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                list[#list + 1] = d
            end
        end
    end)
    RR.promptCache = list
    return list
end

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

function RR.isVisible(part, origin)
    if not part then return false end
    local char = LP.Character
    rayParams.FilterDescendantsInstances = char and { char } or {}
    local dest = part.Position
    local ok, res = pcall(function()
        return workspace:Raycast(origin or workspace.CurrentCamera.CFrame.Position, dest - (origin or workspace.CurrentCamera.CFrame.Position), rayParams)
    end)
    if not ok then return false end
    if not res then return true end
    return res.Instance:IsDescendantOf(part.Parent)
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
    local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
    if not ok or not cf then return nil end
    local minX, minY, maxX, maxY
    for ix = -0.5, 0.5, 1 do
        for iy = -0.5, 0.5, 1 do
            for iz = -0.5, 0.5, 1 do
                local world = cf * Vector3.new(size.X * ix, size.Y * iy, size.Z * iz)
                local s = w2s(world)
                if s and s.onScreen then
                    minX = minX and math.min(minX, s.x) or s.x
                    maxX = maxX and math.max(maxX, s.x) or s.x
                    minY = minY and math.min(minY, s.y) or s.y
                    maxY = maxY and math.max(maxY, s.y) or s.y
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

local function drawSkeleton(char, cache, color)
    local pairsToUse = char:FindFirstChild("UpperTorso") and skelPairs or skelR6
    local index = 0
    for _, pair in ipairs(pairsToUse) do
        local a = char:FindFirstChild(pair[1])
        local b = char:FindFirstChild(pair[2])
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
            local sa = w2s(a.Position)
            local sb = w2s(b.Position)
            if sa and sb and sa.onScreen and sb.onScreen then
                index = index + 1
                local line = ensureLine(cache, "skel" .. index)
                if line then
                    line.Visible = true
                    line.From = Vector2.new(sa.x, sa.y)
                    line.To = Vector2.new(sb.x, sb.y)
                    line.Color = color
                    line.Thickness = 1
                    line.Transparency = 0.35
                end
            end
        end
    end
    for i = index + 1, 16 do
        hide(cache["skel" .. i])
    end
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
    for i = 1, 16 do hide(cache["skel" .. i]) end
end

local cfgOnPlayers = function()
    return RR.cfg.esp.players
end
RR.cfgOnPlayers = cfgOnPlayers

local function updatePlayerESP(plr)
    if plr == LP then return end
    local cache = getCachePlayer(plr)
    local char, hum, hrp = getChar(plr)
    if not cfgOnPlayers() or not char or not hum or hum.Health <= 0 then
        hidePlayerCache(cache)
        if char then setHighlight(char, false) end
        return
    end

    local boundsOk, minX, minY, maxX, maxY = pcall(function()
        return modelScreenBounds(char)
    end)
    if not boundsOk or not minX then
        hidePlayerCache(cache)
        return
    end

    local roleText, roleColor = getRoleName(plr)
    local color = roleColor or Color3.fromRGB(240, 240, 240)

    local visible = true
    if RR.cfg.aim.visible and hrp then
        visible = RR.isVisible(hrp, workspace.CurrentCamera.CFrame.Position)
    end
    if not visible then
        color = Color3.fromRGB(color.R * 0.55 + 0.2, color.G * 0.55 + 0.2, color.B * 0.55 + 0.2)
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

    local dist = 0
    if hrp then
        dist = (workspace.CurrentCamera.CFrame.Position - hrp.Position).Magnitude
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
        local tool = char:FindFirstChildWhichIsA("Tool")
        local weaponName = tool and tool.Name or nil
        -- guns are hand-held models, tag them by name
        if not weaponName then
            for _, child in ipairs(char:GetChildren()) do
                if child:IsA("Model") and child.Name:find("_M") then
                    weaponName = child.Name
                    break
                end
            end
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

    if RR.cfg.esp.tracer then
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

    if RR.cfg.esp.skeleton then
        local ok = pcall(function() drawSkeleton(char, cache, color) end)
        if not ok then
            for i = 1, 16 do hide(cache["skel" .. i]) end
        end
    else
        for i = 1, 16 do hide(cache["skel" .. i]) end
    end

    pcall(function()
        setHighlight(char, RR.cfg.esp.highlight, roleColor or ACCENT, roleColor or Color3.new(1, 1, 1))
    end)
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

local function updateCarESP()
    if not RR.cfg.esp.cars then
        for _, cache in pairs(espCache.cars) do
            hide(cache.box)
            hide(cache.text)
        end
        return
    end
    local cars = workspace:FindFirstChild("Cars")
    if not cars then return end
    local seen = {}
    for _, model in ipairs(cars:GetChildren()) do
        if model:IsA("Model") and model:FindFirstChild("Chassis") then
            local label, kind = carLabel(model)
            if label then
                seen[model] = true
                local cache = espCache.cars[model]
                if not cache then
                    cache = {}
                    espCache.cars[model] = cache
                end
                local pivot = model:GetPivot().Position
                local camPos = workspace.CurrentCamera.CFrame.Position
                local dist = (camPos - pivot).Magnitude
                if dist < 500 then
                    local minX, minY, maxX, maxY = modelScreenBounds(model)
                    if minX then
                        local color = kind == "heli" and Color3.fromRGB(120, 255, 200) or Color3.fromRGB(120, 200, 255)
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
                    else
                        hide(cache.box)
                        hide(cache.text)
                    end
                else
                    hide(cache.box)
                    hide(cache.text)
                end
                pcall(function() setHighlight(model, false) end)
            end
        end
    end
    for model, cache in pairs(espCache.cars) do
        if not seen[model] then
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
        local ok, pivot = pcall(function() return inst:GetPivot().Position end)
        if ok then return pivot end
    end
    return nil
end

local function updateLootESP()
    if not RR.cfg.esp.loot and not RR.cfg.esp.prompts then
        for _, cache in pairs(espCache.loot) do hide(cache.text) end
        for _, cache in pairs(espCache.prompts) do hide(cache.text) end
        return
    end
    local camPos = workspace.CurrentCamera.CFrame.Position
    if RR.cfg.esp.loot then
        local seen = {}
        local function handle(inst)
            if seen[inst] then return end
            seen[inst] = true
            local label = lootLabel(inst)
            if not label then return end
            local pos = lootPosition(inst)
            if not pos then return end
            local dist = (camPos - pos).Magnitude
            if dist > 300 then return end
            local s = w2s(pos)
            if not s or not s.onScreen then
                local cache = espCache.loot[inst]
                if cache then hide(cache.text) end
                return
            end
            local cache = espCache.loot[inst]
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
                text.Position = Vector2.new(s.x, s.y)
            end
        end
        for _, inst in ipairs(CollectionService:GetTagged("RRSafe")) do
            pcall(handle, inst)
        end
        for _, inst in ipairs(CollectionService:GetTagged("RRLootNode")) do
            pcall(handle, inst)
        end
    else
        for _, cache in pairs(espCache.loot) do hide(cache.text) end
    end

    if RR.cfg.esp.prompts then
        local shown = 0
        for _, prompt in ipairs(RR.promptCache) do
            if shown >= 30 then break end
            if prompt.Enabled and prompt.Parent then
                local pos = promptPos(prompt)
                if pos then
                    local dist = (camPos - pos).Magnitude
                    if dist <= 150 then
                        local s = w2s(pos)
                        if s and s.onScreen then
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
                                text.Position = Vector2.new(s.x, s.y - 12)
                            end
                            shown = shown + 1
                        end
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
    local col = isACLocked() and COL_RED or Color3.new(1, 1, 1)
    for _, part in ipairs(crossParts) do
        part.BackgroundColor3 = col
    end
end

-- main loop -----------------------------------------------------------------
local accum = 0
local fpsAccum = 0
local fpsFrames = 0
local wmAccum = 0
local promptAccum = 0

pcall(RR.refreshPrompts)

RunService.RenderStepped:Connect(function(dt)
    if not RR.alive then return end
    accum = accum + dt
    fpsAccum = fpsAccum + dt
    fpsFrames = fpsFrames + 1
    if fpsAccum >= 0.5 then
        RR.fps = math.floor(fpsFrames / fpsAccum + 0.5)
        fpsAccum = 0
        fpsFrames = 0
    end
    if accum < 0.033 then return end
    accum = 0
    pcall(updateOverlay)
    pcall(function()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                updatePlayerESP(plr)
            elseif espCache.players[plr] then
                hidePlayerCache(espCache.players[plr])
            end
        end
    end)
    pcall(updateCarESP)
    pcall(updateLootESP)
    promptAccum = promptAccum + 0.033
    if promptAccum >= 2 then
        promptAccum = 0
        if RR.cfg.esp.prompts then pcall(RR.refreshPrompts) end
    end
    wmAccum = wmAccum + 0.033
    if wmAccum >= 0.25 then
        wmAccum = 0
        local status = isACLocked() and "LOCKED" or "OK"
        wmLabel.Text = string.format("ROB RUSH | %d fps | AC: %s", RR.fps or 0, status)
        wmLabel.TextColor3 = isACLocked() and COL_RED or COL_TEXT
        watermark.Visible = RR.cfg.misc.watermark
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

function RR.getTarget(fovPixels, needVisible)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local camPos = cam.CFrame.Position
    local myRole = roleOf(LP)
    local best, bestScore = nil, math.huge
    local maxDist = RR.cfg.aim.maxDist or 700

    for _, plr in ipairs(Players:GetPlayers()) do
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
                        if part then
                            local s = w2s(part.Position)
                            if s then
                                local score = (Vector2.new(s.x, s.y) - center).Magnitude
                                if score <= (fovPixels or 200) and score < bestScore then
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
                                            screen = s,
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
        pcall(aimAt, dt)
    end)
end

-- per-frame targeting --------------------------------------------------------
local triggerAccum = 0
local fireAccum = 0
local lastShot = 0

RunService.RenderStepped:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.aim
    RR.aim.target = nil
    RR.aim.silentTarget = nil

    local holding = cfg.enabled and aliveLocal() and UIS:IsKeyDown(cfg.key)
    local wantSilent = cfg.silent or cfg.triggerbot

    if cfg.enabled or wantSilent then
        -- camera target sticks to crosshair fov, silent target uses its own radius
        if cfg.enabled then
            RR.aim.target = RR.getTarget(cfg.fov, cfg.visible)
        end
        if wantSilent then
            local needVis = not cfg.wallbang
            RR.aim.silentTarget = RR.getTarget(cfg.silentFov, needVis)
        end
    end

    if cfg.enabled and holding and RR.aim.target then
        local t = RR.aim.target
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
end)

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

RunService.RenderStepped:Connect(function()
    if not RR.alive then return end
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

function RR.findMyCar()
    local hum = localHumanoid()
    if not hum then return nil end
    local folder = CarsFolder
    if not folder then return nil end
    for _, model in ipairs(folder:GetChildren()) do
        if model:IsA("Model") then
            local seat = model:FindFirstChild("DriverSeat", true)
            if seat and seat:IsA("VehicleSeat") and seat.Occupant == hum then
                local chassis = model:FindFirstChild("Chassis")
                if chassis and chassis:IsA("BasePart") then
                    return model, chassis
                end
            end
        end
    end
    return nil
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
local wasFlipped = false

RunService.Heartbeat:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.veh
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

local function charParts(char)
    local t = {}
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then t[#t + 1] = p end
    end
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

RunService.Heartbeat:Connect(function(dt)
    if not RR.alive then return end
    local cfg = RR.cfg.ply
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
        for _, p in ipairs(charParts(char)) do
            if p.CanCollide then p.CanCollide = false end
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
-- VISUALS PAGE
-- ============================================================================
local visPage = UI.pages.visuals
UI.Section(visPage, "players")
UI.Toggle(visPage, "Player ESP", RR.cfg.esp.players, function(v) RR.cfg.esp.players = v end)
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
local playerListHolder = Instance.new("Frame")
playerListHolder.Size = UDim2.new(1, 0, 0, 0)
playerListHolder.AutomaticSize = Enum.AutomaticSize.Y
playerListHolder.BackgroundTransparency = 1
playerListHolder.LayoutOrder = 999
playerListHolder.Parent = plrPage
local playerListLayout = Instance.new("UIListLayout")
playerListLayout.Padding = UDim.new(0, 4)
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerListLayout.Parent = playerListHolder

local function rebuildPlayerList()
    for _, child in ipairs(playerListHolder:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local role = roleOf(plr) or "Civilian"
            local btn = UI.Button(playerListHolder, plr.DisplayName .. "  [" .. role .. "]", function()
                local ok, err = RR.teleportToPlayer(plr.Name)
                RR.notify(ok and ("teleported to " .. plr.DisplayName) or err, ok and "ok" or "error")
            end)
            btn.Size = UDim2.new(1, 0, 0, 24)
        end
    end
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
UI.Section(setPage, "interface")
UI.Toggle(setPage, "Watermark", RR.cfg.misc.watermark, function(v) RR.cfg.misc.watermark = v end)
UI.Button(setPage, "Reopen UI", function()
    if RR.window then RR.window.Visible = true end
end)
UI.Button(setPage, "Rejoin server", function()
    pcall(function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
    end)
end)
UI.Button(setPage, "Unload cheat", function()
    if RR_Destroy then RR_Destroy() end
end, COL_RED)
UI.Label(setPage, "ROB RUSH cheat v" .. RR.version .. " - built for the current live place.")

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
    GENV.RR = nil
    GENV.RR_Destroy = nil
    print("[RobRush] unloaded")
end
GENV.RR_Destroy = RR_Destroy

-- startup toast --------------------------------------------------------------
task.delay(0.4, function()
    RR.notify("loaded - press INSERT to toggle", "ok")
end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Insert then
        if RR.window then RR.window.Visible = not RR.window.Visible end
    elseif input.KeyCode == Enum.KeyCode.End then
        if RR_Destroy then RR_Destroy() end
    end
end)

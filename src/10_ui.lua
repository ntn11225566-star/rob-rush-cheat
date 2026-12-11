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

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

-- minimal Roblox mock, enough to load the hub and catch nil/index bugs
do
    local noop = function() end
    __mockLog = {}

    local function log(msg)
        __mockLog[#__mockLog + 1] = tostring(msg)
    end
    __mockLogAdd = log

    -- clock that always moves so timeout loops finish --------------------------
    local clock = 0
    local realOs = os
    os = setmetatable({
        clock = function()
            clock = clock + 0.05
            return clock
        end,
        time = realOs.time,
        date = realOs.date,
        difftime = realOs.difftime,
    }, { __index = realOs })

    -- math types --------------------------------------------------------------
    local V3
    V3 = {}
    V3.__index = function(t, k)
        if k == "Magnitude" then
            return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
        elseif k == "Unit" then
            local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
            if m == 0 then return V3.new(0, 0, 0) end
            return V3.new(t.X / m, t.Y / m, t.Z / m)
        end
        return rawget(V3, k)
    end
    V3.__add = function(a, b) return V3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
    V3.__sub = function(a, b) return V3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
    V3.__mul = function(a, b)
        if type(a) == "number" then return V3.new(a * b.X, a * b.Y, a * b.Z) end
        if type(b) == "number" then return V3.new(a.X * b, a.Y * b, a.Z * b) end
        return V3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
    end
    V3.__div = function(a, b) return V3.new(a.X / b, a.Y / b, a.Z / b) end
    V3.__unm = function(a) return V3.new(-a.X, -a.Y, -a.Z) end
    V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
    function V3.new(x, y, z)
        return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
    end
    function V3:Dot(o) return self.X * o.X + self.Y * o.Y + self.Z * o.Z end
    function V3:Cross(o)
        return V3.new(self.Y * o.Z - self.Z * o.Y, self.Z * o.X - self.X * o.Z, self.X * o.Y - self.Y * o.X)
    end
    function V3:Lerp(o, a) return V3.new(self.X + (o.X - self.X) * a, self.Y + (o.Y - self.Y) * a, self.Z + (o.Z - self.Z) * a) end
    Vector3 = V3
    Vector3.zero = V3.new(0, 0, 0)

    local V2 = {}
    V2.__index = { Magnitude = 0 }
    V2.__index = function(t, k)
        if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y) end
        return rawget(V2, k)
    end
    V2.__add = function(a, b) return V2.new(a.X + b.X, a.Y + b.Y) end
    V2.__sub = function(a, b) return V2.new(a.X - b.X, a.Y - b.Y) end
    function V2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, V2) end
    V2.zero = V2.new(0, 0)
    Vector2 = V2

    local CFrameMT = {}
    CFrameMT.__index = function(t, k)
        if k == "Position" then return t._p end
        if k == "X" then return t._p.X end
        if k == "Y" then return t._p.Y end
        if k == "Z" then return t._p.Z end
        if k == "LookVector" then return t._l end
        if k == "RightVector" then return t._r end
        if k == "UpVector" then return t._u end
        return rawget(CFrameMT, k)
    end
    CFrameMT.__mul = function(a, b)
        if getmetatable(b) == V3 then
            return V3.new(a._p.X + b.X, a._p.Y + b.Y, a._p.Z + b.Z)
        end
        return CFrameMT.new(a._p.X + b._p.X, a._p.Y + b._p.Y, a._p.Z + b._p.Z)
    end
    CFrameMT.__add = function(a, b) return a end
    function CFrameMT.new(x, y, z)
        if type(x) == "table" then
            return CFrameMT.new(x.X, x.Y, x.Z)
        end
        return setmetatable({ _p = V3.new(x or 0, y or 0, z or 0), _l = V3.new(0, 0, -1), _r = V3.new(1, 0, 0), _u = V3.new(0, 1, 0) }, CFrameMT)
    end
    function CFrameMT.lookAt(pos, target)
        local d = (target - pos)
        return setmetatable({ _p = pos, _l = d.Unit or V3.new(0, 0, -1), _r = V3.new(1, 0, 0), _u = V3.new(0, 1, 0) }, CFrameMT)
    end
    function CFrameMT.fromEulerAnglesYXZ() return CFrameMT.new(0, 0, 0) end
    function CFrameMT:PointToObjectSpace(v) return v end
    function CFrameMT:VectorToObjectSpace(v) return v end
    function CFrameMT:Lerp(o, a) return self end
    CFrame = CFrameMT

    local C3 = {}
    C3.__index = function(t, k)
        if k == "R" then return t._r end
        if k == "G" then return t._g end
        if k == "B" then return t._b end
        return rawget(C3, k)
    end
    function C3.new(r, g, b)
        return setmetatable({ _r = r or 0, _g = g or 0, _b = b or 0 }, C3)
    end
    function C3.fromRGB(r, g, b) return C3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
    function C3.fromHSV() return C3.new(0, 0, 0) end
    function C3.fromHex() return C3.new(0, 0, 0) end
    function C3:Lerp(o, a) return self end
    Color3 = C3
    BrickColor = { new = function() return { Color = C3.new(1, 1, 1) } end }

    -- UDim / UDim2 ------------------------------------------------------------
    UDim = { new = function(s, o) return { Scale = s or 0, Offset = o or 0 } end }
    UDim2 = {
        new = function(xs, xo, ys, yo)
            return { X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }
        end,
        fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end,
        fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end,
    }
    TweenInfo = { new = function() return {} end }
    NumberRange = { new = function(a, b) return { Min = a, Max = b } end }
    ColorSequence = { new = function() return {} end }
    ColorSequenceKeypoint = { new = function() return {} end }
    NumberSequence = { new = function() return {} end }
    Rect = { new = function() return {} end }

    -- Enum -------------------------------------------------------------------
    local enumCache = {}
    Enum = setmetatable({}, {
        __index = function(_, cat)
            return setmetatable({}, {
                __index = function(_, name)
                    local key = cat .. "." .. name
                    if not enumCache[key] then
                        -- mirror real roblox exactly: typeof == "EnumItem",
                        -- tostring == "Enum.KeyCode.F2", and .EnumType is the
                        -- Enum object (no .Name field).
                        enumCache[key] = setmetatable({
                            Name = name,
                            Value = 0,
                            EnumType = setmetatable({}, {
                                __tostring = function() return "Enum." .. cat end,
                            }),
                        }, {
                            __tostring = function() return "Enum." .. cat .. "." .. name end,
                        })
                    end
                    return enumCache[key]
                end,
            })
        end,
    })

    -- signals ----------------------------------------------------------------
    local function newSignal()
        local fns = {}
        local sig = {}
        sig.Connect = function(_, fn)
            fns[#fns + 1] = fn
            return { Disconnect = noop, disconnect = noop }
        end
        sig.Once = function(_, fn) fns[#fns + 1] = fn return { Disconnect = noop } end
        sig.Wait = function() return nil end
        sig.__fire = function(...)
            local args = { ... }
            local n = select("#", ...)
            for _, fn in ipairs(fns) do
                local ok, err = xpcall(function()
                    return fn(table.unpack(args, 1, n))
                end, debug.traceback)
                if not ok then
                    print("[mock] signal error: " .. tostring(err))
                end
            end
        end
        return sig
    end

    -- instances --------------------------------------------------------------
    local SERVICES = {}
    local function newInstance(class, name)
        local props = { Name = name or class, ClassName = class }
        local children = {}
        local attrs = {}
        local obj = {}
        local methods = {}
        local mt = {}

        methods.IsDescendantOf = function() return false end
        methods.IsAncestorOf = function() return false end
        methods.IsA = function(_, cls)
            if cls == class or cls == "Instance" then return true end
            if cls == "BasePart" and (class == "Part" or class == "MeshPart" or class == "WedgePart" or class == "Seat" or class == "VehicleSeat") then
                return true
            end
            return false
        end
        methods.GetChildren = function() return {} end
        methods.GetDescendants = function() return {} end
        methods.FindFirstChild = function() return nil end
        methods.FindFirstChildWhichIsA = function() return nil end
        methods.FindFirstChildOfClass = function() return nil end
        methods.WaitForChild = function(_, n) return children[n] end
        methods.GetAttribute = function(_, n) return attrs[n] end
        methods.SetAttribute = function(_, n, v) attrs[n] = v end
        methods.GetAttributes = function() return {} end
        methods.GetAttributeChangedSignal = function() return newSignal() end
        methods.GetPropertyChangedSignal = function() return newSignal() end
        methods.Destroy = noop
        methods.Remove = noop
        methods.ClearAllChildren = noop
        methods.GetPivot = function() return CFrameMT.new(0, 0, 0) end
        methods.GetBoundingBox = function() return CFrameMT.new(0, 0, 0), V3.new(4, 5, 2) end
        methods.GetNetworkPing = function() return 0.05 end
        methods.Clone = function() return newInstance(class) end
        methods.Play = noop
        methods.Stop = noop

        mt.__index = function(_, k)
            if k == "ClassName" then return class end
            if props[k] ~= nil then return props[k] end
            if methods[k] then return methods[k] end
            if children[k] then return children[k] end
            local partLike = (class == "Part" or class == "MeshPart" or class == "WedgePart" or class == "BasePart" or class == "Seat" or class == "VehicleSeat")
            if partLike then
                if k == "Position" then return V3.new(0, 3, 0) end
                if k == "Size" then return V3.new(2, 2, 1) end
            end
            local signalNames = {
                MouseEnter = true, MouseLeave = true, MouseButton1Click = true, MouseButton2Click = true,
                MouseButton1Down = true, MouseButton1Up = true, InputBegan = true, InputEnded = true,
                InputChanged = true, ChildAdded = true, ChildRemoved = true, DescendantAdded = true,
                DescendantRemoving = true, Changed = true, Activated = true, FocusLost = true,
                Focused = true, OnClientEvent = true, OnServerEvent = true, OnClientInvoke = true,
                OnServerInvoke = true, JumpRequest = true, PlayerAdded = true, PlayerRemoving = true,
                CharacterAdded = true, CharacterRemoving = true, Heartbeat = true, RenderStepped = true,
                Stepped = true, Touched = true, TouchEnded = true, StateChanged = true, Died = true,
                Running = true, Seated = true, Jumping = true, AncestryChanged = true, Destroying = true,
            }
            if signalNames[k] then
                local sig = newSignal()
                props[k] = sig
                return sig
            end
            local defaults = {
                Visible = true,
                Enabled = true,
                Text = "",
                TextColor3 = C3.new(1, 1, 1),
                BackgroundColor3 = C3.new(0, 0, 0),
                BackgroundTransparency = 0,
                Size = UDim2.new(0, 100, 0, 100),
                Position = UDim2.new(0, 0, 0, 0),
                AbsolutePosition = V2.new(0, 0),
                AbsoluteSize = V2.new(100, 100),
                ViewportSize = V2.new(1920, 1080),
                CanvasPosition = V2.new(0, 0),
                AbsoluteCanvasSize = V2.new(0, 0),
                Health = 100,
                MaxHealth = 100,
                WalkSpeed = 16,
                JumpPower = 50,
                UseJumpPower = true,
                HipHeight = 2,
                MoveDirection = V3.new(0, 0, 0),
                CanCollide = true,
                Anchored = false,
                Transparency = 0,
                AssemblyLinearVelocity = V3.new(0, 0, 0),
                AssemblyAngularVelocity = V3.new(0, 0, 0),
                CFrame = CFrameMT.new(0, 0, 0),
                Brightness = 1,
                Ambient = C3.new(0, 0, 0),
                OutdoorAmbient = C3.new(0, 0, 0),
                FogEnd = 1000,
                ClockTime = 14,
                FieldOfView = 70,
                LayoutOrder = 0,
                Occupant = nil,
                DisplayName = "Player",
                UserId = 0,
                AutoButtonColor = true,
                ResetOnSpawn = false,
                DisplayOrder = 0,
                ScrollBarThickness = 1,
                AutomaticCanvasSize = nil,
                AutomaticSize = nil,
            }
            if defaults[k] ~= nil then return defaults[k] end
            return nil
        end
        mt.__newindex = function(_, k, v)
            props[k] = v
        end
        mt.__tostring = function() return class .. ":" .. tostring(props.Name) end
        setmetatable(obj, mt)
        return obj
    end
    newInstanceStub = newInstance
    Instance = { new = newInstance }

    -- player -----------------------------------------------------------------
    local char = newInstance("Model", "Mahi")
    local hum = newInstance("Humanoid", "Humanoid")
    local hrp = newInstance("Part", "HumanoidRootPart")
    local head = newInstance("Part", "Head")
    char.FindFirstChild = function(_, n)
        if n == "Humanoid" then return hum end
        if n == "HumanoidRootPart" then return hrp end
        if n == "Head" then return head end
        return nil
    end
    char.FindFirstChildOfClass = function(_, c)
        if c == "Humanoid" then return hum end
        return nil
    end
    char.WaitForChild = function(_, n)
        if n == "Humanoid" then return hum end
        return nil
    end

    local LP = newInstance("Player", "Mahi")
    local lpProps = {
        DisplayName = "Mahi",
        UserId = 1,
        Character = char,
    }
    local lpMt = getmetatable(LP)
    local lpIndex = lpMt.__index
    lpMt.__index = function(t, k)
        if lpProps[k] ~= nil then return lpProps[k] end
        if k == "CharacterAdded" or k == "CharacterRemoving" then return newSignal() end
        return lpIndex(t, k)
    end

    -- stable enemy with a real character so esp + wall check have something to do
    local otherChar = newInstance("Model", "OtherChar")
    local otherHead = newInstance("Part", "Head")
    local otherTorso = newInstance("Part", "UpperTorso")
    local otherHrp = newInstance("Part", "HumanoidRootPart")
    local otherHum = newInstance("Humanoid", "Humanoid")
    otherChar.FindFirstChild = function(_, n)
        if n == "Head" then return otherHead end
        if n == "UpperTorso" then return otherTorso end
        if n == "HumanoidRootPart" then return otherHrp end
        return nil
    end
    otherChar.FindFirstChildOfClass = function(_, c)
        if c == "Humanoid" then return otherHum end
        return nil
    end
    local otherPlayer = newInstance("Player", "Other")
    otherPlayer.DisplayName = "Other"
    otherPlayer.Character = otherChar
    OtherPlayer = otherPlayer
    OtherChar = otherChar

    local players = newInstance("Players", "Players")
    players.LocalPlayer = LP
    players.GetPlayers = function()
        return { LP, otherPlayer }
    end
    players.GetPlayerFromCharacter = function(_, c) return c == char and LP or nil end
    players.PlayerAdded = newSignal()
    players.PlayerRemoving = newSignal()

    local camera = newInstance("Camera", "Camera")
    camera.CFrame = CFrameMT.new(0, 10, 10)
    camera.CameraSubject = hum
    camera.WorldToViewportPoint = function(_, pos)
        return V3.new(960, 540, 10), true
    end
    camera.ViewportPointToRay = function()
        return { Origin = V3.new(0, 10, 10), Direction = V3.new(0, 0, -1) }
    end

    local workspaceStub = newInstance("Workspace", "Workspace")
    workspaceStub.CurrentCamera = camera
    workspaceStub.Raycast = function() if MockWall then return { Instance = newInstance("Part", "Wall") } end return nil end
    workspaceStub.Gravity = 196
    workspace = workspaceStub
    Workspace = workspaceStub

    local lighting = newInstance("Lighting", "Lighting")

    local runService = newInstance("RunService", "RunService")
    runService.Heartbeat = newSignal()
    runService.RenderStepped = newSignal()
    runService.Stepped = newSignal()
    runService.BindToRenderStep = noop
    runService.UnbindFromRenderStep = noop
    runService.IsStudio = function() return true end

    local uis = newInstance("UserInputService", "UserInputService")
    uis.IsKeyDown = function() return false end
    uis.GetFocusedTextBox = function() return nil end
    uis.InputBegan = newSignal()
    uis.InputChanged = newSignal()
    uis.InputEnded = newSignal()
    uis.JumpRequest = newSignal()
    uis.GetMouseLocation = function() return V2.new(0, 0) end

    local rs = newInstance("ReplicatedStorage", "ReplicatedStorage")
    local collection = newInstance("CollectionService", "CollectionService")
    collection.GetTagged = function() return {} end
    collection.HasTag = function() return false end
    local tween = newInstance("TweenService", "TweenService")
    tween.Create = function()
        return { Play = noop, Cancel = noop }
    end
    tween.Play = noop

    local teleport = newInstance("TeleportService", "TeleportService")
    teleport.Teleport = noop
    local vim = newInstance("VirtualInputManager", "VirtualInputManager")
    vim.SendMouseButtonEvent = noop
    vim.SendKeyEvent = noop

    SERVICES.Players = players
    SERVICES.RunService = runService
    SERVICES.UserInputService = uis
    SERVICES.ReplicatedStorage = rs
    SERVICES.Lighting = lighting
    SERVICES.CollectionService = collection
    SERVICES.TweenService = tween
    SERVICES.TeleportService = teleport
    SERVICES.VirtualInputManager = vim
    SERVICES.Workspace = workspaceStub
    SERVICES.StarterGui = newInstance("StarterGui", "StarterGui")
    SERVICES.TextChatService = newInstance("TextChatService", "TextChatService")

    game = {
        GetService = function(_, name) return SERVICES[name] or newInstance(name, name) end,
        PlaceId = 1,
        JobId = "mock",
        Players = players,
        Workspace = workspaceStub,
    }

    -- Drawing -----------------------------------------------------------------
    local drawMt = {}
    drawMt.__index = function(t, k)
        if k == "Remove" or k == "Destroy" then return function() end end
        return rawget(t, k)
    end
    Drawing = {
        new = function(kind)
            return setmetatable({ Visible = false, Type = kind }, drawMt)
        end,
    }

    -- misc globals ------------------------------------------------------------
    local genvTable = {}
    getgenv = function() return genvTable end
    RaycastParams = { new = function() return newInstance("RaycastParams", "RaycastParams") end }
    OverlapParams = { new = function() return newInstance("OverlapParams", "OverlapParams") end }
    TweenService = tween
    Players = players
    RunService = runService
    UserInputService = uis
    ReplicatedStorage = rs
    Lighting = lighting
    CollectionService = collection
    HttpService = (function()
        local function enc(v)
            local t = type(v)
            if t == "nil" then return "null" end
            if t == "boolean" then return tostring(v) end
            if t == "number" then
                if v ~= v or v == math.huge or v == -math.huge then return "null" end
                return tostring(v)
            end
            if t == "string" then
                return '"' .. v:gsub('[%c"\\]', function(c)
                    if c == '"' then return '\\"' end
                    if c == '\\' then return '\\\\' end
                    return string.format("\\u%04x", c:byte())
                end) .. '"'
            end
            if t == "table" then
                if #v > 0 then
                    local parts = {}
                    for i = 1, #v do parts[i] = enc(v[i]) end
                    return "[" .. table.concat(parts, ",") .. "]"
                end
                local parts = {}
                for k, val in pairs(v) do
                    parts[#parts + 1] = enc(tostring(k)) .. ":" .. enc(val)
                end
                return "{" .. table.concat(parts, ",") .. "}"
            end
            return "null"
        end
        local function dec(s)
            local i = 1
            local function ws() while i <= #s and s:sub(i, i):match("%s") do i = i + 1 end end
            local parse
            local function str()
                i = i + 1
                local out = {}
                while i <= #s do
                    local c = s:sub(i, i)
                    if c == '"' then i = i + 1 return table.concat(out) end
                    if c == "\\" then
                        local n = s:sub(i + 1, i + 1)
                        i = i + 2
                        if n == "u" then
                            out[#out + 1] = utf8.char(tonumber(s:sub(i, i + 3), 16))
                            i = i + 4
                        elseif n == "n" then out[#out + 1] = "\n"
                        elseif n == "t" then out[#out + 1] = "\t"
                        else out[#out + 1] = n end
                    else
                        out[#out + 1] = c
                        i = i + 1
                    end
                end
                error("unterminated string")
            end
            function parse()
                ws()
                local c = s:sub(i, i)
                if c == "{" then
                    i = i + 1
                    local t = {}
                    ws()
                    if s:sub(i, i) == "}" then i = i + 1 return t end
                    while true do
                        ws()
                        local k = str()
                        ws()
                        i = i + 1 -- colon
                        t[k] = parse()
                        ws()
                        local d = s:sub(i, i)
                        i = i + 1
                        if d == "}" then return t end
                    end
                elseif c == "[" then
                    i = i + 1
                    local t = {}
                    ws()
                    if s:sub(i, i) == "]" then i = i + 1 return t end
                    while true do
                        t[#t + 1] = parse()
                        ws()
                        local d = s:sub(i, i)
                        i = i + 1
                        if d == "]" then return t end
                    end
                elseif c == '"' then
                    return str()
                elseif s:sub(i, i + 3) == "true" then i = i + 4 return true
                elseif s:sub(i, i + 4) == "false" then i = i + 5 return false
                elseif s:sub(i, i + 3) == "null" then i = i + 4 return nil
                else
                    local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
                    i = i + #num
                    return tonumber(num)
                end
            end
            return parse()
        end
        return {
            JSONEncode = function(_, v) return enc(v) end,
            JSONDecode = function(_, s) return dec(s) end,
        }
    end)()
    SERVICES.HttpService = HttpService
    -- fake executor filesystem, shared across the test run
    local vfs = {}
    writefile = function(path, data) vfs[path] = tostring(data) end
    readfile = function(path) assert(vfs[path], "missing file " .. tostring(path)) return vfs[path] end
    isfile = function(path) return vfs[path] ~= nil end
    listfiles = function() local out = {} for k in pairs(vfs) do out[#out + 1] = k end return out end
    delfile = function(path) if not vfs[path] then error("no file " .. tostring(path)) end vfs[path] = nil return true end
    TeleportService = teleport
    VirtualInputManager = vim
    local queued = nil
    queue_on_teleport = function(src) queued = tostring(src) end
    __queued = function() return queued end

    -- fake RobRushWeapons tree: enough of GunFeel + Config to exercise the gun
    -- module. mirrors the real shapes read in src/18_gun.lua.
    local gunfeel = {
        SPREAD_EASE = 0.9,
        CAM = { fov = 60 },
        _data = { recoil = { off = { 138, -1390, 294, -1070 }, bullet = 0.0003, cum = 0, attack = 0.05, delay = 0.16 } },
        recoilCalls = 0,
        kickCalls = 0,
        pointCalls = 0,
        bodyCalls = 0,
    }
    function gunfeel.data() return gunfeel._data end
    function gunfeel.recoilStep() gunfeel.recoilCalls = gunfeel.recoilCalls + 1 return Vector2.new(5, 5) end
    function gunfeel.kickShot() gunfeel.kickCalls = gunfeel.kickCalls + 1 end
    function gunfeel.pointKick() gunfeel.pointCalls = gunfeel.pointCalls + 1 end
    function gunfeel.bodyKick() gunfeel.bodyCalls = gunfeel.bodyCalls + 1 end
    function gunfeel.setWeapon(w)
        gunfeel._data = (w and w.rr) or gunfeel._data
    end
    local weaponCfg = {
        rc556_m1 = {
            name = "RC 5.56 Mk1", rpm = 660, mag = 30, reloadTime = 2.467,
            rr = { cd = 60 / 660, mag = 30, recoil = { off = { 138, -1390 } } },
        },
        pistol = {
            name = "Pistol", rpm = 400, mag = 12, reloadTime = 2.467,
            rr = { cd = 60 / 400, mag = 12, recoil = { off = { 1, 2 } } },
        },
        harris500 = {
            name = "Harris 500", rpm = 300, mag = 6, reloadTime = 2.467,
            shells = { preTime = 0.917, castTime = 0.917, postTime = 0.417 },
            rr = { cd = 60 / 300, mag = 6, recoil = { off = { 3, 4 } } },
        },
    }
    local hud = {}
    hud.set = function(key, value) hud.last = { key = key, value = value } end
    local modules = { GunFeel = gunfeel, Config = weaponCfg, Hud = hud }
    local reloadCalls = 0
    local touch = { Reload = { Fire = function() reloadCalls = reloadCalls + 1 end } }
    __reloadCalls = function() return reloadCalls end
    __hud = hud
    local rsChildren = {}
    local weaponsFolder = newInstance("Folder", "RobRushWeapons")
    rsChildren.RobRushWeapons = weaponsFolder
    rsChildren.LS_TouchInput = newInstance("ModuleScript", "LS_TouchInput")
    rs.FindFirstChild = function(_, n) return rsChildren[n] end
    rs.WaitForChild = function(_, n) return rsChildren[n] end
    weaponsFolder.FindFirstChild = function(_, n) return modules[n] end
    weaponsFolder.WaitForChild = function(_, n) return modules[n] end
    require = function(node)
        if node == touch then return touch end
        if node == rsChildren.LS_TouchInput then return touch end
        return node
    end
    __gunfeel = gunfeel
    __weaponCfg = weaponCfg

    local queue = {}
    local function pushTask(fn, ...)
        local a = { ... }
        local n = select("#", ...)
        queue[#queue + 1] = function()
            return fn(table.unpack(a, 1, n))
        end
    end
    task = {
        spawn = pushTask,
        defer = pushTask,
        delay = function(_, fn, ...) pushTask(fn, ...) end,
        wait = function() return 0 end,
    }
    __drainQueue = function(limit)
        local n = 0
        while #queue > 0 and n < (limit or 500) do
            local fn = table.remove(queue, 1)
            n = n + 1
            local ok, err = pcall(fn)
            if not ok then
                print("[mock] queued error: " .. tostring(err))
            end
        end
    end

    wait = function() end
    typeof = typeof
    warn = print
end

-- ============================================================================
-- FAKE RAYFIELD GEN2 - exercises the real adapter path inside the hub
-- ============================================================================
do
    local counts = {}
    local elements = {}
    local tabs = {}

    local function record(k)
        counts[k] = (counts[k] or 0) + 1
    end

    local function makeElement(kind, props)
        local el = { kind = kind, props = props, value = props and props.value }
        function el:Set(v, skip)
            self.value = v
            if not skip and self.props and self.props.callback then
                self.props.callback(v)
            end
        end
        function el:Refresh(list) self.options = list end
        function el:Append() record("console-append") end
        function el:Clear() end
        function el:Lock() end
        function el:Unlock() end
        return el
    end

    local MAKERS = {
        "CreateToggle", "CreateSlider", "CreateDropdown", "CreateKeybind",
        "CreateButton", "CreateConsole", "CreateText", "CreateSection",
        "CreateInput",
    }

    local function makeContainer(label)
        local c = { label = label }
        for _, name in ipairs(MAKERS) do
            c[name] = function(_, props)
                record(name)
                local el = makeElement(name, props)
                elements[#elements + 1] = el
                return el
            end
        end
        c.CreateGroup = function()
            record("CreateGroup")
            return makeContainer("group")
        end
        return c
    end

    local window = makeContainer("window")
    window.settings = { toggleKeybind = Enum.KeyCode.K }
    function window:SaveSettings() record("SaveSettings") end
    function window:Notify() record("Notify") end
    function window:Toast() record("Toast") end
    function window:Show() record("Show") end
    function window:Hide() end
    function window:ToggleHide() record("ToggleHide") end
    function window:Unload() record("Unload") end
    function window:ChangeTheme() record("ChangeTheme") end
    function window:CreateTab(props)
        record("CreateTab")
        local tab = makeContainer(props and props.name or "tab")
        tabs[#tabs + 1] = tab
        return tab
    end

    RayfieldFake = {
        CreateWindow = function(_, props)
            record("CreateWindow")
            window.props = props
            return window
        end,
    }

    MockRayfield = {
        counts = counts,
        elements = elements,
        tabs = tabs,
        window = window,
        find = function(name)
            for _, el in ipairs(elements) do
                if el.props and el.props.name == name then return el end
            end
            return nil
        end,
    }

    local realLoadstring = loadstring
    loadstring = function(src)
        if type(src) == "string" and string.find(src, "rayfield-gen2-src", 1, true) then
            return function() return RayfieldFake end
        end
        return realLoadstring(src)
    end
    game.HttpGet = function() return "rayfield-gen2-src" end
end

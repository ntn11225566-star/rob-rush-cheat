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

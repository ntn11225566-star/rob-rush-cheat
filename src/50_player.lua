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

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

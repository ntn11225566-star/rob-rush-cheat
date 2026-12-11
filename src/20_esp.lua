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
    local ok, seen = pcall(function()
        for _, name in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
            local part = char:FindFirstChild(name)
            if part and part:IsA("BasePart") then
                local res = workspace:Raycast(camPos, part.Position - camPos, visFilter)
                if not res then return true end
            end
        end
        return false
    end)
    if not ok then return true end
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
        local fill = RR.cfg.esp.visCheck and color or (roleColor or ACCENT)
        setHighlight(char, RR.cfg.esp.highlight, fill, color)
    end)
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

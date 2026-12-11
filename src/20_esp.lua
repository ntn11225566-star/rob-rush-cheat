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

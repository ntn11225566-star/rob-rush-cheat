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

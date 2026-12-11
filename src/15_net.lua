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
-- kept as an ordered list for display, but dispatch goes through a per-remote
-- map. the old hook scanned the whole array for every FireServer in the game,
-- and allocated an args table before it even knew if it cared.
RR.interceptors = {}
local hookMap = {}

function RR.addInterceptor(remote, fn, label)
    RR.interceptors[#RR.interceptors + 1] = {
        remote = remote,
        fn = fn,
        label = label or tostring(remote),
    }
    local list = hookMap[remote]
    if not list then
        list = {}
        hookMap[remote] = list
    end
    list[#list + 1] = fn
end

local function runInterceptors(list, args)
    for i = 1, #list do
        local ok, newArgs = pcall(list[i], args)
        if ok and type(newArgs) == "table" then
            args = newArgs
        end
    end
    return args
end

-- namecall hook --------------------------------------------------------------
RR.hookState = { installed = false, original = nil, busy = false }
local hookBusy = false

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
            -- hot path: anything that is not a hooked FireServer leaves without
            -- touching the varargs, so ordinary method calls stay cheap
            if hookBusy then return original(self, ...) end
            if getnamecallmethod() ~= "FireServer" then return original(self, ...) end
            local list = hookMap[self]
            if not list then return original(self, ...) end

            local args = { ... }
            local n = select("#", ...)
            hookBusy = true
            local newArgs = runInterceptors(list, args)
            hookBusy = false
            if newArgs ~= args then
                return original(self, table.unpack(newArgs, 1, n))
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
    hookBusy = true
    local ok, err = pcall(function() remote:FireServer(table.unpack(args, 1, n)) end)
    hookBusy = false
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

-- ============================================================================
-- PERSIST - re-execute the hub after a teleport (Looty Sands <-> Looty Bay)
-- ============================================================================
-- A place change kills this VM, so nothing in memory survives. Executors give
-- us queue_on_teleport: text handed to the executor that runs in the new game.
-- The loader below writes the live config to disk, drops the stale instance
-- (getgenv survives teleports on most executors) and re-executes the hub.
RR.persist = { via = nil }

local function findQueue()
    local candidates = {
        { name = "queue_on_teleport", fn = typeof(queue_on_teleport) == "function" and queue_on_teleport },
        { name = "queueonteleport", fn = typeof(queueonteleport) == "function" and queueonteleport },
        { name = "syn.queue_on_teleport", fn = typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport },
        { name = "fluxus.queue_on_teleport", fn = typeof(fluxus) == "table" and typeof(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport },
        { name = "genv.queue_on_teleport", fn = type(GENV.queue_on_teleport) == "function" and GENV.queue_on_teleport },
    }
    for _, c in ipairs(candidates) do
        if c.fn then return c.fn, c.name end
    end
    return nil, nil
end

function RR.persist.available()
    return (findQueue()) ~= nil
end

local function buildLoader()
    -- one encoder for both paths (config file + loader), so the enum format can
    -- never drift between what save() writes and what the loader writes.
    local flat = RR.config.encode and RR.config.encode() or nil

    local lines = {}
    if flat and typeof(writefile) == "function" then
        lines[#lines + 1] = "pcall(writefile, " .. string.format("%q", RR.config.path)
            .. ", " .. string.format("%q", flat) .. ")"
    end
    lines[#lines + 1] = "loadstring(game:HttpGet(" .. string.format("%q", RR.cfg.misc.hubUrl) .. "))()"
    return table.concat(lines, "\n")
end

function RR.persist.apply()
    local queue, name = findQueue()
    if not queue then RR.persist.via = nil return false end
    local ok = pcall(queue, buildLoader())
    RR.persist.via = ok and name or nil
    return ok
end

function RR.persist.setEnabled(state)
    RR.cfg.misc.reExec = state == true
    if not RR.cfg.misc.reExec then RR.persist.via = nil return false end
    return RR.persist.apply()
end

-- Rebuild the hub in place: drop the old instance, fetch ourselves again. The
-- widgets read RR.cfg when they are created, so this is the only way a loaded
-- config shows up without the player rejoining.
-- order matters: fetch+compile BEFORE destroying, so a dead url leaves the
-- running hub intact instead of killing the cheat on a failed reload.
function RR.reload(reason)
    task.defer(function()
        local url = RR.cfg.misc.hubUrl
        local ok, err = pcall(function()
            local fn = loadstring(game:HttpGet(url))
            if not fn then error("could not compile hub") end
            RR.notify(reason or "reloading", "ok")
            if RR_Destroy then pcall(RR_Destroy) end
            fn()
        end)
        if not ok then
            warn("[RobRush] reload failed: " .. tostring(err))
            RR.notify("reload failed - hub left running", "error")
        end
    end)
end

-- Arm at inject. queue_on_teleport is per-executor: some persist it for every
-- teleport, some fire it once, so the Rejoin/teleport paths re-arm too.
if RR.cfg.misc.reExec then
    RR.persist.apply()
end
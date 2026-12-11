-- ============================================================================
-- CONFIG — persist RR.cfg so settings survive a rejoin
-- ============================================================================
-- Loaded before the UI builds (05 runs before 10), so every widget comes up on
-- the saved value instead of being flipped afterwards. Load/Reset at runtime
-- therefore apply on the next inject by design.
RR.config = { path = "RobRush.cfg.json", slot = nil, lastError = nil, name = "" }

local HS = game:GetService("HttpService")
local ENV = (typeof(getgenv) == "function" and getgenv()) or _G
local hasFS = (typeof(writefile) == "function") and (typeof(readfile) == "function")
local canList = typeof(isfile) == "function"
local canDelete = typeof(delfile) == "function"

-- some executors only expose the file api on getgenv(), not as a global read.
-- pick whichever side actually answers.
if not hasFS then
    hasFS = (typeof(ENV.writefile) == "function") and (typeof(ENV.readfile) == "function")
end
if not canList then canList = typeof(ENV.isfile) == "function" end
if not canDelete then canDelete = typeof(ENV.delfile) == "function" end

local wfile = typeof(writefile) == "function" and writefile or ENV.writefile
local rfile = typeof(readfile) == "function" and readfile or ENV.readfile
local ifile = typeof(isfile) == "function" and isfile or ENV.isfile
local dfile = typeof(delfile) == "function" and delfile or ENV.delfile
local lfiles = typeof(listfiles) == "function" and listfiles or ENV.listfiles

-- resolved handles, so callers (diagnose UI) use the same source the config
-- module picked instead of the bare globals, which some executors leave empty.
RR.config.io = { write = wfile, read = rfile, isfile = ifile, delfile = dfile, listfiles = lfiles }

RR.config.hasFS = hasFS

local function cleanSlot(slot)
    if type(slot) ~= "string" then return nil end
    local name = slot:gsub("[^%w_%-]", "")
    if name == "" then return nil end
    return name:sub(1, 32)
end

local function pathFor(slot)
    local name = cleanSlot(slot)
    if name then return "RobRush.cfg." .. name .. ".json" end
    return RR.config.path
end
RR.config.cleanSlot = cleanSlot

-- Never touch .EnumType: on a real EnumItem it is the Enum object itself, which
-- has no .Name and cannot be concatenated. tostring(item) is the one stable
-- read and yields exactly "Enum.KeyCode.F2".
local function isEnumItem(v)
    if typeof(v) == "EnumItem" then return true end
    -- harness fakes enums as plain tables; match the same tostring shape
    if type(v) ~= "table" or type(v.Name) ~= "string" then return false end
    return tostring(v):match("^Enum%.[%w_]+%.") ~= nil
end

local function pack(value)
    if isEnumItem(value) then
        local kind, key = tostring(value):match("^Enum%.([%w_]+)%.([%w_]+)$")
        if kind then return "Enum:" .. kind .. ":" .. key end
        return value.Name
    end
    return value
end

local function unpackValue(value)
    if type(value) == "string" then
        local enumType, key = value:match("^Enum:(%w+):(%w+)$")
        if enumType then
            local ok, item = pcall(function() return Enum[enumType][key] end)
            return (ok and item) or nil -- looked like an enum but was not one
        end
    end
    return value
end

-- Walks the shape of the defaults, never the file. a stale config cannot add
-- keys that no longer exist, and a wrong type is dropped instead of applied.
-- enum items are tables under the hood, so they must be checked first or the
-- walk will try to recurse into them.
local function apply(dst, src)
    for k, v in pairs(dst) do
        if type(v) == "table" and not isEnumItem(v) then
            if type(src[k]) == "table" then apply(v, src[k]) end
        else
            local incoming = src[k]
            if incoming ~= nil and type(incoming) ~= "table" then
                local converted = unpackValue(incoming)
                if converted ~= nil and typeof(converted) == typeof(v) then
                    dst[k] = converted
                end
            end
        end
    end
end

local function flatten()
    local out = {}
    for section, values in pairs(RR.cfg) do
        if type(values) == "table" then
            local flat = {}
            for k, v in pairs(values) do flat[k] = pack(v) end
            out[section] = flat
        end
    end
    return out
end

-- pristine snapshot, taken before anything can touch RR.cfg. never let a bad
-- value in RR.cfg take the whole hub down at load time: a missing default
-- snapshot only costs the "reset" button, not the cheat.
RR.config.flatten = flatten
local okDefaults, defaultsOrErr = pcall(function() return HS:JSONEncode(flatten()) end)
local defaults = okDefaults and defaultsOrErr or "{}"
if not okDefaults then
    RR.config.lastError = tostring(defaultsOrErr)
end

-- current cfg as a json string, or nil. persist uses this so the loader and the
-- config file can never disagree about enum encoding.
function RR.config.encode()
    local ok, json = pcall(function() return HS:JSONEncode(flatten()) end)
    return ok and json or nil
end

function RR.config.save(slot, silent)
    if type(slot) == "boolean" then slot, silent = nil, slot end
    if not hasFS then
        if not silent then RR.notify("executor has no file access - cannot save", "warn") end
        return false
    end
    local ok, json = pcall(function() return HS:JSONEncode(flatten()) end)
    if not ok then
        RR.config.lastError = tostring(json)
        if not silent then RR.notify("could not encode config", "error") end
        return false
    end
    local file = pathFor(slot)
    local wrote, err = pcall(wfile, file, json)
    -- some executors accept writefile and silently drop the bytes. read it back
    -- so a "saved" toast never lies.
    if wrote and typeof(rfile) == "function" then
        local okBack, back = pcall(rfile, file)
        if not okBack or back ~= json then
            wrote = false
            err = "write did not persist (" .. tostring(okBack and "content mismatch" or back) .. ")"
        end
    end
    if not wrote then RR.config.lastError = tostring(err) end
    if wrote then RR.config.slot = cleanSlot(slot) end
    if not silent then
        RR.notify(wrote and ("saved " .. file) or ("save failed: " .. tostring(err)),
            wrote and "ok" or "error")
    end
    return wrote
end

function RR.config.load(slot, silent)
    if type(slot) == "boolean" then slot, silent = nil, slot end
    if not hasFS then
        if not silent then RR.notify("executor has no file access - cannot load", "warn") end
        return false
    end
    local file = pathFor(slot)
    if canList then
        local ok, present = pcall(ifile, file)
        if not ok or present ~= true then
            if not silent then RR.notify("no config at " .. file, "warn") end
            return false
        end
    end
    local ok, raw = pcall(rfile, file)
    if not ok or type(raw) ~= "string" or #raw == 0 then
        if not silent then RR.notify("could not read " .. file, "error") end
        return false
    end
    local decodedOk, data = pcall(function() return HS:JSONDecode(raw) end)
    if not decodedOk or type(data) ~= "table" then
        RR.config.lastError = tostring(data)
        if not silent then RR.notify("config file is corrupt", "error") end
        return false
    end
    apply(RR.cfg, data)
    RR.config.loaded = true
    RR.config.slot = cleanSlot(slot)
    if not silent then RR.notify("loaded " .. file .. " - applies on next inject", "ok") end
    return true
end

function RR.config.delete(slot)
    if not (hasFS and canDelete) then return false end
    local name = cleanSlot(slot)
    if not name then return false end
    local file = pathFor(name)
    local ok = pcall(dfile, file)
    if ok then RR.notify("deleted " .. file, "ok") end
    return ok
end

function RR.config.reset()
    local ok, data = pcall(function() return HS:JSONDecode(defaults) end)
    if not ok or type(data) ~= "table" then return false end
    apply(RR.cfg, data)
    RR.notify("defaults restored - applies on next inject", "ok")
    return true
end

-- one line the Settings page shows so a save/load is never silent.
function RR.config.status()
    local parts = {}
    parts[#parts + 1] = hasFS and ("file api ok") or ("NO file api - cannot save")
    if RR.config.name and RR.config.name ~= "" then
        parts[#parts + 1] = "slot: " .. RR.config.name
    end
    local list = RR.config.slots()
    parts[#parts + 1] = #list > 0 and (#list .. " saved: " .. table.concat(list, ", ")) or "no saved configs"
    return table.concat(parts, "  |  ")
end

function RR.config.hasFile(slot)
    if not hasFS then return false end
    local file = pathFor((type(slot) == "string" and slot) or nil)
    if canList then
        local ok, exists = pcall(ifile, file)
        return ok and exists == true
    end
    return pcall(rfile, file)
end

RR.config.supported = function() return hasFS, canList, canDelete end

function RR.config.slots()
    if not hasFS or typeof(lfiles) ~= "function" then return {} end
    local ok, files = pcall(lfiles)
    if not ok or type(files) ~= "table" then return {} end
    local out = {}
    for _, f in ipairs(files) do
        local slot = tostring(f):match("RobRush%.cfg%.([%w_%-]+)%.json$")
        if slot then out[#out + 1] = slot end
    end
    return out
end

pcall(function() RR.config.load(nil, true) end)
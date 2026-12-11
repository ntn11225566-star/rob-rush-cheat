-- ============================================================================
-- CONFIG — persist RR.cfg so settings survive a rejoin
-- ============================================================================
-- Loaded before the UI builds (05 runs before 10), so every widget comes up on
-- the saved value instead of being flipped afterwards. Load/Reset at runtime
-- therefore apply on the next inject by design.
RR.config = { path = "RobRush.cfg.json", slot = nil, lastError = nil }

local HS = game:GetService("HttpService")
local hasFS = (typeof(writefile) == "function") and (typeof(readfile) == "function")
local canList = typeof(isfile) == "function"

local function pathFor(slot)
    if slot and slot ~= "" then
        return "RobRush.cfg." .. slot:gsub("[^%w_%-]", "") .. ".json"
    end
    return RR.config.path
end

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
    local wrote, err = pcall(writefile, file, json)
    if not wrote then RR.config.lastError = tostring(err) end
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
        local present = pcall(isfile, file)
        if not present then return false end
    end
    local ok, raw = pcall(readfile, file)
    if not ok or type(raw) ~= "string" or #raw == 0 then return false end
    local decodedOk, data = pcall(function() return HS:JSONDecode(raw) end)
    if not decodedOk or type(data) ~= "table" then
        RR.config.lastError = tostring(data)
        if not silent then RR.notify("config file is corrupt", "error") end
        return false
    end
    apply(RR.cfg, data)
    RR.config.loaded = true
    if not silent then RR.notify("loaded " .. file .. " - applies on next inject", "ok") end
    return true
end

function RR.config.reset()
    local ok, data = pcall(function() return HS:JSONDecode(defaults) end)
    if not ok or type(data) ~= "table" then return false end
    apply(RR.cfg, data)
    RR.notify("defaults restored - applies on next inject", "ok")
    return true
end

function RR.config.hasFile(slot)
    if not hasFS then return false end
    local file = pathFor((type(slot) == "string" and slot) or nil)
    if canList then
        local ok, exists = pcall(isfile, file)
        return ok and exists == true
    end
    return pcall(readfile, file)
end

function RR.config.slots()
    if not hasFS or typeof(listfiles) ~= "function" then return {} end
    local ok, files = pcall(listfiles)
    if not ok or type(files) ~= "table" then return {} end
    local out = {}
    for _, f in ipairs(files) do
        local slot = tostring(f):match("RobRush%.cfg%.(%w+)%.json$")
        if slot then out[#out + 1] = slot end
    end
    return out
end

pcall(function() RR.config.load(nil, true) end)
-- ============================================================================
-- ROB RUSH - retry loader
-- ============================================================================
-- Paste this instead of the single-URL loadstring. raw.githubusercontent.com
-- answers 502 / rate-limits / truncates often enough that the plain
--   loadstring(game:HttpGet(url))()
-- comes back nil and the executor reports "attempt to call a nil value" on
-- line 1 with no hint of why. This retries, checks the body, falls back to a
-- CDN mirror, and only then compiles.
local URLS = {
    "https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
    "https://cdn.jsdelivr.net/gh/ntn11225566-star/rob-rush-cheat@main/RobRush.lua",
    "https://raw.gitmirror.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
}

local function fetch(url)
    local ok, body = pcall(function() return game:HttpGet(url, true) end)
    if (not ok or type(body) ~= "string" or #body < 5000) and typeof(request) == "function" then
        local rok, res = pcall(function() return request({ Url = url, Method = "GET" }) end)
        if rok and type(res) == "table" and type(res.Body) == "string" then
            body, ok = res.Body, true
        end
    end
    if ok and type(body) == "string" and #body > 5000 then return body end
    return nil, body
end

local chunk, lastErr
for _, url in ipairs(URLS) do
    for attempt = 1, 3 do
        chunk, lastErr = fetch(url)
        if chunk then break end
        task.wait(attempt * 0.4)
    end
    if chunk then break end
end

if not chunk then
    error("[ROBRUSH] all mirrors failed - last: " .. tostring(lastErr), 0)
end

local compile = loadstring or load
local fn = compile and compile(chunk)
if not fn then
    error("[ROBRUSH] hub fetched but would not compile (" .. #chunk .. " bytes)", 0)
end

return fn()

-- ============================================================================
-- ROB RUSH - retry loader
-- ============================================================================
-- Paste this instead of the plain single-URL loadstring.
--
--   loadstring(game:HttpGet(url))()
--
-- fails as "attempt to call a nil value / Script '', Line 1" whenever
-- raw.githubusercontent answers 429 / 502 / truncates, because most executors
-- return nil from HttpGet on a non-2xx instead of erroring - so loadstring(nil)
-- is nil, and calling nil is the error you see. It says nothing about the URL
-- being wrong. This retries, checks the body, falls back to live mirrors, and
-- only then compiles.
local URLS = {
    "https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
    "https://ghproxy.net/https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
    "https://rawcdn.githack.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua",
}

local MIN = 50000 -- the hub is ~130 KB; anything smaller is an error page

local function fetch(url)
    local bust = url .. (url:find("?", 1, true) and "&" or "?") .. "v=" .. tostring(os.time())
    local ok, body = pcall(function() return game:HttpGet(bust, true) end)
    if (not ok or type(body) ~= "string" or #body < MIN) and typeof(request) == "function" then
        local rok, res = pcall(function() return request({ Url = bust, Method = "GET" }) end)
        if rok and type(res) == "table" and type(res.Body) == "string" then
            body, ok = res.Body, true
        end
    end
    if ok and type(body) == "string" and #body >= MIN then return body end
    return nil, body
end

local chunk, lastErr
for _, url in ipairs(URLS) do
    for attempt = 1, 3 do
        chunk, lastErr = fetch(url)
        if chunk then break end
        task.wait(attempt * 0.5)
    end
    if chunk then break end
end

if not chunk then
    error("[ROBRUSH] every mirror failed - last response: " .. tostring(lastErr), 0)
end

local compile = loadstring or load
local fn = compile and compile(chunk)
if not fn then
    error("[ROBRUSH] hub came back (" .. #chunk .. " bytes) but would not compile - executor build too old?", 0)
end

return fn()

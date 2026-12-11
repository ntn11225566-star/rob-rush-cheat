-- loader.lua self-check. Run from repo root: python test/loader_check.py
-- Globals are set directly (Luau's _G is readonly); loader.lua is compiled from
-- LOADER_SRC which loader_check.py prepends.

local served = "-- stub hub " .. string.rep("-", 50001) .. "\nreturn 'HUB RAN'"

local mode = "ok"
game = {
    HttpGet = function(self, url, nocache)
        if mode == "error" then error("502 Bad Gateway") end
        if mode == "nil" then return nil end
        if mode == "html" then return "<html>404 Not Found</html>" end
        return served
    end,
}
task = { wait = function() end }

local fn = assert((loadstring or load)(LOADER_SRC), "loader.lua does not compile")

-- 1) fetch errors twice then works: retry must recover
local count = 0
game.HttpGet = function(self, url, nocache)
    count = count + 1
    if count <= 2 then error("502") end
    return served
end
local out = fn()
assert(out == "HUB RAN", "retry loop did not recover: " .. tostring(out))
assert(count == 3, "expected 3 attempts, got " .. tostring(count))

-- 2) every fetch returns nil: clear message, never "attempt to call a nil value"
game.HttpGet = function() return nil end
local ok, err = pcall(fn)
assert(not ok, "nil fetch should fail")
assert(tostring(err):find("every mirror failed", 1, true), "unclear error: " .. tostring(err))

-- 3) a 404 page (too small) must be rejected before compiling
game.HttpGet = function() return "<html>404 Not Found</html>" end
ok, err = pcall(fn)
assert(not ok and tostring(err):find("every mirror failed", 1, true), "small body accepted")

print("LOADER OK (3/3)")
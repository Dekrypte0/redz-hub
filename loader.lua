--[[
    Redz Hub — Vanta hosted loader

    Execute this one file in Vanta. It installs our own loadstring (backed by
    Vanta's native Luau compiler) and redirects every module fetch to:
        https://github.com/Dekrypte0/redz-hub

    Hosted files: loaderdeobfuscated.lua, core_clean.lua, ui.luau,
                  Icons.lua, chest.lua, ServerReporter.luau
]]

local HOST = "https://raw.githubusercontent.com/Dekrypte0/redz-hub/refs/heads/main/"

local vanta_loadstring = getgenv().vanta_loadstring or getgenv().loadstring or loadstring
assert(type(vanta_loadstring) == "function", "Vanta compiler loadstring unavailable")
getgenv().vanta_loadstring = vanta_loadstring

local REDIRECTS = {
    ["https://raw.githubusercontent.com/scriptpastebin/Blox-Fruits/refs/heads/main/core.luau"] = "core_clean.lua",
    ["https://raw.githubusercontent.com/bloxfruitsnokey/Redz/refs/heads/main/Redz/ui.luau"] = "ui.luau",
    ["https://raw.githubusercontent.com/bloxfruitsnokey/Redz/refs/heads/main/Chest"] = "chest.lua",
    ["https://raw.githubusercontent.com/bloxfruitsnokey/Redz/refs/heads/main/Redz/Utils/Icons.lua"] = "Icons.lua",
}

local function redirect(url)
    if type(url) ~= "string" then return url end
    local mapped = REDIRECTS[url]
    if mapped then return HOST .. mapped end
    -- ui.luau builds its Icons fallback URL from its GitHubOwner field
    if string.find(url, "/Utils/Icons%.lua$") then return HOST .. "Icons.lua" end
    return url
end

-- Vanta's game:HttpGet routes through kitty_env.request(options); wrapping
-- this field redirects module URLs without touching the deobfuscated sources.
local orig_request = getgenv().request
getgenv().request = function(options)
    if type(options) == "table" and type(options.Url) == "string" then
        local lower = string.lower(options.Url)
        if string.sub(lower, 1, 17) ~= "http://127.0.0.1" and
           string.sub(lower, 1, 16) ~= "http://localhost" then
            local target = redirect(options.Url)
            if target ~= options.Url then
                local copy = {}
                for k, v in pairs(options) do copy[k] = v end
                copy.Url = target
                options = copy
            end
        end
    end
    return orig_request(options)
end

-- Vanta's game proxy exposes the real DataModel metatable (userdata, locked)
-- via getrawmetatable(game); core_clean.lua expects a writable table for
-- setreadonly + __namecall replacement. Hand it a table shim that forwards
-- __namecall assignments to Vanta's hookmetamethod(game, "__namecall", ...).
do
    local orig_getrawmetatable = getgenv().getrawmetatable
    local orig_setreadonly = getgenv().setreadonly
    local hookmetamethod = getgenv().hookmetamethod
    local original_namecall
    if orig_getrawmetatable and orig_setreadonly and hookmetamethod then
        local noop = function() end
        original_namecall = hookmetamethod(game, "__namecall", noop)
        hookmetamethod(game, "__namecall", original_namecall) -- clear probe hook
    end

    local game_mt_shim
    getgenv().getrawmetatable = function(obj)
        local raw = orig_getrawmetatable(obj)
        if type(raw) == "table" then return raw end
        if (obj == game or tostring(obj) == "Game") and original_namecall then
            if not game_mt_shim then
                game_mt_shim = setmetatable({
                    __namecall = original_namecall,
                }, {
                    __newindex = function(t, k, v)
                        if k == "__namecall" and type(v) == "function" then
                            hookmetamethod(game, "__namecall", function(self, ...)
                                return v(...)
                            end)
                        end
                        rawset(t, k, v)
                    end,
                })
            end
            return game_mt_shim
        end
        return raw
    end
    print("Redz loader: getrawmetatable shim installed, orig=" .. type(orig_getrawmetatable(game)))
end

local cache = setmetatable({}, { __mode = "v" })

-- Our own loadstring: accepts raw Luau source or a URL, fetches from the
-- hosted repo when needed, caches the compiled closure, compiles via Vanta.
local function hosted_loadstring(source, chunk_name)
    assert(type(source) == "string", "loadstring expects source text")

    local key = source
    if string.sub(source, 1, 7) == "http://" or string.sub(source, 1, 8) == "https://" then
        local ok, body = pcall(function()
            return game:HttpGet(redirect(source))
        end)
        if not ok or type(body) ~= "string" or #body == 0 then
            return nil, "Redz loader: failed to fetch " .. tostring(source)
        end
        source = body
    end

    local cached = cache[key]
    if cached then return cached end

    local fn, err = vanta_loadstring(source, chunk_name or "RedzHosted")
    if fn then cache[key] = fn end
    return fn, err
end

getgenv().loadstring = hosted_loadstring

local ok, loader = pcall(function()
    return hosted_loadstring(HOST .. "loaderdeobfuscated.lua", "RedzLoader")
end)
if not ok or type(loader) ~= "function" then
    warn("Redz loader: failed to load loaderdeobfuscated.lua ->", tostring(loader or ok))
    return
end

local run_ok, run_err = pcall(loader)
if run_ok then
    print("Redz Hub loaded (Vanta hosted loader)")
    getgenv().VANTA_REDZ_LOADED = true
else
    warn("Redz loader: runtime error ->", tostring(run_err))
end

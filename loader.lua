--[[
    Vanta Hub — hosted loader

    Execute this one file in Vanta. It installs our own loadstring (backed by
    Vanta's native Luau compiler) and redirects every module fetch to:
        https://github.com/Dekrypte0/redz-hub

    Hosted files: loaderdeobfuscated.lua, core_clean.lua, ui.luau,
                  Icons.lua, chest.lua, ServerReporter.luau
]]

-- Vanta caches HTTP responses by exact URL string: query strings are ignored
-- and path letter case is kept. Vary the owner/repo case per boot; GitHub
-- treats owner/repo names case-insensitively, so every boot gets a fresh URL.
local BOOT_SEED = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))
local function mixed_case(s)
    local out = {}
    for i = 1, #s do
        local c = string.sub(s, i, i)
        if string.find(c, "%a") then
            out[i] = (math.random(0, 1) == 1) and string.upper(c) or string.lower(c)
        else
            out[i] = c
        end
    end
    return table.concat(out)
end
local HOST = "https://raw.githubusercontent.com/" .. mixed_case("Dekrypte0") .. "/" .. mixed_case("redz-hub") .. "/refs/heads/main/"
getgenv().VANTA_HOST = HOST

local function diag(msg)
    pcall(function()
        local qs = game:GetService("HttpService"):UrlEncode("[" .. tostring(msg) .. "]")
        game:HttpGet("http://127.0.0.1:18923/?d=" .. qs)
    end)
end

-- Vanta: run this loader chunk and every hosted module in ONE shared env.
-- Previously each boot built a fresh table and overwrote VANTA_HUB_ENV while
-- this chunk ran in Vanta's own env, so duplicate autoExec deliveries split
-- the UI callbacks (env A) from the active core (env B): bare flags such as
-- `_B` (Bring Mobs) never reached the core. Reuse the env and adopt it here.
local shared_env = rawget(getgenv(), "VANTA_HUB_ENV")
if type(shared_env) ~= "table" then
    shared_env = setmetatable({}, { __index = getgenv() })
    getgenv().VANTA_HUB_ENV = shared_env
end
local env_ok = pcall(setfenv, 1, shared_env)
diag("env_adopt=" .. tostring(env_ok))
local function get_shared_env()
    return shared_env
end

-- Vanta delivers its autoExec script more than once during a slow boot; a
-- second concurrent loader run compiled a second core and split the env.
-- Refuse overlapping boots (a live boot lasts ~30 s; stale locks expire).
local load_started = os.clock()
local inflight = rawget(getgenv(), "VANTA_HUB_LOADING_AT")
if type(inflight) == "number" and load_started >= inflight and (load_started - inflight) < 120 then
    diag("skip_duplicate_load age=" .. string.format("%.1f", load_started - inflight))
    return
end
getgenv().VANTA_HUB_LOADING_AT = load_started

local vanta_loadstring = getgenv().vanta_loadstring or getgenv().loadstring or loadstring
assert(type(vanta_loadstring) == "function", "Vanta compiler loadstring unavailable")
getgenv().vanta_loadstring = vanta_loadstring
diag("boot vls=" .. type(vanta_loadstring))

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
    -- ui.luau fetches the hosted icon map via any URL ending /Utils/Icons.lua
    if string.find(url, "/Utils/Icons%.lua$") then return HOST .. "Icons.lua" end
    return url
end

-- Vanta's game:HttpGet does NOT route through kitty_env.request (verified
-- live: HttpGet returned stale cached bytes while request() returned fresh).
-- The hub's first line is loadstring(game:HttpGet(core_url))(), so the body
-- arrives pre-fetched and our loadstring URL branch never runs. Route the
-- redirect wrapper through request() so HttpGet also gets fresh bytes.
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
                diag("KICKREQ -> " .. tostring(target):sub(-30))
            end
        end
    end
    return orig_request(options)
end

-- Fresh-fetch helper shared by the HttpGet shim below and hosted_loadstring.
local function fresh_get(url)
    if type(orig_request) == "function" then
        local resp = orig_request({ Url = redirect(url), Method = "GET", Headers = { ["Cache-Control"] = "no-cache" } })
        if type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 0 then
            return resp.Body
        end
    end
    return game:HttpGet(redirect(url), false)
end

do
    local gp = getgenv()
    if type(gp.HttpGet) == "function" then
        local orig_httpget = gp.HttpGet
        gp.HttpGet = function(self, url, nocache)
            local u = redirect(url)
            if u ~= url then
                local ok, body = pcall(fresh_get, url)
                if ok and type(body) == "string" and #body > 0 then return body end
            end
            return orig_httpget(self, url, nocache)
        end
    end
end

-- core_clean.lua calls getrawmetatable(game) then setreadonly(mt, false) then
-- assigns mt.__namecall. Vanta's DataModel metatable is not a writable Lua
-- table in every env, so hand core a table shim that forwards __namecall
-- assignments to Vanta's hookmetamethod(game, "__namecall", ...).
do
    local orig_getrawmetatable = getgenv().getrawmetatable
    local orig_setreadonly = getgenv().setreadonly
    local hookmetamethod = getgenv().hookmetamethod
    local original_namecall
    local probe_raw = nil
    if orig_getrawmetatable and hookmetamethod then
        local ok, res = pcall(function() return orig_getrawmetatable(game) end)
        probe_raw = ok and res or nil
        diag("orig_gm=" .. tostring(ok) .. "/" .. type(probe_raw) .. "/" .. tostring(probe_raw):sub(1, 90))
        local ok2, res2 = pcall(function()
            local noop = function() end
            local orig = hookmetamethod(game, "__namecall", noop)
            hookmetamethod(game, "__namecall", orig)
            return orig
        end)
        original_namecall = ok2 and res2 or nil
        diag("orig_nc=" .. tostring(ok2) .. "/" .. type(original_namecall) .. "/" .. tostring(original_namecall):sub(1, 90))
    end

    local game_mt_shim
    local active_hook = original_namecall
    local guard_started = false
    local function make_shim()
        if not game_mt_shim then
            game_mt_shim = setmetatable({
                __namecall = original_namecall,
            }, {
                __newindex = function(t, k, v)
                    if k == "__namecall" and type(v) == "function" then
                        active_hook = v
                        local ok, err = pcall(function()
                            hookmetamethod(game, "__namecall", v)
                        end)
                        diag("hook_nc=" .. tostring(ok) .. "/" .. tostring(err):sub(1, 120))
                        if ok and not guard_started then
                            guard_started = true
                            -- MCP connectors can install their own __namecall
                            -- hook after the hub loads; keep the hub's hook
                            -- (which injects MousePos into FireServer) active.
                            task.spawn(function()
                                while true do
                                    task.wait(3)
                                    pcall(function()
                                        hookmetamethod(game, "__namecall", active_hook)
                                    end)
                                end
                            end)
                        end
                    end
                    rawset(t, k, v)
                end,
                __index = type(probe_raw) == "table" and probe_raw or nil,
            })
        end
        return game_mt_shim
    end

    getgenv().getrawmetatable = function(obj)
        local ok, label = pcall(function() return tostring(obj) end)
        if obj == game or (ok and label == "Game") then
            return make_shim()
        end
        return orig_getrawmetatable(obj)
    end

    if orig_setreadonly then
        getgenv().setreadonly = function(t, readonly)
            if type(t) ~= "table" then
                diag("setreadonly_guard type=" .. type(t) .. " val=" .. tostring(t):sub(1, 90))
                return
            end
            return orig_setreadonly(t, readonly)
        end
    end
    diag("shim_ready gm=" .. type(getgenv().getrawmetatable(game)))
end

-- Some bytecode-only game modules fail Vanta's native require fallback
-- ("Cannot require a non-RobloxScript module from a RobloxScript") because
-- their relative script.Parent paths cannot resolve inside CoreGui templates.
-- Return a safe lazy stub for those so core_clean.lua loads and runs; real
-- modules that require successfully are untouched.
do
    local orig_require = getgenv().require
    if orig_require then
        local function make_stub(name, depth)
            if depth > 3 then return nil end
            return setmetatable({}, {
                __index = function(t, k)
                    if k == "_Value" then return 0 end
                    local v = make_stub(name .. "." .. tostring(k), depth + 1)
                    if v ~= nil then rawset(t, k, v) end
                    return v
                end,
                __call = function(_, ...)
                    return make_stub(name .. "()", depth + 2)
                end,
                __tostring = function() return "VantaStub(" .. name .. ")" end,
            })
        end
        local stubbed = {}
        getgenv().require = function(mod)
            if typeof(mod) == "Instance" and mod.ClassName == "ModuleScript" then
                local ok, res = pcall(orig_require, mod)
                if ok then return res end
                local name = tostring(mod.Name)
                diag("require_fail name=" .. name .. " err=" .. tostring(res):sub(1, 140))
                -- core_clean pcall-requires GuideData and expects failure to
                -- fall back to the real quest UI (QuestWindow/Main.Quest).
                -- A stub table made GuiShown("Quest") always true while
                -- CheckHasQuest always false, so Auto Farm Level looped on
                -- AbandonQuest and never accepted/killed/redid quests.
                if name == "GuideData" then
                    error(res, 2)
                end
                if not stubbed[mod] then
                    if name == "GuideModule" then
                        stubbed[mod] = { Data = { NPCList = {} } }
                    elseif name == "MagnetEvent26" then
                        stubbed[mod] = {
                            START_AT = { _Value = 0 },
                            NO_MORE_GAMEPLAY_AT = { _Value = math.huge },
                            ENABLED = false,
                        }
                    else
                        stubbed[mod] = make_stub(name, 0)
                    end
                end
                return stubbed[mod]
            end
            return orig_require(mod)
        end
    end
end

-- Shared env table adopted by this loader chunk at the top of the file;
-- hosted_loadstring pins every compiled module to it so core, loader and UI
-- always share globals even if setfenv on a compiled chunk is ignored.
local boot_nonce = BOOT_SEED
-- Publish before any module fetch: loaderdeobfuscated.lua appends this nonce
-- to its core/ui URLs so Vanta's game:HttpGet cache cannot serve stale bytes.
getgenv().VANTA_BOOT_NONCE = boot_nonce
local cache = setmetatable({}, { __mode = "v" })

-- Our own loadstring: accepts raw Luau source or a URL, fetches from the
-- hosted repo when needed, caches the compiled closure, compiles via Vanta.
local function hosted_loadstring(source, chunk_name)
    assert(type(source) == "string", "loadstring expects source text")

    local key = source
    -- Bust the closure cache for every hub module on every boot: the cache
    -- is keyed by the (fixed) module URL, so reloads silently reused the
    -- stale pre-fix core/ui closures even when the fetch was fresh.
    if string.sub(source, 1, 7) == "http://" or string.sub(source, 1, 8) == "https://" then
        local sep = string.find(source, "%?", 1, true) and "&" or "?"
        source = source .. sep .. "v=" .. boot_nonce
        -- Vanta's request bypasses Roblox's HTTP cache AND its HttpGet path
        -- (game:HttpGet served stale core_clean.lua byte-for-byte, silently
        -- keeping the hanging seed invoke). Fetch fresh via request -- it is
        -- the only path that both redirects and skips the stale cache.
        local ok, body = pcall(fresh_get, source)
        if not ok or type(body) ~= "string" or #body == 0 then
            return nil, "Vanta loader: failed to fetch " .. tostring(source)
        end
        source = body
        diag("fetch " .. tostring(#source) .. "B <- " .. tostring(key):sub(1, 90))
    end

    local cached = cache[key]
    if cached then return cached end

    -- Vanta's Luau compiler rejects UTF-8 BOM (U+FEFF); ui.luau ships with one.
    if string.sub(source, 1, 3) == "\239\187\191" then
        source = string.sub(source, 4)
    end

    local fn, err = vanta_loadstring(source, chunk_name or "VantaHosted")
    if fn then
        pcall(setfenv, fn, get_shared_env())
        cache[key] = fn
    else
        diag("compile_fail name=" .. tostring(chunk_name) .. " err=" .. tostring(err):sub(1, 200))
    end
    return fn, err
end

getgenv().loadstring = hosted_loadstring

-- Cache-bust every boot: the closure cache is keyed by URL (see hosted_loadstring).
local ok, loader = pcall(function()
    return hosted_loadstring(HOST .. "loaderdeobfuscated.lua?v=" .. boot_nonce, "VantaLoader")
end)
if not ok or type(loader) ~= "function" then
    getgenv().VANTA_HUB_LOADING_AT = nil
    diag("fetch_fail=" .. tostring(loader or ok))
    warn("Vanta loader: failed to load loaderdeobfuscated.lua ->", tostring(loader or ok))
    return
end
diag("loader_compiled")

local run_ok, run_err = pcall(loader)
if run_ok then
    diag("hub_loaded boot=" .. boot_nonce)
    print("Vanta Hub loaded (hosted loader)")
    getgenv().VANTA_HUB_LOADED = true
    getgenv().VANTA_BOOT_NONCE = boot_nonce
    getgenv().VANTA_HUB_LOADING_AT = nil
else
    getgenv().VANTA_HUB_LOADING_AT = nil
    local tb = ""
    pcall(function()
        tb = debug.traceback and tostring(debug.traceback(run_err)) or ""
    end)
    diag("runtime_err=" .. tostring(run_err):sub(1, 400) .. " TRACE=" .. tb:sub(1, 900))
    warn("Vanta loader: runtime error ->", tostring(run_err))
end

--[[
    Vanta Hub — hot reload wrapper

    Reloads the hosted hub (loader.lua -> core + UI) inside the live session
    without losing the toggles and sliders the user switched on:
      1. snapshots every active toggle label and slider value from the
         shared hub env (getgenv().VANTA_HUB_ENV);
      2. destroys the previous VantaUI / VantaUIOverlay / VantaNotify
         ScreenGuis (the old core goes inert through VANTA_CORE token);
      3. fetches loader.lua from a freshly mixed-case URL (Vanta's HttpGet
         caches by exact URL string, so a new spelling is a fresh fetch) and
         runs it in the shared env;
      4. restores the snapshotted toggles and sliders on the new handles.

    Use from Vanta's console (any mixed-case owner/repo spelling works):
      loadstring(game:HttpGet("https://raw.githubusercontent.com/DekryPte0/rEdz-Hub/refs/heads/main/reload.lua"))()
]]

local genv = getgenv()
if rawget(genv, "VANTA_RELOAD_BUSY") then
    return
end
genv.VANTA_RELOAD_BUSY = true

local TAG = rawget(genv, "VANTA_RELOAD_TAG") or "reload"

local function report(msg)
    pcall(function()
        local qs = game:GetService("HttpService"):UrlEncode("[" .. tostring(msg) .. "]")
        game:HttpGet("http://127.0.0.1:18923/?d=" .. qs)
    end)
end

local function kindOf(handle)
    local ok, kind = pcall(function()
        local row = handle._frame
        if typeof(row) == "Instance" then
            return row.Name
        end
        return nil
    end)
    if ok then
        return kind
    end
    return nil
end

local function labelOf(handle)
    local ok, text = pcall(function()
        local row = handle._frame
        if typeof(row) ~= "Instance" or not row.Parent then
            return nil
        end
        local lbl = row:FindFirstChild("Name", true)
        if lbl and lbl:IsA("TextLabel") then
            return lbl.Text
        end
        return nil
    end)
    if ok then
        return text
    end
    return nil
end

local function scanHandles(env)
    local out = {}
    if type(env) ~= "table" then
        return out
    end
    for _, v in pairs(env) do
        if type(v) == "table" then
            local okCheck, isHandle = pcall(function()
                return type(v.Get) == "function" and type(v.Set) == "function"
            end)
            if okCheck and isHandle then
                local kind = kindOf(v)
                local label = labelOf(v)
                if label and (kind == "Toggle" or kind == "Slider") then
                    out[kind .. "|" .. label] = v
                end
            end
        end
    end
    return out
end

local function mixedCase(s)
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

local okRun, errRun = pcall(function()
    -- 1. snapshot ---------------------------------------------------------
    local S = rawget(genv, "VANTA_HUB_ENV")
    local oldHandles = scanHandles(S)
    local snapToggles, snapSliders = {}, {}
    for key, handle in pairs(oldHandles) do
        local kind, label = string.match(key, "^(%a+)|(.*)$")
        local okGet, val = pcall(handle.Get, handle)
        if okGet then
            if kind == "Toggle" and val == true then
                snapToggles[label] = true
            elseif kind == "Slider" and type(val) == "number" then
                snapSliders[label] = val
            end
        end
    end

    -- 2. remove old GUIs --------------------------------------------------
    local removedOld = 0
    local parents, seen = {}, {}
    pcall(function()
        if type(gethui) == "function" then
            parents[#parents + 1] = gethui()
        end
    end)
    pcall(function()
        parents[#parents + 1] = game:GetService("CoreGui")
    end)
    pcall(function()
        parents[#parents + 1] = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
    end)
    for _, parent in ipairs(parents) do
        if parent and not seen[parent] then
            seen[parent] = true
            for _, name in ipairs({ "VantaUI", "VantaUIOverlay", "VantaNotify" }) do
                local okFind, gui = pcall(function()
                    return parent:FindFirstChild(name)
                end)
                if okFind and gui then
                    pcall(function()
                        gui:Destroy()
                    end)
                    removedOld = removedOld + 1
                end
            end
        end
    end

    -- 3. fetch + run fresh loader ----------------------------------------
    local url = "https://raw.githubusercontent.com/" .. mixedCase("Dekrypte0") .. "/" .. mixedCase("redz-hub") .. "/refs/heads/main/loader.lua"
    local src = game:HttpGet(url)
    if type(src) ~= "string" or #src == 0 then
        error("empty loader fetch")
    end
    local compiler = genv.loadstring or loadstring
    local fn, cerr = compiler(src, "VantaLoaderReload")
    if type(fn) ~= "function" then
        error("loader compile failed: " .. tostring(cerr))
    end
    local before = rawget(genv, "VANTA_BOOT_NONCE")
    fn()
    task.wait(0.2)
    local after = rawget(genv, "VANTA_BOOT_NONCE")

    -- 4. restore toggles + sliders ---------------------------------------
    local newHandles = scanHandles(rawget(genv, "VANTA_HUB_ENV"))
    local snapList, restored, missing = {}, {}, {}
    for label in pairs(snapToggles) do
        snapList[#snapList + 1] = label
    end
    table.sort(snapList)
    for _, label in ipairs(snapList) do
        local handle = newHandles["Toggle|" .. label]
        if handle then
            pcall(function()
                handle:Set(true)
            end)
            restored[#restored + 1] = label
        else
            missing[#missing + 1] = label
        end
    end
    local sliderLabels, sliderRestored, sliderMissing = {}, {}, {}
    for label in pairs(snapSliders) do
        sliderLabels[#sliderLabels + 1] = label
    end
    table.sort(sliderLabels)
    for _, label in ipairs(sliderLabels) do
        local handle = newHandles["Slider|" .. label]
        if handle then
            pcall(function()
                handle:Set(snapSliders[label])
            end)
            sliderRestored[#sliderRestored + 1] = label
        else
            sliderMissing[#sliderMissing + 1] = label
        end
    end

    local gg = rawget(genv, "_G")
    local parts = {
        TAG,
        "ok=true",
        "snap=" .. table.concat(snapList, ","),
        "restored=" .. table.concat(restored, ","),
        "missing=" .. table.concat(missing, ","),
        "sliders=" .. table.concat(sliderRestored, ","),
        "sliderMissing=" .. table.concat(sliderMissing, ","),
        "removedOld=" .. tostring(removedOld),
        "Level=" .. tostring(gg and gg.Level),
        "rate=" .. tostring(genv.FastAttackRate),
        "tweenN=" .. tostring(genv.TweenSpeedNear),
        "tweenF=" .. tostring(genv.TweenSpeedFar),
        "newBoot=" .. tostring(after ~= before),
        "loaded=" .. tostring(genv.VANTA_HUB_LOADED),
    }
    report(table.concat(parts, " "))
end)

if not okRun then
    report(TAG .. " ok=false err=" .. tostring(errRun))
end
genv.VANTA_RELOAD_BUSY = nil

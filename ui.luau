--[[
    Vanta UI Library — Moondiety Edition
    Black-glass Moondiety-inspired interface for the Vanta Blox Fruits hub.

    Compatible surface (same as the previous library):
        Library:MakeWindow({ Title, SubTitle, SaveFolder })
        Window:NewMinimizer({ KeyCode }):CreateMobileMinimizer({ Image, BackgroundColor3 })
        Window:MakeTab({ Title, Icon })
        Window:SetUIScale(scale)
        Window:Notify({ Title, Content, Image, Duration })
        Window:Show() / Window:Hide() / Window:Toggle() / Window:Destroy()
        Tab:AddSection(title)
        Tab:AddParagraph(title, desc) -> handle:SetDesc(text) / SetTitle(text)
        Tab:AddToggle / AddButton / AddDropdown / AddSlider / AddTextBox

    Extras borrowed from Moondiety:
        themes + custom accent, active keybinds HUD with click-to-bind chips,
        global search (tabs + elements), FPS / ping / clock / Job ID chips,
        server details modal, profile modal, Discord invite modal,
        config save / load / delete + auto load, progress toasts, world blur.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local StatsService = nil
pcall(function()
    StatsService = game:GetService("Stats")
end)

local LocalPlayer = Players.LocalPlayer
local genv = (type(getgenv) == "function" and getgenv()) or {}

local function pickFn(name)
    local ok, fn = pcall(function()
        return rawget(genv, name)
    end)
    if ok and type(fn) == "function" then
        return fn
    end
    local g = rawget(_G, name)
    if type(g) == "function" then
        return g
    end
    return nil
end

local writefile = pickFn("writefile")
local readfile = pickFn("readfile")
local isfile = pickFn("isfile")
local delfile = pickFn("delfile")
local makefolder = pickFn("makefolder")
local isfolder = pickFn("isfolder")
local listfiles = pickFn("listfiles")
local setclipboardFn = pickFn("setclipboard")

local DISCORD_INVITE = "https://discord.gg/vez9CuaPGN"
local WIN_W, WIN_H = 860, 590
local TOPBAR_H = 66
local SIDEBAR_W = 214
local FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SMOOTH = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- ============================================================================
-- Fonts (Montserrat, like Moondiety; Gotham fallback)
-- ============================================================================

local W_REG = Enum.FontWeight.Regular
local W_MED = Enum.FontWeight.Medium
local W_SEMI = Enum.FontWeight.SemiBold
local W_BOLD = Enum.FontWeight.Bold

local FontCache = {}
local function getFont(weight)
    weight = weight or W_MED
    local key = tostring(weight)
    local cached = FontCache[key]
    if cached then
        return cached
    end
    local resolved
    pcall(function()
        resolved = Font.new("rbxasset://fonts/families/Montserrat.json", weight)
    end)
    if not resolved then
        local map = {
            [Enum.FontWeight.Regular] = Enum.Font.Gotham,
            [Enum.FontWeight.Medium] = Enum.Font.GothamMedium,
            [Enum.FontWeight.SemiBold] = Enum.Font.GothamBold,
            [Enum.FontWeight.Bold] = Enum.Font.GothamBold,
        }
        pcall(function()
            resolved = Font.fromEnum(map[weight] or Enum.Font.Gotham)
        end)
        if not resolved then
            resolved = Font.fromEnum(Enum.Font.Gotham)
        end
    end
    FontCache[key] = resolved
    return resolved
end

local function applyFont(inst, weight)
    pcall(function()
        inst.FontFace = getFont(weight)
    end)
end

-- ============================================================================
-- Themes (Moondiety palette family)
-- ============================================================================

local White = Color3.fromRGB(255, 255, 255)
local Black = Color3.fromRGB(0, 0, 0)

local function makeTheme(name, label, p)
    return {
        Name = name,
        Label = label,
        Bg = p.bg,
        Bg2 = p.bg2 or p.bg,
        Sidebar = p.sidebar or p.bg2 or p.bg,
        Surface = p.surface,
        Surface2 = p.surface2,
        Elevated = p.elevated or p.surface2,
        Stroke = p.stroke,
        StrokeSoft = p.strokeSoft or p.stroke,
        Accent = p.accent,
        AccentBright = p.accent2 or p.accent,
        AccentDark = p.accentDark or p.accent,
        Text = p.text or Color3.fromRGB(240, 242, 248),
        TextDim = p.textDim or Color3.fromRGB(170, 175, 194),
        TextMuted = p.textMuted or Color3.fromRGB(118, 123, 142),
        TrackOff = p.track or p.surface2,
        Knob = p.knob or p.accent2 or p.accent,
        Success = p.success or Color3.fromRGB(52, 211, 153),
        Danger = p.danger or Color3.fromRGB(248, 113, 113),
        White = White,
        Black = Black,
        OnAccent = p.onAccent or White,
        Shadow = p.shadow or Black,
    }
end

local ThemeList = {
    -- Default: Vanta maroon / crimson (matches the Moondiety-style reference).
    makeTheme("Vanta", "Vanta", {
        bg = Color3.fromRGB(40, 11, 16), bg2 = Color3.fromRGB(26, 8, 11), sidebar = Color3.fromRGB(34, 10, 14),
        surface = Color3.fromRGB(64, 24, 31), surface2 = Color3.fromRGB(82, 32, 40), elevated = Color3.fromRGB(98, 40, 48),
        stroke = Color3.fromRGB(128, 57, 66), strokeSoft = Color3.fromRGB(88, 37, 45),
        accent = Color3.fromRGB(228, 56, 52), accent2 = Color3.fromRGB(250, 116, 104), accentDark = Color3.fromRGB(158, 30, 35),
        track = Color3.fromRGB(42, 15, 20), knob = Color3.fromRGB(255, 247, 247),
        text = Color3.fromRGB(252, 245, 246), textDim = Color3.fromRGB(224, 184, 187), textMuted = Color3.fromRGB(168, 120, 125),
        success = Color3.fromRGB(48, 168, 118),
    }),
    -- Older default theme, kept as a selectable palette. Renamed so a saved
    -- settings file from before the restyle ("Nebula") falls back to Vanta.
    makeTheme("Nebula Classic", "Nebula Classic", {
        bg = Color3.fromRGB(17, 18, 25), bg2 = Color3.fromRGB(13, 14, 20), sidebar = Color3.fromRGB(15, 16, 23),
        surface = Color3.fromRGB(24, 25, 33), surface2 = Color3.fromRGB(31, 32, 43), elevated = Color3.fromRGB(38, 40, 53),
        stroke = Color3.fromRGB(50, 53, 69), strokeSoft = Color3.fromRGB(37, 39, 52),
        accent = Color3.fromRGB(168, 85, 247), accent2 = Color3.fromRGB(196, 140, 253), accentDark = Color3.fromRGB(104, 38, 166),
        track = Color3.fromRGB(44, 45, 60), knob = Color3.fromRGB(226, 228, 240),
    }),
    makeTheme("Eclipse", "Eclipse", {
        bg = Color3.fromRGB(20, 21, 26), bg2 = Color3.fromRGB(15, 16, 20), sidebar = Color3.fromRGB(17, 18, 22),
        surface = Color3.fromRGB(27, 28, 33), surface2 = Color3.fromRGB(36, 38, 48), elevated = Color3.fromRGB(44, 46, 58),
        stroke = Color3.fromRGB(54, 56, 68), strokeSoft = Color3.fromRGB(40, 42, 54),
        accent = Color3.fromRGB(146, 149, 165), accent2 = Color3.fromRGB(208, 211, 224), accentDark = Color3.fromRGB(92, 94, 106),
        track = Color3.fromRGB(36, 37, 45), knob = Color3.fromRGB(232, 234, 242), onAccent = Color3.fromRGB(18, 19, 24),
    }),
    makeTheme("Crimson", "Crimson", {
        bg = Color3.fromRGB(26, 13, 17), bg2 = Color3.fromRGB(18, 9, 12), sidebar = Color3.fromRGB(21, 11, 14),
        surface = Color3.fromRGB(36, 20, 25), surface2 = Color3.fromRGB(47, 25, 31), elevated = Color3.fromRGB(59, 31, 39),
        stroke = Color3.fromRGB(78, 40, 49), strokeSoft = Color3.fromRGB(52, 28, 35),
        accent = Color3.fromRGB(239, 68, 68), accent2 = Color3.fromRGB(252, 136, 136), accentDark = Color3.fromRGB(153, 27, 27),
        track = Color3.fromRGB(46, 24, 30), knob = Color3.fromRGB(255, 205, 205),
    }),
    makeTheme("Celestial", "Celestial", {
        bg = Color3.fromRGB(14, 20, 44), bg2 = Color3.fromRGB(10, 14, 32), sidebar = Color3.fromRGB(12, 17, 38),
        surface = Color3.fromRGB(22, 30, 64), surface2 = Color3.fromRGB(30, 40, 84), elevated = Color3.fromRGB(39, 51, 106),
        stroke = Color3.fromRGB(54, 70, 132), strokeSoft = Color3.fromRGB(35, 47, 94),
        accent = Color3.fromRGB(59, 130, 246), accent2 = Color3.fromRGB(130, 184, 255), accentDark = Color3.fromRGB(29, 78, 216),
        track = Color3.fromRGB(30, 42, 88), knob = Color3.fromRGB(191, 219, 254),
    }),
    makeTheme("Aurora", "Aurora", {
        bg = Color3.fromRGB(10, 26, 20), bg2 = Color3.fromRGB(7, 19, 15), sidebar = Color3.fromRGB(9, 22, 17),
        surface = Color3.fromRGB(18, 40, 31), surface2 = Color3.fromRGB(23, 54, 42), elevated = Color3.fromRGB(31, 70, 55),
        stroke = Color3.fromRGB(40, 88, 69), strokeSoft = Color3.fromRGB(27, 62, 48),
        accent = Color3.fromRGB(16, 185, 129), accent2 = Color3.fromRGB(94, 234, 212), accentDark = Color3.fromRGB(4, 120, 87),
        track = Color3.fromRGB(24, 58, 45), knob = Color3.fromRGB(167, 243, 208),
    }),
    makeTheme("Solar", "Solar", {
        bg = Color3.fromRGB(28, 23, 10), bg2 = Color3.fromRGB(20, 17, 7), sidebar = Color3.fromRGB(23, 19, 8),
        surface = Color3.fromRGB(40, 33, 16), surface2 = Color3.fromRGB(53, 44, 22), elevated = Color3.fromRGB(67, 56, 29),
        stroke = Color3.fromRGB(90, 75, 40), strokeSoft = Color3.fromRGB(60, 50, 26),
        accent = Color3.fromRGB(234, 179, 8), accent2 = Color3.fromRGB(253, 224, 71), accentDark = Color3.fromRGB(161, 98, 7),
        track = Color3.fromRGB(52, 43, 20), knob = Color3.fromRGB(254, 240, 138), onAccent = Color3.fromRGB(25, 20, 6),
    }),
    makeTheme("Starlight", "Starlight", {
        bg = Color3.fromRGB(15, 16, 20), bg2 = Color3.fromRGB(10, 11, 14), sidebar = Color3.fromRGB(13, 14, 17),
        surface = Color3.fromRGB(27, 28, 35), surface2 = Color3.fromRGB(35, 37, 46), elevated = Color3.fromRGB(45, 47, 58),
        stroke = Color3.fromRGB(64, 67, 82), strokeSoft = Color3.fromRGB(44, 46, 58),
        accent = Color3.fromRGB(148, 163, 184), accent2 = Color3.fromRGB(226, 232, 240), accentDark = Color3.fromRGB(100, 116, 139),
        track = Color3.fromRGB(38, 40, 50), knob = Color3.fromRGB(248, 250, 252), onAccent = Color3.fromRGB(20, 22, 28),
    }),
    makeTheme("Cyberpunk", "Cyberpunk", {
        bg = Color3.fromRGB(10, 19, 25), bg2 = Color3.fromRGB(7, 14, 18), sidebar = Color3.fromRGB(9, 16, 21),
        surface = Color3.fromRGB(18, 32, 40), surface2 = Color3.fromRGB(24, 43, 53), elevated = Color3.fromRGB(32, 57, 69),
        stroke = Color3.fromRGB(46, 78, 92), strokeSoft = Color3.fromRGB(29, 54, 65),
        accent = Color3.fromRGB(6, 182, 212), accent2 = Color3.fromRGB(103, 232, 249), accentDark = Color3.fromRGB(14, 116, 144),
        track = Color3.fromRGB(22, 44, 54), knob = Color3.fromRGB(207, 250, 254), onAccent = Color3.fromRGB(6, 20, 26),
    }),
    makeTheme("Abyss", "Abyss", {
        bg = Color3.fromRGB(11, 13, 24), bg2 = Color3.fromRGB(8, 9, 17), sidebar = Color3.fromRGB(10, 12, 21),
        surface = Color3.fromRGB(20, 23, 42), surface2 = Color3.fromRGB(27, 31, 57), elevated = Color3.fromRGB(36, 42, 75),
        stroke = Color3.fromRGB(50, 57, 97), strokeSoft = Color3.fromRGB(32, 37, 66),
        accent = Color3.fromRGB(99, 102, 241), accent2 = Color3.fromRGB(165, 180, 252), accentDark = Color3.fromRGB(67, 56, 202),
        track = Color3.fromRGB(30, 34, 62), knob = Color3.fromRGB(224, 231, 255),
    }),
}

local Theme = {}
local ThemeName = ThemeList[1].Name
local CurrentThemeIndex = 1
local ActiveCustomAccent = nil

local RoleField = {
    bg = "Bg", bg2 = "Bg2", sidebar = "Sidebar", surface = "Surface", surface2 = "Surface2",
    elevated = "Elevated", stroke = "Stroke", strokeSoft = "StrokeSoft", accent = "Accent",
    accent2 = "AccentBright", accentDark = "AccentDark", text = "Text", textDim = "TextDim",
    textMuted = "TextMuted", white = "White", black = "Black", track = "TrackOff",
    knob = "Knob", success = "Success", danger = "Danger", onAccent = "OnAccent", shadow = "Shadow",
}

local function roleColor(role)
    local field = RoleField[role]
    if field then
        return Theme[field]
    end
    return nil
end

-- Forward declarations (assigned further down)
local Library, Window, Tab
local applyTheme
local applyWindowBlur
local openThemePopup, openServerModal, openConfigModal, openProfileModal, openDiscordModal
local closeModal

-- ============================================================================
-- Small helpers
-- ============================================================================

local function new(className, props, parent)
    local inst = Instance.new(className)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                inst[k] = v
            end
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function corner(inst, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, inst)
end

local function bgRole(inst, role)
    inst:SetAttribute("VBg", role)
    local c = roleColor(role)
    if c then
        inst.BackgroundColor3 = c
    end
    return inst
end

local function fgRole(inst, role)
    inst:SetAttribute("VFg", role)
    local c = roleColor(role)
    if c then
        if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
            inst.ImageColor3 = c
        else
            inst.TextColor3 = c
        end
    end
    return inst
end

local function addStroke(parent, role, thickness, transparency)
    local s = new("UIStroke", {
        Color = roleColor(role) or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
    s:SetAttribute("VStroke", role)
    return s
end

local function paintGradient(g)
    local a = roleColor(g:GetAttribute("VGradA")) or Theme.Accent
    local b = roleColor(g:GetAttribute("VGradB")) or Theme.AccentDark
    local m = g:GetAttribute("VGradM")
    if m then
        local mc = roleColor(m) or Theme.White
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, a),
            ColorSequenceKeypoint.new(0.5, mc),
            ColorSequenceKeypoint.new(1, b),
        })
    else
        g.Color = ColorSequence.new(a, b)
    end
end

local function addGradient(inst, roleA, roleB, rotation, roleMid)
    local g = new("UIGradient", { Rotation = rotation or 0 }, inst)
    g:SetAttribute("VGradA", roleA)
    g:SetAttribute("VGradB", roleB)
    if roleMid then
        g:SetAttribute("VGradM", roleMid)
    end
    paintGradient(g)
    return g
end

local function addGlowLine(parent, widthScale)
    local glow = new("Frame", {
        Name = "GlowLine",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(widthScale or 0.6, 0, 0, 2),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 105,
    }, parent)
    bgRole(glow, "accent")
    addGradient(glow, "accent", "accent", 0, "white")
    local g = glow:FindFirstChildOfClass("UIGradient")
    if g then
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.2),
            NumberSequenceKeypoint.new(1, 1),
        })
    end
    return glow
end

local function tween(inst, info, goal)
    local tw = TweenService:Create(inst, info or FAST, goal)
    tw:Play()
    return tw
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Vanta UI] callback error: " .. tostring(err))
    end
end

local function trim(str)
    return (string.gsub(tostring(str or ""), "^%s*(.-)%s*$", "%1"))
end

local function numText(n)
    if type(n) ~= "number" then
        return tostring(n)
    end
    if math.abs(n - math.floor(n + 0.5)) < 1e-6 then
        return tostring(math.floor(n + 0.5))
    end
    local s = string.format("%.2f", n)
    s = string.gsub(s, "0+$", "")
    s = string.gsub(s, "%.$", "")
    return s
end

local function formatCount(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s
    while true do
        local replaced
        out, replaced = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
        if replaced == 0 then
            break
        end
    end
    return out
end

local function formatUptime(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function hexToColor(hex)
    if type(hex) ~= "string" then
        return nil
    end
    hex = string.gsub(hex, "#", "")
    hex = trim(hex)
    if #hex == 3 then
        hex = string.sub(hex, 1, 1) .. string.sub(hex, 1, 1) .. string.sub(hex, 2, 2) .. string.sub(hex, 2, 2) .. string.sub(hex, 3, 3) .. string.sub(hex, 3, 3)
    end
    if #hex ~= 6 or string.find(hex, "[^%x]") then
        return nil
    end
    local r = tonumber(string.sub(hex, 1, 2), 16) / 255
    local g = tonumber(string.sub(hex, 3, 4), 16) / 255
    local b = tonumber(string.sub(hex, 5, 6), 16) / 255
    return Color3.new(r, g, b)
end

local function colorToHex(c)
    if typeof(c) ~= "Color3" then
        return nil
    end
    return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function viewportSize()
    local cam = workspace.CurrentCamera
    return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
end

local KEY_SHORT = {
    LeftControl = "LCTRL", RightControl = "RCTRL", LeftShift = "LSHIFT", RightShift = "RSHIFT",
    LeftAlt = "LALT", RightAlt = "RALT", Backspace = "BKSP", Return = "ENTER", Escape = "ESC",
    MouseButton1 = "MB1", MouseButton2 = "MB2", MouseButton3 = "MB3", Insert = "INS", Delete = "DEL",
    PageUp = "PGUP", PageDown = "PGDN", Home = "HOME", End = "END", CapsLock = "CAPS", Space = "SPACE",
}

local function keyText(key)
    if not key then
        return "—"
    end
    local n = key.Name
    return KEY_SHORT[n] or string.upper(n)
end

local function serialiseKey(key)
    if typeof(key) ~= "EnumItem" then
        return nil
    end
    return key.EnumType.Name .. ":" .. key.Name
end

local function deserialiseKey(text)
    if type(text) ~= "string" then
        return nil
    end
    local et, nm = string.match(text, "^([^:]+):(.+)$")
    if not et or not nm then
        return nil
    end
    local ok, item = pcall(function()
        return Enum[et][nm]
    end)
    if ok and typeof(item) == "EnumItem" then
        return item
    end
    return nil
end

local function mkText(props, parent, weight)
    local lbl = new("TextLabel", props, parent)
    applyFont(lbl, weight or W_MED)
    return lbl
end

-- Draws a small chevron from two bars so it never relies on font glyph coverage.
local function makeChevron(parent, color, width, height, thickness, downward, zIndex)
    local w = width or 10
    local h = height or 10
    local t = thickness or 2
    local z = zIndex or 9
    local wrap = new("Frame", {
        Name = "Chevron",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(0, w, 0, h),
        ZIndex = z,
    }, parent)
    local function bar(xOff, yOff, barH, rot)
        local b = new("Frame", {
            Name = "Bar",
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, xOff, 0.5, yOff),
            Size = UDim2.new(0, t, 0, barH),
            Rotation = rot,
            ZIndex = z + 1,
        }, wrap)
        corner(b, 1)
        return b
    end
    if downward then
        local half = math.max(3, h - 4)
        bar(-t, 0, half, -45)
        bar(t, 0, half, 45)
    else
        local half = math.max(3, h - 4)
        bar(0, -t, half, -45)
        bar(0, t, half, 45)
    end
    return wrap
end

local function getGuiParent()
    local ok, hui = pcall(function()
        if type(gethui) == "function" then
            return gethui()
        end
        return nil
    end)
    if ok and hui then
        return hui
    end
    local ok2, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok2 and coreGui then
        return coreGui
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(target, handle)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    local function clickedButton(inputTarget)
        if not inputTarget or inputTarget == handle then
            return false
        end
        local node = inputTarget
        while node and node ~= handle do
            if node:IsA("GuiButton") then
                return true
            end
            node = node.Parent
        end
        return false
    end

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if clickedButton(input.Target) then
                return
            end
            dragging = true
            dragStart = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end
        if target and target.Parent and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ============================================================================
-- Icons (same asset pack the hub loader already uses)
-- ============================================================================

local BuiltinIcons = {
    info = 10723415903, waves = 10747376931, tent = 10734981750, locate = 10723434557,
    settings = 10734950309, settings2 = 10734950020, swords = 10734975692, fish = 127664059821666,
    map = 10734886202, shield = 10734951847, skull = 10734962068, compass = 10709811445,
    package = 10734909540, gift = 10723396402, crown = 10709818626, flame = 10723376114,
    search = 10734943674, x = 10747384394, minus = 10734896206, circle = 10709798174,
    palette = 10734910430,
}

local IconMap = nil
local function loadIconMap()
    if IconMap then
        return IconMap
    end
    IconMap = {}
    for k, v in pairs(BuiltinIcons) do
        IconMap[k] = v
    end
    local host = (getgenv and getgenv().VANTA_HOST) or "https://raw.githubusercontent.com/Dekrypte0/redz-hub/refs/heads/main/"
    local nonce = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))
    local urls = { host .. "Icons.lua?v=" .. nonce, host .. "Utils/Icons.lua?v=" .. nonce }
    for _, url in ipairs(urls) do
        local loaded = false
        pcall(function()
            local src = game:HttpGet(url)
            if type(src) == "string" and #src > 0 then
                local chunk = loadstring(src)
                if type(chunk) == "function" then
                    local ok, tbl = pcall(chunk)
                    if ok and type(tbl) == "table" then
                        for k, v in pairs(tbl) do
                            if type(v) == "number" then
                                IconMap[k] = v
                            end
                        end
                        loaded = true
                    end
                end
            end
        end)
        if loaded then
            break
        end
    end
    return IconMap
end

local function resolveIcon(icon)
    if type(icon) == "number" then
        return "rbxassetid://" .. tostring(icon)
    end
    if type(icon) ~= "string" or icon == "" then
        return nil
    end
    if string.sub(icon, 1, 13) == "rbxassetid://" or string.sub(icon, 1, 12) == "rbxasset://" then
        return icon
    end
    local map = loadIconMap()
    local lower = string.lower(icon)
    local id = BuiltinIcons[lower] or map[icon] or map[lower] or map[string.gsub(lower, " ", "")]
    if id then
        return "rbxassetid://" .. tostring(id)
    end
    return nil
end

-- ============================================================================
-- Theme engine
-- ============================================================================

local Windows = {}
local GlobalThemeRoots = setmetatable({}, { __mode = "k" })

local function repaintTree(root)
    local function handle(d)
        local b = d:GetAttribute("VBg")
        if b then
            local c = roleColor(b)
            if c and d:IsA("GuiObject") then
                d.BackgroundColor3 = c
            end
        end
        local f = d:GetAttribute("VFg")
        if f then
            local c = roleColor(f)
            if c then
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    d.TextColor3 = c
                elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
                    d.ImageColor3 = c
                end
            end
        end
        local s = d:GetAttribute("VStroke")
        if s and d:IsA("UIStroke") then
            local c = roleColor(s)
            if c then
                d.Color = c
            end
        end
        local sc = d:GetAttribute("VScroll")
        if sc and d:IsA("ScrollingFrame") then
            local c = roleColor(sc)
            if c then
                d.ScrollBarImageColor3 = c
            end
        end
        if d:IsA("UIGradient") and d:GetAttribute("VGradA") then
            paintGradient(d)
        end
    end
    handle(root)
    for _, d in ipairs(root:GetDescendants()) do
        handle(d)
    end
end

local function findThemeIndex(nameOrIndex)
    if type(nameOrIndex) == "number" then
        return math.clamp(nameOrIndex, 1, #ThemeList)
    end
    if type(nameOrIndex) == "string" then
        local lname = string.lower(nameOrIndex)
        for i, t in ipairs(ThemeList) do
            if string.lower(t.Name) == lname or string.lower(t.Label or "") == lname then
                return i
            end
        end
    end
    return CurrentThemeIndex
end

applyTheme = function(nameOrIndex, customAccent)
    local idx = findThemeIndex(nameOrIndex) or 1
    CurrentThemeIndex = idx
    if customAccent == false then
        ActiveCustomAccent = nil
    elseif customAccent ~= nil then
        ActiveCustomAccent = customAccent
    end
    local def = ThemeList[idx]
    for k, v in pairs(def) do
        -- Luau reports Color3 as userdata to type(); typeof() is "Color3".
        if typeof(v) == "Color3" or type(v) == "string" then
            Theme[k] = v
        end
    end
    if ActiveCustomAccent then
        Theme.Accent = ActiveCustomAccent
        Theme.AccentBright = ActiveCustomAccent:lerp(Theme.White, 0.35)
        Theme.AccentDark = ActiveCustomAccent:lerp(Theme.Black, 0.35)
    end
    ThemeName = def.Name
    if Library then
        Library.ThemeName = ThemeName
        Library.ThemeIndex = idx
    end
    for _, win in ipairs(Windows) do
        if not win._destroyed then
            if win._screenGui then
                repaintTree(win._screenGui)
            end
            if win._overlayGui then
                repaintTree(win._overlayGui)
            end
            for _, fn in ipairs(win._themeHooks) do
                pcall(fn)
            end
        end
    end
    for root in pairs(GlobalThemeRoots) do
        if root.Parent then
            repaintTree(root)
        end
    end
end

-- Seed Theme.* with the default palette before any UI is built. Without this
-- the first gradient/stroke would read nil colors while constructing the
-- window.
applyTheme(ThemeList[1].Name, false)

-- ============================================================================
-- Notifications (Moondiety-style glass toasts with progress bar)
-- ============================================================================

local NotifyGui = nil
local ToastList = {}
local TOAST_W = 330

local function getNotifyGui()
    if NotifyGui and NotifyGui.Parent then
        return NotifyGui
    end
    NotifyGui = new("ScreenGui", {
        Name = "VantaNotify",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 1000000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, getGuiParent())
    GlobalThemeRoots[NotifyGui] = true
    return NotifyGui
end

local function restackToasts()
    local y = 18
    for _, item in ipairs(ToastList) do
        if item.frame and item.frame.Parent and not item.closing then
            tween(item.frame, FADE, { Position = UDim2.new(1, -18, 0, y) })
            y = y + item.h + 8
        end
    end
end

local function dismissToast(item)
    if item.closing then
        return
    end
    item.closing = true
    local idx = table.find(ToastList, item)
    if idx then
        table.remove(ToastList, idx)
    end
    restackToasts()
    if item.frame and item.frame.Parent then
        if item.progress then
            item.progress.Size = UDim2.new(0, 0, 0, 2)
        end
        local frame = item.frame
        tween(frame, FADE, { Position = UDim2.new(1, TOAST_W + 30, 0, frame.Position.Y.Offset) })
        task.delay(0.24, function()
            if frame then
                frame:Destroy()
            end
        end)
    end
end

local function showNotify(config)
    config = type(config) == "table" and config or {}
    local gui = getNotifyGui()
    local title = tostring(config.Title or "Vanta")
    local content = tostring(config.Content or "")
    local duration = tonumber(config.Duration) or 5
    if duration < 0.6 then
        duration = 0.6
    end
    local hasContent = content ~= ""
    local H = hasContent and 74 or 54

    if #ToastList >= 5 then
        dismissToast(ToastList[1])
    end

    local frame = new("Frame", {
        Name = "Toast",
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, TOAST_W + 30, 0, 18),
        Size = UDim2.new(0, TOAST_W, 0, H),
        ClipsDescendants = true,
        ZIndex = 5,
    }, gui)
    bgRole(frame, "bg")
    corner(frame, 12)
    addStroke(frame, "strokeSoft", 1, 0.1)

    local rail = new("Frame", {
        Name = "Rail",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 12),
        Size = UDim2.new(0, 3, 1, -24),
        ZIndex = 7,
    }, frame)
    corner(rail, 2)
    bgRole(rail, "accent")
    addGradient(rail, "accent2", "accent", 90)

    local iconId = resolveIcon(config.Image)
    local iconBox = new("Frame", {
        Name = "IconBox",
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 0.5, -16),
        Size = UDim2.new(0, 32, 0, 32),
        ZIndex = 6,
    }, frame)
    corner(iconBox, 9)
    bgRole(iconBox, "surface2")
    addStroke(iconBox, "strokeSoft", 1, 0.3)
    if iconId then
        local img = new("ImageLabel", {
            Name = "Icon",
            BackgroundTransparency = 1,
            Image = iconId,
            Position = UDim2.new(0, 8, 0, 8),
            Size = UDim2.new(0, 16, 0, 16),
            ZIndex = 7,
        }, iconBox)
        fgRole(img, "accent2")
    else
        local gl = mkText({
            Name = "Glyph",
            BackgroundTransparency = 1,
            Text = "V",
            TextSize = 15,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 7,
        }, iconBox, W_BOLD)
        fgRole(gl, "accent2")
    end

    local tx = 58
    local titleLbl = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = title,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, tx, 0, 12),
        Size = UDim2.new(1, -(tx + 16), 0, 18),
        ZIndex = 6,
    }, frame, W_BOLD)
    fgRole(titleLbl, "text")
    if hasContent then
        local contentLbl = mkText({
            Name = "Content",
            BackgroundTransparency = 1,
            Text = content,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            Position = UDim2.new(0, tx, 0, 31),
            Size = UDim2.new(1, -(tx + 16), 0, 30),
            ZIndex = 6,
        }, frame, W_REG)
        fgRole(contentLbl, "textDim")
    end

    local progress = new("Frame", {
        Name = "Progress",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 8,
    }, frame)
    bgRole(progress, "accent")
    addGradient(progress, "accent2", "accent", 0)

    local item = { frame = frame, h = H, closing = false, progress = progress }
    table.insert(ToastList, item)
    table.sort(ToastList, function(a, b)
        return (a.frame and a.frame.LayoutOrder or 0) < (b.frame and b.frame.LayoutOrder or 0)
    end)
    local y = 18
    for _, other in ipairs(ToastList) do
        if other ~= item and other.frame then
            y = y + other.h + 8
        end
    end
    frame.Position = UDim2.new(1, -18, 0, y)
    tween(frame, SMOOTH, { Position = UDim2.new(1, -18, 0, y) })

    tween(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), { Size = UDim2.new(0, 0, 0, 2) })

    local click = new("TextButton", {
        Name = "Dismiss",
        BackgroundTransparency = 1,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 10,
    }, frame)
    click.Activated:Connect(function()
        dismissToast(item)
    end)

    task.delay(duration, function()
        dismissToast(item)
    end)
end


-- ============================================================================
-- Library / Window shell
-- ============================================================================

Library = {
    _elements = {},
    _windows = {},
    _connections = {},
    _flags = {},
    _lastActivity = os.clock(),
}
Library.Theme = Theme

Window = {}
Window.__index = Window
Tab = {}
Tab.__index = Tab

local refreshKeybindHud
local setElementKeybind

local function closeWindowPopup(win)
    if win and win._popupCloser then
        local closer = win._popupCloser
        win._popupCloser = nil
        pcall(closer)
    end
end

local function makeMiniButton(parent, name, iconName, glyph, order)
    local btn = new("TextButton", {
        Name = name,
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Size = UDim2.new(0, 30, 0, 30),
        LayoutOrder = order or 1,
        ZIndex = 6,
    }, parent)
    corner(btn, 15)
    bgRole(btn, "surface")
    addStroke(btn, "strokeSoft", 1, 0.3)
    local iconUrl = iconName and resolveIcon(iconName) or nil
    local glyphInst = nil
    local iconInst = nil
    if iconUrl then
        iconInst = new("ImageLabel", {
            Name = "Icon",
            BackgroundTransparency = 1,
            Image = iconUrl,
            ImageColor3 = Theme.TextDim,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, 15, 0, 15),
            ZIndex = 7,
        }, btn)
    else
        glyphInst = mkText({
            Name = "Glyph",
            BackgroundTransparency = 1,
            Text = glyph or "?",
            TextSize = 14,
            TextColor3 = Theme.TextDim,
            Size = UDim2.new(1, 0, 1, -1),
            ZIndex = 7,
        }, btn, W_BOLD)
    end
    btn.MouseEnter:Connect(function()
        tween(btn, FAST, { BackgroundColor3 = Theme.Elevated })
        if glyphInst then
            glyphInst.TextColor3 = Theme.Text
        end
        if iconInst then
            iconInst.ImageColor3 = Theme.Text
        end
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, FAST, { BackgroundColor3 = Theme.Surface })
        if glyphInst then
            glyphInst.TextColor3 = Theme.TextDim
        end
        if iconInst then
            iconInst.ImageColor3 = Theme.TextDim
        end
    end)
    return btn
end

local function makeChip(parent, text, order)
    local chip = new("TextButton", {
        Name = "Chip",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = text or "",
        FontFace = getFont(W_SEMIBOLD),
        TextColor3 = Theme.TextDim,
        TextSize = 10,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 0, 24),
        LayoutOrder = order or 1,
        ZIndex = 6,
    }, parent)
    corner(chip, 7)
    bgRole(chip, "surface")
    fgRole(chip, "textDim")
    addStroke(chip, "strokeSoft", 1, 0.35)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 9),
        PaddingRight = UDim.new(0, 9),
        PaddingTop = UDim.new(0, 0),
        PaddingBottom = UDim.new(0, 0),
    }, chip)
    return chip
end

function Library:MakeWindow(config)
    config = type(config) == "table" and config or {}
    local title = tostring(config.Title or "Vanta")
    local subtitle = trim(config.SubTitle or "")
    if subtitle == "" then
        subtitle = "Blox Fruits"
    end
    local saveFolder = tostring(config.SaveFolder or "oknaiget.json")

    local parent = getGuiParent()
    local screenGui = new("ScreenGui", {
        Name = "VantaUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 999990,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)
    local overlayGui = new("ScreenGui", {
        Name = "VantaUIOverlay",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 999995,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)

    local root = new("Frame", {
        Name = "VantaWindow",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, WIN_W, 0, WIN_H),
        ClipsDescendants = false,
        ZIndex = 2,
    }, screenGui)
    local uiScale = new("UIScale", { Scale = 1 }, root)

    local shadow = new("ImageLabel", {
        Name = "Shadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, 48, 1, 48),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = "rbxassetid://17290899982",
        ImageColor3 = Black,
        ImageTransparency = 0.25,
        ZIndex = 1,
    }, root)

    local container = new("Frame", {
        Name = "Container",
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 2,
    }, root)
    corner(container, 20)
    bgRole(container, "bg")
    -- Flat maroon base: UIGradient renders dark colors crushed to near-black in
    -- the client, so large background panels stay flat and let cards carry depth.
    local containerStroke = addStroke(container, "stroke", 1, 0.45)
    containerStroke:SetAttribute("VStroke", "strokeSoft")
    local glowLine = addGlowLine(container, 0.7)

    container.MouseEnter:Connect(function()
        tween(containerStroke, FADE, { Color = Theme.Accent, Transparency = 0.05 })
        tween(glowLine, FADE, { BackgroundTransparency = 0.25 })
    end)
    container.MouseLeave:Connect(function()
        tween(containerStroke, FADE, { Color = Theme.Stroke, Transparency = 0.45 })
        tween(glowLine, FADE, { BackgroundTransparency = 0.5 })
    end)

    -- Top bar -------------------------------------------------------------
    local topbar = new("Frame", {
        Name = "TopBar",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, TOPBAR_H),
        ZIndex = 5,
        Active = true,
    }, container)

    local logo = new("TextButton", {
        Name = "HeaderLogo",
        BackgroundColor3 = Theme.Accent,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 22, 0.5, 0),
        Size = UDim2.new(0, 32, 0, 32),
        ZIndex = 7,
    }, topbar)
    corner(logo, 10)
    bgRole(logo, "accent")
    addGradient(logo, "accent2", "accentDark", 45)
    addStroke(logo, "accent2", 1, 0.55)
    local logoIconUrl = resolveIcon("flame")
    if logoIconUrl then
        new("ImageLabel", {
            Name = "Glyph",
            BackgroundTransparency = 1,
            Image = logoIconUrl,
            ImageColor3 = Theme.White,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, 19, 0, 19),
            ZIndex = 8,
        }, logo)
    else
        mkText({
            Name = "Glyph",
            BackgroundTransparency = 1,
            Text = "V",
            TextSize = 17,
            TextColor3 = Theme.White,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 8,
        }, logo, W_BOLD)
    end

    local wobbling = false
    local function playLogoWobble()
        if wobbling then
            return
        end
        wobbling = true
        task.spawn(function()
            local steps = {
                { 0.07, -16, 38 },
                { 0.08, 14, 36 },
                { 0.07, -8, 35 },
                { 0.06, 5, 34 },
            }
            for _, s in ipairs(steps) do
                if not logo.Parent then
                    wobbling = false
                    return
                end
                local tw = TweenService:Create(logo, TweenInfo.new(s[1], Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                    Rotation = s[2],
                    Size = UDim2.new(0, s[3], 0, s[3]),
                })
                tw:Play()
                tw.Completed:Wait()
            end
            if logo.Parent then
                local tw = TweenService:Create(logo, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    Rotation = 0,
                    Size = UDim2.new(0, 32, 0, 32),
                })
                tw:Play()
                tw.Completed:Wait()
            end
            wobbling = false
        end)
    end
    logo.MouseEnter:Connect(playLogoWobble)
    logo.Activated:Connect(playLogoWobble)

    local titleLabel = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = title,
        TextSize = 18,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 64, 0, 11),
        Size = UDim2.new(0, 360, 0, 24),
        ZIndex = 6,
    }, topbar, W_BOLD)
    fgRole(titleLabel, "text")

    local subtitleLabel = mkText({
        Name = "SubTitle",
        BackgroundTransparency = 1,
        Text = string.upper(subtitle),
        TextSize = 10,
        TextColor3 = Theme.AccentBright,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 65, 0, 36),
        Size = UDim2.new(0, 360, 0, 14),
        ZIndex = 6,
    }, topbar, W_SEMIBOLD)
    fgRole(subtitleLabel, "accent2")

    -- Top-right controls (round icon buttons, like the reference header)
    local controls = new("Frame", {
        Name = "Controls",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.new(0, 138, 0, 30),
        ZIndex = 6,
    }, topbar)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, controls)

    local searchBtn = makeMiniButton(controls, "HeaderSearch", "search", "\u{2315}", 1)
    local paletteBtn = makeMiniButton(controls, "Palette", "palette", "T", 2)
    local minimizeBtn = makeMiniButton(controls, "Minimize", nil, "\u{2014}", 3)
    local minimizeGlyph = minimizeBtn:FindFirstChild("Glyph")
    local closeBtn = makeMiniButton(controls, "Close", "x", "\u{00D7}", 4)
    local closeGlyph = closeBtn:FindFirstChild("Glyph")

    -- Status chips
    local chips = new("Frame", {
        Name = "Chips",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -166, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 24),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 6,
    }, topbar)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, chips)

    local fpsChip = makeChip(chips, "60 FPS", 1)
    local pingChip = makeChip(chips, "-- ms", 2)
    local jobChip = makeChip(chips, "Server", 3)

    -- Thin crimson divider with a centred diamond marker.
    local topDivider = new("Frame", {
        Name = "TopDivider",
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, TOPBAR_H - 1),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 4,
    }, container)
    bgRole(topDivider, "accent")
    local topDividerGrad = addGradient(topDivider, "accentDark", "accentDark", 0, "accent")
    topDividerGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.3),
        NumberSequenceKeypoint.new(1, 1),
    })
    local topDiamond = new("Frame", {
        Name = "Diamond",
        BackgroundColor3 = Theme.AccentBright,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, TOPBAR_H - 1),
        Size = UDim2.new(0, 6, 0, 6),
        Rotation = 45,
        ZIndex = 5,
    }, container)
    bgRole(topDiamond, "accent2")

    -- Sidebar -------------------------------------------------------------
    local sidebar = new("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = Theme.Sidebar,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, TOPBAR_H),
        Size = UDim2.new(0, SIDEBAR_W, 1, -TOPBAR_H),
        ZIndex = 3,
    }, container)
    bgRole(sidebar, "sidebar")

    local sideDivider = new("Frame", {
        Name = "SideDivider",
        BackgroundColor3 = Theme.StrokeSoft,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Position = UDim2.new(0, SIDEBAR_W - 1, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
        ZIndex = 4,
    }, sidebar)
    bgRole(sideDivider, "strokeSoft")

    local searchWrap = new("Frame", {
        Name = "SearchBox",
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0, 10),
        Size = UDim2.new(0, SIDEBAR_W - 20, 0, 32),
        ZIndex = 5,
    }, sidebar)
    corner(searchWrap, 11)
    bgRole(searchWrap, "surface")
    addStroke(searchWrap, "strokeSoft", 1, 0.35)
    local searchIcon = new("ImageLabel", {
        Name = "SearchIcon",
        BackgroundTransparency = 1,
        Image = resolveIcon("search") or "",
        ImageColor3 = Theme.TextMuted,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 9, 0.5, 0),
        Size = UDim2.new(0, 13, 0, 13),
        ZIndex = 6,
    }, searchWrap)
    local searchBox = new("TextBox", {
        Name = "Search",
        BackgroundTransparency = 1,
        FontFace = getFont(W_MED),
        Text = "",
        PlaceholderText = "Search features...",
        PlaceholderColor3 = Theme.TextMuted,
        TextColor3 = Theme.Text,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Position = UDim2.new(0, 28, 0, 0),
        Size = UDim2.new(1, -36, 1, 0),
        ZIndex = 6,
    }, searchWrap)

    local tabList = new("ScrollingFrame", {
        Name = "TabList",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 50),
        Size = UDim2.new(0, SIDEBAR_W, 1, -158),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.2,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ZIndex = 5,
    }, sidebar)
    tabList:SetAttribute("VScroll", "accent")
    local tabLayout = new("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
    }, tabList)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 10),
    }, tabList)
    tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tabList.CanvasSize = UDim2.new(0, 0, 0, 0)
    end)

    local noTabsLabel = mkText({
        Name = "NoTabs",
        BackgroundTransparency = 1,
        Text = "No matching features",
        TextSize = 11,
        TextColor3 = Theme.TextMuted,
        Position = UDim2.new(0, 0, 0, 86),
        Size = UDim2.new(1, 0, 0, 20),
        Visible = false,
        ZIndex = 6,
    }, sidebar, W_MED)

    -- Sidebar footer: config + discord buttons, user card
    local sideBtnW = math.floor((SIDEBAR_W - 20 - 6) / 2)
    local configBtn = new("TextButton", {
        Name = "ConfigsButton",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "Configs",
        FontFace = getFont(W_SEMIBOLD),
        TextColor3 = Theme.TextDim,
        TextSize = 11,
        Position = UDim2.new(0, 10, 1, -108),
        Size = UDim2.new(0, sideBtnW, 0, 28),
        ZIndex = 6,
    }, sidebar)
    corner(configBtn, 8)
    bgRole(configBtn, "surface")
    fgRole(configBtn, "textDim")
    addStroke(configBtn, "strokeSoft", 1, 0.35)

    local discordBtn = new("TextButton", {
        Name = "DiscordButton",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "Discord",
        FontFace = getFont(W_SEMIBOLD),
        TextColor3 = Theme.TextDim,
        TextSize = 11,
        Position = UDim2.new(0, 10 + sideBtnW + 6, 1, -108),
        Size = UDim2.new(0, sideBtnW, 0, 28),
        ZIndex = 6,
    }, sidebar)
    corner(discordBtn, 8)
    bgRole(discordBtn, "surface")
    fgRole(discordBtn, "textDim")
    addStroke(discordBtn, "strokeSoft", 1, 0.35)

    for _, b in ipairs({ configBtn, discordBtn }) do
        b.MouseEnter:Connect(function()
            tween(b, FAST, { BackgroundColor3 = Theme.Surface2 })
            b.TextColor3 = Theme.Text
        end)
        b.MouseLeave:Connect(function()
            tween(b, FAST, { BackgroundColor3 = Theme.Surface })
            b.TextColor3 = Theme.TextDim
        end)
    end

    local userCard = new("TextButton", {
        Name = "UserCard",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Position = UDim2.new(0, 10, 1, -70),
        Size = UDim2.new(0, SIDEBAR_W - 20, 0, 56),
        ZIndex = 6,
    }, sidebar)
    corner(userCard, 10)
    bgRole(userCard, "surface")
    addStroke(userCard, "strokeSoft", 1, 0.35)

    local avatar = new("ImageLabel", {
        Name = "Avatar",
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 9, 0.5, 0),
        Size = UDim2.new(0, 36, 0, 36),
        ZIndex = 7,
    }, userCard)
    corner(avatar, 10)
    bgRole(avatar, "surface2")
    addStroke(avatar, "strokeSoft", 1, 0.2)

    local displayName = tostring(LocalPlayer.DisplayName or LocalPlayer.Name)
    local userName = "@" .. tostring(LocalPlayer.Name)
    local nameLbl = mkText({
        Name = "DisplayName",
        BackgroundTransparency = 1,
        Text = displayName,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 53, 0, 11),
        Size = UDim2.new(1, -62, 0, 16),
        ZIndex = 7,
    }, userCard, W_SEMIBOLD)
    fgRole(nameLbl, "text")
    local userLbl = mkText({
        Name = "UserName",
        BackgroundTransparency = 1,
        Text = userName,
        TextSize = 10,
        TextColor3 = Theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 53, 0, 28),
        Size = UDim2.new(1, -62, 0, 14),
        ZIndex = 7,
    }, userCard, W_MED)
    fgRole(userLbl, "textMuted")

    local statusDot = new("Frame", {
        Name = "StatusDot",
        BackgroundColor3 = Theme.Success,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.new(0, 7, 0, 7),
        ZIndex = 8,
    }, userCard)
    corner(statusDot, 4)
    bgRole(statusDot, "success")

    userCard.MouseEnter:Connect(function()
        tween(userCard, FAST, { BackgroundColor3 = Theme.Surface2 })
    end)
    userCard.MouseLeave:Connect(function()
        tween(userCard, FAST, { BackgroundColor3 = Theme.Surface })
    end)

    -- Content -------------------------------------------------------------
    local content = new("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, SIDEBAR_W, 0, TOPBAR_H),
        Size = UDim2.new(1, -SIDEBAR_W, 1, -TOPBAR_H),
        ZIndex = 3,
    }, container)

    local contentHeader = new("Frame", {
        Name = "ContentHeader",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 54),
        ZIndex = 4,
    }, content)

    local headerBar = new("Frame", {
        Name = "HeaderBar",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 16, 0, 27),
        Size = UDim2.new(0, 3, 0, 18),
        ZIndex = 5,
    }, contentHeader)
    corner(headerBar, 2)
    bgRole(headerBar, "accent")
    addGradient(headerBar, "accent2", "accentDark", 90, "accent")

    local headerIcon = new("ImageLabel", {
        Name = "HeaderIcon",
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = Theme.AccentBright,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 27, 0, 27),
        Size = UDim2.new(0, 16, 0, 16),
        Visible = false,
        ZIndex = 5,
    }, contentHeader)
    new("UIAspectRatioConstraint", { AspectRatio = 1 }, headerIcon)

    local headerTitle = mkText({
        Name = "HeaderTitle",
        BackgroundTransparency = 1,
        Text = "",
        TextSize = 17,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 27, 0, 15),
        Size = UDim2.new(1, -240, 0, 24),
        ZIndex = 5,
    }, contentHeader, W_BOLD)
    fgRole(headerTitle, "text")
    headerTitle:SetAttribute("VFg", "text")

    local headerCount = mkText({
        Name = "HeaderCount",
        BackgroundTransparency = 1,
        Text = "",
        TextSize = 10,
        TextColor3 = Theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -18, 0, 27),
        Size = UDim2.new(0, 180, 0, 16),
        ZIndex = 5,
    }, contentHeader, W_MED)
    fgRole(headerCount, "textMuted")

    local headerDivider = new("Frame", {
        Name = "HeaderDivider",
        BackgroundColor3 = Theme.StrokeSoft,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 16, 0, 53),
        Size = UDim2.new(1, -32, 0, 1),
        ZIndex = 4,
    }, contentHeader)
    bgRole(headerDivider, "strokeSoft")
    local headerDividerGrad = addGradient(headerDivider, "strokeSoft", "strokeSoft", 0, "strokeSoft")
    headerDividerGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.6),
        NumberSequenceKeypoint.new(0.5, 0.25),
        NumberSequenceKeypoint.new(1, 0.85),
    })

    local pages = new("Frame", {
        Name = "Pages",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 54),
        Size = UDim2.new(1, 0, 1, -54),
        ZIndex = 4,
    }, content)

    -- Floating restore pill ----------------------------------------------
    local pill = new("TextButton", {
        Name = "VantaPill",
        BackgroundColor3 = Theme.Accent,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(0, 56, 0, 56),
        Visible = false,
        ZIndex = 5,
    }, screenGui)
    corner(pill, 16)
    addGradient(pill, "accent2", "accentDark", 45)
    addStroke(pill, "accent2", 1, 0.6)
    local pillGlyph = mkText({
        Name = "Glyph",
        BackgroundTransparency = 1,
        Text = "V",
        TextSize = 22,
        TextColor3 = Theme.White,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 6,
    }, pill, W_BOLD)
    local pillImage = new("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = Theme.White,
        Position = UDim2.new(0, 10, 0, 10),
        Size = UDim2.new(1, -20, 1, -20),
        Visible = false,
        ZIndex = 6,
    }, pill)

    local win = setmetatable({
        _screenGui = screenGui,
        _overlayGui = overlayGui,
        _root = root,
        _container = container,
        _uiScale = uiScale,
        _topbar = topbar,
        _sidebar = sidebar,
        _tabList = tabList,
        _tabLayout = tabLayout,
        _searchBox = searchBox,
        _noTabsLabel = noTabsLabel,
        _pages = pages,
        _headerTitle = headerTitle,
        _headerIcon = headerIcon,
        _headerCount = headerCount,
        _minimizeBtn = minimizeBtn,
        _paletteBtn = paletteBtn,
        _pill = pill,
        _pillGlyph = pillGlyph,
        _pillImage = pillImage,
        _fpsChip = fpsChip,
        _pingChip = pingChip,
        _jobChip = jobChip,
        _tabs = {},
        _selected = nil,
        _popupCloser = nil,
        _modalCloser = nil,
        _themeHooks = {},
        _keybinds = {},
        _connections = {},
        _destroyed = false,
        _title = title,
        _subtitle = subtitle,
        _saveFolder = saveFolder,
        _blurEnabled = (Library._settings and Library._settings.blur == true) or false,
        _blur = nil,
        _hud = nil,
        _hudList = nil,
        _hudCount = nil,
        _hudRows = {},
    }, Window)

    table.insert(Windows, win)
    table.insert(Library._windows, win)

    makeDraggable(root, topbar)
    makeDraggable(pill, pill)

    local function refreshHeader()
        local tabObj = win._selected
        if not tabObj then
            return
        end
        win._headerTitle.Text = tabObj._title
        if tabObj._icon then
            win._headerIcon.Image = tabObj._icon
            win._headerIcon.Visible = true
            win._headerIcon.ImageColor3 = Theme.AccentBright
            win._headerTitle.Position = UDim2.new(0, 49, 0, 15)
        else
            win._headerIcon.Visible = false
            win._headerTitle.Position = UDim2.new(0, 27, 0, 15)
        end
        win:_refreshCount()
    end

    function win:_refreshCount()
        if self._destroyed or not self._selected then
            return
        end
        local n = 0
        for _, e in ipairs(Library._elements) do
            if e.tab == self._selected then
                n = n + 1
            end
        end
        self._headerCount.Text = tostring(n) .. (n == 1 and " feature" or " features")
    end

    function win:_refreshHeader()
        refreshHeader()
    end

    local function tabMatches(tabObj, query)
        if query == "" then
            return true
        end
        if string.find(string.lower(tabObj._title), query, 1, true) then
            return true
        end
        for _, e in ipairs(Library._elements) do
            if e.tab == tabObj and e.name and string.find(string.lower(tostring(e.name)), query, 1, true) then
                return true
            end
        end
        return false
    end

    local function applySearch()
        local query = string.lower(trim(searchBox.Text))
        local shown = 0
        local firstMatch = nil
        for _, tabObj in ipairs(win._tabs) do
            local match = tabMatches(tabObj, query)
            tabObj._button.Visible = match
            if match then
                shown = shown + 1
                if not firstMatch then
                    firstMatch = tabObj
                end
            end
        end
        noTabsLabel.Visible = shown == 0
        if query ~= "" and firstMatch and win._selected and not tabMatches(win._selected, query) then
            win:SelectTab(firstMatch)
        end
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)
    win._applySearch = applySearch

    -- Live chips + per-window clock ---------------------------------------
    local fpsCounter = 0
    local fpsConn = RunService.RenderStepped:Connect(function()
        fpsCounter = fpsCounter + 1
    end)
    table.insert(win._connections, fpsConn)
    task.spawn(function()
        local acc = 0
        while not win._destroyed do
            task.wait(0.5)
            if win._destroyed then
                break
            end
            local fps = math.floor(fpsCounter * 2 + 0.5)
            fpsCounter = 0
            acc = acc + 0.5
            if fpsChip.Parent then
                fpsChip.Text = tostring(fps) .. " FPS"
            end
            if acc >= 1 then
                acc = 0
                local ping = 0
                pcall(function()
                    ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
                end)
                if pingChip.Parent then
                    pingChip.Text = tostring(ping) .. " ms"
                end
                local jobId = tostring(game.JobId or "")
                if jobChip.Parent then
                    if #jobId > 0 then
                        jobChip.Text = "Job " .. string.sub(jobId, 1, 8)
                    else
                        jobChip.Text = "Server"
                    end
                end
            end
        end
    end)

    paletteBtn.Activated:Connect(function()
        openThemePopup(win)
    end)
    searchBtn.Activated:Connect(function()
        pcall(function()
            searchBox:CaptureFocus()
        end)
    end)
    minimizeBtn.Activated:Connect(function()
        win:Hide()
    end)
    closeBtn.Activated:Connect(function()
        win:Hide()
    end)
    pill.Activated:Connect(function()
        win:Show()
    end)
    jobChip.Activated:Connect(function()
        openServerModal(win)
    end)
    configBtn.Activated:Connect(function()
        openConfigModal(win)
    end)
    discordBtn.Activated:Connect(function()
        openDiscordModal(win)
    end)
    userCard.Activated:Connect(function()
        openProfileModal(win)
    end)

    win:_refreshCount()
    if win._blurEnabled then
        applyWindowBlur(win, true)
    end
    return win
end

function Window:Show()
    if self._destroyed then
        return
    end
    self._root.Visible = true
    self._pill.Visible = false
    if self._hud and #self._keybinds > 0 then
        self._hud.Visible = true
    end
    applyWindowBlur(self, self._blurEnabled == true)
end

function Window:Hide()
    if self._destroyed then
        return
    end
    closeWindowPopup(self)
    closeModal(self)
    self._root.Visible = false
    self._pill.Visible = true
    if self._hud then
        self._hud.Visible = false
    end
    applyWindowBlur(self, false)
end

function Window:Toggle()
    if self._root.Visible then
        self:Hide()
    else
        self:Show()
    end
end

function Window:SetUIScale(scale)
    local s = tonumber(scale) or 1
    s = math.clamp(s, 0.5, 1.6)
    closeWindowPopup(self)
    self._uiScale.Scale = s
end

function Window:Notify(config)
    showNotify(config)
end

function Window:MakeTab(config)
    config = type(config) == "table" and config or {}
    local tabTitle = tostring(config.Title or "Tab")
    local iconUrl = resolveIcon(config.Icon)
    local order = #self._tabs + 1

    local page = new("ScrollingFrame", {
        Name = "Tab_" .. tabTitle,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.15,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        Visible = false,
        ZIndex = 5,
    }, self._pages)
    page:SetAttribute("VScroll", "accent")
    new("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
    }, page)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 18),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 18),
    }, page)

    local btn = new("TextButton", {
        Name = "Tab",
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Size = UDim2.new(1, 0, 0, 38),
        LayoutOrder = order,
        ClipsDescendants = true,
        ZIndex = 6,
    }, self._tabList)
    corner(btn, 11)
    bgRole(btn, "surface")
    local btnStroke = addStroke(btn, "strokeSoft", 1, 0.55)
    local btnGradient = addGradient(btn, "accent2", "accentDark", 0, "accent")
    btnGradient.Enabled = false

    local indicator = new("Frame", {
        Name = "Indicator",
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 4, 0, 18),
        Visible = false,
        ZIndex = 9,
    }, btn)
    corner(indicator, 2)

    local iconLabel = new("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Image = iconUrl or "",
        ImageColor3 = Theme.TextMuted,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 14, 0.5, 0),
        Size = UDim2.new(0, 16, 0, 16),
        Visible = iconUrl ~= nil,
        ZIndex = 7,
    }, btn)
    new("UIAspectRatioConstraint", { AspectRatio = 1 }, iconLabel)

    local fallbackDot = new("Frame", {
        Name = "Dot",
        BackgroundColor3 = Theme.TextMuted,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 22, 0.5, 0),
        Size = UDim2.new(0, 5, 0, 5),
        Visible = iconUrl == nil,
        ZIndex = 7,
    }, btn)
    corner(fallbackDot, 3)

    local label = mkText({
        Name = "Label",
        BackgroundTransparency = 1,
        Text = tabTitle,
        TextSize = 12,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 38, 0, 0),
        Size = UDim2.new(1, -46, 1, 0),
        ZIndex = 7,
    }, btn, W_SEMIBOLD)

    local tabObj = setmetatable({
        _window = self,
        _title = tabTitle,
        _icon = iconUrl,
        _page = page,
        _button = btn,
        _indicator = indicator,
        _iconLabel = iconLabel,
        _fallbackDot = fallbackDot,
        _label = label,
        _gradient = btnGradient,
        _stroke = btnStroke,
        _order = 0,
        _active = false,
        _hover = false,
    }, Tab)

    function tabObj:_paint()
        local active = self._active
        local hover = self._hover
        self._indicator.Visible = active
        self._indicator.BackgroundColor3 = Theme.White
        if active then
            self._button.BackgroundTransparency = 0
            self._button.BackgroundColor3 = Theme.Accent
            self._gradient.Enabled = true
            self._label.TextColor3 = Theme.White
            self._iconLabel.ImageColor3 = Theme.White
            self._fallbackDot.BackgroundColor3 = Theme.White
            self._stroke.Color = Theme.AccentBright
            self._stroke.Transparency = 0.45
        else
            self._gradient.Enabled = false
            self._button.BackgroundTransparency = 0
            self._button.BackgroundColor3 = hover and Theme.Surface2 or Theme.Surface
            self._label.TextColor3 = hover and Theme.Text or Theme.TextDim
            self._iconLabel.ImageColor3 = hover and Theme.TextDim or Theme.TextMuted
            self._fallbackDot.BackgroundColor3 = hover and Theme.TextDim or Theme.TextMuted
            self._stroke.Color = Theme.StrokeSoft
            self._stroke.Transparency = hover and 0.3 or 0.55
        end
    end

    function tabObj:_setActive(isActive)
        self._active = isActive
        self._page.Visible = isActive
        self:_paint()
    end

    btn.MouseEnter:Connect(function()
        tabObj._hover = true
        tabObj:_paint()
    end)
    btn.MouseLeave:Connect(function()
        tabObj._hover = false
        tabObj:_paint()
    end)
    btn.Activated:Connect(function()
        self:SelectTab(tabObj)
    end)

    table.insert(self._tabs, tabObj)
    table.insert(self._themeHooks, function()
        tabObj:_paint()
    end)
    if #self._tabs == 1 then
        self:SelectTab(tabObj)
    end
    return tabObj
end

function Window:SelectTab(tabObj)
    if not tabObj or self._destroyed then
        return
    end
    if self._selected == tabObj then
        return
    end
    closeWindowPopup(self)
    if self._selected then
        self._selected:_setActive(false)
    end
    self._selected = tabObj
    tabObj:_setActive(true)
    self:_refreshHeader()
end

function Window:NewMinimizer(config)
    config = type(config) == "table" and config or {}
    local win = self
    local keyCode = config.KeyCode
    if keyCode then
        win._toggleKey = keyCode
        local conn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
            -- Keybinds can be marked gameProcessed by the game's own action
            -- bindings (Blox Fruits binds LeftControl), so only skip on focus loss.
            if win._destroyed then
                return
            end
            if input.KeyCode == keyCode then
                if UserInputService:GetFocusedTextBox() then
                    return
                end
                win:Toggle()
            end
        end)
        table.insert(win._connections, conn)
        table.insert(win._keybinds, {
            id = "toggle_ui",
            label = "Toggle Interface",
            key = keyCode,
            callback = function()
                win:Toggle()
            end,
            locked = true,
        })
        if refreshKeybindHud then
            refreshKeybindHud(win)
        end
    end

    if not win._keybindListener then
        local bindConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed or win._destroyed then
                return
            end
            if input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            if win._toggleKey and input.KeyCode == win._toggleKey then
                return
            end
            if UserInputService:GetFocusedTextBox() then
                return
            end
            for _, kb in ipairs(win._keybinds) do
                if not kb.locked and kb.key == input.KeyCode then
                    if type(kb.callback) == "function" then
                        task.spawn(function()
                            pcall(kb.callback)
                        end)
                    end
                    break
                end
            end
        end)
        win._keybindListener = bindConn
        table.insert(win._connections, bindConn)
    end

    local minimizer = { _window = win }
    function minimizer:CreateMobileMinimizer(opts)
        opts = type(opts) == "table" and opts or {}
        if typeof(opts.BackgroundColor3) == "Color3" then
            win._pill.BackgroundColor3 = opts.BackgroundColor3
        end
        local img = resolveIcon(opts.Image)
        if img then
            win._pillImage.Image = img
            win._pillImage.Visible = true
            win._pillGlyph.Visible = false
        end
        win._pill.Visible = not win._root.Visible
        return win._pill
    end
    return minimizer
end

function Window:Destroy()
    if self._destroyed then
        return
    end
    self._destroyed = true
    closeWindowPopup(self)
    closeModal(self)
    applyWindowBlur(self, false)
    for _, conn in ipairs(self._connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    self._connections = {}
    for i = #Windows, 1, -1 do
        if Windows[i] == self then
            table.remove(Windows, i)
        end
    end
    pcall(function()
        self._screenGui:Destroy()
    end)
    pcall(function()
        self._overlayGui:Destroy()
    end)
end


-- ============================================================================
-- Modals, popups, keybinds HUD, blur
-- ============================================================================

local saveWindowSettings

closeModal = function(win)
    if win and win._modalCloser then
        local closer = win._modalCloser
        win._modalCloser = nil
        pcall(closer)
    end
end

applyWindowBlur = function(win, on)
    if not win or win._destroyed then
        return
    end
    if on then
        if win._blur and win._blur.Parent then
            return
        end
        local b = Instance.new("BlurEffect")
        b.Name = "VantaUIBlur"
        b.Size = 14
        b.Parent = Lighting
        win._blur = b
    else
        if win._blur then
            pcall(function()
                win._blur:Destroy()
            end)
            win._blur = nil
        end
    end
end

local function copyText(text, label)
    local ok = false
    if setclipboardFn then
        ok = pcall(setclipboardFn, tostring(text))
    end
    showNotify({
        Title = ok and "Copied to clipboard" or "Copy failed",
        Content = label or tostring(text),
        Duration = 3,
    })
end

local function modalButton(parent, text, primary, order)
    local btn = new("TextButton", {
        Name = "Btn",
        BackgroundColor3 = primary and Theme.Accent or Theme.Surface2,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = text,
        FontFace = getFont(W_SEMIBOLD),
        TextSize = 11,
        TextColor3 = primary and Theme.OnAccent or Theme.Text,
        Size = UDim2.new(0.25, -6, 1, 0),
        LayoutOrder = order or 1,
        ZIndex = 45,
    }, parent)
    corner(btn, 8)
    if primary then
        bgRole(btn, "accent")
        fgRole(btn, "onAccent")
        addStroke(btn, "accent2", 1, 0.6)
        local grad = addGradient(btn, "accent2", "accent", 0)
        grad.Transparency = NumberSequence.new(0.25)
    else
        bgRole(btn, "surface2")
        fgRole(btn, "text")
        addStroke(btn, "stroke", 1, 0.35)
    end
    return btn
end

local function openModal(win, opts)
    closeWindowPopup(win)
    closeModal(win)
    local overlay = win._overlayGui
    local holder = new("Frame", {
        Name = "ModalRoot",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 40,
    }, overlay)
    local dim = new("TextButton", {
        Name = "Dim",
        BackgroundTransparency = 0.42,
        BackgroundColor3 = Black,
        AutoButtonColor = false,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 40,
    }, holder)
    local W = opts.Width or 420
    local H = opts.Height or 320
    local panel = new("Frame", {
        Name = "ModalPanel",
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, W, 0, H),
        ClipsDescendants = true,
        ZIndex = 41,
    }, holder)
    corner(panel, 16)
    bgRole(panel, "bg")
    addStroke(panel, "stroke", 1, 0.15)

    local accentBar = new("Frame", {
        Name = "AccentBar",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 3),
        ZIndex = 42,
    }, panel)
    bgRole(accentBar, "accent")
    addGradient(accentBar, "accent2", "accentDark", 0)

    local headerTitle = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = opts.Title or "",
        TextSize = 15,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 20, 0, 16),
        Size = UDim2.new(1, -70, 0, 20),
        ZIndex = 43,
    }, panel, W_SEMIBOLD)
    fgRole(headerTitle, "text")

    if opts.Subtitle and opts.Subtitle ~= "" then
        local sub = mkText({
            Name = "SubTitle",
            BackgroundTransparency = 1,
            Text = opts.Subtitle,
            TextSize = 10,
            TextColor3 = Theme.TextMuted,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 20, 0, 37),
            Size = UDim2.new(1, -70, 0, 14),
            ZIndex = 43,
        }, panel, W_MED)
        fgRole(sub, "textMuted")
    end

    local closeBtn = makeMiniButton(panel, "ModalClose", nil, "X", 1)
    closeBtn.AnchorPoint = Vector2.new(1, 0)
    closeBtn.Position = UDim2.new(1, -14, 0, 14)
    closeBtn.Size = UDim2.new(0, 26, 0, 26)

    local headerDivider = new("Frame", {
        Name = "Divider",
        BackgroundColor3 = Theme.StrokeSoft,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 0, 58),
        Size = UDim2.new(1, -40, 0, 1),
        ZIndex = 43,
    }, panel)
    bgRole(headerDivider, "strokeSoft")

    local body = new("Frame", {
        Name = "Body",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 62),
        Size = UDim2.new(1, 0, 1, -62),
        ZIndex = 43,
    }, panel)

    local escConn
    local function closeFn()
        if not holder.Parent then
            return
        end
        if escConn then
            pcall(function()
                escConn:Disconnect()
            end)
            escConn = nil
        end
        holder:Destroy()
        if win._modalCloser == closeFn then
            win._modalCloser = nil
        end
    end
    escConn = UserInputService.InputBegan:Connect(function(input, gp)
        if not gp and input.KeyCode == Enum.KeyCode.Escape then
            closeFn()
        end
    end)
    win._modalCloser = closeFn
    dim.Activated:Connect(closeFn)
    closeBtn.Activated:Connect(closeFn)

    if opts.Build then
        opts.Build(body, closeFn, panel)
    end
    return holder, body, closeFn
end

local function infoRow(parent, order, label, value)
    local r = new("Frame", {
        Name = "InfoRow",
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 34),
        LayoutOrder = order,
        ZIndex = 44,
    }, parent)
    corner(r, 8)
    bgRole(r, "surface")
    local l = mkText({
        Name = "Label",
        BackgroundTransparency = 1,
        Text = label,
        TextSize = 11,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 12, 0, 0),
        Size = UDim2.new(0, 110, 1, 0),
        ZIndex = 45,
    }, r, W_MED)
    fgRole(l, "textDim")
    local v = mkText({
        Name = "Value",
        BackgroundTransparency = 1,
        Text = tostring(value),
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 126, 0, 0),
        Size = UDim2.new(1, -138, 1, 0),
        ZIndex = 45,
    }, r, W_SEMIBOLD)
    fgRole(v, "text")
    return r, v
end

-- ============================================================================
-- Keybind HUD
-- ============================================================================

setElementKeybind = function(win, elem, keyOrNil)
    if not win or win._destroyed or not elem then
        return
    end
    -- remove old binding for this element
    for i = #win._keybinds, 1, -1 do
        local kb = win._keybinds[i]
        if kb.elem == elem then
            table.remove(win._keybinds, i)
        end
    end
    -- remove conflicting bindings on other unlocked entries
    if keyOrNil then
        for i = #win._keybinds, 1, -1 do
            local kb = win._keybinds[i]
            if not kb.locked and kb.key == keyOrNil then
                if kb.elem then
                    kb.elem.key = nil
                    if kb.elem.onKeyChanged then
                        pcall(kb.elem.onKeyChanged)
                    end
                end
                table.remove(win._keybinds, i)
            end
        end
        table.insert(win._keybinds, {
            id = "elem_" .. tostring(elem.id or #win._keybinds + 1),
            label = elem.name or "Toggle",
            key = keyOrNil,
            callback = function()
                if elem.handle and elem.handle.Toggle then
                    elem.handle:Toggle()
                end
            end,
            elem = elem,
            locked = false,
        })
    end
    elem.key = keyOrNil
    if elem.onKeyChanged then
        pcall(elem.onKeyChanged)
    end
    refreshKeybindHud(win)
    if saveWindowSettings then
        saveWindowSettings(win)
    end
end

refreshKeybindHud = function(win)
    if not win or win._destroyed then
        return
    end
    local list = win._keybinds
    local hud = win._hud
    if not hud or not hud.Parent then
        hud = new("Frame", {
            Name = "KeybindList",
            BackgroundColor3 = Theme.Bg,
            BackgroundTransparency = 0.04,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -16, 0.52, 0),
            Size = UDim2.new(0, 208, 0, 40),
            ZIndex = 20,
            Active = true,
        }, win._overlayGui)
        corner(hud, 12)
        bgRole(hud, "bg")
        addStroke(hud, "strokeSoft", 1, 0.2)

        local header = new("Frame", {
            Name = "Header",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 34),
            ZIndex = 21,
            Active = true,
        }, hud)
        local title = mkText({
            Name = "Title",
            BackgroundTransparency = 1,
            Text = "Active Keybinds",
            TextSize = 11,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(1, -58, 1, 0),
            ZIndex = 22,
        }, header, W_SEMIBOLD)
        fgRole(title, "text")

        local badge = new("Frame", {
            Name = "CountBadge",
            BackgroundColor3 = Theme.Surface2,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.new(0, 24, 0, 18),
            ZIndex = 22,
        }, header)
        corner(badge, 6)
        bgRole(badge, "surface2")
        local badgeLbl = mkText({
            Name = "Count",
            BackgroundTransparency = 1,
            Text = "0",
            TextSize = 10,
            TextColor3 = Theme.AccentBright,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 23,
        }, badge, W_BOLD)
        fgRole(badgeLbl, "accent2")

        local rows = new("Frame", {
            Name = "Rows",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 8, 0, 36),
            Size = UDim2.new(1, -16, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 21,
        }, hud)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
        }, rows)

        makeDraggable(hud, header)

        win._hud = hud
        win._hudRows = rows
        win._hudCount = badgeLbl
    end

    local rowsFrame = win._hudRows
    for _, ch in ipairs(rowsFrame:GetChildren()) do
        if not ch:IsA("UIListLayout") then
            ch:Destroy()
        end
    end

    if #list == 0 then
        hud.Visible = false
        return
    end
    hud.Visible = true
    local rowH = 26
    local idx = 0
    for _, kb in ipairs(list) do
        idx = idx + 1
        local row = new("Frame", {
            Name = "Keybind",
            BackgroundColor3 = Theme.Surface,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, rowH),
            LayoutOrder = idx,
            ZIndex = 22,
        }, rowsFrame)
        corner(row, 7)
        bgRole(row, "surface")
        local lbl = mkText({
            Name = "Action",
            BackgroundTransparency = 1,
            Text = kb.label or "Action",
            TextSize = 10,
            TextColor3 = Theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.new(0, 8, 0, 0),
            Size = UDim2.new(1, -66, 1, 0),
            ZIndex = 23,
        }, row, W_MED)
        fgRole(lbl, "textDim")

        local chipW = math.clamp(#keyText(kb.key) * 6 + 14, 28, 56)
        local chip = new("Frame", {
            Name = "Key",
            BackgroundColor3 = Theme.Surface2,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -4, 0.5, 0),
            Size = UDim2.new(0, chipW, 0, 18),
            ZIndex = 23,
        }, row)
        corner(chip, 5)
        bgRole(chip, "surface2")
        local kl = mkText({
            Name = "KeyLabel",
            BackgroundTransparency = 1,
            Text = keyText(kb.key),
            TextSize = 9,
            TextColor3 = Theme.Text,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 24,
        }, chip, W_BOLD)
        fgRole(kl, "text")
    end
    win._hudCount.Text = tostring(#list)
    hud.Size = UDim2.new(0, 208, 0, 40 + #list * (rowH + 4) + 6)
end

-- ============================================================================
-- Theme popup
-- ============================================================================

local function openThemePopupImpl(win)
    local overlay = win._overlayGui
    closeWindowPopup(win)

    local backdrop = new("TextButton", {
        Name = "ThemeBackdrop",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 20,
    }, overlay)

    local popW = 268
    local rowH = 30
    local listH = #ThemeList * (rowH + 3) + 8
    local popH = 44 + listH + 94
    local panel = new("Frame", {
        Name = "ThemePopup",
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        Size = UDim2.new(0, popW, 0, popH),
        ClipsDescendants = true,
        ZIndex = 21,
    }, overlay)
    corner(panel, 14)
    bgRole(panel, "bg")
    addStroke(panel, "stroke", 1, 0.1)

    local btn = win._paletteBtn
    local absPos = btn and btn.AbsolutePosition or Vector2.new(0, 0)
    local absSize = btn and btn.AbsoluteSize or Vector2.new(28, 28)
    local ovPos = overlay.AbsolutePosition
    local ovSize = overlay.AbsoluteSize
    local vp = viewportSize()
    local viewW = (ovSize and ovSize.X > 1) and ovSize.X or vp.X
    local viewH = (ovSize and ovSize.Y > 1) and ovSize.Y or vp.Y
    local minX = ovPos.X + 8
    local maxX = ovPos.X + viewW - popW - 8
    local minY = ovPos.Y + 8
    local maxY = ovPos.Y + viewH - popH - 8
    local px = math.clamp(absPos.X + absSize.X - popW, minX, math.max(minX, maxX))
    local py = absPos.Y + absSize.Y + 8
    if py + popH > maxY then
        py = math.max(minY, maxY)
    end
    panel.Position = UDim2.fromOffset(px - ovPos.X, py - ovPos.Y)

    local header = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = "Appearance",
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 14, 0, 12),
        Size = UDim2.new(1, -28, 0, 18),
        ZIndex = 22,
    }, panel, W_SEMIBOLD)
    fgRole(header, "text")

    local closeBtn = makeMiniButton(panel, "Close", nil, "X", 1)
    closeBtn.AnchorPoint = Vector2.new(1, 0)
    closeBtn.Position = UDim2.new(1, -10, 0, 9)
    closeBtn.Size = UDim2.new(0, 22, 0, 22)

    local list = new("ScrollingFrame", {
        Name = "Themes",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 42),
        Size = UDim2.new(1, 0, 0, listH),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Stroke,
        ScrollBarImageTransparency = 0.2,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ZIndex = 22,
    }, panel)
    local listLayout = new("UIListLayout", {
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
    }, list)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
    }, list)

    local entries = {}
    local function paintEntries()
        for _, e in ipairs(entries) do
            if e.btn.Parent then
                local active = (ThemeName == e.name and not ActiveCustomAccent)
                e.btn.BackgroundColor3 = active and Theme.Surface2 or Theme.Surface
                e.btn.BackgroundTransparency = active and 0 or 0.35
                e.label.TextColor3 = active and Theme.Text or Theme.TextDim
                e.check.Visible = active
                e.dot.BackgroundColor3 = e.swatch
            end
        end
    end

    for i, t in ipairs(ThemeList) do
        local row = new("TextButton", {
            Name = "Theme_" .. t.Name,
            BackgroundColor3 = Theme.Surface,
            BackgroundTransparency = 0.35,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Text = "",
            Size = UDim2.new(1, 0, 0, rowH),
            LayoutOrder = i,
            ZIndex = 23,
        }, list)
        corner(row, 7)
        local dot = new("Frame", {
            Name = "Dot",
            BackgroundColor3 = t.Accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 10, 0.5, 0),
            Size = UDim2.new(0, 12, 0, 12),
            ZIndex = 24,
        }, row)
        corner(dot, 6)
        local label = mkText({
            Name = "Label",
            BackgroundTransparency = 1,
            Text = t.Label or t.Name,
            TextSize = 11,
            TextColor3 = Theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 30, 0, 0),
            Size = UDim2.new(1, -64, 1, 0),
            ZIndex = 24,
        }, row, W_MED)
        local check = makeChevron(row, Theme.AccentBright, 12, 10, 2, false, 22)
        check.Name = "Check"
        check.AnchorPoint = Vector2.new(1, 0.5)
        check.Position = UDim2.new(1, -10, 0.5, 0)
        check.Visible = false
        local swatch = t.Accent
        local entry = { name = t.Name, swatch = swatch, btn = row, label = label, check = check, dot = dot }
        entries[#entries + 1] = entry
        row.MouseEnter:Connect(function()
            if not (ThemeName == entry.name and not ActiveCustomAccent) then
                row.BackgroundTransparency = 0.05
            end
        end)
        row.MouseLeave:Connect(function()
            paintEntries()
        end)
        row.Activated:Connect(function()
            applyTheme(entry.name, false)
            if saveWindowSettings then
                saveWindowSettings(win)
            end
        end)
    end

    -- Custom accent + blur
    local customY = 42 + listH + 4
    local hexWrap = new("Frame", {
        Name = "CustomAccent",
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 12, 0, customY),
        Size = UDim2.new(1, -92, 0, 28),
        ZIndex = 23,
    }, panel)
    corner(hexWrap, 8)
    bgRole(hexWrap, "surface")
    addStroke(hexWrap, "strokeSoft", 1, 0.3)
    local hexBox = new("TextBox", {
        Name = "Hex",
        BackgroundTransparency = 1,
        FontFace = getFont(W_MED),
        Text = "",
        PlaceholderText = "Custom hex  e.g. 38BDF8",
        PlaceholderColor3 = Theme.TextMuted,
        TextColor3 = Theme.Text,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -20, 1, 0),
        ZIndex = 24,
    }, hexWrap)
    local applyBtn = new("TextButton", {
        Name = "ApplyAccent",
        BackgroundColor3 = Theme.Accent,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "Apply",
        FontFace = getFont(W_SEMIBOLD),
        TextSize = 10,
        TextColor3 = Theme.OnAccent,
        Position = UDim2.new(1, -74, 0, customY),
        Size = UDim2.new(0, 62, 0, 28),
        ZIndex = 23,
    }, panel)
    corner(applyBtn, 8)
    bgRole(applyBtn, "accent")
    fgRole(applyBtn, "onAccent")
    local applyConn = applyBtn.Activated:Connect(function()
        local c = hexToColor(hexBox.Text)
        if c then
            applyTheme(ThemeName, c)
            if saveWindowSettings then
                saveWindowSettings(win)
            end
            hexBox.Text = ""
            showNotify({ Title = "Accent updated", Content = "#" .. colorToHex(c), Duration = 2.5 })
        else
            showNotify({ Title = "Invalid hex", Content = "Use 6 hex digits, e.g. 38BDF8", Duration = 3 })
        end
    end)

    local blurRow = new("TextButton", {
        Name = "BlurRow",
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.25,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Position = UDim2.new(0, 12, 0, customY + 36),
        Size = UDim2.new(1, -24, 0, 30),
        ZIndex = 23,
    }, panel)
    corner(blurRow, 8)
    bgRole(blurRow, "surface")
    local blurLbl = mkText({
        Name = "Label",
        BackgroundTransparency = 1,
        Text = "Blur game background",
        TextSize = 10,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -64, 1, 0),
        ZIndex = 24,
    }, blurRow, W_MED)
    fgRole(blurLbl, "textDim")
    local blurTrack = new("Frame", {
        Name = "Track",
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.new(0, 34, 0, 18),
        ZIndex = 24,
    }, blurRow)
    corner(blurTrack, 9)
    bgRole(blurTrack, "track")
    local blurKnob = new("Frame", {
        Name = "Knob",
        BackgroundColor3 = Theme.TextDim,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.new(0, 14, 0, 14),
        ZIndex = 25,
    }, blurTrack)
    corner(blurKnob, 7)
    local function paintBlur()
        local on = win._blurEnabled == true
        blurTrack.BackgroundColor3 = on and Theme.Accent or Theme.TrackOff
        blurKnob.Position = on and UDim2.new(0, 18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
        blurKnob.BackgroundColor3 = on and Theme.White or Theme.TextDim
    end
    paintBlur()
    blurRow.Activated:Connect(function()
        win._blurEnabled = not (win._blurEnabled == true)
        paintBlur()
        applyWindowBlur(win, win._blurEnabled and win._root.Visible == true)
        if saveWindowSettings then
            saveWindowSettings(win)
        end
    end)

    paintEntries()
    local function refresh()
        paintEntries()
        paintBlur()
    end
    table.insert(win._themeHooks, refresh)

    local function closePopup()
        local hookIndex = table.find(win._themeHooks, refresh)
        if hookIndex then
            table.remove(win._themeHooks, hookIndex)
        end
        win._themePopupOpen = false
        if backdrop then
            backdrop:Destroy()
            backdrop = nil
        end
        if panel then
            panel:Destroy()
            panel = nil
        end
        if win._popupCloser == closePopup then
            win._popupCloser = nil
        end
    end
    win._popupCloser = closePopup
    backdrop.Activated:Connect(closePopup)
    closeBtn.Activated:Connect(closePopup)
    return closePopup
end

openThemePopup = function(win)
    if win._popupCloser and win._themePopupOpen then
        closeWindowPopup(win)
        win._themePopupOpen = false
        return
    end
    win._themePopupOpen = true
    openThemePopupImpl(win)
    local prev = win._popupCloser
    if prev then
        win._popupCloser = function()
            win._themePopupOpen = false
            prev()
        end
    end
end

-- ============================================================================
-- Server / Discord / Profile modals
-- ============================================================================

openServerModal = function(win)
    openModal(win, {
        Title = "Server Details",
        Subtitle = "Current Blox Fruits session",
        Width = 440,
        Height = 372,
        Build = function(body, closeFn)
            local list = new("Frame", {
                Name = "Rows",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 18, 0, 2),
                Size = UDim2.new(1, -36, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
                FillDirection = Enum.FillDirection.Vertical,
            }, list)

            local jobId = tostring(game.JobId or "")
            local ping = 0
            pcall(function()
                ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
            end)
            local players = #Players:GetPlayers()
            local maxPlayers = Players.MaxPlayers
            local uptime = formatUptime(os.clock() - (Library._startedAt or os.clock()))

            infoRow(list, 1, "Place ID", tostring(game.PlaceId))
            infoRow(list, 2, "Job ID", #jobId > 0 and jobId or "n/a (Studio)")
            infoRow(list, 3, "Players", tostring(players) .. " / " .. tostring(maxPlayers))
            infoRow(list, 4, "Ping", tostring(ping) .. " ms")
            infoRow(list, 5, "Session uptime", uptime)

            local btns = new("Frame", {
                Name = "Buttons",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 18, 1, -46),
                Size = UDim2.new(1, -36, 0, 32),
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }, btns)

            local copyJob = modalButton(btns, "Copy Job ID", true, 1)
            local copyPlace = modalButton(btns, "Copy Place ID", false, 2)
            local rejoin = modalButton(btns, "Rejoin", false, 3)
            local hop = modalButton(btns, "Server Hop", false, 4)

            copyJob.Activated:Connect(function()
                copyText(jobId, "Job ID: " .. jobId)
            end)
            copyPlace.Activated:Connect(function()
                copyText(tostring(game.PlaceId), "Place ID: " .. tostring(game.PlaceId))
            end)
            rejoin.Activated:Connect(function()
                closeFn()
                showNotify({ Title = "Rejoining server", Content = "Teleport requested", Duration = 3 })
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end)
            end)
            hop.Activated:Connect(function()
                closeFn()
                showNotify({ Title = "Server hop", Content = "Teleporting to a new server", Duration = 3 })
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end)
            end)
        end,
    })
end

openDiscordModal = function(win)
    openModal(win, {
        Title = "Vanta Community",
        Subtitle = "Support, updates and scripts",
        Width = 420,
        Height = 236,
        Build = function(body, closeFn)
            local card = new("Frame", {
                Name = "InviteCard",
                BackgroundColor3 = Theme.Surface,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 18, 0, 4),
                Size = UDim2.new(1, -36, 0, 84),
                ZIndex = 44,
            }, body)
            corner(card, 10)
            bgRole(card, "surface")
            addStroke(card, "strokeSoft", 1, 0.3)
            local rail = new("Frame", {
                BackgroundColor3 = Theme.Accent,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 0, 12),
                Size = UDim2.new(0, 3, 1, -24),
                ZIndex = 45,
            }, card)
            corner(rail, 2)
            bgRole(rail, "accent")

            local t = mkText({
                Name = "InviteTitle",
                BackgroundTransparency = 1,
                Text = "Join the Vanta Discord",
                TextSize = 13,
                TextColor3 = Theme.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 16, 0, 13),
                Size = UDim2.new(1, -32, 0, 18),
                ZIndex = 45,
            }, card, W_SEMIBOLD)
            fgRole(t, "text")
            local url = mkText({
                Name = "InviteUrl",
                BackgroundTransparency = 1,
                Text = DISCORD_INVITE,
                TextSize = 11,
                TextColor3 = Theme.AccentBright,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 16, 0, 34),
                Size = UDim2.new(1, -32, 0, 16),
                ZIndex = 45,
            }, card, W_MED)
            fgRole(url, "accent2")
            local hint = mkText({
                Name = "InviteHint",
                BackgroundTransparency = 1,
                Text = "Copy the invite and open it in your browser to join.",
                TextSize = 10,
                TextColor3 = Theme.TextMuted,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 16, 0, 53),
                Size = UDim2.new(1, -32, 0, 14),
                ZIndex = 45,
            }, card, W_MED)
            fgRole(hint, "textMuted")

            local btns = new("Frame", {
                Name = "Buttons",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 18, 1, -46),
                Size = UDim2.new(1, -36, 0, 32),
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }, btns)
            local copy = modalButton(btns, "Copy Invite Link", true, 1)
            copy.Size = UDim2.new(0.62, -4, 1, 0)
            local done = modalButton(btns, "Done", false, 2)
            done.Size = UDim2.new(0.38, -4, 1, 0)
            copy.Activated:Connect(function()
                copyText(DISCORD_INVITE, DISCORD_INVITE)
            end)
            done.Activated:Connect(closeFn)
        end,
    })
end

openProfileModal = function(win)
    openModal(win, {
        Title = "Profile",
        Subtitle = "Local player",
        Width = 420,
        Height = 318,
        Build = function(body, closeFn)
            local display = tostring(LocalPlayer.DisplayName or LocalPlayer.Name)
            local card = new("Frame", {
                Name = "ProfileCard",
                BackgroundColor3 = Theme.Surface,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 18, 0, 4),
                Size = UDim2.new(1, -36, 0, 78),
                ZIndex = 44,
            }, body)
            corner(card, 10)
            bgRole(card, "surface")
            addStroke(card, "strokeSoft", 1, 0.3)
            local avatar = new("ImageLabel", {
                Name = "Avatar",
                BackgroundColor3 = Theme.Surface2,
                BorderSizePixel = 0,
                Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150",
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 12, 0.5, 0),
                Size = UDim2.new(0, 56, 0, 56),
                ZIndex = 45,
            }, card)
            corner(avatar, 12)
            addStroke(avatar, "accent", 1, 0.4)
            local nl = mkText({
                Name = "Name",
                BackgroundTransparency = 1,
                Text = display,
                TextSize = 14,
                TextColor3 = Theme.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 80, 0, 16),
                Size = UDim2.new(1, -92, 0, 20),
                ZIndex = 45,
            }, card, W_SEMIBOLD)
            fgRole(nl, "text")
            local ul = mkText({
                Name = "UserName",
                BackgroundTransparency = 1,
                Text = "@" .. tostring(LocalPlayer.Name) .. "  •  ID " .. tostring(LocalPlayer.UserId),
                TextSize = 10,
                TextColor3 = Theme.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 80, 0, 38),
                Size = UDim2.new(1, -92, 0, 14),
                ZIndex = 45,
            }, card, W_MED)
            fgRole(ul, "textDim")
            local sl = mkText({
                Name = "Age",
                BackgroundTransparency = 1,
                Text = "Account age: " .. tostring(LocalPlayer.AccountAge) .. " days",
                TextSize = 10,
                TextColor3 = Theme.TextMuted,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 80, 0, 53),
                Size = UDim2.new(1, -92, 0, 14),
                ZIndex = 45,
            }, card, W_MED)
            fgRole(sl, "textMuted")

            local list = new("Frame", {
                Name = "Rows",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 18, 0, 92),
                Size = UDim2.new(1, -36, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, list)
            local executorName = "Unknown"
            if type(identifyexecutor) == "function" then
                local okExec, execName = pcall(identifyexecutor)
                if okExec and execName ~= nil then
                    executorName = tostring(execName)
                end
            end
            infoRow(list, 1, "Executor", executorName)
            infoRow(list, 2, "Hub", "Vanta  •  " .. tostring(win._title or ""))

            local btns = new("Frame", {
                Name = "Buttons",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 18, 1, -46),
                Size = UDim2.new(1, -36, 0, 32),
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }, btns)
            local copy = modalButton(btns, "Copy User ID", true, 1)
            copy.Size = UDim2.new(0.5, -4, 1, 0)
            local done = modalButton(btns, "Close", false, 2)
            done.Size = UDim2.new(0.5, -4, 1, 0)
            copy.Activated:Connect(function()
                copyText(tostring(LocalPlayer.UserId), "User ID: " .. tostring(LocalPlayer.UserId))
            end)
            done.Activated:Connect(closeFn)
        end,
    })
end


-- ============================================================================
-- Tab elements: shared builders + Section / Paragraph / Toggle / Button / TextBox
-- ============================================================================

local TextService = game:GetService("TextService")
local NEXT_ELEMENT_ID = 0

local function measureTextHeight(text, size, width, weight)
    text = tostring(text or "")
    if text == "" then
        return 0
    end
    local ok, bounds = pcall(function()
        return TextService:GetTextSize(text, size, Enum.Font.GothamMedium, Vector2.new(math.max(width, 40), 10000))
    end)
    if ok and bounds then
        return math.ceil(bounds.Y)
    end
    local perLine = math.max(1, math.floor(width / (size * 0.56)))
    return math.ceil(#text / perLine) * (size + 3)
end

local function registerElement(tab, handle, kind, name, row)
    NEXT_ELEMENT_ID = NEXT_ELEMENT_ID + 1
    tab._order = tab._order + 1
    Library._lastActivity = os.clock()
    local entry = {
        id = NEXT_ELEMENT_ID,
        tab = tab,
        win = tab._window,
        handle = handle,
        kind = kind,
        name = tostring(name or kind),
        row = row,
        layoutOrder = tab._order,
        key = nil,
    }
    handle._element = entry
    table.insert(Library._elements, entry)
    tab._elementCount = (tab._elementCount or 0) + 1
    if tab._window and tab._window._refreshCount then
        tab._window:_refreshCount()
    end
    if tab._window and tab._window._applySearch then
        tab._window._applySearch()
    end
    return entry
end

local function makeCard(parent, height, className)
    local row = new(className or "Frame", {
        Name = "Element",
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height),
        ZIndex = 6,
    }, parent)
    corner(row, 12)
    bgRole(row, "surface")
    addStroke(row, "strokeSoft", 1, 0.5)
    return row
end

local function addCardHover(row, hoverRole)
    row.MouseEnter:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface2 })
    end)
    row.MouseLeave:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface })
    end)
end

local function makeRowLabels(row, name, desc, rightPad, compactBase)
    local pad = rightPad or 76
    local hasDesc = type(desc) == "string" and desc ~= ""
    local compactH = compactBase or 50
    local expandedH = compactH + 14
    local nameLabel = mkText({
        Name = "Name",
        BackgroundTransparency = 1,
        Text = tostring(name or ""),
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AnchorPoint = Vector2.new(0, hasDesc and 0 or 0.5),
        Position = hasDesc and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0.5, 0),
        Size = UDim2.new(1, -(14 + pad), 0, 18),
        ZIndex = 7,
    }, row, W_SEMIBOLD)
    fgRole(nameLabel, "text")
    nameLabel:SetAttribute("VFg", "text")
    local descLabel = mkText({
        Name = "Description",
        BackgroundTransparency = 1,
        Text = hasDesc and desc or "",
        TextSize = 11,
        TextColor3 = Theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0, 30),
        Size = UDim2.new(1, -(14 + pad), 0, 15),
        Visible = hasDesc,
        ZIndex = 7,
    }, row, W_MED)
    fgRole(descLabel, "textMuted")
    descLabel:SetAttribute("VFg", "textMuted")

    local function applyDesc(text)
        local body = text == nil and "" or tostring(text)
        local show = body ~= ""
        descLabel.Text = body
        descLabel.Visible = show
        if show then
            nameLabel.AnchorPoint = Vector2.new(0, 0)
            nameLabel.Position = UDim2.new(0, 14, 0, 9)
            row.Size = UDim2.new(1, 0, 0, expandedH)
        else
            nameLabel.AnchorPoint = Vector2.new(0, 0.5)
            nameLabel.Position = UDim2.new(0, 14, 0.5, 0)
            row.Size = UDim2.new(1, 0, 0, compactH)
        end
    end

    return nameLabel, descLabel, applyDesc
end

local function rowHeight(desc, base, withDesc)
    if type(desc) == "string" and desc ~= "" then
        return withDesc or 64
    end
    return base or 50
end

-- Section --------------------------------------------------------------------

function Tab:AddSection(title)
    if type(title) == "table" then
        title = title.Title or title.Name or ""
    end
    self._order = self._order + 1
    local section = new("Frame", {
        Name = "Section",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self._order,
        ZIndex = 6,
    }, self._page)
    local bar = new("Frame", {
        Name = "Bar",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.new(0, 3, 0, 15),
        ZIndex = 7,
    }, section)
    corner(bar, 2)
    bgRole(bar, "accent")
    addGradient(bar, "accent2", "accentDark", 90, "accent")
    local lbl = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = tostring(title or ""),
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 12, 0, 0),
        Size = UDim2.new(1, -12, 1, 0),
        ZIndex = 7,
    }, section, W_BOLD)
    fgRole(lbl, "text")
    return section
end

-- Paragraph ------------------------------------------------------------------

function Tab:AddParagraph(title, desc)
    if type(title) == "table" then
        desc = title.Description or title.Desc or ""
        title = title.Title or title.Name or ""
    end
    local PAD = 14
    local BAR_SPACE = 10
    local TEXT_X = PAD + BAR_SPACE
    local TEXT_W = WIN_W - SIDEBAR_W - 16 - 12 - TEXT_X - PAD
    local titleText = tostring(title or "")
    local descText = tostring(desc or "")

    local row = makeCard(self._page, 58, "Frame")
    row.LayoutOrder = 0

    -- Teal notice accent bar (matches the reference notice card).
    local accentBar = new("Frame", {
        Name = "Accent",
        BackgroundColor3 = Theme.Success,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 8, 0.5, 0),
        Size = UDim2.new(0, 3, 1, -20),
        ZIndex = 8,
    }, row)
    corner(accentBar, 2)
    bgRole(accentBar, "success")

    local titleLabel = mkText({
        Name = "Title",
        BackgroundTransparency = 1,
        Text = titleText,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Position = UDim2.new(0, TEXT_X, 0, 10),
        Size = UDim2.new(1, -(TEXT_X + PAD), 0, 18),
        ZIndex = 7,
    }, row, W_SEMIBOLD)
    fgRole(titleLabel, "text")
    titleLabel:SetAttribute("VFg", "text")

    local descLabel = mkText({
        Name = "Description",
        BackgroundTransparency = 1,
        Text = descText,
        TextSize = 11,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        Position = UDim2.new(0, TEXT_X, 0, 32),
        Size = UDim2.new(1, -(TEXT_X + PAD), 0, 16),
        ZIndex = 7,
    }, row, W_MED)
    fgRole(descLabel, "textDim")
    descLabel:SetAttribute("VFg", "textDim")

    local function relayout()
        local th = math.max(18, measureTextHeight(titleLabel.Text, 13, TEXT_W))
        local dh = measureTextHeight(descLabel.Text, 11, TEXT_W)
        titleLabel.Size = UDim2.new(1, -(TEXT_X + PAD), 0, th)
        descLabel.Position = UDim2.new(0, TEXT_X, 0, 10 + th + 5)
        descLabel.Size = UDim2.new(1, -(TEXT_X + PAD), 0, math.max(dh, 14))
        row.Size = UDim2.new(1, 0, 0, 10 + th + 5 + math.max(dh, 14) + 12)
    end
    relayout()
    row.LayoutOrder = self._order + 1

    local handle = { _frame = row }
    function handle:SetDesc(text)
        descLabel.Text = tostring(text or "")
        relayout()
    end
    function handle:SetTitle(text)
        titleLabel.Text = tostring(text or "")
        relayout()
    end
    function handle:Destroy()
        row:Destroy()
    end
    registerElement(self, handle, "paragraph", titleText, row)
    return handle
end

-- Toggle ---------------------------------------------------------------------

function Tab:AddToggle(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Toggle"
    local desc = config.Description
    local hasDesc = type(desc) == "string" and desc ~= ""
    local height = rowHeight(desc, 50, 64)
    local win = self._window

    local row = makeCard(self._page, height, "TextButton")
    row.Name = "Toggle"
    row.AutoButtonColor = false
    row.Text = ""
    row.LayoutOrder = self._order + 1

    local nameLabel, descLabel, applyDesc = makeRowLabels(row, name, desc, 124)

    -- Keybind chip
    local kbChip = new("TextButton", {
        Name = "KeybindBox",
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = 0.25,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -68, 0.5, 0),
        Size = UDim2.new(0, 34, 0, 22),
        ZIndex = 8,
    }, row)
    corner(kbChip, 6)
    bgRole(kbChip, "surface2")
    local kbStroke = addStroke(kbChip, "strokeSoft", 1, 0.4)
    local kbLabel = mkText({
        Name = "Key",
        BackgroundTransparency = 1,
        Text = "+",
        TextSize = 11,
        TextColor3 = Theme.TextMuted,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 9,
    }, kbChip, W_BOLD)

    local track = new("Frame", {
        Name = "Track",
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.new(0, 44, 0, 24),
        ZIndex = 8,
    }, row)
    corner(track, 12)
    addStroke(track, "strokeSoft", 1, 0.45)
    local knob = new("Frame", {
        Name = "Knob",
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.new(0, 18, 0, 18),
        ZIndex = 9,
    }, track)
    corner(knob, 9)

    local state = false

    local function paint(animate)
        local goalTrack = state and Theme.Accent or Theme.TrackOff
        local goalKnobPos = state and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local goalKnobColor = state and Theme.White or Theme.Knob
        if animate then
            tween(track, FAST, { BackgroundColor3 = goalTrack })
            tween(knob, FAST, { Position = goalKnobPos, BackgroundColor3 = goalKnobColor })
        else
            track.BackgroundColor3 = goalTrack
            knob.Position = goalKnobPos
            knob.BackgroundColor3 = goalKnobColor
        end
    end

    local handle = { _frame = row }
    local function setValue(value, silent)
        value = value and true or false
        local changed = value ~= state
        state = value
        paint(changed)
        if changed and not silent then
            safeCall(config.Callback, state)
        end
    end

    -- Keybind capture
    local capturing = false
    local captureConn = nil
    local elemEntry

    local function paintChip()
        if not kbLabel.Parent then
            return
        end
        if capturing then
            kbLabel.Text = "..."
            kbLabel.TextColor3 = Theme.AccentBright
            kbStroke.Color = Theme.Accent
            kbStroke.Transparency = 0.1
        elseif elemEntry and elemEntry.key then
            kbLabel.Text = keyText(elemEntry.key)
            kbLabel.TextColor3 = Theme.Text
            kbStroke.Color = Theme.Stroke
            kbStroke.Transparency = 0.35
        else
            kbLabel.Text = "+"
            kbLabel.TextColor3 = Theme.TextMuted
            kbStroke.Color = Theme.StrokeSoft
            kbStroke.Transparency = 0.4
        end
    end

    local function stopCapture()
        capturing = false
        if captureConn then
            pcall(function()
                captureConn:Disconnect()
            end)
            captureConn = nil
        end
        paintChip()
    end

    kbChip.Activated:Connect(function()
        if capturing then
            stopCapture()
            return
        end
        capturing = true
        paintChip()
        captureConn = UserInputService.InputBegan:Connect(function(input, gp)
            if not capturing then
                return
            end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if gp then
                    return
                end
                local key = input.KeyCode
                if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
                    setElementKeybind(win, elemEntry, nil)
                elseif key == Enum.KeyCode.Escape then
                    -- cancel capture only
                elseif win._toggleKey and key == win._toggleKey then
                    showNotify({ Title = "Key already in use", Content = keyText(key) .. " toggles the interface", Duration = 3 })
                else
                    setElementKeybind(win, elemEntry, key)
                end
                stopCapture()
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                setElementKeybind(win, elemEntry, nil)
                stopCapture()
            end
        end)
    end)
    kbChip.MouseEnter:Connect(function()
        if not capturing then
            kbChip.BackgroundTransparency = 0
        end
    end)
    kbChip.MouseLeave:Connect(function()
        kbChip.BackgroundTransparency = 0.25
    end)

    addCardHover(row)
    row.Activated:Connect(function()
        setValue(not state)
    end)

    table.insert(win._themeHooks, function()
        if row.Parent then
            paint(false)
            paintChip()
        end
    end)

    state = config.Default == true
    paint(false)
    local entry = registerElement(self, handle, "toggle", name, row)
    entry.win = win
    elemEntry = entry
    entry.onKeyChanged = paintChip
    handle._element = entry
    paintChip()

    safeCall(config.Callback, state)

    function handle:Set(value, silent)
        setValue(value, silent)
    end
    function handle:SetValue(value, silent)
        setValue(value, silent)
    end
    function handle:Get()
        return state
    end
    function handle:Toggle()
        setValue(not state)
    end
    function handle:SetDesc(text)
        applyDesc(text)
    end
    function handle:Destroy()
        stopCapture()
        row:Destroy()
    end
    return handle
end

-- Button ---------------------------------------------------------------------

function Tab:AddButton(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Button"
    local desc = config.Description
    local height = rowHeight(desc, 46, 60)

    local row = makeCard(self._page, height, "TextButton")
    row.Name = "Button"
    row.AutoButtonColor = false
    row.Text = ""
    row.LayoutOrder = self._order + 1

    local nameLabel, descLabel, applyDesc = makeRowLabels(row, name, desc, 46, 46)

    local chevron = makeChevron(row, Theme.TextMuted, 8, 12, 2, false, 8)
    chevron.AnchorPoint = Vector2.new(1, 0.5)
    chevron.Position = UDim2.new(1, -14, 0.5, 0)

    local function paintButtonChevron(color)
        for _, ch in ipairs(chevron:GetChildren()) do
            if ch:IsA("Frame") then
                ch.BackgroundColor3 = color
            end
        end
    end

    row.MouseEnter:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface2 })
        paintButtonChevron(Theme.AccentBright)
        tween(chevron, FAST, { Position = UDim2.new(1, -10, 0.5, 0) })
    end)
    row.MouseLeave:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface })
        paintButtonChevron(Theme.TextMuted)
        tween(chevron, FAST, { Position = UDim2.new(1, -14, 0.5, 0) })
    end)

    row.Activated:Connect(function()
        task.spawn(safeCall, config.Callback)
    end)

    local handle = { _frame = row }
    function handle:SetDesc(text)
        applyDesc(text)
    end
    function handle:Destroy()
        row:Destroy()
    end
    registerElement(self, handle, "button", name, row)
    return handle
end

-- TextBox --------------------------------------------------------------------

function Tab:AddTextBox(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Input"

    local row = makeCard(self._page, 54, "Frame")
    row.Name = "TextBox"
    row.LayoutOrder = self._order + 1

    local nameLabel = mkText({
        Name = "Name",
        BackgroundTransparency = 1,
        Text = tostring(name),
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 14, 0.5, 0),
        Size = UDim2.new(1, -236, 0, 18),
        ZIndex = 7,
    }, row, W_SEMIBOLD)
    fgRole(nameLabel, "text")
    nameLabel:SetAttribute("VFg", "text")

    local boxWrap = new("Frame", {
        Name = "InputWrap",
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.new(0, 198, 0, 32),
        ZIndex = 7,
    }, row)
    corner(boxWrap, 9)
    bgRole(boxWrap, "track")
    local boxStroke = addStroke(boxWrap, "strokeSoft", 1, 0.45)

    local box = new("TextBox", {
        Name = "Input",
        BackgroundTransparency = 1,
        FontFace = getFont(W_MED),
        Text = tostring(config.Default or ""),
        PlaceholderText = tostring(config.Placeholder or ""),
        PlaceholderColor3 = Theme.TextMuted,
        TextColor3 = Theme.Text,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -20, 1, 0),
        ZIndex = 8,
    }, boxWrap)
    box:SetAttribute("VFg", "text")

    local state = box.Text
    local suppress = false

    local function fire()
        state = box.Text
        safeCall(config.Callback, state)
    end

    box.Focused:Connect(function()
        tween(boxStroke, FAST, { Color = Theme.Accent, Transparency = 0 })
        if config.ClearOnFocus then
            box.Text = ""
        end
    end)
    box.FocusLost:Connect(function()
        tween(boxStroke, FAST, { Color = Theme.StrokeSoft, Transparency = 0.3 })
        if not suppress then
            fire()
        end
    end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        if suppress then
            return
        end
        fire()
    end)

    local handle = { _frame = row }
    function handle:Set(text, silent)
        suppress = true
        box.Text = tostring(text or "")
        suppress = false
        state = box.Text
        if not silent then
            safeCall(config.Callback, state)
        end
    end
    function handle:Get()
        return state
    end
    function handle:Destroy()
        row:Destroy()
    end
    registerElement(self, handle, "textbox", name, row)
    return handle
end


-- ============================================================================
-- Tab element: Dropdown (single + multi select)
-- ============================================================================

local function normalizeOptions(options)
    local out = {}
    if type(options) ~= "table" then
        return out
    end
    local n = #options
    for i = 1, n do
        local v = options[i]
        if v ~= nil then
            out[#out + 1] = { value = v, label = tostring(v) }
        end
    end
    local keys = {}
    for k in pairs(options) do
        local isArrayKey = type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)
        if not isArrayKey then
            keys[#keys + 1] = k
        end
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    for _, k in ipairs(keys) do
        out[#out + 1] = { value = k, label = tostring(k) }
    end
    return out
end

function Tab:AddDropdown(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Dropdown"
    local desc = config.Description
    local multi = config.MultiSelect == true
    local height = rowHeight(desc, 50, 64)
    local win = self._window

    local items = normalizeOptions(config.Options)
    local labelByValue = {}
    local function rebuildLabelMap()
        labelByValue = {}
        for _, item in ipairs(items) do
            labelByValue[item.value] = item.label
        end
    end
    rebuildLabelMap()

    local row = makeCard(self._page, height, "TextButton")
    row.Name = "Dropdown"
    row.AutoButtonColor = false
    row.Text = ""
    row.LayoutOrder = self._order + 1

    local nameLabel, descLabel, applyDesc = makeRowLabels(row, name, desc, 226)

    local selector = new("Frame", {
        Name = "Selector",
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.new(0, 196, 0, 30),
        ZIndex = 8,
    }, row)
    corner(selector, 9)
    bgRole(selector, "track")
    local selectorStroke = addStroke(selector, "strokeSoft", 1, 0.45)

    local valueLabel = mkText({
        Name = "Value",
        BackgroundTransparency = 1,
        Text = "",
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -32, 1, 0),
        ZIndex = 9,
    }, selector, W_MED)

    local chevron = makeChevron(selector, Theme.TextMuted, 10, 8, 2, true, 9)
    chevron.AnchorPoint = Vector2.new(1, 0.5)
    chevron.Position = UDim2.new(1, -11, 0.5, 0)

    local currentValue = nil
    local selectedSet = {}
    local selectedList = {}

    local function addSelected(value)
        if not selectedSet[value] then
            selectedSet[value] = true
            selectedList[#selectedList + 1] = value
        end
    end
    local function removeSelected(value)
        if selectedSet[value] then
            selectedSet[value] = nil
            local idx = table.find(selectedList, value)
            if idx then
                table.remove(selectedList, idx)
            end
        end
    end
    local function copySelected()
        local out = {}
        for i = 1, #selectedList do
            out[i] = selectedList[i]
        end
        return out
    end

    local function updateDisplay()
        if multi then
            local labels = {}
            for _, v in ipairs(selectedList) do
                labels[#labels + 1] = labelByValue[v] or tostring(v)
            end
            if #labels == 0 then
                valueLabel.Text = "None"
                valueLabel.TextColor3 = Theme.TextMuted
            elseif #labels <= 2 then
                valueLabel.Text = table.concat(labels, ", ")
                valueLabel.TextColor3 = Theme.Text
            else
                valueLabel.Text = tostring(#labels) .. " selected"
                valueLabel.TextColor3 = Theme.Text
            end
        else
            if currentValue == nil then
                valueLabel.Text = "Select..."
                valueLabel.TextColor3 = Theme.TextMuted
            else
                valueLabel.Text = labelByValue[currentValue] or tostring(currentValue)
                valueLabel.TextColor3 = Theme.Text
            end
        end
    end

    local handle = { _frame = row }
    local popupFrame = nil
    local backdrop = nil
    local optionRows = {}
    local paintAll = nil

    local function closePopup()
        if popupFrame then
            popupFrame:Destroy()
            popupFrame = nil
        end
        if backdrop then
            backdrop:Destroy()
            backdrop = nil
        end
        optionRows = {}
        paintAll = nil
        if win._popupCloser == closePopup then
            win._popupCloser = nil
        end
    end

    local function fire()
        if multi then
            safeCall(config.Callback, copySelected())
        else
            safeCall(config.Callback, currentValue)
        end
    end

    local function openPopup()
        if popupFrame or win._destroyed then
            return
        end
        if win._popupCloser then
            win._popupCloser()
        end
        win._popupCloser = closePopup

        local overlay = win._overlayGui
        backdrop = new("TextButton", {
            Name = "DropdownBackdrop",
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 10,
        }, overlay)
        backdrop.Activated:Connect(closePopup)

        local popupWidth = math.max(220, math.floor(selector.AbsoluteSize.X or 196))
        local rowH = 30
        local gap = 3
        local listPad = 12
        local hasSearch = #items > 6
        local searchH = hasSearch and 38 or 0

        popupFrame = new("Frame", {
            Name = "DropdownPopup",
            BackgroundColor3 = Theme.Surface,
            BorderSizePixel = 0,
            ZIndex = 11,
            ClipsDescendants = true,
            Active = true,
        }, overlay)
        corner(popupFrame, 12)
        bgRole(popupFrame, "surface")
        addStroke(popupFrame, "stroke", 1, 0.1)

        local searchBox = nil
        if hasSearch then
            local searchWrap = new("Frame", {
                Name = "SearchWrap",
                BackgroundColor3 = Theme.Surface2,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 8, 0, 7),
                Size = UDim2.new(1, -16, 0, 28),
                ZIndex = 12,
            }, popupFrame)
            corner(searchWrap, 7)
            bgRole(searchWrap, "surface2")
            searchBox = new("TextBox", {
                Name = "Search",
                BackgroundTransparency = 1,
                FontFace = getFont(W_MED),
                Text = "",
                PlaceholderText = "Search options...",
                PlaceholderColor3 = Theme.TextMuted,
                TextColor3 = Theme.Text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                Position = UDim2.new(0, 10, 0, 0),
                Size = UDim2.new(1, -20, 1, 0),
                ZIndex = 13,
            }, searchWrap)
        end

        local list = new("ScrollingFrame", {
            Name = "Options",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, searchH),
            Size = UDim2.new(1, 0, 0, 44),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Stroke,
            ScrollBarImageTransparency = 0.2,
            ElasticBehavior = Enum.ElasticBehavior.Never,
            ZIndex = 12,
        }, popupFrame)
        new("UIListLayout", {
            Padding = UDim.new(0, gap),
            SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
        }, list)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 6),
            PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 6),
            PaddingBottom = UDim.new(0, 6),
        }, list)

        local function contentHeight(visibleCount)
            local n = math.max(visibleCount, 0)
            return n * rowH + math.max(n - 1, 0) * gap + listPad
        end

        local function positionPopup(popupH)
            -- Selector.AbsolutePosition is in screen space; popupFrame.Position is
            -- relative to the overlay ScreenGui, so convert through its origin.
            local ovPos = overlay.AbsolutePosition
            local ovSize = overlay.AbsoluteSize
            local vp = viewportSize()
            local viewW = (ovSize and ovSize.X > 1) and ovSize.X or vp.X
            local viewH = (ovSize and ovSize.Y > 1) and ovSize.Y or vp.Y
            popupFrame.Size = UDim2.new(0, popupWidth, 0, popupH)
            local absPos = selector.AbsolutePosition
            local absSize = selector.AbsoluteSize
            local minX = ovPos.X + 8
            local maxX = ovPos.X + viewW - popupWidth - 8
            local minY = ovPos.Y + 8
            local maxY = ovPos.Y + viewH - popupH - 8
            local px = math.clamp(absPos.X + absSize.X - popupWidth, minX, math.max(minX, maxX))
            local py = absPos.Y + absSize.Y + 4
            if py + popupH > maxY then
                py = absPos.Y - popupH - 4
            end
            py = math.clamp(py, minY, math.max(minY, maxY))
            popupFrame.Position = UDim2.fromOffset(px - ovPos.X, py - ovPos.Y)
        end

        local function refreshPopupSize()
            local visibleCount = 0
            for _, entry in ipairs(optionRows) do
                if entry.button.Visible then
                    visibleCount = visibleCount + 1
                end
            end
            local listH = math.clamp(contentHeight(visibleCount), 44, 228)
            list.Size = UDim2.new(1, 0, 0, listH)
            positionPopup(searchH + listH)
        end

        local function paintOption(entry)
            local isSelected
            if multi then
                isSelected = selectedSet[entry.value] == true
            else
                isSelected = entry.value == currentValue
            end
            if entry.check then
                entry.check.BackgroundTransparency = isSelected and 0 or 1
                entry.check.BackgroundColor3 = Theme.Accent
                entry.checkStroke.Transparency = isSelected and 1 or 0
                entry.checkMark.Visible = isSelected
            end
            entry.label.TextColor3 = isSelected and Theme.AccentBright or Theme.TextDim
            entry.selected = isSelected
        end

        paintAll = function()
            for _, entry in ipairs(optionRows) do
                paintOption(entry)
            end
        end

        for idx, item in ipairs(items) do
            local optionBtn = new("TextButton", {
                Name = "Option",
                BackgroundColor3 = Theme.Surface2,
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Text = "",
                Size = UDim2.new(1, 0, 0, rowH),
                LayoutOrder = idx,
                ZIndex = 13,
            }, list)
            corner(optionBtn, 6)

            local entry = { value = item.value, labelText = item.label, button = optionBtn }

            if multi then
                local check = new("Frame", {
                    Name = "Check",
                    BackgroundColor3 = Theme.Accent,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 9, 0.5, -8),
                    Size = UDim2.new(0, 16, 0, 16),
                    ZIndex = 14,
                }, optionBtn)
                corner(check, 4)
                local checkStroke = addStroke(check, "stroke", 1, 0.2)
                local checkMark = new("Frame", {
                    Name = "Mark",
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0),
                    ZIndex = 15,
                    Visible = false,
                }, check)
                local markShort = new("Frame", {
                    Name = "MarkShort",
                    BackgroundColor3 = Theme.White,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0.5, -3, 0.5, 2),
                    Size = UDim2.new(0, 2, 0, 5),
                    Rotation = -45,
                    ZIndex = 16,
                }, checkMark)
                corner(markShort, 1)
                local markLong = new("Frame", {
                    Name = "MarkLong",
                    BackgroundColor3 = Theme.White,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0.5, 2, 0.5, -1),
                    Size = UDim2.new(0, 2, 0, 9),
                    Rotation = 45,
                    ZIndex = 16,
                }, checkMark)
                corner(markLong, 1)
                entry.check = check
                entry.checkStroke = checkStroke
                entry.checkMark = checkMark
            end

            local label = mkText({
                Name = "Label",
                BackgroundTransparency = 1,
                Text = item.label,
                TextSize = 11,
                TextColor3 = Theme.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Position = UDim2.new(0, multi and 33 or 10, 0, 0),
                Size = UDim2.new(1, multi and -43 or -20, 1, 0),
                ZIndex = 14,
            }, optionBtn, W_MED)
            entry.label = label

            optionBtn.MouseEnter:Connect(function()
                optionBtn.BackgroundTransparency = 0
                optionBtn.BackgroundColor3 = Theme.Surface2
                if not entry.selected then
                    label.TextColor3 = Theme.Text
                end
            end)
            optionBtn.MouseLeave:Connect(function()
                optionBtn.BackgroundTransparency = 1
                if not entry.selected then
                    label.TextColor3 = Theme.TextDim
                end
            end)

            optionBtn.Activated:Connect(function()
                if multi then
                    if selectedSet[item.value] then
                        removeSelected(item.value)
                    else
                        addSelected(item.value)
                    end
                    updateDisplay()
                    if paintAll then
                        paintAll()
                    end
                    fire()
                else
                    currentValue = item.value
                    updateDisplay()
                    if paintAll then
                        paintAll()
                    end
                    fire()
                    closePopup()
                end
            end)

            optionRows[#optionRows + 1] = entry
        end

        if #optionRows == 0 then
            local emptyLbl = mkText({
                Name = "Empty",
                BackgroundTransparency = 1,
                Text = "No options",
                TextSize = 11,
                TextColor3 = Theme.TextMuted,
                Size = UDim2.new(1, 0, 0, 32),
                ZIndex = 13,
            }, list, W_MED)
            fgRole(emptyLbl, "textMuted")
            list.Size = UDim2.new(1, 0, 0, 44)
            positionPopup(searchH + 44)
        else
            refreshPopupSize()
        end

        paintAll()

        if searchBox then
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                local q = string.lower(trim(searchBox.Text))
                for _, entry in ipairs(optionRows) do
                    entry.button.Visible = q == "" or string.find(string.lower(entry.labelText), q, 1, true) ~= nil
                end
                refreshPopupSize()
            end)
        end
    end

    addCardHover(row)
    row.MouseEnter:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface2 })
        tween(selectorStroke, FAST, { Color = Theme.Accent, Transparency = 0.2 })
    end)
    row.MouseLeave:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface })
        tween(selectorStroke, FAST, { Color = Theme.StrokeSoft, Transparency = 0.35 })
    end)
    row.Activated:Connect(openPopup)

    table.insert(win._themeHooks, function()
        if selector.Parent then
            updateDisplay()
        end
    end)

    if multi then
        if type(config.Default) == "table" then
            for _, v in ipairs(config.Default) do
                addSelected(v)
            end
        elseif config.Default ~= nil then
            addSelected(config.Default)
        end
    else
        if config.Default ~= nil then
            currentValue = config.Default
        elseif #items > 0 then
            currentValue = items[1].value
        end
    end
    updateDisplay()
    registerElement(self, handle, "dropdown", name, row)
    fire()

    function handle:Set(value, silent)
        if multi then
            selectedSet = {}
            selectedList = {}
            if type(value) == "table" then
                for _, v in ipairs(value) do
                    addSelected(v)
                end
            elseif value ~= nil then
                addSelected(value)
            end
        else
            currentValue = value
        end
        updateDisplay()
        if popupFrame and paintAll then
            paintAll()
        end
        if not silent then
            fire()
        end
    end
    function handle:Get()
        if multi then
            return copySelected()
        end
        return currentValue
    end
    function handle:SetOptions(options)
        items = normalizeOptions(options)
        rebuildLabelMap()
        closePopup()
        updateDisplay()
    end
    function handle:Open()
        openPopup()
    end
    function handle:Close()
        closePopup()
    end
    function handle:SetDesc(text)
        applyDesc(text)
    end
    function handle:Destroy()
        closePopup()
        row:Destroy()
    end
    return handle
end

-- ============================================================================
-- Tab element: Slider
-- ============================================================================

function Tab:AddSlider(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Slider"
    local desc = config.Description
    local hasDesc = type(desc) == "string" and desc ~= ""
    local minV = tonumber(config.Min) or 0
    local maxV = tonumber(config.Max) or 100
    if maxV < minV then
        minV, maxV = maxV, minV
    end
    local step = tonumber(config.Increment) or tonumber(config.Rounding) or 1
    if step <= 0 then
        step = 1
    end
    local height = hasDesc and 78 or 62
    local win = self._window

    local row = makeCard(self._page, height, "Frame")
    row.Name = "Slider"
    row.LayoutOrder = self._order + 1

    local nameLabel = mkText({
        Name = "Name",
        BackgroundTransparency = 1,
        Text = tostring(name),
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0, hasDesc and 9 or 8),
        Size = UDim2.new(1, -104, 0, 18),
        ZIndex = 7,
    }, row, W_SEMIBOLD)
    fgRole(nameLabel, "text")
    nameLabel:SetAttribute("VFg", "text")

    local descLabel = mkText({
        Name = "Description",
        BackgroundTransparency = 1,
        Text = hasDesc and desc or "",
        TextSize = 11,
        TextColor3 = Theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0, 29),
        Size = UDim2.new(1, -28, 0, 15),
        Visible = hasDesc,
        ZIndex = 7,
    }, row, W_MED)
    fgRole(descLabel, "textMuted")
    descLabel:SetAttribute("VFg", "textMuted")

    local valueLabel = new("TextLabel", {
        Name = "Value",
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        Text = "",
        FontFace = getFont(W_BOLD),
        TextSize = 10,
        TextColor3 = Theme.AccentBright,
        TextXAlignment = Enum.TextXAlignment.Center,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, hasDesc and 8 or 7),
        Size = UDim2.new(0, 62, 0, 22),
        ZIndex = 8,
    }, row)
    corner(valueLabel, 6)
    bgRole(valueLabel, "surface2")
    fgRole(valueLabel, "accent2")
    addStroke(valueLabel, "strokeSoft", 1, 0.4)

    local trackArea = new("Frame", {
        Name = "TrackArea",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 0, hasDesc and 54 or 38),
        Size = UDim2.new(1, -28, 0, 20),
        ZIndex = 7,
    }, row)

    local function applyDesc(text)
        local body = text == nil and "" or tostring(text)
        local show = body ~= ""
        descLabel.Text = body
        descLabel.Visible = show
        if show then
            nameLabel.Position = UDim2.new(0, 14, 0, 9)
            valueLabel.Position = UDim2.new(1, -14, 0, 8)
            trackArea.Position = UDim2.new(0, 14, 0, 54)
            row.Size = UDim2.new(1, 0, 0, 78)
        else
            nameLabel.Position = UDim2.new(0, 14, 0, 8)
            valueLabel.Position = UDim2.new(1, -14, 0, 7)
            trackArea.Position = UDim2.new(0, 14, 0, 38)
            row.Size = UDim2.new(1, 0, 0, 62)
        end
    end

    local trackBar = new("Frame", {
        Name = "Track",
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 6),
        ZIndex = 7,
    }, trackArea)
    corner(trackBar, 3)
    bgRole(trackBar, "track")
    addStroke(trackBar, "strokeSoft", 1, 0.5)

    local fill = new("Frame", {
        Name = "Fill",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0, 0, 1, 0),
        ZIndex = 8,
    }, trackBar)
    corner(fill, 3)
    bgRole(fill, "accent")
    addGradient(fill, "accent", "accent2", 0)

    local knob = new("Frame", {
        Name = "Knob",
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 16, 0, 16),
        ZIndex = 9,
    }, trackArea)
    corner(knob, 8)
    local knobStroke = addStroke(knob, "accent", 2, 0)
    local knobDot = new("Frame", {
        Name = "Dot",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 6, 0, 6),
        ZIndex = 10,
    }, knob)
    corner(knobDot, 3)
    bgRole(knobDot, "accent")

    local hit = new("TextButton", {
        Name = "TrackHit",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
        ZIndex = 11,
    }, trackArea)

    local state = minV

    local function snap(value)
        local clamped = math.clamp(tonumber(value) or minV, minV, maxV)
        local snapped = math.floor((clamped - minV) / step + 0.5) * step + minV
        snapped = math.clamp(snapped, minV, maxV)
        if step >= 1 and math.abs(snapped - math.floor(snapped + 0.5)) < 1e-6 then
            snapped = math.floor(snapped + 0.5)
        end
        return snapped
    end

    local function paint()
        local alpha = 0
        if maxV > minV then
            alpha = math.clamp((state - minV) / (maxV - minV), 0, 1)
        end
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        valueLabel.Text = numText(state)
    end

    local function setValue(value, silent)
        local snapped = snap(value)
        local changed = math.abs(snapped - state) > 1e-9
        state = snapped
        paint()
        if changed and not silent then
            safeCall(config.Callback, state)
        end
    end

    local dragging = false
    local moveConn = nil
    local endConn = nil
    local function stopDrag()
        dragging = false
        if moveConn then
            moveConn:Disconnect()
            moveConn = nil
        end
        if endConn then
            endConn:Disconnect()
            endConn = nil
        end
    end
    local function updateFromX(x)
        local abs = trackArea.AbsolutePosition
        local size = trackArea.AbsoluteSize
        if not size or size.X <= 0 then
            return
        end
        local alpha = math.clamp((x - abs.X) / size.X, 0, 1)
        setValue(minV + (maxV - minV) * alpha, false)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            stopDrag()
            dragging = true
            updateFromX(input.Position.X)
            moveConn = UserInputService.InputChanged:Connect(function(moveInput)
                if dragging and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
                    updateFromX(moveInput.Position.X)
                end
            end)
            endConn = UserInputService.InputEnded:Connect(function(endInput)
                if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    stopDrag()
                end
            end)
        end
    end)

    hit.MouseEnter:Connect(function()
        tween(trackBar, FAST, { BackgroundColor3 = Theme.Elevated })
    end)
    hit.MouseLeave:Connect(function()
        tween(trackBar, FAST, { BackgroundColor3 = Theme.TrackOff })
    end)

    table.insert(win._themeHooks, function()
        if row.Parent then
            paint()
        end
    end)

    if config.Default ~= nil then
        state = snap(config.Default)
    else
        state = snap(minV)
    end
    paint()
    local handle = { _frame = row }
    registerElement(self, handle, "slider", name, row)
    safeCall(config.Callback, state)

    function handle:Set(value, silent)
        setValue(value, silent)
    end
    function handle:Get()
        return state
    end
    function handle:SetDesc(text)
        applyDesc(text)
    end
    function handle:Destroy()
        stopDrag()
        row:Destroy()
    end
    return handle
end


-- ============================================================================
-- Persistence: configs + settings
-- ============================================================================

local ConfigDir = nil

local function getConfigDir()
    if ConfigDir ~= nil then
        return ConfigDir
    end
    if makefolder and isfolder then
        pcall(function()
            if not isfolder("Vanta") then
                makefolder("Vanta")
            end
            if not isfolder("Vanta/configs") then
                makefolder("Vanta/configs")
            end
        end)
        local ok, exists = pcall(isfolder, "Vanta/configs")
        ConfigDir = (ok and exists) and "Vanta/configs" or ""
    else
        ConfigDir = ""
    end
    return ConfigDir
end

local function safeFileName(name)
    local out = string.gsub(tostring(name or ""), "[^%w%-_ ]", "")
    out = trim(out)
    if out == "" then
        out = "config"
    end
    return out
end

local function configPath(name)
    local dir = getConfigDir()
    if dir ~= "" then
        return dir .. "/" .. safeFileName(name) .. ".json"
    end
    return "Vanta_" .. safeFileName(name) .. ".json"
end

local function settingsPath()
    local dir = getConfigDir()
    if dir ~= "" then
        return dir .. "/settings.json"
    end
    return "Vanta_settings.json"
end

local function readFileSafe(path)
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return nil
    end
    local ok, exists = pcall(isfile, path)
    if not ok or not exists then
        return nil
    end
    local ok2, data = pcall(readfile, path)
    if ok2 and type(data) == "string" then
        return data
    end
    return nil
end

Library._settings = {
    blur = false,
    autoload = nil,
}

local function listConfigs()
    local out = {}
    local dir = getConfigDir()
    if type(listfiles) == "function" and dir ~= "" then
        local ok, files = pcall(listfiles, dir)
        if ok and type(files) == "table" then
            for _, p in ipairs(files) do
                local base = string.match(tostring(p), "([^\\/]+)%.json$")
                if base and base ~= "settings" then
                    out[#out + 1] = base
                end
            end
        end
    end
    table.sort(out)
    return out
end

local function collectConfig(win)
    local out = { version = 1, elements = {} }
    for _, e in ipairs(Library._elements) do
        if e.win == win and e.kind ~= "button" and e.kind ~= "paragraph" then
            local ok, val = pcall(e.handle.Get, e.handle)
            if ok then
                local rec = {
                    kind = e.kind,
                    name = e.name,
                    value = val,
                }
                if e.kind == "toggle" and e.key then
                    rec.key = serialiseKey(e.key)
                end
                out.elements[tostring(e.id)] = rec
            end
        end
    end
    return out
end

local function saveConfig(win, name)
    if type(writefile) ~= "function" then
        return false, "writefile is not available in this executor"
    end
    local data = collectConfig(win)
    local okEnc, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not okEnc or type(json) ~= "string" then
        return false, "failed to encode config"
    end
    local path = configPath(name)
    local ok, err = pcall(writefile, path, json)
    if not ok then
        return false, tostring(err)
    end
    return true, path
end

local function applyConfig(win, data)
    if type(data) ~= "table" or type(data.elements) ~= "table" then
        return 0, 0
    end
    local applied, skipped = 0, 0
    for _, e in ipairs(Library._elements) do
        if e.win == win then
            local rec = data.elements[tostring(e.id)]
            if type(rec) == "table" and rec.kind == e.kind then
                if e.kind == "toggle" or e.kind == "slider" or e.kind == "dropdown" or e.kind == "textbox" then
                    if rec.value ~= nil then
                        local ok = pcall(function()
                            e.handle:Set(rec.value)
                        end)
                        if ok then
                            applied = applied + 1
                        else
                            skipped = skipped + 1
                        end
                    end
                end
                if e.kind == "toggle" and type(rec.key) == "string" then
                    local key = deserialiseKey(rec.key)
                    if key then
                        setElementKeybind(win, e, key)
                    end
                end
            elseif type(rec) == "table" then
                skipped = skipped + 1
            end
        end
    end
    return applied, skipped
end

local function loadConfig(win, name)
    local src = readFileSafe(configPath(name))
    if not src then
        return false, "config not found"
    end
    local okDec, data = pcall(function()
        return HttpService:JSONDecode(src)
    end)
    if not okDec or type(data) ~= "table" then
        return false, "config file is not valid JSON"
    end
    return applyConfig(win, data)
end

saveWindowSettings = function(win)
    if type(writefile) ~= "function" then
        return
    end
    local data = {
        theme = ThemeName,
        customAccent = colorToHex(ActiveCustomAccent) or "",
        blur = (win and win._blurEnabled == true) or false,
        autoload = Library._settings.autoload or "",
    }
    local okEnc, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if okEnc and type(json) == "string" then
        pcall(writefile, settingsPath(), json)
    end
end

-- Load persisted settings before any window is built.
do
    local src = readFileSafe(settingsPath())
    if src then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(src)
        end)
        if ok and type(data) == "table" then
            Library._settings.blur = data.blur == true
            if type(data.autoload) == "string" and data.autoload ~= "" then
                Library._settings.autoload = data.autoload
            else
                Library._settings.autoload = nil
            end
            if type(data.theme) == "string" and data.theme ~= "" then
                local custom = type(data.customAccent) == "string" and #data.customAccent > 0 and hexToColor(data.customAccent) or false
                applyTheme(data.theme, custom)
            end
        end
    end
end

-- ============================================================================
-- Config modal
-- ============================================================================

local function miniBtn(parent, text, width, primary)
    local btn = new("TextButton", {
        Name = "MiniBtn",
        BackgroundColor3 = primary and Theme.Accent or Theme.Surface2,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = text,
        FontFace = getFont(W_SEMIBOLD),
        TextSize = 9,
        TextColor3 = primary and Theme.OnAccent or Theme.Text,
        Size = UDim2.new(0, width, 0, 24),
        ZIndex = 46,
    }, parent)
    corner(btn, 7)
    if primary then
        bgRole(btn, "accent")
        fgRole(btn, "onAccent")
    else
        bgRole(btn, "surface2")
        fgRole(btn, "text")
        addStroke(btn, "strokeSoft", 1, 0.35)
    end
    return btn
end

openConfigModal = function(win)
    openModal(win, {
        Title = "Configs",
        Subtitle = "Save, load and auto-load your settings",
        Width = 470,
        Height = 412,
        Build = function(body, closeFn)
            local nameWrap = new("Frame", {
                Name = "NameWrap",
                BackgroundColor3 = Theme.Surface,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 18, 0, 6),
                Size = UDim2.new(1, -152, 0, 32),
                ZIndex = 44,
            }, body)
            corner(nameWrap, 8)
            bgRole(nameWrap, "surface")
            addStroke(nameWrap, "strokeSoft", 1, 0.3)
            local nameBox = new("TextBox", {
                Name = "ConfigName",
                BackgroundTransparency = 1,
                FontFace = getFont(W_MED),
                Text = "",
                PlaceholderText = "Config name (e.g. farm-night)",
                PlaceholderColor3 = Theme.TextMuted,
                TextColor3 = Theme.Text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                Position = UDim2.new(0, 10, 0, 0),
                Size = UDim2.new(1, -20, 1, 0),
                ZIndex = 45,
            }, nameWrap)

            local saveBtn = modalButton(body, "Save Config", true, 1)
            saveBtn.Name = "SaveConfig"
            saveBtn.AnchorPoint = Vector2.new(1, 0)
            saveBtn.Position = UDim2.new(1, -18, 0, 6)
            saveBtn.Size = UDim2.new(0, 118, 0, 32)

            local statusLbl = mkText({
                Name = "Status",
                BackgroundTransparency = 1,
                Text = "",
                TextSize = 10,
                TextColor3 = Theme.TextMuted,
                TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.new(0, 20, 0, 44),
                Size = UDim2.new(1, -40, 0, 14),
                ZIndex = 44,
            }, body, W_MED)
            fgRole(statusLbl, "textMuted")

            local list = new("ScrollingFrame", {
                Name = "ConfigList",
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 18, 0, 66),
                Size = UDim2.new(1, -36, 1, -72),
                CanvasSize = UDim2.new(0, 0, 0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = Theme.Stroke,
                ScrollBarImageTransparency = 0.2,
                ElasticBehavior = Enum.ElasticBehavior.Never,
                ZIndex = 44,
            }, body)
            new("UIListLayout", {
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
                FillDirection = Enum.FillDirection.Vertical,
            }, list)
            new("UIPadding", {
                PaddingTop = UDim.new(0, 2),
                PaddingBottom = UDim.new(0, 8),
            }, list)

            local refresh

            local function setStatus(text)
                if statusLbl.Parent then
                    statusLbl.Text = text
                end
            end

            local function doSave()
                local cname = trim(nameBox.Text)
                if cname == "" then
                    showNotify({ Title = "Name required", Content = "Type a config name first", Duration = 2.5 })
                    return
                end
                local ok, res = saveConfig(win, cname)
                if ok then
                    showNotify({ Title = "Config saved", Content = cname .. "  •  " .. tostring(res), Duration = 3 })
                    nameBox.Text = ""
                else
                    showNotify({ Title = "Save failed", Content = tostring(res), Duration = 3.5 })
                end
                refresh()
            end

            refresh = function()
                for _, ch in ipairs(list:GetChildren()) do
                    if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then
                        ch:Destroy()
                    end
                end
                local names = listConfigs()
                local dir = getConfigDir()
                local auto = Library._settings.autoload
                setStatus("Auto-load: " .. tostring(auto or "None") .. "   •   Storage: " .. (dir ~= "" and "Vanta/configs" or "workspace root"))
                if #names == 0 then
                    local empty = mkText({
                        Name = "Empty",
                        BackgroundTransparency = 1,
                        Text = "No saved configs yet. Name it above and press Enter or Save Config.",
                        TextSize = 11,
                        TextColor3 = Theme.TextMuted,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextWrapped = true,
                        Size = UDim2.new(1, -20, 0, 44),
                        LayoutOrder = 1,
                        ZIndex = 45,
                    }, list, W_MED)
                    fgRole(empty, "textMuted")
                    return
                end
                for i, cname in ipairs(names) do
                    local row = new("Frame", {
                        Name = "Config_" .. cname,
                        BackgroundColor3 = Theme.Surface,
                        BorderSizePixel = 0,
                        Size = UDim2.new(1, 0, 0, 36),
                        LayoutOrder = i,
                        ZIndex = 45,
                    }, list)
                    corner(row, 9)
                    bgRole(row, "surface")
                    addStroke(row, "strokeSoft", 1, 0.4)

                    local isAuto = (auto == cname)
                    local lbl = mkText({
                        Name = "ConfigLabel",
                        BackgroundTransparency = 1,
                        Text = cname,
                        TextSize = 11,
                        TextColor3 = Theme.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Position = UDim2.new(0, 11, 0, 0),
                        Size = UDim2.new(1, -160, 1, 0),
                        ZIndex = 46,
                    }, row, W_SEMIBOLD)
                    fgRole(lbl, "text")

                    local autoBtn = miniBtn(row, "Auto", 42, isAuto)
                    autoBtn.AnchorPoint = Vector2.new(1, 0.5)
                    autoBtn.Position = UDim2.new(1, -6, 0.5, 0)

                    local loadBtn = miniBtn(row, "Load", 44, false)
                    loadBtn.AnchorPoint = Vector2.new(1, 0.5)
                    loadBtn.Position = UDim2.new(1, -52, 0.5, 0)

                    local delBtn = miniBtn(row, "Del", 36, false)
                    delBtn.AnchorPoint = Vector2.new(1, 0.5)
                    delBtn.Position = UDim2.new(1, -100, 0.5, 0)

                    delBtn.Activated:Connect(function()
                        if type(delfile) ~= "function" then
                            showNotify({ Title = "Delete failed", Content = "delfile unavailable", Duration = 3 })
                            return
                        end
                        local ok = pcall(delfile, configPath(cname))
                        if ok then
                            if Library._settings.autoload == cname then
                                Library._settings.autoload = nil
                                saveWindowSettings(win)
                            end
                            showNotify({ Title = "Config deleted", Content = cname, Duration = 2.5 })
                        else
                            showNotify({ Title = "Delete failed", Content = cname, Duration = 3 })
                        end
                        refresh()
                    end)

                    loadBtn.Activated:Connect(function()
                        local applied, skipped = loadConfig(win, cname)
                        if type(applied) ~= "number" then
                            showNotify({ Title = "Load failed", Content = tostring(skipped), Duration = 3.5 })
                        else
                            showNotify({
                                Title = "Config loaded",
                                Content = cname .. "  •  " .. tostring(applied) .. " applied" .. (skipped > 0 and (", " .. tostring(skipped) .. " skipped") or ""),
                                Duration = 3.5,
                            })
                        end
                        refresh()
                    end)

                    autoBtn.Activated:Connect(function()
                        if Library._settings.autoload == cname then
                            Library._settings.autoload = nil
                            showNotify({ Title = "Auto-load disabled", Content = cname, Duration = 2.5 })
                        else
                            Library._settings.autoload = cname
                            showNotify({ Title = "Auto-load enabled", Content = cname .. " loads after inject", Duration = 2.5 })
                        end
                        saveWindowSettings(win)
                        refresh()
                    end)
                end
            end

            saveBtn.Activated:Connect(doSave)
            nameBox.FocusLost:Connect(function(enterPressed)
                if enterPressed and saveBtn.Parent then
                    doSave()
                end
            end)

            refresh()
        end,
    })
end

-- ============================================================================
-- Auto-load + Library wrappers + init
-- ============================================================================

local function scheduleAutoload(win)
    local wanted = Library._settings.autoload
    if type(wanted) ~= "string" or wanted == "" then
        return
    end
    task.spawn(function()
        local lastCount = -1
        local quietSince = os.clock()
        local deadline = os.clock() + 15
        while os.clock() < deadline do
            task.wait(0.25)
            if win._destroyed then
                return
            end
            local n = #Library._elements
            if n ~= lastCount then
                lastCount = n
                quietSince = os.clock()
            end
            if n > 0 and (os.clock() - quietSince) >= 0.75 then
                break
            end
        end
        if win._destroyed then
            return
        end
        local src = readFileSafe(configPath(wanted))
        if not src then
            showNotify({ Title = "Auto-load skipped", Content = "Config not found: " .. wanted, Duration = 4 })
            return
        end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(src)
        end)
        if not ok or type(data) ~= "table" then
            showNotify({ Title = "Auto-load failed", Content = wanted .. " is not valid JSON", Duration = 4 })
            return
        end
        local applied, skipped = applyConfig(win, data)
        showNotify({
            Title = "Config auto-loaded",
            Content = wanted .. "  •  " .. tostring(applied) .. " applied" .. (skipped > 0 and (", " .. tostring(skipped) .. " skipped") or ""),
            Duration = 3.5,
        })
    end)
end

local baseMakeWindow = Library.MakeWindow
function Library:MakeWindow(config)
    local win = baseMakeWindow(self, config)
    scheduleAutoload(win)
    return win
end

function Library:SetTheme(nameOrIndex, customAccent)
    applyTheme(nameOrIndex, customAccent)
    local win = self._windows[1]
    if win then
        saveWindowSettings(win)
    end
end

function Library:GetTheme()
    return ThemeName, ActiveCustomAccent
end

function Library:GetConfigs()
    return listConfigs()
end

Library.Version = "2.0.0"
Library._startedAt = os.clock()
Library.Theme = Theme

return Library


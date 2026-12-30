--[[
    Vanta UI Library
    Dark, Blox Fruits-ready UI used by the Vanta hub loader.

    Legacy-compatible surface:
        Library:MakeWindow({ Title, SubTitle, SaveFolder })
        Window:NewMinimizer({ KeyCode }):CreateMobileMinimizer({ Image, BackgroundColor3 })
        Window:MakeTab({ Title, Icon })
        Window:SetUIScale(scale)
        Window:Notify({ Title, Content, Image, Duration })
        Tab:AddSection(title)
        Tab:AddParagraph(title, desc) -> handle:SetDesc(text)
        Tab:AddToggle / AddButton / AddDropdown / AddSlider / AddTextBox
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- Theme
-- ============================================================================

local Theme = {
    Bg = Color3.fromRGB(9, 10, 15),
    Sidebar = Color3.fromRGB(12, 14, 21),
    Surface = Color3.fromRGB(17, 19, 28),
    Surface2 = Color3.fromRGB(23, 26, 38),
    Elevated = Color3.fromRGB(28, 32, 46),
    Stroke = Color3.fromRGB(42, 47, 66),
    StrokeSoft = Color3.fromRGB(28, 32, 46),
    Accent = Color3.fromRGB(124, 92, 255),
    AccentBright = Color3.fromRGB(165, 138, 255),
    AccentDark = Color3.fromRGB(78, 54, 186),
    Text = Color3.fromRGB(240, 242, 248),
    TextDim = Color3.fromRGB(163, 170, 191),
    TextMuted = Color3.fromRGB(107, 114, 138),
    White = Color3.fromRGB(255, 255, 255),
    Black = Color3.fromRGB(0, 0, 0),
}

local FontRegular = Enum.Font.GothamMedium
local FontBold = Enum.Font.GothamBold
local FontBody = Enum.Font.Gotham

local WIN_W, WIN_H = 780, 544
local TOPBAR_H = 58
local SIDEBAR_W = 206

local FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
    new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, inst)
    return inst
end

local function stroke(inst, color, thickness, transparency)
    return new("UIStroke", {
        Color = color or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, inst)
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

-- ============================================================================
-- Icons
-- ============================================================================

local BuiltinIcons = {
    info = 10723415903,
    waves = 10747376931,
    tent = 10734981750,
    locate = 10723434557,
    settings = 10734950309,
    settings2 = 10734950020,
    swords = 10734975692,
    fish = 127664059821666,
    map = 10734886202,
    shield = 10734951847,
    skull = 10734962068,
    compass = 10709811445,
    package = 10734909540,
    gift = 10723396402,
    crown = 10709818626,
    flame = 10723376114,
    search = 10734943674,
    x = 10747384394,
    minus = 10734896206,
    circle = 10709798174,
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
    local urls = {
        host .. "Icons.lua?v=" .. nonce,
        host .. "Utils/Icons.lua?v=" .. nonce,
    }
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
    local id = map[icon] or map[lower] or map[string.gsub(lower, " ", "")]
    if id then
        return "rbxassetid://" .. tostring(id)
    end
    return nil
end

-- ============================================================================
-- Dragging helper
-- ============================================================================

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
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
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
-- Notifications
-- ============================================================================

local NotifyGui = nil
local ToastList = {}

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
    return NotifyGui
end

local function restackToasts()
    for i, item in ipairs(ToastList) do
        local goal = UDim2.new(0, 0, 0, (i - 1) * 78)
        tween(item.frame, FADE, { Position = goal })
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
    pcall(function()
        tween(item.frame, FADE, {
            Position = UDim2.new(0, 340, 0, item.frame.Position.Y.Offset),
            BackgroundTransparency = 1,
        })
        for _, d in ipairs(item.frame:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("ImageLabel") or d:IsA("UIStroke") then
                pcall(function()
                    d.BackgroundTransparency = 1
                    if d:IsA("TextLabel") or d:IsA("ImageLabel") then
                        d.TextTransparency = 1
                    elseif d:IsA("ImageLabel") then
                        d.ImageTransparency = 1
                    elseif d:IsA("UIStroke") then
                        d.Transparency = 1
                    end
                end)
            end
        end
    end)
    task.delay(0.2, function()
        if item.frame then
            item.frame:Destroy()
        end
        restackToasts()
    end)
end

local function showNotify(config)
    config = type(config) == "table" and config or {}
    local gui = getNotifyGui()
    local title = tostring(config.Title or "Vanta")
    local content = tostring(config.Content or "")
    local duration = tonumber(config.Duration) or 5

    local frame = new("Frame", {
        Name = "Toast",
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 340, 0, 0),
        Size = UDim2.new(0, 308, 0, 68),
        ClipsDescendants = true,
    }, gui)
    corner(frame, 10)
    stroke(frame, Theme.Stroke, 1, 0)

    -- Accent rail
    local rail = new("Frame", {
        Name = "Rail",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 10),
        Size = UDim2.new(0, 3, 1, -20),
    }, frame)
    corner(rail, 2)

    local icon = resolveIcon(config.Image)
    if icon then
        local img = new("ImageLabel", {
            Name = "Icon",
            BackgroundTransparency = 1,
            Image = icon,
            ImageColor3 = Theme.AccentBright,
            Position = UDim2.new(0, 14, 0.5, -15),
            Size = UDim2.new(0, 30, 0, 30),
        }, frame)
        new("UIAspectRatioConstraint", { AspectRatio = 1 }, img)
    end

    local textX = icon and 54 or 16
    new("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, textX, 0, 12),
        Size = UDim2.new(1, -(textX + 14), 0, 18),
    }, frame)
    new("TextLabel", {
        Name = "Content",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = content,
        TextColor3 = Theme.TextDim,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Position = UDim2.new(0, textX, 0, 34),
        Size = UDim2.new(1, -(textX + 14), 0, 26),
    }, frame)

    local item = { frame = frame, closing = false }
    table.insert(ToastList, item)
    frame.Position = UDim2.new(0, 340, 0, (#ToastList - 1) * 78)
    restackToasts()

    local click = new("TextButton", {
        Name = "Dismiss",
        BackgroundTransparency = 1,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 5,
    }, frame)
    click.Activated:Connect(function()
        dismissToast(item)
    end)

    task.delay(duration, function()
        dismissToast(item)
    end)
end

-- ============================================================================
-- Element card helpers shared by tabs
-- ============================================================================

local function makeCard(parent, height, className)
    local row = new(className or "Frame", {
        Name = "Element",
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height),
    }, parent)
    corner(row, 10)
    stroke(row, Theme.StrokeSoft, 1, 0)
    return row
end

local function addCardHover(row, hoverColor)
    row.MouseEnter:Connect(function()
        tween(row, FAST, { BackgroundColor3 = hoverColor or Theme.Surface2 })
    end)
    row.MouseLeave:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface })
    end)
end

local function makeRowLabels(row, name, desc, rightPad)
    local pad = rightPad or 76
    local hasDesc = type(desc) == "string" and desc ~= ""
    local nameLabel = new("TextLabel", {
        Name = "Name",
        BackgroundTransparency = 1,
        Font = FontRegular,
        Text = tostring(name or ""),
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = hasDesc and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0.5, -9),
        Size = hasDesc and UDim2.new(1, -(14 + pad), 0, 18) or UDim2.new(1, -(14 + pad), 0, 18),
    }, row)
    local descLabel = nil
    if hasDesc then
        descLabel = new("TextLabel", {
            Name = "Description",
            BackgroundTransparency = 1,
            Font = FontBody,
            Text = desc,
            TextColor3 = Theme.TextMuted,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.new(0, 14, 0, 30),
            Size = UDim2.new(1, -(14 + pad), 0, 16),
        }, row)
    end
    return nameLabel, descLabel
end

local function rowHeight(desc, base, withDesc)
    if type(desc) == "string" and desc ~= "" then
        return withDesc or 64
    end
    return base or 50
end

-- ============================================================================
-- Library / Window
-- ============================================================================

local Library = {}
local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

local function closeWindowPopup(win)
    if win._popupCloser then
        local closer = win._popupCloser
        win._popupCloser = nil
        pcall(closer)
    end
end

function Library:MakeWindow(config)
    config = type(config) == "table" and config or {}
    local title = tostring(config.Title or "Vanta")
    local subtitle = trim(config.SubTitle or "")
    if subtitle == "" then
        subtitle = "Blox Fruits"
    end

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
        BackgroundColor3 = Theme.Bg,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, WIN_W, 0, WIN_H),
        ClipsDescendants = true,
    }, screenGui)
    corner(root, 14)
    stroke(root, Theme.Stroke, 1, 0)

    local uiScale = new("UIScale", { Scale = 1 }, root)

    -- Thin brand glow across the very top edge
    local topGlow = new("Frame", {
        Name = "TopGlow",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 3,
    }, root)
    new("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new(Theme.Accent, Theme.AccentDark),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 0.9),
        }),
    }, topGlow)

    -- Top bar
    local topbar = new("Frame", {
        Name = "TopBar",
        BackgroundColor3 = Theme.Bg,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, TOPBAR_H),
        ZIndex = 2,
    }, root)

    local logo = new("Frame", {
        Name = "Logo",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 18, 0, 14),
        Size = UDim2.new(0, 30, 0, 30),
    }, topbar)
    corner(logo, 9)
    new("UIGradient", {
        Rotation = 45,
        Color = ColorSequence.new(Theme.AccentBright, Theme.AccentDark),
    }, logo)
    new("TextLabel", {
        Name = "Glyph",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "V",
        TextColor3 = Theme.White,
        TextSize = 17,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
    }, logo)

    new("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 58, 0, 10),
        Size = UDim2.new(0, 320, 0, 22),
    }, topbar)
    new("TextLabel", {
        Name = "SubTitle",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = subtitle,
        TextColor3 = Theme.TextMuted,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 58, 0, 31),
        Size = UDim2.new(0, 320, 0, 14),
    }, topbar)

    local minimizeBtn = new("TextButton", {
        Name = "Minimize",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Position = UDim2.new(1, -46, 0, 15),
        Size = UDim2.new(0, 28, 0, 28),
    }, topbar)
    corner(minimizeBtn, 8)
    stroke(minimizeBtn, Theme.StrokeSoft, 1, 0)
    local minGlyph = new("TextLabel", {
        Name = "Glyph",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "\u{2014}",
        TextColor3 = Theme.TextDim,
        TextSize = 13,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
    }, minimizeBtn)

    local topDivider = new("Frame", {
        Name = "TopDivider",
        BackgroundColor3 = Theme.StrokeSoft,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, TOPBAR_H - 1),
        Size = UDim2.new(1, 0, 0, 1),
    }, root)

    -- Sidebar
    local sidebar = new("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = Theme.Sidebar,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, TOPBAR_H),
        Size = UDim2.new(0, SIDEBAR_W, 1, -TOPBAR_H),
        ZIndex = 2,
    }, root)

    local sideDivider = new("Frame", {
        Name = "SideDivider",
        BackgroundColor3 = Theme.StrokeSoft,
        BorderSizePixel = 0,
        Position = UDim2.new(0, SIDEBAR_W - 1, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
    }, sidebar)

    local searchWrap = new("Frame", {
        Name = "SearchWrap",
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0, 10),
        Size = UDim2.new(0, SIDEBAR_W - 20, 0, 30),
    }, sidebar)
    corner(searchWrap, 8)
    stroke(searchWrap, Theme.StrokeSoft, 1, 0)

    local searchBox = new("TextBox", {
        Name = "Search",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = "",
        PlaceholderText = "Search tabs...",
        PlaceholderColor3 = Theme.TextMuted,
        TextColor3 = Theme.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Position = UDim2.new(0, 9, 0, 0),
        Size = UDim2.new(1, -18, 1, 0),
    }, searchWrap)

    local tabList = new("ScrollingFrame", {
        Name = "TabList",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 48),
        Size = UDim2.new(0, SIDEBAR_W, 1, -48),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Stroke,
        ScrollBarImageTransparency = 0.2,
        ElasticBehavior = Enum.ElasticBehavior.Never,
    }, sidebar)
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
        PaddingBottom = UDim.new(0, 12),
    }, tabList)

    local noTabsLabel = new("TextLabel", {
        Name = "NoTabs",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = "No tabs found",
        TextColor3 = Theme.TextMuted,
        TextSize = 12,
        Position = UDim2.new(0, 0, 0, 70),
        Size = UDim2.new(1, 0, 0, 20),
        Visible = false,
    }, sidebar)

    -- Content area
    local content = new("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, SIDEBAR_W, 0, TOPBAR_H),
        Size = UDim2.new(1, -SIDEBAR_W, 1, -TOPBAR_H),
        ZIndex = 2,
    }, root)

    local contentHeader = new("Frame", {
        Name = "ContentHeader",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 50),
    }, content)

    local headerIcon = new("ImageLabel", {
        Name = "HeaderIcon",
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = Theme.AccentBright,
        Position = UDim2.new(0, 18, 0, 15),
        Size = UDim2.new(0, 20, 0, 20),
        Visible = false,
    }, contentHeader)
    new("UIAspectRatioConstraint", { AspectRatio = 1 }, headerIcon)

    local headerTitle = new("TextLabel", {
        Name = "HeaderTitle",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 44, 0, 13),
        Size = UDim2.new(1, -60, 0, 24),
    }, contentHeader)

    new("Frame", {
        Name = "HeaderDivider",
        BackgroundColor3 = Theme.StrokeSoft,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 16, 0, 49),
        Size = UDim2.new(1, -32, 0, 1),
    }, contentHeader)

    local pages = new("Frame", {
        Name = "Pages",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 50),
        Size = UDim2.new(1, 0, 1, -50),
    }, content)

    -- Floating restore pill (shown when the window is minimized)
    local pill = new("TextButton", {
        Name = "VantaPill",
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -18),
        Size = UDim2.new(0, 50, 0, 50),
        Visible = false,
        ZIndex = 5,
    }, screenGui)
    corner(pill, 14)
    stroke(pill, Theme.Accent, 1.5, 0.15)
    local pillGlyph = new("TextLabel", {
        Name = "Glyph",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "V",
        TextColor3 = Theme.AccentBright,
        TextSize = 20,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
    }, pill)
    local pillImage = new("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = Theme.White,
        Position = UDim2.new(0, 9, 0, 9),
        Size = UDim2.new(1, -18, 1, -18),
        Visible = false,
    }, pill)

    local win = setmetatable({
        _screenGui = screenGui,
        _overlayGui = overlayGui,
        _root = root,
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
        _minimizeBtn = minimizeBtn,
        _pill = pill,
        _pillGlyph = pillGlyph,
        _pillImage = pillImage,
        _tabs = {},
        _selected = nil,
        _popupCloser = nil,
        _destroyed = false,
        _title = title,
    }, Window)

    makeDraggable(root, topbar)
    makeDraggable(pill, pill)
    tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tabList.CanvasSize = UDim2.new(0, 0, 0, 0)
    end)

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local query = string.lower(trim(searchBox.Text))
        local shown = 0
        for _, tabObj in ipairs(win._tabs) do
            local match = query == "" or string.find(string.lower(tabObj._title), query, 1, true) ~= nil
            tabObj._button.Visible = match
            if match then
                shown = shown + 1
            end
        end
        noTabsLabel.Visible = shown == 0
    end)

    local function styleControl(btn, glyph)
        btn.MouseEnter:Connect(function()
            tween(btn, FAST, { BackgroundColor3 = Theme.Elevated })
            tween(glyph, FAST, { TextColor3 = Theme.Text })
        end)
        btn.MouseLeave:Connect(function()
            tween(btn, FAST, { BackgroundColor3 = Theme.Surface })
            tween(glyph, FAST, { TextColor3 = Theme.TextDim })
        end)
    end
    styleControl(minimizeBtn, minGlyph)

    minimizeBtn.Activated:Connect(function()
        win:Hide()
    end)

    pill.Activated:Connect(function()
        win:Show()
    end)

    return win
end

function Window:Show()
    if self._destroyed then
        return
    end
    self._root.Visible = true
    self._pill.Visible = false
end

function Window:Hide()
    if self._destroyed then
        return
    end
    closeWindowPopup(self)
    self._root.Visible = false
    self._pill.Visible = true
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
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Stroke,
        ScrollBarImageTransparency = 0.15,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        Visible = false,
    }, self._pages)
    new("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
    }, page)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 16),
        PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 16),
    }, page)

    local btn = new("TextButton", {
        Name = "Tab_" .. tabTitle,
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Text = "",
        Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = order,
    }, self._tabList)
    corner(btn, 8)

    local indicator = new("Frame", {
        Name = "Indicator",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 3, 0, 18),
        Visible = false,
        ZIndex = 2,
    }, btn)
    corner(indicator, 2)

    local iconLabel = new("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Image = iconUrl or "",
        ImageColor3 = Theme.TextMuted,
        Position = UDim2.new(0, 12, 0, 9),
        Size = UDim2.new(0, 18, 0, 18),
        Visible = iconUrl ~= nil,
    }, btn)
    new("UIAspectRatioConstraint", { AspectRatio = 1 }, iconLabel)

    local fallbackDot = new("Frame", {
        Name = "Dot",
        BackgroundColor3 = Theme.TextMuted,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 18, 0, 15),
        Size = UDim2.new(0, 6, 0, 6),
        Visible = iconUrl == nil,
    }, btn)
    corner(fallbackDot, 3)

    local label = new("TextLabel", {
        Name = "Label",
        BackgroundTransparency = 1,
        Font = FontRegular,
        Text = tabTitle,
        TextColor3 = Theme.TextDim,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 40, 0, 0),
        Size = UDim2.new(1, -50, 1, 0),
    }, btn)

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
        _order = 0,
        _active = false,
    }, Tab)

    function tabObj:_setActive(isActive)
        self._active = isActive
        self._indicator.Visible = isActive
        if isActive then
            btn.BackgroundTransparency = 0
            btn.BackgroundColor3 = Theme.Elevated
            label.TextColor3 = Theme.Text
            iconLabel.ImageColor3 = Theme.AccentBright
            fallbackDot.BackgroundColor3 = Theme.AccentBright
            self._page.Visible = true
        else
            btn.BackgroundTransparency = 1
            btn.BackgroundColor3 = Theme.Surface
            label.TextColor3 = Theme.TextDim
            iconLabel.ImageColor3 = Theme.TextMuted
            fallbackDot.BackgroundColor3 = Theme.TextMuted
            self._page.Visible = false
        end
    end

    btn.MouseEnter:Connect(function()
        if not tabObj._active then
            btn.BackgroundTransparency = 0
            btn.BackgroundColor3 = Theme.Surface
            label.TextColor3 = Theme.Text
            iconLabel.ImageColor3 = Theme.TextDim
            fallbackDot.BackgroundColor3 = Theme.TextDim
        end
    end)
    btn.MouseLeave:Connect(function()
        if not tabObj._active then
            btn.BackgroundTransparency = 1
            label.TextColor3 = Theme.TextDim
            iconLabel.ImageColor3 = Theme.TextMuted
            fallbackDot.BackgroundColor3 = Theme.TextMuted
        end
    end)
    btn.Activated:Connect(function()
        self:SelectTab(tabObj)
    end)

    table.insert(self._tabs, tabObj)
    if #self._tabs == 1 then
        self:SelectTab(tabObj)
    end
    return tabObj
end

function Window:SelectTab(tabObj)
    if self._selected == tabObj then
        return
    end
    closeWindowPopup(self)
    if self._selected then
        self._selected:_setActive(false)
    end
    self._selected = tabObj
    if tabObj then
        tabObj:_setActive(true)
        self._headerTitle.Text = tabObj._title
        if tabObj._icon then
            self._headerIcon.Image = tabObj._icon
            self._headerIcon.Visible = true
            self._headerTitle.Position = UDim2.new(0, 46, 0, 13)
        else
            self._headerIcon.Visible = false
            self._headerTitle.Position = UDim2.new(0, 20, 0, 13)
        end
    end
end

function Window:NewMinimizer(config)
    config = type(config) == "table" and config or {}
    local win = self
    local keyCode = config.KeyCode
    if keyCode then
        UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then
                return
            end
            if input.KeyCode == keyCode then
                win:Toggle()
            end
        end)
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
    closeWindowPopup(self)
    self._destroyed = true
    pcall(function()
        self._screenGui:Destroy()
    end)
    pcall(function()
        self._overlayGui:Destroy()
    end)
end

-- ============================================================================
-- Tab elements: Section / Paragraph / Toggle / Button / TextBox
-- ============================================================================

function Tab:AddSection(title)
    if type(title) == "table" then
        title = title.Title or title.Name or ""
    end
    self._order = self._order + 1
    local section = new("Frame", {
        Name = "Section",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 28),
        LayoutOrder = self._order,
    }, self._page)
    local bar = new("Frame", {
        Name = "Bar",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 2, 0.5, -7),
        Size = UDim2.new(0, 3, 0, 14),
    }, section)
    corner(bar, 2)
    new("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = tostring(title or ""),
        TextColor3 = Theme.TextDim,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 12, 0.5, -9),
        Size = UDim2.new(1, -12, 0, 18),
    }, section)
    return section
end

function Tab:AddParagraph(title, desc)
    if type(title) == "table" then
        desc = title.Description or title.Desc or ""
        title = title.Title or title.Name or ""
    end
    self._order = self._order + 1
    local row = makeCard(self._page, 68, "Frame")
    row.LayoutOrder = self._order

    local titleLabel = new("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Font = FontRegular,
        Text = tostring(title or ""),
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0, 9),
        Size = UDim2.new(1, -28, 0, 18),
    }, row)
    local descLabel = new("TextLabel", {
        Name = "Description",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = tostring(desc or ""),
        TextColor3 = Theme.TextDim,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Position = UDim2.new(0, 14, 0, 31),
        Size = UDim2.new(1, -28, 0, 30),
    }, row)

    local handle = { _frame = row }
    function handle:SetDesc(text)
        descLabel.Text = tostring(text or "")
    end
    function handle:SetTitle(text)
        titleLabel.Text = tostring(text or "")
    end
    function handle:Destroy()
        row:Destroy()
    end
    return handle
end

function Tab:AddToggle(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Toggle"
    local desc = config.Description
    local height = rowHeight(desc, 50, 64)
    self._order = self._order + 1

    local row = makeCard(self._page, height, "TextButton")
    row.Name = "Toggle"
    row.AutoButtonColor = false
    row.Text = ""
    row.LayoutOrder = self._order

    local nameLabel, descLabel = makeRowLabels(row, name, desc, 84)

    local track = new("Frame", {
        Name = "Track",
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -58, 0.5, -11),
        Size = UDim2.new(0, 42, 0, 22),
    }, row)
    corner(track, 11)

    local knob = new("Frame", {
        Name = "Knob",
        BackgroundColor3 = Theme.TextDim,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 3, 0.5, -8),
        Size = UDim2.new(0, 16, 0, 16),
    }, track)
    corner(knob, 8)

    local state = false

    local function paint(animate)
        local goalTrack = state and Theme.Accent or Theme.Stroke
        local goalKnobPos = state and UDim2.new(0, 23, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
        local goalKnobColor = state and Theme.White or Theme.TextDim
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

    addCardHover(row, Theme.Surface2)

    row.Activated:Connect(function()
        setValue(not state)
    end)

    state = config.Default == true
    paint(false)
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
        if descLabel then
            descLabel.Text = tostring(text or "")
        end
    end
    function handle:Destroy()
        row:Destroy()
    end
    return handle
end

function Tab:AddButton(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Button"
    local desc = config.Description
    local height = rowHeight(desc, 46, 60)
    self._order = self._order + 1

    local row = makeCard(self._page, height, "TextButton")
    row.Name = "Button"
    row.AutoButtonColor = false
    row.Text = ""
    row.LayoutOrder = self._order

    local nameLabel, descLabel = makeRowLabels(row, name, desc, 46)

    local chevron = new("TextLabel", {
        Name = "Chevron",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "\u{203A}",
        TextColor3 = Theme.TextMuted,
        TextSize = 20,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, -1),
        Size = UDim2.new(0, 18, 0, 22),
    }, row)

    row.MouseEnter:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Elevated })
        tween(chevron, FAST, { TextColor3 = Theme.AccentBright, Position = UDim2.new(1, -11, 0.5, -1) })
    end)
    row.MouseLeave:Connect(function()
        tween(row, FAST, { BackgroundColor3 = Theme.Surface })
        tween(chevron, FAST, { TextColor3 = Theme.TextMuted, Position = UDim2.new(1, -14, 0.5, -1) })
    end)

    row.Activated:Connect(function()
        task.spawn(safeCall, config.Callback)
    end)

    local handle = { _frame = row }
    function handle:SetDesc(text)
        if descLabel then
            descLabel.Text = tostring(text or "")
        end
    end
    function handle:Destroy()
        row:Destroy()
    end
    return handle
end

function Tab:AddTextBox(config)
    config = type(config) == "table" and config or {}
    local name = config.Name or config.Title or "Input"
    self._order = self._order + 1

    local row = makeCard(self._page, 54, "Frame")
    row.Name = "TextBox"
    row.LayoutOrder = self._order

    local nameLabel = new("TextLabel", {
        Name = "Name",
        BackgroundTransparency = 1,
        Font = FontRegular,
        Text = tostring(name),
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0.5, -9),
        Size = UDim2.new(1, -250, 0, 18),
    }, row)

    local box = new("TextBox", {
        Name = "Input",
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        Font = FontBody,
        Text = tostring(config.Default or ""),
        PlaceholderText = tostring(config.Placeholder or ""),
        PlaceholderColor3 = Theme.TextMuted,
        TextColor3 = Theme.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.new(0, 200, 0, 32),
    }, row)
    corner(box, 8)
    stroke(box, Theme.StrokeSoft, 1, 0)

    local state = box.Text

    local function fire()
        state = box.Text
        safeCall(config.Callback, state)
    end

    box.Focused:Connect(function()
        stroke(box, Theme.Accent, 1, 0)
        if config.ClearOnFocus then
            box.Text = ""
        end
    end)
    box.FocusLost:Connect(function()
        stroke(box, Theme.StrokeSoft, 1, 0)
        fire()
    end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        fire()
    end)

    local handle = { _frame = row }
    function handle:Set(text, silent)
        box.Text = tostring(text or "")
        if silent then
            state = box.Text
        else
            fire()
        end
    end
    function handle:Get()
        return state
    end
    function handle:Destroy()
        row:Destroy()
    end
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
    self._order = self._order + 1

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
    row.LayoutOrder = self._order

    local nameLabel, descLabel = makeRowLabels(row, name, desc, 240)

    local selector = new("Frame", {
        Name = "Selector",
        BackgroundColor3 = Theme.Elevated,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.new(0, 196, 0, 30),
    }, row)
    corner(selector, 8)
    local selectorStroke = stroke(selector, Theme.StrokeSoft, 1, 0)

    local valueLabel = new("TextLabel", {
        Name = "Value",
        BackgroundTransparency = 1,
        Font = FontBody,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -32, 1, 0),
    }, selector)

    new("TextLabel", {
        Name = "Chevron",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "\u{25BE}",
        TextColor3 = Theme.TextMuted,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
        Position = UDim2.new(1, -24, 0, 0),
        Size = UDim2.new(0, 18, 1, 0),
    }, selector)

    -- Selection state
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

    local function hasOptionValue(value)
        for _, item in ipairs(items) do
            if item.value == value then
                return true
            end
        end
        return false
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
        if popupFrame then
            return
        end
        if win._popupCloser then
            win._popupCloser()
        end
        win._popupCloser = closePopup

        local overlay = win._overlayGui
        backdrop = new("TextButton", {
            Name = "PopupBackdrop",
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            ZIndex = 10,
        }, overlay)
        backdrop.Activated:Connect(function()
            closePopup()
        end)

        local popupWidth = 230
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
        corner(popupFrame, 10)
        stroke(popupFrame, Theme.Stroke, 1, 0)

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
            searchBox = new("TextBox", {
                Name = "Search",
                BackgroundTransparency = 1,
                Font = FontBody,
                Text = "",
                PlaceholderText = "Search...",
                PlaceholderColor3 = Theme.TextMuted,
                TextColor3 = Theme.Text,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                Position = UDim2.new(0, 9, 0, 0),
                Size = UDim2.new(1, -18, 1, 0),
                ZIndex = 12,
            }, searchWrap)
        end

        local list = new("ScrollingFrame", {
            Name = "Options",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, searchH),
            Size = UDim2.new(1, 0, 1, -searchH),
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
        local listPadUI = new("UIPadding", {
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
            popupFrame.Size = UDim2.new(0, popupWidth, 0, popupH)
            local selectorAbs = selector.AbsolutePosition
            local selectorSize = selector.AbsoluteSize
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
            local px = math.clamp(selectorAbs.X + selectorSize.X - popupWidth, 8, math.max(8, viewport.X - popupWidth - 8))
            local py = selectorAbs.Y + selectorSize.Y + 4
            if py + popupH > viewport.Y - 8 then
                py = selectorAbs.Y - popupH - 4
            end
            py = math.clamp(py, 8, math.max(8, viewport.Y - popupH - 8))
            popupFrame.Position = UDim2.fromOffset(px, py)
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
            if isSelected then
                entry.label.TextColor3 = Theme.AccentBright
            else
                entry.label.TextColor3 = Theme.TextDim
            end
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
                local checkStroke = stroke(check, Theme.Stroke, 1, 0)
                local checkMark = new("TextLabel", {
                    Name = "Mark",
                    BackgroundTransparency = 1,
                    Font = FontBold,
                    Text = "\u{2713}",
                    TextColor3 = Theme.White,
                    TextSize = 11,
                    Size = UDim2.new(1, 0, 1, 0),
                    ZIndex = 15,
                    Visible = false,
                }, check)
                entry.check = check
                entry.checkStroke = checkStroke
                entry.checkMark = checkMark
            end

            local label = new("TextLabel", {
                Name = "Label",
                BackgroundTransparency = 1,
                Font = FontRegular,
                Text = item.label,
                TextColor3 = Theme.TextDim,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Position = UDim2.new(0, multi and 33 or 10, 0, 0),
                Size = UDim2.new(1, multi and -43 or -20, 1, 0),
                ZIndex = 14,
            }, optionBtn)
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
                    paintAll()
                    fire()
                else
                    currentValue = item.value
                    updateDisplay()
                    paintAll()
                    fire()
                    closePopup()
                end
            end)

            optionRows[#optionRows + 1] = entry
        end

        if #optionRows == 0 then
            new("TextLabel", {
                Name = "Empty",
                BackgroundTransparency = 1,
                Font = FontBody,
                Text = "No options",
                TextColor3 = Theme.TextMuted,
                TextSize = 12,
                Size = UDim2.new(1, 0, 0, 32),
                ZIndex = 13,
            }, list)
            list.Size = UDim2.new(1, 0, 0, 44)
            positionPopup(searchH + 44)
        else
            refreshPopupSize()
        end

        paintAll()

        if searchBox then
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                local q = string.lower((string.gsub(searchBox.Text, "^%s*(.-)%s*$", "%1")))
                for _, entry in ipairs(optionRows) do
                    entry.button.Visible = q == "" or string.find(string.lower(entry.labelText), q, 1, true) ~= nil
                end
                refreshPopupSize()
            end)
        end
    end

    addCardHover(row, Theme.Surface2)

    row.MouseEnter:Connect(function()
        tween(selectorStroke, FAST, { Color = Theme.Accent, Transparency = 0.2 })
    end)
    row.MouseLeave:Connect(function()
        tween(selectorStroke, FAST, { Color = Theme.StrokeSoft, Transparency = 0 })
    end)

    row.Activated:Connect(function()
        openPopup()
    end)

    -- Initial state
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
        if descLabel then
            descLabel.Text = tostring(text or "")
        end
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
    self._order = self._order + 1

    local row = makeCard(self._page, height, "Frame")
    row.Name = "Slider"
    row.LayoutOrder = self._order

    local nameLabel = new("TextLabel", {
        Name = "Name",
        BackgroundTransparency = 1,
        Font = FontRegular,
        Text = tostring(name),
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 14, 0, hasDesc and 9 or 8),
        Size = UDim2.new(1, -104, 0, 18),
    }, row)

    local descLabel = nil
    if hasDesc then
        descLabel = new("TextLabel", {
            Name = "Description",
            BackgroundTransparency = 1,
            Font = FontBody,
            Text = desc,
            TextColor3 = Theme.TextMuted,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.new(0, 14, 0, 29),
            Size = UDim2.new(1, -28, 0, 16),
        }, row)
    end

    local valueLabel = new("TextLabel", {
        Name = "Value",
        BackgroundTransparency = 1,
        Font = FontBold,
        Text = "",
        TextColor3 = Theme.AccentBright,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        Position = UDim2.new(1, -84, 0, hasDesc and 9 or 8),
        Size = UDim2.new(0, 70, 0, 18),
    }, row)

    local trackY = hasDesc and 52 or 36
    local trackArea = new("Frame", {
        Name = "TrackArea",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 0, trackY),
        Size = UDim2.new(1, -28, 0, 20),
    }, row)

    local trackBar = new("Frame", {
        Name = "Track",
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0.5, -3),
        Size = UDim2.new(1, 0, 0, 6),
    }, trackArea)
    corner(trackBar, 3)

    local fill = new("Frame", {
        Name = "Fill",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0, 0, 1, 0),
    }, trackBar)
    corner(fill, 3)
    new("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new(Theme.Accent, Theme.AccentBright),
    }, fill)

    local knob = new("Frame", {
        Name = "Knob",
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 14, 0, 14),
        ZIndex = 2,
    }, trackArea)
    corner(knob, 7)
    stroke(knob, Theme.Accent, 2, 0)

    local hit = new("TextButton", {
        Name = "TrackHit",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
        ZIndex = 3,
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
        local alpha = math.clamp((x - abs.X) / math.max(size.X, 1), 0, 1)
        local raw = minV + (maxV - minV) * alpha
        setValue(raw, false)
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
        tween(knob, FAST, { BackgroundColor3 = Theme.AccentBright })
    end)
    hit.MouseLeave:Connect(function()
        tween(knob, FAST, { BackgroundColor3 = Theme.White })
    end)

    if config.Default ~= nil then
        state = snap(config.Default)
    else
        state = snap(minV)
    end
    paint()
    safeCall(config.Callback, state)

    local handle = { _frame = row }
    function handle:Set(value, silent)
        setValue(value, silent)
    end
    function handle:Get()
        return state
    end
    function handle:SetDesc(text)
        if descLabel then
            descLabel.Text = tostring(text or "")
        end
    end
    function handle:Destroy()
        stopDrag()
        row:Destroy()
    end
    return handle
end

Library.Theme = Theme
return Library

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

if _G.UniversalESP_Unload then
    pcall(_G.UniversalESP_Unload)
end

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local Theme = {
    Background = Color3.fromRGB(15, 16, 20),
    Surface = Color3.fromRGB(26, 28, 34),
    SurfaceHover = Color3.fromRGB(35, 38, 46),
    Track = Color3.fromRGB(54, 58, 68),
    Accent = Color3.fromRGB(45, 100, 250),
    Text = Color3.fromRGB(236, 238, 243),
    SubText = Color3.fromRGB(140, 146, 160),
    Stroke = Color3.fromRGB(255, 255, 255),
    DangerSurface = Color3.fromRGB(52, 26, 30),
    DangerHover = Color3.fromRGB(70, 32, 38),
    DangerText = Color3.fromRGB(240, 125, 125),
}

local Settings = {
    BoxESP = false,
    NameESP = false,
    Chams = false,
    HealthChams = false,
    TeamCheck = false,
    DistanceLimit = true,
    MaxDistance = 300,
    BoxColor = Color3.fromRGB(255, 255, 255),
    ChamsColor = Color3.fromRGB(255, 0, 0),
}

local connections = {}
local cache = {}
local layoutOrder = 0

-- Drag state (shared by the window, launcher and sliders)
local activeDrag, activeEnd, activeInput = nil, nil, nil

local function Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function IsPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function IsPointerMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
end

local function New(className, props, parent)
    local instance = Instance.new(className)
    if instance:IsA("GuiObject") then
        instance.BorderSizePixel = 0
    end
    for key, value in pairs(props) do
        instance[key] = value
    end
    instance.Parent = parent
    return instance
end

local function Round(parent, radius)
    return New("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
end

local function Label(props, parent)
    local merged = {
        BackgroundTransparency = 1,
        Font = FONT,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }
    for key, value in pairs(props) do
        merged[key] = value
    end
    return New("TextLabel", merged, parent)
end

local function NextOrder()
    layoutOrder += 1
    return layoutOrder
end

-- Tweens
local TI_FAST = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TI_IN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local TI_MED = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TI_POP = TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function Tween(instance, props, info)
    local tween = TweenService:Create(instance, info or TI_FAST, props)
    tween:Play()
    return tween
end

local function Apply(instance, props, animate, info)
    if animate then
        return Tween(instance, props, info)
    end
    for key, value in pairs(props) do
        instance[key] = value
    end
end

local ScreenGui = New("ScreenGui", {
    Name = "UniversalESP_NoLag_ayz",
    ResetOnSpawn = false,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))

local function DestroyEntry(player)
    local entry = cache[player]
    if entry then
        entry.folder:Destroy()
        cache[player] = nil
    end
end

local guiUnload -- assigned once the GUI exists
local unloaded = false

local function Unload()
    if unloaded then
        return
    end
    unloaded = true

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)

    for player in pairs(cache) do
        DestroyEntry(player)
    end

    if _G.UniversalESP_Unload == Unload then
        _G.UniversalESP_Unload = nil
    end

    if guiUnload then
        guiUnload()
    else
        ScreenGui:Destroy()
    end
end
_G.UniversalESP_Unload = Unload

--==================================================================
-- ESP LOGIC (unchanged)
--==================================================================

local function CreateHighlight(entry)
    return New("Highlight", {
        Name = "Highlight",
        Adornee = entry.char,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        FillTransparency = 0.5,
        OutlineTransparency = 1,
        Enabled = false,
    }, entry.folder)
end

local function CreateCornerGui(entry)
    local gui = New("BillboardGui", {
        Name = "CornerGui",
        Adornee = entry.hrp,
        Size = UDim2.new(4, 0, 5.5, 0),
        AlwaysOnTop = true,
        Enabled = false,
    })

    local thickness, length = 2, 0.15
    for _, ax in ipairs({0, 1}) do
        for _, ay in ipairs({0, 1}) do
            local anchor = Vector2.new(ax, ay)
            local position = UDim2.new(ax, 0, ay, 0)
            New("Frame", {
                Position = position,
                AnchorPoint = anchor,
                Size = UDim2.new(length, 0, 0, thickness),
                BackgroundColor3 = Settings.BoxColor,
                BorderSizePixel = 0,
            }, gui)
            New("Frame", {
                Position = position,
                AnchorPoint = anchor,
                Size = UDim2.new(0, thickness, length, 0),
                BackgroundColor3 = Settings.BoxColor,
                BorderSizePixel = 0,
            }, gui)
        end
    end

    gui.Parent = entry.folder
    return gui
end

local function CreateNameGui(entry)
    local gui = New("BillboardGui", {
        Name = "NameGui",
        Adornee = entry.hrp,
        Size = UDim2.new(0, 100, 0, 20),
        StudsOffset = Vector3.new(0, -3.5, 0),
        AlwaysOnTop = true,
        Enabled = false,
    })

    New("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = entry.player.Name,
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.SourceSansSemibold,
        TextSize = 14,
        TextStrokeTransparency = 0.5,
    }, gui)

    gui.Parent = entry.folder
    return gui
end

local function ResolveEntry(player)
    local char = player.Character
    if not char then
        DestroyEntry(player)
        return nil
    end

    local entry = cache[player]
    if entry and entry.char == char and entry.hum.Parent == char and entry.hrp.Parent == char then
        return entry
    end

    DestroyEntry(player)

    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp) then
        return nil
    end

    local old = char:FindFirstChild("ESP_Folder")
    if old then
        old:Destroy()
    end

    entry = {
        player = player,
        char = char,
        hum = hum,
        hrp = hrp,
        folder = New("Folder", {Name = "ESP_Folder"}, char),
        shown = false,
    }
    cache[player] = entry
    return entry
end

local function HideEntry(entry)
    if not entry.shown then
        return
    end
    entry.shown = false
    if entry.highlight then entry.highlight.Enabled = false end
    if entry.cornerGui then entry.cornerGui.Enabled = false end
    if entry.nameGui then entry.nameGui.Enabled = false end
end

local function SetFeature(entry, field, enabled, create)
    local object = entry[field]
    if enabled then
        if not object then
            object = create(entry)
            entry[field] = object
        end
        object.Enabled = true
    elseif object then
        object.Enabled = false
    end
    return object
end

local function IsTeammate(player)
    return player.Team ~= nil and player.Team == LocalPlayer.Team
end

local function UpdatePlayer(player, origin, maxDistanceSquared)
    if Settings.TeamCheck and IsTeammate(player) then
        local cached = cache[player]
        if cached then
            HideEntry(cached)
        end
        return
    end

    local entry = ResolveEntry(player)
    if not entry then
        return
    end

    if entry.hum.Health <= 0 then
        HideEntry(entry)
        return
    end

    if origin then
        local offset = entry.hrp.Position - origin
        if offset:Dot(offset) > maxDistanceSquared then
            HideEntry(entry)
            return
        end
    end

    entry.shown = true

    local highlight = SetFeature(entry, "highlight", Settings.Chams, CreateHighlight)
    if highlight and Settings.Chams then
        local color = Settings.ChamsColor
        if Settings.HealthChams then
            local maxHealth = entry.hum.MaxHealth
            local ratio = maxHealth > 0 and math.clamp(entry.hum.Health / maxHealth, 0, 1) or 1
            color = Color3.fromHSV(ratio * 0.35, 1, 1)
        end
        if entry.color ~= color then
            entry.color = color
            highlight.FillColor = color
        end
    end

    SetFeature(entry, "cornerGui", Settings.BoxESP, CreateCornerGui)
    SetFeature(entry, "nameGui", Settings.NameESP, CreateNameGui)
end

local UPDATE_INTERVAL = 0.1
local accumulator = 0
local idle = true

Connect(RunService.Heartbeat, function(deltaTime)
    accumulator += deltaTime
    if accumulator < UPDATE_INTERVAL then
        return
    end
    accumulator = 0

    if not (Settings.BoxESP or Settings.NameESP or Settings.Chams) then
        if not idle then
            for _, entry in pairs(cache) do
                HideEntry(entry)
            end
            idle = true
        end
        return
    end
    idle = false

    local origin
    if Settings.DistanceLimit then
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local camera = workspace.CurrentCamera
        origin = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
    end
    local maxDistanceSquared = Settings.MaxDistance * Settings.MaxDistance

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            UpdatePlayer(player, origin, maxDistanceSquared)
        end
    end
end)

Connect(Players.PlayerRemoving, DestroyEntry)

--==================================================================
-- GUI
--==================================================================

local IS_TOUCH = UserInputService.TouchEnabled
local HAS_KEYBOARD = UserInputService.KeyboardEnabled

-- Sizing (touch devices get slightly larger hit targets)
local WINDOW_W = 228
local MARGIN = 8
local HEADER_H = IS_TOUCH and 44 or 38
local ROW_H = IS_TOUCH and 38 or 32
local SLIDER_H = IS_TOUCH and 40 or 34
local ICON_BTN = IS_TOUCH and 32 or 26
local LAUNCHER_SIZE = IS_TOUCH and 46 or 40
local ITEM_GAP = 6
local CONTENT_TOP, CONTENT_BOTTOM, CONTENT_SIDE = 6, 12, 10
local GROUP_PAD, GROUP_GAP = 8, 4
local DRAG_THRESHOLD = 6

-- Drag helpers ------------------------------------------------------

local function EndDrag()
    local finish = activeEnd
    activeDrag, activeEnd, activeInput = nil, nil, nil
    if finish then
        finish()
    end
end

local function BeginDrag(input, onMove, onEnd)
    if activeDrag then
        EndDrag()
    end
    activeInput, activeDrag, activeEnd = input, onMove, onEnd
end

-- Launcher (floating button that opens/closes the menu) --------------

local Launcher = New("CanvasGroup", {
    Name = "Launcher",
    Size = UDim2.fromOffset(LAUNCHER_SIZE, LAUNCHER_SIZE),
    Position = UDim2.fromOffset(MARGIN + 4, MARGIN + 4),
    BackgroundColor3 = Theme.Background,
    GroupTransparency = 1,
    Active = true,
}, ScreenGui)
Round(Launcher, LAUNCHER_SIZE / 2)
local LauncherStroke = New("UIStroke", {
    Color = Theme.Accent,
    Thickness = 1.5,
    Transparency = 0.3,
}, Launcher)
local LauncherScale = New("UIScale", {}, Launcher)
local LauncherLabel = Label({
    Size = UDim2.fromScale(1, 1),
    Text = "ESP",
    Font = FONT_BOLD,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Center,
}, Launcher)

-- Window -------------------------------------------------------------

local Window = New("CanvasGroup", {
    Name = "Window",
    Size = UDim2.fromOffset(WINDOW_W, HEADER_H),
    Position = UDim2.fromOffset(MARGIN + 4, MARGIN + LAUNCHER_SIZE + 12),
    BackgroundColor3 = Theme.Background,
    GroupTransparency = 1,
    Active = true,
    Visible = false,
}, ScreenGui)
Round(Window, 12)
New("UIStroke", {
    Color = Theme.Stroke,
    Transparency = 0.9,
    Thickness = 1,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, Window)
local WindowScale = New("UIScale", {Scale = 0.92}, Window)

-- Header (drag handle + collapse/close) ------------------------------

local Header = New("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, HEADER_H),
    BackgroundTransparency = 1,
    Active = true,
}, Window)

New("Frame", {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Stroke,
    BackgroundTransparency = 0.93,
}, Header)

local TitleDot = New("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 14, 0.5, 0),
    Size = UDim2.fromOffset(8, 8),
    BackgroundColor3 = Theme.Accent,
}, Header)
Round(TitleDot, 4)

Label({
    Name = "Title",
    Position = UDim2.fromOffset(30, 0),
    Size = UDim2.new(1, -(30 + ICON_BTN * 2 + 18), 1, 0),
    Text = "Universal ESP",
    Font = FONT_BOLD,
    TextSize = 14,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Header)

local function Bar(parent, length, x, y, rotation)
    local bar = New("Frame", {
        Size = UDim2.fromOffset(length, 2),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(x, y),
        Rotation = rotation,
        BackgroundColor3 = Theme.Text,
    }, parent)
    Round(bar, 1)
    return bar
end

local function CreateIconButton(rightOffset, drawIcon)
    local button = New("TextButton", {
        Size = UDim2.fromOffset(ICON_BTN, ICON_BTN),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -rightOffset, 0.5, 0),
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        Text = "",
    }, Header)
    Round(button, 8)
    local scale = New("UIScale", {}, button)

    local icon = New("Frame", {
        Size = UDim2.fromOffset(14, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1,
    }, button)
    drawIcon(icon)

    if not IS_TOUCH then
        button.MouseEnter:Connect(function()
            Tween(button, {BackgroundColor3 = Theme.SurfaceHover})
        end)
    end
    button.MouseLeave:Connect(function()
        Tween(button, {BackgroundColor3 = Theme.Surface})
        Tween(scale, {Scale = 1})
    end)
    button.MouseButton1Down:Connect(function()
        Tween(scale, {Scale = 0.88})
    end)
    button.MouseButton1Up:Connect(function()
        Tween(scale, {Scale = 1})
    end)

    return button, icon
end

local CloseButton = CreateIconButton(10, function(icon)
    Bar(icon, 14, 7, 7, 45)
    Bar(icon, 14, 7, 7, -45)
end)

local CollapseButton, ChevronIcon = CreateIconButton(10 + ICON_BTN + 4, function(icon)
    Bar(icon, 7, 4.5, 7, 45)
    Bar(icon, 7, 9.5, 7, -45)
end)

-- Body (scrolls when the screen is short) ----------------------------

local Body = New("ScrollingFrame", {
    Name = "Body",
    Position = UDim2.fromOffset(0, HEADER_H),
    Size = UDim2.new(1, 0, 1, -HEADER_H),
    BackgroundTransparency = 1,
    ScrollBarThickness = IS_TOUCH and 3 or 2,
    ScrollBarImageColor3 = Theme.SubText,
    ScrollBarImageTransparency = 0.5,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, Window)

local Content = New("Frame", {
    Name = "Content",
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
}, Body)
local ContentList = New("UIListLayout", {
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, ITEM_GAP),
}, Content)
New("UIPadding", {
    PaddingTop = UDim.new(0, CONTENT_TOP),
    PaddingBottom = UDim.new(0, CONTENT_BOTTOM),
    PaddingLeft = UDim.new(0, CONTENT_SIDE),
    PaddingRight = UDim.new(0, CONTENT_SIDE),
}, Content)

-- Components -----------------------------------------------------------

local function CreateSection(name)
    local row = New("Frame", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(),
    }, Content)
    Label({
        Size = UDim2.new(1, -40, 1, 0),
        Position = UDim2.fromOffset(2, 0),
        Text = name,
        TextColor3 = Theme.SubText,
        Font = FONT_BOLD,
        TextSize = 12,
        TextYAlignment = Enum.TextYAlignment.Bottom,
    }, row)
    return row
end

local function CreateToggle(name, key, onChange)
    local button = New("TextButton", {
        Size = UDim2.new(1, 0, 0, ROW_H),
        BackgroundColor3 = Theme.Surface,
        AutoButtonColor = false,
        Text = "",
        LayoutOrder = NextOrder(),
    }, Content)
    Round(button, 8)

    local label = Label({
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -60, 1, 0),
        Text = name,
    }, button)

    local track = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(34, 18),
        BackgroundColor3 = Theme.Track,
    }, button)
    Round(track, 9)

    local knob = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.new(1, 1, 1),
    }, track)
    Round(knob, 7)

    local function Refresh(animate)
        local enabled = Settings[key]
        Apply(track, {BackgroundColor3 = enabled and Theme.Accent or Theme.Track}, animate, TI_FAST)
        Apply(knob, {Position = UDim2.new(0, enabled and 18 or 2, 0.5, 0)}, animate, TI_MED)
        Apply(label, {TextColor3 = enabled and Theme.Text or Theme.SubText}, animate, TI_FAST)
    end
    Refresh(false)

    if not IS_TOUCH then
        button.MouseEnter:Connect(function()
            Tween(button, {BackgroundColor3 = Theme.SurfaceHover})
        end)
        button.MouseLeave:Connect(function()
            Tween(button, {BackgroundColor3 = Theme.Surface})
        end)
    end

    button.Activated:Connect(function()
        Settings[key] = not Settings[key]
        Refresh(true)
        if onChange then
            onChange(Settings[key])
        end
    end)
end

-- A card that can animate open/closed. Heights are tracked explicitly so the
-- animation never depends on layout having been calculated yet.
local function CreateGroup(initiallyOpen)
    local wrapper = New("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Visible = initiallyOpen,
        LayoutOrder = NextOrder(),
    }, Content)

    local card = New("Frame", {
        Size = UDim2.new(1, 0, 0, GROUP_PAD * 2),
        BackgroundColor3 = Theme.Surface,
    }, wrapper)
    Round(card, 8)
    New("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, GROUP_GAP),
    }, card)
    New("UIPadding", {
        PaddingTop = UDim.new(0, GROUP_PAD),
        PaddingBottom = UDim.new(0, GROUP_PAD),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
    }, card)

    local group = {
        card = card,
        height = GROUP_PAD * 2,
        count = 0,
        open = initiallyOpen,
        token = 0,
    }

    function group.Reserve(height)
        group.height += height + (group.count > 0 and GROUP_GAP or 0)
        group.count += 1
        card.Size = UDim2.new(1, 0, 0, group.height)
        if group.open then
            wrapper.Size = UDim2.new(1, 0, 0, group.height)
        end
    end

    function group.SetOpen(open, animate)
        group.open = open
        group.token += 1
        local token = group.token
        local goal = UDim2.new(1, 0, 0, open and group.height or 0)

        if not animate then
            wrapper.Size = goal
            wrapper.Visible = open
            return
        end

        if open then
            wrapper.Visible = true
        end
        local tween = Tween(wrapper, {Size = goal}, TI_MED)
        if not open then
            tween.Completed:Connect(function()
                if group.token == token then
                    wrapper.Visible = false
                end
            end)
        end
    end

    return group
end

local function CreateSlider(group, name, accent, min, max, step, initial, onChange, format)
    format = format or tostring
    group.Reserve(SLIDER_H)

    local row = New("Frame", {
        Size = UDim2.new(1, 0, 0, SLIDER_H),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(),
    }, group.card)

    Label({
        Size = UDim2.new(0.5, 0, 0, 16),
        Text = name,
        TextColor3 = Theme.SubText,
        TextSize = 12,
    }, row)

    local valueLabel = Label({
        Size = UDim2.new(0.5, 0, 0, 16),
        Position = UDim2.new(0.5, 0, 0, 0),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)

    local track = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 8, 0, SLIDER_H - 9),
        Size = UDim2.new(1, -16, 0, 4),
        BackgroundColor3 = Theme.Track,
    }, row)
    Round(track, 2)

    local fill = New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = accent,
    }, track)
    Round(fill, 2)

    local thumb = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = Color3.new(1, 1, 1),
    }, track)
    Round(thumb, 8)
    New("UIStroke", {
        Color = accent,
        Thickness = 2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, thumb)

    -- Only the lower part of the row is draggable so the label area still scrolls on touch
    local hit = New("TextButton", {
        Position = UDim2.fromOffset(0, 14),
        Size = UDim2.new(1, 0, 0, SLIDER_H - 14),
        BackgroundTransparency = 1,
        Text = "",
    }, row)

    local value = initial

    local function ApplyValue(newValue)
        value = newValue
        local percent = (value - min) / (max - min)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        thumb.Position = UDim2.new(percent, 0, 0.5, 0)
        valueLabel.Text = format(value)
    end
    ApplyValue(initial)

    local function Drag(input)
        local percent = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local newValue = math.floor((min + percent * (max - min)) / step + 0.5) * step
        newValue = math.clamp(newValue, min, max)
        if newValue ~= value then
            ApplyValue(newValue)
            onChange(newValue)
        end
    end

    hit.InputBegan:Connect(function(input)
        if IsPointer(input) then
            Tween(thumb, {Size = UDim2.fromOffset(16, 16)}, TI_FAST)
            Body.ScrollingEnabled = false
            BeginDrag(input, Drag, function()
                Tween(thumb, {Size = UDim2.fromOffset(12, 12)}, TI_FAST)
                Body.ScrollingEnabled = true
            end)
            Drag(input)
        end
    end)
end

-- Layout ---------------------------------------------------------------

CreateSection("ESP")
CreateToggle("Corner ESP", "BoxESP")
CreateToggle("Name ESP", "NameESP")
CreateToggle("Chams", "Chams")

local ChamsSection = CreateSection("Chams color")

-- Small preview of the current chams color (rainbow-ish ramp in health mode)
local Swatch = New("Frame", {
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, 0, 1, -3),
    Size = UDim2.fromOffset(30, 10),
    BackgroundColor3 = Settings.ChamsColor,
}, ChamsSection)
Round(Swatch, 5)
local SwatchGradient = New("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
        ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.175, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV(0.35, 1, 1)),
    }),
    Enabled = false,
}, Swatch)

local function UpdateSwatch(animate)
    if Settings.HealthChams then
        SwatchGradient.Enabled = true
        Apply(Swatch, {BackgroundColor3 = Color3.new(1, 1, 1)}, animate, TI_FAST)
    else
        SwatchGradient.Enabled = false
        Apply(Swatch, {BackgroundColor3 = Settings.ChamsColor}, animate, TI_FAST)
    end
end
UpdateSwatch(false)

local colorGroup
CreateToggle("Health Based", "HealthChams", function(enabled)
    colorGroup.SetOpen(not enabled, true)
    UpdateSwatch(true)
end)
colorGroup = CreateGroup(not Settings.HealthChams)

local channels = {
    R = math.floor(Settings.ChamsColor.R * 255 + 0.5),
    G = math.floor(Settings.ChamsColor.G * 255 + 0.5),
    B = math.floor(Settings.ChamsColor.B * 255 + 0.5),
}

local function CreateChannelSlider(name, channel, accent)
    CreateSlider(colorGroup, name, accent, 0, 255, 1, channels[channel], function(value)
        channels[channel] = value
        Settings.ChamsColor = Color3.fromRGB(channels.R, channels.G, channels.B)
        if not Settings.HealthChams then
            Swatch.BackgroundColor3 = Settings.ChamsColor
        end
    end)
end
CreateChannelSlider("Red", "R", Color3.fromRGB(235, 80, 80))
CreateChannelSlider("Green", "G", Color3.fromRGB(80, 200, 80))
CreateChannelSlider("Blue", "B", Color3.fromRGB(80, 130, 255))

CreateSection("Filters")
CreateToggle("Team Check", "TeamCheck")
local distanceGroup
CreateToggle("Distance Limit", "DistanceLimit", function(enabled)
    distanceGroup.SetOpen(enabled, true)
end)
distanceGroup = CreateGroup(Settings.DistanceLimit)
CreateSlider(distanceGroup, "Max Distance", Theme.Accent, 50, 1000, 10, Settings.MaxDistance, function(value)
    Settings.MaxDistance = value
end, function(value)
    return value .. " studs"
end)

local UnloadButton = New("TextButton", {
    Size = UDim2.new(1, 0, 0, ROW_H),
    BackgroundColor3 = Theme.DangerSurface,
    AutoButtonColor = false,
    Text = "Unload",
    TextColor3 = Theme.DangerText,
    Font = FONT,
    TextSize = 13,
    LayoutOrder = NextOrder(),
}, Content)
Round(UnloadButton, 8)
if not IS_TOUCH then
    UnloadButton.MouseEnter:Connect(function()
        Tween(UnloadButton, {BackgroundColor3 = Theme.DangerHover})
    end)
    UnloadButton.MouseLeave:Connect(function()
        Tween(UnloadButton, {BackgroundColor3 = Theme.DangerSurface})
    end)
end
UnloadButton.Activated:Connect(Unload)

local Footer = New("Frame", {
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundTransparency = 1,
    LayoutOrder = NextOrder(),
}, Content)
Label({
    Size = UDim2.new(0.7, 0, 1, 0),
    Position = UDim2.fromOffset(2, 0),
    Text = HAS_KEYBOARD and "Menu Key: Insert" or "Tap the ESP button to toggle",
    TextColor3 = Theme.SubText,
    TextSize = 11,
}, Footer)
Label({
    Size = UDim2.new(0.3, -2, 1, 0),
    Position = UDim2.new(0.7, 0, 0, 0),
    Text = "ayz_7",
    TextColor3 = Theme.SubText,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Footer)

--==================================================================
-- Window management (open/close, collapse, clamping)
--==================================================================

local menuOpen = false
local collapsed = false
local sizeAnimating = false
local menuToken = 0
local sizeToken = 0
local contentHeight = 0

local function ScreenSize()
    local size = ScreenGui.AbsoluteSize
    if size.X < 2 or size.Y < 2 then
        local camera = workspace.CurrentCamera
        size = camera and camera.ViewportSize or Vector2.new(1280, 720)
    end
    return size
end

local function ClampPosition(x, y, width, height)
    local screen = ScreenSize()
    local maxX = math.max(MARGIN, screen.X - width - MARGIN)
    local maxY = math.max(MARGIN, screen.Y - height - MARGIN)
    return math.clamp(x, MARGIN, maxX), math.clamp(y, MARGIN, maxY)
end

local function WindowWidth()
    return math.min(WINDOW_W, ScreenSize().X - MARGIN * 2)
end

local function WindowHeight()
    if collapsed then
        return HEADER_H
    end
    local maxBody = math.max(80, ScreenSize().Y - HEADER_H - MARGIN * 2)
    return HEADER_H + math.min(contentHeight, maxBody)
end

local function FitWindow()
    if sizeAnimating then
        return
    end
    Window.Size = UDim2.fromOffset(WindowWidth(), WindowHeight())
end

local function ClampWindow()
    local x, y = ClampPosition(
        Window.Position.X.Offset,
        Window.Position.Y.Offset,
        WindowWidth(),
        WindowHeight()
    )
    Window.Position = UDim2.fromOffset(x, y)
end

local function ClampLauncher()
    local x, y = ClampPosition(
        Launcher.Position.X.Offset,
        Launcher.Position.Y.Offset,
        LAUNCHER_SIZE,
        LAUNCHER_SIZE
    )
    Launcher.Position = UDim2.fromOffset(x, y)
end

local function RefreshContent()
    contentHeight = ContentList.AbsoluteContentSize.Y + CONTENT_TOP + CONTENT_BOTTOM
    FitWindow()
    if menuOpen and not sizeAnimating then
        ClampWindow()
    end
end

ContentList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(RefreshContent)

Connect(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), function()
    FitWindow()
    ClampWindow()
    ClampLauncher()
end)

local function SetCollapsed(state, instant)
    collapsed = state
    sizeToken += 1
    local token = sizeToken

    local width = WindowWidth()
    local height = WindowHeight()
    local x, y = ClampPosition(Window.Position.X.Offset, Window.Position.Y.Offset, width, height)
    local goalSize = UDim2.fromOffset(width, height)
    local goalPosition = UDim2.fromOffset(x, y)

    Apply(ChevronIcon, {Rotation = state and 0 or 180}, not instant, TI_MED)

    if not state then
        Body.Visible = true
    end

    if instant then
        sizeAnimating = false
        Window.Size = goalSize
        Window.Position = goalPosition
        Body.Visible = not state
        return
    end

    sizeAnimating = true
    local tween = Tween(Window, {Size = goalSize, Position = goalPosition}, TI_MED)
    tween.Completed:Connect(function()
        if token == sizeToken then
            sizeAnimating = false
            Body.Visible = not collapsed
            FitWindow()
        end
    end)
end

local function SetMenu(open, instant)
    menuOpen = open
    menuToken += 1
    local token = menuToken

    -- Launcher reflects state
    Apply(Launcher, {BackgroundColor3 = open and Theme.Accent or Theme.Background}, not instant, TI_FAST)
    Apply(LauncherStroke, {Transparency = open and 1 or 0.3}, not instant, TI_FAST)

    if open then
        Window.Visible = true
        RefreshContent()
        task.defer(RefreshContent)
        ClampWindow()
        Tween(Window, {GroupTransparency = 0}, TI_MED)
        Tween(WindowScale, {Scale = 1}, TI_POP)
    else
        local fade = Tween(Window, {GroupTransparency = 1}, TI_IN)
        Tween(WindowScale, {Scale = 0.94}, TI_IN)
        fade.Completed:Connect(function()
            if token == menuToken then
                Window.Visible = false
            end
        end)
    end
end

guiUnload = function()
    Tween(Window, {GroupTransparency = 1}, TI_IN)
    Tween(WindowScale, {Scale = 0.94}, TI_IN)
    Tween(Launcher, {GroupTransparency = 1}, TI_IN)
    task.delay(0.24, function()
        ScreenGui:Destroy()
    end)
end

--==================================================================
-- Input wiring
--==================================================================

CollapseButton.Activated:Connect(function()
    SetCollapsed(not collapsed)
end)

CloseButton.Activated:Connect(function()
    SetMenu(false)
end)

-- Drag the window by its header
Header.InputBegan:Connect(function(input)
    if not IsPointer(input) then
        return
    end
    local dragStart = input.Position
    local startPosition = Window.Position
    BeginDrag(input, function(moveInput)
        local delta = moveInput.Position - dragStart
        local x, y = ClampPosition(
            startPosition.X.Offset + delta.X,
            startPosition.Y.Offset + delta.Y,
            WindowWidth(),
            WindowHeight()
        )
        Window.Position = UDim2.fromOffset(x, y)
    end)
end)

-- Tap the launcher to toggle the menu, drag it to move it
Launcher.InputBegan:Connect(function(input)
    if not IsPointer(input) then
        return
    end
    local dragStart = input.Position
    local startPosition = Launcher.Position
    local moved = false
    Tween(LauncherScale, {Scale = 0.9}, TI_FAST)
    BeginDrag(input, function(moveInput)
        local delta = moveInput.Position - dragStart
        if not moved and delta.Magnitude > DRAG_THRESHOLD then
            moved = true
        end
        if moved then
            local x, y = ClampPosition(
                startPosition.X.Offset + delta.X,
                startPosition.Y.Offset + delta.Y,
                LAUNCHER_SIZE,
                LAUNCHER_SIZE
            )
            Launcher.Position = UDim2.fromOffset(x, y)
        end
    end, function()
        Tween(LauncherScale, {Scale = 1}, TI_POP)
        if not moved then
            SetMenu(not menuOpen)
        end
    end)
end)

Connect(UserInputService.InputChanged, function(input)
    if not (activeDrag and IsPointerMove(input)) then
        return
    end
    if activeInput.UserInputType == Enum.UserInputType.Touch then
        if input ~= activeInput then
            return
        end
    elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end
    activeDrag(input)
end)

Connect(UserInputService.InputEnded, function(input)
    if not (activeDrag and IsPointer(input)) then
        return
    end
    if input.UserInputType ~= activeInput.UserInputType then
        return
    end
    if input.UserInputType == Enum.UserInputType.Touch and input ~= activeInput then
        return
    end
    EndDrag()
end)

Connect(UserInputService.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.Insert then
        SetMenu(not menuOpen)
    end
end)

-- Start: launcher fades in, menu opens
SetCollapsed(false, true)
ClampLauncher()
Tween(Launcher, {GroupTransparency = 0}, TI_MED)
SetMenu(true)

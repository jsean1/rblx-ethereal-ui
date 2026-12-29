--!nonstrict
-- Ethereal Studio UI | native Roblox GUI, original Luau implementation.
-- Reference: https://ethereal-ui.js.org/ (Saeful Rohman, MIT).
-- No network calls, external assets, runtime injection or gameplay logic.
local UI = {}
UI.__index = UI
UI.Version = "15.0.0"
local function rgb(r, g, b)
    return Color3.fromRGB(r, g, b)
end
-- Ethereal Default Dark. Source: upstream MIT globals.css.
-- This private immutable reference remains the default for developer palettes.
local DARK = {
    Background = rgb(9, 9, 11),
    Surface = rgb(18, 18, 21),
    Elevated = rgb(24, 24, 27),
    Border = rgb(39, 39, 42),
    Text = rgb(250, 250, 250),
    Muted = rgb(161, 161, 170),
    Subtle = rgb(113, 113, 122),
    Primary = rgb(59, 130, 246),
    PrimaryText = rgb(255, 255, 255),
    Secondary = rgb(39, 39, 42),
    Accent = rgb(39, 39, 42),
    Success = rgb(16, 185, 129),
    Warning = rgb(245, 158, 11),
    Danger = rgb(244, 63, 94),
    Hover = rgb(39, 39, 42),
    Popover = rgb(24, 24, 27),
    Sidebar = rgb(18, 18, 21),
    SecondaryText = rgb(250, 250, 250),
    CardText = rgb(250, 250, 250),
    Chart1 = rgb(59, 130, 246),
    Chart2 = rgb(139, 92, 246),
    Chart3 = rgb(16, 185, 129),
    Chart4 = rgb(245, 158, 11),
    Chart5 = rgb(244, 63, 94),
    InputBorder = rgb(63, 63, 70),
    ActiveBackground = rgb(39, 39, 42),
}
local function copy(t)
    local out = {}
    for k, v in pairs(t or {}) do
        out[k] = v
    end
    return out
end
local function merge(a, b)
    local out = copy(a)
    for k, v in pairs(b or {}) do
        out[k] = v
    end
    return out
end
local function darkName(mode)
    if type(mode) ~= "string" then
        return false
    end
    local v = string.lower(mode)
    return v == "dark" or v == "ethereal dark" or v == "ethereal default" or v == "ethereal"
end
local function sameColor(a, b)
    return a == b or (a ~= nil and b ~= nil and a.R == b.R and a.G == b.G and a.B == b.B)
end
local function clonePalette(t)
    local out = {}
    for k, v in pairs(t) do
        out[k] = Color3.new(v.R, v.G, v.B)
    end
    return out
end
local function channel(v)
    return type(v) == "number" and v == v and v >= 0 and v <= 1
end
local function normalizeColor(value)
    if typeof(value) == "Color3" and channel(value.R) and channel(value.G) and channel(value.B) then
        return Color3.new(value.R, value.G, value.B)
    end
    if type(value) == "string" then
        local hex = value:match("^#?(%x%x%x%x%x%x)$")
        if hex then
            return rgb(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
        end
    end
    return nil
end
local function normalizePalette(patch, base)
    if type(patch) ~= "table" then
        return nil, "Palette must be a table of semantic colors."
    end
    local nextPalette = copy(base)
    local changed, changedSet = {}, {}
    for token, value in pairs(patch) do
        if type(token) ~= "string" or DARK[token] == nil then
            return nil, "Unknown palette token: " .. tostring(token)
        end
        local color = normalizeColor(value)
        if not color then
            return nil, "Invalid palette color for " .. token .. ": expected Color3 or six-digit hex."
        end
        if not sameColor(color, base[token]) then
            nextPalette[token] = color
            changed[#changed + 1] = token
            changedSet[token] = true
        end
    end
    table.sort(changed)
    return nextPalette, changed, changedSet
end
local function isDefaultPalette(t)
    for k, v in pairs(DARK) do
        if not sameColor(v, t[k]) then
            return false
        end
    end
    return true
end
local function paletteCallback(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        pcall(warn, "[Ethereal UI] palette callback: " .. tostring(err))
    end
end
-- Six independent, declarative native motion actions. Store canonical
-- names rather than exposing mutable config tables to callers.
local MOTION_ACTIONS = { "Open", "Close", "Minimize", "Restore", "Maximize", "Unmaximize" }
local MOTION_STYLES = { "Slide", "Outline", "Instant" }
local MOTION_EASINGS = { "Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Exponential", "Circular" }
local MOTION_DIRECTIONS = { "In", "Out", "InOut" }
local MOTION_TRAVEL = { "Up", "Down", "Left", "Right" }
local function canonical(value, names, enumType)
    if enumType and typeof(value) == "EnumItem" then
        if value.EnumType ~= enumType then
            return nil
        end
        value = value.Name
    end
    if type(value) ~= "string" then
        return nil
    end
    local lower = string.lower(value)
    for _, name in ipairs(names) do
        if string.lower(name) == lower then
            return name
        end
    end
    return nil
end
local function finiteNumber(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end
local function motionCopy(config)
    local out = {}
    for action, fields in pairs(config or {}) do
        out[action] = copy(fields)
    end
    return out
end
local function motionMerge(base, patch)
    local out = motionCopy(base)
    for action, fields in pairs(patch or {}) do
        out[action] = merge(out[action], fields)
    end
    return out
end
local function normalizeMotion(patch)
    if type(patch) ~= "table" then
        return nil, "Motion must be an action table."
    end
    local normalized = {}
    for action, fields in pairs(patch) do
        local name = canonical(action, MOTION_ACTIONS)
        if not name or type(fields) ~= "table" or normalized[name] then
            return nil, "Invalid or duplicate motion action: " .. tostring(action)
        end
        local out = {}
        for field, value in pairs(fields) do
            if field == "Style" then
                out.Style = canonical(value, MOTION_STYLES)
            elseif field == "Duration" then
                if finiteNumber(value) and value >= 0 then
                    out.Duration = value == 0 and 0 or math.clamp(value, 0.12, 1.2)
                end
            elseif field == "EasingStyle" then
                if type(value) == "string" then
                    local alias = string.lower(value)
                    if alias == "expo" then
                        value = "Exponential"
                    elseif alias == "circ" then
                        value = "Circular"
                    end
                end
                out.EasingStyle = canonical(value, MOTION_EASINGS, Enum.EasingStyle)
            elseif field == "EasingDirection" then
                out.EasingDirection = canonical(value, MOTION_DIRECTIONS, Enum.EasingDirection)
            elseif field == "Direction" then
                out.Direction = canonical(value, MOTION_TRAVEL)
            elseif field == "Distance" then
                if finiteNumber(value) and value >= 0 then
                    out.Distance = math.clamp(value, 0, 160)
                end
            else
                return nil, "Unknown motion field: " .. tostring(field)
            end
            if out[field] == nil then
                return nil, "Invalid " .. name .. " motion " .. field .. "."
            end
        end
        normalized[name] = out
    end
    return normalized
end
local function legacyDuration(value, fallback)
    return finiteNumber(value) and math.clamp(value, 0.12, 0.6) or fallback
end
local function defaultMotion(opts)
    local out = {}
    for _, action in ipairs(MOTION_ACTIONS) do
        local open, close = action == "Open", action == "Close"
        out[action] = {
            Style = (open or close) and "Slide" or "Outline",
            Duration = open and legacyDuration(opts.WindowOpenDuration, 0.30)
                or close and legacyDuration(opts.WindowCloseDuration, 0.24)
                or legacyDuration(opts.WindowTransitionDuration, 0.28),
            EasingStyle = "Quad",
            EasingDirection = close and "In" or "Out",
            Direction = close and "Down" or "Up",
            Distance = (open or close) and 56 or 32,
        }
    end
    return out
end
local function fallbackKeyName(value)
    if value == nil or value == false then
        return nil
    end
    if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then
        value = value.Name
    end
    if type(value) ~= "string" then
        return nil, "SearchFallbackKey must be a function key name or false."
    end
    local key = string.upper(value)
    local number = tonumber(key:match("^F(%d+)$"))
    if not number or number < 1 or number > 12 or key ~= "F" .. tostring(number) then
        return nil, "SearchFallbackKey must be F1–F12 or false."
    end
    return key
end
local function mixColor(c, target, amount)
    return Color3.new(
        c.R + (target.R - c.R) * amount,
        c.G + (target.G - c.G) * amount,
        c.B + (target.B - c.B) * amount
    )
end
local function disconnectScope(scope)
    if not scope then
        return
    end
    for _, conn in ipairs(scope) do
        conn:Disconnect()
    end
    table.clear(scope)
end

-- Exact upstream UI typeface: Inter (Roblox-owned FontFamily asset).
-- Cache the Font descriptors; use native Builder Sans only if the family
-- descriptor cannot be constructed. No HTTP or custom font file loading.
local INTER_ID = 12187365364
local FACE_ROLE = {
    [Enum.Font.Gotham] = "Regular",
    [Enum.Font.GothamMedium] = "Medium",
    [Enum.Font.GothamBold] = "Bold",
    [Enum.Font.GothamBlack] = "Black",
}
local INTER = {}
if Font and Font.fromId then
    for role, weight in pairs({
        Regular = "Regular",
        Medium = "Medium",
        SemiBold = "SemiBold",
        Bold = "Bold",
        Black = "Heavy",
    }) do
        -- The enum lookup belongs inside the protected call too. Roblox calls
        -- the 900 face Heavy, although the font family advertises it as Black.
        local ok, face = pcall(function()
            return Font.fromId(INTER_ID, Enum.FontWeight[weight], Enum.FontStyle.Normal)
        end)
        if ok then
            INTER[role] = face
        end
    end
end
local function assignFontFace(obj, face)
    obj.FontFace = face
end
function UI:font(obj, legacy)
    local weight = FACE_ROLE[legacy] or (legacy == nil and "Regular" or nil)
    if
        type(legacy) == "string"
        and (
            legacy == "Regular"
            or legacy == "Medium"
            or legacy == "SemiBold"
            or legacy == "Bold"
            or legacy == "Black"
        )
    then
        weight = legacy
    end
    local face = weight and self._useInter and INTER[weight]
    if face then
        local ok = pcall(assignFontFace, obj, face)
        if ok then
            return obj
        end
    end
    if weight and Font then
        local ok = pcall(function()
            obj.Font = weight == "Regular" and Enum.Font.BuilderSans
                or weight == "Medium" and Enum.Font.BuilderSansMedium
                or Enum.Font.BuilderSansBold
        end)
        if ok then
            return obj
        end
    end
    if type(legacy) == "string" and weight then
        obj.Font = weight == "Regular" and Enum.Font.Gotham
            or weight == "Medium" and Enum.Font.GothamMedium
            or Enum.Font.GothamBold
    elseif legacy ~= nil then
        obj.Font = legacy
    end
    return obj
end
function UI.new(options)
    options = options or {}
    local self = setmetatable({}, UI)
    local fallback, fallbackError = fallbackKeyName(options.SearchFallbackKey)
    assert(not fallbackError, fallbackError)
    self._searchFallbackKey = fallback
    if options.SearchShortcutDiagnostics then
        self:SetSearchShortcutDiagnostics(true)
    end
    if options.MotionDefaults ~= nil then
        local motion, err = normalizeMotion(options.MotionDefaults)
        assert(motion, err)
        self._motionDefaults = motion
    end
    assert(
        options.Theme == nil or darkName(options.Theme) or type(options.Theme) == "table",
        "Unknown named palette; supply Palette={...} or Theme='Dark'."
    )
    local initial = options.Palette
    if initial == nil and type(options.Theme) == "table" then
        initial = options.Theme
    end
    local tokens, problem
    if initial ~= nil then
        tokens, problem = normalizePalette(initial, DARK)
        assert(tokens, problem)
    else
        tokens = copy(DARK)
    end
    self._theme = isDefaultPalette(tokens) and "Dark" or "Custom"
    self._useInter = options.UseInter ~= false
    self.FontFamily = self._useInter and INTER.Regular and "Inter" or "Builder Sans"
    self.tokens = tokens
    self._bindings = setmetatable({}, { __mode = "k" })
    self._radiusBindings = setmetatable({}, { __mode = "k" })
    self._connections = {}
    self._windows = {}
    self._hoverStates = setmetatable({}, { __mode = "k" })
    self._tweens = setmetatable({}, { __mode = "k" })
    self.ReducedMotion = options.ReducedMotion == true
    if options.ReducedMotion == nil then
        -- GuiService's player preference is read-only and capability-dependent.
        -- Read once without adding a subscription; explicit options always win.
        local ok, preferred = pcall(function()
            return game:GetService("GuiService").ReducedMotionEnabled
        end)
        if ok and type(preferred) == "boolean" then
            self.ReducedMotion = preferred
        end
    end
    self.Shadows = options.Shadows ~= false
    self._alive = true
    self._onThemeChanged = options.OnThemeChanged
    self._onPaletteChanged = options.OnPaletteChanged
    self._created = 0
    self._themeWrites = 0
    local parent = options.Parent
    if not parent then
        local player = game:GetService("Players").LocalPlayer
        assert(player, "EtherealUI.new is a LocalScript/client UI API")
        parent = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
    end
    self.screen = self:create("ScreenGui", nil, {
        Name = options.Name or "EtherealStudioUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = options.IgnoreGuiInset == true,
        DisplayOrder = options.DisplayOrder or 10,
        SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    self.Root = self.screen
    self.canvas = self:frame(
        self.screen,
        { Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }
    )
    self.overlay = self:frame(self.screen, {
        Name = "Overlay",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 100,
        Active = false,
    })
    self.screen.Parent = parent
    return self
end
function UI:create(class, parent, props)
    assert(self._alive, "UI already destroyed")
    local obj = Instance.new(class)
    self._created += 1
    local isText = class == "TextLabel" or class == "TextButton" or class == "TextBox"
    for k, v in pairs(props or {}) do
        if k ~= "Parent" and not (isText and k == "Font") then
            obj[k] = v
        end
    end
    if isText and not (props and props.FontFace) then
        self:font(obj, props and props.Font)
    end
    if parent then
        obj.Parent = parent
    end
    return obj
end
function UI:_hoverColor(token, base, pressed)
    -- Preserve exact source colors while avoiding a new Color3 calculation
    -- on every hover, press and live token rebind. At idle no cache is made.
    local strength = if token == "Primary"
            or token == "Danger"
            or token == "Success"
        then 0.10
        elseif token == "Secondary" then 0.20
        else nil
    if not strength and not pressed then
        return self.tokens.Hover
    end
    local key = if strength then token else "__neutral"
    local source = if strength then base else self.tokens.Hover
    local card = self.tokens.Surface
    local cache = self._hoverColorCache
    if not cache then
        cache = {}
        self._hoverColorCache = cache
    end
    local entry = cache[key]
    if not entry or entry.Source ~= source or entry.Card ~= card then
        entry = {
            Source = source,
            Card = card,
            Hover = if strength then mixColor(source, card, strength) else source,
        }
        cache[key] = entry
    end
    if not pressed then
        return entry.Hover
    end
    local backdrop = self.tokens.Background
    if not entry.Pressed or entry.Backdrop ~= backdrop then
        entry.Backdrop = backdrop
        entry.Pressed = mixColor(entry.Hover, backdrop, 0.18)
    end
    return entry.Pressed
end
function UI:_effectiveColor(obj, property, token)
    local color = self.tokens[token]
    local h = self._hoverStates[obj]
    if h and h.inside then
        if property == "BackgroundColor3" and not h.PreserveBackground then
            color = self:_hoverColor(token, color, h.pressed)
        elseif property == "TextColor3" and (token == "Muted" or token == "Subtle") then
            color = self.tokens.Text
        end
    end
    return color
end
function UI:bind(obj, property, token)
    assert(self.tokens[token] ~= nil, "Unknown theme token: " .. tostring(token))
    local props = self._bindings[obj]
    if not props then
        props = {}
        self._bindings[obj] = props
    end
    props[property] = token
    local color = self:_effectiveColor(obj, property, token)
    if obj[property] ~= color then
        obj[property] = color
        self._themeWrites += 1
    end
    return obj
end
-- Native hover/keyboard focus treatment. No frame polling. Keep semantic color
-- bindings separate so selection changes never leave a stale hover shade.
function UI:Interactive(button)
    if self._hoverStates[button] then
        return button
    end
    local state = { inside = false, mouse = false, focus = false, pressed = false, paintedPress = false }
    self._hoverStates[button] = state
    local function paint()
        if not button.Active and state.cancelPress then
            state.cancelPress()
            return
        end
        local active = button.Active and (state.mouse or state.focus or state.pressed)
        local pressed = active and state.pressed
        if active ~= state.inside or pressed ~= state.paintedPress then
            local wasInside = state.inside
            state.inside = active
            state.paintedPress = pressed
            local bindings = self._bindings[button] or {}
            local token = bindings.BackgroundColor3
            if active then
                if not wasInside then
                    state.oldColor = button.BackgroundColor3
                    state.oldTransparency = button.BackgroundTransparency
                    state.oldTextColor = button.TextColor3
                end
                local base = token and self.tokens[token] or state.oldColor or button.BackgroundColor3
                if not state.PreserveBackground then
                    state.paintedBackground = self:_hoverColor(token, base, pressed)
                    button.BackgroundColor3 = state.paintedBackground
                end
                -- Reference outline/ghost hover uses opaque accent, not a translucent veil.
                if button.BackgroundTransparency == 1 then
                    button.BackgroundTransparency = 0
                end
                if bindings.TextColor3 == "Muted" or bindings.TextColor3 == "Subtle" then
                    button.TextColor3 = self.tokens.Text
                end
            elseif wasInside then
                if token then
                    button.BackgroundColor3 = self.tokens[token]
                elseif state.oldColor then
                    button.BackgroundColor3 = state.oldColor
                end
                if state.oldTransparency ~= nil then
                    button.BackgroundTransparency = state.oldTransparency
                end
                if bindings.TextColor3 then
                    button.TextColor3 = self.tokens[bindings.TextColor3]
                elseif state.oldTextColor then
                    button.TextColor3 = state.oldTextColor
                end
            end
        end
        -- Components share five hover/focus signals rather than duplicating them.
        if state.observers then
            for _, observe in ipairs(state.observers) do
                observe(state.mouse, state.focus, button.Active, state.pressed)
            end
        end
    end
    state.paint = paint
    self:connect(button, button.MouseEnter, function()
        state.mouse = true
        paint()
    end)
    self:connect(button, button.MouseLeave, function()
        state.mouse = false
        if state.cancelPress and state.pressType == Enum.UserInputType.MouseButton1 then
            state.cancelPress()
        else
            paint()
        end
    end)
    self:connect(button, button.SelectionGained, function()
        state.focus = true
        paint()
    end)
    self:connect(button, button.SelectionLost, function()
        state.focus = false
        paint()
    end)
    self:connect(button, button:GetPropertyChangedSignal("Active"), paint)
    return button
end
-- Opt in only for actual action buttons. One idle InputBegan connection;
-- pointer-up, focus-loss and destruction listeners exist only for the gesture.
-- This is visual feedback only; Activated remains the callback authority.
function UI:PressFeedback(button)
    self:Interactive(button)
    local state = self._hoverStates[button]
    if state.pressFeedback then
        return button
    end
    state.pressFeedback = true
    self:connect(button, button.InputBegan, function(input)
        if not button.Active or not button.Visible then
            return
        end
        local kind = input.UserInputType
        if
            kind ~= Enum.UserInputType.MouseButton1
            and kind ~= Enum.UserInputType.Touch
            and input.KeyCode ~= Enum.KeyCode.ButtonA
            and input.KeyCode ~= Enum.KeyCode.Return
            and input.KeyCode ~= Enum.KeyCode.Space
        then
            return
        end
        if state.cancelPress then
            return
        end
        if self._activePress then
            self._activePress()
        end
        local ending, lost, destroyed
        local function finish(skipPaint)
            if not state.cancelPress then
                return
            end
            state.cancelPress = nil
            state.pressed = false
            state.pressType = nil
            if self._activePress == finish then
                self._activePress = nil
            end
            if ending then
                ending:Disconnect()
            end
            if lost then
                lost:Disconnect()
            end
            if destroyed then
                destroyed:Disconnect()
            end
            if not skipPaint and self._alive and button.Parent then
                state.paint()
            end
        end
        state.pressed = true
        state.pressType = kind
        state.cancelPress = finish
        self._activePress = finish
        state.paint()
        local inputService = game:GetService("UserInputService")
        ending = inputService.InputEnded:Connect(function(current)
            if
                current == input
                or (kind == Enum.UserInputType.MouseButton1 and current.UserInputType == kind)
                or (
                    kind ~= Enum.UserInputType.Touch
                    and kind ~= Enum.UserInputType.MouseButton1
                    and current.KeyCode == input.KeyCode
                )
            then
                finish()
            end
        end)
        if inputService.WindowFocusReleased then
            lost = inputService.WindowFocusReleased:Connect(function()
                finish()
            end)
        end
        destroyed = button.Destroying:Connect(function()
            finish(true)
        end)
    end)
    return button
end
function UI:OnInteraction(button, observer, options)
    self:Interactive(button)
    local state = self._hoverStates[button]
    if options and options.PreserveBackground then
        state.PreserveBackground = true
    end
    if not state.observers then
        state.observers = {}
    end
    table.insert(state.observers, observer)
    return button
end
function UI:frame(parent, props, token)
    local b =
        self:create("Frame", parent, merge({ BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, props))
    if token or not (props and props.BackgroundColor3) then
        self:bind(b, "BackgroundColor3", token or "Surface")
    end
    return b
end
function UI:text(parent, value, props, token)
    local b = self:create(
        "TextLabel",
        parent,
        merge({
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            Text = tostring(value or ""),
            Size = UDim2.new(1, 0, 0, 22),
            Font = Enum.Font.Gotham,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, props)
    )
    if token or not (props and props.TextColor3) then
        self:bind(b, "TextColor3", token or "Text")
    end
    return b
end
function UI:button(parent, value, props, token)
    local noHover = props and props.NoHover
    local config = merge({
        BorderSizePixel = 0,
        Text = tostring(value or ""),
        Size = UDim2.new(1, 0, 0, 32),
        AutoButtonColor = false,
        Active = true,
        Selectable = true,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, props)
    config.NoHover = nil
    local b = self:create("TextButton", parent, config)
    if token or not (props and props.BackgroundColor3) then
        self:bind(b, "BackgroundColor3", token or "Secondary")
    end
    if not (props and props.TextColor3) then
        self:bind(b, "TextColor3", token == "Primary" and "PrimaryText" or "Text")
    end
    if not noHover then
        self:Interactive(b)
    end
    return b
end
-- Small native vector-like icons: drawn with local frames/strokes, not
-- Unicode-dependent glyphs or downloaded asset IDs. Coordinates use a 16px box.
local nativeIconNames = {
    "arrow-right",
    "bell",
    "calendar",
    "chart",
    "check",
    "chevron-left",
    "chevron-right",
    "clock",
    "close",
    "cloud",
    "code",
    "controls",
    "database",
    "download",
    "eye",
    "file",
    "folder",
    "globe",
    "grid",
    "home",
    "inbox",
    "link",
    "lock",
    "menu",
    "minus",
    "more",
    "plus",
    "refresh",
    "search",
    "settings",
    "shield",
    "sparkles",
    "terminal",
    "users",
    "workflow",
}
local nativeIconSet = {}
for _, name in ipairs(nativeIconNames) do
    nativeIconSet[name] = true
end
function UI:GetIcons()
    return table.clone(nativeIconNames)
end
function UI:HasIcon(name)
    return type(name) == "string" and nativeIconSet[name] == true
end
local function shapeIcon(ui, parent, name, position, token)
    local root = ui:frame(parent, {
        Name = "Icon_" .. name,
        Size = UDim2.fromOffset(16, 16),
        Position = position,
        BackgroundTransparency = 1,
        Active = false,
    }, "Surface")
    local function line(x1, y1, x2, y2, thick)
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        local part = ui:frame(root, {
            Size = UDim2.fromOffset(len, thick or 1.4),
            Position = UDim2.fromOffset((x1 + x2 - len) / 2, (y1 + y2 - (thick or 1.4)) / 2),
            Rotation = math.deg(math.atan2(dy, dx)),
            Active = false,
        }, token)
        ui:radius(part, 1)
    end
    local function box(x, y, w, h, r)
        local part = ui:frame(root, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1,
            Active = false,
        }, token)
        ui:radius(part, r or 2)
        ui:stroke(part, token)
    end
    if name == "home" then
        line(2, 7, 8, 2)
        line(8, 2, 14, 7)
        line(4, 6, 4, 14)
        line(4, 14, 12, 14)
        line(12, 14, 12, 6)
        line(7, 14, 7, 10)
        line(7, 10, 9, 10)
        line(9, 10, 9, 14)
    elseif name == "controls" or name == "settings" then
        for i, x in ipairs({ 3, 8, 13 }) do
            local y = ({ 5, 10, 7 })[i]
            line(x, 2, x, y - 2)
            line(x, y + 2, x, 14)
            box(x - 2, y - 2, 4, 4, 1)
        end
    elseif name == "menu" then
        box(2, 2, 12, 12, 2)
        for y = 5, 11, 3 do
            line(5, y, 11, y)
        end
    elseif name == "chart" then
        line(2, 2, 2, 14)
        line(2, 14, 14, 14)
        line(5, 12, 5, 8, 2)
        line(9, 12, 9, 5, 2)
        line(13, 12, 13, 2, 2)
    elseif name == "workflow" then
        box(1, 2, 5, 5, 2)
        box(10, 9, 5, 5, 2)
        line(6, 4.5, 12.5, 4.5)
        line(12.5, 4.5, 12.5, 9)
    elseif name == "grid" then
        for i = 0, 1 do
            for j = 0, 1 do
                box(2 + i * 7, 2 + j * 7, 5, 5, 1)
            end
        end
    elseif name == "search" then
        box(2, 2, 9, 9, 5)
        line(10, 10, 14, 14, 1.6)
    elseif name == "close" then
        line(4, 4, 12, 12, 1.6)
        line(12, 4, 4, 12, 1.6)
    elseif name == "minus" then
        line(3, 8, 13, 8, 1.6)
    elseif name == "chevron-left" then
        line(10, 3.5, 5.5, 8, 1.5)
        line(5.5, 8, 10, 12.5, 1.5)
    elseif name == "chevron-right" then
        line(6, 3.5, 10.5, 8, 1.5)
        line(10.5, 8, 6, 12.5, 1.5)
    elseif name == "plus" then
        line(3, 8, 13, 8)
        line(8, 3, 8, 13)
    elseif name == "check" then
        line(3, 8, 7, 12)
        line(7, 12, 13, 4)
    elseif name == "arrow-right" then
        line(3, 8, 13, 8)
        line(13, 8, 9, 4)
        line(13, 8, 9, 12)
    elseif name == "download" then
        line(8, 2, 8, 10)
        line(4, 7, 8, 11)
        line(8, 11, 12, 7)
        line(3, 11, 3, 14)
        line(3, 14, 13, 14)
        line(13, 14, 13, 11)
    elseif name == "more" then
        for _, x in ipairs({ 3, 8, 13 }) do
            local dot = ui:frame(
                root,
                { Position = UDim2.fromOffset(x - 1, 7), Size = UDim2.fromOffset(2, 2), Active = false },
                token
            )
            ui:radius(dot, 1)
        end
    elseif name == "refresh" then
        local points = {
            { 8, 2 },
            { 12, 3 },
            { 14, 7 },
            { 13, 11 },
            { 10, 14 },
            { 5, 13 },
            { 2, 10 },
            { 2, 6 },
            { 4, 3 },
            {
                4,
                7,
            },
        }
        for i = 1, #points - 1 do
            line(points[i][1], points[i][2], points[i + 1][1], points[i + 1][2])
        end
        line(4, 3, 1, 3)
    elseif name == "users" then
        box(3, 2, 5, 5, 3)
        box(10, 3, 4, 4, 3)
        line(2, 13, 2, 11)
        line(2, 11, 4, 9)
        line(4, 9, 7, 9)
        line(7, 9, 9, 11)
        line(9, 11, 9, 13)
        line(11, 9, 12, 9)
        line(12, 9, 14, 11)
        line(14, 11, 14, 13)
    elseif name == "bell" then
        line(8, 2, 8, 3)
        line(4, 5, 8, 3)
        line(8, 3, 12, 5)
        line(4, 5, 4, 10)
        line(12, 5, 12, 10)
        line(4, 10, 2, 12)
        line(2, 12, 14, 12)
        line(14, 12, 12, 10)
        line(7, 14, 9, 14)
    elseif name == "shield" then
        line(8, 2, 14, 5)
        line(14, 5, 13, 10)
        line(13, 10, 8, 14)
        line(8, 14, 3, 10)
        line(3, 10, 2, 5)
        line(2, 5, 8, 2)
        line(5, 8, 7, 10)
        line(7, 10, 11, 6)
    elseif name == "code" then
        line(5, 4, 1.5, 8)
        line(1.5, 8, 5, 12)
        line(11, 4, 14.5, 8)
        line(14.5, 8, 11, 12)
        line(9.5, 3, 6.5, 13)
    elseif name == "terminal" then
        box(1.5, 3, 13, 10, 2)
        line(4, 6, 6.5, 8)
        line(6.5, 8, 4, 10)
        line(8.5, 10, 12, 10)
    elseif name == "folder" then
        line(2, 4, 7, 4)
        line(7, 4, 8.5, 6)
        line(8.5, 6, 14, 6)
        line(14, 6, 14, 13)
        line(14, 13, 2, 13)
        line(2, 13, 2, 4)
    elseif name == "sparkles" then
        line(7, 2, 8.5, 6.5)
        line(8.5, 6.5, 13, 8)
        line(13, 8, 8.5, 9.5)
        line(8.5, 9.5, 7, 14)
        line(7, 14, 5.5, 9.5)
        line(5.5, 9.5, 1, 8)
        line(1, 8, 5.5, 6.5)
        line(5.5, 6.5, 7, 2)
        line(13, 2, 13, 5)
        line(11.5, 3.5, 14.5, 3.5)
    elseif name == "database" then
        box(3, 2, 10, 4, 3)
        line(3, 4, 3, 12)
        line(13, 4, 13, 12)
        line(3, 8, 6, 9)
        line(6, 9, 10, 9)
        line(10, 9, 13, 8)
        line(3, 12, 6, 14)
        line(6, 14, 10, 14)
        line(10, 14, 13, 12)
    elseif name == "file" then
        line(4, 2, 9, 2)
        line(9, 2, 12, 5)
        line(12, 5, 12, 14)
        line(12, 14, 4, 14)
        line(4, 14, 4, 2)
        line(9, 2, 9, 5)
        line(9, 5, 12, 5)
        line(6, 8, 10, 8)
        line(6, 11, 10, 11)
    elseif name == "cloud" then
        line(3, 12, 13, 12)
        line(3, 12, 1.5, 10)
        line(1.5, 10, 2, 8)
        line(2, 8, 5, 7)
        line(5, 7, 6, 4)
        line(6, 4, 9, 3)
        line(9, 3, 12, 5)
        line(12, 5, 12, 8)
        line(12, 8, 14.5, 9)
        line(14.5, 9, 13, 12)
    elseif name == "lock" then
        box(3, 7, 10, 7, 2)
        line(5, 7, 5, 4)
        line(5, 4, 7, 2)
        line(7, 2, 9, 2)
        line(9, 2, 11, 4)
        line(11, 4, 11, 7)
        line(8, 10, 8, 12)
    elseif name == "calendar" then
        box(2, 3, 12, 11, 2)
        line(2, 6, 14, 6)
        line(5, 1.5, 5, 4.5)
        line(11, 1.5, 11, 4.5)
        line(5, 9, 6.5, 9)
        line(9.5, 9, 11, 9)
        line(5, 11.5, 6.5, 11.5)
    elseif name == "clock" then
        box(2, 2, 12, 12, 6)
        line(8, 4.5, 8, 8)
        line(8, 8, 11, 9.5)
    elseif name == "link" then
        line(2, 8, 6, 4)
        line(6, 4, 9, 4)
        line(9, 4, 10, 5)
        line(2, 8, 2, 11)
        line(2, 11, 5, 12)
        line(5, 12, 7, 10)
        line(6, 8, 10, 8)
        line(10, 8, 14, 4)
        line(14, 4, 11, 2)
        line(11, 2, 9, 3)
        line(10, 12, 14, 8)
        line(14, 8, 14, 6)
    elseif name == "eye" then
        line(1.5, 8, 5, 4.5)
        line(5, 4.5, 11, 4.5)
        line(11, 4.5, 14.5, 8)
        line(14.5, 8, 11, 11.5)
        line(11, 11.5, 5, 11.5)
        line(5, 11.5, 1.5, 8)
        box(6, 6, 4, 4, 2)
    elseif name == "inbox" then
        line(2, 8, 4, 3)
        line(4, 3, 12, 3)
        line(12, 3, 14, 8)
        line(14, 8, 14, 13)
        line(14, 13, 2, 13)
        line(2, 13, 2, 8)
        line(2, 8, 6, 8)
        line(6, 8, 7, 10)
        line(7, 10, 9, 10)
        line(9, 10, 10, 8)
        line(10, 8, 14, 8)
    elseif name == "globe" then
        box(2, 2, 12, 12, 6)
        box(5, 2, 6, 12, 3)
        line(2, 8, 14, 8)
    else
        box(4, 4, 8, 8, 2)
    end
    return root
end
-- Internal native vector icon helpers for Display and shell controls.
function UI:_icon(parent, name, position, token)
    return shapeIcon(self, parent, name, position, token)
end
local function paintIcon(ui, icon, token)
    if not icon then
        return
    end
    for _, piece in ipairs(icon:GetDescendants()) do
        if piece:IsA("UIStroke") then
            ui:bind(piece, "Color", token)
        elseif piece:IsA("Frame") and piece.BackgroundTransparency == 0 then
            ui:bind(piece, "BackgroundColor3", token)
        end
    end
end
function UI:_paintIcon(icon, token)
    paintIcon(self, icon, token)
end
function UI:radius(obj, px)
    px = px or 8
    local value = UDim.new(0, math.round(px))
    local corner = obj:FindFirstChildOfClass("UICorner")
    if not corner then
        corner = self:create("UICorner", obj, { CornerRadius = value })
    else
        corner.CornerRadius = value
    end
    self._radiusBindings[corner] = px
    return corner
end
function UI:stroke(obj, token)
    local stroke = obj:FindFirstChildOfClass("UIStroke")
    if not stroke then
        stroke =
            self:create("UIStroke", obj, { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
    end
    self:bind(stroke, "Color", token or "Border")
    return stroke
end
function UI:shadow(obj, blur, alpha, offset)
    if not self.Shadows then
        return nil
    end
    local shadow
    local ok = pcall(function()
        shadow = Instance.new("UIShadow")
        shadow.Name = "EtherealElevation"
        shadow.BlurRadius = UDim.new(0, blur or 18)
        shadow.Color = Color3.new(0, 0, 0)
        shadow.Transparency = alpha or 0.6
        shadow.Offset = UDim2.fromOffset(0, offset or 8)
        shadow.ShowBehindParent = true
        shadow.Parent = obj
    end)
    if not ok then
        if shadow then
            shadow:Destroy()
        end
        return nil
    end
    self._created += 1
    return shadow
end
function UI:pad(obj, n)
    n = n or 8
    local p = obj:FindFirstChildOfClass("UIPadding") or self:create("UIPadding", obj)
    p.PaddingTop = UDim.new(0, n)
    p.PaddingBottom = UDim.new(0, n)
    p.PaddingLeft = UDim.new(0, n)
    p.PaddingRight = UDim.new(0, n)
    return p
end
function UI:list(obj, gap, horizontal)
    return self:create("UIListLayout", obj, {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, gap or 8),
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
    })
end
function UI:connect(root, signal, fn)
    local scope = self._connections[root]
    if not scope then
        scope = {}
        self._connections[root] = scope
        scope[1] = root.Destroying:Connect(function()
            -- Let the other Destroying callbacks run before disconnecting them.
            task.defer(function()
                if self._connections[root] == scope then
                    self._connections[root] = nil
                    disconnectScope(scope)
                end
            end)
        end)
    end
    local conn = signal:Connect(fn)
    scope[#scope + 1] = conn
    return conn
end
function UI:emit(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Ethereal UI] callback: " .. tostring(err))
    end
end
-- One cancellable native tween per object, and only on an interaction.
-- No RenderStepped polling. Reduced motion makes all transitions immediate.
function UI:Tween(obj, props, duration, easingDirection, easingStyle)
    if not self._alive then
        return nil
    end
    local old = self._tweens[obj]
    self._tweens[obj] = nil
    if old then
        old.Tween:Cancel()
        old.Tween:Destroy()
    end
    if self.ReducedMotion or (duration and duration <= 0) then
        for k, v in pairs(props) do
            obj[k] = v
        end
        return nil
    end
    local service = game:GetService("TweenService")
    local info = TweenInfo.new(
        math.clamp(duration or 0.16, 0.03, easingStyle and 1.2 or 0.6),
        easingStyle or Enum.EasingStyle.Quad,
        easingDirection or Enum.EasingDirection.Out
    )
    local tween = service:Create(obj, info, props)
    local entry = { Tween = tween, Props = props }
    self._tweens[obj] = entry
    if tween.Completed then
        tween.Completed:Once(function()
            if self._tweens[obj] == entry then
                self._tweens[obj] = nil
                tween:Destroy()
            end
        end)
    end
    tween:Play()
    return tween
end
-- Scoped preference observers are notified only on an actual mode change.
-- Components initialize from ReducedMotion; no frame or idle input listener.
function UI:ObserveReducedMotion(owner, fn)
    assert(type(fn) == "function", "ReducedMotion observer requires a callback")
    local observers = self._reducedMotionObserversV10
    if not observers then
        observers = {}
        self._reducedMotionObserversV10 = observers
    end
    local token = { Callback = fn }
    local destroyed
    local function unsubscribe()
        if not observers[token] then
            return
        end
        observers[token] = nil
        if destroyed then
            destroyed:Disconnect()
            destroyed = nil
            token.DestroyConnection = nil
        end
    end
    token.Unsubscribe = unsubscribe
    observers[token] = token
    if owner then
        destroyed = owner.Destroying:Connect(unsubscribe)
        token.DestroyConnection = destroyed
    end
    return unsubscribe
end
function UI:SetReducedMotion(enabled)
    enabled = enabled == true
    if self.ReducedMotion == enabled then
        return
    end
    self.ReducedMotion = enabled
    if self.ReducedMotion then
        for obj, entry in pairs(self._tweens) do
            self._tweens[obj] = nil
            entry.Tween:Cancel()
            entry.Tween:Destroy()
            if obj.Parent then
                for k, v in pairs(entry.Props) do
                    obj[k] = v
                end
            end
        end
    end
    local observers = self._reducedMotionObserversV10
    if observers then
        local snapshot = {}
        for token in pairs(observers) do
            snapshot[#snapshot + 1] = token
        end
        for _, token in ipairs(snapshot) do
            if observers[token] then
                self:emit(token.Callback, enabled)
            end
        end
    end
end
function UI:GetDefaultPalette()
    return clonePalette(DARK)
end
function UI:GetPalette()
    return clonePalette(self.tokens)
end
function UI:GetTheme()
    return self._theme
end
function UI:GetThemeName()
    return self._theme == "Dark" and "Ethereal Dark" or "Custom"
end
-- Observe only explicit palette updates; no idle frame/input subscription.
-- Dependency names are optional: derived chart colors can subscribe to only
-- their surface/series tokens. Each consumer receives its own snapshots.
function UI:ObservePaletteChanged(owner, fn, dependencies)
    assert(type(fn) == "function", "Palette observer requires a callback")
    local observers = self._paletteObservers
    if not observers then
        observers = {}
        self._paletteObservers = observers
    end
    local token = { Callback = fn }
    if dependencies ~= nil then
        token.Dependencies = {}
        for _, name in ipairs(dependencies) do
            assert(DARK[name] ~= nil, "Unknown palette dependency: " .. tostring(name))
            token.Dependencies[name] = true
        end
    end
    local destroyed
    local function unsubscribe()
        if not observers[token] then
            return
        end
        observers[token] = nil
        if destroyed then
            destroyed:Disconnect()
            destroyed = nil
            token.DestroyConnection = nil
        end
    end
    token.Unsubscribe = unsubscribe
    observers[token] = token
    if owner then
        destroyed = owner.Destroying:Connect(unsubscribe)
        token.DestroyConnection = destroyed
    end
    return unsubscribe
end
function UI:SetPalette(patch)
    if not self._alive then
        return false, "UI already destroyed."
    end
    if self._paletteApplying then
        return false, "Palette update is already being dispatched."
    end
    local nextPalette, changed, changedSet = normalizePalette(patch, self.tokens)
    if not nextPalette then
        return false, changed
    end
    if #changed == 0 then
        return true
    end
    self._paletteApplying = true
    local previousTheme = self._theme
    self.tokens = nextPalette
    self._theme = isDefaultPalette(nextPalette) and "Dark" or "Custom"
    self._hoverColorCache = nil
    -- All binding roles, including active hover/press dependencies, are
    -- evaluated in-place; only actually changed properties are written.
    for obj, properties in pairs(self._bindings) do
        if obj.Parent then
            local h = self._hoverStates[obj]
            for property, token in pairs(properties) do
                if
                    changedSet[token]
                    or (h and h.inside and (property == "BackgroundColor3" or property == "TextColor3"))
                then
                    local color = self:_effectiveColor(obj, property, token)
                    if not sameColor(obj[property], color) then
                        obj[property] = color
                        self._themeWrites += 1
                    end
                    if property == "BackgroundColor3" and h and h.inside and not h.PreserveBackground then
                        h.paintedBackground = color
                    end
                end
            end
        end
    end
    -- Unbound literal colors are not theme tokens. Only repaint an active
    -- generic hover overlay; never repaint custom hue controls or artwork.
    for obj, h in pairs(self._hoverStates) do
        local properties = self._bindings[obj]
        if
            obj.Parent
            and h.inside
            and not h.PreserveBackground
            and (not properties or not properties.BackgroundColor3)
            and h.paintedBackground
            and sameColor(obj.BackgroundColor3, h.paintedBackground)
        then
            local color = self:_hoverColor(nil, h.oldColor or obj.BackgroundColor3, h.pressed)
            if not sameColor(obj.BackgroundColor3, color) then
                obj.BackgroundColor3 = color
                self._themeWrites += 1
            end
            h.paintedBackground = color
        end
    end
    local observers = self._paletteObservers
    if observers then
        local snapshot = {}
        for token in pairs(observers) do
            snapshot[#snapshot + 1] = token
        end
        for _, token in ipairs(snapshot) do
            if not self._alive then
                break
            end
            if observers[token] then
                local relevant = token.Dependencies == nil
                if not relevant then
                    for _, name in ipairs(changed) do
                        if token.Dependencies[name] then
                            relevant = true
                            break
                        end
                    end
                end
                if relevant then
                    paletteCallback(token.Callback, self:GetPalette(), table.clone(changed))
                end
            end
        end
    end
    if self._alive then
        if type(self._onPaletteChanged) == "function" then
            paletteCallback(self._onPaletteChanged, self:GetPalette(), table.clone(changed))
        end
        if previousTheme ~= self._theme then
            paletteCallback(self._onThemeChanged, self:GetThemeName())
        end
    end
    self._paletteApplying = false
    return true
end
function UI:ResetPalette()
    return self:SetPalette(DARK)
end
function UI:SetTheme(mode)
    if darkName(mode) then
        return self:ResetPalette()
    end
    if type(mode) == "table" then
        return self:SetPalette(mode)
    end
    return false, "Unknown named palette; use SetPalette({...}) or SetTheme('Dark')."
end
function UI:ToggleTheme()
    return false, "No implicit theme toggle; developers choose via SetPalette or ResetPalette."
end
function UI:GetMetrics()
    local tracked = 0
    local connected = 0
    for obj in pairs(self._bindings) do
        if obj.Parent then
            tracked += 1
        end
    end
    for _, scope in pairs(self._connections) do
        for _, conn in ipairs(scope) do
            if conn.Connected then
                connected += 1
            end
        end
    end
    if self._reducedMotionObserversV10 then
        for _, entry in pairs(self._reducedMotionObserversV10) do
            if entry.DestroyConnection and entry.DestroyConnection.Connected then
                connected += 1
            end
        end
    end
    if self._paletteObservers then
        for _, entry in pairs(self._paletteObservers) do
            if entry.DestroyConnection and entry.DestroyConnection.Connected then
                connected += 1
            end
        end
    end
    return {
        CreatedInstances = self._created,
        ThemeTrackedInstances = tracked,
        ThemeWrites = self._themeWrites,
        Connections = connected,
        LiveInstances = #self.screen:GetDescendants(),
    }
end
function UI:SetVisible(visible)
    if not visible then
        if self._activePress then
            self._activePress()
        end
        for _, w in ipairs(table.clone(self._windows)) do
            w:_settleVisibilityMotion()
            w._searchScrollToken = nil
            w:_cancelTransition()
            w:_cancelTabIndicator()
            w:CancelClose()
            if w._stopDrag then
                w._stopDrag()
            end
            if w._stopLauncher then
                w._stopLauncher()
            end
            if w.Search then
                w.Search:Close()
            end
            if w._closeProfile then
                w._closeProfile()
            end
        end
    end
    self.screen.Enabled = visible == true
end

local Window = {}
Window.__index = Window
local Tab = {}
local function tabIndex(self, k)
    if k == "Content" or k == "Root" then
        return Tab._ensurePage(self)
    end
    if Tab[k] then
        return Tab[k]
    end
    local maker = UI[k]
    if type(maker) == "function" and UI._componentNames[k] then
        return function(_, opts)
            return maker(self.Window.UI, self.Content, opts or {})
        end
    end
    return nil
end
Tab.__index = tabIndex
local HEADER_HEIGHT = 56
local SHELL_INSET = 8
local BODY_TOP = HEADER_HEIGHT + SHELL_INSET + 4
local SIDEBAR_GAP = 8
local function point(input)
    return input and input.Position and input.Position.X or 0,
        input and input.Position and input.Position.Y or 0
end
-- GuiObject.InputBegan + UserInputService.InputChanged / InputEnded:
-- drag starts only in the title hit area and follows the captured pointer.
local function clampAxis(center, size, parentSize, margin)
    if parentSize <= 0 then
        return center
    end
    local lo = size / 2 + margin
    local hi = parentSize - size / 2 - margin
    if hi < lo then
        return parentSize / 2
    end
    return math.clamp(center, lo, hi)
end
function Window:MoveTo(x, y)
    local root = self.Root
    if not root or self.Maximized then
        return
    end
    if self._visibilityMotion then
        if self._visibilityMotion.Direction == "closing" then
            return
        end
        self:_settleVisibilityMotion()
    end
    if self._actionSlide then
        self:_cancelTransition()
    end
    local area = self.UI.canvas.AbsoluteSize
    local size = root.AbsoluteSize
    x = clampAxis(x, size.X, area.X, 8)
    y = clampAxis(y, size.Y, area.Y, 8)
    root.Position = UDim2.fromOffset(x, y)
end
function Window:GetPosition()
    return self._visibilityMotion and self._visibilityMotion.RestPosition
        or self._actionSlide and self._actionSlide.Target == self.Root and self._actionSlide.RestPosition
        or self.Root.Position
end
function Window:SetSidebarCollapsed(value)
    if self.SingleTab then
        return false
    end
    self:_cancelTabIndicator()
    self.Collapsed = value == true
    if self._layout then
        self._layout()
    end
end
local function brandMark(ui, parent, offset, token)
    -- Original native geometric monogram: two interlocking rounded diamonds.
    -- Six instances, no external image, font glyph, network or versioned asset.
    local mark = ui:frame(parent, {
        Name = "EtherealMark",
        Position = offset,
        Size = UDim2.fromOffset(22, 22),
        BackgroundTransparency = 1,
        Active = false,
    })
    for _, y in ipairs({ 2, 10 }) do
        local loop = ui:frame(mark, {
            Name = "DiamondLoop",
            Position = UDim2.fromOffset(6, y),
            Size = UDim2.fromOffset(10, 10),
            Rotation = 45,
            BackgroundTransparency = 1,
            Active = false,
        }, token)
        ui:radius(loop, 2)
        local outline = ui:stroke(loop, token)
        outline.Thickness = 1.8
    end
    return mark
end
-- Callers may provide a Roblox-hosted image asset, without external HTTP,
-- disk access, recoloring, or a hover tooltip. nil/"" restores the native mark.
local function restoreImageUri(value)
    if value == nil or value == "" then
        return ""
    end
    if type(value) == "number" and value > 0 and value % 1 == 0 then
        return "rbxassetid://" .. string.format("%.0f", value)
    end
    if type(value) ~= "string" then
        return nil
    end
    if value:match("^%d+$") then
        return "rbxassetid://" .. value
    end
    if
        value:match("^rbxassetid://%d+$")
        or value:match("^rbxasset://[^%s]+$")
        or value:match("^rbxthumb://[^%s]+$")
    then
        return value
    end
    return nil
end
function Window:SetRestoreImage(value)
    local image = restoreImageUri(value)
    if image == nil then
        return false, "Use a Roblox image asset ID or Roblox content URI."
    end
    self._restoreImage = image
    if self.RestoreButton and self.RestoreButton.Parent then
        self.RestoreButton.Image = image
        if self._launcherTile then
            self._launcherTile.Visible = image == ""
        end
    end
    return true
end
function Window:SetBrandImage(value)
    local image = restoreImageUri(value)
    if image == nil then
        return false, "Use a Roblox image asset ID or Roblox content URI."
    end
    self._brandImage = image
    local brand = self.Brand
    if brand and brand.Parent then
        local ui = self.UI
        if image == "" then
            if self.BrandImage then
                self.BrandImage:Destroy()
                self.BrandImage = nil
            end
            brand.BackgroundTransparency = 0
            if not self.BrandMark then
                self.BrandMark = brandMark(ui, brand, UDim2.fromOffset(3, 3), "PrimaryText")
            end
            self.BrandMark.Visible = true
        else
            if self.BrandMark then
                self.BrandMark.Visible = false
            end
            brand.BackgroundTransparency = 1
            if not self.BrandImage then
                self.BrandImage = ui:create("ImageLabel", brand, {
                    Name = "BrandImage",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ImageColor3 = Color3.new(1, 1, 1),
                    ImageTransparency = 0,
                    ScaleType = Enum.ScaleType.Fit,
                    Active = false,
                })
            end
            self.BrandImage.Image = image
        end
    end
    return true
end
function Window:_ensureLauncher()
    if self.Launcher then
        return self.Launcher
    end
    local ui = self.UI
    local root = self.Root
    local dock = ui:frame(ui.canvas, {
        Name = "EtherealRestore",
        Size = UDim2.fromOffset(48, 48),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 90,
        Visible = false,
    })
    local button = ui:create("ImageButton", dock, {
        Name = "RestoreButton",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Active = true,
        Selectable = true,
        Image = self._restoreImage or "",
        ImageTransparency = 0,
        ImageColor3 = Color3.new(1, 1, 1),
        ScaleType = Enum.ScaleType.Fit,
    })
    -- Caller artwork is shown directly; only the no-image case uses a native mark.
    local tile = ui:frame(button, {
        Name = "Tile",
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.fromOffset(40, 40),
        Active = false,
        Visible = (self._restoreImage or "") == "",
    }, "Elevated")
    ui:radius(tile, 15)
    ui:stroke(tile, "InputBorder")
    brandMark(ui, tile, UDim2.fromOffset(10, 9), "Text")
    self.Launcher = dock
    self.RestoreButton = button
    self._launcherTile = tile
    local function move(x, y)
        local area = ui.canvas.AbsoluteSize
        x = clampAxis(x, 48, area.X, 8)
        y = clampAxis(y, 48, area.Y, 8)
        dock.Position = UDim2.fromOffset(x, y)
    end
    self._moveLauncher = move
    local UIS = game:GetService("UserInputService")
    local moved, change, ended, lost = false, nil, nil, nil
    local function stop()
        if change then
            change:Disconnect()
            change = nil
        end
        if ended then
            ended:Disconnect()
            ended = nil
        end
        if lost then
            lost:Disconnect()
            lost = nil
        end
    end
    self._stopLauncher = stop
    ui:connect(dock, button.InputBegan, function(input)
        local touch = input.UserInputType == Enum.UserInputType.Touch
        if change or self._actionSlide then
            return
        end -- the first touch/pointer owns this drag
        moved = false
        if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        stop()
        local ix, iy = point(input)
        local pos = dock.Position
        local area = ui.canvas.AbsoluteSize
        local cx = area.X * pos.X.Scale + pos.X.Offset
        local cy = area.Y * pos.Y.Scale + pos.Y.Offset
        change = UIS.InputChanged:Connect(function(current)
            if
                (touch and current ~= input)
                or (not touch and current.UserInputType ~= Enum.UserInputType.MouseMovement)
            then
                return
            end
            local x, y = point(current)
            local dx, dy = x - ix, y - iy
            if not moved and dx * dx + dy * dy < 36 then
                return
            end
            moved = true
            move(cx + dx, cy + dy)
        end)
        ended = UIS.InputEnded:Connect(function(current)
            if
                (touch and current == input)
                or (not touch and current.UserInputType == Enum.UserInputType.MouseButton1)
            then
                stop()
            end
        end)
        if UIS.WindowFocusReleased then
            lost = UIS.WindowFocusReleased:Connect(function()
                moved = true
                stop()
            end)
        end
    end)
    ui:connect(dock, button.Activated, function(input)
        if self._actionSlide then
            return
        end
        if
            moved
            and (
                not input
                or input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1
            )
        then
            moved = false
            return
        end
        stop()
        self:SetMinimized(false)
        self:Focus()
    end)
    ui:connect(root, root.Destroying, function()
        stop()
        dock:Destroy()
    end)
    ui:connect(dock, dock.Destroying, stop)
    ui:connect(dock, ui.canvas:GetPropertyChangedSignal("AbsoluteSize"), function()
        if change then
            moved = true
            stop()
        end
        if self._actionSlide and self._actionSlide.Target == dock then
            self:_cancelTransition()
        end
        local area = ui.canvas.AbsoluteSize
        local p = dock.Position
        move(area.X * p.X.Scale + p.X.Offset, area.Y * p.Y.Scale + p.Y.Offset)
    end)
    move(32, 64)
    return dock
end
-- Commit the real root/launcher geometry exactly once and animate only a
-- non-interactive outline surrogate. Charts never resize on tween frames.
function Window:GetMotionConfig()
    return motionCopy(self._motionConfig)
end
function Window:_motionFor(action)
    local config = self._motionConfig[action]
    if
        self.UI.ReducedMotion
        or ((action == "Open" or action == "Close") and not self._animateVisibility)
        or self.UI.screen.Enabled == false
    then
        return nil
    end
    if config.Style == "Instant" or config.Duration == 0 then
        return nil
    end
    return config
end
function Window:SetMotionConfig(patch)
    if not self.Root then
        return false, "Window destroyed."
    end
    local normalized, err = normalizeMotion(patch)
    if not normalized then
        return false, err
    end
    local nextConfig = motionMerge(self._motionConfig, normalized)
    local changed = {}
    for action, fields in pairs(nextConfig) do
        for key, value in pairs(fields) do
            if value ~= self._motionConfig[action][key] then
                changed[action] = true
                break
            end
        end
    end
    self._motionConfig = nextConfig
    local motion = self._visibilityMotion
    if motion and changed[motion.Action] then
        self:_settleVisibilityMotion()
    end
    if
        self.Root
        and (
            (self._actionSlide and changed[self._actionSlide.Action])
            or (self._transitionAction and changed[self._transitionAction])
        )
    then
        self:_cancelTransition()
    end
    return true
end
function Window:ResetMotionConfig()
    return self:SetMotionConfig(self._baseMotionConfig)
end
local function motionOffset(pos, config, entrance)
    local sign = entrance and -1 or 1
    local distance = config.Distance * sign
    local dx, dy = 0, 0
    if config.Direction == "Up" then
        dy = -distance
    elseif config.Direction == "Down" then
        dy = distance
    elseif config.Direction == "Left" then
        dx = -distance
    else
        dx = distance
    end
    return UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
end
local function motionTween(ui, obj, props, config)
    return ui:Tween(
        obj,
        props,
        config.Duration,
        Enum.EasingDirection[config.EasingDirection],
        Enum.EasingStyle[config.EasingStyle]
    )
end
local function transitionRect(ui, obj)
    if not obj or not obj.Parent then
        return nil
    end
    local area = ui.canvas.AbsoluteSize
    local size = obj.Size
    local pos = obj.Position
    local anchor = obj.AnchorPoint or Vector2.new()
    local w = area.X * size.X.Scale + size.X.Offset
    local h = area.Y * size.Y.Scale + size.Y.Offset
    if w <= 0 or h <= 0 then
        return nil
    end
    return {
        Position = UDim2.fromOffset(
            area.X * pos.X.Scale + pos.X.Offset - w * anchor.X,
            area.Y * pos.Y.Scale + pos.Y.Offset - h * anchor.Y
        ),
        Size = UDim2.fromOffset(w, h),
    }
end
function Window:_cancelTransition()
    local slide = self._actionSlide
    if slide then
        self._actionSlide = nil
        if slide.Target.Parent then
            if self.UI._alive then
                self.UI:Tween(slide.Target, {}, 0)
            end
            slide.Target.Position = slide.RestPosition
            slide.Target:SetAttribute("EtherealVisibilityLocked", nil)
        end
        if slide.Shield and slide.Shield.Parent then
            slide.Shield:Destroy()
        end
        if slide.Button and slide.Button.Parent then
            slide.Button.Active = slide.ButtonActive
            slide.Button.Selectable = slide.ButtonSelectable
        end
    end
    local ghost = self._transition
    if not ghost then
        return
    end
    self._transition = nil
    self._transitionAction = nil
    if ghost.Parent then
        if self.UI._alive then
            self.UI:Tween(ghost, {}, 0)
            local edge = ghost:FindFirstChildOfClass("UIStroke")
            if edge then
                self.UI:Tween(edge, {}, 0)
            end
        end
        ghost:Destroy()
    end
end
function Window:_animateTransition(from, to, action, config)
    self:_cancelTransition()
    local ui = self.UI
    if not from or not to or not config or not ui._alive or not self.Root then
        return
    end
    local duration = config.Duration
    local ghost = ui:frame(ui.overlay, {
        Name = "WindowTransition",
        Position = from.Position,
        Size = from.Size,
        BackgroundTransparency = 0.92,
        Active = false,
        ZIndex = 80,
    }, "Primary")
    self._transition = ghost
    self._transitionAction = action
    ui:radius(ghost, 18)
    local edge = ui:stroke(ghost, "Primary")
    edge.Thickness = 2
    edge.Transparency = 0.12
    motionTween(ui, ghost, { Position = to.Position, Size = to.Size, BackgroundTransparency = 1 }, config)
    -- Keep the moving outline perceptible during the first portion of travel.
    -- Fade late rather than erasing most of the movement with an immediate
    -- ease-out opacity tween. Both stages are native and cancel on interruption.
    task.delay(duration * 0.45, function()
        if self._transition == ghost and edge.Parent then
            ui:Tween(
                edge,
                { Transparency = 1 },
                duration * 0.55,
                Enum.EasingDirection.Out,
                Enum.EasingStyle.Quad
            )
        end
    end)
    task.delay(duration + 0.02, function()
        if self._transition == ghost then
            self:_cancelTransition()
        end
    end)
end
-- A size-stable native slide moves the complete live interface, not an
-- outline or repeated size/layout changes. CanvasGroup is deliberately
-- avoided: large/resized windows can exceed its texture/memory limits.
function Window:_animateActionSlide(target, action, config)
    self:_cancelTransition()
    if not target or not target.Parent or not target.Visible or not config or config.Distance <= 0 then
        return
    end
    local ui = self.UI
    local rest = target.Position
    local slide = {
        Action = action,
        Target = target,
        RestPosition = rest,
        RestSize = target.Size,
        StartPosition = motionOffset(rest, config, true),
        EndPosition = rest,
        Duration = config.Duration,
        Config = copy(config),
    }
    self._actionSlide = slide
    target:SetAttribute("EtherealVisibilityLocked", true)
    target.Position = slide.StartPosition
    if target == self.Launcher and self.RestoreButton then
        slide.Button = self.RestoreButton
        slide.ButtonActive = slide.Button.Active
        slide.ButtonSelectable = slide.Button.Selectable
        slide.Button.Active = false
        slide.Button.Selectable = false
    end
    slide.Shield = ui:create("TextButton", target, {
        Name = "WindowActionSlideShield",
        Text = "",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Active = true,
        Selectable = false,
        ZIndex = 1000,
        Size = UDim2.fromScale(1, 1),
    })
    local gui = game:GetService("GuiService")
    local chosen = gui.SelectedObject
    if chosen and chosen:IsDescendantOf(target) then
        gui.SelectedObject = nil
    end
    local input = game:GetService("UserInputService")
    local focused = input.GetFocusedTextBox and input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(target) then
        focused:ReleaseFocus()
    end
    local tween = motionTween(ui, target, { Position = rest }, config)
    if not tween or not tween.Completed then
        self:_cancelTransition()
        return
    end
    task.delay(config.Duration + 0.02, function()
        if self._actionSlide == slide then
            self:_cancelTransition()
        end
    end)
end
function Window:IsVisible()
    if not self.Root then
        return false
    end
    if self._visibilityMotion then
        return self._visibilityMotion.Direction == "opening"
    end
    if self.Minimized then
        return self.Launcher and self.Launcher.Visible == true or false
    end
    return self.Root.Visible == true
end
function Window:_settleVisibilityMotion(commit)
    local motion = self._visibilityMotion
    if not motion then
        return
    end
    self._visibilityMotion = nil
    if motion.Style == "Outline" then
        self:_cancelTransition()
    end
    local root = self.Root
    local ui = self.UI
    if motion.Added then
        motion.Added:Disconnect()
    end
    if root and root.Parent then
        if ui._alive then
            ui:Tween(root, {}, 0)
        end
        root.Position = motion.RestPosition
        root:SetAttribute("EtherealVisibilityLocked", nil)
        for _, entry in ipairs(motion.Disabled or {}) do
            if entry.Object.Parent then
                if entry.Interactable then
                    entry.Object.Interactable = true
                end
                if entry.Selectable then
                    entry.Object.Selectable = true
                end
            end
        end
        if motion.Shield and motion.Shield.Parent then
            motion.Shield:Destroy()
        end
        if commit ~= false then
            root.Visible = motion.Direction == "opening"
            if motion.Direction == "closing" and motion.DestroyOnClose then
                self:Destroy()
            end
        end
    end
end
function Window:_startVisibilityMotion(visible, destroyOnClose, initial)
    local root = self.Root
    if not root then
        return false
    end
    local ui = self.UI
    local old = self._visibilityMotion
    if old and (old.Direction == "opening") == visible then
        if not visible and destroyOnClose then
            old.DestroyOnClose = true
        end
        return true
    end
    local previousSlide = self._actionSlide and self._actionSlide.Target == root and self._actionSlide or nil
    local from = (old or previousSlide) and root.Position or nil
    local rest = old and old.RestPosition or previousSlide and previousSlide.RestPosition or root.Position
    self:_settleVisibilityMotion(false)
    self:_cancelTransition()
    if not initial and not old and root.Visible == visible then
        if not visible and destroyOnClose then
            self:Destroy()
        end
        return true
    end
    local action = visible and "Open" or "Close"
    local config = self:_motionFor(action)
    if not config then
        root.Position = rest
        root.Visible = visible
        if not visible and destroyOnClose then
            self:Destroy()
        end
        return true
    end
    local motion = {
        Action = action,
        Style = config.Style,
        Config = copy(config),
        Direction = visible and "opening" or "closing",
        RestPosition = rest,
        StartPosition = from or (visible and motionOffset(rest, config, true) or rest),
        EndPosition = visible and rest or motionOffset(rest, config, false),
        Duration = config.Duration,
        DestroyOnClose = destroyOnClose,
        Disabled = {},
    }
    self._visibilityMotion = motion
    root:SetAttribute("EtherealVisibilityLocked", true)
    root.Visible = config.Style == "Slide" or visible
    root.Position = config.Style == "Slide" and motion.StartPosition or rest
    motion.Shield = ui:create("TextButton", root, {
        Name = "WindowVisibilityShield",
        Text = "",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Active = true,
        Selectable = false,
        ZIndex = 1000,
        Size = UDim2.fromScale(1, 1),
    })
    local gui = game:GetService("GuiService")
    local chosen = gui.SelectedObject
    if chosen and chosen:IsDescendantOf(root) then
        gui.SelectedObject = nil
    end
    local input = game:GetService("UserInputService")
    local focused = input.GetFocusedTextBox and input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(root) then
        focused:ReleaseFocus()
    end
    -- Close retains the real UI through the exit, but its controls are inert.
    -- Only the dismissal walks current interactable/selectable controls.
    if not visible then
        local function disable(obj)
            if obj ~= motion.Shield and obj:IsA("GuiObject") then
                local class = obj.ClassName
                local s = obj.Selectable == true
                -- Ordinary labels/chart stroke frames need no property writes.
                local actionable = class == "TextButton"
                    or class == "ImageButton"
                    or class == "TextBox"
                    or class == "ScrollingFrame"
                    or s
                local i = actionable and obj.Interactable == true
                if i or s then
                    motion.Disabled[#motion.Disabled + 1] = { Object = obj, Interactable = i, Selectable = s }
                    if i then
                        obj.Interactable = false
                    end
                    if s then
                        obj.Selectable = false
                    end
                end
            end
        end
        for _, obj in ipairs(root:GetDescendants()) do
            disable(obj)
        end
        if root.DescendantAdded then
            motion.Added = root.DescendantAdded:Connect(disable)
        end
    end
    if config.Style == "Outline" then
        local rect = transitionRect(ui, root)
        if rect then
            local shifted = { Position = motionOffset(rect.Position, config, visible), Size = rect.Size }
            self:_animateTransition(visible and shifted or rect, visible and rect or shifted, action, config)
        end
        task.delay(config.Duration + 0.02, function()
            if self._visibilityMotion == motion then
                self:_settleVisibilityMotion()
            end
        end)
        return true
    end
    local tween = motionTween(ui, root, { Position = motion.EndPosition }, config)
    -- Older adapters without a completion signal cannot guarantee the motion
    -- scheduler; safely settle rather than leave a permanently locked window.
    if not tween or not tween.Completed then
        self:_settleVisibilityMotion()
        return true
    end
    task.delay(motion.Duration + 0.02, function()
        if self._visibilityMotion == motion then
            self:_settleVisibilityMotion()
        end
    end)
    return true
end
function Window:CancelClose()
    self._closePending = false
    if self.CloseDialog and self.CloseDialog:IsOpen() then
        self.CloseDialog:Close()
    end
end
function Window:ConfirmClose()
    if not self.Root or not self._closePending then
        return false
    end
    self._closePending = false
    if self.CloseDialog and self.CloseDialog:IsOpen() then
        self.CloseDialog:Close()
    end
    self.UI:emit(self._onClose, self)
    if self.Root then
        self:_setVisible(false, self._destroyOnClose)
    end
    return true
end
function Window:RequestClose()
    if not self.Root or not self:IsVisible() then
        return false
    end
    if self._visibilityMotion then
        self:_settleVisibilityMotion()
    end
    if self._actionSlide then
        self:_cancelTransition()
    end
    if self._closePending and self.CloseDialog and not self.CloseDialog:IsOpen() then
        self._closePending = false
    end
    if self._closePending then
        return false
    end
    self._closePending = true
    if self._closeConfirm == false then
        return self:ConfirmClose()
    end
    if not self.CloseDialog then
        local ui = self.UI
        local dialog = ui:AlertDialog(self._header, {
            Name = "CloseConfirmation",
            Title = "Close window?",
            Description = "The interface will close. You can return to it if the window is not destroyed.",
            ConfirmText = "Close window",
            CancelText = "Cancel",
            Width = 330,
            Height = 205,
            Destructive = true,
            Centered = true,
            CenterWithin = self.Root,
            OnConfirm = function()
                self:ConfirmClose()
            end,
            OnCancel = function()
                self:CancelClose()
            end,
            OnOpenChanged = function(open)
                if not open then
                    -- AlertDialog calls OnConfirm immediately after Close; cancellation from
                    -- Escape/outside clears the pending request on the next scheduler turn.
                    task.defer(function()
                        if self.CloseDialog and not self.CloseDialog:IsOpen() then
                            self._closePending = false
                        end
                    end)
                end
            end,
        })
        self.CloseDialog = dialog
        dialog.Root.Size = UDim2.fromOffset(0, 0)
        dialog.Root.ClipsDescendants = true
        dialog.Trigger.Active = false
        dialog.Trigger.Selectable = false
    end
    self.CloseDialog:Open()
    if not self.CloseDialog:IsOpen() then
        self._closePending = false
        return false
    end
    return true
end
function Window:SetMinimized(value)
    value = value == true
    if value == self.Minimized or not self.Root then
        return
    end
    self:_settleVisibilityMotion(false)
    self._searchScrollToken = nil
    self:_cancelTabIndicator()
    self:CancelClose()
    local root = self.Root
    local ui = self.UI
    self:_cancelTransition()
    local action = value and "Minimize" or "Restore"
    local config = self:_motionFor(action)
    local from = config
            and config.Style == "Outline"
            and (value and root.Visible and transitionRect(ui, root) or (not value and self.Launcher and self.Launcher.Visible and transitionRect(
                ui,
                self.Launcher
            )))
        or nil
    self:_cancelTransition()
    local gui = game:GetService("GuiService")
    if value then
        if self.Search then
            self.Search:Close()
        end
        if self._closeProfile then
            self._closeProfile()
        end
        if self._stopDrag then
            self._stopDrag()
        end
        self._expandedPosition = root.Position
        self._expandedSize = root.Size
        -- Minimize is an explicit request to expose the restore launcher, even
        -- if the caller previously hid the window. SetVisible(false) remains
        -- the separate action for hiding both.
        self._wasVisible = true
        local selection = gui.SelectedObject
        self._savedSelection = nil
        if selection and selection:IsDescendantOf(root) then
            self._savedSelection = selection
        end
        local launcher = self:_ensureLauncher()
        root.Visible = false
        launcher.Visible = true
        if self._savedSelection then
            gui.SelectedObject = self.RestoreButton
        end
    else
        if self._stopLauncher then
            self._stopLauncher()
        end
        self.Launcher.Visible = false
        root.Position = self._expandedPosition or root.Position
        root.Size = self._expandedSize or root.Size
        root.Visible = self._wasVisible ~= false
        if
            self._savedSelection
            and self._savedSelection.Parent
            and self._savedSelection:IsDescendantOf(root)
        then
            gui.SelectedObject = self._savedSelection
        elseif gui.SelectedObject == self.RestoreButton then
            gui.SelectedObject = self.MinimizeButton
        end
    end
    self.Minimized = value
    if not value and self._clampWindow then
        self._clampWindow()
    end
    if config and config.Style == "Slide" then
        self:_animateActionSlide(value and self.Launcher or root, action, config)
    elseif from then
        self:_animateTransition(from, transitionRect(ui, value and self.Launcher or root), action, config)
    end
end
function Window:SetMaximized(value)
    value = value == true
    if not self.Root or value == self.Maximized then
        return
    end
    self:_settleVisibilityMotion(false)
    self:_cancelTabIndicator()
    self:CancelClose()
    local root = self.Root
    self:_cancelTransition()
    local action = value and "Maximize" or "Unmaximize"
    local config = self:_motionFor(action)
    local from = config
            and config.Style == "Outline"
            and not self.Minimized
            and root.Visible
            and transitionRect(self.UI, root)
        or nil
    self:_cancelTransition()
    if self._stopDrag then
        self._stopDrag()
    end
    if self.Search then
        self.Search:Close()
    end
    if self._closeProfile then
        self._closeProfile()
    end
    if value then
        self._normalPosition = self.Minimized and self._expandedPosition or root.Position
        self._normalSize = self.Minimized and self._expandedSize or root.Size
    else
        root.Position = self._normalPosition or root.Position
        root.Size = self._normalSize or root.Size
        if self.Minimized then
            self._expandedPosition = root.Position
            self._expandedSize = root.Size
        end
    end
    self.Maximized = value
    if self._sizeConstraint then
        self._sizeConstraint.MaxSize = value and Vector2.new(100000, 100000) or self._normalMax
    end
    if self._syncResizeControls then
        self._syncResizeControls()
    end
    if value and self._fillViewport then
        self._fillViewport()
    elseif not self.Minimized and self._clampWindow then
        self._clampWindow()
    end
    if config and config.Style == "Slide" and not self.Minimized and root.Visible then
        self:_animateActionSlide(root, action, config)
    elseif from then
        self:_animateTransition(from, transitionRect(self.UI, root), action, config)
    end
end
-- UI-owned focus and sibling stacking: exactly one header shortcut dispatcher.
local function focusableWindow(ui, w)
    return w
        and not w._disposing
        and w.Root
        and w.Root.Parent
        and not w.Minimized
        and w:IsVisible()
        and ui.screen.Enabled ~= false
end
function UI:GetFocusedWindow()
    if focusableWindow(self, self._focusedWindow) then
        return self._focusedWindow
    end
    for i = #self._windows, 1, -1 do
        local w = self._windows[i]
        if focusableWindow(self, w) then
            self._focusedWindow = w
            return w
        end
    end
    self._focusedWindow = nil
    return nil
end
function UI:_focusWindow(w)
    if not focusableWindow(self, w) then
        return false
    end
    if self.overlay:FindFirstChild("PopupLayer") and self._focusedWindow ~= w then
        return false
    end
    local old = table.find(self._windows, w)
    if not old then
        return false
    end
    if old ~= #self._windows then
        table.remove(self._windows, old)
        table.insert(self._windows, w)
    end
    self._focusedWindow = w
    -- Root siblings stack as a unit; launcher layer remains above ordinary roots.
    for i, entry in ipairs(self._windows) do
        if entry.Root then
            entry.Root.ZIndex = math.min(89, i)
        end
    end
    return true
end
function Window:Focus()
    if not self.Root or self.UI.screen.Enabled == false then
        return false
    end
    if self.UI.overlay:FindFirstChild("PopupLayer") and self.UI._focusedWindow ~= self then
        return false
    end
    if self.Minimized then
        self:SetMinimized(false)
    end
    if not self:IsVisible() then
        self:SetVisible(true)
    end
    return self.UI:_focusWindow(self)
end
function UI:GetSearchFallbackKey()
    return self._searchFallbackKey
end
function UI:IsSearchFallbackKey(key)
    local name = fallbackKeyName(key)
    return name ~= nil and name == self._searchFallbackKey
end
-- Studio-only, explicit opt-in. Aggregate recognized action outcomes only;
-- never retain typed text, unrelated keys, raw input objects or timestamps.
function UI:SetSearchShortcutDiagnostics(enabled)
    if not enabled then
        self._searchDiagnostics = nil
        return true
    end
    local ok, studio = pcall(function()
        return game:GetService("RunService"):IsStudio()
    end)
    if not ok or not studio then
        return false, "Search shortcut diagnostics are Studio-only."
    end
    self._searchDiagnostics = {
        Enabled = true,
        PrimaryDelivered = 0,
        FallbackDelivered = 0,
        Opened = 0,
        Closed = 0,
        BlockedProcessed = 0,
        BlockedTyping = 0,
        BlockedModal = 0,
        BlockedCapture = 0,
        BlockedMotion = 0,
        BlockedCoreMenu = 0,
        NoWindow = 0,
        BlockedDisabled = 0,
    }
    return true
end
function UI:GetSearchShortcutDiagnostics()
    return copy(self._searchDiagnostics or { Enabled = false })
end
function UI:_searchDiagnostic(name)
    local d = self._searchDiagnostics
    if d then
        d[name] = (d[name] or 0) + 1
        d.LastOutcome = name
    end
end
function UI:_ensureWindowInputRouter()
    if self._windowInputRouter then
        return
    end
    local UIS = game:GetService("UserInputService")
    local ctrl = {}
    self._windowInputRouter = self:connect(self.screen, UIS.InputBegan, function(input, processed)
        local key = input.KeyCode
        if key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.RightControl then
            ctrl[key] = true
            return
        end
        if not self._alive or self.screen.Enabled == false then
            return
        end
        local kind = input.UserInputType
        if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
            if self.overlay:FindFirstChild("PopupLayer") then
                return
            end
            local x, y = point(input)
            local parent = self.screen.Parent
            -- Roblox resolves native z/hit order; mocks without PlayerGui use bounded geometry.
            local ok, objects = pcall(function()
                return parent:GetGuiObjectsAtPosition(x, y)
            end)
            if ok and type(objects) == "table" then
                for _, obj in ipairs(objects) do
                    for i = #self._windows, 1, -1 do
                        local w = self._windows[i]
                        if focusableWindow(self, w) and (obj == w.Root or obj:IsDescendantOf(w.Root)) then
                            self:_focusWindow(w)
                            return
                        end
                    end
                end
                return
            end
            for i = #self._windows, 1, -1 do
                local w = self._windows[i]
                if focusableWindow(self, w) then
                    local pos, size = w.Root.AbsolutePosition, w.Root.AbsoluteSize
                    if x >= pos.X and y >= pos.Y and x <= pos.X + size.X and y <= pos.Y + size.Y then
                        self:_focusWindow(w)
                        return
                    end
                end
            end
            return
        end
        local fallback = self._searchFallbackKey and key == Enum.KeyCode[self._searchFallbackKey]
        if key ~= Enum.KeyCode.K and not fallback then
            return
        end
        local native, down = pcall(function()
            return UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
        end)
        local control = ctrl[Enum.KeyCode.LeftControl] or ctrl[Enum.KeyCode.RightControl] or native and down
        local _, otherModifier = pcall(function()
            return UIS:IsKeyDown(Enum.KeyCode.LeftShift)
                or UIS:IsKeyDown(Enum.KeyCode.RightShift)
                or UIS:IsKeyDown(Enum.KeyCode.LeftAlt)
                or UIS:IsKeyDown(Enum.KeyCode.RightAlt)
                or UIS:IsKeyDown(Enum.KeyCode.LeftMeta)
                or UIS:IsKeyDown(Enum.KeyCode.RightMeta)
        end)
        -- pcall may return an error string if an input adapter lacks IsKeyDown;
        -- only a verified true is treated as another modifier.
        if otherModifier == true then
            return
        end
        if key == Enum.KeyCode.K and not control or fallback and control then
            return
        end
        self:_searchDiagnostic(fallback and "FallbackDelivered" or "PrimaryDelivered")
        if processed then
            self:_searchDiagnostic("BlockedProcessed")
            return
        end
        if self._keybindCaptureActive then
            self:_searchDiagnostic("BlockedCapture")
            return
        end
        local okMenu, coreMenu = pcall(function()
            return game:GetService("GuiService").MenuIsOpen
        end)
        if okMenu and coreMenu == true then
            self:_searchDiagnostic("BlockedCoreMenu")
            return
        end
        local w = self:GetFocusedWindow()
        if not w or not w.Search then
            self:_searchDiagnostic("NoWindow")
            return
        end
        if
            w._visibilityMotion
            or w._actionSlide
            or w.Root:GetAttribute("EtherealVisibilityLocked") == true
        then
            self:_searchDiagnostic("BlockedMotion")
            return
        end
        local ok, focused = pcall(function()
            return UIS:GetFocusedTextBox()
        end)
        local open = w.Search:IsOpen()
        if
            ok
            and focused
            and not (open and w.Search._portalCard and focused:IsDescendantOf(w.Search._portalCard))
        then
            self:_searchDiagnostic("BlockedTyping")
            return
        end
        if open then
            w.Search:Close()
            self:_searchDiagnostic("Closed")
            return
        end
        if self.overlay:FindFirstChild("PopupLayer") then
            self:_searchDiagnostic("BlockedModal")
            return
        end
        w.Search:Open()
        self:_searchDiagnostic(w.Search:IsOpen() and "Opened" or "BlockedDisabled")
    end)
    self._windowInputEndRouter = self:connect(self.screen, UIS.InputEnded, function(input)
        local key = input.KeyCode
        if key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.RightControl then
            ctrl[key] = nil
        end
    end)
    if UIS.WindowFocusReleased then
        self._windowFocusLostRouter = self:connect(self.screen, UIS.WindowFocusReleased, function()
            table.clear(ctrl)
        end)
    end
    local gui = game:GetService("GuiService")
    if gui.GetPropertyChangedSignal then
        self._windowSelectionRouter = self:connect(
            self.screen,
            gui:GetPropertyChangedSignal("SelectedObject"),
            function()
                local obj = gui.SelectedObject
                if not obj or self.overlay:FindFirstChild("PopupLayer") then
                    return
                end
                for i = #self._windows, 1, -1 do
                    local w = self._windows[i]
                    if focusableWindow(self, w) and obj:IsDescendantOf(w.Root) then
                        self:_focusWindow(w)
                        return
                    end
                end
            end
        )
    end
end
function UI:_releaseWindowInputRouter()
    local scope = self._connections[self.screen]
    for _, name in ipairs({
        "_windowInputRouter",
        "_windowInputEndRouter",
        "_windowFocusLostRouter",
        "_windowSelectionRouter",
    }) do
        local conn = self[name]
        if conn then
            conn:Disconnect()
            self[name] = nil
            if scope then
                local index = table.find(scope, conn)
                if index then
                    table.remove(scope, index)
                end
            end
        end
    end
    if scope and #scope == 1 then
        disconnectScope(scope)
        self._connections[self.screen] = nil
    end
end
function UI:CreateWindow(opts)
    opts = opts or {}
    local normalized = {}
    if opts.Motion ~= nil then
        local parsed, err = normalizeMotion(opts.Motion)
        assert(parsed, err)
        normalized = parsed
    end
    local baseMotion = motionMerge(defaultMotion(opts), self._motionDefaults)
    local resolvedMotion = motionMerge(baseMotion, normalized)
    local window = setmetatable({
        UI = self,
        Tabs = {},
        Selected = nil,
        Lazy = opts.Lazy ~= false,
        PrebuildContainers = opts.PrebuildContainers == true,
        Collapsed = false,
        Minimized = false,
        Maximized = false,
        Resizable = opts.Resizable ~= false,
        SingleTab = opts.SingleTab == true,
        _popoutEnabled = opts.Popouts == true,
    }, Window)
    window:SetRestoreImage(opts.RestoreImage)
    local root = self:frame(self.canvas, {
        Name = opts.Name or "EtherealWindow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = opts.Position or UDim2.fromScale(0.5, 0.5),
        Size = opts.Size
            or (
                self.canvas.AbsoluteSize.X > 0
                    and self.canvas.AbsoluteSize.Y > 0
                    and UDim2.fromOffset(
                        math.min(1240, self.canvas.AbsoluteSize.X * 0.88),
                        math.min(800, self.canvas.AbsoluteSize.Y * 0.88)
                    )
                or UDim2.fromScale(0.88, 0.88)
            ),
        ClipsDescendants = true,
        Active = true,
    }, "Background")
    local duration = opts.WindowTransitionDuration
    window._transitionDuration = legacyDuration(duration, 0.28)
    window._baseMotionConfig = baseMotion
    window._motionConfig = resolvedMotion
    window._animateVisibility = opts.AnimateVisibility ~= false
    window._openDuration = legacyDuration(opts.WindowOpenDuration, 0.30)
    window._closeDuration = legacyDuration(opts.WindowCloseDuration, 0.24)
    window.Root = root
    window._onClose = opts.OnClose
    window._destroyOnClose = opts.DestroyOnClose == true
    window._closeConfirm = opts.CloseConfirm ~= false
    self:ObserveReducedMotion(root, function(enabled)
        if enabled then
            window:_cancelTransition()
            window:_cancelTabIndicator()
            window:_settleVisibilityMotion()
        end
    end)
    self:connect(root, root.Destroying, function()
        window:_cancelTransition()
        window:_cancelTabIndicator()
        window:_settleVisibilityMotion(false)
    end)
    -- Roblox UICorner rounds only its host rendering; it does not mask child
    -- backgrounds to the same path. Inset the opaque header and sidebar and
    -- round each of them independently, leaving the outer 26px corner visible.
    self:radius(root, 26)
    self:stroke(root, "Border")
    self:shadow(root, 24, 0.55, 8)

    -- Default reference size is not a resize ceiling. Retain an explicit
    -- caller MaxSize for normal resizing, but maximize always fills safe area.
    window._normalMax = opts.MaxSize or Vector2.new(100000, 100000)
    window._minimumSize = opts.MinSize or Vector2.new(480, 340)
    window._sizeConstraint = self:create("UISizeConstraint", root, { MaxSize = window._normalMax })
    function window._fillViewport()
        local a = self.canvas.AbsoluteSize
        if a.X <= 0 or a.Y <= 0 then
            return
        end
        local w, h = math.max(1, a.X - 16), math.max(1, a.Y - 16)
        root.Size = UDim2.fromOffset(w, h)
        root.Position = UDim2.fromOffset(a.X / 2, a.Y / 2)
        if window.Minimized then
            window._expandedSize = root.Size
            window._expandedPosition = root.Position
        end
    end
    local head = self:frame(root, {
        Name = "TopBar",
        Position = UDim2.fromOffset(SHELL_INSET, SHELL_INSET),
        Size = UDim2.new(1, -2 * SHELL_INSET, 0, HEADER_HEIGHT),
    }, "Surface")
    self:radius(head, 19)
    window._header = head
    self:frame(
        head,
        { Name = "HeaderHairline", Position = UDim2.new(0, 18, 1, -1), Size = UDim2.new(1, -36, 0, 1) },
        "Border"
    )
    local brand = self:frame(
        head,
        { Name = "Brand", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(28, 28) },
        "Primary"
    )
    self:radius(brand, 10)
    window.Brand = brand
    if not window:SetBrandImage(opts.BrandImage) then
        window:SetBrandImage(nil)
    end
    local title = self:text(head, opts.Title or "Ethereal UI", {
        Name = "WindowTitle",
        Position = UDim2.fromOffset(52, 9),
        Size = UDim2.new(1, -429, 0, 20),
        TextSize = 14,
        Font = "SemiBold",
    })
    local subtitle = self:text(head, opts.Subtitle or "Workspace  /  Overview", {
        Name = "WindowBreadcrumb",
        Position = UDim2.fromOffset(52, 30),
        Size = UDim2.new(1, -429, 0, 16),
        TextSize = 12,
    }, "Muted")
    local function tool(label, x, size, fn)
        local b = self:button(
            head,
            label,
            { Position = UDim2.new(1, x, 0, 12), Size = UDim2.fromOffset(size, 32), TextSize = 15 },
            "Surface"
        )
        self:radius(b, 8)
        b.BackgroundTransparency = 1
        local edge = self:stroke(b, "Border")
        edge.Transparency = 1
        self:OnInteraction(b, function(_, focused, active)
            edge.Transparency = if active and focused then 0 else 1
            self:bind(edge, "Color", if focused then "Primary" else "Border")
        end)
        self:PressFeedback(b)
        self:connect(root, b.Activated, function()
            if b.Active then
                fn()
            end
        end)
        return b
    end
    local close = tool("", -42, 32, function()
        window:RequestClose()
    end)
    window.CloseButton = close
    close.Name = "CloseButton"
    shapeIcon(self, close, "close", UDim2.new(0.5, -8, 0.5, -8), "Muted")
    window.MaximizeButton = tool("", -80, 32, function()
        window:SetMaximized(not window.Maximized)
    end)
    window.MaximizeButton.Name = "MaximizeButton"
    -- Native outline(s), no font glyph dependency. Two overlapping outlines
    -- signal restore; a single outline signals maximize.
    local maxGlyph = self:frame(window.MaximizeButton, {
        Name = "MaximizeGlyph",
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(0.5, -6, 0.5, -6),
        BackgroundTransparency = 1,
        Active = false,
    })
    self:radius(maxGlyph, 1)
    self:stroke(maxGlyph, "Muted")
    local restoreBack = self:frame(window.MaximizeButton, {
        Name = "RestoreBack",
        Size = UDim2.fromOffset(10, 10),
        Position = UDim2.new(0.5, -3, 0.5, -8),
        BackgroundTransparency = 1,
        Visible = false,
        Active = false,
    })
    self:radius(restoreBack, 1)
    self:stroke(restoreBack, "Muted")
    local restoreFront = self:frame(window.MaximizeButton, {
        Name = "RestoreFront",
        Size = UDim2.fromOffset(10, 10),
        Position = UDim2.new(0.5, -7, 0.5, -4),
        Visible = false,
        Active = false,
    }, "Surface")
    self:radius(restoreFront, 1)
    self:stroke(restoreFront, "Muted")
    window.MinimizeButton = tool("", -118, 32, function()
        window:SetMinimized(not window.Minimized)
    end)
    window.MinimizeButton.Name = "MinimizeButton"
    shapeIcon(self, window.MinimizeButton, "minus", UDim2.new(0.5, -8, 0.5, -8), "Muted")
    local profile = self:button(head, "", {
        Name = "Profile",
        Position = UDim2.new(1, -159, 0, 11),
        Size = UDim2.fromOffset(34, 34),
        BackgroundTransparency = 1,
        NoHover = false,
    }, "Surface")
    self:radius(profile, 17)
    local profileEdge = self:stroke(profile, "Border")
    self:OnInteraction(profile, function(hover, focus)
        self:bind(profileEdge, "Color", if focus then "Primary" elseif hover then "InputBorder" else "Border")
    end)
    self:PressFeedback(profile)
    local players = game:GetService("Players")
    local player = players.LocalPlayer
    local displayName = player and (player.DisplayName or player.Name) or "Local preview"
    local username = player and player.Name or "Studio session"
    local fallback = self:text(profile, string.sub(username, 1, 2):upper(), {
        Size = UDim2.fromScale(1, 1),
        Active = false,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, "Text")
    local explicitAvatar = type(opts.AvatarImage) == "string" and opts.AvatarImage ~= ""
    local avatar = self:create("ImageLabel", profile, {
        Name = "Avatar",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Image = explicitAvatar and opts.AvatarImage or "",
        Visible = explicitAvatar,
        ZIndex = 2,
        Active = false,
    })
    self:radius(avatar, 17)
    local statusDot = self:frame(profile, {
        Name = "OnlineStatus",
        Position = UDim2.new(1, -9, 1, -9),
        Size = UDim2.fromOffset(9, 9),
        ZIndex = 3,
    }, player and "Success" or "Muted")
    self:radius(statusDot, 5)
    local dotStroke = self:stroke(statusDot, "Surface")
    dotStroke.Thickness = 2
    if explicitAvatar then
        fallback.Visible = false
    elseif opts.LoadAvatar ~= false and player and player.UserId > 0 then
        task.spawn(function()
            local ok, image, ready = pcall(function()
                return players:GetUserThumbnailAsync(
                    player.UserId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size150x150
                )
            end)
            if ok and image and ready and avatar.Parent then
                avatar.Image = image
                avatar.Visible = true
                fallback.Visible = false
            end
        end)
    end
    local profileMenu, profileLayer
    local profileRole, profileActions = nil, {}
    local gui = game:GetService("GuiService")
    local UIS = game:GetService("UserInputService")
    window.ProfileButton = profile
    local function profileUsable()
        return self._alive
            and profile.Parent
            and profile.Active
            and root.Parent
            and root.Visible ~= false
            and self.screen.Enabled ~= false
            and not window.Minimized
            and not window._visibilityMotion
            and root:GetAttribute("EtherealVisibilityLocked") ~= true
    end
    local function restoreProfileSelection(layer)
        local current = gui.SelectedObject
        if profileUsable() and (not current or (layer and current:IsDescendantOf(layer))) then
            gui.SelectedObject = profile
        end
    end
    window._closeProfile = function()
        local layer = profileLayer
        if not layer then
            return
        end
        profileLayer = nil
        profileMenu = nil
        if self._activeProfileWindow == window then
            self._activeProfileWindow = nil
        end
        restoreProfileSelection(layer)
        if layer.Parent then
            layer:Destroy()
        end
    end
    function window:CloseProfileMenu()
        self._closeProfile()
    end
    function window:IsProfileMenuOpen()
        return profileLayer ~= nil
    end
    function window:SetProfileRole(role)
        if role ~= nil and type(role) ~= "string" then
            return false, "ProfileRole must be text or nil"
        end
        if role == "" then
            role = nil
        end
        if profileRole == role then
            return true
        end
        self._closeProfile()
        profileRole = role
        return true
    end
    function window:GetProfileRole()
        return profileRole
    end
    function window:GetProfileActions()
        local out = {}
        for i, item in ipairs(profileActions) do
            out[i] = table.clone(item)
        end
        return out
    end
    function window:SetProfileActions(actions)
        if actions == nil then
            actions = {}
        end
        if type(actions) ~= "table" or #actions > 64 then
            return false, "ProfileActions must be an array of at most 64 items"
        end
        local result, ids = {}, {}
        for i, item in ipairs(actions) do
            if type(item) ~= "table" then
                return false, "Invalid profile action at " .. i
            end
            if item.Separator == true then
                result[#result + 1] = { Separator = true }
            else
                local label = item.Label
                if type(label) ~= "string" or label:match("^%s*$") then
                    return false, "Profile action requires Label"
                end
                local id = item.Id or ("profile-action-" .. i)
                if type(id) ~= "string" or id == "" or ids[id] then
                    return false, "Invalid or duplicate profile action Id"
                end
                ids[id] = true
                local callback = item.Callback or item.Action
                if callback ~= nil and type(callback) ~= "function" then
                    return false, "Profile action Callback must be a function"
                end
                if not item.Disabled and type(callback) ~= "function" then
                    return false, "Enabled profile action requires a Callback"
                end
                local icon = item.IconName or item.Icon or "arrow-right"
                if type(icon) ~= "string" then
                    return false, "Profile action IconName must be text"
                end
                if item.Group ~= nil and type(item.Group) ~= "string" then
                    return false, "Profile action Group must be text"
                end
                result[#result + 1] = {
                    Id = id,
                    Label = label,
                    IconName = self.UI:HasIcon(icon) and icon or "arrow-right",
                    Callback = callback,
                    Disabled = item.Disabled == true,
                    Group = item.Group,
                }
            end
        end
        self._closeProfile()
        profileActions = result
        return true
    end
    window:SetProfileRole(opts.ProfileRole)
    local okProfile, profileError = window:SetProfileActions(opts.ProfileActions)
    if not okProfile then
        window.ProfileActionsError = profileError
    end
    function window:OpenProfileMenu()
        if profileLayer then
            return true
        end
        if not profileUsable() then
            return false
        end
        -- Another profile can be programmatically replaced; ordinary modal/menu
        -- layers must be dismissed first. No UI can escape this window's lock.
        local old = self.UI._activeProfileWindow
        if old and old ~= self and old._closeProfile then
            old._closeProfile()
        end
        if self.UI.overlay:FindFirstChild("PopupLayer") then
            return false
        end
        if not self.UI:_focusWindow(self) then
            return false
        end
        local ui = self.UI
        local layer = ui:frame(ui.overlay, {
            Name = "PopupLayer",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 120,
            Active = false,
        })
        profileLayer = layer
        ui._activeProfileWindow = self
        local shade = ui:create("TextButton", layer, {
            Name = "ProfileOutside",
            Text = "",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Selectable = false,
            ZIndex = 1,
        })
        local panel = ui:frame(layer, {
            Name = "ProfileMenu",
            Size = UDim2.fromOffset(236, 84),
            Active = true,
            ClipsDescendants = true,
            ZIndex = 2,
        }, "Popover")
        profileMenu = panel
        ui:radius(panel, 14)
        ui:stroke(panel, "Border")
        ui:shadow(panel, 12, 0.65, 4)
        local headerH = profileRole and 71 or 53
        local header = ui:frame(panel, {
            Name = "ProfileHeader",
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.new(1, -20, 0, headerH),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Active = false,
        }, "Popover")
        local portrait = ui:frame(header, {
            Name = "ProfilePortrait",
            Position = UDim2.fromOffset(0, 2),
            Size = UDim2.fromOffset(38, 38),
            Active = false,
        }, "Elevated")
        ui:radius(portrait, 19)
        local initials = ui:text(portrait, string.sub(username, 1, 2):upper(), {
            Name = "ProfileInitials",
            Size = UDim2.fromScale(1, 1),
            TextSize = 12,
            Font = "SemiBold",
            TextXAlignment = Enum.TextXAlignment.Center,
            Active = false,
        }, "Text")
        local thumb = ui:create("ImageLabel", portrait, {
            Name = "ProfileAvatar",
            Size = UDim2.fromScale(1, 1),
            Image = avatar.Image,
            Visible = avatar.Visible and avatar.Image ~= "",
            BackgroundTransparency = 1,
            Active = false,
        })
        ui:radius(thumb, 19)
        initials.Visible = not thumb.Visible
        local dot = ui:frame(portrait, {
            Name = "ProfileSessionDot",
            Position = UDim2.new(1, -9, 1, -9),
            Size = UDim2.fromOffset(9, 9),
            ZIndex = 3,
            Active = false,
        }, player and "Success" or "Muted")
        ui:radius(dot, 5)
        local stroke = ui:stroke(dot, "Popover")
        stroke.Thickness = 2
        local displayText = ui:text(header, displayName, {
            Name = "ProfileDisplayName",
            Position = UDim2.fromOffset(48, 0),
            Size = UDim2.new(1, -48, 0, 19),
            TextSize = 13,
            Font = "SemiBold",
            Active = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Text")
        local userText = ui:text(header, player and ("@" .. username) or username, {
            Name = "ProfileUsername",
            Position = UDim2.fromOffset(48, 19),
            Size = UDim2.new(1, -48, 0, 15),
            TextSize = 11,
            Active = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local status = ui:text(header, player and "In this session" or "Local preview", {
            Name = "ProfileSessionStatus",
            Position = UDim2.fromOffset(48, 34),
            Size = UDim2.new(1, -48, 0, 15),
            TextSize = 11,
            Active = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, player and "Success" or "Muted")
        if profileRole then
            local role = ui:frame(header, {
                Name = "ProfileRoleBadge",
                Position = UDim2.fromOffset(48, 53),
                Size = UDim2.new(1, -48, 0, 17),
                Active = false,
            }, "Elevated")
            ui:radius(role, 5)
            ui:text(role, profileRole, {
                Name = "ProfileRole",
                Position = UDim2.fromOffset(5, 0),
                Size = UDim2.new(1, -10, 1, 0),
                TextSize = 10,
                Active = false,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Muted")
        end
        local listTop = 10 + headerH + 8
        local scroll
        local rows, enabled, total = {}, {}, 0
        local selected
        local activated = false
        local function activate(row)
            if
                activated
                or profileLayer ~= layer
                or not row
                or not row.Button.Active
                or row.Action.Disabled
                or not profileUsable()
            then
                return
            end
            activated = true
            self._closeProfile()
            ui:emit(row.Action.Callback, self)
        end
        if #profileActions > 0 then
            ui:frame(panel, {
                Name = "ProfileDivider",
                Position = UDim2.new(0, 10, 0, listTop - 4),
                Size = UDim2.new(1, -20, 0, 1),
                BackgroundTransparency = 0.25,
                Active = false,
            }, "Border")
            scroll = ui:create("ScrollingFrame", panel, {
                Name = "ProfileActions",
                Position = UDim2.fromOffset(6, listTop),
                Size = UDim2.new(1, -12, 1, -listTop - 6),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                CanvasSize = UDim2.fromOffset(0, 0),
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ClipsDescendants = true,
                Active = true,
            })
            local lastGroup
            for _, action in ipairs(profileActions) do
                if action.Separator then
                    ui:frame(scroll, {
                        Name = "ProfileActionSeparator",
                        Position = UDim2.fromOffset(5, total + 4),
                        Size = UDim2.new(1, -12, 0, 1),
                        BackgroundTransparency = 0.18,
                        Active = false,
                    }, "Border")
                    total += 9
                else
                    if action.Group and action.Group ~= lastGroup then
                        ui:text(scroll, action.Group, {
                            Name = "ProfileActionGroup",
                            Position = UDim2.fromOffset(7, total),
                            Size = UDim2.new(1, -14, 0, 17),
                            TextSize = 10,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            Active = false,
                        }, "Muted")
                        total += 18
                    end
                    lastGroup = action.Group
                    local row = ui:button(scroll, action.Label, {
                        Name = "ProfileAction",
                        Position = UDim2.fromOffset(2, total),
                        Size = UDim2.new(1, -7, 0, 30),
                        TextSize = 12,
                        TextTransparency = 1,
                        BackgroundTransparency = 1,
                        Active = not action.Disabled,
                        Selectable = not action.Disabled,
                    }, "Popover")
                    row:SetAttribute("ProfileActionId", action.Id)
                    ui:radius(row, 9)
                    local icon = shapeIcon(
                        ui,
                        row,
                        action.IconName,
                        UDim2.fromOffset(8, 7),
                        action.Disabled and "Subtle" or "Muted"
                    )
                    icon.Name = "ProfileActionIcon"
                    local text = ui:text(row, action.Label, {
                        Name = "ProfileActionLabel",
                        Position = UDim2.fromOffset(31, 0),
                        Size = UDim2.new(1, -42, 1, 0),
                        TextSize = 12,
                        Font = "Medium",
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Active = false,
                    }, action.Disabled and "Subtle" or "Text")
                    local arrow = shapeIcon(ui, row, "chevron-right", UDim2.new(1, -17, 0.5, -8), "Muted")
                    arrow.Name = "ProfileActionArrow"
                    arrow.Visible = not action.Disabled
                    text.Size = UDim2.new(1, -52, 1, 0)
                    local entry = { Button = row, Action = action, Y = total }
                    rows[#rows + 1] = entry
                    if not action.Disabled then
                        enabled[#enabled + 1] = entry
                        ui:PressFeedback(row)
                        ui:connect(layer, row.Activated, function()
                            activate(entry)
                        end)
                        ui:connect(layer, row.SelectionGained, function()
                            if profileLayer == layer then
                                selected = entry
                            end
                        end)
                        ui:connect(layer, row.MouseEnter, function()
                            if profileLayer == layer then
                                selected = entry
                            end
                        end)
                    end
                    total += 32
                end
            end
            scroll.CanvasSize = UDim2.fromOffset(0, total)
            for i, entry in ipairs(enabled) do
                entry.Button.NextSelectionUp = enabled[(i - 2) % #enabled + 1].Button
                entry.Button.NextSelectionDown = enabled[i % #enabled + 1].Button
            end
        end
        local function selectRow(entry)
            if not entry or profileLayer ~= layer then
                return
            end
            selected = entry
            gui.SelectedObject = entry.Button
            if scroll then
                local y = scroll.CanvasPosition.Y
                local viewport = scroll.AbsoluteSize.Y
                if entry.Y < y then
                    scroll.CanvasPosition = Vector2.new(0, entry.Y)
                elseif entry.Y + 30 > y + viewport then
                    scroll.CanvasPosition = Vector2.new(0, math.max(0, entry.Y + 30 - viewport))
                end
            end
        end
        local function reflow()
            if profileLayer ~= layer then
                return
            end
            local s = ui.overlay.AbsoluteSize
            local margin = math.min(6, math.max(0, math.floor(math.min(s.X, s.Y) / 2) - 1))
            local w = math.max(1, math.min(236, s.X - 2 * margin))
            local desired = listTop + (scroll and total + 6 or 2)
            local h = math.max(1, math.min(desired, s.Y - 2 * margin))
            local origin = ui.overlay.AbsolutePosition
            local pos, size = profile.AbsolutePosition, profile.AbsoluteSize
            local ax, ay = pos.X - origin.X, pos.Y - origin.Y
            local below = s.Y - (ay + size.Y + 5) - margin
            local above = ay - 5 - margin
            local y = ay + size.Y + 5
            if h > below and above > below then
                y = ay - h - 5
            end
            panel.Size = UDim2.fromOffset(w, h)
            panel.Position = UDim2.fromOffset(
                math.clamp(ax + size.X - w, margin, math.max(margin, s.X - w - margin)),
                math.clamp(y, margin, math.max(margin, s.Y - h - margin))
            )
            local compact = w < 130
            portrait.Visible = not compact
            for _, text in ipairs({ displayText, userText, status }) do
                text.Position =
                    UDim2.new(0, compact and 0 or 48, text.Position.Y.Scale, text.Position.Y.Offset)
                text.Size = UDim2.new(1, compact and 0 or -48, text.Size.Y.Scale, text.Size.Y.Offset)
            end
            local role = header:FindFirstChild("ProfileRoleBadge")
            if role then
                role.Position = UDim2.fromOffset(compact and 0 or 48, 53)
                role.Size = UDim2.new(1, compact and 0 or -48, 0, 17)
            end
            -- Extremely short viewports prioritize a scrollable action list; normal
            -- mobile sizes retain the fixed profile header.
            if scroll then
                local showHeader = h >= listTop + 40
                header.Visible = showHeader
                local divider = panel:FindFirstChild("ProfileDivider")
                divider.Visible = showHeader
                local top = showHeader and listTop or 6
                scroll.Position = UDim2.fromOffset(6, top)
                scroll.Size = UDim2.new(1, -12, 1, -top - 6)
            end
        end
        reflow()
        local function copyAvatar()
            if profileLayer == layer then
                thumb.Image = avatar.Image
                thumb.Visible = avatar.Visible and avatar.Image ~= ""
                initials.Visible = not thumb.Visible
            end
        end
        ui:connect(layer, avatar:GetPropertyChangedSignal("Image"), copyAvatar)
        ui:connect(layer, avatar:GetPropertyChangedSignal("Visible"), copyAvatar)
        ui:connect(layer, ui.overlay:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        ui:connect(layer, ui.overlay:GetPropertyChangedSignal("AbsolutePosition"), reflow)
        ui:connect(layer, profile:GetPropertyChangedSignal("AbsolutePosition"), reflow)
        ui:connect(layer, profile:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        ui:connect(layer, shade.Activated, function()
            if profileLayer == layer then
                self._closeProfile()
            end
        end)
        ui:connect(layer, ui.overlay.ChildAdded, function(child)
            if child ~= layer and child.Name == "PopupLayer" and profileLayer == layer then
                self._closeProfile()
            end
        end)
        ui:connect(layer, root:GetPropertyChangedSignal("Visible"), function()
            if not profileUsable() then
                self._closeProfile()
            end
        end)
        ui:connect(layer, ui.screen:GetPropertyChangedSignal("Enabled"), function()
            if not profileUsable() then
                self._closeProfile()
            end
        end)
        local hasLock, lockSignal = pcall(function()
            return root:GetAttributeChangedSignal("EtherealVisibilityLocked")
        end)
        if hasLock then
            ui:connect(layer, lockSignal, function()
                if not profileUsable() then
                    self._closeProfile()
                end
            end)
        end
        ui:connect(layer, layer.Destroying, function()
            if profileLayer == layer then
                profileLayer = nil
                profileMenu = nil
                if ui._activeProfileWindow == self then
                    ui._activeProfileWindow = nil
                end
                restoreProfileSelection(layer)
            end
        end)
        ui:connect(layer, UIS.InputBegan, function(event, processed)
            if profileLayer ~= layer then
                return
            end
            if not profileUsable() then
                self._closeProfile()
                return
            end
            local key = event.KeyCode
            if key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB then
                self._closeProfile()
                return
            end
            if #enabled == 0 then
                return
            end
            if key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
                local idx = table.find(enabled, selected) or 1
                selectRow(enabled[(idx - 1 + (key == Enum.KeyCode.Up and -1 or 1)) % #enabled + 1])
            elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonA then
                local row = selected
                for _, entry in ipairs(enabled) do
                    if gui.SelectedObject == entry.Button then
                        row = entry
                        break
                    end
                end
                activate(row)
            end
        end)
        if #enabled > 0 then
            selectRow(enabled[1])
        else
            gui.SelectedObject = profile
        end
        return true
    end
    self:connect(root, profile.Activated, function()
        if profileLayer then
            window._closeProfile()
        else
            window:OpenProfileMenu()
        end
    end)
    self:connect(root, root.Destroying, function()
        window._closeProfile()
    end)
    -- One shared, append-only list instead of copying all earlier tabs for every
    -- registration. The palette only creates result rows once it opens.
    window._searchItems = {}
    window._searchTabCount = 0
    local search = self:CommandPalette(head, {
        TriggerText = "Quick search",
        Options = window._searchItems,
        Width = 420,
        Height = 365,
        Centered = true,
        CenterWithin = root,
        CollapsibleGroups = true,
        Shortcut = false,
        OnSelect = function(value)
            window:_activateSearchResult(value)
        end,
    })
    -- Header trigger remains directly beside the profile, as in V9.
    -- The opened CommandPalette is centered on this resizable window,
    -- rendered in the screen overlay and clamped to its available bounds.
    search.Root.Name = "QuickSearch"
    search.Root.AnchorPoint = Vector2.new(1, 0)
    search.Root.Position = UDim2.new(1, -167, 0, 12)
    search.Root.Size = UDim2.fromOffset(194, 32)
    search.Root.ClipsDescendants = false
    window.Search = search
    local searchButton = search.Trigger
    local searchIcon, searchLabel, shortcutHint
    local hintWidth = self._searchFallbackKey and 70 or 42
    if searchButton then
        searchButton.Name = "QuickSearchTrigger"
        searchButton.Text = ""
        searchIcon = shapeIcon(self, searchButton, "search", UDim2.new(0, 10, 0.5, -8), "Muted")
        searchLabel = self:text(searchButton, "Quick search", {
            Name = "QuickSearchLabel",
            Position = UDim2.fromOffset(32, 0),
            Size = UDim2.new(1, -84, 1, 0),
            TextSize = 12,
            Font = "Medium",
            Active = false,
        }, "Text")
        shortcutHint = self:frame(searchButton, {
            Name = "ShortcutHint",
            Position = UDim2.new(1, -hintWidth - 6, 0.5, -10),
            Size = UDim2.fromOffset(hintWidth, 20),
            Active = false,
        }, "Elevated")
        self:radius(shortcutHint, 4)
        self:stroke(shortcutHint, "Border")
        self:text(
            shortcutHint,
            self._searchFallbackKey and ("Ctrl K / " .. self._searchFallbackKey) or "Ctrl K",
            {
                Name = "ShortcutHintLabel",
                Size = UDim2.fromScale(1, 1),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Center,
                Active = false,
            },
            "Muted"
        )
        self:Interactive(searchButton)
    end
    -- The free drag strip ends before the search/profile controls.
    local handle = self:create("TextButton", head, {
        Name = "DragHandle",
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Selectable = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(1, HEADER_HEIGHT),
        ZIndex = 5,
    })
    window.DragHandle = handle
    local function layoutHeader(w)
        local hw = math.max(0, w - 2 * SHELL_INSET)
        local profileStart = math.max(0, hw - 159)
        local gap = 8
        local textStart = 52
        local right = profileStart - gap
        -- Adaptive search density preserves title/brand and a gap between every
        -- native hit target, without moving the trigger away from the profile.
        local room = math.floor(math.max(0, math.min(194, right - (textStart + 80 + gap))))
        local sw, mode = 0, "hidden"
        if room >= 116 then
            sw = room
            mode = sw >= (self._searchFallbackKey and 194 or 184) and "full" or "label"
        elseif room >= 32 then
            sw = 32
            mode = "icon"
        elseif right - 32 >= textStart + 24 + gap then
            sw = 32
            mode = "fallback-icon"
        end
        local left = right - sw
        window._searchMode = mode
        search.Root.Position = UDim2.new(1, -167, 0, 12)
        search.Root.Size = UDim2.fromOffset(sw, sw > 0 and 32 or 0)
        -- Zero-size clipped inactive trigger retains visible ancestry for Ctrl+K.
        search.Root.Visible = true
        search.Root.ClipsDescendants = sw == 0
        if searchButton then
            searchButton.Active = sw > 0
            searchButton.Selectable = sw > 0
            local text = mode == "full" or mode == "label"
            searchIcon.Visible = sw > 0
            searchIcon.Position = text and UDim2.new(0, 10, 0.5, -8) or UDim2.new(0.5, -8, 0.5, -8)
            searchLabel.Visible = text
            shortcutHint.Visible = mode == "full"
            searchLabel.Size = UDim2.new(1, mode == "full" and -(46 + hintWidth) or -40, 1, 0)
        end
        local titleLimit = sw > 0 and left - gap or profileStart - gap
        local titleWidth = math.max(0, titleLimit - textStart)
        title.Size = UDim2.fromOffset(titleWidth, 20)
        subtitle.Size = UDim2.fromOffset(titleWidth, 16)
        title.Visible = titleWidth > 0
        subtitle.Visible = titleWidth > 0
        handle.Size = UDim2.fromOffset(math.max(0, titleLimit), HEADER_HEIGHT)
        handle.Visible = handle.Size.X.Offset > 0
        handle.Active = not window.Maximized and opts.Draggable ~= false and handle.Visible
    end
    window._subtitle = subtitle
    window._subtitlePrefix = opts.SubtitlePrefix or "Workspace  /  Analytics  /  "
    local sideBox, side, wlabel, wsub, wicon, navTitle, footerLabel, collapse, collapseIcon
    if not window.SingleTab then
        sideBox = self:frame(root, {
            Name = "SidebarContainer",
            Position = UDim2.fromOffset(SHELL_INSET, BODY_TOP),
            Size = UDim2.new(0, 220, 1, -BODY_TOP - SHELL_INSET),
        }, "Sidebar")
        self:radius(sideBox, 19)
        window.SidebarContainer = sideBox
        local workspace = self:frame(sideBox, {
            Name = "Workspace",
            Position = UDim2.fromOffset(10, 8),
            Size = UDim2.new(1, -20, 0, 48),
            BackgroundTransparency = 1,
        }, "Sidebar")
        self:frame(
            workspace,
            { Name = "WorkspaceRule", Position = UDim2.new(0, 8, 1, 0), Size = UDim2.new(1, -16, 0, 1) },
            "Border"
        )
        wicon = self:frame(
            workspace,
            { Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(28, 28) },
            "Secondary"
        )
        self:radius(wicon, 9)
        self:text(wicon, "E", {
            Size = UDim2.fromScale(1, 1),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextSize = 13,
            Font = Enum.Font.GothamBold,
        }, "Primary")
        wlabel = self:text(workspace, opts.Workspace or "Studio workspace", {
            Position = UDim2.fromOffset(44, 4),
            Size = UDim2.new(1, -68, 0, 19),
            TextSize = 12,
            Font = "SemiBold",
        })
        wsub = self:text(
            workspace,
            "Native UI",
            { Position = UDim2.fromOffset(44, 24), Size = UDim2.new(1, -65, 0, 16), TextSize = 10 },
            "Muted"
        )
        collapse = self:button(
            workspace,
            "",
            { Position = UDim2.new(1, -23, 0, 11), Size = UDim2.fromOffset(18, 25), TextSize = 19 },
            "Elevated"
        )
        self:radius(collapse, 8)
        self:bind(collapse, "BackgroundColor3", "Sidebar")
        collapse.BackgroundTransparency = 1
        self:connect(root, collapse.Activated, function()
            window:SetSidebarCollapsed(not window.Collapsed)
        end)
        self:PressFeedback(collapse)
        collapse.Name = "SidebarCollapse"
        collapseIcon = shapeIcon(self, collapse, "chevron-left", UDim2.new(0.5, -8, 0.5, -8), "Muted")
        side = self:create("ScrollingFrame", sideBox, {
            Name = "Navigation",
            Position = UDim2.fromOffset(0, 67),
            Size = UDim2.new(1, 0, 1, -111),
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            BackgroundTransparency = 1,
        })
        self:bind(side, "ScrollBarImageColor3", "Border")
        self:pad(side, 10)
        self:list(side, 4, false)
        navTitle = self:text(
            side,
            "WORKSPACE",
            { TextSize = 10, Font = Enum.Font.GothamMedium, LayoutOrder = -2, Size = UDim2.new(1, 0, 0, 22) },
            "Muted"
        )
        local footer = self:frame(sideBox, {
            Position = UDim2.new(0, 9, 1, -37),
            Size = UDim2.new(1, -18, 0, 26),
            BackgroundTransparency = 1,
        }, "Sidebar")
        self:frame(footer, { Size = UDim2.new(1, 0, 0, 1) }, "Border")
        footerLabel = self:text(
            footer,
            "●  Studio / local",
            { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -4, 0, 20), TextSize = 10 },
            "Muted"
        )
    else
        -- The detached view has no visible sidebar; retain a lightweight hidden
        -- parent solely for existing tab-compatible button state.
        sideBox = self:frame(root, {
            Name = "FloatingTabInternal",
            Size = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1,
            Visible = false,
            Active = false,
        })
        side = sideBox
        window.SidebarContainer = sideBox
    end
    window.Sidebar = side
    local separator = self:frame(root, {
        Name = "SidebarDivider",
        Position = UDim2.fromOffset(SHELL_INSET + 182 + 4, BODY_TOP + 15),
        Size = UDim2.new(0, 1, 1, -BODY_TOP - SHELL_INSET - 30),
        BackgroundTransparency = 1,
    }, "Border")
    window.Separator = separator
    local pages = self:frame(root, {
        Name = "Pages",
        Position = UDim2.fromOffset(SHELL_INSET + 182 + SIDEBAR_GAP, BODY_TOP),
        Size = UDim2.new(1, -(2 * SHELL_INSET + 182 + SIDEBAR_GAP), 1, -BODY_TOP - SHELL_INSET),
        ClipsDescendants = true,
        BackgroundTransparency = 1,
    }, "Background")
    window.Pages = pages
    local corners = {
        TopLeft = { 0, 0, 0, 0, -1, -1 },
        TopRight = { 1, -20, 0, 0, 1, -1 },
        BottomLeft = { 0, 0, 1, -20, -1, 1 },
        BottomRight = { 1, -20, 1, -20, 1, 1 },
    }
    window.ResizeHandles = {}
    for _, corner in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight" }) do
        local d = corners[corner]
        window.ResizeHandles[corner] = self:create("TextButton", root, {
            Name = corner == "BottomRight" and "ResizeHandle" or ("ResizeHandle" .. corner),
            Text = "",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(d[1], d[2], d[3], d[4]),
            Size = UDim2.fromOffset(20, 20),
            AutoButtonColor = false,
            Active = window.Resizable,
            Visible = window.Resizable,
            Selectable = false,
            ZIndex = 10,
        })
    end
    window.ResizeHandle = window.ResizeHandles.BottomRight
    function window._syncResizeControls()
        for _, grip in pairs(window.ResizeHandles) do
            grip.Active = window.Resizable and not window.Maximized
            grip.Visible = grip.Active
        end
        maxGlyph.Visible = not window.Maximized
        restoreBack.Visible = window.Maximized
        restoreFront.Visible = window.Maximized
        handle.Active = not window.Maximized and opts.Draggable ~= false and handle.Visible
    end
    window._syncResizeControls()
    local function layout()
        window:_cancelTabIndicator()
        local w = root.AbsoluteSize.X
        local sw = if window.SingleTab
            then 0
            elseif window.Collapsed then 62
            else (opts.SidebarWidth or (w > 0 and w < 680 and 142 or (w > 0 and w < 1000 and 184 or 220)))
        sideBox.Size = UDim2.new(0, sw, 1, -BODY_TOP - SHELL_INSET)
        separator.Position = UDim2.fromOffset(SHELL_INSET + sw + 4, BODY_TOP + 15)
        local pageInset = if window.SingleTab then 0 else sw + SIDEBAR_GAP
        pages.Position = UDim2.fromOffset(SHELL_INSET + pageInset, BODY_TOP)
        pages.Size = UDim2.new(1, -(2 * SHELL_INSET + pageInset), 1, -BODY_TOP - SHELL_INSET)
        separator.Visible = not window.SingleTab
        local pagePad = w >= 1000 and 20 or 14
        local pageGap = w >= 1000 and 20 or 14
        if window._pagePadding ~= pagePad or window._pageGap ~= pageGap then
            window._pagePadding = pagePad
            window._pageGap = pageGap
            for _, tab in ipairs(window.Tabs) do
                local page = rawget(tab, "Content")
                if page then
                    self:pad(page, pagePad)
                    local group = page:FindFirstChildOfClass("UIListLayout")
                    if group then
                        group.Padding = UDim.new(0, pageGap)
                    end
                end
            end
        end
        if not window.SingleTab then
            wlabel.Visible = not window.Collapsed
            wsub.Visible = not window.Collapsed
            wicon.Visible = not window.Collapsed
            navTitle.Visible = not window.Collapsed
            footerLabel.Visible = not window.Collapsed
            collapseIcon.Rotation = if window.Collapsed then 180 else 0
            collapse.Position = window.Collapsed and UDim2.new(0.5, -9, 0, 11) or UDim2.new(1, -23, 0, 11)
        end
        for _, t in ipairs(window.Tabs) do
            t:_layoutIcon()
        end
        layoutHeader(w)
    end
    window._layout = layout
    layout()
    self:connect(root, root:GetPropertyChangedSignal("AbsoluteSize"), layout)
    -- Per-gesture connections: none remain on UserInputService while idle.
    local UIS = game:GetService("UserInputService")
    local moving, ending, focusLost
    local function stop()
        if moving then
            moving:Disconnect()
            moving = nil
        end
        if ending then
            ending:Disconnect()
            ending = nil
        end
        if focusLost then
            focusLost:Disconnect()
            focusLost = nil
        end
    end
    -- A changed viewport (orientation, Studio panel docking, resolution) must
    -- not strand a previously dragged or resized window outside the new canvas.
    local function clampWindow()
        if window.Maximized then
            window._fillViewport()
            return
        end
        if window.Minimized then
            return
        end
        local area = self.canvas.AbsoluteSize
        if area.X <= 0 or area.Y <= 0 then
            return
        end
        local max = window._normalMax
        -- Resolve the current UDim2 against the viewport; AbsoluteSize may still
        -- reflect maximized or prior-frame geometry immediately after restoration.
        local requested = root.Size
        local rw = area.X * requested.X.Scale + requested.X.Offset
        local rh = area.Y * requested.Y.Scale + requested.Y.Offset
        local w = math.max(1, math.min(rw, max.X, area.X - 16))
        local h = math.max(1, math.min(rh, max.Y, area.Y - 16))
        if w ~= rw or h ~= rh then
            root.Size = UDim2.fromOffset(w, h)
        end
        local pos = root.Position
        local x = area.X * pos.X.Scale + pos.X.Offset
        local y = area.Y * pos.Y.Scale + pos.Y.Offset
        local cx = clampAxis(x, w, area.X, 8)
        local cy = clampAxis(y, h, area.Y, 8)
        if cx ~= x or cy ~= y then
            root.Position = UDim2.fromOffset(cx, cy)
        end
    end
    window._clampWindow = clampWindow
    clampWindow()
    self:connect(root, self.canvas:GetPropertyChangedSignal("AbsoluteSize"), function()
        -- A gesture captures fixed corners in the old viewport; release that
        -- pointer before clamping to a changed viewport.
        stop()
        window:_cancelTransition()
        window:_cancelTabIndicator()
        window:_settleVisibilityMotion()
        if window.Root then
            clampWindow()
        end
    end)
    local function begin(input, direction)
        local ty = input.UserInputType
        local touch = ty == Enum.UserInputType.Touch
        if not touch and ty ~= Enum.UserInputType.MouseButton1 then
            return
        end
        if
            window.Minimized
            or window.Maximized
            or not root.Visible
            or window._visibilityMotion
            or window._actionSlide
        then
            return
        end
        if moving then
            return
        end
        if not self:_focusWindow(window) then
            return
        end
        stop()
        window:_cancelTransition()
        local ix, iy = point(input)
        local rp = root.AbsolutePosition
        local cp = self.canvas.AbsolutePosition
        local rs = root.AbsoluteSize
        local centerX = rp.X - cp.X + rs.X / 2
        local centerY = rp.Y - cp.Y + rs.Y / 2
        local left = rp.X - cp.X
        local top = rp.Y - cp.Y
        moving = UIS.InputChanged:Connect(function(current)
            if
                (touch and current ~= input)
                or (not touch and current.UserInputType ~= Enum.UserInputType.MouseMovement)
            then
                return
            end
            local x, y = point(current)
            local dx, dy = x - ix, y - iy
            if direction then
                local area = self.canvas.AbsoluteSize
                local max = window._normalMax
                local min = window._minimumSize
                local sx, sy = direction[5], direction[6]
                local fixedX = sx < 0 and left + rs.X or left
                local fixedY = sy < 0 and top + rs.Y or top
                local mx = math.max(1, math.min(max.X, sx < 0 and fixedX - 8 or area.X - fixedX - 8))
                local my = math.max(1, math.min(max.Y, sy < 0 and fixedY - 8 or area.Y - fixedY - 8))
                local nw = math.clamp(rs.X + dx * sx, math.min(min.X, mx), mx)
                local nh = math.clamp(rs.Y + dy * sy, math.min(min.Y, my), my)
                root.Size = UDim2.fromOffset(nw, nh)
                root.Position = UDim2.fromOffset(fixedX + sx * nw / 2, fixedY + sy * nh / 2)
            else
                window:MoveTo(centerX + dx, centerY + dy)
            end
        end)
        ending = UIS.InputEnded:Connect(function(current)
            if
                (touch and current == input)
                or (not touch and current.UserInputType == Enum.UserInputType.MouseButton1)
            then
                stop()
            end
        end)
        if UIS.WindowFocusReleased then
            focusLost = UIS.WindowFocusReleased:Connect(stop)
        end
    end
    if opts.Draggable ~= false then
        self:connect(root, handle.InputBegan, function(input)
            if handle.Active then
                begin(input, nil)
            end
        end)
    end
    if window.Resizable then
        for corner, grip in pairs(window.ResizeHandles) do
            local d = corners[corner]
            self:connect(root, grip.InputBegan, function(input)
                begin(input, d)
            end)
        end
    end
    window._stopDrag = stop
    self:connect(root, root.Destroying, stop)
    table.insert(self._windows, window)
    self:_ensureWindowInputRouter()
    self:_focusWindow(window)
    self:connect(root, root.Destroying, function()
        window:_dispose(false)
    end)
    self:connect(root, root:GetPropertyChangedSignal("Size"), function()
        window:_settleVisibilityMotion()
        if
            window._actionSlide
            and window._actionSlide.Target == root
            and root.Size ~= window._actionSlide.RestSize
        then
            window:_cancelTransition()
        end
    end)
    window:_startVisibilityMotion(true, false, true)
    return window
end
-- Function search stores caller-supplied metadata only. It does not
-- instantiate untouched tabs or walk descendants to build the index.
function Window:RegisterSearchItem(tab, opts)
    if type(tab) == "number" then
        tab = self.Tabs[tab]
    elseif type(tab) == "string" then
        local name = tab
        tab = nil
        for _, t in ipairs(self.Tabs) do
            if t.Title == name then
                tab = t
                break
            end
        end
    end
    if
        not self.Root
        or type(tab) ~= "table"
        or tab.Window ~= self
        or type(opts) ~= "table"
        or type(opts.Label) ~= "string"
        or opts.Label == ""
    then
        return nil, "Expected existing tab and non-empty Label."
    end
    local entry = {
        Window = self,
        Tab = tab,
        Label = opts.Label,
        TargetName = type(opts.TargetName) == "string" and opts.TargetName or nil,
        ResolveTarget = type(opts.ResolveTarget) == "function" and opts.ResolveTarget or nil,
        Action = type(opts.Action) == "function" and opts.Action or nil,
        Focus = opts.Focus == true,
    }
    local record = {
        Label = entry.Label,
        Value = entry,
        Group = opts.Group or tab.Title,
        Path = opts.Path or (tab.Title .. " › " .. entry.Label),
        Description = opts.Description,
        Keywords = opts.Keywords,
        Disabled = opts.Disabled == true,
    }
    entry.Record = record
    local items = self._searchItems
    -- CommandPalette groups by first appearance when indexing. Append metadata
    -- in O(1) and avoid rebuilding the closed palette's index for every entry.
    items[#items + 1] = record
    function entry:Remove()
        if self.Removed then
            return false
        end
        self.Removed = true
        local window = self.Window
        local index = table.find(window._searchItems, self.Record)
        if index then
            table.remove(window._searchItems, index)
        end
        if window.Root and window.Search and window.Search:IsOpen() then
            window.Search:SetOptions(window._searchItems)
        end
        return index ~= nil
    end
    entry.Destroy = entry.Remove
    function entry:Activate()
        return self.Window:_activateSearchResult(self)
    end
    if self.Search and self.Search:IsOpen() then
        self.Search:SetOptions(items)
    end
    return entry
end
function Tab:RegisterSearchItem(opts)
    return self.Window:RegisterSearchItem(self, opts)
end
function Window:_activateSearchResult(value)
    if type(value) == "table" and value.Window == self and value.PopoutSource then
        return self:PopOutTab(value.PopoutSource) ~= nil
    end
    if type(value) ~= "table" or value.Window ~= self or not value.Record then
        return self:SelectTab(value)
    end
    if
        value.Removed
        or value.Record.Disabled
        or value.Record.Value ~= value
        or not table.find(self._searchItems, value.Record)
        or not self.Root
        or not self:SelectTab(value.Tab)
    then
        return false
    end
    local tab = value.Tab
    local page = tab.Content
    local target
    if value.ResolveTarget then
        local ok, resolved = pcall(value.ResolveTarget, tab)
        if ok then
            target = resolved
        end
    elseif value.TargetName then
        target = page:FindFirstChild(value.TargetName, true)
    end
    if
        typeof(target) ~= "Instance"
        or not target:IsA("GuiObject")
        or (target ~= page and not target:IsDescendantOf(page))
    then
        target = nil
    end
    if target then
        local jump = {}
        self._searchScrollToken = jump
        local lastRelative, lastCanvas
        local function scrollTarget(focus)
            if
                not self.Root
                or self._searchScrollToken ~= jump
                or self.Selected ~= tab
                or not target.Parent
                or (target ~= page and not target:IsDescendantOf(page))
            then
                return false
            end
            local relative = target == page and 0 or target.AbsolutePosition.Y - page.AbsolutePosition.Y
            local canvas = page.CanvasPosition.Y
            -- A just-assigned CanvasPosition can be ahead of descendant absolute
            -- coordinates for one layout frame. Avoid applying that delta twice.
            if
                target == page
                or lastRelative == nil
                or math.abs(relative - lastRelative) > 0.5
                or math.abs(canvas - lastCanvas) <= 0.5
            then
                local top = target == page and 0 or relative + canvas
                local windowSize = page.AbsoluteWindowSize or page.AbsoluteSize
                local max = page.AbsoluteCanvasSize and math.max(0, page.AbsoluteCanvasSize.Y - windowSize.Y)
                    or math.max(0, top)
                local desired = math.clamp(top - 12, 0, max)
                lastRelative, lastCanvas = relative, canvas
                if math.abs(canvas - desired) > 0.25 then
                    page.CanvasPosition = Vector2.new(page.CanvasPosition.X, desired)
                end
            end
            if focus and value.Focus and target.Selectable and target.Visible then
                game:GetService("GuiService").SelectedObject = target
            end
            return true
        end
        -- Existing visible pages scroll immediately. Freshly built pages and
        -- auto-sized charts get at most two post-layout corrections, with no polling.
        local heartbeat = game:GetService("RunService").Heartbeat
        if heartbeat and heartbeat.Once then
            if scrollTarget(false) then
                heartbeat:Once(function()
                    if scrollTarget(false) then
                        heartbeat:Once(function()
                            scrollTarget(true)
                        end)
                    end
                end)
            end
        else
            task.defer(function()
                scrollTarget(true)
            end)
        end
    else
        self._searchScrollToken = nil
    end
    if value.Action then
        self.UI:emit(value.Action, tab, target)
    end
    return true
end
-- A selection animation uses a noninteractive clipped viewport sibling, not
-- a UIListLayout child. Real row markers are retained for stable final state.
-- No per-frame Lua work, no animation on hover, no allocation until needed.
function Window:_cancelTabIndicator()
    local motion = self._tabIndicatorMotion
    if motion then
        self._tabIndicatorMotion = nil
        if motion.Scroll then
            motion.Scroll:Disconnect()
        end
        if self.UI._alive and self._tabIndicatorGhost and self._tabIndicatorGhost.Parent then
            self.UI:Tween(self._tabIndicatorGhost, {}, 0)
        end
    end
    if self._tabIndicatorViewport and self._tabIndicatorViewport.Parent then
        self._tabIndicatorViewport.Visible = false
    end
    local selected = self.Selected
    if selected and selected.Indicator.Parent then
        selected.Indicator.Visible = not self.Collapsed and not self.SingleTab
    end
end
function Window:_animateTabIndicator(previous, from)
    local ui = self.UI
    local selected = self.Selected
    local side = self.Sidebar
    if
        not previous
        or not selected
        or ui.ReducedMotion
        or self.Collapsed
        or self.Minimized
        or not self.Root.Visible
        or ui.screen.Enabled == false
    then
        return
    end
    local target = selected.Indicator
    local base = side.AbsolutePosition
    local a = from
        or UDim2.fromOffset(
            previous.Indicator.AbsolutePosition.X - base.X,
            previous.Indicator.AbsolutePosition.Y - base.Y
        )
    local b = UDim2.fromOffset(target.AbsolutePosition.X - base.X, target.AbsolutePosition.Y - base.Y)
    -- An immediate selection before native list layout settles has no
    -- meaningful start rectangle; skip motion and leave the actual marker.
    if math.abs(a.Y.Offset - b.Y.Offset) < 1 or side.AbsoluteSize.Y <= 0 then
        return
    end
    local viewport = self._tabIndicatorViewport
    if not viewport then
        viewport = ui:frame(self.SidebarContainer, {
            Name = "TabIndicatorViewport",
            Position = side.Position,
            Size = side.Size,
            ClipsDescendants = true,
            BackgroundTransparency = 1,
            Active = false,
            Visible = false,
            ZIndex = 3,
        }, "Sidebar")
        self._tabIndicatorViewport = viewport
        self._tabIndicatorGhost = ui:frame(
            viewport,
            { Name = "TabIndicatorMotion", Position = a, Size = target.Size, Active = false, ZIndex = 4 },
            "Primary"
        )
        ui:radius(self._tabIndicatorGhost, 1)
    end
    local ghost = self._tabIndicatorGhost
    viewport.Position = side.Position
    viewport.Size = side.Size
    ghost.Position = a
    ghost.Size = target.Size
    target.Visible = false
    viewport.Visible = true
    local motion = {}
    self._tabIndicatorMotion = motion
    motion.Scroll = side:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        self:_cancelTabIndicator()
    end)
    ui:Tween(ghost, { Position = b }, 0.14)
    task.delay(0.15, function()
        if self._tabIndicatorMotion == motion then
            self:_cancelTabIndicator()
        end
    end)
end
function Tab:_layoutIcon()
    local collapsed = self.Window.Collapsed
    local visual = self.IconImageObject or self.IconObject
    self.Button.Text = visual and (collapsed and "" or self.Title)
        or (collapsed and self.Icon or self.Icon .. "  " .. self.Title)
    self.Padding.PaddingLeft = UDim.new(0, visual and not collapsed and 29 or 6)
    local position = collapsed and UDim2.new(0.5, -8, 0.5, -8) or UDim2.new(0, -22, 0.5, -8)
    if self.IconObject then
        self.IconObject.Position = position
        self.IconObject.Visible = self.IconImageObject == nil
    end
    if self.IconImageObject then
        self.IconImageObject.Position = position
    end
    self.Button.TextXAlignment = collapsed and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    self.Indicator.Position =
        UDim2.fromOffset(-self.Padding.PaddingLeft.Offset, -self.Padding.PaddingTop.Offset)
    self.Indicator.Size = UDim2.fromOffset(2, self.Button.Size.Y.Offset)
    self.Indicator.Visible = self.Window.Selected == self
        and not collapsed
        and not self.Window._tabIndicatorMotion
        and not self.Window.SingleTab
    if self.PopoutButton then
        self.Button.Size = UDim2.new(1, if collapsed then 0 else -24, 0, 28)
        self.PopoutButton.Visible = not collapsed
        self.PopoutButton.Active = not collapsed
        self.PopoutButton.Selectable = not collapsed
    end
end
function Tab:SetIconImage(value)
    local image = restoreImageUri(value)
    if image == nil then
        return false, "Use a Roblox image asset ID or Roblox content URI."
    end
    if not self.Button or not self.Button.Parent then
        return false, "Tab was destroyed."
    end
    if image == "" then
        if self.IconImageObject then
            self.IconImageObject:Destroy()
            self.IconImageObject = nil
        end
    else
        if not self.IconImageObject then
            self.IconImageObject = self.Window.UI:create("ImageLabel", self.Button, {
                Name = "TabIconImage",
                Size = UDim2.fromOffset(16, 16),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                ImageColor3 = Color3.new(1, 1, 1),
                ImageTransparency = 0,
                Active = false,
            })
        end
        self.IconImageObject.Image = image
    end
    self._iconImage = image
    self:_layoutIcon()
    if self.IconObject and not self.IconImageObject then
        local ui = self.Window.UI
        paintIcon(ui, self.IconObject, if self.Window.Selected == self then "Primary" else "Muted")
    end
    return true
end
function Window:AddTab(opts)
    if self.SingleTab and #self.Tabs > 0 then
        return nil, "A floating view has one tab."
    end
    if type(opts) == "string" then
        opts = { Title = opts }
    end
    opts = opts or {}
    local ui = self.UI
    local index = #self.Tabs + 1
    local title = opts.Title or ("Tab " .. index)
    local icon = opts.Icon or "•"
    local canPopout = not self.SingleTab
        and (opts.PopoutEnabled == true or (opts.PopoutEnabled ~= false and self._popoutEnabled))
    local row = if canPopout
        then ui:frame(self.Sidebar, {
            Name = "TabRow",
            LayoutOrder = index,
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundTransparency = 1,
        })
        else self.Sidebar
    local b = ui:button(
        row,
        opts.IconName and (self.Collapsed and "" or title)
            or (self.Collapsed and icon or (icon .. "  " .. title)),
        {
            LayoutOrder = index,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextSize = 12,
            Size = UDim2.new(1, if canPopout then -24 else 0, 0, 28),
            NoHover = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
        },
        "Surface"
    )
    local navPad = ui:pad(b, 6)
    ui:radius(b, 10)
    ui:bind(b, "TextColor3", "Muted")
    local nativeIcon
    if opts.IconName then
        navPad.PaddingLeft = UDim.new(0, self.Collapsed and 6 or 29)
        nativeIcon = shapeIcon(
            ui,
            b,
            opts.IconName,
            self.Collapsed and UDim2.new(0.5, -8, 0.5, -8) or UDim2.new(0, -22, 0.5, -8),
            "Muted"
        )
    end
    local indicator = ui:frame(b, {
        Name = "ActiveIndicator",
        Position = UDim2.fromOffset(-navPad.PaddingLeft.Offset, -navPad.PaddingTop.Offset),
        Size = UDim2.fromOffset(2, 28),
        Visible = false,
        BackgroundTransparency = 0,
    }, "Primary")
    ui:radius(indicator, 1)
    local tab = setmetatable({
        Window = self,
        PageName = opts.Name or ("Tab" .. index),
        Button = b,
        Indicator = indicator,
        Icon = icon,
        IconObject = nativeIcon,
        Padding = navPad,
        Title = title,
        Index = index,
        Build = opts.Build,
        BuildPopout = opts.BuildPopout,
        Model = opts.Model,
        IconName = opts.IconName,
        PopoutEnabled = canPopout,
        Built = false,
    }, Tab)
    self.Tabs[index] = tab
    if canPopout then
        tab.PopoutButton = ui:button(row, "", {
            Name = "PopoutButton",
            Position = UDim2.new(1, -20, 0, 4),
            Size = UDim2.fromOffset(20, 20),
            TextSize = 11,
            BackgroundTransparency = 1,
        }, "Surface")
        ui:radius(tab.PopoutButton, 6)
        local mark = shapeIcon(ui, tab.PopoutButton, "arrow-right", UDim2.new(0.5, -8, 0.5, -8), "Muted")
        mark.Rotation = -45
        ui:PressFeedback(tab.PopoutButton)
        ui:connect(tab.PopoutButton, tab.PopoutButton.Activated, function()
            tab:PopOut()
        end)
    end
    if opts.IconImage ~= nil then
        tab:SetIconImage(opts.IconImage)
    else
        tab:_layoutIcon()
    end
    -- Tab focus is separate from mouse hover and selection. Allocate the thin
    -- keyboard/gamepad focus outline only when a tab actually receives focus.
    local focusStroke
    ui:connect(b, b.SelectionGained, function()
        if not b.Active then
            return
        end
        if not focusStroke then
            focusStroke = ui:stroke(b, "InputBorder")
            focusStroke.Name = "TabFocusOutline"
        end
        focusStroke.Transparency = 0
    end)
    ui:connect(b, b.SelectionLost, function()
        if focusStroke then
            focusStroke.Transparency = 1
        end
    end)
    if self.Search then
        self._searchTabCount += 1
        table.insert(
            self._searchItems,
            self._searchTabCount,
            { Label = title, Value = title, Category = "Workspace" }
        )
        if canPopout then
            table.insert(self._searchItems, {
                Label = "Open " .. title .. " in floating window",
                Value = { Window = self, PopoutSource = tab },
                Group = "Floating windows",
                Path = title .. " › Floating window",
                Description = "Open an independent view",
                Keywords = { "popout", "detach", "window" },
            })
        end
        -- The palette retains this exact table and rebuilds its index once on
        -- Open; only live changes need immediate SetOptions and row refresh.
        if self.Search:IsOpen() then
            self.Search:SetOptions(self._searchItems)
        end
    end
    if self.PrebuildContainers then
        tab:_ensurePage()
    end
    ui:connect(b, b.Activated, function()
        if self:Focus() then
            self:SelectTab(tab)
        end
    end)
    if not self.Lazy or opts.Lazy == false then
        tab:EnsureBuilt()
    end
    if not self.Selected then
        self:SelectTab(tab)
    end
    return tab
end
-- Defer even the scrolling container and its layout for untouched tabs.
-- Content/Root accesses materialise the same page on demand.
function Tab:_ensurePage()
    local existing = rawget(self, "Content")
    if existing then
        return existing
    end
    assert(self.Window.Root, "Window was destroyed")
    local ui = self.Window.UI
    local page = ui:create("ScrollingFrame", self.Window.Pages, {
        Name = self.PageName,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 4,
        Visible = false,
        ClipsDescendants = true,
    })
    ui:bind(page, "ScrollBarImageColor3", "Border")
    ui:pad(page, self.Window._pagePadding or 14)
    ui:list(page, self.Window._pageGap or 14, false)
    rawset(self, "Content", page)
    rawset(self, "Root", page)
    return page
end
function Tab:EnsureBuilt()
    if self.Built then
        return
    end
    self:_ensurePage()
    self.Built = true
    if self.Build then
        self.Window.UI:emit(self.Build, self, self._buildContext)
    end
end
function Tab:Add(name, options)
    local ui = self.Window.UI
    assert(UI._componentNames[name], "Unknown component: " .. tostring(name))
    return ui[name](ui, self.Content, options or {})
end
function Window:SelectTab(which)
    self._searchScrollToken = nil
    local tab = which
    if type(which) == "number" then
        tab = self.Tabs[which]
    elseif type(which) == "string" then
        tab = nil
        for _, t in ipairs(self.Tabs) do
            if t.Title == which then
                tab = t
                break
            end
        end
    end
    if not tab or tab.Window ~= self then
        return false
    end
    if self.Selected == tab then
        return true
    end
    local ui = self.UI
    local previous = self.Selected
    local from = self._tabIndicatorMotion and self._tabIndicatorGhost.Position or nil
    self:_cancelTabIndicator()
    if self.Selected then
        self.Selected.Content.Visible = false
        ui:bind(self.Selected.Button, "BackgroundColor3", "Surface")
        ui:bind(self.Selected.Button, "TextColor3", "Muted")
        self.Selected.Indicator.Visible = false
        if not self.Selected.IconImageObject then
            paintIcon(ui, self.Selected.IconObject, "Muted")
        end
    end
    self.Selected = tab
    tab.Content.Visible = true
    ui:bind(tab.Button, "BackgroundColor3", "ActiveBackground")
    ui:bind(tab.Button, "TextColor3", "Text")
    tab.Indicator.Visible = not self.Collapsed and not self.SingleTab
    if not tab.IconImageObject then
        paintIcon(ui, tab.IconObject, "Primary")
    end
    if self._subtitle then
        self._subtitle.Text = self._subtitlePrefix .. tab.Title
    end
    self:_animateTabIndicator(previous, from)
    tab:EnsureBuilt()
    return true
end
function Window:_setVisible(visible, destroyOnClose)
    if not self.Root then
        return false
    end
    visible = visible == true
    if not visible then
        self._searchScrollToken = nil
        self:_cancelTransition()
        self:_cancelTabIndicator()
        self:CancelClose()
        if self._stopDrag then
            self._stopDrag()
        end
        if self._stopLauncher then
            self._stopLauncher()
        end
        if self.Search then
            self.Search:Close()
        end
        if self._closeProfile then
            self._closeProfile()
        end
    end
    if self.Minimized then
        self._wasVisible = visible
        self.Launcher.Visible = visible
        self.Root.Visible = false
        if not visible and destroyOnClose then
            self:Destroy()
        end
        return true
    end
    return self:_startVisibilityMotion(visible, destroyOnClose, false)
end
function Window:SetVisible(visible)
    return self:_setVisible(visible, false)
end
function Tab:PopOut(opts)
    return self.Window:PopOutTab(self, opts)
end
function Window:PopOutTab(which, opts)
    if not self.Root or self.SingleTab then
        return nil, "Cannot pop out this window."
    end
    local tab = which
    if type(which) == "number" then
        tab = self.Tabs[which]
    elseif type(which) == "string" then
        tab = nil
        for _, t in ipairs(self.Tabs) do
            if t.Title == which then
                tab = t
                break
            end
        end
    end
    if type(tab) ~= "table" or tab.Window ~= self or not table.find(self.Tabs, tab) then
        return nil, "Unknown source tab."
    end
    if not tab.PopoutEnabled then
        return nil, "Floating view is not enabled for this tab."
    end
    local child = tab._popout
    if child and child.Root and child.Root.Parent then
        if child:Focus() then
            return child, child.Selected
        end
        return nil, "Dismiss the current menu first."
    end
    local builder = type(opts) == "table" and opts.BuildPopout or tab.BuildPopout or tab.Build
    if type(builder) ~= "function" then
        return nil, "Floating views require a tab builder or BuildPopout."
    end
    local ui = self.UI
    if ui.overlay:FindFirstChild("PopupLayer") then
        return nil, "Dismiss the current menu first."
    end
    local count = 0
    for _, w in ipairs(ui._windows) do
        if w._sourceTab and w.Root then
            count += 1
        end
    end
    if count >= 6 then
        return nil, "Close a floating window before opening another."
    end
    opts = type(opts) == "table" and opts or {}
    local parentSize = ui.canvas.AbsoluteSize
    local pos = opts.Position or UDim2.new(0.5, 24 * (count + 1), 0.5, 24 * (count + 1))
    local oldSelection
    pcall(function()
        oldSelection = game:GetService("GuiService").SelectedObject
    end)
    child = ui:CreateWindow({
        Name = "EtherealFloatingWindow",
        Title = opts.Title or tab.Title,
        SubtitlePrefix = opts.SubtitlePrefix or "Floating view  /  ",
        Size = opts.Size or UDim2.fromOffset(720, 480),
        Position = pos,
        SingleTab = true,
        DestroyOnClose = true,
        CloseConfirm = opts.CloseConfirm ~= false,
        AnimateVisibility = opts.AnimateVisibility,
        WindowOpenDuration = opts.WindowOpenDuration,
        WindowCloseDuration = opts.WindowCloseDuration,
    })
    child._sourceTab = tab
    child._sourceSelection = oldSelection
    tab._popout = child
    local buildError
    local context =
        { SourceTab = tab, SourceWindow = self, Window = child, UI = ui, IsPopout = true, Model = tab.Model }
    local view = child:AddTab({
        Title = tab.Title,
        IconName = tab.IconName,
        Icon = tab.Icon,
        IconImage = tab._iconImage,
        Build = function(detached)
            detached.Model = tab.Model
            detached._buildContext = context
            local ok, err = pcall(builder, detached, context)
            if not ok then
                buildError = tostring(err)
            end
        end,
    })
    if buildError then
        child:Destroy()
        return nil, "Floating view builder failed: " .. buildError
    end
    return child, view
end
function Window:Destroy()
    return self:_dispose(true)
end
function Window:_dispose(destroyRoot)
    if not self.Root or self._disposing then
        return
    end
    self._disposing = true
    local root = self.Root
    local ui = self.UI
    local source = self._sourceTab
    local wasFocused = ui._focusedWindow == self
    for _, tab in ipairs(self.Tabs) do
        local child = tab._popout
        if child and child.Root then
            child:Destroy()
        end
        tab._popout = nil
    end
    if source and source._popout == self then
        source._popout = nil
    end
    self:_settleVisibilityMotion(false)
    self._searchScrollToken = nil
    self:_cancelTransition()
    self:_cancelTabIndicator()
    self:CancelClose()
    if self._stopDrag then
        self._stopDrag()
    end
    if self._stopLauncher then
        self._stopLauncher()
    end
    if self.Search then
        self.Search:Close()
    end
    if self._closeProfile then
        self._closeProfile()
    end
    for i, w in ipairs(ui._windows) do
        if w == self then
            table.remove(ui._windows, i)
            break
        end
    end
    if ui._focusedWindow == self then
        ui._focusedWindow = nil
    end
    if #ui._windows == 0 then
        ui:_releaseWindowInputRouter()
    end
    if destroyRoot and root.Parent then
        root:Destroy()
    end
    self.Tabs = {}
    self.Selected = nil
    self.Root = nil
    self._sourceTab = nil
    if wasFocused and ui._alive then
        if source and focusableWindow(ui, source.Window) and ui:_focusWindow(source.Window) then
            local selected = self._sourceSelection
            pcall(function()
                if selected and selected.Parent and selected:IsDescendantOf(source.Window.Root) then
                    game:GetService("GuiService").SelectedObject = selected
                end
            end)
        else
            local nextWindow = ui:GetFocusedWindow()
            if nextWindow then
                ui:_focusWindow(nextWindow)
            end
        end
    end
    self._sourceSelection = nil
end
function UI:Destroy()
    if not self._alive then
        return
    end
    if self._paletteObservers then
        local snapshot = {}
        for _, entry in pairs(self._paletteObservers) do
            snapshot[#snapshot + 1] = entry
        end
        for _, entry in ipairs(snapshot) do
            entry.Unsubscribe()
        end
        self._paletteObservers = nil
    end
    if self._reducedMotionObserversV10 then
        local snapshot = {}
        for _, entry in pairs(self._reducedMotionObserversV10) do
            snapshot[#snapshot + 1] = entry
        end
        for _, entry in ipairs(snapshot) do
            if type(entry) == "table" and type(entry.Unsubscribe) == "function" then
                entry.Unsubscribe()
            end
        end
        self._reducedMotionObserversV10 = nil
    end
    if self._activePress then
        self._activePress(true)
    end
    for _, w in ipairs(self._windows) do
        w:_settleVisibilityMotion(false)
        w:_cancelTransition()
        w:_cancelTabIndicator()
        if w._stopDrag then
            w._stopDrag()
        end
        if w._stopLauncher then
            w._stopLauncher()
        end
    end
    self:_releaseWindowInputRouter()
    self._alive = false
    for obj, entry in pairs(self._tweens) do
        self._tweens[obj] = nil
        entry.Tween:Cancel()
        entry.Tween:Destroy()
    end
    self.screen:Destroy()
    for root, scope in pairs(self._connections) do
        disconnectScope(scope)
        self._connections[root] = nil
    end
    table.clear(self._bindings)
    table.clear(self._radiusBindings)
    table.clear(self._hoverStates)
    table.clear(self._windows)
    self._focusedWindow = nil
    self._windowInputRouter = nil
    if self._hoverColorCache then
        table.clear(self._hoverColorCache)
        self._hoverColorCache = nil
    end
end

UI._componentNames = {}
local function register(set)
    for name, factory in pairs(set) do
        assert(type(factory) == "function", "Invalid factory " .. name)
        assert(not UI[name], "Duplicate component " .. name)
        UI._componentNames[name] = true
        UI[name] = function(self, parent, options)
            return factory(self, parent, options or {})
        end
    end
end
local function alias(name, target)
    if UI[name] then
        return
    end
    assert(UI[target], "Missing alias target: " .. target)
    UI[name] = UI[target]
    UI._componentNames[name] = true
end
function UI:GetComponents()
    local result = {}
    for name in pairs(UI._componentNames) do
        table.insert(result, name)
    end
    table.sort(result)
    return result
end
function UI:Create(name, parent, options)
    assert(UI._componentNames[name], "Unknown component: " .. tostring(name))
    return UI[name](self, parent, options or {})
end
-- Module factories are bundled below by build.py.

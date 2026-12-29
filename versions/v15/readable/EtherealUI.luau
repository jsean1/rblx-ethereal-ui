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

-- ===== Controls =====
register((function()
    -- Native Studio controls. Options and public API are in Controls.md.
    local M = {}
    -- A bounded radius ladder: controls stay rounded rectangles, not pills.
    local RADIUS_BUTTON, RADIUS_INPUT, RADIUS_GROUP = 8, 8, 10
    local input = game:GetService("UserInputService")
    local touchOnly = input.TouchEnabled and not input.MouseEnabled
    local function height(o, default)
        return math.max(
            1,
            type(o.Height) == "number" and o.Height or math.max(default, touchOnly and 44 or 0)
        )
    end
    local function width(o)
        return type(o.Width) == "number" and math.max(1, o.Width) or nil
    end
    local function measure(label, size)
        local ok, bounds = pcall(function()
            return game:GetService("TextService")
                :GetTextSize(label, size, Enum.Font.GothamMedium, Vector2.new(4096, 60))
        end)
        return ok and bounds.X or (utf8.len(label) or #label) * size * 0.6
    end
    local function box(c, p, h)
        return c:create(
            "Frame",
            p,
            { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, BorderSizePixel = 0 }
        )
    end
    local function at(x, y, w, h)
        return { Position = UDim2.new(x, 0, 0, y), Size = UDim2.new(w, 0, 0, h) }
    end
    local function action(c, p, s, g)
        local b = c:button(p, tostring(s), g, "Elevated")
        b.TextTruncate = Enum.TextTruncate.AtEnd
        c:radius(b, RADIUS_BUTTON)
        c:bind(b, "TextColor3", "Text")
        b.TextSize = g.TextSize or 13
        local edge = c:stroke(b, "Border")
        local function focus(mouse, selected)
            local variant = b:GetAttribute("EtherealAppearance")
            local engaged = b.Active and (mouse or selected)
            -- Avoid blue outlines on every hover. Reserve accent outline for actual focus.
            c:bind(
                edge,
                "Color",
                b.Active and selected and "Primary" or engaged and "InputBorder" or "Border"
            )
            if variant == "ghost" then
                edge.Transparency = b.Active and selected and 0 or 1
            elseif
                variant == "primary"
                or variant == "default"
                or variant == "destructive"
                or variant == "danger"
            then
                edge.Transparency = b.Active and selected and 0 or 1
            elseif variant == "outline" then
                edge.Transparency = 0
            end
        end
        c:OnInteraction(b, focus)
        return b
    end
    local function handle(r)
        return {
            Root = r,
            Destroy = function(self)
                self.Root:Destroy()
            end,
        }
    end
    local function state(c, r, o, initial, paint, norm)
        local h = handle(r)
        local v = initial
        function h:GetValue()
            return v
        end
        function h:SetValue(x, silent)
            if norm then
                x = norm(x)
            end
            if x == nil or x == v then
                return
            end
            v = x
            paint(v)
            if not silent then
                c:emit(o.OnChanged, v)
            end
        end
        paint(v)
        return h
    end
    -- Mount without creating tweens; animate only after a user/programmatic transition.
    local function transition(c, obj, props, duration, animate)
        if animate and c.Tween then
            c:Tween(obj, props, duration)
        else
            for k, v in pairs(props) do
                obj[k] = v
            end
        end
    end
    local function click(c, r, b, f, o)
        b.Active = not o.Disabled
        b.Selectable = not o.Disabled
        if o.Disabled then
            b.TextTransparency = 0.5
            b.BackgroundTransparency = math.max(b.BackgroundTransparency, 0.25)
        elseif c.PressFeedback then
            c:PressFeedback(b)
        end
        c:connect(r, b.Activated, function()
            if not o.Disabled and b.Active then
                f()
            end
        end)
    end
    local function title(c, r, s, g)
        local t = c:text(r, tostring(s or ""), g, "Text")
        t.BackgroundTransparency = 1
        return t
    end
    local function edit(c, p, g)
        g.ClearTextOnFocus = false
        c:font(g, Enum.Font.Gotham)
        g.TextSize = 13
        g.Text = ""
        g.BorderSizePixel = 0
        g.TextXAlignment = Enum.TextXAlignment.Left
        local t = c:create("TextBox", p, g)
        c:bind(t, "TextColor3", "Text")
        c:bind(t, "BackgroundColor3", "Background")
        c:bind(t, "PlaceholderColor3", "Muted")
        c:radius(t, RADIUS_INPUT)
        local inset = c:create("UIPadding", t, {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
        })
        local edge = c:stroke(t, "Border")
        local mouse, focused = false, false
        local function refresh()
            c:bind(
                edge,
                "Color",
                t.TextEditable ~= false and focused and "Primary"
                    or t.TextEditable ~= false and mouse and "InputBorder"
                    or "Border"
            )
        end
        c:connect(t, t.MouseEnter, function()
            mouse = true
            refresh()
        end)
        c:connect(t, t.MouseLeave, function()
            mouse = false
            refresh()
        end)
        c:connect(t, t.Focused, function()
            focused = true
            refresh()
        end)
        c:connect(t, t.FocusLost, function()
            focused = false
            refresh()
        end)
        return t
    end
    -- Form labels are optional; unlabelled controls retain compact dimensions.
    local function labeled(c, p, o, height)
        local name = o.Title or o.Label
        local desc = o.Description
        local header = (name and 20 or 0) + (desc and 20 or 0)
        local root = box(c, p, height + header)
        if width(o) then
            root.Size = UDim2.fromOffset(width(o), height + header)
        end
        if name then
            title(
                c,
                root,
                name,
                { Size = UDim2.new(1, 0, 0, 16), TextSize = 12, Font = Enum.Font.GothamMedium }
            )
        end
        if desc then
            c:text(root, desc, {
                Position = UDim2.fromOffset(0, name and 20 or 0),
                Size = UDim2.new(1, 0, 0, 16),
                TextSize = 12,
            }, "Muted")
        end
        local body = box(c, root, height)
        body.Position = UDim2.fromOffset(0, header)
        return root, body
    end
    -- The shared native icon catalog is lazily drawn only for requested symbols.
    -- Loading keeps its private partial-ring geometry rather than a refresh arrow.
    local function nativeSymbol(c, p, name, token)
        if name ~= "loading" then
            return c:_icon(p, name, UDim2.fromOffset(0, 0), token)
        end
        local root = c:frame(p, {
            Name = "Icon_" .. name,
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            Active = false,
        }, token)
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
        }
        for i = 1, #points - 1 do
            local x1, y1 = points[i][1], points[i][2]
            local x2, y2 = points[i + 1][1], points[i + 1][2]
            local dx, dy = x2 - x1, y2 - y1
            local length = math.sqrt(dx * dx + dy * dy)
            local piece = c:frame(root, {
                Size = UDim2.fromOffset(length, 1.5),
                Position = UDim2.fromOffset((x1 + x2 - length) / 2, (y1 + y2 - 1.5) / 2),
                Rotation = math.deg(math.atan2(dy, dx)),
                Active = false,
            }, token)
            c:radius(piece, 1)
        end
        return root
    end
    local iconAliases = {
        ["+"] = "plus",
        ["×"] = "close",
        ["✓"] = "check",
        ["−"] = "minus",
        ["…"] = "more",
        ["›"] = "chevron-right",
    }
    local function button(c, p, o, default)
        local size = string.lower(tostring(o.Size or "default"))
        local variant = string.lower(tostring(o.Variant or "outline"))
        local hgt =
            height(o, ({ xs = 28, sm = 32, default = 36, lg = 40, icon = 32, ["icon-xs"] = 24 })[size] or 36)
        local square = size == "icon" or size == "icon-xs" or default == "×"
        local padX = ({ xs = 10, sm = 10, default = 14, lg = 20 })[size] or 10
        local geometry = at(0, 0, 1, hgt)
        if square then
            geometry.Size = UDim2.fromOffset(width(o) or hgt, hgt)
        elseif width(o) then
            geometry.Size = UDim2.fromOffset(width(o), hgt)
        end
        geometry.TextSize = size == "xs" and 11 or size == "lg" and 14 or 12
        local label = tostring(o.Text or o.Title or default)
        local iconName = type(o.Icon) == "string" and (iconAliases[o.Icon] or (c:HasIcon(o.Icon) and o.Icon))
            or nil
        if default == "×" and not o.Icon then
            iconName = "close"
        end
        if not iconName and square and o.Icon ~= nil then
            label = tostring(o.Icon)
        elseif not iconName and not square and o.Icon ~= nil then
            label = tostring(o.Icon) .. "  " .. label
        end
        local loading = o.Loading == true
        local disabled = o.Disabled == true
        local b = action(c, p, label, geometry)
        -- Live Ethereal default/sm/lg all render a 10px radius; retain compact
        -- 6px icon-xs affordance and existing inner utility-control geometry.
        if size == "icon-xs" then
            c:radius(b, 6)
        elseif not square then
            c:radius(b, 10)
        end
        b:SetAttribute("EtherealAppearance", variant)
        local bg = variant == "destructive" or variant == "danger"
        if bg then
            bg = "Danger"
        elseif variant == "secondary" then
            bg = "Secondary"
        elseif variant == "outline" then
            bg = "Background"
        elseif variant == "ghost" then
            bg = "Surface"
        else
            bg = "Primary"
        end
        c:bind(b, "BackgroundColor3", bg)
        local ink = (variant == "outline" or variant == "ghost" or variant == "secondary") and "Text"
            or "PrimaryText"
        c:bind(b, "TextColor3", ink)
        local stroke = b:FindFirstChildOfClass("UIStroke")
        if
            variant == "ghost"
            or variant == "primary"
            or variant == "destructive"
            or variant == "danger"
            or variant == "default"
        then
            stroke.Transparency = 1
        end
        if variant == "ghost" then
            b.BackgroundTransparency = 1
        end
        if variant == "glow" then
            stroke.Transparency = 0.45
            c:OnInteraction(b, function(mouse, selected, active)
                local focused = active and selected
                transition(c, stroke, {
                    Transparency = focused and 0 or active and mouse and 0.15 or 0.45,
                    Thickness = focused and 2 or 1,
                }, 0.16, true)
            end)
        end
        if c.PressFeedback then
            c:PressFeedback(b)
        end
        local h = handle(b)
        local fit = not square and width(o) == nil
        local padding = (not square and not iconName) and c:create("UIPadding", b) or nil
        local symbol, spinner, captionLabel, spinTween
        local cachedLabel, cachedEstimate
        local iconParts
        local function stopSpin()
            if spinTween then
                spinTween:Cancel()
                spinTween:Destroy()
                spinTween = nil
            end
            if spinner then
                spinner.Rotation = 0
            end
        end
        local function syncSpin()
            if not loading or c.ReducedMotion then
                stopSpin()
            elseif spinner and not spinTween then
                spinTween = game:GetService("TweenService"):Create(
                    spinner,
                    TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
                    { Rotation = 360 }
                )
                spinTween:Play()
            end
        end
        local function createSymbol()
            if iconName and not symbol then
                symbol = nativeSymbol(c, b, iconName, ink)
                iconParts = {}
                for _, part in ipairs(symbol:GetDescendants()) do
                    if part:IsA("UIStroke") then
                        table.insert(
                            iconParts,
                            { Part = part, Property = "Transparency", Alpha = part.Transparency or 0 }
                        )
                    elseif part:IsA("GuiObject") then
                        table.insert(iconParts, {
                            Part = part,
                            Property = "BackgroundTransparency",
                            Alpha = part.BackgroundTransparency,
                        })
                    end
                end
            end
            if loading and not spinner then
                spinner = nativeSymbol(c, b, "loading", ink)
                spinner.Name = "LoadingIndicator"
                c:connect(b, b.Destroying, stopSpin)
                if c.ObserveReducedMotion then
                    c:ObserveReducedMotion(b, syncSpin)
                end
            end
            if (iconName or loading) and not square and not captionLabel then
                captionLabel = c:text(b, "", {
                    Name = "ButtonCaption",
                    Size = UDim2.fromOffset(1, hgt),
                    TextSize = geometry.TextSize,
                    Font = Enum.Font.GothamMedium,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    Active = false,
                }, ink)
            end
        end
        local function layout()
            local iconVisible = iconName ~= nil or loading
            local estimate = 0
            if not square then
                if cachedLabel ~= label then
                    cachedLabel = label
                    cachedEstimate = math.ceil(measure(label, geometry.TextSize))
                end
                estimate = cachedEstimate
            end
            local iconBudget = iconVisible and 24 or 0
            local desired = math.max(hgt, estimate + 2 * padX + iconBudget)
            local available = p:IsA("GuiObject") and p.AbsoluteSize.X or desired
            local inset = p:FindFirstChildOfClass("UIPadding")
            if inset and available > 0 then
                available = math.max(
                    1,
                    available * (1 - inset.PaddingLeft.Scale - inset.PaddingRight.Scale)
                        - inset.PaddingLeft.Offset
                        - inset.PaddingRight.Offset
                )
            end
            if fit then
                b.Size = UDim2.fromOffset(available > 0 and math.min(desired, available) or desired, hgt)
            end
            local bw = math.max(1, b.Size.X.Offset)
            if b.Size.X.Scale ~= 0 then
                bw = math.max(1, b.AbsoluteSize.X)
            end
            if iconVisible then
                local captionWidth = square and 0
                    or math.max(0, math.min(estimate, bw - 2 * padX - iconBudget))
                local start = (bw - captionWidth - (square and 16 or iconBudget)) / 2
                if symbol then
                    symbol.Size = UDim2.fromOffset(16, 16)
                    symbol.Position = UDim2.fromOffset(start, (hgt - 16) / 2)
                end
                if spinner then
                    spinner.Position = UDim2.fromOffset(start, (hgt - 16) / 2)
                end
                if captionLabel then
                    captionLabel.Size = UDim2.fromOffset(captionWidth, hgt)
                    captionLabel.Position = UDim2.fromOffset(start + iconBudget, 0)
                end
            end
        end
        if fit and p:IsA("GuiObject") then
            c:connect(b, p:GetPropertyChangedSignal("AbsoluteSize"), layout)
        end
        local function update()
            createSymbol()
            if symbol then
                symbol.Visible = not loading
            end
            if spinner then
                spinner.Visible = loading
            end
            if captionLabel then
                captionLabel.Text = label
                captionLabel.Visible = loading or iconName ~= nil
                captionLabel.TextTransparency = (disabled or loading) and 0.5 or 0
            end
            b.Text = (iconName or loading) and "" or label
            if padding then
                padding.PaddingLeft = UDim.new(0, loading and 0 or padX)
                padding.PaddingRight = padding.PaddingLeft
            end
            b.Active = not (disabled or loading)
            b.Selectable = b.Active
            b.TextTransparency = (disabled or loading) and 0.5 or 0
            b.BackgroundTransparency = variant == "ghost" and 1 or ((disabled or loading) and 0.5 or 0)
            if iconParts then
                for _, piece in ipairs(iconParts) do
                    local alpha = disabled and math.max(piece.Alpha, 0.5) or piece.Alpha
                    if piece.Part[piece.Property] ~= alpha then
                        piece.Part[piece.Property] = alpha
                    end
                end
            end
            syncSpin()
            layout()
        end
        function h:SetLoading(v)
            v = v == true
            if v ~= loading then
                loading = v
                update()
            end
        end
        function h:SetDisabled(v)
            v = v == true
            if v ~= disabled then
                disabled = v
                update()
            end
        end
        function h:SetText(v)
            v = tostring(v)
            if v ~= label then
                label = v
                update()
            end
        end
        function h:IsLoading()
            return loading
        end
        c:connect(b, b.Activated, function()
            if not disabled and not loading and b.Active then
                c:emit(o.OnClick)
            end
        end)
        update()
        return h
    end
    function M.Button(c, p, o)
        return button(c, p, o, "Button")
    end
    function M.IconButton(c, p, o)
        local options = table.clone(o)
        options.Size = options.Size or "icon"
        options.Variant = options.Variant or "outline"
        return button(c, p, options, o.Icon or "•")
    end
    function M.CloseButton(c, p, o)
        local options = table.clone(o)
        options.Size = options.Size == "sm" and "icon-xs" or options.Size or "icon"
        options.Variant = options.Variant or "ghost"
        return button(c, p, options, "×")
    end
    -- Local UI shortcut router. The first binding mounts one scoped pair of
    -- global input listeners; all widgets share it, and the last destruction
    -- releases them. No hardware injection, remote calls, or gameplay hooks.
    local keyRouters = setmetatable({}, { __mode = "k" })
    local reservedKeys = {
        Unknown = true,
        Escape = true,
        Backspace = true,
        Delete = true,
        LeftControl = true,
        RightControl = true,
        LeftAlt = true,
        RightAlt = true,
        LeftMeta = true,
        RightMeta = true,
    }
    local mouseKeys = { MouseButton1 = true, MouseButton2 = true, MouseButton3 = true }
    local function canonicalKey(v)
        if v == nil or v == false or v == "" then
            return nil
        end
        local name
        if type(v) == "string" then
            name = v
        else
            local ok, n = pcall(function()
                return v.Name
            end)
            if ok then
                name = n
            end
        end
        if type(name) ~= "string" then
            return nil, "Unsupported key"
        end
        name = name:gsub("^Enum%.KeyCode%.", ""):gsub("^Enum%.UserInputType%.", "")
        local aliases = {
            Mouse1 = "MouseButton1",
            Mouse2 = "MouseButton2",
            Mouse3 = "MouseButton3",
            MouseLeftButton = "MouseButton1",
            MouseRightButton = "MouseButton2",
            MouseMiddleButton = "MouseButton3",
            MB1 = "MouseButton1",
            MB2 = "MouseButton2",
            MB3 = "MouseButton3",
        }
        name = aliases[name] or name
        if #name == 1 then
            name = string.upper(name)
        end
        if mouseKeys[name] then
            return name
        end
        if reservedKeys[name] then
            return nil, "Reserved key"
        end
        if
            name:match("^Mouse")
            or name:match("^Button")
            or name:match("^DPad")
            or name:match("^Thumbstick")
        then
            return nil, "Unsupported key"
        end
        local ok, item = pcall(function()
            return Enum.KeyCode[name]
        end)
        if not ok or item == nil or item == Enum.KeyCode.Unknown then
            return nil, "Unsupported key"
        end
        return name
    end
    local function inputName(event)
        if not event then
            return nil
        end
        local kind = event.UserInputType
        for k in pairs(mouseKeys) do
            if kind == Enum.UserInputType[k] then
                return k
            end
        end
        if kind ~= Enum.UserInputType.Keyboard then
            return nil
        end
        local code = event.KeyCode
        local name = type(code) == "string" and code or (code and code.Name)
        if type(name) ~= "string" then
            return nil
        end
        return name
    end
    local function focusedText()
        local ok, focused = pcall(function()
            return input:GetFocusedTextBox()
        end)
        return ok and focused ~= nil
    end
    local function modified()
        for _, name in ipairs({
            "LeftControl",
            "RightControl",
            "LeftAlt",
            "RightAlt",
            "LeftMeta",
            "RightMeta",
        }) do
            local ok, down = pcall(function()
                return input:IsKeyDown(Enum.KeyCode[name])
            end)
            if ok and down then
                return true
            end
        end
        return false
    end
    local function popupOpen(c)
        local nativeMenu = false
        local ok, open = pcall(function()
            return game:GetService("GuiService").MenuIsOpen
        end)
        if ok then
            nativeMenu = open == true
        end
        return nativeMenu or (c.overlay and c.overlay:FindFirstChild("PopupLayer") ~= nil)
    end
    local function allowed(c, e, capture)
        if
            not e
            or not e.Root
            or not e.Root.Parent
            or e.disabled
            or not c._alive
            or not c.screen.Parent
            or c.screen.Enabled == false
            or popupOpen(c)
            or focusedText()
        then
            return false
        end
        if e.Toggle and e.Toggle.Root then
            if not e.Toggle.Root.Parent then
                return false
            end
            if e.Toggle.IsDisabled and e.Toggle:IsDisabled() then
                return false
            end
        end
        local function chain(node)
            while node do
                if node.GetAttribute and node:GetAttribute("EtherealVisibilityLocked") == true then
                    return false
                end
                if node:IsA("GuiObject") and node.Visible == false and (capture or not e.Global) then
                    return false
                end
                node = node.Parent
            end
            return true
        end
        if not chain(e.Root) or (e.Toggle and e.Toggle.Root and not chain(e.Toggle.Root)) then
            return false
        end
        if capture or not e.Global then
            local focused = c.GetFocusedWindow and c:GetFocusedWindow() or c._focusedWindow
            if focused and focused.Root then
                for _, window in ipairs(c._windows or {}) do
                    if
                        window ~= focused
                        and window.Root
                        and (
                            e.Root:IsDescendantOf(window.Root)
                            or (e.Toggle and e.Toggle.Root and e.Toggle.Root:IsDescendantOf(window.Root))
                        )
                    then
                        return false
                    end
                end
            end
        end
        return true
    end
    local function cancelCapture(router)
        local entry = router.capture
        if not entry then
            return
        end
        router.capture = nil
        router.armed = false
        router.ctx._keybindCaptureActive = false
        for _, conn in ipairs(router.captureConnections) do
            conn:Disconnect()
        end
        table.clear(router.captureConnections)
        entry.error = nil
        entry.paint()
    end
    local function overBinding(router, event)
        if not event.Position then
            return false
        end
        local x, y = event.Position.X, event.Position.Y
        local ok, inset = pcall(function()
            return game:GetService("GuiService"):GetGuiInset()
        end)
        if ok and inset then
            x -= inset.X
            y -= inset.Y
        end
        for entry in pairs(router.entries) do
            if allowed(router.ctx, entry, true) then
                for _, button in ipairs(entry.buttons) do
                    if button and button.Parent and button.Visible ~= false and button.Active then
                        local pos, size = button.AbsolutePosition, button.AbsoluteSize
                        if x >= pos.X and x <= pos.X + size.X and y >= pos.Y and y <= pos.Y + size.Y then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end
    local function routerFor(c)
        local old = keyRouters[c]
        if old then
            return old
        end
        local scope = c:create("Folder", c.screen, { Name = "KeybindRouter" })
        local router =
            { ctx = c, scope = scope, held = {}, entries = {}, keys = {}, captureConnections = {}, count = 0 }
        keyRouters[c] = router
        c:connect(scope, input.InputBegan, function(event, processed)
            local name = inputName(event)
            if not name then
                return
            end
            local repeated = router.held[name] == true
            router.held[name] = true
            if mouseKeys[name] and event.Position and overBinding(router, event) then
                return
            end
            local entry = router.capture
            if entry then
                if not allowed(c, entry, true) then
                    cancelCapture(router)
                    return
                end
                if name == "Escape" then
                    cancelCapture(router)
                    return
                end
                if not router.armed or repeated or processed or modified() then
                    return
                end
                if name == "Backspace" or name == "Delete" then
                    entry.handle:Clear()
                    cancelCapture(router)
                    return
                end
                local ok, reason = entry.handle:SetValue(name)
                if ok then
                    cancelCapture(router)
                else
                    entry.error = reason
                    entry.paint()
                end
                return
            end
            if repeated or processed or modified() then
                return
            end
            local bound = router.keys[name]
            if allowed(c, bound, false) then
                bound.activate()
            end
        end)
        c:connect(scope, input.InputEnded, function(event)
            local name = inputName(event)
            if name then
                router.held[name] = nil
            end
        end)
        -- Window focus loss can swallow releases; clear held state then, not on
        -- every frame. Capture is canceled rather than binding an accidental key.
        local ok, lost = pcall(function()
            return input.WindowFocusReleased
        end)
        if ok and lost then
            c:connect(scope, lost, function()
                table.clear(router.held)
                cancelCapture(router)
            end)
        end
        c:connect(scope, scope.Destroying, function()
            cancelCapture(router)
            table.clear(router.held)
            if keyRouters[c] == router then
                keyRouters[c] = nil
            end
        end)
        return router
    end
    function M.Keybind(c, p, o)
        o = o or {}
        local rowHeight = height(o, 30)
        local r = box(c, p, rowHeight)
        r.Name = o.Name or "Keybind"
        if o.Compact then
            r.Size = UDim2.fromOffset(o.Width or 88, rowHeight)
        elseif width(o) then
            r.Size = UDim2.fromOffset(width(o), rowHeight)
        end
        local label
        if o.Title or o.Label then
            label = title(c, r, o.Title or o.Label, {
                Position = UDim2.fromOffset(4, 0),
                Size = UDim2.new(1, -104, 1, 0),
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        end
        local b = action(c, r, "Unbound", {
            Name = "KeybindCapture",
            Position = UDim2.new(1, -86, 0.5, -12),
            Size = UDim2.fromOffset(62, 24),
            TextSize = 11,
        })
        local clear = action(c, r, "×", {
            Name = "KeybindClear",
            Position = UDim2.new(1, -22, 0.5, -12),
            Size = UDim2.fromOffset(20, 24),
            TextSize = 14,
        })
        local h = handle(r)
        h.Button = b
        h.ClearButton = clear
        local router = routerFor(c)
        local e = {
            Root = r,
            handle = h,
            buttons = { b, clear },
            Toggle = o.Toggle,
            Global = o.Global == true,
            disabled = o.Disabled == true,
            value = nil,
            error = nil,
        }
        router.entries[e] = true
        router.count += 1
        local function disabled()
            return e.disabled or (e.Toggle and e.Toggle.IsDisabled and e.Toggle:IsDisabled()) or false
        end
        local function display(key)
            return key and (key:gsub("MouseButton", "MB")) or "Unbound"
        end
        function e.paint()
            if not r.Parent then
                return
            end
            local capturing = router.capture == e
            b.Text = capturing and (e.error or "Press key…")
                or (not e.value and e.error or display(e.value))
            b.Active = not disabled()
            b.Selectable = b.Active
            clear.Active = not disabled() and (e.value ~= nil or capturing)
            clear.Selectable = clear.Active
            b.TextTransparency = disabled() and 0.45 or 0
            clear.TextTransparency = clear.Active and 0 or 0.62
            c:bind(
                b,
                "TextColor3",
                e.error and "Danger" or capturing and "Primary" or (e.value and "Text" or "Muted")
            )
        end
        function h:GetValue()
            return e.value
        end
        function h:GetError()
            return e.error
        end
        function h:IsCapturing()
            return router.capture == e
        end
        function h:IsDisabled()
            return disabled()
        end
        function h:SetValue(value, silent)
            if not r.Parent then
                return false, "Destroyed"
            end
            local name, reason = canonicalKey(value)
            if reason then
                e.error = reason
                e.paint()
                c:emit(o.OnRejected, reason, value)
                return false, reason
            end
            if name and router.keys[name] and router.keys[name] ~= e then
                reason = "In use"
                e.error = reason
                e.paint()
                c:emit(o.OnRejected, reason, name)
                return false, reason
            end
            e.error = nil
            if e.value == name then
                e.paint()
                return true
            end
            if e.value and router.keys[e.value] == e then
                router.keys[e.value] = nil
            end
            e.value = name
            if name then
                router.keys[name] = e
            end
            e.paint()
            if not silent then
                c:emit(o.OnChanged, name)
            end
            return true
        end
        function h:Clear(silent)
            return self:SetValue(nil, silent)
        end
        function h:Reset(silent)
            local value = o.DefaultValue
            if value == nil then
                value = o.Value
            end
            return self:SetValue(value, silent)
        end
        function h:CancelCapture()
            if router.capture == e then
                cancelCapture(router)
                return true
            end
            return false
        end
        function h:BeginCapture()
            if not allowed(c, e, true) then
                return false
            end
            if router.capture == e then
                return true
            end
            cancelCapture(router)
            router.capture = e
            router.armed = false
            e.error = nil
            c._keybindCaptureActive = true
            e.paint()
            -- InputBegan of the click that opened the editor cannot be captured.
            task.defer(function()
                if router.capture == e then
                    router.armed = true
                end
            end)
            local function validate()
                if router.capture == e and not allowed(c, e, true) then
                    cancelCapture(router)
                end
            end
            local function observe(signal)
                if signal then
                    router.captureConnections[#router.captureConnections + 1] = signal:Connect(validate)
                end
            end
            local node = r
            while node do
                if node:IsA("GuiObject") then
                    observe(node:GetPropertyChangedSignal("Visible"))
                end
                if node.ClassName == "ScreenGui" then
                    observe(node:GetPropertyChangedSignal("Enabled"))
                end
                local ok, changed = pcall(function()
                    return node:GetAttributeChangedSignal("EtherealVisibilityLocked")
                end)
                if ok then
                    observe(changed)
                end
                node = node.Parent
            end
            if c.overlay then
                observe(c.overlay.ChildAdded)
            end
            local ok, focus = pcall(function()
                return input.TextBoxFocused
            end)
            if ok then
                observe(focus)
            end
            return true
        end
        function h:SetDisabled(v)
            e.disabled = v == true
            if disabled() then
                self:CancelCapture()
            end
            e.paint()
        end
        function h:Refresh()
            if disabled() then
                self:CancelCapture()
            end
            e.paint()
        end
        function e.activate()
            local toggle = e.Toggle
            local state
            if toggle and toggle.GetValue and toggle.SetValue then
                if toggle.IsDisabled and toggle:IsDisabled() then
                    return
                end
                state = not toggle:GetValue()
                toggle:SetValue(state)
            end
            c:emit(o.OnActivated, e.value, state)
        end
        c:connect(r, b.Activated, function()
            if b.Active then
                if not h:CancelCapture() then
                    h:BeginCapture()
                end
            end
        end)
        c:connect(r, clear.Activated, function()
            if clear.Active then
                h:Clear()
                h:CancelCapture()
            end
        end)
        if c.PressFeedback then
            c:PressFeedback(b)
            c:PressFeedback(clear)
        end
        local function layout()
            local w = r.AbsoluteSize.X
            if w <= 0 then
                w = o.Width or 88
            end
            local total = math.max(1, math.min(86, w))
            local x = math.max(1, math.min(22, math.floor(total * 0.26), math.max(1, total - 2)))
            b.Position = UDim2.new(1, -total, 0.5, -12)
            b.Size = UDim2.fromOffset(math.max(1, total - x - 2), 24)
            clear.Position = UDim2.new(1, -x, 0.5, -12)
            clear.Size = UDim2.fromOffset(x, 24)
            if label then
                label.Size = UDim2.new(1, -total - 7, 1, 0)
                label.Visible = w >= total + 24
            end
        end
        c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        c:connect(r, r.Destroying, function()
            if router.capture == e then
                cancelCapture(router)
            end
            if e.value and router.keys[e.value] == e then
                router.keys[e.value] = nil
            end
            if router.entries[e] then
                router.entries[e] = nil
                router.count -= 1
            end
            if router.count <= 0 then
                router.scope:Destroy()
            end
        end)
        if o.Value ~= nil then
            h:SetValue(o.Value, true)
        else
            e.paint()
        end
        return h
    end
    local function toggle(c, p, o, switch)
        local desc = o.Description
        local height = height(o, desc and 44 or 30)
        local r = box(c, p, height)
        local geometry = at(0, 0, 1, height)
        geometry.NoHover = true
        local b = action(c, r, "", geometry)
        b.BackgroundTransparency = 1
        b.Text = ""
        b.AutoButtonColor = false
        local edge = b:FindFirstChildOfClass("UIStroke")
        edge.Transparency = 1
        local name = tostring(o.Title or o.Text or "")
        local label = title(c, b, name, {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -60, 0, desc and height / 2 or height),
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        if desc then
            c:text(b, desc, {
                Position = UDim2.fromOffset(8, height / 2),
                Size = UDim2.new(1, -60, 0, height / 2),
                TextSize = 12,
            }, "Muted")
        end
        local w = switch and 36 or 18
        local ht = switch and 20 or 18
        local track = c:frame(
            b,
            { Size = UDim2.fromOffset(w, ht), Position = UDim2.new(1, -w - 8, 0.5, -ht / 2) },
            "Elevated"
        )
        c:radius(track, switch and 10 or 5)
        local trackEdge = c:stroke(track, "Border")
        local mark
        if switch then
            mark = c:frame(track, { Size = UDim2.fromOffset(14, 14) }, "PrimaryText")
            c:radius(mark, 7)
        else
            mark = title(c, track, "✓", {
                Size = UDim2.fromScale(1, 1),
                TextSize = 13,
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Center,
            })
            c:bind(mark, "TextColor3", "PrimaryText")
        end
        if o.Disabled then
            label.TextTransparency = 0.5
            track.BackgroundTransparency = 0.5
        end
        local first = true
        local h = state(c, r, o, o.Value == true, function(v)
            c:bind(track, "BackgroundColor3", v and "Primary" or "Elevated")
            c:bind(trackEdge, "Color", v and "Primary" or "Border")
            if switch then
                transition(c, mark, { Position = UDim2.fromOffset(v and 19 or 3, 3) }, 0.17, not first)
                c:bind(mark, "BackgroundColor3", v and "PrimaryText" or "Muted")
            else
                mark.Visible = v
            end
            first = false
        end, function(v)
            return v == true
        end)
        c:OnInteraction(b, function(_, focused, active)
            edge.Transparency = active and focused and 0.15 or 1
        end)
        local disabled = o.Disabled == true
        function h:IsDisabled()
            return disabled
        end
        function h:SetDisabled(v)
            disabled = v == true
            b.Active = not disabled
            b.Selectable = not disabled
            label.TextTransparency = disabled and 0.5 or 0
            track.BackgroundTransparency = disabled and 0.5 or 0
            if h.Keybind then
                h.Keybind:Refresh()
            end
        end
        if c.PressFeedback then
            c:PressFeedback(b)
        end
        c:connect(r, b.Activated, function()
            if not disabled and b.Active then
                h:SetValue(not h:GetValue())
            end
        end)
        h:SetDisabled(disabled)
        if o.Keybind ~= nil and o.Keybind ~= false then
            local ko = type(o.Keybind) == "table" and table.clone(o.Keybind)
                or { Value = o.Keybind ~= true and o.Keybind or nil }
            ko.Toggle = h
            ko.Compact = true
            ko.Width = ko.Width or 88
            ko.Height = height
            local kb = M.Keybind(c, r, ko)
            h.Keybind = kb
            local function bindLayout()
                local rw = r.AbsoluteSize.X
                if rw <= 0 then
                    rw = 360
                end
                local stacked = rw < 112
                local kw = math.max(1, math.min(ko.Width, stacked and rw or math.max(50, rw - 54)))
                r.Size = UDim2.new(1, 0, 0, stacked and height + 30 or height)
                kb.Root.Position = UDim2.new(1, -kw, 0, stacked and height or 0)
                kb.Root.Size = UDim2.fromOffset(kw, stacked and 30 or height)
                b.Size = UDim2.new(1, stacked and 0 or -kw - 4, 0, height)
            end
            c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), bindLayout)
            bindLayout()
        end
        return h
    end
    function M.Checkbox(c, p, o)
        return toggle(c, p, o, false)
    end
    function M.Switch(c, p, o)
        return toggle(c, p, o, true)
    end
    M.Toggle = M.Switch
    local function choices(c, p, o, vertical, commands)
        local options = o.Options or {}
        local n = #options
        local rowHeight = height(o, 30)
        local r = box(c, p, vertical and math.max(n * (rowHeight + 4), 1) or rowHeight)
        local items = {}
        local keys = {}
        local blocked = {}
        local h
        local indicator
        local first = true
        local radioDots = {}
        if not vertical and not commands and n > 0 then
            r.BackgroundTransparency = 0
            c:bind(r, "BackgroundColor3", "Elevated")
            c:radius(r, RADIUS_GROUP)
            c:stroke(r, "Border")
            indicator = c:frame(r, {
                Position = UDim2.fromOffset(3, 3),
                Size = UDim2.new(1 / n, -6, 0, rowHeight - 6),
                ZIndex = r.ZIndex + 1,
                Active = false,
            }, "Secondary")
            c:radius(indicator, 7)
            c:stroke(indicator, "Border")
        end
        for i, item in ipairs(options) do
            local key = item
            local text = tostring(item)
            local cb
            if type(item) == "table" then
                key = item.Value
                if key == nil then
                    key = item.Label or item.Text
                end
                text = item.Label or item.Text or tostring(key)
                cb = item.OnClick
            end
            blocked[i] = o.Disabled or (type(item) == "table" and item.Disabled == true)
            keys[i] = key
            local g = vertical and at(0, (i - 1) * (rowHeight + 4), 1, rowHeight)
                or at((i - 1) / n, 0, 1 / n, rowHeight)
            g.Size = g.Size - UDim2.fromOffset(vertical and 0 or 4, 0)
            if indicator or (vertical and not commands) then
                g.NoHover = true
            end
            local b = action(c, r, text, g)
            items[i] = b
            if indicator then
                b.BackgroundTransparency = 1
                b.AutoButtonColor = false
                b.ZIndex = indicator.ZIndex + 1
                local edge = b:FindFirstChildOfClass("UIStroke")
                edge.Transparency = 1
                c:OnInteraction(b, function(hovered, focused, active)
                    edge.Transparency = active
                            and not blocked[i]
                            and (focused and 0.15 or hovered and 0.75 or 1)
                        or 1
                end)
            elseif vertical and not commands then
                b.Text = ""
                b.BackgroundTransparency = 1
                b.AutoButtonColor = false
                b:FindFirstChildOfClass("UIStroke").Transparency = 1
                b:SetAttribute("EtherealAppearance", "ghost")
                -- Core owns the neutral hover shade; radio labels need their own state color.
                c:OnInteraction(b, function(hovered, focused, active)
                    b.BackgroundTransparency = active and (hovered or focused) and 0.5 or 1
                end)
                local ring = c:frame(b, {
                    Size = UDim2.fromOffset(16, 16),
                    Position = UDim2.fromOffset(8, (rowHeight - 16) / 2),
                    Active = false,
                }, "Background")
                c:radius(ring, 8)
                local edge = c:stroke(ring, "Border")
                local dot = c:frame(
                    ring,
                    { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(4, 4), Active = false },
                    "Primary"
                )
                c:radius(dot, 4)
                local label = title(
                    c,
                    b,
                    text,
                    { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -40, 1, 0), TextSize = 13 }
                )
                radioDots[i] = { Dot = dot, Edge = edge, Label = label }
                if blocked[i] then
                    label.TextTransparency = 0.5
                end
            end
            click(c, r, b, function()
                if commands then
                    c:emit(cb, key)
                    c:emit(o.OnClick, key)
                else
                    h:SetValue(key)
                end
            end, { Disabled = blocked[i] })
        end
        local initial = o.Value
        local selected = table.find(keys, initial)
        if not selected or (blocked[selected] and not o.Disabled) then
            initial = nil
            for i, k in ipairs(keys) do
                if not blocked[i] or o.Disabled then
                    initial = k
                    break
                end
            end
        end
        h = state(c, r, o, initial, function(v)
            if not commands then
                for i, b in ipairs(items) do
                    local radio = radioDots[i]
                    if radio then
                        radio.Dot.Visible = keys[i] == v
                        c:bind(radio.Edge, "Color", keys[i] == v and "Primary" or "Border")
                        c:bind(radio.Label, "TextColor3", keys[i] == v and "Text" or "Muted")
                    else
                        if not indicator then
                            c:bind(b, "BackgroundColor3", keys[i] == v and "Primary" or "Elevated")
                        end
                        c:bind(
                            b,
                            "TextColor3",
                            keys[i] == v and (indicator and "Text" or "PrimaryText") or "Muted"
                        )
                    end
                end
                if indicator then
                    local i = table.find(keys, v)
                    if i then
                        transition(
                            c,
                            indicator,
                            { Position = UDim2.new((i - 1) / n, 3, 0, 3) },
                            0.18,
                            not first
                        )
                    end
                end
            end
            first = false
        end, function(v)
            local i = table.find(keys, v)
            if i and (not blocked[i] or o.Disabled) then
                return v
            end
        end)
        return h
    end
    function M.RadioGroup(c, p, o)
        return choices(c, p, o, true, false)
    end
    function M.SegmentedControl(c, p, o)
        return choices(c, p, o, false, false)
    end
    function M.ButtonGroup(c, p, o)
        return choices(c, p, o, false, true)
    end
    local function field(c, p, o, kind)
        local height = height(o, kind == "multi" and 88 or 30)
        local r, body = labeled(c, p, o, height)
        local pw = kind == "password"
        local t = edit(c, body, at(0, 0, 1, height))
        local controlWidth = touchOnly and 54 or 48
        if pw then
            t.Size = UDim2.new(1, -controlWidth - 4, 0, height)
        end
        t.PlaceholderText = o.Placeholder or ""
        if o.Disabled then
            t.TextTransparency = 0.5
        end
        t.TextEditable = not o.Disabled
        t.MultiLine = kind == "multi"
        t.TextWrapped = t.MultiLine
        if t.MultiLine then
            t.TextYAlignment = Enum.TextYAlignment.Top
        end
        local masked
        local revealed = false
        if pw then
            t.TextTransparency = 1
            masked = title(c, body, "", {
                Position = UDim2.fromOffset(8, 0),
                Size = UDim2.new(1, -controlWidth - 20, 0, height),
                TextSize = 13,
            })
            masked.Active = false
            local b = action(c, body, "Show", {
                Position = UDim2.new(1, -controlWidth, 0, 0),
                Size = UDim2.fromOffset(controlWidth, height),
            })
            local function layout()
                local outer = body.AbsoluteSize.X
                local w = outer > 0 and math.min(controlWidth, math.max(0, outer - 32)) or controlWidth
                b.Position = UDim2.new(1, -w, 0, 0)
                b.Size = UDim2.fromOffset(w, height)
                t.Size = UDim2.new(1, -w - 4, 0, height)
                masked.Size = UDim2.new(1, -w - 20, 0, height)
            end
            c:connect(r, body:GetPropertyChangedSignal("AbsoluteSize"), layout)
            layout()
            click(c, r, b, function()
                revealed = not revealed
                t.TextTransparency = revealed and 0 or 1
                masked.Visible = not revealed
                b.Text = revealed and "Hide" or "Show"
            end, o)
        end
        local function norm(s)
            s = tostring(s)
            if kind == "otp" then
                s = s:gsub("%D", ""):sub(1, math.clamp(math.floor(o.Length or 6), 1, 32))
            end
            return s
        end
        local function paint(v)
            if t.Text ~= v then
                t.Text = v
            end
            if masked then
                masked.Text = v == "" and t.PlaceholderText or string.rep("•", utf8.len(v) or #v)
            end
        end
        local h = state(c, r, o, norm(o.Value or ""), paint, norm)
        h.Input = t
        c:connect(r, t:GetPropertyChangedSignal("Text"), function()
            local v = norm(t.Text)
            if t.Text ~= v then
                t.Text = v
            end
            h:SetValue(v)
        end)
        c:connect(r, t.FocusLost, function(entered)
            if entered and not o.Disabled then
                c:emit(o.OnSubmit, h:GetValue())
            end
        end)
        return h
    end
    function M.Input(c, p, o)
        return field(c, p, o, "single")
    end
    function M.Textarea(c, p, o)
        return field(c, p, o, "multi")
    end
    function M.PasswordInput(c, p, o)
        return field(c, p, o, "password")
    end
    function M.OTPInput(c, p, o)
        if o.SingleField == true then
            return field(c, p, o, "otp")
        end
        local length = math.clamp(math.floor(tonumber(o.Length) or 6), 1, 32)
        local cellHeight = height(o, 44)
        local r, body = labeled(c, p, o, cellHeight + 30)
        local header = body.Position.Y.Offset
        local gap = 8
        local slots, values = {}, {}
        local updating = false
        local h = handle(r)
        local status =
            c:text(body, "", { Name = "OTPStatus", TextSize = 11, Size = UDim2.new(1, -64, 0, 24) }, "Muted")
        local clear = action(c, body, "Clear", {
            Name = "OTPClear",
            Position = UDim2.new(1, -56, 0, 0),
            Size = UDim2.fromOffset(56, 24),
            TextSize = 11,
        })
        local function digitText(v)
            return tostring(v or ""):gsub("%D", "")
        end
        local function current()
            return table.concat(values)
        end
        local function paint()
            updating = true
            local v = current()
            for i, slot in ipairs(slots) do
                if slot.Text ~= values[i] then
                    slot.Text = values[i]
                end
            end
            status.Text = #v == length and "Code complete"
                or ("Enter " .. length .. " digits  ·  " .. #v .. "/" .. length)
            c:bind(status, "TextColor3", #v == length and "Success" or "Muted")
            updating = false
        end
        local function changed(old, silent)
            local v = current()
            paint()
            if v ~= old and not silent then
                c:emit(o.OnChanged, v)
                if #v == length then
                    c:emit(o.OnComplete, v)
                end
            end
        end
        function h:GetValue()
            return current()
        end
        function h:SetValue(v, silent)
            local old = current()
            v = digitText(v):sub(1, length)
            for i = 1, length do
                values[i] = v:sub(i, i)
            end
            changed(old, silent)
        end
        local function focus(i)
            local slot = slots[math.clamp(i, 1, length)]
            if not o.Disabled and slot and slot.CaptureFocus then
                slot:CaptureFocus()
                slot.CursorPosition = #values[math.clamp(i, 1, length)] + 1
            end
        end
        function h:Focus(index)
            focus(index or 1)
        end
        function h:Clear(silent)
            self:SetValue("", silent)
        end
        for i = 1, length do
            values[i] = ""
            local slot = c:create("TextBox", body, {
                Name = "OTPDigit" .. i,
                Size = UDim2.fromOffset(cellHeight, cellHeight),
                Text = "",
                TextSize = 16,
                Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center,
                ClearTextOnFocus = false,
                TextEditable = not o.Disabled,
                TextTransparency = o.Disabled and 0.5 or 0,
                BorderSizePixel = 0,
            })
            c:bind(slot, "BackgroundColor3", "Elevated")
            c:bind(slot, "TextColor3", "Text")
            c:radius(slot, 12)
            local stroke = c:stroke(slot, "Border")
            slots[i] = slot
            c:connect(r, slot.Focused, function()
                if o.Disabled then
                    return
                end
                c:bind(stroke, "Color", "Primary")
                if values[i] ~= "" then
                    slot.SelectionStart = 1
                    slot.CursorPosition = 2
                end
            end)
            c:connect(r, slot.FocusLost, function(entered)
                c:bind(stroke, "Color", "Border")
                if entered and not o.Disabled and #current() == length then
                    c:emit(o.OnSubmit, current())
                end
            end)
            c:connect(r, slot:GetPropertyChangedSignal("Text"), function()
                if updating or slot.Text == values[i] then
                    return
                end
                if o.Disabled then
                    paint()
                    return
                end
                local old = current()
                local raw = digitText(slot.Text)
                if raw == "" then
                    values[i] = ""
                elseif #raw == 1 then
                    values[i] = raw
                else
                    for offset = 1, math.min(#raw, length - i + 1) do
                        values[i + offset - 1] = raw:sub(offset, offset)
                    end
                end
                changed(old)
                if #raw > 0 then
                    focus(i + math.min(#raw, length - i))
                end
            end)
            c:connect(r, slot.InputBegan, function(ev)
                if o.Disabled then
                    return
                end
                local key = ev.KeyCode
                if key == Enum.KeyCode.Left then
                    focus(i - 1)
                elseif key == Enum.KeyCode.Right then
                    focus(i + 1)
                elseif key == Enum.KeyCode.Backspace and values[i] == "" and i > 1 then
                    local old = current()
                    values[i - 1] = ""
                    changed(old)
                    focus(i - 1)
                end
            end)
        end
        h.Input = slots[1]
        h.Inputs = slots
        h.ClearButton = clear
        click(c, r, clear, function()
            h:Clear()
            focus(1)
        end, o)
        local function layout()
            local w = body.AbsoluteSize.X
            if w <= 0 then
                w = width(o) or length * (cellHeight + gap) - gap
            end
            local per = math.clamp(math.floor((w + gap) / 40), 1, length)
            local cellWidth = math.min(64, math.max(1, (w - (per - 1) * gap) / per))
            for i, slot in ipairs(slots) do
                slot.Position = UDim2.fromOffset(
                    ((i - 1) % per) * (cellWidth + gap),
                    math.floor((i - 1) / per) * (cellHeight + gap)
                )
                slot.Size = UDim2.fromOffset(cellWidth, cellHeight)
            end
            local bottom = math.ceil(length / per) * (cellHeight + gap) - gap
            clear.Position = UDim2.new(1, -math.min(56, w), 0, bottom + 4)
            clear.Size = UDim2.fromOffset(math.min(56, w), 24)
            status.Position = UDim2.fromOffset(0, bottom + 4)
            status.Size = UDim2.new(1, -math.min(64, w), 0, 24)
            local total = bottom + 30
            body.Size = UDim2.new(1, 0, 0, total)
            r.Size = UDim2.new(r.Size.X.Scale, r.Size.X.Offset, 0, total + header)
        end
        c:connect(r, body:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        h:SetValue(o.Value or "", true)
        return h
    end
    local function bounds(o)
        local lo = o.Min or 0
        local hi = math.max(lo, o.Max or 100)
        local step = math.max(0.000001, o.Step or 1)
        return lo,
            hi,
            step,
            function(x)
                x = tonumber(x)
                if not x or x ~= x or math.abs(x) == math.huge then
                    return nil
                end
                return math.clamp(lo + math.round((x - lo) / step) * step, lo, hi)
            end
    end
    local function formatAmount(value)
        local raw = tostring(value)
        local sign, whole, fraction = raw:match("^([%-]?)(%d+)(%.?%d*)$")
        if not whole then
            return raw
        end
        local grouped = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        return sign .. grouped .. fraction
    end
    function M.NumberInput(c, p, o)
        local lo, _, step, norm = bounds(o)
        local currencyList, allowed = {}, {}
        for _, v in ipairs(o.Currencies or {}) do
            if type(v) == "string" and v ~= "" and not allowed[v] then
                allowed[v] = true
                currencyList[#currencyList + 1] = v
            end
        end
        local currency = type(o.Currency) == "string" and o.Currency or currencyList[1]
        if #currencyList > 0 and not allowed[currency] then
            currency = currencyList[1]
        end
        local presets, seen = {}, {}
        for _, v in ipairs(o.Presets or {}) do
            local amount = norm(v)
            if amount and not seen[amount] then
                presets[#presets + 1] = amount
                seen[amount] = true
            end
        end
        local enhanced = currency ~= nil or #presets > 0
        local hgt = height(o, enhanced and 36 or 30)
        local r, body = labeled(c, p, o, hgt)
        local header = body.Position.Y.Offset
        local a = action(c, body, "−", { Size = UDim2.fromOffset(hgt, hgt), TextSize = 14 })
        local t = edit(
            c,
            body,
            { Position = UDim2.fromOffset(hgt + 4, 0), Size = UDim2.new(1, -2 * hgt - 8, 0, hgt) }
        )
        local b = action(
            c,
            body,
            "+",
            { Position = UDim2.new(1, -hgt, 0, 0), Size = UDim2.fromOffset(hgt, hgt), TextSize = 14 }
        )
        t.TextEditable = not o.Disabled
        t.TextXAlignment = enhanced and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
        local h
        local currencyControl, staticCurrency, formatted
        local presetButtons = {}
        local function display(v)
            local f = formatAmount(v)
            return currency and currency .. " " .. f or f
        end
        local function refresh(v)
            t.Text = tostring(v)
            if formatted then
                formatted.Text = "Formatted: " .. display(v)
            end
            if staticCurrency then
                staticCurrency.Text = currency
            end
            for i, preset in ipairs(presetButtons) do
                preset.Text = display(presets[i])
                local selected = presets[i] == v
                c:bind(preset, "BackgroundColor3", selected and "ActiveBackground" or "Background")
            end
        end
        if #currencyList > 0 then
            currencyControl = c:Select(body, {
                Options = currencyList,
                Value = currency,
                Width = 120,
                TriggerWidth = 96,
                OnSelect = function(v)
                    if h and not o.Disabled then
                        h:SetCurrency(v)
                    end
                end,
            })
            if o.Disabled then
                currencyControl.Trigger.Active = false
                currencyControl.Trigger.Selectable = false
            end
        elseif currency then
            staticCurrency = title(c, body, currency, {
                Size = UDim2.fromOffset(56, hgt),
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Center,
            })
        end
        if enhanced then
            formatted = c:text(
                body,
                "",
                { Name = "FormattedAmount", Size = UDim2.new(1, 0, 0, 18), TextSize = 11 },
                "Muted"
            )
            for i, v in ipairs(presets) do
                local preset = action(
                    c,
                    body,
                    display(v),
                    { Name = "AmountPreset" .. i, Size = UDim2.fromOffset(88, 28), TextSize = 11 }
                )
                c:radius(preset, 10)
                presetButtons[i] = preset
                click(c, r, preset, function()
                    h:SetValue(v)
                end, o)
            end
        end
        local function layout()
            local w = body.AbsoluteSize.X
            if w <= 0 then
                w = width(o) or 320
            end
            local wanted = enhanced and math.max(32, hgt - 4) or hgt
            local cw = 0
            if currencyControl or staticCurrency then
                local preferred = currencyControl and 96 or 56
                cw = math.min(preferred, math.max(0, w - 88))
                local root = currencyControl and currencyControl.Root or staticCurrency
                root.Size = UDim2.fromOffset(cw, hgt)
                root.Visible = cw >= 40
                if currencyControl then
                    currencyControl.Trigger.Active = not o.Disabled and cw >= 40
                    currencyControl.Trigger.Selectable = currencyControl.Trigger.Active
                end
                if cw < 40 then
                    cw = 0
                end
            end
            local start = cw > 0 and cw + 8 or 0
            local stepWidth = math.min(wanted, math.max(0, (w - start - 40) / 2 - 4))
            if enhanced then
                t.Position = UDim2.fromOffset(start, 0)
                t.Size = UDim2.new(1, -start - 2 * stepWidth - 8, 0, hgt)
                a.Position = UDim2.new(1, -2 * stepWidth - 4, 0, (hgt - stepWidth) / 2)
                b.Position = UDim2.new(1, -stepWidth, 0, (hgt - stepWidth) / 2)
                a.Size = UDim2.fromOffset(stepWidth, math.min(hgt, stepWidth))
                b.Size = a.Size
            else
                a.Size = UDim2.fromOffset(stepWidth, hgt)
                t.Position = UDim2.fromOffset(stepWidth + 4, 0)
                t.Size = UDim2.new(1, -2 * stepWidth - 8, 0, hgt)
                b.Position = UDim2.new(1, -stepWidth, 0, 0)
                b.Size = a.Size
            end
            if enhanced then
                formatted.Position = UDim2.fromOffset(0, hgt + 4)
                local x, y = 0, hgt + 26
                for _, preset in ipairs(presetButtons) do
                    local pw = math.min(w, math.max(64, math.ceil(measure(preset.Text, 11)) + 20))
                    if x > 0 and x + pw > w then
                        x = 0
                        y += 32
                    end
                    preset.Position = UDim2.fromOffset(x, y)
                    preset.Size = UDim2.fromOffset(pw, 28)
                    x += pw + 4
                end
                local total = #presetButtons > 0 and y + 28 or hgt + 24
                body.Size = UDim2.new(1, 0, 0, total)
                r.Size = UDim2.new(r.Size.X.Scale, r.Size.X.Offset, 0, total + header)
            end
        end
        h = state(c, r, o, norm(o.Value or lo) or lo, refresh, norm)
        h.Input = t
        h.PresetButtons = presetButtons
        h.CurrencyControl = currencyControl
        h.FormattedLabel = formatted
        function h:GetCurrency()
            return currency
        end
        function h:SetCurrency(v, silent)
            if type(v) ~= "string" or v == "" or (#currencyList > 0 and not allowed[v]) or v == currency then
                return false
            end
            currency = v
            if currencyControl then
                currencyControl:SetValue(v)
            end
            refresh(self:GetValue())
            layout()
            if not silent then
                c:emit(o.OnCurrencyChanged, v)
            end
            return true
        end
        function h:GetFormattedValue()
            return display(self:GetValue())
        end
        c:connect(r, body:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        click(c, r, a, function()
            h:SetValue(h:GetValue() - step)
        end, o)
        click(c, r, b, function()
            h:SetValue(h:GetValue() + step)
        end, o)
        c:connect(r, t.FocusLost, function()
            if not o.Disabled then
                local raw = t.Text:gsub(",", "")
                if currency and raw:sub(1, #currency) == currency then
                    raw = raw:sub(#currency + 1):match("^%s*(.-)%s*$")
                end
                h:SetValue(raw)
            end
            t.Text = tostring(h:GetValue())
        end)
        return h
    end
    function M.Slider(c, p, o)
        local lo, hi, s, norm = bounds(o)
        local railHeight = height(o, 27)
        local header = o.Description and 35 or 19
        local r = box(c, p, header + railHeight)
        local cap = title(
            c,
            r,
            o.Title or "Value",
            { Size = UDim2.new(0.65, 0, 0, 18), TextSize = 12, Font = Enum.Font.GothamMedium }
        )
        local valueLabel = c:text(r, "", {
            Position = UDim2.fromScale(0.65, 0),
            Size = UDim2.new(0.35, 0, 0, 18),
            TextXAlignment = Enum.TextXAlignment.Right,
            TextSize = 12,
        }, "Muted")
        if o.Description then
            c:text(
                r,
                o.Description,
                { Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, 0, 0, 15), TextSize = 11 },
                "Muted"
            )
        end
        local geometry = at(0, header, 1, railHeight)
        geometry.NoHover = true
        local rail = action(c, r, "", geometry)
        rail.BackgroundTransparency = 1
        rail.AutoButtonColor = false
        rail.Active = not o.Disabled
        rail.Selectable = not o.Disabled
        local railEdge = rail:FindFirstChildOfClass("UIStroke")
        railEdge.Transparency = 1
        c:OnInteraction(rail, function(_, focused, active)
            railEdge.Transparency = active and focused and 0.15 or 1
        end)
        local track = c:frame(rail, {
            Size = UDim2.new(1, -16, 0, 6),
            Position = UDim2.fromOffset(8, (railHeight - 6) / 2),
            Active = false,
        }, "Elevated")
        c:radius(track, 3)
        local fill = c:frame(track, { Size = UDim2.fromScale(0, 1), Active = false }, "Primary")
        c:radius(fill, 3)
        local knob = c:frame(track, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            Position = UDim2.fromScale(0, 0.5),
            Active = false,
            ZIndex = track.ZIndex + 1,
        }, "Text")
        c:radius(knob, 8)
        c:stroke(knob, "Primary")
        local first = true
        local dragging = false
        local h = state(c, r, o, norm(o.Value or lo) or lo, function(v)
            valueLabel.Text = string.format("%.6g", v) .. (o.Suffix or "")
            local t = hi == lo and 0 or (v - lo) / (hi - lo)
            local animate = not first and not dragging
            transition(c, fill, { Size = UDim2.fromScale(t, 1) }, 0.12, animate)
            transition(c, knob, { Position = UDim2.fromScale(t, 0.5) }, 0.12, animate)
            first = false
        end, norm)
        local function seek(x)
            h:SetValue(
                lo
                    + math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
                        * (hi - lo)
            )
        end
        local input = game:GetService("UserInputService")
        local moving, ending, focusLost, keyInput
        local scrollParent, scrollWas
        local function stop()
            dragging = false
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
            if scrollParent then
                if scrollParent.Parent then
                    scrollParent.ScrollingEnabled = scrollWas
                end
                scrollParent = nil
                scrollWas = nil
            end
        end
        c:connect(r, rail.InputBegan, function(e)
            if o.Disabled then
                return
            end
            local touch = e.UserInputType == Enum.UserInputType.Touch
            if not touch and e.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            stop()
            dragging = true
            if touch then
                local ancestor = r.Parent
                while ancestor do
                    if ancestor:IsA("ScrollingFrame") then
                        scrollParent = ancestor
                        scrollWas = ancestor.ScrollingEnabled
                        ancestor.ScrollingEnabled = false
                        break
                    end
                    ancestor = ancestor.Parent
                end
            end
            -- Finish any discrete keyboard/programmatic motion before direct pointer tracking.
            if c.Tween then
                local current = hi == lo and 0 or (h:GetValue() - lo) / (hi - lo)
                c:Tween(fill, { Size = UDim2.fromScale(current, 1) }, 0)
                c:Tween(knob, { Position = UDim2.fromScale(current, 0.5) }, 0)
            end
            seek(e.Position.X)
            moving = input.InputChanged:Connect(function(k)
                if k == e or (not touch and k.UserInputType == Enum.UserInputType.MouseMovement) then
                    seek(k.Position.X)
                end
            end)
            ending = input.InputEnded:Connect(function(k)
                if k == e or (not touch and k.UserInputType == Enum.UserInputType.MouseButton1) then
                    stop()
                end
            end)
            if input.WindowFocusReleased then
                focusLost = input.WindowFocusReleased:Connect(stop)
            end
        end)
        local function stopKeys()
            if keyInput then
                keyInput:Disconnect()
                keyInput = nil
            end
        end
        c:connect(r, rail.SelectionGained, function()
            if o.Disabled or keyInput then
                return
            end
            keyInput = input.InputBegan:Connect(function(e)
                if not rail.Active then
                    return
                end
                local key = e.KeyCode
                if key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft then
                    h:SetValue(h:GetValue() - s)
                elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight then
                    h:SetValue(h:GetValue() + s)
                elseif key == Enum.KeyCode.Home then
                    h:SetValue(lo)
                elseif key == Enum.KeyCode.End then
                    h:SetValue(hi)
                end
            end)
        end)
        c:connect(r, rail.SelectionLost, stopKeys)
        c:connect(r, r.Destroying, function()
            stop()
            stopKeys()
        end)
        return h
    end
    function M.Rating(c, p, o)
        local n = math.clamp(math.floor(o.Max or 5), 1, 20)
        local rowHeight = height(o, 30)
        local r = box(c, p, rowHeight)
        local buttons, faces = {}, {}
        local h
        local half = o.Half == true or o.AllowHalf == true or o.Step == 0.5
        local readonly = o.ReadOnly == true or o.Disabled == true
        local glyphSize = ({ sm = 14, lg = 24 })[string.lower(tostring(o.Size or "md"))] or 16
        local function draw(v)
            for i, f in ipairs(faces) do
                local amount = math.clamp(v - (i - 1), 0, 1)
                f.Fill.Visible = amount > 0
                f.Fill.Size = UDim2.fromOffset(glyphSize * amount, glyphSize)
                c:bind(f.Outline, "TextColor3", amount > 0 and "Warning" or "Subtle")
            end
        end
        local function pick(i, b, e)
            local v = i
            if
                half
                and e
                and (
                    e.UserInputType == Enum.UserInputType.MouseButton1
                    or e.UserInputType == Enum.UserInputType.Touch
                )
            then
                if e.Position.X < b.AbsolutePosition.X + b.AbsoluteSize.X / 2 then
                    v = i - 0.5
                end
            end
            return v
        end
        for i = 1, n do
            local b = action(c, r, "", at((i - 1) / n, 0, 1 / n, rowHeight))
            b.BackgroundTransparency = 1
            b:SetAttribute("EtherealAppearance", "ghost")
            b:FindFirstChildOfClass("UIStroke").Transparency = 1
            buttons[i] = b
            local cell = c:frame(b, {
                Position = UDim2.new(0.5, -glyphSize / 2, 0.5, -glyphSize / 2),
                Size = UDim2.fromOffset(glyphSize, glyphSize),
                BackgroundTransparency = 1,
                Active = false,
            }, "Surface")
            local outline = c:text(cell, "☆", {
                Size = UDim2.fromScale(1, 1),
                TextSize = glyphSize,
                TextXAlignment = Enum.TextXAlignment.Center,
                Active = false,
            }, "Subtle")
            local clip = c:frame(cell, {
                Size = UDim2.fromOffset(glyphSize, glyphSize),
                ClipsDescendants = true,
                BackgroundTransparency = 1,
                Active = false,
            }, "Surface")
            c:text(clip, "★", {
                Size = UDim2.fromOffset(glyphSize, glyphSize),
                TextSize = glyphSize,
                TextXAlignment = Enum.TextXAlignment.Center,
                Active = false,
            }, "Warning")
            faces[i] = { Outline = outline, Fill = clip }
            b.Active = not readonly
            b.Selectable = not readonly
            if not readonly and c.PressFeedback then
                c:PressFeedback(b)
            end
            if o.Disabled then
                outline.TextTransparency = 0.5
                clip:FindFirstChildOfClass("TextLabel").TextTransparency = 0.5
            end
            c:connect(b, b.Activated, function(e)
                if not readonly and b.Active then
                    h:SetValue(pick(i, b, e))
                end
            end)
            c:OnInteraction(b, function(mouse, _, active)
                if h and active and mouse then
                    draw(i)
                elseif h then
                    draw(h:GetValue())
                end
            end)
            if half then
                c:connect(b, b.InputChanged, function(e)
                    if h and b.Active and e.UserInputType == Enum.UserInputType.MouseMovement then
                        draw(e.Position.X < b.AbsolutePosition.X + b.AbsoluteSize.X / 2 and i - 0.5 or i)
                    end
                end)
            end
        end
        local lastWidth
        local function layout()
            local w = r.AbsoluteSize.X
            if w == lastWidth then
                return
            end
            lastWidth = w
            local target = touchOnly and 44 or math.max(24, glyphSize + 4)
            local columns = math.min(n, w > 0 and math.max(1, math.floor((w + 4) / (target + 4))) or n)
            local rows = math.ceil(n / columns)
            for i, b in ipairs(buttons) do
                local index = i - 1
                local x = index % columns
                local y = math.floor(index / columns)
                b.Position = UDim2.new(x / columns, 4 * x / columns, 0, y * (rowHeight + 4))
                b.Size = UDim2.new(1 / columns, -4 * (columns - 1) / columns, 0, rowHeight)
            end
            r.Size = UDim2.new(r.Size.X.Scale, r.Size.X.Offset, 0, rows * rowHeight + (rows - 1) * 4)
        end
        c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        local function norm(x)
            local num = tonumber(x)
            if not num or num ~= num or math.abs(num) == math.huge then
                return nil
            end
            local scale = half and 2 or 1
            return math.clamp(math.round(num * scale) / scale, 0, n)
        end
        h = state(c, r, o, norm(o.Value or 0) or 0, draw, norm)
        h.Buttons = buttons
        return h
    end
    function M.TagInput(c, p, o)
        local chipHeight = touchOnly and 44 or 30
        local stripHeight = chipHeight + 4
        local fieldHeight = touchOnly and 44 or 34
        local fieldY = stripHeight + 4
        local r = box(c, p, fieldY + fieldHeight + 2)
        local strip = c:create("ScrollingFrame", r, {
            Size = UDim2.new(1, 0, 0, stripHeight),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X,
        })
        c:list(strip, 4, true)
        local t = edit(c, r, at(0, fieldY, 1, fieldHeight))
        t.PlaceholderText = o.Placeholder or "Add tag"
        t.TextEditable = not o.Disabled
        local b = action(
            c,
            r,
            "Add",
            { Position = UDim2.new(1, -52, 0, fieldY), Size = UDim2.fromOffset(52, fieldHeight) }
        )
        local lastWidth
        local function layout()
            local w = r.AbsoluteSize.X
            if w == lastWidth then
                return
            end
            lastWidth = w
            local bw = w > 0 and math.min(touchOnly and 56 or 52, math.max(0, w - 36)) or 52
            b.Size = UDim2.fromOffset(bw, fieldHeight)
            b.Position = UDim2.new(1, -bw, 0, fieldY)
            t.Size = UDim2.new(1, -bw - 4, 0, fieldHeight)
        end
        c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        local h = handle(r)
        local tags = {}
        local rendered = {}
        local metrics = game:GetService("TextService")
        local function chipWidth(text)
            local ok, size = pcall(function()
                return metrics:GetTextSize(text, 12, Enum.Font.GothamMedium, Vector2.new(1000, 40))
            end)
            local width = ok and size.X or (utf8.len(text) or #text) * 7
            return math.clamp(math.ceil(width) + 18, 50, 240)
        end
        local function draw()
            for _, kid in ipairs(rendered) do
                kid:Destroy()
            end
            table.clear(rendered)
            for i, s in ipairs(tags) do
                local k = action(c, strip, "", {
                    Size = UDim2.fromOffset(chipWidth(s .. "  ×"), chipHeight),
                    LayoutOrder = i,
                    TextSize = 12,
                })
                title(c, k, s, {
                    Position = UDim2.fromOffset(8, 0),
                    Size = UDim2.new(1, -30, 1, 0),
                    TextSize = 12,
                    Active = false,
                })
                title(c, k, "×", {
                    Position = UDim2.new(1, -22, 0, 0),
                    Size = UDim2.fromOffset(14, chipHeight),
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    Active = false,
                })
                table.insert(rendered, k)
                click(c, k, k, function()
                    h:RemoveTag(s)
                end, o)
            end
        end
        function h:GetValue()
            return table.clone(tags)
        end
        function h:SetValue(v, silent)
            if type(v) ~= "table" then
                return
            end
            tags = {}
            for _, x in ipairs(v) do
                if type(x) == "string" and x ~= "" and not table.find(tags, x) then
                    table.insert(tags, x)
                end
            end
            draw()
            if not silent then
                c:emit(o.OnChanged, self:GetValue())
            end
        end
        function h:AddTag(s)
            s = tostring(s):match("^%s*(.-)%s*$")
            if s ~= "" and not table.find(tags, s) then
                table.insert(tags, s)
                draw()
                c:emit(o.OnChanged, self:GetValue())
            end
        end
        function h:RemoveTag(s)
            local i = table.find(tags, s)
            if i then
                table.remove(tags, i)
                draw()
                c:emit(o.OnChanged, self:GetValue())
            end
        end
        local function add()
            if o.Disabled then
                return
            end
            h:AddTag(t.Text)
            t.Text = ""
        end
        click(c, r, b, add, o)
        c:connect(r, t.FocusLost, function(enter)
            if enter and not o.Disabled then
                add()
            end
        end)
        h:SetValue(o.Value or {}, true)
        return h
    end
    function M.FormField(c, p, o)
        local hgt = o.Height or 36
        local r = box(c, p, hgt + 51)
        title(c, r, (o.Title or "Field") .. (o.Required and " *" or ""), at(0, 0, 1, 21))
        local host = box(c, r, hgt)
        host.Position = UDim2.fromOffset(0, 23)
        local note = title(c, r, o.Error or o.Description or "", at(0, hgt + 25, 1, 22))
        c:bind(note, "TextColor3", o.Error and "Danger" or "Muted")
        local h = handle(r)
        h.Content = host
        function h:SetError(err)
            note.Text = err or o.Description or ""
            c:bind(note, "TextColor3", err and "Danger" or "Muted")
        end
        return h
    end
    local function hsvRGB(h, s, v)
        h = h % 1
        s = math.clamp(s, 0, 1)
        v = math.clamp(v, 0, 1)
        if Color3.fromHSV then
            return Color3.fromHSV(h, s, v)
        end
        local x = h * 6
        local i = math.floor(x)
        local f = x - i
        local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
        local colors = { { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } }
        local rgb = colors[i + 1]
        return Color3.fromRGB(math.round(rgb[1] * 255), math.round(rgb[2] * 255), math.round(rgb[3] * 255))
    end
    local function rgbHSV(col)
        if col.ToHSV then
            return col:ToHSV()
        end
        local r, g, b = col.R, col.G, col.B
        local hi, lo = math.max(r, g, b), math.min(r, g, b)
        local d = hi - lo
        local h = 0
        if d > 0 then
            if hi == r then
                h = ((g - b) / d) % 6
            elseif hi == g then
                h = (b - r) / d + 2
            else
                h = (r - g) / d + 4
            end
            h = h / 6
        end
        return h, hi == 0 and 0 or d / hi, hi
    end
    function M.ColorPicker(c, p, o)
        local fieldHeight = touchOnly and 44 or 36
        local swatchHeight = touchOnly and 44 or 26
        local r = box(c, p, fieldHeight + 8)
        local sw = c:create("Frame", r, at(0, 0, 0.20, fieldHeight))
        sw.BorderSizePixel = 0
        c:radius(sw, RADIUS_INPUT)
        c:stroke(sw, "Border")
        local t = edit(c, r, at(0.22, 0, 0.78, fieldHeight))
        t.TextEditable = not o.Disabled
        local function norm(v)
            if typeof(v) == "Color3" then
                return v
            end
            if type(v) == "string" and v:match("^#?%x%x%x%x%x%x$") then
                return Color3.fromHex((v:gsub("#", "")))
            end
            return nil
        end
        local value = norm(o.Value) or Color3.fromRGB(37, 99, 235)
        local hue, sat, val = rgbHSV(value)
        local h = handle(r)
        h.Input = t
        local spectrum, hueRail, svMarker, hueMarker
        local swatchY = fieldHeight + 8
        local function paint()
            sw.BackgroundColor3 = value
            t.Text = "#" .. value:ToHex():upper()
            if spectrum then
                spectrum.BackgroundColor3 = hsvRGB(hue, 1, 1)
                svMarker.Position = UDim2.fromScale(sat, 1 - val)
                hueMarker.Position = UDim2.fromScale(hue, 0.5)
            end
        end
        function h:GetValue()
            return value
        end
        function h:GetHSV()
            return hue, sat, val
        end
        local function setColor(col, silent, preserveHSV)
            if not col then
                return false
            end
            local changed = col:ToHex() ~= value:ToHex()
            value = col
            if not preserveHSV then
                local nh, ns, nv = rgbHSV(col)
                if ns > 0 then
                    hue = nh
                end
                sat, val = ns, nv
            end
            paint()
            if changed and not silent then
                c:emit(o.OnChanged, value)
            end
            return changed
        end
        function h:SetValue(v, silent)
            return setColor(norm(v), silent, false)
        end
        function h:SetHSV(hh, ss, vv, silent)
            if
                type(hh) ~= "number"
                or type(ss) ~= "number"
                or type(vv) ~= "number"
                or hh ~= hh
                or ss ~= ss
                or vv ~= vv
                or math.abs(hh) == math.huge
                or math.abs(ss) == math.huge
                or math.abs(vv) == math.huge
            then
                return false
            end
            hue, sat, val = math.clamp(hh, 0, 1), math.clamp(ss, 0, 1), math.clamp(vv, 0, 1)
            return setColor(hsvRGB(hue, sat, val), silent, true)
        end
        c:connect(r, t.FocusLost, function()
            if not o.Disabled then
                h:SetValue(t.Text)
            end
            t.Text = "#" .. value:ToHex():upper()
        end)
        if o.Spectrum ~= false then
            local start = swatchY
            local planeHeight = touchOnly and 124 or 108
            local railHeight = touchOnly and 44 or 24
            spectrum = c:create("TextButton", r, {
                Name = "SaturationValue",
                Text = "",
                Position = UDim2.fromOffset(4, start),
                Size = UDim2.new(1, -8, 0, planeHeight),
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Active = not o.Disabled,
                Selectable = not o.Disabled,
            })
            c:radius(spectrum, RADIUS_INPUT)
            local white = c:create("Frame", spectrum, {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Active = false,
            })
            c:radius(white, RADIUS_INPUT)
            local black = c:create("Frame", spectrum, {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderSizePixel = 0,
                Active = false,
            })
            c:radius(black, RADIUS_INPUT)
            -- Fixed sequences are created once; pointer updates only the base hue and marker positions.
            if NumberSequence and NumberSequenceKeypoint then
                c:create("UIGradient", white, {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(1, 1),
                    }),
                })
                c:create("UIGradient", black, {
                    Rotation = 90,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    }),
                })
            else
                white.BackgroundTransparency = 0.65
                black.BackgroundTransparency = 0.65
            end
            svMarker = c:create("Frame", spectrum, {
                Name = "SVMarker",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 5,
            })
            c:radius(svMarker, 7)
            local svEdge = c:stroke(svMarker, "Text")
            svEdge.Thickness = 2
            local railY = start + planeHeight + 8
            hueRail = c:create("TextButton", r, {
                Name = "Hue",
                Text = "",
                Position = UDim2.fromOffset(4, railY),
                Size = UDim2.new(1, -8, 0, railHeight),
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                BorderSizePixel = 0,
                Active = not o.Disabled,
                Selectable = not o.Disabled,
            })
            local track = c:create("Frame", hueRail, {
                Position = UDim2.new(0, 0, 0.5, -6),
                Size = UDim2.new(1, 0, 0, 12),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Active = false,
            })
            c:radius(track, 6)
            if ColorSequence and ColorSequenceKeypoint then
                local keys = {}
                for i = 0, 6 do
                    keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, hsvRGB(i / 6, 1, 1))
                end
                c:create("UIGradient", track, { Color = ColorSequence.new(keys) })
            else
                track.BackgroundColor3 = hsvRGB(0, 1, 1)
            end
            hueMarker = c:create("Frame", hueRail, {
                Name = "HueMarker",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(14, 18),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 5,
            })
            c:radius(hueMarker, 4)
            c:stroke(hueMarker, "Border")
            swatchY = railY + railHeight + 8
            h.Spectrum = spectrum
            h.HueRail = hueRail
            local moveConn, endConn, lostConn, keyConn
            local scrolling, wasScrolling
            local function stopDrag()
                if moveConn then
                    moveConn:Disconnect()
                    moveConn = nil
                end
                if endConn then
                    endConn:Disconnect()
                    endConn = nil
                end
                if lostConn then
                    lostConn:Disconnect()
                    lostConn = nil
                end
                if scrolling then
                    if scrolling.Parent then
                        scrolling.ScrollingEnabled = wasScrolling
                    end
                    scrolling = nil
                end
            end
            local function stopKeys()
                if keyConn then
                    keyConn:Disconnect()
                    keyConn = nil
                end
            end
            local function bindTarget(target, isHue)
                local focusEdge = c:stroke(target, "Border")
                focusEdge.Transparency = 1
                c:connect(r, target.SelectionGained, function()
                    if o.Disabled then
                        return
                    end
                    focusEdge.Transparency = 0
                    c:bind(focusEdge, "Color", "Primary")
                    stopKeys()
                    keyConn = input.InputBegan:Connect(function(e)
                        local k = e.KeyCode
                        if k == Enum.KeyCode.Left or k == Enum.KeyCode.DPadLeft then
                            if isHue then
                                h:SetHSV(hue - 0.025, sat, val)
                            else
                                h:SetHSV(hue, sat - 0.025, val)
                            end
                        elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.DPadRight then
                            if isHue then
                                h:SetHSV(hue + 0.025, sat, val)
                            else
                                h:SetHSV(hue, sat + 0.025, val)
                            end
                        elseif not isHue and (k == Enum.KeyCode.Up or k == Enum.KeyCode.DPadUp) then
                            h:SetHSV(hue, sat, val + 0.025)
                        elseif not isHue and (k == Enum.KeyCode.Down or k == Enum.KeyCode.DPadDown) then
                            h:SetHSV(hue, sat, val - 0.025)
                        end
                    end)
                end)
                c:connect(r, target.SelectionLost, function()
                    focusEdge.Transparency = 1
                    stopKeys()
                end)
                local function seek(pos)
                    local x = math.clamp(
                        (pos.X - target.AbsolutePosition.X) / math.max(1, target.AbsoluteSize.X),
                        0,
                        1
                    )
                    if isHue then
                        h:SetHSV(x, sat, val)
                    else
                        local y = math.clamp(
                            (pos.Y - target.AbsolutePosition.Y) / math.max(1, target.AbsoluteSize.Y),
                            0,
                            1
                        )
                        h:SetHSV(hue, x, 1 - y)
                    end
                end
                c:connect(r, target.InputBegan, function(e)
                    local touch = e.UserInputType == Enum.UserInputType.Touch
                    if
                        o.Disabled
                        or not target.Active
                        or (not touch and e.UserInputType ~= Enum.UserInputType.MouseButton1)
                    then
                        return
                    end
                    stopDrag()
                    if touch then
                        local ancestor = r.Parent
                        while ancestor do
                            if ancestor:IsA("ScrollingFrame") then
                                scrolling = ancestor
                                wasScrolling = ancestor.ScrollingEnabled
                                ancestor.ScrollingEnabled = false
                                break
                            end
                            ancestor = ancestor.Parent
                        end
                    end
                    seek(e.Position)
                    moveConn = input.InputChanged:Connect(function(k)
                        if k == e or (not touch and k.UserInputType == Enum.UserInputType.MouseMovement) then
                            seek(k.Position)
                        end
                    end)
                    endConn = input.InputEnded:Connect(function(k)
                        if k == e or (not touch and k.UserInputType == Enum.UserInputType.MouseButton1) then
                            stopDrag()
                        end
                    end)
                    if input.WindowFocusReleased then
                        lostConn = input.WindowFocusReleased:Connect(stopDrag)
                    end
                end)
            end
            bindTarget(spectrum, false)
            bindTarget(hueRail, true)
            c:connect(r, r.Destroying, function()
                stopDrag()
                stopKeys()
            end)
        end
        local palette = o.Options or { "2563eb", "64748b", "8b5cf6", "10b981", "f59e0b", "ef4444" }
        local tiles = {}
        for _, v in ipairs(palette) do
            local col = norm(type(v) == "table" and v.Value or v)
            if col then
                local button = c:create(
                    "TextButton",
                    r,
                    { Name = "ColorSwatch", Text = "", BackgroundColor3 = col, BorderSizePixel = 0 }
                )
                c:radius(button, RADIUS_INPUT)
                local edge = c:stroke(button, "InputBorder")
                c:OnInteraction(button, function(mouse, focused, active, pressed)
                    -- Keep swatches truthful: the hue itself must not darken or tint.
                    button.BackgroundColor3 = col
                    c:bind(
                        edge,
                        "Color",
                        active and focused and "Primary"
                            or active and (mouse or pressed) and "Text"
                            or "InputBorder"
                    )
                    edge.Thickness = active and pressed and 2 or 1
                end, { PreserveBackground = true })
                click(c, r, button, function()
                    h:SetValue(col)
                end, o)
                table.insert(tiles, button)
            end
        end
        h.Swatches = tiles
        local lastWidth
        local function layout()
            local w = r.AbsoluteSize.X
            if w == lastWidth then
                return
            end
            lastWidth = w
            local cells = math.max(1, #tiles)
            local columns = math.min(
                cells,
                w > 0 and math.max(1, math.floor((w + 4) / ((touchOnly and 44 or 24) + 4))) or cells
            )
            local rows = math.ceil(#tiles / columns)
            for i, b in ipairs(tiles) do
                local index = i - 1
                local x = index % columns
                local y = math.floor(index / columns)
                b.Position = UDim2.new(x / columns, 4 * x / columns, 0, swatchY + y * (swatchHeight + 4))
                b.Size = UDim2.new(1 / columns, -4 * (columns - 1) / columns, 0, swatchHeight)
            end
            r.Size = UDim2.new(
                r.Size.X.Scale,
                r.Size.X.Offset,
                0,
                swatchY + rows * swatchHeight + math.max(0, rows - 1) * 4 + 6
            )
        end
        c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), layout)
        layout()
        paint()
        return h
    end
    -- Native searchable multi-select. Reuses the common popover portal so menus
    -- share collision handling, dismissal and lifetime; toggles never remount it.
    function M.MultiSelect(c, p, o)
        local a
        local entries, indexByValue = {}, {}
        local values = {}
        local queryText = ""
        local rows, shown = {}, {}
        local body, list, searchBox, summary, clearButton, empty
        local focusedIndex = 0
        local hadKeyboardFocus = false
        local maxSelected = type(o.MaxSelected) == "number" and math.max(0, math.floor(o.MaxSelected))
            or math.huge
        local gui = game:GetService("GuiService")
        local function loadOptions(options)
            entries = {}
            indexByValue = {}
            for _, raw in ipairs(options or {}) do
                local v, label, disabled = raw, tostring(raw), false
                if type(raw) == "table" then
                    v = raw.Value
                    if v == nil then
                        v = raw.Label or raw.Text
                    end
                    label = tostring(raw.Label or raw.Text or v)
                    disabled = raw.Disabled == true
                end
                if v ~= nil and indexByValue[v] == nil then
                    local item =
                        { Value = v, Label = label, SearchLabel = string.lower(label), Disabled = disabled }
                    table.insert(entries, item)
                    indexByValue[v] = item
                end
            end
        end
        loadOptions(o.Options or o.Items)
        local function normalize(raw)
            local result = {}
            if type(raw) ~= "table" then
                return result
            end
            for _, v in ipairs(raw) do
                local item = indexByValue[v]
                if item and not item.Disabled and #result < maxSelected and not table.find(result, v) then
                    table.insert(result, v)
                end
            end
            return result
        end
        values = normalize(o.Value)
        local function same(x, y)
            if #x ~= #y then
                return false
            end
            for i, v in ipairs(x) do
                if y[i] ~= v then
                    return false
                end
            end
            return true
        end
        local function paint()
            if not a then
                return
            end
            local count = #values
            local caption = count == 0 and (o.TriggerText or "Select options")
                or indexByValue[values[1]].Label
            if count >= 2 then
                caption = caption .. ", " .. indexByValue[values[2]].Label
            end
            if count > 2 then
                caption = caption .. " +" .. (count - 2)
            end
            a.Trigger.Text = caption
            if summary then
                summary.Text = tostring(#values)
                    .. " selected"
                    .. (maxSelected < math.huge and (" / " .. maxSelected) or "")
            end
            if clearButton then
                clearButton.Active = #values > 0 and not o.Disabled
                clearButton.Selectable = clearButton.Active
                clearButton.TextTransparency = clearButton.Active and 0 or 0.5
            end
            local selectedSet = {}
            for _, v in ipairs(values) do
                selectedSet[v] = true
            end
            for i, r in ipairs(rows) do
                local item = entries[i]
                local checked = selectedSet[item.Value] == true
                local enabled = not item.Disabled and not o.Disabled and (checked or #values < maxSelected)
                r.Button.Active = enabled
                r.Button.Selectable = enabled
                r.Label.TextTransparency = enabled and 0 or 0.42
                r.Check.Visible = checked
                c:bind(r.Box, "BackgroundColor3", checked and "Primary" or "Elevated")
                c:bind(r.BoxEdge, "Color", checked and "Primary" or "InputBorder")
            end
        end
        local visibleCount = 0
        local function filtered(reset, reuseMatches)
            local previous = shown[focusedIndex]
            table.clear(shown)
            if not list then
                visibleCount = 0
                return
            end
            local needle = not reuseMatches and string.lower(queryText) or nil
            visibleCount = 0
            for i, r in ipairs(rows) do
                local match = r.Button.Visible
                if needle then
                    match = string.find(entries[i].SearchLabel, needle, 1, true) ~= nil
                    if match ~= r.Button.Visible then
                        r.Button.Visible = match
                    end
                end
                if match then
                    visibleCount += 1
                    if r.Button.Active then
                        table.insert(shown, r.Button)
                    end
                end
            end
            if reset ~= false then
                list.CanvasPosition = Vector2.new(0, 0)
            end
            if empty then
                empty.Visible = visibleCount == 0
            end
            for i, b in ipairs(shown) do
                b.SelectionOrder = i
                b.NextSelectionUp = shown[i - 1] or searchBox or clearButton
                b.NextSelectionDown = shown[i + 1] or clearButton
            end
            focusedIndex = reset ~= false and 0 or (table.find(shown, previous) or 0)
        end
        local function updateValue(raw, silent)
            local nextValue = normalize(raw)
            if same(nextValue, values) then
                return false
            end
            values = nextValue
            paint()
            filtered(false, true)
            if not silent then
                c:emit(o.OnChanged, table.clone(values))
            end
            return true
        end
        local function toggleValue(v)
            local item = indexByValue[v]
            if not item or item.Disabled or o.Disabled then
                return false
            end
            local nextValue = table.clone(values)
            local i = table.find(nextValue, v)
            if i then
                table.remove(nextValue, i)
            elseif #nextValue < maxSelected then
                table.insert(nextValue, v)
            else
                return false
            end
            return updateValue(nextValue, false)
        end
        local function rebuild()
            if not list then
                return
            end
            for _, r in ipairs(rows) do
                r.Button:Destroy()
            end
            rows = {}
            local rowHeight = touchOnly and 44 or 32
            for i, item in ipairs(entries) do
                local b = action(
                    c,
                    list,
                    "",
                    { Name = "MultiOption", Size = UDim2.new(1, -4, 0, rowHeight), LayoutOrder = i }
                )
                b.BackgroundTransparency = 1
                b:SetAttribute("EtherealAppearance", "ghost")
                b:FindFirstChildOfClass("UIStroke").Transparency = 1
                local square = c:frame(b, {
                    Position = UDim2.fromOffset(8, (rowHeight - 16) / 2),
                    Size = UDim2.fromOffset(16, 16),
                    Active = false,
                }, "Elevated")
                c:radius(square, 4)
                local edge = c:stroke(square, "InputBorder")
                local mark = title(c, square, "✓", {
                    Size = UDim2.fromScale(1, 1),
                    TextSize = 12,
                    Font = Enum.Font.GothamMedium,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    Active = false,
                })
                c:bind(mark, "TextColor3", "PrimaryText")
                local label = title(c, b, item.Label, {
                    Position = UDim2.fromOffset(32, 0),
                    Size = UDim2.new(1, -40, 1, 0),
                    TextSize = 13,
                    Active = false,
                })
                rows[i] = { Button = b, Label = label, Check = mark, Box = square, BoxEdge = edge }
                c:connect(b, b.Activated, function()
                    if b.Active and b.Visible then
                        toggleValue(item.Value)
                    end
                end)
            end
            paint()
            filtered()
        end
        a = c:Popover(p, {
            Name = o.Name or "MultiSelect",
            Title = o.Title or "Select options",
            TriggerText = o.TriggerText or "Select options",
            TriggerWidth = o.TriggerWidth,
            FullWidth = o.FullWidth,
            Width = o.Width or 280,
            Height = o.Height or 330,
            MatchWidth = true,
            CancelText = "Done",
            Render = function(host)
                body = host
                rows = {}
                shown = {}
                focusedIndex = 0
                queryText = ""
                hadKeyboardFocus = false
                host.AutomaticCanvasSize = Enum.AutomaticSize.None
                host.CanvasSize = UDim2.new()
                host.ScrollingEnabled = false
                local top = 0
                if o.Searchable ~= false then
                    local y = touchOnly and 44 or 32
                    searchBox = edit(c, host, { Name = "MultiSearch", Size = UDim2.new(1, 0, 0, y) })
                    searchBox.PlaceholderText = o.Placeholder or "Search options…"
                    searchBox.Selectable = true
                    c:connect(host, searchBox:GetPropertyChangedSignal("Text"), function()
                        if queryText ~= searchBox.Text then
                            queryText = searchBox.Text
                            filtered()
                        end
                    end)
                    top = y + 8
                end
                local headerHeight = touchOnly and 44 or 30
                summary = c:text(host, "", {
                    Position = UDim2.fromOffset(0, top),
                    Size = UDim2.new(1, -70, 0, headerHeight),
                    TextSize = 12,
                }, "Muted")
                clearButton = action(c, host, "Clear", {
                    Name = "MultiClear",
                    Position = UDim2.new(1, -64, 0, top),
                    Size = UDim2.fromOffset(64, headerHeight),
                    TextSize = 12,
                })
                clearButton:SetAttribute("EtherealAppearance", "ghost")
                clearButton.BackgroundTransparency = 1
                clearButton:FindFirstChildOfClass("UIStroke").Transparency = 1
                if c.PressFeedback then
                    c:PressFeedback(clearButton)
                end
                c:connect(host, clearButton.Activated, function()
                    if clearButton.Active and not o.Disabled then
                        updateValue({}, false)
                    end
                end)
                top = top + headerHeight + 4
                list = c:create("ScrollingFrame", host, {
                    Name = "MultiOptions",
                    Position = UDim2.fromOffset(0, top),
                    Size = UDim2.new(1, 0, 1, -top),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    ScrollBarThickness = 3,
                })
                c:list(list, 4, false)
                empty = c:text(list, "No matching options", {
                    Size = UDim2.new(1, -8, 0, 32),
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    LayoutOrder = 100000,
                }, "Muted")
                rebuild()
                c:connect(host, input.InputBegan, function(e)
                    if not a:IsOpen() then
                        return
                    end
                    if e.KeyCode == Enum.KeyCode.Up then
                        a:MoveFocus(-1)
                    elseif e.KeyCode == Enum.KeyCode.Down then
                        a:MoveFocus(1)
                    elseif e.KeyCode == Enum.KeyCode.Return or e.KeyCode == Enum.KeyCode.KeypadEnter then
                        a:ActivateFocused()
                    end
                end)
            end,
            OnOpenChanged = function(opened)
                if not opened then
                    local selection = gui.SelectedObject
                    local wasInside = body and selection and selection:IsDescendantOf(body)
                    local restore = wasInside
                        or (hadKeyboardFocus and (selection == nil or selection.Parent == nil))
                    body, list, searchBox, summary, clearButton, empty = nil, nil, nil, nil, nil, nil
                    rows, shown = {}, {}
                    focusedIndex = 0
                    visibleCount = 0
                    if restore and a.Root.Parent then
                        gui.SelectedObject = a.Trigger
                    end
                    hadKeyboardFocus = false
                elseif gui.SelectedObject == a.Trigger then
                    a:MoveFocus(1)
                end
                c:emit(o.OnOpenChanged, opened)
            end,
        })
        local nativeOpen = a.Open
        function a:Open(...)
            if not o.Disabled then
                return nativeOpen(self, ...)
            end
        end
        function a:GetValue()
            return table.clone(values)
        end
        function a:SetValue(v, silent)
            if type(v) ~= "table" then
                return false
            end
            return updateValue(v, silent)
        end
        function a:ToggleValue(v)
            return toggleValue(v)
        end
        function a:Clear(silent)
            return updateValue({}, silent)
        end
        function a:SetOptions(options, silent)
            loadOptions(options)
            local old = values
            values = normalize(old)
            if list then
                rebuild()
            else
                paint()
            end
            if not silent and not same(old, values) then
                c:emit(o.OnChanged, table.clone(values))
            end
        end
        function a:SetQuery(text)
            local nextQuery = tostring(text or "")
            if queryText == nextQuery then
                return
            end
            queryText = nextQuery
            filtered()
            if searchBox and searchBox.Text ~= queryText then
                searchBox.Text = queryText
            end
        end
        function a:GetQuery()
            return queryText
        end
        function a:GetVisibleCount()
            return visibleCount
        end
        function a:MoveFocus(direction)
            if not a:IsOpen() or #shown == 0 then
                return false
            end
            local existing = table.find(shown, gui.SelectedObject)
            local current = existing or focusedIndex
            local change = direction < 0 and -1 or 1
            if current == 0 then
                focusedIndex = change > 0 and 1 or #shown
            else
                focusedIndex = (current - 1 + change) % #shown + 1
            end
            hadKeyboardFocus = true
            if searchBox and searchBox.IsFocused and searchBox:IsFocused() then
                searchBox:ReleaseFocus()
            end
            gui.SelectedObject = shown[focusedIndex]
            local target = shown[focusedIndex]
            local pos = target.AbsolutePosition.Y - list.AbsolutePosition.Y
            if pos < 0 then
                list.CanvasPosition = Vector2.new(0, math.max(0, list.CanvasPosition.Y + pos))
            elseif pos + target.AbsoluteSize.Y > list.AbsoluteSize.Y then
                list.CanvasPosition = Vector2.new(
                    0,
                    math.max(0, list.CanvasPosition.Y + pos + target.AbsoluteSize.Y - list.AbsoluteSize.Y)
                )
            end
            return true
        end
        function a:ActivateFocused()
            if not a:IsOpen() then
                return false
            end
            local selected = gui.SelectedObject or shown[focusedIndex]
            if selected == clearButton and clearButton.Active then
                return updateValue({}, false)
            end
            if
                body
                and selected
                and selected.Parent == body.Parent
                and selected:IsA("TextButton")
                and selected.Text == "Done"
            then
                self:Close()
                return true
            end
            for i, r in ipairs(rows) do
                if r.Button == selected and selected.Active and selected.Visible then
                    return toggleValue(entries[i].Value)
                end
            end
            return false
        end
        a.Trigger.Active = not o.Disabled
        a.Trigger.Selectable = not o.Disabled
        a.Trigger.TextTruncate = Enum.TextTruncate.AtEnd
        a.Trigger.TextXAlignment = Enum.TextXAlignment.Left
        c:pad(a.Trigger, 8)
        local pad = a.Trigger:FindFirstChildOfClass("UIPadding")
        pad.PaddingRight = UDim.new(0, 26)
        title(c, a.Trigger, "⌄", {
            Position = UDim2.new(1, 4, 0.5, -9),
            Size = UDim2.fromOffset(14, 18),
            Active = false,
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Center,
        })
        paint()
        if o.DefaultOpen and not o.Disabled then
            a:Open()
        end
        return a
    end
    return M

end)())

-- ===== Display =====
register((function()
    -- Native, event-driven display widgets. All user strings are plain text.
    local M = {}
    local function full(h)
        return UDim2.new(1, 0, 0, h)
    end
    local function holder(c, p, name, h, token)
        local r = c:frame(p, {
            Name = name,
            Size = full(h or 0),
            AutomaticSize = if h then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
            BackgroundTransparency = if token then 0 else 1,
        }, token or "Surface")
        if token and (not h or h >= 8) then
            c:radius(r, if h then 8 else 14)
        end
        return r
    end
    local function stack(c, r, g, pad)
        c:list(r, g or 8, false)
        if pad then
            c:pad(r, pad)
        end
    end
    local function label(c, p, s, token, size)
        return c:text(p, tostring(s or ""), {
            Size = full(math.ceil((size or 14) * 1.25)),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextSize = size or 14,
            BackgroundTransparency = 1,
        }, token or "Text")
    end
    local function button(c, p, s, fn)
        local b = c:button(
            p,
            tostring(s),
            { Size = full(32), TextSize = 12, Font = Enum.Font.GothamMedium, AutoButtonColor = false },
            "Surface"
        )
        c:bind(b, "TextColor3", "Text")
        c:radius(b, 8)
        c:stroke(b, "Border")
        c:connect(b, b.Activated, function(...)
            if b.Active then
                fn(...)
            end
        end)
        local stroke = b:FindFirstChildOfClass("UIStroke")
        c:OnInteraction(b, function(hovering, focused)
            c:bind(
                stroke,
                "Color",
                if b.Active and focused
                    then "Primary"
                    elseif b.Active and hovering then "InputBorder"
                    else "Border"
            )
            local appearance = b:GetAttribute("EtherealAppearance")
            if appearance == "ghost" or appearance == "primary" then
                stroke.Transparency = if b.Active and focused then 0 else 1
            end
        end)
        return b
    end
    local function compact(b)
        b.Size = UDim2.fromOffset(0, 32)
        b.AutomaticSize = Enum.AutomaticSize.X
    end
    -- Match the source's outline/ghost/primary surfaces without duplicating
    -- hover or focus listeners from the shared interaction state.
    local function actionStyle(c, b, style)
        b:SetAttribute("EtherealAppearance", style)
        local edge = b:FindFirstChildOfClass("UIStroke")
        if style == "ghost" then
            b.BackgroundTransparency = 1
            edge.Transparency = 1
        elseif style == "primary" then
            c:bind(b, "BackgroundColor3", "Primary")
            c:bind(b, "TextColor3", "PrimaryText")
            edge.Transparency = 1
        else
            edge.Transparency = 0
        end
        return b
    end
    local function fitAction(c, b, parent)
        local ok, width = pcall(function()
            return game:GetService("TextService")
                :GetTextSize(b.Text, b.TextSize, Enum.Font.GothamMedium, Vector2.new(10000, 32)).X
        end)
        local ideal = math.max(
            52,
            math.ceil(
                (if ok and type(width) == "number" then width else (utf8.len(b.Text) or #b.Text) * 7) + 28
            )
        )
        local last
        local function fit()
            local available = parent.AbsoluteSize.X
            local inset = parent:FindFirstChildOfClass("UIPadding")
            if inset and available > 0 then
                available = math.max(
                    1,
                    available * (1 - inset.PaddingLeft.Scale - inset.PaddingRight.Scale)
                        - inset.PaddingLeft.Offset
                        - inset.PaddingRight.Offset
                )
            end
            local target = math.max(1, math.min(ideal, if available > 0 then available else ideal))
            if last ~= target then
                last = target
                b.Size = UDim2.fromOffset(target, 32)
            end
        end
        fit()
        c:connect(b, parent:GetPropertyChangedSignal("AbsoluteSize"), fit)
    end
    local function handle(r)
        return {
            Root = r,
            Destroy = function()
                r:Destroy()
            end,
        }
    end
    local function title(x)
        if type(x) == "table" then
            return tostring(x.Label or x.Title or x.Name or "")
        end
        return tostring(x or "")
    end
    local function body(c, r, x)
        if type(x) == "function" then
            x(r)
        elseif typeof(x) == "Instance" then
            x.Parent = r
        elseif x ~= nil then
            label(c, r, x, "Muted")
        end
    end
    local function emit(c, f, ...)
        if f then
            c:emit(f, ...)
        end
    end
    local function items(o)
        return o.Items or {}
    end
    local function panel(c, p, o, name)
        local r = holder(c, p, name, nil, "Surface")
        stack(c, r, 12)
        -- Measure the actual card width, not viewport size. Respect an explicit
        -- caller override; otherwise only write padding when crossing the breakpoint.
        local fixed = type(o.Padding) == "number" and math.max(0, o.Padding) or nil
        local inset = c:pad(r, fixed or 14)
        if not fixed then
            local applied = 14
            local function fit()
                local width = r.AbsoluteSize.X
                local target = if width >= 360 then 20 else 14
                if target == applied then
                    return
                end
                applied = target
                local v = UDim.new(0, target)
                inset.PaddingTop = v
                inset.PaddingBottom = v
                inset.PaddingLeft = v
                inset.PaddingRight = v
            end
            fit()
            c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), fit)
        end
        c:stroke(r, "Border")
        local h = handle(r)
        local header = holder(c, r, "Header")
        header.LayoutOrder = 1
        stack(c, header, 4)
        if o.Eyebrow or o.Kicker then
            local k = label(c, header, string.upper(o.Eyebrow or o.Kicker), "Primary", 10)
            c:font(k, Enum.Font.GothamMedium)
        end
        h.Title = label(
            c,
            header,
            (o.Icon and tostring(o.Icon) .. "  " or "") .. (o.Title or o.Label or name),
            "Text",
            14
        )
        h.Title.Size = full(20)
        c:font(h.Title, "SemiBold")
        if o.Description or o.Text then
            h.Description = label(c, header, o.Description or o.Text, "Muted", 12)
            h.Description.Size = full(16)
        end
        h.Header = header
        if o.Separated ~= false then
            local rule = holder(c, r, "HeaderRule", 1, "Border")
            rule.LayoutOrder = 2
        end
        return h
    end
    function M.Card(c, p, o)
        local h = panel(c, p, o, "Card")
        h.Body = holder(c, h.Root, "Body")
        h.Body.LayoutOrder = 3
        stack(c, h.Body, 8)
        body(c, h.Body, o.Content)
        if o.Footer or o.Action then
            local line = holder(c, h.Root, "FooterRule", 1, "Border")
            line.LayoutOrder = 4
            local foot = holder(c, h.Root, "Footer")
            foot.LayoutOrder = 5
            stack(c, foot, 8)
            h.Footer = foot
            body(c, foot, o.Footer)
            if o.Action then
                local b = button(c, foot, o.Action, function()
                    emit(c, o.OnAction)
                end)
                b.Name = "FooterAction"
                local pad = c:pad(b, 0)
                pad.PaddingLeft = UDim.new(0, 14)
                pad.PaddingRight = UDim.new(0, 14)
                b.TextTruncate = Enum.TextTruncate.AtEnd
                actionStyle(c, b, "primary")
                c:PressFeedback(b)
                fitAction(c, b, foot)
            end
        end
        return h
    end
    local variants = {
        info = "Primary",
        success = "Success",
        warning = "Warning",
        danger = "Danger",
        error = "Danger",
        default = "Muted",
    }
    local glyphs = { info = "i", success = "✓", warning = "!", danger = "!", error = "!", default = "·" }
    function M.Alert(c, p, o)
        local r = holder(c, p, "Alert", nil, "Surface")
        stack(c, r, 4, 16)
        c:stroke(r, "Border")
        local variant = string.lower(o.Variant or "info")
        local tone = variants[variant] or "Primary"
        local h = handle(r)
        local header = holder(c, r, "Header", 26)
        header.LayoutOrder = 1
        local icon = c:text(header, glyphs[variant] or "i", {
            Size = UDim2.fromOffset(24, 24),
            TextSize = 14,
            Font = Enum.Font.GothamBold,
            BackgroundTransparency = 0.86,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, tone)
        c:bind(icon, "BackgroundColor3", tone)
        c:radius(icon, 12)
        h.Title = c:text(header, o.Title or "Alert", {
            Size = UDim2.new(1, -(o.Dismissible and 64 or 34), 1, 0),
            Position = UDim2.fromOffset(34, 0),
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
        }, "Text")
        c:font(h.Title, "SemiBold")
        if o.Dismissible then
            local b = button(c, header, "", function()
                h.Root.Visible = false
                emit(c, o.OnDismiss)
            end)
            b.Name = "DismissButton"
            b.Size = UDim2.fromOffset(24, 24)
            b.Position = UDim2.new(1, -24, 0, 0)
            actionStyle(c, b, "ghost")
            c:_icon(b, "close", UDim2.new(0.5, -8, 0.5, -8), "Muted")
            c:PressFeedback(b)
        end
        if o.Description or o.Text then
            local d = label(c, r, o.Description or o.Text, "Muted", 12)
            d.LayoutOrder = 2
            local pd = c:pad(d, 0)
            pd.PaddingLeft = UDim.new(0, 34)
            h.Description = d
        end
        return h
    end
    function M.Announcement(c, p, o)
        local h = M.Alert(c, p, o)
        h.Root.Name = "Announcement"
        if o.Action then
            local b = button(c, h.Root, o.Action, function()
                emit(c, o.OnAction)
            end)
            b.LayoutOrder = 3
            actionStyle(c, b, "ghost")
            c:bind(b, "TextColor3", "Primary")
            c:PressFeedback(b)
        end
        return h
    end
    function M.EmptyState(c, p, o)
        local r = holder(c, p, "EmptyState", nil, "Surface")
        stack(c, r, 8, 20)
        c:stroke(r, "Border")
        local h = handle(r)
        local emblem = holder(c, r, "Emblem", 46)
        local icon = c:text(emblem, o.Icon or "◇", {
            Position = UDim2.new(0.5, -23, 0, 0),
            Size = UDim2.fromOffset(46, 46),
            TextSize = 26,
            BackgroundTransparency = 0,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, "Muted")
        c:bind(icon, "BackgroundColor3", "Elevated")
        c:radius(icon, 16)
        c:stroke(icon, "Border")
        h.Title = label(c, r, o.Title or "Nothing here yet", "Text", 16)
        c:font(h.Title, "SemiBold")
        h.Title.TextXAlignment = Enum.TextXAlignment.Center
        if o.Description then
            h.Description = label(c, r, o.Description, "Muted", 13)
            h.Description.TextXAlignment = Enum.TextXAlignment.Center
        end
        if o.Action then
            local b = button(c, r, o.Action, function()
                emit(c, o.OnAction)
            end)
            actionStyle(c, b, "primary")
            c:PressFeedback(b)
            fitAction(c, b, r)
            local layout = r:FindFirstChildOfClass("UIListLayout")
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        end
        return h
    end
    local tones = {
        default = "Muted",
        neutral = "Muted",
        secondary = "Text",
        blue = "Primary",
        primary = "Primary",
        emerald = "Success",
        amber = "Warning",
        rose = "Danger",
        muted = "Muted",
    }
    local function pill(c, p, o, name)
        local chip = name == "Chip"
        local badge = name == "Badge"
        local kbd = name == "Kbd"
        local height = if kbd then (({ xs = 20, sm = 24, md = 28 })[o.Size] or 20) else 20
        local gap = if kbd then 4 else 6
        local r = holder(c, p, name, height + 4)
        if o.Inline then
            r.Size = UDim2.fromOffset(0, height + 4)
            r.AutomaticSize = Enum.AutomaticSize.X
        end
        local accessoryWidth = (if o.Dot then 6 + gap else 0)
            + (if chip and o.OnRemove and o.Disabled ~= true then 16 + gap else 0)
        local fixedWidth = type(o.Width) == "number" and math.max(24 + accessoryWidth, o.Width) or nil
        if o.Inline and fixedWidth then
            r.Size = UDim2.fromOffset(fixedWidth, height + 4)
            r.AutomaticSize = Enum.AutomaticSize.None
        end
        local shell = c:frame(r, {
            Position = UDim2.fromOffset(0, 2),
            Size = UDim2.fromOffset(fixedWidth or 0, height),
            AutomaticSize = if fixedWidth then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
        }, "Elevated")
        c:radius(shell, if chip then height / 2 else 6)
        local stroke = c:stroke(shell, "Border")
        local layout = c:list(shell, gap, true)
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        local padx = if chip
            then 10
            elseif badge then 8
            elseif height == 20 then 4
            elseif height == 28 then 8
            else 6
        local pad = c:pad(shell, 0)
        pad.PaddingLeft = UDim.new(0, padx)
        pad.PaddingRight = UDim.new(0, padx)
        local variant = string.lower(tostring(o.Variant or "default"))
        local tone = tones[variant] or "Muted"
        local dot
        if o.Dot then
            dot = c:frame(shell, { LayoutOrder = 1, Size = UDim2.fromOffset(6, 6) }, tone)
            c:radius(dot, 3)
        end
        local t = c:text(shell, o.Text or o.Label or name, {
            LayoutOrder = 2,
            Size = if fixedWidth then UDim2.new(1, -accessoryWidth, 1, 0) else UDim2.fromOffset(0, height),
            AutomaticSize = if fixedWidth then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
            TextSize = if kbd then 11 else 12,
            TextTruncate = if fixedWidth then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None,
            BackgroundTransparency = 1,
        }, tone)
        local h = handle(r)
        h.Label = t
        local active = o.Active == true
        local function repaint()
            local bg, fg, edge, bt, et, dotTone = "Secondary", "SecondaryText", "Border", 0, 0.2, "Muted"
            if chip then
                if active then
                    bg, fg, edge, bt, et, dotTone = "Primary", "Primary", "Primary", 0.9, 0.7, "Primary"
                elseif variant ~= "default" and variant ~= "neutral" and tone ~= "Muted" then
                    bg, fg, edge, bt, et, dotTone = tone, tone, tone, 0.9, 0.75, tone
                else
                    bg, fg, edge, bt, et, dotTone = "Background", "Text", "Border", 0, 0, "Muted"
                end
            elseif kbd and variant == "solid" then
                bg, fg, edge, bt, et, dotTone = "Text", "Background", "Text", 0, 1, "Background"
            elseif active or variant == "primary" then
                bg, fg, edge, bt, et, dotTone = "Primary", "PrimaryText", "Primary", 0, 1, "PrimaryText"
            elseif kbd and variant == "default" then
                bg, fg, edge, bt, et, dotTone = "Secondary", "Text", "InputBorder", 0, 0.2, "Muted"
            elseif variant == "muted" or variant == "mono" then
                bg, fg, edge, bt, et, dotTone =
                    "Secondary",
                    "Muted",
                    "Border",
                    0,
                    if variant == "muted" then 1 else 0,
                    if variant == "mono" then "Primary" else "Muted"
            elseif variant == "outline" then
                bg, fg, edge, bt, et, dotTone = "Background", "Text", "Border", 1, 0, "Muted"
            elseif variant == "glow" then
                bg, fg, edge, bt, et, dotTone = "Primary", "Primary", "Primary", 0.85, 0.7, "Primary"
            elseif tone ~= "Muted" and variant ~= "secondary" then
                bg, fg, edge, bt, et, dotTone = tone, tone, tone, 0.9, 0.75, tone
            end
            c:bind(shell, "BackgroundColor3", bg)
            shell.BackgroundTransparency = bt
            c:bind(t, "TextColor3", fg)
            c:bind(stroke, "Color", edge)
            stroke.Transparency = et
            if dot then
                c:bind(dot, "BackgroundColor3", dotTone)
            end
            t.TextSize = if kbd then (if height == 20 then 10 else 12) elseif variant == "mono" then 11 else 12
            c:font(t, if variant == "mono" or kbd then Enum.Font.Code else "Medium")
        end
        function h:SetText(v)
            t.Text = tostring(v)
        end
        function h:SetVariant(v)
            variant = string.lower(tostring(v or "default"))
            tone = tones[variant] or "Muted"
            repaint()
        end
        function h:SetActive(v)
            active = not not v
            repaint()
        end
        function h:GetActive()
            return active
        end
        if chip then
            if o.Disabled ~= true then
                local target = c:button(t, "", {
                    Name = "ChipToggle",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    NoHover = true,
                }, "Elevated")
                h.Trigger = target
                c:connect(target, target.Activated, function()
                    h:SetActive(not active)
                    emit(c, o.OnChange, active)
                    emit(c, o.OnClick, active)
                end)
                c:connect(target, target.SelectionGained, function()
                    c:bind(stroke, "Color", "Primary")
                    stroke.Transparency = 0
                end)
                c:connect(target, target.SelectionLost, repaint)
            end
            if o.OnRemove and o.Disabled ~= true then
                local close = button(c, shell, "", function()
                    r.Visible = false
                    emit(c, o.OnRemove)
                end)
                h.RemoveButton = close
                close.LayoutOrder = 3
                close.Size = UDim2.fromOffset(16, 16)
                actionStyle(c, close, "ghost")
                c:_icon(close, "close", UDim2.fromOffset(0, 0), "Muted")
            end
        end
        repaint()
        return h
    end
    function M.Badge(c, p, o)
        return pill(c, p, o, "Badge")
    end
    function M.Kbd(c, p, o)
        return pill(c, p, o, "Kbd")
    end
    function M.Chip(c, p, o)
        return pill(c, p, o, "Chip")
    end
    local sizes = { xs = 20, sm = 24, default = 32, lg = 36, xl = 48 }
    local statusTokens = { online = "Success", busy = "Danger", away = "Warning", offline = "Muted" }
    local function avatar(c, p, o)
        local sz =
            math.clamp(if type(o.Size) == "number" then o.Size else sizes[o.Size or "default"] or 32, 16, 160)
        local r = c:frame(p, { Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1 }, "Surface")
        local initials = o.Initials or o.Fallback
        if not initials then
            initials = ""
            for w in string.gmatch(o.Name or "?", "%S+") do
                initials ..= string.upper(string.sub(w, 1, 1))
                if #initials >= 2 then
                    break
                end
            end
        end
        local t = c:text(r, initials, {
            Size = UDim2.fromScale(1, 1),
            TextSize = math.floor(sz * 0.36),
            BackgroundTransparency = 0,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, "Text")
        c:radius(t, sz)
        local tint = tones[string.lower(o.Tint or "neutral")] or "Muted"
        c:bind(t, "BackgroundColor3", "Elevated")
        c:bind(t, "TextColor3", tint)
        if o.Image then
            local i = c:create("ImageLabel", t, {
                BackgroundTransparency = 1,
                Image = o.Image,
                Size = UDim2.fromScale(1, 1),
                ScaleType = Enum.ScaleType.Crop,
            })
            c:radius(i, sz)
        end
        local status = c:frame(r, {
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.fromScale(1, 1),
            Size = UDim2.fromOffset(math.max(7, sz * 0.28), math.max(7, sz * 0.28)),
            Visible = false,
            ZIndex = 3,
        }, "Success")
        c:radius(status, sz)
        c:stroke(status, "Surface").Thickness = 2
        local h = handle(r)
        function h:SetStatus(v)
            local token = statusTokens[string.lower(v or "none")]
            status.Visible = token ~= nil
            if token then
                c:bind(status, "BackgroundColor3", token)
            end
        end
        h:SetStatus(o.Status)
        return h, sz
    end
    function M.Avatar(c, p, o)
        local r = holder(
            c,
            p,
            "Avatar",
            math.clamp(if type(o.Size) == "number" then o.Size else sizes[o.Size or "default"] or 32, 16, 160)
        )
        local h = handle(r)
        local group = o.Items
        if group then
            local max = math.clamp(o.Max or 4, 1, 30)
            local count = math.min(max, #group)
            local offset, extent, maxSize = 0, 0, r.Size.Y.Offset
            local track = c:create("ScrollingFrame", r, {
                Name = "AvatarTrack",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.new(),
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollBarThickness = 2,
                ClipsDescendants = true,
            })
            c:bind(track, "ScrollBarImageColor3", "Border")
            local function put(v)
                local child, sz = avatar(c, track, v)
                child.Root.Position = UDim2.fromOffset(offset, 0)
                extent = offset + sz
                maxSize = math.max(maxSize, sz)
                offset += sz * 0.76
            end
            for i = 1, count do
                local v = table.clone(group[i])
                v.Size = v.Size or o.Size
                put(v)
            end
            if #group > count then
                put({ Initials = "+" .. (#group - count), Size = o.Size })
            end
            r.Size = full(maxSize + 2)
            track.CanvasSize = UDim2.fromOffset(math.ceil(extent), 0)
            h.Track = track
        else
            local child = avatar(c, r, o)
            h.SetStatus = function(_, v)
                child:SetStatus(v)
            end
        end
        return h
    end
    function M.Breadcrumb(c, p, o)
        local a = items(o)
        local r = holder(c, p, "Breadcrumb", 32)
        local h = handle(r)
        local strip = c:create("ScrollingFrame", r, {
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        })
        c:bind(strip, "ScrollBarImageColor3", "Border")
        c:list(strip, 6, true)
        local selected = math.clamp(math.floor(o.DefaultIndex or #a), 1, math.max(1, #a))
        local buttons = {}
        h.Buttons = buttons
        local function disabled(i)
            return type(a[i]) == "table" and a[i].Disabled == true
        end
        local function paint()
            for i, b in ipairs(buttons) do
                c:bind(b, "TextColor3", if i == selected then "Text" else "Muted")
                b.TextTransparency = if disabled(i) then 0.4 else 0
            end
        end
        function h:GetIndex()
            return selected
        end
        function h:SetIndex(i)
            if i < 1 or i > #a or disabled(i) then
                return
            end
            selected = i
            paint()
            emit(c, o.OnChange, i, a[i])
        end
        for i, v in ipairs(a) do
            local b = button(c, strip, title(v), function()
                h:SetIndex(i)
            end)
            buttons[i] = b
            compact(b)
            actionStyle(c, b, "ghost")
            local inset = c:pad(b, 0)
            inset.PaddingLeft = UDim.new(0, 6)
            inset.PaddingRight = UDim.new(0, 6)
            b.LayoutOrder = i * 2
            b.Active = not disabled(i)
            b.Selectable = b.Active
            b:FindFirstChildOfClass("UIStroke").Transparency = 1
            if i < #a then
                local separator = c:frame(strip, {
                    Name = "BreadcrumbSeparator",
                    LayoutOrder = i * 2 + 1,
                    Size = UDim2.fromOffset(12, 32),
                    BackgroundTransparency = 1,
                })
                c:_icon(separator, "chevron-right", UDim2.fromOffset(-2, 8), "Muted")
            end
        end
        paint()
        return h
    end
    function M.CopyButton(c, p, o)
        local r = holder(c, p, "CopyButton")
        stack(c, r)
        local h = handle(r)
        local field
        local b = button(c, r, o.Label or "Select to copy", function()
            field.Visible = true
            field:CaptureFocus()
            field.CursorPosition = (utf8.len(field.Text) or #field.Text) + 1
            field.SelectionStart = 1
            emit(c, o.OnSelect, field.Text)
        end)
        field = c:create("TextBox", r, {
            Size = full(38),
            Visible = false,
            Text = o.Text or "",
            ClearTextOnFocus = false,
            TextEditable = false,
            TextSize = 14,
            TextWrapped = false,
        })
        c:bind(field, "TextColor3", "Text")
        c:bind(field, "BackgroundColor3", "Elevated")
        c:PressFeedback(b)
        c:radius(field, 10)
        c:stroke(field, "Border")
        c:pad(field, 8)
        h.Field = field
        h.Button = b
        function h:SetText(v)
            field.Text = tostring(v)
        end
        return h
    end
    function M.AspectRatio(c, p, o)
        local ratio = math.max(0.01, o.Ratio or 16 / 9)
        local r = holder(c, p, "AspectRatio", 1, "Surface")
        local limit = c:create("UIAspectRatioConstraint", r, {
            AspectRatio = ratio,
            DominantAxis = Enum.DominantAxis.Width,
            AspectType = Enum.AspectType.ScaleWithParentSize,
        })
        local h = handle(r)
        h.Body = r
        body(c, r, o.Content)
        function h:SetRatio(v)
            limit.AspectRatio = math.max(0.01, v)
        end
        return h
    end
    function M.Collapsible(c, p, o)
        local r = holder(c, p, "Collapsible")
        stack(c, r, 4)
        local h = handle(r)
        local open = not not o.Open
        local made = false
        local b = button(c, r, o.Title or o.Label or "Details", function()
            h:SetOpen(not open)
        end)
        b.TextXAlignment = Enum.TextXAlignment.Left
        actionStyle(c, b, "ghost")
        c:PressFeedback(b)
        b.Active = not o.Disabled
        b.Selectable = b.Active
        b.TextTransparency = if b.Active then 0 else 0.45
        h.Trigger = b
        local pad = c:pad(b, 0)
        pad.PaddingLeft = UDim.new(0, 8)
        pad.PaddingRight = UDim.new(0, 28)
        local icon = c:_icon(b, "chevron-right", UDim2.new(1, -18, 0.5, -8), "Muted")
        local inner = holder(c, r, "Body")
        stack(c, inner, 4, 8)
        h.Body = inner
        holder(c, r, "Divider", 1, "Border")
        local function render(animate)
            inner.Visible = open
            if open and not made then
                made = true
                body(c, inner, o.Content or o.Text)
            end
            local rotation = if open then 90 else 0
            if animate and c.Tween then
                c:Tween(icon, { Rotation = rotation }, 0.15)
            else
                icon.Rotation = rotation
            end
        end
        function h:SetOpen(v)
            v = not not v
            if v == open or o.Disabled then
                return
            end
            open = v
            render(true)
            emit(c, o.OnChange, v)
        end
        function h:IsOpen()
            return open
        end
        render(false)
        return h
    end
    function M.Accordion(c, p, o)
        local r = holder(c, p, "Accordion")
        stack(c, r)
        local h = handle(r)
        h.Sections = {}
        for i, v in ipairs(items(o)) do
            local spec = if type(v) == "table" then v else { Title = v }
            h.Sections[i] = M.Collapsible(c, r, {
                Title = title(v),
                Content = spec.Content or spec.Description,
                Open = o.DefaultIndex == i,
                Disabled = spec.Disabled,
                OnChange = function(open)
                    if open and not o.Multiple then
                        for j, s in ipairs(h.Sections) do
                            if j ~= i then
                                s:SetOpen(false)
                            end
                        end
                    end
                    emit(c, o.OnChange, i, open)
                end,
            })
        end
        return h
    end
    function M.Divider(c, p, o)
        local r = holder(c, p, "Divider", math.max(1, o.Thickness or 1), "Border")
        return handle(r)
    end
    local function nav(c, p, o, mode)
        local a = items(o)
        local count = if mode == "Pagination" then math.max(1, math.floor(o.Pages or 1)) else #a
        local r = holder(c, p, mode)
        stack(c, r, 8)
        local h = handle(r)
        local style = string.lower(o.Variant or o.Style or "segmented")
        if style == "pills" then
            style = "pill"
        end
        local isTabs = mode == "Tabs"
        local navHeight = if isTabs then 36 else 40
        local tabHeight = if isTabs then 28 else 32
        local gap = if isTabs and style == "underline" then 24 elseif isTabs and style == "pill" then 6 else 4
        local bar = holder(
            c,
            r,
            "Navigation",
            navHeight,
            if isTabs and style == "segmented" then "Secondary" else nil
        )
        if isTabs and style == "segmented" then
            c:radius(bar, 8)
            c:stroke(bar, "Border")
        end
        local crowded = (mode == "Tabs" or mode == "Stepper") and o.Scrollable ~= false
        local scrollFrame
        if crowded then
            local sc = c:create("ScrollingFrame", bar, {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.X,
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollBarThickness = 2,
            })
            c:bind(sc, "ScrollBarImageColor3", "Border")
            bar = sc
            scrollFrame = sc
        end
        h.Navigation = bar
        c:list(bar, gap, true)
        local inset = c:pad(bar, 0)
        inset.PaddingLeft = UDim.new(0, 4)
        inset.PaddingRight = UDim.new(0, 4)
        inset.PaddingTop = UDim.new(0, 4)
        inset.PaddingBottom = UDim.new(0, 4)
        local page = holder(c, r, "Page")
        stack(c, page)
        h.Body = page
        local index = math.clamp(o.DefaultIndex or o.Page or 1, 1, math.max(count, 1))
        local cache = {}
        local btns = {}
        local marks = {}
        local center
        local left, right, leftIcon, rightIcon
        local dots = {}
        if mode == "Carousel" then
            page.LayoutOrder = -1
        end
        local function disabled(i)
            return type(a[i]) == "table" and a[i].Disabled
        end
        if disabled(index) then
            for i = 1, count do
                if not disabled(i) then
                    index = i
                    break
                end
            end
        end
        local function paint(b, isActive)
            if isTabs then
                local state = c._hoverStates[b]
                local hovering = state and state.mouse and b.Active
                local focused = state and state.focus and b.Active
                local pill = style == "pill"
                local segmented = style == "segmented"
                c:bind(
                    b,
                    "BackgroundColor3",
                    if pill and isActive
                        then "Primary"
                        elseif segmented and isActive then "Background"
                        elseif pill and hovering then "Accent"
                        else "Surface"
                )
                c:bind(
                    b,
                    "TextColor3",
                    if pill and isActive
                        then "Primary"
                        elseif isActive or hovering or focused then "Text"
                        else "Muted"
                )
                b.BackgroundTransparency = if pill and isActive
                    then 0.9
                    elseif segmented and isActive or pill and hovering then 0
                    else 1
                local st = b:FindFirstChildOfClass("UIStroke")
                st.Transparency = if focused
                    then 0
                    elseif pill and isActive then 0.8
                    elseif segmented and isActive then 0.55
                    else 1
                c:bind(st, "Color", if focused or pill and isActive then "Primary" else "Border")
                return
            end
            c:bind(
                b,
                "BackgroundColor3",
                if isActive and style == "pill" then "Primary" elseif isActive then "Surface" else "Elevated"
            )
            c:bind(
                b,
                "TextColor3",
                if isActive and style == "pill" then "PrimaryText" elseif isActive then "Text" else "Muted"
            )
            b.BackgroundTransparency = if style == "underline" or not isActive then 1 else 0
            local st = b:FindFirstChildOfClass("UIStroke")
            local focused = c._hoverStates[b] and c._hoverStates[b].focus
            st.Transparency = if focused then 0 elseif isActive and style == "segmented" then 0.55 else 1
            c:bind(st, "Color", if focused then "Primary" else "Border")
        end
        local function render()
            if center then
                center.Text = if count > 0 then string.format("%d / %d", index, count) else "0 / 0"
            end
            if left then
                left.Active = count > 1 and (o.Loop == true or index > 1)
                left.Selectable = left.Active
                c:_paintIcon(leftIcon, if left.Active then "Text" else "Subtle")
            end
            if right then
                right.Active = count > 1 and (o.Loop == true or index < count)
                right.Selectable = right.Active
                c:_paintIcon(rightIcon, if right.Active then "Text" else "Subtle")
            end
            for i, b in ipairs(btns) do
                local selected = i == index
                paint(b, selected)
                if mode == "Stepper" then
                    local completed = i < index
                    b.Text = (if completed then "✓ " else tostring(i) .. ". ") .. title(a[i])
                    c:bind(
                        b,
                        "TextColor3",
                        if completed then "Success" elseif selected then "Primary" else "Muted"
                    )
                end
                if marks[i] then
                    marks[i].Visible = selected
                end
                local available = not disabled(i)
                    and (mode ~= "Stepper" or o.Linear ~= true or i <= index + 1)
                b.TextTransparency = if available then 0 else 0.45
                b.Selectable = available
                b.Active = available
            end
            for i, d in ipairs(dots) do
                c:bind(d, "BackgroundColor3", if i == index then "Primary" else "Border")
            end
            for i, v in pairs(cache) do
                v.Visible = i == index
            end
            if a[index] and not cache[index] then
                local frame = holder(c, page, "Page" .. index)
                stack(c, frame)
                cache[index] = frame
                local x = a[index]
                body(c, frame, if type(x) == "table" then x.Content or x.Description else x)
            end
        end
        local function reveal(i)
            local selected = btns[i]
            if not scrollFrame or not selected or scrollFrame.AbsoluteSize.X <= 0 then
                return
            end
            local old = scrollFrame.CanvasPosition
            local x = selected.AbsolutePosition.X - scrollFrame.AbsolutePosition.X + old.X
            local width = selected.AbsoluteSize.X
            local target = old.X
            if x < old.X then
                target = x
            elseif x + width > old.X + scrollFrame.AbsoluteSize.X then
                target = x + width - scrollFrame.AbsoluteSize.X
            end
            if target ~= old.X then
                scrollFrame.CanvasPosition = Vector2.new(math.max(0, target), old.Y)
            end
        end
        function h:SetPage(i)
            if count == 0 then
                return
            end
            i = math.clamp(math.floor(i), 1, count)
            if not disabled(i) and (mode ~= "Stepper" or o.Linear ~= true or i <= index + 1) then
                if index ~= i then
                    index = i
                    render()
                    emit(c, o.OnChange, i, a[i])
                end
                reveal(i)
            end
        end
        function h:GetPage()
            return index
        end
        h.Select = h.SetPage
        function h:Previous()
            h:SetPage(if o.Loop and index == 1 then count else index - 1)
        end
        function h:Next()
            h:SetPage(if o.Loop and index == count then 1 else index + 1)
        end
        if mode == "Tabs" or mode == "Stepper" then
            for i, v in ipairs(a) do
                local b = button(c, bar, title(v), function()
                    if mode ~= "Stepper" or o.Linear ~= true or i <= index + 1 then
                        h:SetPage(i)
                    end
                end)
                b.Size = if crowded
                    then UDim2.fromOffset(
                        math.clamp((utf8.len(title(v)) or #title(v)) * 7 + 24, 64, 240),
                        tabHeight
                    )
                    else UDim2.new(1 / #a, -gap * (#a - 1) / #a, 0, tabHeight)
                b.TextTruncate = Enum.TextTruncate.AtEnd
                btns[i] = b
                c:radius(
                    b,
                    if isTabs
                        then (if style == "pill" then 8 elseif style == "underline" then 0 else 6)
                        else (if style == "pill" then 20 else 10)
                )
                c:OnInteraction(b, function(_, focused)
                    if isTabs then
                        paint(b, i == index)
                        return
                    end
                    local st = b:FindFirstChildOfClass("UIStroke")
                    st.Transparency = if focused
                        then 0
                        elseif i == index and style == "segmented" then 0.55
                        else 1
                    c:bind(st, "Color", if focused then "Primary" else "Border")
                end)
                if style == "underline" then
                    marks[i] = c:frame(
                        b,
                        { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2) },
                        "Primary"
                    )
                end
            end
        else
            left = button(c, bar, "", function()
                h:Previous()
            end)
            left.Size = UDim2.fromOffset(32, 32)
            leftIcon = c:_icon(left, "chevron-left", UDim2.new(0.5, -8, 0.5, -8), "Text")
            c:PressFeedback(left)
            center = label(c, bar, "", "Muted")
            center.Size = UDim2.new(1, -72, 1, 0)
            center.AutomaticSize = Enum.AutomaticSize.None
            center.TextXAlignment = Enum.TextXAlignment.Center
            right = button(c, bar, "", function()
                h:Next()
            end)
            right.Size = left.Size
            rightIcon = c:_icon(right, "chevron-right", UDim2.new(0.5, -8, 0.5, -8), "Text")
            c:PressFeedback(right)
            if mode == "Carousel" and count > 0 and count <= 20 and o.Dots ~= false then
                local row = holder(c, r, "Indicators", 18)
                if count > 8 then
                    local strip = c:create("ScrollingFrame", row, {
                        Name = "IndicatorTrack",
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        CanvasSize = UDim2.fromOffset(16 * count - 6, 0),
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        ScrollBarThickness = 2,
                        ClipsDescendants = true,
                    })
                    c:bind(strip, "ScrollBarImageColor3", "Border")
                    row = strip
                end
                local layout = c:list(row, 6, true)
                layout.HorizontalAlignment = if count > 8
                    then Enum.HorizontalAlignment.Left
                    else Enum.HorizontalAlignment.Center
                layout.VerticalAlignment = Enum.VerticalAlignment.Center
                for i = 1, count do
                    local d = button(c, row, "", function()
                        h:SetPage(i)
                    end)
                    d.Size = UDim2.fromOffset(10, 10)
                    c:radius(d, 5)
                    dots[i] = d
                end
            end
        end
        h.Buttons = btns
        render()
        return h
    end
    function M.Carousel(c, p, o)
        return nav(c, p, o, "Carousel")
    end
    function M.Pagination(c, p, o)
        return nav(c, p, o, "Pagination")
    end
    function M.Tabs(c, p, o)
        return nav(c, p, o, "Tabs")
    end
    function M.Stepper(c, p, o)
        return nav(c, p, o, "Stepper")
    end
    function M.Progress(c, p, o)
        local circ = o.Circular == true
        local withHeader = not circ and (o.Label ~= nil or o.ShowValue == true)
        local height = ({ sm = 6, default = 8, lg = 12 })[string.lower(tostring(o.Size or "default"))] or 8
        local size = math.clamp(if circ and type(o.Size) == "number" then o.Size else 48, 24, 160)
        local r = holder(c, p, "Progress", if circ then size elseif withHeader then height + 22 else height)
        local h = handle(r)
        local pieces = {}
        local fill, caption
        local tone = ({
            blue = "Primary",
            indigo = "Primary",
            emerald = "Success",
            amber = "Warning",
            rose = "Danger",
            white = "Text",
        })[string.lower(tostring(o.Variant or "blue"))] or "Primary"
        if circ then
            local ring = c:frame(
                r,
                { Name = "ProgressRing", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 },
                "Surface"
            )
            local thick = math.clamp(tonumber(o.StrokeWidth) or 4, 1, size / 5)
            local radius = (size - thick) / 2
            for i = 1, 24 do
                local angle = (i - 1) * math.pi / 12
                local nextAngle = i * math.pi / 12
                local x1, y1 = size / 2 + radius * math.sin(angle), size / 2 - radius * math.cos(angle)
                local x2, y2 =
                    size / 2 + radius * math.sin(nextAngle), size / 2 - radius * math.cos(nextAngle)
                local dx, dy = x2 - x1, y2 - y1
                local len = math.sqrt(dx * dx + dy * dy) + 0.75
                local arc = c:frame(ring, {
                    Name = "Arc" .. i,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
                    Size = UDim2.fromOffset(len, thick),
                    Rotation = math.deg(math.atan2(dy, dx)),
                }, "Border")
                c:radius(arc, thick / 2)
                pieces[i] = arc
            end
            caption = c:text(ring, "", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Text")
            c:font(caption, Enum.Font.Code)
        else
            local track = r
            if withHeader then
                local header = holder(c, r, "ProgressHeader", 16)
                if o.Label ~= nil then
                    local text = c:text(header, tostring(o.Label), {
                        Size = UDim2.new(1, if o.ShowValue then -50 else 0, 1, 0),
                        TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, "Text")
                    c:font(text, "Medium")
                    h.Label = text
                end
                if o.ShowValue then
                    caption = c:text(header, "", {
                        Position = UDim2.new(1, -48, 0, 0),
                        Size = UDim2.fromOffset(48, 16),
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextSize = 11,
                    }, "Muted")
                    c:font(caption, Enum.Font.Code)
                end
                track = c:frame(
                    r,
                    { Name = "ProgressTrack", Position = UDim2.fromOffset(0, 22), Size = full(height) },
                    "Border"
                )
            else
                c:bind(track, "BackgroundColor3", "Border")
                track.BackgroundTransparency = 0
            end
            c:radius(track, height / 2)
            track.ClipsDescendants = true
            fill = c:frame(track, { Name = "ProgressFill", Size = UDim2.fromScale(0, 1) }, tone)
            c:radius(fill, height / 2)
            h.Track = track
            h.Fill = fill
        end
        local max = tonumber(o.Max) or 100
        if max ~= max or max <= 0 or max == math.huge then
            max = 100
        end
        function h:SetValue(v)
            v = tonumber(v) or 0
            if v ~= v then
                v = 0
            end
            h.Value = math.clamp(v, 0, max)
            local t = h.Value / max
            if circ then
                for i, x in ipairs(pieces) do
                    c:bind(x, "BackgroundColor3", if i <= math.round(24 * t) then tone else "Border")
                end
            elseif c.Tween and h._ready and o.Animate ~= false then
                c:Tween(fill, { Size = UDim2.fromScale(t, 1) }, 0.18)
            else
                fill.Size = UDim2.fromScale(t, 1)
            end
            if caption then
                caption.Text = string.format("%d%%", math.round(t * 100))
            end
        end
        function h:GetValue()
            return h.Value
        end
        h.Caption = caption
        h:SetValue(o.Value or 0)
        h._ready = true
        return h
    end
    function M.Skeleton(c, p, o)
        local r = holder(c, p, "Skeleton")
        stack(c, r, 6)
        for i = 1, math.clamp(o.Lines or 3, 1, 100) do
            local x = holder(c, r, "Placeholder", o.LineHeight or 12, "Elevated")
            if i == (o.Lines or 3) then
                x.Size = UDim2.new(0.7, 0, 0, o.LineHeight or 12)
            end
        end
        local h = handle(r)
        function h:SetLoading(v)
            r.Visible = v
        end
        return h
    end
    function M.Spinner(c, p, o)
        local r = holder(c, p, "Spinner", 32)
        local h = handle(r)
        local x = c:text(r, "◐", {
            Size = UDim2.fromOffset(32, 32),
            BackgroundTransparency = 1,
            TextSize = 24,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, "Primary")
        local tween
        function h:Stop()
            if tween then
                tween:Cancel()
                tween:Destroy()
                tween = nil
            end
        end
        function h:Start()
            if tween or c.ReducedMotion then
                return
            end
            x.Rotation = 0
            tween = game:GetService("TweenService"):Create(
                x,
                TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
                { Rotation = 360 }
            )
            tween:Play()
        end
        c:connect(r, r.Destroying, function()
            h:Stop()
        end)
        if o.Animate == true then
            h:Start()
        end
        return h
    end
    function M.Table(c, p, o)
        local r = holder(c, p, "Table", nil, "Surface")
        stack(c, r, 4, 12)
        c:stroke(r, "Border")
        local h = handle(r)
        local cols = o.Columns or {}
        local wraps = {}
        local data = {}
        local sortIndex, ascending = nil, true
        local query = ""
        local function cell(v, i)
            local key = cols[i]
            if v[i] ~= nil then
                return v[i]
            end
            if key ~= nil then
                return v[if type(key) == "table" then key.Key or key.Label else key]
            end
        end
        local n = math.max(1, #cols)
        for _, row in ipairs(o.Rows or {}) do
            n = math.max(n, #row)
        end
        local header = holder(c, r, "Header", 32)
        c:radius(header, 8)
        header.LayoutOrder = 1
        c:list(header, 0, true)
        local hdrs = {}
        local rule = holder(c, r, "HeaderRule", 1, "Border")
        rule.LayoutOrder = 2
        local list
        if o.MaxHeight then
            list = c:create("ScrollingFrame", r, {
                Size = full(math.max(36, o.MaxHeight)),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollBarThickness = 4,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            })
            c:bind(list, "ScrollBarImageColor3", "Border")
            local pad = c:pad(header, 0)
            pad.PaddingRight = UDim.new(0, 4)
            local innerPad = c:pad(list, 0)
            innerPad.PaddingRight = UDim.new(0, 4)
        else
            list = holder(c, r, "Rows")
        end
        list.LayoutOrder = 3
        stack(c, list, 1)
        local footer
        if o.Caption or o.ShowCount then
            footer = holder(c, r, "Caption", 28)
            footer.LayoutOrder = 4
            h.Caption = c:text(
                footer,
                "",
                { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), TextSize = 11 },
                "Muted"
            )
        end
        local function weight(i)
            local col = cols[i]
            return if type(col) == "table" then math.clamp(tonumber(col.Weight) or 1, 0.1, 20) else 1
        end
        local shares = {}
        local function refreshShares()
            local sum = 0
            for j = 1, n do
                local w = weight(j)
                shares[j] = w
                sum += w
            end
            for j = 1, n do
                shares[j] /= sum
            end
        end
        local function share(i)
            return shares[i]
        end
        local function postFormat(v, col, row)
            if type(col) == "table" and type(col.Format) == "function" then
                local ok, res = pcall(col.Format, v, row)
                if ok then
                    return tostring(res or "")
                end
            end
            return if v == nil then "—" else tostring(v)
        end
        local function match(v)
            if query == "" then
                return true
            end
            for i = 1, n do
                if string.find(string.lower(postFormat(cell(v, i), cols[i], v)), query, 1, true) then
                    return true
                end
            end
            return false
        end
        local function render()
            refreshShares()
            for i, cellHeader in ipairs(hdrs) do
                if cellHeader.Size.X.Scale ~= share(i) then
                    cellHeader.Size = UDim2.new(share(i), 0, 1, 0)
                end
            end
            for _, f in ipairs(wraps) do
                f:Destroy()
            end
            table.clear(wraps)
            local j = 0
            for _, v in ipairs(data) do
                if match(v) then
                    j += 1
                    local f = holder(
                        c,
                        list,
                        "Row",
                        math.max(28, o.RowHeight or 32),
                        if j % 2 == 0 and o.Striped ~= false then "Elevated" else nil
                    )
                    f.LayoutOrder = j
                    f.ClipsDescendants = true
                    c:list(f, 0, true)
                    table.insert(wraps, f)
                    for i = 1, n do
                        local col = cols[i]
                        local value = cell(v, i)
                        local text = postFormat(value, col, v)
                        local tone = if type(col) == "table" and type(col.Tone) == "string"
                            then col.Tone
                            else (if i == 1 then "Text" else "Muted")
                        if not c.tokens[tone] then
                            tone = "Text"
                        end
                        local lbl = c:text(f, text, {
                            Size = UDim2.new(share(i), 0, 1, 0),
                            LayoutOrder = i,
                            TextSize = 12,
                            Font = if i == 1 then Enum.Font.GothamMedium else Enum.Font.Gotham,
                            TextXAlignment = if type(col) == "table" and col.Align == "right"
                                then Enum.TextXAlignment.Right
                                elseif
                                    type(col) == "table" and col.Align == "center"
                                then Enum.TextXAlignment.Center
                                else Enum.TextXAlignment.Left,
                        }, tone)
                        local pad = c:pad(lbl, 0)
                        pad.PaddingLeft = UDim.new(0, 8)
                        pad.PaddingRight = UDim.new(0, 8)
                    end
                end
            end
            h.VisibleCount = j
            if j == 0 then
                local empty = holder(c, list, "Empty", 44)
                table.insert(wraps, empty)
                c:text(empty, o.EmptyText or "No results", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextSize = 12,
                }, "Muted")
            end
            if footer then
                h.Caption.Text = (o.Caption or "")
                    .. (if o.Caption and o.ShowCount then "  •  " else "")
                    .. (if o.ShowCount then tostring(j) .. " / " .. #data .. " rows" else "")
            end
        end
        local function paintHeader()
            for i, b in ipairs(hdrs) do
                local name = title(cols[i])
                if name == "" then
                    name = "Column " .. i
                end
                b.Text = name
                    .. (
                        if sortIndex == i
                            then (if ascending then " ↑" else " ↓")
                            elseif o.Sortable then " ↕"
                            else ""
                    )
                c:bind(b, "TextColor3", if sortIndex == i then "Primary" else "Muted")
            end
        end
        local function sortData()
            if not sortIndex then
                return
            end
            local i = sortIndex
            local entries = {}
            for j, v in ipairs(data) do
                entries[j] = { Row = v, Index = j }
            end
            table.sort(entries, function(a, b)
                local x, y = cell(a.Row, i), cell(b.Row, i)
                local nx, ny = type(x) == "number", type(y) == "number"
                if nx ~= ny then
                    return if ascending then nx else ny
                end
                if not nx then
                    x, y = string.lower(tostring(x or "")), string.lower(tostring(y or ""))
                elseif x ~= x or y ~= y then
                    return if x ~= x and y ~= y then a.Index < b.Index else y ~= y
                end
                if x == y then
                    return a.Index < b.Index
                end
                if ascending then
                    return x < y
                end
                return x > y
            end)
            for j, e in ipairs(entries) do
                data[j] = e.Row
            end
        end
        function h:SortBy(i, asc, silent)
            if i < 1 or i > n then
                return
            end
            sortIndex = i
            ascending = if asc == nil then true else asc
            sortData()
            paintHeader()
            render()
            if not silent then
                emit(c, o.OnSort, i, ascending)
            end
        end
        local function headers()
            for _, b in ipairs(hdrs) do
                b:Destroy()
            end
            table.clear(hdrs)
            refreshShares()
            for i = 1, n do
                local b
                if o.Sortable == true then
                    b = button(c, header, title(cols[i]), function()
                        h:SortBy(i, if sortIndex == i then not ascending else true)
                    end)
                    b:FindFirstChildOfClass("UIStroke").Transparency = 1
                else
                    -- A display-only header has no input/focus behavior or visible edge
                    -- in the reference. A native label preserves the same visual geometry.
                    b = c:text(
                        header,
                        title(cols[i]),
                        { TextSize = 12, Font = Enum.Font.GothamMedium },
                        "Muted"
                    )
                end
                hdrs[i] = b
                b.LayoutOrder = i
                b.Size = UDim2.new(share(i), 0, 1, 0)
                b.TextSize = 12
                b.BackgroundTransparency = 1
                b.TextXAlignment = if type(cols[i]) == "table" and cols[i].Align == "right"
                    then Enum.TextXAlignment.Right
                    elseif
                        type(cols[i]) == "table" and cols[i].Align == "center"
                    then Enum.TextXAlignment.Center
                    else Enum.TextXAlignment.Left
                local pad = c:pad(b, 0)
                pad.PaddingLeft = UDim.new(0, 8)
                pad.PaddingRight = UDim.new(0, 8)
            end
            paintHeader()
        end
        function h:SetRows(values)
            data = table.clone(values)
            local wanted = math.max(1, #cols)
            for _, row in ipairs(data) do
                wanted = math.max(wanted, #row)
            end
            if wanted ~= n then
                n = wanted
                if sortIndex and sortIndex > n then
                    sortIndex = nil
                end
                headers()
            end
            sortData()
            paintHeader()
            render()
        end
        function h:GetRows()
            return table.clone(data)
        end
        function h:SetQuery(v)
            local normalized = string.lower(tostring(v or ""))
            if normalized == query then
                return
            end
            query = normalized
            render()
        end
        function h:GetQuery()
            return query
        end
        h.Header = header
        h.Body = list
        headers()
        h:SetRows(o.Rows or {})
        if o.Query then
            h:SetQuery(o.Query)
        end
        return h
    end
    function M.Tooltip(c, p, o)
        local floating = o.Inline ~= true and c.overlay ~= nil
        local r = holder(c, p, "Tooltip", if floating then 32 else nil)
        if not floating then
            stack(c, r, 4)
        end
        local h = handle(r)
        local tip
        local b = button(c, r, o.Label or "More information", function()
            h:SetOpen(not tip.Visible)
        end)
        c:PressFeedback(b)
        tip = holder(c, if floating then c.overlay else r, "Hint", nil, "Elevated")
        if floating then
            tip.Size = UDim2.fromOffset(o.Width or 220, 0)
            tip.ZIndex = 110
        end
        stack(c, tip, 0, 8)
        c:stroke(tip, "Border")
        local text = label(c, tip, o.Text or o.Content or "", "Text", 12)
        if floating then
            text.ZIndex = 111
        end
        tip.Visible = false
        local revision = 0
        local watches = {}
        h.Trigger = b
        h.Hint = tip
        h.Text = text
        local function clearWatches()
            for _, v in ipairs(watches) do
                v:Disconnect()
            end
            table.clear(watches)
        end
        local function reachable()
            local pos, size = b.AbsolutePosition, b.AbsoluteSize
            local ancestor = b
            while ancestor do
                if ancestor:IsA("ScreenGui") and ancestor.Enabled == false then
                    return false
                end
                if ancestor:IsA("GuiObject") then
                    if ancestor.Visible == false then
                        return false
                    end
                    if ancestor ~= b and (ancestor.ClipsDescendants or ancestor:IsA("ScrollingFrame")) then
                        local ap, as = ancestor.AbsolutePosition, ancestor.AbsoluteSize
                        if
                            pos.X + size.X <= ap.X
                            or pos.Y + size.Y <= ap.Y
                            or pos.X >= ap.X + as.X
                            or pos.Y >= ap.Y + as.Y
                        then
                            return false
                        end
                    end
                end
                ancestor = ancestor.Parent
            end
            return r.Parent ~= nil
        end
        local function position()
            if not floating then
                return
            end
            if not reachable() then
                h:SetOpen(false)
                return
            end
            local origin = c.overlay.AbsolutePosition
            local pos = b.AbsolutePosition
            local size = b.AbsoluteSize
            local sw, sh = c.overlay.AbsoluteSize.X, c.overlay.AbsoluteSize.Y
            local desiredWidth = math.min(o.Width or 220, math.max(sw - 12, 1))
            if tip.Size.X.Offset ~= desiredWidth then
                tip.Size = UDim2.fromOffset(desiredWidth, 0)
            end
            local tw, th = tip.AbsoluteSize.X, tip.AbsoluteSize.Y
            local bx, by = pos.X - origin.X, pos.Y - origin.Y
            local side = string.lower(o.Side or "top")
            local x, y = bx + (size.X - tw) / 2, by - th - 6
            if side == "left" or side == "right" then
                y = by + (size.Y - th) / 2
                if side == "left" then
                    x = bx - tw - 6
                    if x < 0 then
                        x = bx + size.X + 6
                    end
                else
                    x = bx + size.X + 6
                    if x + tw > sw then
                        x = bx - tw - 6
                    end
                end
            elseif side == "bottom" then
                y = by + size.Y + 6
                if y + th > sh then
                    y = by - th - 6
                end
            elseif y < 0 then
                y = by + size.Y + 6
            end
            tip.Position = UDim2.fromOffset(
                math.clamp(x, 4, math.max(4, sw - tw - 4)),
                math.clamp(y, 4, math.max(4, sh - th - 4))
            )
        end
        function h:IsOpen()
            return tip.Visible
        end
        function h:SetText(v)
            text.Text = tostring(v or "")
            if tip.Visible then
                position()
            end
        end
        function h:SetOpen(v)
            revision += 1
            clearWatches()
            tip.Visible = not not v and reachable()
            if not tip.Visible then
                return
            end
            if floating then
                local a = b
                while a do
                    local obj = a
                    if obj:IsA("ScreenGui") then
                        table.insert(
                            watches,
                            obj:GetPropertyChangedSignal("Enabled"):Connect(function()
                                if not reachable() then
                                    h:SetOpen(false)
                                end
                            end)
                        )
                    elseif obj:IsA("GuiObject") then
                        table.insert(
                            watches,
                            obj:GetPropertyChangedSignal("Visible"):Connect(function()
                                if not reachable() then
                                    h:SetOpen(false)
                                else
                                    position()
                                end
                            end)
                        )
                    end
                    a = obj.Parent
                end
                position()
            end
        end
        local function hover()
            revision += 1
            local ticket = revision
            task.delay(o.Delay or 0.25, function()
                if r.Parent and ticket == revision then
                    h:SetOpen(true)
                end
            end)
        end
        for _, s in ipairs({ b.MouseEnter, b.SelectionGained }) do
            c:connect(b, s, hover)
        end
        for _, s in ipairs({ b.MouseLeave, b.SelectionLost }) do
            c:connect(b, s, function()
                h:SetOpen(false)
            end)
        end
        if floating then
            c:connect(r, b:GetPropertyChangedSignal("AbsolutePosition"), function()
                if tip.Visible then
                    position()
                end
            end)
            c:connect(r, b:GetPropertyChangedSignal("AbsoluteSize"), function()
                if tip.Visible then
                    position()
                end
            end)
            c:connect(r, c.overlay:GetPropertyChangedSignal("AbsoluteSize"), function()
                if tip.Visible then
                    position()
                end
            end)
            c:connect(r, tip:GetPropertyChangedSignal("AbsoluteSize"), function()
                if tip.Visible then
                    position()
                end
            end)
            c:connect(r, r.AncestryChanged, function()
                if tip.Visible then
                    h:SetOpen(false)
                end
            end)
        end
        c:connect(r, r.Destroying, function()
            revision += 1
            clearWatches()
            if floating then
                tip:Destroy()
            end
        end)
        return h
    end
    function M.Timeline(c, p, o)
        local r = holder(c, p, "Timeline")
        stack(c, r, 0)
        local a = items(o)
        local h = handle(r)
        h.Events = {}
        for i, v in ipairs(a) do
            local item = if type(v) == "table" then v else { Title = v }
            local step = holder(c, r, "Event")
            step.LayoutOrder = i
            local accent = variants[string.lower(item.Variant or "info")] or "Primary"
            local line = c:frame(step, {
                Name = "Connector",
                Position = UDim2.fromOffset(7, 8),
                Size = UDim2.new(0, 1, 1, -8),
                Visible = i < #a,
            }, "Border")
            local dot = c:frame(step, {
                Name = "Marker",
                Size = UDim2.fromOffset(10, 10),
                Position = UDim2.fromOffset(3, 5),
                ZIndex = 2,
            }, accent)
            c:radius(dot, 5)
            c:stroke(dot, "Border")
            local content = c:frame(step, {
                Name = "Content",
                Position = UDim2.fromOffset(24, 0),
                Size = UDim2.new(1, -24, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
            })
            stack(c, content, 4)
            local name = label(c, content, title(v), "Text", 13)
            c:font(name, Enum.Font.GothamMedium)
            if item.Description or item.Content then
                body(c, content, item.Description or item.Content)
            end
            if item.Time then
                local t = label(c, content, item.Time, "Muted", 11)
                c:font(t, Enum.Font.Gotham)
            end
            local space = holder(c, content, "Spacing", 8)
            table.insert(h.Events, step)
        end
        return h
    end
    function M.DescriptionList(c, p, o)
        local r = holder(c, p, "DescriptionList")
        stack(c, r, if o.Divided then 0 else 8)
        local h = handle(r)
        for i, v in ipairs(items(o)) do
            local pair = holder(c, r, "Pair")
            stack(c, pair, 4)
            pair.LayoutOrder = i * 2
            local term = v.Term or v.Label or v[1]
            local val = v.Value
            if val == nil then
                val = v[2]
            end
            if o.Inline then
                local row = holder(c, pair, "InlinePair")
                c:list(row, 8, true)
                local l = label(c, row, term, "Muted", 12)
                l.Size = UDim2.new(0.43, -4, 0, 16)
                local value = label(c, row, if val == nil then "—" else tostring(val), "Text", 13)
                value.Size = UDim2.new(0.57, -4, 0, 16)
                c:font(value, Enum.Font.GothamMedium)
                value.TextXAlignment = Enum.TextXAlignment.Right
            else
                label(c, pair, term, "Muted", 12)
                local value = label(c, pair, if val == nil then "—" else tostring(val), "Text", 13)
                c:font(value, Enum.Font.GothamMedium)
            end
            if o.Divided then
                c:pad(pair, 8)
                if i < #items(o) then
                    local rule = holder(c, r, "Rule", 1, "Border")
                    rule.LayoutOrder = i * 2 + 1
                end
            end
        end
        return h
    end
    return M

end)())

-- ===== Overlays =====
register((function()
    -- All popups are lazy. Only the active popup owns input connections.
    local M = {}
    local UIS = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    local active = setmetatable({}, { __mode = "k" })
    local function make(c, cls, p, props, bindings)
        local x = c:create(cls, p, props)
        for k, v in pairs(bindings or {}) do
            c:bind(x, k, v)
        end
        return x
    end
    local function caption(c, p, s, x, y, w, h)
        return make(c, "TextLabel", p, {
            BackgroundTransparency = 1,
            Text = tostring(s or ""),
            TextSize = 13,
            Font = Enum.Font.Gotham,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(x, y),
            Size = w or UDim2.new(1, -2 * x, 0, h or 28),
        }, { TextColor3 = "Text" })
    end
    local function button(c, p, s, x, y, w, h, fn, primary, manualHover)
        local b = make(c, "TextButton", p, {
            BorderSizePixel = 0,
            Text = tostring(s or ""),
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            AutoButtonColor = false,
            Active = fn ~= nil,
            Selectable = fn ~= nil,
            Position = UDim2.fromOffset(x, y),
            Size = w or UDim2.new(1, -2 * x, 0, h or 32),
        }, {
            BackgroundColor3 = primary and "Primary" or "Secondary",
            TextColor3 = primary and "PrimaryText" or "Text",
        })
        c:radius(b, 8)
        if fn then
            c:connect(b, b.Activated, function()
                if b.Parent and b.Active then
                    fn()
                end
            end)
            if c.Interactive and not manualHover then
                c:Interactive(b)
            end
        end
        return b
    end
    -- Major action targets opt into the existing shared press state.
    -- High-density result/date cells keep their lightweight hover behavior.
    local function major(c, b)
        if c.PressFeedback and b.Active then
            c:PressFeedback(b)
        end
        return b
    end
    local function outline(c, b)
        c:bind(b, "BackgroundColor3", "Surface")
        c:stroke(b, "Border")
        b.AutoButtonColor = false
        return b
    end
    local function owner(c, p, o, label)
        local r = make(
            c,
            "Frame",
            p,
            { Name = o.Name or label, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36) }
        )
        local a = { Root = r }
        function a:Destroy()
            r:Destroy()
        end
        return a
    end
    local function tween(c, obj, props, dur)
        if c.Tween then
            return c:Tween(obj, props, dur)
        end
        for k, v in pairs(props) do
            obj[k] = v
        end
    end
    -- Avoid global shortcut opening a hidden tab/window or disabled ScreenGui.
    local function visibleChain(obj)
        if not obj or not obj.Parent then
            return false
        end
        while obj do
            if obj.ClassName == "ScreenGui" and obj.Enabled == false then
                return false
            end
            if obj:IsA("GuiObject") and obj.Visible == false then
                return false
            end
            if obj.GetAttribute and obj:GetAttribute("EtherealVisibilityLocked") == true then
                return false
            end
            obj = obj.Parent
        end
        return true
    end
    -- The visual extension is separate from the interactive safe-area shade.
    -- GuiService:GetInsetArea returns all modes in CoreUISafeInsets coordinates.
    -- Subtract the main ScreenGui's safe rectangle to avoid stacking two alpha
    -- layers anywhere. The sibling contains only non-interactive Frames.
    local function modalBackdrop(c, layer, shade)
        if not c.screen or not c.screen.Parent or not shade then
            return nil, nil
        end
        local screen = c.screen
        local function areas()
            local ok, full, safe = pcall(function()
                return GuiService:GetInsetArea(Enum.ScreenInsets.None),
                    GuiService:GetInsetArea(
                        screen.ScreenInsets
                            or (
                                screen.IgnoreGuiInset and Enum.ScreenInsets.DeviceSafeInsets
                                or Enum.ScreenInsets.CoreUISafeInsets
                            )
                    )
            end)
            if
                not ok
                or not full
                or not safe
                or not full.Min
                or not full.Max
                or not safe.Min
                or not safe.Max
            then
                return nil
            end
            local w, h = math.floor(full.Max.X - full.Min.X + 0.5), math.floor(full.Max.Y - full.Min.Y + 0.5)
            if w <= 0 or h <= 0 then
                return nil
            end
            local x1 = math.clamp(math.floor(safe.Min.X - full.Min.X + 0.5), 0, w)
            local y1 = math.clamp(math.floor(safe.Min.Y - full.Min.Y + 0.5), 0, h)
            local x2 = math.clamp(math.floor(safe.Max.X - full.Min.X + 0.5), x1, w)
            local y2 = math.clamp(math.floor(safe.Max.Y - full.Min.Y + 0.5), y1, h)
            return w, h, x1, y1, x2, y2
        end
        -- No guessed inset, hard-coded device dimensions or CoreGui access on
        -- platforms without the API. The ordinary modal still works safely.
        if not areas() then
            return nil, nil
        end
        local full = c:create("ScreenGui", nil, {
            Name = "EtherealModalBackdrop",
            ResetOnSpawn = false,
            DisplayOrder = math.min(2147483647, (screen.DisplayOrder or 10) + 1),
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        -- IgnoreGuiInset changes ScreenInsets; set explicit None last.
        full.IgnoreGuiInset = true
        full.ScreenInsets = Enum.ScreenInsets.None
        full.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
        full.ClipToDeviceSafeArea = false
        local strips = {}
        for _, side in ipairs({ "Top", "Bottom", "Left", "Right" }) do
            strips[side] = c:create("Frame", full, {
                Name = "Backdrop" .. side,
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = shade.BackgroundTransparency,
                BorderSizePixel = 0,
                Active = false,
                Selectable = false,
                Interactable = false,
                Visible = false,
            })
        end
        local disposed = false
        local function sync()
            if disposed then
                return
            end
            local alpha = shade.BackgroundTransparency
            for _, strip in pairs(strips) do
                if strip.BackgroundTransparency ~= alpha then
                    strip.BackgroundTransparency = alpha
                end
            end
        end
        local function set(side, x, y, w, h)
            local strip = strips[side]
            strip.Position = UDim2.fromOffset(x, y)
            strip.Size = UDim2.fromOffset(w, h)
            strip.Visible = w > 0 and h > 0
        end
        local function reflow()
            if disposed then
                return
            end
            local w, h, x1, y1, x2, y2 = areas()
            if not w then
                for _, strip in pairs(strips) do
                    strip.Visible = false
                end
                return
            end
            -- Top/bottom occupy full width; vertical strips occupy only the
            -- middle band, forming a disjoint partition with the safe shade.
            set("Top", 0, 0, w, y1)
            set("Bottom", 0, y2, w, h - y2)
            set("Left", 0, y1, x1, y2 - y1)
            set("Right", x2, y1, w - x2, y2 - y1)
        end
        local function dispose()
            if disposed then
                return
            end
            disposed = true
            full:Destroy()
        end
        full.Parent = screen.Parent
        -- Every signal is scoped to the active portal layer, never idle.
        c:connect(layer, full.Destroying, function()
            disposed = true
        end)
        c:connect(layer, screen.Destroying, dispose)
        c:connect(layer, screen.AncestryChanged, function()
            if not screen.Parent then
                dispose()
            elseif not disposed then
                full.Parent = screen.Parent
            end
        end)
        c:connect(layer, shade:GetPropertyChangedSignal("BackgroundTransparency"), sync)
        c:connect(layer, c.overlay:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        c:connect(layer, c.overlay:GetPropertyChangedSignal("AbsolutePosition"), reflow)
        c:connect(layer, full:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        c:connect(layer, screen:GetPropertyChangedSignal("ScreenInsets"), reflow)
        c:connect(layer, screen:GetPropertyChangedSignal("DisplayOrder"), function()
            if not disposed then
                full.DisplayOrder = math.min(2147483647, (screen.DisplayOrder or 10) + 1)
            end
        end)
        local ok, topbar = pcall(function()
            return GuiService:GetPropertyChangedSignal("TopbarInset")
        end)
        if ok and topbar then
            c:connect(layer, topbar, reflow)
        end
        reflow()
        sync()
        return sync, dispose
    end
    local function portal(c, a, o, draw, kind)
        local layer, animatedCard, animatedShade, priorSelection, disposeBackdrop
        local ownerDestroyed = false
        local anchor = a.Trigger or a.Root
        -- An optional caller-owned window establishes the modal coordinate
        -- reference; size remains constrained to the safe screen overlay.
        local centerTarget = o.CenterWithin
        if typeof(centerTarget) ~= "Instance" or not centerTarget:IsA("GuiObject") then
            centerTarget = nil
        end
        local centered = o.Centered == true or kind == "modal" or centerTarget ~= nil
        function a:Close()
            if not layer then
                return
            end
            local old = layer
            layer = nil
            self._portalCard = nil
            self._refreshChoices = nil
            self._reflowPopup = nil
            self._layoutGroups = nil
            if active[c] == self then
                active[c] = nil
            end
            local selected = GuiService.SelectedObject
            if selected and selected:IsDescendantOf(old) then
                GuiService.SelectedObject = priorSelection and visibleChain(priorSelection) and priorSelection
                    or nil
            end
            priorSelection = nil
            -- Finish/cancel the opening tweens explicitly before destroying their targets.
            if c.Tween and animatedCard then
                c:Tween(animatedCard, { Position = animatedCard.Position }, 0)
            end
            if c.Tween and animatedShade then
                c:Tween(animatedShade, { BackgroundTransparency = animatedShade.BackgroundTransparency }, 0)
            end
            animatedCard, animatedShade = nil, nil
            if disposeBackdrop then
                disposeBackdrop()
                disposeBackdrop = nil
            end
            old:Destroy()
            if o.OnOpenChanged then
                c:emit(o.OnOpenChanged, false)
            end
        end
        function a:IsOpen()
            return layer ~= nil
        end
        function a:Open(point)
            if layer or ownerDestroyed or not visibleChain(anchor) then
                return
            end
            if active[c] then
                active[c]:Close()
            end
            local profile = c._activeProfileWindow
            if profile and profile._closeProfile then
                profile._closeProfile()
            end
            priorSelection = GuiService.SelectedObject
            active[c] = self
            layer = make(c, "Frame", c.overlay, {
                Name = "PopupLayer",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 120,
                Active = false,
            })
            local current = layer
            local shade
            if not o.PassThrough then
                shade = make(c, "TextButton", layer, {
                    Name = "ModalSafeShade",
                    Text = "",
                    AutoButtonColor = false,
                    Selectable = false,
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    BorderSizePixel = 0,
                    ZIndex = 1,
                })
                if o.DismissOnOutside ~= false then
                    c:connect(layer, shade.Activated, function()
                        if layer == current then
                            self:Close()
                        end
                    end)
                end
            end
            local card = make(
                c,
                "Frame",
                layer,
                { Name = "Content", Active = true, ClipsDescendants = true, BorderSizePixel = 0, ZIndex = 2 },
                { BackgroundColor3 = "Popover" }
            )
            animatedCard, animatedShade = card, shade
            self._portalCard = card
            c:radius(card, 12)
            c:stroke(card, "Border")
            if c.shadow then
                c:shadow(card, 14, 0.62, 4)
            end
            local function place()
                local s = c.overlay.AbsoluteSize
                local insetX = math.min(6, math.max(0, math.floor((s.X - 1) / 2)))
                local insetY = math.min(6, math.max(0, math.floor((s.Y - 1) / 2)))
                -- Explicit modal sizes mirror reference max-width presets; omitted
                -- Size preserves existing callers' 370px default.
                local presetW, presetH
                if kind == "modal" then
                    presetW = ({ sm = 384, default = 512, lg = 672, xl = 896, full = s.X * 0.96 })[o.Size]
                    if o.Size == "full" then
                        presetH = s.Y * 0.92
                    end
                end
                local W = math.max(
                    1,
                    math.min(o.Width or presetW or (kind == "menu" and 280 or 370), s.X - 2 * insetX)
                )
                local H = math.max(1, math.min(o.Height or presetH or 270, s.Y - 2 * insetY))
                local x, y = (s.X - W) / 2, (s.Y - H) / 2
                if centerTarget and centerTarget.Parent and kind ~= "drawer" then
                    local targetPosition, targetSize =
                        centerTarget.AbsolutePosition, centerTarget.AbsoluteSize
                    local overlayPosition = c.overlay.AbsolutePosition
                    if targetSize.X > 0 and targetSize.Y > 0 then
                        x = targetPosition.X + targetSize.X / 2 - overlayPosition.X - W / 2
                        y = targetPosition.Y + targetSize.Y / 2 - overlayPosition.Y - H / 2
                    end
                end
                if kind == "modal" and (o.Position == "top" or o.Align == "top") then
                    y = s.X >= 640 and 64 or 48
                end
                if kind == "drawer" then
                    local side = o.Side or "right"
                    local preset = ({ sm = 0.3, default = 0.4, lg = 0.55, xl = 0.75, full = 1 })[o.Size or "default"]
                        or 0.4
                    if side == "top" or side == "bottom" then
                        W = math.max(1, s.X - 12)
                        H = math.max(1, math.min(o.Height or s.Y * preset, s.Y - 12))
                        x = 6
                        y = side == "top" and 6 or s.Y - H - 6
                    else
                        W = math.max(1, math.min(o.Width or s.X * preset, s.X - 12))
                        H = math.max(1, s.Y - 12)
                        x = side == "left" and 6 or s.X - W - 6
                        y = 6
                    end
                elseif kind == "menu" and not centered then
                    local raw = point or anchor.AbsolutePosition
                    local origin = c.overlay.AbsolutePosition
                    local at = Vector2.new(raw.X - origin.X, raw.Y - origin.Y)
                    if o.MatchWidth and not point then
                        W = math.max(1, math.min(math.max(W, anchor.AbsoluteSize.X), s.X - 12))
                    end
                    x = at.X
                    if not point and o.Align == "end" then
                        x = x + anchor.AbsoluteSize.X - W
                    end
                    if not point and o.Align == "center" then
                        x = x + (anchor.AbsoluteSize.X - W) / 2
                    end
                    local below = s.Y - (at.Y + (point and 0 or anchor.AbsoluteSize.Y)) - 10
                    local above = at.Y - 10
                    if H > below and above > below then
                        if o.FlexibleHeight then
                            H = math.max(1, math.min(H, above))
                        end
                        y = at.Y - H - 4
                    else
                        if o.FlexibleHeight then
                            H = math.max(1, math.min(H, below))
                        end
                        y = at.Y + (point and 0 or anchor.AbsoluteSize.Y + 4)
                    end
                end
                card.Position = UDim2.fromOffset(
                    math.clamp(x, insetX, math.max(insetX, s.X - W - insetX)),
                    math.clamp(y, insetY, math.max(insetY, s.Y - H - insetY))
                )
                card.Size = UDim2.fromOffset(W, H)
            end
            place()
            local final = card.Position
            if kind == "drawer" then
                local side = o.Side or "right"
                if side == "left" then
                    card.Position = UDim2.new(0, -card.Size.X.Offset - 6, final.Y.Scale, final.Y.Offset)
                elseif side == "top" then
                    card.Position = UDim2.new(final.X.Scale, final.X.Offset, 0, -card.Size.Y.Offset - 6)
                elseif side == "bottom" then
                    card.Position = UDim2.new(final.X.Scale, final.X.Offset, 1, 6)
                else
                    card.Position = UDim2.new(1, 6, final.Y.Scale, final.Y.Offset)
                end
            elseif not centered then
                card.Position = UDim2.new(final.X.Scale, final.X.Offset, final.Y.Scale, final.Y.Offset + 8)
            end
            local modal = (kind == "modal" or kind == "drawer")
            if modal and shade then
                local sync
                sync, disposeBackdrop = modalBackdrop(c, layer, shade)
                tween(c, shade, { BackgroundTransparency = 0.45 }, 0.18)
                if sync then
                    sync()
                end
            end
            tween(c, card, { Position = final }, kind == "drawer" and 0.23 or 0.16)
            local function reflow()
                if layer ~= current or not card.Parent then
                    return
                end
                if c.Tween then
                    c:Tween(card, { Position = card.Position }, 0)
                end
                place()
            end
            self._reflowPopup = reflow
            c:connect(layer, c.overlay:GetPropertyChangedSignal("AbsoluteSize"), reflow)
            if centerTarget and kind ~= "drawer" then
                c:connect(layer, c.overlay:GetPropertyChangedSignal("AbsolutePosition"), reflow)
                c:connect(layer, centerTarget:GetPropertyChangedSignal("AbsolutePosition"), reflow)
                c:connect(layer, centerTarget:GetPropertyChangedSignal("AbsoluteSize"), reflow)
                -- No stale target reference can leave a detached modal on screen.
                c:connect(layer, centerTarget.Destroying, function()
                    if layer == current then
                        self:Close()
                    end
                end)
                c:connect(layer, centerTarget.AncestryChanged, function()
                    if layer == current and not centerTarget.Parent then
                        self:Close()
                    end
                end)
            end
            -- External destruction must relinquish global active ownership.
            c:connect(layer, layer.Destroying, function()
                if layer ~= current then
                    return
                end
                layer = nil
                animatedCard = nil
                animatedShade = nil
                if disposeBackdrop then
                    disposeBackdrop()
                    disposeBackdrop = nil
                end
                local selected = GuiService.SelectedObject
                if selected and selected:IsDescendantOf(current) then
                    GuiService.SelectedObject = priorSelection
                            and visibleChain(priorSelection)
                            and priorSelection
                        or nil
                end
                priorSelection = nil
                self._portalCard = nil
                self._refreshChoices = nil
                self._reflowPopup = nil
                self._layoutGroups = nil
                if active[c] == self then
                    active[c] = nil
                end
                if self._onExternalClosed then
                    self._onExternalClosed()
                end
                if o.OnOpenChanged then
                    c:emit(o.OnOpenChanged, false)
                end
            end)
            local ancestor = anchor
            while ancestor do
                if ancestor:IsA("GuiObject") then
                    c:connect(layer, ancestor:GetPropertyChangedSignal("Visible"), function()
                        if layer == current and not visibleChain(anchor) then
                            self:Close()
                        end
                    end)
                elseif ancestor.ClassName == "ScreenGui" then
                    c:connect(layer, ancestor:GetPropertyChangedSignal("Enabled"), function()
                        if layer == current and not visibleChain(anchor) then
                            self:Close()
                        end
                    end)
                end
                ancestor = ancestor.Parent
            end
            if kind == "menu" and not centered and not point then
                c:connect(layer, anchor:GetPropertyChangedSignal("AbsolutePosition"), reflow)
                c:connect(layer, anchor:GetPropertyChangedSignal("AbsoluteSize"), reflow)
            end
            c:connect(layer, UIS.InputBegan, function(input)
                if
                    layer == current
                    and o.DismissOnEscape ~= false
                    and input.KeyCode == Enum.KeyCode.Escape
                then
                    self:Close()
                end
            end)
            draw(card, self)
            if o.OnOpenChanged then
                c:emit(o.OnOpenChanged, true)
            end
        end
        c:connect(a.Root, a.Root.Destroying, function()
            ownerDestroyed = true
            a:Close()
        end)
    end
    local function setup(c, p, o, title, kind, draw)
        local a = owner(c, p, o, title)
        if o.TriggerWidth or o.FullWidth == false then
            a.Root.Size = UDim2.new(0, o.TriggerWidth or 210, 0, 36)
        end
        a.Trigger = major(
            c,
            outline(
                c,
                button(
                    c,
                    a.Root,
                    o.TriggerText or o.Label or title,
                    0,
                    0,
                    UDim2.fromScale(1, 1),
                    36,
                    function()
                        if a:IsOpen() then
                            a:Close()
                        else
                            a:Open()
                        end
                    end
                )
            )
        )
        portal(c, a, o, draw, kind)
        if o.DefaultOpen then
            a:Open()
        end
        return a
    end
    local function opt(v)
        if type(v) ~= "table" then
            return tostring(v), v, false, nil
        end
        local val = v.Value
        if val == nil then
            val = v.Label
        end
        return tostring(v.Label or val or ""), val, v.Disabled, v.Action
    end
    local function choices(c, p, o, title, search, context)
        o = table.clone(o or {})
        local items = o.Options or o.Items or {}
        local command = title == "Command palette"
        local selectLike = title == "Select" or title == "Combobox"
        local explicitHeight = o.Height
        local indexed = {}
        local collapsible = command and o.CollapsibleGroups == true
        local collapsedGroups, knownGroups = {}, {}
        for _, group in ipairs(o.CollapsedGroups or {}) do
            collapsedGroups[tostring(group)] = true
        end
        local function textPath(path)
            if type(path) == "table" then
                local parts = {}
                for _, part in ipairs(path) do
                    if tostring(part) ~= "" then
                        parts[#parts + 1] = tostring(part)
                    end
                end
                return table.concat(parts, " › ")
            end
            return tostring(path or "")
        end
        local function rebuildIndex()
            indexed = {}
            knownGroups = {}
            local groups, order = {}, {}
            for sourceIndex, item in ipairs(items) do
                local name, value, disabled, action = opt(item)
                local data = type(item) == "table" and item or {}
                local group = tostring(data.Group or data.Category or "")
                if collapsible and group ~= "" then
                    knownGroups[group] = true
                    if collapsedGroups[group] == nil then
                        collapsedGroups[group] = o.DefaultGroupsCollapsed == true
                    end
                end
                local path = textPath(data.Path)
                local desc = tostring(data.Description or "")
                local words = {}
                if type(data.Keywords) == "table" then
                    for _, keyword in ipairs(data.Keywords) do
                        words[#words + 1] = tostring(keyword)
                    end
                elseif data.Keywords ~= nil then
                    words[1] = tostring(data.Keywords)
                end
                local searchable =
                    string.lower(table.concat({ name, desc, group, path, table.concat(words, " ") }, " "))
                local key = data.Id
                    or (type(value) ~= "table" and value or group .. "|" .. path .. "|" .. name)
                local entry = {
                    sourceIndex = sourceIndex,
                    label = name,
                    value = value,
                    disabled = disabled,
                    action = action,
                    data = data,
                    group = group,
                    path = path,
                    desc = desc,
                    searchable = searchable,
                    identity = key,
                }
                if command then
                    if not groups[group] then
                        groups[group] = {}
                        order[#order + 1] = group
                    end
                    groups[group][#groups[group] + 1] = entry
                else
                    indexed[#indexed + 1] = entry
                end
            end
            if command then
                for _, group in ipairs(order) do
                    for _, entry in ipairs(groups[group]) do
                        indexed[#indexed + 1] = entry
                    end
                end
            end
        end
        rebuildIndex()
        local function rowHeight(result)
            if result.path ~= "" and result.desc ~= "" then
                return 54
            end
            return (result.path ~= "" or result.desc ~= "") and 39 or 28
        end
        local function updateHeight()
            if command or explicitHeight then
                return
            end
            local natural = 8 + (search and 49 or 0)
            local previous = nil
            for _, entry in ipairs(indexed) do
                if entry.group ~= "" and entry.group ~= previous then
                    natural = natural + 24
                end
                previous = entry.group
                natural = natural + (entry.data.Separator and 9 or rowHeight(entry) + 3)
            end
            o.Height = math.min(290, math.max(search and 92 or 48, natural))
        end
        if command then
            o.Width = o.Width or 460
            o.Height = o.Height or 370
            o.TriggerText = o.TriggerText or "Quick search     Ctrl+K"
        else
            o.FlexibleHeight = true
            updateHeight()
            o.Width = o.Width or (selectLike and 210 or 176)
            if selectLike and o.MatchWidth == nil then
                o.MatchWidth = true
            end
        end
        local chosen = o.Value
        local a = setup(c, p, o, title, title == "Command palette" and "modal" or "menu", function(card, self)
            -- Shared caller option tables may receive tab registrations while the
            -- palette is closed; refresh once on open, never per keystroke.
            rebuildIndex()
            local query
            local footerHeight = command and 28 or 0
            if search then
                query = make(c, "TextBox", card, {
                    ClearTextOnFocus = false,
                    Text = "",
                    PlaceholderText = o.Placeholder or "Search…",
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(35, 7),
                    Size = UDim2.new(1, -45, 0, 34),
                    BackgroundTransparency = 1,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, {
                    TextColor3 = "Text",
                    PlaceholderColor3 = "Muted",
                    BackgroundColor3 = "Popover",
                })
                local searchIcon = caption(c, card, "⌕", 12, 7, UDim2.fromOffset(20, 34))
                searchIcon.TextSize = 22
                c:bind(searchIcon, "TextColor3", "Muted")
                make(
                    c,
                    "Frame",
                    card,
                    { BorderSizePixel = 0, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 1) },
                    { BackgroundColor3 = "Border" }
                )
            end
            local top = search and 53 or 4
            local scroll = make(c, "ScrollingFrame", card, {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 4,
                CanvasSize = UDim2.new(),
                Position = UDim2.fromOffset(4, top),
                Size = UDim2.new(1, -8, 1, -top - 4 - footerHeight),
            })
            if command then
                local bar = make(
                    c,
                    "Frame",
                    card,
                    { BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -28), Size = UDim2.new(1, 0, 0, 28) },
                    { BackgroundColor3 = "Surface" }
                )
                make(
                    c,
                    "Frame",
                    bar,
                    { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1) },
                    { BackgroundColor3 = "Border" }
                )
                local hint = caption(c, bar, "↑ ↓ Navigate    ↵ Select    ESC Close", 9, 2, nil, 24)
                hint.TextSize = 11
                c:bind(hint, "TextColor3", "Muted")
            end
            local actions, selectedIndex = {}, 0
            local previousQuery
            local revision = 0
            local previousRows = {}
            local layoutItems = {}
            local function hidden(group)
                return collapsible and previousQuery == "" and collapsedGroups[group] == true
            end
            local function layoutGroups(priorY)
                if not self:IsOpen() or not card.Parent then
                    return
                end
                local y = 0
                for _, entry in ipairs(layoutItems) do
                    local obj = entry.obj
                    if entry.kind == "group" then
                        obj.Position = UDim2.fromOffset(entry.inset, y)
                        obj.Visible = true
                        if entry.chevron then
                            entry.chevron.Text = hidden(entry.group) and "›" or "⌄"
                            obj.Active = previousQuery == ""
                            obj.Selectable = obj.Active
                        end
                        y = y + 24
                    elseif entry.kind == "separator" then
                        obj.Position = UDim2.fromOffset(3, y + 4)
                        obj.Visible = true
                        y = y + 9
                    else
                        local shown = not hidden(entry.group)
                        obj.Visible = shown
                        if shown then
                            obj.Position = UDim2.fromOffset(0, y)
                            if entry.action then
                                entry.action.y = y
                            end
                            y = y + entry.height + 3
                        end
                        if entry.action then
                            entry.action.visible = shown
                        end
                    end
                end
                if selectedIndex > 0 and not actions[selectedIndex].visible then
                    actions[selectedIndex].button.BackgroundTransparency = 1
                    selectedIndex = 0
                end
                local canvasHeight = math.max(34, y)
                scroll.CanvasSize = UDim2.fromOffset(0, canvasHeight)
                local viewportHeight = math.max(1, scroll.AbsoluteSize.Y)
                local targetY = math.clamp(
                    priorY or scroll.CanvasPosition.Y,
                    0,
                    math.max(0, canvasHeight - viewportHeight)
                )
                if selectedIndex > 0 then
                    local selected = actions[selectedIndex]
                    if selected.y < targetY then
                        targetY = selected.y
                    elseif selected.y + selected.height > targetY + viewportHeight then
                        targetY = selected.y + selected.height - viewportHeight
                    end
                end
                scroll.CanvasPosition =
                    Vector2.new(0, math.clamp(targetY, 0, math.max(0, canvasHeight - viewportHeight)))
            end
            self._layoutGroups = layoutGroups
            local function render(force)
                if not self:IsOpen() or not card.Parent then
                    return
                end
                local q = query and string.lower(query.Text) or ""
                if command then
                    q = q:gsub("›", " ")
                        :gsub(">", " ")
                        :gsub("/", " ")
                        :gsub("%s+", " ")
                        :match("^%s*(.-)%s*$") or ""
                end
                if force ~= true and previousQuery == q then
                    return
                end
                local oldQuery = previousQuery
                previousQuery = q
                -- Index immutable option metadata only on construction/SetOptions.
                -- Each query reuses entries rather than re-normalizing tab paths or
                -- asking the window to mount anything. Equivalent results retain
                -- native row identity, scroll position, and keyboard selection.
                local terms = {}
                if command then
                    for term in q:gmatch("%S+") do
                        terms[#terms + 1] = term
                    end
                end
                local matched = {}
                local identical = force ~= true
                for _, entry in ipairs(indexed) do
                    local found
                    if entry.data.Separator then
                        found = q == ""
                    elseif command then
                        found = true
                        for _, term in ipairs(terms) do
                            if not entry.searchable:find(term, 1, true) then
                                found = false
                                break
                            end
                        end
                    else
                        found = entry.searchable:find(q, 1, true) ~= nil
                    end
                    if found then
                        local n = #matched + 1
                        matched[n] = entry
                        if identical and previousRows[n] ~= entry then
                            identical = false
                        end
                    end
                end
                if identical and #matched == #previousRows then
                    if collapsible and (oldQuery == "") ~= (q == "") then
                        layoutGroups()
                    end
                    return
                end
                local prior = actions[selectedIndex]
                local priorIdentity = prior and prior.identity
                local priorY = scroll.CanvasPosition.Y
                previousRows = matched
                revision += 1
                local thisRevision = revision
                scroll:ClearAllChildren()
                actions = {}
                selectedIndex = 0
                layoutItems = {}
                local y, count, lastGroup = 0, 0, nil
                for _, result in ipairs(matched) do
                    local label, value, disabled, action, data =
                        result.label, result.value, result.disabled, result.action, result.data
                    if data.Separator then
                        local separator = make(c, "Frame", scroll, {
                            Size = UDim2.new(1, -6, 0, 1),
                            Position = UDim2.fromOffset(3, y + 4),
                            BorderSizePixel = 0,
                        }, { BackgroundColor3 = "Border" })
                        layoutItems[#layoutItems + 1] = { kind = "separator", obj = separator }
                        y = y + 9
                    else
                        if result.group ~= "" and result.group ~= lastGroup then
                            local cat, chevron, inset
                            if collapsible then
                                cat = button(
                                    c,
                                    scroll,
                                    result.group,
                                    4,
                                    y,
                                    UDim2.new(1, -9, 0, 22),
                                    22,
                                    function()
                                        if previousQuery == "" then
                                            self:SetGroupCollapsed(
                                                result.group,
                                                not collapsedGroups[result.group]
                                            )
                                        end
                                    end
                                )
                                cat.BackgroundTransparency = 1
                                cat.TextXAlignment = Enum.TextXAlignment.Left
                                cat.TextSize = 11
                                cat.TextTransparency = 1
                                cat.ClipsDescendants = true
                                c:bind(cat, "TextColor3", "Muted")
                                c:bind(cat, "BackgroundColor3", "Hover")
                                -- UIPadding changes child UDim2 scale geometry as well
                                -- as text. Use an explicit non-intercepting label
                                -- and trailing 20px slot instead, matching result rows.
                                local groupLabel =
                                    caption(c, cat, result.group, 4, 0, UDim2.new(1, -32, 1, 0))
                                groupLabel.Name = "CommandGroupLabel"
                                groupLabel.Active = false
                                groupLabel.TextWrapped = false
                                groupLabel.TextTruncate = Enum.TextTruncate.AtEnd
                                groupLabel.TextSize = 11
                                c:bind(groupLabel, "TextColor3", "Muted")
                                chevron = caption(c, cat, "⌄", 0, 0, UDim2.fromOffset(20, 22))
                                chevron.Name = "CommandGroupChevron"
                                chevron.Position = UDim2.new(1, -24, 0, 0)
                                chevron.Active = false
                                chevron.TextXAlignment = Enum.TextXAlignment.Center
                                chevron.TextSize = 14
                                c:bind(chevron, "TextColor3", "Muted")
                                inset = 4
                            else
                                cat = caption(c, scroll, result.group, 8, y, nil, 22)
                                cat.TextSize = 11
                                cat.TextWrapped = false
                                cat.TextTruncate = Enum.TextTruncate.AtEnd
                                c:font(cat, Enum.Font.GothamMedium)
                                c:bind(cat, "TextColor3", "Muted")
                                inset = 8
                            end
                            cat.Name = command and "CommandGroup" or "ChoiceGroup"
                            layoutItems[#layoutItems + 1] = {
                                kind = "group",
                                obj = cat,
                                chevron = chevron,
                                group = result.group,
                                inset = inset,
                            }
                            y = y + 24
                        end
                        lastGroup = result.group
                        local function choose()
                            if
                                thisRevision ~= revision
                                or not self:IsOpen()
                                or not card.Parent
                                or hidden(result.group)
                            then
                                return
                            end
                            chosen = value
                            if title == "Select" or title == "Combobox" then
                                self.Trigger.Text = label
                            end
                            self:Close()
                            if action then
                                c:emit(action, value)
                            end
                            if o.OnChanged then
                                c:emit(o.OnChanged, value)
                            end
                            if o.OnSelect then
                                c:emit(o.OnSelect, value)
                            end
                        end
                        local h = rowHeight(result)
                        local b = button(
                            c,
                            scroll,
                            "",
                            0,
                            y,
                            UDim2.new(1, -5, 0, h),
                            h,
                            not disabled and choose or nil,
                            false,
                            true
                        )
                        if command then
                            b.Name = "CommandResult"
                        end
                        c:bind(b, "BackgroundColor3", "Hover")
                        b.BackgroundTransparency = 1
                        local suffix = data.Shortcut and tostring(data.Shortcut) or ""
                        local hasPath = result.path ~= ""
                        local hasDesc = result.desc ~= ""
                        local reserve = suffix ~= "" and 90 or (command and hasPath and 32 or 16)
                        local labelText = (chosen == value and "✓  " or "")
                            .. (data.Icon and tostring(data.Icon) .. "  " or "")
                            .. label
                        local name = caption(
                            c,
                            b,
                            labelText,
                            8,
                            0,
                            UDim2.new(1, -reserve, 0, (hasPath or hasDesc) and 21 or h)
                        )
                        if command then
                            name.Name = "CommandLabel"
                            c:font(name, Enum.Font.GothamMedium)
                        end
                        name.TextWrapped = false
                        name.TextTruncate = Enum.TextTruncate.AtEnd
                        if data.Destructive then
                            c:bind(name, "TextColor3", "Danger")
                        end
                        if hasPath then
                            local path = caption(c, b, result.path, 8, 19, UDim2.new(1, -reserve, 0, 17))
                            path.Name = command and "CommandPath" or "ChoicePath"
                            path.TextSize = 11
                            path.TextWrapped = false
                            path.TextTruncate = Enum.TextTruncate.AtEnd
                            c:bind(path, "TextColor3", "Muted")
                        end
                        if hasDesc then
                            local desc = caption(
                                c,
                                b,
                                result.desc,
                                8,
                                hasPath and 35 or 19,
                                UDim2.new(1, -reserve, 0, 18)
                            )
                            if command then
                                desc.Name = "CommandDescription"
                            end
                            desc.TextSize = 11
                            desc.TextWrapped = false
                            desc.TextTruncate = Enum.TextTruncate.AtEnd
                            c:bind(desc, "TextColor3", "Muted")
                        end
                        if suffix ~= "" then
                            local key = caption(c, b, suffix, 0, 0, UDim2.fromOffset(76, h))
                            key.Position = UDim2.new(1, -80, 0, 0)
                            key.TextXAlignment = Enum.TextXAlignment.Right
                            key.TextSize = 11
                            c:bind(key, "TextColor3", "Muted")
                        elseif command and hasPath then
                            local arrow = caption(c, b, "›", 0, 0, UDim2.fromOffset(20, h))
                            arrow.Name = "CommandNavigateArrow"
                            arrow.Position = UDim2.new(1, -24, 0, 0)
                            arrow.Active = false
                            arrow.TextSize = 18
                            arrow.TextXAlignment = Enum.TextXAlignment.Center
                            c:bind(arrow, "TextColor3", "Muted")
                        end
                        local actionEntry
                        if disabled then
                            name.TextTransparency = 0.55
                            b.AutoButtonColor = false
                            b.Active = false
                            b.Selectable = false
                        else
                            local index = #actions + 1
                            actionEntry = {
                                button = b,
                                action = choose,
                                y = y,
                                height = h,
                                identity = result.identity,
                                visible = true,
                            }
                            table.insert(actions, actionEntry)
                            if
                                priorIdentity ~= nil
                                and result.identity == priorIdentity
                                and selectedIndex == 0
                            then
                                selectedIndex = index
                                b.BackgroundTransparency = 0
                            end
                            c:connect(b, b.MouseEnter, function()
                                if not actionEntry.visible then
                                    return
                                end
                                if selectedIndex > 0 then
                                    actions[selectedIndex].button.BackgroundTransparency = 1
                                end
                                selectedIndex = index
                                b.BackgroundTransparency = 0
                            end)
                            c:connect(b, b.MouseLeave, function()
                                if selectedIndex == index then
                                    b.BackgroundTransparency = 1
                                    selectedIndex = 0
                                end
                            end)
                            c:connect(b, b.SelectionGained, function()
                                if not actionEntry.visible then
                                    return
                                end
                                if selectedIndex > 0 then
                                    actions[selectedIndex].button.BackgroundTransparency = 1
                                end
                                selectedIndex = index
                                b.BackgroundTransparency = 0
                            end)
                            c:connect(b, b.SelectionLost, function()
                                if selectedIndex == index then
                                    b.BackgroundTransparency = 1
                                    selectedIndex = 0
                                end
                            end)
                        end
                        layoutItems[#layoutItems + 1] =
                            { kind = "row", obj = b, group = result.group, height = h, action = actionEntry }
                        y = y + h + 3
                        count = count + 1
                    end
                end
                if count == 0 then
                    caption(c, scroll, o.EmptyText or "No results", 4, 0, nil, 32)
                end
                layoutGroups(priorY)
            end
            local function firstVisible()
                if selectedIndex > 0 and actions[selectedIndex].visible then
                    return actions[selectedIndex]
                end
                for _, entry in ipairs(actions) do
                    if entry.visible then
                        return entry
                    end
                end
                return nil
            end
            local function move(delta)
                if #actions == 0 then
                    return
                end
                if selectedIndex > 0 then
                    actions[selectedIndex].button.BackgroundTransparency = 1
                end
                local index = selectedIndex
                for _ = 1, #actions do
                    index = (index == 0 and (delta == 1 and 1 or #actions))
                        or ((index - 1 + delta) % #actions + 1)
                    if actions[index].visible then
                        selectedIndex = index
                        break
                    end
                end
                local entry = actions[selectedIndex]
                if not entry or not entry.visible then
                    selectedIndex = 0
                    return
                end
                entry.button.BackgroundTransparency = 0
                local y = entry.y
                local top = scroll.CanvasPosition.Y
                local bottom = top + scroll.AbsoluteSize.Y
                if y < top then
                    scroll.CanvasPosition = Vector2.new(0, y)
                elseif y + entry.height > bottom then
                    scroll.CanvasPosition = Vector2.new(0, y + entry.height - scroll.AbsoluteSize.Y)
                end
            end
            self._refreshChoices = function()
                render(true)
            end
            render(true)
            c:connect(card, UIS.InputBegan, function(i)
                if not self:IsOpen() or not card.Parent then
                    return
                end
                if query and not query:IsFocused() then
                    return
                end
                if i.KeyCode == Enum.KeyCode.Down then
                    move(1)
                elseif i.KeyCode == Enum.KeyCode.Up then
                    move(-1)
                elseif not query and i.KeyCode == Enum.KeyCode.Return then
                    local target = firstVisible()
                    if target then
                        target.action()
                    end
                end
            end)
            if query then
                c:connect(query, query:GetPropertyChangedSignal("Text"), render)
                c:connect(query, query.FocusLost, function(enter)
                    local target = firstVisible()
                    if enter and target and self:IsOpen() then
                        target.action()
                    end
                end)
                if not UIS.TouchEnabled and query.CaptureFocus then
                    query:CaptureFocus()
                end
            end
        end)
        if selectLike then
            a.Trigger.TextXAlignment = Enum.TextXAlignment.Left
            local padding = make(
                c,
                "UIPadding",
                a.Trigger,
                { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 29) }
            )
            local caret = caption(c, a.Root, "⌄", 0, 0, UDim2.fromOffset(24, 36))
            caret.Position = UDim2.new(1, -25, 0, 0)
            caret.TextXAlignment = Enum.TextXAlignment.Center
            c:bind(caret, "TextColor3", "Muted")
        end
        function a:SetGroupCollapsed(group, value)
            group = tostring(group)
            if not collapsible then
                return false
            end
            if not knownGroups[group] then
                -- Core appends metadata while closed; this explicit API may be
                -- invoked before the next open-time index refresh. Scan only on demand.
                for _, item in ipairs(items) do
                    if
                        type(item) == "table"
                        and tostring(item.Group or item.Category or "") == group
                        and group ~= ""
                    then
                        knownGroups[group] = true
                        break
                    end
                end
                if not knownGroups[group] then
                    return false
                end
            end
            collapsedGroups[group] = value == true
            if self:IsOpen() and self._layoutGroups then
                self._layoutGroups()
            end
            return true
        end
        function a:IsGroupCollapsed(group)
            return collapsible and collapsedGroups[tostring(group)] == true
        end
        function a:GetValue()
            return chosen
        end
        function a:SetValue(v)
            chosen = v
            if title == "Select" or title == "Combobox" then
                self.Trigger.Text = o.TriggerText or o.Label or title
                for _, item in ipairs(items) do
                    local label, val = opt(item)
                    if val == v then
                        self.Trigger.Text = label
                        break
                    end
                end
            end
            if self:IsOpen() and self._refreshChoices then
                self._refreshChoices()
            end
        end
        function a:SetOptions(v)
            items = v or {}
            rebuildIndex()
            updateHeight()
            self:SetValue(chosen)
            if self:IsOpen() and self._reflowPopup then
                self._reflowPopup()
            end
        end
        if chosen ~= nil then
            a:SetValue(chosen)
        end
        if context then
            c:connect(a.Root, a.Trigger.InputEnded, function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton2 then
                    a:Open(Vector2.new(i.Position.X, i.Position.Y))
                end
            end)
        end
        if title == "Command palette" and o.Shortcut ~= false then
            c:connect(a.Root, UIS.InputBegan, function(input, processed)
                if
                    not processed
                    and visibleChain(a.Trigger)
                    and input.KeyCode == Enum.KeyCode.K
                    and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl))
                then
                    if a:IsOpen() then
                        a:Close()
                    else
                        a:Open()
                    end
                end
            end)
        end
        return a
    end
    function M.Select(c, p, o)
        return choices(c, p, o, "Select", false, false)
    end
    function M.Dropdown(c, p, o)
        return choices(c, p, o, "Dropdown", false, false)
    end
    function M.Combobox(c, p, o)
        return choices(c, p, o, "Combobox", true, false)
    end
    function M.ContextMenu(c, p, o)
        return choices(c, p, o, "Context menu", false, true)
    end
    function M.CommandPalette(c, p, o)
        return choices(c, p, o, "Command palette", true, false)
    end
    local function dialog(c, p, o, title, kind)
        o = table.clone(o or {})
        if not o.Height and kind ~= "drawer" and not (kind == "modal" and o.Size == "full") then
            o.Height = 210
        end
        return setup(c, p, o, title, kind, function(card, self)
            local heading = caption(c, card, o.Title or title, 16, 10, UDim2.new(1, -54, 0, 30))
            c:font(heading, Enum.Font.GothamMedium)
            heading.TextSize = 16
            local cross = button(c, card, "×", 0, 0, UDim2.fromOffset(28, 28), 28, function()
                self:Close()
            end)
            cross.Position = UDim2.new(1, -38, 0, 10)
            cross.BackgroundTransparency = 1
            cross.TextSize = 18
            major(c, cross)
            local hideFooter = o.HideFooter == true
                and not (title == "Alert dialog" or o.OnConfirm or o.ConfirmText)
            local body = make(c, "ScrollingFrame", card, {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Position = UDim2.fromOffset(12, 48),
                Size = UDim2.new(1, -24, 1, hideFooter and -60 or -104),
            })
            if o.Render then
                o.Render(body, self)
            else
                local label = caption(c, body, o.Description or o.Content or "", 0, 0, nil, 0)
                label.AutomaticSize = Enum.AutomaticSize.Y
                c:bind(label, "TextColor3", "Muted")
            end
            if hideFooter then
                return
            end
            local hasConfirm = title == "Alert dialog" or o.OnConfirm or o.ConfirmText
            local cancel = outline(
                c,
                button(c, card, o.CancelText or "Close", 0, 0, UDim2.new(0.47, -10, 0, 32), 32, function()
                    self:Close()
                    if o.OnCancel then
                        c:emit(o.OnCancel)
                    end
                end)
            )
            cancel.Size = UDim2.fromOffset(94, 32)
            cancel.Position = UDim2.new(1, hasConfirm and -216 or -106, 1, -44)
            major(c, cancel)
            if hasConfirm then
                local confirm = button(
                    c,
                    card,
                    o.ConfirmText or "Confirm",
                    0,
                    0,
                    UDim2.fromOffset(104, 32),
                    32,
                    function()
                        self:Close()
                        if o.OnConfirm then
                            c:emit(o.OnConfirm)
                        end
                    end,
                    true
                )
                confirm.Position = UDim2.new(1, -116, 1, -44)
                if o.Destructive then
                    c:bind(confirm, "BackgroundColor3", "Danger")
                end
                major(c, confirm)
            end
        end)
    end
    function M.Modal(c, p, o)
        return dialog(c, p, o, "Modal", "modal")
    end
    function M.AlertDialog(c, p, o)
        return dialog(c, p, o, "Alert dialog", "modal")
    end
    function M.Drawer(c, p, o)
        return dialog(c, p, o, "Drawer", "drawer")
    end
    M.Sheet = M.Drawer
    function M.Popover(c, p, o)
        return dialog(c, p, o, "Popover", "menu")
    end
    function M.HoverCard(c, p, o)
        o = table.clone(o or {})
        o.PassThrough = true
        if o.HideFooter == nil then
            o.HideFooter = true
        end
        o.Height = o.Height or 160
        local a = dialog(c, p, o, "Hover card", "menu")
        local generation = 0
        local over = false
        local closing = false
        local function cancelClose()
            generation = generation + 1
            closing = false
        end
        local function scheduleClose()
            if closing then
                return
            end
            generation = generation + 1
            local g = generation
            closing = true
            task.delay(o.CloseDelay or 0.2, function()
                if generation == g then
                    closing = false
                    if not over and a:IsOpen() then
                        a:Close()
                    end
                end
            end)
        end
        c:connect(a.Root, a.Trigger.MouseEnter, function()
            over = true
            cancelClose()
            local g = generation
            task.delay(o.OpenDelay or 0.25, function()
                if generation == g and over and a.Root.Parent then
                    a:Open()
                end
            end)
        end)
        c:connect(a.Root, a.Trigger.MouseLeave, function()
            over = false
            if a:IsOpen() then
                scheduleClose()
            else
                cancelClose()
            end
        end)
        local function trackHover(i)
            if i.UserInputType ~= Enum.UserInputType.MouseMovement or not a:IsOpen() then
                return
            end
            local card = a._portalCard
            if not card then
                return
            end
            local function inside(obj)
                local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
                local x, y = i.Position.X, i.Position.Y
                return x >= pos.X - 8
                    and x <= pos.X + size.X + 8
                    and y >= pos.Y - 8
                    and y <= pos.Y + size.Y + 8
            end
            if inside(card) or inside(a.Trigger) then
                over = true
                cancelClose()
            else
                over = false
                scheduleClose()
            end
        end
        local open, close = a.Open, a.Close
        local motion
        function a:Open(...)
            open(self, ...)
            if self:IsOpen() and not motion then
                motion = UIS.InputChanged:Connect(trackHover)
            end
        end
        function a:Close(...)
            if motion then
                motion:Disconnect()
                motion = nil
            end
            close(self, ...)
        end
        a._onExternalClosed = function()
            if motion then
                motion:Disconnect()
                motion = nil
            end
        end
        c:connect(a.Root, a.Root.Destroying, a._onExternalClosed)
        c:connect(a.Root, a.Root.Destroying, cancelClose)
        if a:IsOpen() then
            motion = UIS.InputChanged:Connect(trackHover)
        end
        return a
    end
    -- Compact help affordance: native icon, delayed hover/focus, pinned click.
    -- No full-screen blocker, remote asset, permanent global pointer listener,
    -- or duplicate layer; the same exclusive portal handles bounds and Escape.
    function M.InfoTip(c, p, o)
        o = table.clone(o or {})
        local iconSize = math.clamp(tonumber(o.IconSize) or 24, 18, 48)
        o.PassThrough = true
        o.Width = o.Width or 260
        o.Height = o.Height or 104
        o.Align = o.Align or "center"
        o.FlexibleHeight = true
        local a = owner(c, p, o, "InfoTip")
        a.Root.Size = UDim2.fromOffset(iconSize, iconSize)
        a.Trigger = button(c, a.Root, "", 0, 0, UDim2.fromScale(1, 1), iconSize, nil, false, true)
        local b = a.Trigger
        b.Name = "InfoTrigger"
        b.Active = true
        b.Selectable = true
        b.BackgroundTransparency = 1
        c:bind(b, "BackgroundColor3", "Hover")
        c:radius(b, math.floor(iconSize / 2))
        local ring = make(c, "Frame", b, {
            Name = "InfoIconRing",
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0.5, -7.5, 0.5, -7.5),
            BackgroundTransparency = 1,
            Active = false,
        })
        c:radius(ring, 8)
        local rim = c:stroke(ring, "Muted")
        rim.Thickness = 1.3
        local dot = make(c, "Frame", ring, {
            Name = "InfoIconDot",
            Size = UDim2.fromOffset(2, 2),
            Position = UDim2.new(0.5, -1, 0, 3),
            BorderSizePixel = 0,
            Active = false,
        }, { BackgroundColor3 = "Muted" })
        c:radius(dot, 1)
        local stem = make(c, "Frame", ring, {
            Name = "InfoIconStem",
            Size = UDim2.fromOffset(2, 5),
            Position = UDim2.new(0.5, -1, 0, 7),
            BorderSizePixel = 0,
            Active = false,
        }, { BackgroundColor3 = "Muted" })
        c:radius(stem, 1)
        local pinned = false
        local hovering = false
        local focused = false
        local dismissed = false
        local generation = 0
        local motion, outside, keyInput
        local function paint()
            if not b.Parent then
                return
            end
            local highlighted = pinned or hovering or focused
            b.BackgroundTransparency = highlighted and 0.18 or 1
            local token = highlighted and "Text" or "Muted"
            c:bind(rim, "Color", token)
            c:bind(dot, "BackgroundColor3", token)
            c:bind(stem, "BackgroundColor3", token)
        end
        portal(c, a, o, function(card, self)
            local heading = caption(c, card, o.Title or "Information", 12, 8, UDim2.new(1, -24, 0, 22))
            heading.TextSize = 13
            c:font(heading, "SemiBold")
            local body = make(c, "ScrollingFrame", card, {
                Name = "InfoBody",
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Position = UDim2.fromOffset(12, 34),
                Size = UDim2.new(1, -24, 1, -42),
            })
            if o.Render then
                o.Render(body, self)
            else
                local label = caption(c, body, o.Description or o.Content or o.Text or "", 0, 0, nil, 0)
                label.AutomaticSize = Enum.AutomaticSize.Y
                label.TextSize = 12
                c:bind(label, "TextColor3", "Muted")
            end
        end, "menu")
        local baseOpen, baseClose = a.Open, a.Close
        local function detach()
            if motion then
                motion:Disconnect()
                motion = nil
            end
            if outside then
                outside:Disconnect()
                outside = nil
            end
        end
        local function inside(obj, input, padding)
            if not obj or not obj.Parent or not input.Position then
                return false
            end
            local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
            local x, y = input.Position.X, input.Position.Y
            return x >= pos.X - padding
                and x <= pos.X + size.X + padding
                and y >= pos.Y - padding
                and y <= pos.Y + size.Y + padding
        end
        local function scheduleClose()
            generation += 1
            local g = generation
            task.delay(o.CloseDelay or 0.18, function()
                if generation == g and not pinned and not hovering and not focused and a:IsOpen() then
                    a:Close()
                end
            end)
        end
        local function attach()
            if not a:IsOpen() or motion then
                return
            end
            motion = UIS.InputChanged:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.MouseMovement or not a:IsOpen() or pinned then
                    return
                end
                local hit = inside(b, input, 6) or inside(a._portalCard, input, 6)
                if hit ~= hovering then
                    hovering = hit
                    paint()
                    if hit then
                        generation += 1
                    else
                        scheduleClose()
                    end
                end
            end)
            outside = UIS.InputBegan:Connect(function(input)
                if not a:IsOpen() or o.DismissOnOutside == false then
                    return
                end
                local ty = input.UserInputType
                if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
                    if not inside(b, input, 0) and not inside(a._portalCard, input, 0) then
                        dismissed = true
                        a:Close()
                    end
                end
            end)
        end
        function a:IsPinned()
            return pinned and self:IsOpen()
        end
        function a:Open()
            generation += 1
            baseOpen(self)
            if self:IsOpen() then
                pinned = true
                attach()
            end
            paint()
        end
        function a:Close()
            generation += 1
            pinned = false
            detach()
            baseClose(self)
            paint()
        end
        function a:SetPinned(value)
            if value then
                self:Open()
            else
                self:Close()
            end
            return self:IsPinned()
        end
        a._onExternalClosed = function()
            pinned = false
            generation += 1
            detach()
            paint()
        end
        local function activate()
            if a:IsPinned() then
                dismissed = true
                a:Close()
            else
                dismissed = false
                a:Open()
            end
        end
        c:connect(a.Root, b.Activated, activate)
        local function scheduleOpen()
            generation += 1
            local g = generation
            if dismissed or a:IsOpen() then
                return
            end
            task.delay(o.OpenDelay or 0.3, function()
                if generation == g and not dismissed and (hovering or focused) and visibleChain(b) then
                    baseOpen(a)
                    attach()
                    paint()
                end
            end)
        end
        c:connect(a.Root, b.MouseEnter, function()
            hovering = true
            dismissed = false
            paint()
            scheduleOpen()
        end)
        c:connect(a.Root, b.MouseLeave, function()
            hovering = false
            dismissed = false
            paint()
            if not pinned then
                scheduleClose()
            end
        end)
        c:connect(a.Root, b.SelectionGained, function()
            focused = true
            dismissed = false
            paint()
            scheduleOpen()
            if keyInput then
                keyInput:Disconnect()
            end
            keyInput = UIS.InputBegan:Connect(function(input)
                if
                    focused
                    and visibleChain(b)
                    and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space)
                    and (not UIS.GetFocusedTextBox or UIS:GetFocusedTextBox() == nil)
                then
                    activate()
                end
            end)
        end)
        c:connect(a.Root, b.SelectionLost, function()
            focused = false
            dismissed = false
            if keyInput then
                keyInput:Disconnect()
                keyInput = nil
            end
            paint()
            if not pinned then
                scheduleClose()
            end
        end)
        c:connect(a.Root, a.Root.Destroying, function()
            generation += 1
            detach()
            if keyInput then
                keyInput:Disconnect()
                keyInput = nil
            end
        end)
        if o.DefaultOpen then
            a:Open()
        end
        return a
    end
    M.InfoButton = M.InfoTip
    local monthNames = {
        "January",
        "February",
        "March",
        "April",
        "May",
        "June",
        "July",
        "August",
        "September",
        "October",
        "November",
        "December",
    }
    local function days(y, m)
        return ({
            31,
            (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)) and 29 or 28,
            31,
            30,
            31,
            30,
            31,
            31,
            30,
            31,
            30,
            31,
        })[m]
    end
    local function valid(y, m, d)
        return type(y) == "number"
            and y % 1 == 0
            and y >= 1
            and y <= 9999
            and type(m) == "number"
            and m % 1 == 0
            and m >= 1
            and m <= 12
            and type(d) == "number"
            and d % 1 == 0
            and d >= 1
            and d <= days(y, m)
    end
    local function iso(y, m, d)
        return string.format("%04d-%02d-%02d", y, m, d)
    end
    local function parse(s)
        if type(s) ~= "string" then
            return nil
        end
        local y, m, d = s:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
        y, m, d = tonumber(y), tonumber(m), tonumber(d)
        if valid(y, m, d) then
            return y, m, d
        end
    end
    local function stepDate(y, m, d, delta)
        while delta > 0 do
            local rest = days(y, m) - d
            if delta <= rest then
                d = d + delta
                break
            end
            delta = delta - rest - 1
            d = 1
            m = m + 1
            if m > 12 then
                m = 1
                y = y + 1
            end
            if y > 9999 then
                return 9999, 12, 31
            end
        end
        return y, m, d
    end
    function M.Calendar(c, p, o)
        o = o or {}
        local a = owner(c, p, o, "Calendar")
        a.Root.Size = UDim2.new(1, 0, 0, 260)
        local dt = DateTime.now():ToLocalTime()
        local today = iso(dt.Year, dt.Month, dt.Day)
        local y, m, d = parse(o.Value)
        local selected = y and iso(y, m, d) or nil
        y = y or dt.Year
        m = m or dt.Month
        local view = "days"
        local page = math.floor((y - 1) / 12) * 12 + 1
        local function choose(value)
            a:SetValue(value)
            if o.OnChanged then
                c:emit(o.OnChanged, value)
            end
        end
        local function refresh()
            a.Root:ClearAllChildren()
            local back = button(c, a.Root, "‹", 0, 0, UDim2.fromOffset(30, 30), 30, function()
                if view == "years" then
                    page = math.max(1, page - 12)
                elseif view == "months" then
                    y = math.max(1, y - 1)
                else
                    a:MoveMonth(-1)
                    return
                end
                refresh()
            end)
            major(c, back)
            local fwd = button(c, a.Root, "›", 0, 0, UDim2.fromOffset(30, 30), 30, function()
                if view == "years" then
                    page = math.min(9997, page + 12)
                elseif view == "months" then
                    y = math.min(9999, y + 1)
                else
                    a:MoveMonth(1)
                    return
                end
                refresh()
            end)
            fwd.Position = UDim2.new(1, -30, 0, 0)
            major(c, fwd)
            local mb = button(c, a.Root, monthNames[m], 34, 0, UDim2.new(0.5, -36, 0, 30), 30, function()
                view = view == "months" and "days" or "months"
                refresh()
            end)
            local yb = button(c, a.Root, tostring(y), 0, 0, UDim2.new(0.5, -36, 0, 30), 30, function()
                page = math.floor((y - 1) / 12) * 12 + 1
                view = view == "years" and "days" or "years"
                refresh()
            end)
            yb.Position = UDim2.new(0.5, 2, 0, 0)
            mb.BackgroundTransparency = 1
            yb.BackgroundTransparency = 1
            major(c, mb)
            major(c, yb)
            if view ~= "days" then
                local heading = caption(
                    c,
                    a.Root,
                    view == "years" and (page .. " – " .. math.min(9999, page + 11)) or tostring(y),
                    0,
                    31,
                    nil,
                    20
                )
                heading.TextXAlignment = Enum.TextXAlignment.Center
                for i = 1, 12 do
                    local val = view == "years" and page + i - 1 or i
                    if view ~= "years" or val <= 9999 then
                        local b = button(
                            c,
                            a.Root,
                            view == "years" and tostring(val) or monthNames[val]:sub(1, 3),
                            0,
                            0,
                            UDim2.new(1 / 3, -4, 0, 41),
                            41,
                            function()
                                if view == "years" then
                                    y = val
                                    view = "months"
                                else
                                    m = val
                                    view = "days"
                                end
                                refresh()
                            end,
                            val == (view == "years" and y or m)
                        )
                        b.Position = UDim2.new(((i - 1) % 3) / 3, 2, 0, 54 + math.floor((i - 1) / 3) * 45)
                    end
                end
            else
                for i, n in ipairs({ "Su", "Mo", "Tu", "We", "Th", "Fr", "Sa" }) do
                    local t = caption(c, a.Root, n, 0, 0, UDim2.new(1 / 7, 0, 0, 22))
                    t.Position = UDim2.new((i - 1) / 7, 0, 0, 31)
                    t.TextXAlignment = Enum.TextXAlignment.Center
                    c:bind(t, "TextColor3", "Muted")
                    t.TextSize = 11
                end
                local yy = y - (m < 3 and 1 or 0)
                local first = (
                    yy
                    + math.floor(yy / 4)
                    - math.floor(yy / 100)
                    + math.floor(yy / 400)
                    + ({ 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 })[m]
                    + 1
                ) % 7
                for i = 0, 41 do
                    local n = i - first + 1
                    local Y, mo = y, m
                    if n < 1 then
                        mo = mo - 1
                        if mo < 1 then
                            Y = Y - 1
                            mo = 12
                        end
                        n = n + days(Y, mo)
                    elseif n > days(y, m) then
                        n = n - days(y, m)
                        mo = mo + 1
                        if mo > 12 then
                            mo = 1
                            Y = Y + 1
                        end
                    end
                    if valid(Y, mo, n) then
                        local value = iso(Y, mo, n)
                        local b = button(c, a.Root, n, 0, 0, UDim2.new(1 / 7, -3, 0, 27), 27, function()
                            choose(value)
                        end, selected == value)
                        b.Position = UDim2.new((i % 7) / 7, 1, 0, 53 + math.floor(i / 7) * 30)
                        if selected ~= value then
                            b.BackgroundTransparency = 1
                        end
                        if mo ~= m and selected ~= value then
                            c:bind(b, "TextColor3", "Muted")
                        end
                        if value == today and value ~= selected then
                            c:stroke(b, "Primary")
                        end
                    end
                end
            end
            local tb = outline(
                c,
                button(c, a.Root, "Today", 0, 234, UDim2.new(1, 0, 0, 24), 24, function()
                    choose(today)
                end)
            )
            tb.TextSize = 12
            major(c, tb)
        end
        function a:MoveMonth(delta)
            local idx = math.clamp((y - 1) * 12 + m - 1 + math.floor(delta), 0, 9999 * 12 - 1)
            y = math.floor(idx / 12) + 1
            m = idx % 12 + 1
            refresh()
        end
        function a:GetValue()
            return selected
        end
        function a:SetValue(s)
            local Y, mo, day = parse(s)
            assert(Y, "expected YYYY-MM-DD")
            y, m = Y, mo
            selected = iso(y, m, day)
            view = "days"
            refresh()
        end
        refresh()
        return a
    end
    M.DateCalendar = M.Calendar
    function M.DatePicker(c, p, o)
        o = table.clone(o or {})
        o.Height = o.Height or 316
        o.Width = o.Width or 320
        local value = o.Value
        local placeholder = o.TriggerText or "Choose date"
        o.TriggerText = value or placeholder
        local a = setup(c, p, o, "Date picker", "menu", function(card, self)
            local function commit(v)
                value = v
                self.Trigger.Text = v or placeholder
                self:Close()
                if o.OnChanged then
                    c:emit(o.OnChanged, v)
                end
            end
            local cal = M.Calendar(c, card, { Value = value, OnChanged = commit })
            cal.Root.Position = UDim2.fromOffset(8, 8)
            cal.Root.Size = UDim2.new(1, -16, 0, 260)
            local dt = DateTime.now():ToLocalTime()
            local presets = {
                { "Tomorrow", iso(stepDate(dt.Year, dt.Month, dt.Day, 1)) },
                { "+7 days", iso(stepDate(dt.Year, dt.Month, dt.Day, 7)) },
                { "Clear", nil },
            }
            for i, preset in ipairs(presets) do
                local b = button(c, card, preset[1], 0, 0, UDim2.new(1 / 3, -10, 0, 29), 29, function()
                    commit(preset[2])
                end)
                b.Position = UDim2.new((i - 1) / 3, 8, 0, 276)
                b.TextSize = 12
                major(c, b)
            end
        end)
        function a:GetValue()
            return value
        end
        function a:SetValue(v)
            assert(v == nil or parse(v), "expected YYYY-MM-DD or nil")
            value = v
            self.Trigger.Text = v or placeholder
            if self:IsOpen() then
                self:Close()
                self:Open()
            end
        end
        return a
    end
    function M.FileUpload(c, p, o)
        o = o or {}
        local a = owner(c, p, o, "FileUpload")
        a.Root.Size = UDim2.new(1, 0, 0, 82)
        local info = caption(c, a.Root, "No file selected", 2, 38, nil, 24)
        local track = make(
            c,
            "Frame",
            a.Root,
            { BorderSizePixel = 0, Position = UDim2.fromOffset(2, 66), Size = UDim2.new(1, -4, 0, 5) },
            { BackgroundColor3 = "Secondary" }
        )
        local fill = make(
            c,
            "Frame",
            track,
            { BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) },
            { BackgroundColor3 = "Primary" }
        )
        local metadata, progress = nil, 0
        function a:SetFile(file)
            assert(
                file == nil or (type(file) == "table" and type(file.Name) == "string"),
                "expected {Name, Size?} or nil"
            )
            metadata = file and { Name = file.Name, Size = file.Size } or nil
            info.Text = metadata
                    and (metadata.Name .. (metadata.Size and (" · " .. tostring(metadata.Size) .. " bytes") or ""))
                or "No file selected"
            self:SetProgress(0)
            if o.OnChanged then
                c:emit(o.OnChanged, self:GetFile())
            end
        end
        function a:GetFile()
            return metadata and table.clone(metadata) or nil
        end
        function a:SetProgress(n)
            progress = math.clamp(n, 0, 1)
            fill.Size = UDim2.fromScale(progress, 1)
        end
        function a:GetProgress()
            return progress
        end
        a.Trigger = button(c, a.Root, o.Label or "Select item", 0, 0, UDim2.new(1, 0, 0, 34), 34, function()
            if o.OnRequest then
                c:emit(o.OnRequest, a)
            end
        end)
        if o.OnRequest then
            major(c, a.Trigger)
        end
        if o.Value then
            a:SetFile(o.Value)
        end
        return a
    end
    function M.Toast(c, p, o)
        o = o or {}
        local a = owner(c, p, o, "Toast")
        local openRoot = nil
        local generation = 0
        function a:Close()
            generation = generation + 1
            if openRoot then
                openRoot:Destroy()
                openRoot = nil
            end
        end
        function a:Show(message)
            self:Close()
            local g = generation
            local host = c.overlay:FindFirstChild("ToastStack")
            if not host then
                host = make(c, "Frame", c.overlay, {
                    Name = "ToastStack",
                    BackgroundTransparency = 1,
                    ZIndex = 130,
                    AnchorPoint = Vector2.new(1, 1),
                    Position = UDim2.new(1, -8, 1, -8),
                    Size = UDim2.new(0.92, 0, 1, -16),
                })
                make(c, "UISizeConstraint", host, { MaxSize = Vector2.new(342, 100000) })
                make(c, "UIListLayout", host, {
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                })
            end
            local item = make(
                c,
                "Frame",
                host,
                { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 80) },
                { BackgroundColor3 = "Elevated" }
            )
            openRoot = item
            c:radius(item, 8)
            c:stroke(item, "Border")
            local scale = make(c, "UIScale", item, { Scale = 0.95 })
            tween(c, scale, { Scale = 1 }, 0.16)
            c:font(
                caption(c, item, o.Title or "Notification", 10, 4, UDim2.new(1, -56, 0, 26)),
                Enum.Font.GothamBold
            )
            caption(c, item, message or o.Description or "", 10, 30, UDim2.new(1, -55, 0, 46))
            local b = button(c, item, "×", 0, 0, UDim2.fromOffset(30, 30), 30, function()
                self:Close()
            end)
            b.Position = UDim2.new(1, -36, 0, 6)
            major(c, b)
            local sec = o.Duration or 4
            if sec > 0 then
                task.delay(sec, function()
                    if g == generation then
                        self:Close()
                    end
                end)
            end
        end
        a.Trigger = major(
            c,
            button(
                c,
                a.Root,
                o.TriggerText or "Show notification",
                0,
                0,
                UDim2.fromScale(1, 1),
                36,
                function()
                    a:Show()
                end
            )
        )
        c:connect(a.Root, a.Root.Destroying, function()
            a:Close()
        end)
        if o.DefaultOpen then
            a:Show()
        end
        return a
    end
    -- Two-click inclusive date range; chronologically normalizes reverse selections.
    function M.DateRangePicker(c, p, o)
        o = table.clone(o or {})
        o.Width = o.Width or 320
        o.Height = o.Height or 308
        local startDate, endDate
        local function assign(first, last)
            assert(not first or parse(first), "invalid Start date")
            assert(not last or (first and parse(last)), "invalid End date")
            if last and last < first then
                first, last = last, first
            end
            startDate, endDate = first, last
        end
        local init = o.Value or {}
        assign(init.Start, init.End)
        local function summary()
            if not startDate then
                return o.TriggerText or "Choose date range"
            end
            return startDate .. " – " .. (endDate or "…")
        end
        local a = owner(c, p, o, "Date range")
        a.Trigger = major(
            c,
            button(c, a.Root, summary(), 0, 0, UDim2.fromScale(1, 1), 36, function()
                a:Open()
            end)
        )
        portal(c, a, o, function(card, self)
            local first = nil
            local prompt = caption(c, card, "Choose the start date", 8, 2, nil, 26)
            local cal = M.Calendar(c, card, {
                Value = startDate,
                OnChanged = function(v)
                    if not first then
                        first = v
                        prompt.Text = "From " .. v .. " · Choose the end date"
                        return
                    end
                    assign(first, v)
                    self.Trigger.Text = summary()
                    self:Close()
                    if o.OnChanged then
                        c:emit(o.OnChanged, { Start = startDate, End = endDate })
                    end
                end,
            })
            cal.Root.Position = UDim2.fromOffset(8, 32)
            cal.Root.Size = UDim2.new(1, -16, 0, 260)
        end, "menu")
        function a:GetValue()
            return { Start = startDate, End = endDate }
        end
        function a:SetValue(v)
            v = v or {}
            assign(v.Start, v.End)
            self.Trigger.Text = summary()
            if self:IsOpen() then
                self:Close()
                self:Open()
            end
        end
        if o.DefaultOpen then
            a:Open()
        end
        return a
    end
    M.Dialog = M.Modal
    M.ContextMenuBox = M.ContextMenu
    M.DropdownMenu = M.Dropdown
    M.FileDropzone = M.FileUpload
    M.ToastCard = M.Toast
    return M

end)())

-- ===== Charts =====
register((function()
    -- Native charts. All coordinates below are pixels in the current plot rectangle.
    local M = {}
    local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
    local colors = { "Chart1", "Chart2", "Chart3", "Chart4", "Chart5", "Secondary" }
    local function num(v, d)
        return type(v) == "number" and v == v and abs(v) < math.huge and v or d
    end
    -- Uniform-spacing monotone cubic interpolation, with harmonic tangents.
    -- Opposing secants imply an extremum and therefore zero tangent.
    local function tangent(a, b)
        if a * b <= 0 then
            return 0
        end
        return 2 * a * b / (a + b)
    end
    local function curve(y0, y1, y2, y3, t)
        local d = y2 - y1
        local m1 = tangent(y1 - y0, d)
        local m2 = tangent(d, y3 - y2)
        local t2, t3 = t * t, t * t * t
        local y = (2 * t3 - 3 * t2 + 1) * y1
            + (t3 - 2 * t2 + t) * m1
            + (-2 * t3 + 3 * t2) * y2
            + (t3 - t2) * m2
        return math.clamp(y, math.min(y1, y2), math.max(y1, y2))
    end

    local function make(kind, ctx, parent, o)
        o = o or {}
        local root = ctx:frame(parent, {
            Name = kind,
            Size = UDim2.new(1, 0, 0, math.clamp(num(o.Height or o.height, 270), 100, 600)),
            ClipsDescendants = true,
        }, "Surface")
        ctx:radius(root, 12)
        ctx:stroke(root, "Border")
        local heading = ctx:text(root, tostring(o.Title or o.title or kind), {
            Name = "ChartTitle",
            Position = UDim2.fromOffset(16, 12),
            Size = UDim2.new(1, -32, 0, 20),
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Text")
        if ctx.font then
            ctx:font(heading, "SemiBold")
        end
        local subtitle, metric, trend, trendText, gaugeStatus, gaugeStatusText
        if o.Subtitle then
            subtitle = ctx:text(root, tostring(o.Subtitle), {
                Name = "ChartSubtitle",
                Position = UDim2.fromOffset(16, 34),
                Size = UDim2.new(1, -32, 0, 18),
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Muted")
        end
        if o.Metric then
            metric = ctx:text(root, tostring(o.Metric), {
                Name = "ChartMetric",
                Position = UDim2.fromOffset(16, 52),
                Size = UDim2.fromOffset(142, 32),
                TextSize = 24,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, "Text")
            if ctx.font then
                ctx:font(metric, "SemiBold")
            end
            if o.Trend then
                local tone = tostring(o.Trend):sub(1, 1) == "-" and "Danger" or "Success"
                trend = ctx:frame(root, {
                    Name = "ChartTrend",
                    Position = UDim2.fromOffset(161, 57),
                    Size = UDim2.fromOffset(70, 20),
                    BackgroundTransparency = 0.9,
                }, tone)
                ctx:radius(trend, 10)
                trendText = ctx:text(trend, tostring(o.Trend), {
                    Name = "ChartTrendText",
                    Size = UDim2.fromScale(1, 1),
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Center,
                }, tone)
                if ctx.font then
                    ctx:font(trendText, Enum.Font.GothamMedium)
                end
            end
        end
        if kind == "GaugeChart" then
            gaugeStatus = ctx:frame(root, {
                Name = "GaugeStatus",
                Position = UDim2.new(1, -108, 0, 13),
                Size = UDim2.fromOffset(92, 20),
                BackgroundTransparency = 0.9,
                Visible = false,
            }, "Muted")
            ctx:radius(gaugeStatus, 6)
            gaugeStatusText = ctx:text(gaugeStatus, "", {
                Name = "GaugeStatusText",
                Size = UDim2.fromScale(1, 1),
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Muted")
        end
        local headerHeight = o.Metric and 94 or o.Subtitle and 61 or 46
        local hairline = ctx:frame(root, {
            Name = "ChartHeaderRule",
            Position = UDim2.new(0, 16, 0, headerHeight - 5),
            Size = UDim2.new(1, -32, 0, 1),
            BackgroundTransparency = 0.35,
            Visible = metric ~= nil,
        }, "Border")
        local plot = ctx:frame(root, {
            Name = "Plot",
            Position = UDim2.fromOffset(12, headerHeight),
            Size = UDim2.new(1, -24, 1, -headerHeight - 26),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, "Surface")
        local tip = ctx:text(root, "", {
            Name = "ChartReadout",
            Position = UDim2.new(0, 16, 1, -23),
            Size = UDim2.new(1, -32, 0, 18),
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local h = { Root = root }
        local data = o.Data or o.data or {}
        if kind == "GaugeChart" and type(data) == "table" and #data == 0 then
            data = { o.Value or o.value or 0 }
        end
        local layer, hits, pending, dead = nil, {}, false, false
        local revision, lastRevision, lastW, lastH = 0, -1, nil, nil
        local cursor, marker, queue, center, hoverTip
        local centerCaption, centerDefault, captionDefault, specialHit, decorateHover, activeRow, idleReadout
        local discreteGroups, groupMeta, groupHitIndex
        local smoothChart = kind == "AreaChart" or kind == "LineChart"
        local continuous = smoothChart and o.HoverMode ~= "Nearest"
        local tracks, hoverSeries = {}, {}
        local hoverState = { Active = false }
        local plotLeft, plotRight, plotTop, plotBottom = 0, 0, 0, 0
        local keyConnection, keyIndex
        local tooltipW, tooltipH
        local function hideHover()
            hoverState.Active = false
            if center and center.Parent then
                center.Text = centerDefault or center.Text
            end
            if centerCaption and centerCaption.Parent then
                centerCaption.Text = captionDefault or centerCaption.Text
            end
            if decorateHover then
                decorateHover(nil)
            end
            if cursor and cursor.Parent then
                cursor.Visible = false
            end
            if marker and marker.Parent then
                marker.Visible = false
            end
            if hoverTip and hoverTip.Parent then
                hoverTip.Visible = false
            end
            if tip.Parent and tip.Text ~= "No data" then
                tip.Text = idleReadout or ""
            end
        end
        local function stopKeys()
            if keyConnection then
                keyConnection:Disconnect()
                keyConnection = nil
            end
            keyIndex = nil
        end
        local timeframeCount = 0
        local buttons, buttonOrder = {}, {}
        local currentTimeframe = o.DefaultTimeframe
        local timeGroup
        local timeframes = o.Timeframes or o.timeframes
        if type(timeframes) == "table" then
            local keys = {}
            for k in pairs(timeframes) do
                if type(k) == "string" and type(timeframes[k]) == "table" then
                    table.insert(keys, k)
                end
            end
            table.sort(keys, function(a, b)
                local x, y = tonumber(a:match("%d+")) or 0, tonumber(b:match("%d+")) or 0
                if x == y then
                    return a < b
                end
                return x < y
            end)
            timeframeCount = math.min(4, #keys)
            if not currentTimeframe or not timeframes[currentTimeframe] then
                currentTimeframe = keys[1]
            end
            if currentTimeframe then
                data = timeframes[currentTimeframe]
            end
            local defaultIndex
            for i, key in ipairs(keys) do
                if key == currentTimeframe then
                    defaultIndex = i
                    break
                end
            end
            if defaultIndex and defaultIndex > timeframeCount then
                keys[timeframeCount] = currentTimeframe
            end
            if timeframeCount > 0 then
                timeGroup = ctx:frame(
                    root,
                    { Name = "TimeframeGroup", Size = UDim2.fromOffset(timeframeCount * 43 + 6, 28) },
                    "Background"
                )
                ctx:radius(timeGroup, 8)
                ctx:stroke(timeGroup, "Border")
            end
            for i = 1, timeframeCount do
                local key = keys[i]
                local button = ctx:button(timeGroup, key, {
                    Name = "ChartTimeframe",
                    Size = UDim2.fromOffset(41, 22),
                    Position = UDim2.fromOffset(3 + (i - 1) * 43, 3),
                    TextSize = 11,
                    BackgroundTransparency = key == currentTimeframe and 0 or 1,
                }, key == currentTimeframe and "Secondary" or "Background")
                ctx:radius(button, 5)
                buttons[key] = button
                buttonOrder[i] = button
                ctx:bind(button, "TextColor3", key == currentTimeframe and "Text" or "Muted")
                ctx:connect(root, button.Activated, function()
                    h:SetTimeframe(key)
                end)
            end
        end
        local function layoutHeader()
            local w, ht = root.AbsoluteSize.X, root.AbsoluteSize.Y
            local groupW = math.min(timeframeCount * 43 + 6, math.max(30, w - 32))
            local compact = timeGroup ~= nil and w > 0 and w < groupW + 168 and ht >= 145
            local extra = compact and 31 or 0
            local gaugeVisible = gaugeStatus and not timeGroup and w >= 230
            if gaugeStatus then
                gaugeStatus.Visible = gaugeVisible == true
            end
            local reserve = timeGroup and not compact and groupW + 8 or gaugeVisible and 100 or 0
            heading.Size = UDim2.fromOffset(math.max(1, w - 32 - reserve), 20)
            if timeGroup then
                timeGroup.Size = UDim2.fromOffset(groupW, 28)
                timeGroup.Position = compact and UDim2.fromOffset(16, 35) or UDim2.new(1, -16 - groupW, 0, 10)
                local step = math.max(1, (groupW - 6) / timeframeCount)
                for i, button in ipairs(buttonOrder) do
                    local x = 3 + math.floor((i - 1) * step + 0.5)
                    local nextX = 3 + math.floor(i * step + 0.5)
                    button.Position = UDim2.fromOffset(x, 3)
                    button.Size = UDim2.fromOffset(math.max(1, nextX - x - 2), 22)
                end
            end
            if subtitle then
                subtitle.Position = UDim2.fromOffset(16, 34 + extra)
            end
            local metricY = (subtitle and 54 or 36) + extra
            if metric then
                metric.Position = UDim2.fromOffset(16, metricY)
                local metricW = math.max(48, math.min(142, w - 32 - (trend and 78 or 0)))
                metric.Size = UDim2.fromOffset(metricW, 32)
                if trend then
                    trend.Position = UDim2.fromOffset(16 + metricW + 4, metricY + 6)
                end
            end
            local target = (metric and (metricY + 40) or (subtitle and 61 + extra or 46 + extra))
            -- Preserve at least a small plot when the caller deliberately requests a tiny chart.
            headerHeight = math.min(target, math.max(40, ht - 55))
            if metric then
                metric.Visible = headerHeight >= metricY + 32
                if trend then
                    trend.Visible = metric.Visible and w >= 150
                end
            end
            if subtitle then
                subtitle.Visible = headerHeight >= 34 + extra + 18
            end
            hairline.Visible = metric ~= nil and metric.Visible
            hairline.Position = UDim2.new(0, 16, 0, headerHeight - 5)
            plot.Position = UDim2.fromOffset(12, headerHeight)
            plot.Size = UDim2.new(1, -24, 1, -headerHeight - 26)
        end
        layoutHeader()
        -- Inactive mounted tabs do not spend hundreds of GUI allocations while
        -- another tab's window is being resized. A visibility signal catches up once.
        local function visible()
            local node = root
            while node do
                if
                    node.IsA
                    and (
                        (node:IsA("GuiObject") and node.Visible == false)
                        or (node:IsA("ScreenGui") and node.Enabled == false)
                    )
                then
                    return false
                end
                node = node.Parent
            end
            return true
        end
        -- Derived area fill colors cannot be represented by a single semantic
        -- token. Keep one palette observer per rendered area chart; mutate the
        -- existing gradient strips in place instead of invalidating geometry.
        local derived, derivedTokens, unobserve = {}, {}, nil
        local function sameColor(a, b)
            return a == b or (a and b and a.R == b.R and a.G == b.G and a.B == b.B)
        end
        local function seriesColor(color)
            return typeof(color) == "Color3" and color or ctx.tokens[color] or ctx.tokens.Chart1
        end
        local function areaColors(surface, color, strength)
            local from = surface:Lerp(seriesColor(color), strength)
            local base = Color3.new(
                math.max(from.R, surface.R),
                math.max(from.G, surface.G),
                math.max(from.B, surface.B)
            )
            local function factor(value)
                return Color3.new(
                    base.R > 0 and value.R / base.R or 0,
                    base.G > 0 and value.G / base.G or 0,
                    base.B > 0 and value.B / base.B or 0
                )
            end
            return base, factor(from), factor(surface)
        end
        local function changedWrite()
            if type(ctx._themeWrites) == "number" then
                ctx._themeWrites += 1
            end
        end
        local function observeDerived()
            if unobserve or not ctx.ObservePaletteChanged then
                return
            end
            unobserve = ctx:ObservePaletteChanged(root, function(_, changedTokens)
                if dead or not layer or not layer.Parent or #derived == 0 then
                    return
                end
                local changed, relevant = {}, false
                for _, token in ipairs(changedTokens or {}) do
                    changed[token] = true
                    if token == "Surface" or derivedTokens[token] then
                        relevant = true
                    end
                end
                if not relevant then
                    return
                end
                local surface = ctx.tokens.Surface
                for _, strip in ipairs(derived) do
                    -- An explicit Color3 series remains literal; its blend still
                    -- depends on the surface. Named colors may be any valid token.
                    local token
                    if typeof(strip.Color) ~= "Color3" then
                        token = ctx.tokens[strip.Color] and strip.Color or "Chart1"
                    end
                    if
                        (changed.Surface or token and changed[token])
                        and strip.Frame.Parent == layer
                        and strip.Gradient.Parent == strip.Frame
                    then
                        local base, a, b = areaColors(surface, strip.Color, strip.Strength)
                        if not sameColor(base, strip.Base) then
                            strip.Frame.BackgroundColor3 = base
                            strip.Base = base
                            changedWrite()
                        end
                        if not sameColor(a, strip.From) or not sameColor(b, strip.To) then
                            strip.Gradient.Color = ColorSequence.new(a, b)
                            strip.From = a
                            strip.To = b
                            changedWrite()
                        end
                    end
                end
            end)
        end
        local function draw()
            if dead or not visible() then
                return
            end
            local w, ht = plot.AbsoluteSize.X, plot.AbsoluteSize.Y
            if w < 2 or ht < 2 then
                return
            end
            if w == lastW and ht == lastH and revision == lastRevision then
                return
            end
            lastW, lastH, lastRevision = w, ht, revision
            table.clear(derived)
            table.clear(derivedTokens)
            hideHover()
            if layer then
                layer:Destroy()
            end
            center = nil
            centerCaption = nil
            centerDefault = nil
            captionDefault = nil
            specialHit = nil
            decorateHover = nil
            activeRow = nil
            idleReadout = nil
            discreteGroups = nil
            groupMeta = nil
            groupHitIndex = nil
            tracks = {}
            hoverSeries = {}
            layer = ctx:frame(plot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, "Surface")
            hits = {}
            local rows = {}
            local src = type(data) == "table" and data or { data }
            local series = src.Series or src.series or o.Series
            if kind == "DepthChart" and (src.Bids or src.Asks) then
                series = {
                    { Name = "Bid", Data = src.Bids or {}, Color = "Success" },
                    { Name = "Ask", Data = src.Asks or {}, Color = "Danger" },
                }
            end
            local limit = kind == "HeatmapChart" and 128 or 48
            local function push(item, i)
                local t = type(item) == "table" and item or {}
                local v = num(
                    t.value or t.Value,
                    num(
                        t.count
                            or t.Count
                            or t.totalVolume
                            or t.TotalVolume
                            or t.y
                            or t.close
                            or t.Close
                            or item,
                        0
                    )
                )
                local label = tostring(t.label or t.Label or t.name or t.Name or t.date or i)
                local c = t.color or t.Color or colors[1 + (i - 1) % #colors]
                table.insert(rows, { v = v, label = label, c = c, t = t })
            end
            if kind == "HeatmapChart" and type(src[1]) == "table" and src[1][1] ~= nil then
                for y, row in ipairs(src) do
                    if #rows >= limit then
                        break
                    end
                    if type(row) == "table" then
                        for x, v in ipairs(row) do
                            if #rows >= limit then
                                break
                            end
                            push({
                                label = tostring((o.RowLabels or {})[y] or y)
                                    .. " · "
                                    .. tostring((o.ColumnLabels or {})[x] or x),
                                value = v,
                                x = x,
                                yIndex = y,
                            }, #rows + 1)
                        end
                    end
                end
            else
                for i = 1, math.min(#src, limit) do
                    push(src[i], i)
                end
            end
            local n = #rows
            tip.Text = n == 0 and not series and "No data" or ""
            if n == 0 and not series then
                return
            end
            local function rect(x, y, a, b, col, rot, alpha, z)
                local custom = typeof(col) == "Color3"
                local token = type(col) == "string" and ctx.tokens[col] and col or "Primary"
                local props = {
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(x, y),
                    Size = UDim2.fromOffset(math.max(1, a), math.max(1, b)),
                    Rotation = rot or 0,
                    BackgroundTransparency = alpha or 0,
                    ZIndex = z or 1,
                }
                if custom then
                    props.BackgroundColor3 = col
                    return ctx:create("Frame", layer, props)
                end
                return ctx:frame(layer, props, token)
            end
            local function line(x, y, X, Y, col, thick, z)
                local dx, dy = X - x, Y - y
                local len = math.sqrt(dx * dx + dy * dy)
                return rect(
                    (x + X - len) / 2,
                    (y + Y - thick) / 2,
                    len,
                    thick,
                    col,
                    math.deg(math.atan2(dy, dx)),
                    0,
                    z
                )
            end
            local function hit(x, y, r, extra, a, b)
                table.insert(
                    hits,
                    { x = x, y = y, a = a, b = b, s = r.label .. ": " .. (extra or tostring(r.v)), r = r }
                )
            end
            local lo, hi = 0, 0
            for _, r in ipairs(rows) do
                lo = math.min(lo, r.v, num(r.t.low or r.t.Low, r.v))
                hi = math.max(hi, r.v, num(r.t.high or r.t.High, r.v))
            end
            if kind == "CandlestickChart" and n > 0 then
                lo = math.huge
                hi = -math.huge
                for _, r in ipairs(rows) do
                    local t = r.t
                    lo = math.min(lo, r.v, num(t.low or t.Low, r.v), num(t.open or t.Open, r.v))
                    hi = math.max(hi, r.v, num(t.high or t.High, r.v), num(t.open or t.Open, r.v))
                end
                local span = math.max(1, hi - lo) * 0.05
                lo = lo - span
                hi = hi + span
            end
            if hi == lo then
                hi = lo + 1
            end
            local left, right, top, bottom = 0, w, 3, ht - 3
            local cartesian = kind == "AreaChart"
                or kind == "LineChart"
                or kind == "BarChart"
                or kind == "DepthChart"
                or kind == "CandlestickChart"
            if cartesian then
                left, right, top, bottom = math.min(48, w * 0.19), w - 12, (series and 23 or 12), ht - 23
            end
            if bottom < top then
                bottom = top + 1
            end
            if right < left then
                right = left + 1
            end
            local pw = right - left
            plotLeft, plotRight, plotTop, plotBottom = left, right, top, bottom
            local function seriesX(i, count)
                if smoothChart then
                    return count <= 1 and left + pw / 2 or left + (i - 1) * pw / (count - 1)
                end
                return left + (i - 0.5) * pw / math.max(1, count)
            end
            local function registerTrack(points, name, index)
                if #points == 0 then
                    return
                end
                tracks[#tracks + 1] =
                    { Points = points, Name = tostring(name or "Value"), SeriesIndex = index }
                hoverSeries[#hoverSeries + 1] = { Name = tostring(name or "Value"), SeriesIndex = index }
            end
            local tickCount = 4
            local function niceScale()
                local target = math.max(1e-12, hi - lo) / 4
                local power = 10 ^ math.floor(math.log10(target))
                local ratio = target / power
                local step = power
                    * (ratio <= 1 and 1 or ratio <= 2 and 2 or ratio <= 2.5 and 2.5 or ratio <= 5 and 5 or 10)
                lo = math.floor(lo / step) * step
                hi = math.ceil(hi / step) * step
                if hi <= lo then
                    hi = lo + step
                end
                tickCount = math.clamp(math.floor((hi - lo) / step + 0.5), 1, 6)
            end
            local function yy(v)
                return top + (bottom - top) * (1 - (v - lo) / (hi - lo))
            end
            local function label(value, x, y, width, height, align)
                local obj = ctx:text(layer, tostring(value), {
                    Position = UDim2.fromOffset(x, y),
                    Size = UDim2.fromOffset(width, height),
                    TextSize = 10,
                    ZIndex = 2,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = align or Enum.TextXAlignment.Center,
                }, "Muted")
                obj.BackgroundTransparency = 1
                return obj
            end
            local function axisValue(v)
                if type(o.AxisFormatter) == "function" then
                    local ok, result = pcall(o.AxisFormatter, v)
                    if ok and result ~= nil then
                        return tostring(result)
                    end
                end
                local mag = abs(v)
                local unit, div = "", 1
                if mag >= 1e12 then
                    unit, div = "T", 1e12
                elseif mag >= 1e9 then
                    unit, div = "B", 1e9
                elseif mag >= 1e6 then
                    unit, div = "M", 1e6
                elseif mag >= 1e3 then
                    unit, div = "k", 1e3
                end
                if div > 1 then
                    return (string.format("%.2f", v / div):gsub("0+$", ""):gsub("%.$", "")) .. unit
                end
                return string.format("%.3g", v)
            end
            local function grid(records)
                for i = 0, tickCount do
                    local y = top + (bottom - top) * i / tickCount
                    rect(left, y, pw, 1, "Border", 0, 0.42, 2)
                    local tick = label(
                        axisValue(hi - (hi - lo) * i / tickCount),
                        0,
                        y - 7,
                        math.max(1, left - 6),
                        14,
                        Enum.TextXAlignment.Right
                    )
                    tick.Name = "YAxisLabel"
                end
                local count = #records
                local ticks = math.min(10, count, math.max(1, math.floor(pw / 76)))
                for j = 1, ticks do
                    local i = math.floor(1 + (count - 1) * (j - 1) / math.max(1, ticks - 1) + 0.5)
                    local xx = seriesX(i, count)
                    local t = records[i].t
                    local value = t.label or t.Label or t.date or i
                    local tw = math.min(76, pw / math.max(1, ticks))
                    local tick =
                        label(value, math.clamp(xx - tw / 2, 0, math.max(0, w - tw)), bottom + 6, tw, 14)
                    tick.Name = "XAxisLabel"
                end
            end
            -- Each interval is subdivided into 2–10 monotone microsegments. Limit
            -- total to 160 per series (and overall 640) even for very large plots.
            local function smooth(points, c, fill, dash)
                if #points == 1 then
                    ctx:radius(rect(points[1].x - 3, points[1].y - 3, 6, 6, c, 0, 0, 3), 3)
                    return
                end
                if #points < 2 then
                    return
                end
                local segments = math.clamp(math.floor(160 / (#points - 1)), 2, 10)
                for i = 1, #points - 1 do
                    local a, b = points[i], points[i + 1]
                    local py = points[math.max(1, i - 1)].y
                    local ny = points[math.min(#points, i + 2)].y
                    local per = math.min(segments, math.max(2, math.ceil(abs(b.x - a.x) / 4)))
                    local prevX, prevY = a.x, a.y
                    for j = 1, per do
                        local f = j / per
                        local x = a.x + (b.x - a.x) * f
                        local y = curve(py, a.y, b.y, ny, f)
                        if fill then
                            local z = yy(0)
                            local my = (prevY + y) * 0.5
                            -- Adjacent opaque, pre-blended gradient strips avoid the dark/bright seams
                            -- of overlapping alpha-composited frames. Use a common horizontal pixel
                            -- partition; both the fill and its baseline have identical backing colors.
                            local sx, ex = math.floor(prevX + 0.5), math.floor(x + 0.5)
                            if ex > sx then
                                local surface = ctx.tokens.Surface
                                if
                                    typeof(surface) == "Color3"
                                    and typeof(seriesColor(c)) == "Color3"
                                    and ColorSequence
                                then
                                    local strength = 0.12
                                        + 0.15 * math.clamp(abs(z - my) / math.max(1, bottom - top), 0, 1)
                                    -- UIGradient multiplies its background. Component-wise max
                                    -- lets both preblended endpoints be represented exactly.
                                    local base, a, b = areaColors(surface, c, strength)
                                    local col =
                                        rect(sx, math.min(z, my), ex - sx + 0.2, abs(z - my), base, 0, 0, 1)
                                    col.Name = "AreaFillStrip"
                                    local gradient = ctx:create("UIGradient", col, {
                                        Name = "AreaFillGradient",
                                        Rotation = my < z and 90 or -90,
                                        Color = ColorSequence.new(a, b),
                                    })
                                    derived[#derived + 1] = {
                                        Frame = col,
                                        Gradient = gradient,
                                        Color = c,
                                        Strength = strength,
                                        Base = base,
                                        From = a,
                                        To = b,
                                    }
                                    if typeof(c) ~= "Color3" then
                                        derivedTokens[ctx.tokens[c] and c or "Chart1"] = true
                                    end
                                    observeDerived()
                                else
                                    local col = rect(sx, math.min(z, my), ex - sx, abs(z - my), c, 0, 0.76, 1)
                                    if NumberSequence then
                                        ctx:create("UIGradient", col, {
                                            Rotation = my < z and 90 or -90,
                                            Transparency = NumberSequence.new(0, 1),
                                        })
                                    end
                                end
                            end
                        end
                        if not dash or j % 4 <= 1 then
                            local dx, dy = x - prevX, y - prevY
                            local len = math.sqrt(dx * dx + dy * dy)
                            if len > 0.001 then
                                -- Half-pixel overlap eliminates joins without a UICorner per segment.
                                rect(
                                    (prevX + x - len - 1) / 2,
                                    (prevY + y - 2.5) / 2,
                                    len + 1,
                                    2.5,
                                    c,
                                    math.deg(math.atan2(dy, dx)),
                                    0,
                                    3
                                )
                            end
                        end
                        prevX, prevY = x, y
                    end
                end
            end
            local cx, cy, rr = w / 2, ht / 2, math.min(w, ht) * 0.43
            if kind == "DonutChart" or kind == "RadialChart" then
                -- Same measured source structure as Ethereal: circular readout and
                -- compact legend at wide widths; centered ring with legend below
                -- on sufficiently tall narrow charts. No ambiguous hover in hole.
                local donut = kind == "DonutChart"
                local prefix = donut and "Donut" or "Radial"
                local count = math.min(n, donut and 6 or 5)
                local total = 0
                for _, r in ipairs(rows) do
                    total += math.max(0, r.v)
                end
                local max = math.max(1e-9, num(o.Max, 100))
                local side = w >= 330 and ht >= 94
                local below = not side and ht >= 150 and w >= 118
                local legendCount = count
                if below then
                    legendCount = math.min(count, math.max(1, math.floor((ht - 90) / 25)))
                end
                local ringH = below and ht - legendCount * 25 - 8 or ht
                local ringW = side and math.max(108, math.min(w * 0.48, w - 144)) or w
                local outer = math.max(1, math.min(82, ringW / 2 - 9, ringH / 2 - 6))
                cx = side and math.floor(ringW / 2) or math.floor(w / 2)
                cy = math.floor(ringH / 2)
                local thickness = donut and math.max(2, outer * 0.24)
                    or math.max(1, math.min(10, outer * 0.50 / math.max(1, count)))
                rr = outer - thickness / 2
                if rr < 5 then
                    tip.Text = "Expand chart to view ring"
                    return
                end
                local function display(v)
                    local formatted
                    if type(o.ValueFormatter) == "function" then
                        local ok, result = pcall(o.ValueFormatter, v)
                        if ok and result ~= nil then
                            formatted = tostring(result)
                        end
                    end
                    if not formatted then
                        if abs(v) < 1e12 and v % 1 == 0 then
                            local raw = string.format("%.0f", v)
                            local rev = raw:reverse()
                                :gsub("(%d%d%d)", "%1,")
                                :reverse()
                                :gsub("^,", "")
                                :gsub("^-,", "-")
                            formatted = rev
                        else
                            formatted = string.format("%.4g", v)
                        end
                    end
                    return formatted .. tostring(o.Unit or "")
                end
                local function share(v)
                    return total > 0 and math.max(0, v) / total * 100 or 0
                end
                local function percent(v)
                    return string.format("%.1f%%", v):gsub("%.0%%", "%%")
                end
                local shareMode = donut and o.CenterMode == "Share"
                local inner = donut and rr - thickness / 2
                    or rr - (count - 1) * (thickness + math.max(2, outer * 0.04)) - thickness / 2
                local textW = math.max(1, math.floor(math.min(2 * inner * 0.82, ringW - 12)))
                local centerHolder = ctx:frame(layer, {
                    Name = "RingCenter",
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromOffset(cx, cy),
                    Size = UDim2.fromOffset(textW, math.max(1, math.min(42, inner * 1.2))),
                    ZIndex = 3,
                    Active = false,
                }, "Surface")
                centerDefault = if donut
                    then (shareMode and percent(total > 0 and 100 or 0) or display(total))
                    else display(rows[1].v)
                captionDefault = if donut
                    then (o.CenterLabel or (shareMode and "Total share" or "Total"))
                    else (o.CenterLabel or ("/ " .. string.format("%g", max)))
                local captionH = inner >= 18 and 12 or 0
                center = ctx:text(centerHolder, centerDefault, {
                    Name = prefix .. "CenterValue",
                    Position = UDim2.fromScale(0, 0),
                    Size = UDim2.new(1, 0, 1, -captionH),
                    TextScaled = true,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    ZIndex = 4,
                }, "Text")
                ctx:create("UITextSizeConstraint", center, { MinTextSize = 7, MaxTextSize = 24 })
                if ctx.font then
                    ctx:font(center, "SemiBold")
                end
                centerCaption = ctx:text(centerHolder, captionDefault, {
                    Name = prefix .. "CenterCaption",
                    Position = UDim2.new(0, 0, 1, -captionH),
                    Size = UDim2.new(1, 0, 0, captionH),
                    Visible = captionH > 0,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    ZIndex = 4,
                }, "Muted")
                local entries, legendRows = {}, {}
                local function arc(radius, thick, a, span, col, steps)
                    if span <= 0 then
                        return
                    end
                    for j = 1, steps do
                        local theta = a + (j - 0.5) * span / steps
                        local x, y = cx + radius * cos(theta), cy + radius * sin(theta)
                        local len = 2 * (radius + thick / 2) * math.tan(span / steps / 2) + 0.45
                        local seg = rect(x - len / 2, y - thick / 2, len, thick, col, math.deg(theta) + 90)
                        seg.Name = prefix .. "Arc"
                    end
                end
                if donut then
                    if total <= 0 then
                        arc(rr, thickness, -pi / 2, 2 * pi, "Border", 64)
                    end
                    local begin = 0
                    for i, r in ipairs(rows) do
                        local fraction = share(r.v) / 100
                        local sweep = fraction * 2 * pi
                        if fraction > 0 then
                            arc(
                                rr,
                                thickness,
                                -pi / 2 + begin,
                                sweep,
                                r.c,
                                math.clamp(
                                    math.ceil(fraction * math.min(144, math.ceil(rr * 2 * pi / 3))),
                                    1,
                                    144
                                )
                            )
                        end
                        local theta = -pi / 2 + begin + sweep / 2
                        hit(
                            cx + rr * cos(theta),
                            cy + rr * sin(theta),
                            r,
                            display(r.v) .. " · " .. percent(fraction * 100)
                        )
                        entries[#entries + 1] =
                            { index = #hits, start = begin, finish = begin + sweep, row = r }
                        begin += sweep
                    end
                else
                    for i = 1, count do
                        local r = rows[i]
                        local radius = rr - (i - 1) * (thickness + math.max(2, outer * 0.04))
                        local f = math.clamp(r.v / max, 0, 1)
                        local sweep = f * 2 * pi
                        if radius >= 2 then
                            -- Draw disjoint active and inactive arcs; no duplicate track objects.
                            local samples = math.clamp(math.ceil(2 * pi * radius / 4.5), 24, 72)
                            arc(radius, thickness, -pi / 2, sweep, r.c, math.max(1, math.ceil(f * samples)))
                            arc(
                                radius,
                                thickness,
                                -pi / 2 + sweep,
                                2 * pi - sweep,
                                "Border",
                                math.max(1, math.ceil((1 - f) * samples))
                            )
                            hit(cx + radius, cy, r, display(r.v) .. " · " .. percent(f * 100))
                            entries[#entries + 1] = { index = #hits, radius = radius, row = r }
                        end
                    end
                end
                local legendX = side and ringW + 6 or 8
                local legendW = math.min(285, math.max(1, w - legendX - 6))
                if side then
                    legendX = math.floor(ringW + (w - ringW - legendW) / 2)
                elseif below then
                    legendX = math.floor((w - legendW) / 2)
                end
                local actualCount = side and math.min(count, math.max(1, math.floor((ht - 2) / 28)))
                    or legendCount
                if side or below then
                    local rowH = side and 28 or 25
                    local y0 = side and math.max(1, math.floor((ht - actualCount * rowH) / 2)) or ringH + 4
                    for i = 1, actualCount do
                        local r = rows[i]
                        local y = y0 + (i - 1) * rowH
                        local row = ctx:frame(layer, {
                            Name = prefix .. "LegendRow",
                            Position = UDim2.fromOffset(legendX, y),
                            Size = UDim2.fromOffset(legendW, rowH - 3),
                            BackgroundTransparency = 0.88,
                        }, "Secondary")
                        ctx:radius(row, 6)
                        local dotProps = {
                            Name = prefix .. "LegendDot",
                            Position = UDim2.fromOffset(8, 7),
                            Size = UDim2.fromOffset(8, 8),
                        }
                        local dot
                        if typeof(r.c) == "Color3" then
                            dotProps.BackgroundColor3 = r.c
                            dot = ctx:create("Frame", row, dotProps)
                            dot.BorderSizePixel = 0
                        else
                            dot = ctx:frame(row, dotProps, ctx.tokens[r.c] and r.c or "Primary")
                        end
                        ctx:radius(dot, 4)
                        local valueW = math.min(92, math.max(1, math.floor(legendW * 0.39)))
                        local name = ctx:text(row, r.label, {
                            Name = prefix .. "LegendLabel",
                            Position = UDim2.fromOffset(22, 2),
                            Size = UDim2.new(1, -30 - valueW, 0, 18),
                            TextSize = 11,
                        }, "Muted")
                        local val = ctx:text(
                            row,
                            donut and (shareMode and percent(share(r.v)) or display(r.v))
                                or percent(math.clamp(r.v / max, 0, 1) * 100),
                            {
                                Name = prefix .. "LegendValue",
                                Position = UDim2.new(1, -valueW - 7, 0, 2),
                                Size = UDim2.fromOffset(valueW, 18),
                                TextSize = 11,
                                TextXAlignment = Enum.TextXAlignment.Right,
                            },
                            "Text"
                        )
                        if ctx.font then
                            ctx:font(val, "SemiBold")
                        end
                        if not donut and rowH >= 25 then
                            local base = ctx:frame(
                                row,
                                { Position = UDim2.new(0, 22, 1, -4), Size = UDim2.new(1, -30, 0, 2) },
                                "Border"
                            )
                            local fillProps = {
                                Name = "RadialLegendFill",
                                Size = UDim2.fromScale(math.clamp(r.v / max, 0, 1), 1),
                            }
                            if typeof(r.c) == "Color3" then
                                fillProps.BackgroundColor3 = r.c
                                fillProps.BorderSizePixel = 0
                                ctx:create("Frame", base, fillProps)
                            else
                                ctx:frame(
                                    base,
                                    fillProps,
                                    type(r.c) == "string" and ctx.tokens[r.c] and r.c or "Primary"
                                )
                            end
                        end
                        for _, entry in ipairs(entries) do
                            if entry.row == r then
                                legendRows[entry.index] = {
                                    node = row,
                                    x = legendX,
                                    y = y,
                                    w = legendW,
                                    h = rowH - 3,
                                }
                                break
                            end
                        end
                    end
                end
                specialHit = function(x, y)
                    for i, lr in pairs(legendRows) do
                        if x >= lr.x and x <= lr.x + lr.w and y >= lr.y and y <= lr.y + lr.h then
                            return hits[i], i
                        end
                    end
                    local dx, dy = x - cx, y - cy
                    local radius = math.sqrt(dx * dx + dy * dy)
                    if donut then
                        if abs(radius - rr) > thickness / 2 + 2 then
                            return nil
                        end
                        local a = (math.atan2(dy, dx) + pi / 2) % (2 * pi)
                        for _, entry in ipairs(entries) do
                            if a >= entry.start and a < entry.finish then
                                return hits[entry.index], entry.index
                            end
                        end
                    else
                        for _, entry in ipairs(entries) do
                            if abs(radius - entry.radius) <= thickness / 2 + 1 then
                                return hits[entry.index], entry.index
                            end
                        end
                    end
                end
                decorateHover = function(index)
                    if activeRow == index then
                        return
                    end
                    if activeRow and legendRows[activeRow] then
                        local node = legendRows[activeRow].node
                        if ctx.Tween then
                            ctx:Tween(node, { BackgroundTransparency = 0.88 }, 0)
                        else
                            node.BackgroundTransparency = 0.88
                        end
                    end
                    activeRow = index
                    if index then
                        local r = hits[index].r
                        if legendRows[index] then
                            local node = legendRows[index].node
                            if ctx.Tween then
                                ctx:Tween(node, { BackgroundTransparency = 0.28 }, 0.12)
                            else
                                node.BackgroundTransparency = 0.28
                            end
                        end
                        if center then
                            center.Text = donut and (shareMode and percent(share(r.v)) or display(r.v))
                                or display(r.v)
                        end
                        if centerCaption then
                            centerCaption.Text = r.label
                        end
                    end
                end
            elseif kind == "GaugeChart" then
                -- Allocate the baseline and value inside the plot. No rotated arc or tick
                -- is allowed to consume the footer or extend outside the plot bounds.
                if w < 48 or ht < 36 then
                    tip.Text = "Expand chart to view gauge"
                    return
                end
                local min, max = num(o.Min or o.min, 0), num(o.Max or o.max, 100)
                if max <= min then
                    max = min + 1
                end
                local value = rows[1].v
                local fraction = math.clamp((value - min) / (max - min), 0, 1)
                local detailed = w >= 180 and ht >= 100
                local gutter = detailed and 24 or 10
                local footer = detailed and 36 or 20
                local outer = math.min(94, w / 2 - gutter, ht - footer - gutter - 2)
                if outer < 5 then
                    tip.Text = "Expand chart to view gauge"
                    return
                end
                local cy = math.floor((ht - footer + outer + gutter) / 2)
                local thickness = math.clamp(outer * 0.16, 2, 14)
                local rr = outer - thickness / 2 - 2
                local steps = math.clamp(math.ceil(rr * math.pi / 3), 24, 80)
                local thresholds = o.Thresholds or { 0.6, 0.8 }
                local low = math.clamp(num(thresholds[1], 0.6), 0, 1)
                local high = math.clamp(num(thresholds[2], 0.85), low, 1)
                if gaugeStatus then
                    local tone = fraction < low and "Success" or fraction < high and "Warning" or "Danger"
                    gaugeStatusText.Text = tostring(
                        o.StatusLabel
                            or (fraction < low and "Normal" or fraction < high and "Elevated" or "Critical")
                    )
                    ctx:bind(gaugeStatus, "BackgroundColor3", tone)
                    ctx:bind(gaugeStatusText, "TextColor3", tone)
                end
                for j = 1, steps do
                    local f = (j - 0.5) / steps
                    local a = pi + pi * f
                    local x, y = cx + rr * cos(a), cy + rr * sin(a)
                    local color = f < low and "Success" or f < high and "Warning" or "Danger"
                    local arc = (rr + thickness / 2) * pi / steps + 0.75
                    local segment = rect(
                        x - arc / 2,
                        y - thickness / 2,
                        arc,
                        thickness,
                        color,
                        math.deg(a) + 90,
                        if f <= fraction then 0.05 else 0.58,
                        2
                    )
                    segment.Name = "GaugeArc"
                end
                local count = detailed and 4 or 2
                for j = 0, count do
                    local f = j / count
                    local a = pi + pi * f
                    local ux, uy = cos(a), sin(a)
                    local tickR = outer + 2
                    local tickEnd = outer + (detailed and 5 or 3)
                    local dx, dy = (tickEnd - tickR) * ux, (tickEnd - tickR) * uy
                    local tick = rect(
                        cx + (tickR + tickEnd) * ux / 2 - math.sqrt(dx * dx + dy * dy) / 2,
                        cy + (tickR + tickEnd) * uy / 2 - 0.5,
                        math.sqrt(dx * dx + dy * dy),
                        1,
                        "Muted",
                        math.deg(a),
                        0.25,
                        2
                    )
                    tick.Name = "GaugeTick"
                    if detailed or j == 0 or j == count then
                        local tw = detailed and 38 or 22
                        local tx = cx + (outer + 10) * ux - tw / 2
                        local ty = cy + (outer + 10) * uy - 6
                        local scale = label(
                            string.format("%.3g", min + (max - min) * f),
                            math.clamp(tx, 0, w - tw),
                            math.clamp(ty, 0, ht - 12),
                            tw,
                            12
                        )
                        scale.Name = "GaugeScale"
                    end
                end
                local a = pi + pi * fraction
                local ux, uy = cos(a), sin(a)
                local dx, dy = ux * rr * 0.76, uy * rr * 0.76
                local len = math.sqrt(dx * dx + dy * dy)
                local needle = rect(cx + dx / 2 - len / 2, cy + dy / 2 - 1, len, 2, "Text", math.deg(a), 0, 3)
                needle.Name = "GaugeNeedle"
                local arrow = math.min(7, rr * 0.18)
                for _, side in ipairs({ -1, 1 }) do
                    local x, y = cx + dx, cy + dy
                    local ex, ey =
                        x - arrow * ux + side * arrow * 0.55 * -uy, y - arrow * uy + side * arrow * 0.55 * ux
                    local ax, ay = ex - x, ey - y
                    local length = math.sqrt(ax * ax + ay * ay)
                    local head = rect(
                        (x + ex - length) / 2,
                        (y + ey - 2) / 2,
                        length,
                        2,
                        "Text",
                        math.deg(math.atan2(ay, ax)),
                        0,
                        3
                    )
                    head.Name = "GaugeNeedle"
                end
                local pivot = rect(cx - 4, cy - 4, 8, 8, "Text", 0, 0, 4)
                pivot.Name = "GaugePivot"
                ctx:radius(pivot, 4)
                local valueW = math.min(w - 4, 128)
                local valueH = detailed and 23 or 15
                local txt = ctx:text(
                    layer,
                    tostring(o.DisplayValue or rows[1].t.DisplayValue or string.format("%g", value))
                        .. tostring(o.Unit or ""),
                    {
                        Position = UDim2.fromOffset(cx - valueW / 2, math.min(ht - valueH, cy + 5)),
                        Size = UDim2.fromOffset(valueW, valueH),
                        TextSize = detailed and 19 or 12,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        ZIndex = 4,
                    },
                    "Text"
                )
                txt.Name = "GaugeValue"
                if ctx.font then
                    ctx:font(txt, "SemiBold")
                end
                if ht >= 150 and cy + valueH + 19 <= ht then
                    local l = label(
                        o.ValueCaption or "Current reading",
                        cx - valueW / 2,
                        cy + valueH + 6,
                        valueW,
                        12
                    )
                    l.Name = "GaugeCaption"
                end
                hit(cx + dx, cy + dy, rows[1], tostring(value) .. tostring(o.Unit or ""))
                specialHit = function(x, y)
                    local rx, ry = x - cx, y - cy
                    if
                        (ry <= 5 and math.sqrt(rx * rx + ry * ry) <= outer + 8)
                        or (abs(rx) <= valueW / 2 and ry >= 0 and ry <= valueH + 17)
                    then
                        return hits[1], 1
                    end
                end
            elseif kind == "RadarChart" then
                -- Shared axes and 0-to-Max scale across all series (not independently
                -- normalized), 5 concentric polygons and data-driven point labels.
                local axes = o.Axes or o.AxisLabels or {}
                local sets = {}
                if series then
                    for j = 1, math.min(4, #series) do
                        local se = series[j]
                        local values = se.Data or se.data or se.Values or se.values or {}
                        local sr = {}
                        for i = 1, math.min(12, #values) do
                            local item = values[i]
                            local t = type(item) == "table" and item or {}
                            local v = num(t.value or t.Value or item, 0)
                            sr[i] = {
                                v = v,
                                label = tostring(se.Name or se.name or j)
                                    .. " · "
                                    .. tostring(axes[i] or t.label or t.Label or i),
                                c = se.Color or se.color or colors[j],
                                t = t,
                            }
                        end
                        sets[#sets + 1] = {
                            Name = tostring(se.Name or se.name or j),
                            Rows = sr,
                            Color = se.Color or se.color or colors[j],
                        }
                    end
                else
                    sets[1] = { Name = o.SeriesName or "Value", Rows = rows, Color = o.Color or "Chart1" }
                end
                local count = math.min(12, #axes)
                for _, set in ipairs(sets) do
                    count = math.max(count, math.min(12, #set.Rows))
                end
                if count < 3 then
                    tip.Text = "Radar requires at least 3 axes"
                    return
                end
                local max = math.max(1e-9, num(o.Max, 100))
                local min = num(o.Min, 0)
                if max <= min then
                    max = min + 1
                end
                local legendH = ht >= 100 and 20 or 0
                local plotH = ht - legendH
                cx, cy = math.floor(w / 2), math.floor(plotH / 2)
                rr = math.min(115, w / 2 - 42, plotH / 2 - 21)
                if rr < 5 then
                    tip.Text = "Expand chart to view radar"
                    return
                end
                local function polar(i, rad)
                    local a = -pi / 2 + 2 * pi * (i - 1) / count
                    return cx + rad * cos(a), cy + rad * sin(a)
                end
                for level = 1, 5 do
                    for i = 1, count do
                        local x, y = polar(i, rr * level / 5)
                        local X, Y = polar(i % count + 1, rr * level / 5)
                        local seg = line(x, y, X, Y, "Border", 1)
                        seg.Name = "RadarGridLine"
                        seg.BackgroundTransparency = 0.25
                    end
                end
                for i = 1, count do
                    local x, y = polar(i, rr)
                    local spoke = line(cx, cy, x, y, "Border", 1)
                    spoke.Name = "RadarSpoke"
                    local xx, yy = polar(i, rr + 13)
                    local tw = math.min(80, math.max(28, w * 0.27))
                    local axis = axes[i] or (not series and rows[i] and rows[i].label) or i
                    local l = label(
                        axis,
                        math.clamp(xx - tw / 2, 0, math.max(0, w - tw)),
                        math.clamp(yy - 6, 0, plotH - 12),
                        tw,
                        12
                    )
                    l.Name = "RadarAxisLabel"
                end
                local function fillPolygon(points, col)
                    -- Bounded scanline fill (<=24 rows) is a light native
                    -- approximation of the reference's 20% SVG polygon fill.
                    local ymin, ymax = math.huge, -math.huge
                    for _, p in ipairs(points) do
                        ymin = math.min(ymin, p.y)
                        ymax = math.max(ymax, p.y)
                    end
                    local steps = math.max(1, math.min(24, math.ceil((ymax - ymin) / 4)))
                    local dy = (ymax - ymin) / steps
                    if dy < 0.1 then
                        return
                    end
                    for j = 1, steps do
                        local y = ymin + (j - 0.5) * dy
                        local crossings = {}
                        for i, p in ipairs(points) do
                            local q = points[i % #points + 1]
                            if (p.y <= y and y < q.y) or (q.y <= y and y < p.y) then
                                crossings[#crossings + 1] = p.x + (y - p.y) / (q.y - p.y) * (q.x - p.x)
                            end
                        end
                        table.sort(crossings)
                        for i = 1, #crossings - 1, 2 do
                            local x, X = crossings[i], crossings[i + 1]
                            if X > x then
                                local f = rect(x, y - dy / 2, X - x, dy + 0.15, col, 0, 0.84, 2)
                                f.Name = "RadarFill"
                            end
                        end
                    end
                end
                for j, set in ipairs(sets) do
                    local points = {}
                    for i, r in ipairs(set.Rows) do
                        if i <= count then
                            local x, y = polar(i, rr * math.clamp((r.v - min) / (max - min), 0, 1))
                            points[#points + 1] = { x = x, y = y, r = r }
                        end
                    end
                    if #points == count then
                        fillPolygon(points, set.Color)
                    end
                    for i, p in ipairs(points) do
                        local q = points[i + 1] or (#points == count and points[1])
                        if q then
                            local seg = line(p.x, p.y, q.x, q.y, set.Color, 2, 3)
                            seg.Name = "RadarSeriesLine"
                        end
                        local dot = rect(p.x - 3, p.y - 3, 6, 6, set.Color, 0, 0, 4)
                        dot.Name = "RadarPoint"
                        ctx:radius(dot, 3)
                        hit(p.x, p.y, p.r)
                    end
                end
                if legendH > 0 then
                    local step = math.min(128, (w - 8) / math.max(1, #sets))
                    local lx = (w - step * #sets) / 2
                    for i, set in ipairs(sets) do
                        local x = lx + (i - 1) * step
                        local dot = rect(x + 3, ht - 12, 7, 7, set.Color)
                        dot.Name = "RadarLegendDot"
                        ctx:radius(dot, 3.5)
                        local l = label(
                            set.Name,
                            x + 14,
                            ht - 17,
                            math.max(1, step - 18),
                            16,
                            Enum.TextXAlignment.Left
                        )
                        l.Name = "RadarLegendLabel"
                    end
                end
            elseif kind == "TreemapChart" then
                -- Ranked, weight-preserving binary partitions. The full leaf rectangle
                -- represents the value; a <=1px inset separates colors visually.
                local positive = {}
                local total = 0
                for i, r in ipairs(rows) do
                    if r.v > 0 then
                        r.order = i
                        table.insert(positive, r)
                        total = total + r.v
                    end
                end
                table.sort(positive, function(a, b)
                    if a.v == b.v then
                        return a.order < b.order
                    end
                    return a.v > b.v
                end)
                local function compactValue(v)
                    if v >= 1e12 then
                        return string.format("%.3gT", v / 1e12)
                    elseif v >= 1e9 then
                        return string.format("%.3gB", v / 1e9)
                    elseif v >= 1e6 then
                        return string.format("%.3gM", v / 1e6)
                    elseif v >= 1e3 then
                        return string.format("%.3gK", v / 1e3)
                    end
                    return string.format("%.3g", v)
                end
                local function split(a, b, x, y, width, height, sum)
                    if a == b then
                        local r = positive[a]
                        if width < 1 or height < 1 then
                            return
                        end
                        local tileProps = {
                            Name = "TreemapTile",
                            Position = UDim2.fromOffset(x, y),
                            Size = UDim2.fromOffset(width, height),
                            BackgroundTransparency = 0.77,
                            ClipsDescendants = true,
                        }
                        local tile
                        if typeof(r.c) == "Color3" then
                            tileProps.BackgroundColor3 = r.c
                            tileProps.BorderSizePixel = 0
                            tile = ctx:create("Frame", layer, tileProps)
                        else
                            tile = ctx:frame(
                                layer,
                                tileProps,
                                type(r.c) == "string" and ctx.tokens[r.c] and r.c or "Primary"
                            )
                        end
                        ctx:stroke(tile, "Surface")
                        -- Small blocks remain represented and inspectable but omit labels
                        -- rather than overlap adjacent areas or distort their weights.
                        local inset = width >= 120 and 8 or 4
                        local labelW = width - inset * 2
                        local display = tostring(
                            r.t.DisplayValue
                                or r.t.displayValue
                                or (compactValue(r.v) .. tostring(o.Unit or ""))
                        )
                        if width >= 46 and height >= inset + 14 then
                            local name = ctx:text(tile, r.label, {
                                Name = "TreemapLabel",
                                Position = UDim2.fromOffset(inset, inset),
                                Size = UDim2.fromOffset(labelW, 14),
                                TextSize = width >= 140 and 12 or 10,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                TextXAlignment = Enum.TextXAlignment.Left,
                            }, "Text")
                            if ctx.font then
                                ctx:font(name, Enum.Font.GothamMedium)
                            end
                        end
                        if width >= 48 and height >= inset + 33 then
                            local val = ctx:text(tile, display, {
                                Name = "TreemapValue",
                                Position = UDim2.fromOffset(inset, inset + 15),
                                Size = UDim2.fromOffset(labelW, 18),
                                TextSize = width >= 140 and 16 or 11,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                TextXAlignment = Enum.TextXAlignment.Left,
                            }, "Text")
                            if ctx.font then
                                ctx:font(val, Enum.Font.GothamMedium)
                            end
                        end
                        if width >= 100 and height >= inset + 48 then
                            ctx:text(tile, string.format("%.1f%% of total", r.v / total * 100), {
                                Position = UDim2.fromOffset(inset, inset + 34),
                                Size = UDim2.fromOffset(labelW, 14),
                                TextSize = 10,
                                TextXAlignment = Enum.TextXAlignment.Left,
                            }, "Muted")
                        end
                        hit(
                            x + width / 2,
                            y + height / 2,
                            r,
                            display .. string.format(" (%.1f%%)", r.v / total * 100),
                            width / 2,
                            height / 2
                        )
                        return
                    end
                    local k, part = a, positive[a].v
                    while k < b - 1 and abs(part + positive[k + 1].v - sum / 2) < abs(part - sum / 2) do
                        k = k + 1
                        part += positive[k].v
                    end
                    local other = sum - part
                    if other <= 0 then
                        return
                    end
                    local f = part / sum
                    if width >= height then
                        split(a, k, x, y, width * f, height, part)
                        split(k + 1, b, x + width * f, y, width * (1 - f), height, other)
                    else
                        split(a, k, x, y, width, height * f, part)
                        split(k + 1, b, x, y + height * f, width, height * (1 - f), other)
                    end
                end
                if #positive > 0 then
                    split(1, #positive, 0, 0, w, ht, total)
                end
            elseif kind == "HeatmapChart" then
                local cols = math.clamp(
                    math.floor(num(o.Columns or o.columns, math.ceil(math.sqrt(n * w / ht)))),
                    1,
                    128
                )
                if rows[1].t.yIndex then
                    cols = 0
                    for _, r in ipairs(rows) do
                        cols = math.max(cols, r.t.x)
                    end
                end
                local nr = math.ceil(n / cols)
                for _, r in ipairs(rows) do
                    nr = math.max(nr, r.t.yIndex or 1)
                end
                local rowLabels = o.RowLabels or {}
                local colLabels = o.ColumnLabels or {}
                local gutter = (#rowLabels > 0 and w >= 150) and 35 or 0
                local header = (#colLabels > 0 and ht >= 80) and 16 or 0
                local footer = ht >= 70 and w >= 126 and 22 or 0
                local availableW, availableH = w - gutter - 4, ht - header - footer - 4
                local cw = math.min(46, availableW / cols)
                local ch = math.min(22, availableH / nr)
                if cw < 2 or ch < 2 then
                    tip.Text = "Expand chart to view heatmap"
                    return
                end
                local startX = gutter + math.max(0, (availableW - cols * cw) / 2) + 2
                local startY = header + math.max(0, (availableH - nr * ch) / 2) + 2
                local low = num(o.Min, lo)
                local high = num(o.Max, hi)
                if high <= low then
                    high = low + 1
                end
                local function shade(v)
                    local f = math.clamp((v - low) / (high - low), 0, 1)
                    local level = math.floor(f * 4 + 0.5)
                    if level == 0 then
                        return "Secondary", 0.18
                    end
                    return "Chart1", ({ 0.78, 0.48, 0.17, 0 })[level]
                end
                local cellNodes = {}
                local total = 0
                for i, r in ipairs(rows) do
                    total += r.v
                    local col = (r.t.yIndex and r.t.x - 1) or ((i - 1) % cols)
                    local row = (r.t.yIndex and r.t.yIndex - 1) or math.floor((i - 1) / cols)
                    local x = startX + col * cw
                    local y = startY + row * ch
                    local gap = math.min(3, math.floor(math.min(cw, ch) / 4))
                    local token, alpha = shade(r.v)
                    local cell = rect(x + gap / 2, y + gap / 2, cw - gap, ch - gap, token, 0, alpha)
                    cell.Name = "HeatmapCell"
                    ctx:radius(cell, math.min(3, math.floor((ch - gap) / 2)))
                    local name = r.t.yIndex and r.label
                        or (
                            (#rowLabels > 0 or #colLabels > 0)
                                and tostring(rowLabels[row + 1] or row + 1) .. " · " .. tostring(
                                    colLabels[col + 1] or col + 1
                                )
                            or r.label
                        )
                    r.label = name
                    hit(x + cw / 2, y + ch / 2, r, tostring(r.v) .. tostring(o.Unit or ""), cw / 2, ch / 2)
                    cellNodes[#hits] = { node = cell, alpha = alpha }
                end
                idleReadout = string.format("%g", total) .. tostring(o.Unit or "") .. " total"
                tip.Text = idleReadout
                if gutter > 0 then
                    local skip = math.max(1, math.ceil(13 / ch))
                    for i = 1, math.min(nr, #rowLabels), skip do
                        local l = label(
                            rowLabels[i],
                            math.max(0, startX - gutter),
                            startY + (i - 1) * ch + (ch - 12) / 2,
                            gutter - 5,
                            12,
                            Enum.TextXAlignment.Right
                        )
                        l.Name = "HeatmapRowLabel"
                    end
                end
                if header > 0 then
                    local skip = math.max(1, math.ceil(26 / cw))
                    for i = 1, math.min(cols, #colLabels), skip do
                        local l = label(
                            colLabels[i],
                            startX + (i - 1) * cw,
                            math.max(0, startY - 15),
                            math.min(cw * skip, w - startX - (i - 1) * cw),
                            13
                        )
                        l.Name = "HeatmapColumnLabel"
                    end
                end
                if footer > 0 then
                    local sw = math.max(6, math.min(10, (w - 64) / 5))
                    local lx = math.max(0, w - (5 * (sw + 3) + 54))
                    local y = ht - 15
                    local less = label("Less", lx, y - 2, 26, 13)
                    less.Name = "HeatmapLegendLess"
                    for i = 0, 4 do
                        local token, alpha = shade(low + (high - low) * i / 4)
                        local tile = rect(lx + 28 + i * (sw + 3), y, sw, 10, token, 0, alpha)
                        tile.Name = "HeatmapLegendSwatch"
                        ctx:radius(tile, 2)
                    end
                    local more = label("More", lx + 28 + 5 * (sw + 3), y - 2, 25, 13)
                    more.Name = "HeatmapLegendMore"
                end
                specialHit = function(x, y)
                    for i, h in ipairs(hits) do
                        if abs(x - h.x) <= h.a and abs(y - h.y) <= h.b then
                            return h, i
                        end
                    end
                end
                decorateHover = function(index)
                    if activeRow == index then
                        return
                    end
                    if activeRow and cellNodes[activeRow] then
                        local prior = cellNodes[activeRow]
                        if ctx.Tween then
                            ctx:Tween(prior.node, { BackgroundTransparency = prior.alpha }, 0)
                        else
                            prior.node.BackgroundTransparency = prior.alpha
                        end
                    end
                    activeRow = index
                    if index and cellNodes[index] then
                        local item = cellNodes[index]
                        if ctx.Tween then
                            ctx:Tween(
                                item.node,
                                { BackgroundTransparency = math.max(0, item.alpha - 0.15) },
                                0.10
                            )
                        else
                            item.node.BackgroundTransparency = math.max(0, item.alpha - 0.15)
                        end
                    end
                end
            elseif kind == "BarChart" then
                -- Reference cohort bars: compact columns grouped by category,
                -- stable per-series colors and a real comparative tooltip.
                local sets = {}
                local count = 0
                if series then
                    for j = 1, math.min(4, #series) do
                        local se = series[j]
                        local values = se.Data or se.data or {}
                        local sr = {}
                        for i = 1, math.min(36, #values) do
                            local item = values[i]
                            local t = type(item) == "table" and item or {}
                            local v = num(t.value or t.Value or item, 0)
                            sr[i] = {
                                v = v,
                                label = tostring(t.label or t.Label or i),
                                c = se.Color or se.color or colors[j],
                                t = t,
                                Series = j,
                                Category = i,
                            }
                            lo = math.min(lo, v)
                            hi = math.max(hi, v)
                        end
                        sets[#sets + 1] = {
                            Name = tostring(se.Name or se.name or j),
                            Rows = sr,
                            Color = se.Color or se.color or colors[j],
                        }
                        count = math.max(count, #sr)
                    end
                else
                    for i, r in ipairs(rows) do
                        r.Series = 1
                        r.Category = i
                        r.c = r.t.color or r.t.Color or o.Color or "Chart1"
                    end
                    sets[1] = { Name = o.SeriesName or "Value", Rows = rows, Color = o.Color or "Chart1" }
                    count = #rows
                end
                if count == 0 then
                    tip.Text = "No data"
                    return
                end
                niceScale()
                local longest = sets[1].Rows
                for _, set in ipairs(sets) do
                    if #set.Rows > #longest then
                        longest = set.Rows
                    end
                end
                grid(longest)
                if #sets > 1 then
                    local step = math.min(132, (right - left) / #sets)
                    for j, set in ipairs(sets) do
                        local x = left + (j - 1) * step
                        local dot = rect(x + 2, 5, 8, 8, set.Color)
                        dot.Name = "ChartLegendDot"
                        ctx:radius(dot, 2)
                        local name =
                            label(set.Name, x + 15, 1, math.max(1, step - 17), 15, Enum.TextXAlignment.Left)
                        name.Name = "ChartLegendLabel"
                    end
                end
                local step = pw / count
                local groupWidth = math.min(step * 0.8, #sets * 22 + (#sets - 1) * 4)
                local gap = math.min(4, groupWidth / (math.max(1, #sets) * 5))
                local bw = math.max(1, (groupWidth - gap * (#sets - 1)) / #sets)
                local zero = yy(0)
                local base = rect(left, math.clamp(zero, top, bottom), pw, 1, "Border")
                base.Name = "BarBaseline"
                local nodes = {}
                discreteGroups = {}
                groupMeta = {}
                groupHitIndex = {}
                for i = 1, count do
                    discreteGroups[i] = {}
                    groupMeta[i] = longest[i] and longest[i].label or tostring(i)
                end
                for j, set in ipairs(sets) do
                    groupHitIndex[j] = {}
                    for i, r in ipairs(set.Rows) do
                        local mid = left + (i - 0.5) * step
                        local x = mid - groupWidth / 2 + (j - 1) * (bw + gap) + bw / 2
                        local y = yy(r.v)
                        local h = math.max(1, abs(zero - y))
                        local y0 = math.min(y, zero)
                        if y0 + h > bottom then
                            y0 = bottom - h
                        end
                        local bar = rect(x - bw / 2, y0, bw, h, r.c)
                        bar.Name = "BarColumn"
                        ctx:radius(bar, math.min(3, bw / 2))
                        hit(x, y, r, tostring(r.v) .. tostring(o.Unit or ""))
                        local idx = #hits
                        hits[idx].series = j
                        hits[idx].category = i
                        hits[idx].name = set.Name
                        nodes[idx] = { node = bar, base = 0 }
                        groupHitIndex[j][i] = idx
                        discreteGroups[i][#discreteGroups[i] + 1] = idx
                    end
                end
                specialHit = function(x, y)
                    if x < left or x > right or y < top or y > bottom then
                        return nil
                    end
                    local category = math.clamp(math.floor((x - left) / step) + 1, 1, count)
                    local best, dist
                    for _, idx in ipairs(discreteGroups[category]) do
                        local d = abs(x - hits[idx].x)
                        if not dist or d < dist then
                            best, dist = idx, d
                        end
                    end
                    if best then
                        return hits[best], best
                    end
                end
                decorateHover = function(index)
                    if activeRow == index then
                        return
                    end
                    if activeRow and nodes[activeRow] then
                        local node = nodes[activeRow].node
                        if ctx.Tween then
                            ctx:Tween(node, { BackgroundTransparency = 0 }, 0)
                        else
                            node.BackgroundTransparency = 0
                        end
                    end
                    activeRow = index
                    if index and nodes[index] then
                        local node = nodes[index].node
                        if ctx.Tween then
                            ctx:Tween(node, { BackgroundTransparency = 0.14 }, 0.10)
                        else
                            node.BackgroundTransparency = 0.14
                        end
                    end
                end
            elseif kind == "DepthChart" and series then
                -- Price levels are ordered nearest mid first. Bids extend left,
                -- asks right, each from the same zero-volume mid reference.
                local sides = {}
                local half = pw / 2
                local mid = left + half
                lo, hi = 0, 0
                for j = 1, math.min(2, #series) do
                    local se = series[j]
                    local sr = {}
                    local values = se.Data or se.data or {}
                    for i = 1, math.min(36, #values) do
                        local item = values[i]
                        local t = type(item) == "table" and item or {}
                        local v =
                            math.max(0, num(t.totalVolume or t.TotalVolume or t.value or t.Value or item, 0))
                        local price = num(t.price or t.Price or tonumber(t.label or t.Label), nil)
                        sr[#sr + 1] = {
                            v = v,
                            label = tostring(t.label or t.Label or price or i),
                            c = j == 1 and "Success" or "Danger",
                            t = t,
                            price = price,
                            order = i,
                            Series = j,
                        }
                        hi = math.max(hi, v)
                    end
                    local allPrice = #sr > 0
                    for _, r in ipairs(sr) do
                        if not r.price then
                            allPrice = false
                        end
                    end
                    if allPrice then
                        table.sort(sr, function(a, b)
                            if a.price == b.price then
                                return a.order < b.order
                            end
                            return j == 1 and a.price > b.price or j ~= 1 and a.price < b.price
                        end)
                    end
                    sides[j] = sr
                end
                if hi <= 0 then
                    hi = 1
                end
                niceScale()
                for i = 0, tickCount do
                    local y = top + (bottom - top) * i / tickCount
                    rect(left, y, pw, 1, "Border", 0, 0.42, 2)
                    local tick = label(
                        axisValue(hi - (hi - lo) * i / tickCount),
                        0,
                        y - 7,
                        math.max(1, left - 6),
                        14,
                        Enum.TextXAlignment.Right
                    )
                    tick.Name = "YAxisLabel"
                end
                local divider = rect(mid - 0.5, top, 1, bottom - top, "Muted", 0, 0.4, 2)
                divider.Name = "DepthMidline"
                local labels = { "Bids (buy)", "Asks (sell)" }
                groupHitIndex = {}
                local sideIndices = {}
                for j, sr in ipairs(sides) do
                    local token = j == 1 and "Success" or "Danger"
                    local dir = j == 1 and -1 or 1
                    local l = label(labels[j], j == 1 and left or mid, 0, half, 16)
                    l.Name = "DepthSideLabel"
                    ctx:bind(l, "TextColor3", token)
                    local px, py = mid, bottom
                    local side = {}
                    sideIndices[j] = side
                    groupHitIndex[j] = {}
                    for i, r in ipairs(sr) do
                        local x = mid + dir * half * i / #sr
                        local y = yy(r.v)
                        -- Fill from the previously supplied level to this level;
                        -- horizontal steps have exact cumulative values.
                        local lx, segW = math.min(px, x), abs(x - px)
                        local fillY = y
                        if segW >= 1 and bottom - fillY >= 1 then
                            local fill = rect(lx, fillY, segW, bottom - fillY, token, 0, 0.83)
                            fill.Name = "DepthFill"
                            if NumberSequence then
                                ctx:create(
                                    "UIGradient",
                                    fill,
                                    { Rotation = 90, Transparency = NumberSequence.new(0, 0.82) }
                                )
                            end
                        end
                        local vertical = line(px, py, px, y, token, 2, 3)
                        vertical.Name = "DepthStep"
                        local horizontal = line(px, y, x, y, token, 2, 3)
                        horizontal.Name = "DepthStep"
                        hit(
                            x,
                            y,
                            r,
                            labels[j]
                                .. " · "
                                .. r.label
                                .. " · "
                                .. tostring(r.v)
                                .. tostring(o.Unit or "")
                        )
                        local idx = #hits
                        hits[idx].series = j
                        hits[idx].name = labels[j]
                        side[#side + 1] = idx
                        groupHitIndex[j][i] = idx
                        px, py = x, y
                    end
                    if #sr > 0 then
                        for _, i in ipairs(#sr > 1 and { 1, #sr } or { 1 }) do
                            local x = mid + dir * half * i / #sr
                            local tw = math.min(76, half * 0.48)
                            local lbl = label(
                                sr[i].label,
                                math.clamp(x - tw / 2, left, right - tw),
                                bottom + 6,
                                tw,
                                14
                            )
                            lbl.Name = "XAxisLabel"
                        end
                    end
                end
                specialHit = function(x, y)
                    if x < left or x > right or y < top or y > bottom then
                        return nil
                    end
                    local j = x < mid and 1 or 2
                    local list = sideIndices[j]
                    if not list or #list == 0 then
                        return nil
                    end
                    local i = math.clamp(math.ceil(abs(x - mid) / half * #list), 1, #list)
                    local idx = list[i]
                    return hits[idx], idx
                end
                local firstBid = sides[1] and sides[1][1]
                local firstAsk = sides[2] and sides[2][1]
                if firstBid and firstAsk and firstBid.price and firstAsk.price then
                    local spread = firstAsk.price - firstBid.price
                    idleReadout =
                        string.format("Mid %g  ·  Spread %g", (firstAsk.price + firstBid.price) / 2, spread)
                    tip.Text = idleReadout
                end
            elseif kind == "FunnelChart" then
                -- Ethereal's funnel is a stack of progress-card rows rather than
                -- a tapered silhouette. Preserve exact supplied counts/ratios.
                local first = math.max(0, rows[1].v)
                local overall = first > 0 and rows[n].v / first * 100 or 0
                idleReadout = string.format("Overall conversion · %.1f%%", overall)
                tip.Text = idleReadout
                local rowsShown = math.min(n, math.max(1, math.floor(ht / 27)))
                local step = math.min(52, ht / rowsShown)
                local topY = (ht - step * rowsShown) / 2
                if rowsShown < n then
                    idleReadout = idleReadout .. string.format(" · %d of %d stages shown", rowsShown, n)
                    tip.Text = idleReadout
                end
                local rowNodes = {}
                for i = 1, rowsShown do
                    local r = rows[i]
                    local fraction = first > 0 and math.max(0, r.v) / first or 0
                    local y = topY + (i - 1) * step
                    local rowH = step - 4
                    local width = w - 4
                    local card = ctx:frame(layer, {
                        Name = "FunnelStage",
                        Position = UDim2.fromOffset(2, y),
                        Size = UDim2.fromOffset(width, rowH),
                        BackgroundTransparency = 0.2,
                        ClipsDescendants = true,
                    }, "Elevated")
                    ctx:radius(card, 6)
                    ctx:stroke(card, "Border")
                    local valueText = string.format("%g · %.1f%%", r.v, fraction * 100)
                    local prev = rows[i - 1] and rows[i - 1].v
                    if width >= 290 and prev and prev > 0 then
                        valueText = valueText .. string.format(" · %.0f%% drop", (prev - r.v) / prev * 100)
                    end
                    local tw = math.min(width * 0.53, math.max(58, #valueText * 6 + 10))
                    local text = ctx:text(card, tostring(i) .. ". " .. r.label, {
                        Name = "FunnelStageLabel",
                        Position = UDim2.fromOffset(8, 1),
                        Size = UDim2.new(1, -tw - 16, 0, 18),
                        TextSize = 11,
                    }, "Text")
                    if ctx.font then
                        ctx:font(text, "SemiBold")
                    end
                    ctx:text(card, valueText, {
                        Name = "FunnelStageValue",
                        Position = UDim2.new(1, -tw - 8, 0, 1),
                        Size = UDim2.fromOffset(tw, 18),
                        TextSize = 11,
                        TextXAlignment = Enum.TextXAlignment.Right,
                    }, "Muted")
                    local track = ctx:frame(card, {
                        Name = "FunnelTrack",
                        Position = UDim2.new(0, 8, 1, -8),
                        Size = UDim2.new(1, -16, 0, 5),
                    }, "Border")
                    ctx:radius(track, 2.5)
                    local fill = ctx:frame(
                        track,
                        { Name = "FunnelProgress", Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1) },
                        "Chart1"
                    )
                    ctx:radius(fill, 2.5)
                    local extra = r.t.DisplayValue
                        or r.t.displayValue
                        or (type(r.t.value) == "string" and r.t.value)
                    hit(
                        w / 2,
                        y + rowH / 2,
                        r,
                        string.format("%g · %.1f%% of first stage", r.v, fraction * 100)
                            .. (extra and " · " .. tostring(extra) or ""),
                        width / 2,
                        rowH / 2
                    )
                    rowNodes[#hits] = card
                end
                specialHit = function(x, y)
                    for i, h in ipairs(hits) do
                        if abs(x - h.x) <= h.a and abs(y - h.y) <= h.b then
                            return h, i
                        end
                    end
                end
                decorateHover = function(index)
                    if activeRow == index then
                        return
                    end
                    if activeRow and rowNodes[activeRow] then
                        local node = rowNodes[activeRow]
                        if ctx.Tween then
                            ctx:Tween(node, { BackgroundTransparency = 0.2 }, 0)
                        else
                            node.BackgroundTransparency = 0.2
                        end
                    end
                    activeRow = index
                    if index and rowNodes[index] then
                        local node = rowNodes[index]
                        if ctx.Tween then
                            ctx:Tween(node, { BackgroundTransparency = 0 }, 0.10)
                        else
                            node.BackgroundTransparency = 0
                        end
                    end
                end

            else
                local lx, ly = nil, nil
                if series then
                    local list = {}
                    local count = math.min(4, #series)
                    local maxn = 0
                    for j = 1, count do
                        local se = series[j]
                        local vals = se.Data or se.data or {}
                        local c = se.Color or se.color or colors[j]
                        local label = se.Name or se.name or tostring(j)
                        local sr = {}
                        for k = 1, math.min(36, #vals) do
                            local item = vals[k]
                            local t = type(item) == "table" and item or {}
                            local v = num(t.value or t.Value or t.y or item, 0)
                            lo = math.min(lo, v)
                            hi = math.max(hi, v)
                            table.insert(sr, {
                                v = v,
                                label = label .. " / " .. tostring(t.label or t.Label or k),
                                c = c,
                                t = t,
                            })
                        end
                        maxn = math.max(#sr, maxn)
                        table.insert(list, sr)
                    end
                    if cartesian then
                        niceScale()
                        local longest = list[1] or {}
                        for _, sr in ipairs(list) do
                            if #sr > #longest then
                                longest = sr
                            end
                        end
                        grid(longest)
                        local legendX = left + 5
                        for j, sr in ipairs(list) do
                            local se = series[j]
                            if sr[1] and legendX + 60 < right then
                                local title = tostring(se.Name or se.name or j)
                                local tw = math.min(130, math.max(46, #title * 8 + 10), right - legendX - 20)
                                local dot = rect(legendX, 4, 8, 8, sr[1].c)
                                dot.Name = "ChartLegendDot"
                                ctx:radius(dot, 4)
                                local name = label(title, legendX + 13, 0, tw, 16, Enum.TextXAlignment.Left)
                                name.Name = "ChartLegendLabel"
                                name.TextSize = 11
                                legendX = legendX + tw + 23
                            end
                        end
                    end
                    for j, sr in ipairs(list) do
                        local points = {}
                        local lx, ly = nil, nil
                        for i, r in ipairs(sr) do
                            local step = pw / math.max(1, maxn)
                            local x = seriesX(i, maxn)
                            local y = yy(r.v)
                            local zero = yy(0)
                            if kind == "DepthChart" then
                                x = j == 1 and left + pw * 0.5 * i / math.max(1, #sr)
                                    or left + pw * 0.5 + pw * 0.5 * (i - 1) / math.max(1, #sr)
                            end
                            if kind == "RadarChart" then
                                local a = -pi / 2 + 2 * pi * (i - 1) / #sr
                                local rad = rr * (r.v - lo) / (hi - lo)
                                x = cx + rad * cos(a)
                                y = cy + rad * sin(a)
                            elseif kind == "BarChart" then
                                local bw = step * 0.8 / count
                                x = x - step * 0.4 + (j - 0.5) * bw
                                ctx:radius(
                                    rect(x - bw * 0.43, math.min(y, zero), bw * 0.86, abs(zero - y), r.c),
                                    3
                                )
                            end
                            table.insert(points, { x = x, y = y, r = r })
                            if kind ~= "BarChart" and kind ~= "AreaChart" and kind ~= "LineChart" and lx then
                                if kind == "DepthChart" then
                                    line(lx, ly, x, ly, r.c, 2)
                                    line(x, ly, x, y, r.c, 2)
                                else
                                    line(lx, ly, x, y, r.c, 2)
                                end
                            end
                            if kind == "RadarChart" then
                                ctx:radius(rect(x - 2, y - 2, 4, 4, r.c), 2)
                            end
                            hit(x, y, r)
                            lx, ly = x, y
                        end
                        if smoothChart then
                            smooth(
                                points,
                                sr[1] and sr[1].c or "Chart1",
                                kind == "AreaChart" and j == 1,
                                j > 1 and kind == "AreaChart"
                            )
                            registerTrack(points, series[j].Name or series[j].name or j, j)
                        end
                        if kind == "RadarChart" and #sr > 2 then
                            local rad = rr * (sr[1].v - lo) / (hi - lo)
                            line(lx, ly, cx, cy - rad, sr[1].c, 2)
                        end
                    end
                else
                    niceScale()
                    grid(rows)
                    local zero = kind == "CandlestickChart" and bottom or yy(0)
                    rect(left, math.clamp(zero, top, bottom), pw, 1, "Border")
                    local points = {}
                    local maxvol = 0
                    if kind == "CandlestickChart" then
                        for _, r in ipairs(rows) do
                            maxvol = math.max(maxvol, num(r.t.volume or r.t.Volume, 0))
                        end
                    end
                    for i, r in ipairs(rows) do
                        local step = pw / n
                        local x = seriesX(i, n)
                        local y = yy(r.v)
                        table.insert(points, { x = x, y = y, r = r })
                        if kind == "BarChart" then
                            ctx:radius(
                                rect(x - step * 0.35, math.min(zero, y), step * 0.7, abs(zero - y), r.c),
                                3
                            )
                        elseif kind == "CandlestickChart" then
                            local t = r.t
                            local op = num(t.open or t.Open, r.v)
                            local cl = num(t.close or t.Close, r.v)
                            local hh = yy(num(t.high or t.High, math.max(op, cl)))
                            local ll = yy(num(t.low or t.Low, math.min(op, cl)))
                            local cc = cl >= op and "Success" or "Danger"
                            if maxvol > 0 then
                                local vh = math.max(0, num(t.volume or t.Volume, 0)) * ht * 0.2 / maxvol
                                rect(x - step * 0.27, bottom - vh, step * 0.54, vh, cc, 0, 0.75)
                            end
                            rect(x - 0.5, math.min(hh, ll), 1, abs(hh - ll), cc)
                            rect(
                                x - step * 0.27,
                                math.min(yy(op), yy(cl)),
                                step * 0.54,
                                abs(yy(op) - yy(cl)),
                                cc
                            )
                            hit(
                                x,
                                y,
                                r,
                                string.format(
                                    "O %g  H %g  L %g  C %g",
                                    op,
                                    num(t.high or t.High, math.max(op, cl)),
                                    num(t.low or t.Low, math.min(op, cl)),
                                    cl
                                )
                            )
                        else
                            if kind == "DepthChart" and lx then
                                line(lx, ly, x, ly, "Success", 2)
                                line(x, ly, x, y, "Success", 2)
                            end
                        end
                        if kind ~= "CandlestickChart" then
                            hit(x, y, r)
                        end
                        lx, ly = x, y
                    end
                    if smoothChart then
                        smooth(points, "Chart1", kind == "AreaChart", false)
                        registerTrack(points, o.SeriesName or o.Title or "Value", 1)
                    end
                end
            end
            -- Keep pointer widgets outside the rebuilt geometry layer: zero
            -- creations on pointer movement and the same instances across redraws.
            if not cursor then
                cursor = ctx:frame(plot, {
                    Name = "ChartCrosshair",
                    Size = UDim2.fromOffset(1, 1),
                    BackgroundTransparency = 0.55,
                    ZIndex = 4,
                    Visible = false,
                    Active = false,
                }, "Muted")
                marker = ctx:frame(plot, {
                    Name = "ChartHoverMarker",
                    Size = UDim2.fromOffset(8, 8),
                    ZIndex = 4,
                    Visible = false,
                    Active = false,
                }, "Primary")
                ctx:radius(marker, 4)
                ctx:stroke(marker, "Text")
                hoverTip = ctx:text(plot, "", {
                    Name = "ChartHoverTooltip",
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.fromOffset(118, 28),
                    TextSize = 11,
                    TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 0,
                    ZIndex = 5,
                    Active = false,
                    Visible = false,
                }, "Text")
                ctx:bind(hoverTip, "BackgroundColor3", "Elevated")
                ctx:radius(hoverTip, 6)
                ctx:stroke(hoverTip, "Border")
                if ctx.pad then
                    ctx:pad(hoverTip, 6)
                end
            end
            cursor.Size = UDim2.fromOffset(1, math.max(1, plotBottom - plotTop))
        end
        queue = function()
            if pending or dead then
                return
            end
            pending = true
            task.defer(function()
                pending = false
                if not dead then
                    draw()
                end
            end)
        end
        local function fmt(value, interpolated)
            if type(o.HoverFormatter) == "function" then
                local ok, result = pcall(o.HoverFormatter, value, interpolated)
                if ok and result ~= nil then
                    return tostring(result)
                end
            end
            if interpolated then
                return (string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", ""))
            end
            return tostring(value)
        end
        local function pointLabel(point, index)
            local r = point.r
            return tostring(r.t.label or r.t.Label or r.t.date or index)
        end
        -- Uniformly spaced data means direct indexing, not a linear nearest-point
        -- search on every motion event. The y and value interpolation use the same
        -- monotone Hermite function as smooth(), so affine y scaling agrees.
        local function evaluate(track, x)
            local pts = track.Points
            local n = #pts
            local first, last = pts[1], pts[n]
            if n == 1 or x <= first.x then
                return first.x, first.y, first.r.v, 1, 1, 1, false, pointLabel(first, 1)
            end
            if x >= last.x then
                return last.x, last.y, last.r.v, n, n, n, false, pointLabel(last, n)
            end
            local u = (x - first.x) / (last.x - first.x) * (n - 1)
            local index = math.min(n - 1, math.floor(u) + 1)
            local f = u - (index - 1)
            local a, b = pts[index], pts[index + 1]
            if f < 1e-8 then
                return a.x, a.y, a.r.v, index, index, index, false, pointLabel(a, index)
            end
            if 1 - f < 1e-8 then
                return b.x, b.y, b.r.v, index + 1, index + 1, index + 1, false, pointLabel(b, index + 1)
            end
            local p, q = pts[math.max(1, index - 1)], pts[math.min(n, index + 2)]
            local y = curve(p.y, a.y, b.y, q.y, f)
            local value = curve(p.r.v, a.r.v, b.r.v, q.r.v, f)
            return x,
                y,
                value,
                f < 0.5 and index or index + 1,
                index,
                index + 1,
                true,
                pointLabel(a, index) .. " – " .. pointLabel(b, index + 1)
        end
        local function renderHover(x, markerX, y, text, readout, lineCount, showCursor, showMarker)
            if not cursor or not marker or not hoverTip then
                return false
            end
            local w, ht = plot.AbsoluteSize.X, plot.AbsoluteSize.Y
            cursor.Position = UDim2.fromOffset(x, plotTop)
            cursor.Visible = showCursor
            marker.Position = UDim2.fromOffset(markerX - 4, y - 4)
            marker.Visible = showMarker
            local tw = math.min(lineCount > 1 and 218 or 180, w)
            local th = math.min(24 + lineCount * 16, ht)
            local tx = x + 12
            if tx + tw > w then
                tx = x - tw - 12
            end
            local ty = y - th - 7
            if ty < 0 then
                ty = y + 10
            end
            if tooltipW ~= tw or tooltipH ~= th then
                tooltipW, tooltipH = tw, th
                hoverTip.Size = UDim2.fromOffset(tw, th)
            end
            hoverTip.Position = UDim2.fromOffset(
                math.clamp(tx, 0, math.max(0, w - tw)),
                math.clamp(ty, 0, math.max(0, ht - th))
            )
            if hoverTip.Text ~= text then
                hoverTip.Text = text
            end
            if not hoverTip.Visible then
                hoverTip.Visible = true
            end
            if tip.Text ~= readout then
                tip.Text = readout
            end
            return true
        end
        local function setState(x, y, value, index, leftIndex, rightIndex, interpolated, seriesIndex, label)
            hoverState.Active = true
            hoverState.X = x
            hoverState.Y = y
            hoverState.Value = value
            hoverState.Index = index
            hoverState.LeftIndex = leftIndex
            hoverState.RightIndex = rightIndex
            hoverState.Interpolated = interpolated
            hoverState.SeriesIndex = seriesIndex
            hoverState.Label = label
        end
        local function nearest(x, y)
            if specialHit then
                return specialHit(x, y)
            end
            local best, bestIndex, dist = nil, nil, math.huge
            for i, p in ipairs(hits) do
                local dx, dy = x - p.x, y - p.y
                if p.a and abs(dx) <= p.a and abs(dy) <= p.b then
                    return p, i
                end
                local d = dx * dx + dy * dy
                if d < dist then
                    best, bestIndex, dist = p, i, d
                end
            end
            return best, bestIndex
        end
        local function comparative(p, index)
            local text = p.s
            local readout = p.s
            local count = 1
            if discreteGroups and p.category then
                local title = groupMeta[p.category] or p.r.label
                text = title
                readout = title
                count = 0
                for _, idx in ipairs(discreteGroups[p.category]) do
                    local item = hits[idx]
                    local val = fmt(item.r.v, false) .. tostring(o.Unit or "")
                    count += 1
                    local row = hoverSeries[count] or {}
                    hoverSeries[count] = row
                    row.Name = item.name
                    row.Value = item.r.v
                    row.SeriesIndex = item.series
                    row.Interpolated = false
                    row.Boundary = false
                    local part = item.name .. ": " .. val
                    text = text .. "\n" .. part
                    readout = readout .. "  |  " .. part
                end
                hoverState.Count = count
            elseif p.name then
                text = p.name .. "\n" .. p.r.label .. " · " .. fmt(p.r.v, false) .. tostring(o.Unit or "")
                readout = p.s
            end
            return text, readout, count
        end
        local function inspectDiscrete(index, seriesIndex, selectIt)
            if dead or not visible() then
                return false
            end
            local p, track
            if smoothChart then
                if seriesIndex == nil then
                    track = tracks[1]
                else
                    for _, candidate in ipairs(tracks) do
                        if candidate.SeriesIndex == seriesIndex then
                            track = candidate
                            break
                        end
                    end
                end
                p = track and track.Points[index]
            else
                if seriesIndex and groupHitIndex then
                    index = groupHitIndex[seriesIndex] and groupHitIndex[seriesIndex][index] or 0
                end
                p = hits[index]
            end
            if not p then
                return false
            end
            local raw = p.r
            local label = track and pointLabel(p, index) or raw.label
            local text = (track and (track.Name .. ": ") or "") .. fmt(raw.v, false)
            setState(
                p.x,
                p.y,
                raw.v,
                index,
                index,
                index,
                false,
                track and track.SeriesIndex or p.series or 1,
                label
            )
            hoverState.Discrete = true
            hoverState.Count = 0
            hoverState.Boundary = false
            if decorateHover then
                decorateHover(index)
            end
            local hoverText, readout, lines = comparative(p, index)
            if kind == "FunnelChart" then
                tip.Text = p.s
            elseif kind == "DonutChart" or kind == "RadialChart" then
                tip.Text = label .. " · " .. text
            else
                renderHover(
                    p.x,
                    p.x,
                    p.y,
                    track and (label .. "\n" .. text) or hoverText,
                    track and (label .. " · " .. text) or readout,
                    lines,
                    smoothChart or kind == "BarChart" or kind == "DepthChart" or kind == "CandlestickChart",
                    kind ~= "TreemapChart"
                        and kind ~= "GaugeChart"
                        and kind ~= "DonutChart"
                        and kind ~= "RadialChart"
                        and kind ~= "HeatmapChart"
                )
            end
            if selectIt then
                ctx:emit(o.OnSelect or o.onSelect, raw.t, raw.v, raw.label)
            end
            return true
        end
        function h:InspectPoint(index, seriesIndex)
            return inspectDiscrete(math.floor(num(index, 0)), seriesIndex, false)
        end
        function h:SelectPoint(index, seriesIndex)
            return inspectDiscrete(math.floor(num(index, 0)), seriesIndex, true)
        end
        function h:HideHover()
            hideHover()
        end
        function h:GetHover()
            if not hoverState.Active then
                return nil
            end
            local out = table.clone(hoverState)
            out.Series = {}
            for i = 1, hoverState.Count or 0 do
                out.Series[i] = table.clone(hoverSeries[i])
            end
            return out
        end
        function h:HoverAt(x, y)
            if dead or not visible() or not num(x, nil) or not num(y, nil) then
                return false
            end
            if continuous and tracks[1] then
                x = math.clamp(x, plotLeft, plotRight)
                if hoverState.Active and not hoverState.Discrete and hoverState.X == x then
                    return true
                end
                local px, py, value, index, li, ri, approx, label = evaluate(tracks[1], x)
                setState(x, py, value, index, li, ri, approx, tracks[1].SeriesIndex, label)
                hoverState.Discrete = false
                hoverState.Count = #tracks
                hoverState.Boundary = abs(px - x) > 1e-6
                local header = (
                    approx and "Interpolated · "
                    or hoverState.Boundary and "Boundary sample · "
                    or ""
                ) .. label
                local text = header
                local readout = header
                for j, track in ipairs(tracks) do
                    local v, est, sampleX
                    if j == 1 then
                        v, est, sampleX = value, approx, px
                    else
                        local sx, _, v2, _, _, _, est2 = evaluate(track, x)
                        v, est, sampleX = v2, est2, sx
                    end
                    local row = hoverSeries[j]
                    row.Value = v
                    row.Interpolated = est
                    row.Boundary = abs(sampleX - x) > 1e-6
                    local line = track.Name
                        .. ": "
                        .. (est and "≈ " or "")
                        .. fmt(v, est)
                        .. (row.Boundary and " (boundary)" or "")
                    text = text .. "\n" .. line
                    readout = readout .. "  |  " .. line
                end
                return renderHover(x, px, py, text, readout, #tracks, true, true)
            end
            local best, index = nearest(x, y)
            if not best then
                hideHover()
                return false
            end
            -- Discrete pointer movement within the same supplied record is a no-op.
            if
                hoverState.Active
                and hoverState.Discrete
                and hoverState.Index == index
                and hoverState.X == best.x
                and hoverState.Y == best.y
            then
                return true
            end
            setState(best.x, best.y, best.r.v, index, index, index, false, best.series or 1, best.r.label)
            hoverState.Discrete = true
            hoverState.Count = 0
            hoverState.Boundary = false
            if decorateHover then
                decorateHover(index)
            end
            if kind == "DonutChart" or kind == "RadialChart" or kind == "FunnelChart" then
                tip.Text = best.s
                return true
            end
            local hoverText, readout, lines = comparative(best, index)
            return renderHover(
                best.x,
                best.x,
                best.y,
                hoverText,
                readout,
                lines,
                smoothChart or kind == "BarChart" or kind == "DepthChart" or kind == "CandlestickChart",
                kind ~= "TreemapChart"
                    and kind ~= "GaugeChart"
                    and kind ~= "DonutChart"
                    and kind ~= "RadialChart"
                    and kind ~= "HeatmapChart"
            )
        end
        local function point(input, selectIt)
            if not input.Position then
                return
            end
            local x = input.Position.X - plot.AbsolutePosition.X
            local y = input.Position.Y - plot.AbsolutePosition.Y
            if not h:HoverAt(x, y) then
                return
            end
            -- Clicking reports an actual supplied record, even while the displayed
            -- hover point between records is an interpolated estimate.
            if selectIt then
                local best = nearest(x, y)
                if best then
                    ctx:emit(o.OnSelect or o.onSelect, best.r.t, best.r.v, best.r.label)
                end
            end
        end
        plot.Active = true
        plot.Selectable = true
        ctx:connect(root, plot.MouseLeave, hideHover)
        ctx:connect(root, plot.InputChanged, function(i)
            if
                i.UserInputType == Enum.UserInputType.MouseMovement
                or i.UserInputType == Enum.UserInputType.Touch
            then
                point(i, false)
            end
        end)
        ctx:connect(root, plot.InputBegan, function(i)
            if
                i.UserInputType == Enum.UserInputType.MouseButton1
                or i.UserInputType == Enum.UserInputType.Touch
            then
                point(i, true)
            end
        end)
        -- Keyboard/gamepad focus owns one temporary input connection, no idle
        -- global listener or per-frame loop. Exact supplied points are selected.
        ctx:connect(root, plot.SelectionGained, function()
            stopKeys()
            if not visible() then
                return
            end
            keyIndex = 1
            h:InspectPoint(keyIndex)
            local service = game:GetService("UserInputService")
            keyConnection = service.InputBegan:Connect(function(input, processed)
                if not visible() or dead then
                    stopKeys()
                    hideHover()
                    return
                end
                local count = smoothChart and tracks[1] and #tracks[1].Points or #hits
                if count <= 0 then
                    return
                end
                local key = input.KeyCode
                if key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft then
                    keyIndex = math.max(1, keyIndex - 1)
                    h:InspectPoint(keyIndex)
                elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight then
                    keyIndex = math.min(count, keyIndex + 1)
                    h:InspectPoint(keyIndex)
                elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonA then
                    h:SelectPoint(keyIndex)
                end
            end)
        end)
        ctx:connect(root, plot.SelectionLost, function()
            stopKeys()
            hideHover()
        end)
        ctx:connect(root, plot:GetPropertyChangedSignal("AbsoluteSize"), queue)
        ctx:connect(root, root:GetPropertyChangedSignal("AbsoluteSize"), function()
            layoutHeader()
            queue()
        end)
        local ancestor = root
        while ancestor do
            if ancestor.IsA then
                if ancestor:IsA("GuiObject") then
                    ctx:connect(root, ancestor:GetPropertyChangedSignal("Visible"), function()
                        if not visible() then
                            stopKeys()
                            hideHover()
                        end
                        queue()
                    end)
                end
                if ancestor:IsA("ScreenGui") then
                    ctx:connect(root, ancestor:GetPropertyChangedSignal("Enabled"), function()
                        if not visible() then
                            stopKeys()
                            hideHover()
                        end
                        queue()
                    end)
                end
            end
            ancestor = ancestor.Parent
        end
        -- Palette-only changes never schedule a geometry redraw or clear hover.
        local function cleanup()
            dead = true
            stopKeys()
            hideHover()
            table.clear(hits)
            table.clear(tracks)
            table.clear(derived)
            table.clear(derivedTokens)
            if unobserve then
                unobserve()
                unobserve = nil
            end
        end
        ctx:connect(root, root.Destroying, cleanup)
        function h:SetData(d)
            data = d
            revision += 1
            queue()
        end
        function h:GetTimeframe()
            return currentTimeframe
        end
        function h:SetTimeframe(key)
            if not timeframes or not timeframes[key] then
                return false
            end
            if currentTimeframe == key and data == timeframes[key] then
                return true
            end
            currentTimeframe = key
            data = timeframes[key]
            revision += 1
            for k, b in pairs(buttons) do
                b.BackgroundTransparency = k == key and 0 or 1
                ctx:bind(b, "BackgroundColor3", k == key and "Secondary" or "Background")
                ctx:bind(b, "TextColor3", k == key and "Text" or "Muted")
            end
            queue()
            ctx:emit(o.OnTimeframeChanged, key)
            return true
        end
        function h:Destroy()
            if dead then
                return
            end
            cleanup()
            root:Destroy()
        end
        queue()
        return h
    end
    for _, k in ipairs({
        "AreaChart",
        "BarChart",
        "LineChart",
        "DonutChart",
        "RadialChart",
        "HeatmapChart",
        "CandlestickChart",
        "DepthChart",
        "RadarChart",
        "FunnelChart",
        "GaugeChart",
        "TreemapChart",
    }) do
        local name = k
        M[name] = function(ctx, parent, opts)
            return make(name, ctx, parent, opts)
        end
    end
    return M

end)())

-- ===== Blocks =====
register((function()
    --!nonstrict
    -- Native dashboard blocks. Models and callbacks are local to the caller; no network or polling.
    local M = {}
    local U = UDim2.new
    local function col(c, p, name)
        local r = c:frame(p, {
            Name = name,
            Size = U(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        })
        c:list(r, 8, false)
        return r
    end
    local function line(c, p, h)
        local r = c:frame(p, { Size = U(1, 0, 0, h or 32), BackgroundTransparency = 1 })
        c:list(r, 4, true)
        return r
    end
    local function label(c, p, s, token, width)
        return c:text(p, tostring(s or ""), {
            Size = U(width or 1, width and -4 or 0, 0, 24),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextSize = 13,
            Font = Enum.Font.Gotham,
        }, token or "Text")
    end
    local function act(c, p, s, fn, w)
        local b = c:button(p, s, { Size = U(w or 1, w and -4 or 0, 0, 30), TextSize = 13 }, "Secondary")
        c:radius(b, 8)
        c:stroke(b, "Border")
        c:connect(b, b.Activated, fn)
        return b
    end
    local function input(c, p, hint, val)
        local b = c:create("TextBox", p, {
            Size = U(1, 0, 0, 34),
            PlaceholderText = hint,
            Text = tostring(val or ""),
            ClearTextOnFocus = false,
            Font = Enum.Font.Gotham,
            TextSize = 14,
            BorderSizePixel = 0,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        c:bind(b, "BackgroundColor3", "Elevated")
        c:bind(b, "TextColor3", "Text")
        c:bind(b, "PlaceholderColor3", "Muted")
        c:radius(b, 8)
        c:stroke(b, "InputBorder")
        c:pad(b, 8)
        return b
    end
    local function block(c, p, o, name)
        o = o or {}
        local r = col(c, p, name)
        r.BackgroundTransparency = 0
        c:bind(r, "BackgroundColor3", "Surface")
        c:radius(r, 12)
        c:stroke(r, "Border")
        c:pad(r, 14)
        if o.Title ~= false then
            local t = label(c, r, o.Title or name)
            t.TextSize = 16
            c:font(t, Enum.Font.GothamMedium)
        end
        return {
            Root = r,
            Destroy = function()
                r:Destroy()
            end,
        }
    end
    local function pill(c, p, value, token, w)
        local r = c:frame(p, { Size = U(w or 1, -4, 0, 23) }, "Elevated")
        c:radius(r, 7)
        c:stroke(r, "Border")
        local t = c:text(r, tostring(value), {
            Size = U(1, -8, 1, 0),
            Position = U(0, 4, 0, 0),
            TextSize = 11,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, token or "Muted")
        return r, t
    end
    local function divider(c, p)
        return c:frame(p, { Size = U(1, 0, 0, 1) }, "Border")
    end
    local function flat(c, b, token)
        b.BackgroundTransparency = 1
        b.TextXAlignment = Enum.TextXAlignment.Left
        c:bind(b, "TextColor3", token or "Text")
        local stroke = b.FindFirstChildOfClass and b:FindFirstChildOfClass("UIStroke")
        if stroke then
            stroke.Enabled = false
        end
    end
    local function avatar(c, p, name, x, y, size, active, image)
        local r = c:frame(p, { Size = U(0, size, 0, size), Position = U(0, x, 0, y) }, "Secondary")
        c:radius(r, size)
        local initials = ""
        for part in tostring(name or "User"):gmatch("%S+") do
            initials = initials .. part:sub(1, 1):upper()
            if #initials >= 2 then
                break
            end
        end
        c:text(r, initials, {
            Size = U(1, 0, 1, 0),
            TextSize = math.floor(size * 0.37),
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, "Muted")
        if image then
            local im =
                c:create("ImageLabel", r, { Size = U(1, 0, 1, 0), BackgroundTransparency = 1, Image = image })
            c:radius(im, size)
        end
        if active then
            local t = c:frame(r, { Size = U(0, 9, 0, 9), Position = U(1, -7, 1, -7) }, "Success")
            c:radius(t, 10)
            c:stroke(t, "Surface")
        end
        return r
    end
    local function assetImage(value)
        if type(value) ~= "string" then
            return nil
        end
        if value:match("^rbxassetid://%d+$") or value:match("^rbxasset://[%w_./%-]+$") then
            return value
        end
        return nil
    end
    local function clear(p)
        for _, v in ipairs(p:GetChildren()) do
            if v:IsA("GuiObject") then
                v:Destroy()
            end
        end
    end
    local function clone(t)
        local a = {}
        for i, v in ipairs(t or {}) do
            a[i] = v
        end
        return a
    end
    local function callback(c, f, ...)
        if f then
            c:emit(f, ...)
        end
    end
    local function meter(c, p, value)
        local bg = c:frame(p, { Size = U(1, 0, 0, 7), ClipsDescendants = true }, "Elevated")
        c:radius(bg, 3)
        local fill = c:frame(bg, { Size = U(math.clamp(value, 0, 1), 0, 1, 0) }, "Primary")
        c:radius(fill, 3)
        return fill
    end
    function M.Sidebar(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Workspace")
        local nav = col(c, h.Root, "Navigation")
        function h:SetCollapsed(x)
            self.Collapsed = x
            nav.Visible = not x
        end
        local toggle = act(c, h.Root, "Toggle navigation", function()
            h:SetCollapsed(not h.Collapsed)
        end)
        toggle.LayoutOrder = -1
        local workspaces = o.Workspaces or {}
        if #workspaces > 0 then
            local i = 1
            local b
            b = act(c, nav, workspaces[i], function()
                i = i % #workspaces + 1
                b.Text = workspaces[i]
                callback(c, o.OnWorkspace, workspaces[i])
            end)
        end
        local query = input(c, nav, "Find a page", "")
        local links = {}
        c:connect(query, query:GetPropertyChangedSignal("Text"), function()
            local f = query.Text:lower()
            for _, entry in ipairs(links) do
                entry[1].Visible = entry[2]:lower():find(f, 1, true) ~= nil
            end
        end)
        local function add(items, depth)
            for _, v in ipairs(items) do
                local item = type(v) == "table" and v or { Label = v }
                local id = item.Id or item.Label
                local b = act(
                    c,
                    nav,
                    string.rep("  ", depth)
                        .. tostring(item.Label)
                        .. (item.Count and "  " .. tostring(item.Count) or ""),
                    function()
                        h.Selected = id
                        for _, entry in ipairs(links) do
                            entry[1].BackgroundTransparency = 1
                            c:bind(entry[1], "TextColor3", "Muted")
                        end
                        for _, entry in ipairs(links) do
                            if entry[3] == id then
                                entry[1].BackgroundTransparency = 0
                                c:bind(entry[1], "TextColor3", "Text")
                            end
                        end
                        callback(c, o.OnSelect, id)
                    end
                )
                flat(c, b, "Muted")
                table.insert(links, { b, tostring(item.Label), id })
                if item.Children then
                    add(item.Children, depth + 1)
                end
            end
        end
        add(o.Items or { "Overview", "Activity", "Settings" }, 0)
        if o.Account then
            divider(c, nav)
            local a = type(o.Account) == "table" and o.Account or { Name = o.Account }
            local profile = c:frame(nav, { Size = U(1, 0, 0, 48), BackgroundTransparency = 1 })
            avatar(c, profile, a.Name, 0, 7, 32, a.Active ~= false, a.Image)
            local account = c:button(profile, a.Name or "Workspace member", {
                Position = U(0, 42, 0, 2),
                Size = U(1, -42, 0, 24),
                BackgroundTransparency = 1,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font = Enum.Font.GothamMedium,
            })
            c:connect(account, account.Activated, function()
                callback(c, o.OnAccount)
            end)
            c:text(profile, a.Role or "Workspace member", {
                Position = U(0, 42, 0, 24),
                Size = U(1, -42, 0, 18),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, "Muted")
        end
        h:SetCollapsed(o.Collapsed == true)
        return h
    end
    function M.HeaderNavbar(c, p, o)
        o = o or {}
        local h = block(c, p, { Title = false }, "Header")
        local root = h.Root
        root.AutomaticSize = Enum.AutomaticSize.None
        root.Size = U(1, 0, 0, 60)
        local r = line(c, root, 32)
        local bread =
            label(c, r, table.concat(o.Breadcrumbs or { "Workspace", "Overview" }, "  /  "), "Muted", 0.46)
        c:font(bread, Enum.Font.GothamMedium)
        local box = input(c, r, "Search commands", "")
        box.Size = U(0.34, -4, 0, 30)
        c:connect(box, box.FocusLost, function(enter)
            if enter then
                callback(c, o.OnSearch, box.Text)
            end
        end)
        act(c, r, "●", function()
            callback(c, o.OnNotifications)
        end, 0.10)
        act(c, r, "Me", function()
            callback(c, o.OnProfile)
        end, 0.10)
        return h
    end
    local function metricHeight(width, hasDescription, hasSparkline)
        -- The reference's 172px card is retained at comfortable widths; smaller
        -- Roblox columns compress the whitespace, not the typography.
        if width >= 300 then
            return 172
        end
        if width >= 220 then
            return 144
        end
        if width < 184 and hasSparkline then
            return 154
        end
        return hasDescription and 136 or 124
    end
    function M.StatCard(c, p, o)
        o = o or {}
        local root =
            c:frame(p, { Name = "Metric", Size = U(1, 0, 0, 144), BackgroundTransparency = 0 }, "Surface")
        c:radius(root, 14)
        c:stroke(root, "Border")
        local h = {
            Root = root,
            Destroy = function()
                root:Destroy()
            end,
        }
        local heading = c:text(root, o.Title or "Metric", {
            Name = "MetricTitle",
            TextSize = 12,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Muted")
        c:font(heading, Enum.Font.GothamMedium)
        local badge = c:frame(root, { Name = "MetricTrend", BackgroundTransparency = 0.9 }, "Success")
        c:radius(badge, 6)
        local d = c:text(badge, "", {
            Name = "TrendText",
            Size = U(1, -8, 1, 0),
            Position = U(0, 4, 0, 0),
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Success")
        c:font(d, Enum.Font.GothamMedium)
        local v = c:text(root, o.Value or "0", {
            Name = "MetricValue",
            TextSize = 24,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Text")
        c:font(v, "SemiBold")
        local description
        if o.Description then
            description = c:text(root, o.Description, {
                Name = "MetricComparison",
                TextSize = 11,
                TextWrapped = true,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
            }, "Subtle")
        end
        local data = o.Sparkline or {}
        local n = math.min(#data, 20)
        local area, segments
        if n > 0 then
            area = c:frame(
                root,
                { Name = "MetricSparkline", BackgroundTransparency = 1, ClipsDescendants = false }
            )
            segments = {}
            for i = 1, math.max(1, n - 1) do
                local line = c:frame(
                    area,
                    { Name = "SparklineSegment", AnchorPoint = Vector2.new(0.5, 0.5) },
                    "Chart1"
                )
                c:radius(line, 2)
                table.insert(segments, line)
            end
        end
        local function drawSparkline(w, hh)
            if not area then
                return
            end
            local lo, hi = math.huge, -math.huge
            for i = 1, n do
                lo = math.min(lo, data[i])
                hi = math.max(hi, data[i])
            end
            local function point(i)
                return 2 + (i - 1) / math.max(1, n - 1) * math.max(0, w - 4),
                    hh - 4 - ((data[i] - lo) / math.max(1e-9, hi - lo)) * (hh - 8)
            end
            for i, segment in ipairs(segments) do
                local x1, y1 = point(i)
                local x2, y2 = point(math.min(n, i + 1))
                local dx, dy = x2 - x1, y2 - y1
                segment.Position = U(0, (x1 + x2) / 2, 0, (y1 + y2) / 2)
                segment.Size = U(0, math.max(2, math.sqrt(dx * dx + dy * dy) + 0.75), 0, 2)
                segment.Rotation = math.deg((math.atan2 or math.atan)(dy, dx))
            end
        end
        local function trend(t)
            local txt = tostring(t or "—")
            local sign = txt:sub(1, 1)
            local tone = sign == "-" and "Danger" or sign == "+" and "Success" or "Muted"
            if o.HigherIsBetter == false and tone ~= "Muted" then
                tone = tone == "Success" and "Danger" or "Success"
            end
            if o.TrendTone == "Success" or o.TrendTone == "Danger" or o.TrendTone == "Muted" then
                tone = o.TrendTone
            end
            d.Text = (txt:sub(1, 1) == "-" and "↘ " or txt:sub(1, 1) == "+" and "↗ " or "") .. txt
            c:bind(d, "TextColor3", tone)
            c:bind(badge, "BackgroundColor3", tone)
        end
        local lastWidth, lastHeight
        function h:Layout(width, height)
            width = math.max(96, width or root.AbsoluteSize.X or 220)
            height = height or metricHeight(width, description ~= nil, n > 0)
            if lastWidth == width and lastHeight == height then
                return
            end
            lastWidth, lastHeight = width, height
            local pad = width >= 300 and 20 or width >= 220 and 16 or 12
            local inner = math.max(60, width - 2 * pad)
            local badgeW = math.min(70, math.max(54, inner * 0.39))
            local headerHeight = width >= 220 and 22 or 32
            heading.Position = U(0, pad, 0, pad)
            heading.Size = U(1, -2 * pad - badgeW - 6, 0, headerHeight)
            badge.Position = U(1, -pad - badgeW, 0, pad + math.floor((headerHeight - 20) / 2))
            badge.Size = U(0, badgeW, 0, 20)
            local below = area ~= nil and inner < 160
            local sparkW = area
                    and (below and math.min(104, inner) or math.min(
                        104,
                        math.max(46, math.floor(inner * 0.34))
                    ))
                or 0
            local metricY = math.max(
                pad + headerHeight + 10,
                height - pad - (description and 58 or 42) - (below and 24 or 0)
            )
            v.Position = U(0, pad, 0, metricY)
            v.Size = U(1, -2 * pad - (area and not below and sparkW + 7 or 0), 0, 32)
            if description then
                description.Position = U(0, pad, 0, metricY + 34)
                description.Size = U(1, -2 * pad, 0, 24)
            end
            if area then
                local sy = below and height - pad - 22 or metricY + 1
                local sh = below and 20 or 30
                area.Position = U(1, -pad - sparkW, 0, sy)
                area.Size = U(0, sparkW, 0, sh)
                drawSparkline(sparkW, sh)
            end
            root:SetAttribute("MetricPadding", pad)
            root:SetAttribute("MetricBaseHeight", height)
            if not o._GridManaged then
                root.Size = U(1, 0, 0, height + (h._progress and 14 or 0))
            end
            if h._progress then
                h._progress.Position = U(0, pad, 0, height + 1)
                h._progress.Size = U(1, -2 * pad, 0, 6)
            end
        end
        function h:Set(value, newTrend)
            v.Text = tostring(value)
            trend(newTrend)
        end
        trend(o.Trend)
        h:Layout(root.AbsoluteSize.X)
        if not o._GridManaged then
            c:connect(root, root:GetPropertyChangedSignal("AbsoluteSize"), function()
                h:Layout(root.AbsoluteSize.X)
            end)
        end
        return h
    end
    function M.MetricGrid(c, p, o)
        o = o or {}
        local root = c:frame(p, {
            Name = "MetricGrid",
            Size = U(1, 0, 0, 0),
            BackgroundTransparency = 1,
            ClipsDescendants = false,
        })
        local h = {
            Root = root,
            Destroy = function()
                root:Destroy()
            end,
        }
        local titleHeight = o.Title == false and 0 or 32
        if titleHeight > 0 then
            local title = label(c, root, o.Title or "Metrics")
            title.Size = U(1, 0, 0, 24)
            title.TextSize = 16
            c:font(title, "SemiBold")
        end
        local holder = c:frame(root, {
            Name = "Metrics",
            Position = U(0, 0, 0, titleHeight),
            Size = U(1, 0, 0, 0),
            BackgroundTransparency = 1,
        })
        local entries = o.Items
            or {
                {
                    Title = "Revenue",
                    Value = "$128,430",
                    Trend = "+14.2%",
                    Description = "Monthly recurring revenue",
                },
                {
                    Title = "Active users",
                    Value = "4,892",
                    Trend = "+8.4%",
                    Description = "312 converted trials",
                },
                {
                    Title = "Retention",
                    Value = "118.6%",
                    Trend = "+2.1%",
                    Description = "Net revenue retention",
                },
                { Title = "Churn", Value = "1.24%", Trend = "-0.4%", Description = "Lowest this quarter" },
            }
        local gap, cards = 16, {}
        for _, e in ipairs(entries) do
            local options = table.clone(e)
            options._GridManaged = true
            table.insert(cards, M.StatCard(c, holder, options))
        end
        local lastWidth
        local function resize()
            local width = root.AbsoluteSize.X
            if width == lastWidth then
                return
            end
            lastWidth = width
            local columns = width >= 832 and 4 or (width >= 410 and 2 or 1)
            local cardWidth = math.max(96, (width - gap * (columns - 1)) / columns)
            local cardHeight = 0
            for _, e in ipairs(entries) do
                cardHeight = math.max(
                    cardHeight,
                    metricHeight(cardWidth, e.Description ~= nil, e.Sparkline and #e.Sparkline > 0)
                )
            end
            local rows = math.ceil(#cards / columns)
            local height = rows * cardHeight + math.max(0, rows - 1) * gap
            holder.Size = U(1, 0, 0, height)
            root.Size = U(1, 0, 0, titleHeight + height)
            for i, card in ipairs(cards) do
                local column = (i - 1) % columns
                local row = math.floor((i - 1) / columns)
                card.Root.Size = U(1 / columns, -gap * (columns - 1) / columns, 0, cardHeight)
                card.Root.Position = U(column / columns, column * gap / columns, 0, row * (cardHeight + gap))
                card:Layout(cardWidth, cardHeight)
            end
        end
        resize()
        c:connect(root, root:GetPropertyChangedSignal("AbsoluteSize"), resize)
        return h
    end
    function M.DataTable(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Records")
        local columns = o.Columns
            or { { Key = "Name", Label = "Name" }, { Key = "Status", Label = "Status" } }
        assert(#columns > 0, "DataTable requires at least one column")
        local rows = clone(o.Rows)
        local selected = {}
        local visible, hidden = {}, {}
        local found = {}
        local filter = nil
        local headerToggle
        local headerButtons = {}
        local sortKey, desc = nil, false
        local query = ""
        local page, pageCount = 1, 1
        local pageSize = math.clamp(math.floor(o.PageSize or 8), 1, 200)
        -- One shared grid, independent of text bounds and UIListLayout spacing.
        local padding = h.Root.FindFirstChildOfClass and h.Root:FindFirstChildOfClass("UIPadding")
        if padding then
            padding.PaddingTop = UDim.new(0, 16)
            padding.PaddingBottom = UDim.new(0, 16)
            padding.PaddingLeft = UDim.new(0, 16)
            padding.PaddingRight = UDim.new(0, 16)
        end
        local toolbar =
            c:frame(h.Root, { Name = "TableToolbar", Size = U(1, 0, 0, 32), BackgroundTransparency = 1 })
        local q = input(c, toolbar, "Search records", "")
        q.Name = "TableSearch"
        q.Size = U(1, -300, 0, 32)
        q.TextSize = 12
        local toolbarRule = divider(c, h.Root)
        toolbarRule.Name = "TableToolbarRule"
        toolbarRule.BackgroundTransparency = 0.35
        local columnMenu = col(c, h.Root, "Columns")
        columnMenu.Visible = false
        local viewport = c:create("ScrollingFrame", h.Root, {
            Name = "TableViewport",
            Size = U(1, 0, 0, 40),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = U(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 4,
            ClipsDescendants = true,
        })
        c:bind(viewport, "ScrollBarImageColor3", "Muted")
        local grid =
            c:frame(viewport, { Name = "TableGrid", Size = U(1, 0, 0, 40), BackgroundTransparency = 1 })
        local headers = c:frame(grid, {
            Name = "TableHeaders",
            Position = U(0, 0, 0, 0),
            Size = U(1, 0, 0, 32),
            BackgroundTransparency = 0.55,
        }, "Elevated")
        c:radius(headers, 5)
        local body = c:frame(
            grid,
            { Name = "Rows", Position = U(0, 0, 0, 32), Size = U(1, 0, 0, 0), BackgroundTransparency = 1 }
        )
        local foot =
            c:frame(h.Root, { Name = "TableFooter", Size = U(1, 0, 0, 32), BackgroundTransparency = 1 })
        local pager =
            c:frame(foot, { Name = "TablePager", Size = U(0, 132, 0, 32), BackgroundTransparency = 1 })
        local status, pageIndicator, prev, nextButton, prevIcon, nextIcon
        local function key(row, i)
            return row[o.IdKey or "Id"] or i
        end
        local function numeric(f)
            if f.Align then
                return tostring(f.Align):lower() == "right"
            end
            if f.Key == (o.FilterKey or "Status") then
                return false
            end
            for _, row in ipairs(rows) do
                if row[f.Key] ~= nil then
                    return type(row[f.Key]) == "number"
                end
            end
            return false
        end
        local function minimum(f, j)
            return math.max(
                48,
                tonumber(f.MinWidth)
                    or (
                        f.Key == (o.FilterKey or "Status") and 110
                        or (numeric(f) and 112 or (j == 1 and 184 or 116))
                    )
            )
        end
        local checkWidth, actionWidth = 36, 30
        local headerCells, bodyCells = {}, {}
        local function metrics()
            local min, total = checkWidth + actionWidth, 0
            for j, f in ipairs(visible) do
                min = min + math.ceil(minimum(f, j))
                total = total + math.max(0.1, tonumber(f.Weight) or (j == 1 and 1.6 or 1))
            end
            return min, total
        end
        -- Roblox stores UDim offsets as integers. Rounding position and size
        -- independently from affine expressions can create a two-pixel overlap.
        -- Allocate one sequence of integer edges, then derive both header AND row
        -- geometry from adjacent edges. Last edge reserves the fixed action slot.
        local function geometry(rawWidth)
            local min, total = metrics()
            local w = math.max(min, math.floor(rawWidth + 0.5))
            local extra = w - min
            local edges = { checkWidth }
            local base, weight = checkWidth, 0
            for j, f in ipairs(visible) do
                base = base + math.ceil(minimum(f, j))
                weight = weight + math.max(0.1, tonumber(f.Weight) or (j == 1 and 1.6 or 1))
                edges[j + 1] = j == #visible and w - actionWidth
                    or math.floor(base + extra * weight / total + 0.5)
            end
            return w, edges
        end
        local function placeCell(slot, j, edges)
            slot.Position = U(0, edges[j], 0, 0)
            slot.Size = U(0, edges[j + 1] - edges[j], 1, 0)
        end
        local function cell(r, j)
            local f = visible[j]
            local slot =
                c:frame(r, { Name = "Cell_" .. f.Key, BackgroundTransparency = 1, ClipsDescendants = true })
            local _, edges = geometry(viewport.AbsoluteSize.X)
            placeCell(slot, j, edges)
            local targets = r == headers and headerCells or bodyCells
            targets[#targets + 1] = { slot, j }
            return slot
        end
        local function paintCheck(button, checked, mixed)
            button:SetAttribute("Selected", checked == true)
            local square = button.FindFirstChild and button:FindFirstChild("Checkbox") or nil
            if not square then
                for _, child in ipairs(button:GetChildren()) do
                    if child.Name == "Checkbox" then
                        square = child
                        break
                    end
                end
            end
            if square then
                c:bind(square, "BackgroundColor3", (checked or mixed) and "Primary" or "Surface")
                for _, child in ipairs(square:GetChildren()) do
                    if child.Name == "CheckMark" then
                        child.Text = checked and "✓" or mixed and "−" or ""
                        c:bind(child, "TextColor3", "PrimaryText")
                    end
                end
            end
        end
        local function check(r, checked, fn, y)
            local b = c:button(r, "", {
                Name = "Selection",
                Position = U(0, 6, 0, y - 2),
                Size = U(0, 24, 0, 24),
                BackgroundTransparency = 1,
                TextSize = 12,
            }, "Secondary")
            c:radius(b, 5)
            c:connect(b, b.Activated, fn)
            local square =
                c:frame(b, { Name = "Checkbox", Position = U(0, 4, 0, 4), Size = U(0, 16, 0, 16) }, "Surface")
            c:radius(square, 4)
            c:stroke(square, "Border")
            c:text(square, "", {
                Name = "CheckMark",
                Size = U(1, 0, 1, 0),
                TextSize = 12,
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "PrimaryText")
            paintCheck(b, checked, false)
            return b
        end
        local function resizeGrid(height)
            local w, edges = geometry(viewport.AbsoluteSize.X)
            grid.Size = U(0, w, 0, height)
            viewport.CanvasSize = U(0, w, 0, height)
            for _, entry in ipairs(headerCells) do
                placeCell(entry[1], entry[2], edges)
            end
            for _, entry in ipairs(bodyCells) do
                placeCell(entry[1], entry[2], edges)
            end
            viewport.Size = U(1, 0, 0, height + (w > viewport.AbsoluteSize.X and 6 or 0))
        end
        local gridHeight = 32
        c:connect(viewport, viewport:GetPropertyChangedSignal("AbsoluteSize"), function()
            resizeGrid(gridHeight)
        end)
        local function draw()
            clear(body)
            bodyCells = {}
            found = {}
            for i, v in ipairs(rows) do
                local matched = query == ""
                if not matched then
                    for _, f in ipairs(columns) do
                        if string.find(string.lower(tostring(v[f.Key] or "")), query, 1, true) then
                            matched = true
                            break
                        end
                    end
                end
                if
                    matched
                    and (not filter or tostring(v[o.FilterKey or "Status"] or ""):lower() == filter:lower())
                then
                    table.insert(found, { v, i })
                end
            end
            if sortKey then
                table.sort(found, function(a, b)
                    local x, y = a[1][sortKey], b[1][sortKey]
                    if type(x) ~= "number" or type(y) ~= "number" then
                        x = string.lower(tostring(x or ""))
                        y = string.lower(tostring(y or ""))
                    end
                    if x == y then
                        return a[2] < b[2]
                    end
                    if desc then
                        return x > y
                    end
                    return x < y
                end)
            end
            pageCount = math.max(1, math.ceil(#found / pageSize))
            page = math.clamp(page, 1, pageCount)
            local start, ending = (page - 1) * pageSize + 1, math.min(page * pageSize, #found)
            local n = 0
            for _ in pairs(selected) do
                n = n + 1
            end
            status.Text =
                string.format("%d–%d of %d  •  %d selected", #found > 0 and start or 0, ending, #found, n)
            pageIndicator.Text = string.format("%d / %d", page, pageCount)
            local canBack, canNext = page > 1, page < pageCount
            prev.Active = canBack
            prev.Selectable = canBack
            nextButton.Active = canNext
            nextButton.Selectable = canNext
            prev.BackgroundTransparency = canBack and 0 or 0.35
            nextButton.BackgroundTransparency = canNext and 0 or 0.35
            if c._paintIcon and prevIcon then
                c:_paintIcon(prevIcon, canBack and "Text" or "Subtle")
            else
                prev.TextTransparency = canBack and 0 or 0.5
            end
            if c._paintIcon and nextIcon then
                c:_paintIcon(nextIcon, canNext and "Text" or "Subtle")
            else
                nextButton.TextTransparency = canNext and 0 or 0.5
            end
            local all = #found > 0
            local some = false
            for i = start, ending do
                local pair = found[i]
                if not selected[key(pair[1], pair[2])] then
                    all = false
                else
                    some = true
                end
            end
            paintCheck(headerToggle, all, some and not all)
            for k, b in pairs(headerButtons) do
                b.Text = (b:GetAttribute("Heading") or k)
                    .. (sortKey == k and (desc and " ↓" or " ↑") or "")
            end
            local rowHeight = 42
            for idx = start, ending do
                local pair = found[idx]
                local row = pair[1]
                local id = key(row, pair[2])
                local r = c:frame(body, {
                    Name = "TableRow",
                    Position = U(0, 0, 0, (idx - start) * rowHeight),
                    Size = U(1, 0, 0, rowHeight),
                    BackgroundTransparency = 1,
                })
                if selected[id] then
                    r.BackgroundTransparency = 0
                    c:bind(r, "BackgroundColor3", "Elevated")
                    c:radius(r, 4)
                end
                check(r, selected[id] == true, function()
                    selected[id] = not selected[id] or nil
                    callback(c, o.OnSelection, id, selected[id] == true, row)
                    draw()
                end, 11)
                for j, f in ipairs(visible) do
                    local cellFrame = cell(r, j)
                    local v = tostring(row[f.Key] or "")
                    local align = numeric(f) and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
                    if f.Format then
                        v = tostring(f.Format(row[f.Key], row))
                    end
                    if f.Key == (o.FilterKey or "Status") then
                        local state = v:lower()
                        local token = (state == "active" or state == "settled") and "Success"
                            or ((state == "past due" or state == "declined") and "Danger" or "Muted")
                        local badge, t = pill(c, cellFrame, v, token, 1)
                        badge.Name = "StatusPill"
                        badge.Position = U(0, 8, 0, 12)
                        badge.Size = U(0, math.min(minimum(f, j) - 16, math.max(46, #v * 6 + 14)), 0, 18)
                        badge.ClipsDescendants = true
                        c:bind(badge, "BackgroundColor3", token)
                        badge.BackgroundTransparency = 0.9
                        local stroke = badge.FindFirstChildOfClass and badge:FindFirstChildOfClass("UIStroke")
                        if stroke then
                            stroke.Enabled = false
                        end
                        t.TextTruncate = Enum.TextTruncate.AtEnd
                    elseif j == 1 then
                        local img = assetImage(row.Avatar)
                        local initials = type(row.Initials) == "string" and row.Initials:sub(1, 4) or nil
                        local textLeft = 8
                        if not numeric(f) and (img or initials) then
                            local a = c:frame(cellFrame, {
                                Name = "AccountAvatar",
                                Position = U(0, 8, 0, 8),
                                Size = U(0, 26, 0, 26),
                                ClipsDescendants = true,
                            }, "Secondary")
                            c:radius(a, 7)
                            if img then
                                local im = c:create("ImageLabel", a, {
                                    Name = "AvatarImage",
                                    Size = U(1, 0, 1, 0),
                                    Image = img,
                                    BackgroundTransparency = 1,
                                    ScaleType = Enum.ScaleType.Crop,
                                })
                                c:radius(im, 7)
                            else
                                c:text(a, initials, {
                                    Size = U(1, 0, 1, 0),
                                    TextSize = 10,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                }, "Muted")
                            end
                            textLeft = 42
                        end
                        local primary = act(c, cellFrame, v, function()
                            h:Open(row)
                        end)
                        flat(c, primary, "Text")
                        c:font(primary, Enum.Font.GothamMedium)
                        primary.TextSize = 12
                        primary.TextTruncate = Enum.TextTruncate.AtEnd
                        primary.Position = U(0, textLeft, 0, row.Email and 3 or 7)
                        primary.Size = U(1, -textLeft - 8, 0, row.Email and 21 or 28)
                        primary.TextXAlignment = align
                        if row.Email then
                            c:text(cellFrame, tostring(row.Email), {
                                Position = U(0, textLeft, 0, 23),
                                Size = U(1, -textLeft - 8, 0, 14),
                                TextSize = 11,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                TextXAlignment = Enum.TextXAlignment.Left,
                            }, "Muted")
                        end
                    else
                        c:text(cellFrame, v, {
                            Position = U(0, 8, 0, 7),
                            Size = U(1, -16, 0, 28),
                            TextSize = 12,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            TextXAlignment = align,
                        }, "Text")
                    end
                end
                local detail = act(c, r, "⋯", function()
                    h:Open(row)
                end)
                detail.Name = "RowActions"
                flat(c, detail, "Muted")
                detail.TextXAlignment = Enum.TextXAlignment.Center
                detail.TextSize = 15
                detail.Position = U(1, -28, 0, 10)
                detail.Size = U(0, 24, 0, 22)
                c:frame(r, {
                    Name = "RowDivider",
                    Position = U(0, 0, 1, -1),
                    Size = U(1, 0, 0, 1),
                    BackgroundTransparency = 0.3,
                }, "Border")
            end
            local height = math.max(1, ending - start + 1) * rowHeight
            if #found == 0 then
                local empty = label(c, body, "No matching records", "Muted")
                empty.Position = U(0, 8, 0, 9)
            end
            body.Size = U(1, 0, 0, height)
            gridHeight = 32 + height
            resizeGrid(gridHeight)
        end
        local details, drawer, activeRow
        local function renderDetails(parent, row)
            local title = label(c, parent, tostring(row.Name or row[columns[1].Key] or "Record"))
            title.TextSize = 17
            c:font(title, "SemiBold")
            title.Size = U(1, 0, 0, 26)
            if row.Email then
                local email = label(c, parent, row.Email, "Muted")
                email.TextSize = 12
            end
            divider(c, parent)
            for _, f in ipairs(columns) do
                local value = row[f.Key]
                if f.Format then
                    value = f.Format(value, row)
                end
                local field = label(c, parent, f.Label or f.Key, "Muted")
                field.TextSize = 11
                field.Size = U(1, 0, 0, 16)
                local t = label(c, parent, tostring(value or ""), "Text")
                t.TextSize = 13
                t.TextWrapped = true
                t.TextTruncate = Enum.TextTruncate.None
                t.AutomaticSize = Enum.AutomaticSize.Y
                t.Size = U(1, 0, 0, 19)
                divider(c, parent)
            end
        end
        function h:CloseDetails()
            if drawer then
                drawer:Close()
            end
            if details then
                details.Visible = false
            end
        end
        function h:Open(row)
            activeRow = row
            if c.Drawer and o.DetailsMode ~= "Inline" then
                if not drawer then
                    -- Zero-size programmatic anchor in the manual toolbar, not the vertical
                    -- table list. The portal still observes ancestor visibility and cleans up.
                    drawer = c:Drawer(toolbar, {
                        Title = "Record details",
                        Name = "RecordDrawer",
                        Width = 390,
                        Side = "right",
                        HideFooter = false,
                        Render = function(scroll)
                            local content = col(c, scroll, "RecordDetailContent")
                            content.Size = U(1, -8, 0, 0)
                            c:pad(content, 10)
                            renderDetails(content, activeRow)
                        end,
                    })
                    drawer.Root.Size = U(0, 0, 0, 0)
                    drawer.Root.Position = U(0, 0, 0, 0)
                    if drawer.Trigger then
                        drawer.Trigger.BackgroundTransparency = 1
                        drawer.Trigger.Text = ""
                        drawer.Trigger.Active = false
                        drawer.Trigger.Selectable = false
                    end
                    h.RecordDrawer = drawer
                end
                drawer:Close()
                drawer:Open()
            else
                if not details then
                    details = col(c, h.Root, "RecordDetails")
                end
                clear(details)
                details.Visible = true
                renderDetails(details, row)
                act(c, details, "Close details", function()
                    h:CloseDetails()
                end)
            end
            callback(c, o.OnOpen, row)
        end
        function h:Sort(k)
            if sortKey == k then
                desc = not desc
            else
                sortKey = k
                desc = false
            end
            page = 1
            draw()
        end
        local function buildHeader()
            clear(headers)
            headerCells = {}
            visible = {}
            headerButtons = {}
            for _, f in ipairs(columns) do
                if not hidden[f.Key] then
                    table.insert(visible, f)
                end
            end
            headerToggle = check(headers, false, function()
                local first = (page - 1) * pageSize + 1
                local last = math.min(page * pageSize, #found)
                local mark = headerToggle:GetAttribute("Selected") ~= true
                for i = first, last do
                    local pair = found[i]
                    local id = key(pair[1], pair[2])
                    if (selected[id] == true) ~= mark then
                        selected[id] = mark or nil
                        callback(c, o.OnSelection, id, mark, pair[1])
                    end
                end
                draw()
            end, 6)
            for j, f in ipairs(visible) do
                local slot = cell(headers, j)
                local b = act(c, slot, f.Label or f.Key, function()
                    h:Sort(f.Key)
                end)
                flat(c, b, "Muted")
                b.Position = U(0, 8, 0, 2)
                b.Size = U(1, -16, 0, 28)
                b.TextSize = 11
                b.TextTruncate = Enum.TextTruncate.AtEnd
                b.TextXAlignment = numeric(f) and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
                headerButtons[f.Key] = b
                b:SetAttribute("Heading", f.Label or f.Key)
            end
        end
        function h:SetColumnVisible(k, v)
            if not v and #visible <= 1 and not hidden[k] then
                return false
            end
            hidden[k] = not v or nil
            buildHeader()
            draw()
            return true
        end
        local filterItems = o.Filters or { "All", "Active", "Trialing", "Past Due" }
        assert(#filterItems > 0, "Filters cannot be empty")
        local filterButton
        local tabs = {}
        function h:SetFilter(value)
            if value == nil or value == "All" then
                filter = nil
            else
                filter = value
            end
            if filterButton then
                filterButton.Text = "Status: " .. (filter or "All")
            end
            for name, b in pairs(tabs) do
                local selected = name == (filter or "All")
                c:bind(b, "BackgroundColor3", selected and "Secondary" or "Surface")
                c:bind(b, "TextColor3", selected and "Text" or "Muted")
            end
            page = 1
            draw()
        end
        filterButton = act(c, toolbar, "Status: All", function()
            local i = table.find(filterItems, filter or "All") or 0
            h:SetFilter(filterItems[i % #filterItems + 1])
        end)
        filterButton.Name = "TableFilter"
        local cb = act(c, toolbar, "Columns", function()
            columnMenu.Visible = not columnMenu.Visible
        end)
        cb.Name = "TableColumns"
        local eb = act(c, toolbar, "Export", function()
            local result = {}
            for _, pair in ipairs(found) do
                table.insert(result, pair[1])
            end
            h.LastExport = { Rows = result, Columns = clone(visible) }
            callback(c, o.OnExport, result, clone(visible))
        end)
        eb.Name = "TableExport"
        local toolbarButtons = { filterButton, cb, eb }
        for _, button in ipairs(toolbarButtons) do
            button.TextSize = 12
            button.TextTruncate = Enum.TextTruncate.AtEnd
            local inset = c:pad(button, 0)
            if inset then
                inset.PaddingLeft = UDim.new(0, 6)
                inset.PaddingRight = UDim.new(0, 6)
            end
            if c.PressFeedback then
                c:PressFeedback(button)
            end
        end
        local lastToolbarWidth
        local function layoutToolbar()
            local measured = toolbar.AbsoluteSize.X
            local width = math.max(1, math.floor(measured > 0 and measured or 440))
            if width == lastToolbarWidth then
                return
            end
            lastToolbarWidth = width
            local gap = 6
            local height = 32
            local top = 0
            local columns
            if width >= 420 then
                columns = 3
            else
                top = height + gap
                columns = width >= 250 and 3 or width >= 140 and 2 or 1
            end
            local buttonWidth = math.min(96, math.max(1, math.floor((width - (columns - 1) * gap) / columns)))
            local groupWidth = columns * buttonWidth + (columns - 1) * gap
            local x = width - groupWidth
            if top == 0 then
                q.Size = U(0, math.max(1, math.min(256, x - 8)), 0, height)
            else
                q.Size = U(1, 0, 0, height)
            end
            q.Position = U(0, 0, 0, 0)
            toolbar.Size = U(
                1,
                0,
                0,
                top
                    + math.ceil(#toolbarButtons / columns) * height
                    + (math.ceil(#toolbarButtons / columns) - 1) * gap
            )
            for i, button in ipairs(toolbarButtons) do
                local col = (i - 1) % columns
                local row = math.floor((i - 1) / columns)
                button.Position = U(0, x + col * (buttonWidth + gap), 0, top + row * (height + gap))
                button.Size = U(0, buttonWidth, 0, height)
            end
        end
        layoutToolbar()
        c:connect(toolbar, toolbar:GetPropertyChangedSignal("AbsoluteSize"), layoutToolbar)
        for _, f in ipairs(columns) do
            local b
            b = act(c, columnMenu, "✓ " .. (f.Label or f.Key), function()
                if h:SetColumnVisible(f.Key, hidden[f.Key] == true) then
                    b.Text = (hidden[f.Key] and "○ " or "✓ ") .. (f.Label or f.Key)
                end
            end)
        end
        buildHeader()
        function h:GetPage()
            return page
        end
        function h:GetPageCount()
            return pageCount
        end
        function h:SetPage(value)
            value = tonumber(value)
            if not value or value ~= value then
                return false
            end
            local target = math.clamp(math.floor(value), 1, pageCount)
            if target == page then
                return false
            end
            page = target
            draw()
            callback(c, o.OnPageChanged, page, pageCount)
            return true
        end
        function h:NextPage()
            return self:SetPage(page + 1)
        end
        function h:PreviousPage()
            return self:SetPage(page - 1)
        end
        prev = act(c, pager, c._icon and "" or "‹", function()
            h:PreviousPage()
        end)
        prev.Name = "PagePrev"
        prev.Size = U(0, 32, 0, 32)
        pageIndicator = label(c, pager, "", "Muted")
        pageIndicator.Name = "PageIndicator"
        pageIndicator.Size = U(0, 56, 0, 32)
        pageIndicator.TextXAlignment = Enum.TextXAlignment.Center
        pageIndicator.TextSize = 12
        nextButton = act(c, pager, c._icon and "" or "›", function()
            h:NextPage()
        end)
        nextButton.Name = "PageNext"
        nextButton.Size = U(0, 32, 0, 32)
        if c._icon then
            prevIcon = c:_icon(prev, "chevron-left", U(0.5, -8, 0.5, -8), "Text")
            nextIcon = c:_icon(nextButton, "chevron-right", U(0.5, -8, 0.5, -8), "Text")
        end
        if c.PressFeedback then
            c:PressFeedback(prev)
            c:PressFeedback(nextButton)
        end
        status = label(c, foot, "", "Muted")
        status.Name = "ResultsStatus"
        status.TextSize = 11
        status.TextTruncate = Enum.TextTruncate.AtEnd
        h.Pager = { Root = pager, Prev = prev, Next = nextButton, Indicator = pageIndicator, Status = status }
        h.Toolbar = { Root = toolbar, Search = q, Filter = filterButton, Columns = cb, Export = eb }
        local lastFooterWidth
        local function layoutFooter()
            local width = math.max(1, math.floor(foot.AbsoluteSize.X > 0 and foot.AbsoluteSize.X or 440))
            if width == lastFooterWidth then
                return
            end
            lastFooterWidth = width
            local stack = width < 300
            local pagerWidth = math.min(width, 132)
            local arrowWidth = math.min(32, math.max(1, math.floor(pagerWidth / 4)))
            local gap = pagerWidth >= 90 and 6 or 2
            foot.Size = U(1, 0, 0, stack and 64 or 32)
            status.Position = U(0, 0, 0, 0)
            status.Size = stack and U(1, 0, 0, 26) or U(1, -pagerWidth - 8, 0, 32)
            pager.Position = U(1, -pagerWidth, 0, stack and 32 or 0)
            pager.Size = U(0, pagerWidth, 0, 32)
            prev.Position = U(0, 0, 0, 0)
            prev.Size = U(0, arrowWidth, 0, 32)
            pageIndicator.Position = U(0, arrowWidth + gap, 0, 0)
            pageIndicator.Size = U(0, math.max(1, pagerWidth - arrowWidth * 2 - gap * 2), 0, 32)
            nextButton.Position = U(1, -arrowWidth, 0, 0)
            nextButton.Size = U(0, arrowWidth, 0, 32)
        end
        layoutFooter()
        c:connect(foot, foot:GetPropertyChangedSignal("AbsoluteSize"), layoutFooter)
        c:connect(q, q:GetPropertyChangedSignal("Text"), function()
            local value = string.lower(q.Text)
            if value ~= query then
                query = value
                page = 1
                draw()
            end
        end)
        function h:SetRows(data)
            rows = clone(data)
            selected = {}
            page = 1
            buildHeader()
            draw()
        end
        function h:SetQuery(s)
            local value = tostring(s or "")
            local normalized = value:lower()
            if normalized == query then
                q.Text = value
                return false
            end
            query = normalized
            page = 1
            q.Text = value
            draw()
            return true
        end
        function h:GetSelection()
            return table.clone(selected)
        end
        draw()
        return h
    end
    function M.FilterBar(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Filters")
        local choices = o.Items or { "Active", "Pending", "Archived" }
        local picked = {}
        local buttons = {}
        local function redraw()
            for k, b in pairs(buttons) do
                b.Text = (picked[k] and "✓ " or "") .. k
            end
            callback(c, o.OnChange, table.clone(picked))
        end
        for _, name in ipairs(choices) do
            buttons[name] = act(c, h.Root, name, function()
                picked[name] = not picked[name] or nil
                redraw()
            end)
        end
        function h:Reset()
            picked = {}
            redraw()
        end
        act(c, h.Root, "Clear filters", function()
            h:Reset()
        end)
        return h
    end
    local function form(c, p, o, title, fields, caption, handler)
        local h = block(c, p, o, title)
        local boxes = {}
        for _, f in ipairs(fields) do
            label(c, h.Root, f[2], "Muted")
            boxes[f[1]] = input(c, h.Root, f[2], (o.Values or {})[f[1]])
        end
        function h:GetValues()
            local out = {}
            for k, b in pairs(boxes) do
                out[k] = b.Text
            end
            return out
        end
        h.Fields = boxes
        act(c, h.Root, caption, function()
            callback(c, handler, h:GetValues())
        end)
        return h
    end
    function M.ProfileForm(c, p, o)
        o = o or {}
        return form(
            c,
            p,
            o,
            "Profile",
            { { "Name", "Display name" }, { "Timezone", "Time zone" }, { "Bio", "Bio" } },
            "Save profile",
            o.OnSave
        )
    end
    function M.LoginForm(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Sign in")
        label(c, h.Root, "Continue with your current Roblox session.", "Muted")
        act(c, h.Root, "Continue", function()
            callback(c, o.OnContinue)
        end)
        return h
    end
    function M.TeamMembers(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Team members")
        local rows = col(c, h.Root, "Members")
        local data = {}
        local roles = o.Roles or { "Member", "Editor", "Admin" }
        assert(#roles > 0, "Roles cannot be empty")
        local function add(v)
            local entry = table.clone(v)
            table.insert(data, entry)
            local r = line(c, rows)
            label(c, r, entry.Name, nil, 0.55)
            local b
            b = act(c, r, entry.Role or roles[1], function()
                local i = table.find(roles, entry.Role or roles[1]) or 0
                entry.Role = roles[i % #roles + 1]
                b.Text = entry.Role
                callback(c, o.OnRole, entry.Name, entry.Role)
            end, 0.45)
        end
        for _, v in ipairs(o.Items or {}) do
            add(v)
        end
        local invite = input(c, h.Root, "Member display name", "")
        act(c, h.Root, "Add member locally", function()
            if invite.Text ~= "" then
                add({ Name = invite.Text, Role = roles[1] })
                callback(c, o.OnInvite, invite.Text)
                invite.Text = ""
            end
        end)
        return h
    end
    function M.SecuritySettings(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Security")
        local enabled = o.Enabled == true
        local b
        b = act(c, h.Root, "Two-step verification: " .. (enabled and "on" or "off"), function()
            enabled = not enabled
            b.Text = "Two-step verification: " .. (enabled and "on" or "off")
            callback(c, o.OnToggle, enabled)
        end)
        for _, s in ipairs(o.Sessions or {}) do
            local r = line(c, h.Root)
            label(c, r, s, nil, 0.65)
            act(c, r, "Revoke", function()
                r:Destroy()
                callback(c, o.OnRevoke, s)
            end, 0.35)
        end
        return h
    end
    function M.BillingCard(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Billing")
        label(c, h.Root, o.Plan or "Free plan")
        label(c, h.Root, o.Detail or "No active subscription", "Muted")
        act(c, h.Root, "Manage plan", function()
            callback(c, o.OnManage)
        end)
        return h
    end
    function M.PromptComposer(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Compose")
        local top = line(c, h.Root)
        local hasAttach = o.OnAttach or o.Presets
        local menu
        label(c, top, o.Context or "Workspace", "Muted", hasAttach and 0.54 or 0.64)
        local models = o.Models or { "Gemini", "Claude", "GPT" }
        assert(#models > 0, "Models cannot be empty")
        h.Model = o.SelectedModel or models[1]
        local modelButton
        modelButton = act(c, top, h.Model .. "  ▾", function()
            local i = table.find(models, h.Model) or 0
            h:SetModel(models[i % #models + 1])
        end, hasAttach and 0.28 or 0.36)
        function h:SetModel(model)
            h.Model = model
            modelButton.Text = model .. "  ▾"
            callback(c, o.OnModelChange, model)
        end
        if hasAttach then
            act(c, top, "+ Attach", function()
                menu.Visible = not menu.Visible
            end, 0.18)
            menu = col(c, h.Root, "Attach menu")
            menu.Visible = false
        end
        local attached, refs = {}, {}
        local tiles = c:frame(
            h.Root,
            { Name = "Attachments", Size = U(1, 0, 0, 0), BackgroundTransparency = 1, Visible = false }
        )
        local grid = c:create(
            "UIGridLayout",
            tiles,
            { CellPadding = U(0, 8, 0, 8), CellSize = U(1, 0, 0, 82), SortOrder = Enum.SortOrder.LayoutOrder }
        )
        local function reflow()
            local w = tiles.AbsoluteSize.X
            local cols = w >= 735 and 3 or w >= 480 and 2 or 1
            grid.FillDirectionMaxCells = cols
            grid.CellSize = U(1 / cols, -(cols - 1) * 8 / cols, 0, 82)
            local rows = math.ceil(#attached / cols)
            tiles.Visible = rows > 0
            tiles.Size = U(1, 0, 0, rows > 0 and rows * 82 + (rows - 1) * 8 or 0)
        end
        c:connect(tiles, tiles:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        function h:RemoveAttachment(id)
            local ref = refs[id]
            if not ref then
                return false
            end
            refs[id] = nil
            local i = table.find(attached, ref.Model)
            if i then
                table.remove(attached, i)
            end
            ref.Root:Destroy()
            reflow()
            callback(c, o.OnRemoveAttachment, id)
            return true
        end
        local seq = 0
        function h:AddAttachment(item)
            local a = type(item) == "table" and table.clone(item) or { Name = tostring(item) }
            seq = seq + 1
            a.Id = a.Id or seq
            a.Name = tostring(a.Name or "Attachment")
            a.Progress = math.clamp(tonumber(a.Progress) or 1, 0, 1)
            if refs[a.Id] then
                return false
            end
            table.insert(attached, a)
            local tile =
                c:frame(tiles, { Name = "Attachment", Size = U(1, 0, 0, 82), LayoutOrder = seq }, "Elevated")
            c:radius(tile, 7)
            c:stroke(tile, "Border")
            local kind = tostring(a.Kind or "File"):upper()
            local short = kind:sub(1, 3)
            if kind:find("CSV", 1, true) then
                short = "CSV"
            elseif kind:find("DOCUMENT", 1, true) then
                short = "DOC"
            elseif kind:find("CODE", 1, true) then
                short = "</>"
            end
            local icon = c:frame(tile, { Position = U(0, 8, 0, 10), Size = U(0, 32, 0, 32) }, "Secondary")
            c:radius(icon, 6)
            c:text(icon, short, {
                Size = U(1, 0, 1, 0),
                TextSize = 10,
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Primary")
            c:text(tile, a.Name, {
                Position = U(0, 48, 0, 10),
                Size = U(1, -84, 0, 21),
                TextSize = 13,
                Font = Enum.Font.GothamMedium,
            }, "Text")
            local x = c:button(tile, "×", {
                Position = U(1, -31, 0, 7),
                Size = U(0, 24, 0, 24),
                BackgroundTransparency = 1,
                TextSize = 15,
            }, "Secondary")
            c:radius(x, 5)
            c:connect(x, x.Activated, function()
                h:RemoveAttachment(a.Id)
            end)
            local status = c:text(
                tile,
                "",
                { Position = U(0, 48, 0, 30), Size = U(1, -56, 0, 21), TextSize = 11 },
                "Muted"
            )
            local progressArea = c:frame(
                tile,
                { Position = U(0, 8, 1, -16), Size = U(1, -16, 0, 7), BackgroundTransparency = 1 }
            )
            local fill = meter(c, progressArea, a.Progress)
            refs[a.Id] = { Model = a, Root = tile, Label = status, Fill = fill }
            h:SetAttachmentProgress(a.Id, a.Progress)
            reflow()
            return a.Id
        end
        function h:SetAttachmentProgress(id, value)
            local ref = refs[id]
            if not ref then
                return false
            end
            value = math.clamp(value, 0, 1)
            ref.Model.Progress = value
            ref.Label.Text = tostring(ref.Model.Size or "")
                .. " · "
                .. (value == 1 and "Ready" or math.floor(value * 100 + 0.5) .. "%")
            ref.Fill.Size = U(value, 0, 1, 0)
            c:bind(ref.Fill, "BackgroundColor3", value == 1 and "Success" or "Primary")
            return true
        end
        for _, a in ipairs(o.Attachments or {}) do
            h:AddAttachment(a)
        end
        if hasAttach then
            for _, a in ipairs(o.Presets or {}) do
                act(c, menu, a.Name, function()
                    h:AddAttachment(a)
                    menu.Visible = false
                end)
            end
            if o.OnAttach then
                for _, kind in ipairs({ "Image", "Video", "Document / CSV", "Code" }) do
                    act(c, menu, kind, function()
                        menu.Visible = false
                        callback(c, o.OnAttach, h, kind)
                    end)
                end
            end
        end
        local box = input(c, h.Root, "Ask me anything…", "")
        box.MultiLine = true
        box.Size = U(1, 0, 0, 76)
        box.TextWrapped = true
        box.TextYAlignment = Enum.TextYAlignment.Top
        h.Input = box
        local suggestions = o.Suggestions or {}
        if #suggestions > 0 then
            local rows =
                c:frame(h.Root, { Name = "Suggestions", Size = U(1, 0, 0, 30), BackgroundTransparency = 1 })
            local chips = c:create("UIGridLayout", rows, {
                CellPadding = U(0, 6, 0, 6),
                CellSize = U(1, 0, 0, 28),
                SortOrder = Enum.SortOrder.LayoutOrder,
            })
            local function arrange()
                local width = rows.AbsoluteSize.X
                local n = width >= 580 and 3 or width >= 350 and 2 or 1
                chips.FillDirectionMaxCells = n
                chips.CellSize = U(1 / n, -(n - 1) * 6 / n, 0, 28)
                local count = math.ceil(#suggestions / n)
                rows.Size = U(1, 0, 0, count * 28 + (count - 1) * 6)
            end
            for i, txt in ipairs(suggestions) do
                local b = act(c, rows, txt, function()
                    box.Text = txt
                    box:CaptureFocus()
                end)
                b.LayoutOrder = i
                b.BackgroundTransparency = 1
                b.TextSize = 12
            end
            arrange()
            c:connect(rows, rows:GetPropertyChangedSignal("AbsoluteSize"), arrange)
        end
        local hint = label(c, h.Root, "", "Danger")
        hint.Visible = false
        local bottom = line(c, h.Root)
        h.AutoSync = o.AutoSync == true
        local sync
        sync = act(c, bottom, h.AutoSync and "✓ Auto-sync" or "○ Auto-sync", function()
            h.AutoSync = not h.AutoSync
            sync.Text = h.AutoSync and "✓ Auto-sync" or "○ Auto-sync"
            callback(c, o.OnAutoSync, h.AutoSync)
        end, 0.5)
        flat(c, sync, "Muted")
        function h:Submit()
            if box.Text:match("%S") then
                local msg = box.Text
                local copy = {}
                for i, v in ipairs(attached) do
                    copy[i] = table.clone(v)
                end
                box.Text = ""
                hint.Text = ""
                hint.Visible = false
                for _, ref in pairs(refs) do
                    ref.Root:Destroy()
                end
                attached = {}
                refs = {}
                reflow()
                callback(c, o.OnSubmit, msg, copy, h.Model, h.AutoSync)
            else
                hint.Text = "Enter a prompt first."
                hint.Visible = true
            end
        end
        local run = act(c, bottom, "Run agent  ↗", function()
            h:Submit()
        end, 0.5)
        c:bind(run, "BackgroundColor3", "Primary")
        c:bind(run, "TextColor3", "PrimaryText")
        reflow()
        return h
    end
    function M.AgentProgress(c, p, o)
        o = o or {}
        if o.Variant == "search-stream" then
            return M.CommandSearchStream(c, p, o)
        end
        local h = block(c, p, o, "Agent workflow")
        local stages = clone(o.Stages or { "Queued", "Working", "Awaiting review", "Complete" })
        assert(#stages > 0, "Stages cannot be empty")
        local controls =
            c:frame(h.Root, { Name = "WorkflowControls", Size = U(1, 0, 0, 30), BackgroundTransparency = 1 })
        local s = label(c, controls, "", "Text")
        s.Size = U(1, -100, 1, 0)
        s.TextSize = 11
        local pause = act(c, controls, "Pause", function()
            if h.Completed then
                h.Paused = false
                h.FollowActive = true
                h:SetStage(1)
                callback(c, o.OnPause, false)
            else
                h:SetPaused(not h.Paused)
            end
        end)
        pause.Name = "WorkflowPause"
        pause.Position = U(1, -96, 0, 1)
        pause.Size = U(0, 64, 0, 27)
        pause.TextSize = 11
        local add = act(c, controls, "+", function()
            h:AddStage({
                Title = "Follow-up review " .. tostring(#stages + 1),
                Detail = "Locally added workflow checkpoint.",
            })
        end)
        add.Name = "WorkflowAdd"
        add.Position = U(1, -27, 0, 1)
        add.Size = U(0, 27, 0, 27)
        add.TextSize = 18
        local rule = divider(c, h.Root)
        rule.Name = "WorkflowHeaderRule"
        rule.BackgroundTransparency = 0.4
        local bar = meter(c, h.Root, 0)
        bar.Name = "WorkflowProgress"
        local stageList = col(c, h.Root, "WorkflowStages")
        local buttons, durations, icons, rows = {}, {}, {}, {}
        local panel = col(c, h.Root, "WorkflowDetail")
        panel.BackgroundTransparency = 0
        c:bind(panel, "BackgroundColor3", "Elevated")
        c:radius(panel, 10)
        c:stroke(panel, "Border")
        c:pad(panel, 10)
        local info = c:frame(
            panel,
            { Name = "WorkflowDetailHeader", Size = U(1, 0, 0, 48), BackgroundTransparency = 1 }
        )
        local tile = c:frame(info, {
            Name = "WorkflowIllustration",
            Position = U(0, 0, 0, 0),
            Size = U(0, 44, 0, 44),
            ClipsDescendants = true,
        }, "Secondary")
        c:radius(tile, 8)
        c:stroke(tile, "Border")
        local pict = c:text(tile, "✦", {
            Name = "WorkflowIcon",
            Size = U(1, 0, 1, 0),
            TextSize = 20,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, "Primary")
        local image = c:create("ImageLabel", tile, {
            Name = "WorkflowImage",
            Size = U(1, 0, 1, 0),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
        })
        c:radius(image, 8)
        local title = c:text(info, "", {
            Name = "WorkflowDetailTitle",
            Position = U(0, 54, 0, 2),
            Size = U(1, -54, 0, 21),
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Text")
        c:font(title, Enum.Font.GothamMedium)
        local meta = c:text(info, "", {
            Name = "WorkflowDetailStatus",
            Position = U(0, 54, 0, 25),
            Size = U(1, -54, 0, 18),
            TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local summary = label(c, panel, "", "Text")
        summary.Name = "WorkflowSummary"
        summary.TextWrapped = true
        summary.TextTruncate = Enum.TextTruncate.None
        summary.AutomaticSize = Enum.AutomaticSize.Y
        summary.TextSize = 12
        -- Art is authored once into a centered fixed-size canvas. The outer
        -- layout region never stretches it to fill a wide workflow column.
        local preview = c:frame(panel, {
            Name = "WorkflowPreview",
            Size = U(1, 0, 0, 116),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Visible = false,
        })
        local artwork = c:frame(preview, {
            Name = "WorkflowArtwork",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = U(0.5, 0, 0.5, 0),
            Size = U(0, 280, 0, 100),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        })
        c:radius(artwork, 7)
        local artworkScale = c:create("UIScale", artwork, { Name = "WorkflowArtworkScale", Scale = 1 })
        local previewStage, previewW, previewH = nil, 280, 100
        local lastFittedWidth, lastFittedHeight
        local function fitPreview()
            local width = preview.AbsoluteSize.X
            if width <= 0 then
                width = math.max(1, panel.AbsoluteSize.X - 20)
            end
            local scale = math.min(1, math.max(1, width - 16) / previewW)
            local height = math.ceil(previewH * scale) + 16
            if width == lastFittedWidth and height == lastFittedHeight and artworkScale.Scale == scale then
                return
            end
            lastFittedWidth, lastFittedHeight = width, height
            artworkScale.Scale = scale
            preview.Size = U(1, 0, 0, height)
        end
        c:connect(preview, preview:GetPropertyChangedSignal("AbsoluteSize"), fitPreview)
        local function clearArtwork()
            for _, child in ipairs(artwork:GetChildren()) do
                if child ~= artworkScale and child:IsA("GuiObject") then
                    child:Destroy()
                end
            end
        end
        local extra = label(c, panel, "", "Muted")
        extra.Name = "WorkflowFullDetail"
        extra.TextWrapped = true
        extra.TextTruncate = Enum.TextTruncate.None
        extra.AutomaticSize = Enum.AutomaticSize.Y
        extra.TextSize = 11
        extra.Visible = false
        local expand = act(c, panel, "Show details  +", function()
            h:SetDetailExpanded(not h.DetailExpanded)
        end)
        expand.Name = "WorkflowExpand"
        expand.Size = U(1, 0, 0, 25)
        expand.TextSize = 11
        flat(c, expand, "Muted")
        local follow = act(c, panel, "Follow current step  ↗", function()
            h:SetFollowActive(true)
        end)
        follow.Name = "WorkflowFollow"
        follow.Size = U(1, 0, 0, 26)
        follow.TextSize = 11
        follow.Visible = false
        flat(c, follow, "Muted")
        h.DetailExpanded = false
        h.InspectedStage = 1
        h.FollowActive = true
        h.Paused = o.Paused == true
        h.Stage = 1
        h.Completed = false
        h.Progress = 0
        h.StageProgress = 0
        h.StageCount = #stages
        local dead, pending = false, false
        local timerGeneration = 0
        local interval = 0.15
        local elapsed = 0
        local function record(v)
            return type(v) == "table" and v or { Title = tostring(v) }
        end
        local function duration()
            local t = record(stages[h.Stage])
            return math.clamp(tonumber(t.Seconds or o.StepSeconds) or 2.4, 0.3, 120)
        end
        local function visible()
            if dead then
                return false
            end
            if not h.Root.Parent then
                return false
            end
            local object = h.Root
            while object do
                if object:IsA("GuiObject") and object.Visible == false then
                    return false
                end
                if object:IsA("ScreenGui") and object.Enabled == false then
                    return false
                end
                object = object.Parent
            end
            return true
        end
        local function canRun()
            return not h.Paused and not h.Completed and o.Simulate and task and task.delay and visible()
        end
        -- Shared indicator instances: one ring, one spinner, regardless of stage count.
        -- Native repeat tween exists only while its stage is actually visible.
        h.ActiveIndicator = o.ActiveIndicator == "Spinner" and "Spinner" or "Dot"
        local dot, spinner, spinTween
        local syncIndicator
        local function stopSpin()
            if spinTween then
                spinTween:Cancel()
                spinTween:Destroy()
                spinTween = nil
            end
            if spinner and spinner.Rotation ~= 0 then
                spinner.Rotation = 0
            end
        end
        local function createIndicator(mode)
            local root = c:frame(rows[h.Stage], {
                Name = mode == "Dot" and "WorkflowActiveDot" or "WorkflowActiveSpinner",
                Size = U(0, 14, 0, 14),
                Position = U(0, 15, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Active = false,
                Visible = false,
            })
            if mode == "Dot" then
                c:radius(root, 7)
                local stroke = c:stroke(root, "Primary")
                if stroke then
                    stroke.Thickness = 1.4
                end
                local center = c:frame(root, {
                    Name = "WorkflowDotCenter",
                    Position = U(0.5, 0, 0.5, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = U(0, 6, 0, 6),
                    Active = false,
                }, "Primary")
                c:radius(center, 3)
            else
                for i = 0, 7 do
                    local theta = i * math.pi / 4
                    local tick = c:frame(root, {
                        Name = "SpinnerTick",
                        Position = U(0.5, math.sin(theta) * 5, 0.5, -math.cos(theta) * 5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Size = U(0, 1.6, 0, 3.8),
                        Rotation = i * 45,
                        BackgroundTransparency = 0.12 + i * 0.105,
                        Active = false,
                    }, "Primary")
                    c:radius(tick, 1)
                end
            end
            return root
        end
        local function inView(indicator)
            if not visible() then
                return false
            end
            -- Scrolling or clipping ancestors hide off-screen indicators. No render-step listener.
            local pos, size = indicator.AbsolutePosition, indicator.AbsoluteSize
            if not pos or not size then
                return true
            end
            local node = indicator.Parent
            while node do
                if node:IsA("GuiObject") and (node.ClipsDescendants or node:IsA("ScrollingFrame")) then
                    local p, z = node.AbsolutePosition, node.AbsoluteSize
                    if
                        p
                        and z
                        and (
                            pos.X + size.X <= p.X
                            or pos.X >= p.X + z.X
                            or pos.Y + size.Y <= p.Y
                            or pos.Y >= p.Y + z.Y
                        )
                    then
                        return false
                    end
                end
                node = node.Parent
            end
            return true
        end
        syncIndicator = function()
            if dead then
                return
            end
            local active = not h.Paused and not h.Completed
            if active and h.ActiveIndicator == "Dot" and not dot then
                dot = createIndicator("Dot")
            end
            if active and h.ActiveIndicator == "Spinner" and not spinner then
                spinner = createIndicator("Spinner")
                -- Deferred native layout can change the new row position after reparenting.
                -- One connection for the shared spinner, never one per stage.
                c:connect(h.Root, spinner:GetPropertyChangedSignal("AbsolutePosition"), syncIndicator)
                c:connect(h.Root, spinner:GetPropertyChangedSignal("AbsoluteSize"), syncIndicator)
            end
            if dot then
                dot.Parent = rows[h.Stage]
                dot.Visible = active and h.ActiveIndicator == "Dot"
            end
            if spinner then
                spinner.Parent = rows[h.Stage]
                spinner.Visible = active and h.ActiveIndicator == "Spinner"
                local running = spinner.Visible and not c.ReducedMotion and inView(spinner)
                if running and not spinTween then
                    -- A native repeating tween avoids Lua polling and per-frame allocation.
                    local ok, tween = pcall(function()
                        spinner.Rotation = 0
                        return game:GetService("TweenService"):Create(
                            spinner,
                            TweenInfo.new(
                                0.85,
                                Enum.EasingStyle.Linear,
                                Enum.EasingDirection.InOut,
                                -1,
                                false,
                                0
                            ),
                            { Rotation = 360 }
                        )
                    end)
                    if ok and tween then
                        spinTween = tween
                        spinTween:Play()
                    end
                elseif not running then
                    stopSpin()
                end
            end
        end
        local function invalidate()
            timerGeneration = timerGeneration + 1
            pending = false
        end
        local schedule
        local function render(animate)
            h.StageCount = #stages
            h.StageProgress = h.Completed and 1 or math.clamp(elapsed / duration(), 0, 1)
            h.Progress = h.Completed and 1 or math.clamp((h.Stage - 1 + h.StageProgress) / #stages, 0, 1)
            local state = h.Completed and "Complete" or (h.Paused and "Paused" or "Running")
            s.Text = string.format(
                "%s · %d/%d · %d%%",
                state,
                h.Stage,
                #stages,
                math.floor(h.Progress * 100 + 0.5)
            )
            pause.Text = h.Completed and "Replay" or (h.Paused and "Resume" or "Pause")
            follow.Visible = not h.FollowActive
            add.Active = #stages < 100
            add.Selectable = add.Active
            add.TextTransparency = add.Active and 0 or 0.45
            local inspected = record(stages[h.InspectedStage] or stages[h.Stage])
            local detailState = (h.InspectedStage < h.Stage or h.Completed) and "Complete"
                or (h.InspectedStage == h.Stage and (h.Paused and "Paused" or "In progress") or "Queued")
            meta.Text = detailState
                .. (
                    inspected.Timestamp and " · " .. tostring(inspected.Timestamp)
                    or inspected.Duration and " · " .. tostring(inspected.Duration)
                    or ""
                )
            local size = U(h.Progress, 0, 1, 0)
            if c.Tween and animate then
                c:Tween(bar, { Size = size }, 0.14)
            else
                bar.Size = size
            end
            for n, b in ipairs(buttons) do
                local t = record(stages[n])
                local done = n < h.Stage or h.Completed
                local active = n == h.Stage and not h.Completed
                local tone = done and "Success" or active and "Primary" or "Muted"
                c:bind(b, "TextColor3", active and "Text" or tone)
                c:bind(icons[n], "TextColor3", tone)
                rows[n].BackgroundTransparency = active and 0 or (n == h.InspectedStage and 0.42 or 1)
                icons[n].Text = done and "✓" or active and (h.Paused and "Ⅱ" or "") or "○"
                durations[n].Text = done and (t.Duration or "Done")
                    or active and (h.Paused and "Paused" or tostring(math.floor(h.StageProgress * 100 + 0.5)) .. "%")
                    or "Queued"
            end
            syncIndicator()
        end
        local function appendRow(i)
            local t = record(stages[i])
            local row = c:frame(
                stageList,
                { Name = "WorkflowStep", Size = U(1, 0, 0, 34), BackgroundTransparency = 1 }
            )
            c:bind(row, "BackgroundColor3", "Elevated")
            c:radius(row, 5)
            rows[i] = row
            icons[i] = c:text(row, "○", {
                Position = U(0, 5, 0, 0),
                Size = U(0, 20, 1, 0),
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Muted")
            local b = act(c, row, t.Title or t.Label, function()
                h:Inspect(i)
            end)
            flat(c, b)
            b.Position = U(0, 29, 0, 0)
            b.Size = U(1, -98, 1, 0)
            b.TextSize = 12
            b.TextTruncate = Enum.TextTruncate.AtEnd
            buttons[i] = b
            durations[i] = c:text(row, "Queued", {
                Position = U(1, -65, 0, 0),
                Size = U(0, 60, 1, 0),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Muted")
        end
        function h:SetDetailExpanded(expanded)
            h.DetailExpanded = expanded == true and extra.Text ~= ""
            extra.Visible = h.DetailExpanded
            expand.Text = h.DetailExpanded and "Hide details  −" or "Show details  +"
            callback(c, o.OnDetailExpanded, h.DetailExpanded, h.InspectedStage)
        end
        function h:Inspect(i, automatic)
            local v = stages[i]
            if not v or dead then
                return false
            end
            local t = record(v)
            local changed = h.InspectedStage ~= i or previewStage == nil
            h.InspectedStage = i
            if not automatic then
                h.FollowActive = i == h.Stage
            end
            title.Text = tostring(t.Title or t.Label or "Workflow step")
            summary.Text =
                tostring(t.Summary or t.Status or t.Detail or "Waiting for a local workflow update.")
            extra.Text = t.Summary and tostring(t.Detail or "") or tostring(t.Log or "")
            expand.Visible = extra.Text ~= ""
            if changed then
                h.DetailExpanded = false
                extra.Visible = false
                expand.Text = "Show details  +"
            end
            if previewStage ~= i then
                clearArtwork()
                previewStage = i
                local fullImage = assetImage(t.PreviewImage)
                preview.Visible = type(t.RenderPreview) == "function" or fullImage ~= nil
                if preview.Visible then
                    previewW = math.clamp(tonumber(t.PreviewWidth or o.PreviewWidth) or 280, 120, 480)
                    previewH = math.clamp(tonumber(t.PreviewHeight or o.PreviewHeight) or 100, 60, 240)
                    artwork.Size = U(0, previewW, 0, previewH)
                    fitPreview()
                    if type(t.RenderPreview) == "function" then
                        callback(c, t.RenderPreview, artwork, v)
                    elseif fullImage then
                        local art = c:create("ImageLabel", artwork, {
                            Name = "WorkflowPreviewImage",
                            Size = U(1, 0, 1, 0),
                            Image = fullImage,
                            BackgroundTransparency = 1,
                            ScaleType = Enum.ScaleType.Fit,
                        })
                        c:radius(art, 7)
                    end
                end
            end
            local src = assetImage(t.Image)
            image.Visible = src ~= nil
            image.Image = src or ""
            pict.Visible = src == nil
            pict.Text = tostring(t.Icon or "✦"):sub(1, 16)
            render(false)
            callback(c, o.OnInspect, i, v)
            return true
        end
        function h:SetFollowActive(value)
            h.FollowActive = value == true
            if h.FollowActive then
                h:Inspect(h.Stage, true)
            else
                render(false)
            end
            callback(c, o.OnFollowChanged, h.FollowActive)
        end
        function h:SetPaused(v)
            if dead then
                return
            end
            h.Paused = v == true
            invalidate()
            render(false)
            callback(c, o.OnPause, h.Paused)
            if schedule then
                schedule()
            end
        end
        function h:SetStage(i)
            if dead then
                return
            end
            h.Stage = math.clamp(math.floor(i), 1, #stages)
            h.Completed = false
            elapsed = 0
            if h.FollowActive then
                h:Inspect(h.Stage, true)
            end
            render(true)
            if schedule then
                schedule()
            end
        end
        function h:AddStage(value)
            if dead or #stages >= 100 then
                return false
            end
            local resumed = h.Completed
            table.insert(stages, record(value))
            appendRow(#stages)
            if resumed then
                h.Stage = #stages
                h.Completed = false
                elapsed = 0
                if h.FollowActive then
                    h:Inspect(h.Stage, true)
                end
            end
            render(true)
            callback(c, o.OnAddStage, stages[#stages], #stages)
            if schedule then
                schedule()
            end
            return true
        end
        function h:Advance(seconds)
            if dead or h.Paused or h.Completed then
                return false
            end
            elapsed = elapsed + math.clamp(tonumber(seconds) or interval, 0, 120)
            while elapsed >= duration() and not h.Completed do
                elapsed = elapsed - duration()
                callback(c, o.OnStageComplete, h.Stage, stages[h.Stage])
                if h.Stage >= #stages then
                    h.Completed = true
                    elapsed = 0
                    callback(c, o.OnComplete)
                else
                    h.Stage = h.Stage + 1
                    if h.FollowActive then
                        h:Inspect(h.Stage, true)
                    end
                end
            end
            render(true)
            return true
        end
        schedule = function()
            if pending or not canRun() then
                return
            end
            pending = true
            local id = timerGeneration
            task.delay(interval, function()
                if id ~= timerGeneration or dead then
                    return
                end
                pending = false
                if not canRun() then
                    return
                end
                h:Advance(interval)
                schedule()
            end)
        end
        for i = 1, #stages do
            appendRow(i)
        end
        local function visibilityChanged()
            if canRun() then
                schedule()
            else
                invalidate()
            end
            syncIndicator()
        end
        function h:SetActiveIndicator(mode)
            if dead or (mode ~= "Dot" and mode ~= "Spinner") then
                return false
            end
            if h.ActiveIndicator == mode then
                return true
            end
            h.ActiveIndicator = mode
            syncIndicator()
            callback(c, o.OnActiveIndicatorChanged, mode)
            return true
        end
        function h:GetActiveIndicator()
            return h.ActiveIndicator
        end
        local unobserve = c.ObserveReducedMotion and c:ObserveReducedMotion(h.Root, syncIndicator)
        local function cleanup()
            dead = true
            invalidate()
            stopSpin()
            if unobserve then
                unobserve()
                unobserve = nil
            end
        end
        if h.Root.Destroying then
            c:connect(h.Root, h.Root.Destroying, cleanup)
        end
        local node = h.Root
        while node do
            if node:IsA("GuiObject") then
                c:connect(h.Root, node:GetPropertyChangedSignal("Visible"), visibilityChanged)
                if node.ClipsDescendants or node:IsA("ScrollingFrame") then
                    c:connect(h.Root, node:GetPropertyChangedSignal("AbsoluteSize"), syncIndicator)
                    if node:IsA("ScrollingFrame") then
                        c:connect(h.Root, node:GetPropertyChangedSignal("CanvasPosition"), syncIndicator)
                    end
                end
            end
            if node:IsA("ScreenGui") then
                c:connect(h.Root, node:GetPropertyChangedSignal("Enabled"), visibilityChanged)
            end
            node = node.Parent
        end
        c:connect(h.Root, h.Root:GetPropertyChangedSignal("AbsolutePosition"), syncIndicator)
        local destroy = h.Destroy
        function h:Destroy()
            if dead then
                return
            end
            cleanup()
            destroy()
        end
        h:SetStage(o.Stage or 1)
        schedule()
        return h
    end
    function M.CommandSearchStream(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Command & search")
        local stat = label(c, h.Root, "", "Muted")
        local q = input(c, h.Root, "Search local results", o.Query or "")
        local pane = col(c, h.Root, "Results")
        local data = clone(o.Results)
        local query = q.Text:lower()
        local latency = o.Latency
        local count = o.QueryCount
        local logs = col(c, h.Root, "Activity")
        local trace = {}
        function h:AddTrace(entry)
            local v = type(entry) == "table" and entry or { Title = entry }
            table.insert(trace, v)
            local r = line(c, logs)
            label(c, r, v.Title or v.Message, nil, 0.72)
            label(c, r, v.Status or v.Duration, "Muted", 0.28)
            if #trace > 50 then
                table.remove(trace, 1)
                for _, x in ipairs(logs:GetChildren()) do
                    if x:IsA("GuiObject") then
                        x:Destroy()
                        break
                    end
                end
            end
        end
        for _, v in ipairs(o.Trace or {}) do
            h:AddTrace(v)
        end
        local function draw()
            clear(pane)
            local grouped, order = {}, {}
            local hits = 0
            for _, r in ipairs(data) do
                local title = tostring(r.Title or r.Label or "Result")
                local cat = tostring(r.Category or "Results")
                local match = (title .. " " .. cat .. " " .. tostring(r.Source or "") .. " " .. tostring(
                    r.Detail or ""
                )):lower()
                if match:find(query, 1, true) then
                    if not grouped[cat] then
                        grouped[cat] = {}
                        table.insert(order, cat)
                    end
                    table.insert(grouped[cat], r)
                    hits = hits + 1
                end
            end
            stat.Text = string.format(
                "%d result(s)%s%s",
                hits,
                count and ("  ·  " .. count .. " queries") or "",
                latency and ("  ·  " .. latency .. " ms") or ""
            )
            local remaining = math.clamp(o.MaxVisible or 30, 1, 100)
            for _, cat in ipairs(order) do
                if remaining <= 0 then
                    break
                end
                label(c, pane, cat, "Muted")
                for _, r in ipairs(grouped[cat]) do
                    if remaining <= 0 then
                        break
                    end
                    remaining = remaining - 1
                    local row = line(c, pane)
                    act(c, row, r.Title or r.Label or "Result", function()
                        callback(c, o.OnSelect, r)
                    end, 0.68)
                    act(c, row, r.Source or "Local", function()
                        callback(c, o.OnSource, r.Source, r)
                    end, 0.32)
                    if r.Detail then
                        label(c, pane, r.Detail, "Muted")
                    end
                end
            end
            if hits == 0 then
                label(c, pane, "No matches", "Muted")
            end
        end
        function h:SetResults(results, ms, n)
            data = clone(results)
            latency = ms
            count = n
            draw()
        end
        function h:SetQuery(text)
            local value = tostring(text)
            query = value:lower()
            q.Text = value
            draw()
        end
        c:connect(q, q:GetPropertyChangedSignal("Text"), function()
            local value = q.Text:lower()
            if value ~= query then
                query = value
                draw()
            end
        end)
        c:connect(q, q.FocusLost, function(enter)
            if enter then
                callback(c, o.OnSearch, q.Text, h)
            end
        end)
        draw()
        return h
    end
    function M.TokenUsage(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Token usage")
        local ctx = col(c, h.Root, "Context")
        ctx.Visible = o.Variant ~= "limits-only"
        local quota = col(c, h.Root, "Plan")
        quota.Visible = o.Variant ~= "context-only"
        local contextHead =
            c:frame(ctx, { Name = "ContextHeader", Size = U(1, 0, 0, 46), BackgroundTransparency = 1 })
        local contextTitle = label(c, contextHead, o.ContextLabel or "Context window", "Text")
        contextTitle.Position = U(0, 0, 0, 0)
        contextTitle.Size = U(1, -76, 0, 22)
        contextTitle.Font = Enum.Font.GothamMedium
        if c.InfoTip and o.ShowInfo ~= false then
            contextTitle.Size = U(1, -106, 0, 22)
            local info = c:InfoTip(contextHead, {
                Title = "Context usage",
                Description = o.Info
                    or "Values are supplied by the caller. The meter shows the proportion of the configured context limit; it does not read a live account or billing service.",
                IconSize = 22,
                Width = 270,
                Height = 110,
            })
            info.Root.Position = U(1, -100, 0, 2)
            h.ContextInfo = info
        end
        local s = label(c, contextHead, "", "Muted")
        s.Position = U(0, 0, 0, 23)
        s.Size = U(1, 0, 0, 20)
        s.TextSize = 12
        local bar = c:frame(ctx, { Size = U(1, 0, 0, 8), ClipsDescendants = true }, "Elevated")
        c:radius(bar, 4)
        local legend = col(c, ctx, "Breakdown")
        local tokens = { "Chart1", "Chart2", "Chart3", "Chart4", "Chart5" }
        local function num(v)
            if v >= 1000000 then
                return string.format("%.2fM", v / 1000000):gsub("0+M$", "M"):gsub("%.M$", "M")
            end
            if v >= 1000 then
                return string.format("%.1fk", v / 1000):gsub("%.0k$", "k")
            end
            return tostring(v)
        end
        function h:SetSegments(segments, limit)
            limit = math.max(1, limit)
            clear(bar)
            clear(legend)
            local offset, total = 0, 0
            for _, v in ipairs(segments) do
                total = total + math.max(0, v.Value)
            end
            s.Text = string.format(
                "%s / %s tokens  ·  %d%%",
                num(total),
                num(limit),
                math.floor(total / limit * 100)
            )
            h.Total = total
            h.Limit = limit
            for i, v in ipairs(segments) do
                local token = v.Token or tokens[(i - 1) % #tokens + 1]
                local width = math.min(math.max(0, 1 - offset), math.max(0, v.Value) / limit)
                if width > 0 then
                    c:frame(bar, { Position = U(offset, 0, 0, 0), Size = U(width, 0, 1, 0) }, token)
                end
                offset = offset + width
                local r = c:frame(
                    legend,
                    { Name = "TokenLegendRow", Size = U(1, 0, 0, 24), BackgroundTransparency = 1 }
                )
                local dot = c:frame(
                    r,
                    { Name = "TokenSwatch", Position = U(0, 2, 0, 8), Size = U(0, 8, 0, 8) },
                    token
                )
                c:radius(dot, 4)
                local item = act(c, r, tostring(v.Label or "Tokens"), function()
                    callback(c, o.OnInspectSegment, v)
                end)
                flat(c, item)
                item.Position = U(0, 16, 0, 0)
                item.Size = U(1, -85, 1, 0)
                item.TextSize = 11
                item.TextTruncate = Enum.TextTruncate.AtEnd
                c:text(r, num(v.Value), {
                    Position = U(1, -64, 0, 0),
                    Size = U(0, 64, 1, 0),
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, "Muted")
            end
        end
        function h:Set(used, limit)
            self:SetSegments({ { Label = "Used", Value = used } }, limit)
        end
        local compact
        h.Compacted = false
        function h:SetCompacted(value)
            h.Compacted = value == true
            legend.Visible = not h.Compacted
            compact.Text = h.Compacted and "Expand" or "Compact"
            callback(c, o.OnCompact, h.Compacted)
        end
        compact = act(c, contextHead, "Compact", function()
            h:SetCompacted(not h.Compacted)
        end)
        compact.Name = "ContextCompact"
        compact.Position = U(1, -72, 0, 0)
        compact.Size = U(0, 72, 0, 26)
        compact.TextSize = 11
        function h:SetQuotas(quotas)
            clear(quota)
            divider(c, quota)
            local head = line(c, quota)
            label(c, head, o.PlanName or "Plan usage limits", nil, 0.76)
            pill(c, head, o.PlanStatus or "Active", "Success", 0.24)
            for _, v in ipairs(quotas) do
                local pct = math.clamp(v.Usage or 0, 0, 1)
                local r = line(c, quota, 23)
                label(c, r, v.Label or "Quota", nil, 0.48)
                local t = label(c, r, v.Reset and ("Resets " .. v.Reset) or "", "Muted", 0.36)
                t.TextSize = 11
                t.TextXAlignment = Enum.TextXAlignment.Right
                local val = label(c, r, math.floor(pct * 100 + 0.5) .. "%", "Text", 0.16)
                val.TextXAlignment = Enum.TextXAlignment.Right
                meter(c, quota, pct)
            end
        end
        h:SetSegments(o.Segments or { { Label = "Used", Value = o.Used or 0 } }, o.Limit or 10000)
        h:SetQuotas(
            o.Quotas or { { Label = "5-hour burst", Usage = 0 }, { Label = "Weekly, all models", Usage = 0 } }
        )
        return h
    end
    function M.KanbanBoard(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Board")
        local lanes, laneLabels = {}, {}
        for _, v in ipairs(o.Columns or { "Backlog", "In progress", "Done" }) do
            local id = type(v) == "table" and (v.Id or v.id or v.Label or v.label) or v
            if id ~= nil and laneLabels[id] == nil then
                table.insert(lanes, id)
                laneLabels[id] = tostring(type(v) == "table" and (v.Label or v.label or id) or v)
            end
        end
        assert(#lanes > 0, "Columns cannot be empty")
        local query = ""
        local laneFilter, categoryFilter
        local bins, counts, empty, records, ordered = {}, {}, {}, {}, {}
        local serial = 0
        local categories, categorySeen = {}, {}
        local laneFilterControl, categoryControl
        local toolbar =
            c:frame(h.Root, { Name = "KanbanToolbar", Size = U(1, 0, 0, 34), BackgroundTransparency = 1 })
        local search = input(c, toolbar, "Search tasks or category", "")
        search.TextSize = 12
        local function compactSelect(parent, options, current, onChanged, height)
            height = height or 30
            if not c.Select then
                return nil
            end
            local control =
                c:Select(parent, { Options = options, OnChanged = onChanged, TriggerText = "Choose" })
            control:SetValue(current)
            control.Root.Size = U(1, 0, 0, height)
            if control.Trigger then
                control.Trigger.Size = U(1, 0, 1, 0)
                control.Trigger.TextSize = 11
            end
            -- Select uses a 36px default caret; compact board rows must center it
            -- relative to actual root bounds, not the default height.
            for _, child in ipairs(control.Root:GetChildren()) do
                if child:IsA("TextLabel") and child.Text == "⌄" then
                    child.Name = "KanbanSelectCaret"
                    child.Position = U(1, -24, 0, 0)
                    child.Size = U(0, 24, 1, 0)
                    child.TextYAlignment = Enum.TextYAlignment.Center
                end
            end
            return control
        end
        local laneOptions = { { Label = "All columns", Value = "__all" } }
        for _, id in ipairs(lanes) do
            table.insert(laneOptions, { Label = laneLabels[id], Value = id })
        end
        local leftFilter = c:frame(
            toolbar,
            { Name = "KanbanLaneFilter", Size = U(0, 112, 0, 30), BackgroundTransparency = 1 }
        )
        local rightFilter = c:frame(
            toolbar,
            { Name = "KanbanCategoryFilter", Size = U(0, 112, 0, 30), BackgroundTransparency = 1 }
        )
        local laneButton, categoryButton
        laneFilterControl = compactSelect(leftFilter, laneOptions, "__all", function(value)
            if value == "__all" then
                h:SetLaneFilter(nil)
            else
                h:SetLaneFilter(value)
            end
        end)
        categoryControl = compactSelect(
            rightFilter,
            { { Label = "All categories", Value = "__all" } },
            "__all",
            function(value)
                if value == "__all" then
                    h:SetCategoryFilter(nil)
                else
                    h:SetCategoryFilter(value)
                end
            end
        )
        if not laneFilterControl then
            laneButton = act(c, leftFilter, "All columns", function()
                local i = laneFilter and table.find(lanes, laneFilter) or 0
                h:SetLaneFilter(i < #lanes and lanes[i + 1] or nil)
            end)
            laneButton.TextSize = 11
        end
        if not categoryControl then
            categoryButton = act(c, rightFilter, "All categories", function()
                local i = categoryFilter and table.find(categories, categoryFilter) or 0
                h:SetCategoryFilter(i < #categories and categories[i + 1] or nil)
            end)
            categoryButton.TextSize = 11
        end
        local create = act(c, toolbar, "+ New task", function()
            h:OpenCreate()
        end)
        create.Name = "KanbanCreate"
        create.TextSize = 11
        c:bind(create, "BackgroundColor3", "Primary")
        c:bind(create, "TextColor3", "PrimaryText")
        local toolbarWidth
        local function toolbarLayout()
            local width = toolbar.AbsoluteSize.X
            if width == toolbarWidth then
                return
            end
            toolbarWidth = width
            if width >= 560 then
                toolbar.Size = U(1, 0, 0, 34)
                search.Size = U(0, math.min(256, width - 334), 0, 30)
                leftFilter.Position = U(1, -326, 0, 0)
                leftFilter.Size = U(0, 112, 0, 30)
                rightFilter.Position = U(1, -208, 0, 0)
                rightFilter.Size = U(0, 112, 0, 30)
                create.Position = U(1, -90, 0, 0)
                create.Size = U(0, 90, 0, 30)
            elseif width >= 330 then
                toolbar.Size = U(1, 0, 0, 68)
                search.Size = U(1, 0, 0, 30)
                leftFilter.Position = U(0, 0, 0, 36)
                leftFilter.Size = U(1 / 3, -4, 0, 30)
                rightFilter.Position = U(1 / 3, 2, 0, 36)
                rightFilter.Size = U(1 / 3, -4, 0, 30)
                create.Position = U(2 / 3, 4, 0, 36)
                create.Size = U(1 / 3, -4, 0, 30)
            else
                toolbar.Size = U(1, 0, 0, 104)
                search.Size = U(1, 0, 0, 30)
                leftFilter.Position = U(0, 0, 0, 36)
                leftFilter.Size = U(0.5, -3, 0, 30)
                rightFilter.Position = U(0.5, 3, 0, 36)
                rightFilter.Size = U(0.5, -3, 0, 30)
                create.Position = U(0, 0, 0, 72)
                create.Size = U(1, 0, 0, 30)
            end
        end
        toolbarLayout()
        c:connect(toolbar, toolbar:GetPropertyChangedSignal("AbsoluteSize"), toolbarLayout)
        local board = c:create("ScrollingFrame", h.Root, {
            Name = "KanbanLanes",
            Size = U(1, 0, 0, 90),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = U(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 4,
            ClipsDescendants = true,
        })
        c:bind(board, "ScrollBarImageColor3", "Muted")
        for _, id in ipairs(lanes) do
            local bin = c:frame(
                board,
                { Name = "KanbanLane", Size = U(1, 0, 0, 90), BackgroundTransparency = 0.6 },
                "Elevated"
            )
            bins[id] = bin
            c:radius(bin, 10)
            c:stroke(bin, "Border")
            local head = c:text(bin, laneLabels[id], {
                Name = "KanbanLaneTitle",
                Position = U(0, 12, 0, 8),
                Size = U(1, -56, 0, 20),
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Text")
            c:font(head, "SemiBold")
            local counter = c:frame(
                bin,
                { Position = U(1, -36, 0, 9), Size = U(0, 24, 0, 18), BackgroundTransparency = 0.35 },
                "Secondary"
            )
            c:radius(counter, 5)
            counts[id] = c:text(counter, "0", {
                Name = "KanbanLaneCount",
                Size = U(1, 0, 1, 0),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Muted")
            empty[id] = c:text(
                bin,
                "No matching tasks",
                { Name = "KanbanEmpty", Position = U(0, 12, 0, 40), Size = U(1, -24, 0, 24), TextSize = 11 },
                "Muted"
            )
        end
        local gap = 12
        local function refresh()
            local shown, height = {}, {}
            local displayed = {}
            for _, lane in ipairs(lanes) do
                shown[lane] = 0
                height[lane] = 36
                bins[lane].Visible = not laneFilter or laneFilter == lane
                if bins[lane].Visible then
                    table.insert(displayed, lane)
                end
            end
            local width = math.max(1, math.floor(board.AbsoluteSize.X + 0.5))
            local horizontal = width >= 540 and #displayed > 1
            local laneWidth = horizontal
                    and math.max(170, math.floor((width - gap * (#displayed - 1)) / #displayed))
                or math.max(156, width)
            for _, entry in ipairs(ordered) do
                local split = laneWidth - 16 < 240
                entry.Height = entry.BaseHeight + (split and 31 or 0)
                entry.Actions.Position = U(1, -92, 1, -32)
                entry.MoveHolder.Position = U(0, 10, 1, split and -63 or -32)
                entry.MoveHolder.Size = U(1, split and -20 or -108, 0, 25)
                entry.Rule.Position = U(0, 10, 1, split and -69 or -38)
                local rec = entry.Record
                local hay = (
                    tostring(rec.Title or "")
                    .. " "
                    .. tostring(rec.Category or "")
                    .. " "
                    .. tostring(rec.Description or "")
                    .. " "
                    .. tostring(rec.Code or "")
                ):lower()
                entry.Root.Visible = (query == "" or hay:find(query, 1, true) ~= nil)
                    and (not categoryFilter or rec.Category == categoryFilter)
                if entry.Root.Visible then
                    local lane = rec.Column
                    entry.Root.Position = U(0, 8, 0, height[lane])
                    entry.Root.Size = U(1, -16, 0, entry.Height)
                    height[lane] = height[lane] + entry.Height + 8
                    shown[lane] = shown[lane] + 1
                end
            end
            local maxHeight, totalHeight, totalWidth = 0, 0, 0
            for _, lane in ipairs(lanes) do
                counts[lane].Text = tostring(shown[lane])
                empty[lane].Visible = shown[lane] == 0
            end
            for i, lane in ipairs(displayed) do
                local bh = math.max(80, height[lane])
                bins[lane].Position =
                    U(0, horizontal and (i - 1) * (laneWidth + gap) or 0, 0, horizontal and 0 or totalHeight)
                bins[lane].Size = U(0, laneWidth, 0, bh)
                maxHeight = math.max(maxHeight, bh)
                totalHeight = totalHeight + bh + gap
            end
            if horizontal then
                totalWidth = laneWidth * #displayed + gap * math.max(0, #displayed - 1)
                local bh = maxHeight + (totalWidth > width and 6 or 0)
                for _, lane in ipairs(displayed) do
                    bins[lane].Size = U(0, laneWidth, 0, maxHeight)
                end
                board.Size = U(1, 0, 0, bh)
                board.CanvasSize = U(0, totalWidth, 0, bh)
            else
                totalHeight = math.max(0, totalHeight - gap)
                local extra = laneWidth > width and 6 or 0
                board.Size = U(1, 0, 0, totalHeight + extra)
                board.CanvasSize = U(0, laneWidth, 0, totalHeight)
            end
            h.ColumnCount = horizontal and #displayed or math.min(1, #displayed)
        end
        local boardWidth
        c:connect(board, board:GetPropertyChangedSignal("AbsoluteSize"), function()
            local w = board.AbsoluteSize.X
            if w ~= boardWidth then
                boardWidth = w
                refresh()
            end
        end)
        function h:SetQuery(value)
            query = tostring(value or ""):lower()
            search.Text = tostring(value or "")
            refresh()
        end
        function h:SetLaneFilter(value)
            if value and not bins[value] then
                return false
            end
            laneFilter = value
            if laneFilterControl then
                laneFilterControl:SetValue(value or "__all")
            elseif laneButton then
                laneButton.Text = value and laneLabels[value] or "All columns"
            end
            refresh()
            return true
        end
        function h:SetCategoryFilter(value)
            if value and not categorySeen[value] then
                return false
            end
            categoryFilter = value
            if categoryControl then
                categoryControl:SetValue(value or "__all")
            elseif categoryButton then
                categoryButton.Text = value or "All categories"
            end
            refresh()
            return true
        end
        c:connect(search, search:GetPropertyChangedSignal("Text"), function()
            local value = search.Text:lower()
            if value ~= query then
                query = value
                refresh()
            end
        end)
        local function rememberCategory(category)
            if type(category) ~= "string" or category == "" or categorySeen[category] then
                return
            end
            categorySeen[category] = true
            table.insert(categories, category)
            if categoryControl then
                local options = { { Label = "All categories", Value = "__all" } }
                for _, v in ipairs(categories) do
                    table.insert(options, { Label = v, Value = v })
                end
                categoryControl:SetOptions(options)
                categoryControl:SetValue(categoryFilter or "__all")
            end
        end
        local function updateMove(entry)
            local index = table.find(lanes, entry.Record.Column) or 1
            if entry.Prev then
                entry.Prev.Active = index > 1
                entry.Prev.Selectable = index > 1
                entry.Prev.TextTransparency = index > 1 and 0 or 0.6
                if c._paintIcon and entry.PrevIcon then
                    c:_paintIcon(entry.PrevIcon, index > 1 and "Text" or "Subtle")
                end
            end
            if entry.Next then
                entry.Next.Active = index < #lanes
                entry.Next.Selectable = index < #lanes
                entry.Next.TextTransparency = index < #lanes and 0 or 0.6
                if c._paintIcon and entry.NextIcon then
                    c:_paintIcon(entry.NextIcon, index < #lanes and "Text" or "Subtle")
                end
            end
            if entry.Select then
                entry.Select:SetValue(entry.Record.Column)
            end
        end
        function h:Move(id, lane)
            local entry = records[id]
            if not entry or not bins[lane] then
                return false
            end
            local rec = entry.Record
            if rec.Column == lane then
                return true
            end
            rec.Column = lane
            entry.Root.Parent = bins[lane]
            updateMove(entry)
            refresh()
            callback(c, o.OnMove, id, lane)
            return true
        end
        function h:Remove(id)
            local entry = records[id]
            if not entry then
                return false
            end
            records[id] = nil
            for i, v in ipairs(ordered) do
                if v == entry then
                    table.remove(ordered, i)
                    break
                end
            end
            entry.Root:Destroy()
            refresh()
            callback(c, o.OnRemove, id, entry.Record)
            return true
        end
        function h:Add(value, quiet)
            local rec = type(value) == "table" and table.clone(value) or { Title = tostring(value) }
            rec.Title = tostring(rec.Title or rec.title or "")
            if #ordered >= 100 or not rec.Title:match("%S") then
                return false
            end
            if rec.Id == nil then
                repeat
                    serial = serial + 1
                    rec.Id = "local-task-" .. serial
                until not records[rec.Id]
            end
            if records[rec.Id] then
                return false
            end
            rec.Column = bins[rec.Column] and rec.Column or lanes[1]
            rememberCategory(rec.Category)
            local hasDesc = type(rec.Description) == "string" and rec.Description ~= ""
            local hasCategory = type(rec.Category) == "string" and rec.Category ~= ""
            local cardHeight = 102 + (hasDesc and 29 or 0) + (hasCategory and 20 or 0)
            local card =
                c:frame(bins[rec.Column], { Name = "KanbanTask", Size = U(1, -16, 0, cardHeight) }, "Surface")
            c:radius(card, 10)
            c:stroke(card, "Border")
            local code = c:text(card, tostring(rec.Code or rec.Id), {
                Position = U(0, 10, 0, 7),
                Size = U(1, -72, 0, 18),
                TextSize = 10,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Muted")
            local priority = tostring(rec.Priority or "Medium")
            local tone = priority == "Urgent" and "Danger" or priority == "High" and "Warning" or "Muted"
            local tag = c:frame(card, {
                Name = "TaskPriority",
                Position = U(1, -62, 0, 8),
                Size = U(0, 52, 0, 17),
                BackgroundTransparency = 0.9,
            }, tone)
            c:radius(tag, 5)
            c:text(tag, priority, {
                Size = U(1, 0, 1, 0),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, tone)
            local title = c:text(card, rec.Title, {
                Name = "TaskTitle",
                Position = U(0, 10, 0, 28),
                Size = U(1, -20, 0, 28),
                TextSize = 12,
                TextWrapped = true,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Text")
            c:font(title, "SemiBold")
            local y = 58
            if hasCategory then
                c:text(card, rec.Category, {
                    Name = "TaskCategory",
                    Position = U(0, 10, 0, y),
                    Size = U(1, -20, 0, 18),
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, "Muted")
                y = y + 20
            end
            if hasDesc then
                c:text(card, rec.Description, {
                    Name = "TaskDescription",
                    Position = U(0, 10, 0, y),
                    Size = U(1, -20, 0, 27),
                    TextSize = 11,
                    TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, "Muted")
            end
            local rule = c:frame(card, {
                Name = "TaskFooterRule",
                Position = U(0, 10, 1, -38),
                Size = U(1, -20, 0, 1),
                BackgroundTransparency = 0.35,
            }, "Border")
            local moveHolder = c:frame(card, {
                Name = "TaskMoveSelect",
                Position = U(0, 10, 1, -32),
                Size = U(1, -108, 0, 25),
                BackgroundTransparency = 1,
            })
            local actions = c:frame(card, {
                Name = "TaskActions",
                Position = U(1, -92, 1, -32),
                Size = U(0, 82, 0, 25),
                BackgroundTransparency = 1,
            })
            local entry = {
                Record = rec,
                Root = card,
                Height = cardHeight,
                BaseHeight = cardHeight,
                Actions = actions,
                MoveHolder = moveHolder,
                Rule = rule,
            }
            records[rec.Id] = entry
            table.insert(ordered, entry)
            local moveOptions = {}
            for _, lane in ipairs(lanes) do
                table.insert(moveOptions, { Label = laneLabels[lane], Value = lane })
            end
            entry.Select = compactSelect(moveHolder, moveOptions, rec.Column, function(lane)
                h:Move(rec.Id, lane)
            end, 25)
            if entry.Select then
                entry.Select.Root.Size = U(1, 0, 0, 25)
            end
            local function action(name, glyph, icon, x, onClick)
                local b = act(c, actions, c._icon and "" or glyph, onClick)
                b.Name = name
                b.Position = U(0, x, 0, 0)
                b.Size = U(0, 24, 0, 25)
                b.TextXAlignment = Enum.TextXAlignment.Center
                b.TextYAlignment = Enum.TextYAlignment.Center
                b.TextSize = 16
                local mark
                if c._icon then
                    mark = c:_icon(b, icon, U(0.5, -8, 0.5, -8), "Text")
                    mark.Name = name .. "Icon"
                end
                return b, mark
            end
            local prev, prevIcon = action("TaskMoveLeft", "‹", "chevron-left", 0, function()
                local i = table.find(lanes, rec.Column) or 1
                if i > 1 then
                    h:Move(rec.Id, lanes[i - 1])
                end
            end)
            local next, nextIcon = action("TaskMoveRight", "›", "chevron-right", 29, function()
                local i = table.find(lanes, rec.Column) or 1
                if i < #lanes then
                    h:Move(rec.Id, lanes[i + 1])
                end
            end)
            local remove, removeIcon = action("TaskRemove", "×", "close", 58, function()
                h:Remove(rec.Id)
            end)
            if c._paintIcon and removeIcon then
                c:_paintIcon(removeIcon, "Muted")
            end
            entry.PrevIcon = prevIcon
            entry.NextIcon = nextIcon
            entry.Prev = prev
            entry.Next = next
            updateMove(entry)
            refresh()
            if not quiet then
                callback(c, o.OnAdd, rec)
            end
            return rec.Id
        end
        function h:GetItems()
            local copy = {}
            for _, entry in ipairs(ordered) do
                table.insert(copy, table.clone(entry.Record))
            end
            return copy
        end
        for _, v in ipairs(o.Items or {}) do
            h:Add(v, true)
        end
        local formModal, inlineForm
        local function createForm(parent, close)
            local form = col(c, parent, "KanbanCreateForm")
            c:pad(form, 8)
            label(c, form, "Task title", "Muted")
            local title = input(c, form, "Required", "")
            label(c, form, "Category", "Muted")
            local category = input(c, form, "e.g. Design", "")
            label(c, form, "Description", "Muted")
            local description = input(c, form, "Optional details", "")
            description.MultiLine = true
            description.Size = U(1, 0, 0, 54)
            local lane, priority = laneFilter or lanes[1], "Medium"
            -- Form choices are native in-place buttons instead of nested popup portals:
            -- opening a Select portal would otherwise close the active modal.
            label(c, form, "Starting column", "Muted")
            local laneChoice
            laneChoice = act(c, form, laneLabels[lane] .. "  ›", function()
                lane = lanes[(table.find(lanes, lane) or 1) % #lanes + 1]
                laneChoice.Text = laneLabels[lane] .. "  ›"
            end)
            laneChoice.Name = "TaskStartingColumn"
            label(c, form, "Priority", "Muted")
            local priorities = { "Urgent", "High", "Medium", "Low" }
            local priorityChoice
            priorityChoice = act(c, form, priority .. "  ›", function()
                priority = priorities[(table.find(priorities, priority) or 1) % #priorities + 1]
                priorityChoice.Text = priority .. "  ›"
            end)
            priorityChoice.Name = "TaskPriorityChoice"
            local errorText = label(c, form, "", "Danger")
            errorText.Visible = false
            local submit = act(c, form, "Create task", function()
                local id = h:Add({
                    Title = title.Text,
                    Category = category.Text ~= "" and category.Text or nil,
                    Description = description.Text ~= "" and description.Text or nil,
                    Column = lane,
                    Priority = priority,
                })
                if not id then
                    errorText.Text = "Enter a title (up to 100 tasks)."
                    errorText.Visible = true
                    return
                end
                close()
            end)
            submit.Name = "KanbanSubmit"
            c:bind(submit, "BackgroundColor3", "Primary")
            c:bind(submit, "TextColor3", "PrimaryText")
        end
        function h:OpenCreate()
            if c.Modal then
                if not formModal then
                    formModal = c:Modal(toolbar, {
                        Name = "KanbanTaskDialog",
                        Title = "Create new task",
                        Width = 420,
                        Height = 520,
                        HideFooter = true,
                        Render = function(scroll)
                            createForm(scroll, function()
                                formModal:Close()
                            end)
                        end,
                    })
                    formModal.Root.Size = U(0, 0, 0, 0)
                    if formModal.Trigger then
                        formModal.Trigger.Active = false
                        formModal.Trigger.Selectable = false
                        formModal.Trigger.Text = ""
                        formModal.Trigger.BackgroundTransparency = 1
                    end
                end
                formModal:Open()
            else
                if inlineForm then
                    inlineForm:Destroy()
                end
                inlineForm = col(c, h.Root, "KanbanInlineForm")
                createForm(inlineForm, function()
                    inlineForm:Destroy()
                    inlineForm = nil
                end)
            end
        end
        refresh()
        return h
    end
    function M.AIChatThread(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Thread")
        local feed = col(c, h.Root, "Messages")
        local messages, entries = {}, {}
        local function codePanel(parent, text)
            text = tostring(text or "")
            local preview = text:sub(1, 24000)
            local lines, widest = 1, 0
            for line in (preview .. "\n"):gmatch("(.-)\n") do
                widest = math.max(widest, #line)
                lines = lines + 1
            end
            local contentWidth = math.clamp(widest * 7 + 18, 100, 8000)
            local contentHeight = math.max(30, lines * 16 + 12)
            local viewportHeight = math.min(176, contentHeight + 4)
            local scroll = c:create("ScrollingFrame", parent, {
                Name = "CodeScroll",
                Size = U(1, 0, 0, viewportHeight),
                CanvasSize = U(0, contentWidth, 0, contentHeight),
                AutomaticCanvasSize = Enum.AutomaticSize.None,
                ScrollingDirection = Enum.ScrollingDirection.XY,
                ScrollBarThickness = 4,
                BackgroundTransparency = 0,
                BorderSizePixel = 0,
                ClipsDescendants = true,
            })
            c:bind(scroll, "BackgroundColor3", "Background")
            c:radius(scroll, 6)
            c:bind(scroll, "ScrollBarImageColor3", "Muted")
            local box = c:create("TextBox", scroll, {
                Name = "ArtifactText",
                Text = preview,
                Position = U(0, 7, 0, 4),
                Size = U(0, contentWidth - 14, 0, contentHeight - 8),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                TextSize = 11,
                Font = Enum.Font.Code,
                TextEditable = false,
                ClearTextOnFocus = false,
                MultiLine = true,
                TextWrapped = false,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
            })
            c:bind(box, "TextColor3", "Text")
            if #text > #preview then
                local notice = label(
                    c,
                    parent,
                    "Preview limited to 24,000 bytes; callback receives the full text.",
                    "Muted"
                )
                notice.TextSize = 10
            end
            return box
        end
        local function disclosure(parent, name, summary, expanded, render)
            local card = col(c, parent, name)
            card.BackgroundTransparency = 0
            c:bind(card, "BackgroundColor3", "Elevated")
            c:radius(card, 8)
            c:stroke(card, "Border")
            c:pad(card, 8)
            local content = col(c, card, "DisclosureBody")
            content.LayoutOrder = 2
            content.Visible = false
            local state = { Root = card, Body = content, Expanded = false, Mounted = false }
            local toggle = act(c, card, "", function()
                state:SetExpanded(not state.Expanded)
            end)
            toggle.Name = "DisclosureToggle"
            toggle.LayoutOrder = 1
            toggle.TextSize = 11
            toggle.TextTruncate = Enum.TextTruncate.AtEnd
            flat(c, toggle, "Text")
            function state:SetExpanded(value)
                self.Expanded = value == true
                toggle.Text = (self.Expanded and "⌄  " or "›  ") .. summary
                if self.Expanded and not self.Mounted then
                    self.Mounted = true
                    render(content, self)
                end
                content.Visible = self.Expanded
            end
            state:SetExpanded(expanded)
            return state
        end
        function h:AddMessage(msg)
            if #messages >= 100 then
                return false
            end
            msg = table.clone(msg or {})
            table.insert(messages, msg)
            local index = #messages
            local body = col(c, feed, "Message")
            body.BackgroundTransparency = 0
            c:bind(
                body,
                "BackgroundColor3",
                tostring(msg.Role or msg.role or ""):lower() == "user" and "Elevated" or "Surface"
            )
            c:radius(body, 12)
            c:stroke(body, "Border")
            c:pad(body, 12)
            local header = c:frame(body, { Size = U(1, 0, 0, 25), BackgroundTransparency = 1 })
            local author = tostring(msg.Author or msg.author or msg.Role or msg.role or "User")
            local time = tostring(msg.Timestamp or msg.timestamp or "")
            local who = c:text(header, author, {
                Position = U(0, 0, 0, 0),
                Size = U(1, time ~= "" and -76 or 0, 1, 0),
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Text")
            c:font(who, "SemiBold")
            if time ~= "" then
                c:text(header, time, {
                    Position = U(1, -72, 0, 0),
                    Size = U(0, 72, 1, 0),
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Right,
                }, "Muted")
            end
            if msg.ModelBadge or msg.modelBadge then
                local model = label(c, body, tostring(msg.ModelBadge or msg.modelBadge), "Primary")
                model.TextSize = 10
                model.Size = U(1, 0, 0, 16)
            end
            local t = label(c, body, msg.Text or msg.content or "")
            t.TextSize = 12
            t.TextTruncate = Enum.TextTruncate.None
            t.TextWrapped = true
            t.AutomaticSize = Enum.AutomaticSize.Y
            local entry = { Root = body, Tools = {} }
            entries[index] = entry
            local calls = msg.ToolCalls or msg.toolCalls or {}
            if msg.ToolResult then
                calls = table.clone(calls)
                table.insert(
                    calls,
                    { ToolName = "Tool result", OutputJson = msg.ToolResult, Status = "success" }
                )
            end
            for i, call in ipairs(calls) do
                if i > 24 then
                    break
                end
                local name = tostring(call.ToolName or call.toolName or "Tool")
                local status = tostring(call.Status or call.status or "Local")
                local duration = call.DurationMs or call.durationMs
                entry.Tools[i] = disclosure(
                    body,
                    "ToolCallExecutionCard",
                    name .. "  ·  " .. status .. (duration and ("  ·  " .. duration .. " ms") or ""),
                    o.DefaultExpandFirstTool == true and i == 1,
                    function(pane)
                        if call.InputSummary or call.inputSummary then
                            local inputLabel = label(c, pane, "INPUT", "Primary")
                            inputLabel.TextSize = 10
                            codePanel(pane, call.InputSummary or call.inputSummary)
                        end
                        if call.OutputJson or call.outputJson then
                            local outputLabel = label(c, pane, "OUTPUT", "Success")
                            outputLabel.TextSize = 10
                            codePanel(pane, call.OutputJson or call.outputJson)
                        end
                    end
                )
            end
            local artifact = msg.Artifact
                or (msg.ArtifactCode or msg.artifactCode)
                    and {
                        Title = msg.ArtifactTitle or msg.artifactTitle,
                        Code = msg.ArtifactCode or msg.artifactCode,
                    }
            if type(artifact) == "table" and type(artifact.Code or artifact.code) == "string" then
                local code = artifact.Code or artifact.code
                local title = tostring(artifact.Title or artifact.title or "artifact.txt")
                local state
                state = disclosure(
                    body,
                    "CodeArtifactCard",
                    "Code · " .. title,
                    o.ExpandArtifacts == true,
                    function(pane, handle)
                        handle.CodeBox = codePanel(pane, code)
                    end
                )
                entry.Artifact = state
                state.Code = code
                state.Title = title
                local selectButton = act(
                    c,
                    state.Root,
                    o.OnCopyArtifact and "Copy" or "Select code",
                    function()
                        h:RequestArtifactCopy(index)
                    end
                )
                selectButton.Name = "ArtifactCopy"
                selectButton.LayoutOrder = 3
                selectButton.TextSize = 11
                selectButton.Size = U(1, 0, 0, 26)
            end
            return index
        end
        function h:SetArtifactExpanded(index, value)
            local entry = entries[index]
            if not entry or not entry.Artifact then
                return false
            end
            entry.Artifact:SetExpanded(value)
            return true
        end
        function h:SetToolExpanded(index, tool, value)
            local entry = entries[index]
            local state = entry and entry.Tools[tool]
            if not state then
                return false
            end
            state:SetExpanded(value)
            return true
        end
        function h:RequestArtifactCopy(index)
            local entry = entries[index]
            local state = entry and entry.Artifact
            if not state then
                return false
            end
            state:SetExpanded(true)
            if o.OnCopyArtifact then
                callback(c, o.OnCopyArtifact, state.Code, state.Title, index)
            elseif state.CodeBox and state.CodeBox.CaptureFocus then
                -- Native Roblox does not expose a clipboard setter. Focus and select the
                -- read-only preview so the user may use their platform's copy gesture.
                pcall(function()
                    state.CodeBox:CaptureFocus()
                    state.CodeBox.CursorPosition = #state.CodeBox.Text + 1
                    state.CodeBox.SelectionStart = 1
                end)
            end
            return state.Code
        end
        function h:GetMessages()
            local out = {}
            for _, msg in ipairs(messages) do
                table.insert(out, table.clone(msg))
            end
            return out
        end
        for _, v in ipairs(o.Messages or o.initialMessages or {}) do
            h:AddMessage(v)
        end
        h.Composer = M.PromptComposer(c, h.Root, {
            Title = false,
            OnSubmit = function(msg)
                h:AddMessage({ Text = msg, Role = "You" })
                callback(c, o.OnSend, msg)
            end,
        })
        return h
    end
    function M.ApprovalWorkflow(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Approvals")
        for _, v in ipairs(o.Items or { { Id = "release", Title = "Review release" } }) do
            local pane = col(c, h.Root, "Approval")
            label(c, pane, v.Title)
            local state = label(c, pane, v.Status or "Pending", "Muted")
            local buttons = line(c, pane)
            local function decide(s)
                state.Text = s
                buttons.Visible = false
                callback(c, o.OnDecision, v.Id, s)
            end
            act(c, buttons, "Approve", function()
                decide("Approved")
            end, 0.5)
            act(c, buttons, "Decline", function()
                decide("Declined")
            end, 0.5)
            buttons.Visible = state.Text == "Pending"
        end
        return h
    end
    function M.TransactionLedger(c, p, o)
        o = table.clone(o or {})
        o.Title = o.Title or "Transactions"
        o.Columns = o.Columns
            or { { Key = "Date" }, { Key = "Memo" }, { Key = "Amount" }, { Key = "Status" } }
        return M.DataTable(c, p, o)
    end
    function M.OrgDirectory(c, p, o)
        o = table.clone(o or {})
        o.Title = o.Title or "Directory"
        o.Columns = o.Columns or { { Key = "Name" }, { Key = "Role" }, { Key = "Team" } }
        return M.DataTable(c, p, o)
    end
    function M.EventScheduler(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Schedule")
        local view = col(c, h.Root, "Events")
        local data = clone(o.Events)
        local function draw()
            clear(view)
            table.sort(data, function(a, b)
                return tostring(a.Date) < tostring(b.Date)
            end)
            for i, v in ipairs(data) do
                local r = line(c, view)
                label(c, r, v.Date, "Muted", 0.3)
                label(c, r, v.Title, nil, 0.45)
                act(c, r, "Remove", function()
                    table.remove(data, i)
                    draw()
                    callback(c, o.OnRemove, v)
                end, 0.25)
            end
        end
        function h:AddEvent(e)
            table.insert(data, table.clone(e))
            draw()
            callback(c, o.OnAdd, e)
        end
        local date = input(c, h.Root, "YYYY-MM-DD", "")
        local title = input(c, h.Root, "Event name", "")
        local err = label(c, h.Root, "", "Muted")
        act(c, h.Root, "Add event", function()
            if not date.Text:match("^%d%d%d%d%-%d%d%-%d%d$") or not title.Text:match("%S") then
                err.Text = "Enter YYYY-MM-DD and an event name."
                return
            end
            h:AddEvent({ Date = date.Text, Title = title.Text })
            title.Text = ""
            err.Text = ""
        end)
        draw()
        return h
    end
    function M.SystemHealth(c, p, o)
        o = o or {}
        local h = block(c, p, o, "System health")
        local area = col(c, h.Root, "Services")
        function h:Set(items)
            clear(area)
            for _, v in ipairs(items) do
                local row = line(c, area)
                label(c, row, v.Name, nil, 0.5)
                label(c, row, v.Status or "Healthy", v.Status == "Alert" and "Danger" or "Success", 0.5)
                if v.Usage then
                    meter(c, area, v.Usage)
                end
                if v.Status == "Alert" then
                    local b
                    b = act(c, area, "Acknowledge", function()
                        b.Visible = false
                        callback(c, o.OnAcknowledge, v.Name)
                    end)
                end
            end
        end
        h:Set(o.Items or { { Name = "Client", Status = "Healthy" } })
        return h
    end
    function M.NotificationCenter(c, p, o)
        o = o or {}
        local h = block(c, p, o, "Notifications")
        local feed = col(c, h.Root, "Alerts")
        local items = {}
        local function add(v)
            local copy = table.clone(v)
            table.insert(items, copy)
        end
        for _, v in ipairs(o.Items or {}) do
            add(v)
        end
        local function draw()
            clear(feed)
            for i, v in ipairs(items) do
                local r = line(c, feed)
                label(c, r, v.Title, v.Read and "Muted" or "Text", 0.56)
                act(c, r, v.Read and "Unread" or "Read", function()
                    v.Read = not v.Read
                    draw()
                    callback(c, o.OnRead, v.Id, v.Read)
                end, 0.22)
                act(c, r, "Dismiss", function()
                    table.remove(items, i)
                    draw()
                    callback(c, o.OnDismiss, v.Id)
                end, 0.22)
            end
            if #items == 0 then
                label(c, feed, "You're all caught up.", "Muted")
            end
        end
        function h:Add(v)
            add(v)
            draw()
        end
        draw()
        return h
    end
    function M.PageHeaderBar(c, p, o)
        o = o or {}
        local r = c:frame(p, { Name = "PageHeader", Size = U(1, 0, 0, 74), BackgroundTransparency = 1 })
        local h = {
            Root = r,
            Destroy = function()
                r:Destroy()
            end,
        }
        local title = c:text(
            r,
            o.Title or "Overview",
            { Position = U(0, 0, 0, 5), Size = U(1, 0, 0, 26), TextSize = 18, Font = Enum.Font.GothamMedium },
            "Text"
        )
        c:font(title, "SemiBold")
        local sub = c:text(r, o.Description or "", {
            Position = U(0, 0, 0, 29),
            Size = U(1, 0, 0, 20),
            TextSize = 12,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local actions = o.Actions or {}
        local buttonWidth = 106
        local total = math.max(0, #actions * (buttonWidth + 7) - 7)
        local buttonRow = c:frame(
            r,
            { Position = U(1, -total, 0, 14), Size = U(0, total, 0, 32), BackgroundTransparency = 1 }
        )
        c:list(buttonRow, 7, true)
        for _, v in ipairs(actions) do
            c:Button(buttonRow, {
                Text = v.Label,
                Variant = v.Variant or "outline",
                Width = buttonWidth,
                Size = "sm",
                OnClick = function()
                    callback(c, v.OnClick)
                end,
            })
        end
        local compact
        local function layout()
            local small = #actions > 0 and r.AbsoluteSize.X > 0 and r.AbsoluteSize.X < total + 285
            if compact == small then
                return
            end
            compact = small
            local reserve = small and 0 or total
            title.Size = U(1, -reserve - (reserve > 0 and 12 or 0), 0, 26)
            sub.Size = U(1, -reserve - (reserve > 0 and 12 or 0), 0, 22)
            title.TextTruncate = Enum.TextTruncate.AtEnd
            title.TextXAlignment = Enum.TextXAlignment.Left
            sub.TextXAlignment = Enum.TextXAlignment.Left
            buttonRow.Position = small and U(0, 0, 0, 56) or U(1, -total, 0, 10)
            r.Size = U(1, 0, 0, small and 90 or 52)
        end
        layout()
        c:connect(r, r:GetPropertyChangedSignal("AbsoluteSize"), layout)
        return h
    end
    function M.ProgressMetricCard(c, p, o)
        o = o or {}
        local h = M.StatCard(c, p, o)
        local progress = c:frame(h.Root, { Name = "MetricProgress", BackgroundTransparency = 1 })
        h._progress = progress
        local bar = meter(c, progress, o.Progress or 0)
        function h:SetProgress(n)
            bar.Size = U(math.clamp(n, 0, 1), 0, 1, 0)
        end
        local width = h.Root.AbsoluteSize.X
        local height = h.Root:GetAttribute("MetricBaseHeight") or 144
        h.Root.Size = U(1, 0, 0, height + 14)
        local pad = h.Root:GetAttribute("MetricPadding") or 16
        progress.Position = U(0, pad, 0, height + 1)
        progress.Size = U(1, -2 * pad, 0, 6)
        return h
    end
    function M.AppShell(c, p, o)
        o = o or {}
        local h = block(c, p, { Title = false }, "AppShell")
        local row = line(c, h.Root, 1)
        row.AutomaticSize = Enum.AutomaticSize.Y
        h.Sidebar = M.Sidebar(c, row, o.Sidebar or {})
        h.Sidebar.Root.Size = U(0.28, -4, 0, 0)
        h.Content = col(c, row, "Content")
        h.Content.Size = U(0.72, -4, 0, 0)
        h.Header = M.HeaderNavbar(c, h.Content, o.Header or {})
        h.Body = col(c, h.Content, "Body")
        if o.Render then
            o.Render(h.Body, h)
        end
        return h
    end
    function M.InteractiveShell(c, p, o)
        o = o or {}
        local pages = o.Pages or {}
        local h
        local selected
        local used = {}
        local items = {}
        for _, v in ipairs(pages) do
            table.insert(items, { Id = v.Id, Label = v.Label or v.Id })
        end
        local config = table.clone(o)
        config.Sidebar = table.clone(o.Sidebar or {})
        config.Sidebar.Items = items
        config.Sidebar.OnSelect = function(id)
            h:Navigate(id)
        end
        config.Render = nil
        h = M.AppShell(c, p, config)
        function h:Navigate(id)
            for _, v in ipairs(pages) do
                if v.Id == id then
                    if selected then
                        selected.Visible = false
                    end
                    if not used[id] then
                        local pane = col(c, h.Body, tostring(id))
                        used[id] = pane
                        if v.Render then
                            v.Render(pane, h)
                        end
                    end
                    selected = used[id]
                    selected.Visible = true
                    callback(c, o.OnNavigate, id)
                    return true
                end
            end
            return false
        end
        if pages[1] then
            h:Navigate(o.InitialPage or pages[1].Id)
        end
        return h
    end
    local recipes = {
        AnalyticsDashboard = {
            { "MetricGrid", "Metrics" },
            { "AreaChart", "Revenue" },
            { "TokenUsage", "Usage" },
            { "DataTable", "Activity" },
        },
        CustomerDirectory = { { "MetricGrid", "Metrics" }, { "OrgDirectory", "Customers" } },
        WorkspaceSettings = {
            { "ProfileForm", "Profile" },
            { "TeamMembers", "Team" },
            { "SecuritySettings", "Security" },
            { "BillingCard", "Billing" },
        },
        AIAgentCommandCenter = {
            { "AgentProgress", "Agent" },
            { "TokenUsage", "Usage" },
            { "AIChatThread", "Chat" },
            { "ApprovalWorkflow", "Review" },
        },
        FintechTradingDesk = {
            { "MetricGrid", "Metrics" },
            { "CandlestickChart", "Prices" },
            { "TransactionLedger", "Ledger" },
            { "SystemHealth", "Health" },
        },
        CRMDealPipeline = {
            { "KanbanBoard", "Pipeline" },
            { "OrgDirectory", "Contacts" },
            {
                "EventScheduler",
                "Schedule",
            },
        },
    }
    local samples = {
        AnalyticsDashboard = {
            Revenue = { Title = "Recurring revenue", Data = { 21, 26, 24, 32, 36, 33, 40 } },
            Usage = { Used = 7600, Limit = 10000 },
            Activity = {
                Rows = {
                    { Id = 1, Name = "Birch Studio", Status = "Upgraded" },
                    {
                        Id = 2,
                        Name = "Comet Labs",
                        Status = "Renewed",
                    },
                },
            },
        },
        CustomerDirectory = {
            Customers = {
                Rows = {
                    { Id = 1, Name = "Avery", Role = "Owner", Team = "North" },
                    { Id = 2, Name = "Nico", Role = "Analyst", Team = "West" },
                },
            },
        },
        WorkspaceSettings = {
            Team = { Items = { { Name = "Avery", Role = "Admin" }, { Name = "Nico", Role = "Editor" } } },
            Security = { Sessions = { "Desktop session" } },
        },
        AIAgentCommandCenter = {
            Agent = { Stage = 2 },
            Usage = { Used = 1400, Limit = 8000 },
            Chat = {
                Messages = { { Role = "Assistant", Text = "Review the queue or start a new request." } },
            },
        },
        FintechTradingDesk = {
            Prices = {
                Title = "Price history · sample data",
                Data = {
                    { open = 12, high = 18, low = 10, close = 17 },
                    { open = 17, high = 19, low = 13, close = 15 },
                    { open = 15, high = 20, low = 14, close = 18 },
                },
            },
            Ledger = {
                Rows = {
                    { Id = 1, Date = "2026-11-10", Memo = "Demo deposit", Amount = 230, Status = "Settled" },
                    { Id = 2, Date = "2026-11-11", Memo = "Demo refund", Amount = -75, Status = "Pending" },
                },
            },
        },
        CRMDealPipeline = {
            Pipeline = {
                Columns = { "Lead", "Meeting", "Won" },
                Items = {
                    { Id = "a", Title = "Orbit Studio", Column = "Lead" },
                    { Id = "b", Title = "Kite Design", Column = "Meeting" },
                },
            },
            Contacts = { Rows = { { Id = 1, Name = "Casey", Role = "Buyer", Team = "Sales" } } },
            Schedule = { Events = { { Date = "2026-11-12", Title = "Account review" } } },
        },
    }
    for name, parts in pairs(recipes) do
        M[name] = function(c, p, o)
            o = o or {}
            local h = block(c, p, { Title = o.Title or name:gsub("(%l)(%u)", "%1 %2") }, name)
            h.Blocks = {}
            for _, part in ipairs(parts) do
                local key = part[2]
                local f = M[part[1]] or c[part[1]]
                h.Blocks[key] = f(c, h.Root, o[key] or samples[name][key] or {})
            end
            return h
        end
    end
    return M

end)())

-- Upstream names and aliases (native equivalent, not a drop-in React API).
alias("Dialog", "Modal")
alias("ContextMenuBox", "ContextMenu")
alias("DropdownMenu", "Dropdown")
alias("FileDropzone", "FileUpload")
alias("ToastCard", "Toast")
alias("OtpInput", "OTPInput")
alias("DateCalendar", "Calendar")
alias("Sheet", "Drawer")
alias("AreaStatisticChart", "AreaChart")
alias("BarStatisticChart", "BarChart")
alias("LineStatisticChart", "LineChart")
alias("DonutStatisticChart", "DonutChart")
alias("RadialStatisticChart", "RadialChart")
alias("HeatmapStatisticChart", "HeatmapChart")
alias("SidebarShell", "Sidebar")
alias("MultiMetricGrid", "MetricGrid")
alias("EnterpriseDataTable", "DataTable")
alias("AdvancedFilterBar", "FilterBar")
alias("UserProfileFormBlock", "ProfileForm")
alias("TeamRbacTableBlock", "TeamMembers")
alias("SecurityPasswordFormBlock", "SecuritySettings")
alias("BillingPlanCardBlock", "BillingCard")
alias("AiChatThread", "AIChatThread")
alias("ExecutiveAnalyticsTemplate", "AnalyticsDashboard")
alias("ControlTowerTemplate", "CustomerDirectory")
alias("WorkspaceSettingsTemplate", "WorkspaceSettings")
alias("AiAgentWorkspaceTemplate", "AIAgentCommandCenter")
alias("FintechTradingDeskTemplate", "FintechTradingDesk")
alias("CrmPipelineTemplate", "CRMDealPipeline")
return UI

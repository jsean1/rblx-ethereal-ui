-- Native Studio controls. Options and public API are in Controls.md.
local M = {}
-- A bounded radius ladder: controls stay rounded rectangles, not pills.
local RADIUS_BUTTON, RADIUS_INPUT, RADIUS_GROUP = 8, 8, 10
local input = game:GetService("UserInputService")
local touchOnly = input.TouchEnabled and not input.MouseEnabled
local function height(o, default)
    return math.max(1, type(o.Height) == "number" and o.Height or math.max(default, touchOnly and 44 or 0))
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
        c:bind(edge, "Color", b.Active and selected and "Primary" or engaged and "InputBorder" or "Border")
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
        title(c, root, name, { Size = UDim2.new(1, 0, 0, 16), TextSize = 12, Font = Enum.Font.GothamMedium })
    end
    if desc then
        c:text(
            root,
            desc,
            { Position = UDim2.fromOffset(0, name and 20 or 0), Size = UDim2.new(1, 0, 0, 16), TextSize = 12 },
            "Muted"
        )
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
    local points =
        { { 8, 2 }, { 12, 3 }, { 14, 7 }, { 13, 11 }, { 10, 14 }, { 5, 13 }, { 2, 10 }, { 2, 6 }, { 4, 3 } }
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
            local captionWidth = square and 0 or math.max(0, math.min(estimate, bw - 2 * padX - iconBudget))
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
    if name:match("^Mouse") or name:match("^Button") or name:match("^DPad") or name:match("^Thumbstick") then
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
    for _, name in ipairs({ "LeftControl", "RightControl", "LeftAlt", "RightAlt", "LeftMeta", "RightMeta" }) do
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
        b.Text = capturing and (e.error or "Press key…") or (not e.value and e.error or display(e.value))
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
                edge.Transparency = active and not blocked[i] and (focused and 0.15 or hovered and 0.75 or 1)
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
                    transition(c, indicator, { Position = UDim2.new((i - 1) / n, 3, 0, 3) }, 0.18, not first)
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
        local b = action(
            c,
            body,
            "Show",
            { Position = UDim2.new(1, -controlWidth, 0, 0), Size = UDim2.fromOffset(controlWidth, height) }
        )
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
    local t =
        edit(c, body, { Position = UDim2.fromOffset(hgt + 4, 0), Size = UDim2.new(1, -2 * hgt - 8, 0, hgt) })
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
        staticCurrency = title(
            c,
            body,
            currency,
            { Size = UDim2.fromOffset(56, hgt), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center }
        )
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
                local x =
                    math.clamp((pos.X - target.AbsolutePosition.X) / math.max(1, target.AbsoluteSize.X), 0, 1)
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
        local caption = count == 0 and (o.TriggerText or "Select options") or indexByValue[values[1]].Label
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

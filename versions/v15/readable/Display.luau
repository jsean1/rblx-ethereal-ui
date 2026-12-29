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
        math.ceil((if ok and type(width) == "number" then width else (utf8.len(b.Text) or #b.Text) * 7) + 28)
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
    local padx = if chip then 10 elseif badge then 8 elseif height == 20 then 4 elseif height == 28 then 8 else 6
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
    local bar =
        holder(c, r, "Navigation", navHeight, if isTabs and style == "segmented" then "Secondary" else nil)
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
            local available = not disabled(i) and (mode ~= "Stepper" or o.Linear ~= true or i <= index + 1)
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
                st.Transparency = if focused then 0 elseif i == index and style == "segmented" then 0.55 else 1
                c:bind(st, "Color", if focused then "Primary" else "Border")
            end)
            if style == "underline" then
                marks[i] =
                    c:frame(b, { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2) }, "Primary")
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
            local x2, y2 = size / 2 + radius * math.sin(nextAngle), size / 2 - radius * math.cos(nextAngle)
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
            c:text(
                empty,
                o.EmptyText or "No results",
                { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12 },
                "Muted"
            )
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
                b = c:text(header, title(cols[i]), { TextSize = 12, Font = Enum.Font.GothamMedium }, "Muted")
            end
            hdrs[i] = b
            b.LayoutOrder = i
            b.Size = UDim2.new(share(i), 0, 1, 0)
            b.TextSize = 12
            b.BackgroundTransparency = 1
            b.TextXAlignment = if type(cols[i]) == "table" and cols[i].Align == "right"
                then Enum.TextXAlignment.Right
                elseif type(cols[i]) == "table" and cols[i].Align == "center" then Enum.TextXAlignment.Center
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

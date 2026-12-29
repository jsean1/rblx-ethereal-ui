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
        if not ok or not full or not safe or not full.Min or not full.Max or not safe.Min or not safe.Max then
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
            local W =
                math.max(1, math.min(o.Width or presetW or (kind == "menu" and 280 or 370), s.X - 2 * insetX))
            local H = math.max(1, math.min(o.Height or presetH or 270, s.Y - 2 * insetY))
            local x, y = (s.X - W) / 2, (s.Y - H) / 2
            if centerTarget and centerTarget.Parent and kind ~= "drawer" then
                local targetPosition, targetSize = centerTarget.AbsolutePosition, centerTarget.AbsoluteSize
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
                GuiService.SelectedObject = priorSelection and visibleChain(priorSelection) and priorSelection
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
            if layer == current and o.DismissOnEscape ~= false and input.KeyCode == Enum.KeyCode.Escape then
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
            button(c, a.Root, o.TriggerText or o.Label or title, 0, 0, UDim2.fromScale(1, 1), 36, function()
                if a:IsOpen() then
                    a:Close()
                else
                    a:Open()
                end
            end)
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
            local key = data.Id or (type(value) ~= "table" and value or group .. "|" .. path .. "|" .. name)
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
            }, { TextColor3 = "Text", PlaceholderColor3 = "Muted", BackgroundColor3 = "Popover" })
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
            local targetY =
                math.clamp(priorY or scroll.CanvasPosition.Y, 0, math.max(0, canvasHeight - viewportHeight))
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
                q = q:gsub("›", " "):gsub(">", " "):gsub("/", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
                    or ""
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
                            local groupLabel = caption(c, cat, result.group, 4, 0, UDim2.new(1, -32, 1, 0))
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
                        local desc =
                            caption(c, b, result.desc, 8, hasPath and 35 or 19, UDim2.new(1, -reserve, 0, 18))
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
        local padding =
            make(c, "UIPadding", a.Trigger, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 29) })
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
            return x >= pos.X - 8 and x <= pos.X + size.X + 8 and y >= pos.Y - 8 and y <= pos.Y + size.Y + 8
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
        button(c, a.Root, o.TriggerText or "Show notification", 0, 0, UDim2.fromScale(1, 1), 36, function()
            a:Show()
        end)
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

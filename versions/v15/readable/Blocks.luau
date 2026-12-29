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
        area =
            c:frame(root, { Name = "MetricSparkline", BackgroundTransparency = 1, ClipsDescendants = false })
        segments = {}
        for i = 1, math.max(1, n - 1) do
            local line =
                c:frame(area, { Name = "SparklineSegment", AnchorPoint = Vector2.new(0.5, 0.5) }, "Chart1")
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
                and (below and math.min(104, inner) or math.min(104, math.max(46, math.floor(inner * 0.34))))
            or 0
        local metricY =
            math.max(pad + headerHeight + 10, height - pad - (description and 58 or 42) - (below and 24 or 0))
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
    local root = c:frame(
        p,
        { Name = "MetricGrid", Size = U(1, 0, 0, 0), BackgroundTransparency = 1, ClipsDescendants = false }
    )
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
            { Title = "Retention", Value = "118.6%", Trend = "+2.1%", Description = "Net revenue retention" },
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
    local columns = o.Columns or { { Key = "Name", Label = "Name" }, { Key = "Status", Label = "Status" } }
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
    local grid = c:frame(viewport, { Name = "TableGrid", Size = U(1, 0, 0, 40), BackgroundTransparency = 1 })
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
    local foot = c:frame(h.Root, { Name = "TableFooter", Size = U(1, 0, 0, 32), BackgroundTransparency = 1 })
    local pager = c:frame(foot, { Name = "TablePager", Size = U(0, 132, 0, 32), BackgroundTransparency = 1 })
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
            b.Text = (b:GetAttribute("Heading") or k) .. (sortKey == k and (desc and " ↓" or " ↑") or "")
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
        local x = c:button(
            tile,
            "×",
            { Position = U(1, -31, 0, 7), Size = U(0, 24, 0, 24), BackgroundTransparency = 1, TextSize = 15 },
            "Secondary"
        )
        c:radius(x, 5)
        c:connect(x, x.Activated, function()
            h:RemoveAttachment(a.Id)
        end)
        local status =
            c:text(tile, "", { Position = U(0, 48, 0, 30), Size = U(1, -56, 0, 21), TextSize = 11 }, "Muted")
        local progressArea =
            c:frame(tile, { Position = U(0, 8, 1, -16), Size = U(1, -16, 0, 7), BackgroundTransparency = 1 })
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
        local chips = c:create(
            "UIGridLayout",
            rows,
            { CellPadding = U(0, 6, 0, 6), CellSize = U(1, 0, 0, 28), SortOrder = Enum.SortOrder.LayoutOrder }
        )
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
    local info =
        c:frame(panel, { Name = "WorkflowDetailHeader", Size = U(1, 0, 0, 48), BackgroundTransparency = 1 })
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
                        TweenInfo.new(0.85, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, 0),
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
        s.Text =
            string.format("%s · %d/%d · %d%%", state, h.Stage, #stages, math.floor(h.Progress * 100 + 0.5))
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
        local row =
            c:frame(stageList, { Name = "WorkflowStep", Size = U(1, 0, 0, 34), BackgroundTransparency = 1 })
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
        summary.Text = tostring(t.Summary or t.Status or t.Detail or "Waiting for a local workflow update.")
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
        s.Text =
            string.format("%s / %s tokens  ·  %d%%", num(total), num(limit), math.floor(total / limit * 100))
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
            local dot =
                c:frame(r, { Name = "TokenSwatch", Position = U(0, 2, 0, 8), Size = U(0, 8, 0, 8) }, token)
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
        local control = c:Select(parent, { Options = options, OnChanged = onChanged, TriggerText = "Choose" })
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
    local leftFilter =
        c:frame(toolbar, { Name = "KanbanLaneFilter", Size = U(0, 112, 0, 30), BackgroundTransparency = 1 })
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
            local hay = (tostring(rec.Title or "") .. " " .. tostring(rec.Category or "") .. " " .. tostring(
                rec.Description or ""
            ) .. " " .. tostring(rec.Code or "")):lower()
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
            local notice =
                label(c, parent, "Preview limited to 24,000 bytes; callback receives the full text.", "Muted")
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
            table.insert(calls, { ToolName = "Tool result", OutputJson = msg.ToolResult, Status = "success" })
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
            local selectButton = act(c, state.Root, o.OnCopyArtifact and "Copy" or "Select code", function()
                h:RequestArtifactCopy(index)
            end)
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
    o.Columns = o.Columns or { { Key = "Date" }, { Key = "Memo" }, { Key = "Amount" }, { Key = "Status" } }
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
    local buttonRow =
        c:frame(r, { Position = U(1, -total, 0, 14), Size = U(0, total, 0, 32), BackgroundTransparency = 1 })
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
        Chat = { Messages = { { Role = "Assistant", Text = "Review the queue or start a new request." } } },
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

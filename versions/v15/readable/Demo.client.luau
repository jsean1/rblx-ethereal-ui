-- Put this in StarterPlayer > StarterPlayerScripts. Install the ModuleScript
-- EtherealUI in ReplicatedStorage. This demo only displays local sample data.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage:WaitForChild("EtherealUI"))
-- Optional developer palette overrides; omitted roles retain Ethereal Dark.
-- Example: {Primary="#8b5cf6", Chart1=Color3.fromRGB(139,92,246)}
local developerPalette = {}
-- Optional per-action motion defaults, inherited by windows. For example:
-- {Open={Style="Slide",Duration=.3,EasingStyle="Cubic",EasingDirection="Out",Direction="Up",Distance=56}}
local developerMotion = {}
-- Roblox Studio can intercept Ctrl+K as Clear Output before game scripts
-- receive it. An explicit Studio-only fallback avoids changing live defaults.
local inStudio = false
do
    local ok, value = pcall(function()
        return game:GetService("RunService"):IsStudio()
    end)
    inStudio = ok and value == true
end
local ui = UI.new({
    Theme = "Dark",
    Name = "EtherealShowcase",
    Palette = developerPalette,
    MotionDefaults = developerMotion,
    SearchFallbackKey = inStudio and "F4" or nil,
    SearchShortcutDiagnostics = inStudio,
})
local win = ui:CreateWindow({
    Title = "Ethereal UI",
    Subtitle = "Workspace  /  Analytics  /  Overview",
    Workspace = "Ethereal",
    Draggable = true,
    Resizable = true,
})
-- Visible, local-only response for showcase interactions. Mount feedback UI
-- only when someone uses an example, avoiding extra first-paint instances.
local feedback, activeDialog
local function notify(message)
    if not feedback then
        feedback = ui:Toast(ui.Root, { Title = "Showcase action", Duration = 4 })
        feedback.Root.Visible = false
    end
    feedback:Show(tostring(message))
end
local function showDialog(options)
    if activeDialog then
        activeDialog:Destroy()
    end
    activeDialog = ui:Modal(ui.Root, options)
    -- Programmatic dialogs need a visible ancestor chain in the portal. Keep
    -- their unused trigger at zero size instead of marking the owner hidden.
    activeDialog.Root.Size = UDim2.fromOffset(0, 0)
    activeDialog.Root.ClipsDescendants = true
    activeDialog.Trigger.Active = false
    activeDialog.Trigger.Selectable = false
    activeDialog:Open()
    return activeDialog
end
local sample = {
    { label = "Oct 05", value = 39 },
    { label = "Oct 08", value = 46 },
    { label = "Oct 11", value = 43 },
    { label = "Oct 14", value = 53 },
    { label = "Oct 17", value = 49 },
    { label = "Oct 20", value = 63 },
    { label = "Oct 23", value = 57 },
    { label = "Oct 26", value = 70 },
    { label = "Oct 29", value = 64 },
    { label = "Nov 01", value = 74 },
    { label = "Nov 04", value = 70 },
    { label = "Nov 07", value = 88 },
    { label = "Nov 10", value = 81 },
    { label = "Nov 13", value = 92 },
}
local comparison = {
    { label = "Oct 05", value = 28 },
    { label = "Oct 08", value = 35 },
    { label = "Oct 11", value = 33 },
    { label = "Oct 14", value = 40 },
    { label = "Oct 17", value = 38 },
    { label = "Oct 20", value = 45 },
    { label = "Oct 23", value = 42 },
    { label = "Oct 26", value = 49 },
    { label = "Oct 29", value = 47 },
    { label = "Nov 01", value = 52 },
    { label = "Nov 04", value = 50 },
    { label = "Nov 07", value = 58 },
    { label = "Nov 10", value = 55 },
    { label = "Nov 13", value = 62 },
}

-- Two responsive column groups like the reference dashboard. Wider screens
-- place the chart next to the usage feed; narrow screens stack both.
local function columns(parent, ratio, breakpoint, gap, verticalGap)
    gap = gap or 12
    verticalGap = verticalGap or gap
    local shell = ui:frame(
        parent,
        { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }
    )
    local layout = ui:list(shell, gap, true)
    local left = ui:frame(shell, {
        Name = "LeftColumn",
        Size = UDim2.new(ratio, -gap * ratio, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
    })
    local right = ui:frame(shell, {
        Name = "RightColumn",
        Size = UDim2.new(1 - ratio, -gap * (1 - ratio), 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
    })
    ui:list(left, verticalGap, false)
    ui:list(right, verticalGap, false)
    local recent
    local function adapt()
        local width = shell.AbsoluteSize.X
        local stack = width > 0 and width < (breakpoint or 620)
        if recent == stack then
            return
        end
        recent = stack
        layout.FillDirection = stack and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, stack and verticalGap or gap)
        left.Size = stack and UDim2.new(1, 0, 0, 0) or UDim2.new(ratio, -gap * ratio, 0, 0)
        right.Size = stack and UDim2.new(1, 0, 0, 0) or UDim2.new(1 - ratio, -gap * (1 - ratio), 0, 0)
    end
    adapt()
    ui:connect(shell, shell:GetPropertyChangedSignal("AbsoluteSize"), adapt)
    return left, right, shell
end
local function header(parent, title, subtitle, actions)
    ui:PageHeaderBar(parent, { Title = title, Description = subtitle, Actions = actions })
end
local function row(parent, height, gap)
    local r = ui:frame(parent, { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1 })
    ui:list(r, gap or 7, true)
    return r
end
local function infoLine(parent, title, description)
    local r = ui:frame(
        parent,
        { Name = "InformationRow", Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }
    )
    ui:text(r, title, {
        Size = UDim2.new(1, -30, 1, 0),
        TextSize = 12,
        Font = "SemiBold",
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, "Text")
    local tip = ui:InfoTip(r, {
        Title = title,
        Description = description,
        Width = 260,
        Height = 120,
        IconSize = 24,
        OpenDelay = 0.3,
        CloseDelay = 0.18,
    })
    tip.Root.Position = UDim2.new(1, -24, 0, 2)
    return tip
end
local compactControls, compactDrawer, motionControls, motionDrawer
local function syncSetting(control, value)
    if control and control.Root and control.Root.Parent then
        control:SetValue(value, true)
    end
end
local function setCompact(value)
    win:SetSidebarCollapsed(value == true)
    syncSetting(compactControls, win.Collapsed)
    syncSetting(compactDrawer, win.Collapsed)
end
local function setReducedMotion(value)
    ui:SetReducedMotion(value == true)
    syncSetting(motionControls, ui.ReducedMotion)
    syncSetting(motionDrawer, ui.ReducedMotion)
end
local function navigateFrom(tab, title)
    local owner = tab.Window
    if owner == win then
        if owner:SelectTab(title) then
            return owner.Selected
        end
        return nil
    end
    if owner.Selected and owner.Selected.Title == title then
        return owner.Selected
    end
    local child, view = win:PopOutTab(title)
    return child and view or nil
end
local function localCompact(tab, value, control)
    if tab.Window == win then
        setCompact(value)
    else
        tab.Window:SetSidebarCollapsed(value == true)
        syncSetting(control, tab.Window.Collapsed)
    end
end
local function observeMotion(control)
    if ui.ObserveReducedMotion then
        ui:ObserveReducedMotion(control.Root, function(value)
            syncSetting(control, value)
        end)
    end
end
local function focusViewTarget(view, target)
    if not view or not target or not target.Parent then
        return false
    end
    local page = view.Content
    local priorRelative, priorCanvas
    local function scroll()
        if
            not page
            or not page.Parent
            or view.Window.Selected ~= view
            or not target.Parent
            or not target:IsDescendantOf(page)
        then
            return false
        end
        local relative = target.AbsolutePosition.Y - page.AbsolutePosition.Y
        local canvas = page.CanvasPosition.Y
        if
            priorRelative == nil
            or math.abs(relative - priorRelative) > 0.5
            or math.abs(canvas - priorCanvas) <= 0.5
        then
            local y = relative + canvas - 12
            local windowSize = page.AbsoluteWindowSize or page.AbsoluteSize
            local max = page.AbsoluteCanvasSize and math.max(0, page.AbsoluteCanvasSize.Y - windowSize.Y)
                or math.max(0, y)
            local destination = math.clamp(y, 0, max)
            priorRelative, priorCanvas = relative, canvas
            if math.abs(destination - canvas) > 0.25 then
                page.CanvasPosition = Vector2.new(page.CanvasPosition.X, destination)
            end
        end
        return true
    end
    -- Initial layout can settle after a new detached tab or settings card mounts.
    -- Use at most two post-layout adjustments, not per-frame polling.
    local heartbeat = game:GetService("RunService").Heartbeat
    if heartbeat and heartbeat.Once then
        if scroll() then
            heartbeat:Once(function()
                if scroll() then
                    heartbeat:Once(scroll)
                end
            end)
        end
    else
        task.defer(scroll)
    end
    return true
end
-- One temporary preview per owner, initialized from its real motion config.
-- No forced reopen of the original showcase, and no duplicated test window.
local function openMotionPreview(tab)
    local owner = tab.Window
    local preview = owner._demoMotionPreview
    if preview and preview.Root then
        preview:SetMotionConfig(owner:GetMotionConfig())
        if preview.Minimized then
            preview:SetMinimized(false)
        end
        preview:SetVisible(true)
        if preview.Focus then
            preview:Focus()
        end
        tab.AnimationPreview = preview
        return preview
    end
    preview = ui:CreateWindow({
        Title = "Animation preview",
        Subtitle = "Local preview / Window motion",
        Workspace = "Preview",
        Size = UDim2.fromOffset(560, 360),
        MinSize = Vector2.new(360, 300),
        Resizable = true,
        CloseConfirm = false,
        DestroyOnClose = true,
        Motion = owner:GetMotionConfig(),
    })
    owner._demoMotionPreview = preview
    tab.AnimationPreview = preview
    ui:connect(preview.Root, owner.Root.Destroying, function()
        if preview.Root then
            preview:Destroy()
        end
    end)
    preview:AddTab({
        Title = "Preview",
        IconName = "home",
        Build = function(page)
            ui:PageHeaderBar(page.Content, {
                Title = "Window motion",
                Description = "This temporary window uses the configured motion of its source window. Close and reopen this preview to inspect the entrance.",
            })
            ui:Button(page.Content, {
                Text = "Minimize preview",
                Icon = "minus",
                Variant = "secondary",
                OnClick = function()
                    preview:SetMinimized(true)
                end,
            })
            local maximize
            maximize = ui:Button(page.Content, {
                Text = "Maximize / restore size",
                Variant = "secondary",
                OnClick = function()
                    preview:SetMaximized(not preview.Maximized)
                end,
            })
            ui:Button(page.Content, {
                Text = "Close preview",
                Icon = "close",
                Variant = "secondary",
                OnClick = function()
                    preview:RequestClose()
                end,
            })
        end,
    })
    return preview
end
local function configureDemoProfile(owner)
    if owner._demoProfileConfigured then
        return
    end
    owner._demoProfileConfigured = true
    -- Caller-supplied presentation label only; never request or imply platform
    -- permissions, administrator status, authentication, or account changes.
    owner:SetProfileRole("Workspace member")
    local function navigateProfile(window, targetKind)
        local sourceView = window.Selected
        local view = sourceView and navigateFrom(sourceView, "Controls")
        if not view then
            return
        end
        local target = targetKind == "appearance" and view.PaletteCard or view.PreviewControls.Visibility.Root
        focusViewTarget(view, target)
    end
    local ok, err = owner:SetProfileActions({
        {
            Id = "appearance",
            Label = "Appearance",
            IconName = "settings",
            Group = "Preferences",
            Callback = function(window)
                navigateProfile(window, "appearance")
            end,
        },
        {
            Id = "shortcuts",
            Label = "Keyboard shortcuts",
            IconName = "code",
            Group = "Preferences",
            Callback = function(window)
                navigateProfile(window, "shortcuts")
            end,
        },
        { Separator = true },
        {
            Id = "session",
            Label = "Session information",
            IconName = "file",
            Group = "Session",
            Callback = function(window)
                showDialog({
                    Title = "Session information",
                    Description = "Local Roblox UI showcase\n\nRole: "
                        .. tostring(window:GetProfileRole() or "Not labelled")
                        .. " (demo display label only)\nTheme: "
                        .. ui:GetThemeName()
                        .. "\nMotion: "
                        .. (ui.ReducedMotion and "Reduced" or "Configured")
                        .. "\nCurrent view: "
                        .. tostring(window.Selected and window.Selected.Title or "None")
                        .. "\n\nNo account settings, permissions or external data are changed.",
                    ConfirmText = "Done",
                    Height = 300,
                })
            end,
        },
    })
    assert(ok, err)
end
local function multiExample(parent, title, initial)
    local options = {
        { Label = "Analytics", Value = "analytics" },
        { Label = "Design system", Value = "design" },
        { Label = "Engineering", Value = "engineering" },
        { Label = "Customer success", Value = "customer" },
        { Label = "Finance", Value = "finance" },
        { Label = "Archived workspace", Value = "archived", Disabled = true },
    }
    local labels = {}
    for _, option in ipairs(options) do
        labels[option.Value] = option.Label
    end
    local status
    local function describe(values)
        local names = {}
        for _, v in ipairs(values or {}) do
            table.insert(names, labels[v] or tostring(v))
        end
        return #names == 0 and "No workspaces selected" or table.concat(names, "  ·  ")
    end
    local multi = ui:MultiSelect(parent, {
        Title = title,
        TriggerText = "Choose workspaces",
        Options = options,
        Value = initial or { "analytics", "design" },
        MaxSelected = 4,
        Searchable = true,
        Width = 280,
        OnChanged = function(values)
            if status then
                status.Text = describe(values)
            end
        end,
    })
    status = ui:text(parent, describe(multi:GetValue()), {
        Name = "MultiSelectSummary",
        Size = UDim2.new(1, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, "Muted")
    return multi, status
end
win:AddTab({
    Title = "Overview",
    PopoutEnabled = true,
    IconName = "home",
    Icon = "⌂",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        tab.Drafts = {}
        function tab:OpenNewReport()
            showDialog({
                Title = "Create a sample report",
                Description = "Draft a local overview using the visible revenue and subscriber metrics. No external workspace is connected.",
                ConfirmText = "Create draft",
                OnConfirm = function()
                    table.insert(tab.Drafts, {
                        Title = "Analytics overview",
                        Revenue = 128430,
                        Subscribers = 4892,
                        Status = "Draft",
                    })
                    notify("Local analytics report draft #" .. #tab.Drafts .. " created.")
                end,
            })
        end
        function tab:OpenReportExport()
            return showDialog({
                Title = "Local report export preview",
                Description = "Metric,Value\nMonthly revenue,128430\nSubscribers,4892\nNet retention,118.6%\nLogo churn,1.24%\n\nSample CSV only. No file or account data is transmitted.",
                Height = 280,
            })
        end
        header(
            tab.Content,
            "Analytics Overview",
            "Track activity, recurring revenue and workspace updates.",
            {
                {
                    Label = "Export",
                    Variant = "outline",
                    OnClick = function()
                        tab:OpenReportExport()
                    end,
                },
                {
                    Label = "+ Report",
                    Variant = "primary",
                    OnClick = function()
                        tab:OpenNewReport()
                    end,
                },
            }
        )
        ui:MetricGrid(tab.Content, {
            Title = false,
            Items = {
                {
                    Title = "Monthly revenue",
                    Value = "$128,430",
                    Trend = "+14.2%",
                    Description = "Compared to $112.4k last month",
                    Sparkline = { 12, 18, 17, 24, 28, 32, 42 },
                },
                {
                    Title = "Subscribers",
                    Value = "4,892",
                    Trend = "+8.4%",
                    Description = "312 new trials converted",
                    Sparkline = { 8, 16, 12, 24, 31, 34, 40 },
                },
                {
                    Title = "Net retention",
                    Value = "118.6%",
                    Trend = "+2.1%",
                    Description = "Enterprise cohort expansion",
                    Sparkline = { 8, 14, 18, 21, 27, 32, 40 },
                },
                {
                    Title = "Logo churn",
                    Value = "1.24%",
                    Trend = "-0.4%",
                    TrendTone = "Success",
                    HigherIsBetter = false,
                    Description = "Lowest in four quarters",
                    Sparkline = { 40, 33, 29, 23, 19, 14, 8 },
                },
            },
        })
        local l, r, overviewColumns = columns(tab.Content, 2 / 3, 810, 24, 16)
        overviewColumns.Name = "OverviewColumns"
        -- Upstream Overview offers actual Bar/Area choices. This compact row
        -- is separate from the chart's own timeframe header, preserving native
        -- chart API and avoiding overlapping controls on narrow layouts.
        local chartShell = ui:frame(l, {
            Name = "RevenueChartContainer",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        })
        ui:list(chartShell, 8, false)
        local modeRow = ui:frame(
            chartShell,
            { Name = "RevenueModeRow", Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }
        )
        ui:text(
            modeRow,
            "Revenue view",
            { Size = UDim2.new(1, -142, 1, 0), TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd },
            "Muted"
        )
        local chartHeight = 352
        local revenueChart, mode, activeTimeframe = nil, nil, "7D"
        local datasets = {
            ["7D"] = {
                Series = {
                    { Name = "Current", Data = sample, Color = "Chart1" },
                    { Name = "Previous", Data = comparison, Color = "Muted" },
                },
            },
            ["30D"] = {
                Series = {
                    {
                        Name = "Current",
                        Data = { 20, 27, 36, 34, 42, 49, 57, 52, 64, 73, 70, 89 },
                        Color = "Chart1",
                    },
                    {
                        Name = "Previous",
                        Data = { 15, 20, 24, 29, 27, 32, 36, 40, 39, 45, 49, 53 },
                        Color = "Muted",
                    },
                },
            },
            ["90D"] = {
                Series = {
                    {
                        Name = "Current",
                        Data = { 14, 20, 16, 28, 25, 40, 43, 48, 54, 49, 57, 64, 72, 82, 79, 94 },
                        Color = "Chart1",
                    },
                    {
                        Name = "Previous",
                        Data = { 9, 15, 16, 18, 24, 26, 29, 33, 35, 38, 40, 42, 49, 55, 57, 63 },
                        Color = "Muted",
                    },
                },
            },
        }
        -- Period changes stay with the current mode and are restored when switching
        -- the renderer; the actual sample series remains the same.
        tab.RevenueMode = ui:SegmentedControl(modeRow, {
            Options = { "Bar", "Area" },
            Value = "Area",
            Height = 30,
            OnChanged = function(value)
                tab:SelectRevenueMode(value)
            end,
        })
        tab.RevenueMode.Root.Name = "RevenueModeSelector"
        tab.RevenueMode.Root.Size = UDim2.fromOffset(132, 30)
        tab.RevenueMode.Root.Position = UDim2.new(1, -132, 0, 0)
        tab.RevenueChartContainer = chartShell
        function tab:SelectRevenueMode(value)
            if value ~= "Area" and value ~= "Bar" then
                return false
            end
            if mode == value and revenueChart then
                return true
            end
            if revenueChart then
                activeTimeframe = revenueChart:GetTimeframe() or activeTimeframe
                revenueChart:Destroy()
            end
            mode = value
            self.RevenueMode:SetValue(value, true)
            revenueChart = ui:Create(value == "Area" and "AreaChart" or "BarChart", chartShell, {
                Title = "Revenue growth",
                Subtitle = "Net settled subscription volume (USD thousands)",
                Metric = "$128,430",
                Trend = "+14.2%",
                Height = chartHeight,
                HoverMode = "Continuous",
                Data = datasets[activeTimeframe],
                Timeframes = datasets,
                DefaultTimeframe = activeTimeframe,
                AxisFormatter = function(v)
                    return "$" .. string.format("%g", v) .. "k"
                end,
                HoverFormatter = function(v, approx)
                    return "$" .. string.format(approx and "%.2f" or "%g", v) .. "k"
                end,
            })
            self.RevenueChart = revenueChart
            self.RevenueChartContainer:SetAttribute("RevenueMode", mode)
            return true
        end
        tab:SelectRevenueMode("Area")
        local quota = ui:Card(
            r,
            { Title = "Monthly API usage", Description = "Resets in 9 days", Padding = 20, Separated = false }
        )
        tab.UsageCard = quota.Root
        local quotaSummary =
            ui:frame(quota.Body, { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 })
        ui:text(quotaSummary, "76.8%", { Size = UDim2.new(0.5, 0, 1, 0), TextSize = 24, Font = "SemiBold" })
        ui:text(quotaSummary, "768k / 1M", {
            Position = UDim2.new(0.42, 0, 0, 0),
            Size = UDim2.new(0.58, -28, 1, 0),
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, "Muted")
        tab.QuotaInfo = ui:InfoTip(quotaSummary, {
            Title = "API usage",
            Description = "768,000 of 1,000,000 sample tokens used. This meter is local sample data, not connected to an account.",
            Width = 250,
            Height = 120,
            IconSize = 22,
        })
        tab.QuotaInfo.Root.Position = UDim2.new(1, -22, 0, 3)
        ui:Progress(quota.Body, { Value = 76.8, Max = 100 })
        ui:text(
            quota.Body,
            "Enterprise  •  232k remaining",
            { Size = UDim2.new(1, 0, 0, 18), TextSize = 12 },
            "Muted"
        )
        local feed = ui:Card(r, {
            Title = "Recent activity",
            Description = "Latest workspace updates",
            Padding = 20,
            Separated = false,
        })
        for i, event in ipairs({
            { Initials = "LO", Title = "Revenue report", Detail = "Review complete", Time = "12m ago" },
            { Initials = "RL", Title = "Workspace update", Detail = "Added team seats", Time = "42m ago" },
            { Initials = "ER", Title = "Weekly summary", Detail = "Export completed", Time = "2h ago" },
        }) do
            if i > 1 then
                ui:Divider(feed.Body, { Thickness = 1 })
            end
            local eventRow =
                ui:frame(feed.Body, { Size = UDim2.new(1, 0, 0, 39), BackgroundTransparency = 1 })
            local badge = ui:frame(
                eventRow,
                { Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(27, 27) },
                "Secondary"
            )
            ui:radius(badge, 14)
            ui:text(badge, event.Initials, {
                Size = UDim2.fromScale(1, 1),
                TextSize = 10,
                Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center,
            }, "Primary")
            ui:text(eventRow, event.Title, {
                Position = UDim2.fromOffset(34, 1),
                Size = UDim2.new(1, -104, 0, 18),
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Font = Enum.Font.GothamMedium,
            })
            ui:text(
                eventRow,
                event.Detail,
                { Position = UDim2.fromOffset(34, 19), Size = UDim2.new(1, -34, 0, 16), TextSize = 11 },
                "Muted"
            )
            ui:text(eventRow, event.Time, {
                Position = UDim2.new(1, -68, 0, 1),
                Size = UDim2.fromOffset(68, 18),
                TextXAlignment = Enum.TextXAlignment.Right,
                TextSize = 11,
            }, "Subtle")
        end
        -- Match the two-column chart and side-card baseline after native layout has
        -- resolved intrinsic heights. No polling; only the independent right column
        -- and horizontal breakpoint can change the requested chart height.
        local function alignOverview()
            local wide = overviewColumns.AbsoluteSize.X >= 810
            local sideHeight = r.AbsoluteSize.Y
            local height = wide and math.clamp(sideHeight > 0 and sideHeight or 390, 330, 540) or 360
            chartHeight = height - 38 -- selector plus list gap, preserving bottom alignment
            if revenueChart and math.abs(revenueChart.Root.Size.Y.Offset - chartHeight) > 0.5 then
                revenueChart.Root.Size = UDim2.new(1, 0, 0, chartHeight)
            end
        end
        ui:connect(overviewColumns, r:GetPropertyChangedSignal("AbsoluteSize"), alignOverview)
        ui:connect(overviewColumns, overviewColumns:GetPropertyChangedSignal("AbsoluteSize"), alignOverview)
        alignOverview()
        local function currency(value)
            local whole = tostring(math.floor(tonumber(value) or 0))
            return "$" .. whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        end
        tab.AccountsTable = ui:DataTable(tab.Content, {
            Title = "Top accounts",
            Columns = {
                { Key = "Name", Label = "Account", Weight = 2.4 },
                { Key = "Status", Label = "Status", Weight = 1.15 },
                { Key = "Count", Label = "Revenue", Align = "Right", Weight = 1.2, Format = currency },
            },
            Rows = {
                {
                    Id = 1,
                    Name = "Linear Orbit",
                    Email = "billing@linear-orbit.example",
                    Initials = "LO",
                    Status = "Active",
                    Count = 4200,
                },
                {
                    Id = 2,
                    Name = "Raycast Labs",
                    Email = "ops@raycast-labs.example",
                    Initials = "RL",
                    Status = "Trialing",
                    Count = 2850,
                },
                {
                    Id = 3,
                    Name = "Northstar Analytics",
                    Email = "team@northstar.example",
                    Initials = "NA",
                    Status = "Active",
                    Count = 1920,
                },
                {
                    Id = 4,
                    Name = "Studio Collective",
                    Email = "finance@studio-collective.example",
                    Initials = "SC",
                    Status = "Past Due",
                    Count = 1260,
                },
                {
                    Id = 5,
                    Name = "Evergreen Systems",
                    Email = "team@evergreen.example",
                    Initials = "ES",
                    Status = "Active",
                    Count = 1180,
                },
                {
                    Id = 6,
                    Name = "Harbor Research",
                    Email = "billing@harbor-research.example",
                    Initials = "HR",
                    Status = "Trialing",
                    Count = 1095,
                },
                {
                    Id = 7,
                    Name = "Lumen Works",
                    Email = "ops@lumen-works.example",
                    Initials = "LW",
                    Status = "Active",
                    Count = 980,
                },
                {
                    Id = 8,
                    Name = "Cedar Consulting",
                    Email = "finance@cedar-consulting.example",
                    Initials = "CC",
                    Status = "Active",
                    Count = 875,
                },
                {
                    Id = 9,
                    Name = "Atlas Workspace",
                    Email = "team@atlas-workspace.example",
                    Initials = "AW",
                    Status = "Past Due",
                    Count = 820,
                },
                {
                    Id = 10,
                    Name = "Juniper Design",
                    Email = "studio@juniper-design.example",
                    Initials = "JD",
                    Status = "Trialing",
                    Count = 760,
                },
                {
                    Id = 11,
                    Name = "Meridian Labs",
                    Email = "billing@meridian-labs.example",
                    Initials = "ML",
                    Status = "Active",
                    Count = 680,
                },
                {
                    Id = 12,
                    Name = "Willow Digital",
                    Email = "ops@willow-digital.example",
                    Initials = "WD",
                    Status = "Trialing",
                    Count = 590,
                },
                {
                    Id = 13,
                    Name = "Quarry Studio",
                    Email = "team@quarry-studio.example",
                    Initials = "QS",
                    Status = "Active",
                    Count = 445,
                },
                {
                    Id = 14,
                    Name = "Beacon Operations",
                    Email = "finance@beacon-ops.example",
                    Initials = "BO",
                    Status = "Past Due",
                    Count = 365,
                },
                {
                    Id = 15,
                    Name = "Fern Analytics",
                    Email = "team@fern-analytics.example",
                    Initials = "FA",
                    Status = "Active",
                    Count = 250,
                },
            },
            PageSize = 5,
            OnExport = function(rows, cols)
                local lines = { "Account,Status,Revenue (USD)" }
                for _, entry in ipairs(rows) do
                    table.insert(
                        lines,
                        tostring(entry.Name) .. "," .. tostring(entry.Status) .. "," .. tostring(entry.Count)
                    )
                end
                showDialog({
                    Title = "Account export preview",
                    Description = table.concat(lines, "\n") .. "\n\nLocal example only; no file is written.",
                    Height = 280,
                })
            end,
        })
    end,
})

win:AddTab({
    Title = "Controls",
    PopoutEnabled = true,
    IconName = "controls",
    Icon = "⚙",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        header(
            tab.Content,
            "Base components",
            "Interact with the individual native controls. Hover, change values, and open dropdowns."
        )
        local l, r, controlsColumns = columns(tab.Content, 0.5)
        controlsColumns.Name = "ControlsColumns"
        tab.ControlsColumns = controlsColumns
        local c = ui:Card(l, { Title = "Preferences", Description = "Interactive states and native focus." })
        tab.PreferencesCard = c.Root
        tab.SettingsInfo = infoLine(
            c.Body,
            "Session preferences",
            "Changes affect this Studio showcase only and are not written to account or game data."
        )
        local owner = tab.Window
        local compactSetting
        compactSetting = ui:Switch(c.Body, {
            Title = "Compact navigation",
            Description = owner == win and "Collapse the sidebar to its icon rail."
                or "Independent popout window preference.",
            Value = owner.Collapsed,
            OnChanged = function(value)
                localCompact(tab, value, compactSetting)
            end,
        })
        local motionSetting = ui:Switch(c.Body, {
            Title = "Reduce motion",
            Description = "Apply state changes without animation across this UI.",
            Value = ui.ReducedMotion,
            OnChanged = setReducedMotion,
        })
        if owner == win then
            compactControls = compactSetting
            motionControls = motionSetting
        end
        observeMotion(motionSetting)
        tab.CompactSetting = compactSetting
        tab.MotionSetting = motionSetting
        local preview, previewSwatch, previewText, previewRange
        local initialKey
        if owner == win then
            initialKey = "F8"
        end
        local previewVisibility = ui:Switch(c.Body, {
            Title = "Show color preview",
            Value = true,
            Keybind = { Value = initialKey },
            OnChanged = function(v)
                if preview then
                    preview.Visible = v
                end
            end,
        })
        tab.PreviewKeybind = previewVisibility.Keybind
        local previewOpacity = ui:Slider(c.Body, {
            Title = "Preview opacity",
            Min = 0,
            Max = 100,
            Value = 65,
            Suffix = "%",
            OnChanged = function(v)
                if previewSwatch then
                    previewSwatch.BackgroundTransparency = 1 - v / 100
                end
            end,
        })
        local previewDensity = ui:RadioGroup(c.Body, {
            Title = "Preview density",
            Options = { "Compact", "Comfortable", "Spacious" },
            Value = "Comfortable",
            OnChanged = function(v)
                if preview then
                    local size = ({ Compact = 44, Comfortable = 56, Spacious = 72 })[v] or 56
                    preview.Size = UDim2.new(1, 0, 0, size)
                    previewText.Text = v .. " preview"
                end
            end,
        })
        local previewPeriod = ui:SegmentedControl(c.Body, {
            Options = { "7 days", "30 days", "90 days" },
            Value = "30 days",
            OnChanged = function(v)
                if previewRange then
                    previewRange.Text = tostring(v)
                end
            end,
        })
        local previewColor = ui:ColorPicker(c.Body, {
            Value = "#2563eb",
            OnChanged = function(v)
                if previewSwatch then
                    previewSwatch.BackgroundColor3 = v
                end
            end,
        })
        local previewRating = ui:Rating(c.Body, { Value = 3.5, AllowHalf = true })
        preview =
            ui:frame(c.Body, { Name = "LivePreferencePreview", Size = UDim2.new(1, 0, 0, 56) }, "Elevated")
        ui:radius(preview, 10)
        ui:stroke(preview, "Border")
        previewSwatch = ui:frame(preview, {
            Position = UDim2.new(0, 8, 0.5, -13),
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = Color3.fromRGB(37, 99, 235),
            BackgroundTransparency = 0.35,
        })
        ui:radius(previewSwatch, 6)
        previewText = ui:text(preview, "Comfortable preview", {
            Position = UDim2.fromOffset(42, 0),
            Size = UDim2.new(1, -108, 1, 0),
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        previewRange = ui:text(preview, "30 days", {
            Position = UDim2.new(1, -62, 0, 0),
            Size = UDim2.new(0, 54, 1, 0),
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, "Muted")
        tab.PreviewControls = {
            Visibility = previewVisibility,
            Opacity = previewOpacity,
            Density = previewDensity,
            Range = previewPeriod,
            Color = previewColor,
            Rating = previewRating,
        }
        tab.LinkedPreview =
            { Root = preview, Swatch = previewSwatch, Title = previewText, Range = previewRange }

        local d = ui:Card(
            r,
            { Title = "Fields & selectors", Description = "Opened lists, dropdown and search examples." }
        )
        local workspaceName = ui:Input(
            d.Body,
            { Title = "Display name", Placeholder = "Type here...", Value = "Ethereal Sandbox" }
        )
        tab.WorkspaceName = workspaceName
        tab.WorkspaceCopies = {}
        local workspaceRole = ui:Select(d.Body, {
            TriggerText = "Choose a role",
            Options = {
                { Label = "Viewer", Value = "viewer" },
                { Label = "Editor", Value = "editor" },
                { Label = "Admin", Value = "admin" },
            },
            Value = "viewer",
            OnChanged = function(v)
                tab.WorkspaceRoleValue = v
                notify("Selected local role: " .. tostring(v))
            end,
        })
        tab.WorkspaceRole = workspaceRole
        tab.WorkspaceRoleValue = "viewer"
        function tab:WorkspaceAction(action)
            if action == "Edit" then
                local editField
                showDialog({
                    Title = "Edit sample workspace",
                    ConfirmText = "Save",
                    Height = 235,
                    Render = function(parent)
                        ui:list(parent, 10, false)
                        editField = ui:Input(parent, {
                            Title = "Display name",
                            Value = workspaceName:GetValue(),
                            Placeholder = "Enter a name",
                        })
                        tab.WorkspaceEditField = editField
                    end,
                    OnConfirm = function()
                        local value = editField and editField:GetValue() or ""
                        if value:match("%S") then
                            workspaceName:SetValue(value)
                            notify("Local workspace renamed.")
                        else
                            notify("Enter a display name first.")
                        end
                    end,
                })
            elseif action == "Duplicate" then
                local name = workspaceName:GetValue()
                if name == "" then
                    name = "Ethereal Sandbox"
                end
                local copy = name .. " (copy)"
                table.insert(tab.WorkspaceCopies, copy)
                workspaceName:SetValue(copy)
                tab.WorkspaceArchived = false
                notify("Created a local workspace copy.")
            elseif action == "Archive" then
                showDialog({
                    Title = "Archive sample workspace?",
                    Description = "Only this demonstration state changes. No account or game data is removed.",
                    ConfirmText = "Archive",
                    OnConfirm = function()
                        if not tab.WorkspaceArchived then
                            workspaceName:SetValue(workspaceName:GetValue() .. " (archived)")
                        end
                        tab.WorkspaceArchived = true
                        notify("Local workspace archived.")
                    end,
                })
            else
                return false
            end
            return true
        end
        tab.WorkspaceMenu = ui:Dropdown(d.Body, {
            TriggerText = "Actions",
            Options = {
                { Label = "Edit workspace", Value = "Edit" },
                { Label = "Duplicate", Value = "Duplicate" },
                { Label = "Archive", Value = "Archive" },
            },
            OnSelect = function(v)
                tab:WorkspaceAction(v)
            end,
        })
        ui:Combobox(d.Body, {
            TriggerText = "Find a workspace",
            Options = { "Design", "Development", "Operations", "Analytics" },
        })
        tab.MultiInfo = infoLine(
            d.Body,
            "Report workspaces",
            "Search and select multiple workspaces. Archived items are disabled and at most four may be selected."
        )
        tab.MultiSelect, tab.MultiSelectSummary = multiExample(d.Body, nil)
        ui:NumberInput(d.Body, { Title = "Seat count", Min = 1, Max = 100, Value = 12 })
        ui:TagInput(d.Body, { Value = { "Design", "Luau" } })
        ui:Textarea(d.Body, { Title = "Description", Placeholder = "Add a note..." })
        local launcher = ui:Card(r, {
            Title = "Workspace icons",
            Description = "Customize the launcher, header or navigation with a Roblox-hosted image.",
        })
        tab.IconSettingsCard = launcher.Root
        tab.LauncherInfo = infoLine(
            launcher.Body,
            "Roblox image asset",
            "Choose a target, enter a Roblox image ID (for example 123456789), then apply. Reset restores only that target's original native icon. Loading depends on Roblox asset access; choices are session-local."
        )
        local iconTargets = { "Minimized launcher", "Header brand" }
        for _, section in ipairs(owner.Tabs) do
            table.insert(iconTargets, section.Title)
        end
        local configured = {}
        local showChoice
        local target = ui:Select(launcher.Body, {
            TriggerText = "Choose an icon",
            Options = iconTargets,
            Value = iconTargets[1],
            OnChanged = function(value)
                showChoice(value)
            end,
        })
        local imageField = ui:Input(launcher.Body, { Placeholder = "e.g. 123456789" })
        local state = ui:text(launcher.Body, "Default Ethereal icon", {
            Name = "LauncherStatus",
            Size = UDim2.new(1, 0, 0, 18),
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local actions = row(launcher.Body, 32, 8)
        showChoice = function(value)
            target:SetValue(value)
            imageField:SetValue(configured[value] or "", true)
            state.Text = configured[value] and "Custom image configured" or "Default Ethereal icon"
            ui:bind(state, "TextColor3", "Muted")
        end
        local function setIconImage(which, value)
            local ok, err
            if which == "Minimized launcher" then
                ok, err = owner:SetRestoreImage(value)
            elseif which == "Header brand" then
                ok, err = owner:SetBrandImage(value)
            else
                for _, section in ipairs(owner.Tabs) do
                    if section.Title == which then
                        ok, err = section:SetIconImage(value)
                        break
                    end
                end
            end
            if not ok then
                state.Text = err or "Invalid icon target or Roblox asset ID."
                ui:bind(state, "TextColor3", "Danger")
                notify(state.Text)
                return false
            end
            configured[which] = (value ~= nil and value ~= "") and tostring(value) or nil
            if target:GetValue() == which then
                imageField:SetValue(configured[which] or "", true)
                state.Text = configured[which] and "Custom image configured" or "Default Ethereal icon"
                ui:bind(state, "TextColor3", "Success")
            end
            notify(which .. (configured[which] and ": image configured." or ": default icon restored."))
            return true
        end
        tab.IconTarget = target
        tab.IconTargets = iconTargets
        tab.SelectIconTarget = function(_, which)
            if not table.find(iconTargets, which) then
                return false
            end
            showChoice(which)
            return true
        end
        tab.ApplyIconImage = function(_, which, value)
            return setIconImage(which or target:GetValue(), value ~= nil and value or imageField:GetValue())
        end
        tab.ResetIconImage = function(_, which)
            return setIconImage(which or target:GetValue(), nil)
        end
        tab.LauncherInput = imageField
        tab.LauncherStatus = state
        tab.ApplyLauncherImage = function(_, value)
            return tab:ApplyIconImage("Minimized launcher", value)
        end
        tab.ResetLauncherImage = function(_)
            return tab:ResetIconImage("Minimized launcher")
        end
        ui:Button(actions, {
            Text = "Apply image",
            Variant = "primary",
            Width = 110,
            Size = "sm",
            OnClick = function()
                tab:ApplyIconImage()
            end,
        })
        ui:Button(actions, {
            Text = "Reset",
            Variant = "outline",
            Width = 68,
            Size = "sm",
            OnClick = function()
                tab:ResetIconImage()
            end,
        })
        local palette = ui:Card(r, {
            Title = "Developer palette",
            Description = "Preview semantic colors, then apply to this UI session.",
        })
        tab.PaletteCard = palette.Root
        tab.PaletteInfo = infoLine(
            palette.Body,
            "Semantic palette",
            "Developer overrides are configured via UI.new({Palette={Primary='#8b5cf6'}}). Changing a role updates existing windows, charts and overlays; Reset returns to exact Ethereal Dark."
        )
        local roles = {}
        for key in pairs(ui:GetDefaultPalette()) do
            table.insert(roles, key)
        end
        table.sort(roles)
        local role = "Primary"
        local picker, roleInput
        local colorStatus
        local function currentRole(value)
            if not table.find(roles, value) then
                return false
            end
            role = value
            if roleInput then
                roleInput:SetValue(role)
            end
            if picker then
                picker:SetValue(ui:GetPalette()[role], true)
            end
            if colorStatus then
                colorStatus.Text = role .. " · #" .. ui:GetPalette()[role]:ToHex()
            end
            return true
        end
        roleInput = ui:Combobox(
            palette.Body,
            { TriggerText = "Choose a semantic role", Options = roles, Value = role, OnChanged = currentRole }
        )
        picker = ui:ColorPicker(palette.Body, {
            Value = ui:GetPalette()[role],
            OnChanged = function(value)
                if colorStatus then
                    colorStatus.Text = role .. " · #" .. value:ToHex() .. " (preview)"
                end
            end,
        })
        colorStatus = ui:text(palette.Body, role .. " · #" .. ui:GetPalette()[role]:ToHex(), {
            Name = "PaletteStatus",
            Size = UDim2.new(1, 0, 0, 18),
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local paletteActions = row(palette.Body, 32, 8)
        local function applyPalette()
            local ok, err = ui:SetPalette({ [role] = picker:GetValue() })
            if not ok then
                colorStatus.Text = err or "Invalid palette value"
                notify(colorStatus.Text)
                return false
            end
            currentRole(role)
            notify(role .. " palette applied for this UI session.")
            return true
        end
        local function resetPalette()
            local ok, err = ui:ResetPalette()
            if not ok then
                colorStatus.Text = err or "Unable to reset palette"
                return false
            end
            currentRole(role)
            notify("Exact Ethereal Dark palette restored.")
            return true
        end
        local applyButton = ui:Button(
            paletteActions,
            { Text = "Apply color", Variant = "primary", Width = 108, Size = "sm", OnClick = applyPalette }
        )
        local resetButton = ui:Button(
            paletteActions,
            { Text = "Reset dark", Variant = "outline", Width = 95, Size = "sm", OnClick = resetPalette }
        )
        tab.PaletteEditor = {
            Role = roleInput,
            Color = picker,
            Status = colorStatus,
            Apply = applyButton,
            Reset = resetButton,
            SelectRole = currentRole,
        }
        ui:ObservePaletteChanged(palette.Root, function(_, changed)
            if table.find(changed, role) then
                currentRole(role)
            end
        end)
        local motionCard = ui:Card(r, {
            Title = "Window motion",
            Description = "Configure each window action and preview the actual animation.",
        })
        tab.MotionCard = motionCard.Root
        local actionName = "Open"
        local actionField, styleField, easingField, easeDirectionField, slideDirectionField, durationField, distanceField, motionStatus
        local actions = { "Open", "Close", "Minimize", "Restore", "Maximize", "Unmaximize" }
        local function selectMotionAction(name)
            if not table.find(actions, name) then
                return false
            end
            actionName = name
            if actionField then
                actionField:SetValue(name)
            end
            local definition = owner:GetMotionConfig()[name]
            if styleField then
                styleField:SetValue(definition.Style)
            end
            if easingField then
                easingField:SetValue(definition.EasingStyle)
            end
            if easeDirectionField then
                easeDirectionField:SetValue(definition.EasingDirection, true)
            end
            if slideDirectionField then
                slideDirectionField:SetValue(definition.Direction, true)
            end
            if durationField then
                durationField:SetValue(definition.Duration, true)
            end
            if distanceField then
                distanceField:SetValue(definition.Distance, true)
            end
            if motionStatus then
                motionStatus.Text = name
                    .. " · "
                    .. definition.Style
                    .. " · "
                    .. string.format("%.2f", definition.Duration)
                    .. "s"
            end
            return true
        end
        actionField = ui:Select(
            motionCard.Body,
            { TriggerText = "Action", Options = actions, Value = actionName, OnChanged = selectMotionAction }
        )
        ui:text(
            motionCard.Body,
            "Preset and easing",
            { Size = UDim2.new(1, 0, 0, 18), TextSize = 12, Font = "SemiBold" },
            "Text"
        )
        styleField = ui:Select(
            motionCard.Body,
            { TriggerText = "Motion preset", Options = { "Slide", "Outline", "Instant" }, Value = "Slide" }
        )
        easingField = ui:Select(motionCard.Body, {
            TriggerText = "Easing",
            Options = { "Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Exponential", "Circular" },
            Value = "Cubic",
        })
        easeDirectionField =
            ui:SegmentedControl(motionCard.Body, { Options = { "In", "Out", "InOut" }, Value = "Out" })
        ui:text(
            motionCard.Body,
            "Slide direction",
            { Size = UDim2.new(1, 0, 0, 18), TextSize = 12, Font = "SemiBold" },
            "Text"
        )
        slideDirectionField = ui:SegmentedControl(
            motionCard.Body,
            { Options = { "Up", "Down", "Left", "Right" }, Value = "Up" }
        )
        durationField = ui:Slider(
            motionCard.Body,
            { Title = "Duration (0 = off)", Min = 0, Max = 1.2, Step = 0.01, Value = 0.30, Suffix = "s" }
        )
        distanceField = ui:Slider(
            motionCard.Body,
            { Title = "Slide distance", Min = 0, Max = 160, Step = 1, Value = 56, Suffix = "px" }
        )
        motionStatus = ui:text(motionCard.Body, "", {
            Name = "MotionConfigStatus",
            Size = UDim2.new(1, 0, 0, 24),
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, "Muted")
        local motionActions = row(motionCard.Body, 32, 8)
        local function applyMotion()
            local preset = styleField:GetValue()
            local ok, err = owner:SetMotionConfig({
                [actionName] = {
                    Style = preset,
                    Duration = preset == "Instant" and 0 or durationField:GetValue(),
                    EasingStyle = easingField:GetValue(),
                    EasingDirection = easeDirectionField:GetValue(),
                    Direction = slideDirectionField:GetValue(),
                    Distance = distanceField:GetValue(),
                },
            })
            if not ok then
                motionStatus.Text = err or "Invalid motion configuration"
                notify(motionStatus.Text)
                return false
            end
            selectMotionAction(actionName)
            notify(actionName .. " motion applied to this window.")
            return true
        end
        local function resetMotion()
            local ok, err = owner:ResetMotionConfig()
            if ok == false then
                motionStatus.Text = err or "Unable to reset motion"
                return false
            end
            selectMotionAction(actionName)
            notify("Default window motion restored.")
            return true
        end
        local motionApply = ui:Button(
            motionActions,
            { Text = "Apply", Variant = "primary", Width = 82, Size = "sm", OnClick = applyMotion }
        )
        local motionReset = ui:Button(
            motionActions,
            { Text = "Reset motion", Variant = "outline", Width = 105, Size = "sm", OnClick = resetMotion }
        )
        local motionPreview = ui:Button(motionCard.Body, {
            Text = "Preview transitions",
            Icon = "arrow-right",
            Variant = "secondary",
            OnClick = function()
                openMotionPreview(tab)
            end,
        })
        tab.MotionEditor = {
            Action = actionField,
            Style = styleField,
            Easing = easingField,
            EasingDirection = easeDirectionField,
            Direction = slideDirectionField,
            Duration = durationField,
            Distance = distanceField,
            Status = motionStatus,
            Apply = motionApply,
            Reset = motionReset,
            Preview = motionPreview,
            SelectAction = selectMotionAction,
        }
        function tab:OpenAnimationPreview()
            return openMotionPreview(self)
        end
        selectMotionAction(actionName)
        local styles = ui:Card(
            tab.Content,
            { Title = "Button variants", Description = "Explore actions with distinct visual emphasis." }
        )
        styles.Root.Name = "ButtonVariantsCard"
        styles.Root.AutomaticSize = Enum.AutomaticSize.None
        styles.Body.Name = "ButtonVariantsBody"
        styles.Body.AutomaticSize = Enum.AutomaticSize.None
        local grid = ui:frame(
            styles.Body,
            { Name = "ButtonPreviewGrid", Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1 }
        )
        tab.ButtonVariantsCard = styles.Root
        tab.ButtonVariantsGrid = grid
        tab.ButtonVariantsBody = styles.Body
        tab.ButtonVariantsHeader = styles.Header
        tab.StyleButtons = {}
        local function applied(label)
            notify(label)
        end
        local examples = {
            {
                Text = "Create draft",
                Icon = "plus",
                Variant = "primary",
                Action = function()
                    local view = navigateFrom(tab, "Overview")
                    if view and view.OpenNewReport then
                        view:OpenNewReport()
                    end
                end,
            },
            {
                Text = "Refresh",
                Icon = "refresh",
                Variant = "secondary",
                Action = function()
                    tab.RefreshCount = (tab.RefreshCount or 0) + 1
                    applied("Local preview refreshed · " .. tab.RefreshCount)
                end,
            },
            {
                Text = "Export",
                Icon = "download",
                Variant = "outline",
                Action = function()
                    showDialog({
                        Title = "Sample CSV",
                        Description = "Metric,Value\nRevenue,128430\nSubscribers,4892\n\nLocal example only.",
                    })
                end,
            },
            {
                Text = "Details",
                Icon = "more",
                Variant = "ghost",
                Action = function()
                    showDialog({
                        Title = "Component details",
                        Description = "Native Roblox button sample. The visual emphasis does not change its callback behavior.",
                    })
                end,
            },
            {
                Text = "Archive",
                Icon = "close",
                Variant = "destructive",
                Action = function()
                    showDialog({
                        Title = "Archive sample?",
                        Description = "Archive this local example only. No data is removed from an account.",
                        ConfirmText = "Archive",
                        OnConfirm = function()
                            tab.SampleArchived = true
                            applied("Local example archived.")
                        end,
                    })
                end,
            },
            {
                Text = "Run review",
                Icon = "arrow-right",
                Variant = "glow",
                Action = function()
                    local view = navigateFrom(tab, "Workflows")
                    local flow = view and view.Workflow
                    if flow then
                        flow:SetStage(1)
                        flow:Inspect(1)
                        flow:SetPaused(false)
                    end
                end,
            },
        }
        for i, example in ipairs(examples) do
            -- Explicit widths disable intrinsic-width fitting; the shared layout
            -- below sets the exact cell rectangle and refreshes the icon caption.
            local b = ui:Button(grid, {
                Text = example.Text,
                Icon = example.Icon,
                Variant = example.Variant,
                Size = "sm",
                Width = 112,
                OnClick = example.Action,
            })
            b.Root.LayoutOrder = i
            tab.StyleButtons[example.Variant] = b
        end
        local inset = styles.Root:FindFirstChildOfClass("UIPadding")
        local cardLayout = styles.Root:FindFirstChildOfClass("UIListLayout")
        local function vertical(obj, height)
            if obj.Size.Y.Offset ~= height or obj.Size.Y.Scale ~= 0 then
                obj.Size = UDim2.new(1, 0, 0, height)
            end
        end
        local function layoutButtons()
            local w = math.max(1, math.floor(grid.AbsoluteSize.X))
            local n = w >= 560 and 3 or (w >= 250 and 2 or 1)
            local gap, buttonHeight = 8, 32
            local rows = math.ceil(#examples / n)
            -- No UIGridLayout: its maximum cell count is not a fixed count and
            -- fractional cells can wrap into an extra row after pixel rounding.
            -- Resolve exact integer edges and write the same height to the grid,
            -- body and enclosing card so siblings use the real card extent.
            for i, example in ipairs(examples) do
                local col = (i - 1) % n
                local lane = math.floor((i - 1) / n)
                local left = math.floor((w - gap * (n - 1)) * col / n) + gap * col
                local right = math.floor((w - gap * (n - 1)) * (col + 1) / n) + gap * col
                local b = tab.StyleButtons[example.Variant]
                local width = math.max(1, right - left)
                b.Root.Position = UDim2.fromOffset(left, lane * (buttonHeight + gap))
                if b.Root.Size.X.Scale ~= 0 or b.Root.Size.X.Offset ~= width then
                    b.Root.Size = UDim2.fromOffset(width, buttonHeight)
                    b:SetText(example.Text)
                end
            end
            local gridHeight = rows * buttonHeight + (rows - 1) * gap
            vertical(grid, gridHeight)
            vertical(styles.Body, gridHeight)
            local headerHeight = math.max(40, math.ceil(styles.Header.AbsoluteSize.Y))
            local above = cardLayout and cardLayout.Padding.Offset or 12
            local top = inset and inset.PaddingTop.Offset or 20
            local bottom = inset and inset.PaddingBottom.Offset or 20
            -- Card children are header, 1px divider and body, with two vertical gaps.
            local cardHeight = top + headerHeight + above + 1 + above + gridHeight + bottom
            vertical(styles.Root, cardHeight)
            tab.ButtonVariantLayout = {
                Width = w,
                Columns = n,
                Rows = rows,
                GridHeight = gridHeight,
                CardHeight = cardHeight,
                HeaderHeight = headerHeight,
                PaddingTop = top,
                PaddingBottom = bottom,
                Gap = above,
            }
        end
        tab.ReflowButtonVariants = layoutButtons
        layoutButtons()
        ui:connect(grid, grid:GetPropertyChangedSignal("AbsoluteSize"), layoutButtons)
        ui:connect(styles.Root, styles.Header:GetPropertyChangedSignal("AbsoluteSize"), layoutButtons)
        if inset then
            ui:connect(styles.Root, inset:GetPropertyChangedSignal("PaddingTop"), layoutButtons)
            ui:connect(styles.Root, inset:GetPropertyChangedSignal("PaddingBottom"), layoutButtons)
        end

    end,
})

win:AddTab({
    Title = "Menus & dialogs",
    PopoutEnabled = true,
    IconName = "menu",
    Icon = "▤",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        header(
            tab.Content,
            "Menus & dialogs",
            "Keyboard-accessible dropdowns, date pickers and native overlays."
        )
        local l, r = columns(tab.Content, 0.5)
        local selectors = ui:Card(
            l,
            { Title = "Pickers & menus", Description = "Select, search, and use contextual actions." }
        )
        ui:Select(selectors.Body, {
            TriggerText = "Select a workspace",
            Options = { "Design", "Development", "Operations", "Analytics" },
            TriggerWidth = 220,
        })
        ui:Dropdown(selectors.Body, {
            TriggerText = "More actions",
            TriggerWidth = 160,
            Options = {
                { Label = "Edit", Icon = "✎" },
                { Label = "Duplicate", Icon = "▣" },
                { Label = "Archive", Destructive = true },
            },
            OnSelect = function(v)
                notify("Local action: " .. tostring(v))
            end,
        })
        ui:Combobox(selectors.Body, {
            TriggerText = "Search workspaces",
            Options = { "Design", "Development", "Operations", "Analytics" },
        })
        ui:ContextMenu(selectors.Body, {
            TriggerText = "Right-click for context menu",
            Options = { "Edit", "Rename", "Archive" },
            OnSelect = function(v)
                notify("Context action: " .. tostring(v))
            end,
        })
        tab.MultiSelect, tab.MultiSelectSummary =
            multiExample(selectors.Body, "Multi-select workspace filter", { "engineering" })
        ui:CommandPalette(selectors.Body, {
            TriggerText = "Search commands",
            Options = {
                { Label = "Overview", Group = "Navigation", Shortcut = "1" },
                { Label = "Controls", Group = "Navigation", Shortcut = "2" },
                { Label = "Charts", Group = "Navigation", Shortcut = "3" },
                { Label = "Components", Group = "Navigation", Shortcut = "4" },
            },
            Shortcut = false,
            OnSelect = function(name)
                navigateFrom(tab, name)
            end,
        })
        local dates = ui:Card(r, { Title = "Calendar", Description = "Choose a date or inclusive range." })
        ui:DatePicker(dates.Body, { Value = "2027-01-01" })
        ui:DateRangePicker(dates.Body, { Value = { Start = "2027-01-01", End = "2027-01-07" } })
        ui:Calendar(dates.Body, { Value = "2027-01-01" })
        local dialogs = ui:Card(l, {
            Title = "Dialogs & notifications",
            Description = "Independent overlays with dismissal and focus states.",
        })
        tab.ConfirmationExample = ui:AlertDialog(dialogs.Body, {
            TriggerText = "Open confirmation",
            Title = "Reset sample?",
            Description = "Nothing in your account is changed.",
            OnConfirm = function()
                notify("Sample confirmation accepted.")
            end,
        })
        tab.ModalExample = ui:Modal(dialogs.Body, {
            TriggerText = "Open modal example",
            Title = "Project settings",
            Description = "Edit a local sample project; no account data is saved.",
            ConfirmText = "Save",
            Height = 240,
            Render = function(parent)
                ui:list(parent, 8, false)
                tab.ModalName = ui:Input(
                    parent,
                    { Title = "Project name", Value = tab.ModalProjectName or "Ethereal Sandbox" }
                )
            end,
            OnConfirm = function()
                tab.ModalProjectName = tab.ModalName and tab.ModalName:GetValue() or "Ethereal Sandbox"
                notify("Local project name saved.")
            end,
        })
        function tab:OpenAnimationPreview()
            return openMotionPreview(self)
        end
        tab.SettingsDrawer = ui:Drawer(dialogs.Body, {
            TriggerText = "Session settings",
            Title = "Settings",
            Render = function(p)
                ui:list(p, 12, false)
                ui:pad(p, 8)
                ui:text(
                    p,
                    "Appearance",
                    { Size = UDim2.new(1, 0, 0, 20), TextSize = 13, Font = "SemiBold" },
                    "Text"
                )
                ui:text(
                    p,
                    "Settings apply immediately and stay active for this session.",
                    { Size = UDim2.new(1, 0, 0, 34), TextSize = 12, TextWrapped = true },
                    "Muted"
                )
                local owner = tab.Window
                local drawerCompact
                drawerCompact = ui:Switch(p, {
                    Title = "Compact navigation",
                    Description = owner == win and "Collapse navigation to icon-only mode."
                        or "Independent popout window preference.",
                    Value = owner.Collapsed,
                    OnChanged = function(value)
                        localCompact(tab, value, drawerCompact)
                    end,
                })
                local drawerMotion = ui:Switch(p, {
                    Title = "Reduce motion",
                    Description = "Disable animated state transitions across this UI.",
                    Value = ui.ReducedMotion,
                    OnChanged = setReducedMotion,
                })
                if owner == win then
                    compactDrawer = drawerCompact
                    motionDrawer = drawerMotion
                end
                observeMotion(drawerMotion)
                local state = ui:text(p, "Settings are local to this Studio session.", {
                    Name = "DrawerSettingsStatus",
                    Size = UDim2.new(1, 0, 0, 34),
                    TextWrapped = true,
                    TextSize = 12,
                }, "Muted")
                local reset = ui:Button(p, {
                    Text = "Reset appearance",
                    Icon = "refresh",
                    Variant = "outline",
                    OnClick = function()
                        localCompact(tab, false, drawerCompact)
                        setReducedMotion(false)
                        state.Text = "Appearance reset."
                        notify("Appearance reset.")
                    end,
                })
                tab.DrawerSettings =
                    { Compact = drawerCompact, Motion = drawerMotion, Reset = reset, Status = state }
                ui:text(
                    p,
                    "Workspace icons",
                    { Size = UDim2.new(1, 0, 0, 20), TextSize = 13, Font = "SemiBold" },
                    "Text"
                )
                ui:text(
                    p,
                    "Set or reset the Roblox-hosted launcher, header, and section icons in Controls.",
                    { Size = UDim2.new(1, 0, 0, 34), TextSize = 12, TextWrapped = true },
                    "Muted"
                )
                ui:Button(p, {
                    Text = "Open icon settings",
                    Icon = "arrow-right",
                    Variant = "secondary",
                    OnClick = function()
                        tab.SettingsDrawer:Close()
                        navigateFrom(tab, "Controls")
                    end,
                })
                ui:text(
                    p,
                    "Window animation",
                    { Size = UDim2.new(1, 0, 0, 20), TextSize = 13, Font = "SemiBold" },
                    "Text"
                )
                ui:text(
                    p,
                    "Customize every window action or preview its actual animation. Your showcase stays open.",
                    { Size = UDim2.new(1, 0, 0, 40), TextSize = 12, TextWrapped = true },
                    "Muted"
                )
                tab.DrawerSettings.MotionConfig = ui:Button(p, {
                    Text = "Configure motion",
                    Icon = "settings",
                    Variant = "secondary",
                    OnClick = function()
                        tab.SettingsDrawer:Close()
                        local view = navigateFrom(tab, "Controls")
                        if view then
                            focusViewTarget(view, view.MotionCard)
                        end
                    end,
                })
                tab.DrawerSettings.PreviewAnimation = ui:Button(p, {
                    Text = "Preview window animation",
                    Icon = "arrow-right",
                    Variant = "secondary",
                    OnClick = function()
                        tab.SettingsDrawer:Close()
                        tab:OpenAnimationPreview()
                    end,
                })
            end,
        })
        tab.ReportInfo = infoLine(
            dialogs.Body,
            "Report options",
            "Hover briefly to inspect these local report options, or press the information icon to pin the details."
        )
        tab.AuthorInfo = infoLine(
            dialogs.Body,
            "Workspace author",
            "Alex Morgan · local sample workspace administrator. This is demonstration data."
        )
        ui:Toast(dialogs.Body, {
            TriggerText = "Show notification",
            Title = "Saved",
            Description = "Example changes saved locally.",
        })
    end,
})

-- Public OpenCode Data weekly usage snapshot; static demonstration rather than live data.
-- The upstream page is a ranked card grid plus stacked usage chart. Our native
-- treemap uses proportional area, with the same restrained data hierarchy.
local function modelUsageOptions()
    return {
        Title = "Model token usage",
        Subtitle = "OpenCode Data · Top 10 · 7 days · Dec 29, 2026",
        Height = 360,
        Unit = "tokens",
        Data = {
            {
                label = "DeepSeek V4.1 Flash",
                value = 252,
                DisplayValue = "252T tokens",
                Provider = "DeepSeek",
                Delta = "-10%",
            },
            {
                label = "Muse Ember 1.1",
                value = 15,
                DisplayValue = "15T tokens",
                Provider = "Meta",
                Delta = "-18%",
            },
            {
                label = "Hy4.1 Flash",
                value = 12,
                DisplayValue = "12T tokens",
                Provider = "Tencent",
                Delta = "New",
            },
            {
                label = "SubQ Savant 1.4",
                value = 9.3,
                DisplayValue = "9.3T tokens",
                Provider = "Subquadratic",
                Delta = "-82%",
            },
            {
                label = "DeepSeek Flash Fast",
                value = 3.6,
                DisplayValue = "3.6T tokens",
                Provider = "DeepSeek",
                Delta = "-16%",
            },
            { label = "Iceman", value = 2.8, DisplayValue = "2.8T tokens", Delta = "-29%" },
            {
                label = "MiMo V2.6 Flash",
                value = 2,
                DisplayValue = "2.0T tokens",
                Provider = "Xiaomi",
                Delta = "-31%",
            },
            {
                label = "Hy4 Flash",
                value = 2,
                DisplayValue = "2.0T tokens",
                Provider = "Tencent",
                Delta = "-81%",
            },
            {
                label = "GLM 5.3 Flash",
                value = 1.7,
                DisplayValue = "1.7T tokens",
                Provider = "Zhipu",
                Delta = "-27%",
            },
            {
                label = "Kimi K3.2 Flash",
                value = 1.4,
                DisplayValue = "1.4T tokens",
                Provider = "Moonshot",
                Delta = "New",
            },
        },
    }
end
local componentOptions
win:AddTab({
    Title = "Charts",
    PopoutEnabled = true,
    IconName = "chart",
    Icon = "◫",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        header(
            tab.Content,
            "Charts",
            "Explore one interactive chart at a time. The others mount only when selected."
        )
        local names = {
            { Label = "Area chart", Value = "AreaChart" },
            { Label = "Bar chart", Value = "BarChart" },
            { Label = "Line chart", Value = "LineChart" },
            { Label = "Donut chart", Value = "DonutChart" },
            { Label = "Radial chart", Value = "RadialChart" },
            { Label = "Heatmap", Value = "HeatmapChart" },
            { Label = "Candlestick chart", Value = "CandlestickChart" },
            { Label = "Market depth", Value = "DepthChart" },
            { Label = "Radar chart", Value = "RadarChart" },
            { Label = "Gauge", Value = "GaugeChart" },
            { Label = "Model usage treemap", Value = "TreemapChart" },
        }
        local mount, current, selected
        function tab:SelectChart(name)
            local known = false
            for _, item in ipairs(names) do
                if item.Value == name then
                    known = true
                    break
                end
            end
            if not known then
                return false
            end
            if selected == name and current then
                return true
            end
            if current then
                current:Destroy()
                current = nil
            end
            selected = name
            self.ChartSelector:SetValue(name)
            local options = componentOptions(name)
            options.Height = options.Height or 360
            self.LastChartPoint = nil
            options.OnSelect = function(record, value, label)
                local display = type(record) == "table" and record.DisplayValue
                if not display and options.HoverFormatter then
                    local ok, formatted = pcall(options.HoverFormatter, value, false)
                    if ok then
                        display = formatted
                    end
                end
                display = tostring(display or (tostring(value) .. tostring(options.Unit or "")))
                self.LastChartPoint =
                    { Chart = name, Record = record, Value = value, Label = label, DisplayValue = display }
                notify(tostring(label) .. " · " .. display .. " (local sample)")
            end
            current = ui:Create(name, mount, options)
            mount:SetAttribute("ChartType", name)
            self.ChartPreview = current
            return true
        end
        tab.ChartSelector = ui:Select(tab.Content, {
            TriggerText = "Choose chart type",
            Options = names,
            Value = "AreaChart",
            TriggerWidth = 220,
            OnChanged = function(name)
                tab:SelectChart(name)
            end,
        })
        tab.ChartSelector.Root.Name = "ChartTypeSelector"
        mount = ui:frame(tab.Content, {
            Name = "ChartPreviewMount",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        })
        tab:SelectChart("AreaChart")
    end,
})

-- Native sample illustrations, not screenshots or fetched images. These
-- appear only for the selected workflow step and use the active dark tokens.
local function artifactPreview(kind)
    return function(parent)
        local root = ui:frame(
            parent,
            { Name = "SampleArtifact", Size = UDim2.fromScale(1, 1), ClipsDescendants = true },
            "Surface"
        )
        ui:radius(root, 6)
        ui:stroke(root, "Border")
        ui:text(root, "LOCAL PREVIEW  /  " .. string.upper(kind), {
            Position = UDim2.fromOffset(8, 4),
            Size = UDim2.new(1, -16, 0, 16),
            TextSize = 9,
            Font = Enum.Font.GothamMedium,
        }, "Muted")
        if kind == "dashboard" then
            for i, v in ipairs({ { "Revenue", "$128k" }, { "Subscribers", "4.9k" } }) do
                local k = ui:frame(root, {
                    Position = UDim2.new((i - 1) * 0.5, 8 - (i - 1) * 4, 0, 24),
                    Size = UDim2.new(0.5, -10, 0, 27),
                }, "Elevated")
                ui:radius(k, 4)
                ui:text(
                    k,
                    v[1],
                    { Position = UDim2.fromOffset(5, 1), Size = UDim2.new(1, -10, 0, 10), TextSize = 8 },
                    "Muted"
                )
                ui:text(k, v[2], {
                    Position = UDim2.fromOffset(5, 11),
                    Size = UDim2.new(1, -10, 0, 15),
                    TextSize = 12,
                    Font = Enum.Font.GothamMedium,
                })
            end
            local chart = ui:frame(root, {
                Position = UDim2.fromOffset(8, 56),
                Size = UDim2.new(1, -16, 0, 36),
                ClipsDescendants = true,
            }, "Elevated")
            ui:radius(chart, 4)
            local vals = { 0.30, 0.44, 0.39, 0.56, 0.49, 0.65, 0.58, 0.80, 0.74, 0.91 }
            for i, v in ipairs(vals) do
                local b = ui:frame(chart, {
                    Position = UDim2.new((i - 1) / #vals, 3, 1 - v, -1),
                    Size = UDim2.new(1 / #vals, -6, v, -1),
                }, "Primary")
                ui:radius(b, 2)
            end
        elseif kind == "palette" then
            local roles = { "Surface", "Elevated", "Border", "Primary" }
            for i, token in ipairs(roles) do
                local swatch = ui:frame(root, {
                    Position = UDim2.new((i - 1) / 4, 8 - (i - 1) * 4, 0, 27),
                    Size = UDim2.new(0.25, -9, 0, 40),
                }, token)
                ui:radius(swatch, 4)
                ui:stroke(swatch, "Border")
                ui:text(root, token, {
                    Position = UDim2.new((i - 1) / 4, 6, 0, 72),
                    Size = UDim2.new(0.25, -8, 0, 16),
                    TextSize = 9,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Center,
                }, "Muted")
            end
        elseif kind == "table" then
            for i, v in ipairs({
                { "Account", "MRR" },
                { "Linear Orbit", "$4,200" },
                { "Northstar", "$1,920" },
            }) do
                local r = ui:frame(
                    root,
                    { Position = UDim2.fromOffset(8, 22 + (i - 1) * 22), Size = UDim2.new(1, -16, 0, 21) },
                    i == 1 and "Elevated" or "Surface"
                )
                ui:text(
                    r,
                    v[1],
                    { Position = UDim2.fromOffset(5, 0), Size = UDim2.new(0.63, -5, 1, 0), TextSize = 10 },
                    i == 1 and "Muted" or "Text"
                )
                ui:text(r, v[2], {
                    Position = UDim2.new(0.63, 0, 0, 0),
                    Size = UDim2.new(0.37, -5, 1, 0),
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Right,
                }, i == 1 and "Muted" or "Text")
            end
        else
            local doc = ui:frame(
                root,
                { Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 0, 65) },
                "Elevated"
            )
            ui:radius(doc, 4)
            for i, v in ipairs({ "Workspace: ethereal-ui", "Theme: Dark", "Review scope: native components" }) do
                ui:text(doc, v, {
                    Position = UDim2.fromOffset(7, 4 + (i - 1) * 18),
                    Size = UDim2.new(1, -14, 0, 17),
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, i == 1 and "Text" or "Muted")
            end
        end
    end
end

win:AddTab({
    Title = "Workflows",
    PopoutEnabled = true,
    IconName = "workflow",
    Icon = "◇",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        header(
            tab.Content,
            "Agent workspace",
            "Inspect a local dashboard review, its files, and each execution step."
        )
        local main, aside, shell = columns(tab.Content, 0.60, 800)
        shell.Name = "WorkflowColumns"
        tab.WorkflowColumns = shell
        tab.WorkflowMain = main
        tab.WorkflowAside = aside
        tab.WorkflowInfo = infoLine(
            main,
            "Local agent example",
            "This prompt and workflow are simulated in Roblox. Nothing is sent to a provider or external agent."
        )
        local workflow, stream, notifications, requestNumber
        requestNumber = 0
        tab.Composer = ui:PromptComposer(main, {
            Context = "main/ethereal-ui",
            Models = { "Claude", "GPT", "Gemini" },
            SelectedModel = "Claude",
            Attachments = {
                {
                    Id = "image",
                    Name = "analytics-overview.png",
                    Kind = "Image",
                    Size = "1.8 MB",
                    Progress = 1,
                },
                {
                    Id = "sheet",
                    Name = "sample-revenue.csv",
                    Kind = "Document / CSV",
                    Size = "124 KB",
                    Progress = 1,
                },
            },
            Suggestions = { "Review dashboard", "Check dark theme", "Inspect layout" },
            AutoSync = true,
            OnSubmit = function(prompt, attachments, model)
                requestNumber += 1
                local clipped = tostring(prompt):gsub("%s+", " "):sub(1, 90)
                tab.LastPrompt = prompt
                local queued = workflow:AddStage({
                    Title = "Review request " .. requestNumber,
                    Summary = "Process the locally submitted sample prompt.",
                    Detail = "Local prompt: " .. clipped,
                    Timestamp = "Just now",
                    Icon = "▤",
                    RenderPreview = artifactPreview("document"),
                    Seconds = 2.5,
                })
                if not queued then
                    notify("Sample workflow is full. Restart the showcase to queue more steps.")
                    return
                end
                workflow:SetPaused(false)
                stream:AddTrace({
                    Title = "Queued local review #" .. requestNumber,
                    Status = "Queued",
                    Duration = "0 ms",
                })
                notifications:Add({
                    Id = "prompt-" .. requestNumber,
                    Title = "Request #" .. requestNumber .. " queued locally",
                    Read = false,
                })
                notify(
                    "Local request queued with "
                        .. tostring(#attachments)
                        .. " attachment(s) · "
                        .. tostring(model)
                )
            end,
            OnAttach = function(handle, kind)
                local preset = {
                    Image = { Name = "dashboard-preview.png", Size = "480 KB" },
                    Video = { Name = "interaction-preview.mp4", Size = "2.4 MB" },
                    ["Document / CSV"] = { Name = "sample-metrics.csv", Size = "28 KB" },
                    Code = { Name = "layout-sample.luau", Size = "12 KB" },
                }
                local item = preset[kind] or { Name = "sample-asset", Size = "12 KB" }
                item.Kind = kind
                item.Progress = 1
                local id = handle:AddAttachment(item)
                if id then
                    tab.LastAttachmentId = id
                    notify("Sample attachment added: " .. item.Name)
                else
                    notify("Sample attachment could not be added.")
                end
            end,
        })
        stream = ui:CommandSearchStream(main, {
            QueryCount = 3,
            Latency = 18,
            Results = {
                {
                    Title = "Design-system tokens",
                    Category = "Documentation",
                    Source = "Tokens",
                    Detail = "Find dark palette and border roles",
                },
                {
                    Title = "Accessible inputs",
                    Category = "Components",
                    Source = "UI",
                    Detail = "Review keyboard focus, labels, and interaction states",
                },
                {
                    Title = "Metrics dashboard",
                    Category = "Templates",
                    Source = "Examples",
                    Detail = "Inspect layout, charts, and sample account table",
                },
            },
            Trace = {
                { Title = "Read component registry", Status = "Complete", Duration = "8 ms" },
                { Title = "Filter matching widgets", Status = "Complete", Duration = "10 ms" },
            },
            OnSelect = function(record)
                showDialog({
                    Title = tostring(record.Title or record.Label or "Local result"),
                    Description = tostring(record.Detail or "") .. "\n\nSource: " .. tostring(
                        record.Source or "Local sample"
                    ),
                    Height = 220,
                })
            end,
            OnSource = function(source, record)
                showDialog({
                    Title = tostring(source or "Local source"),
                    Description = tostring(record.Detail or "Preview of an example source.")
                        .. "\n\nThis is sample data, not a live website.",
                })
            end,
            OnSearch = function(query, handle)
                handle:AddTrace({
                    Title = "Local search: " .. tostring(query):sub(1, 40),
                    Status = "Complete",
                })
                notify("Local search updated.")
            end,
        })
        tab.SearchStream = stream
        ui:text(aside, "Active step indicator", {
            Name = "WorkflowIndicatorLabel",
            Size = UDim2.new(1, 0, 0, 18),
            TextSize = 12,
            Font = "SemiBold",
        }, "Text")
        tab.WorkflowIndicator = ui:SegmentedControl(aside, {
            Options = { "Dot", "Spinner" },
            Value = "Dot",
            OnChanged = function(mode)
                if workflow then
                    workflow:SetActiveIndicator(mode)
                end
            end,
        })
        tab.WorkflowIndicator.Root.Name = "WorkflowIndicatorSelector"
        workflow = ui:AgentProgress(aside, {
            Simulate = true,
            ActiveIndicator = "Dot",
            OnActiveIndicatorChanged = function(mode)
                tab.WorkflowIndicator:SetValue(mode, true)
            end,
            Stages = {
                {
                    Title = "Read workspace configuration",
                    Summary = "Review project settings and the component registry.",
                    Detail = "Verify the sample input schema, expected viewport, and available component factories.",
                    Duration = "140 ms",
                    Timestamp = "Step 1 of 5",
                    Icon = "▤",
                    RenderPreview = artifactPreview("document"),
                    Seconds = 2.4,
                },
                {
                    Title = "Apply semantic tokens",
                    Summary = "Compare dark surfaces, borders and text contrast.",
                    Detail = "Check the palette roles and confirm foreground/background separation remains legible.",
                    Duration = "320 ms",
                    Timestamp = "Step 2 of 5",
                    Icon = "◈",
                    RenderPreview = artifactPreview("palette"),
                    Seconds = 2.8,
                },
                {
                    Title = "Build native components",
                    Summary = "Construct a responsive revenue overview.",
                    Detail = "Mount native metrics, controls, and chart preview; verify the full-width gutter.",
                    Duration = "610 ms",
                    Timestamp = "Step 3 of 5",
                    Icon = "▧",
                    RenderPreview = artifactPreview("dashboard"),
                    Seconds = 3.5,
                },
                {
                    Title = "Validate sample statistics",
                    Summary = "Inspect sample metrics and numeric alignment.",
                    Detail = "Cross-check mock revenue totals, numeric table columns and quota labels.",
                    Timestamp = "Step 4 of 5",
                    Icon = "▦",
                    RenderPreview = artifactPreview("table"),
                    Seconds = 3.2,
                },
                {
                    Title = "Review visual output",
                    Summary = "Prepare the illustrative dashboard review.",
                    Detail = "Inspect the local preview and summarize sample checks. No live account is connected.",
                    Timestamp = "Step 5 of 5",
                    Icon = "✓",
                    RenderPreview = artifactPreview("dashboard"),
                    Seconds = 3,
                },
            },
            Stage = 1,
            OnPause = function(paused)
                notify(paused and "Local workflow paused." or "Local workflow resumed.")
            end,
            OnComplete = function()
                if notifications then
                    notifications:Add({
                        Id = "complete-" .. tostring(os.clock()),
                        Title = "Local dashboard review complete",
                        Read = false,
                    })
                end
            end,
        })
        tab.Workflow = workflow
        tab.TokenUsage = ui:TokenUsage(aside, {
            Segments = {
                { Label = "System & tools", Value = 420000 },
                { Label = "Workspace", Value = 240000 },
                { Label = "Output", Value = 160000 },
            },
            Limit = 1000000,
            PlanName = "Enterprise",
            PlanStatus = "Active",
            OnInspectSegment = function(v)
                showDialog({
                    Title = v.Label .. " token breakdown",
                    Description = tostring(v.Value)
                        .. " tokens in this local sample. No live account usage is connected.",
                })
            end,
            OnCompact = function(value)
                notify(value and "Local context compacted view." or "Full context view.")
            end,
            Quotas = {
                { Label = "5-hour burst", Usage = 0.38, Reset = "2 hr 46 min" },
                { Label = "Weekly usage", Usage = 0.64, Reset = "Tue 2 pm" },
            },
        })
        tab.Board = ui:KanbanBoard(main, {
            Columns = { "To do", "Active", "Done" },
            Items = {
                {
                    Id = "a",
                    Code = "UI-101",
                    Title = "Review UI",
                    Column = "To do",
                    Priority = "High",
                    Category = "Design",
                },
                {
                    Id = "b",
                    Code = "UI-102",
                    Title = "Build widgets",
                    Column = "Active",
                    Priority = "Medium",
                    Category = "Engineering",
                },
                {
                    Id = "c",
                    Code = "UI-103",
                    Title = "Load reference",
                    Column = "Done",
                    Priority = "Low",
                    Category = "Research",
                },
            },
            OnMove = function(id, column)
                notify("Task moved to " .. column)
            end,
            OnAdd = function(item)
                notify("Added local task: " .. item.Title)
            end,
            OnRemove = function(id)
                notify("Local task removed.")
            end,
        })
        notifications = ui:NotificationCenter(aside, {
            Items = { { Id = "one", Title = "Sample workspace review initialized", Read = false } },
            OnRead = function(id, read)
                notify(read and "Notification marked read." or "Notification marked unread.")
            end,
            OnDismiss = function()
                notify("Local notification dismissed.")
            end,
        })
        tab.Notifications = notifications
    end,
})

-- Documented, realistic examples rather than constructing blank defaults.
-- Options are returned fresh on every visit. All data and callbacks are local.
local demoAliases = {
    InfoButton = "InfoTip",
    Dialog = "Modal",
    ContextMenuBox = "ContextMenu",
    DropdownMenu = "Dropdown",
    FileDropzone = "FileUpload",
    ToastCard = "Toast",
    OtpInput = "OTPInput",
    DateCalendar = "Calendar",
    Sheet = "Drawer",
    AreaStatisticChart = "AreaChart",
    BarStatisticChart = "BarChart",
    LineStatisticChart = "LineChart",
    DonutStatisticChart = "DonutChart",
    RadialStatisticChart = "RadialChart",
    HeatmapStatisticChart = "HeatmapChart",
    SidebarShell = "Sidebar",
    MultiMetricGrid = "MetricGrid",
    EnterpriseDataTable = "DataTable",
    AdvancedFilterBar = "FilterBar",
    UserProfileFormBlock = "ProfileForm",
    TeamRbacTableBlock = "TeamMembers",
    SecurityPasswordFormBlock = "SecuritySettings",
    BillingPlanCardBlock = "BillingCard",
    AiChatThread = "AIChatThread",
    ExecutiveAnalyticsTemplate = "AnalyticsDashboard",
    ControlTowerTemplate = "CustomerDirectory",
    WorkspaceSettingsTemplate = "WorkspaceSettings",
    AiAgentWorkspaceTemplate = "AIAgentCommandCenter",
    FintechTradingDeskTemplate = "FintechTradingDesk",
    CrmPipelineTemplate = "CRMDealPipeline",
}
componentOptions = function(requested)
    local name = demoAliases[requested] or requested
    local function changed(value)
        local detail = type(value) == "table" and "selection updated"
            or (value == nil and "activated" or tostring(value))
        notify(name .. ": " .. detail)
    end
    -- Allocate only the selected example; all nested sample data remains fresh.
    if name == "Button" then
        return { Text = "Create report", Variant = "primary", OnClick = changed }
    elseif name == "IconButton" then
        return { Icon = "+", Variant = "outline", OnClick = changed }
    elseif name == "CloseButton" then
        return { OnClick = changed }
    elseif name == "ButtonGroup" then
        return { Options = { "Day", "Week", "Month" }, OnClick = changed }
    elseif name == "Input" then
        return { Title = "Workspace name", Value = "Ethereal", Placeholder = "Enter a name" }
    elseif name == "Textarea" then
        return { Title = "Notes", Value = "Review the quarterly analytics dashboard." }
    elseif name == "PasswordInput" then
        return { Title = "Demo passphrase", Value = "ExampleOnly" }
    elseif name == "OTPInput" then
        return {
            Title = "Verification demo",
            Value = "012345",
            Length = 6,
            OnComplete = function()
                notify("Local verification example complete.")
            end,
        }
    elseif name == "NumberInput" then
        return {
            Title = "Sample transfer amount",
            Currency = "USD",
            Currencies = { "USD", "EUR", "SGD" },
            Presets = { 5000, 25000, 100000, 250000 },
            Min = 0,
            Max = 250000,
            Step = 500,
            Value = 25000,
            OnChanged = changed,
        }
    elseif name == "Checkbox" then
        return { Title = "Include archived projects", Value = true }
    elseif name == "Switch" then
        return {
            Title = "Weekly summary",
            Description = "Receive a local example notification.",
            Value = true,
        }
    elseif name == "Keybind" then
        return {
            Title = "Local shortcut",
            OnActivated = function(key)
                notify("Local keybind activated: " .. tostring(key))
            end,
        }
    elseif name == "Slider" then
        return { Title = "Opacity", Min = 0, Max = 100, Value = 65, Suffix = "%" }
    elseif name == "Rating" then
        return { Value = 4 }
    elseif name == "TagInput" then
        return { Value = { "Design", "Analytics" }, OnChanged = changed }
    elseif name == "RadioGroup" then
        local choices = {
            { Label = "Design", Value = "design", Description = "Design system and components" },
            { Label = "Development", Value = "dev", Description = "Code and integrations" },
            { Label = "Analytics", Value = "analytics", Description = "Reports and insights" },
        }
        return { Title = "Access level", Options = choices, Value = "dev" }
    elseif name == "SegmentedControl" then
        return { Options = { "7 days", "30 days", "90 days" }, Value = "30 days" }
    elseif name == "FormField" then
        return {
            Title = "Email label",
            Required = true,
            Description = "Sample input slot",
            Height = 42,
            Error = "Example validation message",
        }
    elseif name == "ColorPicker" then
        return { Value = "#3b82f6" }
    elseif name == "Badge" then
        return { Text = "Operational", Variant = "emerald", Dot = true }
    elseif name == "Kbd" then
        return { Text = "Ctrl K" }
    elseif name == "Avatar" then
        return { Name = "Alex Morgan", Status = "online", Size = 48 }
    elseif name == "Chip" then
        return { Text = "Analytics", Active = true, OnChange = changed, OnRemove = changed }
    elseif name == "Alert" then
        return {
            Title = "Changes saved",
            Description = "The local workspace was updated.",
            Variant = "success",
            Dismissible = true,
        }
    elseif name == "Announcement" then
        return {
            Title = "New analytics",
            Description = "Explore the redesigned report.",
            Action = "Inspect",
            OnAction = changed,
        }
    elseif name == "Card" then
        return {
            Eyebrow = "WORKSPACE",
            Title = "Your reports",
            Description = "Recent analytics and insights.",
            Content = "A compact dark surface with header and body.",
            Footer = "Updated just now",
            Action = "View",
            OnAction = changed,
        }
    elseif name == "Breadcrumb" then
        return { Items = { "Workspace", "Reports", "Overview" }, OnChange = changed }
    elseif name == "CopyButton" then
        return { Text = "demo-report-2027", Label = "Select code" }
    elseif name == "Divider" then
        return { Thickness = 1 }
    elseif name == "Carousel" then
        local items = {
            { Title = "Overview", Label = "Overview", Content = "All systems are operational." },
            { Title = "Activity", Label = "Activity", Content = "Recent workspace updates." },
            { Title = "Settings", Label = "Settings", Content = "Manage your preferences." },
        }
        return { Items = items, OnChange = changed }
    elseif name == "Accordion" then
        local items = {
            { Title = "Overview", Label = "Overview", Content = "All systems are operational." },
            { Title = "Activity", Label = "Activity", Content = "Recent workspace updates." },
            { Title = "Settings", Label = "Settings", Content = "Manage your preferences." },
        }
        return { Items = items, DefaultIndex = 1, OnChange = changed }
    elseif name == "Collapsible" then
        return {
            Title = "Advanced preferences",
            Open = true,
            Content = "The content is mounted on demand.",
            OnChange = changed,
        }
    elseif name == "AspectRatio" then
        return { Ratio = 16 / 9, Content = "16:9 preview" }
    elseif name == "Pagination" then
        return { Pages = 12, Page = 3, OnChange = changed }
    elseif name == "Progress" then
        return { Value = 67, Max = 100 }
    elseif name == "Skeleton" then
        return { Lines = 4 }
    elseif name == "Spinner" then
        return { Animate = true }
    elseif name == "Table" then
        local records = {
            { Id = "1", Name = "Linear Orbit", Status = "Active", Amount = 4200 },
            { Id = "2", Name = "Northstar", Status = "Trialing", Amount = 2850 },
            { Id = "3", Name = "Studio Collective", Status = "Past Due", Amount = 1260 },
        }
        local columns = {
            { Key = "Name", Label = "Account" },
            { Key = "Status", Label = "Status" },
            { Key = "Amount", Label = "MRR", Align = "right" },
        }
        return { Columns = columns, Rows = records, Sortable = true, RowHeight = 32 }
    elseif name == "Tabs" then
        local items = {
            { Title = "Overview", Label = "Overview", Content = "All systems are operational." },
            { Title = "Activity", Label = "Activity", Content = "Recent workspace updates." },
            { Title = "Settings", Label = "Settings", Content = "Manage your preferences." },
        }
        return { Items = items, Variant = "underline", OnChange = changed }
    elseif name == "Stepper" then
        local items = {
            { Title = "Overview", Label = "Overview", Content = "All systems are operational." },
            { Title = "Activity", Label = "Activity", Content = "Recent workspace updates." },
            { Title = "Settings", Label = "Settings", Content = "Manage your preferences." },
        }
        return { Items = items, DefaultIndex = 2, OnChange = changed }
    elseif name == "Tooltip" then
        return { Label = "Hover or activate", Text = "Open the detailed workspace report." }
    elseif name == "InfoTip" then
        return {
            Title = "Context budget",
            Description = "Hover briefly for the compact preview, or press the circled icon to pin the details.",
            Width = 260,
            Height = 120,
            IconSize = 24,
        }
    elseif name == "Timeline" then
        return {
            Items = {
                { Title = "Report generated", Description = "09:21 · Analytics" },
                { Title = "Review complete", Description = "10:14 · Workspace" },
            },
        }
    elseif name == "EmptyState" then
        return {
            Title = "No reports yet",
            Description = "Create your first local example.",
            Action = "Create",
            OnAction = changed,
        }
    elseif name == "DescriptionList" then
        return {
            Items = {
                { Term = "Plan", Value = "Enterprise" },
                { Term = "Region", Value = "Asia Pacific" },
                { Term = "Status", Value = "Active" },
            },
        }
    elseif name == "Select" then
        local choices = {
            { Label = "Design", Value = "design", Description = "Design system and components" },
            { Label = "Development", Value = "dev", Description = "Code and integrations" },
            { Label = "Analytics", Value = "analytics", Description = "Reports and insights" },
        }
        return { TriggerText = "Choose workspace", Options = choices, Value = "dev", OnChanged = changed }
    elseif name == "MultiSelect" then
        local choices = {
            { Label = "Design", Value = "design", Description = "Design system and components" },
            { Label = "Development", Value = "dev", Description = "Code and integrations" },
            { Label = "Analytics", Value = "analytics", Description = "Reports and insights" },
        }
        return {
            Title = "Report labels",
            TriggerText = "Choose report labels",
            Options = choices,
            Value = { "design", "analytics" },
            MaxSelected = 3,
            Searchable = true,
            OnChanged = function(values)
                notify(tostring(#values) .. " report labels selected.")
            end,
        }
    elseif name == "Dropdown" then
        return {
            TriggerText = "Report actions",
            Options = {
                { Label = "Edit", Value = "Edit" },
                { Label = "Duplicate", Value = "Duplicate" },
                { Label = "Archive", Value = "Archive" },
            },
            OnSelect = changed,
        }
    elseif name == "ContextMenu" then
        return {
            TriggerText = "Right-click for actions",
            Options = { "Edit", "Rename", "Delete" },
            OnSelect = changed,
        }
    elseif name == "Combobox" then
        local choices = {
            { Label = "Design", Value = "design", Description = "Design system and components" },
            { Label = "Development", Value = "dev", Description = "Code and integrations" },
            { Label = "Analytics", Value = "analytics", Description = "Reports and insights" },
        }
        return { TriggerText = "Search workspaces", Options = choices, OnChanged = changed }
    elseif name == "CommandPalette" then
        local choices = {
            { Label = "Design", Value = "design", Description = "Design system and components" },
            { Label = "Development", Value = "dev", Description = "Code and integrations" },
            { Label = "Analytics", Value = "analytics", Description = "Reports and insights" },
        }
        return { TriggerText = "Open command search", Options = choices, Shortcut = false, OnSelect = changed }
    elseif name == "Calendar" then
        return { Value = "2027-01-12", OnChanged = changed }
    elseif name == "DatePicker" then
        return { Value = "2027-01-12", OnChanged = changed }
    elseif name == "DateRangePicker" then
        return { Value = { Start = "2027-01-10", End = "2027-01-17" }, OnChanged = changed }
    elseif name == "Popover" then
        return {
            TriggerText = "Open report settings",
            Title = "Display settings",
            Description = "Choose how your report is displayed.",
        }
    elseif name == "HoverCard" then
        return {
            TriggerText = "Hover for author",
            Title = "Alex Morgan",
            Description = "Workspace administrator.",
        }
    elseif name == "Modal" then
        return {
            TriggerText = "Open report details",
            Title = "Report details",
            Description = "A native modal with simulated report content.",
            ConfirmText = "Done",
            OnConfirm = changed,
        }
    elseif name == "AlertDialog" then
        return {
            TriggerText = "Reset sample",
            Title = "Reset this local sample?",
            Description = "This action only resets this demonstration.",
            ConfirmText = "Reset",
            Destructive = true,
            OnConfirm = changed,
        }
    elseif name == "Drawer" then
        local items = {
            { Title = "Overview", Label = "Overview", Content = "All systems are operational." },
            { Title = "Activity", Label = "Activity", Content = "Recent workspace updates." },
            { Title = "Settings", Label = "Settings", Content = "Manage your preferences." },
        }
        return {
            TriggerText = "Open activity drawer",
            Title = "Recent activity",
            Description = "This local sample contains no account data.",
            Render = function(parent)
                ui:list(parent, 12, false)
                ui:Timeline(parent, { Items = items })
                ui:Switch(
                    parent,
                    { Title = "Reduce motion", Value = ui.ReducedMotion, OnChanged = setReducedMotion }
                )
            end,
        }
    elseif name == "FileUpload" then
        return {
            TriggerText = "Select example asset",
            OnRequest = function(h)
                h:SetFile({ Name = "sample-report.csv", Size = 2048 })
                h:SetProgress(1)
            end,
        }
    elseif name == "Toast" then
        return {
            TriggerText = "Show toast",
            Title = "Workspace saved",
            Description = "Your local sample was saved.",
        }
    elseif name == "StatCard" then
        return {
            Title = "Monthly revenue",
            Value = "$128,430",
            Trend = "+14.2%",
            Description = "Compared to last month",
            Sparkline = { 9, 15, 20, 18, 30, 38 },
        }
    elseif name == "MetricGrid" then
        return {
            Items = {
                { Title = "Revenue", Value = "$128,430", Trend = "+14.2%" },
                { Title = "Subscribers", Value = "4,892", Trend = "+8.4%" },
                { Title = "Retention", Value = "118.6%", Trend = "+2.1%" },
                { Title = "Churn", Value = "1.24%", Trend = "-0.4%" },
            },
        }
    elseif name == "DataTable" then
        local records = {
            { Id = "1", Name = "Linear Orbit", Status = "Active", Amount = 4200 },
            { Id = "2", Name = "Northstar", Status = "Trialing", Amount = 2850 },
            { Id = "3", Name = "Studio Collective", Status = "Past Due", Amount = 1260 },
        }
        local columns = {
            { Key = "Name", Label = "Account" },
            { Key = "Status", Label = "Status" },
            { Key = "Amount", Label = "MRR", Align = "right" },
        }
        return {
            Title = "Account directory",
            Columns = columns,
            Rows = records,
            PageSize = 2,
            OnExport = function(rows)
                notify(tostring(#rows) .. " sample account rows prepared.")
            end,
        }
    elseif name == "FilterBar" then
        return { Items = { "Active", "Trialing", "Past Due" }, OnChange = changed }
    elseif name == "ProfileForm" then
        return {
            Values = { Name = "Alex Morgan", Timezone = "Asia/Singapore", Bio = "Workspace administrator" },
            OnSave = changed,
        }
    elseif name == "TeamMembers" then
        return {
            Items = { { Name = "Alex Morgan", Role = "Admin" }, { Name = "Robin Lee", Role = "Editor" } },
            OnRole = changed,
        }
    elseif name == "SecuritySettings" then
        return { Enabled = true, Sessions = { "Current session", "Example device" }, OnToggle = changed }
    elseif name == "BillingCard" then
        return { Plan = "Enterprise", Detail = "Annual billing · local example", OnManage = changed }
    elseif name == "LoginForm" then
        return { OnContinue = changed }
    elseif name == "Sidebar" then
        return {
            Items = {
                { Id = "reports", Label = "Reports", Count = 3 },
                { Id = "settings", Label = "Settings" },
            },
            Account = { Name = "Alex Morgan", Role = "Admin", Active = true },
            OnSelect = changed,
            OnAccount = function()
                showDialog({ Title = "Alex Morgan", Description = "Local sample workspace administrator." })
            end,
        }
    elseif name == "HeaderNavbar" then
        return {
            Breadcrumbs = { "Workspace", "Overview" },
            OnSearch = changed,
            OnNotifications = changed,
            OnProfile = changed,
        }
    elseif name == "PromptComposer" then
        return {
            Context = "main/ethereal-ui",
            Models = { "Claude", "GPT", "Gemini" },
            SelectedModel = "Claude",
            Suggestions = { "Write report", "Inspect data" },
            Attachments = { { Name = "example.csv", Kind = "Document", Size = "12 KB", Progress = 1 } },
            OnSubmit = changed,
        }
    elseif name == "AgentProgress" then
        return {
            Simulate = true,
            Stages = {
                {
                    Title = "Read workspace",
                    Summary = "Inspect local sample settings.",
                    Detail = "Read mock configuration and input data.",
                    Duration = "120 ms",
                    Icon = "▤",
                    RenderPreview = artifactPreview("document"),
                },
                {
                    Title = "Build chart",
                    Summary = "Create responsive chart preview.",
                    Detail = "Verify native sample visualization.",
                    Duration = "300 ms",
                    Icon = "▧",
                    RenderPreview = artifactPreview("dashboard"),
                },
                {
                    Title = "Review data",
                    Summary = "Confirm values and labels.",
                    Detail = "Cross-check sample numeric rows.",
                    Icon = "✓",
                    RenderPreview = artifactPreview("table"),
                },
            },
            Stage = 1,
        }
    elseif name == "TokenUsage" then
        return {
            Segments = {
                { Label = "System", Value = 320000 },
                { Label = "Workspace", Value = 240000 },
                { Label = "Output", Value = 120000 },
            },
            Limit = 1000000,
            PlanName = "Enterprise",
            OnInspectSegment = function(v)
                notify(v.Label .. ": " .. tostring(v.Value) .. " sample tokens.")
            end,
            OnCompact = function(v)
                notify(v and "Compacted local view." or "Full local view.")
            end,
            Quotas = {
                { Label = "Daily limit", Usage = 0.38, Reset = "2h" },
                { Label = "Weekly limit", Usage = 0.64, Reset = "Tue" },
            },
        }
    elseif name == "CommandSearchStream" then
        return {
            Query = "workspace",
            Results = {
                {
                    Title = "Workspace overview",
                    Source = "Local documentation",
                    Detail = "Summary statistics",
                },
                { Title = "Workspace settings", Source = "Sample", Detail = "Preferences" },
            },
            Trace = { { Title = "Read sample index", Status = "Complete", Duration = "8 ms" } },
            OnSelect = function(record)
                notify("Selected: " .. tostring(record.Title))
            end,
            OnSource = function(source)
                notify("Local source: " .. tostring(source))
            end,
        }
    elseif name == "AIChatThread" then
        return {
            Messages = {
                { Role = "user", Text = "Summarize this example report." },
                {
                    Role = "assistant",
                    Text = "Revenue rose 14.2% this month.",
                    ToolResult = "Local example calculation.",
                },
            },
            OnSend = changed,
        }
    elseif name == "ApprovalWorkflow" then
        return {
            Items = {
                { Id = "1", Title = "Approve report", Status = "Pending" },
                { Id = "2", Title = "Publish insights", Status = "Pending" },
            },
            OnDecision = changed,
        }
    elseif name == "KanbanBoard" then
        return {
            Columns = { "To do", "Active", "Done" },
            Items = {
                { Id = "a", Title = "Review report", Column = "To do" },
                { Id = "b", Title = "Update charts", Column = "Active" },
            },
        }
    elseif name == "EventScheduler" then
        return {
            Events = {
                { Date = "2027-01-10", Title = "Quarterly review" },
                { Date = "2027-01-12", Title = "Team sync" },
            },
        }
    elseif name == "NotificationCenter" then
        return {
            Items = {
                { Id = "1", Title = "Report available" },
                {
                    Id = "2",
                    Title = "Settings updated",
                    Read = true,
                },
            },
        }
    elseif name == "SystemHealth" then
        return {
            Items = {
                { Name = "UI rendering", Status = "Healthy", Usage = 0.36 },
                { Name = "Sample quota", Status = "Alert", Usage = 0.91 },
            },
        }
    elseif name == "TransactionLedger" then
        return {
            Rows = {
                { Id = "1", Date = "2027-01-10", Memo = "Monthly invoice", Amount = 480, Status = "Paid" },
            },
            OnExport = function(rows)
                notify(tostring(#rows) .. " local rows prepared.")
            end,
        }
    elseif name == "OrgDirectory" then
        return {
            Rows = { { Id = "1", Name = "Alex Morgan", Role = "Admin", Team = "Analytics" } },
            OnExport = function(rows)
                notify(tostring(#rows) .. " local rows prepared.")
            end,
        }
    elseif name == "PageHeaderBar" then
        return {
            Title = "Analytics",
            Description = "The current local workspace.",
            Actions = { { Label = "New report", Variant = "primary", OnClick = changed } },
        }
    elseif name == "ProgressMetricCard" then
        return { Title = "Monthly quota", Value = "68%", Trend = "+5%", Progress = 0.68 }
    elseif name == "AppShell" then
        return {
            Render = function(body)
                ui:Alert(body, { Text = "Native workspace shell" })
            end,
        }
    elseif name == "InteractiveShell" then
        local records = {
            { Id = "1", Name = "Linear Orbit", Status = "Active", Amount = 4200 },
            { Id = "2", Name = "Northstar", Status = "Trialing", Amount = 2850 },
            { Id = "3", Name = "Studio Collective", Status = "Past Due", Amount = 1260 },
        }
        local columns = {
            { Key = "Name", Label = "Account" },
            { Key = "Status", Label = "Status" },
            { Key = "Amount", Label = "MRR", Align = "right" },
        }
        return {
            Pages = {
                {
                    Id = "overview",
                    Label = "Overview",
                    Render = function(body)
                        ui:Alert(body, { Title = "Overview", Text = "Welcome to your workspace." })
                    end,
                },
                {
                    Id = "reports",
                    Label = "Reports",
                    Render = function(body)
                        ui:Table(body, { Columns = columns, Rows = records })
                    end,
                },
            },
        }
    elseif name == "AreaChart" then
        return {
            Title = "Revenue growth",
            Subtitle = "Local sample · settled revenue (USD thousands)",
            Metric = "$92k",
            Trend = "+48.4%",
            AxisFormatter = function(v)
                return "$" .. string.format("%g", v) .. "k"
            end,
            HoverFormatter = function(v, approx)
                return "$" .. string.format(approx and "%.2f" or "%g", v) .. "k"
            end,
            Data = {
                Series = {
                    { Name = "Current", Data = sample, Color = "Chart1" },
                    { Name = "Previous", Data = comparison, Color = "Muted" },
                },
            },
        }
    elseif name == "LineChart" then
        local months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
        local current = { 12.4, 13.1, 14.8, 14.2, 16.7, 18.3, 19.1, 18.6, 21.2, 22.8, 23.5, 24.8 }
        local previous = { 9.4, 10.2, 11.6, 11.1, 12.3, 13.4, 14.1, 14.8, 15.6, 16.8, 17.4, 18.2 }
        local function seriesValues(values)
            local rows = {}
            for i, v in ipairs(values) do
                rows[i] = { label = months[i], value = v }
            end
            return rows
        end
        return {
            Title = "Monthly active users",
            Subtitle = "Local sample · active users (thousands)",
            Metric = "24.8k",
            Trend = "+36.3%",
            AxisFormatter = function(v)
                return string.format("%g", v) .. "k"
            end,
            HoverFormatter = function(v, approx)
                return string.format(approx and "%.2f" or "%g", v) .. "k users"
            end,
            Data = {
                Series = {
                    { Name = "Current", Data = seriesValues(current), Color = "Chart1" },
                    { Name = "Previous", Data = seriesValues(previous), Color = "Chart3" },
                },
            },
        }
    elseif name == "BarChart" then
        local months = { "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
        local actual = { 82, 91, 87, 106, 118, 128 }
        local target = { 85, 88, 95, 100, 112, 120 }
        local function monthly(values)
            local rows = {}
            for i, v in ipairs(values) do
                rows[i] = { label = months[i], value = v }
            end
            return rows
        end
        return {
            Title = "Revenue by month",
            Subtitle = "Local sample · actual vs target (USD thousands)",
            Metric = "$128k",
            Trend = "+6.7%",
            AxisFormatter = function(v)
                return "$" .. string.format("%g", v) .. "k"
            end,
            HoverFormatter = function(v)
                return "$" .. string.format("%g", v) .. "k"
            end,
            Data = {
                Series = {
                    { Name = "Actual", Data = monthly(actual), Color = "Chart1" },
                    { Name = "Target", Data = monthly(target), Color = "Chart3" },
                },
            },
        }
    elseif name == "DonutChart" then
        return {
            Title = "Acquisition mix",
            Subtitle = "Local sample · 30-day channel attribution",
            Data = {
                { label = "Direct", value = 5860, Color = "Chart1" },
                { label = "Organic search", value = 3240, Color = "Chart2" },
                { label = "Referral", value = 2180, Color = "Chart3" },
                { label = "Other", value = 1200, Color = "Chart4" },
            },
        }
    elseif name == "RadialChart" then
        return {
            Title = "Quota attainment",
            Subtitle = "Percentage of each local team target",
            Max = 100,
            Unit = "%",
            Data = {
                { label = "Design", value = 82, Color = "Chart1" },
                { label = "Engineering", value = 64, Color = "Chart2" },
                { label = "Operations", value = 47, Color = "Chart3" },
            },
        }
    elseif name == "HeatmapChart" then
        return {
            Title = "Weekly activity",
            Subtitle = "Local sample · requests by day and time",
            Columns = 7,
            Data = {
                { 1, 3, 9, 15, 18, 10, 3 },
                { 2, 5, 12, 14, 20, 13, 5 },
                { 2, 3, 8, 19, 16, 11, 4 },
                { 3, 6, 14, 23, 21, 8, 4 },
                { 2, 4, 10, 20, 16, 7, 2 },
                { 0, 2, 4, 8, 6, 4, 1 },
                { 0, 1, 4, 4, 7, 3, 0 },
            },
            RowLabels = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" },
            ColumnLabels = { "00:00", "04:00", "08:00", "12:00", "16:00", "20:00", "23:00" },
        }
    elseif name == "CandlestickChart" then
        return {
            Title = "Market activity",
            Data = {
                { label = "Mon", open = 30, high = 38, low = 25, close = 35, volume = 90 },
                { label = "Tue", open = 35, high = 42, low = 29, close = 32, volume = 110 },
                { label = "Wed", open = 32, high = 47, low = 29, close = 45, volume = 140 },
            },
        }
    elseif name == "DepthChart" then
        return {
            Title = "Order depth",
            Subtitle = "Local sample · cumulative order size",
            Data = {
                Bids = {
                    { label = "99.50", value = 132 },
                    { label = "99.60", value = 106 },
                    { label = "99.70", value = 88 },
                    { label = "99.80", value = 64 },
                    { label = "99.90", value = 42 },
                    { label = "100.00", value = 23 },
                },
                Asks = {
                    { label = "100.10", value = 18 },
                    { label = "100.20", value = 34 },
                    { label = "100.30", value = 53 },
                    { label = "100.40", value = 78 },
                    { label = "100.50", value = 104 },
                    { label = "100.60", value = 135 },
                },
            },
        }
    elseif name == "RadarChart" then
        return {
            Title = "Team performance",
            Subtitle = "Local sample · score out of 100",
            Min = 0,
            Max = 100,
            Axes = { "Design", "Speed", "Quality", "Reliability", "Efficiency" },
            Data = {
                Series = {
                    {
                        Name = "Current",
                        Color = "Chart1",
                        Data = {
                            { label = "Design", value = 75 },
                            { label = "Speed", value = 85 },
                            { label = "Quality", value = 90 },
                            { label = "Reliability", value = 80 },
                            { label = "Efficiency", value = 64 },
                        },
                    },
                    {
                        Name = "Target",
                        Color = "Chart2",
                        Data = {
                            { label = "Design", value = 82 },
                            { label = "Speed", value = 80 },
                            { label = "Quality", value = 84 },
                            { label = "Reliability", value = 88 },
                            { label = "Efficiency", value = 78 },
                        },
                    },
                },
            },
        }
    elseif name == "FunnelChart" then
        return {
            Title = "Conversion funnel",
            Data = {
                { label = "Visitors", value = 100 },
                { label = "Trials", value = 68 },
                { label = "Qualified", value = 45 },
                { label = "Paid", value = 24 },
            },
        }
    elseif name == "GaugeChart" then
        return {
            Title = "Capacity utilization",
            Subtitle = "Local sample · system capacity used",
            Value = 92,
            Data = { { label = "Capacity utilization", value = 92 } },
            Min = 0,
            Max = 100,
            Unit = "%",
            Thresholds = { 0.6, 0.8 },
        }
    elseif name == "TreemapChart" then
        return modelUsageOptions()
    end
    return { Title = requested, Text = requested, TriggerText = "Open " .. requested }
end
win:AddTab({
    Title = "Components",
    PopoutEnabled = true,
    IconName = "grid",
    Icon = "▦",
    Build = function(tab)
        configureDemoProfile(tab.Window)
        header(tab.Content, "Component explorer", "Search and try the complete native component catalog.")
        local current, preview, currentName
        local function select(name)
            if current and currentName == name and current.Root.Parent then
                return current
            end
            if current then
                current:Destroy()
                current = nil
                currentName = nil
            end
            local ok, result = pcall(function()
                return ui:Create(name, preview.Body, componentOptions(name))
            end)
            if ok then
                current = result
                currentName = name
                tab.ComponentPreview = current
                if name == "FormField" then
                    ui:Input(current.Content, { Placeholder = "Example text" })
                end
            else
                current = ui:Alert(
                    preview.Body,
                    { Title = "Example could not mount", Text = tostring(result), Variant = "warning" }
                )
                tab.ComponentPreview = current
            end
            return current
        end
        tab.SelectComponent = function(_, name)
            return select(name)
        end
        local showcaseNames = {}
        for _, name in ipairs(ui:GetComponents()) do
            if name ~= "FunnelChart" then
                table.insert(showcaseNames, name)
            end
        end
        tab.ComponentSelector = ui:Combobox(
            tab.Content,
            { TriggerText = "Find a component by name", Options = showcaseNames, OnChanged = select }
        )
        preview = ui:Card(tab.Content, {
            Title = "Live preview",
            Description = "Every item here uses native Roblox controls and local sample data.",
        })
        select("Button")
    end,
})

-- Index metadata only. Each resolver executes only after the selected tab
-- is lazily built by Quick Search; indexing never mounts hidden controls.
local searchFunctions = {
    {
        "Overview",
        "Revenue growth",
        "Analytics / Revenue",
        "Choose Area or Bar and inspect revenue comparisons",
        { "chart", "growth", "revenue", "bar", "area" },
        function(t)
            return t.RevenueChartContainer
        end,
    },
    {
        "Overview",
        "Top accounts",
        "Analytics / Accounts",
        "Search, filter, sort and page the account table",
        { "table", "pagination", "accounts" },
        function(t)
            return t.AccountsTable.Root
        end,
    },
    {
        "Overview",
        "Monthly API usage",
        "Analytics / Quota",
        "Inspect sample token quota",
        { "tokens", "quota", "usage" },
        function(t)
            return t.UsageCard
        end,
    },
    {
        "Overview",
        "Create report draft",
        "Analytics / Reports",
        "Open the local sample report dialog",
        { "report", "create", "draft" },
        nil,
        function(t)
            t:OpenNewReport()
        end,
    },
    {
        "Controls",
        "Session preferences",
        "Base components / Preferences",
        "Compact navigation and reduce motion",
        { "settings", "motion", "sidebar" },
        function(t)
            return t.PreferencesCard
        end,
    },
    {
        "Controls",
        "Multi-select workspaces",
        "Base components / Selection",
        "Select multiple report workspaces",
        { "multiselect", "dropdown", "checkbox" },
        function(t)
            return t.MultiSelect.Root
        end,
    },
    {
        "Controls",
        "Workspace icons",
        "Base components / Appearance",
        "Customize or reset launcher, brand and section images",
        { "launcher", "brand", "icon", "asset" },
        function(t)
            return t.IconSettingsCard
        end,
    },
    {
        "Controls",
        "Developer palette",
        "Base components / Appearance",
        "Select a semantic color and apply or reset the local UI palette",
        { "theme", "color", "palette", "semantic" },
        function(t)
            return t.PaletteCard
        end,
    },
    {
        "Controls",
        "Window motion",
        "Base components / Appearance",
        "Configure per-action animation and preview native transitions",
        { "animation", "motion", "easing", "open", "close", "maximize", "minimize", "restore" },
        function(t)
            return t.MotionCard
        end,
    },
    {
        "Controls",
        "Preview keybind",
        "Base components / Preferences",
        "Click the bind button and press a key to toggle the color preview",
        { "keybind", "shortcut", "bind", "hotkey" },
        function(t)
            return t.PreviewControls.Visibility.Root
        end,
    },
    {
        "Controls",
        "Button variants",
        "Base components / Buttons",
        "Try six action styles",
        { "primary", "secondary", "archive", "buttons" },
        function(t)
            return t.ButtonVariantsCard
        end,
    },
    {
        "Controls",
        "Workspace actions",
        "Base components / Forms",
        "Edit, duplicate or archive local workspace",
        { "edit", "duplicate", "archive" },
        function(t)
            return t.WorkspaceMenu.Root
        end,
    },
    {
        "Menus & dialogs",
        "Session settings drawer",
        "Overlays / Settings",
        "Open appearance settings",
        { "settings", "drawer", "compact", "motion" },
        function(t)
            return t.SettingsDrawer.Root
        end,
        function(t)
            t.SettingsDrawer:Open()
        end,
    },
    {
        "Menus & dialogs",
        "Multi-select workspace filter",
        "Overlays / Pickers",
        "Search and select multiple workspaces",
        { "multiselect", "dropdown", "filter" },
        function(t)
            return t.MultiSelect.Root
        end,
    },
    {
        "Charts",
        "Chart type selector",
        "Charts / Visualization",
        "Switch between eleven native charts",
        { "area", "line", "treemap", "gauge", "charts" },
        function(t)
            return t.ChartSelector.Root
        end,
    },
    {
        "Workflows",
        "Prompt composer",
        "Agent workspace / Composer",
        "Compose a local example prompt and attachments",
        { "prompt", "chat", "attachment" },
        function(t)
            return t.Composer.Root
        end,
    },
    {
        "Workflows",
        "Search stream",
        "Agent workspace / Search",
        "Inspect local command and search activity",
        { "search", "stream", "commands" },
        function(t)
            return t.SearchStream.Root
        end,
    },
    {
        "Workflows",
        "Agent workflow progress",
        "Agent workspace / Progress",
        "Inspect stages, pause, resume and add local work",
        { "agent", "workflow", "progress", "pause", "resume" },
        function(t)
            return t.Workflow.Root
        end,
    },
    {
        "Workflows",
        "Active indicator",
        "Agent workspace / Progress",
        "Choose Dot or Spinner",
        { "dot", "spinner", "animation" },
        function(t)
            return t.WorkflowIndicator.Root
        end,
    },
    {
        "Workflows",
        "Token usage & quotas",
        "Agent workspace / Usage",
        "Inspect local usage and quota breakdown",
        { "tokens", "quota", "usage" },
        function(t)
            return t.TokenUsage.Root
        end,
    },
    {
        "Workflows",
        "Task board",
        "Agent workspace / Tasks",
        "Filter, create and move local tasks",
        { "kanban", "task", "board" },
        function(t)
            return t.Board.Root
        end,
    },
    {
        "Workflows",
        "Notifications",
        "Agent workspace / Activity",
        "Read or dismiss sample notifications",
        { "notification", "activity" },
        function(t)
            return t.Notifications.Root
        end,
    },
    {
        "Components",
        "Component explorer",
        "Catalog / Search",
        "Find native component examples",
        { "gallery", "component", "example" },
        function(t)
            return t.ComponentSelector.Root
        end,
    },
}
for _, entry in ipairs(searchFunctions) do
    local path = string.split(entry[3], " / ")
    table.insert(path, 1, entry[1])
    win:RegisterSearchItem(entry[1], {
        Label = entry[2],
        Path = path,
        Description = entry[4],
        Keywords = entry[5],
        ResolveTarget = entry[6],
        Action = entry[7],
    })
end

-- Review-only startup evidence: Roblox engine mounts and settles the default entrance before reporting success.
if game:GetService("RunService"):IsStudio() then
    task.delay(math.max(0.5, win:GetMotionConfig().Open.Duration + 0.2), function()
        local title = win.Root and win.Root:FindFirstChild("TopBar")
        assert(
            ui.Root.Parent
                and win.Root.Parent
                and win.Selected
                and title
                and win:IsVisible()
                and not win._visibilityMotion,
            "Ethereal V15 did not mount and settle"
        )
        local sampleText
        for _, v in ipairs(title:GetDescendants()) do
            if v:IsA("TextLabel") and v.Text == "Ethereal UI" then
                sampleText = v
                break
            end
        end
        print(
            "ETHEREAL_V15_READY",
            UI.Version,
            #ui.Root:GetDescendants(),
            sampleText and sampleText.FontFace.Family or "header font unknown"
        )
    end)
end

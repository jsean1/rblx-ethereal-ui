-- QA-only appendix to the showcase LocalScript. Not inserted in production demo.
-- Uses only public Roblox Studio/client APIs, no simulated input or external upload.
if game:GetService("RunService"):IsStudio() then
    task.spawn(function()
        local RunService = game:GetService("RunService")
        local HS = game:GetService("HttpService")
        local function log(kind, data)
            print("ETHEREAL_QA_" .. kind .. "|" .. HS:JSONEncode(data))
        end
        local function frameWait()
            for _ = 1, 3 do
                RunService.Heartbeat:Wait()
            end
        end
        local function visible(obj)
            local q = obj
            while q and q ~= ui.Root do
                if q:IsA("GuiObject") and not q.Visible then
                    return false
                end
                q = q.Parent
            end
            return q == ui.Root and ui.Root.Enabled
        end
        local function pair(v)
            return { v.X, v.Y }
        end
        local function color(v)
            return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) }
        end
        local function geometry(page)
            local ids = {}
            local count = 0
            local clipped = {}
            local all = ui.Root:GetDescendants()
            ids[ui.Root] = 0
            for i, obj in ipairs(all) do
                ids[obj] = i
            end
            for _, obj in ipairs(all) do
                if obj:IsA("GuiObject") and visible(obj) then
                    count += 1
                    local data = {
                        page = page,
                        id = ids[obj],
                        parent = ids[obj.Parent] or 0,
                        class = obj.ClassName,
                        name = obj.Name,
                        pos = pair(obj.AbsolutePosition),
                        size = pair(obj.AbsoluteSize),
                        bg = color(obj.BackgroundColor3),
                        alpha = obj.BackgroundTransparency,
                        z = obj.ZIndex,
                        rot = obj.Rotation,
                        clip = obj.ClipsDescendants,
                    }
                    local corner = obj:FindFirstChildOfClass("UICorner")
                    if corner then
                        data.radius = corner.CornerRadius.Offset
                            + math.min(obj.AbsoluteSize.X, obj.AbsoluteSize.Y) * corner.CornerRadius.Scale
                    end
                    local gradient = obj:FindFirstChildOfClass("UIGradient")
                    if gradient and gradient.Enabled then
                        local keys, alphaKeys = {}, {}
                        for _, k in ipairs(gradient.Color.Keypoints) do
                            table.insert(keys, { k.Time, color(k.Value) })
                        end
                        for _, k in ipairs(gradient.Transparency.Keypoints) do
                            table.insert(alphaKeys, { k.Time, k.Value, k.Envelope })
                        end
                        data.gradient = {
                            rotation = gradient.Rotation,
                            offset = pair(gradient.Offset),
                            color = keys,
                            alpha = alphaKeys,
                        }
                    end
                    local stroke = obj:FindFirstChildOfClass("UIStroke")
                    if stroke and stroke.Enabled then
                        data.stroke = {
                            color = color(stroke.Color),
                            thickness = stroke.Thickness,
                            alpha = stroke.Transparency,
                        }
                    end
                    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                        local txt = obj.Text
                        local profile = win.Root:FindFirstChild("Profile", true)
                        if profile and obj:IsDescendantOf(profile) then
                            txt = "Profile"
                        end
                        data.text = txt
                        data.textSize = obj.TextSize
                        data.textColor = color(obj.TextColor3)
                        data.textAlpha = obj.TextTransparency
                        data.align = obj.TextXAlignment.Name
                        data.vAlign = obj.TextYAlignment.Name
                        data.font = obj.Font.Name
                        data.fontFamily = obj.FontFace.Family
                        data.fontWeight = obj.FontFace.Weight.Name
                        data.wrap = obj.TextWrapped
                        data.bounds = pair(obj.TextBounds)
                        data.fits = obj.TextFits
                        data.truncate = obj.TextTruncate.Name
                        if txt ~= "" and not obj.TextFits and #clipped < 25 then
                            table.insert(clipped, {
                                name = obj.Name,
                                text = string.sub(txt, 1, 70),
                                size = data.size,
                                bounds = data.bounds,
                                truncate = data.truncate,
                                wrap = data.wrap,
                            })
                        end
                    end
                    log("GEOM", data)
                end
            end
            log("LAYOUT", {
                page = page,
                objects = count,
                clipped = clipped,
                windowSize = pair(win.Root.AbsoluteSize),
                windowPosition = pair(win.Root.AbsolutePosition),
                viewport = pair(ui.canvas.AbsoluteSize),
            })
        end
        local runtimeIssues = {}
        local listener = game:GetService("LogService").MessageOut:Connect(function(message, kind)
            if
                (kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning)
                and (string.find(message, "Ethereal", 1, true) or string.find(message, "Demo.client", 1, true))
                and not string.find(message, "ETHEREAL_QA_", 1, true)
            then
                if #runtimeIssues < 30 then
                    table.insert(runtimeIssues, string.sub(message, 1, 500))
                end
            end
        end)
        local ok, why = xpcall(function()
            frameWait()
            task.wait(0.7)
            frameWait()
            assert(ui.Root.Parent, "showcase not mounted")
            assert(
                tostring(UI.Version):match("^15%."),
                "V15 QA loaded wrong library version " .. tostring(UI.Version)
            )
            log("NATIVE_STARTUP", {
                mounted = true,
                version = UI.Version,
                marker = "V15",
                engine = "Roblox Studio",
                viewport = pair(ui.canvas.AbsoluteSize),
            })
            local fontProbe =
                ui:text(ui.canvas, "Font probe", { Font = Enum.Font.GothamBlack, Visible = false })
            assert(fontProbe.FontFace.Family:find("12187365364", 1, true), "Inter font failed to initialize")
            assert(fontProbe.FontFace.Weight == Enum.FontWeight.Heavy, "heavy role failed")
            fontProbe:Destroy()
            local semibold = ui:text(ui.canvas, "Semibold probe", { Font = "SemiBold", Visible = false })
            assert(
                semibold.FontFace.Family:find("12187365364", 1, true)
                    and semibold.FontFace.Weight == Enum.FontWeight.SemiBold,
                "explicit Semibold font role failed"
            )
            log("V6_FONT", { family = semibold.FontFace.Family, weight = semibold.FontFace.Weight.Name })
            semibold:Destroy()
            assert(
                win.Root.AbsoluteSize.X > 20 and win.Root.AbsoluteSize.Y > 20,
                "showcase has no layout size"
            )
            local chart = win.Root:FindFirstChild("AreaChart", true)
            assert(chart, "overview chart missing")
            local plot = chart:FindFirstChild("Plot")
            assert(plot and plot.AbsoluteSize.X > 0 and #plot:GetDescendants() > 10, "chart geometry absent")
            local lineCount = 0
            for _, v in ipairs(plot:GetDescendants()) do
                if v:IsA("Frame") and math.abs(v.Rotation) > 0.01 then
                    lineCount += 1
                end
            end
            assert(lineCount > 8, "smooth chart segments missing")
            local prof = win.Root.TopBar.Profile
            local picture = prof:FindFirstChild("Avatar")
            local green = prof:FindFirstChild("OnlineStatus")
            assert(green and green.AbsoluteSize.X > 0 and green.Visible)
            log("RUNTIME", {
                theme = ui:GetThemeName(),
                chartObjects = #plot:GetDescendants(),
                lineSegments = lineCount,
                avatarVisible = picture.Visible,
                profileStatus = green.Visible,
                dragHandle = win.DragHandle.Active,
                resizeHandle = win.ResizeHandle.Visible,
                rootObjects = #ui.Root:GetDescendants(),
            })
            geometry("Overview")
            local saved = win.Root.Position
            local old = win.Root.AbsolutePosition
            local a = ui.canvas.AbsoluteSize
            win:MoveTo(a.X * 0.70, a.Y * 0.65)
            frameWait()
            local after = win.Root.AbsolutePosition
            assert(
                math.abs(after.X - old.X) > 0.1 or math.abs(after.Y - old.Y) > 0.1,
                "programmatic MoveTo did not move rendered window"
            )
            log("MOVE", {
                before = pair(old),
                after = pair(after),
                method = "programmatic API; no pointer simulation",
            })
            win.Root.Position = saved
            frameWait()
            win:SetMinimized(true)
            frameWait()
            assert(
                win.Launcher and win.Launcher.Visible and not win.Root.Visible,
                "minimize must display launcher, not a collapsed bar"
            )
            assert(
                win.Launcher.AbsoluteSize.X == 48 and win.Launcher.AbsoluteSize.Y == 48,
                "launcher must be 48px square"
            )
            win:SetMinimized(false)
            frameWait()
            assert(win.Root.Visible and win.Pages.Visible and not win.Launcher.Visible)
            win:SetSidebarCollapsed(true)
            frameWait()
            win:SetSidebarCollapsed(false)
            frameWait()
            log("WINDOW", { minimizeRestore = true, collapseRestore = true })
            -- Actual early startup search: hidden tabs have not yet been accessed by
            -- the later factory and geometry sweep. Read rawget to avoid lazy mounting.
            do
                local function entryFor(label)
                    for _, item in ipairs(win._searchItems) do
                        if item.Label == label and type(item.Value) == "table" then
                            return item.Value
                        end
                    end
                    error("missing registered function: " .. label)
                end
                local function filtered(query, label, path)
                    win.Search:Open()
                    frameWait()
                    assert(win.Search:IsOpen(), "Quick Search portal did not open")
                    local portal = assert(win.Search._portalCard)
                    local box = assert(portal:FindFirstChildOfClass("TextBox"))
                    box.Text = query
                    frameWait()
                    frameWait()
                    local found, count = false, 0
                    for _, obj in ipairs(portal:GetDescendants()) do
                        if obj.Name == "CommandResult" then
                            count += 1
                            local title = obj:FindFirstChild("CommandLabel")
                            local route = obj:FindFirstChild("CommandPath")
                            if title and title.Text == label then
                                assert(
                                    route and route.Text == path,
                                    "missing function path in Quick Search result"
                                )
                                found = true
                            end
                        end
                    end
                    assert(found, "function search did not match " .. query)
                    win.Search:Close()
                    frameWait()
                    return count
                end
                local controls, workflows, charts, components =
                    win.Tabs[2], win.Tabs[5], win.Tabs[4], win.Tabs[6]
                assert(
                    not controls.Built and not workflows.Built and not charts.Built and not components.Built,
                    "search startup eagerly built hidden tab functions"
                )
                assert(
                    rawget(controls, "Content") == nil and rawget(workflows, "Content") == nil,
                    "function index instantiated hidden pages"
                )
                win.Search:Open()
                frameWait()
                assert(win.Search:IsOpen())
                local groupPortal = assert(win.Search._portalCard)
                local groupHeader, iconsRow
                for _, v in ipairs(groupPortal:GetDescendants()) do
                    if v.Name == "CommandGroup" and v.Text == "Controls" then
                        groupHeader = v
                    end
                    if v.Name == "CommandResult" then
                        local label = v:FindFirstChild("CommandLabel")
                        if label and label.Text == "Workspace icons" then
                            iconsRow = v
                        end
                    end
                end
                assert(
                    groupHeader
                        and iconsRow
                        and iconsRow.Visible
                        and not win.Search:IsGroupCollapsed("Controls"),
                    "initial expanded group missing"
                )
                local beforeGroup = ui:GetMetrics()
                assert(win.Search:SetGroupCollapsed("Controls", true))
                frameWait()
                assert(
                    win.Search:IsGroupCollapsed("Controls") and not iconsRow.Visible and iconsRow.Parent,
                    "group collapse removed or failed to hide native result"
                )
                assert(win.Search:SetGroupCollapsed("Controls", false))
                frameWait()
                assert(
                    iconsRow.Visible and iconsRow.Parent and not win.Search:IsGroupCollapsed("Controls"),
                    "group expansion recreated or failed to restore result"
                )
                local afterGroup = ui:GetMetrics()
                assert(
                    afterGroup.CreatedInstances == beforeGroup.CreatedInstances
                        and afterGroup.Connections == beforeGroup.Connections,
                    "group visibility change allocated rows/listeners"
                )
                assert(win.Search:SetGroupCollapsed("Controls", true))
                local queryBox = assert(groupPortal:FindFirstChildOfClass("TextBox"))
                queryBox.Text = "brand"
                frameWait()
                frameWait()
                local autoRevealed = false
                for _, v in ipairs(groupPortal:GetDescendants()) do
                    if v.Name == "CommandResult" and v.Visible then
                        local label = v:FindFirstChild("CommandLabel")
                        if label and label.Text == "Workspace icons" then
                            autoRevealed = true
                        end
                    end
                end
                assert(
                    autoRevealed and win.Search:IsGroupCollapsed("Controls"),
                    "nonempty query failed to reveal collapsed-group match or changed stored state"
                )
                win.Search:SetGroupCollapsed("Controls", false)
                win.Search:Close()
                frameWait()
                -- Disclosure and result chevrons share a far-right native slot.
                win.Search:Open()
                frameWait()
                local portal = assert(win.Search._portalCard)
                local groupCount, resultCount = 0, 0
                for _, obj in ipairs(portal:GetDescendants()) do
                    if obj.Name == "CommandGroup" then
                        local chevron = assert(obj:FindFirstChild("CommandGroupChevron"))
                        local label = assert(obj:FindFirstChild("CommandGroupLabel"))
                        local pr, cr, lr =
                            obj.AbsolutePosition, chevron.AbsolutePosition, label.AbsolutePosition
                        assert(
                            math.abs(pr.X + obj.AbsoluteSize.X - cr.X - chevron.AbsoluteSize.X - 4) <= 2
                                and lr.X + label.AbsoluteSize.X <= cr.X + 1,
                            "group disclosure not aligned at far right"
                        )
                        groupCount += 1
                    elseif obj.Name == "CommandResult" then
                        local arrow = obj:FindFirstChild("CommandNavigateArrow")
                        local label = obj:FindFirstChild("CommandLabel")
                        if arrow and label then
                            local pr, cr, lr =
                                obj.AbsolutePosition, arrow.AbsolutePosition, label.AbsolutePosition
                            assert(
                                math.abs(pr.X + obj.AbsoluteSize.X - cr.X - arrow.AbsoluteSize.X - 4) <= 2
                                    and lr.X + label.AbsoluteSize.X <= cr.X + 1,
                                "result navigation arrow not aligned far right"
                            )
                            resultCount += 1
                        end
                    end
                end
                assert(
                    groupCount > 0 and resultCount >= 20,
                    "command group/result far-right glyphs not constructed"
                )
                win.Search:Close()
                frameWait()
                log("V12_COMMAND_CHEVRONS", {
                    groups = groupCount,
                    results = resultCount,
                    trailingGap = 4,
                    method = "actual native rectangle positions",
                })
                log("V10_SEARCH_GROUPS", {
                    collapse = true,
                    expand = true,
                    rowIdentity = true,
                    queryAutoReveal = true,
                    createdDelta = afterGroup.CreatedInstances - beforeGroup.CreatedInstances,
                    connectionDelta = afterGroup.Connections - beforeGroup.Connections,
                })
                local accountMatches =
                    filtered("Analytics / Accounts", "Top accounts", "Overview › Analytics › Accounts")
                local account = entryFor("Top accounts")
                local page = win.Selected.Content
                local target = win.Selected.AccountsTable.Root
                local function scrollState(phase)
                    local extent = page.AbsoluteWindowSize or page.AbsoluteSize
                    local max = math.max(0, page.AbsoluteCanvasSize.Y - extent.Y)
                    local top = target.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
                    local desired = math.clamp(top - 12, 0, max)
                    log("V10_FUNCTION_SCROLL", {
                        phase = phase,
                        position = pair(page.CanvasPosition),
                        canvas = pair(page.AbsoluteCanvasSize),
                        window = pair(extent),
                        frame = pair(page.AbsoluteSize),
                        pagePosition = pair(page.AbsolutePosition),
                        targetPosition = pair(target.AbsolutePosition),
                        targetSize = pair(target.AbsoluteSize),
                        max = max,
                        desired = desired,
                        visible = target.AbsolutePosition.Y + target.AbsoluteSize.Y > page.AbsolutePosition.Y
                            and target.AbsolutePosition.Y < page.AbsolutePosition.Y + extent.Y,
                    })
                    return desired, extent
                end
                scrollState("before")
                assert(account:Activate())
                frameWait()
                scrollState("after first wait")
                frameWait()
                assert(win.Selected.Title == "Overview", "account function routed to wrong page")
                local expected, extent = scrollState("after second wait")
                assert(
                    math.abs(page.CanvasPosition.Y - expected) <= 3,
                    "function search did not scroll to actual account table; actual "
                        .. page.CanvasPosition.Y
                        .. " expected "
                        .. expected
                )
                assert(
                    target.AbsolutePosition.Y < page.AbsolutePosition.Y + extent.Y
                        and target.AbsolutePosition.Y + target.AbsoluteSize.Y > page.AbsolutePosition.Y,
                    "account target outside visible scroll window"
                )
                local indicatorMatches =
                    filtered("spinner", "Active indicator", "Workflows › Agent workspace › Progress")
                local indicator = entryFor("Active indicator")
                assert(indicator:Activate())
                frameWait()
                frameWait()
                assert(
                    win.Selected == workflows and workflows.Built and workflows.WorkflowIndicator,
                    "function search did not lazy-build its actual target"
                )
                assert(
                    not controls.Built
                        and not charts.Built
                        and not components.Built
                        and rawget(charts, "Content") == nil,
                    "search activated unrelated tab builders"
                )
                local controlMatches =
                    filtered("brand", "Workspace icons", "Controls › Base components › Appearance")
                local icons = entryFor("Workspace icons")
                assert(icons:Activate())
                frameWait()
                frameWait()
                assert(
                    win.Selected == controls and controls.IconSettingsCard,
                    "function search did not reveal actual Controls section"
                )
                assert(
                    not charts.Built and not components.Built,
                    "second function navigation built unrelated tabs"
                )
                log("V10_FUNCTION_SEARCH", {
                    registered = #win._searchItems,
                    accountMatches = accountMatches,
                    spinnerMatches = indicatorMatches,
                    brandMatches = controlMatches,
                    actualLazyTargets = true,
                    scroll = true,
                    unrelatedUnbuilt = true,
                    method = "native TextBox change and registered Activate API; result button signal tested structurally",
                })
                win:SelectTab("Overview")
                win.Selected.Content.CanvasPosition = Vector2.new(0, 0)
                frameWait()
            end
            assert(win:SelectTab("Controls"))
            frameWait()
            geometry("Controls")
            assert(win:SelectTab("Menus & dialogs"))
            frameWait()
            geometry("Menus")
            local qaTab = win:AddTab({ Title = "QA verification" })
            win:SelectTab(qaTab)
            frameWait()
            local select =
                ui:Select(qaTab.Content, { Options = { "Viewer", "Editor", "Admin" }, Value = "Viewer" })
            select:Open()
            frameWait()
            assert(select:IsOpen(), "native select failed to open")
            geometry("SelectOpen")
            select:SetValue("Editor")
            assert(select:GetValue() == "Editor")
            select:Close()
            frameWait()
            assert(not select:IsOpen())
            local sw = ui:Switch(qaTab.Content, { Title = "Test switch", Value = false })
            sw:SetValue(true)
            task.wait(0.20)
            assert(sw:GetValue() == true)
            log("CONTROLS", {
                selectOpen = true,
                selectSelection = "Editor",
                selectClosed = true,
                switch = true,
                note = "programmatic APIs; hardware pointer events not tested",
            })
            win:SelectTab("Workflows")
            frameWait()
            geometry("Workflows")
            win:SelectTab("Overview")
            frameWait()
            -- Additional native engine checks. Results are individually reported to
            -- distinguish an implementation defect from an unavailable input/render path.
            local failures = {}
            local function check(name, fn)
                local success, problem = xpcall(fn, debug.traceback)
                if not success then
                    table.insert(failures, name)
                    log("CHECK_FAIL", { name = name, error = tostring(problem) })
                else
                    log("CHECK_PASS", { name = name })
                end
            end
            local function finite(n)
                return n == n and math.abs(n) < math.huge
            end
            local function intersects(o, clip)
                local p, s = o.AbsolutePosition, o.AbsoluteSize
                local cp, cs = clip.AbsolutePosition, clip.AbsoluteSize
                return p.X + s.X > cp.X and p.X < cp.X + cs.X and p.Y + s.Y > cp.Y and p.Y < cp.Y + cs.Y
            end
            local function displayedText(root)
                local out = { checked = 0, overflow = 0, expectedTruncation = 0, examples = {} }
                for _, v in ipairs(root:GetDescendants()) do
                    if v:IsA("TextLabel") or v:IsA("TextButton") or v:IsA("TextBox") then
                        local visibleHere = v.Visible and v.Text ~= "" and v.TextTransparency < 1
                        local a = v.Parent
                        while visibleHere and a and a:IsA("GuiObject") do
                            visibleHere = a.Visible and (not a.ClipsDescendants or intersects(v, a))
                            a = a.Parent
                        end
                        if visibleHere and v.AbsoluteSize.X > 0 and v.AbsoluteSize.Y > 0 then
                            out.checked += 1
                            if not v.TextFits then
                                if v.TextTruncate ~= Enum.TextTruncate.None then
                                    out.expectedTruncation += 1
                                else
                                    out.overflow += 1
                                    -- Names/class and dimensions only; no real player text or username.
                                    if #out.examples < 12 then
                                        table.insert(out.examples, {
                                            name = v.Name,
                                            class = v.ClassName,
                                            size = pair(v.AbsoluteSize),
                                            bounds = pair(v.TextBounds),
                                            wrap = v.TextWrapped,
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
                return out
            end
            -- Capture actual layout and TextFits for every demo page; each lazy builder is run.
            for index, tab in ipairs(table.clone(win.Tabs)) do
                check("page:" .. tab.Title, function()
                    assert(win:SelectTab(index))
                    frameWait()
                    assert(tab.Content and tab.Content.Visible)
                    assert(tab.Content.AbsoluteSize.X > 0 and tab.Content.AbsoluteSize.Y > 0)
                    local audit = displayedText(tab.Content)
                    audit.page = tab.Title
                    log("TEXTFIT", audit)
                end)
            end
            win:SelectTab("Overview")
            frameWait()
            -- Dedicated narrow-screen fixture: avoid altering the actual user's viewport.
            local testUI = UI.new({
                Parent = ui.Root.Parent,
                Name = "EtherealQA_Extended",
                ReducedMotion = true,
                DisplayOrder = 30,
            })
            local testWindow = testUI:CreateWindow({
                Title = "Extended QA",
                Size = UDim2.fromOffset(580, 440),
                MaxSize = Vector2.new(1400, 780),
                LoadAvatar = false,
            })
            local testTab = testWindow:AddTab({ Title = "Factory fixture" })
            frameWait()
            local page = testTab.Content
            local overlay = testUI.overlay
            local total, passed = 0, 0
            for _, name in ipairs(testUI:GetComponents()) do
                total += 1
                local before = #page:GetDescendants()
                local overlayBefore = #overlay:GetDescendants()
                local handle
                local success, why = xpcall(function()
                    local opts = componentOptions and componentOptions(name)
                        or { Title = "QA fixture", Text = "Sample", Description = "Fictional fixture" }
                    opts = table.clone(opts or {})
                    opts.Animate = false
                    opts.AutoPlay = false
                    opts.Shortcut = false
                    -- Demo-only render closures can capture the showcase context; substitute
                    -- a fixture-local child renderer rather than leak cross-context bindings.
                    if opts.Render then
                        opts.Render = function(body)
                            testUI:Button(body, { Text = "Sample child" })
                        end
                    end
                    if type(opts.Pages) == "table" then
                        opts.Pages = {
                            {
                                Id = "one",
                                Label = "Sample",
                                Render = function(body)
                                    testUI:Button(body, { Text = "Sample child" })
                                end,
                            },
                        }
                    end
                    handle = testUI:Create(name, page, opts)
                    frameWait()
                    assert(handle and handle.Root and handle.Root:IsA("GuiObject"), "missing GUI root")
                    local rs = handle.Root.AbsoluteSize
                    assert(finite(rs.X) and finite(rs.Y), "non-finite root geometry")
                    assert(handle.Root.Parent ~= nil, "root not mounted")
                    -- Open the documented portal where available, then verify it closes.
                    if handle.Open and handle.Close and handle.IsOpen then
                        handle:Open()
                        frameWait()
                        assert(handle:IsOpen(), "open did not persist")
                        handle:Close()
                        frameWait()
                        assert(not handle:IsOpen(), "close did not persist")
                    end
                    local audit = displayedText(handle.Root)
                    handle:Destroy()
                    frameWait()
                    assert(
                        not handle.Root or handle.Root.Parent == nil or #page:GetDescendants() <= before,
                        "factory leaked descendants"
                    )
                    local overlayAfter = #overlay:GetDescendants()
                    log("FACTORY", {
                        name = name,
                        status = "pass",
                        size = pair(rs),
                        textChecked = audit.checked,
                        textOverflow = audit.overflow,
                        truncated = audit.expectedTruncation,
                        retainedPage = #page:GetDescendants() - before,
                        retainedOverlay = overlayAfter - overlayBefore,
                    })
                end, debug.traceback)
                if success then
                    passed += 1
                else
                    table.insert(failures, "factory:" .. name)
                    log("FACTORY", { name = name, status = "fail", error = tostring(why) })
                    if handle and handle.Destroy then
                        pcall(function()
                            handle:Destroy()
                        end)
                    end
                    frameWait()
                end
                -- Isolate default factory cases with a fresh page-content mount. Preserve list/padding.
                for _, child in ipairs(page:GetChildren()) do
                    if child:IsA("GuiObject") then
                        child:Destroy()
                    end
                end
                frameWait()
            end
            log("FACTORY_SUMMARY", { total = total, passed = passed, failed = total - passed })
            -- Programmatic MoveTo clamps a real laid-out native window at all four corners.

            -- V3 regression fixtures: use actual engine geometry, not TextFits alone.
            -- All rows are tested even when the containing page is scrolled offscreen.
            local function near(a, b)
                return math.abs(a - b) <= 2
            end
            local function rect(g)
                local p, z = g.AbsolutePosition, g.AbsoluteSize
                return { l = p.X, t = p.Y, r = p.X + z.X, b = p.Y + z.Y }
            end
            local function inside(g, host)
                local a, b = rect(g), rect(host)
                return a.l >= b.l - 2 and a.r <= b.r + 2 and a.t >= b.t - 2 and a.b <= b.b + 2
            end
            local function noOverlap(a, b)
                local x, y = rect(a), rect(b)
                return x.r <= y.l + 1 or y.r <= x.l + 1 or x.b <= y.t + 1 or y.b <= x.t + 1
            end
            local function textObject(x)
                return x:IsA("TextButton") or x:IsA("TextLabel") or x:IsA("TextBox")
            end
            local function radiusOf(g)
                local r = g:FindFirstChildOfClass("UICorner")
                if not r then
                    return 0
                end
                return r.CornerRadius.Offset
                    + math.min(g.AbsoluteSize.X, g.AbsoluteSize.Y) * r.CornerRadius.Scale
            end
            local function nonemptyText(host)
                for _, g in ipairs(host:GetDescendants()) do
                    if textObject(g) and g.Text ~= "" then
                        assert(g.AbsoluteSize.X > 0 and g.AbsoluteSize.Y > 0, "zero-sized visible label")
                        assert(inside(g, host), "text rectangle exceeds allotted cell " .. host.Name)
                        assert(g.TextBounds.Y <= g.AbsoluteSize.Y + 2, "vertical text clipping " .. host.Name)
                        if g.TextTruncate == Enum.TextTruncate.None then
                            assert(g.TextFits, "untruncated text doesn't fit " .. host.Name)
                        end
                    end
                end
            end

            check("V5 visible rounded window shell", function()
                local r = win.Root
                local head = assert(r:FindFirstChild("TopBar"))
                local side = assert(r:FindFirstChild("SidebarContainer"))
                local pages = assert(r:FindFirstChild("Pages"))
                local grip = assert(
                    win.ResizeHandles and win.ResizeHandles.BottomRight,
                    "bottom-right hit area missing"
                )
                local rr = rect(r)
                assert(radiusOf(r) == 26, "outer shell must retain 26px radius")
                assert(radiusOf(head) >= 16 and radiusOf(side) >= 16, "opaque shell layers are not rounded")
                local a, b = rect(head), rect(side)
                assert(a.l >= rr.l + 6 and a.t >= rr.t + 6 and a.r <= rr.r - 6, "header not inset from edge")
                assert(b.l >= rr.l + 6 and b.b <= rr.b - 6, "sidebar not inset from edge")
                assert(pages.BackgroundTransparency >= 0.99, "page backing covers outer corners")
                assert(
                    grip.Text == "" and grip.BackgroundTransparency == 1,
                    "resize grip paints outer corner"
                )
                local cornerPoints = {
                    { rr.l + 2, rr.t + 2 },
                    { rr.r - 2, rr.t + 2 },
                    { rr.l + 2, rr.b - 2 },
                    { rr.r - 2, rr.b - 2 },
                }
                for _, child in ipairs(r:GetChildren()) do
                    if child:IsA("GuiObject") and child.Visible and child.BackgroundTransparency < 0.99 then
                        local cr = rect(child)
                        for _, pt in ipairs(cornerPoints) do
                            assert(
                                not (pt[1] > cr.l and pt[1] < cr.r and pt[2] > cr.t and pt[2] < cr.b),
                                "opaque child covers shell corner: " .. child.Name
                            )
                        end
                    end
                end
                log("V5_SHELL", {
                    rootRadius = radiusOf(r),
                    headerRadius = radiusOf(head),
                    sidebarRadius = radiusOf(side),
                    rootPosition = pair(r.AbsolutePosition),
                    rootSize = pair(r.AbsoluteSize),
                    headPosition = pair(head.AbsolutePosition),
                    headSize = pair(head.AbsoluteSize),
                    sidebarPosition = pair(side.AbsolutePosition),
                    sidebarSize = pair(side.AbsoluteSize),
                    pagePosition = pair(pages.AbsolutePosition),
                    pageSize = pair(pages.AbsoluteSize),
                    gripPosition = pair(grip.AbsolutePosition),
                    visualLimit = "native geometry, not pixel screenshot",
                })
            end)
            check("V3 data table column geometry and scrolling", function()
                local handle = testUI:DataTable(page, {
                    Title = "Synthetic account table",
                    Columns = {
                        { Key = "Name", Label = "Account" },
                        { Key = "Status", Label = "Status" },
                        { Key = "Revenue", Label = "Revenue" },
                    },
                    Rows = {
                        {
                            Id = 101,
                            Name = "Fictional long-name enterprise account",
                            Email = "person@example.invalid",
                            Status = "Active",
                            Revenue = 999999,
                        },
                        { Id = 102, Name = "Second account", Status = "Past Due", Revenue = 123456 },
                        { Id = 103, Name = "Third account", Status = "Trialing", Revenue = 410000 },
                    },
                    PageSize = 3,
                })
                local v = assert(handle.Root:FindFirstChild("TableViewport", true))
                local grid = assert(v:FindFirstChild("TableGrid"))
                local headers = assert(grid:FindFirstChild("TableHeaders"))
                local rows = assert(grid:FindFirstChild("Rows"))
                testWindow:SetSidebarCollapsed(false)
                local area = testUI.canvas.AbsoluteSize
                assert(area.X >= 1100, "viewport too small for wide table fixture")
                for _, width in ipairs({ 1080, 580, 440 }) do
                    testWindow.Root.Size = UDim2.fromOffset(width, 440)
                    testWindow:MoveTo(area.X / 2, area.Y / 2)
                    frameWait()
                    frameWait()
                    assert(testUI.canvas.AbsoluteSize == area, "fixture changed viewport instead of window")
                    assert(
                        v.ClipsDescendants and v.ScrollingDirection == Enum.ScrollingDirection.X,
                        "horizontal viewport not clipped"
                    )
                    local count = 0
                    local function checkSelection(row)
                        local hit = assert(row:FindFirstChild("Selection"), "selection hit target absent")
                        local checkbox = assert(hit:FindFirstChild("Checkbox"), "visual checkbox absent")
                        assert(
                            checkbox.AbsoluteSize.X <= 18
                                and checkbox.AbsoluteSize.Y <= 18
                                and checkbox.AbsoluteSize.X >= 12
                                and checkbox.AbsoluteSize.Y >= 12,
                            "visual checkbox not compact"
                        )
                        assert(
                            hit.AbsoluteSize.X >= checkbox.AbsoluteSize.X
                                and hit.AbsoluteSize.Y >= checkbox.AbsoluteSize.Y
                                and inside(checkbox, hit),
                            "checkbox hit area invalid"
                        )
                        assert(
                            inside(hit, row) and noOverlap(hit, row.Cell_Name),
                            "checkbox overlaps first column"
                        )
                        assert(hit:GetAttribute("Selected") == false, "unselected fixture starts checked")
                        assert(checkbox.CheckMark.Text == "", "unchecked visual has a mark")
                        return pair(checkbox.AbsoluteSize)
                    end
                    local checkSize = checkSelection(headers)
                    local keys = { "Name", "Status", "Revenue" }
                    for _, row in ipairs(rows:GetChildren()) do
                        if row.Name == "TableRow" then
                            count += 1
                            checkSelection(row)
                            local previous = nil
                            for _, key in ipairs(keys) do
                                local cell = assert(row:FindFirstChild("Cell_" .. key))
                                local heading = assert(headers:FindFirstChild("Cell_" .. key))
                                local c, h = rect(cell), rect(heading)
                                local prior = previous and rect(previous) or nil
                                log("TABLE_CELL_GEOMETRY", {
                                    window = width,
                                    row = count,
                                    key = key,
                                    grid = rect(grid),
                                    viewport = rect(v),
                                    rowRect = rect(row),
                                    headerRect = rect(headers),
                                    cell = c,
                                    heading = h,
                                    previousKey = previous and previous.Name or "",
                                    previous = prior,
                                    overlap = prior and math.max(0, prior.r - c.l) or 0,
                                    cellSizeSpec = tostring(cell.Size),
                                    cellPosSpec = tostring(cell.Position),
                                    gridCanvas = pair(v.CanvasPosition),
                                })
                                assert(
                                    inside(cell, row) and inside(heading, headers),
                                    "column outside row: " .. key .. " at " .. width
                                )
                                assert(
                                    near(c.l, h.l) and near(c.r, h.r),
                                    "header/row column mismatch " .. key .. " at " .. width
                                )
                                if previous then
                                    assert(
                                        noOverlap(previous, cell),
                                        string.format(
                                            "neighboring columns overlap %s→%s by %.3fpx at window %d row %d",
                                            previous.Name,
                                            cell.Name,
                                            prior.r - c.l,
                                            width,
                                            count
                                        )
                                    )
                                end
                                previous = cell
                                nonemptyText(cell)
                                if key == "Revenue" then
                                    local amount = assert(cell:FindFirstChildOfClass("TextLabel"))
                                    assert(
                                        amount.TextFits and amount.TextXAlignment == Enum.TextXAlignment.Right,
                                        "numeric amount truncated or misaligned"
                                    )
                                    assert(noOverlap(row.Cell_Status, amount), "status obscures revenue")
                                elseif key == "Status" then
                                    local pill = assert(cell:FindFirstChild("StatusPill"))
                                    assert(inside(pill, cell), "status pill exceeds its column")
                                    assert(pill.AbsoluteSize.Y <= 18, "status pill height exceeds 18px")
                                    assert(noOverlap(pill, row.Cell_Revenue), "status pill overlaps revenue")
                                end
                            end
                        end
                    end
                    assert(count == 3, "fixture rows missing")
                    local overflow = grid.AbsoluteSize.X - v.AbsoluteWindowSize.X
                    if overflow > 8 then
                        v.CanvasPosition = Vector2.new(overflow, 0)
                        frameWait()
                        assert(v.CanvasPosition.X > 0, "cannot reach horizontally clipped columns")
                        assert(
                            near(
                                grid.AbsolutePosition.X + grid.AbsoluteSize.X,
                                v.AbsolutePosition.X + v.AbsoluteWindowSize.X
                            ),
                            "rightmost table edge unreachable"
                        )
                        v.CanvasPosition = Vector2.new(0, 0)
                        frameWait()
                    end
                    log("TABLE_GEOMETRY", {
                        window = width,
                        viewport = pair(v.AbsoluteSize),
                        grid = pair(grid.AbsoluteSize),
                        rows = count,
                        horizontalOverflow = overflow,
                        checkboxSize = checkSize,
                    })
                end
                local beforeDrawer = #overlay:GetDescendants()
                handle:Open({ Id = 999, Name = "QA drawer first", Status = "Active", Revenue = 999999 })
                frameWait()
                assert(handle.RecordDrawer and handle.RecordDrawer:IsOpen(), "record drawer failed to open")
                local content = assert(
                    overlay:FindFirstChild("RecordDetailContent", true),
                    "record drawer missing detail content"
                )
                local function hasText(root, text)
                    for _, obj in ipairs(root:GetDescendants()) do
                        if textObject(obj) and obj.Text == text then
                            return true
                        end
                    end
                    return false
                end
                assert(hasText(content, "QA drawer first"), "detail drawer missing active record")
                handle:Open({ Id = 1000, Name = "QA drawer second", Status = "Trialing", Revenue = 123456 })
                frameWait()
                content = assert(overlay:FindFirstChild("RecordDetailContent", true))
                assert(
                    hasText(content, "QA drawer second") and not hasText(content, "QA drawer first"),
                    "record drawer contains stale record"
                )
                handle:CloseDetails()
                frameWait()
                assert(
                    not handle.RecordDrawer:IsOpen() and #overlay:GetDescendants() == beforeDrawer,
                    "detail drawer leaked portal"
                )
                log(
                    "V7_DATATABLE_DRAWER",
                    { open = true, rowReplacement = true, close = true, portalCleanup = true }
                )
                handle:Destroy()
                frameWait()
            end)
            check("V3 KPI 4-2-1 responsive geometry", function()
                local h = testUI:MetricGrid(page, {
                    Title = false,
                    Items = {
                        {
                            Title = "Monthly recurring revenue",
                            Value = "$999,999",
                            Trend = "+14.2%",
                            Description = "Compared to last month",
                            Sparkline = { 2, 5, 3, 7, 6, 9, 8 },
                        },
                        { Title = "Active subscribers", Value = "4,892", Trend = "+8.4%" },
                        { Title = "Retention", Value = "118.6%", Trend = "+2.1%" },
                        { Title = "Churn", Value = "1.24%", Trend = "-0.4%" },
                    },
                })
                testWindow:SetSidebarCollapsed(false)
                local area = testUI.canvas.AbsoluteSize
                assert(area.X >= 1260, "viewport too narrow for 1240px KPI fixture")
                local identity = {}
                for _, o in ipairs(h.Root:GetDescendants()) do
                    if o.Name == "Metric" and o:IsA("GuiObject") then
                        identity[o] = true
                    end
                end
                assert(#(function()
                    local t = {}
                    for key in pairs(identity) do
                        table.insert(t, key)
                    end
                    return t
                end)() == 4, "initial KPI fixture cards missing")
                for _, fixture in ipairs({ { 1240, 4 }, { 760, 2 }, { 440, 1 } }) do
                    testWindow.Root.Size = UDim2.fromOffset(fixture[1], 440)
                    testWindow:MoveTo(area.X / 2, area.Y / 2)
                    frameWait()
                    frameWait()
                    local cards = {}
                    for _, o in ipairs(h.Root:GetDescendants()) do
                        if o.Name == "Metric" and o:IsA("GuiObject") then
                            table.insert(cards, o)
                        end
                    end
                    assert(#cards == 4, "KPI cards duplicated or missing")
                    for _, card in ipairs(cards) do
                        assert(identity[card], "KPI card rebuilt during reflow")
                    end
                    local top = math.huge
                    for _, card in ipairs(cards) do
                        top = math.min(top, card.AbsolutePosition.Y)
                    end
                    local topCount = 0
                    for i, card in ipairs(cards) do
                        if near(card.AbsolutePosition.Y, top) then
                            topCount += 1
                        end
                        log("KPI_CARD_GEOMETRY", {
                            width = fixture[1],
                            index = i,
                            windowSize = pair(testWindow.Root.AbsoluteSize),
                            windowPosition = pair(testWindow.Root.AbsolutePosition),
                            gridPos = pair(h.Root.AbsolutePosition),
                            gridSize = pair(h.Root.AbsoluteSize),
                            holderPos = pair(card.Parent.Parent.AbsolutePosition),
                            holderSize = pair(card.Parent.Parent.AbsoluteSize),
                            rowPos = pair(card.Parent.AbsolutePosition),
                            rowSize = pair(card.Parent.AbsoluteSize),
                            cardPos = pair(card.AbsolutePosition),
                            cardSize = pair(card.AbsoluteSize),
                            canvasPos = pair(page.CanvasPosition),
                            canvasSize = pair(page.AbsoluteCanvasSize),
                            viewport = pair(page.AbsoluteWindowSize),
                        })
                        assert(
                            inside(card, h.Root),
                            "KPI escapes grid; width=" .. fixture[1] .. " card=" .. i
                        )
                        for j = i + 1, #cards do
                            assert(noOverlap(card, cards[j]), "KPI cards overlap")
                        end
                        for _, o in ipairs(card:GetDescendants()) do
                            if textObject(o) and o.Text == "$999,999" then
                                assert(o.TextFits, "metric amount clipped")
                            end
                        end
                        local spark = card:FindFirstChild("MetricSparkline", true)
                        if spark then
                            local segments, diagonal = 0, 0
                            local srect = rect(spark)
                            assert(inside(spark, card), "sparkline outside metric card")
                            local value = assert(card:FindFirstChild("MetricValue", true))
                            assert(noOverlap(spark, value), "sparkline overlaps metric value")
                            for _, segment in ipairs(spark:GetChildren()) do
                                if segment.Name == "SparklineSegment" then
                                    segments += 1
                                    assert(
                                        segment.AbsoluteSize.Y <= 2.5 and segment.AbsoluteSize.Y > 0,
                                        "sparkline segment is not a thin line"
                                    )
                                    if math.abs(segment.Rotation) > 1 then
                                        diagonal += 1
                                    end
                                    local q = rect(segment)
                                    local a = math.rad(segment.Rotation)
                                    local cx, cy = (q.l + q.r) / 2, (q.t + q.b) / 2
                                    local ex = math.abs(math.cos(a)) * (q.r - q.l) / 2
                                        + math.abs(math.sin(a)) * (q.b - q.t) / 2
                                    local ey = math.abs(math.sin(a)) * (q.r - q.l) / 2
                                        + math.abs(math.cos(a)) * (q.b - q.t) / 2
                                    assert(
                                        cx - ex >= srect.l - 2
                                            and cx + ex <= srect.r + 2
                                            and cy - ey >= srect.t - 2
                                            and cy + ey <= srect.b + 2,
                                        "rotated sparkline escapes holder"
                                    )
                                end
                            end
                            assert(
                                segments == 6 and diagonal > 0,
                                "native sparkline contains missing/flat segments"
                            )
                            log("V6_SPARKLINE", {
                                window = fixture[1],
                                segments = segments,
                                diagonal = diagonal,
                                holder = pair(spark.AbsoluteSize),
                            })
                        end
                    end
                    assert(
                        topCount == fixture[2],
                        "wrong cards per row: " .. topCount .. " expected " .. fixture[2]
                    )
                    assert(area == testUI.canvas.AbsoluteSize, "viewport changed during reflow")
                    log("KPI_REFLOW", { width = fixture[1], columns = topCount, cards = #cards })
                end
                frameWait()
                assert(
                    page.AbsoluteCanvasSize.Y > page.AbsoluteWindowSize.Y,
                    "stacked KPI content cannot scroll"
                )
                local extent = page.AbsoluteCanvasSize.Y - page.AbsoluteWindowSize.Y
                page.CanvasPosition = Vector2.new(0, extent)
                frameWait()
                assert(page.CanvasPosition.Y > 0, "cannot scroll to stacked cards")
                page.CanvasPosition = Vector2.new(0, 0)
                testWindow.Root.Size = UDim2.fromOffset(1240, 440)
                frameWait()
                frameWait()
                for card in pairs(identity) do
                    assert(card.Parent and card:IsDescendantOf(h.Root), "KPI instance lost on return to wide")
                end
                h:Destroy()
                frameWait()
            end)
            check("V3 compact buttons and label bounds", function()
                local b = testUI:Button(page, { Text = "Export report", Size = "sm", Variant = "outline" })
                frameWait()
                assert(b.Root.AbsoluteSize.Y <= 32, "compact button too tall")
                assert(
                    b.Root.TextFits and b.Root.TextBounds.X + 12 <= b.Root.AbsoluteSize.X + 2,
                    "compact text/padding clipped"
                )
                log("COMPACT", { size = pair(b.Root.AbsoluteSize), textBounds = pair(b.Root.TextBounds) })
                b:Destroy()
            end)
            check("V3 launcher restores exact geometry and selection", function()
                if testWindow.Minimized then
                    testWindow:SetMinimized(false)
                    frameWait()
                end
                testWindow:SetVisible(true)
                testWindow.Root.Size = UDim2.fromOffset(580, 440)
                testWindow:MoveTo(330, 250)
                frameWait()
                local size, pos, selected =
                    testWindow.Root.Size, testWindow.Root.Position, testWindow.Selected
                log("LAUNCHER_BEFORE", {
                    visible = testWindow.Root.Visible,
                    minimized = testWindow.Minimized,
                    canvasSize = pair(testUI.canvas.AbsoluteSize),
                    rootSize = pair(testWindow.Root.AbsoluteSize),
                    rootPosition = pair(testWindow.Root.AbsolutePosition),
                    selected = selected and selected.Title,
                })
                assert(
                    testWindow.Root.Visible and not testWindow.Minimized,
                    "launcher fixture not expanded before test"
                )
                testWindow:SetMinimized(true)
                frameWait()
                local icon = testWindow.Launcher
                assert(icon, "launcher was not constructed")
                log("LAUNCHER_MINIMIZED", {
                    iconVisible = icon.Visible,
                    rootVisible = testWindow.Root.Visible,
                    isCanvasChild = icon.Parent == testUI.canvas,
                    iconParent = icon.Parent and icon.Parent.Name or "nil",
                    canvas = testUI.canvas.Name,
                    isMinimized = testWindow.Minimized,
                    savedVisible = testWindow._wasVisible,
                    iconSize = pair(icon.AbsoluteSize),
                    iconPosition = pair(icon.AbsolutePosition),
                    rootSize = pair(testWindow.Root.AbsoluteSize),
                    rootPosition = pair(testWindow.Root.AbsolutePosition),
                })
                assert(icon.Visible, "minimized launcher invisible")
                assert(not testWindow.Root.Visible, "minimized root remained visible")
                assert(icon.Parent == testUI.canvas, "launcher not parented to canvas")
                assert(
                    icon.AbsoluteSize == Vector2.new(48, 48) and inside(icon, testUI.canvas),
                    "launcher geometry"
                )
                local button = assert(testWindow.RestoreButton)
                local tile = assert(button:FindFirstChild("Tile"))
                assert(
                    button:IsA("ImageButton")
                        and button.AutoButtonColor == false
                        and button.BackgroundTransparency == 1,
                    "launcher does not use transparent non-dimming ImageButton"
                )
                assert(
                    button.ImageColor3 == Color3.new(1, 1, 1) and button.ImageTransparency == 0,
                    "launcher image tinted or dimmed"
                )
                assert(not icon:FindFirstChild("RestoreTooltip", true), "unexpected launcher hover tooltip")
                assert(tile.Visible and button.Image == "", "native launcher fallback absent")
                assert(testWindow:SetRestoreImage(123456789), "numeric ID rejected")
                assert(
                    button.Image == "rbxassetid://123456789" and not tile.Visible,
                    "numeric ID not normalized"
                )
                local builtin = "rbxasset://textures/ui/GuiImagePlaceholder.png"
                assert(
                    testWindow:SetRestoreImage(builtin) and button.Image == builtin and not tile.Visible,
                    "native URI not accepted"
                )
                assert(
                    not testWindow:SetRestoreImage("https://example.invalid/logo.png")
                        and button.Image == builtin,
                    "invalid URI altered current artwork"
                )
                assert(
                    testWindow:SetRestoreImage(nil) and button.Image == "" and tile.Visible,
                    "restore fallback failed"
                )
                log("V6_RESTORE_IMAGE", {
                    numeric = true,
                    nativeUri = true,
                    externalRejected = true,
                    fallback = true,
                    transparent = true,
                    tooltip = false,
                    note = "image assignment only; physical pointer tested separately in mock",
                })
                testWindow:SetMinimized(false)
                frameWait()
                log("LAUNCHER_RESTORED", {
                    rootVisible = testWindow.Root.Visible,
                    iconVisible = icon.Visible,
                    selectedSame = testWindow.Selected == selected,
                    sizeSame = testWindow.Root.Size == size,
                    positionSame = testWindow.Root.Position == pos,
                    actualSize = tostring(testWindow.Root.Size),
                    expectedSize = tostring(size),
                    actualPosition = tostring(testWindow.Root.Position),
                    expectedPosition = tostring(pos),
                })
                assert(
                    testWindow.Root.Visible and not icon.Visible and testWindow.Selected == selected,
                    "launcher restore visibility/selection mismatch"
                )
                assert(
                    testWindow.Root.Size == size and testWindow.Root.Position == pos,
                    "window size/position changed after restore"
                )
                log("LAUNCHER", {
                    iconSize = pair(icon.AbsoluteSize),
                    restored = true,
                    pointer = "separate structural mock, not physical input",
                })
            end)

            check("V4 gauge and treemap native bounds", function()
                testWindow.Root.Size = UDim2.fromOffset(900, 500)
                testWindow:SetSidebarCollapsed(false)
                frameWait()
                local gauge = testUI:GaugeChart(page, { Title = "Availability", Data = { 92 }, Height = 280 })
                local treemap = testUI:TreemapChart(page, {
                    Title = "Model usage",
                    Data = {
                        { label = "Claude", value = 50 },
                        { label = "GPT", value = 24 },
                        { label = "Gemini", value = 16 },
                        { label = "Other", value = 10 },
                    },
                    Height = 280,
                })
                local function rotatedInside(g, host)
                    local a, b = rect(g), rect(host)
                    local cx, cy = (a.l + a.r) / 2, (a.t + a.b) / 2
                    local rad = math.rad(g.Rotation)
                    local ex = math.abs(math.cos(rad)) * (a.r - a.l) / 2
                        + math.abs(math.sin(rad)) * (a.b - a.t) / 2
                    local ey = math.abs(math.sin(rad)) * (a.r - a.l) / 2
                        + math.abs(math.cos(rad)) * (a.b - a.t) / 2
                    return cx - ex >= b.l - 2
                        and cx + ex <= b.r + 2
                        and cy - ey >= b.t - 2
                        and cy + ey <= b.b + 2
                end
                for _, w in ipairs({ 900, 560 }) do
                    testWindow.Root.Size = UDim2.fromOffset(w, 500)
                    frameWait()
                    frameWait()
                    frameWait()
                    local plot = assert(gauge.Root:FindFirstChild("Plot"))
                    local arcs = 0
                    for _, o in ipairs(plot:GetDescendants()) do
                        if o.Name == "GaugeArc" or o.Name == "GaugeNeedle" or o.Name == "GaugePivot" then
                            arcs += 1
                            assert(rotatedInside(o, plot), "rotated gauge geometry clips at " .. o.Name)
                        elseif o.Name == "GaugeValue" then
                            assert(inside(o, plot) and o.TextFits, "gauge value clipped")
                        end
                    end
                    assert(arcs > 10, "missing gauge arc geometry")
                    local tplot = assert(treemap.Root:FindFirstChild("Plot"))
                    local tiles = {}
                    for _, o in ipairs(tplot:GetDescendants()) do
                        if o.Name == "TreemapTile" then
                            assert(inside(o, tplot), "treemap tile escapes plot")
                            for _, previous in ipairs(tiles) do
                                assert(noOverlap(previous, o), "treemap overlaps")
                            end
                            table.insert(tiles, o)
                            for _, label in ipairs(o:GetDescendants()) do
                                if label.Name == "TreemapLabel" or label.Name == "TreemapValue" then
                                    assert(inside(label, o), "treemap label escapes tile")
                                end
                            end
                        end
                    end
                    assert(#tiles == 4, "treemap fixture missing tiles")
                    log("V4_CHART_BOUNDS", { width = w, gaugeParts = arcs, tiles = #tiles })
                end
                gauge:Destroy()
                treemap:Destroy()
                frameWait()
            end)
            check("V12 grouped bars, native stepped depth, funnel stages and gauge status", function()
                local oldSize = testWindow.Root.Size
                testWindow:SetSidebarCollapsed(false)
                local function roInside(g, plot)
                    local a, b = rect(g), rect(plot)
                    local x, y = (a.l + a.r) / 2, (a.t + a.b) / 2
                    local t = math.rad(g.Rotation)
                    local ex = math.abs(math.cos(t)) * (a.r - a.l) / 2
                        + math.abs(math.sin(t)) * (a.b - a.t) / 2
                    local ey = math.abs(math.sin(t)) * (a.r - a.l) / 2
                        + math.abs(math.cos(t)) * (a.b - a.t) / 2
                    return x - ex >= b.l - 2 and x + ex <= b.r + 2 and y - ey >= b.t - 2 and y + ey <= b.b + 2
                end
                local bar = testUI:BarChart(page, {
                    Title = "Comparison",
                    Height = 300,
                    Data = {
                        Series = {
                            {
                                Name = "Actual",
                                Data = {
                                    { label = "Jul", value = 40 },
                                    { label = "Aug", value = 60 },
                                    { label = "Sep", value = 75 },
                                },
                            },
                            {
                                Name = "Target",
                                Data = {
                                    { label = "Jul", value = 50 },
                                    { label = "Aug", value = 55 },
                                    { label = "Sep", value = 70 },
                                },
                            },
                        },
                    },
                })
                local depth = testUI:DepthChart(page, {
                    Title = "Depth",
                    Height = 300,
                    Data = {
                        Bids = {
                            { label = "100.10", value = 18 },
                            { label = "100.00", value = 27 },
                            { label = "99.90", value = 49 },
                        },
                        Asks = {
                            { label = "100.20", value = 20 },
                            { label = "100.40", value = 39 },
                            { label = "100.50", value = 55 },
                        },
                    },
                })
                local funnel = testUI:FunnelChart(page, {
                    Title = "Funnel",
                    Height = 330,
                    Data = {
                        { label = "Visitors", value = 100 },
                        { label = "Trials", value = 68 },
                        { label = "Qualified", value = 45 },
                        { label = "Paid", value = 24 },
                    },
                })
                local gauge = testUI:GaugeChart(page, {
                    Title = "Capacity",
                    Subtitle = "Fixture",
                    Height = 280,
                    Unit = "%",
                    Value = 92,
                    Data = { 92 },
                    Min = 0,
                    Max = 100,
                    Thresholds = { 0.6, 0.8 },
                })
                local ok, err = xpcall(function()
                    for _, width in ipairs({ 900, 560 }) do
                        testWindow.Root.Size = UDim2.fromOffset(width, 550)
                        frameWait()
                        frameWait()
                        frameWait()
                        local bp = assert(bar.Root:FindFirstChild("Plot"))
                        local columns = {}
                        local legend = 0
                        for _, g in ipairs(bp:GetDescendants()) do
                            if g.Name == "BarColumn" then
                                assert(
                                    inside(g, bp) and g.AbsoluteSize.X > 0 and g.AbsoluteSize.Y > 0,
                                    "bar column escaped plot"
                                )
                                for _, other in ipairs(columns) do
                                    assert(noOverlap(g, other), "grouped columns overlap")
                                end
                                table.insert(columns, g)
                            elseif g.Name == "ChartLegendLabel" and g.Visible then
                                assert(inside(g, bp), "bar legend escaped plot")
                                legend += 1
                            end
                        end
                        assert(
                            #columns == 6 and legend == 2,
                            "grouped bars missing six columns / two legend series"
                        )
                        assert(bar:InspectPoint(2, 1))
                        local actual = bar:GetHover()
                        assert(bar:InspectPoint(2, 2))
                        local target = bar:GetHover()
                        assert(
                            actual.Value == 60
                                and target.Value == 55
                                and not actual.Interpolated
                                and not target.Interpolated
                                and actual.X ~= target.X
                                and #target.Series == 2
                                and target.Series[1].Value == 60
                                and target.Series[2].Value == 55,
                            "grouped column readout not exact two series"
                        )
                        bar:HideHover()
                        local dp = assert(depth.Root:FindFirstChild("Plot"))
                        local mid = assert(dp:FindFirstChild("DepthMidline", true))
                        local middle = mid.AbsolutePosition.X - dp.AbsolutePosition.X + mid.AbsoluteSize.X / 2
                        local steps, fill, sideLabels = 0, 0, 0
                        for _, g in ipairs(dp:GetDescendants()) do
                            if g.Name == "DepthStep" then
                                steps += 1
                                assert(roInside(g, dp), "rotated depth step escaped plot")
                            elseif g.Name == "DepthFill" then
                                fill += 1
                                assert(inside(g, dp), "depth fill escaped plot")
                            elseif g.Name == "DepthSideLabel" then
                                sideLabels += 1
                                assert(inside(g, dp), "depth label escaped")
                            end
                        end
                        assert(
                            steps >= 12 and fill >= 6 and sideLabels == 2,
                            "depth step/fill/side labels missing"
                        )
                        assert(depth:InspectPoint(1, 1))
                        local bid = depth:GetHover()
                        assert(depth:InspectPoint(1, 2))
                        local ask = depth:GetHover()
                        assert(
                            bid.X < middle
                                and ask.X > middle
                                and bid.Value == 18
                                and ask.Value == 20
                                and not bid.Interpolated
                                and not ask.Interpolated,
                            "depth uses wrong side or fake cumulative value"
                        )
                        depth:HideHover()
                        local fp = assert(funnel.Root:FindFirstChild("Plot"))
                        local stages = {}
                        for _, g in ipairs(fp:GetDescendants()) do
                            if g.Name == "FunnelStage" then
                                table.insert(stages, g)
                                assert(inside(g, fp), "funnel card escaped plot")
                            end
                        end
                        table.sort(stages, function(a, b)
                            return a.AbsolutePosition.Y < b.AbsolutePosition.Y
                        end)
                        assert(#stages == 4, "funnel stage cards missing")
                        for i, stage in ipairs(stages) do
                            local label = assert(stage:FindFirstChild("FunnelStageLabel"))
                            local value = assert(stage:FindFirstChild("FunnelStageValue"))
                            local track = assert(stage:FindFirstChild("FunnelTrack"))
                            local progress = assert(track:FindFirstChild("FunnelProgress"))
                            local fraction = ({ 1, 0.68, 0.45, 0.24 })[i]
                            assert(
                                inside(label, stage)
                                    and inside(value, stage)
                                    and noOverlap(label, value)
                                    and inside(track, stage)
                                    and inside(progress, track),
                                "funnel text/progress escaped stage"
                            )
                            assert(
                                math.abs(progress.AbsoluteSize.X - track.AbsoluteSize.X * fraction) <= 2,
                                "funnel progress is not actual ratio"
                            )
                            if i > 1 then
                                assert(noOverlap(stages[i - 1], stage), "funnel stage rows overlap")
                            end
                        end
                        local gs = assert(gauge.Root:FindFirstChild("GaugeStatus"))
                        local title = assert(gauge.Root:FindFirstChild("ChartTitle"))
                        local gp = assert(gauge.Root:FindFirstChild("Plot"))
                        local value = assert(gp:FindFirstChild("GaugeValue", true))
                        assert(
                            gs.Visible
                                and inside(gs, gauge.Root)
                                and noOverlap(gs, title)
                                and gs:FindFirstChild("GaugeStatusText").Text == "Critical"
                                and value.Text == "92%"
                                and inside(value, gp),
                            "gauge capacity/readout/status geometry incorrect"
                        )
                        log("V12_CHARTS", {
                            width = width,
                            groupedColumns = #columns,
                            barActual = actual.Value,
                            barTarget = target.Value,
                            depthBid = bid.Value,
                            depthAsk = ask.Value,
                            depthSteps = steps,
                            funnelStages = #stages,
                            gauge = value.Text,
                            status = gs.GaugeStatusText.Text,
                        })
                    end
                end, debug.traceback)
                bar:Destroy()
                depth:Destroy()
                funnel:Destroy()
                gauge:Destroy()
                testWindow.Root.Size = oldSize
                frameWait()
                assert(ok, err)
            end)
            check("V11 donut, radial, radar, heatmap and preserved candle native geometry", function()
                local oldSize = testWindow.Root.Size
                testWindow:SetSidebarCollapsed(false)
                local function roInside(g, plot)
                    local a, b = rect(g), rect(plot)
                    local x, y = (a.l + a.r) / 2, (a.t + a.b) / 2
                    local t = math.rad(g.Rotation)
                    local ex = math.abs(math.cos(t)) * (a.r - a.l) / 2
                        + math.abs(math.sin(t)) * (a.b - a.t) / 2
                    local ey = math.abs(math.sin(t)) * (a.r - a.l) / 2
                        + math.abs(math.cos(t)) * (a.b - a.t) / 2
                    return x - ex >= b.l - 2 and x + ex <= b.r + 2 and y - ey >= b.t - 2 and y + ey <= b.b + 2
                end
                local fixtures = {
                    {
                        "DonutChart",
                        {
                            Title = "Mix",
                            Data = {
                                { label = "Direct", value = 50 },
                                { label = "Organic", value = 30 },
                                { label = "Referral", value = 20 },
                            },
                        },
                    },
                    {
                        "RadialChart",
                        {
                            Title = "Quota",
                            Max = 100,
                            Unit = "%",
                            Data = {
                                { label = "Design", value = 82 },
                                { label = "Engineering", value = 64 },
                                { label = "Operations", value = 47 },
                            },
                        },
                    },
                    {
                        "RadarChart",
                        {
                            Title = "Skills",
                            Min = 0,
                            Max = 100,
                            Data = {
                                Series = {
                                    {
                                        Name = "Current",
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
                        },
                    },
                    {
                        "HeatmapChart",
                        {
                            Title = "Activity",
                            Columns = 4,
                            RowLabels = { "Mon", "Tue", "Wed" },
                            ColumnLabels = { "00", "06", "12", "18" },
                            Data = { { 1, 3, 9, 15 }, { 2, 5, 12, 14 }, { 2, 3, 8, 19 } },
                        },
                    },
                    {
                        "CandlestickChart",
                        {
                            Title = "Market activity",
                            Data = {
                                { label = "Mon", open = 30, high = 38, low = 25, close = 35, volume = 90 },
                                { label = "Tue", open = 35, high = 42, low = 29, close = 32, volume = 110 },
                                { label = "Wed", open = 32, high = 47, low = 29, close = 45, volume = 140 },
                            },
                        },
                    },
                }
                for _, fixture in ipairs(fixtures) do
                    local kind, opts = fixture[1], fixture[2]
                    opts.Height = 300
                    local h = testUI:Create(kind, page, opts)
                    for _, width in ipairs({ 900, 560 }) do
                        testWindow.Root.Size = UDim2.fromOffset(width, 500)
                        frameWait()
                        frameWait()
                        frameWait()
                        local plot = assert(h.Root:FindFirstChild("Plot"))
                        local counts = {}
                        local cells = {}
                        for _, g in ipairs(plot:GetDescendants()) do
                            if g:IsA("GuiObject") and g.Visible then
                                local name = g.Name
                                counts[name] = (counts[name] or 0) + 1
                                if
                                    name == "DonutArc"
                                    or name == "RadialArc"
                                    or name == "RadarGridLine"
                                    or name == "RadarSpoke"
                                    or name == "RadarPoint"
                                    or name == "RadarSeriesLine"
                                then
                                    assert(
                                        roInside(g, plot),
                                        "rotated plot art escapes " .. name .. " at width " .. width
                                    )
                                elseif
                                    name == "RadarAxisLabel"
                                    or name == "HeatmapRowLabel"
                                    or name == "HeatmapColumnLabel"
                                    or name == "HeatmapLegendSwatch"
                                then
                                    assert(inside(g, plot), "chart label/key escaped plot: " .. name)
                                    if g:IsA("TextLabel") and width == 900 then
                                        assert(g.TextFits, "wide chart axis label clipped: " .. g.Text)
                                    end
                                elseif name == "HeatmapCell" then
                                    assert(
                                        inside(g, plot) and g.AbsoluteSize.X > 0 and g.AbsoluteSize.Y > 0,
                                        "heatmap cell escaped plot"
                                    )
                                    for _, old in ipairs(cells) do
                                        assert(noOverlap(old, g), "heatmap cells overlap")
                                    end
                                    table.insert(cells, g)
                                end
                            end
                        end
                        if kind == "DonutChart" or kind == "RadialChart" then
                            local ring = assert(plot:FindFirstChild("RingCenter", true))
                            local prefix = kind == "DonutChart" and "Donut" or "Radial"
                            local value = assert(plot:FindFirstChild(prefix .. "CenterValue", true))
                            local caption = plot:FindFirstChild(prefix .. "CenterCaption", true)
                            assert(
                                value.TextXAlignment == Enum.TextXAlignment.Center
                                    and value.Visible
                                    and value.TextFits
                                    and inside(value, plot),
                                "ring center value missing, clipped or left-aligned"
                            )
                            local a, b = rect(ring), rect(value)
                            assert(
                                math.abs((a.l + a.r) - (b.l + b.r)) <= 4,
                                "ring center value not horizontally centered"
                            )
                            if caption and caption.Visible then
                                local q = rect(caption)
                                assert(
                                    caption.TextXAlignment == Enum.TextXAlignment.Center
                                        and inside(caption, plot)
                                        and caption.TextFits
                                        and noOverlap(value, caption),
                                    "ring caption clipped or overlaps value"
                                )
                                assert(
                                    math.abs((a.l + a.r) - (q.l + q.r)) <= 4
                                        and math.abs(
                                                (math.min(b.t, q.t) + math.max(b.b, q.b)) - (a.t + a.b)
                                            )
                                            <= 6,
                                    "ring text block not centered over circle"
                                )
                            else
                                assert(
                                    math.abs((a.t + a.b) - (b.t + b.b)) <= 6,
                                    "ring center value not vertically centered"
                                )
                            end
                            assert((counts[prefix .. "Arc"] or 0) > 10, "ring arc geometry missing")
                            log("V11_RING", {
                                kind = kind,
                                width = width,
                                ring = a,
                                value = b,
                                caption = caption and caption.Visible and rect(caption) or nil,
                                arcCount = counts[prefix .. "Arc"],
                            })
                        elseif kind == "RadarChart" then
                            assert(
                                (counts.RadarGridLine or 0) >= 15
                                    and (counts.RadarSpoke or 0) == 5
                                    and (counts.RadarPoint or 0) == 10
                                    and (counts.RadarSeriesLine or 0) >= 10,
                                "radar multi-series/polygon geometry missing"
                            )
                            if width == 900 then
                                assert((counts.RadarAxisLabel or 0) == 5, "wide radar axis labels missing")
                            end
                        elseif kind == "HeatmapChart" then
                            assert(#cells == 12, "heatmap matrix did not render all cells")
                            if width == 900 then
                                assert(
                                    (counts.HeatmapRowLabel or 0) == 3
                                        and (counts.HeatmapColumnLabel or 0) == 4
                                        and (counts.HeatmapLegendSwatch or 0) > 1,
                                    "wide heatmap labels/scale missing"
                                )
                            end
                        else
                            assert(h:InspectPoint(1), "existing candlestick inspection broke")
                            local state = h:GetHover()
                            assert(
                                state and state.Value == 35 and not state.Interpolated,
                                "candlestick no longer reports exact close"
                            )
                            h:HideHover()
                        end
                        log(
                            "V11_CHART_GEOMETRY",
                            { kind = kind, width = width, plot = rect(plot), counts = counts }
                        )
                    end
                    h:Destroy()
                    frameWait()
                end
                testWindow.Root.Size = oldSize
                frameWait()
            end)
            check("V4 workflow pause, add and replay", function()
                local added, paused = 0, 0
                local imageAsset = "rbxasset://textures/ui/GuiImagePlaceholder.png"
                local builds = 0
                local h = testUI:AgentProgress(page, {
                    Stages = {
                        {
                            Title = "Read",
                            Seconds = 1,
                            Summary = "Quick summary",
                            Detail = "Complete local detail",
                            Icon = "R",
                            Image = imageAsset,
                            RenderPreview = function(parent)
                                builds += 1
                                testUI:frame(parent, { Name = "QAPreview", Size = UDim2.fromScale(1, 1) })
                            end,
                        },
                        { Title = "Write", Seconds = 1, Summary = "Second step", Icon = "W" },
                    },
                    Simulate = false,
                    OnAddStage = function()
                        added += 1
                    end,
                    OnPause = function()
                        paused += 1
                    end,
                })
                frameWait()
                assert(
                    h.Root:FindFirstChild("WorkflowPause", true)
                        and h.Root:FindFirstChild("WorkflowAdd", true),
                    "workflow controls missing"
                )
                local img = assert(h.Root:FindFirstChild("WorkflowImage", true))
                local icon = assert(h.Root:FindFirstChild("WorkflowIcon", true))
                local detail = assert(h.Root:FindFirstChild("WorkflowFullDetail", true))
                local summary = assert(h.Root:FindFirstChild("WorkflowSummary", true))
                assert(h:Inspect(1))
                frameWait()
                assert(
                    h.InspectedStage == 1 and img.Visible and img.Image == imageAsset and not icon.Visible,
                    "image metadata not assigned"
                )
                assert(
                    summary.Text == "Quick summary"
                        and detail.Text == "Complete local detail"
                        and not detail.Visible,
                    "summary/full detail not separated"
                )
                local preview = assert(h.Root:FindFirstChild("WorkflowPreview", true))
                assert(
                    preview.Visible and preview:FindFirstChild("QAPreview", true) and builds == 1,
                    "preview not mounted once"
                )
                h:SetDetailExpanded(true)
                frameWait()
                assert(h.DetailExpanded and detail.Visible, "details do not expand")
                assert(h:Inspect(2))
                frameWait()
                assert(
                    h.InspectedStage == 2 and not img.Visible and icon.Visible and icon.Text == "W",
                    "icon fallback not restored"
                )
                assert(
                    not h.DetailExpanded and not detail.Visible and summary.Text == "Second step",
                    "details not reset for new stage"
                )
                assert(
                    not preview.Visible and not preview:FindFirstChild("QAPreview", true),
                    "previous stage preview retained"
                )
                assert(h:Inspect(1))
                frameWait()
                assert(
                    preview.Visible and preview:FindFirstChild("QAPreview", true) and builds == 2,
                    "preview failed rebuild on stage return"
                )
                h:Advance(0.5)
                assert(h.Progress > 0)
                h:SetPaused(true)
                local old = h.Progress
                assert(h:Advance(1) == false and h.Progress == old and h.Paused)
                h:AddStage({ Title = "Review", Seconds = 1 })
                assert(h.StageCount == 3 and added == 1)
                h:SetPaused(false)
                assert(paused >= 2)
                h:Advance(5)
                assert(h.Completed and h.Progress == 1)
                h:SetStage(1)
                assert(not h.Completed and h.Progress == 0)
                h:Destroy()
                frameWait()
                log("V5_WORKFLOW", {
                    pause = true,
                    add = true,
                    complete = true,
                    replay = true,
                    imageAssigned = true,
                    iconFallback = true,
                    detailsToggle = true,
                    previewLifecycle = true,
                    method = "public APIs; image assignment not delivery check",
                })
            end)

            check("V5 composer attachment and submit action", function()
                local submitted = nil
                local h = testUI:PromptComposer(page, {
                    Models = { "Local model" },
                    OnSubmit = function(text, attachments, model)
                        submitted = { text = text, attachments = attachments, model = model }
                    end,
                })
                local id =
                    h:AddAttachment({ Id = "qa-image", Name = "sample.png", Kind = "Image", Progress = 0.5 })
                assert(id == "qa-image", "attachment not added")
                assert(h:SetAttachmentProgress(id, 1), "attachment progress action failed")
                local extra = h:AddAttachment({ Id = "qa-csv", Name = "sample.csv", Kind = "CSV" })
                assert(extra and h:RemoveAttachment(extra), "remove attachment failed")
                h.Input.Text = "Check the fictional workspace"
                h:Submit()
                frameWait()
                assert(
                    submitted and submitted.text == "Check the fictional workspace",
                    "submit callback not dispatched"
                )
                assert(
                    #submitted.attachments == 1
                        and submitted.attachments[1].Id == id
                        and submitted.attachments[1].Progress == 1,
                    "attachment state lost"
                )
                assert(h.Input.Text == "", "composer did not clear submitted prompt")
                h:Destroy()
                frameWait()
                log("V5_COMPOSER", { attachmentAdd = true, progress = true, remove = true, submit = true })
            end)

            check("V6 invisible four-corner resize and maximize geometry", function()
                local w = testWindow
                if w.Minimized then
                    w:SetMinimized(false)
                    frameWait()
                end
                if w.Maximized then
                    w:SetMaximized(false)
                    frameWait()
                end
                w:SetVisible(true)
                w.Root.Size = UDim2.fromOffset(760, 440)
                frameWait()
                local area = testUI.canvas.AbsoluteSize
                w:MoveTo(area.X / 2, area.Y / 2)
                frameWait()
                local cornerCount = 0
                local r = rect(w.Root)
                for _, entry in ipairs({
                    { "TopLeft", -1, -1 },
                    { "TopRight", 1, -1 },
                    { "BottomLeft", -1, 1 },
                    { "BottomRight", 1, 1 },
                }) do
                    local name, xsign, ysign = entry[1], entry[2], entry[3]
                    local g = assert(w.ResizeHandles[name], "missing " .. name)
                    local box = rect(g)
                    cornerCount += 1
                    assert(
                        g:IsA("TextButton")
                            and g.Visible
                            and g.Active
                            and g.Text == ""
                            and g.BackgroundTransparency == 1
                            and not g.AutoButtonColor,
                        "corner must be invisible and interactive: " .. name
                    )
                    assert(
                        g.AbsoluteSize.X >= 12
                            and g.AbsoluteSize.Y >= 12
                            and g.AbsoluteSize.X <= 36
                            and g.AbsoluteSize.Y <= 36,
                        "corner hit target unexpected size"
                    )
                    assert(inside(g, w.Root), "corner escapes outer window")
                    assert(
                        (xsign < 0 and box.l - r.l <= 12 or xsign > 0 and r.r - box.r <= 12)
                            and (ysign < 0 and box.t - r.t <= 12 or ysign > 0 and r.b - box.b <= 12),
                        "hit area is not anchored at " .. name
                    )
                    log("V6_RESIZE_CORNER", {
                        name = name,
                        root = r,
                        grip = box,
                        alpha = g.BackgroundTransparency,
                        active = g.Active,
                        visible = g.Visible,
                    })
                end
                assert(
                    cornerCount == 4 and w.ResizeHandle == w.ResizeHandles.BottomRight,
                    "four-corner resize aliases missing"
                )
                local size, pos, selected = w.Root.Size, w.Root.Position, w.Selected
                assert(w.MaximizeButton and w.MaximizeButton.Visible, "maximize control missing")
                w:SetMaximized(true)
                frameWait()
                frameWait()
                local function maxBounds()
                    local q = rect(w.Root)
                    local v = rect(testUI.canvas)
                    assert(
                        w.Maximized
                            and near(q.l, v.l + 8)
                            and near(q.r, v.r - 8)
                            and near(q.t, v.t + 8)
                            and near(q.b, v.b - 8),
                        "maximize does not fill safe viewport"
                    )
                    return q, v
                end
                local maxRect, viewport = maxBounds()
                for _, grip in pairs(w.ResizeHandles) do
                    assert(not grip.Active and not grip.Visible, "maximized grip still active")
                end
                assert(not w.DragHandle.Active, "maximized drag strip still active")
                assert(w.Selected == selected, "maximize changed tab")
                w:SetMinimized(true)
                frameWait()
                assert(
                    w.Minimized and w.Maximized and not w.Root.Visible and w.Launcher.Visible,
                    "minimize from maximized state failed"
                )
                w:SetMinimized(false)
                frameWait()
                frameWait()
                maxBounds()
                assert(w.Root.Visible and not w.Launcher.Visible, "maximized restoration visibility")
                w:SetMaximized(false)
                frameWait()
                frameWait()
                assert(
                    not w.Maximized
                        and w.Root.Size == size
                        and w.Root.Position == pos
                        and w.Selected == selected,
                    "normal size/position/tab failed exact restore"
                )
                for _, grip in pairs(w.ResizeHandles) do
                    assert(grip.Active and grip.Visible, "normal grip not restored")
                end
                log("V6_MAXIMIZE", {
                    maxRect = maxRect,
                    viewport = viewport,
                    restored = true,
                    minimizeFromMax = true,
                    note = "native geometry/API; physical pointer only in structural fixture",
                })
            end)

            check("V7 native Kanban move, filtering and local creation", function()
                local moves, added = 0, 0
                local h = testUI:KanbanBoard(page, {
                    Columns = { "Queued", "In progress", "Shipped" },
                    Items = {
                        { Id = "a", Title = "Review UI", Category = "Design", Column = "Queued" },
                        {
                            Id = "b",
                            Title = "Review tests",
                            Category = "QA [literal]",
                            Column = "In progress",
                        },
                    },
                    OnMove = function(id, lane)
                        assert(id == "a" and lane == "Shipped")
                        moves += 1
                    end,
                    OnAdd = function()
                        added += 1
                    end,
                })
                frameWait()
                local function countVisible()
                    local n = 0
                    for _, obj in ipairs(h.Root:GetDescendants()) do
                        if obj.Name == "KanbanTask" and obj.Visible and obj.Parent.Visible then
                            n += 1
                        end
                    end
                    return n
                end
                assert(countVisible() == 2, "Kanban initial cards")
                assert(
                    h:Move("a", "Shipped") and moves == 1 and h:GetItems()[1].Column == "Shipped",
                    "direct lane move failed"
                )
                assert(not h:Move("none", "Queued") and not h:Move("a", "missing"), "invalid move accepted")
                h:SetQuery("[literal]")
                frameWait()
                assert(countVisible() == 1, "literal category filtering failed")
                h:SetQuery("")
                assert(h:SetLaneFilter("Shipped"))
                frameWait()
                assert(countVisible() == 1, "lane filtering failed")
                h:SetLaneFilter(nil)
                assert(
                    h:Add({ Id = "c", Title = "New QA task", Column = "Queued" }) == "c"
                        and added == 1
                        and not h:Add({ Id = "c", Title = "Duplicate" }),
                    "create or duplicate handling failed"
                )
                frameWait()
                assert(countVisible() == 3, "new task not visible")
                local copy = h:GetItems()
                copy[1].Column = "Invalid"
                assert(h:GetItems()[1].Column == "Shipped", "Kanban get leaked state")
                h:Destroy()
                frameWait()
                log(
                    "V7_KANBAN",
                    { move = true, literalFilter = true, laneFilter = true, create = true, copy = true }
                )
            end)
            check("V7 chart timeframe and header layout", function()
                local selected
                local chart = testUI:LineChart(page, {
                    Title = "Fictional chart",
                    Subtitle = "Comparison",
                    Metric = "$123,456",
                    Trend = "+5.2%",
                    Height = 300,
                    Timeframes = {
                        ["7D"] = {
                            Series = {
                                { Name = "Current", Data = { 1, 3, 2, 5 } },
                                { Name = "Previous", Data = { 1, 2, 2, 3 } },
                            },
                        },
                        ["30D"] = {
                            Series = {
                                { Name = "Current", Data = { 2, 4, 3, 6, 5, 8 } },
                                { Name = "Previous", Data = { 1, 2, 3, 4, 4, 5 } },
                            },
                        },
                    },
                    DefaultTimeframe = "7D",
                    OnTimeframeChanged = function(v)
                        selected = v
                    end,
                })
                frameWait()
                frameWait()
                local title = assert(chart.Root:FindFirstChild("ChartTitle", true))
                local group = assert(chart.Root:FindFirstChild("TimeframeGroup", true))
                local controls = 0
                for _, obj in ipairs(group:GetChildren()) do
                    if obj.Name == "ChartTimeframe" then
                        controls += 1
                        assert(inside(obj, group), "timeframe outside group")
                    end
                end
                assert(controls == 2 and noOverlap(title, group), "chart title and timeframe overlap")
                chart:SetTimeframe("30D")
                frameWait()
                frameWait()
                assert(selected == "30D", "timeframe did not dispatch callback")
                local plot = assert(chart.Root:FindFirstChild("Plot"))
                assert(#plot:GetDescendants() > 10, "timeframe plot missing geometry")
                chart:Destroy()
                frameWait()
                log(
                    "V7_CHART_TIMEFRAME",
                    { headerNonOverlap = true, controls = controls, callback = selected }
                )
            end)
            check("V10 expanded native icon catalog and actual button/tab artwork", function()
                local names = testUI:GetIcons()
                assert(
                    #names >= 35
                        and testUI:HasIcon("terminal")
                        and testUI:HasIcon("shield")
                        and not testUI:HasIcon("missing-icon"),
                    "native icon catalog incomplete"
                )
                names[1] = "mutated"
                assert(testUI:GetIcons()[1] ~= "mutated", "icon catalog returned mutable internal list")
                local w = testUI:CreateWindow({
                    Title = "Native icon fixture",
                    Size = UDim2.fromOffset(700, 480),
                    LoadAvatar = false,
                })
                local t = w:AddTab({ Title = "Terminal", IconName = "terminal" })
                local b = testUI:Button(t.Content, { Text = "Security", Icon = "shield", Width = 130 })
                frameWait()
                frameWait()
                local terminal = assert(t.IconObject)
                local shield = assert(b.Root:FindFirstChild("Icon_shield", true))
                assert(
                    terminal.Name == "Icon_terminal"
                        and terminal.AbsoluteSize.X == 16
                        and terminal.AbsoluteSize.Y == 16
                        and inside(terminal, t.Button),
                    "terminal icon missing/escapes tab"
                )
                assert(
                    shield.AbsoluteSize.X == 16
                        and shield.AbsoluteSize.Y == 16
                        and inside(shield, b.Root)
                        and #shield:GetDescendants() > 0,
                    "shield icon missing/escapes button"
                )
                log("V10_ICON_CATALOG", {
                    count = #testUI:GetIcons(),
                    terminal = true,
                    shield = true,
                    unknownRejected = true,
                    copy = true,
                })
                w:Destroy()
                frameWait()
            end)
            check("V10 brand and per-tab custom Roblox icon configuration", function()
                local w = testUI:CreateWindow({
                    Title = "Icon fixture",
                    Size = UDim2.fromOffset(700, 480),
                    LoadAvatar = false,
                    BrandImage = 12345678,
                })
                local a = w:AddTab({ Title = "Native fallback", IconName = "home", IconImage = 23456789 })
                local b = w:AddTab({ Title = "Second tab", IconName = "workflow" })
                frameWait()
                frameWait()
                local ok, err = xpcall(function()
                    local brand = assert(w.Brand)
                    local image = assert(w.BrandImage)
                    local native = brand:FindFirstChild("EtherealMark", true)
                    assert(
                        image.Visible
                            and image.Image == "rbxassetid://12345678"
                            and inside(image, brand)
                            and (not native or not native.Visible),
                        "initial brand image/fallback wrong"
                    )
                    assert(
                        a.IconImageObject
                            and a.IconImageObject.Visible
                            and a.IconImageObject.Image == "rbxassetid://23456789",
                        "initial tab image wrong"
                    )
                    assert(
                        not w:SetBrandImage("https://example.com/invalid.png")
                            and image.Image == "rbxassetid://12345678",
                        "external brand URI accepted or changed state"
                    )
                    assert(
                        not a:SetIconImage("https://example.com/invalid.png")
                            and a.IconImageObject.Image == "rbxassetid://23456789",
                        "external tab URI accepted or changed state"
                    )
                    assert(w:SetBrandImage("rbxassetid://98765432"))
                    frameWait()
                    assert(w.BrandImage.Image == "rbxassetid://98765432", "native brand URI not applied")
                    assert(a:SetIconImage("rbxassetid://87654321"))
                    frameWait()
                    assert(a.IconImageObject.Image == "rbxassetid://87654321", "native tab URI not applied")
                    for _, collapsed in ipairs({ false, true }) do
                        w:SetSidebarCollapsed(collapsed)
                        frameWait()
                        assert(
                            a.IconImageObject.Visible and inside(a.IconImageObject, a.Button),
                            "tab icon escapes navigation button"
                        )
                        assert(
                            a.IconImageObject.AbsoluteSize.X > 0 and a.IconImageObject.AbsoluteSize.Y > 0,
                            "tab icon size missing"
                        )
                    end
                    assert(w:SetBrandImage(nil))
                    frameWait()
                    native = assert(brand:FindFirstChild("EtherealMark", true))
                    assert(
                        native.Visible and (not w.BrandImage or not w.BrandImage.Visible),
                        "brand reset did not restore default mark"
                    )
                    assert(a:SetIconImage(nil))
                    frameWait()
                    assert(
                        a.IconObject
                            and a.IconObject.Visible
                            and (not a.IconImageObject or not a.IconImageObject.Visible),
                        "tab reset did not restore native icon"
                    )
                    assert(w:SelectTab(b) and w:SelectTab(a), "configuration broke tab navigation")
                    log("V10_BRAND_TAB_ICONS", {
                        brand = true,
                        tab = true,
                        invalidRejected = true,
                        nativeUri = true,
                        expandedCollapsed = true,
                        fallback = true,
                        note = "Roblox asset assignment verified; image availability depends on Roblox asset access",
                    })
                end, debug.traceback)
                w:Destroy()
                frameWait()
                assert(ok, err)
            end)
            check("V11 perceptible window transitions and window-centered close confirmation", function()
                local oldMotion = testUI.ReducedMotion
                local closed = 0
                local w = testUI:CreateWindow({
                    Title = "Transition fixture",
                    Size = UDim2.fromOffset(600, 480),
                    LoadAvatar = false,
                    OnClose = function()
                        closed += 1
                    end,
                })
                local t = w:AddTab({ Title = "Fixture" })
                frameWait()
                frameWait()
                local ok, err = xpcall(function()
                    local originalSize, originalPosition = w.Root.Size, w.Root.Position
                    testUI:SetReducedMotion(false)
                    frameWait()
                    w:SetMinimized(true)
                    assert(
                        w.Minimized and not w.Root.Visible and w.Launcher.Visible,
                        "minimize did not commit final native state"
                    )
                    local first = assert(w._transition)
                    assert(
                        first.Name == "WindowTransition" and not first.Active,
                        "minimize outline missing or intercepts input"
                    )
                    local minStart = first.Size.X.Offset
                    task.wait(0.12)
                    local minMid = first.Size.X.Offset
                    assert(
                        w._transition == first and first.Parent and minMid < minStart - 1 and minMid > 48 + 1,
                        "minimize animation not perceptible/intermediate"
                    )
                    w:SetMinimized(false)
                    assert(
                        first.Parent == nil
                            and w._transition
                            and w._transition ~= first
                            and w.Root.Visible
                            and not w.Launcher.Visible,
                        "rapid restore did not cancel previous outline"
                    )
                    assert(
                        w.Root.Size == originalSize
                            and w.Root.Position == originalPosition
                            and w.Selected == t,
                        "restore exact geometry/selection changed"
                    )
                    task.wait(0.4)
                    frameWait()
                    assert(not w._transition, "restore transition not removed")
                    w:SetMaximized(true)
                    local maxGhost = assert(w._transition)
                    local maxStart = maxGhost.Size
                    local maxPosition = maxGhost.Position
                    task.wait(0.12)
                    assert(
                        w.Maximized
                            and not w.DragHandle.Active
                            and w._transition == maxGhost
                            and (maxGhost.Size ~= maxStart or maxGhost.Position ~= maxPosition),
                        "maximize did not commit state/perceptible intermediate motion"
                    )
                    testUI:SetReducedMotion(true)
                    frameWait()
                    assert(
                        not w._transition and maxGhost.Parent == nil,
                        "reduce motion did not cancel active outline"
                    )
                    w:SetMaximized(false)
                    assert(
                        not w._transition
                            and w.Root.Size == originalSize
                            and w.Root.Position == originalPosition,
                        "reduced-motion unmaximize failed exact restore"
                    )
                    testUI:SetReducedMotion(false)
                    w:SetMinimized(true)
                    local ghost = assert(w._transition)
                    w:SetVisible(false)
                    frameWait()
                    assert(not w._transition and ghost.Parent == nil, "hide did not cancel transition")
                    w:SetVisible(true)
                    w:SetMinimized(false)
                    task.wait(0.4)
                    frameWait()
                    local function checkCloseCenter(dialog, phase)
                        task.wait(0.22)
                        frameWait()
                        local card = assert(dialog._portalCard)
                        local bounds, root, popup = rect(testUI.overlay), rect(w.Root), rect(card)
                        local pw, ph = popup.r - popup.l, popup.b - popup.t
                        local x = math.clamp(
                            (root.l + root.r - pw) / 2,
                            bounds.l + 6,
                            math.max(bounds.l + 6, bounds.r - pw - 6)
                        )
                        local y = math.clamp(
                            (root.t + root.b - ph) / 2,
                            bounds.t + 6,
                            math.max(bounds.t + 6, bounds.b - ph - 6)
                        )
                        log("V11_CLOSE_CENTER", {
                            phase = phase,
                            window = root,
                            popup = popup,
                            viewport = bounds,
                            expected = {
                                x,
                                y,
                            },
                        })
                        assert(
                            inside(card, testUI.overlay)
                                and math.abs(popup.l - x) <= 2
                                and math.abs(popup.t - y) <= 2,
                            "close confirmation not centered inside current window"
                        )
                    end
                    w.Root.Size = UDim2.fromOffset(650, 500)
                    w:MoveTo(0, 0)
                    frameWait()
                    frameWait()
                    assert(w:RequestClose())
                    frameWait()
                    local dialog = assert(w.CloseDialog)
                    assert(
                        dialog:IsOpen() and w.Root.Visible and closed == 0,
                        "close immediately affected visible window"
                    )
                    checkCloseCenter(dialog, "resized/moved")
                    assert(not w:RequestClose(), "repeated close created duplicate confirmation")
                    w:CancelClose()
                    frameWait()
                    assert(
                        not dialog:IsOpen() and w.Root.Visible and closed == 0 and not w:ConfirmClose(),
                        "cancel did not preserve window or confirm guard"
                    )
                    w:SetMaximized(true)
                    task.wait(0.4)
                    frameWait()
                    assert(w:RequestClose() and w.CloseDialog == dialog)
                    frameWait()
                    checkCloseCenter(dialog, "maximized")
                    assert(w:ConfirmClose(), "confirmed close request rejected")
                    task.wait(0.5)
                    frameWait()
                    assert(
                        closed == 1 and not w.Root.Visible and not dialog:IsOpen(),
                        "confirmed close did not finish once"
                    )
                    assert(not w:ConfirmClose() and closed == 1, "duplicate confirm dispatched close twice")
                    local bypass = 0
                    local other = testUI:CreateWindow({
                        Title = "Bypass",
                        CloseConfirm = false,
                        DestroyOnClose = true,
                        LoadAvatar = false,
                        OnClose = function()
                            bypass += 1
                        end,
                    })
                    task.wait(0.5)
                    frameWait()
                    assert(other:RequestClose(), "explicit close-confirm bypass rejected")
                    task.wait(0.5)
                    frameWait()
                    assert(
                        bypass == 1 and not other.Root and not other:RequestClose(),
                        "explicit close-confirm bypass or destroy path failed"
                    )
                    log("V11_WINDOW_TRANSITION_CLOSE", {
                        minimize = true,
                        midpointObserved = true,
                        minStart = minStart,
                        minMid = minMid,
                        closeWindowCentered = true,
                        restore = true,
                        rapidCancel = true,
                        maximize = true,
                        reducedMotion = true,
                        hideCancel = true,
                        cancel = true,
                        confirm = true,
                        callbackOnce = true,
                        bypassDestroy = true,
                        method = "native state and public APIs; click signal tested structurally",
                    })
                end, debug.traceback)
                w:Destroy()
                testUI:SetReducedMotion(oldMotion)
                frameWait()
                assert(ok, err)
            end)
            check("V12 actual window entrance, dismiss, interruption and stable chart layout", function()
                local oldMotion = testUI.ReducedMotion
                testUI:SetReducedMotion(false)
                local closed = 0
                local w = testUI:CreateWindow({
                    Title = "Visibility fixture",
                    Size = UDim2.fromOffset(700, 500),
                    Position = UDim2.fromScale(0.5, 0.5),
                    LoadAvatar = false,
                    OnClose = function()
                        closed += 1
                    end,
                })
                local tab = w:AddTab({ Title = "Chart" })
                local chart = testUI:AreaChart(
                    tab.Content,
                    { Title = "Static plot during motion", Data = { 10, 27, 21, 43, 39 }, Height = 260 }
                )
                local function shield()
                    return w.Root and w.Root:FindFirstChild("WindowVisibilityShield")
                end
                local function noShield()
                    local s = shield()
                    return (not s or not s.Visible or not s.Active)
                        and not w.Root:GetAttribute("EtherealVisibilityLocked")
                end
                local function motionSample(direction, side)
                    local state = assert(w._visibilityMotion, "actual window has no visibility transition")
                    assert(
                        state.Direction == direction and w.Root.Visible,
                        "logical visibility prematurely changed native render"
                    )
                    local s = assert(shield())
                    assert(
                        s.Visible
                            and s.Active
                            and not s.Selectable
                            and s.ZIndex >= 1000
                            and w.Root:GetAttribute("EtherealVisibilityLocked") == true,
                        "visibility animation not blocking pointer input"
                    )
                    local start = w.Root.Position
                    local size = w.Root.Size
                    task.wait(0.08)
                    local mid = w.Root.Position
                    assert(
                        w._visibilityMotion == state
                            and w.Root.Visible
                            and size == w.Root.Size
                            and mid ~= start,
                        "native root did not visibly slide with stable size"
                    )
                    assert(
                        inside(s, w.Root) and s.AbsoluteSize == w.Root.AbsoluteSize,
                        "input shield does not cover window"
                    )
                    local rest = state.RestPosition
                    assert(
                        mid.Y.Offset ~= rest.Y.Offset or mid.Y.Scale ~= rest.Y.Scale,
                        "animation already jumped to final position"
                    )
                    log("V12_VISIBILITY_SAMPLE", {
                        direction = direction,
                        fixture = side,
                        start = { start.X.Scale, start.X.Offset, start.Y.Scale, start.Y.Offset },
                        mid = { mid.X.Scale, mid.X.Offset, mid.Y.Scale, mid.Y.Offset },
                        rest = { rest.X.Scale, rest.X.Offset, rest.Y.Scale, rest.Y.Offset },
                        duration = state.Duration,
                        shield = true,
                        size = pair(w.Root.AbsoluteSize),
                    })
                    return rest
                end
                local ok, err = xpcall(function()
                    assert(w:IsVisible(), "new window logical visible state false")
                    local rest = motionSample("opening", "initial creation")
                    task.wait(0.38)
                    frameWait()
                    assert(
                        w:IsVisible()
                            and w.Root.Visible
                            and not w._visibilityMotion
                            and w.Root.Position == rest
                            and noShield(),
                        "entrance did not settle exact geometry or unblock input"
                    )
                    local plot = assert(chart.Root:FindFirstChild("Plot"))
                    local beforeSize = plot.AbsoluteSize
                    local rootSize = w.Root.Size
                    local initial = {}
                    for _, node in ipairs(plot:GetDescendants()) do
                        initial[node] = true
                    end
                    local function chartStable()
                        assert(
                            plot.AbsoluteSize == beforeSize and w.Root.Size == rootSize,
                            "visibility motion resized chart or root"
                        )
                        local count = 0
                        for _, node in ipairs(plot:GetDescendants()) do
                            assert(initial[node], "visibility movement rebuilt chart plot")
                            count += 1
                        end
                        local original = 0
                        for node in pairs(initial) do
                            assert(node.Parent, "visibility movement destroyed chart plot element")
                            original += 1
                        end
                        assert(count == original, "visibility movement changed chart nodes")
                    end
                    assert(w:RequestClose())
                    frameWait()
                    local dialog = assert(w.CloseDialog)
                    assert(dialog:IsOpen() and w.Root.Visible and closed == 0)
                    assert(
                        w:ConfirmClose() and closed == 1 and not w:IsVisible() and not dialog:IsOpen(),
                        "confirmed exit logical state or callback timing wrong"
                    )
                    motionSample("closing", "confirmed X")
                    chartStable()
                    assert(
                        not w:ConfirmClose() and not w:RequestClose() and closed == 1,
                        "confirm repeated callback during dismissal"
                    )
                    assert(
                        not tab.Button.Interactable and not tab.Button.Selectable,
                        "dismissed navigation remains interactable"
                    )
                    w.Search:Open()
                    assert(not w.Search:IsOpen(), "dismissal opened an underlying search portal")
                    w:SetVisible(true)
                    assert(w:IsVisible())
                    motionSample("opening", "interrupted close/reopen")
                    chartStable()
                    task.wait(0.38)
                    frameWait()
                    assert(
                        not w._visibilityMotion and w.Root.Visible and w.Root.Position == rest and noShield(),
                        "reopen did not restore exact rest geometry/unblock input"
                    )
                    assert(
                        tab.Button.Interactable and tab.Button.Selectable,
                        "reopen failed to restore control interactivity"
                    )
                    chartStable()
                    assert(w:RequestClose())
                    frameWait()
                    assert(w:ConfirmClose() and closed == 2 and not w:IsVisible())
                    motionSample("closing", "final confirmed X")
                    chartStable()
                    task.wait(0.32)
                    frameWait()
                    assert(
                        not w._visibilityMotion
                            and not w.Root.Visible
                            and not w:IsVisible()
                            and w.Root.Position == rest
                            and noShield(),
                        "actual exit did not finish/hide/restore stable position"
                    )
                    chartStable()
                    testUI:SetReducedMotion(true)
                    w:SetVisible(true)
                    assert(
                        w:IsVisible()
                            and w.Root.Visible
                            and not w._visibilityMotion
                            and w.Root.Position == rest
                            and noShield(),
                        "reduced-motion opening was not immediate"
                    )
                    w:SetVisible(false)
                    assert(
                        not w:IsVisible() and not w.Root.Visible and not w._visibilityMotion,
                        "reduced-motion closing was not immediate"
                    )
                    testUI:SetReducedMotion(false)
                    local destroyed = 0
                    local d = testUI:CreateWindow({
                        Title = "Destroy close fixture",
                        LoadAvatar = false,
                        Size = UDim2.fromOffset(600, 440),
                        DestroyOnClose = true,
                        CloseConfirm = false,
                        OnClose = function()
                            destroyed += 1
                        end,
                    })
                    task.wait(0.38)
                    frameWait()
                    assert(
                        d:RequestClose() and destroyed == 1 and d.Root and not d:IsVisible(),
                        "DestroyOnClose did not defer actual destruction until exit"
                    )
                    task.wait(0.32)
                    frameWait()
                    assert(
                        not d.Root and destroyed == 1 and not d:RequestClose(),
                        "DestroyOnClose exit cleanup/callback repeat"
                    )
                    log("V12_VISIBILITY", {
                        entry = true,
                        confirmedExit = true,
                        interruption = true,
                        stablePlot = true,
                        reducedMotion = true,
                        callbackOncePerConfirmation = true,
                        shield = true,
                        destroyOnClose = true,
                    })
                end, debug.traceback)
                w:Destroy()
                testUI:SetReducedMotion(oldMotion)
                frameWait()
                assert(ok, err)
            end)
            check("V12 command disclosure and result arrows retain right gutter at narrow widths", function()
                for _, width in ipairs({ 420, 260, 170 }) do
                    local h = testUI:CommandPalette(page, {
                        Title = "Command bounds",
                        Width = width,
                        Height = 260,
                        CollapsibleGroups = true,
                        Options = {
                            {
                                Label = "Long local function name",
                                Group = "Workspace operations",
                                Path = "Workspace › Local function",
                                Description = "Fictional result",
                            },
                        },
                    })
                    frameWait()
                    h:Open()
                    frameWait()
                    frameWait()
                    local popup = assert(h._portalCard)
                    local group = assert(popup:FindFirstChild("CommandGroup", true))
                    local result = assert(popup:FindFirstChild("CommandResult", true))
                    local function inspect(row, arrow, label)
                        local r, a, l = rect(row), rect(arrow), rect(label)
                        assert(
                            inside(arrow, row)
                                and inside(label, row)
                                and math.abs(r.r - a.r - 4) <= 1
                                and a.r - a.l == 20
                                and l.r <= a.l + 1,
                            "command arrow/glyph right gutter or text containment incorrect"
                        )
                        return r, a, l
                    end
                    local gr, ga, gl = inspect(
                        group,
                        assert(group:FindFirstChild("CommandGroupChevron")),
                        assert(group:FindFirstChild("CommandGroupLabel"))
                    )
                    local rr, ra, rl = inspect(
                        result,
                        assert(result:FindFirstChild("CommandNavigateArrow")),
                        assert(result:FindFirstChild("CommandLabel"))
                    )
                    assert(math.abs(ga.r - ra.r) <= 2, "group and result glyph right edges differ")
                    log("V12_COMMAND_ARROW_BOUNDS", {
                        width = width,
                        group = gr,
                        groupArrow = ga,
                        groupLabel = gl,
                        result = rr,
                        resultArrow = ra,
                        resultLabel = rl,
                    })
                    h:Close()
                    h:Destroy()
                    frameWait()
                end
            end)
            check("V10 registered function lifecycle, lazy target focus and removed entry guard", function()
                local w = testUI:CreateWindow({
                    Title = "Indexed functions",
                    Size = UDim2.fromOffset(720, 480),
                    LoadAvatar = false,
                })
                local a = w:AddTab({ Title = "Home" })
                local b = w:AddTab({
                    Title = "Target",
                    Build = function(tab)
                        for i = 1, 14 do
                            testUI:Button(tab.Content, { Text = "Before target " .. i })
                        end
                        tab.ActionTarget = testUI:Button(tab.Content, { Text = "Indexed action" }).Root
                        tab.ActionTarget.Name = "IndexedNativeTarget"
                        for i = 1, 8 do
                            testUI:Button(tab.Content, { Text = "After target " .. i })
                        end
                    end,
                })
                local c = w:AddTab({
                    Title = "Unrelated",
                    Build = function()
                        error("unrelated lazy tab built")
                    end,
                })
                local calls = 0
                local resolved
                local oldFocus = game:GetService("GuiService").SelectedObject
                local ok, err = xpcall(function()
                    local e = assert(b:RegisterSearchItem({
                        Label = "Indexed action",
                        Path = "Target / Section",
                        Keywords = { "example", "focused" },
                        ResolveTarget = function(tab)
                            assert(tab.Built)
                            resolved = tab.ActionTarget
                            return resolved
                        end,
                        Focus = true,
                        Action = function(tab, target)
                            assert(tab == b and target == resolved)
                            calls += 1
                        end,
                    }))
                    assert(
                        not b.Built
                            and rawget(b, "Content") == nil
                            and not c.Built
                            and resolved == nil
                            and calls == 0,
                        "registration eagerly mounted/resolved target"
                    )
                    assert(e:Activate())
                    frameWait()
                    frameWait()
                    assert(
                        w.Selected == b
                            and b.Built
                            and calls == 1
                            and resolved == b.ActionTarget
                            and not c.Built
                            and rawget(c, "Content") == nil,
                        "function activation failed or mounted unrelated page"
                    )
                    local page = b.Content
                    local top = resolved.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
                    local max = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteSize.Y)
                    assert(
                        page.CanvasPosition.Y > 0
                            and math.abs(page.CanvasPosition.Y - math.clamp(top - 12, 0, max)) <= 3,
                        "registered focus target not scrolled into view"
                    )
                    assert(
                        game:GetService("GuiService").SelectedObject == resolved,
                        "explicit focus target not selected"
                    )
                    assert(
                        e:Remove() and not e:Remove() and not e:Activate() and calls == 1,
                        "removed function remained activatable"
                    )
                    local disabled = assert(w:RegisterSearchItem(b, {
                        Label = "Disabled",
                        Disabled = true,
                        Action = function()
                            calls += 1
                        end,
                    }))
                    assert(not disabled:Activate() and calls == 1, "disabled function callback executed")
                    assert(disabled:Remove())
                    log("V10_FUNCTION_LIFECYCLE", {
                        lazy = true,
                        explicitFocus = true,
                        scroll = true,
                        callbackOnce = true,
                        unrelatedUnbuilt = true,
                        removed = true,
                        disabled = true,
                    })
                end, debug.traceback)
                game:GetService("GuiService").SelectedObject = oldFocus
                w:Destroy()
                frameWait()
                assert(ok, err)
            end)
            check("V11 sidebar selected-only indicator animation and cleanup", function()
                local oldMotion = testUI.ReducedMotion
                testUI:SetReducedMotion(false)
                local w = testUI:CreateWindow({
                    Title = "Sidebar fixture",
                    Size = UDim2.fromOffset(740, 520),
                    LoadAvatar = false,
                })
                local a = w:AddTab({ Title = "First", IconName = "home" })
                local b = w:AddTab({ Title = "Second", IconName = "chart" })
                local c = w:AddTab({ Title = "Third", IconName = "workflow" })
                task.wait(0.5)
                frameWait()
                frameWait()
                local function selectedOnly(t)
                    for _, entry in ipairs({ a, b, c }) do
                        assert(
                            entry.Indicator.Visible == (entry == t and not w.Collapsed),
                            "more than one selected sidebar marker"
                        )
                    end
                    if t and not w.Collapsed then
                        local bar, button, ico = rect(t.Indicator), rect(t.Button), rect(assert(t.IconObject))
                        local inset = bar.l - button.l
                        local barCenter = (bar.t + bar.b) / 2
                        local iconCenter = (ico.t + ico.b) / 2
                        log(
                            "V14_SIDEBAR_MARKER",
                            { bar = bar, row = button, icon = ico, inset = inset, height = bar.b - bar.t }
                        )
                        assert(
                            math.abs(inset) <= 1
                                and bar.r <= button.r
                                and math.abs(bar.t - button.t) <= 1
                                and math.abs(bar.b - button.b) <= 1,
                            "sidebar blue bar does not match full highlighted row height/left edge"
                        )
                        assert(
                            math.abs((bar.b - bar.t) - (button.b - button.t)) <= 1
                                and math.abs(barCenter - iconCenter) <= 2,
                            "sidebar marker not full row height/centered"
                        )
                    end
                end
                local ok, err = xpcall(function()
                    assert(
                        a.Indicator.Visible and not b.Indicator.Visible and not c.Indicator.Visible,
                        "startup selected marker wrong"
                    )
                    selectedOnly(a)
                    for _, tab in ipairs({ a, b, c }) do
                        assert(not testUI._hoverStates[tab.Button], "sidebar still registered hover paint")
                    end
                    assert(
                        math.abs(a.Indicator.AbsolutePosition.Y - b.Indicator.AbsolutePosition.Y) > 5,
                        "fixture sidebar rows did not lay out"
                    )
                    assert(w:SelectTab(b))
                    local ghost = assert(w._tabIndicatorGhost)
                    local motion = assert(w._tabIndicatorMotion)
                    assert(
                        w._tabIndicatorViewport.Visible
                            and not ghost.Active
                            and not a.Indicator.Visible
                            and not b.Indicator.Visible,
                        "animated indicator not exclusive/noninteractive"
                    )
                    local start = ghost.Position.Y.Offset
                    task.wait(0.05)
                    local middle = ghost.Position.Y.Offset
                    assert(math.abs(middle - start) > 1, "native indicator did not visibly move")
                    local animated = rect(ghost)
                    local sourceRow = rect(a.Button)
                    local sourceIcon = rect(a.IconObject)
                    assert(
                        math.abs(animated.l - sourceRow.l) <= 1
                            and math.abs((animated.b - animated.t) - (sourceRow.b - sourceRow.t)) <= 1,
                        "animated sidebar marker drifts horizontally or changes full row height"
                    )
                    assert(w:SelectTab(c))
                    assert(
                        w._tabIndicatorMotion
                            and w._tabIndicatorMotion ~= motion
                            and w._tabIndicatorGhost == ghost,
                        "rapid sidebar selection did not reuse interrupted indicator"
                    )
                    task.wait(0.22)
                    frameWait()
                    assert(not w._tabIndicatorMotion and not w._tabIndicatorViewport.Visible)
                    selectedOnly(c)
                    local initial = testUI:GetMetrics()
                    assert(w:SelectTab(a))
                    assert(w._tabIndicatorMotion)
                    testUI:SetReducedMotion(true)
                    frameWait()
                    assert(
                        not w._tabIndicatorMotion and not w._tabIndicatorViewport.Visible,
                        "reduced motion failed to snap sidebar indicator"
                    )
                    selectedOnly(a)
                    assert(w:SelectTab(b))
                    assert(not w._tabIndicatorMotion)
                    selectedOnly(b)
                    assert(w:SelectTab(b))
                    assert(not w._tabIndicatorMotion, "same-tab select animated unnecessarily")
                    testUI:SetReducedMotion(false)
                    assert(w:SelectTab(c))
                    assert(w._tabIndicatorMotion)
                    w:SetSidebarCollapsed(true)
                    frameWait()
                    assert(not w._tabIndicatorMotion and not w._tabIndicatorViewport.Visible)
                    selectedOnly(nil)
                    w:SetSidebarCollapsed(false)
                    frameWait()
                    selectedOnly(c)
                    local beforeResize = w.Root.Size
                    w.Root.Size = UDim2.fromOffset(560, 440)
                    frameWait()
                    selectedOnly(c)
                    w.Root.Size = beforeResize
                    frameWait()
                    selectedOnly(c)
                    assert(w:SelectTab(a))
                    assert(w._tabIndicatorMotion)
                    task.wait(0.22)
                    frameWait()
                    selectedOnly(a)
                    local selectionFinal = testUI:GetMetrics()
                    log("V12_NAV_SELECTION_METRICS", {
                        initial = initial,
                        final = selectionFinal,
                        createdDelta = selectionFinal.CreatedInstances - initial.CreatedInstances,
                        liveDelta = selectionFinal.LiveInstances - initial.LiveInstances,
                        connectionDelta = selectionFinal.Connections - initial.Connections,
                    })
                    assert(
                        selectionFinal.CreatedInstances == initial.CreatedInstances
                            and selectionFinal.LiveInstances == initial.LiveInstances
                            and selectionFinal.Connections == initial.Connections,
                        "repeated pure sidebar selection retained GUI or listener overhead"
                    )
                    -- V12 visibility animation intentionally creates one temporary input
                    -- shield per transition. Compare settled live instances/connections,
                    -- and separately account for the exact two transient shield creations.
                    assert(w:SelectTab(b))
                    assert(w._tabIndicatorMotion)
                    task.wait(0.22)
                    frameWait()
                    selectedOnly(b)
                    local beforeHide = testUI:GetMetrics()
                    assert(w:SelectTab(a))
                    assert(w._tabIndicatorMotion)
                    w:SetVisible(false)
                    frameWait()
                    assert(
                        not w._tabIndicatorMotion and not w._tabIndicatorViewport.Visible,
                        "hidden window retained sidebar motion"
                    )
                    local closing = assert(w._visibilityMotion)
                    local closeShield = assert(closing.Shield)
                    assert(
                        closeShield.Parent == w.Root and closing.Direction == "closing",
                        "missing temporary close shield"
                    )
                    local duringClose = testUI:GetMetrics()
                    assert(
                        duringClose.CreatedInstances == beforeHide.CreatedInstances + 1,
                        "close transition allocated more than its one intended shield"
                    )
                    w:SetVisible(true)
                    local opening = assert(w._visibilityMotion)
                    local openShield = assert(opening.Shield)
                    assert(
                        closeShield.Parent == nil
                            and (not closing.Added or not closing.Added.Connected)
                            and openShield.Parent == w.Root
                            and opening.Direction == "opening",
                        "interrupted close retained its input shield/descendant listener"
                    )
                    task.wait(0.4)
                    frameWait()
                    selectedOnly(a)
                    local final = testUI:GetMetrics()
                    log("V12_NAV_VISIBILITY_METRICS", {
                        before = beforeHide,
                        duringClose = duringClose,
                        settled = final,
                        createdDelta = final.CreatedInstances - beforeHide.CreatedInstances,
                        liveDelta = final.LiveInstances - beforeHide.LiveInstances,
                        connectionDelta = final.Connections - beforeHide.Connections,
                        oldShieldDestroyed = closeShield.Parent == nil,
                        newShieldDestroyed = openShield.Parent == nil,
                    })
                    assert(
                        not w._visibilityMotion
                            and not w.Root:GetAttribute("EtherealVisibilityLocked")
                            and closeShield.Parent == nil
                            and openShield.Parent == nil,
                        "sidebar hide/reopen retained a temporary visibility shield"
                    )
                    assert(
                        final.CreatedInstances == beforeHide.CreatedInstances + 2,
                        "sidebar hide/reopen allocated objects beyond exactly two transient input shields"
                    )
                    assert(
                        final.LiveInstances == beforeHide.LiveInstances
                            and final.Connections == beforeHide.Connections,
                        "settled sidebar hide/reopen retained GUI or connection overhead"
                    )
                    log("V11_NAV_INDICATOR", {
                        start = start,
                        mid = middle,
                        motion = true,
                        selectedOnly = true,
                        noHoverRegistered = true,
                        reused = true,
                        reduced = true,
                        collapsed = true,
                        hidden = true,
                        pureSelectionCreatedDelta = selectionFinal.CreatedInstances
                            - initial.CreatedInstances,
                        transientVisibilityCreated = final.CreatedInstances - beforeHide.CreatedInstances,
                        liveDelta = final.LiveInstances - beforeHide.LiveInstances,
                        connectionDelta = final.Connections - beforeHide.Connections,
                        note = "native Position sampled; V12 exactly two temporary visibility shields destroyed, no retained overhead",
                    })
                end, debug.traceback)
                w:Destroy()
                testUI:SetReducedMotion(oldMotion)
                frameWait()
                assert(ok, err)
            end)
            check("V11 quick search beside profile and popup centered on movable window", function()
                local w = testWindow
                local oldSize, oldPosition = w.Root.Size, w.Root.Position
                local function inspect(label)
                    local header = assert(w.Root:FindFirstChild("TopBar"))
                    local search = assert(w.Search.Root)
                    local trigger = assert(w.Search.Trigger)
                    local mode = w._searchMode
                    local r, s = rect(header), rect(search)
                    local title = assert(header:FindFirstChild("WindowTitle"))
                    local crumb = assert(header:FindFirstChild("WindowBreadcrumb"))
                    local profile = assert(header:FindFirstChild("Profile"))
                    local hint = assert(trigger:FindFirstChild("ShortcutHint"))
                    local text = assert(trigger:FindFirstChild("QuickSearchLabel"))
                    assert(inside(search, header), "search escaped header")
                    if mode == "hidden" then
                        assert(
                            search.AbsoluteSize.X == 0 and not trigger.Active and not trigger.Selectable,
                            "hidden search has active invisible hit target"
                        )
                    else
                        assert(
                            trigger.Active and trigger.Selectable and search.AbsoluteSize.X > 0,
                            "visible search is not active"
                        )
                        local pr = rect(profile)
                        local gap = pr.l - s.r
                        assert(
                            math.abs(gap - 8) <= 2,
                            "search trigger not beside profile avatar (gap=" .. gap .. ")"
                        )
                        for _, g in ipairs({
                            title,
                            crumb,
                            profile,
                            w.MaximizeButton,
                            w.MinimizeButton,
                            assert(header:FindFirstChild("CloseButton")),
                            w.DragHandle,
                        }) do
                            if g.Visible and g.AbsoluteSize.X > 0 then
                                assert(noOverlap(search, g), "search overlaps " .. g.Name)
                            end
                        end
                        assert(
                            hint.Visible == (mode == "full")
                                and text.Visible == (mode == "full" or mode == "label"),
                            "adaptive search contents wrong"
                        )
                        if mode == "icon" or mode == "fallback-icon" then
                            assert(search.AbsoluteSize.X == 32, "icon-only search width wrong")
                        end
                        if text.Visible then
                            assert(inside(text, trigger), "search text exceeds trigger")
                        end
                        if hint.Visible then
                            assert(
                                inside(hint, trigger) and noOverlap(hint, text),
                                "shortcut hint overlaps label"
                            )
                        end
                    end
                    if w.Maximized then
                        assert(not w.DragHandle.Active, "maximized search drag strip stayed active")
                    end
                    log("V10_SEARCH_HEADER", {
                        fixture = label,
                        mode = mode,
                        header = r,
                        search = s,
                        profile = rect(profile),
                        rootWidth = w.Root.AbsoluteSize.X,
                        maximized = w.Maximized,
                        method = "native rects, not physical pointer",
                    })
                    if mode ~= "hidden" then
                        w.Search:Open()
                        task.wait(0.22)
                        frameWait()
                        assert(w.Search:IsOpen(), "search popup failed to open")
                        local card = assert(w.Search._portalCard)
                        local function verifyPosition(phase)
                            local viewport, root, popup = rect(testUI.overlay), rect(w.Root), rect(card)
                            local pw, ph = popup.r - popup.l, popup.b - popup.t
                            local expectedX = math.clamp(
                                (root.l + root.r - pw) / 2,
                                viewport.l + 6,
                                math.max(viewport.l + 6, viewport.r - pw - 6)
                            )
                            local expectedY = math.clamp(
                                (root.t + root.b - ph) / 2,
                                viewport.t + 6,
                                math.max(viewport.t + 6, viewport.b - ph - 6)
                            )
                            local margin = math.min(
                                popup.l - viewport.l,
                                viewport.r - popup.r,
                                popup.t - viewport.t,
                                viewport.b - popup.b
                            )
                            log("V11_SEARCH_POPUP", {
                                fixture = label,
                                phase = phase,
                                screen = viewport,
                                window = root,
                                popup = popup,
                                expected = { expectedX, expectedY },
                                margin = margin,
                                maximized = w.Maximized,
                            })
                            assert(
                                inside(card, testUI.overlay)
                                    and math.abs(popup.l - expectedX) <= 2
                                    and math.abs(popup.t - expectedY) <= 2,
                                "Quick Search popup not centered relative to movable window, after safe clamp"
                            )
                            assert(margin >= 4, "search modal violates safe screen inset")
                        end
                        verifyPosition("opened")
                        if label == "resize 560" then
                            w:MoveTo(testUI.canvas.AbsoluteSize.X * 0.9, testUI.canvas.AbsoluteSize.Y * 0.75)
                            frameWait()
                            frameWait()
                            verifyPosition("moved while open")
                            w.Root.Size = UDim2.fromOffset(620, 540)
                            frameWait()
                            frameWait()
                            verifyPosition("resized while open")
                            assert(
                                w.Search._portalCard == card and w.Search:IsOpen(),
                                "window move/resize remounted or closed command popup"
                            )
                        end
                        w.Search:Close()
                        frameWait()
                    end
                end
                local ok, err = xpcall(function()
                    for _, width in ipairs({ 1240, 900, 560, 480 }) do
                        w.Root.Size = UDim2.fromOffset(width, 500)
                        frameWait()
                        frameWait()
                        if width == 560 then
                            w:MoveTo(0, 0)
                            frameWait()
                        end
                        inspect("resize " .. width)
                    end
                    w:SetMaximized(true)
                    frameWait()
                    frameWait()
                    inspect("maximized")
                    w:SetMaximized(false)
                    frameWait()
                    frameWait()
                    inspect("restored")
                end, debug.traceback)
                if w.Maximized then
                    w:SetMaximized(false)
                end
                w.Root.Size = oldSize
                w.Root.Position = oldPosition
                frameWait()
                assert(ok, err)
            end)
            check("V10 actual Revenue Growth displays both interpolated series", function()
                local previous = win.Selected
                assert(win:SelectTab("Overview"))
                frameWait()
                frameWait()
                local h = assert(win.Selected.RevenueChart)
                local frame = h.Root:FindFirstChild("Plot")
                assert(frame)
                local old = h:GetTimeframe()
                h:SetTimeframe("7D")
                frameWait()
                frameWait()
                assert(h:InspectPoint(1))
                local a = h:GetHover()
                assert(h:InspectPoint(2))
                local b = h:GetHover()
                local at = a.X + 0.5 * (b.X - a.X)
                local before = ui:GetMetrics()
                assert(h:HoverAt(at, frame.AbsoluteSize.Y * 0.5))
                frameWait()
                local state = assert(h:GetHover())
                local first, second = state.Series[1], state.Series[2]
                local tooltip = assert(frame:FindFirstChild("ChartHoverTooltip", true))
                assert(inside(tooltip, frame) and tooltip.Visible, "Revenue tooltip escapes actual chart")
                assert(
                    state.Interpolated
                        and #state.Series == 2
                        and first.Name == "Current"
                        and second.Name == "Previous",
                    "actual Revenue comparison did not supply both interpolated series"
                )
                assert(
                    math.abs(first.Value - 42.5) < 0.02 and math.abs(second.Value - 31.5) < 0.02,
                    "Revenue sample midpoint wrong"
                )
                assert(
                    tooltip.Text:find("Current", 1, true)
                        and tooltip.Text:find("Previous", 1, true)
                        and tooltip.Text:find("≈", 1, true),
                    "Revenue tooltip missing series/estimate label"
                )
                local after = ui:GetMetrics()
                assert(
                    after.CreatedInstances == before.CreatedInstances
                        and after.Connections == before.Connections,
                    "Revenue pointer created GUI or listeners"
                )
                h:HideHover()
                if old and old ~= "7D" then
                    h:SetTimeframe(old)
                end
                win:SelectTab(previous)
                frameWait()
                log("V10_REVENUE", {
                    current = first.Value,
                    previous = second.Value,
                    interpolated = true,
                    tooltip = tooltip.Text,
                    createdDelta = after.CreatedInstances - before.CreatedInstances,
                })
            end)
            check("V10 continuous line and area hover follows the actual curve", function()
                local oldSize = testWindow.Root.Size
                testWindow.Root.Size = UDim2.fromOffset(900, 560)
                frameWait()
                frameWait()
                for _, kind in ipairs({ "LineChart", "AreaChart" }) do
                    local calls = 0
                    local selectedValue
                    local h = testUI:Create(kind, page, {
                        Title = "Interpolated fixture",
                        Data = { { label = "Start", value = 0 }, { label = "Finish", value = 100 } },
                        Height = 280,
                        OnSelect = function(_, v)
                            calls += 1
                            selectedValue = v
                        end,
                    })
                    frameWait()
                    frameWait()
                    local plot = assert(h.Root:FindFirstChild("Plot"))
                    local cursor = assert(plot:FindFirstChild("ChartCrosshair", true))
                    local marker = assert(plot:FindFirstChild("ChartHoverMarker", true))
                    local tooltip = assert(plot:FindFirstChild("ChartHoverTooltip", true))
                    assert(h:InspectPoint(1))
                    local first = h:GetHover()
                    assert(first and not first.Interpolated and first.Value == 0, "first sample not exact")
                    assert(h:InspectPoint(2))
                    local last = h:GetHover()
                    assert(
                        last and not last.Interpolated and last.Value == 100 and last.X > first.X,
                        "last sample not exact"
                    )
                    local dx = last.X - first.X
                    local initial = testUI:GetMetrics()
                    local count = #plot:GetDescendants()
                    for _, sample in ipairs({
                        { 0, 0 },
                        { 0.25, 15.625 },
                        { 0.5, 50 },
                        { 0.75, 84.375 },
                        {
                            1,
                            100,
                        },
                    }) do
                        local t, wanted = sample[1], sample[2]
                        local x = first.X + t * dx
                        assert(h:HoverAt(x, plot.AbsoluteSize.Y / 2))
                        frameWait()
                        local state = assert(h:GetHover())
                        local y = first.Y + t * t * (3 - 2 * t) * (last.Y - first.Y)
                        assert(
                            math.abs(state.X - x) <= 0.01
                                and math.abs(state.Value - wanted) < 0.02
                                and math.abs(state.Y - y) < 0.05,
                            "hover does not match rendered monotone cubic: " .. kind .. " t=" .. t
                        )
                        assert(
                            state.Interpolated == (t > 0 and t < 1),
                            "exact versus interpolated flag incorrect"
                        )
                        assert(
                            cursor.Visible
                                and marker.Visible
                                and tooltip.Visible
                                and inside(cursor, plot)
                                and inside(marker, plot)
                                and inside(tooltip, plot),
                            "visible chart pointer escapes plot"
                        )
                        local cr, mr, pr = rect(cursor), rect(marker), rect(plot)
                        assert(
                            math.abs(cr.l - pr.l - state.X) <= 2
                                and math.abs((mr.l + mr.r) * 0.5 - pr.l - state.X) <= 2
                                and math.abs((mr.t + mr.b) * 0.5 - pr.t - state.Y) <= 2,
                            "cursor or marker does not track actual hover coordinates"
                        )
                        if state.Interpolated then
                            assert(tooltip.Text:find("≈", 1, true), "estimated tooltip is not labeled")
                        end
                        log("V10_HOVER_POINT", {
                            kind = kind,
                            t = t,
                            value = state.Value,
                            x = state.X,
                            y = state.Y,
                            cursor = cr,
                            marker = mr,
                            tooltip = rect(tooltip),
                            plot = pr,
                            interpolated = state.Interpolated,
                        })
                    end
                    local previousX = -math.huge
                    for i = 1, 120 do
                        local x = first.X + dx * i / 121
                        assert(h:HoverAt(x, plot.AbsoluteSize.Y / 2))
                        local state = h:GetHover()
                        assert(state.X > previousX, "hover snapped/stalled between source points")
                        previousX = state.X
                    end
                    local final = testUI:GetMetrics()
                    assert(
                        final.CreatedInstances == initial.CreatedInstances
                            and final.Connections == initial.Connections
                            and #plot:GetDescendants() == count,
                        "continuous pointer movement created instances or connections"
                    )
                    assert(
                        plot:FindFirstChild("ChartCrosshair", true) == cursor
                            and plot:FindFirstChild("ChartHoverMarker", true) == marker
                            and plot:FindFirstChild("ChartHoverTooltip", true) == tooltip,
                        "hover GUI identities changed"
                    )
                    assert(calls == 0, "hover improperly emitted selection callbacks")
                    assert(h:SelectPoint(2))
                    assert(
                        calls == 1 and selectedValue == 100,
                        "selection did not preserve exact source value"
                    )
                    h:HideHover()
                    frameWait()
                    assert(
                        not cursor.Visible
                            and not marker.Visible
                            and not tooltip.Visible
                            and h:GetHover() == nil,
                        "hover hide did not clear pointer"
                    )
                    h:Destroy()
                    frameWait()
                    log("V10_HOVER", {
                        kind = kind,
                        moves = 125,
                        createdDelta = final.CreatedInstances - initial.CreatedInstances,
                        connectionDelta = final.Connections - initial.Connections,
                        exactSelection = true,
                        method = "native geometry/public APIs, not physical pointer input",
                    })
                end
                testWindow.Root.Size = oldSize
                frameWait()
            end)
            check("V7 native MultiSelect state, filtering and cleanup", function()
                local calls = 0
                local start = #overlay:GetDescendants()
                local h = testUI:MultiSelect(page, {
                    Title = "Access roles",
                    Options = {
                        { Label = "False option", Value = false },
                        { Label = "Editor", Value = "editor" },
                        { Label = "Disabled option", Value = "disabled", Disabled = true },
                        { Label = "Literal [bracket]", Value = "literal" },
                    },
                    Value = { false, "editor", "editor", "disabled" },
                    MaxSelected = 2,
                    OnChanged = function(v)
                        calls += 1
                        v[1] = "callback cannot mutate state"
                    end,
                })
                frameWait()
                local initial = h:GetValue()
                assert(
                    #initial == 2 and initial[1] == false and initial[2] == "editor",
                    "initial normalization lost false/duplicates/disabled"
                )
                initial[2] = "getter clone"
                assert(h:GetValue()[2] == "editor", "getter leaked internal selection")
                assert(
                    h:ToggleValue("literal") == false and h:ToggleValue("disabled") == false and calls == 0,
                    "limit or disabled option changed state"
                )
                h:Open()
                frameWait()
                assert(h:IsOpen() and h:GetVisibleCount() == 4, "multiselect portal options missing")
                local optionList = assert(overlay:FindFirstChild("MultiOptions", true))
                assert(
                    optionList:IsA("ScrollingFrame")
                        and optionList.AbsoluteSize.X > 0
                        and optionList.AbsoluteSize.Y > 0,
                    "multiselect list not laid out"
                )
                local originalRows = {}
                for _, v in ipairs(optionList:GetChildren()) do
                    if v.Name == "MultiOption" then
                        table.insert(originalRows, v)
                    end
                end
                assert(#originalRows == 4, "multiselect option rows missing")
                h:SetQuery("[bracket]")
                frameWait()
                assert(h:GetVisibleCount() == 1 and h:GetQuery() == "[bracket]", "literal filter failed")
                h:SetQuery("no fictional match")
                frameWait()
                assert(h:GetVisibleCount() == 0, "no-results filter failed")
                for _, v in ipairs(originalRows) do
                    assert(v.Parent == optionList, "search unexpectedly rebuilt a row")
                end
                assert(h:Clear() and #h:GetValue() == 0 and calls == 1, "clear did not dispatch once")
                h:SetQuery("[bracket]")
                frameWait()
                assert(h:MoveFocus(1) and h:ActivateFocused(), "focus activation failed")
                assert(
                    h:IsOpen() and h:GetValue()[1] == "literal" and calls == 2,
                    "selection closed menu or callback corrupted value"
                )
                h:SetOptions({ { Label = "Editor", Value = "editor" } })
                frameWait()
                assert(#h:GetValue() == 0 and calls == 3, "removed selected option retained")
                for _, v in ipairs(originalRows) do
                    assert(v.Parent == nil, "replaced option row retained")
                end
                local newRows = 0
                for _, v in ipairs(optionList:GetChildren()) do
                    if v.Name == "MultiOption" then
                        newRows += 1
                    end
                end
                assert(newRows == 1, "stale option rows after replacement")
                h:SetQuery("")
                assert(
                    h:SetValue({ "editor" }, true) and calls == 3 and h:GetValue()[1] == "editor",
                    "silent setter fired callback"
                )
                h:Close()
                frameWait()
                assert(not h:IsOpen(), "multiselect close failed")
                h:Destroy()
                frameWait()
                assert(#overlay:GetDescendants() == start, "multiselect leaked portal descendants")
                local disabled = testUI:MultiSelect(page, { Disabled = true, Options = { "No" } })
                disabled:Open()
                frameWait()
                assert(
                    not disabled:IsOpen() and disabled:ToggleValue("No") == false,
                    "disabled multiselect interacted"
                )
                disabled:Destroy()
                log("V7_MULTISELECT", {
                    limit = true,
                    disabled = true,
                    literalSearch = true,
                    callbackClone = true,
                    focusActivation = true,
                    optionsReplacement = true,
                    silentSetter = true,
                    portalCleanup = true,
                    rowIdentity = true,
                    noStaleRows = true,
                })
            end)

            check("V13 modal explicit size presets and top anchored native geometry", function()
                for _, preset in ipairs({
                    { "sm", 384 },
                    { "default", 512 },
                    { "lg", 672 },
                    { "xl", 896 },
                    {
                        "full",
                        nil,
                    },
                }) do
                    local h = testUI:Modal(
                        page,
                        { Title = "Reference size fixture", Size = preset[1], Position = "top" }
                    )
                    frameWait()
                    h:Open()
                    task.wait(0.25)
                    frameWait()
                    local card = assert(h._portalCard)
                    local area = testUI.overlay.AbsoluteSize
                    local r = rect(card)
                    local v = rect(testUI.overlay)
                    local insetX = math.min(6, math.max(0, math.floor((area.X - 1) / 2)))
                    local insetY = math.min(6, math.max(0, math.floor((area.Y - 1) / 2)))
                    local expectedWidth = math.min(preset[2] or area.X * 0.96, area.X - 2 * insetX)
                    local expectedY = v.t
                        + math.clamp(
                            area.X >= 640 and 64 or 48,
                            insetY,
                            math.max(insetY, area.Y - card.AbsoluteSize.Y - insetY)
                        )
                    assert(
                        inside(card, testUI.overlay)
                            and math.abs(card.AbsoluteSize.X - expectedWidth) <= 2
                            and math.abs(r.t - expectedY) <= 2,
                        "explicit modal size/top placement mismatch"
                    )
                    log("V13_MODAL_PRESET", {
                        size = preset[1],
                        modal = r,
                        viewport = v,
                        expectedWidth = expectedWidth,
                        expectedTop = expectedY,
                    })
                    h:Close()
                    h:Destroy()
                    frameWait()
                end
            end)
            check(
                "V13 fullscreen modal backdrop covers only inset strips and leaves CoreGui unchanged",
                function()
                    local gs = game:GetService("GuiService")
                    local starter = game:GetService("StarterGui")
                    local parent = testUI.Root.Parent
                    local coreState = {}
                    for _, kind in ipairs(Enum.CoreGuiType:GetEnumItems()) do
                        if kind ~= Enum.CoreGuiType.All then
                            local ok, value = pcall(function()
                                return starter:GetCoreGuiEnabled(kind)
                            end)
                            if ok then
                                coreState[kind] = value
                            end
                        end
                    end
                    local function companions()
                        local found = {}
                        for _, child in ipairs(parent:GetChildren()) do
                            if child.Name == "EtherealModalBackdrop" then
                                table.insert(found, child)
                            end
                        end
                        return found
                    end
                    local function fullSafe()
                        local full = gs:GetInsetArea(Enum.ScreenInsets.None)
                        local safe = gs:GetInsetArea(testUI.screen.ScreenInsets)
                        local w, h =
                            math.floor(full.Max.X - full.Min.X + 0.5),
                            math.floor(full.Max.Y - full.Min.Y + 0.5)
                        local x1 = math.clamp(math.floor(safe.Min.X - full.Min.X + 0.5), 0, w)
                        local y1 = math.clamp(math.floor(safe.Min.Y - full.Min.Y + 0.5), 0, h)
                        local x2 = math.clamp(math.floor(safe.Max.X - full.Min.X + 0.5), x1, w)
                        local y2 = math.clamp(math.floor(safe.Max.Y - full.Min.Y + 0.5), y1, h)
                        return w, h, x1, y1, x2, y2
                    end
                    assert(#companions() == 0, "modal backdrop fixture started with stale companion")
                    for _, kind in ipairs({ "Modal", "AlertDialog", "Drawer", "CommandPalette" }) do
                        local h = testUI:Create(kind, page, {
                            Title = "Backdrop fixture",
                            Description = "Local QA",
                            Width = 300,
                            Height = 240,
                            Options = { "One", "Two" },
                        })
                        frameWait()
                        local closedMetrics = testUI:GetMetrics()
                        h:Open()
                        task.wait(0.25)
                        frameWait()
                        assert(h:IsOpen())
                        local all = companions()
                        assert(#all == 1, "true modal did not create exactly one fullscreen tint companion")
                        local full = all[1]
                        assert(
                            full:IsA("ScreenGui")
                                and full.Parent == parent
                                and full.ScreenInsets == Enum.ScreenInsets.None
                                and full.SafeAreaCompatibility == Enum.SafeAreaCompatibility.None
                                and not full.ClipToDeviceSafeArea,
                            "backdrop ScreenGui not fullscreen"
                        )
                        local w, ht, x1, y1, x2, y2 = fullSafe()
                        assert(w > 0 and ht > 0, "native inset area unavailable")
                        local expected = {
                            BackdropTop = { 0, 0, w, y1 },
                            BackdropBottom = { 0, y2, w, ht - y2 },
                            BackdropLeft = { 0, y1, x1, y2 - y1 },
                            BackdropRight = { x2, y1, w - x2, y2 - y1 },
                        }
                        local strips, area = {}, 0
                        for name, r in pairs(expected) do
                            local strip = assert(full:FindFirstChild(name))
                            assert(
                                strip:IsA("Frame")
                                    and not strip.Active
                                    and not strip.Selectable
                                    and not strip.Interactable,
                                "fullscreen tint intercepts input"
                            )
                            assert(
                                strip.Position.X.Offset == r[1]
                                    and strip.Position.Y.Offset == r[2]
                                    and strip.Size.X.Offset == r[3]
                                    and strip.Size.Y.Offset == r[4],
                                "fullscreen tint strip does not match native inset partition: " .. name
                            )
                            assert(
                                strip.Visible == (r[3] > 0 and r[4] > 0),
                                "zero-size tint visibility wrong"
                            )
                            if strip.Visible then
                                for _, other in ipairs(strips) do
                                    assert(
                                        noOverlap(strip, other),
                                        "fullscreen tint strips overlap/double tint"
                                    )
                                end
                                table.insert(strips, strip)
                                assert(
                                    math.abs(strip.BackgroundTransparency - 0.45) < 0.02,
                                    "fullscreen inset tint opacity differs from modal"
                                )
                                area += strip.AbsoluteSize.X * strip.AbsoluteSize.Y
                            end
                        end
                        local layer = assert(testUI.overlay:FindFirstChild("PopupLayer"))
                        local shade = assert(layer:FindFirstChild("ModalSafeShade"))
                        local card = assert(h._portalCard)
                        assert(
                            inside(card, testUI.overlay)
                                and shade.AbsoluteSize == testUI.overlay.AbsoluteSize
                                and math.abs(shade.BackgroundTransparency - 0.45) < 0.02,
                            "existing modal card or safe shade geometry changed"
                        )
                        assert(
                            math.abs(area + (x2 - x1) * (y2 - y1) - w * ht) <= 2 * math.max(w, ht),
                            "fullscreen tint union leaves gaps or double covers safe region"
                        )
                        for _, strip in ipairs(strips) do
                            -- Normalize cross-ScreenGui rectangles into origin-independent full-area coordinates.
                            local x, y = strip.Position.X.Offset, strip.Position.Y.Offset
                            local sx, sy = strip.AbsoluteSize.X, strip.AbsoluteSize.Y
                            assert(
                                x + sx <= x1 + 1 or x >= x2 - 1 or y + sy <= y1 + 1 or y >= y2 - 1,
                                "inset companion double tints safe shade"
                            )
                        end
                        log("V13_BACKDROP", {
                            kind = kind,
                            full = { w, ht },
                            safe = { x1, y1, x2, y2 },
                            strips = #strips,
                            stripArea = area,
                            safeArea = (x2 - x1) * (y2 - y1),
                            shade = rect(shade),
                            card = rect(card),
                            opacity = shade.BackgroundTransparency,
                            coreGuiObserved = #Enum.CoreGuiType:GetEnumItems(),
                            note = "geometry/API verification; no physical CoreGui click or mutation",
                        })
                        h:Close()
                        frameWait()
                        local after = testUI:GetMetrics()
                        assert(
                            full.Parent == nil
                                and #companions() == 0
                                and after.LiveInstances == closedMetrics.LiveInstances
                                and after.Connections == closedMetrics.Connections,
                            "modal backdrop or scoped listener retained after dismissal"
                        )
                        h:Destroy()
                        frameWait()
                    end
                    for _, kind in ipairs({ "Dropdown", "Select", "Popover" }) do
                        local h = testUI:Create(
                            kind,
                            page,
                            { Title = "Nonmodal fixture", Options = { "One", "Two" } }
                        )
                        frameWait()
                        h:Open()
                        frameWait()
                        assert(
                            h:IsOpen() and #companions() == 0,
                            "nonmodal popup incorrectly dims entire viewport"
                        )
                        h:Close()
                        h:Destroy()
                        frameWait()
                    end
                    local pass = testUI:Modal(page, { Title = "Pass-through", PassThrough = true })
                    frameWait()
                    pass:Open()
                    frameWait()
                    assert(
                        pass:IsOpen() and #companions() == 0,
                        "pass-through modal incorrectly created fullscreen tint"
                    )
                    pass:Close()
                    pass:Destroy()
                    frameWait()
                    for kind, value in pairs(coreState) do
                        local ok, current = pcall(function()
                            return starter:GetCoreGuiEnabled(kind)
                        end)
                        assert(ok and current == value, "CoreGui enabled state changed")
                    end
                    log(
                        "V13_BACKDROP_CLEANUP",
                        { modals = 4, nonmodal = 3, passThrough = true, coreGuiStateUnchanged = true }
                    )
                end
            )
            check("V8 compact InfoTip native placement and pin lifecycle", function()
                local start = #overlay:GetDescendants()
                local events = {}
                local h = testUI:InfoTip(page, {
                    Title = "Information",
                    Description = "Local explanation",
                    IconSize = 24,
                    Width = 260,
                    Height = 104,
                    Render = function(body)
                        testUI:text(
                            body,
                            "Information fixture",
                            { Name = "QATipContent", Size = UDim2.new(1, 0, 0, 24) }
                        )
                    end,
                    OnOpenChanged = function(open)
                        table.insert(events, open)
                    end,
                })
                frameWait()
                assert(
                    h.Root.AbsoluteSize == Vector2.new(24, 24) and h.Trigger.Active and h.Trigger.Selectable,
                    "info trigger not compact and interactive"
                )
                assert(
                    h.Trigger:FindFirstChild("InfoIconRing", true)
                        and h.Trigger:FindFirstChild("InfoIconStem", true)
                        and h.Trigger:FindFirstChild("InfoIconDot", true),
                    "native info glyph incomplete"
                )
                assert(
                    h.Trigger.BackgroundTransparency == 1 and not h:IsOpen() and not h:IsPinned(),
                    "InfoTip must mount closed with no hover tint"
                )
                local area = testUI.canvas.AbsoluteSize
                for _, point in ipairs({ { 0, 0 }, { area.X, area.Y } }) do
                    testWindow:MoveTo(point[1], point[2])
                    page.CanvasPosition = Vector2.new(0, 0)
                    frameWait()
                    h:Open()
                    frameWait()
                    frameWait()
                    assert(h:IsOpen() and h:IsPinned(), "programmatic InfoTip open did not pin")
                    local card = assert(h._portalCard, "InfoTip portal card missing")
                    assert(card.Visible and inside(card, overlay), "info popup extends beyond viewport")
                    local body = assert(card:FindFirstChild("InfoBody", true))
                    local text = assert(body:FindFirstChild("QATipContent"))
                    assert(
                        text.Text == "Information fixture" and text.TextFits and inside(text, body),
                        "InfoTip content not laid out"
                    )
                    log("V8_INFOTIP_BOUNDS", {
                        target = point,
                        trigger = rect(h.Root),
                        popup = rect(card),
                        viewport = rect(overlay),
                        pinned = true,
                    })
                    h:SetPinned(false)
                    frameWait()
                    assert(
                        not h:IsOpen() and not h:IsPinned() and #overlay:GetDescendants() == start,
                        "InfoTip close left popup/pin state"
                    )
                end
                assert(
                    #events == 4
                        and events[1] == true
                        and events[2] == false
                        and events[3] == true
                        and events[4] == false,
                    "info lifecycle callback sequence"
                )
                h:Open()
                frameWait()
                h:Destroy()
                frameWait()
                assert(#overlay:GetDescendants() == start, "destroyed InfoTip left portal descendants")
                log("V8_INFOTIP", {
                    compact = true,
                    pin = true,
                    placement = true,
                    cleanup = true,
                    method = "native geometry and API; hover/press events tested structurally",
                })
            end)
            check("V13 actual Overview Bar/Area toggle preserves selected timeframe and one chart", function()
                local previous = win.Selected
                assert(win:SelectTab("Overview"))
                frameWait()
                local tab = win.Selected
                local chart = assert(tab.RevenueChart)
                local mode = assert(tab.RevenueMode)
                local container = assert(tab.RevenueChartContainer)
                local originalPeriod = chart:GetTimeframe()
                local function single(expected)
                    local count = 0
                    for _, child in ipairs(container:GetChildren()) do
                        if child.Name == "AreaChart" or child.Name == "BarChart" then
                            count += 1
                            assert(child == tab.RevenueChart.Root and child.Name == expected)
                        end
                    end
                    assert(count == 1, "Overview mounted more than one or wrong chart")
                end
                chart:SetTimeframe("30D")
                frameWait()
                frameWait()
                mode:SetValue("Bar")
                frameWait()
                frameWait()
                local bar = assert(tab.RevenueChart)
                assert(
                    mode:GetValue() == "Bar"
                        and chart.Root.Parent == nil
                        and bar:GetTimeframe() == "30D"
                        and container:GetAttribute("RevenueMode") == "Bar",
                    "actual overview bar did not replace area or retain timeframe"
                )
                single("BarChart")
                local barRoot = bar.Root
                assert(
                    tab:SelectRevenueMode("Bar") and tab.RevenueChart.Root == barRoot,
                    "same mode rebuilt chart"
                )
                assert(not tab:SelectRevenueMode("unsupported"), "invalid chart mode accepted")
                mode:SetValue("Area")
                frameWait()
                frameWait()
                assert(
                    tab.RevenueChart ~= bar
                        and barRoot.Parent == nil
                        and tab.RevenueChart:GetTimeframe() == "30D",
                    "Area return failed cleanup/timeframe"
                )
                single("AreaChart")
                if originalPeriod then
                    tab.RevenueChart:SetTimeframe(originalPeriod)
                end
                win:SelectTab(previous)
                frameWait()
                log("V13_OVERVIEW_CHART_MODE", {
                    bar = true,
                    area = true,
                    timeframePreserved = true,
                    onlyOneChart = true,
                    duplicateReuse = true,
                })
            end)
            check("V13 semantic badge, chip and keyboard key variants", function()
                local badge = testUI:Badge(page, { Text = "Primary", Variant = "primary", Width = 130 })
                local chip = testUI:Chip(page, { Text = "Selected", Active = true, Width = 130 })
                local key = testUI:Kbd(page, { Text = "Ctrl K", Size = "md", Variant = "solid", Width = 76 })
                frameWait()
                local shell = badge.Label.Parent
                local chipShell = chip.Label.Parent
                local initial = testUI:GetMetrics()
                assert(
                    shell.BackgroundTransparency == 0
                        and shell.BackgroundColor3 == testUI.tokens.Primary
                        and badge.Label.TextColor3 == testUI.tokens.PrimaryText,
                    "primary badge variant incorrect"
                )
                badge:SetVariant("glow")
                assert(math.abs(shell.BackgroundTransparency - 0.85) < 0.001, "glow badge tint incorrect")
                badge:SetVariant("outline")
                assert(shell.BackgroundTransparency == 1, "outline badge fill not transparent")
                assert(
                    chip:GetActive() and math.abs(chipShell.BackgroundTransparency - 0.9) < 0.001,
                    "active chip tint wrong"
                )
                chip:SetActive(false)
                assert(
                    not chip:GetActive() and chipShell.BackgroundTransparency == 0,
                    "chip state did not update"
                )
                assert(
                    key.Label.Parent.AbsoluteSize.Y == 28
                        and key.Label.Parent.BackgroundColor3 == testUI.tokens.Text
                        and inside(key.Label, key.Root),
                    "solid medium key variant geometry wrong"
                )
                for i = 1, 20 do
                    badge:SetVariant(i % 2 == 1 and "primary" or "outline")
                    chip:SetActive(i % 2 == 1)
                end
                local final = testUI:GetMetrics()
                assert(
                    final.CreatedInstances == initial.CreatedInstances
                        and final.Connections == initial.Connections,
                    "semantic variant updates allocate GUI/listeners"
                )
                badge:Destroy()
                chip:Destroy()
                key:Destroy()
                frameWait()
                log("V13_DISPLAY_VARIANTS", {
                    badge = true,
                    chip = true,
                    kbd = true,
                    createdDelta = final.CreatedInstances - initial.CreatedInstances,
                })
            end)
            check("V13 segmented OTP, amount currency/presets and progress native state", function()
                local oldSize = testWindow.Root.Size
                local changes, completed = 0, 0
                local code
                local otp = testUI:OTPInput(page, {
                    Title = "One-time code",
                    Length = 6,
                    OnChanged = function(v)
                        changes += 1
                        code = v
                    end,
                    OnComplete = function()
                        completed += 1
                    end,
                })
                local currencyCalls = 0
                local amount = testUI:NumberInput(page, {
                    Title = "Amount",
                    Min = 0,
                    Max = 10000,
                    Step = 0.5,
                    Value = 1234.5,
                    Currencies = { "USD", "EUR" },
                    Currency = "USD",
                    Presets = { 100, 500, 1000, 5000 },
                    OnCurrencyChanged = function()
                        currencyCalls += 1
                    end,
                })
                local p = testUI:Progress(
                    page,
                    { Label = "Upload", ShowValue = true, Variant = "emerald", Size = "lg", Value = 25 }
                )
                local ring = testUI:Progress(page, { Circular = true, Size = 48, Value = 20 })
                local ok, err = xpcall(function()
                    assert(#otp.Inputs == 6 and otp.Input == otp.Inputs[1])
                    otp.Input.Text = "x012345"
                    frameWait()
                    assert(
                        otp:GetValue() == "012345" and code == "012345" and completed == 1 and changes == 1,
                        "OTP paste/sanitize/leading zero/callback incorrect"
                    )
                    for i, box in ipairs(otp.Inputs) do
                        assert(box.Text == ("012345"):sub(i, i), "OTP did not distribute digits")
                    end
                    otp:Clear()
                    frameWait()
                    assert(
                        otp:GetValue() == "" and changes == 2 and completed == 1,
                        "OTP clear event incorrect"
                    )
                    otp:SetValue("654321", true)
                    frameWait()
                    assert(
                        otp:GetValue() == "654321" and changes == 2 and completed == 1,
                        "OTP silent setter emitted callback"
                    )
                    assert(
                        amount:GetCurrency() == "USD"
                            and amount:GetFormattedValue() == "USD 1,234.5"
                            and #amount.PresetButtons == 4,
                        "currency formatted/preset setup incorrect"
                    )
                    assert(
                        amount:SetCurrency("EUR")
                            and amount:GetFormattedValue() == "EUR 1,234.5"
                            and currencyCalls == 1
                            and not amount:SetCurrency("BAD"),
                        "currency select/validation/callback incorrect"
                    )
                    amount:SetValue(1000)
                    frameWait()
                    assert(
                        amount.FormattedLabel.Text:find("EUR 1,000", 1, true),
                        "currency formatted label did not reflect actual amount"
                    )
                    assert(
                        #amount.PresetButtons == 4 and amount.PresetButtons[3].Text == "EUR 1,000",
                        "preset text failed currency reformat"
                    )
                    p:SetValue(75)
                    ring:SetValue(60)
                    frameWait()
                    assert(
                        p:GetValue() == 75
                            and p.Track.AbsoluteSize.Y == 12
                            and math.abs(p.Fill.AbsoluteSize.X - p.Track.AbsoluteSize.X * 0.75) <= 2
                            and p.Caption.Text == "75%",
                        "labeled large progress not updated"
                    )
                    local arcHolder = assert(ring.Root:FindFirstChild("ProgressRing", true))
                    assert(
                        arcHolder.AbsoluteSize.X == 48
                            and arcHolder.AbsoluteSize.Y == 48
                            and ring.Caption.Text == "60%"
                            and ring.Caption.TextXAlignment == Enum.TextXAlignment.Center,
                        "circular progress not centered"
                    )
                    local arcs = 0
                    for _, o in ipairs(arcHolder:GetChildren()) do
                        if o.Name:match("^Arc%d+$") then
                            arcs += 1
                        end
                    end
                    assert(arcs == 24, "circular progress missing native segments")
                    for _, w in ipairs({ 900, 560 }) do
                        testWindow.Root.Size = UDim2.fromOffset(w, 550)
                        frameWait()
                        frameWait()
                        for i, box in ipairs(otp.Inputs) do
                            assert(
                                inside(box, otp.Root) and noOverlap(box, otp.ClearButton),
                                "OTP cell escapes or overlaps clear"
                            )
                            for j = 1, i - 1 do
                                assert(noOverlap(box, otp.Inputs[j]), "OTP boxes overlap")
                            end
                        end
                        for i, b in ipairs(amount.PresetButtons) do
                            assert(
                                inside(b, amount.Root) and noOverlap(b, amount.FormattedLabel),
                                "preset escapes amount control"
                            )
                            for j = 1, i - 1 do
                                assert(noOverlap(b, amount.PresetButtons[j]), "currency presets overlap")
                            end
                        end
                        assert(
                            inside(amount.CurrencyControl.Root, amount.Root)
                                and inside(amount.FormattedLabel, amount.Root),
                            "amount currency UI escapes"
                        )
                    end
                    log("V13_CONTROL_VARIANTS", {
                        otpCells = 6,
                        paste = true,
                        clear = true,
                        silent = true,
                        currency = true,
                        presets = 4,
                        progress = true,
                        circularArcs = arcs,
                    })
                end, debug.traceback)
                for _, input in ipairs(otp.Inputs) do
                    input:ReleaseFocus()
                end
                otp:Destroy()
                amount:Destroy()
                p:Destroy()
                ring:Destroy()
                testWindow.Root.Size = oldSize
                frameWait()
                assert(ok, err)
            end)
            check("V8 native interactive control state callback matrix", function()
                local measures = {}
                local function fixture(name, opts, expected, initial, nextValue, normalize)
                    local calls = {}
                    opts.OnChanged = function(v)
                        table.insert(calls, v)
                    end
                    local h = testUI:Create(name, page, opts)
                    frameWait()
                    assert(h:GetValue() == initial, name .. " initial value")
                    h:SetValue(nextValue)
                    frameWait()
                    assert(
                        h:GetValue() == expected and #calls == 1 and calls[1] == expected,
                        name .. " SetValue callback"
                    )
                    h:SetValue(nextValue)
                    assert(#calls == 1, name .. " duplicate value dispatched")
                    h:SetValue(initial, true)
                    assert(h:GetValue() == initial and #calls == 1, name .. " silent setter dispatched")
                    h:Destroy()
                    frameWait()
                    table.insert(measures, name)
                end
                fixture("Switch", { Value = false }, true, false, true)
                fixture("Checkbox", { Value = false }, true, false, true)
                fixture("Slider", { Min = 0, Max = 10, Step = 2, Value = 2 }, 8, 2, 7)
                fixture("NumberInput", { Min = 0, Max = 100, Step = 5, Value = 10 }, 100, 10, 139)
                fixture("SegmentedControl", { Options = { "A", "B" }, Value = "A" }, "B", "A", "B")
                fixture("RadioGroup", { Options = { "A", "B" }, Value = "A" }, "B", "A", "B")
                fixture("Input", { Value = "alpha" }, "beta", "alpha", "beta")
                fixture("Textarea", { Value = "first" }, "second", "first", "second")
                fixture("OTPInput", { Length = 4, Value = "123" }, "9876", "123", "x98765")
                local b = testUI:Button(page, {
                    Text = "Run action",
                    OnClick = function()
                        error("native QA must not dispatch physical input")
                    end,
                })
                frameWait()
                assert(b.Root.Active and b.Root.Selectable, "normal button not active")
                b:SetLoading(true)
                assert(
                    b:IsLoading() and not b.Root.Active and not b.Root.Selectable,
                    "loading button still active"
                )
                b:SetDisabled(true)
                b:SetLoading(false)
                assert(not b.Root.Active, "disabled button still active")
                b:SetDisabled(false)
                b:SetText("Changed action")
                frameWait()
                assert(
                    b.Root.Active
                        and b.Root.Selectable
                        and b.Root.Text == "Changed action"
                        and b.Root.TextFits,
                    "button state/label failed restore"
                )
                b:Destroy()
                log("V8_CONTROL_STATES", {
                    tested = measures,
                    buttonLoadingDisabled = true,
                    method = "native state API; actual Activated callbacks tested structurally",
                })
            end)

            check("V8 native icon buttons, loading art and half-rating", function()
                local b = testUI:Button(
                    page,
                    { Text = "Create report", Icon = "plus", Variant = "primary", Size = "sm" }
                )
                frameWait()
                local icon = assert(b.Root:FindFirstChild("Icon_plus", true))
                local caption = assert(b.Root:FindFirstChild("ButtonCaption"))
                assert(
                    icon.Visible and caption.Visible and caption.Text == "Create report" and caption.TextFits,
                    "icon button label or shape missing"
                )
                assert(
                    inside(icon, b.Root) and inside(caption, b.Root) and noOverlap(icon, caption),
                    "icon and button text geometry overlap"
                )
                b:SetLoading(true)
                frameWait()
                local loader = assert(b.Root:FindFirstChild("LoadingIndicator"))
                assert(
                    loader.Visible and not icon.Visible and not b.Root.Active,
                    "loading indicator/state missing"
                )
                b:SetLoading(false)
                frameWait()
                assert(icon.Visible and not loader.Visible and b.Root.Active, "button failed loading restore")
                b:Destroy()
                local value
                local rating = testUI:Rating(page, {
                    Value = 1,
                    Half = true,
                    OnChanged = function(v)
                        value = v
                    end,
                })
                rating:SetValue(3.5)
                frameWait()
                frameWait()
                assert(rating:GetValue() == 3.5 and value == 3.5, "half-rating value/callback")
                local halfCount = 0
                for _, label in ipairs(rating.Root:GetDescendants()) do
                    if textObject(label) and label.Text == "★" then
                        local clip = label.Parent
                        if clip.Visible and math.abs(clip.AbsoluteSize.X * 2 - label.AbsoluteSize.X) <= 1 then
                            halfCount += 1
                        end
                    end
                end
                assert(halfCount == 1, "native half-star fill geometry missing")
                rating:Destroy()
                local readOnly = testUI:Rating(page, { Value = 2.5, Half = true, ReadOnly = true })
                frameWait()
                local count = 0
                for _, obj in ipairs(readOnly.Root:GetChildren()) do
                    if obj:IsA("TextButton") then
                        count += 1
                        assert(not obj.Active and not obj.Selectable, "readonly rating interactive")
                    end
                end
                assert(count == 5 and readOnly:GetValue() == 2.5, "readonly rating not drawn")
                readOnly:Destroy()
                log(
                    "V8_ICON_RATING",
                    { iconGeometry = true, loadingArt = true, halfStar = true, readOnly = true }
                )
            end)

            check("V8 native HSV spectrum and color callbacks", function()
                local calls, color = 0, nil
                local h = testUI:ColorPicker(page, {
                    Value = "#2563EB",
                    OnChanged = function(v)
                        calls += 1
                        color = v
                    end,
                })
                frameWait()
                local sv = assert(h.Spectrum)
                local rail = assert(h.HueRail)
                local marker = assert(sv:FindFirstChild("SVMarker"))
                local hue = assert(rail:FindFirstChild("HueMarker"))
                assert(
                    sv.Active
                        and rail.Active
                        and inside(sv, h.Root)
                        and inside(rail, h.Root)
                        and noOverlap(sv, rail),
                    "native spectrum/hue geometry"
                )
                assert(h:SetHSV(0.25, 0.6, 0.8))
                frameWait()
                local hh, ss, vv = h:GetHSV()
                assert(
                    math.abs(hh - 0.25) < 0.001
                        and math.abs(ss - 0.6) < 0.001
                        and math.abs(vv - 0.8) < 0.001
                        and calls == 1,
                    "HSV state/callback"
                )
                local expected = Color3.fromHSV(0.25, 0.6, 0.8)
                assert(
                    color
                        and math.abs(color.R - expected.R) < 0.01
                        and math.abs(color.G - expected.G) < 0.01
                        and math.abs(color.B - expected.B) < 0.01,
                    "HSV callback emitted wrong color"
                )
                assert(
                    math.abs(marker.Position.X.Scale - 0.6) < 0.001
                        and math.abs(marker.Position.Y.Scale - 0.2) < 0.001
                        and hue.Position.X.Scale == 0.25,
                    "spectrum marker positions incorrect"
                )
                assert(not h:SetValue("not a hex") and calls == 1, "invalid hex changed color")
                h:SetHSV(0.5, 0.4, 0.7, true)
                assert(calls == 1, "silent HSV setter emitted")
                assert(h.Input.Text:sub(1, 1) == "#", "hex input did not update")
                h:Destroy()
                frameWait()
                log("V8_COLOR", {
                    hue = true,
                    saturation = true,
                    value = true,
                    marker = true,
                    callback = true,
                    invalidHex = true,
                    silent = true,
                })
            end)
            check("V8 expanded Kanban layout and local AI artifact actions", function()
                local before = #overlay:GetDescendants()
                local removed = 0
                local h = testUI:KanbanBoard(page, {
                    Columns = { "Queued", "Review", "Done" },
                    Items = {
                        { Id = "one", Title = "First", Category = "Design", Column = "Queued" },
                        { Id = "two", Title = "Second", Category = "QA", Column = "Review" },
                    },
                    OnRemove = function()
                        removed += 1
                    end,
                })
                testWindow.Root.Size = UDim2.fromOffset(1240, 560)
                frameWait()
                frameWait()
                assert(h.ColumnCount == 3, "wide Kanban did not arrange three columns")
                testWindow.Root.Size = UDim2.fromOffset(560, 440)
                frameWait()
                frameWait()
                assert(h.ColumnCount == 1, "narrow Kanban did not stack")
                assert(h:SetCategoryFilter("Design"))
                frameWait()
                local cards = 0
                for _, v in ipairs(h.Root:GetDescendants()) do
                    if v.Name == "KanbanTask" and v.Visible then
                        cards += 1
                    end
                end
                assert(cards == 1, "category filter didn't apply")
                assert(
                    h:SetCategoryFilter(nil) and h:Remove("two") and removed == 1 and not h:Remove("two"),
                    "task removal callback"
                )
                h:OpenCreate()
                frameWait()
                frameWait()
                assert(
                    overlay:FindFirstChild("KanbanCreateForm", true)
                        and overlay:FindFirstChild("KanbanSubmit", true),
                    "create-task dialog not mounted"
                )
                h:Destroy()
                frameWait()
                assert(#overlay:GetDescendants() == before, "Kanban create dialog leaked portal")
                local copied = nil
                local chat = testUI:AIChatThread(page, {
                    Messages = {
                        {
                            Role = "Assistant",
                            Text = "Fictional result",
                            ToolCalls = {
                                { ToolName = "Local check", Status = "success", OutputJson = "{ok:true}" },
                            },
                            Artifact = { Title = "example.lua", Code = "return 17" },
                        },
                    },
                    OnCopyArtifact = function(code, title, index)
                        copied = { code, title, index }
                    end,
                })
                frameWait()
                assert(
                    chat.Root:FindFirstChild("ToolCallExecutionCard", true)
                        and chat.Root:FindFirstChild("CodeArtifactCard", true),
                    "chat tool/artifact cards missing"
                )
                assert(chat:SetToolExpanded(1, 1, true))
                frameWait()
                assert(chat:SetArtifactExpanded(1, true))
                frameWait()
                local artifact = assert(chat.Root:FindFirstChild("CodeArtifactCard", true))
                local box = assert(artifact:FindFirstChild("ArtifactText", true))
                assert(
                    box:IsA("TextBox") and not box.TextEditable and box.Text == "return 17",
                    "artifact preview not read-only"
                )
                assert(
                    chat:RequestArtifactCopy(1) == "return 17"
                        and copied
                        and copied[1] == "return 17"
                        and copied[2] == "example.lua"
                        and copied[3] == 1,
                    "copy callback wrong data"
                )
                chat:SetArtifactExpanded(1, false)
                frameWait()
                local pane = assert(artifact:FindFirstChild("DisclosureBody", true))
                assert(not pane.Visible, "artifact did not collapse")
                chat:Destroy()
                frameWait()
                log("V8_BOARD_ARTIFACT", {
                    wideColumns = true,
                    narrowStack = true,
                    category = true,
                    remove = true,
                    createPopup = true,
                    toolDisclosure = true,
                    codePreview = true,
                    copyCallback = true,
                    note = "local callback, no OS clipboard access",
                })
            end)
            check("V8 showcase settings drawer applies actual session state", function()
                local selected = win.Selected
                local oldCompact, oldMotion = win.Collapsed, ui.ReducedMotion
                assert(win:SelectTab("Menus & dialogs"))
                frameWait()
                local tab = win.Selected
                local drawer = assert(tab.SettingsDrawer, "showcase settings drawer not exposed")
                drawer:Open()
                task.wait(0.25)
                frameWait()
                assert(drawer:IsOpen(), "settings drawer not open")
                local controls = assert(tab.DrawerSettings, "settings content missing")
                controls.Compact:SetValue(false)
                frameWait()
                local full = win.SidebarContainer.AbsoluteSize.X
                controls.Compact:SetValue(true)
                frameWait()
                frameWait()
                assert(
                    win.Collapsed and win.SidebarContainer.AbsoluteSize.X < full,
                    "compact setting did not change actual sidebar"
                )
                local compact = win.SidebarContainer.AbsoluteSize.X
                controls.Motion:SetValue(not oldMotion)
                frameWait()
                assert(ui.ReducedMotion == not oldMotion, "motion setting did not update actual UI")
                drawer:Close()
                frameWait()
                assert(not drawer:IsOpen(), "settings drawer close failed")
                drawer:Open()
                task.wait(0.25)
                frameWait()
                controls = assert(tab.DrawerSettings)
                assert(
                    controls.Compact:GetValue() == true and controls.Motion:GetValue() == not oldMotion,
                    "reopened settings not persisted"
                )
                controls.Compact:SetValue(oldCompact)
                controls.Motion:SetValue(oldMotion)
                drawer:Close()
                frameWait()
                assert(
                    win.Collapsed == oldCompact and ui.ReducedMotion == oldMotion,
                    "settings failed restore"
                )
                win:SelectTab(selected)
                frameWait()
                log("V8_SETTINGS", {
                    sidebarExpanded = full,
                    sidebarCompact = compact,
                    motionChanged = true,
                    persisted = true,
                    restored = true,
                    method = "native public state changes; reset/launcher physical click separately tested structurally",
                })
            end)
            check("V10 real Top accounts pagination and equal toolbar spacing", function()
                local previous, oldSize, oldPosition, oldCollapsed =
                    win.Selected, win.Root.Size, win.Root.Position, win.Collapsed
                assert(win:SelectTab("Overview"))
                frameWait()
                local tab = win.Selected
                local h = assert(tab.AccountsTable)
                local oldPage = h:GetPage()
                local pager = assert(h.Pager)
                local toolbar = assert(h.Toolbar)
                local function rows()
                    local out = {}
                    local holder = assert(h.Root:FindFirstChild("Rows", true))
                    for _, row in ipairs(holder:GetChildren()) do
                        if row.Name == "TableRow" then
                            local cell = assert(row:FindFirstChild("Cell_Name"))
                            local name = assert(cell:FindFirstChildOfClass("TextButton"))
                            table.insert(out, { y = row.AbsolutePosition.Y, text = name.Text })
                        end
                    end
                    table.sort(out, function(a, b)
                        return a.y < b.y
                    end)
                    return out
                end
                local function verifyPage(index, first, last)
                    frameWait()
                    local r = rows()
                    assert(
                        h:GetPage() == index and #r == 5 and r[1].text == first and r[5].text == last,
                        "pagination did not change displayed account slice"
                    )
                    assert(
                        pager.Prev.Active == (index > 1)
                            and pager.Prev.Selectable == (index > 1)
                            and pager.Next.Active == (index < 3)
                            and pager.Next.Selectable == (index < 3),
                        "pagination edge disabled state wrong"
                    )
                    log("V10_ACCOUNTS_PAGE", {
                        page = index,
                        count = #r,
                        first = r[1].text,
                        last = r[5].text,
                        status = pager.Status.Text,
                        indicator = pager.Indicator.Text,
                        previous = pager.Prev.Active,
                        next = pager.Next.Active,
                    })
                end
                local ok, err = xpcall(function()
                    h:SetQuery("")
                    h:SetFilter("All")
                    h:SetPage(1)
                    frameWait()
                    assert(h:GetPageCount() == 3, "actual 15-record showcase did not expose 3 pages")
                    verifyPage(1, "Linear Orbit", "Evergreen Systems")
                    assert(not h:PreviousPage(), "previous crossed page boundary")
                    assert(h:NextPage())
                    verifyPage(2, "Harbor Research", "Juniper Design")
                    assert(h:NextPage())
                    verifyPage(3, "Meridian Labs", "Fern Analytics")
                    assert(not h:NextPage(), "next crossed page boundary")
                    assert(h:PreviousPage())
                    verifyPage(2, "Harbor Research", "Juniper Design")
                    h:SetFilter("Active")
                    frameWait()
                    assert(
                        h:GetPage() == 1 and h:GetPageCount() == 2 and #rows() == 5,
                        "filter did not reset/clamp page"
                    )
                    assert(h:NextPage())
                    frameWait()
                    assert(#rows() == 3, "filtered final page did not show 3 remaining records")
                    h:SetQuery("Fern")
                    frameWait()
                    assert(
                        h:GetPage() == 1
                            and h:GetPageCount() == 1
                            and #rows() == 1
                            and rows()[1].text == "Fern Analytics"
                            and not pager.Next.Active
                            and not pager.Prev.Active,
                        "query did not reset or update edge state"
                    )
                    h:SetQuery("")
                    h:SetFilter("All")
                    verifyPage(1, "Linear Orbit", "Evergreen Systems")
                    for _, width in ipairs({ 1240, 760, 560 }) do
                        win:SetSidebarCollapsed(false)
                        win.Root.Size = UDim2.fromOffset(width, 600)
                        frameWait()
                        frameWait()
                        local group = { toolbar.Filter, toolbar.Columns, toolbar.Export }
                        local ref = group[1].AbsoluteSize
                        for i, b in ipairs(group) do
                            assert(
                                inside(b, toolbar.Root)
                                    and near(b.AbsoluteSize.X, ref.X)
                                    and b.AbsoluteSize.Y == 32
                                    and noOverlap(b, toolbar.Search),
                                "toolbar action size/containment differs"
                            )
                            if i > 1 then
                                local a, z = rect(group[i - 1]), rect(b)
                                assert(noOverlap(group[i - 1], b), "toolbar actions overlap")
                                if math.abs(a.t - z.t) < 2 then
                                    assert(
                                        math.abs(z.l - a.r - 6) <= 1,
                                        "toolbar horizontal gap not 6 pixels"
                                    )
                                end
                            end
                        end
                        assert(inside(toolbar.Search, toolbar.Root), "table search escaped toolbar")
                        local p, i, n = pager.Prev, pager.Indicator, pager.Next
                        local pr, ir, nr = rect(p), rect(i), rect(n)
                        assert(
                            inside(p, pager.Root)
                                and inside(i, pager.Root)
                                and inside(n, pager.Root)
                                and near(p.AbsoluteSize.X, n.AbsoluteSize.X)
                                and near(p.AbsoluteSize.Y, n.AbsoluteSize.Y),
                            "pager arrow geometry differs"
                        )
                        assert(
                            noOverlap(p, i)
                                and noOverlap(i, n)
                                and noOverlap(pager.Status, pager.Root)
                                and math.abs((ir.l - pr.r) - (nr.l - ir.r)) <= 2,
                            "pager gaps or status overlap"
                        )
                        log("V10_ACCOUNTS_LAYOUT", {
                            width = width,
                            toolbar = rect(toolbar.Root),
                            filter = rect(group[1]),
                            columns = rect(group[2]),
                            export = rect(group[3]),
                            pager = rect(pager.Root),
                            prev = pr,
                            indicator = ir,
                            next = nr,
                        })
                    end
                end, debug.traceback)
                h:SetQuery("")
                h:SetFilter("All")
                h:SetPage(oldPage)
                win.Root.Size = oldSize
                win.Root.Position = oldPosition
                win:SetSidebarCollapsed(oldCollapsed)
                win:SelectTab(previous)
                frameWait()
                assert(ok, err)
            end)
            check("V9 button grid has no persistent action-status row", function()
                local previous = win.Selected
                assert(win:SelectTab("Controls"))
                frameWait()
                frameWait()
                local tab = win.Selected
                local grid = assert(tab.Content:FindFirstChild("ButtonPreviewGrid", true))
                assert(
                    not tab.Content:FindFirstChild("ButtonActionStatus", true),
                    "stray persistent button action status retained"
                )
                local cards = {}
                for _, v in pairs(tab.StyleButtons) do
                    local g = assert(v.Root)
                    assert(
                        g.Parent == grid and g.Visible and g.Active and inside(g, grid),
                        "style button not contained by its grid: " .. g.Name
                    )
                    for _, old in ipairs(cards) do
                        assert(noOverlap(g, old), "style buttons geometrically overlap")
                    end
                    table.insert(cards, g)
                end
                assert(#cards == 6, "missing style button sample")
                log("V9_BUTTON_GRID", {
                    count = #cards,
                    grid = rect(grid),
                    noPersistentStatus = true,
                    method = "native layout; actual Activated callback verified structurally",
                })
                win:SelectTab(previous)
                frameWait()
            end)
            check("V10 wrapped style buttons stay inside entire card and scrolling page", function()
                local previous, oldSize, oldPosition, oldCollapsed =
                    win.Selected, win.Root.Size, win.Root.Position, win.Collapsed
                assert(win:SelectTab("Controls"))
                frameWait()
                local tab = win.Selected
                local host = tab.Content
                local grid = assert(tab.ButtonVariantsGrid)
                local card = assert(tab.ButtonVariantsCard)
                assert(
                    card.Parent == host and grid:IsDescendantOf(card),
                    "button variants not in expected card"
                )
                local body = assert(tab.ButtonVariantsBody)
                local oldScroll = host.CanvasPosition
                local ok, err = xpcall(function()
                    for _, width in ipairs({ 1240, 760, 560 }) do
                        win:SetSidebarCollapsed(false)
                        win.Root.Size = UDim2.fromOffset(width, 600)
                        frameWait()
                        frameWait()
                        frameWait()
                        local cr, gr, br, hr = rect(card), rect(grid), rect(body), rect(host)
                        log("V10_BUTTON_CARD", {
                            width = width,
                            card = cr,
                            body = br,
                            grid = gr,
                            page = hr,
                            canvas = pair(host.AbsoluteCanvasSize),
                            scroll = pair(host.CanvasPosition),
                        })
                        assert(
                            inside(grid, body) and inside(body, card) and inside(grid, card),
                            "button grid/body exceeds enclosing card"
                        )
                        assert(cr.b - gr.b >= 6, "button grid intrudes into rounded card bottom padding")
                        assert(
                            cr.l >= hr.l - 2
                                and cr.r <= hr.r + 2
                                and cr.b - hr.t + host.CanvasPosition.Y <= host.AbsoluteCanvasSize.Y + 2,
                            "card exceeds scrollable content extent"
                        )
                        local header = assert(tab.ButtonVariantsHeader)
                        assert(noOverlap(header, grid), "button grid overlaps card heading")
                        local buttons, rows = {}, {}
                        local minY, maxY = math.huge, -math.huge
                        for _, handle in pairs(tab.StyleButtons) do
                            local b = assert(handle.Root)
                            local r = rect(b)
                            assert(
                                inside(b, grid) and inside(b, body) and inside(b, card),
                                "wrapped button escapes enclosing card"
                            )
                            for _, old in ipairs(buttons) do
                                assert(noOverlap(b, old), "wrapped buttons overlap")
                            end
                            table.insert(buttons, b)
                            rows[math.floor(r.t + 0.5)] = true
                            minY = math.min(minY, r.t)
                            maxY = math.max(maxY, r.b)
                        end
                        local rowCount = 0
                        for _ in pairs(rows) do
                            rowCount += 1
                        end
                        local layout = assert(tab.ButtonVariantLayout)
                        assert(
                            #buttons == 6
                                and rowCount == layout.Rows
                                and rowCount >= 2
                                and grid.AbsoluteSize.Y + 2 >= maxY - minY
                                and math.abs(card.AbsoluteSize.Y - layout.CardHeight) <= 1,
                            "grid failed to measure wrapped rows/card height"
                        )
                        for _, other in ipairs(host:GetChildren()) do
                            if other ~= card and other:IsA("GuiObject") and other.Visible then
                                assert(
                                    noOverlap(card, other),
                                    "button variants card overlaps adjacent page sibling " .. other.Name
                                )
                            end
                        end
                        assert(not host:FindFirstChild("ButtonActionStatus", true), "status row returned")
                        log("V10_BUTTON_WRAP", {
                            width = width,
                            rows = rowCount,
                            buttonCount = #buttons,
                            gridHeight = grid.AbsoluteSize.Y,
                            actualButtonSpan = maxY - minY,
                            bottomGap = cr.b - gr.b,
                        })
                    end
                end, debug.traceback)
                win.Root.Size = oldSize
                win.Root.Position = oldPosition
                win:SetSidebarCollapsed(oldCollapsed)
                host.CanvasPosition = oldScroll
                win:SelectTab(previous)
                frameWait()
                assert(ok, err)
            end)
            check("V9 showcase control widgets change actual local sample state", function()
                local previous = win.Selected
                assert(win:SelectTab("Controls"))
                frameWait()
                local tab = win.Selected
                local c = assert(tab.PreviewControls)
                local p = assert(tab.LinkedPreview)
                local old = {
                    c.Visibility:GetValue(),
                    c.Opacity:GetValue(),
                    c.Density:GetValue(),
                    c.Range:GetValue(),
                    c.Color:GetValue(),
                    c.Rating:GetValue(),
                }
                local originalName = tab.WorkspaceName:GetValue()
                local copies = #tab.WorkspaceCopies
                local oldRole = tab.WorkspaceRole:GetValue()
                local success, err = xpcall(function()
                    c.Visibility:SetValue(false)
                    frameWait()
                    assert(not p.Root.Visible, "checkbox did not hide actual preview")
                    c.Visibility:SetValue(true)
                    frameWait()
                    assert(p.Root.Visible, "checkbox did not show preview")
                    c.Opacity:SetValue(25)
                    frameWait()
                    assert(
                        math.abs(p.Swatch.BackgroundTransparency - 0.75) < 0.001,
                        "slider did not change swatch opacity"
                    )
                    c.Density:SetValue("Compact")
                    frameWait()
                    assert(
                        p.Root.AbsoluteSize.Y == 44 and p.Title.Text == "Compact preview",
                        "radio did not change density"
                    )
                    c.Range:SetValue("7 days")
                    frameWait()
                    assert(p.Range.Text == "7 days", "segmented control did not change range")
                    c.Color:SetValue("#ff8800")
                    frameWait()
                    local v = p.Swatch.BackgroundColor3
                    assert(
                        v.R > 0.99 and math.abs(v.G - 136 / 255) < 0.01 and v.B < 0.01,
                        "picker did not change rendered swatch"
                    )
                    c.Rating:SetValue(4.5)
                    frameWait()
                    assert(c.Rating:GetValue() == 4.5, "half rating state did not change")
                    tab.WorkspaceRole:SetValue("editor")
                    assert(tab.WorkspaceRole:GetValue() == "editor", "role state did not update")
                    assert(tab:WorkspaceAction("Duplicate"))
                    assert(
                        #tab.WorkspaceCopies == copies + 1
                            and tab.WorkspaceName:GetValue() == originalName .. " (copy)",
                        "duplicate workspace did not update sample"
                    )
                    assert(not tab:WorkspaceAction("unknown"), "unknown workspace action accepted")
                end, debug.traceback)
                c.Visibility:SetValue(old[1])
                c.Opacity:SetValue(old[2])
                c.Density:SetValue(old[3])
                c.Range:SetValue(old[4])
                c.Color:SetValue(old[5])
                c.Rating:SetValue(old[6])
                tab.WorkspaceRole:SetValue(oldRole)
                tab.WorkspaceName:SetValue(originalName)
                while #tab.WorkspaceCopies > copies do
                    table.remove(tab.WorkspaceCopies)
                end
                win:SelectTab(previous)
                frameWait()
                assert(success, err)
                log("V9_LINKED_WIDGETS", {
                    visibility = true,
                    opacity = true,
                    density = true,
                    range = true,
                    color = true,
                    halfRating = true,
                    role = true,
                    duplicate = true,
                    method = "native state/callback paths; physical input and modal confirmation tested separately structurally",
                })
            end)
            check("V10 workflow active indicator Dot/Spinner state and native motion lifecycle", function()
                local oldMotion = testUI.ReducedMotion
                testUI:SetReducedMotion(true)
                local function countMotionObservers()
                    local n = 0
                    for _ in pairs(testUI._reducedMotionObserversV10 or {}) do
                        n += 1
                    end
                    return n
                end
                local observerBefore = countMotionObservers()
                local spinWindow = testUI:CreateWindow({
                    Title = "Indicator fixture",
                    Size = UDim2.fromOffset(580, 550),
                    LoadAvatar = false,
                })
                local spinTab = spinWindow:AddTab({ Title = "Indicator" })
                frameWait()
                local beforeWorkflow = countMotionObservers()
                local h = testUI:AgentProgress(spinTab.Content, {
                    Stages = { { Title = "One", Seconds = 6 }, { Title = "Two", Seconds = 6 } },
                    Simulate = false,
                    ActiveIndicator = "Dot",
                })
                frameWait()
                frameWait()
                assert(
                    countMotionObservers() == beforeWorkflow + 1,
                    "workflow did not register one reduced-motion observer"
                )
                local function stableRotation(spinner)
                    task.wait(0.07)
                    local r = spinner.Rotation
                    task.wait(0.18)
                    return math.abs(spinner.Rotation - r) < 0.01
                end
                local ok, err = xpcall(function()
                    local dot = assert(h.Root:FindFirstChild("WorkflowActiveDot", true))
                    assert(
                        h:GetActiveIndicator() == "Dot" and dot.Visible and inside(dot, dot.Parent),
                        "default active dot missing"
                    )
                    assert(h:SetActiveIndicator("Spinner"))
                    frameWait()
                    local spinner = assert(h.Root:FindFirstChild("WorkflowActiveSpinner", true))
                    assert(
                        h:GetActiveIndicator() == "Spinner"
                            and spinner.Visible
                            and not dot.Visible
                            and inside(spinner, spinner.Parent),
                        "static spinner missing"
                    )
                    assert(stableRotation(spinner), "reduced motion should keep spinner still")
                    local before = testUI:GetMetrics()
                    for i = 1, 10 do
                        assert(h:SetActiveIndicator(i % 2 == 1 and "Dot" or "Spinner"))
                    end
                    local after = testUI:GetMetrics()
                    assert(
                        after.CreatedInstances == before.CreatedInstances,
                        "indicator changes created repeated GUI"
                    )
                    assert(
                        not h:SetActiveIndicator("invalid") and h:GetActiveIndicator() == "Spinner",
                        "invalid indicator mode accepted"
                    )
                    testUI:SetReducedMotion(false)
                    frameWait()
                    local r = spinner.Rotation
                    task.wait(0.2)
                    assert(math.abs(spinner.Rotation - r) > 1, "native visible spinner did not animate")
                    h:SetPaused(true)
                    frameWait()
                    assert(not spinner.Visible and stableRotation(spinner), "paused spinner still animating")
                    h:SetPaused(false)
                    frameWait()
                    assert(spinner.Visible, "resumed spinner not visible")
                    h:SetStage(2)
                    frameWait()
                    assert(
                        spinner.Parent
                            and spinner.Parent.Name == "WorkflowStep"
                            and inside(spinner, spinner.Parent),
                        "spinner not in active row"
                    )
                    spinWindow:SetVisible(false)
                    task.wait(0.5)
                    frameWait()
                    assert(stableRotation(spinner), "hidden window left spinner animating")
                    spinWindow:SetVisible(true)
                    frameWait()
                    testUI:SetReducedMotion(true)
                    frameWait()
                    assert(stableRotation(spinner), "reduced motion did not stop existing animation")
                    h:Advance(20)
                    frameWait()
                    assert(
                        h.Completed and not spinner.Visible and stableRotation(spinner),
                        "completed workflow left active spinner"
                    )
                    assert(h:SetActiveIndicator("Dot"))
                    frameWait()
                    assert(not dot.Visible, "completed workflow left active dot")
                    log("V10_INDICATOR", {
                        dot = true,
                        spinner = true,
                        motion = true,
                        reduced = true,
                        paused = true,
                        hidden = true,
                        completed = true,
                        createdDelta = after.CreatedInstances - before.CreatedInstances,
                        method = "actual native Rotation samples, API mode changes",
                    })
                end, debug.traceback)
                h:Destroy()
                spinWindow:Destroy()
                testUI:SetReducedMotion(oldMotion)
                frameWait()
                assert(
                    countMotionObservers() == observerBefore,
                    "destroyed workflow retained motion observer"
                )
                assert(ok, err)
            end)
            check("V9 workflow pin/follow and token compact controls change rendered state", function()
                local previous = win.Selected
                assert(win:SelectTab("Workflows"))
                frameWait()
                local tab = win.Selected
                local h = assert(tab.Workflow)
                local oldPaused = h.Paused
                h:SetPaused(true)
                local success, err = xpcall(function()
                    h:SetStage(1)
                    h:SetFollowActive(true)
                    assert(h.InspectedStage == 1 and h.FollowActive)
                    assert(h:Inspect(3))
                    frameWait()
                    local follow = assert(h.Root:FindFirstChild("WorkflowFollow", true))
                    assert(
                        h.InspectedStage == 3 and not h.FollowActive and follow.Visible,
                        "inspect did not pin selected detail"
                    )
                    h:SetStage(2)
                    frameWait()
                    assert(h.InspectedStage == 3, "automatic stage transition overwrote pinned detail")
                    h:SetFollowActive(true)
                    frameWait()
                    assert(
                        h.InspectedStage == 2 and not follow.Visible,
                        "follow did not return to active step"
                    )
                    local tokens = assert(tab.TokenUsage)
                    local legend = assert(tokens.Root:FindFirstChild("Breakdown", true))
                    local button = assert(tokens.Root:FindFirstChild("ContextCompact", true))
                    tokens:SetCompacted(true)
                    frameWait()
                    assert(
                        tokens.Compacted and not legend.Visible and button.Text == "Expand",
                        "token compact did not hide legend"
                    )
                    tokens:SetCompacted(false)
                    frameWait()
                    assert(
                        not tokens.Compacted and legend.Visible and button.Text == "Compact",
                        "token expand did not restore legend"
                    )
                    local board = assert(tab.Board)
                    local count = #board:GetItems()
                    assert(board:Add({ Id = "native-qa-9", Title = "QA local task", Column = "To do" }))
                    assert(board:Move("native-qa-9", "Done"))
                    local moved = false
                    for _, item in ipairs(board:GetItems()) do
                        if item.Id == "native-qa-9" and item.Column == "Done" then
                            moved = true
                        end
                    end
                    assert(
                        moved and board:Remove("native-qa-9") and #board:GetItems() == count,
                        "task actions did not update local model"
                    )
                end, debug.traceback)
                h:SetStage(1)
                h:SetFollowActive(true)
                h:SetPaused(oldPaused)
                win:SelectTab(previous)
                frameWait()
                assert(success, err)
                log("V9_WORKFLOW_WIDGETS", {
                    pin = true,
                    follow = true,
                    tokenCompact = true,
                    taskAddMoveRemove = true,
                    method = "native public state and actual rendered visibility; pointer not simulated",
                })
            end)
            check("V10 showcase workflow indicator selector and board icon containment", function()
                local previous, oldSize, oldPosition, oldCollapsed =
                    win.Selected, win.Root.Size, win.Root.Position, win.Collapsed
                assert(win:SelectTab("Workflows"))
                frameWait()
                local tab = win.Selected
                local h = assert(tab.Workflow)
                local indicator = assert(tab.WorkflowIndicator)
                local old = h:GetActiveIndicator()
                local ok, err = xpcall(function()
                    indicator:SetValue("Spinner")
                    frameWait()
                    assert(
                        h:GetActiveIndicator() == "Spinner",
                        "showcase selector did not switch actual indicator"
                    )
                    assert(h:SetActiveIndicator("Dot"))
                    frameWait()
                    assert(indicator:GetValue() == "Dot", "workflow mode did not synchronize selector")
                    local board = assert(tab.Board)
                    for _, width in ipairs({ 1240, 760, 560 }) do
                        win:SetSidebarCollapsed(false)
                        win.Root.Size = UDim2.fromOffset(width, 600)
                        frameWait()
                        frameWait()
                        local count = 0
                        for _, card in ipairs(board.Root:GetDescendants()) do
                            if card.Name == "KanbanTask" and card.Visible then
                                count += 1
                                local row = assert(card:FindFirstChild("TaskActions", true))
                                local selectBox = assert(card:FindFirstChild("TaskMoveSelect", true))
                                local prior = nil
                                assert(
                                    inside(row, card)
                                        and inside(selectBox, card)
                                        and noOverlap(row, selectBox),
                                    "board actions or move selector escapes/overlaps task card"
                                )
                                for _, name in ipairs({ "TaskMoveLeft", "TaskMoveRight", "TaskRemove" }) do
                                    local b = assert(row:FindFirstChild(name, true))
                                    assert(
                                        inside(b, row) and inside(b, card),
                                        "task icon button outside actions/card: " .. name
                                    )
                                    if prior then
                                        assert(noOverlap(prior, b), "task action buttons overlap")
                                    end
                                    prior = b
                                    for _, child in ipairs(b:GetChildren()) do
                                        if child:IsA("GuiObject") and child.Visible then
                                            assert(inside(child, b), "task action icon artwork not contained")
                                        end
                                    end
                                end
                                for _, child in ipairs(selectBox:GetDescendants()) do
                                    if
                                        child:IsA("GuiObject")
                                        and child.Visible
                                        and (child.Name:find("Caret") or child.Name:find("Chevron"))
                                    then
                                        assert(
                                            inside(child, selectBox),
                                            "move selector arrow escapes compact selector"
                                        )
                                    end
                                end
                                log("V10_BOARD_CARD", {
                                    width = width,
                                    card = rect(card),
                                    actions = rect(row),
                                    selector = rect(selectBox),
                                })
                            end
                        end
                        assert(count == 3, "expected three visible showcase board task cards")
                    end
                end, debug.traceback)
                h:SetActiveIndicator(old)
                win.Root.Size = oldSize
                win.Root.Position = oldPosition
                win:SetSidebarCollapsed(oldCollapsed)
                win:SelectTab(previous)
                frameWait()
                assert(ok, err)
            end)
            check("V9 responsive workflow art contained in its native card", function()
                local previous, oldSize, oldPosition, oldCollapsed =
                    win.Selected, win.Root.Size, win.Root.Position, win.Collapsed
                assert(win:SelectTab("Workflows"))
                frameWait()
                frameWait()
                local tab = win.Selected
                local h = assert(tab.Workflow)
                local oldPaused = h.Paused
                h:SetPaused(true)
                local ok, err = xpcall(function()
                    for _, w in ipairs({ 1240, 760, 560 }) do
                        win:SetSidebarCollapsed(false)
                        win.Root.Size = UDim2.fromOffset(w, 700)
                        frameWait()
                        frameWait()
                        local aside = assert(tab.WorkflowAside)
                        local main = assert(tab.WorkflowMain)
                        local shell = assert(tab.WorkflowColumns)
                        assert(
                            inside(aside, shell) and inside(main, shell) and noOverlap(main, aside),
                            "workflow columns escape or overlap responsive container"
                        )
                        for i = 1, 5 do
                            assert(h:Inspect(i))
                            frameWait()
                            frameWait()
                            local region = assert(h.Root:FindFirstChild("WorkflowPreview", true))
                            local artwork = assert(region:FindFirstChild("WorkflowArtwork", true))
                            local artifact = assert(artwork:FindFirstChild("SampleArtifact", true))
                            local scale = assert(artwork:FindFirstChildOfClass("UIScale"))
                            assert(
                                region.Visible
                                    and region.ClipsDescendants
                                    and artwork.AbsoluteSize.X > 0
                                    and artwork.AbsoluteSize.Y > 0,
                                "workflow preview not visible/contained"
                            )
                            log("V9_WORKFLOW_ART", {
                                width = w,
                                stage = i,
                                region = rect(region),
                                canvas = rect(artwork),
                                artifact = rect(artifact),
                                scale = scale.Scale,
                            })
                            assert(
                                scale.Scale > 0 and scale.Scale <= 1 and inside(artwork, region),
                                "workflow artwork escapes preview region"
                            )
                            local ar, rr = rect(artwork), rect(region)
                            assert(
                                math.abs((ar.l + ar.r) - (rr.l + rr.r)) <= 4
                                    and math.abs((ar.t + ar.b) - (rr.t + rr.b)) <= 4,
                                "workflow artwork is not centered"
                            )
                            assert(inside(artifact, artwork), "sample artwork escapes fixed canvas")
                            local count = 0
                            for _, g in ipairs(artifact:GetDescendants()) do
                                if g:IsA("GuiObject") and g.Visible then
                                    count += 1
                                    assert(
                                        g.AbsoluteSize.X >= 0
                                            and g.AbsoluteSize.Y >= 0
                                            and inside(g, artifact),
                                        "workflow preview child escapes art: "
                                            .. g.Name
                                            .. " stage "
                                            .. i
                                            .. " at "
                                            .. w
                                    )
                                end
                            end
                            assert(count > 0, "missing workflow sample artwork children")
                        end
                    end
                end, debug.traceback)
                win.Root.Size = oldSize
                win.Root.Position = oldPosition
                win:SetSidebarCollapsed(oldCollapsed)
                h:SetPaused(oldPaused)
                win:SelectTab(previous)
                frameWait()
                assert(ok, err)
            end)
            check("V15 native shortcut diagnostics opt-in, fallback and no synthetic input", function()
                local u = UI.new({
                    Parent = ui.Root.Parent,
                    Name = "EtherealQA_Shortcut",
                    ReducedMotion = true,
                    SearchFallbackKey = "F4",
                    SearchShortcutDiagnostics = true,
                })
                frameWait()
                local w = u:CreateWindow({ Title = "Shortcut settings", LoadAvatar = false })
                w:AddTab({ Title = "Home" })
                frameWait()
                local diagnostics = u:GetSearchShortcutDiagnostics()
                assert(
                    u:GetSearchFallbackKey() == "F4"
                        and u:IsSearchFallbackKey(Enum.KeyCode.F4)
                        and not u:IsSearchFallbackKey("F3")
                )
                assert(
                    diagnostics.Enabled
                        and diagnostics.PrimaryDelivered == 0
                        and diagnostics.FallbackDelivered == 0
                        and diagnostics.Opened == 0
                )
                diagnostics.Opened = 999
                assert(
                    u:GetSearchShortcutDiagnostics().Opened == 0,
                    "aggregate diagnostics exposed mutable data"
                )
                w.Search:Open()
                frameWait()
                assert(w.Search:IsOpen())
                w.Search:Close()
                frameWait()
                assert(
                    u:GetSearchShortcutDiagnostics().Opened == 0
                        and u:GetSearchShortcutDiagnostics().PrimaryDelivered == 0,
                    "programmatic menu open was misreported as physical shortcut"
                )
                assert(u:SetSearchShortcutDiagnostics(false) and not u:GetSearchShortcutDiagnostics().Enabled)
                assert(not pcall(function()
                    UI.new({ Parent = ui.Root.Parent, SearchFallbackKey = "K" })
                end), "non-function fallback was accepted")
                u:Destroy()
                frameWait()
                local feature = ui:GetSearchFallbackKey()
                assert(feature == "F4", "showcase Studio fallback missing")
                log("V15_SHORTCUT_CONFIGURATION", {
                    fallback = feature,
                    aggregateOptIn = true,
                    programmaticNotCounted = true,
                    diagnosticSnapshot = true,
                    note = "No hardware input synthesized; user must physically test Ctrl+K and F4. Optional ShortcutProbe reads aggregate counters for 60 seconds only.",
                })
            end)
            check("V15 actual showcase local account links and configured preview", function()
                local oldTab = win.Selected
                local oldMotion = ui.ReducedMotion
                local config = win:GetMotionConfig()
                local preview
                local ok, why = xpcall(function()
                    win:Focus()
                    win:SelectTab("Overview")
                    frameWait()
                    assert(
                        win:GetProfileRole() == "Workspace member",
                        "demo role is not its declared local label"
                    )
                    local actions = {}
                    for _, a in ipairs(win:GetProfileActions()) do
                        if a.Id then
                            actions[a.Id] = a
                        end
                    end
                    assert(actions.appearance and actions.shortcuts and actions.session)
                    assert(win:OpenProfileMenu())
                    frameWait()
                    local pm = assert(ui.overlay:FindFirstChild("ProfileMenu", true))
                    assert(pm:FindFirstChild("ProfileRole", true).Text == "Workspace member")
                    win:CloseProfileMenu()
                    frameWait()
                    -- Invoke the real registered application callback explicitly; native GUI
                    -- Activated/dismissal is verified independently in structural signal tests.
                    actions.appearance.Callback(win)
                    frameWait()
                    frameWait()
                    local controls = win.Selected
                    assert(controls.Title == "Controls" and controls.PaletteCard)
                    local p, g = rect(controls.Content), rect(controls.PaletteCard)
                    assert(
                        g.b >= p.t and g.t <= p.b and controls.Content.CanvasPosition.Y > 0,
                        "Appearance action did not navigate/scroll to actual palette"
                    )
                    actions.shortcuts.Callback(win)
                    frameWait()
                    frameWait()
                    p, g = rect(controls.Content), rect(controls.PreviewControls.Visibility.Root)
                    assert(
                        win.Selected == controls and g.b >= p.t and g.t <= p.b,
                        "Shortcuts action did not scroll to actual toggle binding"
                    )
                    actions.session.Callback(win)
                    frameWait()
                    local session = assert(ui.overlay:FindFirstChild("PopupLayer"))
                    local honest = false
                    for _, node in ipairs(session:GetDescendants()) do
                        if
                            node:IsA("TextLabel")
                            and node.Text:find(
                                "No account settings, permissions or external data are changed.",
                                1,
                                true
                            )
                        then
                            honest = true
                        end
                    end
                    assert(honest, "session information menu missing local-only explanation")
                    assert(activeDialog and activeDialog:IsOpen())
                    activeDialog:Destroy()
                    activeDialog = nil
                    frameWait()
                    local editor = assert(controls.MotionEditor)
                    assert(win:SetMotionConfig({
                        Open = {
                            Style = "Slide",
                            Duration = 0.48,
                            Direction = "Right",
                            Distance = 50,
                            EasingStyle = "Sine",
                        },
                    }))
                    assert(editor.SelectAction("Open"))
                    assert(
                        editor.Action:GetValue() == "Open"
                            and editor.Style:GetValue() == "Slide"
                            and editor.Direction:GetValue() == "Right"
                            and editor.Easing:GetValue() == "Sine"
                            and math.abs(editor.Duration:GetValue() - 0.48) < 0.001
                            and editor.Distance:GetValue() == 50
                    )
                    ui:SetReducedMotion(true)
                    preview = controls:OpenAnimationPreview()
                    frameWait()
                    assert(
                        preview and preview.Root and preview ~= win and controls.AnimationPreview == preview
                    )
                    local copied = preview:GetMotionConfig()
                    assert(
                        copied.Open.Duration == 0.48
                            and copied.Open.Direction == "Right"
                            and copied.Open.EasingStyle == "Sine"
                    )
                    assert(
                        controls:OpenAnimationPreview() == preview,
                        "repeated motion preview duplicated window"
                    )
                    assert(preview:RequestClose())
                    frameWait()
                    assert(not preview.Root and win.Root and win:IsVisible())
                    log("V15_SHOWCASE_PROFILE", {
                        appearanceLocal = true,
                        shortcutLocal = true,
                        sessionExplanation = true,
                        motionEditorReflects = true,
                        previewCopiesConfig = true,
                        previewReused = true,
                        note = "application callback invoked directly; native physical click not simulated",
                    })
                end, debug.traceback)
                if preview and preview.Root then
                    preview:Destroy()
                end
                win:SetMotionConfig(config)
                ui:SetReducedMotion(oldMotion)
                win:Focus()
                win:SelectTab(oldTab)
                frameWait()
                assert(ok, why)
            end)
            check("V15 native account menu identity, local roles and action layout", function()
                local gui = game:GetService("GuiService")
                local oldSelected = gui.SelectedObject
                local w = testUI:CreateWindow({
                    Title = "Account fixture",
                    Size = UDim2.fromOffset(620, 440),
                    LoadAvatar = false,
                })
                local tab = w:AddTab({ Title = "Account" })
                frameWait()
                local ok, why = xpcall(function()
                    w:Focus()
                    local calls = 0
                    local actions = {
                        {
                            Id = "settings",
                            Label = "Session settings",
                            IconName = "settings",
                            Group = "Workspace",
                            Callback = function(owner)
                                assert(owner == w)
                                calls += 1
                            end,
                        },
                        {
                            Id = "disabled",
                            Label = "Restricted action",
                            IconName = "shield",
                            Disabled = true,
                            Group = "Workspace",
                        },
                        { Separator = true },
                        {
                            Id = "profile",
                            Label = "Local profile",
                            IconName = "users",
                            Callback = function(owner)
                                assert(owner == w)
                                calls += 1
                            end,
                        },
                    }
                    assert(w:GetProfileRole() == nil and w:SetProfileActions(actions))
                    local copy = w:GetProfileActions()
                    copy[1].Label = "Mutated outside"
                    assert(w:GetProfileActions()[1].Label == "Session settings")
                    assert(
                        not w:SetProfileActions({ { Id = "invalid", Label = "No callback" } })
                            and w:GetProfileActions()[1].Id == "settings"
                    )
                    assert(not w:SetProfileActions({
                        { Id = "dupe", Label = "First", Callback = function() end },
                        { Id = "dupe", Label = "Second", Callback = function() end },
                    }))
                    assert(not w:SetProfileRole(42) and w:GetProfileRole() == nil)
                    local baseline = testUI:GetMetrics()
                    local function inspect(role)
                        assert(w:OpenProfileMenu())
                        frameWait()
                        local layer = assert(testUI.overlay:FindFirstChild("PopupLayer"))
                        local panel = assert(layer:FindFirstChild("ProfileMenu"))
                        local shade = assert(layer:FindFirstChild("ProfileOutside"))
                        assert(
                            w:IsProfileMenuOpen()
                                and inside(panel, testUI.overlay)
                                and shade.BackgroundTransparency == 1
                                and shade.AbsoluteSize == testUI.overlay.AbsoluteSize
                        )
                        local header = assert(panel:FindFirstChild("ProfileHeader"))
                        local portrait = assert(header:FindFirstChild("ProfilePortrait"))
                        local dot = assert(portrait:FindFirstChild("ProfileSessionDot"))
                        local display = assert(header:FindFirstChild("ProfileDisplayName"))
                        local name = assert(header:FindFirstChild("ProfileUsername"))
                        local status = assert(header:FindFirstChild("ProfileSessionStatus"))
                        local player = game:GetService("Players").LocalPlayer
                        if player then
                            assert(
                                display.Text == player.DisplayName
                                    and name.Text == "@" .. player.Name
                                    and status.Text == "In this session"
                            )
                        end
                        assert(
                            inside(portrait, header)
                                and inside(dot, portrait)
                                and inside(display, header)
                                and inside(name, header)
                                and inside(status, header)
                        )
                        local badge = header:FindFirstChild("ProfileRoleBadge")
                        assert((badge ~= nil) == (role ~= nil), "invented or missing role badge")
                        if role then
                            assert(badge.ProfileRole.Text == role and inside(badge, header))
                        end
                        local scroll = assert(panel:FindFirstChild("ProfileActions"))
                        local rows = {}
                        for _, r in ipairs(scroll:GetChildren()) do
                            if r.Name == "ProfileAction" then
                                rows[r:GetAttribute("ProfileActionId")] = r
                            end
                        end
                        local first, disabled, last =
                            assert(rows.settings), assert(rows.disabled), assert(rows.profile)
                        assert(
                            first.Active
                                and first.Selectable
                                and last.Active
                                and last.Selectable
                                and not disabled.Active
                                and not disabled.Selectable
                        )
                        assert(
                            first.NextSelectionDown == last
                                and last.NextSelectionDown == first
                                and first.NextSelectionUp == last,
                            "keyboard menu navigation includes disabled row"
                        )
                        assert(
                            gui.SelectedObject == first,
                            "profile opening did not focus first enabled action"
                        )
                        for _, r in pairs(rows) do
                            local icon = assert(r:FindFirstChild("ProfileActionIcon"))
                            local label = assert(r:FindFirstChild("ProfileActionLabel"))
                            local arrow = assert(r:FindFirstChild("ProfileActionArrow"))
                            assert(
                                inside(icon, r)
                                    and inside(label, r)
                                    and inside(arrow, r)
                                    and noOverlap(icon, label)
                                    and noOverlap(label, arrow),
                                "account menu row icon/label/arrow overlap"
                            )
                        end
                        local nextMetrics = testUI:GetMetrics()
                        assert(w:OpenProfileMenu())
                        assert(
                            testUI:GetMetrics().CreatedInstances == nextMetrics.CreatedInstances,
                            "repeat profile open remounted"
                        )
                        log("V15_PROFILE_BOUNDS", {
                            panel = rect(panel),
                            header = rect(header),
                            portrait = rect(portrait),
                            scroll = rect(scroll),
                            actions = 3,
                            disabled = true,
                            roleSpecified = role ~= nil,
                            keyboardFocus = true,
                        })
                        w:CloseProfileMenu()
                        frameWait()
                        assert(
                            not w:IsProfileMenuOpen()
                                and layer.Parent == nil
                                and gui.SelectedObject == w.ProfileButton,
                            "profile dismissal failed focus or cleanup"
                        )
                        local final = testUI:GetMetrics()
                        assert(
                            final.LiveInstances == baseline.LiveInstances
                                and final.Connections == baseline.Connections,
                            "account menu retained GUI/listeners"
                        )
                    end
                    inspect(nil)
                    assert(w:SetProfileRole("Local reviewer"))
                    inspect("Local reviewer")
                    assert(w:SetProfileRole(nil))
                    assert(w:GetProfileRole() == nil)
                    local modal = testUI:Modal(tab.Content, { Title = "Existing dialog" })
                    modal:Open()
                    frameWait()
                    assert(
                        not w:OpenProfileMenu() and not w:IsProfileMenuOpen(),
                        "profile opened above unrelated modal"
                    )
                    modal:Close()
                    modal:Destroy()
                    frameWait()
                    assert(w:OpenProfileMenu())
                    frameWait()
                    w:SetVisible(false)
                    frameWait()
                    assert(
                        not w:IsProfileMenuOpen()
                            and not testUI.overlay:FindFirstChild("ProfileMenu", true)
                            and not w:OpenProfileMenu(),
                        "hidden window profile remained usable"
                    )
                    w:SetVisible(true)
                    frameWait()
                    w:Focus()
                    assert(w:OpenProfileMenu())
                    frameWait()
                    w:CloseProfileMenu()
                    frameWait()
                    assert(calls == 0, "programmatic open/close triggered an action")
                    log("V15_PROFILE_STATE", {
                        localRole = true,
                        defaultNoRole = true,
                        identityMatchesPlayer = true,
                        invalidAtomic = true,
                        disabledNavigation = true,
                        modalExclusion = true,
                        hiddenClose = true,
                        noCallbackOnDismiss = true,
                        note = "native geometry/state and focus; real Activated/Escape/outside callbacks structurally exercised",
                    })
                end, debug.traceback)
                w:Destroy()
                frameWait()
                if oldSelected and oldSelected.Parent then
                    gui.SelectedObject = oldSelected
                end
                assert(ok, why)
            end)
            check("V15 independent native motion configuration and interruption", function()
                local u = UI.new({
                    Parent = ui.Root.Parent,
                    Name = "EtherealQA_MotionConfig",
                    ReducedMotion = false,
                    MotionDefaults = {
                        Open = {
                            Duration = 0.40,
                            Direction = "left",
                            EasingStyle = "Linear",
                            EasingDirection = "Out",
                            Distance = 70,
                        },
                    },
                })
                frameWait()
                local w, closed
                closed = 0
                local ok, why = xpcall(function()
                    local initial = u:GetMetrics()
                    w = u:CreateWindow({
                        Title = "Configurable motion",
                        Size = UDim2.fromOffset(620, 440),
                        LoadAvatar = false,
                        CloseConfirm = false,
                        OnClose = function()
                            closed += 1
                        end,
                        Motion = {
                            Close = {
                                Style = "Slide",
                                Duration = 0.34,
                                Direction = "Right",
                                Distance = 64,
                                EasingStyle = "Quad",
                                EasingDirection = "In",
                            },
                            Minimize = { Style = "Slide", Duration = 0.36, Direction = "Down", Distance = 32 },
                            Restore = { Style = "Instant" },
                            Maximize = { Style = "Outline", Duration = 0.42, EasingStyle = "Sine" },
                            Unmaximize = { Style = "Instant" },
                        },
                    })
                    local tab = w:AddTab({ Title = "Motion" })
                    local chart = u:AreaChart(
                        tab.Content,
                        { Title = "Fixed plot", Data = { 10, 35, 18, 50 }, Height = 200 }
                    )
                    local config = w:GetMotionConfig()
                    assert(
                        config.Open.Direction == "Left"
                            and config.Open.EasingStyle == "Linear"
                            and config.Open.Duration == 0.40
                            and config.Close.Duration == 0.34
                            and config.Restore.Style == "Instant"
                    )
                    config.Open.Distance = 999
                    assert(w:GetMotionConfig().Open.Distance == 70, "motion getter returned mutable config")
                    local opening = assert(w._visibilityMotion)
                    assert(
                        opening.Action == "Open"
                            and opening.Style == "Slide"
                            and opening.Duration == 0.40
                            and opening.Config.EasingStyle == "Linear"
                    )
                    assert(
                        opening.StartPosition.X.Offset - opening.RestPosition.X.Offset == 70
                            and opening.StartPosition.Y == opening.RestPosition.Y,
                        "configured open direction/distance incorrect"
                    )
                    assert(
                        w:SetMotionConfig({ Open = { Duration = 0.40 } }) and w._visibilityMotion == opening,
                        "identical patch interrupted live animation"
                    )
                    assert(
                        not w:SetMotionConfig({ Open = { Duration = 0.50 }, Close = { Style = "Bad" } })
                            and w._visibilityMotion == opening
                            and w:GetMotionConfig().Open.Duration == 0.40,
                        "invalid motion patch partially applied"
                    )
                    assert(
                        w:SetMotionConfig({ Close = { Duration = 0.35 } }) and w._visibilityMotion == opening,
                        "unrelated action patch interrupted opening"
                    )
                    local start = w.Root.Position
                    local size = w.Root.Size
                    task.wait(0.12)
                    local mid = w.Root.Position
                    assert(
                        w._visibilityMotion == opening
                            and mid.X.Offset < start.X.Offset
                            and mid.X.Offset > opening.RestPosition.X.Offset
                            and mid.Y == start.Y
                            and w.Root.Size == size,
                        "custom slide is not visibly moving horizontally"
                    )
                    task.wait(0.40)
                    frameWait()
                    local normalPos, normalSize = w.Root.Position, w.Root.Size
                    assert(
                        w.Root.Visible
                            and normalPos == opening.RestPosition
                            and not w._visibilityMotion
                            and not opening.Shield.Parent
                    )
                    local plot = assert(chart.Root:FindFirstChild("Plot"))
                    local chartSize = plot.AbsoluteSize
                    w:SetMinimized(true)
                    local min = assert(w._actionSlide)
                    assert(
                        min.Action == "Minimize"
                            and min.Target == w.Launcher
                            and w.Minimized
                            and not w.Root.Visible
                            and min.Shield
                            and min.Shield.Active
                    )
                    local dockSize = w.Launcher.Size
                    task.wait(0.10)
                    assert(
                        w._actionSlide == min
                            and w.Launcher.Size == dockSize
                            and w.Launcher.Position ~= min.StartPosition
                            and w.Launcher.Position ~= min.RestPosition,
                        "launcher native slide not intermediate"
                    )
                    assert(w:SetMotionConfig({ Minimize = { Duration = 0.48 } }))
                    frameWait()
                    assert(
                        not w._actionSlide
                            and not min.Shield.Parent
                            and w.Launcher.Position == min.RestPosition
                            and w.RestoreButton.Active,
                        "changing active action did not settle/unlock"
                    )
                    w:SetMinimized(false)
                    frameWait()
                    assert(
                        w.Root.Visible
                            and not w.Minimized
                            and not w._actionSlide
                            and not w._transition
                            and w.Root.Position == normalPos
                            and w.Root.Size == normalSize,
                        "instant restore did not preserve exact geometry"
                    )
                    assert(plot.AbsoluteSize == chartSize, "minimize/instant restore changed chart size")
                    w:SetMaximized(true)
                    local outline = assert(w._transition)
                    assert(w._transitionAction == "Maximize" and w.Maximized and not outline.Active)
                    local osize, opos = outline.Size, outline.Position
                    task.wait(0.10)
                    assert(
                        w._transition == outline and (outline.Size ~= osize or outline.Position ~= opos),
                        "custom maximize outline did not animate"
                    )
                    w:SetMaximized(false)
                    frameWait()
                    assert(
                        not w.Maximized
                            and not w._transition
                            and not outline.Parent
                            and w.Root.Position == normalPos
                            and w.Root.Size == normalSize,
                        "instant unmaximize failed interruption/exact geometry"
                    )
                    assert(w:RequestClose() and closed == 1)
                    local closing = assert(w._visibilityMotion)
                    assert(
                        closing.Action == "Close"
                            and closing.Style == "Slide"
                            and closing.Duration == 0.35
                            and closing.EndPosition.X.Offset - closing.RestPosition.X.Offset == 64
                            and not w:IsVisible()
                            and w.Root.Visible
                    )
                    task.wait(0.10)
                    assert(
                        w.Root.Position.X.Offset > closing.RestPosition.X.Offset
                            and w._visibilityMotion == closing
                            and w.Root.Size == normalSize
                    )
                    assert(not w:RequestClose() and not w:ConfirmClose() and closed == 1)
                    w:SetVisible(true)
                    frameWait()
                    assert(
                        w:IsVisible()
                            and closing.Shield.Parent == nil
                            and w._visibilityMotion
                            and w._visibilityMotion.Action == "Open"
                    )
                    u:SetReducedMotion(true)
                    frameWait()
                    assert(
                        not w._visibilityMotion
                            and not w._actionSlide
                            and not w._transition
                            and w.Root.Position == normalPos
                            and w.Root.Visible
                            and not w.Root:GetAttribute("EtherealVisibilityLocked")
                    )
                    w:SetVisible(false)
                    assert(not w.Root.Visible and not w._visibilityMotion)
                    w:SetVisible(true)
                    assert(w.Root.Visible and not w._visibilityMotion)
                    u:SetReducedMotion(false)
                    assert(w:SetMotionConfig({
                        Close = { Style = "Outline", Duration = 0.28 },
                        Open = { Style = "Outline", Duration = 0.28 },
                    }))
                    w:SetVisible(false)
                    local closeOutline = assert(w._visibilityMotion)
                    assert(
                        closeOutline.Style == "Outline"
                            and w._transition
                            and w._transitionAction == "Close"
                            and not w.Root.Visible
                            and w.Root.Position == normalPos
                    )
                    task.wait(0.34)
                    frameWait()
                    assert(not w._visibilityMotion and not w._transition and not w.Root.Visible)
                    w:SetVisible(true)
                    local openOutline = assert(w._visibilityMotion)
                    assert(
                        openOutline.Style == "Outline"
                            and w._transition
                            and w.Root.Visible
                            and w.Root.Position == normalPos
                    )
                    task.wait(0.34)
                    frameWait()
                    assert(not w._visibilityMotion and not w._transition and w.Root.Visible)
                    assert(w:SetMotionConfig({
                        Open = { Duration = 99, Distance = 999 },
                        Close = { Duration = 0.01 },
                    }))
                    assert(
                        w:GetMotionConfig().Open.Duration == 1.2
                            and w:GetMotionConfig().Open.Distance == 160
                            and w:GetMotionConfig().Close.Duration == 0.12
                    )
                    assert(w:SetMotionConfig({ Open = { Duration = 0 }, Close = { Style = "Instant" } }))
                    w:SetVisible(false)
                    w:SetVisible(true)
                    assert(not w._visibilityMotion and w.Root.Visible)
                    assert(w:ResetMotionConfig())
                    local reset = w:GetMotionConfig()
                    assert(
                        reset.Open.Duration == 0.40
                            and reset.Open.Distance == 70
                            and reset.Open.Style == "Slide"
                            and reset.Close.Duration == 0.24
                            and reset.Minimize.Style == "Outline"
                            and reset.Restore.Style == "Outline",
                        "reset did not restore inherited defaults"
                    )
                    local legacy = u:CreateWindow({
                        Title = "Legacy opt-out",
                        LoadAvatar = false,
                        AnimateVisibility = false,
                        Motion = { Open = { Style = "Slide", Duration = 0.7 } },
                    })
                    frameWait()
                    assert(legacy.Root.Visible and not legacy._visibilityMotion)
                    legacy:SetVisible(false)
                    assert(not legacy.Root.Visible and not legacy._visibilityMotion)
                    legacy:Destroy()
                    frameWait()
                    local invalidBefore = u:GetMetrics()
                    assert(not pcall(function()
                        u:CreateWindow({ LoadAvatar = false, Motion = { Open = { Duration = -1 } } })
                    end))
                    assert(
                        u:GetMetrics().CreatedInstances == invalidBefore.CreatedInstances,
                        "invalid constructor allocated GUI"
                    )
                    log("V15_MOTION_CONFIG", {
                        horizontalOpen = true,
                        horizontalClose = true,
                        launcherSlide = true,
                        outlineMax = true,
                        instantRestore = true,
                        instantUnmaximize = true,
                        atomic = true,
                        noOp = true,
                        inheritedReset = true,
                        reducedMotion = true,
                        legacyOverride = true,
                        closeCalls = closed,
                    })
                end, debug.traceback)
                if w and w.Root then
                    w:Destroy()
                end
                u:Destroy()
                frameWait()
                assert(not ui.Root.Parent:FindFirstChild("EtherealQA_MotionConfig") and ok, why)
            end)
            check("V14 tab popout lazy independent view, focus and teardown", function()
                local base = testUI:GetMetrics()
                local built, detachedBuilt, unrelated = 0, 0, 0
                local model = { value = 1 }
                local host = testUI:CreateWindow({
                    Title = "Popout fixture",
                    Size = UDim2.fromOffset(740, 540),
                    Lazy = true,
                    LoadAvatar = false,
                })
                local source = host:AddTab({
                    Title = "Source",
                    IconName = "chart",
                    Model = model,
                    PopoutEnabled = true,
                    Build = function(t)
                        built += 1
                        t.Control = testUI:Switch(t.Content, { Title = "Original", Value = true })
                    end,
                    BuildPopout = function(t, ctx)
                        detachedBuilt += 1
                        assert(
                            ctx.SourceTab == host.Tabs[1]
                                and ctx.SourceWindow == host
                                and ctx.IsPopout
                                and ctx.UI == testUI
                                and ctx.Model == model
                        )
                        t.Control = testUI:Switch(t.Content, { Title = "Detached", Value = false })
                    end,
                })
                -- Luau locals are not in scope inside their own initializer; use the
                -- source tab identity from host.Tabs[1] within the renderer.
                local dormant = host:AddTab({
                    Title = "Dormant",
                    Build = function()
                        unrelated += 1
                    end,
                })
                local hidden = host:AddTab({
                    Title = "Hidden",
                    PopoutEnabled = true,
                    Build = function()
                        unrelated += 1
                    end,
                    BuildPopout = function(t)
                        t.Label =
                            testUI:text(t.Content, "Detached only", { Size = UDim2.fromOffset(180, 20) })
                    end,
                })
                frameWait()
                assert(
                    built == 1
                        and unrelated == 0
                        and not rawget(dormant, "Content")
                        and not rawget(hidden, "Content")
                )
                local original = source.Content
                local originalHandle = source.Control
                assert(
                    source.PopoutButton
                        and source.PopoutButton.Visible
                        and inside(source.PopoutButton, source.PopoutButton.Parent)
                        and noOverlap(source.PopoutButton, source.Button)
                )
                local child, view = source:PopOut({ Size = UDim2.fromOffset(540, 380) })
                frameWait()
                assert(
                    child
                        and view
                        and child.Root.Name == "EtherealFloatingWindow"
                        and child.SingleTab
                        and #child.Tabs == 1
                        and not child.SidebarContainer.Visible
                )
                assert(
                    child.Selected == view
                        and view ~= source
                        and view.Content ~= original
                        and view.Control.Root ~= originalHandle.Root
                )
                assert(
                    host.Selected == source
                        and source.Content == original
                        and originalHandle:GetValue()
                        and not view.Control:GetValue()
                        and built == 1
                        and detachedBuilt == 1
                        and unrelated == 0
                )
                local childRoot = child.Root
                local pages = rect(child.Pages)
                local outer = rect(childRoot)
                assert(
                    math.abs(pages.l - outer.l - 8) <= 2 and math.abs(outer.r - pages.r - 8) <= 2,
                    "floating content not using full-width shell"
                )
                assert(testUI:GetFocusedWindow() == child)
                local m = testUI:GetMetrics()
                local again, sameView = host:PopOutTab(source)
                frameWait()
                assert(
                    again == child
                        and sameView == view
                        and testUI:GetMetrics().CreatedInstances == m.CreatedInstances
                        and detachedBuilt == 1,
                    "duplicate popout remounted"
                )
                assert(
                    not host:PopOutTab(dormant) and not rawget(dormant, "Content"),
                    "disabled popout mounted unselected tab"
                )
                assert(not child:PopOutTab(view), "nested popout permitted")
                view.Control:SetValue(true)
                assert(originalHandle:GetValue() and source.Control == originalHandle)
                view.Control:SetValue(false)
                assert(originalHandle:GetValue(), "independent detached view mutated original")
                assert(host:Focus() and testUI:GetFocusedWindow() == host)
                assert(child:Focus() and testUI:GetFocusedWindow() == child)
                child.Search:Open()
                frameWait()
                assert(child.Search:IsOpen() and not host.Search:IsOpen())
                child.Search:Close()
                frameWait()
                host:SetVisible(false)
                frameWait()
                assert(
                    child:IsVisible() and childRoot.Visible and child.Selected == view,
                    "hiding source hid floating window"
                )
                host:SetVisible(true)
                frameWait()
                assert(child:Focus())
                assert(child:RequestClose())
                frameWait()
                assert(child.CloseDialog and child.CloseDialog:IsOpen())
                child:CancelClose()
                frameWait()
                assert(child.Root == childRoot)
                assert(child:RequestClose())
                frameWait()
                assert(child:ConfirmClose())
                frameWait()
                assert(
                    child.Root == nil
                        and childRoot.Parent == nil
                        and source.Content == original
                        and source._popout == nil
                        and testUI:GetFocusedWindow() == host,
                    "close did not restore its source"
                )
                local detachedOnly, hiddenView = hidden:PopOut()
                frameWait()
                assert(
                    detachedOnly
                        and hiddenView
                        and hiddenView.Label
                        and not rawget(hidden, "Content")
                        and unrelated == 0,
                    "hidden source popout built original or unrelated page"
                )
                local otherRoot = detachedOnly.Root
                host:Destroy()
                frameWait()
                assert(
                    otherRoot.Parent == nil
                        and detachedOnly.Root == nil
                        and not testUI.Root:FindFirstChild("EtherealFloatingWindow", true),
                    "source destroy retained floating children"
                )
                local final = testUI:GetMetrics()
                log("V14_POPOUT", {
                    sourceBuilt = built,
                    detachedBuilt = detachedBuilt,
                    unrelatedBuilt = unrelated,
                    latestFocusedRestored = true,
                    liveDelta = final.LiveInstances - base.LiveInstances,
                    connectionDelta = final.Connections - base.Connections,
                })
                assert(
                    final.LiveInstances == base.LiveInstances and final.Connections == base.Connections,
                    "popout lifecycle retained UI or listeners"
                )
            end)
            check("V14 actual showcase Controls popout and shortcut preferences", function()
                local old = win.Selected
                win:Focus()
                win:SelectTab("Controls")
                frameWait()
                local source = win.Selected
                local state = source.PreviewControls.Visibility:GetValue()
                local shortcut = assert(source.PreviewKeybind)
                local sourceKey = shortcut:GetValue()
                assert(sourceKey == "F8", "showcase default shortcut missing")
                local srcRoot = source.Content
                local base = ui:GetMetrics()
                local child, view =
                    source:PopOut({ Size = UDim2.fromOffset(620, 420), AnimateVisibility = false })
                frameWait()
                assert(child and view and view.PreviewKeybind and view.PaletteEditor and view.LinkedPreview)
                assert(
                    view.PreviewKeybind:GetValue() == nil and shortcut:GetValue() == sourceKey,
                    "floating duplicate inherited conflicting shortcut"
                )
                local v = view.PreviewControls.Visibility
                v:SetValue(not state)
                frameWait()
                assert(
                    view.LinkedPreview.Root.Visible == not state
                        and source.PreviewControls.Visibility:GetValue() == state
                        and source.Content == srcRoot,
                    "floating showcase mutated original preview"
                )
                assert(view.PreviewKeybind:SetValue("Mouse3") and shortcut:GetValue() == sourceKey)
                child:Destroy()
                frameWait()
                assert(
                    source._popout == nil and source.Content == srcRoot and shortcut:GetValue() == sourceKey
                )
                local final = ui:GetMetrics()
                assert(
                    final.LiveInstances == base.LiveInstances and final.Connections == base.Connections,
                    "actual Controls popout leaked scope"
                )
                win:SelectTab(old)
                frameWait()
                log("V14_SHOWCASE_POPOUT", {
                    sourceShortcut = sourceKey,
                    independentShortcut = "MouseButton3",
                    previewIndependent = true,
                    paletteEditor = true,
                    liveDelta = final.LiveInstances - base.LiveInstances,
                    connectionDelta = final.Connections - base.Connections,
                })
            end)
            check("V14 native reusable keybind capture and toggle layout", function()
                testWindow:SetVisible(true)
                if testWindow.Focus then
                    testWindow:Focus()
                end
                testWindow:SelectTab(testTab)
                frameWait()
                local fixture = testUI:frame(page, { Size = UDim2.fromOffset(400, 160) })
                local focus = game:GetService("UserInputService"):GetFocusedTextBox()
                if focus and focus:IsDescendantOf(testUI.Root) then
                    focus:ReleaseFocus()
                end
                local initial = testUI:GetMetrics()
                local changes, rejected = 0, 0
                local toggle = testUI:Switch(fixture, {
                    Title = "Bound switch",
                    Value = false,
                    Keybind = {
                        Value = "K",
                        OnChanged = function()
                            changes += 1
                        end,
                        OnRejected = function()
                            rejected += 1
                        end,
                    },
                })
                local kb = assert(toggle.Keybind)
                local other = testUI:Keybind(fixture, { Title = "Secondary", Value = "M" })
                frameWait()
                assert(kb:GetValue() == "K" and changes == 0 and other:GetValue() == "M")
                assert(kb.Button.Text == "K" and other.Button.Text == "M")
                local routers = 0
                for _, child in ipairs(testUI.Root:GetChildren()) do
                    if child.Name == "KeybindRouter" then
                        routers += 1
                    end
                end
                assert(routers == 1, "each keybind must share one router")
                assert(
                    inside(kb.Root, toggle.Root)
                        and inside(kb.Button, kb.Root)
                        and inside(kb.ClearButton, kb.Root)
                        and noOverlap(kb.Button, kb.ClearButton),
                    "shortcut editor geometry overlaps"
                )
                local clickSurface
                for _, g in ipairs(toggle.Root:GetChildren()) do
                    if g:IsA("TextButton") then
                        clickSurface = g
                        break
                    end
                end
                assert(
                    clickSurface and noOverlap(clickSurface, kb.Root),
                    "keybind editor overlaps toggle action"
                )
                for i = 1, 3 do
                    assert(kb:SetValue("Mouse" .. i))
                    assert(kb:GetValue() == "MouseButton" .. i and kb.Button.Text == "MB" .. i)
                end
                assert(changes == 3 and not toggle:GetValue(), "assignment must not trigger the switch")
                assert(not kb:SetValue("M") and kb:GetValue() == "MouseButton3" and rejected == 1)
                assert(not kb:SetValue("Escape") and kb:GetValue() == "MouseButton3" and rejected == 2)
                assert(kb:SetValue(Enum.KeyCode.L, true) and kb:GetValue() == "L" and changes == 3)
                assert(kb:BeginCapture())
                frameWait()
                assert(kb:IsCapturing() and kb.Button.Text == "Press key…")
                assert(other:BeginCapture())
                frameWait()
                assert(not kb:IsCapturing() and other:IsCapturing(), "capture ownership not transferred")
                assert(other:CancelCapture())
                frameWait()
                assert(not other:IsCapturing())
                assert(kb:BeginCapture())
                fixture.Visible = false
                frameWait()
                assert(not kb:IsCapturing(), "hidden container retained capture")
                fixture.Visible = true
                frameWait()
                assert(kb:BeginCapture())
                toggle:SetDisabled(true)
                frameWait()
                assert(not kb:IsCapturing() and kb:IsDisabled() and not kb.Button.Active)
                toggle:SetDisabled(false)
                assert(kb:Clear() and kb:GetValue() == nil and kb.Button.Text == "Unbound")
                assert(kb:Reset(true) and kb:GetValue() == "K" and changes == 4)
                local afterSetup = testUI:GetMetrics()
                for i = 1, 10 do
                    assert(kb:BeginCapture())
                    frameWait()
                    assert(kb:CancelCapture())
                end
                frameWait()
                local afterCycle = testUI:GetMetrics()
                assert(
                    afterCycle.CreatedInstances == afterSetup.CreatedInstances
                        and afterCycle.Connections == afterSetup.Connections,
                    "capture cycles retained GUI/listeners"
                )
                assert(kb:BeginCapture())
                fixture:Destroy()
                frameWait()
                assert(
                    not testUI.Root:FindFirstChild("KeybindRouter") and not testUI._keybindCaptureActive,
                    "last shortcut left global router or capture"
                )
                local final = testUI:GetMetrics()
                assert(
                    final.Connections == initial.Connections
                        and final.LiveInstances == initial.LiveInstances - 1,
                    "keybind cleanup retained live objects/connections"
                )
                log("V14_KEYBIND", {
                    sharedRouters = routers,
                    mouseButtons = 3,
                    conflict = true,
                    hidden = true,
                    disabled = true,
                    cleared = true,
                    cycleRetained = afterCycle.Connections - afterSetup.Connections,
                    note = "native API/geometry only; actual signal routing and held/typing/processed guards separate structural tests",
                })
            end)
            check("V14 in-place palette roles, atomic validation and derived area gradients", function()
                local original = testUI:GetPalette()
                local defaults = testUI:GetDefaultPalette()
                local fixture = testUI:frame(page, { Size = UDim2.fromOffset(400, 480) }, "Surface")
                local label =
                    testUI:text(fixture, "Palette probe", { Size = UDim2.fromOffset(160, 24) }, "Text")
                local button =
                    testUI:Button(fixture, { Text = "Icon action", Icon = "shield", Variant = "primary" })
                local switch = testUI:Switch(fixture, { Title = "Enabled", Value = true })
                local chart = testUI:AreaChart(
                    fixture,
                    { Title = "Palette chart", Height = 220, Data = { 10, 35, 20, 45 } }
                )
                frameWait()
                local plot = assert(chart.Root:FindFirstChild("Plot", true))
                local gradient
                for _, g in ipairs(plot:GetDescendants()) do
                    if g:IsA("UIGradient") and g.Name == "AreaFillGradient" then
                        gradient = g
                        break
                    end
                end
                assert(gradient, "area gradient missing before theme change")
                local gradientParent = gradient.Parent
                local function endpoint(g, i)
                    local a, b = g.Parent.BackgroundColor3, g.Color.Keypoints[i].Value
                    return Color3.new(a.R * b.R, a.G * b.G, a.B * b.B)
                end
                local beforeA, beforeB = endpoint(gradient, 1), endpoint(gradient, #gradient.Color.Keypoints)
                local observerCount = 0
                local unsubscribe = testUI:ObservePaletteChanged(fixture, function(snapshot, changed)
                    observerCount += 1
                    assert(snapshot.Primary and #changed > 0)
                    snapshot.Primary = Color3.new(0, 0, 0)
                end, { "Primary" })
                local metrics = testUI:GetMetrics()
                local change = {
                    Primary = "#d97706",
                    PrimaryText = Color3.fromRGB(25, 20, 15),
                    Surface = "#20242b",
                    Text = "#f2e9dc",
                    Chart1 = "#34d399",
                }
                assert(testUI:SetPalette(change))
                frameWait()
                local pal = testUI:GetPalette()
                assert(
                    testUI:GetTheme() == "Custom"
                        and pal.Primary == Color3.fromRGB(217, 119, 6)
                        and pal.Border == original.Border
                        and observerCount == 1
                )
                assert(
                    fixture.BackgroundColor3 == pal.Surface and label.TextColor3 == pal.Text,
                    "live surface/text binding stale"
                )
                assert(button.Root.BackgroundColor3 == pal.Primary, "button primary role stale")
                local caption = assert(button.Root:FindFirstChild("ButtonCaption", true))
                assert(caption.TextColor3 == pal.PrimaryText)
                local icon = assert(button.Root:FindFirstChild("Icon_shield", true))
                local ink = 0
                for _, g in ipairs(icon:GetDescendants()) do
                    if
                        g:IsA("UIStroke") and g.Color == pal.PrimaryText
                        or g:IsA("GuiObject") and g.BackgroundColor3 == pal.PrimaryText
                    then
                        ink += 1
                    end
                end
                assert(ink > 0, "button icon unchanged")
                local track
                for _, g in ipairs(switch.Root:GetDescendants()) do
                    if g:IsA("Frame") and g.Size == UDim2.fromOffset(36, 20) then
                        track = g
                        break
                    end
                end
                assert(track and track.BackgroundColor3 == pal.Primary, "enabled toggle role stale")
                assert(
                    gradient.Parent == gradientParent and gradient:IsDescendantOf(plot),
                    "derived chart gradient replaced instead of repainted"
                )
                local afterA, afterB = endpoint(gradient, 1), endpoint(gradient, #gradient.Color.Keypoints)
                assert(afterA ~= beforeA or afterB ~= beforeB, "gradient composite colors unchanged")
                local function sameColor(a, b)
                    return math.abs(a.R - b.R) < 0.006
                        and math.abs(a.G - b.G) < 0.006
                        and math.abs(a.B - b.B) < 0.006
                end
                assert(
                    sameColor(afterA, pal.Surface) or sameColor(afterB, pal.Surface),
                    "derived gradient no longer terminates at live surface"
                )
                local painted = testUI:GetMetrics()
                assert(
                    painted.CreatedInstances == metrics.CreatedInstances
                        and painted.Connections == metrics.Connections
                        and painted.ThemeWrites > metrics.ThemeWrites,
                    "palette update caused remount/listener growth or no binding writes"
                )
                local copy = testUI:GetPalette()
                copy.Primary = Color3.new(0, 0, 0)
                defaults.Surface = Color3.new(1, 1, 1)
                assert(
                    testUI:GetPalette().Primary == pal.Primary
                        and testUI:GetDefaultPalette().Surface ~= defaults.Surface,
                    "palette getters leak mutable state"
                )
                assert(
                    not testUI:SetPalette({ Primary = "#000000", NotAToken = "#123456" })
                        and testUI:GetPalette().Primary == pal.Primary,
                    "invalid token partially committed"
                )
                assert(not testUI:SetPalette({ Text = "bad" }) and testUI:GetPalette().Text == pal.Text)
                assert(testUI:SetPalette(change))
                frameWait()
                local noop = testUI:GetMetrics()
                assert(
                    noop.ThemeWrites == painted.ThemeWrites
                        and noop.CreatedInstances == painted.CreatedInstances
                        and observerCount == 1,
                    "identical palette wrote, emitted or remounted"
                )
                unsubscribe()
                fixture:Destroy()
                frameWait()
                assert(testUI:ResetPalette() and testUI:GetTheme() == "Dark")
                for k, v in pairs(original) do
                    assert(testUI:GetPalette()[k] == v, "default reset lost " .. k)
                end
                local init = UI.new({
                    Parent = ui.Root.Parent,
                    Name = "EtherealQA_PaletteInit",
                    ReducedMotion = true,
                    Palette = { Primary = "#aabbcc" },
                })
                assert(
                    init:GetPalette().Primary == Color3.fromRGB(170, 187, 204)
                        and init:GetPalette().Border == original.Border
                )
                init:Destroy()
                frameWait()
                log("V14_PALETTE", {
                    createdDelta = painted.CreatedInstances - metrics.CreatedInstances,
                    writes = painted.ThemeWrites - metrics.ThemeWrites,
                    noOpWrites = noop.ThemeWrites - painted.ThemeWrites,
                    atomic = true,
                    derivedGradient = true,
                    reset = true,
                })
            end)
            check("viewport edges", function()
                local area = testUI.canvas.AbsoluteSize
                for _, target in ipairs({
                    { -2000, -2000 },
                    { area.X + 2000, -2000 },
                    { -2000, area.Y + 2000 },
                    { area.X + 2000, area.Y + 2000 },
                }) do
                    testWindow:MoveTo(target[1], target[2])
                    frameWait()
                    local p = testWindow.Root.AbsolutePosition - testUI.canvas.AbsolutePosition
                    local size = testWindow.Root.AbsoluteSize
                    if size.X <= area.X then
                        assert(p.X >= -1 and p.X + size.X <= area.X + 1, "horizontal edge escaped")
                    end
                    if size.Y <= area.Y then
                        assert(p.Y >= -1 and p.Y + size.Y <= area.Y + 1, "vertical edge escaped")
                    end
                    log(
                        "EDGE",
                        { target = target, position = pair(p), size = pair(size), viewport = pair(area) }
                    )
                end
            end)
            check("overlay edge bounds", function()
                local h = testUI:Select(page, {
                    Options = { "Long fictional option", "Editor", "Viewer" },
                    Value = "Viewer",
                    Width = 300,
                })
                frameWait()
                for _, point in ipairs({ { 0, 0 }, { 100000, 100000 } }) do
                    testWindow:MoveTo(point[1], point[2])
                    frameWait()
                    h:Open()
                    frameWait()
                    assert(h:IsOpen())
                    local count = 0
                    local area = overlay.AbsoluteSize
                    for _, v in ipairs(overlay:GetChildren()) do
                        if v:IsA("GuiObject") and v.Visible then
                            count += 1
                            local p = v.AbsolutePosition - overlay.AbsolutePosition
                            local size = v.AbsoluteSize
                            assert(
                                p.X >= -1
                                    and p.Y >= -1
                                    and p.X + size.X <= area.X + 1
                                    and p.Y + size.Y <= area.Y + 1,
                                "portal exceeds viewport"
                            )
                            log("PORTAL", {
                                name = v.Name,
                                position = pair(p),
                                size = pair(size),
                                viewport = pair(area),
                            })
                        end
                    end
                    assert(count > 0, "no visible overlay")
                    h:Close()
                    frameWait()
                end
                h:Destroy()
            end)
            check("native animation and reduced motion", function()
                local target =
                    testUI:frame(page, { Size = UDim2.fromOffset(80, 20), Position = UDim2.fromOffset(0, 0) })
                testUI:SetReducedMotion(false)
                frameWait()
                local tween = testUI:Tween(target, { Size = UDim2.fromOffset(160, 20) }, 0.24)
                assert(tween, "native tween missing")
                local old = target.Size.X.Offset
                task.wait(0.09)
                local mid = target.Size.X.Offset
                task.wait(0.25)
                frameWait()
                local final = target.Size.X.Offset
                assert(final == 160, "native tween did not reach target")
                assert(next(testUI._tweens) == nil, "completed tween retained")
                testUI:Tween(target, { Size = UDim2.fromOffset(100, 20) }, 0.24)
                testUI:Tween(target, { Size = UDim2.fromOffset(140, 20) }, 0.24)
                testUI:SetReducedMotion(true)
                assert(target.Size.X.Offset == 140, "reduced motion did not snap")
                assert(next(testUI._tweens) == nil, "reduced motion left pending tween")
                assert(not testUI:Tween(target, { Size = UDim2.fromOffset(180, 20) }, 0.2))
                assert(target.Size.X.Offset == 180, "reduced motion failed immediate update")
                log("ANIMATION", {
                    initial = old,
                    intermediate = mid,
                    completed = final,
                    intermediateObserved = mid > old and mid < final,
                    reducedMotion = true,
                })
                target:Destroy()
            end)
            testUI:Destroy()
            frameWait()
            check("fixture cleanup", function()
                assert(not ui.Root.Parent:FindFirstChild("EtherealQA_Extended"))
            end)
            log("EXTENDED_SUMMARY", {
                failures = failures,
                allPassed = #failures == 0,
                note = "engine geometry and programmatic APIs only, not screenshots or physical input",
            })
            assert(#failures == 0, "extended QA failures: " .. table.concat(failures, ", "))
            -- Timing in the actual Roblox engine. Measure synchronous GUI construction,
            -- not GPU presentation. Rotate three strategies across ten observed rounds.
            local parent = ui.Root.Parent
            local variants = { "eager", "content", "lazy" }
            local results = { eager = {}, content = {}, lazy = {} }
            for n = 1, 12 do
                for j = 1, 3 do
                    local mode = variants[(n + j - 2) % 3 + 1]
                    local name = "EtherealQA_Benchmark_" .. n .. "_" .. j
                    local begin = os.clock()
                    local instance = UI.new({ Parent = parent, Name = name, ReducedMotion = true })
                    local sample = instance:CreateWindow({
                        Title = "QA benchmark",
                        Size = UDim2.fromOffset(560, 380),
                        Lazy = mode ~= "eager",
                        PrebuildContainers = mode == "content",
                        LoadAvatar = false,
                    })
                    for i = 1, 6 do
                        sample:AddTab({
                            Title = "Tab " .. i,
                            Build = function(t)
                                for k = 1, 24 do
                                    instance:Button(t.Content, { Text = "Button " .. k })
                                end
                            end,
                        })
                    end
                    local ms = (os.clock() - begin) * 1000
                    local objects = 1 + #instance.Root:GetDescendants()
                    instance:Destroy()
                    frameWait()
                    assert(not parent:FindFirstChild(name), "benchmark mount leaked")
                    if n > 2 then
                        table.insert(results[mode], { ms, objects })
                    end
                end
            end
            for _, mode in ipairs(variants) do
                local rows = results[mode]
                table.sort(rows, function(x, y)
                    return x[1] < y[1]
                end)
                log("TIMING", {
                    mode = mode,
                    n = #rows,
                    p50 = rows[math.ceil(#rows * 0.5)][1],
                    p95 = rows[math.ceil(#rows * 0.95)][1],
                    objects = rows[1][2],
                })
            end
        end, debug.traceback)
        listener:Disconnect()
        log("RUNTIME_ISSUES", { count = #runtimeIssues, issues = runtimeIssues })
        if ok and #runtimeIssues == 0 then
            log("PASS", { completed = true })
        else
            log("FAIL", { error = tostring(why), runtimeIssues = #runtimeIssues })
        end
    end)
end

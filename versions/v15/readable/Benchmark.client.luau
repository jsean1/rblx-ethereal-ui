-- Place this LocalScript in StarterPlayerScripts in an otherwise empty Studio test place.
-- Run Play, not Run. Disable other GUI scripts, especially the demo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
assert(RunService:IsStudio(), "Benchmark is Studio-only")
local target = Players.LocalPlayer:WaitForChild("PlayerGui")
local module = ReplicatedStorage:WaitForChild("EtherealUI")
local start = os.clock()
local UI = require(module)
print(
    ("require %.3f ms (cold only if this client has not previously required this module)"):format(
        (os.clock() - start) * 1000
    )
)
local tabs, perTab, rounds = 6, 24, 20
local function sample(mode)
    local lazy = mode ~= "eager"
    local name = "EtherealBenchmark_" .. game:GetService("HttpService"):GenerateGUID(false)
    local ui
    local ok, result = xpcall(function()
        local heap = gcinfo()
        local total = os.clock()
        ui = UI.new({ Parent = target, Name = name, Theme = "Dark", Title = "Benchmark" })
        local window = ui:CreateWindow({
            Title = "Benchmark",
            Size = UDim2.fromOffset(560, 380),
            LoadAvatar = false,
            Lazy = lazy,
            PrebuildContainers = mode == "content",
        })
        local made = 0
        local function fill(tab)
            for j = 1, perTab do
                ui:Button(
                    tab.Content,
                    { Title = "Button " .. j, Text = "Button " .. j, OnClick = function() end }
                )
                made += 1
            end
        end
        for i = 1, tabs do
            window:AddTab({ Title = "Tab " .. i, Build = fill })
        end
        local built = os.clock()
        local mounted = 1 + #ui.Root:GetDescendants()
        RunService.PreRender:Wait()
        local first = os.clock()
        local countAtFrame = made
        assert(ui:GetTheme() == "Dark")
        local tOpen = os.clock()
        window:SelectTab(2)
        local nextMs = (os.clock() - tOpen) * 1000
        local tAll = os.clock()
        for j = 3, tabs do
            window:SelectTab(j)
        end
        local restMs = (os.clock() - tAll) * 1000
        assert(made == tabs * perTab, "All pages must mount the same content")
        local allMounted = 1 + #ui.Root:GetDescendants()
        local heapDelta = gcinfo() - heap
        local ds = os.clock()
        ui:Destroy()
        ui = nil
        local destroyed = os.clock()
        -- Allow any deferred disposal to complete before counting retained descendants.
        RunService.Heartbeat:Wait()
        assert(target:FindFirstChild(name) == nil, "Mount retained descendants after Destroy")
        assert(
            countAtFrame == (if lazy then perTab else tabs * perTab),
            "Unexpected built controls; check tab-selection contract"
        )
        return {
            build = (built - total) * 1000,
            frame = (first - total) * 1000,
            destroy = (destroyed - ds) * 1000,
            heap = heapDelta,
            instances = mounted,
            built = countAtFrame,
            nextTab = nextMs,
            restTabs = restMs,
            allMounted = allMounted,
        }
    end, debug.traceback)
    if ui then
        pcall(function()
            ui:Destroy()
        end)
    end
    local leftover = target:FindFirstChild(name)
    if leftover then
        leftover:Destroy()
    end
    assert(ok, result)
    return result
end
local results = { eager = {}, content = {}, lazy = {} }
for n = 1, rounds + 3 do
    -- Alternate order so the same variant does not always inherit the other's GC work.
    local order = { "eager", "content", "lazy" }
    for j = 1, 3 do
        local mode = order[(n + j - 2) % 3 + 1]
        local r = sample(mode)
        if n > 3 then
            table.insert(results[mode], r)
        end
        RunService.Heartbeat:Wait()
    end
end
for variant, rows in pairs(results) do
    for _, metric in ipairs({
        "build",
        "frame",
        "destroy",
        "heap",
        "instances",
        "built",
        "nextTab",
        "restTabs",
        "allMounted",
    }) do
        local v = {}
        for _, row in ipairs(rows) do
            table.insert(v, row[metric])
        end
        table.sort(v)
        print(
            ("%s %s n=%d p50=%.3f p95=%.3f"):format(
                variant,
                metric,
                #v,
                v[math.ceil(#v * 0.50)],
                v[math.ceil(#v * 0.95)]
            )
        )
    end
end

-- Separate runtime smoke check (does not synthesize mouse / keyboard input).
local smoke = UI.new({ Parent = target, Theme = "Dark", Name = "EtherealV2Smoke", ReducedMotion = true })
local window = smoke:CreateWindow({ Title = "V2 runtime check", LoadAvatar = false })
local t = window:AddTab({ Title = "Inputs" })
local sw = smoke:Switch(t.Content, { Title = "Sample", Value = false })
sw:SetValue(true)
assert(sw:GetValue() == true)
assert(smoke:SetTheme("Light") == false and smoke:GetTheme() == "Dark")
window:SetSidebarCollapsed(true)
assert(window.Collapsed)
window:SetMinimized(true)
assert(window.Minimized)
window:SetMinimized(false)
assert(not window.Minimized)
smoke:Destroy()
RunService.Heartbeat:Wait()
assert(not target:FindFirstChild("EtherealV2Smoke"))
print(
    "Dark-only, switch state, collapse/minimize and destroy assertions passed. Manually test pointer drag, resizing, dropdowns and smooth curves in the showcase."
)

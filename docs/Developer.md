# Developer guide

**Readable source variant:** [V15 formatted source](../versions/v15/readable/) retains the V15 API and original source archive, with pinned formatting and separate verification evidence.

**Ethereal Studio UI 15.0.0** · Native Roblox client GUI · Luau

This guide describes the API shipped in [V15](../versions/v15/), not the upstream React API. The standalone module is `versions/v15/EtherealUI.luau`; it exports `UI.Version` and needs no third-party package or HTTP loader.

## 1. Installation and first window

1. Place a ModuleScript named `EtherealUI` inside ReplicatedStorage and paste the standalone module source.
2. Add a LocalScript under StarterPlayerScripts. Use the following example.
3. Press Play in Roblox Studio. The UI mounts into the local player's PlayerGui; it is not visible in edit mode.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ethereal = require(ReplicatedStorage:WaitForChild("EtherealUI"))

local ui = Ethereal.new({
    Name = "MyWorkspace",
    Theme = "Dark",
    Palette = { Primary = "#3B82F6" },
    ReducedMotion = false,
})

local window = ui:CreateWindow({
    Title = "Workspace",
    Size = UDim2.fromOffset(920, 620),
    MinSize = Vector2.new(480, 340),
    Draggable = true,
    Resizable = true,
})

local preferences: { notifications: boolean } = { notifications = true }
local settings = window:AddTab({
    Title = "Settings",
    IconName = "settings",
    Build = function(tab)
        local alerts = ui:Switch(tab.Content, {
            Title = "Notifications",
            Value = preferences.notifications,
            OnChanged = function(enabled: boolean)
                preferences.notifications = enabled
            end,
        })
        alerts.Root.Name = "NotificationsControl"
        ui:Button(tab.Content, {
            Text = "Reset",
            Variant = "outline",
            OnClick = function() alerts:SetValue(true) end,
        })
    end,
})

settings:RegisterSearchItem({
    Label = "Notifications",
    TargetName = "NotificationsControl",
    Keywords = { "alerts", "preferences" },
})

-- On application shutdown, destroy the UI and disconnect your own external listeners.
-- ui:Destroy()
```

Use `ui:ComponentName(parent, options)` or `ui:Create("ComponentName", parent, options)`. A returned component handle exposes `Root` (the native GUI) and `:Destroy()`. Additional methods differ by component; see the catalog below. Type annotations in examples describe the caller's own data and callbacks; V15 is not a strict typed declaration package.

## 2. Context and window API

| API | Contract |
|---|---|
| `UI.new(options?)` | Create an independent UI context. Parent defaults to LocalPlayer.PlayerGui. Constructor options are listed below. |
| `ui:CreateWindow(options?)` | Create an independent native window in the context. |
| `ui:Create(name, parent, options?)` | Construct an exported factory by exact name. Unknown names error. |
| `ui:GetComponents()` | Sorted list of supported factory names, including aliases. |
| `ui:GetIcons()`, `ui:HasIcon(name)` | Enumerate native icon names (copy) and test exact name. |
| `ui:GetMetrics()` | Instrumented creation/live/connection metrics; not FPS or GPU usage. |
| `ui:SetVisible(visible)` | Enable/disable the complete context. |
| `ui:SetReducedMotion(enabled)` | Apply shared reduced-motion policy; settle in-flight motion. |
| `ui:ObserveReducedMotion(owner, fn)` | Observe real policy changes with owner-bound cleanup; returns unsubscribe. |
| `ui:GetFocusedWindow()` | Current visible expanded focused window, or nil. |
| `ui:Destroy()` | Dispose all windows, scopes, gestures, portals, tweens and the ScreenGui. |

Constructor options: `Parent`, `Name`, `DisplayOrder`, `IgnoreGuiInset`, `UseInter`, `Shadows`, `Theme`, `Palette`, `OnThemeChanged`, `OnPaletteChanged`, `ReducedMotion`, `MotionDefaults`, `SearchFallbackKey`, `SearchShortcutDiagnostics`. Omitted ReducedMotion reads the available Roblox preference once. Default Inter typography has a native fallback.

Window options: `Name`, `Title`, `Subtitle`, `SubtitlePrefix`, `Position` (center-position UDim2), `Size` (UDim2), `MinSize` and `MaxSize` (Vector2), `SidebarWidth`, `Lazy`, `PrebuildContainers`, `Workspace`, `Draggable`, `Resizable`, `SingleTab`, `BrandImage`, `RestoreImage`, `AvatarImage`, `LoadAvatar`, `ProfileRole`, `ProfileActions`, `Popouts`, `CloseConfirm`, `DestroyOnClose`, `OnClose`, `Motion`, `AnimateVisibility`, `WindowOpenDuration`, `WindowCloseDuration`, `WindowTransitionDuration`.

| Window / tab method | Behavior |
|---|---|
| `window:AddTab({Title, Name?, Icon?, IconName?, IconImage?, Build?, Lazy?, PopoutEnabled?, BuildPopout?, Model?})` | Register a tab. Eager/lazy policy controls construction; first selection invokes a lazy builder once. Accessing the page's Content or Root materializes its container. |
| `window:SelectTab(indexOrTitleOrTab)` | Switch to a registered page; preserve its existing content and scroll position. |
| `tab:EnsureBuilt()`, `tab:Add(name, options)` | Ensure the lazy builder runs; add a component by factory name. |
| `window:MoveTo(x, y)`, `window:GetPosition()` | Viewport-relative center pixels (clamped); get logical window UDim2 position. |
| `window:SetSidebarCollapsed(value)` | Collapse/expand rail. |
| `window:SetMinimized(value)`, `window:SetMaximized(value)` | Toggle native launcher/expanded or maximized/normal layout. |
| `window:IsVisible()`, `window:SetVisible(visible)` | Read logical visibility, or open/hide with configured motion. |
| `window:Focus()` | Raise/reveal the owning window where permitted. |
| `window:RequestClose()`, `window:ConfirmClose()`, `window:CancelClose()` | Request UI confirmation, confirm or cancel; close callback fires once. |
| `window:SetRestoreImage(value)`, `window:SetBrandImage(value)`, `tab:SetIconImage(value)` | Set accepted Roblox-hosted image, or nil/empty for native fallback. Invalid values reject atomically. |
| `window:RegisterSearchItem(tab, opts)`, `tab:RegisterSearchItem(opts)` | Register lazy function-level search; see section 5. |
| `window:PopOutTab(which, opts?)`, `tab:PopOut(opts?)` | Open independent floating tab; see section 7. |
| `window:GetMotionConfig()`, `window:SetMotionConfig(patch)`, `window:ResetMotionConfig()` | Configure motion; see section 4. |
| `window:GetProfileRole()`, `window:SetProfileRole(role)`, `window:GetProfileActions()`, `window:SetProfileActions(actions)` | Read/update account-menu metadata. |
| `window:OpenProfileMenu()`, `window:CloseProfileMenu()`, `window:IsProfileMenuOpen()` | Manage native account popup. |
| `window:Destroy()` | Dispose immediately, including child popouts; does not require confirmation. |

Window `Root`, `Tabs`, `Selected`, `Minimized`, `Maximized`, `ProfileButton`, `CloseButton`, `MaximizeButton`, `ResizeHandles`, and `Search` expose the native/library state; do not modify internal state tables. `ResizeHandles` contains TopLeft, TopRight, BottomLeft and BottomRight. `ResizeHandle` is the BottomRight compatibility alias.

## 3. Semantic palette

Dark is the default, not a restriction on developer-defined palettes. Use a native Color3 or a six-digit hexadecimal string (optional leading #). The entire patch is validated atomically.

```luau
local palettePatch: { [string]: Color3 | string } = {
    Background = "#09090B",
    Primary = Color3.fromRGB(120, 100, 240),
    Chart1 = "#A78BFA",
}
local ok, reason = ui:SetPalette(palettePatch)
if not ok then warn(reason) end

local snapshot = ui:GetPalette() -- independent copy
ui:ResetPalette() -- exact Ethereal default dark
```

API: `GetPalette()`, `GetDefaultPalette()`, `SetPalette(patch)`, `ResetPalette()`, `GetTheme()`, `GetThemeName()`, `SetTheme(modeOrPatch)`, `ToggleTheme()`, `ObservePaletteChanged(owner, callback, dependencies?)`. SetTheme accepts Dark aliases or a patch table; ToggleTheme has no implicit light preset and returns false/reason. Callbacks receive independent snapshots and a changed-token list. No-op patches do not repaint or emit.

OnThemeChanged receives the new theme name; OnPaletteChanged receives the palette snapshot and changed token list. All available roles: Background, Surface, Elevated, Border, Text, Muted, Subtle, Primary, PrimaryText, Secondary, Accent, Success, Warning, Danger, Hover, Popover, Sidebar, SecondaryText, CardText, Chart1–Chart5, InputBorder, ActiveBackground.

[Complete palette reference](../versions/v15/Themes.md) covers all default values, observers, validation, literal colors and accessibility contrast.

## 4. Motion configuration

Six action keys: **Open, Close, Minimize, Restore, Maximize, Unmaximize**.

```luau
local ok, reason = window:SetMotionConfig({
    Open = { Style = "Slide", Duration = 0.32, Direction = "Up", Distance = 56 },
    Close = { Style = "Slide", Duration = 0.24, EasingStyle = "Quad", EasingDirection = "In" },
    Maximize = { Style = "Outline", Duration = 0.28 },
    Unmaximize = { Style = "Instant" },
})
if not ok then warn(reason) end
local config = window:GetMotionConfig()
window:ResetMotionConfig()
```

| Field | Accepted values |
|---|---|
| Style | Slide, Outline, Instant |
| Duration | Seconds, zero snaps, positive clamp 0.12–1.2 |
| EasingStyle | Linear, Sine, Quad, Cubic, Quart, Quint, Exponential, Circular; corresponding Enum.EasingStyle |
| EasingDirection | In, Out, InOut; corresponding Enum.EasingDirection |
| Direction | Up, Down, Left, Right (actual travel direction) |
| Distance | 0–160 pixels, clamped |

Configure context `MotionDefaults` and override per window via `Motion`. Runtime changes merge atomically; invalid fields reject. Reset restores constructor-resolved base defaults, including legacy durations. ReducedMotion overrides animation. Slide uses real position-only native animation; Outline moves a temporary surrogate, not full content. No full-window fade API. CloseConfirm defaults true. DestroyOnClose destroys after confirmed exit; reopening an in-flight exit cancels pending destruction.

[Motion reference](../versions/v15/WindowMotion_V15.md).

## 5. Search and shortcuts

```luau
local entry = window:RegisterSearchItem(settings, {
    Label = "Reset preferences",
    Path = "Settings › Preferences › Reset",
    Keywords = { "restore", "defaults" },
    TargetName = "NotificationsControl",
    Action = function()
        preferences.notifications = true
    end,
})
-- entry:Activate() navigates and invokes the explicit action.
-- entry:Remove() or entry:Destroy() removes metadata.
```

Use `tab:RegisterSearchItem(opts)` as shorthand. Options: Label (required), Group, Path, Description, Keywords, TargetName, ResolveTarget, Action, Focus, Disabled. ResolveTarget(tab) may return a GuiObject within that tab. Action(tab, targetOrNil) receives the selected tab and validated target. Only metadata is registered; no all-tab scans or eager builders. Selection navigates to the target tab, then resolves a native target and optionally focuses it; explicitly supplied actions run locally. Do not use generic string execution.

Quick Search opens from the visible header button or Ctrl+K when available. `SearchFallbackKey="F4"` is optional (F1–F12 or matching Enum.KeyCode; nil/false disables). Avoid assigning the same key to another local Keybind: the archived V15 release does not automatically reserve the configured fallback in Keybind assignment. Studio or OS may consume keyboard shortcuts before the LocalScript receives them; F4 is a fallback, not guaranteed hardware delivery. `GetSearchFallbackKey()`, `IsSearchFallbackKey(key)`, `SetSearchShortcutDiagnostics(enabled)`, `GetSearchShortcutDiagnostics()` expose configuration/optional Studio-only aggregate diagnostic counters, not a general key logger. The source does not change Studio settings.

[Header and action search](../versions/v15/Header_V10.md) · [V15 shortcut details](../versions/v15/SearchShortcut_V15.md).

## 6. Local keybinds

```luau
local switch = ui:Switch(settings.Content, {
    Title = "Show preview",
    Value = true,
    Keybind = { Value = "G" },
})
switch.Keybind:SetValue(Enum.KeyCode.H)
-- Alternatively create a standalone keybind, not a duplicate assignment:
-- ui:Keybind(settings.Content, { Title="Show preview", Value="J", Toggle=switch })
```

Standalone options: Title/Label, Value, DefaultValue, Width, Height, Disabled, Compact, Toggle, OnActivated, OnChanged, OnRejected and Global. Supported input: keyboard key names/native enum, MouseButton1–3. The attached `Keybind` option also accepts true/unbound or key string/enum. Duplicate assignment rejects; click capture, Escape cancels, Backspace/Delete clears. Held keys trigger once until release. Textbox focus, processed events, popup, disabled/hidden/locked windows suppress shortcuts; Global is explicit opt-in for nonfocused/hidden tabs but cannot bypass the safety guards.

Methods: GetValue(), SetValue(key, silent?), Clear(silent?), Reset(silent?), BeginCapture(), CancelCapture(), IsCapturing(), IsDisabled(), SetDisabled(bool), GetError(), Refresh(). Values represent local UI actions, not macros or gameplay controls.

[Controls and keybind reference](../versions/v15/Controls.md).

## 7. Floating tabs and profile

A popout renders a new view using the source tab's builder (or a dedicated BuildPopout). Caller-owned model data can be shared explicitly; native widget state and GUI instances are not cloned or reparented.

```luau
local reports = window:AddTab({
    Title = "Reports",
    IconName = "chart",
    PopoutEnabled = true,
    Build = function(tab, context)
        ui:StatCard(tab.Content, { Title = "Reports", Value = 12 })
    end,
})
local child, view = reports:PopOut({ Size = UDim2.fromOffset(720, 480) })
if child then child:Focus() end
```

One floating view per source tab, maximum six per UI. Reopening focuses the existing view. Child has independent visible state; parent destruction disposes children. Child popouts cannot nest. Builder context includes SourceTab, SourceWindow, Window, UI, IsPopout and Model.

```luau
window:SetProfileRole("Workspace member")
window:SetProfileActions({
    {
        Id = "preferences",
        Label = "Preferences",
        IconName = "settings",
        Group = "Workspace",
        Callback = function(ownerWindow) ownerWindow:SelectTab(settings) end,
    },
    { Separator = true },
    { Label = "Unavailable", Disabled = true, IconName = "lock" },
})
```

Profile role is display-only, never authorization. Native local-player name/headshot and session indicator are shown; asset delivery depends on Roblox. Configured actions run after menu dismissal; enabled actions require callbacks. SetProfileRole/SetProfileActions validate before committing, and getter metadata copies are defensive.

[Popout reference](../versions/v15/Popout_V14.md) · [Profile reference](../versions/v15/Profile.md).

## 8. Components: complete V15 catalog

Every name below accepts the same constructor signature `ui:Name(parent, options?)`. Every returned handle has Root and Destroy(); other public methods are listed by family. Aliases are equivalent factories, not separate widget implementations. Use the detailed version-matched references for option tables and callback signatures.

### Controls · [options and callbacks](../versions/v15/Controls.md) · [segmented OTP and currency input](../versions/v15/Controls_V13.md)

| Factory | Additional handle methods |
|---|---|
| Button, IconButton, CloseButton | SetLoading(bool), IsLoading(), SetDisabled(bool), SetText(text) |
| Keybind | GetValue(), SetValue(key, silent?), Clear(silent?), Reset(silent?), BeginCapture(), CancelCapture(), IsCapturing(), IsDisabled(), SetDisabled(bool), GetError(), Refresh() |
| Switch, Checkbox, Toggle | GetValue(), SetValue(value, silent?), IsDisabled(), SetDisabled(bool); optional Keybind handle |
| RadioGroup, SegmentedControl, ButtonGroup | GetValue(), SetValue(value, silent?) |
| Input, Textarea, PasswordInput | GetValue(), SetValue(value, silent?) |
| OTPInput, OtpInput | GetValue(), SetValue(value, silent?), Clear(silent?), Focus(index?) (segmented mode); SingleField compatibility mode |
| NumberInput | GetValue(), SetValue(value, silent?), GetCurrency(), SetCurrency(currency, silent?), GetFormattedValue() (currency presentation is opt-in) |
| Slider, Rating | GetValue(), SetValue(value, silent?) |
| TagInput | GetValue(), SetValue(values, silent?), AddTag(text), RemoveTag(text) |
| FormField | SetError(messageOrNil); Content child container |
| ColorPicker | GetValue(), SetValue(color, silent?), GetHSV(), SetHSV(h, s, v, silent?) |
| MultiSelect | Open(), Close(), IsOpen(), GetValue(), SetValue(values, silent?), ToggleValue(value), Clear(silent?), SetOptions(options, silent?), SetQuery(text), GetQuery(), GetVisibleCount(), MoveFocus(direction), ActivateFocused() |

### Display · [options and callbacks](../versions/v15/Display.md)

| Factory | Additional handle methods |
|---|---|
| Card, Alert, Announcement, EmptyState | Root/Destroy; option-defined content and actions |
| Badge, Chip, Kbd | SetText(text), SetVariant(variant), SetActive(bool), GetActive() |
| Avatar | SetStatus(status) for single-avatar mode |
| Breadcrumb | GetIndex(), SetIndex(index) |
| CopyButton | SetText(text) |
| AspectRatio | SetRatio(number) |
| Collapsible | SetOpen(bool), IsOpen() |
| Accordion | Sections array of Collapsible handles |
| Divider | Root/Destroy |
| Carousel, Pagination, Tabs, Stepper | GetPage(), SetPage(index), Select(index), Previous(), Next() |
| Progress | SetValue(value), GetValue() |
| Skeleton | SetLoading(bool) |
| Spinner | Start(), Stop() |
| Table | SetRows(rows), GetRows(), SortBy(index, ascending, silent?), SetQuery(text), GetQuery() |
| Tooltip | IsOpen(), SetOpen(bool), SetText(text) |
| Timeline, DescriptionList | Root/Destroy; native content instances |

### Overlays · [options and callbacks](../versions/v15/Overlays.md)

| Factory | Additional handle methods |
|---|---|
| Select, Dropdown, Combobox, ContextMenu, CommandPalette | Open(point?), Close(), IsOpen(), GetValue(), SetValue(value), SetOptions(options); SetGroupCollapsed(group,bool), IsGroupCollapsed(group) with configured collapsible groups |
| ContextMenuBox, DropdownMenu | Aliases of ContextMenu and Dropdown |
| Modal, Dialog, AlertDialog, Drawer, Sheet, Popover, HoverCard | Open(), Close(), IsOpen() |
| InfoTip, InfoButton | Open(), Close(), IsOpen(), IsPinned(), SetPinned(bool) |
| Calendar, DateCalendar | GetValue(), SetValue(date), MoveMonth(delta) |
| DatePicker, DateRangePicker | Open(), Close(), IsOpen(), GetValue(), SetValue(dateOrRange) |
| FileUpload, FileDropzone | GetFile(), SetFile(metadataOrNil), GetProgress(), SetProgress(fraction) |
| Toast, ToastCard | Show(message?), Close() |

### Charts · [data encodings and callbacks](../versions/v15/Charts.md)

All twelve chart factories expose SetData(data), GetTimeframe(), SetTimeframe(key), InspectPoint(index, seriesIndex?), SelectPoint(index, seriesIndex?), HideHover(), GetHover(), HoverAt(x,y). Supported encodings differ by chart. SetTimeframe needs configured Timeframes. Data is local and capped for native geometry; pre-aggregate large datasets.

| Native factory | Equivalent alias |
|---|---|
| AreaChart | AreaStatisticChart |
| BarChart | BarStatisticChart |
| LineChart | LineStatisticChart |
| DonutChart | DonutStatisticChart |
| RadialChart | RadialStatisticChart |
| HeatmapChart | HeatmapStatisticChart |
| CandlestickChart | — |
| DepthChart | — |
| RadarChart | — |
| FunnelChart | — |
| GaugeChart | — |
| TreemapChart | — |

```luau
local points: { { label: string, value: number } } = {
    { label = "Mon", value = 12 },
    { label = "Tue", value = 18 },
}
local chart = ui:AreaChart(settings.Content, { Title = "Activity", Data = points })
chart:SetData({ { label = "Wed", value = 21 } })
```

### Blocks and templates · [configuration, records and callbacks](../versions/v15/Blocks.md)

| Factory | Additional handle methods |
|---|---|
| Sidebar, SidebarShell | SetCollapsed(bool) |
| HeaderNavbar | Root/Destroy; OnSearch, OnNotifications, OnProfile options |
| StatCard | Set(value, trend), Layout(width,height) |
| MetricGrid, MultiMetricGrid | Root/Destroy; responsive child cards |
| DataTable, EnterpriseDataTable, TransactionLedger, OrgDirectory | SetRows(rows), SetQuery(text), GetSelection(), Sort(key), SetColumnVisible(key,bool), SetFilter(value), GetPage(), GetPageCount(), SetPage(page), NextPage(), PreviousPage(), Open(row), CloseDetails() |
| FilterBar, AdvancedFilterBar | Reset() |
| ProfileForm, UserProfileFormBlock | GetValues() |
| LoginForm | Root/Destroy; OnContinue option |
| TeamMembers, TeamRbacTableBlock | Root/Destroy; OnRole, OnInvite options |
| SecuritySettings, SecurityPasswordFormBlock | Root/Destroy; OnToggle, OnRevoke options |
| BillingCard, BillingPlanCardBlock | Root/Destroy; OnManage option |
| PromptComposer | SetModel(model), AddAttachment(item), RemoveAttachment(id), SetAttachmentProgress(id,value), Submit() |
| AgentProgress | SetDetailExpanded(bool), Inspect(index,automatic?), SetFollowActive(bool), SetPaused(bool), SetStage(index), AddStage(value), Advance(seconds), SetActiveIndicator(mode), GetActiveIndicator() |
| CommandSearchStream | AddTrace(entry), SetResults(results,ms,count), SetQuery(text) |
| TokenUsage | Set(used,limit), SetSegments(segments,limit), SetCompacted(bool), SetQuotas(quotas) |
| KanbanBoard | SetQuery(text), SetLaneFilter(value), SetCategoryFilter(value), Move(id,lane), Remove(id), Add(value,quiet?), GetItems(), OpenCreate() |
| AIChatThread, AiChatThread | AddMessage(message), GetMessages(), SetArtifactExpanded(index,bool), SetToolExpanded(index,tool,bool), RequestArtifactCopy(index) |
| ApprovalWorkflow | Root/Destroy; OnDecision option |
| EventScheduler | AddEvent(event) |
| SystemHealth | Set(items) |
| NotificationCenter | Add(record) |
| PageHeaderBar | Root/Destroy; Actions option |
| ProgressMetricCard | StatCard methods; SetProgress(fraction) |
| AppShell | Root/Destroy; Body, Content, Header, Sidebar |
| InteractiveShell | Navigate(id); AppShell handles |

Six templates accept named options for their constituent blocks and expose `Blocks` containing the child handles. They have no separate network service.

| Template | Equivalent alias |
|---|---|
| AnalyticsDashboard | ExecutiveAnalyticsTemplate |
| CustomerDirectory | ControlTowerTemplate |
| WorkspaceSettings | WorkspaceSettingsTemplate |
| AIAgentCommandCenter | AiAgentWorkspaceTemplate |
| FintechTradingDesk | FintechTradingDeskTemplate |
| CRMDealPipeline | CrmPipelineTemplate |

### Lower-level native composition helpers

The same context exposes native composition helpers used by the shipped factories. Prefer the higher-level widgets for ordinary development. These are not separate factory names and are not included in GetComponents().

| Method | Purpose |
|---|---|
| create(class,parent,props), frame(parent,props,token?), text(parent,value,props,token?), button(parent,value,props,token?) | Construct native GUI instances using the current context. |
| font(obj,legacy), radius(obj,px), stroke(obj,token), shadow(obj,blur,alpha,offset), pad(obj,n), list(obj,gap,horizontal) | Apply native styling/layout. |
| bind(obj,property,token) | Bind supported native color property to semantic palette role. |
| Interactive(button), PressFeedback(button), OnInteraction(button,observer,options?) | Shared native interaction styling/observer. |
| connect(root,signal,fn), emit(fn,...) | Owner-scoped signal connection; invoke callback safely. |
| Tween(obj,props,duration,easingDirection?,easingStyle?) | Native tween replacement honoring reduced motion. |

Underscore-prefixed members are implementation details. Do not depend on their shape.

## 9. Lifecycle, performance and verification

- Build only content that will be seen: lazy tabs use Build, once on first visit. Mount dialogs and search result lists only when needed. Avoid creating controls every RenderStepped.
- Retain handles and update through their methods rather than repeatedly remounting. Respect each component's dataset/geometry limits. Keep application data separate from widgets.
- Temporary native subscriptions are owned by their component/window. If your application creates external connections or tasks, cancel/disconnect those yourself. Destroying a floating view disposes that view; destroying the owner window disposes owned children; destroying the UI disposes every window.
- Do not trust local callbacks with authoritative privileges, transactions, rewards or persistence. Implement server-side validation in the experience you control.
- Build reproducibly from the V15 directory: `python3 build.py`, then `python3 build_places.py`. Use the generated showcase in Studio Play mode. The tests directory contains structural Luau test runners; `python3 tests/catalog_smoke.py /path/to/luau` enumerates and constructs exported factories. `python3 tests/paired_bench.py --native-place` generates the paired native benchmark; `--luau /path/to/luau` runs the structural comparison.

V15 exact archived standalone SHA-256: `0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453`. Scoped native Roblox Studio QA passed 137 factories with all extended assertions and zero runtime issues. Native ten-round startup scenario: lazy median 9.6281 ms (231 objects), eager 38.1154 ms (726 objects); these describe that fixture, not all hardware or rendering workloads. Equal-work structural V14/V15 startup counts matched across the five fixtures. Source, native test evidence and caveats: [QA](../versions/v15/QA.md), [Performance](../versions/v15/Performance_V15.md), [Release](../versions/v15/Release_V15.md).

## 10. Native platform boundaries

This is a visual and behavioral adaptation of [Ethereal UI](https://ethereal-ui.js.org/), not a React/CSS/ARIA port. Roblox renderer, font coverage, selection, touch and keyboard delivery depend on the actual client. FileUpload accepts caller-supplied metadata, not local disk files. CopyButton selects native text for the user's copy action, not an OS clipboard write. No desktop eyedropper, real identity authentication, API calls, external network data, financial transactions or model backend are included. Keyboard diagnostics do not prove physical delivery; use the visible button if Studio/OS intercepts the shortcut.

Pin the exact standalone version in your experience rather than loading changing code from the internet. Verify `UI.Version == "15.0.0"` where a particular release matters, review the [changelog](../CHANGELOG.md) on upgrades and rerun the relevant tests.

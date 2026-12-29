# Getting started — V15

[Repository overview](../README.md) · [Choose a version](../README.md#version-archive) ·
[Latest source](../versions/v15/)

## 1. Start a new independent Roblox Studio project

1. Open a blank place in Roblox Studio. If your chosen version contains its
   standalone showcase place, you can open that instead.
2. Create a ModuleScript under **ReplicatedStorage**, name it `EtherealUI`,
   and paste the complete [EtherealUI.luau](../versions/v15/EtherealUI.luau).
3. Create a LocalScript under **StarterPlayer > StarterPlayerScripts**. Paste
   the [V15 showcase LocalScript](../versions/v15/Demo.client.luau), or write
   your own against the API as shown below.
4. Press Play / F5 and inspect the UI. It intentionally appears during the
   client session, not in the editor before Play.

The bundled ModuleScript is self-contained. You do not need to paste the
individual Core/Controls/etc. source modules as separate ModuleScripts. Keep
the module and the demo from one version together; APIs and themes evolved.
No website, API key, special executor, or external code loader is needed.

## 2. Build your own interface

The following LocalScript adds a settings page and a simple interaction.
Callbacks execute only local example changes here.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage:WaitForChild("EtherealUI"))

local ui = UI.new({Theme = "Dark", Name = "MyDashboard"})
local window = ui:CreateWindow({
    Title = "My workspace",
    Subtitle = "Studio / Settings",
    Draggable = true,
    Resizable = true,
    MinSize = Vector2.new(480, 340),
})

window:AddTab({
    Title = "Settings",
    IconName = "controls",
    Build = function(tab)
        local card = ui:Card(tab.Content, {
            Title = "Workspace preferences",
            Description = "Local session settings",
        })
        ui:Switch(card.Body, {
            Title = "Reduce motion",
            Value = ui.ReducedMotion,
            OnChanged = function(value)
                ui:SetReducedMotion(value)
            end,
        })
        ui:MultiSelect(card.Body, {
            Title = "Report workspaces",
            Options = {
                {Label = "Analytics", Value = "analytics"},
                {Label = "Design", Value = "design"},
                {Label = "Archived", Value = "archived", Disabled = true},
            },
            Value = {"analytics"},
            Searchable = true,
            MaxSelected = 2,
            OnChanged = function(values)
                print("Selected:", table.concat(values, ", "))
            end,
        })
        ui:InfoTip(card.Body, {
            Title = "Local settings",
            Description = "Hover briefly or press to pin. These are local examples.",
            Width = 260,
            Height = 120,
            IconSize = 24,
            OpenDelay = 0.3,
        })
        ui:Button(card.Body, {
            Text = "Toggle sidebar",
            Icon = "settings",
            Variant = "outline",
            OnClick = function()
                window:SetSidebarCollapsed(not window.Collapsed)
            end,
        })
    end,
})
```

A real server operation should be implemented by the game's authorized
server code and validated there. Never treat a client GUI choice or locally
displayed success message as proof that a purchase, trade, permission change,
currency award or account operation was authorized.

## 3. Window, component and callback conventions

| API | Purpose |
|---|---|
| `UI.new({Parent?, Theme?, UseInter?, Name?, DisplayOrder?, IgnoreGuiInset?, ReducedMotion?})` | Create a library instance. Parent defaults to the local PlayerGui. |
| `ui:CreateWindow(options)` | New native draggable/resizable shell. `Title`, `Subtitle`, `Size`, `Position`, `MinSize`, `MaxSize`, `RestoreImage`, `Draggable`, `Resizable` are examples of supported options. |
| `window:AddTab({Title, IconName?, Build?, Lazy?})` | Lazy page builder receives `tab.Content`. First selection builds the page; later selections preserve its local state. |
| `window:SelectTab(indexOrTitleOrTab)` | Navigate to a registered page. |
| `window:SetSidebarCollapsed(bool)` | Toggle the compact icon rail. |
| `window:SetMaximized(bool)`, `SetMinimized(bool)`, `SetVisible(bool)` | Maximize the safe viewport, minimize to the launcher or show/hide the shell. |
| `window:SetRestoreImage(value)`, `window:SetBrandImage(value)`, `tab:SetIconImage(value)` | Independently customize launcher, brand or navigation art with Roblox image IDs/URIs; nil/empty restores the native icon. |
| `tab:RegisterSearchItem(options)` | Add a metadata-only function search entry; selecting it lazily mounts its tab and optionally scrolls to a valid local target. |
| `ui:Create("Name", parent, options)` | Generic factory, equivalent to `ui:Name(parent, options)`. |
| `ui:GetComponents()`, `ui:GetMetrics()` | Inspect registered constructor names and runtime metrics. |
| `ui:SetReducedMotion(bool)` | Change the animation policy for this UI instance. |
| `handle.Root`, `handle:Destroy()` | Native component instance and lifecycle. |
| `window:Destroy()`, `ui:Destroy()` | Remove owned objects and disconnect tracked callbacks when no longer needed. |

Use the constructor-specific docs for getters, setters and callback
signatures. State controls usually expose `GetValue()` and `SetValue(...)`.
Do not assume every programmatic setter invokes a user-action callback:
ordinary Select/Combobox `SetValue` is a silent selection update, whereas
activating a row calls `OnChanged` / `OnSelect`. MultiSelect documents its
own array-valued setter and optional silent argument. Keep user actions and
programmatic initialization distinct.

The top strip drags the window, and the four invisible corner regions resize
it. Maximize fills the safe viewport with an 8-pixel inset, suspending drag
and resize until restored; the previous normal geometry is kept where
viewport bounds permit. Minimize displays a draggable launcher. Its optional
image is rendered directly, without a hover label or recoloring. A valid
Roblox URI may still fail to load if that asset is inaccessible.

For chart inspection, real table paging, function search registration and workflow indicator API examples, see the [V15 release guide](../versions/v15/Release_V15.md).

## 4. Local settings, information and workflows

- For a real settings drawer, use `ui:Drawer(parent,{Title=...,Render=function(body) ... end})`,
  add a layout with `ui:list(body, 12, false)`, and connect inline switches
  and sliders to your own state or UI methods. The V15 showcase demonstrates
  compact navigation and reduced motion, synchronized as local session state.
  Overlay portals are exclusive: an additional popup inside a drawer can
  close the drawer, so use inline controls where possible.
- `ui:InfoTip` opens transient details after a delay. Press or tap to pin,
  then dismiss. The handle provides `Open()`, `Close()`, `IsOpen()`,
  `IsPinned()` and `SetPinned(bool)`. `InfoButton` is an alias.
- `ui:PromptComposer` supports caller-provided attachment metadata and
  `OnSubmit(prompt, attachments, model, autoSync)`. Local sample
  callbacks add workflow stages, traces and notifications; the composer
  does not implement a real AI service or an OS file picker.
- `ui:AgentProgress` accepts stage models with Title, Summary, Detail,
  Icon, Duration and optional preview. For example:

```luau
local progress = ui:AgentProgress(tab.Content, {
    Simulate = true, -- local demonstration only
    Stages = {
        {
            Title = "Review dashboard",
            Summary = "Inspect the local sample layout.",
            Detail = "No live account is connected.",
            Seconds = 2,
            RenderPreview = function(parent)
                ui:text(parent, "LOCAL PREVIEW", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextSize = 12,
                }, "Muted")
            end,
        },
    },
})
```

  Preview content stays on a bounded, centered, proportional native canvas
  (default 280 × 100; supported `PreviewWidth` and `PreviewHeight` can
  configure it). A stage may instead use `PreviewImage` with a Roblox
  asset URI. These are native illustrations or app-supplied images, not real
  desktop screenshots. Inspect a stage independently of progress or call
  `SetFollowActive(true)` to follow the currently active one.
- `ui:TokenUsage` can show/hide its context breakdown with
  `SetCompacted(bool)`. This changes display only; it does not reduce
  actual model token usage. Kanban and notification demos update local
  records and provide caller callbacks rather than external network actions.

## 5. Editing source and testing

Inside the chosen version folder, edit source modules such as `Core.luau`,
`Controls.luau`, `Display.luau`, `Overlays.luau`, `Charts.luau`,
and `Blocks.luau`, then regenerate the self-contained module:

```sh
python3 build.py
python3 build_places.py
```

`build_places.py` generates sample places from that folder's local module
and demo files. If `default.project.json` is present, it also describes a
Rojo project for those files; use your own Rojo installation if desired.
Do not overwrite an existing live Roblox place to test the showcase.

The available Python/Luau tests vary by version. In V15, for example:

```sh
python3 tests/run_demo.py /path/to/luau
python3 tests/run_drag.py /path/to/luau
python3 tests/run_controls.py /path/to/luau
python3 tests/run_display.py /path/to/luau
python3 tests/run_overlays.py /path/to/luau
python3 tests/run_lifecycle.py /path/to/luau
python3 tests/run_icons.py /path/to/luau
```

Build the bundle before testing combined modules. The structural mock checks
lifecycle, callbacks and state; it cannot reproduce Roblox layout, InputService,
fonts, GPU rendering or real frame timing. Use the independent Studio QA and
benchmark places when available, inspect client Output, and consult
[QA.md](../versions/v15/QA.md) and
[Performance_V15.md](../versions/v15/Performance_V15.md) for what was measured.
Treat claims about speed as measured comparisons for specified workloads,
not a guarantee that every UI or device is faster.

## 6. Complete component documents

- [Icon catalog](Icons.md): 35 native names, aliases, button and sidebar usage.
- [Controls](../versions/v15/Controls.md): buttons/icons, switches, sliders,
  text/number inputs, color picker, rating and MultiSelect.
- [Display](../versions/v15/Display.md): cards, table, list, text, progress,
  timelines and display primitives.
- [Overlays](../versions/v15/Overlays.md): native menus, InfoTip, drawers,
  date pickers, modals and notification overlays.
- [Charts](../versions/v15/Charts.md): native visualizations and chart
  configuration; Funnel remains an API constructor even though hidden in
  the current showcase gallery.
- [Blocks](../versions/v15/Blocks.md): dashboard/data/workflow widgets,
  sample agent thread, usage, search and tasks.
- [Themes](../versions/v15/Themes.md): V14 default Dark, semantic custom palettes and font/color roles.
- [V14 demo corrections](../versions/v15/Demo_V15.md), [V8 controls and
  gallery optimizations](../versions/v8/Demo_V8.md), [V6 shell](../versions/v6/Demo_V6.md).
- [Upstream MIT attribution](../versions/v15/NOTICE.md).

These are native Roblox adaptations to a web design system rather than a
React runtime or drop-in copy of web APIs. Typography, input, accessibility,
asset loading and rendering can differ from the upstream website.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.

[Popout API](../versions/v15/Popout_V14.md) · [Palette API](../versions/v15/Themes.md) · [Local keybinds](../versions/v15/Controls.md)

## V15 window motion, profile and shortcuts

[Motion configuration](../versions/v15/WindowMotion_V15.md) · [Profile actions](../versions/v15/Profile.md) · [Studio shortcut fallback](../versions/v15/SearchShortcut_V15.md)

V15 supports six validated native per-action motion configurations, actual caller-defined profile actions, and an opt-in function-key fallback for Quick Search. Scoped native and structural checks passed; physical keyboard delivery remains unverified.

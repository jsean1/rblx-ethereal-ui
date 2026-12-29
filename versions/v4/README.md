# Ethereal Studio UI — V4, dark-only

This is a substantially revised, native Roblox Studio UI library inspired by [Ethereal UI](https://ethereal-ui.js.org/), with compact game-overlay behavior informed by the public [Linoria](https://github.com/violin-suzutsuki/LinoriaLib) layout patterns (tabs, group boxes, scrolling). No Linoria runtime code, exploit-specific APIs, script injection or game-specific automation is used.

## Run the showcase

**Open `Ethereal_Showcase_V4.rbxlx` in Roblox Studio and press F5 / Play.** This is a separate, minimal place rather than a modification of your existing projects. The UI is a LocalScript and appears in Play mode, not in edit mode.

- **Move:** drag the title strip containing the logo/name on the top left.
- **Resize:** drag the diagonal handle at bottom right.
- **Minimize:** top-right minus button hides the window and displays a draggable 48px Ethereal restore icon. Click/tap to restore the original window position, tab and scroll position. Dragging the icon does not restore it. Close hides the window.
- **Sidebar:** click the chevron to collapse/expand, or choose a tab.
- **Search:** click Quick search or press Ctrl+K to select a page.
- **Profile:** the upper-right avatar uses the LocalPlayer headshot via the official Players API when available; a monogram appears until it loads or for unavailable test accounts. Green dot denotes the current session, not a cross-game presence service. Click the avatar to view the session menu.
- **Controls:** open Select, Dropdown and searchable Combobox, exercise switches/sliders, and hover button variants.
- **Overview/Charts:** select timeframes, inspect values, and choose a chart from the selector. Only the selected preview mounts; Funnel remains in the API but is hidden from the showcase. The gauge uses a contained full dial and arrow, and the Usage treemap is inspired by the OpenCode public model-data grid.
- **Component explorer:** search all 132 constructor names, including equivalent aliases, and inspect representative local examples.
- **Benchmark:** open the separate `Ethereal_V4_Paired_Benchmark.rbxlx` and press Play, then read client Output. See Performance_V4.md for the exact paired V3/V4 workload and headless evidence.

The ZIP contains all source modules, documentation and reproducible tests. Existing V1 files are not required.

## Install into your own game

Insert a ModuleScript named **EtherealUI** in ReplicatedStorage and paste the standalone `EtherealUI.luau`. Add a LocalScript in StarterPlayerScripts (example in Demo.client.luau). No third-party dependencies or external scripts are used.

```luau
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("EtherealUI"))
local ui = UI.new({ Theme = "Dark", Name = "MyDashboard" })
local window = ui:CreateWindow({Title="Workspace", Draggable=true, Resizable=true})

window:AddTab({Title="Settings", IconName="controls", Build=function(tab)
  ui:Switch(tab.Content,{
    Title="Notifications", Description="Enable local alerts", Value=true,
    OnChanged=function(v) print(v) end
  })
  ui:Select(tab.Content,{
    TriggerText="Choose layout", Options={"Compact","Comfortable","Spacious"},
    OnChanged=function(v) print(v) end,
  })
  ui:Dropdown(tab.Content,{
    TriggerText="More actions", Options={"Edit","Duplicate","Archive"},
    OnSelect=function(v) print(v) end,
  })
end})
```

## API

- `UI.new({Parent?,Theme?,UseInter?,Name?,DisplayOrder?,IgnoreGuiInset?,ReducedMotion?})`. Dark only; Parent defaults to LocalPlayer.PlayerGui.
- `ui:CreateWindow({Title?,Subtitle?,SubtitlePrefix?,Position?,Size?,MaxSize?,SidebarWidth?,Lazy?,PrebuildContainers?,Workspace?,Draggable?,Resizable?,AvatarImage?,LoadAvatar?,DestroyOnClose?,OnClose?})`.
- `window:AddTab({Title,Icon?,IconName?,Name?,Build?,Lazy?})`: registers a lazy scrollable tab. First selection runs the builder once; subsequent selections keep state. Content/Root access materializes the tab container if needed.
- `window:MoveTo(x,y)` (viewport-relative center pixels, edge clamped), `window:GetPosition()`, `window:SetSidebarCollapsed(bool)`, `window:SetMinimized(bool)`, `window:SetVisible(bool)`, `window:SelectTab(indexOrTitleOrTab)`, `window:Destroy()`.
- `ui:Name(parent, options)` or `ui:Create("Name", parent, options)`. All factories return Root and Destroy; component docs list additional methods.
- `ui:GetComponents()`, `ui:GetMetrics()`, `ui:SetReducedMotion(bool)`, `ui:SetVisible(bool)`, `ui:Destroy()`.
- `ui:GetThemeName()` returns Ethereal Dark. `GetTheme()` returns Dark; compatibility SetTheme/ToggleTheme cannot switch to light. No second palette exists in V4.

## Component reference

- [Controls.md](Controls.md) — buttons, inputs, sliders, switches, filters, color picker.
- [Display.md](Display.md) — cards, tabs, tables, accordion, progress, timeline and presentation.
- [Overlays.md](Overlays.md) — dialogs, menus, command palette, calendar, ranges, notifications.
- [Charts.md](Charts.md) — twelve native chart types.
- [Blocks.md](Blocks.md) — dashboards and six templates, with caller-supplied model data.
- [QA.md](QA.md) — catalog coverage, measured headless and actual final Roblox Studio engine evidence, benchmark reproduction.

## Visual and functional scope

V4 retains V3 FontFix Inter typography, floating minimize icon and corrected accounts table. The new iteration softens window, card, control and popup corners; removes idle redundant control outlines; implements local workflow additions and pause/resume/replay with bounded visible-only progress animation; sizes token swatches at 8×8; replaces the treemap showcase with a usage-style proportional display; and gives the gauge a full arc, ticks, pivot and arrow. Search registration shares a single append-only list and charts skip same-size redraws. See Design_V3.md, Demo_V4.md, Charts.md, Blocks.md and Performance_V4.md. The paired headless benchmark documents targeted improvement, not a universal speedup. Native Studio verification is tracked in the QA evidence.

Roblox and React use different renderers and fonts. V4 is a native visual adaptation, not an assertion of pixel-perfect or every browser-specific prop. No standalone browser file picker, arbitrary uploads, OS clipboard writes, real authentication, financial backend, AI backend or external services are implemented. The full component catalog and adaptation limitations are in QA and the individual API docs. The geometry preview renderer reconstructs native Roblox layout records with substitute fonts, not actual Roblox pixels.

The source is event-driven. Only visible tab content is initially built; popup content mounts on open, chart redraws coalesce on size/data changes, animations use short native tweens, and input drag connections are scoped to gestures. Native hover/focus checks never poll. Chart smoothing intentionally draws more capped geometry than V1 for visual quality, with the cost quantified separately.

## Credits & verified Roblox APIs

- [Ethereal UI source](https://github.com/EtherealHQ/Ethereal-UI), Saeful Rohman, MIT.
- [GuiObject input](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Activated), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService), [UISizeConstraint and size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [Players:GetUserThumbnailAsync](https://create.roblox.com/docs/reference/engine/classes/Players#GetUserThumbnailAsync), and [GuiBase2d absolute geometry](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d#AbsolutePosition).
- [UIDragDetector](https://create.roblox.com/docs/reference/engine/classes/UIDragDetector) informed native drag behavior; V4 uses event-based title-strip capture and explicit viewport clamping to support mouse and touch without real-game input automation.

# Ethereal Studio UI — V2, dark-only

This is a substantially revised, native Roblox Studio UI library inspired by [Ethereal UI](https://ethereal-ui.js.org/), with compact game-overlay behavior informed by the public [Linoria](https://github.com/violin-suzutsuki/LinoriaLib) layout patterns (tabs, group boxes, scrolling). No Linoria runtime code, exploit-specific APIs, script injection or game-specific automation is used.

## Run the showcase

**Open `Ethereal_Showcase_V2.rbxlx` in Roblox Studio and press F5 / Play.** This is a separate, minimal place rather than a modification of your existing projects. The UI is a LocalScript and appears in Play mode, not in edit mode.

- **Move:** drag the title strip containing the logo/name on the top left.
- **Resize:** drag the diagonal handle at bottom right.
- **Minimize:** top-right minus button; click the restore symbol to expand. Close hides the window.
- **Sidebar:** click the chevron to collapse/expand, or choose a tab.
- **Search:** click Quick search or press Ctrl+K to select a page.
- **Profile:** the upper-right avatar uses the LocalPlayer headshot via the official Players API when available; a monogram appears until it loads or for unavailable test accounts. Green dot denotes the current session, not a cross-game presence service. Click the avatar to view the session menu.
- **Controls:** open Select, Dropdown and searchable Combobox, exercise switches/sliders, and hover button variants.
- **Overview/Charts:** select timeframes, inspect values, and scroll; area and line charts use smooth cubic curves and native geometry.
- **Component explorer:** search all 132 constructor names, including equivalent aliases, and inspect representative local examples.
- **Benchmark:** open the separate `Ethereal_Benchmark_V2.rbxlx` and press Play, then read client Output.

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

- `UI.new({Parent?,Theme?,Name?,DisplayOrder?,IgnoreGuiInset?,ReducedMotion?})`. Dark only; Parent defaults to LocalPlayer.PlayerGui.
- `ui:CreateWindow({Title?,Subtitle?,SubtitlePrefix?,Position?,Size?,MaxSize?,SidebarWidth?,Lazy?,PrebuildContainers?,Workspace?,Draggable?,Resizable?,AvatarImage?,LoadAvatar?,DestroyOnClose?,OnClose?})`.
- `window:AddTab({Title,Icon?,IconName?,Name?,Build?,Lazy?})`: registers a lazy scrollable tab. First selection runs the builder once; subsequent selections keep state. Content/Root access materializes the tab container if needed.
- `window:MoveTo(x,y)` (viewport-relative center pixels, edge clamped), `window:GetPosition()`, `window:SetSidebarCollapsed(bool)`, `window:SetMinimized(bool)`, `window:SetVisible(bool)`, `window:SelectTab(indexOrTitleOrTab)`, `window:Destroy()`.
- `ui:Name(parent, options)` or `ui:Create("Name", parent, options)`. All factories return Root and Destroy; component docs list additional methods.
- `ui:GetComponents()`, `ui:GetMetrics()`, `ui:SetReducedMotion(bool)`, `ui:SetVisible(bool)`, `ui:Destroy()`.
- `ui:GetThemeName()` returns Ethereal Dark. `GetTheme()` returns Dark; compatibility SetTheme/ToggleTheme cannot switch to light. No second palette exists in V2.

## Component reference

- [Controls.md](Controls.md) — buttons, inputs, sliders, switches, filters, color picker.
- [Display.md](Display.md) — cards, tabs, tables, accordion, progress, timeline and presentation.
- [Overlays.md](Overlays.md) — dialogs, menus, command palette, calendar, ranges, notifications.
- [Charts.md](Charts.md) — twelve native chart types.
- [Blocks.md](Blocks.md) — dashboards and six templates, with caller-supplied model data.
- [QA.md](QA.md) — catalog coverage, measured headless and actual final Roblox Studio engine evidence, benchmark reproduction.

## Visual and functional scope

V2 uses the source's Ethereal Default Dark zinc and blue tokens. Final native Studio QA tested all 132 factory exports and recorded 7.14 ms median synchronous startup versus 27.46 ms eager under the documented benchmark workload (see QA.md). Compared to V1: custom draggable and resizable shell, responsive compact sidebar, profile thumbnail/status dot, softened hover with bold text, explicit dropdowns, context menus, popovers, command search and date selectors in Controls and Menus tabs, bordered cards, outlined inputs, compact switches, smooth slider and segment movement, more detailed charts with labeled grid/axes and comparative curves, and advanced composer/search/usage/table blocks. The reference screenshots were reviewed directly from the public website.

Roblox and React use different renderers and fonts. V2 is a native visual adaptation, not an assertion of pixel-perfect or every browser-specific prop. No standalone browser file picker, arbitrary uploads, OS clipboard writes, real authentication, financial backend, AI backend or external services are implemented. The full component catalog and adaptation limitations are in QA and the individual API docs. The geometry preview renderer reconstructs native Roblox layout records with substitute fonts, not actual Roblox pixels.

The source is event-driven. Only visible tab content is initially built; popup content mounts on open, chart redraws coalesce on size/data changes, animations use short native tweens, and input drag connections are scoped to gestures. Native hover/focus checks never poll. Chart smoothing intentionally draws more capped geometry than V1 for visual quality, with the cost quantified separately.

## Credits & verified Roblox APIs

- [Ethereal UI source](https://github.com/EtherealHQ/Ethereal-UI), Saeful Rohman, MIT.
- [GuiObject input](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Activated), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService), [UISizeConstraint and size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [Players:GetUserThumbnailAsync](https://create.roblox.com/docs/reference/engine/classes/Players#GetUserThumbnailAsync), and [GuiBase2d absolute geometry](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d#AbsolutePosition).
- [UIDragDetector](https://create.roblox.com/docs/reference/engine/classes/UIDragDetector) informed native drag behavior; V2 uses event-based title-strip capture and explicit viewport clamping to support mouse and touch without real-game input automation.

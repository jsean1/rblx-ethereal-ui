# Ethereal Studio UI — V15, customizable dark-default

This is a substantially revised, native Roblox Studio UI library inspired by [Ethereal UI](https://ethereal-ui.js.org/), with compact game-overlay behavior informed by the public [Linoria](https://github.com/violin-suzutsuki/LinoriaLib) layout patterns (tabs, group boxes, scrolling). No Linoria runtime code, exploit-specific APIs, script injection or game-specific automation is used.

## Run the showcase

**Run `python3 build.py` and `python3 build_places.py` from this directory, then open `Ethereal_Showcase.rbxlx` in Roblox Studio and press F5 / Play.** The generated XML place contains the exact V15 module and demo sources; binary/place artifacts are not tracked in this repository. This is a separate, minimal place rather than a modification of your existing projects. The UI is a LocalScript and appears in Play mode, not in edit mode.

- **Move:** drag the title strip containing the logo/name on the top left.
- **Resize:** drag any of the four invisible 20 × 20px corner hit areas; the opposite corner stays anchored. No persistent diagonal grip is drawn.
- **Maximize:** click the top-right outlined square to fill the safe viewport (8px inset on every edge); click the overlapping-square icon to restore the prior normal position and size. Resizing and title-strip dragging are disabled while maximized. A smaller viewport constrains restored geometry to the visible area.
- **Minimize:** top-right minus button hides the window and displays a draggable 48px Ethereal restore icon. Click/tap to restore the original window position, tab and scroll position. Dragging the icon does not restore it. Minimize/restore also preserves maximized mode. The Controls tab allows a Roblox-hosted launcher picture to replace the default native mark. Close hides the window.
- **Sidebar:** click the chevron to collapse/expand, or choose a tab.
- **Search:** click Quick Search beside the avatar to select a page or a registered function. Ctrl+K may be intercepted by Studio; V15 adds configurable F4 fallback in the showcase, physical keyboard delivery remains unverified.
- **Profile:** the upper-right avatar uses the LocalPlayer headshot via the official Players API when available; a monogram appears until it loads or for unavailable test accounts. Green dot denotes the current session, not a cross-game presence service. Click the avatar to view the session menu.
- **Controls:** open Select, Dropdown, searchable MultiSelect and Combobox, exercise switches/sliders, half-star rating and HSV color selection in the component explorer, test functional button variants, and configure or reset the launcher picture using a Roblox image asset ID.
- **Information and settings:** hover the little circled i to preview, click or tap to pin, then click outside or Escape to dismiss. Settings drawer toggles live session controls (such as compact navigation and reduced motion) and keeps those choices when reopened.
- **Overview/Charts:** select timeframes, inspect values, and choose a chart from the selector. Only the selected preview mounts; Funnel remains in the API but is hidden from the showcase. The gauge uses a contained full dial and arrow, and the Usage treemap is inspired by the OpenCode public model-data grid.
- **Component explorer:** search the constructor names and equivalent aliases (except the intentionally hidden FunnelChart), and inspect representative local examples. The archived FunnelChart constructor still works through the API.
- **Benchmark:** after generating the showcase, run `python3 tests/paired_bench.py --native-place`, then open the generated `Ethereal_V15_Paired_Benchmark.rbxlx` and press Play. The headless counterpart uses `python3 tests/paired_bench.py --luau /path/to/luau`; the V14 baseline is the archived standalone module.

The source tree contains all modules, documentation and reproducible tests. Earlier versions are not required.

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
  ui:MultiSelect(tab.Content,{
    Title="Workspace labels", Options={"Design","Operations","QA"},
    Value={"Design"}, Searchable=true, MaxSelected=3,
    OnChanged=function(values) print(table.concat(values,", ")) end,
  })
  ui:Dropdown(tab.Content,{
    TriggerText="More actions", Options={"Edit","Duplicate","Archive"},
    OnSelect=function(v) print(v) end,
  })
end})
```

## API

- `UI.new({Parent?,Theme?,UseInter?,Name?,DisplayOrder?,IgnoreGuiInset?,ReducedMotion?})`. Dark only; Parent defaults to LocalPlayer.PlayerGui.
- `ui:CreateWindow({Title?,Subtitle?,SubtitlePrefix?,Position?,Size?,MinSize?,MaxSize?,RestoreImage?,SidebarWidth?,Lazy?,PrebuildContainers?,Workspace?,Draggable?,Resizable?,AvatarImage?,LoadAvatar?,DestroyOnClose?,OnClose?})`.
- `window:AddTab({Title,Icon?,IconName?,Name?,Build?,Lazy?})`: registers a lazy scrollable tab. First selection runs the builder once; subsequent selections keep state. Content/Root access materializes the tab container if needed.
- `window:MoveTo(x,y)` (viewport-relative center pixels, edge clamped), `window:GetPosition()`, `window:SetSidebarCollapsed(bool)`, `window:SetMinimized(bool)`, `window:SetMaximized(bool)`, `window:SetVisible(bool)`, `window:SelectTab(indexOrTitleOrTab)`, `window:Destroy()`.
- `window.Maximized` and `window.Minimized` report current modes; `window.MaximizeButton` is the native maximize/restore control. `window.ResizeHandles.TopLeft`, `TopRight`, `BottomLeft`, and `BottomRight` expose transparent corner buttons; `window.ResizeHandle` is the compatibility alias for BottomRight.
- `MinSize` / `MaxSize` are Vector2 values for normal resizing (default minimum 480 × 340, maximum constrained by available viewport unless explicitly supplied). Maximize deliberately bypasses the normal size ceiling to fill the safe canvas; restores the prior normal geometry when possible, clamped if the viewport has shrunk.
- `RestoreImage` sets the initial launcher artwork; `window:SetRestoreImage(value)` accepts a positive integer or Roblox content URI. Nil/empty returns to the default native mark; rejected inputs return `false, message` without replacing the previous valid image. The actual artwork is rendered by a native ImageButton without recoloring or a hover tooltip. Asset accessibility/loading remains subject to Roblox permissions, so URI configuration does not prove the image fetched successfully.
- `ui:InfoTip(parent, {Title?, Description?, Width?, Height?, IconSize?, OpenDelay?, CloseDelay?, Render?, OnOpenChanged?})` creates a compact native info control. `InfoButton` is an alias; see Overlays.md for hover, pin, dismissal and cleanup semantics.
- `ui:Name(parent, options)` or `ui:Create("Name", parent, options)`. All factories return Root and Destroy; component docs list additional methods.
- `ui:GetComponents()`, `ui:GetMetrics()`, `ui:SetReducedMotion(bool)`, `ui:SetVisible(bool)`, `ui:Destroy()`.
- `ui:GetThemeName()` returns Ethereal Dark. `GetTheme()` returns Dark; compatibility SetTheme/ToggleTheme cannot switch to light. V15 supports explicit custom semantic color patches; Dark remains the default. See Themes.md.

## Component reference

- [Release_V15.md](Release_V15.md) and [Demo_V15.md](Demo_V15.md) — current refinements.
- [Popout_V15.md](Popout_V15.md) — floating tab API, focus and shortcuts.
- [Themes.md](Themes.md) — semantic palette configuration.
- [Controls.md](Controls.md) — local UI keybind documentation.

- [Release_V13.md](Release_V13.md) and [Fidelity_V13.md](Fidelity_V13.md) — current native/reference review.
- [Performance_V13.md](Performance_V13.md) — exact paired measurements and native feature costs.

- [Release_V12.md](Release_V12.md) — native window entrance/exit, command disclosure and quantitative chart refinements.
- [Demo_V12.md](Demo_V12.md) and [WindowMotion_V12.md](WindowMotion_V12.md).

- [Release_V11.md](Release_V11.md) — chart, window, sidebar and search refinements.
- [Demo_V11.md](Demo_V11.md) and [Sidebar_V11.md](Sidebar_V11.md).
- [Performance_V11.md](Performance_V11.md) — exact-source V10/V11 paired measurements.

- [Release_V10.md](Release_V10.md) — latest search, chart, pagination, icon and workflow APIs.
- [Icons.md](Icons.md) — 35 native named icon keys and examples.
- [Performance_V10.md](Performance_V10.md) — paired V9/V10 headless benchmark and allocation evidence.
- [Demo_V10.md](Demo_V10.md) and [Header_V10.md](Header_V10.md) — showcase and header corrections.

- [Controls.md](Controls.md) — buttons, inputs, sliders, switches, filters, color picker and multi-select.
- [Display.md](Display.md) — cards, tabs, tables, accordion, progress, timeline and presentation.
- [Overlays.md](Overlays.md) — dialogs, menus, command palette, calendar, ranges, notifications.
- [Charts.md](Charts.md) — twelve native chart types.
- [Blocks.md](Blocks.md) — dashboards and six templates, with caller-supplied model data.
- [Demo_V9.md](Demo_V9.md) — latest local showcase workflow, action and preference-preview refinements.
- [Demo_V8.md](Demo_V8.md) — info buttons, live settings, functional actions and measured demo optimization.
- [Demo_V7.md](Demo_V7.md) — preserved multi-select, local callbacks and interaction examples.
- [Demo_V6.md](Demo_V6.md) — preserved four-corner/maximize behavior and launcher configuration.
- [QA.md](QA.md) — catalog coverage, measured headless and actual final Roblox Studio engine evidence, benchmark reproduction.

## Visual and functional scope

V8 retains the earlier Inter font fix, lazy chart selector, illustrated local workflow, and corrected accounts table. It follows the revised dark dashboard typography and layout with 20px page gutters, compact metric cards, proportional chart and activity columns, and consistent rounded surfaces. All four invisible corners support resizing; the new maximize action fills the safe viewport and restores normal geometry. A local settings control allows custom Roblox-hosted launcher artwork. V4/V5/V6 workflow and chart behaviors stay available. V7 corrected the title/search overlap, adds a searchable MultiSelect with immediate selection state, a lazy record-details drawer, direct board-lane actions, compact axis labels and timeframe controls, hidden-chart redraw suppression, and more complete local showcase callbacks. Popup search/focus remains stable across updates. V8 adds delayed/pinnable circled information icons, functional session settings, upstream-sized native button states, half-star ratings, HSV selection, native board modals/lanes and local read-only code artifacts. V8 also removes redundant read-only header connections, reuses search results with unchanged matches and skips unchanged chart/filter rebuilds. See Demo_V4.md, Demo_V5.md, Demo_V6.md, Premium_V6.md, Charts.md, Blocks.md and Demo_V7.md, Demo_V8.md and Performance_V8.md. The paired headless benchmark documents measured targeted workload results, not a universal speedup. Native Studio verification is tracked in the QA evidence.

V9 removed stray persistent action-status labels and makes workspace edit/duplicate/archive and preference previews concrete local interactions. The exact final V9 native Studio QA run passed all 135 exported factories, extended interaction/geometry assertions, 15 workflow stage-by-width cases and 95 text-fit checks across seven pages, with no runtime issues. The native ten-round lazy/eager fixture recorded medians of 12.3034/46.3441 ms and 231/726 objects. See [Demo_V9.md](Demo_V9.md) and [QA.md](QA.md) for scope and limitations.

V10 adds continuous chart hover, profile-adjacent function search and centered menu, actual Top Accounts pagination, workspace icon customization, a 35-name native icon catalog and visible-only workflow spinner. The exact V10 native QA is FULL PASS: 135 factories and zero extended/runtime failures; 103 text-fit checks across seven pages. The ten-round lazy/eager startup fixture had medians 10.5352/43.4695 ms and 231/726 objects. See [QA.md](QA.md) and [Performance_V10.md](Performance_V10.md) for exact scope and comparative limitations.

V11 improves chart semantics and geometry, removes pointer-hover recoloring from sidebar rows, animates the selected marker and corrects window-relative palette/close-confirmation placement. Exact native V11 QA passed 135 factories, 103 text-fit checks and zero extended/runtime failures. Native ten-round lazy/eager medians were 9.8922/39.5722 ms (231/726 objects). See [QA.md](QA.md) and [Performance_V11.md](Performance_V11.md).

V12 adds position-only live-window entrance/exit, consistent trailing disclosure slots and clearer remaining chart fixtures. Exact final native V12 QA2 passed 135 factories, zero extended/runtime failures, and the actual motion, chart/disclosure and lifecycle regressions. Native ten-round lazy/eager medians were 9.8127/37.7695 ms (231/726 objects). See [QA.md](QA.md) and [Performance_V12.md](Performance_V12.md).

V13 adds whole-viewport modal shading, richer input/display behavior and the functional Overview Area/Bar toggle. Native FULL PASS covers all 135 factories, zero extended/runtime errors. Ten-round lazy/eager fixture 10.4534/42.8874 ms (231/726 objects); see [QA.md](QA.md) and [Performance_V13.md](Performance_V13.md).

V15 adds independent floating tab views, focused-window Ctrl+K, full-height selected stripe, local Keybind and developer-configurable semantic palettes. Exact native V15 evidence is pending.

Roblox and React use different renderers and fonts. V15 is a native visual adaptation, not an assertion of pixel-perfect or every browser-specific prop. No standalone browser file picker, arbitrary uploads, OS clipboard writes, real authentication, financial backend, AI backend or external services are implemented. The full component catalog and adaptation limitations are in QA and the individual API docs. The geometry preview renderer reconstructs native Roblox layout records with substitute fonts, not actual Roblox pixels.

The source is event-driven. Only visible tab content is initially built; popup content mounts on open, chart redraws coalesce on size/data changes, animations use short native tweens, and input drag connections are scoped to gestures. Native hover/focus checks never poll. Chart smoothing intentionally draws more capped geometry than V1 for visual quality, with the cost quantified separately.

## Credits & verified Roblox APIs

- [Ethereal UI source](https://github.com/EtherealHQ/Ethereal-UI), Saeful Rohman, MIT.
- [GuiObject input](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService), [GuiButton.Activated](https://create.roblox.com/docs/reference/engine/classes/GuiButton#Activated), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService), [UISizeConstraint and size modifiers](https://create.roblox.com/docs/ui/size-modifiers), [Players:GetUserThumbnailAsync](https://create.roblox.com/docs/reference/engine/classes/Players#GetUserThumbnailAsync), and [GuiBase2d absolute geometry](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d#AbsolutePosition).
- [UIDragDetector](https://create.roblox.com/docs/reference/engine/classes/UIDragDetector) informed native drag behavior; V10 retains event-based title-strip and four-corner capture and explicit viewport clamping to support mouse and touch without real-game input automation.


## V15 release evidence

Exact scoped native Studio QA passed 137/137 factories with all extended assertions passing and zero runtime issues. Production module SHA-256 0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453, 482,024 bytes. Ten-round native startup fixture: eager median/p95 38.1154/45.2262 ms (726 objects), lazy 9.6281/10.4205 ms (231 objects), and content 9.9338/12.2119 ms (246 objects). Lazy median is 74.74% lower and initial objects 68.18% fewer than eager on this same fixture. Equal-work V14/V15 structural benchmark: 680 measured mounts, identical startup descendants and connections across all five fixtures, mixed timing results. No universal speed, FPS or rendering claim.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.

[Release](Release_V15.md) · [Motion](WindowMotion_V15.md) · [Profile](Profile.md) · [Shortcut](SearchShortcut_V15.md) · [Performance](Performance_V15.md)

To generate an isolated optional shortcut probe, run python3 build_places.py then python3 build_shortcut_probe.py. Open the generated Ethereal_V15_ShortcutProbe.rbxlx in Studio; do not treat programmatic checks as physical input.

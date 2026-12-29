# V10 review iteration

**Release status:** exact final module passed the scoped integrated native Studio QA. See final evidence below and QA.md.

## Changes

- Revenue chart: continuous, event-driven pointer inspection follows the drawn monotone cubic. Between-point values are explicitly interpolated estimates, and selecting a point still gives a real input record. Nearest-point hover remains available.
- Quick Search: right-aligned trigger immediately before the profile avatar, with an exact 8px gap; the opened palette is centered on the available screen overlay. At narrow widths the trigger uses label/shortcut, label, icon, then a safe hidden fallback. The sole drag strip ends before the search target. Ctrl+K works even when the visible trigger cannot fit. Function search supports grouped breadcrumb results registered as metadata, without instantiating untouched tabs.
- Top Accounts: three real pages of five fictional records in the showcase. Page arrows have equal-sized native hit targets, disable correctly at either boundary, and use a shared filtered/sorted model. Table toolbar actions share consistent heights and spacing; narrow layouts wrap.
- Buttons: major actions opt into existing Core press feedback, with a lightweight direct state transition and no per-frame polling. Dense popup rows retain lightweight hover.
- Workflows: select a blue active dot or native eight-tick spinner. Spinner animation only runs for the visible, current, active stage, and respects pause and reduced motion. The board's native vector action controls and move selectors have aligned, nonoverlapping groups.
- Native icon catalog: 35 named keys across navigation, data, development, files, people, security and actions, with 34 distinct local vector-like shapes. Use `ui:GetIcons()` and `ui:HasIcon(name)` without creating GUI. See [Icons.md](Icons.md) for exact names and examples.
- Custom workspace icons: set independent Roblox-hosted image assets for a minimized launcher, header brand or a navigation tab; reset restores native artwork. External HTTP URLs are rejected.
- Controls showcase: explicit integer grid boundaries contain all six variant controls, including at narrow widths.

## New public APIs

### Search

Build a window and register a search entry after creating its tab. Registration stores metadata only. Activating the search result selects and lazily builds its owning tab; a valid target may then be brought into view.

```luau
local entry = tab:RegisterSearchItem({
    Label = "Export report",
    Group = "Reports",
    Path = {"Reports", "Export"},
    Keywords = {"download", "csv"},
    Description = "Open the export action.",
    TargetName = "ExportButton", -- optional descendant name
    Focus = true, -- only focuses a visible, selectable target
    Action = function(selectedTab, target)
        print(selectedTab.Title, target)
    end,
})
if entry then
    -- entry:Remove() unregisters the result; Destroy is an alias.
end
```

`Window:RegisterSearchItem(tab, opts)` accepts a tab handle, tab index, or tab title. Supply `ResolveTarget = function(tab) ... end` optionally instead of `TargetName`. Only that tab's own GUI descendants are accepted. Invalid registrations return nil and a description.

### Chart inspection

```luau
local chart = ui:AreaChart(parent, {
    Title = "Revenue",
    Data = {{label = "Mon", value = 18}, {label = "Tue", value = 31}},
    HoverMode = "Continuous", -- or Nearest
})
chart:HoverAt(50, 20)  -- plot-local pixels
local hover = chart:GetHover()
chart:HideHover()
```

`GetHover()` returns nil without a visible cursor; otherwise it reports X/Y, value, actual bounding indices, interpolation/boundary flags and individual series values. `InspectPoint(index,seriesIndex)` and `SelectPoint(index,seriesIndex)` address a supplied data point.

### Pagination

```luau
local tableView = ui:DataTable(parent, {
    Columns = {{Key = "name", Label = "Name"}},
    Rows = {{Id = "a", name = "Alpha"}, {Id = "b", name = "Beta"}},
    PageSize = 1,
    OnPageChanged = function(page, count)
        print(page, count)
    end,
})
tableView:NextPage()
print(tableView:GetPage(), tableView:GetPageCount())
tableView:PreviousPage()
tableView:SetPage(1)
```

`SetPage(n)` clamps a numeric value into range and returns true only when the page changes. `NextPage()` and `PreviousPage()` use the same path. The page count never drops below one. Search, filter, sort and row replacement reset to page 1. Selected row IDs persist across page navigation, and new data clears selection. No duplicate page callback fires for an edge click.

### Workflow indicators

```luau
local workflow = ui:AgentProgress(parent, {
    ActiveIndicator = "Dot",
    Stages = {{Title = "Review"}, {Title = "Complete"}},
    Stage = 1,
})
workflow:SetActiveIndicator("Spinner")
print(workflow:GetActiveIndicator())
workflow:SetActiveIndicator("Dot")
```

`OnActiveIndicatorChanged(mode)` is optional and fires only for changes. An invalid mode is rejected. Reduced motion still shows the spinner shape, but without rotation. This is local UI state, not a connected agent.

### Workspace artwork

```luau
-- Replace these example values with Roblox image assets you may use.
window:SetRestoreImage("123456789")
window:SetBrandImage("123456789")
tab:SetIconImage("123456789")
window:SetBrandImage(nil)
tab:SetIconImage(nil)
```

Set-up options include `CreateWindow({BrandImage=...})` and `AddTab({IconImage=...})`. Actual asset rendering depends on Roblox asset availability and permissions.

## Evidence and limitations

The isolated source icon regression verifies all 35 named Button/native geometries, 34 distinct designs, rotated 16px containment, at most 12 native frame pieces per icon, zero GUI allocation during metadata lookup, and cleanup. Existing controls regression also passed.

Current full Blocks structural suite passed, including pagination callback, filtering/sort reset, selection, empty-state, toolbar/pager layout, shared spinner lifecycle and board alignment. Pager checks include widths 140/220/440/580/1080/1920/2400px. This is a GUI construction mock, not native Roblox rendering.

The chart documentation records 101 analytic interpolation checks and zero new mock GUI instances during 50,000 pointer updates in each inspection mode, separately from device-dependent native latency. Overlay-specific structural evidence records one added idle InputBegan connection per opted-in action, with temporary gesture listeners only while pressed. These tests cannot establish a universal fastest implementation.

Roblox text, rendering, accessible navigation, platform input and permitted image availability differ from the upstream web library. No pixel-identical web rendering, physical-input replay, real backend, external account, AI provider, file service or game automation is implied.

See accompanying component and showcase documents for detailed API behavior, including `Blocks.md`, `Charts.md`, `Overlays.md`, `Header_V10.md` and `Demo_V10.md`.


## Final V10 native Studio QA — FULL PASS

The exact final ModuleScript SHA-256 is `770565bdb9b59b531abe7c74fe9eb9be24a73adcac6b5220e517982b8df5bb86`; the separately generated, byte-matched showcase place SHA-256 is `50e8d2a11b5df98afab984412a259241f38699fb3d5c1e27cae9bf0541114287`.

All 135 public factory assertions passed, with zero extended failures and zero reported runtime issues. The run evaluated 103 text-fit checks across seven pages, with no reported overflow. The profile-adjacent Quick Search trigger and centered menu, function result navigation/real scroll/lazy registration and collapsible groups, continuous chart inspection (42.5 current and 31.5 comparison at the sampled between-point position, zero new hover allocations), three pages of five fictional accounts each, complete Button Variants card containment at 1240/760/560 with a 20px bottom gap, timed spinner lifecycle, board controls, custom brand/icons, transition and close-confirmation state all passed.

The ten-round native startup fixture measured eager median 43.4695 ms with 726 objects versus lazy median 10.5352 ms with 231 objects (75.8% lower measured median; 68.2% fewer objects). Content-only fixture: 10.496 ms, 246 objects. These measurements are specific to the tested Studio fixture and environment; [Performance_V10.md](Performance_V10.md) reports the separate V9/V10 paired structural benchmark, including mixed results or overheads. Native public-API and engine geometry checks do not certify exact web pixels, Roblox asset loading for every ID, physical pointer replay, or universal frame rate.

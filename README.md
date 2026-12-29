<p align="center">
  <img src="assets/ethereal-banner.svg" alt="Ethereal Studio UI — Roblox-native Luau components" width="100%">
</p>

# Ethereal Studio UI

A native Roblox interface library inspired by [Ethereal UI](https://ethereal-ui.js.org/). Build polished dark interfaces with Luau, ordinary Roblox GUI objects and a self-contained ModuleScript.

**Public source archive** · **Latest verified: [V13](versions/v13/)** · V14 development in progress

[Documentation](docs/README.md) · [Get started](docs/GettingStarted.md) · [Icon gallery](docs/Icons.md) · [Changelog](CHANGELOG.md) · [Architecture](docs/Architecture.md)

## Quick start

1. In a new Roblox Studio place, create `ReplicatedStorage/EtherealUI` as a ModuleScript. Paste [EtherealUI.luau](versions/v13/EtherealUI.luau).
2. Add a LocalScript in `StarterPlayerScripts` and paste the [showcase](versions/v13/Demo.client.luau), or use this minimal example.
3. Press **Play (F5)**. The GUI appears when the local player loads, not in edit mode.

~~~luau
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("EtherealUI"))
local ui = UI.new({Theme = "Dark"})
local window = ui:CreateWindow({Title = "Workspace"})
window:AddTab({Title = "Settings", IconName = "controls", Build = function(tab)
    ui:Switch(tab.Content, {
        Title = "Compact sidebar",
        Value = false,
        OnChanged = function(value) window:SetSidebarCollapsed(value) end,
    })
end})
~~~

No runtime package installation or external loader is needed. Source modules can be rebuilt into the standalone bundle. Use matching module and demo versions.

## Release highlights

- **V11 verified:** refined chart geometry and units, selected-only sidebar motion, window-relative search and confirmation.
- **V12 verified:** native entrance/exit motion, aligned command disclosures and quantitative chart refinements.
- **V13 verified:** live-reference fidelity audit, whole-viewport native modal shade, OTP/currency/display refinements and Overview Area/Bar.
- **V14 in development:** custom palettes, explicit UI keybinding and floating tab views.

[Full changelog](CHANGELOG.md) · [Latest release notes](versions/v13/Release_V13.md)

## Component API

| Area | Includes |
|---|---|
| [Controls](versions/v13/Controls.md) | Buttons, switches, sliders, inputs, color and multi-select |
| [Display](versions/v13/Display.md) | Cards, text, badges, lists, progress, layout primitives |
| [Overlays](versions/v13/Overlays.md) | Search palette, dropdowns, drawers, dialogs and information tips |
| [Charts](versions/v13/Charts.md) | Area, line, bar, donut, radial, radar, gauge, heatmap and more |
| [Dashboard blocks](versions/v13/Blocks.md) | Data tables, usage, workflow, notifications, board and composer |
| [Icons](docs/Icons.md) · [Themes](versions/v13/Themes.md) | 35 native icon keys, custom Roblox images, single dark palette |

## Quality evidence

| Evidence | V13 verified result |
|---|---|
| Native Studio QA | 135 public factories; 0 extended/runtime failures |
| Responsive text fit | 103 checks across seven pages |
| Ten-round startup fixture | Lazy: 10.4534 ms / 231 objects; eager: 42.8874 ms / 726 objects |
| Comparison baseline | V12/V13 equal-work headless benchmark, with mixed workload results |

[Native QA scope](versions/v13/QA.md) · [Paired benchmark methodology](versions/v13/Performance_V13.md) · [Source digests](versions/MANIFEST.md)

The measured lazy/eager difference applies to the tested fixture, not every device or project. Headless timings do not measure Roblox FPS or GPU latency; native geometry assertions do not establish pixel-identical web rendering.

## Version archive

Each folder is independent and retains its own historical source, API docs and showcase. V3/V4/V6 also preserve the original pre-refinement snapshots. Later versions additionally include modular sources and reproducible tests.

| Version | Highlights |
|---|---|
| [V13](versions/v13/) | Modal inset fidelity, richer OTP/currency/status controls, Overview Bar/Area switch |
| [V12](versions/v12/) | Actual entrance/exit motion, aligned disclosures, quantitative chart examples |
| [V11](versions/v11/) | Window-centered search and confirmation, selected-only sidebar motion, richer chart geometry |
| [V10](versions/v10/) | Continuous chart inspection, function search, real pagination, workflow spinner, workspace icons |
| [V9](versions/v9/) | Interactive workspace actions and proportional workflow artwork |
| [V8](versions/v8/) | Information tips, settings, detailed button states and allocation improvements |
| [V7](versions/v7/) | Searchable multi-select and callback/state refinements |
| [V6](versions/v6/) | Rounded shell, four-corner resize, maximize and custom launcher |
| [V5](versions/v5/) | Illustrated workflow stages and local composer |
| [V4](versions/v4/) | Lazy chart preview, treemap and gauge |
| [V3](versions/v3/) | Inter typography, dashboard refinement |
| [V2](versions/v2/) | Dark-focused draggable redesign |
| [V1](versions/v1/) | Initial native design-system adaptation |



## Attribution

Independent Roblox-native implementation, with design inspiration from [Ethereal UI](https://github.com/EtherealHQ/Ethereal-UI) by Saeful Rohman. Its [upstream MIT notice](versions/v13/NOTICE.md) is retained; this notice applies to the upstream work and is not a blanket license for independently authored code. The repository banner is original vector artwork, not an upstream logo or a screenshot.

Showcase data and workflows are local demonstrations. No external account, authentication backend, agent provider, file service, game automation or injection is connected. Real privileged operations belong in server-authorized application code.

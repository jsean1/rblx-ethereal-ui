<p align="center">
  <img src="assets/ethereal-editorial-hero.webp" alt="Original dark graphite and cobalt artwork for Ethereal Studio UI" width="100%">
</p>

<h1 align="center">Ethereal Studio UI</h1>
<p align="center">Native Roblox interfaces, composed in Luau.</p>

<p align="center">
  <a href="docs/GettingStarted.md">Quick start</a> ·
  <a href="docs/README.md">API reference</a> ·
  <a href="docs/Showcase.md">Showcase</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <a href="versions/v15/">V15.0.0</a> ·
  Roblox Studio · Luau · 137 native QA factory checks passed
</p>

A self-contained UI library for dashboards, settings panels and in-experience tools. No external loader or runtime dependencies.

## Showcase

[![Illustrated V15 dashboard, floating tab, search and profile gallery](assets/ethereal-v15-feature-gallery.svg)](docs/Showcase.md)

<p align="center"><sub>Illustrated V15 interface previews, based on the native design and layout; not Studio screenshots.</sub></p>

- **Workspace:** draggable, resizable windows; independent floating tabs.
- **Components:** controls, charts, data tables, dialogs and workflow blocks.
- **Customization:** semantic palettes, motion presets, icons and keybinds.
- **Lifecycle:** lazy mounting, scoped cleanup and published performance evidence.

## Quick start

1. Paste [EtherealUI.luau](versions/v15/EtherealUI.luau) into a ModuleScript named `EtherealUI` in `ReplicatedStorage`.
2. Add this LocalScript under `StarterPlayerScripts`, or use the [full showcase](versions/v15/Demo.client.luau).
3. Press **Play** in Studio.

~~~luau
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("EtherealUI"))
local ui = UI.new({ Theme = "Dark" })
local window = ui:CreateWindow({ Title = "Workspace" })

window:AddTab({ Title = "Settings", IconName = "controls", Build = function(tab)
    ui:Switch(tab.Content, {
        Title = "Compact sidebar", Value = false,
        OnChanged = function(value) window:SetSidebarCollapsed(value) end,
    })
end })
~~~

[Install guide](docs/GettingStarted.md) · [Component API](docs/README.md) · [Native icons](docs/Icons.md)

## Verified release

**V15:** 137 native factory checks passed, zero extended/runtime issues. In the ten-round native startup fixture, lazy mounting measured **9.63 ms / 231 GUI objects** vs **38.12 ms / 726** eager. This measures construction, not FPS.

[Release notes](versions/v15/Release_V15.md) · [QA scope](versions/v15/QA.md) · [Benchmarks](versions/v15/Performance_V15.md) · [Studio shortcuts](versions/v15/SearchShortcut_V15.md)

[All V1–V15 source archives and checksums](versions/MANIFEST.md) · [Architecture](docs/Architecture.md)

## Credits

[![Independent implementation and upstream attribution](assets/credits.svg)](versions/v15/NOTICE.md)

Independent native implementation inspired by [Ethereal UI](https://github.com/EtherealHQ/Ethereal-UI) by Saeful Rohman. See the [upstream MIT notice](versions/v15/NOTICE.md); it is not a blanket license for this independent code. Showcase data and actions are local demonstrations. Artwork is original; illustrative previews are not screenshots.

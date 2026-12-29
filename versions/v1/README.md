# Ethereal Studio UI — native Luau

A standalone Roblox Studio component library inspired by [Ethereal UI](https://ethereal-ui.js.org/). It uses Roblox Instances, not React, HTML, external scripts, HTTP fetching, or game-specific code. Designed for a Roblox experience **you own or administer**.

## Install and run

**Fast preview:** open `Ethereal_Showcase.rbxlx` in Roblox Studio and click Play. Open the separate `Ethereal_Benchmark.rbxlx` to time the library without the showcase. Both files embed the bundled module and their corresponding LocalScript. They were XML/source-roundtrip checked on the build host; a real Roblox Studio launch was not available there. Alternatively, use the manual steps below.

1. In Roblox Studio, use a test place you own. In Explorer, insert a **ModuleScript** named `EtherealUI` in **ReplicatedStorage** and replace its contents with `EtherealUI.luau`.
2. Insert a **LocalScript** in **StarterPlayer > StarterPlayerScripts** and paste `Demo.client.luau`.
3. Press **Play** (F5). Explore the sidebar. Use the top-right sliding switch to alternate Ethereal Dark and Claude Plus. The showcase uses only fictional sample data and optional local callbacks.
4. For timing tests, disable the demo and put `Benchmark.client.luau` in StarterPlayerScripts instead. Read the **client** Output during Play. The benchmark refuses to run outside Studio.

The bundle is a single ModuleScript; no dependency installation, external assets, or special permissions are needed. The separate source modules, docs, `build.py`, `build_places.py` and optional Rojo project are supplied for maintenance. Do not insert them individually unless you are maintaining the bundle.

## Quickstart

```luau
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("EtherealUI"))
local ui = UI.new({ Theme = "Ethereal Dark", Name = "MyDashboard" })
local win = ui:CreateWindow({ Title = "Workspace", Subtitle = "My experience" })

win:AddTab({ Title = "Settings", Build = function(tab)
    local toggle = ui:Switch(tab.Content, {
        Title = "Show notifications",
        Value = true,
        OnChanged = function(enabled)
            print("Local preference:", enabled)
        end,
    })
    ui:Slider(tab.Content, {
        Title = "Volume", Min = 0, Max = 100, Value = 80,
        OnChanged = function(value) print(value) end,
    })
    ui:Button(tab.Content, { Text = "Reset", Variant = "outline",
        OnClick = function() toggle:SetValue(true) end })
end })

win:AddTab({ Title = "Analytics", Build = function(tab)
    ui:LineChart(tab.Content, { Title = "Sample activity", Data = {10, 32, 18, 44, 62} })
end })

-- All previously created theme-bound UI updates in place.
ui:SetTheme("Claude Plus")
-- win:SelectTab("Analytics")
-- ui:Destroy()
```

## API

- `UI.new({Parent?,Theme?,Name?,DisplayOrder?,IgnoreGuiInset?,Palettes?,OnThemeChanged?,ReducedMotion?})`: a new client-scoped GUI. Parent defaults to LocalPlayer.PlayerGui.
- `ui:CreateWindow({Title?,Subtitle?,Position?,Size?,MaxSize?,SidebarWidth?,Lazy?,PrebuildContainers?,DestroyOnClose?,OnClose?})`: responsive sidebar, top bar and scrolling tab content. The default window is centered; explicit Size is a UDim2. The top theme-toggle thumb uses a 180 ms native easing tween. It hides when closed by default.
- `window:AddTab({Title,Name?,Build?,Lazy?})`: registers a scrolling tab and opens the first tab. `Build(tab)` runs once on first selection unless Lazy=false. Build must not yield. The containers of untouched tabs are also deferred; PrebuildContainers=true provides the content-only comparison benchmark. Access the tab's native scrolling container at `tab.Content`.
- `window:SelectTab(indexOrTitleOrTab)`, `window:SetVisible(bool)`, `window:Destroy()`.
- `ui:Name(parent, options)` or `ui:Create("Name", parent, options)`. All factories return a handle with Root and Destroy; additional methods are documented per component. `tab:Add("Name", options)` and `tab:Name(options)` also work.
- `ui:GetComponents()`: sorted public constructor names, including compatibility aliases.
- `ui:SetTheme("Light"|"Dark")`, `ui:ToggleTheme()`, `ui:GetTheme()`, `ui:GetThemeName()`, `ui:SetVisible(bool)`, `ui:SetReducedMotion(bool)`, `ui:GetMetrics()`, `ui:Destroy()`.
- `ui.new` accepts theme palettes: `Palettes={Dark={Primary=Color3.fromRGB(100,100,255)},Light={Primary=Color3.fromRGB(36,72,193)}}`. Only the specified tokens override built-in defaults. No theme network service or 870-preset database is shipped.

## Component reference

- [Controls.md](Controls.md) — buttons, inputs, sliders, switches, filters, color picker.
- [Display.md](Display.md) — cards, tabs, tables, accordion, progress, timeline and presentation.
- [Overlays.md](Overlays.md) — dialogs, menus, command palette, calendar, ranges, notifications.
- [Charts.md](Charts.md) — twelve native chart types.
- [Blocks.md](Blocks.md) — dashboards and six templates, with caller-supplied model data.
- [QA.md](QA.md) — catalog coverage, measured headless evidence and exact Studio benchmark method.

## Visual and functional scope

The two built-in themes use exact published color tokens as the starting point. [Ethereal Default Dark](https://raw.githubusercontent.com/EtherealHQ/Ethereal-UI/main/packages/ui/src/styles/globals.css) provides zinc-black panels and blue accents; [Claude Plus by Luis Llanes](https://ethereal-ui.js.org/themes/claude-plus.css) provides warm ivory and terracotta. The latter is the light preset, converted from OKLCH to rounded sRGB. Theme names Dark/Light remain compatible aliases; only these two presets ship. See [Themes.md](Themes.md). Native Gotham typography, rounded UICorner geometry and Roblox layout constraints approximate the web version. This is an independent native port, **not pixel-identical or prop-identical** to the React package. No claims of full ARIA equivalence, CSS/shadows, arbitrary file uploads, clipboard writes, browser authentication, banking/AI backends, SVG rendering, external theme download or 870+ theme presets. Real game permissions and data must be handled by the owning experience on the server. The provided password and OTP controls are visual demo inputs only; do not collect real Roblox credentials.

The route coverage check verifies all 58 base-component, 12 chart, 22 block and six template routes have callable native equivalents; compatibility aliases and extra shell components increase the exported constructor count. Some are deliberately adapted to Roblox platform limits (see each module's scope). Every exported name was constructed and disposed in a headless structural mock, not remotely executed against any experience.

## Performance architecture

- No external HTTP, asset fetches, browser runtime, or polling at startup. Default icons are glyphs.
- Window chrome is created once, tab containers and widgets mount on first use, inactive tabs retain state. Popup contents exist only while open; charts cap sample count and coalesce redraws.
- Theme changes walk only color-bound properties, not the entire scene or re-created component tree.
- Connections are scoped and cleaned up at destruction; transient drag listeners terminate at release. Interaction transitions use cancellable native TweenService tweens, not polling. Set ReducedMotion=true to switch them off.
- A fresh require defines factory functions but does not create any GUI until UI.new.
- See QA for reproducible benchmark results, instance counts, lifecycle and on-device checks. Absolute fastest is not provable; actual renderer speed must be measured on Roblox hardware.

## Credits

Ethereal UI by Saeful Rohman (MIT), design reference and default palette from https://github.com/EtherealHQ/Ethereal-UI. Original Luau implementation, independently built. Upstream license included in NOTICE.md. No affiliation or endorsement.

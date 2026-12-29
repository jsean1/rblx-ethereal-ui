# Architecture

[Overview](../README.md) · [Getting started](GettingStarted.md) · [Source provenance](../versions/MANIFEST.md)

Ethereal is a native, imperative Roblox UI toolkit. It translates an Ethereal-inspired visual system into Luau GUI factories; it is not a React runtime, Fusion dependency, or web view. This guide covers the V11-verified structure. Later release-specific deltas are documented in their own version folders.

## Source and distribution

~~~text
Core.luau
  ├── Controls.luau
  ├── Display.luau
  ├── Overlays.luau
  ├── Charts.luau
  └── Blocks.luau
         └── build.py → EtherealUI.luau (standalone ModuleScript)

EtherealUI.luau + Demo.client.luau
         └── build_places.py → independent Roblox Studio showcase
~~~

The six source files are combined in a deterministic order by [build.py](../versions/v11/build.py). The build registers each named component factory and supported aliases on the core UI object; it is not a runtime network bundler. For runtime use, copy the generated ModuleScript once into ReplicatedStorage, then require it from a LocalScript.

| Module | Responsibilities |
|---|---|
| [Core](../versions/v11/Core.luau) | ScreenGui, palette and font roles, factories, connection scopes, reduced motion, scoped tweens, native icons, window geometry, tab navigation and quick search |
| [Controls](../versions/v11/Controls.luau) | Input controls, values, validation, button states and local callbacks |
| [Display](../versions/v11/Display.luau) | Surface cards, hierarchy, text, compact status and presentation primitives |
| [Overlays](../versions/v11/Overlays.luau) | Shared lazy portal, menus, command search, focus and dismissal |
| [Charts](../versions/v11/Charts.luau) | Chart models, measured geometry, bounded redraw and pointer inspection |
| [Blocks](../versions/v11/Blocks.luau) | Data tables, dashboards, workflow and example application widgets |

## Lifecycle and state

1. `UI.new()` owns a ScreenGui, theme bindings and tracked connections. `CreateWindow()` creates an independent window shell. A tab's `Build(tab)` function runs when its content is first needed, unless explicitly requested eagerly.
2. Component factories accept a parent and options; returned handles own a native `Root` and usually a documented getter/setter or action. Callbacks communicate caller intent, not server authorization. `ui:emit` guards callback errors.
3. Pointer/keyboard actions use native Roblox events. The Core connection scope disconnects tracked callbacks when its owning instance is destroyed. Interaction tweens cancel prior conflicting transitions; reduced motion snaps to destination. Input gesture listeners are temporary rather than permanent per-frame polling.
4. Popup content mounts lazily in the shared exclusive portal. Hidden charts skip redraw work; repeated pointer inspection updates existing crosshair/marker/readout geometry. Quick-search entries store function metadata, not built content; select a result to navigate, scroll, focus an eligible target or run an explicit callback.
5. Destroy the widget, window or UI when no longer needed. UI destruction cancels tracked tweens/gestures, disconnects scoped events, removes the owned ScreenGui and clears binding/state registries. Hidden vs destroyed are distinct: hidden pages can preserve useful local state.

## Performance design

The library intentionally uses native engine layout/GUI primitives instead of HTML rendering and avoids idle frame polling. Lazy tabs, deferred popup construction and reusable hover instances trade immediate mounting overhead for first-use work. Fixture-specific native and headless results are separately documented in [QA](../versions/v11/QA.md) and [Performance V11](../versions/v11/Performance_V11.md). More capable charts consume more geometry; a universal performance increase is not claimed.

## Rebuild and verify

From the selected version folder, using Python 3 and a local Luau CLI:

~~~sh
python3 build.py
python3 tests/run_controls.py /path/to/luau
python3 tests/run_drag.py /path/to/luau
python3 tests/run_chart_geometry.py /path/to/luau
python3 tests/run_lifecycle.py /path/to/luau
python3 tests/run_icons.py /path/to/luau
python3 build_places.py
~~~

Other portable tests are stored in that version's tests folder. The structural fixture verifies state/connections and constructed geometry; the Roblox Studio QA place must be run separately to validate native engine layout and behavior. Do not mix source versions or describe a structural timing as a live-game frame-rate measurement.

## Documentation design references

The repository's information architecture follows three useful public patterns: [shadcn/ui](https://github.com/shadcn-ui/ui) keeps its introduction brief and links to component documentation; [Radix Primitives](https://github.com/radix-ui/primitives) separates installation, documentation and releases; [Fusion](https://github.com/dphfox/Fusion) places an immediate starting path and its Luau scope up front. [Roblox react-luau](https://github.com/Roblox/react-luau) also separates library modules, docs and assets. These projects inform repository organization only, not the implementation, branding or licensing of Ethereal Studio UI.

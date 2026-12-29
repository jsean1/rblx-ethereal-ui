# Architecture

[Overview](../README.md) · [Getting started](GettingStarted.md) · [Source provenance](../versions/MANIFEST.md)

Ethereal is a native, imperative Roblox UI toolkit. It translates an Ethereal-inspired visual system into Luau GUI factories; it is not a React runtime, Fusion dependency, or web view. This guide covers the V15-verified structure. Later release-specific deltas are documented in their own version folders.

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

The six source files are combined in a deterministic order by [build.py](../versions/v15/build.py). The build registers each named component factory and supported aliases on the core UI object; it is not a runtime network bundler. For runtime use, copy the generated ModuleScript once into ReplicatedStorage, then require it from a LocalScript.

| Module | Responsibilities |
|---|---|
| [Core](../versions/v15/Core.luau) | ScreenGui, palette and font roles, factories, connection scopes, reduced motion, scoped tweens, native icons, window geometry, tab navigation and quick search |
| [Controls](../versions/v15/Controls.luau) | Input controls, values, validation, button states and local callbacks |
| [Display](../versions/v15/Display.luau) | Surface cards, hierarchy, text, compact status and presentation primitives |
| [Overlays](../versions/v15/Overlays.luau) | Shared lazy portal, menus, command search, focus and dismissal |
| [Charts](../versions/v15/Charts.luau) | Chart models, measured geometry, bounded redraw and pointer inspection |
| [Blocks](../versions/v15/Blocks.luau) | Data tables, dashboards, workflow and example application widgets |

## Lifecycle and state

1. `UI.new()` owns a ScreenGui, theme bindings and tracked connections. `CreateWindow()` creates an independent window shell. A tab's `Build(tab)` function runs when its content is first needed, unless explicitly requested eagerly.
2. Component factories accept a parent and options; returned handles own a native `Root` and usually a documented getter/setter or action. Callbacks communicate caller intent, not server authorization. `ui:emit` guards callback errors.
3. Pointer/keyboard actions use native Roblox events. The Core connection scope disconnects tracked callbacks when its owning instance is destroyed. Interaction tweens cancel prior conflicting transitions; reduced motion snaps to destination. Input gesture listeners are temporary rather than permanent per-frame polling.
4. Popup content mounts lazily in the shared exclusive portal. Hidden charts skip redraw work; repeated pointer inspection updates existing crosshair/marker/readout geometry. Quick-search entries store function metadata, not built content; select a result to navigate, scroll, focus an eligible target or run an explicit callback.
5. Destroy the widget, window or UI when no longer needed. UI destruction cancels tracked tweens/gestures, disconnects scoped events, removes the owned ScreenGui and clears binding/state registries. Hidden vs destroyed are distinct: hidden pages can preserve useful local state.

## V12 visibility transition

V12 introduces a cancellable, position-only entrance and exit on the actual native window, rather than scaling content or allocating a full-window texture. A logically hidden window can remain rendered briefly during dismissal; application code should query IsVisible rather than inspect Root.Visible. Input is guarded during motion, and a completion token prevents an interrupted exit from destroying a reopened window. Reduced motion and disabled visibility animation settle immediately. The [Radix animation guide](https://www.radix-ui.com/primitives/docs/guides/animation) informs retaining exit content; [Material Design 3 motion](https://m3.material.io/styles/motion/easing-and-duration) informs distinct entry/exit pacing. Native Roblox [UI animation](https://create.roblox.com/docs/ui/animation), [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup) and [accessibility](https://create.roblox.com/docs/production/publishing/accessibility) documentation grounds the engine implementation and reduced-motion handling. The choice of 56px, 300ms entry and 240ms exit is implementation-specific, not a claim to exact web motion tokens or a verified GPU performance improvement. Scoped native QA2 verified motion and input guard lifecycle.

## V14 opt-in state and floating views

Developer-provided semantic palettes merge atomically, validate values and repaint only affected effective properties. Palette observers are owner-scoped and may specify dependencies. A floating tab is a separate single-tab native window using an explicit BuildPopout or Build callback; the original stays intact. One focused-window input dispatcher routes header Ctrl+K, and one independent lazy keybind dispatcher handles explicitly declared local UI actions. Both guard focus, modal, processed and hidden-state paths. Scoped native verification passed; physical Ctrl+K remains a known issue.

## Performance design

The library intentionally uses native engine layout/GUI primitives instead of HTML rendering and avoids idle frame polling. Lazy tabs, deferred popup construction and reusable hover instances trade immediate mounting overhead for first-use work. Fixture-specific native and headless results are separately documented in [QA](../versions/v15/QA.md) and [Performance V14](../versions/v15/Performance_V15.md). More capable charts consume more geometry; a universal performance increase is not claimed.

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

The repository's information architecture follows three useful public patterns: [shadcn/ui](https://github.com/shadcn-ui/ui) keeps its introduction brief and links to component documentation; [Radix Primitives](https://github.com/radix-ui/primitives) separates installation, documentation and releases; [Fusion](https://github.com/dphfox/Fusion) places an immediate starting path and its Luau scope up front. [Roblox react-luau](https://github.com/Roblox/react-luau) also separates library modules, docs and assets. For general developer-tool repositories, [Microsoft VS Code](https://github.com/microsoft/vscode) separates the repository/source from the distributed product and links to build and contribution guidance; [Bun](https://github.com/oven-sh/bun) pairs a concise description with immediate runnable examples and grouped technical links; [Tailwind CSS](https://github.com/tailwindlabs/tailwindcss) uses a short overview and direct documentation rather than putting its full API in the front page. These projects inform repository organization only, not the implementation, branding or licensing of Ethereal Studio UI.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.

[Popout API](../versions/v15/Popout_V14.md) · [Palette API](../versions/v15/Themes.md) · [Local keybinds](../versions/v15/Controls.md)

## V15 window motion, profile and shortcuts

[Motion configuration](../versions/v15/WindowMotion_V15.md) · [Profile actions](../versions/v15/Profile.md) · [Studio shortcut fallback](../versions/v15/SearchShortcut_V15.md)

V15 supports six validated native per-action motion configurations, actual caller-defined profile actions, and an opt-in function-key fallback for Quick Search. Scoped native and structural checks passed; physical keyboard delivery remains unverified.

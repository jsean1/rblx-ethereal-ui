# Development and contribution guide

**Readable source variant:** [V15 formatted source](../versions/v15/readable/) retains the V15 API and original source archive, with pinned formatting and separate verification evidence.

[Getting started](GettingStarted.md) · [Architecture](Architecture.md) · [V15 source](../versions/v15/) · [V15 QA](../versions/v15/QA.md) · [Measured performance](../versions/v15/Performance_V15.md)

The repository keeps each released revision in its own `versions/vN/` directory. The following commands use V15 (`UI.Version = "15.0.0"`). Work in one revision at a time; do not mix its bundled module, demo or tests with another revision.

## Prerequisites

- Python 3 for the build scripts and structural test harnesses. They use the Python standard library.
- The official [Luau CLI and compiler](https://github.com/luau-lang/luau) on `PATH`, or a path to local executables. The CLI executes structural tests; the compiler checks Luau syntax.
- [Roblox Studio](https://create.roblox.com/docs/studio/setup) for native UI, interaction and performance checks. The standalone Luau CLI is not a Roblox engine.
- Optional: [Rojo](https://rojo.space/) for the included `default.project.json` workflow, and `texlua` for the standalone Blocks construction mock.

No third-party runtime loader, web service, API key or special execution environment is required. On Windows, use `py -3` in place of `python3` if appropriate.

## Edit and build

```sh
cd versions/v15
python3 build.py
luau-compile EtherealUI.luau
luau-compile Demo.client.luau
python3 build_places.py
```

`build.py` assembles `Core.luau`, `Controls.luau`, `Display.luau`, `Overlays.luau`, `Charts.luau` and `Blocks.luau`, then registers compatibility aliases in a single `EtherealUI.luau` ModuleScript. Edit the source modules, not the generated bundle. Keep the bundle synchronized with source changes. `Demo.client.luau` is the example application, not part of the library bundle.

`build_places.py` creates `Ethereal_Showcase.rbxlx` and `Ethereal_Benchmark.rbxlx` locally. Open the showcase in Roblox Studio and press Play/F5; the client interface appears during Play, not in edit mode. Generated place files are not tracked in the archive. For Rojo, run `rojo serve default.project.json` from the same version directory and connect the Studio plugin. See [Getting started](GettingStarted.md) for manual installation.

## Structural regression tests

Run the build first, then use the CLI to execute the local fixtures:

```sh
python3 tests/catalog_smoke.py luau
python3 tests/run_controls.py luau
python3 tests/run_display.py luau
python3 tests/run_overlays.py luau
python3 tests/run_chart_geometry.py luau
python3 tests/run_drag.py luau
python3 tests/run_lifecycle.py luau
python3 tests/run_icons.py luau
python3 tests/run_demo.py luau
python3 tests/run_palette.py luau
python3 tests/run_chart_palette.py luau
python3 tests/run_keybinds.py luau
python3 tests/run_popout.py luau
python3 tests/run_motion_config.py luau
python3 tests/run_profiles.py luau
python3 tests/run_search_shortcut.py luau
texlua tests/blocks_mock.lua Blocks.luau
```

Replace `luau` with a quoted full path to your executable if needed. The optional Blocks mock requires `texlua`; a plain Lua interpreter with the required language features may also work, but the documented command uses `texlua`. A failed assertion or nonzero exit is a regression to investigate. The test scripts construct deterministic GUI stand-ins and dispatch mock signals; they do not prove native screen pixels, real mouse/gamepad/keyboard delivery, browser accessibility equivalence or live-game performance.

Optional API-name validation uses a local matching Roblox API dump: `python3 tests/api_surface.py luau /path/to/Roblox-API-Dump.json`. This checks enum/property names exercised by the fixture, not every API property type or engine behavior.

## Native Studio verification

```sh
python3 build_places.py
python3 build_qa.py
```

Open `Ethereal_V15_StudioQA.rbxlx`, press Play/F5, and inspect the client Output. `ETHEREAL_QA_` records identify native assertions, geometry, startup and cleanup; look for the final PASS/FAIL and runtime-issue record. The QA appendix is not included in the normal showcase. Review responsive widths, clipping, focus, window transitions, popout behavior and palette changes on actual devices when possible.

For the optional *physical* shortcut retest, generate `python3 build_shortcut_probe.py`, open `Ethereal_V15_ShortcutProbe.rbxlx`, focus the running game and physically press Ctrl+K and F4. The probe reads recognized-action aggregate counters for 60 seconds and does not inject or record unrelated input. Studio may intercept Ctrl+K before the experience receives it; F4 is a configurable Studio fallback. A successful programmatic search open is not proof of hardware delivery. See [Shortcut configuration and diagnostics](../versions/v15/SearchShortcut_V15.md).

## Performance measurements

```sh
# Same-version structural timing/cleanup smoke
python3 tests/run_headless.py luau
python3 tests/v15_feature_cost.py luau

# V14 → V15 comparison, same workloads and source revisions
python3 tests/paired_bench.py --luau luau --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

The paired harness reads `../v14/EtherealUI.luau` and the current bundle. Keep the V14 baseline unmodified and build the current showcase before generating the paired place. The documented 60 startup pairs across five workloads and 20 interaction pairs across two workloads produce 680 measured mounts, plus excluded warmups. It prints source hashes, median/p95 timings, initial descendants, tracked connections and cleanup counters. Both versions use reduced motion, so deliberate animation durations are excluded. For native timing, run the generated `Ethereal_V15_Paired_Benchmark.rbxlx` in Studio; building the case is not executing it. Do not describe structural timing as frame rate, GPU or process-memory performance, or claim universal speed superiority.

Compare equal workloads first, then separately measure optional features and their intentional allocation costs. Preserve source hashes, sample counts, measurement conditions and raw output for evidence. Refer to [Performance V15](../versions/v15/Performance_V15.md) for the existing exact-source comparison.

## Contribution checklist

1. Find the owning module in [Architecture](Architecture.md), make a focused change and use native Roblox UI APIs. Keep reusable controls independent of the showcase's fictional data and local example actions.
2. Maintain public handle methods and option compatibility. Default behavior must remain unchanged unless a breaking change is documented. Add regression fixtures to the owning `tests/*_body.luau` and update the component/API guides with exact usage and caveats.
3. Check both behavior and cleanup: valid/invalid input, disabled state, native layout containment, lazy mounting, hover/press/focus, cancellation, reduced motion, palette roles, and destruction of any temporary instance/connection. Check desktop, narrow and touch/controller paths where relevant; distinguish actual physical testing from mock/API validation.
4. Build the bundle, compile it, run relevant structural suites and run the isolated Studio QA before describing native verification as passed. For optimization changes, use reproducible before/after measurements rather than an unsupported speed claim.
5. Update the appropriate version documentation and changelog. Keep historical version folders intact; new released changes belong in a new revision with a matching `UI.Version`, bundle, demo and tests. Do not mix revisions. Record compatibility changes explicitly rather than assuming every version is interchangeable.
6. Keep generated place files, temporary fixtures, machine-specific paths, logs containing personal data and credentials out of source contributions. Never use exploit/executor APIs, input injection or client authority to bypass server-side game permissions. Application callbacks request or represent local intent; authoritative game actions belong in the owning experience's validated server code.


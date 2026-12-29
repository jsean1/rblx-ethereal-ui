# Verification, coverage and performance

## Reference inventory

Distinct route slugs from the official [Ethereal UI documentation](https://ethereal-ui.js.org/), with anchors and duplicate links removed. This is a **coverage checklist**, not a claim of every web prop or pixel-identical behavior. Native behavior and methods for each component are documented in Controls.md, Display.md, Overlays.md, Charts.md and Blocks.md.

**58 base components:** accordion, alert, alert-dialog, announcement, aspect-ratio, avatar, badge, breadcrumb, button, button-group, calendar, card, carousel, checkbox, chip, close-button, collapsible, color-picker, combobox, command-palette, context-menu, copy-button, date-calendar, date-picker, description-list, divider, drawer, dropdown, empty-state, file-upload, form-field, hover-card, icon-button, input, kbd, modal, number-input, otp-input, pagination, password-input, popover, progress, radio-group, rating, segmented-control, select, skeleton, slider, spinner, stepper, switch, table, tabs, tag-input, textarea, timeline, toast, tooltip.

**22 blocks:** agent-progress, ai-chat-thread, approval-workflow, billing-card, data-table, event-scheduler, filter-bar, header-navbar, kanban-board, login-form, metric-grid, notification-center, org-directory, profile-form, prompt-composer, security-settings, sidebar, stat-card, system-health, team-members, token-usage, transaction-ledger.

**12 charts:** area-chart, bar-chart, candlestick-chart, depth-chart, donut-chart, funnel-chart, gauge-chart, heatmap-chart, line-chart, radar-chart, radial-chart, treemap-chart.

**6 templates:** ai-agent-workspace, control-tower, crm-pipeline, executive-analytics, fintech-trading-desk, workspace-settings.

The public Github export names, other native composition helpers and additional DateRangePicker/CommandSearchStream are also covered. The final bundle exports **132 callable factory names, counting aliases**, not 132 distinct reference components. The showcase, one dark theme, component registry through GetComponents, and source documentation are included. The upstream blog/community website, npm CLI, MCP service, React APIs and external theme directory are not game UI functionality and are not embedded.

## Performance: controlled startup comparisons

Three strategies are measured with the same six tabs and 24 buttons per tab, same appearance and visible first page:

- **Eager:** all six page containers and all 144 buttons created immediately.
- **Content-only lazy:** all six page containers created, but only the first 24 buttons.
- **Full lazy (shipped):** first container and 24 buttons only. Deferred pages and content mount on first selection or explicit Content/Root access.

### Final-build Luau structural benchmark

Official Luau CLI 0.751 runs the exact bundled module using a structural Instance/signal stand-in. Each of three independent runs excludes three warm-up rounds, then measures 40 trials per variant with order rotated each round, **360 measured builds**. No GPU, Studio renderer, network or actual input device is involved. Raw data: tests/HEADLESS_RESULTS.txt.

| Strategy | Startup objects | p50 construction in each run (ms) | p95 in each run (ms) |
|---|---:|---|---|
| Eager | 550 | 16.086 / 34.962 / 25.426 | 66.979 / 91.683 / 73.293 |
| Content-only lazy | 190 | 7.555 / 6.861 / 8.444 | 28.273 / 26.934 / 27.115 |
| **Full lazy** | **175** | **6.198 / 5.892 / 5.116** | **17.857 / 29.330 / 24.714** |

Full lazy uses **68.2% fewer initial mock objects** than eager; median-of-run p50 is 5.892 ms vs 25.426 ms (76.8% lower, approximately 4.3× faster). Full lazy wins all three p50 groups and two of three p95 groups; it mounts 7.9% fewer objects than content-only. The first deferred tab costs 1.948–3.506 ms p50; all three variants converge to the same 550 objects once all tabs have opened. Cloud CPU load varies across runs, so these ratios apply to this controlled comparison; the default favors initial instance count and median construction time, **not proof of absolute minimum runtime on every device**.

### Actual Roblox Studio engine

Earlier QA2 and QA4 candidates were executed in isolated Roblox Studio Play sessions. QA4's full native check passed 132/132 factories, all page layouts, engine movement API, viewport clamps, popup bounds, intermediate tween/completion and cleanup; no scoped runtime issues. QA4 measured p50 eager 24.4827 ms, content-only 7.2208 ms and full lazy 7.1329 ms across ten trials each. The last visual polish added native sidebar and search icons; only the final-build measurements below represent the delivered code.

**Final engine results: QA5 PASS**, isolated Roblox Studio client Play session. Application bundle SHA-256: `d9132421b81f27e7934cc8746a6b8e48f63a6b14f68334785199e0c2d1a9d2c1`. Diagnostic place SHA-256: `791ab503923a1f399346fba4b1df709e4f60310527bf21f7a2bb143d546b9423`. The QA place embeds the exact application bundle and showcase script, plus Studio-only diagnostics.

| Strategy | Initial native instances | p50 synchronous build (ms) | p95 (ms) |
|---|---:|---:|---:|
| Eager | 550 | 27.4641 | 30.7091 |
| Content-only lazy | 190 | 7.3475 | 9.7518 |
| **Full lazy** | **175** | **7.1433** | **8.2908** |

Ten measured native trials per strategy after two warmup rounds, rotating order. Full lazy was **74.0% lower median** (~3.84× speedup) and **68.2% fewer initial native instances** than eager. Full lazy also had best measured p95. This is synchronous mount time, not universal frame-rate, latency or GPU presentation proof. The visual fidelity work intentionally uses more geometry than V1 and earlier QA candidates.

Actual QA5 results:
- **132/132** factory sample configurations mounted; available portal Open/Close exercised; all extended checks passed, scoped runtime issue count **0**.
- All six showcase tabs plus QA fixture mounted; **208** visible text objects checked for native TextFits, **0** unexpected overflow or truncation flags.
- Real laid-out window movement, clamping at 4 corners, minimize/restore, sidebar collapse/restore and overlay edges passed. Pointer gestures are proven only in the structural input fixture, not physical hardware.
- Native tween observed width **80 → 132 → 160** across time, with cancellation and reduced-motion snap verified.
- Overview native chart used **182** rotated curve/line segments and 446 plot descendants; avatar image/status dot and drag/resize handles present. Initial visible-page UI had 986 total descendants, including detailed cards and curves.
- The diagnostic engine log and geometry reconstructions are in the release package; no screenshot capture or hardware-in-the-loop pointer claim is made.

## Verification scope

- Official Luau compiler accepted standalone bundle, source modules, showcase, benchmark and QA diagnostic scripts.
- All **98 reference routes** resolve to callable native feature-module exports; **132 factory names** include aliases.
- Every factory constructs and destroys in the integrated Luau mock. Every showcase tab and all 132 gallery example configurations also mount and dispose.
- Lifecycle and controls: 101 hover transitions with no duplicate mounts, token restoration, dark-only lock, callbacks, loading, disabled states, numeric clamping, pointer capture/release/focus loss, touch scroll restoration, keyboard actions, and viewport size clamping passed structural tests.
- Display: stable mixed-type sorting, formatted filtering, weighted columns, tabs, card headers, tooltip visibility and cleanup, timeline and other display components passed.
- Overlays: exclusive portals, literal search/keyboard result selection, disabled menu options, viewport flip/clamp/reflow, dynamic menu size, delayed hover, stale event guards, dialog flags, date range/leap date, metadata-only attachment picker and cleanup passed.
- Blocks: 33 constructors; composer attachment metadata and progress; quota segments; workflow inspect/pause; search stream; DataTable filters/selection/column visibility; sorting and shell navigation passed mock tests.
- All 12 chart constructors passed varied and edge data; **200,000 interpolated points** across 2,000 deterministic randomized intervals satisfy endpoint interpolation, monotonicity and bounds. 94 opaque gradient columns in the 48-sample fixture share Surface endpoints and adjacent overlaps are ≤0.21 px.
- XML place files parsed and embedded source round-tripped exactly.
- Engine geometry reconstructions are explicitly **not screenshots**: they use logged Roblox absolute coordinates, colors, rounding, rotations, text bounds and gradients, substitute font metrics and approximate clipping. Rendered screenshots could not be obtained from the isolated Studio window; physical mouse/touch/gamepad input and exact pixel parity are not certified. No general desktop recording was performed.
- No website functions requiring a browser/OS (real file upload, clipboard bypass, authentication, web services) are implemented. Data, callbacks and fictional examples are local. Apply server-side validation for authoritative gameplay, economy or account state.

## Reproduce

Use the unpacked package directory and [official Luau build](https://github.com/luau-lang/luau/releases). The mock test is not a substitute for Studio.

```sh
python3 build.py
luau-compile --null *.luau
python3 tests/catalog_smoke.py /path/to/luau
python3 tests/run_headless.py /path/to/luau
python3 tests/run_lifecycle.py /path/to/luau
python3 tests/run_drag.py /path/to/luau
python3 tests/run_display.py /path/to/luau
python3 tests/run_overlays.py /path/to/luau
python3 tests/run_demo.py /path/to/luau
texlua tests/chart_smoke.lua
texlua tests/blocks_mock.lua
python3 build_places.py
python3 build_qa.py
```

Open Ethereal_Benchmark_V2.rbxlx in Roblox Studio and Play. The supplied standalone benchmark reports multiple synchronized strategies, next PreRender signal latency (not GPU presentation), initial mounted instances, deferred navigation cost, destruction and Lua heap delta; heap delta is client-wide and GC-sensitive. For cold launch use separate sessions and MicroProfiler. Animations are tested against native TweenService separately from startup timing.

The StudioQA.client.luau appendix is intentionally omitted from normal showcase and benchmark files. build_qa.py creates a fresh isolated QA copy with diagnostic Output; it is never a production dependency or network telemetry.

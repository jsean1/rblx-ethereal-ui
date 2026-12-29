# Verification, coverage and performance

## Reference inventory

Distinct route slugs from the official [Ethereal UI documentation](https://ethereal-ui.js.org/), with anchors and duplicate links removed. This is a **coverage checklist**, not a claim of every web prop or pixel-identical behavior. Native behavior and methods for each component are documented in Controls.md, Display.md, Overlays.md, Charts.md and Blocks.md.

**58 base components:** accordion, alert, alert-dialog, announcement, aspect-ratio, avatar, badge, breadcrumb, button, button-group, calendar, card, carousel, checkbox, chip, close-button, collapsible, color-picker, combobox, command-palette, context-menu, copy-button, date-calendar, date-picker, description-list, divider, drawer, dropdown, empty-state, file-upload, form-field, hover-card, icon-button, input, kbd, modal, number-input, otp-input, pagination, password-input, popover, progress, radio-group, rating, segmented-control, select, skeleton, slider, spinner, stepper, switch, table, tabs, tag-input, textarea, timeline, toast, tooltip.

**22 blocks:** agent-progress, ai-chat-thread, approval-workflow, billing-card, data-table, event-scheduler, filter-bar, header-navbar, kanban-board, login-form, metric-grid, notification-center, org-directory, profile-form, prompt-composer, security-settings, sidebar, stat-card, system-health, team-members, token-usage, transaction-ledger.

**12 charts:** area-chart, bar-chart, candlestick-chart, depth-chart, donut-chart, funnel-chart, gauge-chart, heatmap-chart, line-chart, radar-chart, radial-chart, treemap-chart.

**6 templates:** ai-agent-workspace, control-tower, crm-pipeline, executive-analytics, fintech-trading-desk, workspace-settings.

The public Github export names, other native composition helpers and additional DateRangePicker/CommandSearchStream are also covered. The final bundle exports **132 callable factory names, counting aliases**, not 132 distinct reference components. The showcase, two selected themes, component registry through GetComponents, and source documentation are included. The upstream blog/community website, npm CLI, MCP service, React APIs and external theme directory are not game UI functionality and are not embedded.

## Proof: measured startup construction, not renderer timing

Official open-source Luau CLI 0.751 on the cloud build host; the exact bundled module executes against a structural Instance/signal stand-in. No Roblox Studio engine, layout, GPU, networking or actual input device is present in this test. The experiment registers six tabs of 24 buttons each and compares three implementation strategies under the same workload and visible first tab:

- Eager: all six tabs and all 144 buttons initially.
- Content-only lazy: all six scroll containers and layouts initially; just the first tab's 24 buttons.
- Full lazy (the default shipped): only the first tab's scroll container and its 24 buttons. Other page containers and content are built once on selection or explicit Content/Root access.

For each of three independent runs: 3 warm-up rounds omitted, 40 recorded trials per approach; order rotates on each round. Total: **360 timed builds**, 120 per approach. Headless benchmark disables motion so these numbers isolate construction work. The p50/p95 columns below show the three runs' individual nearest-rank percentiles in milliseconds; raw output including theme, deferred opening, total objects and destruction is in tests/HEADLESS_RESULTS.txt.

| Variant | Mounted mock objects at startup | p50 across 3 runs | p95 across 3 runs |
|---|---:|---|---|
| Eager | 355 | 3.702 / 3.606 / 3.430 | 7.723 / 6.941 / 6.418 |
| Content-only lazy | 115 | 0.870 / 0.912 / 0.869 | 2.594 / 1.966 / 2.468 |
| **Full lazy** | **100** | **0.749 / 0.856 / 0.800** | **2.205 / 2.091 / 1.664** |

The selected approach built **71.8% fewer initial objects** than eager, and **13.0% fewer** than content-only lazy. Its median-of-run p50 was 0.800 ms versus 3.606 ms (77.8% lower, about 4.5× faster in this **mock workload**, not a live Roblox claim). It was fastest by p50 in all three runs. Its p95 beat eager in all three, and content-only lazy in two of three. First deferred tab opening cost 0.419–0.462 ms p50; once all tabs open, every approach reaches the same 355 mock objects. This quantifies the tradeoff between initial work and deferred navigation. Absolute fastest possible cannot be proven: workload, renderer, devices, visual tradeoffs and future alternatives matter.

Bundle SHA-256: `ec435e21fb7d380d12ed262f2057ef5b15d16bd74ff6cea5d04318e028b086f3`.

## Additional checks completed

- Official Luau compiler accepted the standalone module, individual source modules, showcase and benchmark.
- All **98 reference routes** resolve to callable feature-module exports.
- All **132 public factory names** construct and dispose in the integrated Luau mock.
- 101 alternating theme toggles passed no-extra-descendant, callback count, same-mode no-op, reduced-motion snapping and destruction checks. The mock applies tween end states, not visual interpolation.
- Lifecycle: lazy creation, selection state, loading and disabled callbacks, state changes, clamping, theme toggle and destruction passed.
- Display: lazy tabs, disabled navigation, badge/chip, avatar groups, collapse cache, carousel and tooltip teardown passed.
- All six showcase tabs constructed and cleaned up. Advanced dashboard mock tested 33 constructors, metadata attachments, token segments and quotas, workflow inspection and pause, search streams, table filters/selection/column visibility, sorting and shell navigation.
- All 12 chart constructors tested with table, empty, nonpositive, numeric and multidimensional data, including comparison series, bid/ask, timeframes, and OHLCV; native rendering unverified.
- Calendar Gregorian first-weekday offset independently compared for each of 119,988 year/month pairs (years 1–9999) against Python datetime.
- Literal Enum names and modeled first property writes checked using a [Roblox Client Tracker API dump](https://github.com/MaximumADHD/Roblox-Client-Tracker/blob/roblox/API-Dump.json). This is not full runtime property-type validation.
- Both XML demo places parsed successfully and embedded source text matched the exact module and corresponding LocalScript.

Reproduce locally in the unpacked directory (Luau CLI from [official releases](https://github.com/luau-lang/luau/releases)):

```sh
python3 build.py
luau-compile --null *.luau
python3 tests/catalog_smoke.py /path/to/luau
python3 tests/run_headless.py /path/to/luau
python3 tests/run_lifecycle.py /path/to/luau
python3 tests/run_display.py /path/to/luau
python3 tests/run_demo.py /path/to/luau
# Optional API-dump check:
python3 tests/api_surface.py /path/to/luau /path/to/API-Dump.json
python3 build_places.py
```

## Roblox Studio measurement: supplied, not yet executed

Open Ethereal_Benchmark.rbxlx in Roblox Studio and click Play. Or install the ModuleScript and Benchmark.client.luau into an otherwise empty test place according to README. Disable the showcase; collect client Output. Same device, viewport, graphic settings, Studio version and one client for all comparisons.

- Three approaches, 3 excluded warm-up rounds and 20 measured rounds per approach, rotating order. 60 measured samples. Reports p50/p95 for synchronous construction, time to next PreRender signal (not GPU presentation timestamp), initial mounted instances, first deferred tab, remaining tab openings, theme switch, destruction, all-mounted instances, Lua heap delta.
- For actual first visible frame latency, use MicroProfiler or a frame capture; module require time is printed separately (cold only in a fresh client before another LocalScript requires it). Compare cold launch in separate sessions.
- Theme/animation stress test after measurements reverses the actual native tween rapidly, checks reduced-motion target position, waits for animated settle, and destroys the UI. Visually confirm smoothness on target hardware.
- Heap delta is client-wide Lua heap affected by GC, not engine Instance/GPU memory. Destroy validates the mount disappears, not every possible reference leak.
- The official engine test was **not run here**. The host has Luau, not Roblox Studio. No actual first-render time or screenshots are claimed.

## Visual/platform acceptance checklist before publishing

Open the demo in Roblox Studio. Compare both themes against the upstream live preview; inspect small and large viewports and test mouse, touch, and gamepad. Click each popup, inspect tooltip layering, scroll long layouts, drag sliders, verify rapid toggle movement and focus; compare rendered chart legends and geometry. Native Roblox does not contain CSS/HTML/SVG/React, ARIA browser semantics, external file-picker/clipboard APIs, or web backends. Use native callbacks and server validation for all authoritative game/state operations. No real accounts, AI calls, uploads, clipboard bypass, gameplay automation, credentials, trades or file access are implemented. Charts and some web interactions are native adaptations; each component document lists the limitations. The two selected theme palettes are verified, not a pixel screenshot comparison.

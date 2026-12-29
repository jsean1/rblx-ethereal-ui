# V14 exact-source paired performance and opt-in feature overhead

Baseline V13 422,104 bytes SHA256 `0d580577c4ada2d98b2456c83b0fe0f698d9d901fd2ac1d675cc2cdb74d8d703`, extracted from `Ethereal_Showcase_V13.rbxlx`. V14 456,328 bytes (+8.11%), SHA256 `2810aa71f6f3dc2fe8539b9c0b80c4fb0faadd9c84648d3d73a3a85e8306519b`.

680 measured mounts: 60 pairs each of five startup workloads, 20 pairs each of two interactions, 42 excluded warmups, alternating order. Same-host Luau structural mock, exact same data and APIs, both `ReducedMotion=true`, strict Inter and teardown PASS. Raw `V14_PAIRED_HEADLESS_RESULTS.txt`. Measurements exclude default motion duration, GPU rendering, FPS, actual hardware input and process memory. The paired benchmark native fixture is generated, not executed; the separate native startup fixture results are reported below.

| Workload | Metric | V13 p50/p95 ms | V14 p50/p95 ms | Initial GUI V13→V14 | Initial tracked conn V13→V14 |
|---|---|---:|---:|---:|---:|
| 6×24 button tabs lazy | build | 9.5379/21.2644 | 9.5320/29.5763 | 230→230 | 304→307 |
| Dashboard lazy | ready | 13.0265/48.6228 | 16.1789/42.0759 | 674→674 | 268→270 |
| 120 tab registration | build | 10.7743/32.1727 | 11.0316/27.2492 | 708→708 | 553→556 |
| 6×24 buttons eager | build | 23.1608/47.7347 | 25.6125/55.2135 | 725→725 | 1384→1387 |
| Dashboard eager | ready | 14.6175/47.4604 | 16.3427/65.2854 | 916→916 | 690→692 |

All five equal-work startup object counts unchanged; +2/+3 tracked connections support window focus and chart palette updates. Timing results generally similar or slower; p95 mixed. No universal speedup claim. The new features have distinct opt-in costs; the common benchmark keeps them disabled.

## Lazy versus eager inside V14

- Buttons: 230 vs725 initial descendants (68.3% fewer), 307 vs1387 connections (77.9% fewer); median 9.5320 vs25.6125 ms (62.8% lower). Fully visited 725/1387.
- Dashboard: 674 vs916 initial descendants (26.4% fewer),270 vs692 connections (61.0% fewer); median ready 16.1789 vs16.3427 ms (1.0% lower, not material). Hidden chart construction is still deferred and fully visited object counts differ from eager startup; same-work structural savings are exact, timing sensitive to host load.

## Identical repeated interactions

| Fixture | V13 p50/p95 ms | V14 p50/p95 ms | Structural proof |
|---|---:|---:|---|
| 12 popup/search/MultiSelect cycles per mount, 240 cycles/revision | 88.7705/287.7555 | 120.3573/249.4946 | Initial130 objects,102→105 conn, peak overlay216,5436 transient creations/mount, zero retained GUI and conn both |
| Eight hidden chart updates/visible switches per mount, 160 cycles/revision | 0.5417/2.6978 | 0.5662/1.8891 | Initial721 objects,136→137 conn, zero hidden creations,1952 transient creations/mount, final GUI delta−2 and conn delta0 both |

Popup dispatch median is higher and p95 lower; chart dispatch similarly. These are not native rendering or animation elapsed times.

## Feature-specific structural proof on exact V14

`tests/v14_feature_cost.py` uses same exact source, 6 lazy tabs with 24 switches on the only built page and isolates optional features. `V14_FEATURE_COST_RESULTS.txt` is the raw output. Counts include all root descendants and active tracked connections, not process memory.

| Option | Live descendants | Connections | Delta over plain |
|---|---:|---:|---:|
| Plain | 374 | 308 | — |
| Keybind-only (24 bound switches, one shared router) | 543 | 793 | +169 / +485 |
| Popout affordances-only (six opt-in tabs) | 434 | 356 | +60 / +48 |
| Combined | 603 | 841 | +229 / +533 |

- 60 capture/cancel cycles in each bound mode: +0 created/live/connection count; 120 actual text-color writes in the fixture. One shared router, no per-widget global listener. Keybind labels, clear controls, local interaction and scoped state account for the extra objects and local connections.
- 40 genuine palette updates, each mode: +0 created/live/connection count. 100 exact repeated palette patches: zero created/live/connection/writes. Actual color writes for 40 updates are 1200 plain or bound-only, 1920 with popout affordances. Existing chart-gradient semantic and explicit literal ownership is tested separately; no redraw/remount.
- First explicit popout of a separate 24-button cold tab: +181 live objects and +276 connections while open; original source remains unbuilt. 20 repeated calls reuse same window, zero extra creation/connection count; closing returns both live and connection deltas to zero. A floating independent view necessarily has its own UI tree; idle tabs have no detached content mounted.
- All feature runs destroy their host UI and return zero descendants. These are bounded workload proofs, not guarantees for arbitrary application callbacks or every possible leak.

## Reproduce

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/v14_feature_cost.py
python3 tests/paired_bench.py --native-place
```

`Ethereal_V14_Paired_Benchmark.rbxlx` contains the exact V13/V14 modules and same reduced-motion calls with 12 measured pairs/workload plus three excluded warmups. XML source roundtrip PASS. Actual native results need Studio execution; QA programmatic geometry and actual-signal mock tests are separate from performance evidence.

## Scoped native startup fixture

Exact scoped native Studio QA passed 137/137 factories with zero extended failures and runtime issues. Native checks verified detached source/child single builds, zero unrelated builds, independent showcase MB3/F8 and preview state, zero retained object/connection delta and focus restoration; semantic chart-gradient update (142 actual property writes, zero created instances), no-op/reset; full-height selected stripe left offset 0, height 28 and width 2. Ten-round native startup fixture: eager median 37.3607 ms / 726 objects, lazy median 9.4439 ms / 231 objects, content median 9.617 ms / 246 objects. This is scoped engine/programmatic evidence, not physical input, screenshot parity, FPS, or a universal timing claim.

Raw benchmark logs and generated places are excluded from this source-only archive; the portable scripts reproduce the workloads.

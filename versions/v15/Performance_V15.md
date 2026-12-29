# V15 exact-source paired performance and optional motion/profile costs

V14 baseline embedded in `Ethereal_Showcase_V14.rbxlx`: 456,328 bytes, SHA256 `2810aa71f6f3dc2fe8539b9c0b80c4fb0faadd9c84648d3d73a3a85e8306519b`. V15: 482,024 bytes (+5.63%), SHA256 `0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453`.

Same-host paired structural Luau mock: 60 measured pairs each of five startup workloads, 20 pairs each of two interactions (680 total mounts), 42 excluded warmup mounts, alternating order, strict Inter and cleanup PASS. Both `ReducedMotion=true`: actual user-selected motion durations, rendering, FPS, GPU and physical input timing are not measured. Raw `V15_PAIRED_HEADLESS_RESULTS.txt`. Cloud load and timing variance are material; no universal speed claim.

| Workload | Metric | V14 p50/p95 ms | V15 p50/p95 ms | Initial descendants (both) | Tracked connections (both) |
|---|---|---:|---:|---:|---:|
| 6×24 buttons, lazy | build | 4.0270/10.0120 | 4.3740/8.6514 | 230 | 307 |
| Dashboard lazy | ready | 15.7569/49.3285 | 18.1771/55.2594 | 674 | 270 |
| 120 tab registration | build | 13.4290/39.5146 | 13.5749/50.4187 | 708 | 556 |
| 6×24 buttons eager | build | 18.6730/36.5430 | 17.2078/42.2265 | 725 | 1387 |
| Dashboard eager | ready | 18.3681/45.1986 | 15.6337/43.2719 | 916 | 692 |

All five matched workloads have identical initial GUI and tracked connection counts. Median timing improves in the two eager fixtures, slower in others; tails mixed. This does not prove fastest possible or native runtime speed.

## Lazy versus eager within V15

- Buttons: 230 vs725 descendants (68.3% fewer),307 vs1387 connections (77.9% fewer); median build 4.3740 vs17.2078 ms (74.6% lower). Fully visited 725/1387.
- Dashboard: 674 vs916 (26.4% fewer),270 vs692 connections (61.0% fewer). Median ready 18.1771 vs15.6337ms (16.3% higher in this run); lazy mode saves exact initial structural resources but cannot promise every run is faster. Hidden chart rendering deferred in both.

## Repeated interactions, identical fixture

| Fixture | V14 p50/p95 ms | V15 p50/p95 ms | Structural evidence |
|---|---:|---:|---|
| 12 popup/search/MultiSelect cycles per mount, 240 cycles/revision | 249.7255/564.6087 | 270.4606/528.1488 | 130 initial objects,105 connections,216 popup peak,5436 transient creations per mount, zero retained GUI/conn both |
| Eight hidden chart updates and tab switches, 160 cycles/revision | 0.5220/2.1789 | 0.5241/1.0981 | 721 initial objects/137 connections, zero hidden allocations,1952 transient creations, final GUI delta−2 and conn delta0 both |

Synchronous dispatch only; animations excluded as stated.

## V15-specific feature costs

Exact-source separate structural fixture `tests/v15_feature_cost.py`, raw `V15_FEATURE_COST_RESULTS.txt`:

- Adding caller role/action metadata (three actions in two groups and separator) while profile closed: +0 created GUI, +0 live descendants, +0 tracked connections, +0 binding writes.
- One actual lazy Profile menu open: +102 temporary objects, +44 scoped tracked connections. 30 open/close cycles: 3060 cumulative transient creations /1920 intentional theme writes, but **0 retained GUI or connections**. Observed open+close p50 2.6411ms/p95 4.9476ms (30 structural cycles; not physical input time).
- 100 real motion configuration changes: +0 created/live/connection/writes, total 1.3008ms. 100 identical patches: +0 all counters, total 1.3552ms. Explicit reduced-motion fixture warms launcher, then performs 240 visibility/minimize/maximize actions: +0 all counters. This tests resource behavior when reduced motion is requested, not native animation throughput.
- Full non-reduced Motion suite tests 18 action/style combinations with mock tween lifecycle, and native QA samples actual translated position, outline motion, input shields, exact settle/interruption and cleanup. User-configured durations are intentional and excluded from startup benchmark.
- Shortcut fallback and action counters are scoped; main QA tests configuration and programmatic menu calls without falsely counting hardware delivery. Separate `Ethereal_V15_ShortcutProbe.rbxlx` is for explicit physical Ctrl+K/F4 retest only; it reads aggregate counters for 60 seconds and does not inspect raw keys. Native actual shortcut delivery is not proven by this performance report.

## Reproduce

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/v15_feature_cost.py
python3 tests/paired_bench.py --native-place
python3 build_shortcut_probe.py
```

`Ethereal_V15_Paired_Benchmark.rbxlx` exact V14/V15 source XML roundtrip passed, 12 measured pairs/workload plus 3 warmup pairs, reduced-motion calls. Native place generation is not execution. No native GPU, process memory or universal no-leak claim; all resource statements apply to tested fixtures.

## Separate native startup fixture

Exact scoped native Studio QA passed 137/137 factories with all extended assertions passing and zero runtime issues. Production module SHA-256 0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453, 482,024 bytes. Ten-round native startup fixture: eager median/p95 38.1154/45.2262 ms (726 objects), lazy 9.6281/10.4205 ms (231 objects), and content 9.9338/12.2119 ms (246 objects). Lazy median is 74.74% lower and initial objects 68.18% fewer than eager on this same fixture. Equal-work V14/V15 structural benchmark: 680 measured mounts, identical startup descendants and connections across all five fixtures, mixed timing results. No universal speed, FPS or rendering claim.

Raw logs and generated place files are omitted from the source-only release archive; portable test scripts reproduce the workloads.

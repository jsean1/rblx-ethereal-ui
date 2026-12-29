# V11 performance: exact-source paired comparison

**Measured source:** V10 exact embedded `Ethereal_Showcase_V10.rbxlx` module, 365,741 bytes SHA256 `770565bdb9b59b531abe7c74fe9eb9be24a73adcac6b5220e517982b8df5bb86`; V11 module 384,328 bytes (+5.08%), SHA256 `629789e74cc80fb375de8e27dad00f280e2336eb9830a76bb6da2ce06eb6e8ef`.

Equal-work paired headless structural Luau mock: 60 measured pairs each of five startup workloads (600 mounts), 20 pairs each of two interaction workloads (80 mounts); 42 additional warmup mounts; 680 total measured mounts. Alternating version order. Strict Inter font-role probe and cleanup checks passed. Raw results: `V11_PAIRED_HEADLESS_RESULTS.txt`. These are not real Roblox rendering, GPU, device FPS, or process memory measurements.

## Same-work startup

Milliseconds, observed p50/p95. Counts are native-mock GUI descendants and library-tracked live connections.

| Workload | Metric | V10 p50 / p95 | V11 p50 / p95 | Descendants V10→V11 | Connections V10→V11 |
|---|---|---:|---:|---:|---:|
| Six tabs × 24 buttons, lazy | build | 6.9143 / 14.0941 | 6.9479 / 13.9114 | 230→230 | 321→303 |
| Mixed dashboard, lazy | ready | 13.1272 / 34.8067 | 13.7002 / 41.7249 | 674→674 | 285→267 |
| 120 tab registration | build | 8.0594 / 30.3030 | 7.7251 / 24.9753 | 708→708 | 912→552 |
| Six tabs, buttons, eager | build | 35.0562 / 90.0739 | 29.7291 / 70.3246 | 725→725 | 1401→1383 |
| Mixed dashboard, eager | ready | 27.2562 / 40.8246 | 27.2543 / 47.9965 | 913→913 | 707→689 |

The sidebar no longer registers hover painting. The 120-tab workload removes **360 tracked connections (39.5%)**, exactly three per tab, with no extra GUI descendants. Build p50 decreases 4.1%, p95 17.6% in this run. Six-tab workloads similarly remove 18 idle listeners, with identical instance counts. Button eager build median is 15.2% lower; lazy button median is almost unchanged, lazy dashboard ready median 4.4% higher, eager dashboard ready median effectively unchanged. Results are mixed, not proof of a universal V11 speedup. Sidebar animation is on interaction only; its reusable ghost is outside the startup workload.

## Lazy vs eager within V11

- Button fixture: 230 instead of 725 initial descendants (**68.3% fewer**), and 303 instead of 1383 connections (**78.1% fewer**). Build p50 6.9479 vs 29.7291 ms (**76.6% lower**). First unopened page cost is deferred; fully visited 725 descendants / 1383 connections.
- Mixed dashboard: 674 vs 913 descendants (**26.2% fewer**), 267 vs 689 connections (**61.2% fewer**); ready p50 13.7002 vs 27.2543 ms (**49.7% lower**). Fully visited 1047 descendants/689 connections. Hidden chart draws remain deferred even with eager builders, so startup and fully visited workloads differ.

## Repeated interactions

| Fixture | V10 p50 / p95 ms | V11 p50 / p95 ms | Structural observations |
|---|---:|---:|---|
| 12 popup/search/MultiSelect cycles per mount, 240 cycles/version | 109.9911 / 476.2732 | 118.1115 / 352.0843 | 130 initial descendants both; tracked connections 107→101; peak overlay216 both; 5436 transient creations per 12 cycles each; zero retained objects and tracked connections |
| Eight hidden chart dataset updates/visible switches, 160 cycles/version | 0.3744 / 0.6076 | 0.3223 / 0.7624 | Initial721 descendants both; tracked connections141→135; zero hidden allocations both; 1952 transient creations per eight switches both; final descendant delta −2 and active connection delta zero both |

Popup median is higher but p95 lower, chart synchronous dispatch median lower but p95 higher. Chart dispatch excludes settle and rendering. Tested cleanup counts show no retained UI/listener growth in these fixtures, not proof of absence of all possible memory leaks.

## Targeted V11 chart fidelity cost and pointer efficiency

Separate chart-owner structural benchmark `tests/bench_chart_v11.py` and `Charts.md`: seven paired runs per fixture, identical 410×180 plot dimensions, 10,000 pointer moves per run (70,000 per chart/revision). These are separate component-only timings, not full-window or actual rendering.

| Chart | GUI creations V10→V11 | Mount ms V10→V11 | Pointer μs/update V10→V11 |
|---|---:|---:|---:|
| Donut | 114→175 | 1.005→1.874 | 13.4→3.5 |
| Radial | 226→249 | 1.280→2.337 | 21.5→3.1 |
| Radar | 29→111 | 0.239→0.509 | 5.4→4.9 |
| Heatmap | 21→35 | 0.147→0.309 | 7.3→2.8 |

All four chart fixtures create zero additional GUI instances across 70,000 moves per version. Added legend/labels/grid/scale and native fill geometry pay extra initial construction costs; pointer dispatch is faster in the measured component fixtures. Do not conflate these with GPU throughput. Existing continuous Revenue Growth behavior and candlestick chart preserved by structural geometry/selection regression.

## Reproduction

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

`Ethereal_V11_Paired_Benchmark.rbxlx` contains both exact source modules and identical native paired workload (12 measured pairs per workload, three warmup pairs excluded), source XML roundtrip passed. The place was generated, not executed in Roblox Studio by this benchmark. Native QA is separately tracked and verifies geometry and public API/animation behavior, not performance/render throughput. No fastest-possible, universal speed or memory reduction statement is warranted.


**Source-only archive note:** referenced raw session logs and generated place files are excluded; summarized results, source digests and reproducible scripts are retained.

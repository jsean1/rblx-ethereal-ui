# V12 performance: exact-source paired comparison

**Measured versions:** V11 module extracted from `Ethereal_Showcase_V11.rbxlx`, 384,328 bytes SHA256 `629789e74cc80fb375de8e27dad00f280e2336eb9830a76bb6da2ce06eb6e8ef`; V12 403,195 bytes (+4.91%), SHA256 `56b3f92e79eb6b64a4c4cddb3ee4bd298b1c1f69b759d82b6e3996819cd84688`.

Matched same-host structural Luau mock: 60 measured pairs each of five startup workloads (600 mounts), 20 pairs each of two interaction workloads (80 mounts), plus 42 warmup mounts. Alternate order, strict Inter font probe and cleanup checks passed. Raw results `V12_PAIRED_HEADLESS_RESULTS.txt`. **Both versions explicitly use `ReducedMotion=true`** for same-work construction and interaction timing. This excludes the deliberate V12 .30-second opening/.24-second closing slide and its temporary input shield; it measures construction/settle, not animated time to visible readiness, actual Roblox render performance, FPS, process memory or GPU cost. Default-motion QA is separate.

## Matched startup measurements

Milliseconds, observed p50/p95; structural counts are GUI descendants and active library-tracked connections.

| Workload | Metric | V11 p50 / p95 | V12 p50 / p95 | Descendants V11→V12 | Connections V11→V12 |
|---|---|---:|---:|---:|---:|
| Six tabs × 24 buttons, lazy | build | 6.0388 / 14.5569 | 4.8808 / 12.7847 | 230→230 | 303→304 |
| Mixed dashboard, lazy | ready | 14.0465 / 42.6858 | 13.1976 / 31.0390 | 674→674 | 267→268 |
| 120 tab registration | build | 10.6491 / 25.9622 | 11.8706 / 24.1999 | 708→708 | 552→553 |
| Six tabs, buttons, eager | build | 23.7636 / 56.3594 | 20.3811 / 41.0561 | 725→725 | 1383→1384 |
| Mixed dashboard, eager | ready | 23.6363 / 47.8325 | 24.4579 / 54.9504 | 913→916 | 689→690 |

Four of five initial instance counts unchanged. Each workload adds one tracked connection (visibility-motion lifecycle support); eager dashboard adds three chart geometry nodes. Button lazy build median 19.2% lower, lazy dashboard ready median 6.0% lower, eager button median 14.2% lower; 120 registration median 11.5% higher and eager dashboard ready median 3.5% higher. Medians and p95 are mixed across measurements, so no universal speed or statistically significant timing claim.

## Lazy vs eager within V12

- Buttons: 230 vs 725 initial descendants (**68.3% fewer**), 304 vs 1384 connections (**78.0% fewer**); build p50 4.8808 vs 20.3811 ms (**76.1% lower**). Unopened page construction is deferred; fully visited 725 descendants / 1384 connections.
- Dashboard: 674 vs 916 descendants (**26.4% fewer**), 268 vs 690 connections (**61.2% fewer**); ready p50 13.1976 vs 24.4579 ms (**46.0% lower**). Fully visited 1051 descendants/690 connections. Hidden chart draws remain deferred in both strategies, so eager startup is not fully visited workload.

## Repeated interactions

| Fixture | V11 p50 / p95 ms | V12 p50 / p95 ms | Structural evidence |
|---|---:|---:|---|
| 12 popup/search/MultiSelect cycles per mount, 240 cycles/version | 135.9695 / 322.7167 | 173.4453 / 230.3826 | Initial130 descendants both, tracked101→102; peak overlay216 both; 5436 transient creations/12 cycles both; zero retained GUI descendants/tracked connections |
| Eight hidden chart updates/visible switches per mount, 160 cycles/version | 0.5437 / 1.4601 | 0.4602 / 1.2377 | Initial721 descendants both, tracked135→136; zero hidden allocations both; 1952 transient creations/eight switches both; final descendant delta −2 and active connection delta zero both |

Popup median is 27.6% higher while p95 is lower; chart synchronous dispatch median and p95 lower, but dispatch excludes settle and display. Stable structural counters prove retained-state behavior in these tested cycles, not absence of every possible leak or reduced process memory.

## V12 chart-specific fidelity and pointer benchmark

Separate component-owner paired structural chart test `tests/bench_chart_v12.py` (also documented in `Charts.md`): same 410×180 plot, dataset and pointer sequence; seven runs ×10,000 moves per chart and version (70,000 per fixture/revision). Final component-only cloud mock results:

| Chart | GUI creations V11→V12 | Mount ms V11→V12 | Pointer μs/update V11→V12 |
|---|---:|---:|---:|
| Bar | 39→40 | 0.391→0.297 | 7.1→3.8 |
| Depth | 32→42 | 0.210→0.271 | 5.8→2.5 |
| Gauge | 104→107 | 0.816→0.803 | 15.3→2.2 |
| Funnel | 47→24 | 0.216→0.212 | 4.3→3.4 |

All four charts add zero GUI instances over 70,000 pointer movements per revision. Grouped columns/real market depth/header status add initial geometry; funnel progress-card design uses fewer objects. The component-only mock timings are not native rendering or real FPS, nor proof of fastest possible implementation. V10 continuous Revenue and V11 polar/heatmap/candlestick remain subject to earlier tests.

## Reproduction and motion semantics

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

`Ethereal_V12_Paired_Benchmark.rbxlx` contains both exact module sources and same reduced-motion paired workload (12 measured pairs per workload, three warmup pairs excluded); XML source roundtrip passed. Native place generation is not actual native execution. The V12 review-only demo marker waits .5s so it appears after the default window opening; that delay is readiness evidence rather than benchmark timing. Actual-motion native QA samples the window's size-stable translation, dismissal shield and exact settled geometry, not a fade or accelerated construction; no per-frame layout redraw is intended. Actual native results are tracked separately.


**Source-only archive note:** referenced raw session logs and generated place files are excluded; summarized results, exact source digests and reproducible scripts are retained.

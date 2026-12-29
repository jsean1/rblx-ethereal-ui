# V10 performance: exact-source paired comparison

**Measured source:** V9 exact embedded `Ethereal_Showcase_V9.rbxlx` module, 318,639 bytes SHA256 `4e3e9e5abfdef95573c3e2952cb12f16206f00eb898e45c9f548c57e65fcacac`; V10 module 365,741 bytes (+14.78%), SHA256 `770565bdb9b59b531abe7c74fe9eb9be24a73adcac6b5220e517982b8df5bb86`.

Equal-work paired headless Luau mock run: 60 pairs each of five startup workloads (600 measured mounts), 20 pairs each of two interaction workloads (80 measured mounts), plus 42 warmups. Alternating version order; strict Inter role and cleanup checks passed. Raw output in `V10_PAIRED_HEADLESS_RESULTS.txt`. This is not Studio wall-clock first paint, GPU/frame rate, actual device memory, or a statistical guarantee.

## Startup (milliseconds and structural counts)

| Workload | Metric | V9 p50 / p95 | V10 p50 / p95 | Descendants V9→V10 | Connections V9→V10 |
|---|---|---:|---:|---:|---:|
| Six tabs, 24 buttons each, lazy | build | 8.3862 / 28.8851 | 7.5903 / 24.9629 | 230→230 | 318→321 |
| Mixed dashboard, lazy | ready | 13.0789 / 40.3832 | 15.2774 / 45.3306 | 632→674 | 273→285 |
| 120 tab registration | build | 8.5901 / 43.1546 | 9.3367 / 43.6582 | 708→708 | 909→912 |
| Six tabs, buttons, eager | build | 28.0887 / 53.5083 | 34.8027 / 80.1999 | 725→725 | 1398→1401 |
| Mixed dashboard, eager | ready | 20.7838 / 38.4342 | 19.2064 / 40.0937 | 871→913 | 684→707 |

The initial V10 preoptimization run measured 120-tab registration 31.6497 ms compared with its same-run V9 11.0482 ms (+186.5%). Source inspection identified repeated closed-palette index rebuilds. V10 now defers dirty index rebuilding until needed; the final same-run comparison is 9.3367 vs 8.5901 ms (+8.7%) with nearly equal p95 values. The absolute V10 median fell 70.5% across separate runs, but differing host load makes the reduction in matched relative overhead the stronger evidence. Original source/results/benchmark retained as `Performance_V10_Preoptimization.md`, `V10_PREOPT_PAIRED_HEADLESS_RESULTS.txt`, and `Ethereal_V10_Preopt_Paired_Benchmark.rbxlx`.

V10 adds actual functional infrastructure. Matched startup timings are mixed (lazy buttons and eager dashboard median improve, lazy dashboard and eager buttons median increase). Some structural counts grow, especially chart/dashboard, but button and tab-registration instance counts are unchanged after removing the extra right drag strip. Do not claim universal speed or memory improvement.

## Lazy vs eager within V10

- Button fixture: 230 vs 725 startup descendants, **68.3% fewer**; 321 vs 1401 tracked connections, **77.1% fewer**. Build median 7.5903 vs 34.8027 ms (**78.2% lower**), first unopened tab cost is deferred. After visiting all tabs, 725 descendants and 1401 connections.
- Dashboard fixture: 674 vs 913 descendants (**26.2% fewer**); 285 vs 707 connections (**59.7% fewer**). Ready medians 15.2774 lazy versus 19.2064 eager (**20.5% lower**). Fully visited 1047 descendants/707 connections; hidden charts defer drawing even when page builders are eager, so eager startup and fully visited are different quantities.

## Repeated interactions

| Workload | V9 p50 / p95 ms | V10 p50 / p95 ms | Structural evidence |
|---|---:|---:|---|
| 12 popup/search/multiselect cycles per mount, 240 cycles/version | 150.7243 / 272.1127 | 134.4569 / 340.3917 | Initial 130→130 descendants and 101→107 connections; peak overlay 216 in both; 5436 transient creations / 12 cycles each; zero retained GUI descendants and tracked connections |
| Eight chart hidden update/visible switch cycles per mount, 160 cycles/version | 0.2786 / 1.3622 | 0.4567 / 1.0358 | Initial 667→721 descendants & 134→141 connections; zero hidden allocations both; total transient allocations 1819→1952 (+7.3%) per eight cycles; final descendant delta −2 and active connection delta zero both |

The V10 popup median is lower but p95 higher; chart synchronous dispatch median is higher but p95 lower. Chart dispatch timer excludes settle/render. Stable structural metrics show no retained GUI/listener growth on the tested cycles, but do not prove absence of every possible live-game memory leak.

## Continuous chart hover and function search

Separate V10 chart-specific structural tests (`Charts.md`, `tests/chart_geometry_body.luau`) exercise 101 analytic interpolation samples, exact source values, two-series estimated readouts, stable pointer widgets, input dispatch, hidden-state and cleanup. The fixed 14×2-series 600×220 plot benchmark runs five times ×10,000 pointer moves for each hover mode. Both modes allocate zero GUI instances over 50,000 moves each. Recorded standalone continuous p50 0.0142–0.0502 ms/move, nearest p50 0.0067–0.0420 ms/move across runs under different cloud load; final repeat 0.0142/0.0067. Continuous does more work by evaluating/formatting two interpolated values. These are structural chart timings, not GPU or visual FPS measurements. Function search group collapse/expand tests verify unchanged row identity, no GUI/listener allocation and query auto-reveal without losing stored state. Registration metadata remains lazy with respect to hidden tab builders.

## Reproduce

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

`Ethereal_V10_Paired_Benchmark.rbxlx` contains both exact module sources and identical workload with 12 measured native pairs per workload, three warmup pairs excluded. XML source roundtrip passed. Generation is not execution; no measured native times claimed here. V10 native geometry/functional QA is separate from the comparison. All version-level metrics above are scoped to the exact hashes shown; do not reuse them for later edited builds.


**Source-only archive note:** raw session-output text, screenshots and generated place binaries named in this historical report are not checked into this repository. The summary metrics, exact source digests and reproducible scripts are included.

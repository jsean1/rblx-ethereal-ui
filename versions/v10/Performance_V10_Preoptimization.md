# V10 performance: exact-source paired comparison

**Measured source:** V9 exact embedded `Ethereal_Showcase_V9.rbxlx` module, 318,639 bytes SHA256 `4e3e9e5abfdef95573c3e2952cb12f16206f00eb898e45c9f548c57e65fcacac`; V10 module 364,991 bytes (+14.55%), SHA256 `d3b591f1c5fef3346b16b1f489453e4631b1c46c6ac7c238e8d5387656108f21`.

Equal-work paired headless Luau mock run: 60 pairs each of five startup workloads (600 measured mounts), 20 pairs each of two interaction workloads (80 measured mounts), plus 42 warmups. Alternating version order; strict Inter role and cleanup checks passed. Raw output in `V10_PAIRED_HEADLESS_RESULTS.txt`. This is not Studio wall-clock first paint, GPU/frame rate, actual device memory, or a statistical guarantee.

## Startup (milliseconds and structural counts)

| Workload | Metric | V9 p50 / p95 | V10 p50 / p95 | Descendants V9→V10 | Connections V9→V10 |
|---|---|---:|---:|---:|---:|
| Six tabs, 24 buttons each, lazy | build | 6.2819 / 15.7840 | 7.0858 / 22.2467 | 230→231 | 318→322 |
| Mixed dashboard, lazy | ready | 12.7254 / 28.8238 | 16.8240 / 33.4295 | 632→675 | 273→286 |
| 120 tab registration | build | 11.0482 / 23.0379 | 31.6497 / 68.6815 | 708→709 | 909→913 |
| Six tabs, buttons, eager | build | 27.9162 / 69.4324 | 30.1750 / 97.9967 | 725→726 | 1398→1402 |
| Mixed dashboard, eager | ready | 13.6690 / 52.7545 | 14.3712 / 51.3613 | 871→914 | 684→708 |

V10 adds search indexing, native hover/cursor handling, pager art/press feedback, default mark, and feature infrastructure. Its matched startup medians in this run are higher. The 120-tab registration increase (+186.5%) is a material optimization opportunity: source inspection shows AddTab calls Search:SetOptions and rebuilds the command index on every closed-palette insertion; a lazy dirty-index strategy could avoid repeated work while preserving search correctness. Do not claim V10 universally faster than V9. A single host run also does not establish a statistically significant regression for every small difference.

## Lazy vs eager within V10

- Button fixture: 231 vs 726 startup descendants, **68.2% fewer**; 322 vs 1402 tracked connections, **77.0% fewer**. Build median 7.0858 vs 30.1750 ms (**76.5% lower**), first unopened tab cost is deferred. After visiting all tabs, 726 descendants and 1402 connections.
- Dashboard fixture: 675 vs 914 startup descendants (**26.1% fewer**); 286 vs 708 connections (**59.6% fewer**). Ready medians 16.8240 lazy versus 14.3712 eager in this noisy run, so no measured lazy dashboard timing advantage in this run. Fully visited 1048 descendants/708 connections; hidden charts defer drawing even when page builders are eager, so eager startup and fully visited are different quantities.

## Repeated interactions

| Workload | V9 p50 / p95 ms | V10 p50 / p95 ms | Structural evidence |
|---|---:|---:|---|
| 12 popup/search/multiselect cycles per mount, 240 cycles/version | 114.0800 / 335.9062 | 143.9483 / 316.5967 | Initial 130→131 descendants and 101→108 connections; peak overlay 216 in both; 5436 transient creations / 12 cycles each; zero retained GUI descendants and tracked connections |
| Eight chart hidden update/visible switch cycles per mount, 160 cycles/version | 0.3821 / 1.1659 | 0.4921 / 2.3282 | Initial 667→722 descendants & 134→142 connections; zero hidden allocations both; total transient allocations 1819→1952 (+7.3%) per eight cycles; final descendant delta −2 and active connection delta zero both |

The V10 popup median is higher but p95 lower; chart synchronous dispatch is higher. Chart dispatch timer excludes settle/render. Stable structural metrics show no retained GUI/listener growth on the tested cycles, but do not prove absence of every possible live-game memory leak.

## Continuous chart hover and function search

Separate V10 chart-specific structural tests (`Charts.md`, `tests/chart_geometry_body.luau`) exercise 101 analytic interpolation samples, exact source values, two-series estimated readouts, stable pointer widgets, input dispatch, hidden-state and cleanup. The fixed 14×2-series 600×220 plot benchmark runs five times ×10,000 pointer moves for each hover mode. Both modes allocate zero GUI instances over 50,000 moves each. Recorded standalone continuous p50 0.0142–0.0502 ms/move, nearest p50 0.0067–0.0420 ms/move across runs under different cloud load; final repeat 0.0142/0.0067. Continuous does more work by evaluating/formatting two interpolated values. These are structural chart timings, not GPU or visual FPS measurements. Function search group collapse/expand tests verify unchanged row identity, no GUI/listener allocation and query auto-reveal without losing stored state. Registration metadata remains lazy with respect to hidden tab builders.

## Reproduce

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

`Ethereal_V10_Paired_Benchmark.rbxlx` contains both exact module sources and identical workload with 12 measured native pairs per workload, three warmup pairs excluded. XML source roundtrip passed. Generation is not execution; no measured native times claimed here. V10 native geometry/functional QA is separate from the comparison. All version-level metrics above are scoped to the exact hashes shown; do not reuse them for later edited builds.


**Source-only archive note:** raw session-output text, screenshots and generated place binaries named in this historical report are not checked into this repository. The summary metrics, exact source digests and reproducible scripts are included.

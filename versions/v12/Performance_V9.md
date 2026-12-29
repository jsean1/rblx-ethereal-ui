# V9 performance: exact-source paired comparison

This report compares **V8 and V9 in the same run**, not earlier timing reports collected under different host conditions. It is headless Luau instrumentation (native Instance and signal mocks), not a Roblox rendering, GPU, process-memory or device FPS measurement. V9 is a targeted workflow artwork / functional showcase correction; the shared workloads below deliberately hold their UI construction and inputs fixed across versions. They do not quantify the extra V9 demonstration widgets or all new art paths.

- V8 module extracted from exact `Ethereal_Showcase_V8.rbxlx`: 315,903 bytes, SHA256 `5e19210c021c91ec80a3801a7aac9252ca98d127c3532268161d60f527e4a91c`.
- V9 integrated `EtherealUI.luau`: 318,639 bytes (+0.87% source bytes), SHA256 `4e3e9e5abfdef95573c3e2952cb12f16206f00eb898e45c9f548c57e65fcacac`.
- 60 measured pairs per each of five startup workloads (600 mounts total), 20 pairs per each of two interaction workloads (80 mounts), 42 warmup mounts: 680 measured mounts total. Order alternates V8/V9. Strict Inter FontWeight/asset test and zero-descendant cleanup checks passed. Reproducible raw output: `V9_PAIRED_HEADLESS_RESULTS.txt`.

## Equal-work startup measurements

Milliseconds. p50 = observed median; p95 = observed nearest-rank 95th percentile. Build is synchronous construction; ready includes scheduled settle/draw. No claim of statistically significant timing change or universally fastest possible UI.

| Workload | Metric | V8 p50 / p95 | V9 p50 / p95 | Startup descendants (both) | Tracked connections (both) |
|---|---|---:|---:|---:|---:|
| 6 tabs × 24 buttons, lazy | build | 6.3179 / 13.9525 | 5.9841 / 14.4923 | 230 | 318 |
| Mixed dashboard, lazy | ready | 10.4741 / 25.6049 | 10.6429 / 22.0202 | 632 | 273 |
| 120 tab registration | build | 11.9555 / 28.1533 | 13.5729 / 25.6531 | 708 | 909 |
| 6 tabs × 24 buttons, eager | build | 21.2731 / 46.9034 | 22.1458 / 43.9478 | 725 | 1398 |
| Mixed dashboard, eager | ready | 16.5089 / 32.2191 | 16.9503 / 43.4823 | 871 | 684 |

All five comparable startup workloads have identical instance and tracked connection counts across V8/V9; the targeted update adds no persistent overhead to these fixtures. Timings are mixed: lazy buttons median improves 5.3%, lazy dashboard median is 1.6% slower, 120 registration median 13.5% slower, eager buttons median 4.1% slower, eager dashboard ready median 2.7% slower. Several p95 values improved while others worsened. These are observations, not proof of a V9 speedup over V8. Source text size is not memory usage. Once all lazy pages are visited, buttons reach 725 descendants / 1398 connections and dashboard reaches 1003 descendants / 684 connections in both versions.

## Lazy vs eager within V9

- Buttons: 230 versus 725 startup descendants, **68.3% fewer**; 318 versus 1398 connections, **77.3% fewer**. Synchronous build p50 5.9841 ms versus 22.1458 ms, **73.0% lower**. Cost of deferring other pages is paid on first visit, not eliminated.
- Mixed dashboard: 632 versus 871 descendants (**27.4% fewer**), 273 versus 684 tracked connections (**60.1% fewer**); ready p50 10.6429 versus 16.9503 ms (**37.2% lower**). Hidden chart drawing remains deferred even when page builders are eager, so the fully visited instance count differs from eager startup. This is not a comparison of identical visible first-paint work.

## Repeated interactions

| Workload | V8 p50 / p95 (ms) | V9 p50 / p95 (ms) | Identical object and connection evidence |
|---|---:|---:|---|
| 12 MultiSelect/Select/CommandPalette open, query, toggle, close cycles per mount, 240 cycles/version | 136.3597 / 430.8025 | 156.9976 / 639.6387 | Initial 130 descendants / 101 tracked connections; peak overlay 216; 5436 transient allocations per 12 cycles; zero retained descendants or tracked connections every measured mount |
| Eight hidden chart timeframe updates and tab switches per mount, 160 cycles/version | 0.2849 / 1.6062 | 0.2955 / 0.5821 | Initial 667 descendants / 134 tracked connections; zero hidden allocations; 1819 total allocations per 8 cycles; final descendant delta −2, active tracked connections delta zero |

Popup median and p95 are higher in this run; chart dispatch median is slightly higher but p95 lower. The chart timer measures synchronous dispatch only, excludes settle/render; the popup timer includes synchronous query/build/disposal and scheduled settle in the mock. Stable structural counters give repeatable evidence of the retained-state behavior without implying process memory or GPU performance. Zero retained descendants/connections in the tested cycles does not prove absence of every possible leak in a live game.

## Reproducibility and native follow-up

From the V9 directory:

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

`Ethereal_V9_Paired_Benchmark.rbxlx` contains both exact module sources and the same paired workload (12 native pairs per workload, three warmup rounds excluded); XML roundtrip verified verbatim. Native place generation is not a native benchmark run. Until actual Roblox Studio outputs are available, do not report mock timings as Studio performance. Specific V9 workflow art containment, pin/follow behavior, and linked widget state are covered by separately built Studio QA and structural regressions, not by these unchanged matched performance fixtures.

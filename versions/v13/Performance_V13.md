# V13 exact-source paired performance and structural proof

V12 baseline: module embedded in `Ethereal_Showcase_V12.rbxlx`, 403,195 bytes, SHA256 `56b3f92e79eb6b64a4c4cddb3ee4bd298b1c1f69b759d82b6e3996819cd84688`. V13: 422,104 bytes (+4.69%), SHA256 `0d580577c4ada2d98b2456c83b0fe0f698d9d901fd2ac1d675cc2cdb74d8d703`.

Same-host paired Luau structural mock, 60 measured pairs ×5 startup workloads, 20 pairs ×2 interaction workloads (680 measured mounts), 42 excluded warmups, alternating version order. Both explicitly `ReducedMotion=true`; startup timing excludes deliberate .30s opening animation and .24s dismissal. Strict Inter probe and teardown pass. Raw output `V13_PAIRED_HEADLESS_RESULTS.txt`. These timings are synchronous structural code, not native rendering, GPU, FPS, physical input or process memory. Timing distribution varies with cloud load; do not interpret as universal speedup.

| Workload | Metric | V12 p50 / p95 ms | V13 p50 / p95 ms | Descendants (both) | Connections (both) |
|---|---|---:|---:|---:|---:|
| 6×24 buttons lazy | build | 9.2321 / 30.3404 | 10.3511 / 26.5349 | 230 | 304 |
| Dashboard lazy | ready | 12.7029 / 49.8734 | 14.0407 / 42.1849 | 674 | 268 |
| 120 tabs | build | 9.8414 / 63.5897 | 8.7751 / 77.0994 | 708 | 553 |
| 6×24 buttons eager | build | 34.7636 / 83.3518 | 38.5478 / 91.7108 | 725 | 1384 |
| Dashboard eager | ready | 36.2428 / 95.2136 | 30.4930 / 68.7159 | 916 | 690 |

All unchanged initial object and connection counts for equal workload. Median timing better in two and worse in three workloads; tails mixed. No universal speed claim.

## Lazy versus eager within V13

- Buttons: 230 vs725 descendants (68.3% fewer) and 304 vs1384 connections (78.0% fewer); median build 10.3511 vs38.5478ms (73.1% lower). Fully visited same 725/1384.
- Dashboard: 674 vs916 descendants (26.4% fewer) and 268 vs690 connections (61.2% fewer); median ready 14.0407 vs30.4930ms (54.0% lower). Lazy fully visited 1051 descendants/690 connections; hidden chart draws also deferred on eager.

## Repeated interactions, same workload

| Fixture | V12 p50 / p95 ms | V13 p50 / p95 ms | Structural counters |
|---|---:|---:|---|
| Popup/search/MultiSelect cycles, 12 per mount, 240 cycles/revision | 172.7446 / 314.7308 | 177.1572 / 365.5215 | Initial130 descendants/102 connections, peak overlay216, 5436 transient creations per mount, zero retained descendants/connections both |
| Hidden chart update/switch, 8 per mount, 160 cycles/revision | 0.4432 / 1.3270 | 0.6630 / 3.6885 | Initial721/136, zero hidden allocations, 1952 creations per mount, final descendants delta −2, connections delta0 both |

The common headless mock has no inset service; separate exact-source fixture below explicitly supplies it and verifies companion shade. Ordinary native paired fixture can exercise real GetInsetArea without the mock; generated place not yet executed.

## Feature-specific impact and cleanup

Separate `tests/v13_feature_cost.py` exact-source comparison with asymmetric inset fixture and persistent GuiService mock. Raw output `V13_FEATURE_COST_RESULTS.txt`.

| Fixture | V12 new objects / connections | V13 new objects / connections |
|---|---:|---:|
| True modal open (including companion) | 14 / 26 | 19 / 36 |
| Default six-digit OTP | 6 / 8 | 24 / 34 |
| Plain number input | 12 / 24 | 12 / 24 |
| Number input with currency selector + four presets | 12 / 24 (options ignored) | 22 / 42 |

The backdrop is one utility ScreenGui plus four frames, adding exactly five transient objects and ten open-only connections. Twenty open/close cycles create 280 vs380 total transient objects, but **zero retained descendants or tracked connections on both**. The richer OTP has six independent native boxes and clear/autoadvance state, adding 18 nodes/26 connections; currency and preset controls add ten nodes/18 connections only when requested. These are intended feature costs, not equal-output optimizations. All control teardown returned exact baseline. Native QA separately checks full rectangle complement, no double tint, no CoreGui modification and representative control behavior.

## Reproduce and inspect

```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/v13_feature_cost.py
python3 tests/paired_bench.py --native-place
```

`Ethereal_V13_Paired_Benchmark.rbxlx` stores both exact revisions and verified XML roundtrip, 12 measured pairs per workload plus three warmup pairs, same reduced-motion public calls. Native place generation is not execution; actual Studio QA results are separate.


**Source-only archive note:** referenced raw logs and generated place files are omitted; summarized results, source digests and reproducible scripts remain.

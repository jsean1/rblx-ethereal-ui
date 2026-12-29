# V7 paired performance evidence (exact V6 refined baseline)

The earlier V4/V5/V6 performance reports are retained as historical comparisons. This report compares the exact module embedded in the final V6 refined showcase against the final V7 module.

- V6 refined module SHA-256: 1081ddb37e959b5acd79c3bcf73d93a74110122cb10a9f790b6c779ea7731956
- V7 module SHA-256: 88a389c5a31873830966c7def8eb63adfaf8fb81ed2ae610fdfc4959497bbe8f
- 60 measured paired rounds per workload (600 measured mounts across five workloads), plus three warmup pairs per workload. V6/V7 order rotates by round.
- Common options: 6-tab button test with 24 buttons per tab; 6-tab dashboard with metrics, charts, table and controls; 120 lazy tab registrations; eager variants of the first two workloads. Startup assertion checks one built page in lazy mode or all page builders in eager mode; subsequent navigation exercises every page builder.
- Synchronous construction uses os.clock; ready includes the deferred-work queue. p50/p95 use nearest-rank quantiles. GUI descendants and active library-tracked connections are counted separately; all mounts are destroyed and checked for zero retained descendants.
- Strict FontWeight mock verifies explicit Inter SemiBold, Heavy and other legacy font roles. The headless structural mock is not actual Roblox text, layout, GPU presentation, physical input, or engine allocation.

## Equal-mode comparisons

| Workload / metric | V6 p50 ms | V7 p50 ms | V6 p95 ms | V7 p95 ms |
|---|---:|---:|---:|---:|
| Lazy buttons / build | 4.9860 | 4.2931 | 30.8095 | 13.8510 |
| Lazy dashboard / ready | 10.7454 | 11.0339 | 60.3980 | 46.6648 |
| 120 lazy tab registration / build | 12.5495 | 12.5560 | 29.0182 | 38.0988 |
| Eager buttons / build | 33.5348 | 28.0169 | 78.2682 | 71.1147 |
| Eager dashboard / ready | 25.8848 | 21.3491 | 60.9273 | 41.4109 |

| Workload | Startup descendants V6→V7 | Startup connections V6→V7 | After navigation descendants V6→V7 | After navigation connections V6→V7 |
|---|---:|---:|---:|---:|
| Lazy buttons | 217→230 | 289→289 | 712→725 | 1249→1249 |
| Lazy dashboard | 620→632 | 259→268 | 989→1003 | 611→643 |
| Lazy registration 120 | 695→708 | 903→903 | 709→722 | 919→919 |
| Eager buttons | 712→725 | 1249→1249 | 712→725 | 1249→1249 |
| Eager dashboard | 989→871 | 611→643 | 989→871 | 611→643 |

Lazy button median improved 13.9%; eager button median improved 16.5%; eager dashboard ready median improved 17.5%. Lazy dashboard median rose 2.7%, registration median was essentially unchanged and registration p95 regressed 31.3%. Instance and connection counts can increase for V7 because it adds UI features. In the eager dashboard, V7 defers hidden chart geometry even when page builders run eagerly: 989→871 descendants at first mount. This is a useful deferred-work reduction, not proof of lower cost to draw every chart simultaneously. Neither these results nor a reduced object count justify a blanket claim that V7 is fastest.

## V7 lazy versus eager first mount

This is intentionally a comparison of different startup workload sizes (first page versus all page builders), not a version-to-version identical-work comparison.

| Metric | V7 lazy | V7 eager | Lazy reduction |
|---|---:|---:|---:|
| Button startup descendants | 230 | 725 | 68.3% |
| Button median synchronous construction, ms | 4.2931 | 28.0169 | 84.7% |
| Dashboard startup descendants | 632 | 871 | 27.4% |
| Dashboard median ready, ms | 11.0339 | 21.3491 | 48.3% |

Lazy navigation incurs first-visit work: compare nextTab/rest quantiles in the raw file. V7 fully visited dashboard mounts 1003 descendants; eager startup only 871 because hidden chart drawing is deferred, so this comparison does not imply every inactive page is already drawn.

Full raw evidence: V7_PAIRED_HEADLESS_RESULTS.txt.

## Native paired benchmark

Ethereal_V7_Paired_Benchmark.rbxlx embeds both exact modules and the identical common workloads; XML source roundtrip PASS. Open only as an isolated Studio place and press Play to capture ETHEREAL_PAIR_SOURCE, ETHEREAL_PAIR and ETHEREAL_PAIR_COMPLETE. Native uses 12 measured pairs per workload with three warmups, alternating execution order. Native ready waits for three Heartbeats and PreRender and is not GPU presentation latency.

Reproduce:
```sh
python3 tests/paired_bench.py --rounds 60
python3 tests/paired_bench.py --native-place
```

Native paired timing remains pending. Native StudioQA separately tests rendered geometry and documented state APIs; successful mock benchmarks cannot certify visual pixel fidelity or physical pointer input.

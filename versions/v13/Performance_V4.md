# Ethereal V4 performance verification

## What is measured

The exact V3 FontFix module embedded in the delivered .rbxlx is compared with V4, with identical public API calls for three workloads.

- Buttons: 6 lazy tabs, 24 buttons each.
- Dashboard: common metric cards, line/area visualization, data table, gauge/treemap, switches, selection control and action buttons.
- Registration stress: 120 lazy tab registrations and navigation to the second and final tabs. This tests search registration without inflating the number of displayed pages.

For each workload both versions execute in one Luau process, rotating V3/V4 order each round. Three warmup pairs are excluded. 60 measured pairs per workload (360 measured mounts, 18 warmup mounts). p50/p95 are nearest-rank quantiles. Build and destroy times use os.clock; ready time includes the mock deferred drawing queue. Counts are ScreenGui descendants and library-tracked active connections; cleanup asserts zero retained mounts. The mock has strict FontWeight enumeration (Heavy supported, Black rejected) and verifies the Inter font mapping of four legacy Gotham roles. It does not simulate the actual engine's text, rendering, layout, graphics allocation, or physical pointer. Native benchmarking is preferable before concluding real gameplay performance.

Exact source hashes (UTF-8):
- V3 FontFix: e84fbf549fc3287915aaf8abb9846538dab211f46292ff03fbd703e2ed843fb8
- V4: 658ed73b48f57e1e56ba427a4679e9b282734a17e56d65ca8bda544bb40cea5c

## Headless measurements

| Workload/metric | V3 p50 ms | V4 p50 ms | V3 p95 ms | V4 p95 ms | Startup descendants / connections (both) |
|---|---:|---:|---:|---:|---:|
| Buttons, build | 6.5143 | 7.6334 | 23.9187 | 20.1625 | 200 / 399 |
| Dashboard, ready | 12.2083 | 12.2274 | 48.8343 | 27.9867 | 615 / 249 |
| Registration 120, build | 14.3168 | 12.9473 | 41.1976 | 25.2878 | 678 / 898 |

The 120-tab registration test reduces p50 by 9.6% and p95 by 38.6%, while preserving startup instance and connection counts. Dashboard's p50 is effectively unchanged and measured p95 is lower; simple button construction's p50 is worse and p95 improves. This evidence supports targeted optimization and improved measured tail latency, not a global claim that V4 is fastest. Full raw quantiles including subsequent mounts and destruction are in V4_PAIRED_HEADLESS_RESULTS.txt.

The charts showcase now intentionally mounts a single selected chart rather than all chart types at page entry. Its smaller first-open object count is a different workload (progressive disclosure), not an apples-to-apples engine-level speedup and should be reported separately. Chart drawing deduplication avoids repeated rebuilds at the same size; tab search registration avoids rebuilding the full options list for each append while closed.

## Native paired benchmark

Open Ethereal_V4_Paired_Benchmark.rbxlx as an isolated Studio place and press Play. It embeds both exact modules and the identical common workloads. 12 measured pairs per workload plus 3 warmup pairs. It prints ETHEREAL_PAIR_SOURCE, ETHEREAL_PAIR and ETHEREAL_PAIR_COMPLETE. Native ready waits for three Heartbeats and PreRender, so it includes waiting for the frame rather than isolating pure CPU construction. Use build time for synchronous construction and ready only as an approximation of settled UI. Neither reports GPU presentation latency.

Regenerate/re-run on the same machine, same viewport, same Studio build, no unrelated GUI mounts:

```sh
python3 tests/paired_bench.py --rounds 60
python3 tests/paired_bench.py --native-place
```

The paired place XML and exact module source roundtrip were validated. The native benchmark itself is pending; never label the headless duration or tests as observed Studio results.

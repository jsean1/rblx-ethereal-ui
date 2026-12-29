# V5 performance evidence (compared with V3 FontFix)

The V4 report is retained separately as historical evidence. V5 is tested against the exact delivered V3 FontFix source extracted from the original Roblox place, with identical public API benchmark workloads.

- V3 FontFix SHA-256: e84fbf549fc3287915aaf8abb9846538dab211f46292ff03fbd703e2ed843fb8
- V5 SHA-256: 5597bb049ec8f6a985063c9a5e5db0cf17fd56a1efb5d1877c9690edb6aa6d03
- 60 measured paired rounds per workload (360 measured mounts overall), plus 3 warmup pairs/workload; versions rotate order each round.
- 6-tab button workload, 6-tab mixed dashboard workload, 120-tab registration workload. Same component options and API invocations both versions.
- Synchronous build measured by os.clock, and ready includes deferred chart work. Nearest-rank p50 and p95. Count GUI descendants and library-tracked active connections separately. Every mount is destroyed and checked for zero retained descendants.
- Strict FontWeight mock verifies Inter asset roles, including Heavy without an invalid Black enum.
- Headless structural mock does not measure GPU presentation, actual layout, physical input, or Roblox engine allocation.

## Observed results

| Workload | V3 p50 ms | V5 p50 ms | V3 p95 ms | V5 p95 ms |
|---|---:|---:|---:|---:|
| Buttons, build | 6.7697 | 6.6198 | 19.0076 | 16.1194 |
| Mixed dashboard, ready | 9.5028 | 12.4220 | 24.2986 | 24.9682 |
| 120-tab registration, build | 19.1358 | 12.2945 | 41.9530 | 24.1224 |

| Workload | Startup descendants V3→V5 | Startup active connections V3→V5 | Opened-tab connections V3→V5 |
|---|---:|---:|---:|
| Buttons | 200→203 | 399→279 | 1959→1239 |
| Mixed dashboard | 615→625 | 249→249 | 793→613 |
| 120-tab registration | 678→681 | 898→893 | 924→909 |

Main findings:
- Shared interaction listeners eliminate 120 startup connections in the button fixture (30.1%), and 720 after all tabs open (36.8%). Its median construction time improved 2.2% and p95 improved 15.2% in this run.
- Registration median improved 35.7%, p95 improved 42.5%.
- Dashboard's ready median increased 30.7%, p95 increased 2.8%; startup contains 10 more GUI descendants. All-open dashboard connections decreased 22.7%. V5 has improved targeted overhead, not a universal load-speed gain.
- V5 includes additional styling/controls and interaction functionality; visual fidelity and performance tradeoffs are reported rather than claiming identical implementation burden.

Raw source fingerprints, counts, and all quantiles are available in V5_PAIRED_HEADLESS_RESULTS.txt.

## Native paired benchmark

Ethereal_V5_Paired_Benchmark.rbxlx embeds both exact modules; verified XML source roundtrip. Open as an isolated Studio place, Play, capture ETHEREAL_PAIR_SOURCE, ETHEREAL_PAIR and ETHEREAL_PAIR_COMPLETE. Native workload uses 12 measured pairs and three warmups per workload, alternating execution order. Native ready includes three Heartbeats + PreRender, not GPU presentation; native build isolates synchronous script construction.

Reproduce:
```sh
python3 tests/paired_bench.py --rounds 60
python3 tests/paired_bench.py --native-place
```

Native paired measurement is pending. Native StudioQA separately tests window/element layout geometry and documented API behavior; a rendered screenshot comparison or physical pointer test is not implied by the geometry or headless benchmarks.

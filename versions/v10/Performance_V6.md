# V6 paired performance evidence (V5 immediate baseline)

The older V4 and V5 reports remain separate historical comparisons against the V3 FontFix build. This V6 report uses the exact V5 showcase module as the immediate baseline.

- V5 SHA-256: 5597bb049ec8f6a985063c9a5e5db0cf17fd56a1efb5d1877c9690edb6aa6d03
- V6 SHA-256: 1081ddb37e959b5acd79c3bcf73d93a74110122cb10a9f790b6c779ea7731956
- 60 measured paired rounds per workload, 360 measured mounts overall, plus three warmup pairs per workload. V5/V6 order rotates each round.
- Same public API options: six lazy tabs with 24 buttons per tab; six-tab synthetic dashboard with metrics, charts, table and controls; 120 lazy tab registrations, opening the second and final tabs.
- Build time measures synchronous construction; ready includes deferred work. Nearest-rank p50/p95. Active library-tracked connections and GUI descendants counted separately. All mounts destroyed with zero retained descendants.
- Strict FontWeight mock verifies explicit Inter SemiBold plus all four Gotham legacy roles and Heavy. The structural mock does not reproduce native layout, UIShadow support, GPU presentation, or physical input.

## Observed headless results

| Workload | V5 p50 ms | V6 p50 ms | V5 p95 ms | V6 p95 ms |
|---|---:|---:|---:|---:|
| Buttons, build | 6.6212 | 6.8764 | 24.2633 | 17.0387 |
| Mixed dashboard, ready | 11.3736 | 12.7211 | 27.2751 | 25.5276 |
| Registration 120, build | 10.2375 | 9.4863 | 33.4245 | 41.0354 |

| Workload | Startup descendants V5→V6 | Active startup connections V5→V6 | Opened-tab connections V5→V6 |
|---|---:|---:|---:|
| Buttons | 203→217 | 279→289 | 1239→1249 |
| Dashboard | 625→620 | 249→259 | 613→611 |
| Registration120 | 681→695 | 893→903 | 909→919 |

Dashboard startup descendants decreased 0.8%, fully opened descendants decreased by five (994→989), and fully opened connections decreased by two. The button and registration fixtures add 14 startup descendants and ten active connections due in part to the four resize handles and maximize controls. Button p50 build time increased 3.9% while p95 decreased 29.8%; dashboard ready p50 increased 11.8% while p95 decreased 6.4%; registration p50 decreased 7.3% while p95 increased 22.8%. These are mixed results, not evidence of universal speedup. Report observed distributions, not broad 'fastest' claims.

V6 also changes visual layouts, typography, chart presentation and launcher behavior; not all rendering costs are represented by the mock. Earlier V5 gains against V3 cannot be substituted for V6 versus V5 results.

Raw evidence: V6_PAIRED_HEADLESS_RESULTS.txt.

## Native comparison

Ethereal_V6_Paired_Benchmark.rbxlx contains both exact modules (XML source roundtrip verified). Use only as an isolated Studio place and press Play to capture ETHEREAL_PAIR_SOURCE, ETHEREAL_PAIR and ETHEREAL_PAIR_COMPLETE. It alternates both versions, 12 measured pairs per workload plus three warmups. Ready includes three Heartbeats and PreRender; it is not GPU presentation latency.

```sh
python3 tests/paired_bench.py --rounds 60
python3 tests/paired_bench.py --native-place
```

Native paired timings are pending. Native StudioQA separately verifies actual geometry and public API interactions, without claiming exact screenshot parity or physical input coverage.

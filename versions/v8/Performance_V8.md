# V8 lightweightness and paired performance evidence

The V7 report is retained separately. This report compares the exact V7 showcase module against the final V8 module, with identical public API fixtures. It is not a claim that V8 is universally faster, has zero memory use, or can render every UI simultaneously without cost.

- V7 module SHA-256: 88a389c5a31873830966c7def8eb63adfaf8fb81ed2ae610fdfc4959497bbe8f (270,097 UTF-8 bytes)
- V8 module SHA-256: 5e19210c021c91ec80a3801a7aac9252ca98d127c3532268161d60f527e4a91c (315,903 UTF-8 bytes)
- 60 measured pairs for each of five startup workloads; 20 measured pairs for each of two interaction workloads. 680 measured mounts overall, plus 42 warmup mounts. Alternate version order each round.
- Same comparison workload: 6×24 buttons, 6-tab dashboard, 120 lazy registrations, eager variants of buttons/dashboard, repeated popup cycles, and two-chart hidden/visible switching.
- Build time uses os.clock for synchronous construction. Ready includes deferred work. Interaction timing covers synchronous public API calls and not intervening settle waits; hidden-chart/visible-chart instance creation is counted separately. p50 and p95 are nearest-rank quantiles.
- GUI descendant counts, active library-tracked connections, and created instance counters are not process memory, heap measurements, frame time, or GPU allocation.
- Strict FontWeight mock verifies Inter roles and invalid enum rejection; cleanup asserts zero retained descendants after destruction. The structural mock explicitly models property-changed events when switching pages and changing the search field, because mock assignments do not naturally fire native events. It does not certify native graphical or physical input behavior.

## Equal-mode startup measurements

| Workload / metric | V7 p50 ms | V8 p50 ms | V7 p95 ms | V8 p95 ms |
|---|---:|---:|---:|---:|
| Lazy buttons / build | 6.6407 | 6.9997 | 18.0744 | 25.7574 |
| Lazy dashboard / ready | 14.6568 | 15.4057 | 34.7322 | 33.0700 |
| 120 lazy registrations / build | 14.9765 | 14.9686 | 30.5492 | 36.8612 |
| Eager buttons / build | 23.6224 | 25.3507 | 58.6717 | 68.2408 |
| Eager dashboard / ready | 15.9655 | 17.0541 | 40.4971 | 42.5025 |

| Workload | Startup descendants V7→V8 | Startup connections V7→V8 | Visited descendants V7→V8 | Visited connections V7→V8 |
|---|---:|---:|---:|---:|
| Lazy buttons | 230→230 | 289→318 | 725→725 | 1249→1398 |
| Lazy dashboard | 632→632 | 268→273 | 1003→1003 | 643→684 |
| Lazy registration120 | 708→708 | 903→909 | 722→722 | 919→927 |
| Eager buttons | 725→725 | 1249→1398 | 725→725 | 1249→1398 |
| Eager dashboard | 871→871 | 643→684 | 871→871 | 643→684 |

Identical-mode startup object counts remain unchanged despite additional functionality. Active connections increase, partly due to improved interaction/press handling. Startup timing is mixed: lazy dashboard median ready increases 5.1% and p95 decreases 4.8%; button startup median increases 5.4%; registration median is effectively unchanged. Eager workloads are slower in this run, so there is no general V7→V8 speed improvement.

## V8 lazy versus eager first mount

This compares different upfront workloads in the same version, not equal complete rendering.

| Metric | V8 lazy | V8 eager | Lazy reduction |
|---|---:|---:|---:|
| Buttons, startup descendants | 230 | 725 | 68.3% |
| Buttons, median build ms | 6.9997 | 25.3507 | 72.4% |
| Dashboard, startup descendants | 632 | 871 | 27.4% |
| Dashboard, median ready ms | 15.4057 | 17.0541 | 9.7% |

First visits perform deferred work. The fully visited dashboard has 1003 descendants; eager startup with 871 does not draw all hidden chart geometry simultaneously. The lazy strategy reduces work at initial mount without removing the available controls.

## Repeated interaction measurements

### Popup cycles

Each measured mount runs 12 cycles, opening and closing MultiSelect (literal query and toggle), Select (value change), and standalone CommandPalette (search field change). 240 measured cycles per version across 20 mounts.

| Metric per 12 cycles unless otherwise stated | V7 | V8 |
|---|---:|---:|
| Synchronous action p50 ms | 178.6904 | 182.9227 |
| Synchronous action p95 ms | 344.2033 | 254.6361 |
| Startup descendants | 130 | 130 |
| Startup connections | 96 | 101 |
| Peak popup descendants | 216 | 216 |
| Created instances (including destroyed transient objects) | 5436 | 5436 |
| Retained instance delta | 0 | 0 |
| Retained connection delta | 0 | 0 |

All measured mounts returned to their initial descendant and active-connection counts. This demonstrates no retained popup objects or tracked active connections in the tested workload; it does not measure heap growth or every possible interaction. Creating and destroying transient popup contents still incurs allocation cost. V8 synchronous action p50 rose 2.4% and p95 fell 26.0% in this run.

### Hidden chart redraw and switching

Each measured mount visits both charts, then performs 8 hidden-chart timeframe changes with subsequent visible tab switches, for 160 measured cycles per version. We count created instances immediately after hidden-only changes settle, then measure allocation across the full interaction sequence.

| Metric per 8 cycles | V7 | V8 |
|---|---:|---:|
| Synchronous action p50 ms (excludes deferred redraw) | 0.3105 | 0.2829 |
| Synchronous action p95 ms (excludes deferred redraw) | 0.8990 | 0.5460 |
| New instances on hidden-only changes | 0 | 0 |
| Created instances across visible/hidden cycles | 2080 | 1819 |
| Retained instance delta | -2 | -2 |
| Retained connection delta | 0 | 0 |

The structural test confirms actual deferred chart redraws occur when tabs become visible, not merely that commands return. V8 allocated 12.5% fewer instances across full cycles. Both versions perform zero hidden-only allocation in the tested update scenario, and neither retained more tracked active connections. The modest negative live-descendant delta is attributable to final chart geometry, not memory release measurements.

Full raw evidence: V8_PAIRED_HEADLESS_RESULTS.txt.

## Native comparison

Ethereal_V8_Paired_Benchmark.rbxlx embeds the exact two modules and matching workload code, with verified XML source roundtrip. Press Play in the isolated place. Logs: ETHEREAL_PAIR_SOURCE, ETHEREAL_PAIR and ETHEREAL_PAIR_COMPLETE. Native uses 12 measured pairs per workload plus three warmups, with three Heartbeats and PreRender for settle. Native ready is not GPU presentation latency.

Reproduce:
```sh
python3 tests/paired_bench.py --rounds 60 --interaction-rounds 20
python3 tests/paired_bench.py --native-place
```

Native paired timing is pending. Separate Studio QA verifies native geometry and public state actions; structural benchmarks cannot establish pixel-level visual parity or actual hardware input behavior.

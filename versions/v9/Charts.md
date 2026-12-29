# Native charts
All 12 components have the same lifecycle. Create a chart through the library factory, pass a title and data, and call the returned handle with `:SetData(newData)` to replace the entire dataset. `.Root` is its Frame. `:Destroy()` releases it. No network, SVG, third-party assets, or polling are needed.

Common options: `Title`, optional `Subtitle`, `Metric` headline, `Trend` badge and `DefaultTimeframe`, `Height` (100–600 pixels, default 270), `Data` (array), `OnSelect(row, value, label)` (optional). Hover to inspect; tap or click for selection. Pass finite numbers or tables with `label`, `value`, and optional `color` (Color3 or theme token). A number-only input has an empty table as its callback's first argument. Use labels for dates/categories; points are spaced by input order, not elapsed time. Theme tokens follow the app theme; explicit colors are preserved.

The area, bar, line, candlestick and depth chart include a live hover marker, crosshair, floating value tooltip, and numerical axis grid. Optional `Timeframes={["7D"]=data7,["30D"]=data30,["90D"]=data90}` renders up to four header buttons; switch programmatically with `:SetTimeframe("30D")` or listen with `OnTimeframeChanged(key)`. All timeframes are supplied local data; no fake remote data integration.

| Component | Encoding / extra options |
|---|---|
| AreaChart | Smooth monotone cubic line interpolated between original samples, fine gradient fill down to zero, and an optional dashed comparative line. Accepts comparative Series data. |
| BarChart | Positive and negative columns drawn from zero. Group up to four comparative series. |
| LineChart | Smooth monotone cubic lines with physical hover markers, axes/ticks, and up to four color-keyed series. |
| DonutChart | Segmented ring; angle proportional to nonnegative value; neutral ring if total is zero; dynamic center readout and a compact legend where space permits. |
| RadialChart | Up to five concentric rings with fill proportion relative to `Max` (default 100). |
| HeatmapChart | Numeric row-major matrix or flat samples with `Columns`; stronger color denotes higher value. |
| CandlestickChart | Tables with `label, open, high, low, close, volume`; high/low wick, open/close body and optional translucent relative volume bars. |
| DepthChart | Step line; cumulative order-book depth with one ordered side, or `Data={Bids={...},Asks={...}}` in book order on each half. |
| RadarChart | Radial axes and an unfilled polygon on a shared scale; Series format also supports up to four polygons. |
| FunnelChart | Width by positive stage value, centered; twelve horizontal slices taper toward next stage. |
| GaugeChart | Responsive semi-ring with green/amber/red threshold zones, labeled ticks, arrowhead, center pivot and value below the scale; `Value` or first data value; `Min` and `Max` default to 0 and 100. |
| TreemapChart | Ranked proportional rectangles with muted color, labels, compact counts, percentage where space permits, and hover details; zero/negative records omitted. |

Example data: `{ {label="North", value=12}, {label="South", value=25} }`. Candle: `{ {label="Mon", open=30, high=38, low=26, close=36, volume=300} }`. Heatmap: `{ {1,4,8},{2,5,3} }`. Depth: `{Bids={{label="100.50",value=20}}, Asks={{label="100.75",value=38}}}`. Comparative series: `{Series={{Name="CPU",Data={10,20,32},Color="Primary"},{Name="GPU",Data={4,15,9},Color="Accent"}}}`.

**Scope:** Native, data-driven equivalents inspired by [Ethereal chart examples](https://ethereal-ui.js.org/), not full SVG/React implementations. The first 48 samples (128 heat cells; 36 per series; at most 4 series; 5 radial rings) are drawn. Pre-aggregate larger arrays before passing them in. No automatic aggregation, zooming, live exchange feed, SVG export, native SVG Bézier rendering, continuous curved gradients, or nested treemap hierarchy. Hover/tap shows data in the stable caption and a native floating tooltip. Changes to size or data coalesce into one deferred redraw. Plot geometry is replaced on redraw, not every frame. Concentric rings use up to 72 segments per ring; donut and gauge use 96 segments. The rings trade pixel-perfect arcs for bounded instance cost.

### Curve mathematics and performance
For uniformly spaced points, a segment uses the cubic Hermite basis with endpoint values and harmonic-mean secant tangents. A change in slope sign makes the tangent zero; the final sample is clamped to the interval endpoint range so the curve cannot invent an extremum. Depending on point spacing and dataset size, the renderer draws 2–10 short overlapping line pieces per interval, approximately 160 maximum per series. Area gradient is a narrow native UIGradient column per sample; this is a native approximation rather than an SVG path. There is no animation loop. Axes and interaction markers do not require a full redraw on pointer movement.

On the cloud Lua 5.4 mock with a 410 × 170 plot and 48 area samples, the renderer allocated 307 mock objects in ~0.985 ms (one observed CPU sample; not engine timing). The previous 48-point path used fewer objects but coarse stepped data. The additional objects are deliberate fidelity cost. An engine benchmark must be run separately. Curve checks pass 200,000 sampled points across 2,000 deterministic randomized intervals for endpoint interpolation, monotonicity, and no overshoot.

Roblox primitives referenced: [Frame](https://create.roblox.com/docs/reference/engine/classes/Frame), [UICorner](https://create.roblox.com/docs/reference/engine/classes/UICorner), [UIGradient](https://create.roblox.com/docs/reference/engine/classes/UIGradient), [Ethereal reference catalog](https://ethereal-ui.js.org/).

**Verified:** From package root run `lua5.4 tests/chart_smoke.lua` if Lua 5.4 is available. This mock exercises all 12 constructors, empty/all-nonpositive/numeric data updates, nested heatmap and comparative series. It rejects NaN geometry. This catches basic logic failures but cannot emulate actual Roblox input or rendering, nor measure real Roblox loading speed.

### Compact layout
Timeframe controls reserve their own horizontal title area; long chart headings truncate instead of running under the buttons. Axis-label density adapts to chart width, and the floating tooltip flips to the opposite side of an inspected point if it would extend beyond the plot. Single-value line and area charts render a visible point, not an empty plot.

### QA2 refinement
The actual Studio-geometry reconstruction of Overview exposed clipped timeframe and legend labels and conspicuous vertical fill seams. The reconstruction uses substitute fonts and cannot render UIGradient, so it is not a native screenshot. The timeframe controls now reserve 44 pixels each (11px label text), the legend reserves more text space, and numeric axes round to readable tick steps (1, 2, 2.5, 5, 10 × powers of ten).

Area fill tiles are now pixel-aligned, opaque native frames with color gradients pre-blended against the chart Surface. This avoids the overlapping-translucent-frame bright seams. The gradient uses Roblox UIGradient.Color and a component-wise Color3 multiplier, reaching the exact backing Surface color at the baseline; grid lines render over the fill and the curve renders over both. The Lua mock validates 94 adjacent gradient columns of a 48-point area chart: all 94 reach the backing color and overlap by at most 0.21 pixels. The area still allocated 307 mock objects (same as before the refinement), with a local CPU sample of 4.503 ms. This is structural/math evidence, not proof of pixel-perfect native rendering or fastest possible Roblox performance. The alternate fallback for environments without ColorSequence remains a translucent gradient strip.

### V4 gauge and usage treemap
- Gauge uses 24–80 arc strips, padded scale geometry and a three-segment arrow. It accepts optional `Thresholds={.6,.8}` (normalized fractions), `DisplayValue` and `Unit`. At small sizes it reduces the number of scale labels and value typography; extremely narrow plots show an expand message rather than clipped geometry.
- Treemap ranks positive values by size and uses stable binary partitioning with area proportional to each value. Tiles use dark, muted colors and are bounded individually; label and count hide when there is insufficient room rather than spilling into neighboring tiles. Set `DisplayValue` per data point for a formatted count (e.g. "252T") and optional chart-wide `Unit`. Hover details include count and percent share.
- Visual inspiration: OpenCode's public [Model Data](https://opencode.ai/data) reports ranked model usage with token counts; treemap layout is a native adaptation of proportional area principles ([D3 Treemap](https://d3js.org/d3-hierarchy/treemap)), not a claim of copying a private console screenshot.

- V4 redraws only when plot dimensions, data revision, or the area chart backing color change. Duplicate AbsoluteSize signals do not reconstruct identical chart instances.

## V7 source-measured header and adaptive rendering

The official [Ethereal area-chart source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/charts/area-chart.tsx) and [line-chart source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/charts/line-chart.tsx) use a 14px semibold title, 12px subtitle, rounded segmented timeframe control, 24px metric, subtle green trend tint, 8px legend dots and dedicated header/plot hierarchy. V7 reproduces these native elements, stacks the timeframe selector on narrow cards, adapts its button widths, and avoids permanent hover placeholder copy. Cartesians use compact k/M/B/T Y-axis notation and adaptive X-axis density up to ten data-point labels. Pass `AxisFormatter=function(number) return text end` to override tick formatting. Timeframes use their initially selected dataset (the first deterministic key if no valid default is supplied).

Mounted charts on hidden tabs skip geometry regeneration, retaining the data revision until visible; the first visibility update then catches up. Existing curve interpolation, bounded strip fill, native pointer selection and cleanup are preserved. The structural Luau test verifies zero hidden redraw allocations and the 140–2400px segmented-control geometry, but Roblox Studio is still required to judge pixel-level appearance, gradient rendering and physical pointer interaction. Gridlines remain subdued solid rules rather than creating hundreds of dash instances; this is a deliberate native rendering efficiency tradeoff.

V8 repeated timeframe selection is now a no-op: GetTimeframe() reports the current key; SetTimeframe(key) returns false for invalid keys, and reselecting the same unchanged dataset allocates no native chart elements. The structural test repeats the selected period 100 times with zero allocations. Switching to a different dataset still redraws normally.

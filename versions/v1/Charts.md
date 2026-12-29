# Native charts
All 12 components have the same lifecycle. Create a chart through the library factory, pass a title and data, and call the returned handle with `:SetData(newData)` to replace the entire dataset. `.Root` is its Frame. `:Destroy()` releases it. No network, SVG, third-party assets, or polling are needed.

Common options: `Title` (string), `Height` (100–600 pixels, default 194), `Data` (array), `OnSelect(row, value, label)` (optional). Hover to inspect; tap or click for selection. Pass finite numbers or tables with `label`, `value`, and optional `color` (Color3 or theme token). A number-only input has an empty table as its callback's first argument. Use labels for dates/categories; points are spaced by input order, not elapsed time. Theme tokens follow the app theme; explicit colors are preserved.

The area, bar, line, candlestick and depth chart include a live hover marker and crosshair. Optional `Timeframes={["7D"]=data7,["30D"]=data30,["90D"]=data90}` renders up to four header buttons; switch programmatically with `:SetTimeframe("30D")` or listen with `OnTimeframeChanged(key)`. All timeframes are supplied local data; no fake remote data integration.

| Component | Encoding / extra options |
|---|---|
| AreaChart | Ordered samples, line with stepped translucent gradient approximation down to zero. Accepts comparative Series data. |
| BarChart | Positive and negative columns drawn from zero. Group up to four comparative series. |
| LineChart | Straight segments, with sample markers and up to four series. |
| DonutChart | Segmented ring; angle proportional to nonnegative value; neutral ring if total is zero; dynamic center readout and a compact legend where space permits. |
| RadialChart | Up to five concentric rings with fill proportion relative to `Max` (default 100). |
| HeatmapChart | Numeric row-major matrix or flat samples with `Columns`; stronger color denotes higher value. |
| CandlestickChart | Tables with `label, open, high, low, close, volume`; high/low wick, open/close body and optional translucent relative volume bars. |
| DepthChart | Step line; cumulative order-book depth with one ordered side, or `Data={Bids={...},Asks={...}}` in book order on each half. |
| RadarChart | Radial axes and an unfilled polygon on a shared scale; Series format also supports up to four polygons. |
| FunnelChart | Width by positive stage value, centered; four horizontal slices taper toward next stage. |
| GaugeChart | Semi-ring with green/amber/red threshold zones and a needle; `Value` or first data value; `Min` and `Max` default to 0 and 100. |
| TreemapChart | Binary-split rectangles with area proportional to positive values; zero/negative records omitted. |

Example data: `{ {label="North", value=12}, {label="South", value=25} }`. Candle: `{ {label="Mon", open=30, high=38, low=26, close=36, volume=300} }`. Heatmap: `{ {1,4,8},{2,5,3} }`. Depth: `{Bids={{label="100.50",value=20}}, Asks={{label="100.75",value=38}}}`. Comparative series: `{Series={{Name="CPU",Data={10,20,32},Color="Primary"},{Name="GPU",Data={4,15,9},Color="Accent"}}}`.

**Scope:** Native, data-driven equivalents inspired by [Ethereal chart examples](https://ethereal-ui.js.org/), not full SVG/React implementations. The first 48 samples (128 heat cells; 36 per series; at most 4 series; 5 radial rings) are drawn. Pre-aggregate larger arrays before passing them in. No automatic aggregation, zooming, live exchange feed, SVG export, smooth bezier interpolation, continuous curved gradients, or nested treemap hierarchy. Hover/tap shows data in a stable caption rather than a web tooltip. Changes to size or data coalesce into one deferred redraw. Plot geometry is replaced on redraw, not every frame. Segmented rings deliberately trade pixel-perfect arcs for bounded instance cost.

**Verified:** From package root run `lua5.4 tests/chart_smoke.lua` if Lua 5.4 is available. This mock exercises all 12 constructors, empty/all-nonpositive/numeric data updates, nested heatmap and comparative series. It rejects NaN geometry. This catches basic logic failures but cannot emulate actual Roblox input or rendering, nor measure real Roblox loading speed.

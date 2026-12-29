# V11 chart and navigation polish

**Status:** exact final module passed scoped integrated native Studio QA.

## Quick Search placement

The profile-adjacent trigger remains. V11 centers the open palette on the actual window rather than the independent viewport, with safe viewport clamping and event-driven repositioning as the window moves/resizes. See Header_V10.md for corrected behavior.

## Sidebar selection and keyboard focus

Sidebar rows no longer change shade or text/icon tint merely because the pointer passes over them. Keyboard focus remains visible via a separate, lazily-created outline. Selection updates the active row's background, label and icon state. The compact blue selection marker moves in the clipped sidebar viewport using a short 140 ms native animation; resizing, collapse, minimizing, hiding, destroying, scrolling or reduced-motion policy cancel the animation and snap it to the intended state. No continuously running hover animation is required.

Existing tab APIs and tab indicator handles are intended to remain compatible. The existing V10 icon catalog continues to provide native and customizable icons.

## Chart showcase polish

Eleven-chart lazy selector retained; only selected chart mounts. No new chart type or external service was introduced. Four synthetic local examples now have explicit data and labels:

- Donut: 12,480 acquisitions split as Direct 5,860, Organic search 3,240, Referral 2,180 and Other 1,200. Percentages derive from the sum.
- Radial: separate quota attainments of 82%, 64%, 47%, each on a shared Max=100 scale; not shares of a total.
- Radar: two five-axis comparison series scored 0–100.
- Heatmap: 7×7 synthetic activity observations, seven weekday and seven hourly labels.

Selection invokes the actual local chart callback and stores chart name, label, raw value and record in the demo tab’s LastChartPoint; changing chart disposes the prior preview and clears local selection. Hover does not trigger notifications.

Current integrated source structural test passed: total donut 12,480, selecting Direct 5,860 and resetting, three radial labels, five radar axes/25 grid lines/10 points/two legends and 49 heatmap cells/7+7 labels/five swatches. These are structural fixture results; native verification remains separate.

See Demo_V11.md and Charts.md for final renderer/API details .


## Final V11 native Studio QA — FULL PASS

Exact ModuleScript SHA-256: `629789e74cc80fb375de8e27dad00f280e2336eb9830a76bb6da2ce06eb6e8ef` (384,328 bytes). Exact generated showcase SHA-256: `0e85ce53d0816d4e4e5e559b7b0908f98f9c54e47b39d8d31e3dea9fc05dec3c`. Both embedded source files match the archived module/demo byte-for-byte.

All 135 public factories passed, zero extended failures and zero runtime issues; 103 text-fit checks across seven pages reported no overflow. Native donut, radial, radar, heatmap and candlestick cases passed at 900/560px. Sidebar marker moved Y46→69, only the selected marker was shown, and no retained instance/listener growth occurred. Quick Search remained within 0.5px of the window center at 1240/900/560/480px and during move, resize, maximize and restore. The close confirmation centered after moving the 650×500 window and when maximized. The 280ms window-outline transition sampled intermediate motion (600→201), and lifecycle checks passed.

Ten-round native startup fixture: eager median 39.5722ms / 726 objects; lazy median 9.8922ms / 231 objects (75.0% lower measured median and 68.2% fewer objects). Content-only fixture: 10.0378ms / 246 objects. The separate equal-work V10/V11 headless benchmark measured 680 matched mounts; see [Performance_V11.md](Performance_V11.md) for specified workloads, cleanup and tradeoffs.

These are scoped Roblox engine geometry/programmatic tests and fixture timing, not physical pointer replay, screenshot parity, live-game FPS or universal speed certification.

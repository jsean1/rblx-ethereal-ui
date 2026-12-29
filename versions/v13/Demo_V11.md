# V11 chart showcase

The chart gallery keeps its lazy, one-preview-at-a-time selector with eleven
chart types. Only the selected chart mounts. The complete component explorer
uses the same data fixtures. The candlestick, smooth area/line, market depth,
gauge, treemap and hidden FunnelChart API are retained; this update does not
add a workflow chart or remote data.

Four local charts now use meaningful comparison fixtures:

- **Donut:** 12,480 acquisition records across Direct (5,860), Organic search
  (3,240), Referral (2,180), and Other (1,200). Percent shares are based on that
  exact total, not independently supplied percentages.
- **Radial:** Design 82%, Engineering 64%, Operations 47% against a shared
  Max=100 quota scale. The values are independent attainments, not slices of
  a total.
- **Radar:** Current and target scores for Design, Speed, Quality, Reliability
  and Efficiency on the same 0–100 scale. The axis and series names are
  explicit and each score belongs to its corresponding axis.
- **Heatmap:** A 7×7 matrix of synthetic request activity, with Monday–Sunday
  row labels and seven named hourly buckets; zero is a valid observed sample
  value, not missing data.

All four are synthetic, local examples. Click/tap selection on the Charts
page surfaces the actual record in a short local notification (not simulated
backend output) and stores its chart name, label, raw value and record in the
demo tab's LastChartPoint handle. Switching the chart clears this local
selection and disposes the previous native preview. Hover remains lightweight
and does not produce notifications.

For the chart renderer's geometry and formatting details, see [Charts.md](Charts.md).
For previous showcase behavior, see [Demo_V10.md](Demo_V10.md).

## Verification

The integrated structural Luau regression validates actual generated GUI
objects and callback results: the donut's formatted 12,480 total changes to
5,860 Direct on selection and restores on clearing; the radial readout and
legend show 82%, 64%, 47%; the radar contains 5 axis labels, 25 grid lines,
10 point markers and both series names; and the heatmap includes 49 cells,
7 row labels, 7 column labels and a five-step color key. Selection returns
the actual Mon / 00:00 sample. The full demo regression also traverses each
lazy chart choice, validates disposal of its predecessor, and preserves the
V10 interaction tests and final cleanup. This is structural mock evidence,
not a Roblox Studio pixel or GPU-performance claim.

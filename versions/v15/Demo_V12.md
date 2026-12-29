# V12 window animation showcase

The primary Ethereal showcase uses the library's default window motion.
The existing six pages, chart gallery, searchable function metadata, local
settings, custom icons and workflow controls are unchanged.

To review an actual entrance and exit without leaving the showcase, go to
Menus & dialogs → Session settings → Preview window animation. This closes
the settings drawer and creates one temporary 560×360 local demonstration
window. Its animation is the same native window implementation used by the
main showcase, not a video or a separate mock drawing. Close preview (or its
header close button) intentionally closes and disposes only the temporary
window. Reopening the settings action after the preview closes creates another
preview; it does not automatically reopen a closed main window. The preview
is allocated only after the action, not during startup.

The existing Reduce motion setting applies to both windows. The main
showcase preserves its normal close confirmation; the disposable temporary
window skips confirmation so its animation can be reviewed immediately.

See [Demo_V11.md](Demo_V11.md) for the V11 chart showcase and [Demo_V10.md](Demo_V10.md)
for the interaction and search details. The V12 startup marker remains a
native Studio mount check, not proof of rendered intermediate animation frames.

## Quantitative chart examples

The remaining chart showcase fixtures now demonstrate valid comparisons and
units, while keeping the V11 chart choices and one-preview lazy mount:

- **Area:** the 14 sample revenue dates use USD thousands, with a $92k final
  reading and correct +48.4% relative to the comparison reading ($62k).
- **Line:** twelve months of active users, current and previous series, in
  thousands. The headline is December's 24.8k vs 18.2k (+36.3%).
- **Bar:** six actual and target monthly revenue observations in grouped
  series. December's $128k is +6.7% versus the $120k target.
- **Market depth:** six cumulative bid and six cumulative ask levels with
  a 100.00 / 100.10 local spread, labeled prices and ordered quantities.
- **Gauge:** 92% sample capacity utilization on the 0–100 scale, with 60/80
  thresholds. The high utilization falls into the Critical status.
- **Treemap:** the static published OpenCode model-usage example retains its
  source/date labels and full token units. No live quota connection is implied.

Candlestick and the V11 donut/radial/radar/heatmap fixtures remain unchanged.
FunnelChart remains a library API but is intentionally excluded from the
selectable showcase per earlier design review. No composed/scatter or
workflow chart was invented: the Ethereal chart library's existing factory
set has twelve charts, eleven exposed in the showcase.

The Charts page's selection callback preserves the raw numerical data
separately from its formatted display value. For example, 12.4 remains a
numeric active-user-in-thousands value while the local selection feedback
says 12.4k users; the gauge displays 92%; the model sample displays 252T tokens,
not 252 tokens. Labels and units describe the local sample rather than a
connected data source.

## Structural integration verification

The V12 demo regression checks both directions of the actual temporary
window transition using a scoped TweenService completion mock (explicitly
settled, not elapsed-time animation simulation). Opening has a pending
entrance, closing retains rendered UI until completion, disposal occurs only
after exit, the original showcase stays open, and initiating the action
again doesn't duplicate an existing preview. The native Studio startup log
waits for the default entrance to settle, rather than treating construction
as visual readiness. The 0.5-second review-only check is not a startup
performance measurement.

Selection tests verify actual grouped-bar, monthly-line, ordered book depth,
area, gauge and treemap fixture records and their formatted display units.
All existing V11 fixture and V10 interaction regression tests are retained.

The grouped bar renderer is verified to produce 12 native columns with
Actual/Target labels, and July's target inspection reports both actual
82 and target 85. Depth produces both labeled sides and 12 filled level
bands; the first bid and ask selections return the nearest prices 100.00
(quantity 23) and 100.10 (quantity 18), respectively. These tests check
generated object/model behavior in the structural mock, not physical
pointer input, screenshot fidelity or GPU time.

# V12 native window motion and chart completion

**Status:** exact final production source passed the scoped integrated native Studio QA2.

## Native window entrance and exit

The actual GUI moves vertically by 56 pixels on opening and closing, preserving size, chart geometry, page/scroll state and logical rest position. The default entry is a 300ms Quad-Out tween; the shorter 240ms Quad-In exit retains rendered content until dismissal completes. This differs from the existing minimize/maximize outline surrogate. There is no full-window CanvasGroup texture, per-frame chart resize or render-step polling.

~~~luau
local window = ui:CreateWindow({
    Title = "Dashboard",
    AnimateVisibility = true,
    WindowOpenDuration = 0.30,
    WindowCloseDuration = 0.24,
    WindowTransitionDuration = 0.28,
})

window:SetVisible(false)
print(window:IsVisible()) -- logical visibility changes immediately
window:SetVisible(true)
~~~

Durations accept finite numbers clamped to 0.12–0.60 seconds. Reduced motion or AnimateVisibility=false settles immediately. Logical IsVisible() becomes false when exit starts even while Root.Visible stays true for drawing. GetPosition() returns the stable logical rest position. Reopening interrupts a closing transition from its current position; stale completion tokens do not destroy a reopened window. DestroyOnClose waits for the actual exit to finish; direct Destroy remains immediate. A transient input guard and lock on overlay shortcuts keep the transitioning window noninteractive. The showcase includes a disposable preview window in Menus & dialogs → Session settings → Preview window animation, constructed only when requested.

Research rationale: [Radix animation](https://www.radix-ui.com/primitives/docs/guides/animation) informs retention until exit completion; [Material Design 3 motion](https://m3.material.io/styles/motion/easing-and-duration) informs different entering/exiting pacing. Roblox [UI animation](https://create.roblox.com/docs/ui/animation), [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup) and [accessibility](https://create.roblox.com/docs/production/publishing/accessibility) define the engine and reduced-motion constraints. These references guide the adaptation; timings are implementation choices rather than exact web motion tokens.

## Command group disclosure

Collapsible group headings and nested function results now share an explicit 20-pixel trailing slot and 4-pixel right clearance. A truncated label reserves the slot so the chevron stays aligned at narrow widths; the full group row remains a button. Collapse state, keyboard navigation, query auto-reveal and row reuse remain. During visibility transitions, the internal window lock prevents overlay shortcuts opening on an inactive window.

## Quantitative chart examples

The existing eleven-chart lazy showcase remains, with clearer units and meaningful local comparisons:
- Area: 14 revenue points, final $92k versus $62k (+48.4%).
- Line: 12 monthly active-user samples, 24.8k versus 18.2k (+36.3%).
- Grouped bar: monthly actual and target revenue; $128k versus $120k (+6.7%).
- Market depth: six cumulative bid and six ask levels; local 100.00/100.10 spread.
- Gauge: 92% sample system health on a 0–100 scale.
- Treemap: static published model-usage example with full token units.

The existing candlestick, donut, radial, radar and heatmap configurations remain in the gallery. Funnel remains callable via the library but is excluded from the showcase selector. Selection preserves the raw value alongside the formatted display. Figures are example data, not a connected service. See Demo_V12.md and Charts.md .

## Quality boundary

Existing regression coverage is retained. The V12 source docs describe mock-controlled tween completion, interruption, input guarding, delayed destruction and no startup preview allocation. Native Studio timing and geometry were separately checked; see final evidence below. No fastest-possible claim is made.


## Final V12 native Studio QA — FULL PASS

Exact production ModuleScript SHA-256 `56b3f92e79eb6b64a4c4cddb3ee4bd298b1c1f69b759d82b6e3996819cd84688` (403,195 bytes); generated showcase SHA-256 `fd0c6b1821d3cd5055e0daf7fef849bf27fe2952ddcbcf9b7c654e22236d8687`. Embedded ModuleScript and demo sources match the archived files byte-for-byte. QA2 updated the test fixture, not the production source.

All 135 public factories passed with zero extended failures and zero runtime issues. Actual window position slide, close/reopen interruption, input shield, logical visibility, delayed disposal and trailing control disclosure alignment passed; new chart regressions passed. Sidebar pure selection showed zero created instances, zero live instance and connection growth. Close/reopen created two intended transient input shields, both disposed, restoring the original live counts.

Native ten-round startup fixture: eager median 37.7695ms / 726 objects, lazy median 9.8127ms / 231 objects, and content-only 9.4811ms / 246 objects. The separate exact V11/V12 equal-work headless comparison measured 680 matched mounts with ReducedMotion=true; see [Performance_V12.md](Performance_V12.md). These are fixture-specific native geometry/programmatic and construction timing results, not physical pointer replay, screenshot parity, time-to-animated-readiness or universal Roblox frame rate.

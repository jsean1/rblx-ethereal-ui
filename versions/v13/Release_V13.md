# V13 live-reference fidelity review

This release revisited the official Ethereal component and chart documentation and reconciled native presentation/behavior with the approved Roblox workflow. See [Fidelity_V13.md](Fidelity_V13.md) for 98 documented routes and the remaining web/native distinctions.

- True modal backdrop uses a native safe-area complement, not global blur or CoreGui changes; modal sizes and top placement refined.
- Display: semantic Badge/Chip/Kbd, aligned segmented tabs and durable selected-state repaint, progress size/color/header/value and circular rendering.
- Controls: six-box OTP, leading zero support, paste/autoadvance, currency amount and presets.
- Actual Overview Area/Bar selection changes real rendered chart, preserves timeframe and mounts one chart.
- Existing animation, rounded window, independent chart hover, search hierarchy, data table and workflow behavior remains.

Display documented 100 repeated updates with zero additional GUI instances; new requested control and backdrop features have explicit transient/structural costs.

## Final V13 native Studio QA — FULL PASS

Exact production ModuleScript SHA-256 `0d580577c4ada2d98b2456c83b0fe0f698d9d901fd2ac1d675cc2cdb74d8d703` (422,104 bytes); generated showcase SHA-256 `7c96f3fde3b9b720708ad272693c6b97212cc5ef1dfba5f08e929cae0f53a960`. Embedded module and demo match the archived files byte-for-byte.

All 135 public factories passed, zero extended failures and zero reported runtime issues. Native full-backdrop fixture at 2376×804 with a 58px top inset found an exact 137,808px² complement and 1,772,496px² safe region, without double tint. Four modal types cleaned up their inset companion; three nonmodal types created none; ten CoreGui enabled states remained unchanged. sm/lg/xl/full/top modal layout, semantic badge/chip/Kbd, segmented OTP, currency presets, progress and Overview Area/Bar toggle passed. The Area/Bar switch keeps one active renderer and the selected timeframe.

Native ten-round startup: eager median 42.8874ms / 726 objects; lazy 10.4534ms / 231 objects; content-only 11.2978ms / 246 objects. Separate same-work V12/V13 headless comparison: 680 matched mounts with ReducedMotion=true. See [Performance_V13.md](Performance_V13.md) for exact scopes, allocation costs and mixed timing results.

Native geometry and public API/lifecycle tests are not physical pointer replay, screenshot parity, real GPU/frame rate or a guarantee of speed on all devices.

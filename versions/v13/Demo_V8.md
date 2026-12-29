# V8 showcase: information icons and actual settings

The Overview quota, Controls preferences, multi-select and launcher fields,
Menus & dialogs report/author details, and Workflows local-agent section now
include small circled InfoTip buttons beside the relevant content. Hover briefly
to inspect transient details, or press/tap the icon to pin the panel; pressing
again or dismissing closes it. Legacy full Tooltip/HoverCard/Popover component
samples are still in the component catalog. The visible showcase uses the compact
pattern instead of generic "hover for details" buttons.

The Session settings drawer has immediately functional Compact navigation and
Reduce motion switches. They update the actual shell sidebar and UI tween policy,
synchronize with the Controls tab, and preserve values when closing/reopening.
Reset appearance restores both settings. The launcher shortcut closes the drawer
and navigates to Controls. The drawer uses inline settings rather than nested
exclusive popups. No preferences persist after the session or reach an external
account.

Controls has a linked color/density/range preview: its checkbox toggles the preview,
opacity slider and color picker change the sample swatch, density changes its height,
and segmented range updates its caption. The rating example permits half-stars.
The button variants are responsive actual sample actions (Create draft, Refresh,
Export, Details, Archive, Run review), with meaningful local state or dialogs,
not decorative dead triggers. No external report or account data is modified.
All previous charts, multi-select, launcher, and workflow examples remain.

Run tests/run_demo.py after building the combined V8 bundle. The additional checks
cover compact information open/pin/close, live drawer settings, cross-tab control
state synchronization, drawer reopen, reset policy, all six variant actions and
their results, plus V7 regressions. Hover timing and rendered fidelity also require
overlay-specific tests and native Roblox Studio verification.


## Lightweight showcase optimization

The gallery options builder previously constructed all 99 example option
records, nested tables and callbacks every time a single component or chart
was chosen. V8 now constructs only the requested option branch and the
sample datasets it needs. Returned data remain fresh so one example's edits
cannot leak into another. Selecting the already shown gallery item keeps its
mounted handle and local value state; changing to another component still
disposes of the old one. Popup and chart geometry remain lazy.

Reproduce the options-only comparison with
`python3 tests/benchmark_demo_options.py /path/to/luau` after rebuilding.
The eager fixture is the pre-change function and is used only by the test.
Using the same V8 mock and 135 registered names, the five alternating rounds
of 13,500 requests yielded:

| Round | Eager (ms) | Selected-only (ms) |
|---|---:|---:|
| 1 | 812.177 | 20.796 |
| 2 | 992.576 | 17.861 |
| 3 | 1032.262 | 37.470 |
| 4 | 1347.876 | 34.514 |
| 5 | 1156.501 | 19.973 |

Medians: 1032.262ms vs 20.796ms, about 49.6× for the specific option-building
function, not the whole UI or a Roblox frame-time improvement. A shape
equivalence check passed every registered component, and mutation isolation
passed. First-mount structural instance counts were identical (906 in each
of five old/new runs); there was no demonstrated startup reduction. The
first-mount mock time was noisy (14.4ms before vs 19.5ms after median), so no
startup speedup is claimed. Component construction, selection and cleanup
are covered independently by run_demo.py. 

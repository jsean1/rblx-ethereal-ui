# V4 showcase chart navigation

The Charts tab mounts a single chart at a time. The initial selection is Area chart;
the chart-type selector provides 11 types, including Gauge and Model usage treemap.
Changing selection disposes of the previous chart. The implementation exposes
`tab.ChartSelector`, `tab.ChartPreview`, and `tab:SelectChart("TreemapChart")`
for isolated QA. The chart preview frame is named ChartPreviewMount and holds
an attribute ChartType. FunnelChart remains in the library/API, but is hidden
from both public showcase selectors. The gallery QA still verifies all factories.

## Model usage reference

Reference: https://opencode.ai/data, public Model Data, sampled Dec 29, 2026
at approximately 02:08 UTC. The public page displays a stacked usage chart
and ranked rectangular model cards rather than a proportional private usage
treemap; the Roblox chart adopts its compact model names, subdued labels,
and token-count hierarchy with native proportional tiles. The static data are
the first 10 ranked models by token volume over the prior 7 days, in trillions;
the percentages refer to this displayed subset, not the entire OpenCode market.
This is illustrative fixed data, not a live OpenCode account or API connection.

Workflows demonstrates local simulated AgentProgress: plus adds a stage,
Pause/Resume control a local progress simulation, and Replay restarts it.
No network or live agent execution is involved.

Run `python3 tests/run_demo.py /path/to/luau` after rebuilding the bundle.
The chart selector test verifies every chart, disposal of each previous preview,
and that a hidden FunnelChart is not selectable; it also reports headless mock
instance counts and execution times for the lazy one-chart tab and an eager
11-chart workload. Those workloads differ; these measurements aren't Roblox
Studio performance or proof of optimal rendering.

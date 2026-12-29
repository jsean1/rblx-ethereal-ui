# V7 showcase interactions and fidelity

The V7 Controls and Menus & dialogs pages each demonstrate a real multi-select
dropdown alongside existing single Select, Dropdown, and searchable Combobox.
The sample provides six named fictional workspaces, a disabled archived workspace,
two different initial selections, a four-selection limit, search, per-option toggles,
Clear and Done. A readable local summary follows the current choices. The instances
are independent; a third example is available in the component gallery. The demo
does not connect to a workspace service.

The sample callbacks have been audited for visible behavior. Compact navigation
now genuinely collapses the sidebar. Export presents a local CSV preview instead
of just reporting success, and Create report adds a local draft record. Context and
ordinary dropdown actions report the local selection. Command search result and
source buttons show the example details; submitting a search adds a local trace.
Token segment inspection, workflow tasks and sample notifications have visible
local feedback. Workflow composer submits to the existing local simulated workflow,
never an external agent. Standard value controls continue to show their own selected
values instead of raising distracting notifications on each change.

The dashboard retains the public Ethereal dark analytics preview measurements
documented in Premium_V6.md: the 2:1 chart-and-side-card layout, 24px horizontal
gap, 20px gutters/padding on the main cards, Inter typographic hierarchy, compact
metrics and contained right-aligned table values. The composer and workflow use
the public AI Elements prompt-input/task and Raycast list patterns documented in
Design_V3.md. These are native design adaptations, not pixel-identical CSS
rendering. Native preview pictures illustrate sample stages only.

See the V6 window/launcher notes and V4 chart selector notes for unchanged
behavior. Run tests/run_demo.py after building the V7 bundle to verify the new
multi-select sample interactions and all previous chart/workflow/launcher/gallery
construction and cleanup checks. Roblox Studio remains the visual reference test.

# Verification, coverage and performance

## Reference inventory

Distinct route slugs from the official [Ethereal UI documentation](https://ethereal-ui.js.org/), with anchors and duplicate links removed. This is a **coverage checklist**, not a claim of every web prop or pixel-identical behavior. Native behavior and methods for each component are documented in Controls.md, Display.md, Overlays.md, Charts.md and Blocks.md.

**58 base components:** accordion, alert, alert-dialog, announcement, aspect-ratio, avatar, badge, breadcrumb, button, button-group, calendar, card, carousel, checkbox, chip, close-button, collapsible, color-picker, combobox, command-palette, context-menu, copy-button, date-calendar, date-picker, description-list, divider, drawer, dropdown, empty-state, file-upload, form-field, hover-card, icon-button, input, kbd, modal, number-input, otp-input, pagination, password-input, popover, progress, radio-group, rating, segmented-control, select, skeleton, slider, spinner, stepper, switch, table, tabs, tag-input, textarea, timeline, toast, tooltip.

**22 blocks:** agent-progress, ai-chat-thread, approval-workflow, billing-card, data-table, event-scheduler, filter-bar, header-navbar, kanban-board, login-form, metric-grid, notification-center, org-directory, profile-form, prompt-composer, security-settings, sidebar, stat-card, system-health, team-members, token-usage, transaction-ledger.

**12 charts:** area-chart, bar-chart, candlestick-chart, depth-chart, donut-chart, funnel-chart, gauge-chart, heatmap-chart, line-chart, radar-chart, radial-chart, treemap-chart.

**6 templates:** ai-agent-workspace, control-tower, crm-pipeline, executive-analytics, fintech-trading-desk, workspace-settings.

The public Github export names, other native composition helpers and additional DateRangePicker/CommandSearchStream are also covered. The V6 baseline exported **132 callable factory names, counting aliases**, not 132 distinct reference components. The showcase, one dark theme, component registry through GetComponents, and source documentation are included. The upstream blog/community website, npm CLI, MCP service, React APIs and external theme directory are not game UI functionality and are not embedded.

## V3 acceptance results
V3 reuses the V2 component inventory and curve renderer. V2 QA5 results were previously delivered but are not measurements of this revised build. Current V3 Luau compilation and integrated structural construction/gallery tests pass; the controls, display, overlay, chart, block, lifecycle and launcher gesture suites pass. The block-specific geometry regression tests verify containment and alignment at 220/320/480/700/1200px. See Design_V3.md for focused tests and rationale. The expanded Studio QA fixture contains new assertions for below-viewport table cells, 4→2→1 reflow, overflow and launcher geometry; execution and performance measurements remain pending.

## Verification scope

- Official Luau compiler accepted standalone bundle, source modules, showcase, benchmark and QA diagnostic scripts.
- All **98 reference routes** resolved to callable native feature-module exports in V6; **132 factory names** include aliases. V7 adds native extensions.
- Every factory constructs and destroys in the integrated Luau mock. Every showcase tab and all 132 V6 gallery example configurations also mounted and disposed.
- Lifecycle and controls: 101 hover transitions with no duplicate mounts, token restoration, dark-only lock, callbacks, loading, disabled states, numeric clamping, pointer capture/release/focus loss, touch scroll restoration, keyboard actions, and viewport size clamping passed structural tests.
- Display: stable mixed-type sorting, formatted filtering, weighted columns, tabs, card headers, tooltip visibility and cleanup, timeline and other display components passed.
- Overlays: exclusive portals, literal search/keyboard result selection, disabled menu options, viewport flip/clamp/reflow, dynamic menu size, delayed hover, stale event guards, dialog flags, date range/leap date, metadata-only attachment picker and cleanup passed.
- Blocks: 33 constructors; composer attachment metadata and progress; quota segments; workflow inspect/pause; search stream; DataTable filters/selection/column visibility; sorting and shell navigation passed mock tests.
- All 12 chart constructors passed varied and edge data; **200,000 interpolated points** across 2,000 deterministic randomized intervals satisfy endpoint interpolation, monotonicity and bounds. 94 opaque gradient columns in the 48-sample fixture share Surface endpoints and adjacent overlaps are ≤0.21 px.
- XML place files parsed and embedded source round-tripped exactly.
- Engine geometry reconstructions are explicitly **not screenshots**: they use logged Roblox absolute coordinates, colors, rounding, rotations, text bounds and gradients, substitute font metrics and approximate clipping. Rendered screenshots could not be obtained from the isolated Studio window; physical mouse/touch/gamepad input and exact pixel parity are not certified. No general desktop recording was performed.
- No website functions requiring a browser/OS (real file upload, clipboard bypass, authentication, web services) are implemented. Data, callbacks and fictional examples are local. Apply server-side validation for authoritative gameplay, economy or account state.

## Reproduce

Use the unpacked package directory and [official Luau build](https://github.com/luau-lang/luau/releases). The mock test is not a substitute for Studio.

```sh
python3 build.py
luau-compile --null *.luau
python3 tests/catalog_smoke.py /path/to/luau
python3 tests/run_headless.py /path/to/luau
python3 tests/run_lifecycle.py /path/to/luau
python3 tests/run_drag.py /path/to/luau
python3 tests/run_display.py /path/to/luau
python3 tests/run_overlays.py /path/to/luau
python3 tests/run_demo.py /path/to/luau
texlua tests/chart_smoke.lua
texlua tests/blocks_mock.lua
python3 build_places.py
python3 build_qa.py
```

Open Ethereal_Benchmark_V3.rbxlx in Roblox Studio and Play. The supplied standalone benchmark reports multiple synchronized strategies, next PreRender signal latency (not GPU presentation), initial mounted instances, deferred navigation cost, destruction and Lua heap delta; heap delta is client-wide and GC-sensitive. For cold launch use separate sessions and MicroProfiler. Animations are tested against native TweenService separately from startup timing.

The StudioQA.client.luau appendix is intentionally omitted from normal showcase and benchmark files. build_qa.py creates a fresh isolated QA copy with diagnostic Output; it is never a production dependency or network telemetry.

## V4 added verification
- Chart bounds: 72 gauge cases and 4,984 rotated AABB checks; treemap area proportionality and label containment at six viewport shapes.
- Duplicate same-size chart invalidation: zero new mock Instances; size/data changes still redraw.
- Workflow: add step, pause/resume, hidden ancestors, completion, replay, destruction and no pending local simulation; 8×8 token swatches at narrow widths.
- Showcase chart selector: eleven choices, initial Area mount only, old preview cleanup; Funnel constructor retained for backward compatibility but excluded from showcase.
- Paired V3 FontFix/V4 headless results: Performance_V4.md. Native paired and extended QA results pending; neither headless results nor merely starting Play constitute native proof.

## V7 reference capability audit

Reference cross-check: [official overview](https://ethereal-ui.js.org/components), [business/AI block demos](https://ethereal-ui.js.org/blocks), [Select docs](https://ethereal-ui.js.org/components/select), [SegmentedControl docs](https://ethereal-ui.js.org/components/segmented-control), [Rating docs](https://ethereal-ui.js.org/components/rating), and the [upstream MIT project](https://github.com/EtherealHQ/Ethereal-UI). The project README's documented 58 base components, 12 charts, 22 enterprise/AI blocks and 6 templates are the reference for the 98-route catalog test above. One factory per reference route establishes discoverability, **not every web prop or behavior**. V7 also adds caller-requested controls which need not have an exact upstream counterpart. The audit below compares meaningful behavior, not name counts.

| Area | Reference capability | Native implementation evidence / gap | Verification boundary |
|---|---|---|---|
| Input and actions | Buttons, disabled/loading variants, switches, numeric/text fields, single selection, segmented switching | Native state models, callbacks, TweenService transitions, local portal UI. V7 multiselect extends the existing single-select semantics. | Test value/callback and state; real hardware, screen reader and exact Radix focus behavior are not certified. |
| Picker and rating | Searchable options and metadata; color roles/swatches, custom hex, spectrum and browser eyedropper; half-star rating | Select/Combobox are backed by choices and search portals; color picker supports swatches and validated hex; rating integer-only in V6 baseline. Full color spectrum and half-star parity remain unimplemented in this pass. | No browser EyeDropper capability. |
| Tags, OTP, password | Multi-tag input, PIN boxes, keyboard navigation and secure field masking | Native fields and update callbacks; supported detailed options are in Controls.md. | These widgets do not implement external sign-in; native OS paste/keyboard may differ. |
| Modal/menu/tooltip | Focus-guided dialogs, layered menus, hover previews, contextual controls | Portal mounts, open/close state, clamped bounds and cleanup tested. Native window also has four invisible resize hit zones, maximize/restore and image launcher. | Portal geometry and programmatic tests do not prove physical mouse/touch/gamepad hit testing or browser WAI-ARIA compliance. |
| Table | Filtering, tabs, sorting, bulk selection, column toggles, paging, row detail drawer | Native DataTable supports stateful filters, sort, bulk selection, paging, formatted values, export callback, shared integer column widths. V6 details panel was inline; V7 adds a native right-hand drawer with inline fallback, tested with row replacement and portal cleanup. | Native tests cover headers/cell edges, real text bounds, badge/revenue non-overlap, and horizontal access. No actual external CSV download. |
| KPI/reporting | Responsive trend grid and inline line chart, usage and quota cards | Native persistent 4→2→1 cards, 2px line segments, comparison captions, quotas, compaction callbacks, 12 chart types. | Geometry and deterministic sampling are not pixel-level SVG comparison. No live account metrics. |
| Composer and workflow | Multi-item attachments, model selection, submission, progress timeline, inspected details, citations | Native metadata tiles, progress setters, add/remove/submit, stage/pause/replay, caller-supplied summaries, images/previews and public search traces. | No OS file access/upload, actual agent execution, private model reasoning, or fabricated live sources. Caller must supply data/backend. |
| Board and chat | Kanban category/search/drag/create-task dialog; threaded messages, tool results, code artifact copy | V7 board adds explicit lane movement, literal category/title search, lane filtering and local creation; thread supports messages, expandable tool result and reply. The board uses native menu actions rather than HTML5 drag/drop; V8 adds horizontal/stacked lanes, category filter, create dialog, removal, and optional code artifact copy callback; it still requires user-mediated clipboard handling. | Mock can check local actions and callbacks; real drag behavior requires native pointer test. No OS clipboard bypass. |
| Administrative | Login, profile, RBAC/team controls, billing/security, ledger and approvals | Local forms and callbacks, test data and role/approval state. | Real identity, SSO, 2FA, password changes, payment, role authorization, banking and network services are intentionally not enabled; server owner must authorize every real action. |
| File/copy | Clipboard and device upload | Explicitly select text for native manual copy; caller supplies attachment metadata/progress. | No privileged clipboard or file system hooks. |
| Themes/ecosystem | Light/dark, extensive community palettes, CSS/React/CLI/MCP packages | One dark palette by user request; Luau module, examples and docs. | No React CSS/DOM, npm CLI, external registry or theme browser embedded. |

### V7 evidence rules

- Keep the V6 benchmark report and exact refined showcase unchanged. Compare the final V7 source hash to the V6 refined XML module in the same process, alternating order; separate lazy-first-mount and eager-all-tabs results.
- The existing native QA retains V6 tests for Inter weight roles, responsive persistent KPI cards, sparkline line bounds, table columns, compact buttons, launcher, four corner resize zones, maximize/restore, gauge/treemap, workflow details/preview and composer submission. Native V7 results are pending until the final build is executed.
- Additional factory names and mock constructions must not be described as all upstream props fully implemented. Report failures and unverified capabilities explicitly.

## V8 interactive action and polish audit

A styled control is not automatically a functional action. This audit separates stateful local behavior, caller callbacks, and display-only content. It extends the V7 reference matrix without claiming complete React-prop compatibility or unsupported browser/operating-system functions.

| Component family | What a functional native control does | Evidence required / limitation |
|---|---|---|
| Button, IconButton, CloseButton | Native activation invokes the provided callback only when active, not disabled or loading. Loading displays native indicator; icon glyph and caption have separate geometry. | Mock fires the native Activated signal and checks callback count and disabled/loading guards. Native QA checks layout, active/selectable, loading art and state restoration. A callbackless button is a configurable primitive, not a built-in external action. |
| Switch, Checkbox, RadioGroup, SegmentedControl, Slider, NumberInput | Changes the local value, updates the displayed state, emits OnChanged once; duplicate writes and silent changes do not emit. Slider quantization and min/max apply. | Native state API/callback fixture plus structural click, pointer, and keyboard tests. |
| Input, Textarea, OTPInput, PasswordInput, TagInput, FormField | Edits/normalizes local text, submit or tag callbacks, masks passwords, displays errors. | Native field state/OTP normalization; structural input signals and tag operations. No claim of actual authentication. |
| Rating and ColorPicker | Native visual star fill and optional half-star/readonly; local validated color, hex and HSV input if available. | Test precise half-value callback and half-width native clip; native color state and geometry plus structural pointer tests. Browser EyeDropper is not implemented. |
| Select, MultiSelect, Dropdown, Combobox, CommandPalette, Calendar and DatePicker | Open/close native popup; search/filter and choose values, multi-select limit/disabled/clear, keyboard helpers, date/preset navigation. | Existing native MultiSelect state, filtering, focus-helper and portal tests retained. Actual input signals checked by mock; screen reader/native physical keyboard/touch not certified. |
| Modal, Drawer, AlertDialog, Popover, HoverCard and InfoTip | Opens attached or modal popup, respects dismissal options, disposes old content, calls render/confirm/cancel handlers. InfoTip is a compact 24px action, with delayed hover/focus and a pinned press state. | InfoTip native corner placement, content bounds, pin lifecycle, callback sequence and portal cleanup. Delayed hover and press/outside-dismissal need structural or actual pointer tests. |
| Settings drawer | Actual Compact Navigation setting changes sidebar width; actual Reduce Motion changes the library motion policy; close/reopen preserves session values. Reset and navigation actions use shared local callbacks. | Native fixture changes the actual showcase state, confirms rendered sidebar reflow, reopens to verify persistence then restores previous state. Structural demo tests fire reset/navigation buttons; no claim of physical mouse click. |
| DataTable, chart timeframe, Kanban and workflow | Stateful sorting/filtering/selection, details drawer, chart timeframe change and redraw, board movement/create/search, workflow add/pause/inspect/replay. | V7 native state, geometry, row replacement/cleanup and callback checks retained; no live network or business action. |
| Profile, billing, security, approval, scheduler and report actions | Local sample form values, local confirmation/draft/notification/state callbacks. | Demo examples must make observable local progress or explicitly state their illustrative purpose. A local callback cannot alter real permissions, payments, accounts or ledger records. |
| Copy, upload, chat artifacts | Select text for user copying; expose attachment metadata and progress; caller binds permitted backend. | No privileged OS clipboard/files access, real upload or private model chain-of-thought; only caller-supplied logs and sample source data. |
| Window controls | Drag, four invisible corner resize, maximize/restore, launcher and profile controls. | Structural pointer capture tests and native geometry/state tests retained. A visual hover style or public method test is not physical pointer certification. |

The final V8 native and paired benchmark results must be recorded only after running the exact integrated sources. Prior V7 test evidence belongs to V7, not V8. Full controls documentation remains in Controls.md, Display.md, Overlays.md, Charts.md and Blocks.md.


## V9 targeted responsive and interaction regression

- Native QA requires six active, nonoverlapping style examples inside the responsive button grid, with no persistent `ButtonActionStatus` node anywhere in the Controls page. Structural activation tests continue to enforce real local draft, refresh, export, details, archive, and review actions.
- Workflow art uses a bounded scaled canvas inside the preview region. Native QA inspects every stage at wide, intermediate and narrow window widths, logs actual native rectangles/scale, and asserts both artwork and its visible descendants remain contained. This verifies geometry, not pixel-identical rendering or physical pointer input.
- Earlier V3–V8 regression and benchmark evidence remains scoped to its exact source.
- Linked showcase widgets now require actual preview changes (visibility, opacity, density, date range, color), half-rating, local workspace role/duplicate, and confirmation-based edit/archive tests. Workflow additionally verifies pinned-stage/follow-active behavior, token breakdown compaction/expansion, and task add/move/remove updates. Native state assertions complement structural Activated tests.


## V10 continuous chart hover and centered search

Native QA obtains two measured source-point positions and compares exact endpoints, quarter/mid/three-quarter values against the independent two-point monotone cubic smoothstep fixture; checks native marker/crosshair alignment and popup bounds; moves 120 times between source samples and checks stable object identities and no tracked GUI instance or connection growth. Hover must not trigger a select callback; discrete selection must emit the original data value. Tests are public API/native geometry checks, not physical input simulation.

Quick search checks actual header and trigger rectangles at 1240, 900, 560 and 480 requested widths and real maximized/restored sizes; asserts the trigger is immediately beside the profile avatar with 8px gap whenever visible, appropriate text or icon mode, no overlap with title/breadcrumb/account/controls/drag strips, and inactive drag strips in maximized state. The command popup itself must center in the safe screen overlay with minimum inset, even when its window is dragged to an edge; actual popup and screen rectangles are logged. Structural drag tests independently verify signal-driven pointer paths. Earlier V3–V9 checks retained.
Button Variants is checked against the **actual entire card, body, header and scrollable page**, not just button-relative grid geometry. At three widths QA logs card/grid/body/canvas rectangles, requires bottom padding, all six nonoverlapping buttons, measured row span and no overlap with adjacent page siblings; the removed status node must stay absent.

The actual Overview `Top accounts` showcase verifies all 15 fictional records across three real 5-row slices, first/last account identities, Previous/Next edge-disable behavior, filter/query/reset and filtered partial page, plus equal toolbar button dimensions and 6px gaps, equal pager arrows and no overlap at three native widths. Workflow QA covers selectable Dot/Spinner modes, real native rotation over time, static reduced motion, paused/hidden/complete stop, no repeated UI creation, destroyed motion-observer cleanup, and synchronization with the actual showcase selector. Board checks actual task/card action and compact move selector art containment at three responsive widths.
Brand/tab image configuration is validated for Roblox asset ID/content URI mapping, external URL rejection without overwriting, expanded/collapsed icon containment, and lazy default-mark reset (asset availability not guaranteed). Native window fixture tests transition outline creation/cleanup, immediate final geometry and exact restore, rapid interruption, reduced-motion cancellation, hide, confirmation cancellation/confirmation, once-only close callback and opt-out destruction; structural tests exercise actual Activated pathways.

Function-level search is exercised before hidden showcase tabs are visited: three actual function paths/keywords, rendered result labels/breadcrumbs, selected page, real scroll position and unchanged unrelated lazy tab state. A separate initial metadata-only registration fixture asserts no resolver invocation, target page construction only when requested, explicit focus selection and scroll, one callback, disabled guard and idempotent removal. Native query text mutation and public activation are not physical pointer interaction; structural click tests exercise the result-button callback. Collapsible groups now have a native row-identity and zero-allocation/listener-delta check on collapse/expand, and a nonempty keyword search reveals a matching collapsed group without overwriting stored collapse preference.

The expanded native icon catalog verifies 35+ names, defensive-copy enumeration, unknown-name rejection, and representative Terminal tab/Shield button native artwork geometry.


## V11 sidebar and chart polish

The sidebar has no hover paint registration. Native QA checks only the selected tab's marker, observes position motion, rapidly interrupts it and requires the same transient ghost, verifies reduced-motion/collapse/hide snap and no retained instance or tracked connection growth. Structural signals separately verify no hover highlight.

V11 ring/radar/heatmap/candlestick fixtures test actual native geometry at wide/narrow layout widths: centered ring value/caption block, rotated arc and radar bounds, labeled multi-series axes, all heatmap cells with nonoverlap, exact existing candlestick close and no interpolation.

**Updated popup placement requirement:** the search trigger stays eight pixels beside the profile avatar; its popup now centers on the draggable/resizable window, clamped to the safe overlay inset. The QA fixture verifies the live popup rectangle vs actual window and overlay rectangles at each size and after the still-open window moves/resizes. Standalone command palettes retain screen-centered defaults.

V11 perceptible window transitions are sampled at 120 ms (actual minimize size must be strictly between full and 48px launcher, maximize size/position must still be in motion), then allowed 400 ms for completion. Close confirmation uses the current movable window's centered/clamped rectangle and is checked both resized/moved and maximized before cancel/confirm; reduced-motion interruption and once-only callbacks remain required.

## V12 actual window entrance and exit

Native QA samples actual Root.Position at 80 ms during size-stable opening, confirmed close, interrupted/reopened close and final dismissal; checks logical IsVisible versus rendered Root.Visible, temporary noninteractive-input shield, exact stable rest position and actual final cleanup, one callback per confirmation, delayed DestroyOnClose, and reduced-motion immediate visibility. The same full chart's actual plot dimensions and descendant identities are checked throughout hide/reopen to catch chart rebuilds from animated layout. No physical input claim; corresponding signal/callback paths are structural tests.
V12 palette arrow alignment: actual group header, explicit label and disclosure/result glyph rectangles checked at 420/260/170px popup widths, with identical 20px slots at four-pixel trailing gutter and no label intrusion. Dismissal QA also verifies visibility-lock attribute, full-window shield coverage, inactive tab controls, rejected underlying search and repeat-close requests, and restoration of control interactivity on reopen.
V12 chart coverage adds grouped bar comparison (6 nonoverlapping columns, exact two-series values), stepped depth (buy/sell sides around the midpoint and exact source cumulative records), true-ratio funnel progress cards, and gauge critical-status/capacity readout at two native widths. V11 donut/radar/radial/heatmap and candlestick regressions remain intact.

V12 sidebar lifecycle QA distinguishes pure repeated navigation (zero cumulative GUI creation, zero live/connection growth) from hide/reopen animation (exactly two intentionally temporary input shields). After interrupted close and full opening settle, both shield instances and closing descendant listener must be gone, cumulative creation delta exactly two, and live instance/connection counts exactly restored. Both phases log complete metrics.

## V13 live parity and fullscreen backdrop

See Fidelity_V13.md for freshly retrieved official directory/demo inventory, explicit gaps and platform distinction. Native QA checks zero-double-tint four-strip fullscreen companion for Modal/AlertDialog/Drawer/CommandPalette, noninteractivity and exact read-only native inset partition, safe modal shade/card unchanged, no companion on nonmodal/pass-through, resolved cleanup and unchanged CoreGui enabled state via read-only queries. Modal preset widths/top placement verified against viewport-clamped public-reference mapping. V13 segmented OTP tests real TextBox paste/change and complete callback, leading zero, clear/silent setter and native responsive cell geometry; currency amount input checks real formatting, currency validation/preset state and bounds; progress tests large/circular actual ratio/caption and 24 arc segments. Native geometry/API is separate from physical interaction and visual parity.
Actual Overview toggle is exercised through its native SegmentedControl state/callback, switches real Bar/Area chart handles, preserves 30D timeframe, enforces exactly one chart instance and same-mode reuse, then restores the original period. Badge/chip/kbd representative semantic tint/state/size checks and repeated variant updates require zero extra GUI allocation or tracked listeners.

## V14 developer palette, native shortcut bindings and popout views

V14 palette QA starts with partial hex initialization and verifies a live update to semantic surface/text/primary roles, visible button icon/caption and enabled switch, and actual area-chart gradient composite endpoint colors without replacing the gradient or its parent. Metrics must show no new GUI instances or connections; one intentional update writes colors, repeating identical input produces zero writes/events. Invalid token/value changes are atomic, palette getters return defensive copies, and reset restores the default dark tokens. Structural tests exercise actual hover/press state events and dependency-scoped observers separately from native programmatic checks.

Native keybind fixture requires a single shared router for two controls, separate nonoverlapping toggle and capture/clear hit regions, canonical Mouse1–3 assignment and display, conflict/reserved-key rejection, silent reassignment, explicit capture takeover/cancel, ancestor visibility and toggle-disable cancellation, clear/reset, repeated capture lifecycle with zero tracked allocation/connection growth, and removal of the last router on destroy. Assignment must not itself toggle the control. Native Studio checks do not synthesize hardware events; structural signal tests exercise actual activation/release and input suppression, including typing, held/repeated, processed and hidden/locked inputs.

The popout suite uses opted-in source tabs with independent builders/model context. It verifies source content identity/state and selected tab remain untouched; exactly one detached single-tab window and full-width body; repeated popout reuses the exact child with no allocation; disabled and unrelated tabs remain lazy; source hidden while child remains visible; focus explicitly moves between windows and the child search opens only its own palette; close cancel/confirm, source focus restore, hidden-tab detached-only rendering, and source destroy cascading child disposal. Window and tab Focus/GetFocusedWindow and search API calls are native programmatic checks, not physical clicks. Structural tests verify actual pointer and shortcut route where applicable. The selected-row sidebar stripe must match the entire gray row height and flush left edge, not hang outside; the moving ghost keeps full height and horizontal alignment. Collapsed selection marker remains hidden and resize/restore tests retain exclusive selection.

## V15 independent motion, native account menu and real shortcut diagnostics

Motion native QA tests inherited/default/overridden per-action configuration; strict validation and defensive copy; independent action selection; actual native horizontal Slide entrance/exit and launcher slide with stable target size; Outline intermediate geometry; instant restore/unmaximize; uninterrupted no-op/unrelated patch; changed in-flight action settle; duration/distance clamps and zero duration; invalid construction before allocations; reduced motion and legacy opt-out; close callback exactly once. All V12/V14 tests retained. Structural motion suite separately covers all 18 action/style combinations using explicit mock tween completion; not a claim of native timing.

Native avatar menu QA checks actual local Roblox identity without logging personal names, no invented role when unset, optional caller role display, real action row/icon/label/arrow geometry, keyboard focus navigation skipping disabled, opening/closing focus and exact resource cleanup, existing modal exclusion, and hide cleanup. Application-level actual Appearance/Shortcuts callbacks select and scroll to real showcase controls; honest local-only Session information; actual motion preview inherits the chosen configuration, reuses and destroys its own window. Native tests call public/application callbacks, not fake hardware; the structural profile and demo suites exercise actual Activated, Escape/outside, disabled and routing behavior.

The optional V15 Studio-only shortcut coverage distinguishes programmatic menu opening from genuine hardware action delivery. Main QA verifies F4 configuration and aggregate opt-in/defensive-copy semantics without simulating physical success. For a focused user-approved retest, generate `python3 build_shortcut_probe.py` and open **Ethereal_V15_ShortcutProbe.rbxlx** (not the main QA place) in Studio, Play, click the game rendering area, and physically try Ctrl+K then F4. Output starts with `ETHEREAL_SHORTCUT_PROBE_READY`; for 60 seconds the probe reads and prints changes to recognized action aggregate counters, focused window, and whether search is open. It installs no raw keyboard listener, logs no typed content, does not override Studio or CoreGui bindings, and never injects input. If Ctrl+K delivery remains zero while F4 is delivered, the experience never received the Ctrl+K action; Studio's own shortcuts may intercept it. If delivered but blocked, the recorded aggregate reason identifies the action guard; no inference of successful physical input from native programmatic tests. Normal showcase and standard QA do not append this diagnostic polling tail.

## V15 exact source native result

Exact scoped native Studio QA passed 137/137 factories with all extended assertions passing and zero runtime issues. Production module SHA-256 0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453, 482,024 bytes. Ten-round native startup fixture: eager median/p95 38.1154/45.2262 ms (726 objects), lazy 9.6281/10.4205 ms (231 objects), and content 9.9338/12.2119 ms (246 objects). Lazy median is 74.74% lower and initial objects 68.18% fewer than eager on this same fixture. Equal-work V14/V15 structural benchmark: 680 measured mounts, identical startup descendants and connections across all five fixtures, mixed timing results. No universal speed, FPS or rendering claim.

Combined QA/probe place source digest dc734cb394d5bbb717f63df46be62829ecff6dddbc16fbe3eb049fcf58d6e2ab (765,928 bytes); generated artifacts are not included in this source archive. Physical shortcut probe is a separate user-approved test, not asserted by the programmatic native QA.

**Physical shortcut status:** The user reported satisfaction after changing a Studio setting. No independent physical shortcut counters were captured, and it is not established whether Ctrl+K now works. F4 is a configurable Studio fallback, not independently hardware-verified. Use the visible Quick Search button if a host shortcut is intercepted.

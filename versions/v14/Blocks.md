# Dashboard blocks and templates

Call `ui:Name(parent, options)` with a Roblox GUI container; omit options for defaults. All return a handle with `Root` and `:Destroy()`. Optional `Title=false` removes the heading on most blocks. Blocks use content height and parent width: mount long dashboards inside an automatically sized scrolling canvas. Pass arrays in display order. Callbacks run locally, not on any service. No real credentials, invitations, 2FA changes, charges or trades are performed.

| Block | Options; result / operations |
|---|---|
| Sidebar | `Items={ {Id,Label,Count?,Children?}, ... }` or strings; `Collapsed`, `OnSelect(id)`. `:SetCollapsed(bool)` controls link visibility. |
| HeaderNavbar | `Breadcrumbs={"Workspace","Overview"}`, `OnSearch(text)` (Enter), `OnNotifications()`, `OnProfile()`. |
| StatCard | `Value,Trend`; `:Set(value, trend)`. Metric label comes from Title. |
| MetricGrid | `Items={ {Title,Value,Trend}, ... }`. Responds to container width with one, two or four columns. |
| DataTable | `Columns={{Key="Amount",Label="Amount"},...}, Rows, IdKey="Id", PageSize=8, OnOpen(row), OnSelection(id, selected, row)`. Header buttons toggle stable ascending/descending numeric or textual sort. Search matches rendered fields. Check one or more rows across pages; selected records keep their IDs. `:Sort(key), :SetRows(rows), :SetQuery(text), :GetSelection()`. Replacing data resets selection. Supply stable unique IDs. |
| FilterBar | `Items={"Active","Pending"}, OnChange(selectedMap)`; independent selectable filters with `:Reset()`. Wire callback to data table to apply your domain rules. |
| ProfileForm | `Values={Name,Timezone,Bio}, OnSave(values)`; `:GetValues()`. Fields available in `Fields`. |
| TeamMembers | `Items={{Name,Role}}, Roles={"Member","Editor","Admin"}, OnRole(name,role), OnInvite(name)`. Buttons cycle through roles. |
| SecuritySettings | `Enabled, Sessions={"Device A"}, OnToggle(enabled), OnRevoke(name)`. Demonstration only. |
| BillingCard | `Plan,Detail,OnManage()`. The callback may open your own screen. |
| LoginForm | `OnContinue()`. A Roblox-session continuation UI rather than a web password form. |
| PromptComposer | `OnSubmit(text)`; `Input` is the TextBox. `:Submit()` rejects whitespace, clears on success. No LLM calls. |
| AgentProgress | `Stages={"Queued","Working","Complete"}, Stage=1, OnPause(paused)`. `:SetStage(index)`; `Paused` represents UI intent; opt-in `Simulate=true` activates the local staged demo. |
| TokenUsage | `Used,Limit`; `:Set(used,limit)`. Meter is clamped; no billing/network usage read. |
| KanbanBoard | `Columns={"Backlog","Doing","Done"}, Items={{Id,Title,Column}}, OnMove(id,column), OnAdd(item)`. Accessible Move button cycles columns; local task entry. |
| AIChatThread | `Messages={{Role,Text,ToolResult?}}, OnSend(text)`; `:AddMessage(record)` appends caller-provided responses, optional tool output is expandable. |
| ApprovalWorkflow | `Items={{Id,Title,Status="Pending"}}, OnDecision(id,"Approved" or "Declined")`. Decisions are single-use per mounted row. |
| TransactionLedger | DataTable over `Date,Memo,Amount,Status`, with the same selection, drill-in, sort, search and paging APIs. |
| OrgDirectory | DataTable over `Name,Role,Team`. Provide staff records as Rows. |
| EventScheduler | `Events={{Date="2026-12-29",Title="Review"}}, OnAdd(event), OnRemove(event)`; `:AddEvent(event)`. Day-sorted agenda. Input checks ISO shape, not calendar validity; no external invites. |
| SystemHealth | `Items={{Name,Status,Usage?}}, OnAcknowledge(name)`; `:Set(items)`. Usage is 0–1. Set Status to Alert for acknowledgement controls. |
| NotificationCenter | `Items={{Id,Title,Read?}}, OnRead(id,read), OnDismiss(id)`; `:Add(record)`. Dismiss removes local entry; unread can be toggled. |
| PageHeaderBar | `Title,Description,Actions={{Label,OnClick}}.` |
| ProgressMetricCard | StatCard plus `Progress` in [0,1], `:SetProgress(n)`. |
| AppShell | `Sidebar,Header` are option tables for child blocks. `Render(body,handle)` builds client content; exposes Body, Content, Header and Sidebar. |
| InteractiveShell | `Pages={{Id,Label,Render=function(body,shell)...end}}, InitialPage, OnNavigate(id)`. `:Navigate(id)` returns success. Pages mount on first visit and retain state. |

## Recipes
Each template takes a title and named option tables for child blocks. Child handles are available at `template.Blocks[name]`.

| Template | Named blocks |
|--|--|
| AnalyticsDashboard | Metrics (MetricGrid), Activity (DataTable) |
| CustomerDirectory | Metrics, Customers (OrgDirectory) |
| WorkspaceSettings | Profile, Team, Security, Billing |
| AIAgentCommandCenter | Agent, Usage, Chat, Review |
| FintechTradingDesk | Metrics, Ledger, Health |
| CRMDealPipeline | Pipeline, Contacts, Schedule |

```luau
local dashboard = ui:FintechTradingDesk(parent, {
    Title = "Desk overview",
    Ledger = {
        Rows = {{Id="demo-1", Date="2026-12-29", Memo="Example transfer", Amount=75, Status="Pending"}},
        OnOpen = function(row) print("Opened", row.Id) end,
    },
    Health = {Items = {{Name="Feed", Status="Healthy", Usage=0.28}}},
})
dashboard.Blocks.Ledger:SetQuery("transfer")
```

Domain-specific datasets are supplied by the caller. Tables create GUI rows only for the current page (up to 200), but scan and sort matching data in memory. Paginate large server datasets before forwarding them. Blocks are native adaptations, not pixel/feature-identical React ports: hover/drag affordances can become click/touch controls, agenda replaces calendar grid, session-aware login replaces email/password, and real third-party connections and persistence are deliberately not included.

Additional composition: Sidebar accepts `Workspaces`, `OnWorkspace(name)`, `Account` and `OnAccount()` and filters page labels as you type. PromptComposer accepts `Context`, `Suggestions`, `Attachments={{Name="..."}}`, `OnAttach(handle)`, and `:AddAttachment(record)`; submit receives text and attachment metadata. No filesystem uploads occur. AnalyticsDashboard adds a native AreaChart as `Revenue` and TokenUsage as `Usage`; FintechTradingDesk adds a CandlestickChart as `Prices`. Dashboard default records are fictional, opt out by passing empty Rows/Items/Messages/Data.

## Enhanced agent and table widgets
These are native component equivalents based on the dedicated reference pages [composer](https://ethereal-ui.js.org/blocks/prompt-composer), [agent workflow](https://ethereal-ui.js.org/blocks/agent-progress), [token usage](https://ethereal-ui.js.org/blocks/token-usage), and [data table](https://ethereal-ui.js.org/blocks/data-table).

- **PromptComposer**: `Models={"Gemini","Claude","GPT"}`, `SelectedModel`, `OnModelChange(model)`, `:SetModel(model)`; attachment records `{Id?,Name,Kind?,Size?,Progress?}` where progress is 0–1 and Size is a display string. `:AddAttachment(record)` returns an ID, `:SetAttachmentProgress(id, fraction)` updates the existing tile, and `:RemoveAttachment(id)` removes the tile. Optional `Presets` create menu options, and `OnAttach(handle,kind)` allows your own asset-selection UI. `OnRemoveAttachment(id)`, `AutoSync`, `OnAutoSync(bool)`. Submission emits `OnSubmit(text,attachmentMetadata,model,autoSync)` and clears input/attachments. Model selector cycles options via click. Not a file uploader or AI client, and there is no filesystem access.
- **AgentProgress**: Stages can now be records `{Title,Duration?,Detail?,Status?}`; choose a stage row to inspect caller-provided public logs with `:Inspect(index)` and `OnInspect(index,record)`. `:SetPaused(bool)`, `Paused`, `OnPause(bool)` are controlled UI intent. `Variant="search-stream"` mounts CommandSearchStream; all other variants display public stage status/details, never private AI reasoning.
- **CommandSearchStream**: `Results={{Title,Category?,Source?,Detail?}}, Query?, Latency?, QueryCount?, Trace={{Title,Status?,Duration?}}, MaxVisible=30`; search filters supplied text, category and source labels. Enter emits `OnSearch(query,handle)`, result activates `OnSelect(record)`, source activates `OnSource(source,record)`. `:SetResults(records,latencyMs,queryCount)`, `:SetQuery(text)`, `:AddTrace(publicEvent)`. Last 50 trace rows retained. No external searching or invented timings. UI is bounded to at most 100 rendered matches.
- **TokenUsage**: `Segments={{Label,Value,Token?}}`, `Limit`, `ContextLabel`, `PlanName`, `PlanStatus`, `Variant="context-only" or "limits-only"`, `Quotas={{Label,Usage,Reset?}}`; Usage is 0–1 and Reset is supplied display text. `:SetSegments(segments,limit)`, `:SetQuotas(quotas)`, `OnInspectSegment(record)`, `OnCompact(bool)`. Context compaction is caller-controlled; the component doesn't erase any data or calculate usage. `:Set(used,limit)` remains supported.
- **DataTable**: status filter button cycles `Filters` (default All/Active/Trialing/Past Due), filtering field `FilterKey` defaults Status. `:SetFilter(label)`, `:SetColumnVisible(key,bool)` (at least one column stays visible); header checkbox toggles all rows on this page; sortable headers show direction; first visible field activates `:Open(row)` for an inline native details panel and fires existing `OnOpen(row)`. Export stores filtered/sorted rows and visible columns on handle `LastExport` and calls `OnExport(rows,columns)`; no disk writes. This uses inline details instead of a responsive web drawer, and no external avatars or browser downloads.

## V2 visual-density refinement

The native blocks now use quieter charcoal panels, fine token-linked outlines, compact typography, status pills and functional hierarchy instead of uniformly full-width button stacks. Header search, breadcrumbs and icon controls share a single strip; the account footer includes monogram and availability dot. Supply `Sidebar.Account={Name="...",Role="...",Active=true,Image="rbxassetid://..."}` for a caller-supplied Roblox asset; the block does not look up other users or load external imagery. KPI cards accept `Description` and bounded `Sparkline={...}` data (up to 20 bars). MetricGrid adapts between one, two and four cards, increasing row height for descriptions instead of clipping text. Table rows receive visible selection shading, separator rules and status badges. Composer file-type badges and primary Run agent styling, workflow status colors, and token legend dots improve readability. These are reference-inspired layout refinements, not a measured screenshot-equivalence claim.

QA follow-up: MetricGrid cards use uniform explicit row heights derived from optional description/sparkline content, avoiding initial auto-sizing ambiguity and clipped card rows. Long KPI headings and descriptions wrap; four columns activate at wider desktop widths. DataTable headers and cells share weighted column widths (custom `Columns[i].Weight` supported, first column defaults to 1.6 and others 1), selected rows remain visible, row controls vertically center, and transparent table/navigation buttons no longer carry opaque outlines.

### QA2 visual refinement

The QA2 reconstruction highlighted clipping within the KPI card and use of the entire visible workflow area by two oversized attachment rows and three large suggestion rows. Composer now places model/attachment controls together in its header, renders 82 px file tiles in a native responsive grid (one, two or three columns according to width), includes compact file-type icons and remove buttons, and organizes suggestions into responsive chips. A completed attachment uses green progress fill; pending progress remains blue. Input text is top aligned, wrapped, and the validation hint only consumes space after an invalid submission.

KPI title rows reserve 64 px for the trend chip and wrap the remaining title; card heights reserve sufficient room for heading, number, description and sparkline. Table filters render direct tabs for up to five choices and cycle larger lists, with columns/export alongside; the workflow step timing and status appear in a right-aligned column, pause shares the progress header, and quota reset/percentage align alongside their labels rather than on separate rows.

Remaining reference differences: native attachments are metadata tiles (no local device browser/file picker); the model selector cycles supplied choices; table record details use an inline expansion rather than a web slide-over. These widgets follow semantic colors and native input behavior; they do not reproduce web fonts, browser keyboard/focus semantics or every CSS animated effect. Structural mock tests and Luau compilation pass, but refreshed Studio rendering is needed to establish visual parity and timing.


## V3 dashboard layout

DataTable uses a shared column model for header and rows; an invariant 36px selector slot and 30px details slot surround the flexible columns. Each column accepts `MinWidth`, `Weight`, `Align="Left"|"Right"`, and `Format(value,row)` for presentation. Numeric values right-align by default and still sort numerically; status pills are 20px tall with bounded width and ellipsis. Long account names and email addresses are separate truncated lines, with the full record accessible in the details panel. Narrow windows scroll the data horizontally without squeezing the pills into revenue or action cells. Filtering, column visibility and export remain accessible in a compact toolbar; its search goes onto a separate line under 350px. Pagination uses small arrow buttons. MetricGrid removes duplicate enclosing padding and uses uniform cards with explicit 8px gaps. PageHeaderBar uses compact action buttons and reserves a separate row on narrower widths.

Design sources: [IBM Carbon table guidance](https://carbondesignsystem.com/components/data-table/usage/) for toolbars and record-detail disclosure; [shadcn dashboard](https://ui.shadcn.com/blocks#dashboard-01) for shared gutters and dashboard hierarchy. Native geometry is inspired by those references, not a claim of identical rendering.

## V4 interactive workflows and usage widgets

- `AgentProgress`: opt into a local staged simulation with `Simulate=true`. Each stage may specify `Seconds` (0.3–120, default 2.4) or use the component's `StepSeconds`. The compact Pause/Resume button freezes elapsed progression, Replay restarts from stage one, and + appends a follow-up review checkpoint. `:AddStage({Title,Detail,Seconds?})` also accepts custom steps (maximum 100). `:Advance(seconds)` lets a caller manually advance the simulation, `:SetStage(index)` jumps to a stage, and `:Inspect(index)` displays public sample details. State includes `StageCount`, `StageProgress`, `Progress` (0–1), `Paused`, and `Completed`. Optional callbacks: `OnAddStage(record,index)`, `OnStageComplete(index,record)`, and `OnComplete()`. No actual network, agent requests or real workflow execution occurs. Without Simulate the caller controls progression. Simulation only ticks while its GUI is parented, visible and enabled; pause, hide, completion and destroy stop progression. Short native tween transitions honor the reduced-motion setting. The deterministic tests exercise a mocked delay queue, not Roblox rendering.
- `TokenUsage`: separate context label and compact numeric summary, 8px segmented meter, fixed 8×8-pixel legend swatches and a right-aligned compact value column. Long labels truncate inside their own available width. Real token billing remains caller-supplied.


V4 native KPI reflow correction: MetricGrid has explicit root and holder heights and single-level card positioning, no nested automatic-size/list cycle. Card objects persist across width changes, with 1/2/4 columns and exact 8px gaps horizontally and vertically. This directly addresses containment failure observed in the native Studio geometry test.

## V5 polished selection and workflow details

DataTable renders a 16×16 rounded-square visual checkbox within a 24×24 native button; partial selection is a minus indicator, full selection a check. Row selection IDs, filtering, paging, and header/body grid geometry are unchanged. Optional `Rows[i].Initials` (caller-supplied) or `Rows[i].Avatar` (Roblox asset URI) displays a small account avatar; omitted metadata means no avatar, not an invented person.

AgentProgress now supports public stage metadata `Summary`, `Detail`, `Log`, `Timestamp`, `Duration`, `Icon`, `Image`. Selected stages display a rounded inspection card with artwork tile, title, dynamic current/queued/completed state, optional timestamp, and summary. `Image` accepts only Roblox asset schemes (`rbxassetid://123` or `rbxasset://...`); otherwise the native icon remains visible. Asset availability is determined by Roblox at runtime; this library makes no HTTP requests. Use Summary for the brief activity and Detail for expandable public logs. If Summary is omitted, Detail is shown directly; supply Log for optional expanded text. `:Inspect(index)` and `:SetDetailExpanded(value)` update selection and disclosure; `OnInspect` and `OnDetailExpanded(bool,index)` notify caller. No simulated workflow claims to execute real agent work.

V5 status pills are reduced to 18px high while preserving their cell width constraints.

For richer native previews, provide `stage.RenderPreview(parent,stage)`. The callback mounts your local illustration in a clipped 100px-high frame; only a stage change remounts it, never a simulation tick. Any created native components should be parented to the supplied frame for cleanup.


## V6 reference-measured dashboard refinement

StatCard uses Ethereal default dark card/border tokens, 14px radius, responsive 12–20px insets, 12px medium title, 24px semibold metric, 11px comparison and low-opacity semantic trend badge. Native 2px line segments replace the old sparkline bars; plot width adapts up to 104px. The 16px MetricGrid gap and wide 172px card height reflect measured reference layout; tighter Roblox columns use 124–154px heights and move the sparkline below when needed. Persistent card instances and explicit enclosure dimensions are retained. `HigherIsBetter=false` flips success/danger for inverse metrics such as churn; `TrendTone="Success"|"Danger"|"Muted"` overrides the semantic color only. `ProgressMetricCard` retains an independent progress track below the explicit card content. PageHeaderBar uses 18px semibold title/12px subtitle and removes redundant divider. DataTable retains stable checkbox slots, aligned revenue and constrained 18px badges while adding 16px outer padding, quieter row/header separators, compressed account type and borderless ellipsis.

Primary style reference: [Ethereal stat cards](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/stat-cards.tsx), [Ethereal app shell and page header](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/app-shell.tsx), [Ethereal data table](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/data-table.tsx).

Native Studio follow-up: DataTable now rounds a single shared cumulative column-edge sequence to integer pixels, deriving each cell width from adjacent edges. This avoids independent affine-position/size rounding in Roblox UDim and preserves fixed selector/action slots at every resize; header/body remain aligned. Exhaustive model check covers every integer viewport width 220–2400 with fractional weights and minimum widths.

Maximize-width regression: the explicit metric grid still has four columns and 16px spacing up to 2400px, and individual metric cards keep plot width capped at 104px and badge width capped at 70px rather than scaling those graphics to fill extra-wide cards. Table column edges are exact at 2181 integer viewport widths (220–2400); toolbar controls remain contained and non-overlapping in seven narrow-to-wide fixtures. No additional production changes were required for maximize geometry.

## V7 dashboard and workflow quality refinements

DataTable now defaults to a lazily mounted native right-side Drawer for inspecting a row. The drawer displays caller-supplied record fields and honors their Format function, reusing the same programmatic anchor; closed records allocate no drawer instances. `:Open(row)` opens and notifies the existing callback, `:CloseDetails()` closes; `DetailsMode="Inline"` preserves the previous inline behavior. The table itself keeps exact integer column boundaries, fixed selector and action slots, semantic status pills, horizontal scrolling and existing selection/sorting/paging behavior. Wide toolbars cap search width at 256px as in the upstream [DataTable](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/data-table.tsx). Programmatic SetQuery redraws immediately. Native portal behavior is tested separately from the structural mock.

KanbanBoard now supports direct local column movement with native Select controls, search across titles/categories/descriptions, column filtering and task creation. APIs: `:Move(id,column)`, `:Add(record)`, `:SetQuery(text)`, `:SetLaneFilter(columnOrNil)`, `:GetItems()`; OnMove and OnAdd callbacks receive local model updates. Caller records may carry Category and Description. The compact native implementation keeps stacked columns rather than claiming drag-and-drop or remote persistence; no fake backend calls. Workflow existing local simulation, art previews, and details remain intact, with a subdued header separator as in [upstream AgentProgress](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/agent-progress.tsx).

## V8 reference-inspired action parity

[Official Kanban source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/kanban-board.tsx) motivates the new parallel visual lanes, compact status/priority metadata, native direct lane selector and left/right movement controls, remove action and validated task-create dialog. Native lanes stack below 540px, display horizontally at wider widths and scroll horizontally when minimum lane widths require it; actual cards retain independent explicit geometry. Supply Columns as labels or Id/Label records and Tasks with Id,Title,Code,Category,Priority,Description,Column. The API retains Add/Move/GetItems, and adds Remove(id), SetCategoryFilter(categoryOrNil), OpenCreate(). Callbacks OnAdd/OnMove/OnRemove update only local state. Task creation uses in-place column and priority choices inside the modal to avoid opening an overlapping portal. Physical drag-and-drop is not claimed.

[Official AI chat source](https://github.com/EtherealHQ/Ethereal-UI/blob/main/packages/ui/src/blocks/ai-chat-thread.tsx) informs role-specific bubbles, timestamps/model labels, lazy expandable ToolCalls and CodeArtifactCard. Supply ToolCalls records with ToolName,Status,DurationMs,InputSummary,OutputJson; ArtifactTitle/ArtifactCode or Artifact with Title and Code. API: SetToolExpanded(messageIndex,toolIndex,bool), SetArtifactExpanded(messageIndex,bool), RequestArtifactCopy(messageIndex), GetMessages(). The preview is a read-only native TextBox in a scrollable region (up to 24,000 bytes). When caller provides OnCopyArtifact(code,title,index), Copy dispatches the full string; otherwise Select code focuses/selects the native preview for the user's copy gesture. Roblox provides no clipboard setter; no copy success is claimed. No network/agent activity is implied. TokenUsage now includes an optional native InfoTip (ShowInfo=false disables it), with explanatory local-data semantics.

## V9 targeted workflow preview and real local actions

WorkflowPreview is a full-column layout region containing a centered, clipped WorkflowArtwork canvas. RenderPreview(parent,stage) now receives that stable artwork canvas, not a full-column rectangle. Default authored size is 280×100 pixels; PreviewWidth/PreviewHeight on the stage or handle may override within 120–480 by 60–240. WorkflowArtworkScale is a native UIScale capped at 1, so the art keeps its intended proportions, scales down only when the column is narrow, and has an 8px inset rather than becoming a stretched banner on wide displays. A valid stage PreviewImage Roblox asset URI may supply a fit-mode image instead of RenderPreview; the existing small Image/Icon still identifies a stage. Changing width never recreates the artwork. A stage without an illustration removes the previous preview; no external URL is loaded.

During simulation, inspecting a different step pins its public details. Follow current step restores the active view; SetFollowActive(bool) and OnFollowChanged(bool) expose the local state. Replay starts at the first step with follow enabled. Repeated inspection of the same stage retains expanded details, while changing stage resets them. The add-stage control disables when its documented 100-step bound is reached. No actual agent execution is implied.

TokenUsage Compact is now a real local view toggle (SetCompacted(bool), OnCompact callback): it hides the token breakdown and Expand reveals it, without modifying context totals, limits, or billing data. CommandSearchStream programmatic query changes no longer trigger duplicate immediate redraws.

### V10 DataTable pagination and toolbar

Pagination is driven by the same filtered and sorted row model as the table. `:GetPage()` returns the current 1-based page, `:GetPageCount()` returns at least one page even when no records match, and `:SetPage(n)` clamps a numeric value to the valid range. `:NextPage()` and `:PreviousPage()` call the same setter; all three return true only when the page changes. Optional `OnPageChanged(page,pageCount)` fires for changed explicit page navigation, not redundant edge clicks. Search changes, status filters, sort changes and new rows reset to page 1; selected row IDs persist as pages change and are cleared on data replacement. Empty results show a zero record range with both arrows disabled.

`handle.Pager` exposes `Root`, `Prev`, `Next`, `Indicator` and `Status` for programmatic inspection; `handle.Toolbar` exposes `Root`, `Search`, `Filter`, `Columns`, and `Export`. The page indicator shows count separately from the result range and selected-row count. The previous/next controls use native chevrons, equal 32px square hit areas at ordinary widths and distinct disabled icon tones. At narrow widths the result summary moves above the compact pager rather than overlapping it. The three toolbar actions have the same 32px height, equal widths (up to 96px), and 6px horizontal spacing. Search stays on the same row at ≥420px; smaller table viewports wrap the toolbar actions into evenly spaced rows. The existing table grid, integer column boundaries, local selection/record drawer and horizontal data scrolling remain unchanged.


### V10 workflow indicator and board alignment

`AgentProgress(parent,{ActiveIndicator="Dot"})` (default) uses a blue ring with a centered dot. Select `"Spinner"` to use a native eight-tick progress spinner. `:SetActiveIndicator("Dot"|"Spinner")` returns false for an invalid mode; `:GetActiveIndicator()` returns the selected mode; `OnActiveIndicatorChanged(mode)` fires on actual change. The two small indicator containers are lazy and reused across stages. Spinner animation is a native repeat tween only while the current stage is active and visible; pause, completion, clipped/offscreen/hidden ancestors, mode change, reduced motion, and destruction cancel it. Reduced motion retains a static spinner. This is visual state, not agent execution.

Kanban task cards reserve a dedicated centered action group with native vector left/right/close symbols. Compact selectors center their caret relative to the shorter actual control bounds; card footer places the move selector on its own line for card widths below 240px. Arrow/delete actions and local task model are unchanged. On wider cards the selector and action group share the same aligned row with clearance.

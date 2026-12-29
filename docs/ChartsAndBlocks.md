# Charts and dashboard blocks — V15 API index

This source-verified companion index covers every chart and dashboard-block factory registered in V15 and the public methods on their returned handles. For full option explanations, design notes, performance evidence and limitations, see [Charts](../versions/v15/Charts.md) and [Blocks](../versions/v15/Blocks.md); those detailed documents include the historical evolution of the implementation. The current behavior below supersedes older wording where they differ. The native APIs adapt the web design; they do not implement React, web browser services, real billing, trading, authentication, or agent execution.

## Common construction

Use a Roblox GUI parent, for example a tab's content or scrolling container. All factories below return a handle with `Root` and `:Destroy()`; `ui:Create("AreaChart", parent, options)` is equivalent to `ui:AreaChart(parent, options)`. Supply your own data and callbacks. Most blocks accept `Title=false` to omit the heading. Destruction removes the mounted native UI; scope remote/server business actions outside this library.

## Charts (12 canonical factories)

All charts have these handle methods:

| Method | Contract |
|---|---|
| `SetData(data)` | Replace dataset and schedule a bounded redraw. |
| `GetTimeframe()` | Current period key, or nil without configured timeframes. |
| `SetTimeframe(key)` | Select a supplied period; false if invalid, true on valid key. Repeated same dataset avoids redraw. |
| `HoverAt(x, y)` | Inspect at plot-local pixel coordinates; true for a valid inspection, false when hidden/no valid data. |
| `GetHover()` | Snapshot of active hover, or nil; see fields below. |
| `InspectPoint(index, seriesIndex?)` | Inspect exact data record, 1-based. Returns true on success. |
| `SelectPoint(index, seriesIndex?)` | Inspect exact data and invoke `OnSelect(record, value, label)`; true on success. |
| `HideHover()` | Clear hover state/readout and transient highlight. |
| `Destroy()` | Release chart and input/palette/hover state. |

`GetHover()` includes `Active, X, Y, Value, Index, LeftIndex, RightIndex, Interpolated, SeriesIndex, Label, Discrete, Boundary, Count, Series`. Series snapshots include `Name, Value, SeriesIndex, Interpolated, Boundary` where available. Optional values depend on chart/inspection mode; do not assume every chart has comparative series. Interpolated area/line readings are estimates, while the selection callback carries an actual supplied record.

Common chart options: `Title, Subtitle, Height, Metric, Trend, Data, Timeframes, DefaultTimeframe, OnTimeframeChanged, OnSelect, AxisFormatter, HoverFormatter, HoverMode`. `Height` clamps to 100–600 px. Series may also be passed via the `Series` option. Axis/hover formatters apply to the relevant axes/readouts; ring value formatting is separately configurable.

| Factory | Representative data/options |
|---|---|
| `AreaChart`, `LineChart` | Numbers or `{label,value}` samples; `{Series={{Name,Color,Data={...}},...}}`. `SeriesName`, `HoverMode="Nearest"` opt-out; default continuous monotone curve. |
| `BarChart` | Single array or comparative Series with `Name,Data,Color`; positive/zero/negative columns; `Color,SeriesName,Unit`. |
| `CandlestickChart` | `{{label,open,high,low,close,volume?}}`; price wick/body and optional volume. |
| `DepthChart` | `{Bids={{price,totalVolume,volume?}},Asks={...}}`, or legacy `{label,value}` cumulative levels. Sort numeric book sides from midpoint outward. `Unit`. Flat single-side array remains available. |
| `DonutChart` | `{{label,value,color?}}`; `CenterMode="Share"` opt-in, `CenterLabel,Unit,ValueFormatter`. Nonnegative total, ring segment and legend. |
| `RadialChart` | Same records; `Max=100,CenterLabel,Unit,ValueFormatter`. Up to five concentric rings. |
| `HeatmapChart` | Matrix `{{1,3,0},{2,5,4}}` or flat values, `Columns,RowLabels,ColumnLabels,Min,Max,Unit`. |
| `RadarChart` | Array or `Series={{Name,Color,Data={...}}}` (also Values); `Axes` or `AxisLabels`, `Min,Max,Color,SeriesName`. Shared scale. |
| `FunnelChart` | `{{label,value},{name,count,DisplayValue?}}`; actual stage count, share and conversion. |
| `GaugeChart` | `Value=78` or first data value; `Min,Max,Thresholds,Unit,StatusLabel,DisplayValue,ValueCaption`. |
| `TreemapChart` | Positive weighted records `{{label,value,color?,DisplayValue?}}`, optional `Unit`; area proportional to supplied values. |

Explicit series indexing: for AreaChart/LineChart, index is within selected series (default first). BarChart with no seriesIndex preserves flat series-first indexing; with seriesIndex it uses category within that series. DepthChart with explicit seriesIndex uses 1 = bid, 2 = ask, level ordered nearest midpoint first. Other charts use their discrete rendered record order. For nonpositive treemap records there is no invented tile. See the linked chart documentation for sample limits, interpolation math and rendering tradeoffs.

```luau
local revenue = ui:AreaChart(parent, {
    Title = "Revenue growth",
    Data = {Series = {
        {Name = "Current", Color = "Chart1", Data = {{label="Jan",value=12},{label="Feb",value=18}}},
        {Name = "Previous", Color = "Muted", Data = {{label="Jan",value=10},{label="Feb",value=14}}},
    }},
    OnSelect = function(record, value, label) print(label, value) end,
})
revenue:InspectPoint(2, 1)
local reading = revenue:GetHover()
revenue:HideHover()

local book = ui:DepthChart(parent, {Data = {
    Bids = {{price = 100, totalVolume = 12}, {price = 99, totalVolume = 29}},
    Asks = {{price = 101, totalVolume = 15}, {price = 102, totalVolume = 24}},
}, Unit = " BTC"})
book:SelectPoint(1, 2) -- actual first ask, not a synthesized price
```

## Dashboard blocks (27 canonical blocks)

All handles inherit `Root` and `Destroy`. The second column lists the public handle operations **in addition** to these. Unlisted actions are native controls/callbacks, not imaginary server operations.

| Factory | Handle methods and notable fields |
|---|---|
| `Sidebar` | `SetCollapsed(bool)`; `Collapsed`, `Selected` (on selection). |
| `HeaderNavbar` | Common handle only; Breadcrumbs, OnSearch, OnNotifications, OnProfile callbacks. This standalone block is separate from CreateWindow's account menu. |
| `StatCard` | `Set(value,trend)`, `Layout(widthPx,heightPx?)` (low-level card geometry; let MetricGrid manage grid cells). |
| `MetricGrid` | Common handle only; Items of StatCard options. Reflows existing cards. |
| `DataTable` | `Open(row), CloseDetails(), Sort(key), SetColumnVisible(key,bool), SetFilter(value), GetPage(), GetPageCount(), SetPage(n), NextPage(), PreviousPage(), SetRows(rows), SetQuery(text), GetSelection()`; `Pager, Toolbar, LastExport` after export, `RecordDrawer` after lazy open. |
| `FilterBar` | `Reset()` (clears selection, calls OnChange). |
| `ProfileForm` | `GetValues()`; `Fields` map Name/Timezone/Bio to native TextBoxes. |
| `LoginForm` | Common handle only; `OnContinue()`. |
| `TeamMembers` | Common handle only; `OnRole(name,role), OnInvite(name)` handle local controls. |
| `SecuritySettings` | Common handle only; `OnToggle(bool), OnRevoke(name)` local display/demo. |
| `BillingCard` | Common handle only; `OnManage()`. |
| `PromptComposer` | `SetModel(model), RemoveAttachment(id), AddAttachment(record), SetAttachmentProgress(id,fraction), Submit()`; `Input, Model, AutoSync`. |
| `AgentProgress` | `SetDetailExpanded(bool), Inspect(index, automatic?), SetFollowActive(bool), SetPaused(bool), SetStage(index), AddStage(record), Advance(seconds), SetActiveIndicator("Dot"|"Spinner"), GetActiveIndicator()`; `Stage, StageCount, StageProgress, Progress, Paused, Completed, InspectedStage, DetailExpanded, FollowActive, ActiveIndicator`. `Variant="search-stream"` returns CommandSearchStream instead. |
| `CommandSearchStream` | `AddTrace(entry), SetResults(results,latencyMs?,queryCount?), SetQuery(text)`. |
| `TokenUsage` | `SetSegments(segments,limit), Set(used,limit), SetCompacted(bool), SetQuotas(quotas)`; `Total, Limit, Compacted, ContextInfo` (optional InfoTip). |
| `KanbanBoard` | `SetQuery(text), SetLaneFilter(columnOrNil), SetCategoryFilter(categoryOrNil), Move(id,column), Remove(id), Add(record,quiet?), GetItems(), OpenCreate()`; `ColumnCount` (layout state). |
| `AIChatThread` | `AddMessage(record), SetArtifactExpanded(index,bool), SetToolExpanded(index,toolIndex,bool), RequestArtifactCopy(index), GetMessages()`; `Composer`. |
| `ApprovalWorkflow` | Common handle only; `OnDecision(id,status)` when a pending row is decided. |
| `TransactionLedger` | All DataTable methods/fields with transaction-oriented default columns. |
| `OrgDirectory` | All DataTable methods/fields with directory-oriented default columns. |
| `EventScheduler` | `AddEvent(record)`; local remove button invokes `OnRemove(record)`. |
| `SystemHealth` | `Set(items)`; local alert acknowledgement. |
| `NotificationCenter` | `Add(record)`; local mark read/unread and dismissal callbacks. |
| `PageHeaderBar` | Common handle only; action records `{Label,Variant?,OnClick}`. |
| `ProgressMetricCard` | StatCard operations plus `SetProgress(fraction01)`. |
| `AppShell` | Common handle; `Sidebar, Header, Content, Body` child handles/frames; `Render(body,handle)`. |
| `InteractiveShell` | AppShell fields plus `Navigate(id)` (true if page exists); lazy Pages with Render callbacks. |

### Important contracts and corrections to earlier design notes

- DataTable searches **raw stringified values in declared column keys**, not the result of a column's Format function. Filtering is case-insensitive against FilterKey (default Status). Format(value,row) affects display/details, and sorting uses actual underlying values. Open(row) defaults to a native right-hand drawer; set DetailsMode="Inline" for older presentation. GetSelection returns a map of IDs to true; selected IDs survive paging, search and sort, while SetRows replaces data and clears selection. SetQuery returns false for unchanged normalized search and true after change. Paging setters return true only on page change; SetColumnVisible returns false if attempting to remove the last visible column. Export is the actual Export toolbar action (not an Export() method), and LastExport contains Rows and Columns. IdKey, PageSize, Filters, FilterKey, per-column Key/Label/Align/Weight/MinWidth/Format and row Initials/Avatar/Email are caller data/metadata.
- StatCard accepts Description, Sparkline (up to 20 samples rendered as lines), HigherIsBetter, TrendTone. MetricGrid's current responsive gap is 16 px, not the earlier 8 px layout.
- PromptComposer attachment add returns ID or false (duplicate ID); remove/progress return false for unknown ID, true otherwise. Submit validates nonblank text, clears the displayed input and attachments, then calls OnSubmit(text,attachments,model,autoSync) with the captured message/attachment metadata. It performs no file transfer.
- AgentProgress Inspect/AddStage/Advance return success or false; SetStage clamps the 1-based stage, resets elapsed and completion, and leaves Paused unchanged; SetPaused updates local paused intent. SetActiveIndicator returns false for invalid mode; Simulate is opt-in local staged presentation. Stage records can carry Title, Summary, Detail, Log, Timestamp, Duration, Icon, Image, PreviewImage, RenderPreview, PreviewWidth/Height, Seconds. RenderPreview receives local artwork Frame and stage. No hidden agent reasoning is exposed.
- TokenUsage values, limit, quota reset labels and context tooltip are caller-supplied. SetCompacted toggles presentation, not actual context compaction. Variant context-only or limits-only can show only one section.
- KanbanBoard option is **Items** (not a Tasks option). Add returns task ID or false (duplicate/empty/max 100); Move/Remove return true or false. SetLaneFilter/SetCategoryFilter reject unknown values. Move selects actual local lane; no drag/drop claim. OnRemove(id,record), OnMove(id,column), OnAdd(record). Add(record,true) is the quiet add path (no OnAdd). GetItems returns an array of shallow record copies.
- AIChatThread AddMessage returns message index or false beyond 100. Tool and artifact indices are 1-based. RequestArtifactCopy returns full supplied string or false; it only calls OnCopyArtifact(code,title,index) if supplied, otherwise focuses/selects a read-only native preview (no clipboard API claim). Optional DefaultExpandFirstTool, ExpandArtifacts. GetMessages returns shallow copies.
- Read-only/display fields such as Root, Toolbar and Input are native objects/handles, not a promise of unchanged internal GUI hierarchy across future versions.

### Composition examples

```luau
local tableView = ui:DataTable(parent, {
    Columns = {
        {Key="Name",Label="Account",Weight=1.6},
        {Key="Status"},
        {Key="Revenue",Align="Right",Format=function(v) return "$"..tostring(v) end},
    },
    Rows = {{Id="a",Name="Sample A",Status="Active",Revenue=2500}},
    OnOpen = function(row) print(row.Id) end,
})
tableView:SetFilter("Active")
tableView:Sort("Revenue")
tableView:SetPage(1)

local composer = ui:PromptComposer(parent, {
    Models = {"Model A","Model B"},
    OnSubmit = function(text, attachments, model, autoSync)
        print(text, #attachments, model, autoSync)
    end,
})
local id = composer:AddAttachment({Name="report.csv",Kind="CSV",Progress=0.25})
if id then composer:SetAttachmentProgress(id,1) end

local workflow = ui:AgentProgress(parent, {
    Stages = {{Title="Prepare",Detail="Local sample"},{Title="Review",Seconds=2}},
    Simulate=false,
})
workflow:SetActiveIndicator("Spinner")
workflow:Inspect(1)
workflow:Advance(2) -- caller-controlled elapsed time
```

## Six named recipes

Recipes return common handle plus `Blocks[name]` containing individual child handles. Pass named option tables to customize each block; omitted fields use local fixture/default data.

| Recipe | Exact child keys (type) |
|---|---|
| `AnalyticsDashboard` | Metrics (MetricGrid), Revenue (AreaChart), Usage (TokenUsage), Activity (DataTable) |
| `CustomerDirectory` | Metrics (MetricGrid), Customers (OrgDirectory) |
| `WorkspaceSettings` | Profile (ProfileForm), Team (TeamMembers), Security (SecuritySettings), Billing (BillingCard) |
| `AIAgentCommandCenter` | Agent (AgentProgress), Usage (TokenUsage), Chat (AIChatThread), Review (ApprovalWorkflow) |
| `FintechTradingDesk` | Metrics (MetricGrid), Prices (CandlestickChart), Ledger (TransactionLedger), Health (SystemHealth) |
| `CRMDealPipeline` | Pipeline (KanbanBoard), Contacts (OrgDirectory), Schedule (EventScheduler) |

```luau
local dashboard = ui:AnalyticsDashboard(parent, {Revenue={Data={12,18,22}}})
dashboard.Blocks.Revenue:SetData({15,24,30})
dashboard.Blocks.Activity:SetQuery("sample")
```

## Registered aliases

The following exact aliases are available in the assembled release. They use the canonical APIs above, not separate implementations:

| Alias | Canonical factory |
|---|---|
| AreaStatisticChart | AreaChart |
| BarStatisticChart | BarChart |
| LineStatisticChart | LineChart |
| DonutStatisticChart | DonutChart |
| RadialStatisticChart | RadialChart |
| HeatmapStatisticChart | HeatmapChart |
| SidebarShell | Sidebar |
| MultiMetricGrid | MetricGrid |
| EnterpriseDataTable | DataTable |
| AdvancedFilterBar | FilterBar |
| UserProfileFormBlock | ProfileForm |
| TeamRbacTableBlock | TeamMembers |
| SecurityPasswordFormBlock | SecuritySettings |
| BillingPlanCardBlock | BillingCard |
| AiChatThread | AIChatThread |
| ExecutiveAnalyticsTemplate | AnalyticsDashboard |
| ControlTowerTemplate | CustomerDirectory |
| WorkspaceSettingsTemplate | WorkspaceSettings |
| AiAgentWorkspaceTemplate | AIAgentCommandCenter |
| FintechTradingDeskTemplate | FintechTradingDesk |
| CrmPipelineTemplate | CRMDealPipeline |

Coverage: 12 canonical charts, 27 direct dashboard blocks and 6 compositions, plus 21 registered aliases. The source files `Charts.luau`, `Blocks.luau`, and assembled module alias registration were checked for this index; private rendering helpers are intentionally excluded.

-- Put this in StarterPlayer > StarterPlayerScripts. Install the ModuleScript
-- EtherealUI in ReplicatedStorage. This demo only displays local sample data.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))
local ui=UI.new({Theme="Dark",Name="EtherealShowcase"})
local win=ui:CreateWindow({Title="Ethereal UI",Subtitle="Workspace  /  Analytics  /  Overview",Workspace="Ethereal",Draggable=true,Resizable=true})
-- Visible, local-only response for showcase interactions. Mount feedback UI
-- only when someone uses an example, avoiding extra first-paint instances.
local feedback,activeDialog
local function notify(message)
 if not feedback then feedback=ui:Toast(ui.Root,{Title="Showcase action",Duration=4});feedback.Root.Visible=false end
 feedback:Show(tostring(message))
end
local function showDialog(options)
 if activeDialog then activeDialog:Destroy() end
 activeDialog=ui:Modal(ui.Root,options);activeDialog.Root.Visible=false;activeDialog:Open()
 return activeDialog
end
local sample={{label="Oct 05",value=39},{label="Oct 08",value=46},{label="Oct 11",value=43},{label="Oct 14",value=53},{label="Oct 17",value=49},{label="Oct 20",value=63},{label="Oct 23",value=57},{label="Oct 26",value=70},{label="Oct 29",value=64},{label="Nov 01",value=74},{label="Nov 04",value=70},{label="Nov 07",value=88},{label="Nov 10",value=81},{label="Nov 13",value=92}}
local comparison={{label="Oct 05",value=28},{label="Oct 08",value=35},{label="Oct 11",value=33},{label="Oct 14",value=40},{label="Oct 17",value=38},{label="Oct 20",value=45},{label="Oct 23",value=42},{label="Oct 26",value=49},{label="Oct 29",value=47},{label="Nov 01",value=52},{label="Nov 04",value=50},{label="Nov 07",value=58},{label="Nov 10",value=55},{label="Nov 13",value=62}}

-- Two responsive column groups like the reference dashboard. Wider screens
-- place the chart next to the usage feed; narrow screens stack both.
local function columns(parent,ratio,breakpoint,gap,verticalGap)
 gap=gap or 12; verticalGap=verticalGap or gap
 local shell=ui:frame(parent,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
 local layout=ui:list(shell,gap,true)
 local left=ui:frame(shell,{Name="LeftColumn",Size=UDim2.new(ratio,-gap*ratio,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=1})
 local right=ui:frame(shell,{Name="RightColumn",Size=UDim2.new(1-ratio,-gap*(1-ratio),0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=2})
 ui:list(left,verticalGap,false);ui:list(right,verticalGap,false)
 local recent
 local function adapt()
  local width=shell.AbsoluteSize.X
  local stack=width>0 and width<(breakpoint or 620)
  if recent==stack then return end;recent=stack
  layout.FillDirection=stack and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
  layout.Padding=UDim.new(0,stack and verticalGap or gap)
  left.Size=stack and UDim2.new(1,0,0,0) or UDim2.new(ratio,-gap*ratio,0,0)
  right.Size=stack and UDim2.new(1,0,0,0) or UDim2.new(1-ratio,-gap*(1-ratio),0,0)
 end
 adapt();ui:connect(shell,shell:GetPropertyChangedSignal("AbsoluteSize"),adapt)
 return left,right,shell
end
local function header(parent,title,subtitle,actions)
 ui:PageHeaderBar(parent,{Title=title,Description=subtitle,Actions=actions})
end
local function row(parent,height,gap)
 local r=ui:frame(parent,{Size=UDim2.new(1,0,0,height),BackgroundTransparency=1})
 ui:list(r,gap or 7,true);return r
end
local function multiExample(parent,title,initial)
 local options={
  {Label="Analytics",Value="analytics"},
  {Label="Design system",Value="design"},
  {Label="Engineering",Value="engineering"},
  {Label="Customer success",Value="customer"},
  {Label="Finance",Value="finance"},
  {Label="Archived workspace",Value="archived",Disabled=true}
 }
 local labels={};for _,option in ipairs(options) do labels[option.Value]=option.Label end
 local status
 local function describe(values)
  local names={};for _,v in ipairs(values or {}) do table.insert(names,labels[v] or tostring(v)) end
  return #names==0 and "No workspaces selected" or table.concat(names,"  ·  ")
 end
 local multi=ui:MultiSelect(parent,{Title=title,TriggerText="Choose workspaces",Options=options,Value=initial or {"analytics","design"},MaxSelected=4,Searchable=true,Width=280,OnChanged=function(values)
  if status then status.Text=describe(values) end
 end})
 status=ui:text(parent,describe(multi:GetValue()),{Name="MultiSelectSummary",Size=UDim2.new(1,0,0,16),AutomaticSize=Enum.AutomaticSize.Y,TextSize=11,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},"Muted")
 return multi,status
end
win:AddTab({Title="Overview",IconName="home",Icon="⌂",Build=function(tab)
 tab.Drafts={}
 header(tab.Content,"Analytics Overview","Track activity, recurring revenue and workspace updates.",{
  {Label="Export",Variant="outline",OnClick=function()
    showDialog({Title="Local report export preview",Description="Metric,Value\nMonthly revenue,128430\nSubscribers,4892\nNet retention,118.6%\nLogo churn,1.24%\n\nSample CSV only. No file or account data is transmitted.",Height=280})
   end},
  {Label="+ Report",Variant="primary",OnClick=function()
    showDialog({Title="Create a sample report",Description="Draft a local overview using the visible revenue and subscriber metrics. No external workspace is connected.",ConfirmText="Create draft",OnConfirm=function() table.insert(tab.Drafts,{Title="Analytics overview",Revenue=128430,Subscribers=4892,Status="Draft"});notify("Local analytics report draft #"..#tab.Drafts.." created.") end})
   end}
 })
 ui:MetricGrid(tab.Content,{Title=false,Items={
  {Title="Monthly revenue",Value="$128,430",Trend="+14.2%",Description="Compared to $112.4k last month",Sparkline={12,18,17,24,28,32,42}},
  {Title="Subscribers",Value="4,892",Trend="+8.4%",Description="312 new trials converted",Sparkline={8,16,12,24,31,34,40}},
  {Title="Net retention",Value="118.6%",Trend="+2.1%",Description="Enterprise cohort expansion",Sparkline={8,14,18,21,27,32,40}},
  {Title="Logo churn",Value="1.24%",Trend="-0.4%",TrendTone="Success",HigherIsBetter=false,Description="Lowest in four quarters",Sparkline={40,33,29,23,19,14,8}}
 }})
 local l,r,overviewColumns=columns(tab.Content,2/3,810,24,16)
 overviewColumns.Name="OverviewColumns"
 local revenueChart=ui:AreaChart(l,{Title="Revenue growth",Subtitle="Net settled subscription volume",Metric="$128,430",Trend="+14.2%",Height=390,Data={Series={{Name="Current",Data=sample,Color="Chart1"},{Name="Previous",Data=comparison,Color="Muted"}}},Timeframes={
 ["7D"]={Series={{Name="Current",Data=sample,Color="Chart1"},{Name="Previous",Data=comparison,Color="Muted"}}},
 ["30D"]={Series={{Name="Current",Data={20,27,36,34,42,49,57,52,64,73,70,89},Color="Chart1"},{Name="Previous",Data={15,20,24,29,27,32,36,40,39,45,49,53},Color="Muted"}}},
 ["90D"]={Series={{Name="Current",Data={14,20,16,28,25,40,43,48,54,49,57,64,72,82,79,94},Color="Chart1"},{Name="Previous",Data={9,15,16,18,24,26,29,33,35,38,40,42,49,55,57,63},Color="Muted"}}}
 }})
 local quota=ui:Card(r,{Title="Monthly API usage",Description="Resets in 9 days",Padding=20,Separated=false})
 local quotaSummary=ui:frame(quota.Body,{Size=UDim2.new(1,0,0,28),BackgroundTransparency=1})
 ui:text(quotaSummary,"76.8%",{Size=UDim2.new(.5,0,1,0),TextSize=24,Font="SemiBold"})
 ui:text(quotaSummary,"768k / 1M",{Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,0,1,0),TextSize=12,TextXAlignment=Enum.TextXAlignment.Right},"Muted")
 ui:Progress(quota.Body,{Value=76.8,Max=100})
 ui:text(quota.Body,"Enterprise  •  232k remaining",{Size=UDim2.new(1,0,0,18),TextSize=12},"Muted")
 local feed=ui:Card(r,{Title="Recent activity",Description="Latest workspace updates",Padding=20,Separated=false})
 for i,event in ipairs({
  {Initials="LO",Title="Revenue report",Detail="Review complete",Time="12m ago"},
  {Initials="RL",Title="Workspace update",Detail="Added team seats",Time="42m ago"},
  {Initials="ER",Title="Weekly summary",Detail="Export completed",Time="2h ago"}
 }) do
  if i>1 then ui:Divider(feed.Body,{Thickness=1}) end
  local eventRow=ui:frame(feed.Body,{Size=UDim2.new(1,0,0,39),BackgroundTransparency=1})
  local badge=ui:frame(eventRow,{Position=UDim2.fromOffset(0,4),Size=UDim2.fromOffset(27,27)},"Secondary");ui:radius(badge,14)
  ui:text(badge,event.Initials,{Size=UDim2.fromScale(1,1),TextSize=10,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Center},"Primary")
  ui:text(eventRow,event.Title,{Position=UDim2.fromOffset(34,1),Size=UDim2.new(1,-104,0,18),TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd,Font=Enum.Font.GothamMedium})
  ui:text(eventRow,event.Detail,{Position=UDim2.fromOffset(34,19),Size=UDim2.new(1,-34,0,16),TextSize=11},"Muted")
  ui:text(eventRow,event.Time,{Position=UDim2.new(1,-68,0,1),Size=UDim2.fromOffset(68,18),TextXAlignment=Enum.TextXAlignment.Right,TextSize=11},"Subtle")
 end
 -- Match the two-column chart and side-card baseline after native layout has
 -- resolved intrinsic heights. No polling; only the independent right column
 -- and horizontal breakpoint can change the requested chart height.
 local function alignOverview()
  local wide=overviewColumns.AbsoluteSize.X>=810
  local sideHeight=r.AbsoluteSize.Y
  local height=wide and math.clamp(sideHeight>0 and sideHeight or 390,330,540) or 360
  if math.abs(revenueChart.Root.Size.Y.Offset-height)>.5 then
   revenueChart.Root.Size=UDim2.new(1,0,0,height)
  end
 end
 ui:connect(overviewColumns,r:GetPropertyChangedSignal("AbsoluteSize"),alignOverview)
 ui:connect(overviewColumns,overviewColumns:GetPropertyChangedSignal("AbsoluteSize"),alignOverview)
 alignOverview()
 local function currency(value)
  local whole=tostring(math.floor(tonumber(value) or 0))
  return "$"..whole:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
 end
 ui:DataTable(tab.Content,{Title="Top accounts",Columns={{Key="Name",Label="Account",Weight=2.4},{Key="Status",Label="Status",Weight=1.15},{Key="Count",Label="Revenue",Align="Right",Weight=1.2,Format=currency}},Rows={
  {Id=1,Name="Linear Orbit",Email="billing@linear-orbit.example",Initials="LO",Status="Active",Count=4200},
  {Id=2,Name="Raycast Labs",Email="ops@raycast-labs.example",Initials="RL",Status="Trialing",Count=2850},
  {Id=3,Name="Northstar Analytics",Email="team@northstar.example",Initials="NA",Status="Active",Count=1920},
  {Id=4,Name="Studio Collective",Email="finance@studio-collective.example",Initials="SC",Status="Past Due",Count=1260}
 },PageSize=4,OnExport=function(rows,cols)
  local lines={"Account,Status,Revenue (USD)"}
  for _,entry in ipairs(rows) do table.insert(lines,tostring(entry.Name)..","..tostring(entry.Status)..","..tostring(entry.Count)) end
  showDialog({Title="Account export preview",Description=table.concat(lines,"\n").."\n\nLocal example only; no file is written.",Height=280})
 end})
end})

win:AddTab({Title="Controls",IconName="controls",Icon="⚙",Build=function(tab)
 header(tab.Content,"Base components","Interact with the individual native controls. Hover, change values, and open dropdowns.")
 local l,r=columns(tab.Content,.5)
 local c=ui:Card(l,{Title="Preferences",Description="Interactive states and native focus."})
 ui:Switch(c.Body,{Title="Notifications",Description="Receive workspace notifications.",Value=true})
 ui:Switch(c.Body,{Title="Compact navigation",Description="Collapse the sidebar to its icon rail.",Value=false,OnChanged=function(v) win:SetSidebarCollapsed(v) end})
 ui:Checkbox(c.Body,{Title="Enable preview",Value=true})
 ui:Slider(c.Body,{Title="Opacity",Min=0,Max=100,Value=65,Suffix="%"})
 ui:RadioGroup(c.Body,{Title="Layout",Options={"Compact","Comfortable","Spacious"},Value="Comfortable"})
 ui:SegmentedControl(c.Body,{Options={"7 days","30 days","90 days"},Value="30 days"})
 ui:ColorPicker(c.Body,{Value="#2563eb"})
 ui:Rating(c.Body,{Value=4})
 local d=ui:Card(r,{Title="Fields & selectors",Description="Opened lists, dropdown and search examples."})
 ui:Input(d.Body,{Title="Display name",Placeholder="Type here..."})
 ui:Select(d.Body,{TriggerText="Choose a role",Options={{Label="Viewer",Value="viewer"},{Label="Editor",Value="editor"},{Label="Admin",Value="admin"}},Value="viewer",OnChanged=function(v) notify("Selected local role: "..tostring(v)) end})
 ui:Dropdown(d.Body,{TriggerText="Actions",Options={{Label="Edit workspace",Value="Edit"},{Label="Duplicate",Value="Duplicate"},{Label="Archive",Value="Archive"}},OnSelect=function(v) notify("Sample action: "..tostring(v)) end})
 ui:Combobox(d.Body,{TriggerText="Find a workspace",Options={"Design","Development","Operations","Analytics"}})
 tab.MultiSelect,tab.MultiSelectSummary=multiExample(d.Body,"Report workspaces")
 ui:NumberInput(d.Body,{Title="Seat count",Min=1,Max=100,Value=12})
 ui:TagInput(d.Body,{Value={"Design","Luau"}})
 ui:Textarea(d.Body,{Title="Description",Placeholder="Add a note..."})
 local launcher=ui:Card(r,{Title="Minimized launcher",Description="Use a Roblox-hosted image asset for your restore icon."})
 local imageField=ui:Input(launcher.Body,{Title="Roblox image asset ID",Placeholder="e.g. 123456789"})
 local state=ui:text(launcher.Body,"Default Ethereal icon",{Name="LauncherStatus",Size=UDim2.new(1,0,0,18),TextSize=11},"Muted")
 local actions=row(launcher.Body,32,8)
 local function setLauncherImage(value)
  local ok,err=win:SetRestoreImage(value)
  if not ok then state.Text=err or "Invalid Roblox asset ID.";ui:bind(state,"TextColor3","Danger");notify(state.Text);return false end
  if value==nil or value=="" then
   imageField:SetValue("",true);state.Text="Default Ethereal icon"
  else state.Text="Image configured — minimize to preview" end
  ui:bind(state,"TextColor3","Success");notify(state.Text);return true
 end
 tab.LauncherInput=imageField
 tab.LauncherStatus=state
 tab.ApplyLauncherImage=function(_,value) return setLauncherImage(value~=nil and value or imageField:GetValue()) end
 tab.ResetLauncherImage=function(_) return setLauncherImage("") end
 ui:Button(actions,{Text="Apply image",Variant="primary",Width=110,Size="sm",OnClick=function() tab:ApplyLauncherImage() end})
 ui:Button(actions,{Text="Reset",Variant="outline",Width=68,Size="sm",OnClick=function() tab:ResetLauncherImage() end})
 local styles=ui:Card(tab.Content,{Title="Button variants",Description="Hover for softer surfaces and stronger text."})
 for _,variants in ipairs({{"primary","secondary","outline"},{"ghost","destructive","glow"}}) do
  local group=row(styles.Body,32,8)
  for _,variant in ipairs(variants) do
   ui:Button(group,{Text=variant,Variant=variant,Width=85,Size="sm",OnClick=function() notify("Button pressed: "..variant) end})
  end
 end
end})

win:AddTab({Title="Menus & dialogs",IconName="menu",Icon="▤",Build=function(tab)
 header(tab.Content,"Menus & dialogs","Keyboard-accessible dropdowns, date pickers and native overlays.")
 local l,r=columns(tab.Content,.5)
 local selectors=ui:Card(l,{Title="Pickers & menus",Description="Select, search, and use contextual actions."})
 ui:Select(selectors.Body,{TriggerText="Select a workspace",Options={"Design","Development","Operations","Analytics"},TriggerWidth=220})
 ui:Dropdown(selectors.Body,{TriggerText="More actions",TriggerWidth=160,Options={{Label="Edit",Icon="✎"},{Label="Duplicate",Icon="▣"},{Label="Archive",Destructive=true}},OnSelect=function(v) notify("Local action: "..tostring(v)) end})
 ui:Combobox(selectors.Body,{TriggerText="Search workspaces",Options={"Design","Development","Operations","Analytics"}})
 ui:ContextMenu(selectors.Body,{TriggerText="Right-click for context menu",Options={"Edit","Rename","Archive"},OnSelect=function(v) notify("Context action: "..tostring(v)) end})
 tab.MultiSelect,tab.MultiSelectSummary=multiExample(selectors.Body,"Multi-select workspace filter",{"engineering"})
 ui:CommandPalette(selectors.Body,{TriggerText="Search commands",Options={{Label="Overview",Group="Navigation",Shortcut="1"},{Label="Controls",Group="Navigation",Shortcut="2"},{Label="Charts",Group="Navigation",Shortcut="3"},{Label="Components",Group="Navigation",Shortcut="4"}},Shortcut=false,OnSelect=function(name) win:SelectTab(name) end})
 local dates=ui:Card(r,{Title="Calendar",Description="Choose a date or inclusive range."})
 ui:DatePicker(dates.Body,{Value="2027-01-01"})
 ui:DateRangePicker(dates.Body,{Value={Start="2027-01-01",End="2027-01-07"}})
 ui:Calendar(dates.Body,{Value="2027-01-01"})
 local dialogs=ui:Card(l,{Title="Dialogs & notifications",Description="Independent overlays with dismissal and focus states."})
 ui:AlertDialog(dialogs.Body,{TriggerText="Open confirmation",Title="Reset sample?",Description="Nothing in your account is changed.",OnConfirm=function() notify("Sample confirmation accepted.") end})
 ui:Drawer(dialogs.Body,{TriggerText="Open settings drawer",Title="Settings",Render=function(p)
  ui:Switch(p,{Title="Sample setting",Value=true,OnChanged=function(v) notify(v and "Sample setting enabled" or "Sample setting disabled") end})
 end})
 ui:Popover(dialogs.Body,{Title="Report options",Description="An anchored local example.",TriggerText="Open popover"})
 ui:HoverCard(dialogs.Body,{Title="Workspace author",Description="View a local profile summary.",TriggerText="Hover for details"})
 ui:Toast(dialogs.Body,{TriggerText="Show notification",Title="Saved",Description="Example changes saved locally."})
end})

-- Public OpenCode Data weekly usage snapshot; static demonstration rather than live data.
-- The upstream page is a ranked card grid plus stacked usage chart. Our native
-- treemap uses proportional area, with the same restrained data hierarchy.
local function modelUsageOptions()
 return {Title="Model token usage",Subtitle="OpenCode Data · Top 10 · 7 days · Dec 29, 2026",Height=360,Unit="tokens",
  Data={
   {label="DeepSeek V4.1 Flash",value=252,DisplayValue="252T tokens",Provider="DeepSeek",Delta="-10%"},
   {label="Muse Ember 1.1",value=15,DisplayValue="15T tokens",Provider="Meta",Delta="-18%"},
   {label="Hy4.1 Flash",value=12,DisplayValue="12T tokens",Provider="Tencent",Delta="New"},
   {label="SubQ Savant 1.4",value=9.3,DisplayValue="9.3T tokens",Provider="Subquadratic",Delta="-82%"},
   {label="DeepSeek Flash Fast",value=3.6,DisplayValue="3.6T tokens",Provider="DeepSeek",Delta="-16%"},
   {label="Iceman",value=2.8,DisplayValue="2.8T tokens",Delta="-29%"},
   {label="MiMo V2.6 Flash",value=2,DisplayValue="2.0T tokens",Provider="Xiaomi",Delta="-31%"},
   {label="Hy4 Flash",value=2,DisplayValue="2.0T tokens",Provider="Tencent",Delta="-81%"},
   {label="GLM 5.3 Flash",value=1.7,DisplayValue="1.7T tokens",Provider="Zhipu",Delta="-27%"},
   {label="Kimi K3.2 Flash",value=1.4,DisplayValue="1.4T tokens",Provider="Moonshot",Delta="New"}
  }}
end
local componentOptions
win:AddTab({Title="Charts",IconName="chart",Icon="◫",Build=function(tab)
 header(tab.Content,"Charts","Explore one interactive chart at a time. The others mount only when selected.")
 local names={{Label="Area chart",Value="AreaChart"},{Label="Bar chart",Value="BarChart"},{Label="Line chart",Value="LineChart"},
 {Label="Donut chart",Value="DonutChart"},{Label="Radial chart",Value="RadialChart"},{Label="Heatmap",Value="HeatmapChart"},
 {Label="Candlestick chart",Value="CandlestickChart"},{Label="Market depth",Value="DepthChart"},{Label="Radar chart",Value="RadarChart"},
 {Label="Gauge",Value="GaugeChart"},{Label="Model usage treemap",Value="TreemapChart"}}
 local mount,current,selected
 function tab:SelectChart(name)
  local known=false
  for _,item in ipairs(names) do if item.Value==name then known=true;break end end
  if not known then return false end
  if selected==name and current then return true end
  if current then current:Destroy();current=nil end
  selected=name
  self.ChartSelector:SetValue(name)
  local options=componentOptions(name)
  options.Height=options.Height or 360
  current=ui:Create(name,mount,options)
  mount:SetAttribute("ChartType",name)
  self.ChartPreview=current
  return true
 end
 tab.ChartSelector=ui:Select(tab.Content,{TriggerText="Choose chart type",Options=names,Value="AreaChart",TriggerWidth=220,OnChanged=function(name) tab:SelectChart(name) end})
 tab.ChartSelector.Root.Name="ChartTypeSelector"
 mount=ui:frame(tab.Content,{Name="ChartPreviewMount",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
 tab:SelectChart("AreaChart")
end})

-- Native sample illustrations, not screenshots or fetched images. These
-- appear only for the selected workflow step and use the active dark tokens.
local function artifactPreview(kind)
 return function(parent)
  local root=ui:frame(parent,{Name="SampleArtifact",Size=UDim2.fromScale(1,1),ClipsDescendants=true},"Surface");ui:radius(root,6);ui:stroke(root,"Border")
  ui:text(root,"LOCAL PREVIEW  /  "..string.upper(kind),{Position=UDim2.fromOffset(8,4),Size=UDim2.new(1,-16,0,16),TextSize=9,Font=Enum.Font.GothamMedium},"Muted")
  if kind=="dashboard" then
   for i,v in ipairs({{"Revenue","$128k"},{"Subscribers","4.9k"}}) do
    local k=ui:frame(root,{Position=UDim2.new((i-1)*.5,8-(i-1)*4,0,24),Size=UDim2.new(.5,-10,0,27)},"Elevated");ui:radius(k,4)
    ui:text(k,v[1],{Position=UDim2.fromOffset(5,1),Size=UDim2.new(1,-10,0,10),TextSize=8},"Muted")
    ui:text(k,v[2],{Position=UDim2.fromOffset(5,11),Size=UDim2.new(1,-10,0,15),TextSize=12,Font=Enum.Font.GothamMedium})
   end
   local chart=ui:frame(root,{Position=UDim2.fromOffset(8,56),Size=UDim2.new(1,-16,0,36),ClipsDescendants=true},"Elevated");ui:radius(chart,4)
   local vals={.30,.44,.39,.56,.49,.65,.58,.80,.74,.91}
   for i,v in ipairs(vals) do local b=ui:frame(chart,{Position=UDim2.new((i-1)/#vals,3,1-v,-1),Size=UDim2.new(1/#vals,-6,v,-1)},"Primary");ui:radius(b,2) end
  elseif kind=="palette" then
   local roles={"Surface","Elevated","Border","Primary"}
   for i,token in ipairs(roles) do
    local swatch=ui:frame(root,{Position=UDim2.new((i-1)/4,8-(i-1)*4,0,27),Size=UDim2.new(.25,-9,0,40)},token);ui:radius(swatch,4);ui:stroke(swatch,"Border")
    ui:text(root,token,{Position=UDim2.new((i-1)/4,6,0,72),Size=UDim2.new(.25,-8,0,16),TextSize=9,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Center},"Muted")
   end
  elseif kind=="table" then
   for i,v in ipairs({{"Account","MRR"},{"Linear Orbit","$4,200"},{"Northstar","$1,920"}}) do
    local r=ui:frame(root,{Position=UDim2.fromOffset(8,22+(i-1)*22),Size=UDim2.new(1,-16,0,21)},i==1 and "Elevated" or "Surface")
    ui:text(r,v[1],{Position=UDim2.fromOffset(5,0),Size=UDim2.new(.63,-5,1,0),TextSize=10},i==1 and "Muted" or "Text")
    ui:text(r,v[2],{Position=UDim2.new(.63,0,0,0),Size=UDim2.new(.37,-5,1,0),TextSize=10,TextXAlignment=Enum.TextXAlignment.Right},i==1 and "Muted" or "Text")
   end
  else
   local doc=ui:frame(root,{Position=UDim2.fromOffset(8,24),Size=UDim2.new(1,-16,0,65)},"Elevated");ui:radius(doc,4)
   for i,v in ipairs({"Workspace: ethereal-ui","Theme: Dark","Review scope: native components"}) do
    ui:text(doc,v,{Position=UDim2.fromOffset(7,4+(i-1)*18),Size=UDim2.new(1,-14,0,17),TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd},i==1 and "Text" or "Muted")
   end
  end
 end
end

win:AddTab({Title="Workflows",IconName="workflow",Icon="◇",Build=function(tab)
 header(tab.Content,"Agent workspace","Inspect a local dashboard review, its files, and each execution step.")
 local main,aside=columns(tab.Content,.60,800)
 local workflow,stream,notifications,requestNumber
 requestNumber=0
 tab.Composer=ui:PromptComposer(main,{
  Context="main/ethereal-ui", Models={"Claude","GPT","Gemini"}, SelectedModel="Claude",
  Attachments={{Id="image",Name="analytics-overview.png",Kind="Image",Size="1.8 MB",Progress=1},{Id="sheet",Name="sample-revenue.csv",Kind="Document / CSV",Size="124 KB",Progress=1}},
  Suggestions={"Review dashboard","Check dark theme","Inspect layout"},
  AutoSync=true,OnSubmit=function(prompt,attachments,model)
   requestNumber+=1
   local clipped=tostring(prompt):gsub("%s+"," "):sub(1,90)
   tab.LastPrompt=prompt
   workflow:AddStage({Title="Review request "..requestNumber,Summary="Process the locally submitted sample prompt.",Detail="Local prompt: "..clipped,Timestamp="Just now",Icon="▤",RenderPreview=artifactPreview("document"),Seconds=2.5})
   workflow:SetPaused(false)
   stream:AddTrace({Title="Queued local review #"..requestNumber,Status="Queued",Duration="0 ms"})
   notifications:Add({Id="prompt-"..requestNumber,Title="Request #"..requestNumber.." queued locally",Read=false})
   notify("Local request queued with "..tostring(#attachments).." attachment(s) · "..tostring(model))
  end,
  OnAttach=function(handle,kind)
   local preset={
    Image={Name="dashboard-preview.png",Size="480 KB"},
    Video={Name="interaction-preview.mp4",Size="2.4 MB"},
    ["Document / CSV"]={Name="sample-metrics.csv",Size="28 KB"},
    Code={Name="layout-sample.luau",Size="12 KB"}
   }
   local item=preset[kind] or {Name="sample-asset",Size="12 KB"}
   item.Kind=kind;item.Progress=1
   handle:AddAttachment(item);notify("Sample attachment added: "..item.Name)
  end
 })
 stream=ui:CommandSearchStream(main,{
  QueryCount=3,Latency=18,Results={{Title="Design-system tokens",Category="Documentation",Source="Tokens",Detail="Find dark palette and border roles"},{Title="Accessible inputs",Category="Components",Source="UI",Detail="Review keyboard focus, labels, and interaction states"},{Title="Metrics dashboard",Category="Templates",Source="Examples",Detail="Inspect layout, charts, and sample account table"}},
  Trace={{Title="Read component registry",Status="Complete",Duration="8 ms"},{Title="Filter matching widgets",Status="Complete",Duration="10 ms"}},
  OnSelect=function(record)
   showDialog({Title=tostring(record.Title or record.Label or "Local result"),Description=tostring(record.Detail or "").."\n\nSource: "..tostring(record.Source or "Local sample"),Height=220})
  end,
  OnSource=function(source,record)
   showDialog({Title=tostring(source or "Local source"),Description=tostring(record.Detail or "Preview of an example source.").."\n\nThis is sample data, not a live website."})
  end,
  OnSearch=function(query,handle) handle:AddTrace({Title="Local search: "..tostring(query):sub(1,40),Status="Complete"});notify("Local search updated.") end
 });tab.SearchStream=stream
 workflow=ui:AgentProgress(aside,{Simulate=true,Stages={
  {Title="Read workspace configuration",Summary="Review project settings and the component registry.",Detail="Verify the sample input schema, expected viewport, and available component factories.",Duration="140 ms",Timestamp="Step 1 of 5",Icon="▤",RenderPreview=artifactPreview("document"),Seconds=2.4},
  {Title="Apply semantic tokens",Summary="Compare dark surfaces, borders and text contrast.",Detail="Check the palette roles and confirm foreground/background separation remains legible.",Duration="320 ms",Timestamp="Step 2 of 5",Icon="◈",RenderPreview=artifactPreview("palette"),Seconds=2.8},
  {Title="Build native components",Summary="Construct a responsive revenue overview.",Detail="Mount native metrics, controls, and chart preview; verify the full-width gutter.",Duration="610 ms",Timestamp="Step 3 of 5",Icon="▧",RenderPreview=artifactPreview("dashboard"),Seconds=3.5},
  {Title="Validate sample statistics",Summary="Inspect sample metrics and numeric alignment.",Detail="Cross-check mock revenue totals, numeric table columns and quota labels.",Timestamp="Step 4 of 5",Icon="▦",RenderPreview=artifactPreview("table"),Seconds=3.2},
  {Title="Review visual output",Summary="Prepare the illustrative dashboard review.",Detail="Inspect the local preview and summarize sample checks. No live account is connected.",Timestamp="Step 5 of 5",Icon="✓",RenderPreview=artifactPreview("dashboard"),Seconds=3}
 },Stage=1,
 OnPause=function(paused) notify(paused and "Local workflow paused." or "Local workflow resumed.") end,
 OnComplete=function() if notifications then notifications:Add({Id="complete-"..tostring(os.clock()),Title="Local dashboard review complete",Read=false}) end end
 });tab.Workflow=workflow
 ui:TokenUsage(aside,{Segments={{Label="System & tools",Value=420000},{Label="Workspace",Value=240000},{Label="Output",Value=160000}},Limit=1000000,PlanName="Enterprise",PlanStatus="Active",OnInspectSegment=function(v) showDialog({Title=v.Label.." token breakdown",Description=tostring(v.Value).." tokens in this local sample. No live account usage is connected."}) end,OnCompact=function(value) notify(value and "Local context compacted view." or "Full context view.") end,Quotas={{Label="5-hour burst",Usage=.38,Reset="2 hr 46 min"},{Label="Weekly usage",Usage=.64,Reset="Tue 2 pm"}}})
 ui:KanbanBoard(main,{Columns={"To do","Active","Done"},Items={{Id="a",Title="Review UI",Column="To do"},{Id="b",Title="Build widgets",Column="Active"},{Id="c",Title="Load reference",Column="Done"}},OnMove=function(id,column) notify("Task moved to "..column) end,OnAdd=function(item) notify("Added local task: "..item.Title) end})
 notifications=ui:NotificationCenter(aside,{Items={{Id="one",Title="Sample workspace review initialized",Read=false}},OnRead=function(id,read) notify(read and "Notification marked read." or "Notification marked unread.") end,OnDismiss=function() notify("Local notification dismissed.") end});tab.Notifications=notifications
end})

-- Documented, realistic examples rather than constructing blank defaults.
-- Options are returned fresh on every visit. All data and callbacks are local.
local demoAliases={
 Dialog="Modal",ContextMenuBox="ContextMenu",DropdownMenu="Dropdown",FileDropzone="FileUpload",ToastCard="Toast",OtpInput="OTPInput",DateCalendar="Calendar",Sheet="Drawer",
 AreaStatisticChart="AreaChart",BarStatisticChart="BarChart",LineStatisticChart="LineChart",DonutStatisticChart="DonutChart",RadialStatisticChart="RadialChart",HeatmapStatisticChart="HeatmapChart",
 SidebarShell="Sidebar",MultiMetricGrid="MetricGrid",EnterpriseDataTable="DataTable",AdvancedFilterBar="FilterBar",UserProfileFormBlock="ProfileForm",TeamRbacTableBlock="TeamMembers",
 SecurityPasswordFormBlock="SecuritySettings",BillingPlanCardBlock="BillingCard",AiChatThread="AIChatThread",ExecutiveAnalyticsTemplate="AnalyticsDashboard",ControlTowerTemplate="CustomerDirectory",WorkspaceSettingsTemplate="WorkspaceSettings",AiAgentWorkspaceTemplate="AIAgentCommandCenter",FintechTradingDeskTemplate="FintechTradingDesk",CrmPipelineTemplate="CRMDealPipeline"
}
componentOptions=function(requested)
 local name=demoAliases[requested] or requested
 local function changed(value)
  local detail=type(value)=="table" and "selection updated" or (value==nil and "activated" or tostring(value))
  notify(name..": "..detail)
 end
 local items={{Title="Overview",Label="Overview",Content="All systems are operational."},{Title="Activity",Label="Activity",Content="Recent workspace updates."},{Title="Settings",Label="Settings",Content="Manage your preferences."}}
 local choices={{Label="Design",Value="design",Description="Design system and components"},{Label="Development",Value="dev",Description="Code and integrations"},{Label="Analytics",Value="analytics",Description="Reports and insights"}}
 local records={{Id="1",Name="Linear Orbit",Status="Active",Amount=4200},{Id="2",Name="Northstar",Status="Trialing",Amount=2850},{Id="3",Name="Studio Collective",Status="Past Due",Amount=1260}}
 local columns={{Key="Name",Label="Account"},{Key="Status",Label="Status"},{Key="Amount",Label="MRR",Align="right"}}
 local config={
  Button={Text="Create report",Variant="primary",OnClick=changed},
  IconButton={Icon="+",Variant="outline",OnClick=changed},CloseButton={OnClick=changed},
  ButtonGroup={Options={"Day","Week","Month"},OnClick=changed},
  Input={Title="Workspace name",Value="Ethereal",Placeholder="Enter a name"},
  Textarea={Title="Notes",Value="Review the quarterly analytics dashboard."},
  PasswordInput={Title="Demo passphrase",Value="ExampleOnly"},
  OTPInput={Title="Verification demo",Value="012345",Length=6},
  NumberInput={Title="Team seats",Min=1,Max=50,Value=12},
  Checkbox={Title="Include archived projects",Value=true},
  Switch={Title="Weekly summary",Description="Receive a local example notification.",Value=true},
  Slider={Title="Opacity",Min=0,Max=100,Value=65,Suffix="%"},
  Rating={Value=4},TagInput={Value={"Design","Analytics"},OnChanged=changed},
  RadioGroup={Title="Access level",Options=choices,Value="dev"},
  SegmentedControl={Options={"7 days","30 days","90 days"},Value="30 days"},
  FormField={Title="Email label",Required=true,Description="Sample input slot",Height=42,Error="Example validation message"},
  ColorPicker={Value="#3b82f6"},
  Badge={Text="Operational",Variant="emerald",Dot=true},Kbd={Text="Ctrl K"},
  Avatar={Name="Alex Morgan",Status="online",Size=48},
  Chip={Text="Analytics",Active=true,OnChange=changed,OnRemove=changed},
  Alert={Title="Changes saved",Description="The local workspace was updated.",Variant="success",Dismissible=true},
  Announcement={Title="New analytics",Description="Explore the redesigned report.",Action="Inspect",OnAction=changed},
  Card={Eyebrow="WORKSPACE",Title="Your reports",Description="Recent analytics and insights.",Content="A compact dark surface with header and body.",Footer="Updated just now",Action="View",OnAction=changed},
  Breadcrumb={Items={"Workspace","Reports","Overview"},OnChange=changed},
  CopyButton={Text="demo-report-2027",Label="Select code"},Divider={Thickness=1},
  Carousel={Items=items,OnChange=changed},Accordion={Items=items,DefaultIndex=1,OnChange=changed},
  Collapsible={Title="Advanced preferences",Open=true,Content="The content is mounted on demand.",OnChange=changed},
  AspectRatio={Ratio=16/9,Content="16:9 preview"},
  Pagination={Pages=12,Page=3,OnChange=changed},Progress={Value=67,Max=100},
  Skeleton={Lines=4},Spinner={Animate=true},
  Table={Columns=columns,Rows=records,Sortable=true,RowHeight=32},
  Tabs={Items=items,Variant="underline",OnChange=changed},Stepper={Items=items,DefaultIndex=2,OnChange=changed},
  Tooltip={Label="Hover or activate",Text="Open the detailed workspace report."},
  Timeline={Items={{Title="Report generated",Description="09:21 · Analytics"},{Title="Review complete",Description="10:14 · Workspace"} }},
  EmptyState={Title="No reports yet",Description="Create your first local example.",Action="Create",OnAction=changed},
  DescriptionList={Items={{Term="Plan",Value="Enterprise"},{Term="Region",Value="Asia Pacific"},{Term="Status",Value="Active"}}},
  Select={TriggerText="Choose workspace",Options=choices,Value="dev",OnChanged=changed},
  MultiSelect={Title="Report labels",TriggerText="Choose report labels",Options=choices,Value={"design","analytics"},MaxSelected=3,Searchable=true,OnChanged=function(values) notify(tostring(#values).." report labels selected.") end},
  Dropdown={TriggerText="Report actions",Options={{Label="Edit",Value="Edit"},{Label="Duplicate",Value="Duplicate"},{Label="Archive",Value="Archive"}},OnSelect=changed},
  ContextMenu={TriggerText="Right-click for actions",Options={"Edit","Rename","Delete"},OnSelect=changed},
  Combobox={TriggerText="Search workspaces",Options=choices,OnChanged=changed},
  CommandPalette={TriggerText="Open command search",Options=choices,Shortcut=false,OnSelect=changed},
  Calendar={Value="2027-01-12",OnChanged=changed},DatePicker={Value="2027-01-12",OnChanged=changed},
  DateRangePicker={Value={Start="2027-01-10",End="2027-01-17"},OnChanged=changed},
  Popover={TriggerText="Open report settings",Title="Display settings",Description="Choose how your report is displayed."},
  HoverCard={TriggerText="Hover for author",Title="Alex Morgan",Description="Workspace administrator."},
  Modal={TriggerText="Open report details",Title="Report details",Description="A native modal with simulated report content.",ConfirmText="Done",OnConfirm=changed},
  AlertDialog={TriggerText="Reset sample",Title="Reset this local sample?",Description="This action only resets this demonstration.",ConfirmText="Reset",Destructive=true,OnConfirm=changed},
  Drawer={TriggerText="Open activity drawer",Title="Recent activity",Description="This local sample contains no account data.",Render=function(parent) ui:Timeline(parent,{Items=items}) end},
  FileUpload={TriggerText="Select example asset",OnRequest=function(h) h:SetFile({Name="sample-report.csv",Size=2048});h:SetProgress(1) end},
  Toast={TriggerText="Show toast",Title="Workspace saved",Description="Your local sample was saved."},
  StatCard={Title="Monthly revenue",Value="$128,430",Trend="+14.2%",Description="Compared to last month",Sparkline={9,15,20,18,30,38}},
  MetricGrid={Items={{Title="Revenue",Value="$128,430",Trend="+14.2%"},{Title="Subscribers",Value="4,892",Trend="+8.4%"},{Title="Retention",Value="118.6%",Trend="+2.1%"},{Title="Churn",Value="1.24%",Trend="-0.4%"}}},
  DataTable={Title="Account directory",Columns=columns,Rows=records,PageSize=2,OnExport=function(rows) notify(tostring(#rows).." sample account rows prepared.") end},
  FilterBar={Items={"Active","Trialing","Past Due"},OnChange=changed},
  ProfileForm={Values={Name="Alex Morgan",Timezone="Asia/Singapore",Bio="Workspace administrator"},OnSave=changed},
  TeamMembers={Items={{Name="Alex Morgan",Role="Admin"},{Name="Robin Lee",Role="Editor"}},OnRole=changed},
  SecuritySettings={Enabled=true,Sessions={"Current session","Example device"},OnToggle=changed},
  BillingCard={Plan="Enterprise",Detail="Annual billing · local example",OnManage=changed},
  LoginForm={OnContinue=changed},
  Sidebar={Items={{Id="reports",Label="Reports",Count=3},{Id="settings",Label="Settings"}},Account={Name="Alex Morgan",Role="Admin",Active=true},OnSelect=changed,OnAccount=function() showDialog({Title="Alex Morgan",Description="Local sample workspace administrator."}) end},
  HeaderNavbar={Breadcrumbs={"Workspace","Overview"},OnSearch=changed,OnNotifications=changed,OnProfile=changed},
  PromptComposer={Context="main/ethereal-ui",Models={"Claude","GPT","Gemini"},SelectedModel="Claude",Suggestions={"Write report","Inspect data"},Attachments={{Name="example.csv",Kind="Document",Size="12 KB",Progress=1}},OnSubmit=changed},
  AgentProgress={Simulate=true,Stages={{Title="Read workspace",Summary="Inspect local sample settings.",Detail="Read mock configuration and input data.",Duration="120 ms",Icon="▤",RenderPreview=artifactPreview("document")},{Title="Build chart",Summary="Create responsive chart preview.",Detail="Verify native sample visualization.",Duration="300 ms",Icon="▧",RenderPreview=artifactPreview("dashboard")},{Title="Review data",Summary="Confirm values and labels.",Detail="Cross-check sample numeric rows.",Icon="✓",RenderPreview=artifactPreview("table")}},Stage=1},
  TokenUsage={Segments={{Label="System",Value=320000},{Label="Workspace",Value=240000},{Label="Output",Value=120000}},Limit=1000000,PlanName="Enterprise",OnInspectSegment=function(v) notify(v.Label..": "..tostring(v.Value).." sample tokens.") end,OnCompact=function(v) notify(v and "Compacted local view." or "Full local view.") end,Quotas={{Label="Daily limit",Usage=.38,Reset="2h"},{Label="Weekly limit",Usage=.64,Reset="Tue"}}},
  CommandSearchStream={Query="workspace",Results={{Title="Workspace overview",Source="Local documentation",Detail="Summary statistics"},{Title="Workspace settings",Source="Sample",Detail="Preferences"}},Trace={{Title="Read sample index",Status="Complete",Duration="8 ms"}},OnSelect=function(record) notify("Selected: "..tostring(record.Title)) end,OnSource=function(source) notify("Local source: "..tostring(source)) end},
  AIChatThread={Messages={{Role="user",Text="Summarize this example report."},{Role="assistant",Text="Revenue rose 14.2% this month.",ToolResult="Local example calculation."}},OnSend=changed},
  ApprovalWorkflow={Items={{Id="1",Title="Approve report",Status="Pending"},{Id="2",Title="Publish insights",Status="Pending"}},OnDecision=changed},
  KanbanBoard={Columns={"To do","Active","Done"},Items={{Id="a",Title="Review report",Column="To do"},{Id="b",Title="Update charts",Column="Active"}}},
  EventScheduler={Events={{Date="2027-01-10",Title="Quarterly review"},{Date="2027-01-12",Title="Team sync"}}},
  NotificationCenter={Items={{Id="1",Title="Report available"},{Id="2",Title="Settings updated",Read=true}}},
  SystemHealth={Items={{Name="UI rendering",Status="Healthy",Usage=.36},{Name="Sample quota",Status="Alert",Usage=.91}}},
  TransactionLedger={Rows={{Id="1",Date="2027-01-10",Memo="Monthly invoice",Amount=480,Status="Paid"}},OnExport=function(rows) notify(tostring(#rows).." local rows prepared.") end},
  OrgDirectory={Rows={{Id="1",Name="Alex Morgan",Role="Admin",Team="Analytics"}},OnExport=function(rows) notify(tostring(#rows).." local rows prepared.") end},
  PageHeaderBar={Title="Analytics",Description="The current local workspace.",Actions={{Label="New report",Variant="primary",OnClick=changed}}},
  ProgressMetricCard={Title="Monthly quota",Value="68%",Trend="+5%",Progress=.68},
  AppShell={Render=function(body) ui:Alert(body,{Text="Native workspace shell"}) end},
  InteractiveShell={Pages={{Id="overview",Label="Overview",Render=function(body) ui:Alert(body,{Title="Overview",Text="Welcome to your workspace."}) end},{Id="reports",Label="Reports",Render=function(body) ui:Table(body,{Columns=columns,Rows=records}) end}}},
  AreaChart={Title="Revenue growth",Data={Series={{Name="Current",Data=sample},{Name="Previous",Data=comparison}}}},
  LineChart={Title="Monthly active users",Data={Series={{Name="Current",Data=sample},{Name="Previous",Data=comparison}}}},
  BarChart={Title="Revenue by month",Data=sample},
  DonutChart={Title="Acquisition mix",Data={{label="Direct",value=40},{label="Search",value=30},{label="Referral",value=20},{label="Other",value=10}}},
  RadialChart={Title="Quota attainment",Data={{label="Design",value=82},{label="Engineering",value=64},{label="Operations",value=47}}},
  HeatmapChart={Title="Weekly activity",Data={{1,4,7,2,5,2,1},{8,6,3,4,2,5,7},{4,3,7,8,1,2,3}}},
  CandlestickChart={Title="Market activity",Data={{label="Mon",open=30,high=38,low=25,close=35,volume=90},{label="Tue",open=35,high=42,low=29,close=32,volume=110},{label="Wed",open=32,high=47,low=29,close=45,volume=140}}},
  DepthChart={Title="Order depth",Data={Bids={{label="100.10",value=18},{label="100.00",value=27},{label="99.90",value=49}},Asks={{label="100.20",value=20},{label="100.30",value=39},{label="100.40",value=55}}}},
  RadarChart={Title="Team performance",Data={{label="Design",value=75},{label="Speed",value=85},{label="Quality",value=90},{label="Uptime",value=80},{label="Cost",value=52}}},
  FunnelChart={Title="Conversion funnel",Data={{label="Visitors",value=100},{label="Trials",value=68},{label="Qualified",value=45},{label="Paid",value=24}}},
  GaugeChart={Title="Availability",Value=92,Data={92}},
  TreemapChart=modelUsageOptions(),
 }
 return config[name] or {Title=requested,Text=requested,TriggerText="Open "..requested}
end
win:AddTab({Title="Components",IconName="grid",Icon="▦",Build=function(tab)
 header(tab.Content,"Component explorer","Search and try the complete native component catalog.")
 local current,preview
 local function select(name)
  if current then current:Destroy();current=nil end
  local ok,result=pcall(function()
   return ui:Create(name,preview.Body,componentOptions(name))
  end)
  if ok then
   current=result
   if name=="FormField" then ui:Input(current.Content,{Placeholder="Example text"}) end
  else current=ui:Alert(preview.Body,{Title="Example could not mount",Text=tostring(result),Variant="warning"}) end
 end
 local showcaseNames={}
 for _,name in ipairs(ui:GetComponents()) do if name~="FunnelChart" then table.insert(showcaseNames,name) end end
 ui:Combobox(tab.Content,{TriggerText="Find a component by name",Options=showcaseNames,OnChanged=select})
 preview=ui:Card(tab.Content,{Title="Live preview",Description="Every item here uses native Roblox controls and local sample data."})
 select("Button")
end})

-- Review-only startup evidence: Roblox engine mounts the UI before reporting success.
if game:GetService("RunService"):IsStudio() then
 task.defer(function()
  local title=win.Root and win.Root:FindFirstChild("TopBar")
  assert(ui.Root.Parent and win.Root.Parent and win.Selected and title,"Ethereal V7 did not mount")
  local sampleText
  for _,v in ipairs(title:GetDescendants()) do if v:IsA("TextLabel") and v.Text=="Ethereal UI" then sampleText=v;break end end
  print("ETHEREAL_V7_READY",UI.Version,#ui.Root:GetDescendants(),sampleText and sampleText.FontFace.Family or "header font unknown")
 end)
end

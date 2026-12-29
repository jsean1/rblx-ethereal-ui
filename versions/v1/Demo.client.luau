-- Put this in StarterPlayer > StarterPlayerScripts. Install the ModuleScript
-- EtherealUI in ReplicatedStorage. This demo only displays local sample data.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))
local ui=UI.new({Theme="Dark",Name="EtherealShowcase"})
local win=ui:CreateWindow({Title="Ethereal UI",Subtitle="Native Roblox • Component playground"})
local sample={{label="Mon",value=18},{label="Tue",value=31},{label="Wed",value=27},{label="Thu",value=49},{label="Fri",value=62},{label="Sat",value=54},{label="Sun",value=76}}

win:AddTab({Title="Overview",Build=function(tab)
 ui:PageHeaderBar(tab.Content,{Title="Analytics overview",Description="Interactive native widgets and semantic light/dark tokens."})
 ui:MetricGrid(tab.Content,{Title=false,Items={
  {Title="Active sessions",Value="1,428",Trend="+8.4%"},
  {Title="Completion",Value="99.4%",Trend="+1.2%"},
  {Title="Latency",Value="18 ms",Trend="-4.1%"},
  {Title="Availability",Value="98.2%",Trend="+0.5%"}
 }})
 ui:AreaChart(tab.Content,{Title="Weekly activity",Height=230,Data=sample})
 ui:DataTable(tab.Content,{Title="Recent activity",Columns={{Key="Name",Label="Activity"},{Key="Status",Label="Status"},{Key="Count",Label="Count"}},Rows={
  {Id=1,Name="Workspace review",Status="Complete",Count=42},
  {Id=2,Name="Component audit",Status="In progress",Count=12},
  {Id=3,Name="Theme update",Status="Complete",Count=24},
  {Id=4,Name="Layout preview",Status="Ready",Count=8}
 },PageSize=4})
end})

win:AddTab({Title="Controls",Build=function(tab)
 local c=ui:Card(tab.Content,{Title="Base controls",Description="Try state changes and callbacks."})
 local body=c.Body
 for _,variant in ipairs({"primary","secondary","outline","ghost","destructive","glow"}) do
  ui:Button(body,{Text=variant,Variant=variant,OnClick=function() print(variant) end})
 end
 local value=ui:Slider(body,{Title="Opacity",Min=0,Max=100,Value=65})
 ui:NumberInput(body,{Min=0,Max=100,Value=65,OnChanged=function(n) value:SetValue(n) end})
 ui:Switch(body,{Title="Notifications",Value=true})
 ui:Checkbox(body,{Title="Enable preview",Value=false})
 ui:RadioGroup(body,{Options={"Compact","Comfortable","Spacious"},Value="Comfortable"})
 ui:SegmentedControl(body,{Options={"7 days","30 days","90 days"},Value="7 days"})
 ui:ColorPicker(body,{Value="#2563eb"})
 ui:Rating(body,{Value=4})
 ui:Input(body,{Placeholder="Enter a display name..."})
 ui:Textarea(body,{Placeholder="Type a note..."})
 ui:TagInput(body,{Value={"Design","Luau"}})
end})

win:AddTab({Title="Menus & dialogs",Build=function(tab)
 ui:Combobox(tab.Content,{Options={"Design","Development","Operations","Analytics"}})
 ui:CommandPalette(tab.Content,{Options={"Overview","Controls","Charts","Components"},OnSelect=function(name) win:SelectTab(name) end})
 ui:DatePicker(tab.Content,{Value="2027-01-01"})
 ui:DateRangePicker(tab.Content,{Value={Start="2027-01-01",End="2027-01-07"}})
 ui:AlertDialog(tab.Content,{TriggerText="Open confirmation",Title="Reset sample?",Description="Nothing in your account is changed.",OnConfirm=function() print("Confirmed sample") end})
 ui:Drawer(tab.Content,{TriggerText="Open settings drawer",Title="Settings",Render=function(p)
  ui:Switch(p,{Title="Sample setting",Value=true})
 end})
 ui:Toast(tab.Content,{TriggerText="Show notification",Title="Saved",Description="Example changes saved locally."})
end})

win:AddTab({Title="Charts",Build=function(tab)
 for _,name in ipairs({"AreaChart","BarChart","LineChart","DonutChart","RadialChart","HeatmapChart","CandlestickChart","DepthChart","RadarChart","FunnelChart","GaugeChart","TreemapChart"}) do
  local data=sample
  if name=="HeatmapChart" then data={{1,3,5,2},{6,7,2,3},{2,5,8,4}}
  elseif name=="CandlestickChart" then data={{label="Mon",open=30,high=38,low=25,close=35},{label="Tue",open=35,high=42,low=29,close=32},{label="Wed",open=32,high=47,low=29,close=45}}
  elseif name=="GaugeChart" then data={78}
  end
  ui:Create(name,tab.Content,{Title=name,Data=data})
 end
end})

win:AddTab({Title="Workflows",Build=function(tab)
 ui:PromptComposer(tab.Content,{
  Context="main/ethereal-ui", Models={"Claude","GPT","Gemini"}, SelectedModel="Claude",
  Attachments={{Id="image",Name="hero-ui.png",Kind="Image",Size="1.8 MB",Progress=.84},{Id="sheet",Name="payroll.csv",Kind="Document",Size="124 KB",Progress=1}},
  Suggestions={"Generate overview","Switch theme","Inspect components"},
  AutoSync=true,OnSubmit=function(text,attachments,model) print("Local demo submit",text,model,#attachments) end,
  OnAttach=function(handle,kind) handle:AddAttachment({Name="sample-"..tostring(kind or "asset"),Kind=kind,Size="12 KB",Progress=1}) end
 })
 ui:CommandSearchStream(tab.Content,{
  QueryCount=3,Latency=18,Results={{Title="Design-system tokens",Category="Documentation",Source="Tokens",Detail="Light and dark palette roles"},{Title="Accessible inputs",Category="Components",Source="UI",Detail="Shared labels, focus states and keyboard shortcuts"},{Title="Metrics dashboard",Category="Templates",Source="Examples",Detail="Interactive charts and tables"}},
  Trace={{Title="Read component registry",Status="Complete",Duration="8 ms"},{Title="Filter matching widgets",Status="Complete",Duration="10 ms"}}
 })
 ui:AgentProgress(tab.Content,{Stages={{Title="Read workspace configuration",Duration="140 ms",Detail="Loaded local sample data"},{Title="Apply semantic tokens",Duration="320 ms",Detail="Colors updated"},{Title="Build native components",Duration="610 ms",Detail="Mounting the visible page"},{Title="Mount statistics",Detail="Waiting for selection"},{Title="Review output",Detail="Verify device layout"}},Stage=3})
 ui:TokenUsage(tab.Content,{Segments={{Label="System & tools",Value=420000},{Label="Workspace",Value=240000},{Label="Output",Value=160000}},Limit=1000000,PlanName="Enterprise",PlanStatus="Active",Quotas={{Label="5-hour burst",Usage=.38,Reset="2 hr 46 min"},{Label="Weekly usage",Usage=.64,Reset="Tue 2 pm"}}})
 ui:KanbanBoard(tab.Content,{Columns={"To do","Active","Done"},Items={{Id="a",Title="Review UI",Column="To do"},{Id="b",Title="Build widgets",Column="Active"}}})
 ui:NotificationCenter(tab.Content,{Items={{Id="one",Title="A local sample notification",Read=false}}})
end})

win:AddTab({Title="Components",Build=function(tab)
 ui:Alert(tab.Content,{Title="Component explorer",Text="Select any public constructor. Defaults open a local example."})
 local current
 local preview=ui:Card(tab.Content,{Title="Preview"})
 local function select(name)
  if current then current:Destroy();current=nil end
  local ok,result=pcall(function()
   return ui:Create(name,preview.Body,{Title=name,Text=name,TriggerText="Open "..name})
  end)
  if ok then current=result
  else current=ui:Alert(preview.Body,{Title="Supply component options",Text=tostring(result),Variant="warning"}) end
 end
 -- Use a native choice list. Render just one widget, not all 131 at once.
 ui:Combobox(tab.Content,{Options=ui:GetComponents(),OnChanged=select})
 select("Button")
end})

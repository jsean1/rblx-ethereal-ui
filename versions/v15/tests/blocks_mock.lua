UDim2={new=function(...) return {...} end}
Vector2={new=function(x,y)return {X=x,Y=y} end}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k)return k end})end})
table.clone=function(t)local x={};for k,v in pairs(t)do x[k]=v end;return x end
table.find=function(t,x)for i,v in ipairs(t)do if v==x then return i end end end
math.clamp=function(v,a,b)return math.min(math.max(a,v),b) end
local c={}
function c:create(k,p,t) local v=table.clone(t or {});v.ClassName=k;v.Parent=p;v.Destroying={};v.Visible=v.Visible~=false;v.Children={};v.AbsoluteSize={X=700,Y=100};v.Activated={};v.FocusLost={}
 function v:GetPropertyChangedSignal(s) self.Signals=self.Signals or {}; self.Signals[s]=self.Signals[s] or {}; return self.Signals[s] end
 function v:IsA(s)return s=="GuiObject"end
 function v:SetAttribute(k,val) self[k]=val end
 function v:GetAttribute(k) return self[k] end
 function v:GetChildren()return table.clone(self.Children)end
 function v:Destroy() self.Destroyed=true;if self.Destroying[1] then self.Destroying[1]() end;if p then for i,w in ipairs(p.Children) do if w==self then table.remove(p.Children,i);break end end end end
 if p then table.insert(p.Children,v)end;return v end
function c:frame(p,props) return self:create("Frame",p,props)end
function c:button(p,s,props)local v=self:create("TextButton",p,props);v.Text=s;return v end
function c:text(p,s,props)local v=self:create("TextLabel",p,props);v.Text=s;return v end
function c:font(obj,font) obj.Font=font;return obj end
for _,n in ipairs({"bind","radius","stroke","pad","list"}) do c[n]=function()end end
function c:connect(_,signal,fn) signal[1]=fn end
function c:emit(fn,...) return fn(...) end
function c:AreaChart(p) return {Root=self:frame(p,{})} end
c.CandlestickChart=c.AreaChart
local m=dofile(arg[1] or "Blocks.luau")
local root=c:frame(nil,{})
local count=0;for k,f in pairs(m) do local ok,out=pcall(f,c,root,{});assert(ok,k..": "..tostring(out));assert(out.Root,k);out:Destroy();count=count+1 end
local t=m.DataTable(c,root,{Rows={{Id="A",Name="b"},{Id="B",Name="a"}}});t:Sort("Name");t:SetRows({});t:Sort("Name");assert(not next(t:GetSelection()))
local shell=m.InteractiveShell(c,root,{Pages={{Id="a"},{Id="b"}}});assert(shell:Navigate("b"));assert(not shell:Navigate("missing"))
print(count.." constructors and DataTable, InteractiveShell functional smoke checks passed in a GUI construction mock (not Roblox).")
local prompt=m.PromptComposer(c,root,{Models={"A","B"},OnSubmit=function(text,files,model) assert(text=="test");assert(files[1].Progress==.75);assert(model=="B") end})
local id=prompt:AddAttachment({Name="demo.lua",Kind="code",Progress=0.5})
assert(prompt:SetAttachmentProgress(id,.75));assert(not prompt:SetAttachmentProgress("missing",1))
prompt:SetModel("B");prompt.Input.Text="test";prompt:Submit();assert(not prompt:RemoveAttachment(id))
local usage=m.TokenUsage(c,root,{Segments={{Label="system",Value=500},{Label="docs",Value=250}},Limit=1000})
assert(usage.Total==750 and usage.Limit==1000);usage:Set(100,500);assert(usage.Total==100)
local workflow=m.AgentProgress(c,root,{Stages={{Title="One",Detail="public log"},{Title="Two"}}});workflow:SetStage(2);assert(workflow.Stage==2);assert(workflow:Inspect(1));assert(not workflow:Inspect(8));workflow:SetPaused(true);assert(workflow.Paused)
local search=m.CommandSearchStream(c,root,{Results={{Title="Alpha",Category="Docs",Source="Index"}}});search:SetQuery("zz");search:SetResults({{Title="zz"}},18,1);search:AddTrace({Title="Finished"})
local data=m.DataTable(c,root,{Rows={{Id=1,Name="Alpha",Status="Active"},{Id=2,Name="Beta",Status="Pending"}}});data:SetFilter("Active");data:SetFilter("All");assert(data:SetColumnVisible("Name",false));assert(not data:SetColumnVisible("Status",false));data:Open({Name="Alpha",Status="Active"})
print("Enhanced composer metadata, token segments, workflow inspect/pause, search stream, data table filters and column visibility passed.")

-- Shared grid geometry: fixed check/detail slots, no status/revenue overlap.
local tableView=m.DataTable(c,root,{Columns={{Key="Name",Label="Account"},{Key="Status"},{Key="Count",Label="Revenue",Format=function(v)return "$"..v end}},Rows={{Id=1,Name=string.rep("Long account ",10),Email="very.long.email@example.com",Status="Waiting for long approval",Count=987654321}},PageSize=1})
local function named(o,n) for _,node in ipairs(o.Children) do if node.Name==n then return node end end end
local vp=assert(named(tableView.Root,"TableViewport"));local grid=assert(named(vp,"TableGrid"));local header=assert(named(grid,"TableHeaders"));local body=assert(named(grid,"Rows"));local row=assert(named(body,"TableRow"))
local function abs(udim,width) return udim[1]*width+(udim[2] or 0) end
for _,width in ipairs({220,320,480,700,1200}) do
 vp.AbsoluteSize.X=width;vp.Signals.AbsoluteSize[1]()
 local actual=abs(grid.Size,width);assert(actual>=width)
 local last=36
 for _,key in ipairs({"Name","Status","Count"}) do
  local hr=assert(named(header,"Cell_"..key));local br=assert(named(row,"Cell_"..key))
  local left=abs(br.Position,actual);local size=abs(br.Size,actual)
  assert(math.abs(left-abs(hr.Position,actual))<.001);assert(math.abs(size-abs(hr.Size,actual))<.001)
  assert(left>=last-.001);assert(size>0);last=left+size
  if key=="Status" then local badge=assert(named(br,"StatusPill"));assert(abs(badge.Position,size)+abs(badge.Size,size)<=size);assert(badge.Size[4]==18) end
  if key=="Count" then local amount=br.Children[1];assert(amount.Text=="$987654321");assert(amount.TextXAlignment==Enum.TextXAlignment.Right) end
 end
 assert(math.abs(last-(actual-30))<.001)
 assert(vp.CanvasSize[2]==actual)
end
print("Long account/email/status/revenue geometry passed at 220/320/480/700/1200px (headless model, not Studio).")

-- Real timer control is simulated by a deterministic delayed callback queue.
local delayed={};task={delay=function(seconds,fn) assert(seconds>=.15);table.insert(delayed,fn)end}
local tweenCount=0;function c:Tween(obj,props,duration) assert(duration<=.2);tweenCount=tweenCount+1;for k,v in pairs(props) do obj[k]=v end end
local owner=c:frame(nil,{})
local done=0;local steps=0;local adds=0
local flow=m.AgentProgress(c,owner,{Stages={{Title="One",Seconds=.3},{Title="Two",Seconds=.3}},Simulate=true,OnComplete=function()done=done+1 end,OnStageComplete=function()steps=steps+1 end,OnAddStage=function()adds=adds+1 end})
local function tick() local fn=table.remove(delayed,1);assert(fn,"timer not scheduled");fn() end
assert(#delayed==1);tick();assert(flow.Stage==1 and flow.Progress>0 and #delayed==1)
local controls=assert(named(flow.Root,"WorkflowControls"));local toggle=assert(named(controls,"WorkflowPause"));toggle.Activated[1]();local saved=flow.Progress;assert(flow.Paused and toggle.Text=="Resume");tick();assert(flow.Progress==saved and #delayed==0)
toggle.Activated[1]();assert(not flow.Paused and #delayed==1);tick();assert(flow.Stage==2 and steps==1)
owner.Visible=false;owner.Signals.Visible[1]();saved=flow.Progress;tick();assert(flow.Progress==saved and #delayed==0)
owner.Visible=true;owner.Signals.Visible[1]();assert(#delayed==1)
local plus=assert(named(controls,"WorkflowAdd"));plus.Activated[1]();assert(flow.StageCount==3 and adds==1)
for i=1,100 do if #delayed==0 then break end;tick() end
assert(flow.Completed and flow.Progress==1 and done==1 and steps==3 and #delayed==0 and toggle.Text=="Replay")
toggle.Activated[1]();assert(flow.Stage==1 and not flow.Completed and #delayed==1);saved=flow.Progress;flow:Destroy();tick();assert(flow.Progress==saved and #delayed==0 and tweenCount>0)
print("Workflow local timer passed pause/resume, hidden ancestor, add, completion, replay and cleanup checks.")
local tokens=m.TokenUsage(c,root,{Segments={{Label=string.rep("LONG TOKEN LABEL ",10),Value=640000},{Label="Output",Value=200000}},Limit=1000000})
local ctx=assert(named(tokens.Root,"Context"));local legend=assert(named(ctx,"Breakdown"))
for _,r in ipairs(legend.Children) do
 if r.Name=="TokenLegendRow" then local dot=assert(named(r,"TokenSwatch"));assert(dot.Size[1]==0 and dot.Size[2]==8 and dot.Size[3]==0 and dot.Size[4]==8)
 for _,width in ipairs({160,220,400}) do
  local text=r.Children[2];local count=r.Children[3]
  assert(abs(dot.Position,width)+abs(dot.Size,width)<=abs(text.Position,width))
  assert(abs(text.Position,width)+abs(text.Size,width)<=abs(count.Position,width))
 end end
end
print("Token swatches fixed 8x8px, labels and right-aligned token counts do not overlap at 160/220/400px.")

local kpi=m.MetricGrid(c,root,{Title=false,Items={{Title="Monthly recurring revenue",Value="$999,999",Trend="+14.2%",Description="Compared to last month"},{Title="Active subscribers",Value="4,892"},{Title="Retention",Value="118.6%"},{Title="Churn",Value="1.24%"}}})
local holder=assert(named(kpi.Root,"Metrics"));local cards=holder:GetChildren();assert(#cards==4)
for _,fixture in ipairs({{850,4},{460,2},{220,1},{850,4},{1920,4},{2400,4},{440,2},{2400,4}}) do
 local width,n=fixture[1],fixture[2];kpi.Root.AbsoluteSize.X=width;kpi.Root.Signals.AbsoluteSize[1]()
 local height=kpi.Root.Size[4];local cw=(width-16*(n-1))/n;local ch=cw>=300 and 172 or cw>=220 and 144 or 136;assert(height==math.ceil(4/n)*ch+(math.ceil(4/n)-1)*16)
 assert(holder.Size[4]==height)
 for i,card in ipairs(cards) do
  assert(holder.Children[i]==card,"card object unexpectedly replaced")
  local x,w,y,h=abs(card.Position,width),abs(card.Size,width),card.Position[4],card.Size[4]
  assert(x>=0 and x+w<=width+.001 and y>=0 and y+h<=height)
  if i>1 and (i-1)%n~=0 then local prev=cards[i-1];assert(math.abs(x-(abs(prev.Position,width)+abs(prev.Size,width)+16))<.001) end
 end
end
print("Explicit KPI grid containment, 16px gaps, preserved cards, and 4→2→1→4 reflow passed.")

-- V5 selection real button hit box vs smaller visual, avatar optional; no row/header shifts.
local chosen={}
local table5=m.DataTable(c,root,{Rows={{Id=7,Name=string.rep("Long account ",16),Initials="LA",Email="long@example.test",Status="Active"},{Id=8,Name="No image",Avatar="https://example.test/avatar",Status="Past Due"}},OnSelection=function(id,on)chosen[id]=on end})
local view5=assert(named(table5.Root,"TableViewport"));local grid5=assert(named(view5,"TableGrid"));local body5=assert(named(grid5,"Rows"));local head5=assert(named(grid5,"TableHeaders"))
local row5=assert(named(body5,"TableRow"));local btn5=assert(named(row5,"Selection"));local square=assert(named(btn5,"Checkbox"))
assert(btn5.Size[2]==24 and btn5.Size[4]==24);assert(square.Size[2]==16 and square.Size[4]==16 and square.Position[2]==4 and square.Position[4]==4)
assert(named(square,"CheckMark").Text=="");btn5.Activated[1]();assert(chosen[7] and table5:GetSelection()[7])
local header5=assert(named(head5,"Selection"));local marker=assert(named(named(header5,"Checkbox"),"CheckMark"));assert(marker.Text=="−");header5.Activated[1]();assert(chosen[7] and chosen[8] and table5:GetSelection()[8]);assert(marker.Text=="✓")
header5.Activated[1]();assert(not chosen[7] and not chosen[8] and marker.Text=="")
local first=assert(named(body5,"TableRow"));local name5=assert(named(first,"Cell_Name"));local a=assert(named(name5,"AccountAvatar"));assert(a.Size[2]==26)
for _,r in ipairs(body5.Children) do if r.Name=="TableRow" and r~=first then assert(not named(assert(named(r,"Cell_Name")),"AccountAvatar")) end end
print("V5 16px checkbox, mixed/select-all/deselect callbacks, optional avatar and no external avatar loading passed.")
-- V5 details, image validation, icon fallback, expand and step selection callbacks.
local inspected,expanded
local inspect5=m.AgentProgress(c,root,{Stages={{Title="Read",Summary="Read sample files",Detail=string.rep("Source details ",8),Timestamp="12:00",Icon="⌘"},{Title="Render",Summary="Render assets",Detail="Pixel proof",Image="rbxassetid://123"},{Title="External URL rejected",Image="https://example.test/x.png",Icon="?"}},OnInspect=function(i)inspected=i end,OnDetailExpanded=function(v)expanded=v end})
local info5=assert(named(inspect5.Root,"WorkflowDetail"));local top5=assert(named(info5,"WorkflowDetailHeader"));local tile5=assert(named(top5,"WorkflowIllustration"));local icon5=assert(named(tile5,"WorkflowIcon"));local image5=assert(named(tile5,"WorkflowImage"))
assert(inspected==1 and icon5.Visible and not image5.Visible);assert(named(info5,"WorkflowSummary").Text=="Read sample files");assert(named(top5,"WorkflowDetailStatus").Text:find("12:00",1,true))
local expand5=assert(named(info5,"WorkflowExpand"));expand5.Activated[1]();assert(expanded and inspect5.DetailExpanded and named(info5,"WorkflowFullDetail").Visible)
assert(inspect5:Inspect(2) and inspected==2 and image5.Visible and image5.Image=="rbxassetid://123" and not icon5.Visible and not inspect5.DetailExpanded)
inspect5:Inspect(3);assert(not image5.Visible and image5.Image=="" and icon5.Visible and icon5.Text=="?")
assert(not inspect5:Inspect(99))
print("V5 workflow step imagery, invalid external image fallback, expandable public description and inspection callbacks passed.")

local renders=0
local preview5=m.AgentProgress(c,root,{Stages={{Title="Snapshot",RenderPreview=function(parent,stage) assert(stage.Title=="Snapshot");renders=renders+1;c:frame(parent,{Name="LocalPreview"}) end},{Title="Done"}}})
assert(renders==1);preview5:Inspect(1);assert(renders==1);preview5:Advance(.15);assert(renders==1)
local previewFrame=assert(named(named(preview5.Root,"WorkflowDetail"),"WorkflowPreview"));local artwork5=assert(named(previewFrame,"WorkflowArtwork"));assert(previewFrame.Visible and named(artwork5,"LocalPreview"))
preview5:Inspect(2);assert(not previewFrame.Visible and not named(artwork5,"LocalPreview"));preview5:Inspect(1);assert(renders==2 and previewFrame.Visible)
print("V5 caller-native preview mounts only when inspected stage changes and cleans prior art.")


-- V6 geometry: responsive internal layout, sparkline line width, title/value no overlap.
local k6=m.StatCard(c,root,{Title="Long monthly recurring revenue title",Value="$128,430",Trend="-0.4%",HigherIsBetter=false,Description="Compared to the last month",Sparkline={3,7,4,9,8,15}})
local value6=assert(named(k6.Root,"MetricValue"));local trend6=assert(named(k6.Root,"MetricTrend"));local title6=assert(named(k6.Root,"MetricTitle"));local caption6=assert(named(k6.Root,"MetricComparison"));local chart6=assert(named(k6.Root,"MetricSparkline"));assert(value6.TextSize==24 and title6.TextSize==12 and caption6.TextSize==11 and trend6.BackgroundTransparency==.9)
local segment6=chart6.Children[1]
for _,w in ipairs({160,200,260,340,700,1200,1920,2400}) do
 k6:Layout(w)
 local height=k6.Root.Size[4];local pad=k6.Root:GetAttribute("MetricPadding")
 assert(height>=124 and height<=172);assert(pad==12 or pad==16 or pad==20)
 assert(abs(title6.Position,w)+abs(title6.Size,w)<=abs(trend6.Position,w))
 assert(value6.Position[4]+value6.Size[4]<=caption6.Position[4]);assert(caption6.Position[4]+caption6.Size[4]<=height)
 assert(abs(chart6.Position,w)+abs(chart6.Size,w)<=w)
 assert(chart6.Position[4]+chart6.Size[4]<=height)
 if w>=200 then assert(abs(value6.Position,w)+abs(value6.Size,w)<=abs(chart6.Position,w)) end
 assert(#chart6.Children==5 and chart6.Children[1]==segment6 and segment6.Size[4]==2)
end
assert(k6.Root.Size[4]==172 and k6.Root:GetAttribute("MetricPadding")==20);assert(chart6.Size[2]==104 and trend6.Size[2]==70)
k6:Set("480","+5%");assert(value6.Text=="480" and named(trend6,"TrendText").Text:find("+5%",1,true))
local pk6=m.ProgressMetricCard(c,root,{Title="Quota",Value="80%",Progress=.8});assert(named(pk6.Root,"MetricProgress"));pk6:SetProgress(.25)
print("V6 metric cards: measured hierarchy, persistent 2px sparkline, wide 172px height, responsive insets, progress API passed.")


-- V6 native integer edges: Roblox does not retain fractional UDim offsets.
local exact6=m.DataTable(c,root,{Columns={{Key="Name",Weight=1.71,MinWidth=183.4},{Key="Status",Weight=.93,MinWidth=109.5},{Key="Revenue",Weight=1.29,Align="Right",MinWidth=112.1}},Rows={{Id=1,Name="Customer",Status="Active",Revenue=99999999}}})
local vp6=assert(named(exact6.Root,"TableViewport"));local grid6=assert(named(vp6,"TableGrid"));local header6=assert(named(grid6,"TableHeaders"));local body6=assert(named(grid6,"Rows"));local row6=assert(named(body6,"TableRow"))
for w=220,2400 do
 vp6.AbsoluteSize.X=w;vp6.Signals.AbsoluteSize[1]()
 local right=36
 for _,key in ipairs({"Name","Status","Revenue"}) do
  local hcell=assert(named(header6,"Cell_"..key));local cell=assert(named(row6,"Cell_"..key))
  assert(cell.Position[1]==0 and cell.Size[1]==0 and cell.Position[2]%1==0 and cell.Size[2]%1==0)
  assert(cell.Position[2]==right and hcell.Position[2]==right and cell.Size[2]==hcell.Size[2])
  right=right+cell.Size[2]
 end
 assert(right==grid6.Size[2]-30)
end
print("V6 integer column boundaries exact across every integer viewport width 220–2400, including fractional weights/min widths.")


-- V6 maximize: table toolbar must not collide or exceed viewport as width grows.
local toolbar6=assert(named(exact6.Root,"TableToolbar"))
for _,width in ipairs({220,440,760,1080,1440,1920,2400}) do
 toolbar6.AbsoluteSize.X=width;toolbar6.Signals.AbsoluteSize[1]()
 local controls={}
 for _,obj in ipairs(toolbar6.Children) do
  if obj.ClassName=="TextBox" or obj.ClassName=="TextButton" then
   local x=abs(obj.Position or UDim2.new(0,0,0,0),width);local y=(obj.Position or {0,0,0,0})[4];local w=abs(obj.Size,width);local h=obj.Size[4]
   assert(x>=0 and x+w<=width+.001 and y>=0 and y+h<=toolbar6.Size[4])
   for _,r in ipairs(controls) do assert(x+w<=r.x or r.x+r.w<=x or y+h<=r.y or r.y+r.h<=y) end
   table.insert(controls,{x=x,y=y,w=w,h=h})
  end
 end
 assert(#controls==4)
end
print("V6 maximize widths: KPI enclosure and stable identity through 2400px; fixed 104px sparkline and 70px trend cap; table toolbar non-overlap at 220/440/760/1080/1440/1920/2400.")

-- V7 local drawer mounting/formatting, table query, direct Kanban movement.
local drawerCreated,drawerOpens,drawerCloses=0,0,0
function c:Drawer(parent,opts)
 drawerCreated=drawerCreated+1;local r=self:frame(parent,{Name=opts.Name});local trigger=self:button(r,"",{});local mock={Root=r,Trigger=trigger}
 function mock:Open() drawerOpens=drawerOpens+1;self.MockContent=self.Root;opts.Render(self.Root) end
 function mock:Close() drawerCloses=drawerCloses+1 end
 return mock
end
local opened
local table7=m.DataTable(c,root,{Columns={{Key="Name"},{Key="Revenue",Align="Right",Format=function(v)return "$"..v end}},Rows={{Id=1,Name="Alpha",Revenue=800},{Id=2,Name="Beta",Revenue=200}},OnOpen=function(row)opened=row end})
assert(drawerCreated==0);local row7={Name="Alpha",Revenue=800};table7:Open(row7);assert(drawerCreated==1 and drawerOpens==1 and opened==row7)
local contents7=assert(named(table7.RecordDrawer.Root,"RecordDetailContent"));local formatted=false
for _,item in ipairs(contents7.Children) do if item.Text=="$800" then formatted=true end end
assert(formatted,"drawer missing formatted field")
table7:Open({Name="Beta",Revenue=200});assert(drawerCreated==1 and drawerOpens==2);table7:CloseDetails();assert(drawerCloses==3)
table7:SetQuery("Beta");local qbody=named(named(named(table7.Root,"TableViewport"),"TableGrid"),"Rows");local matches=0
for _,r in ipairs(qbody.Children) do if r.Name=="TableRow" then matches=matches+1 end end
assert(matches==1)
local moved,added
local board7=m.KanbanBoard(c,root,{Columns={"New","Active","Done"},Items={{Id="A",Title="Audit",Category="Finance"},{Id="B",Title="Draw",Category="Design"}},OnMove=function(id,lane)moved={id,lane} end,OnAdd=function(rec)added=rec end})
assert(board7:Move("A","Done") and moved[1]=="A" and moved[2]=="Done" and board7:GetItems()[1].Column=="Done")
assert(not board7:Move("missing","Done") and not board7:Move("A","missing"))
local newId=board7:Add({Title="Budget",Category="Finance",Column="Active"});assert(newId and added.Id==newId)
assert(board7:SetLaneFilter("Done") and not board7:SetLaneFilter("missing"));board7:SetQuery("Finance")
local lanes7=assert(named(board7.Root,"KanbanLanes"));assert(not lanes7.Children[1].Visible and lanes7.Children[3].Visible)
assert(board7:SetLaneFilter(nil) and board7:GetItems()[3].Column=="Active")
print("PASS V7 lazy table drawer, formatted record, query, direct Kanban state/move/add/search/filter callbacks")

local function deep(o,n) if o.Name==n then return o end;for _,child in ipairs(o.Children) do local f=deep(child,n);if f then return f end end end
local modal8
function c:Modal(parent,opts)
 local r=self:frame(parent,{Name=opts.Name});local state={Root=r,Trigger=self:button(r,"",{})}
 function state:Open() self.Opened=true;self.Content=c:frame(nil,{});opts.Render(self.Content) end
 function state:Close() self.Opened=false end
 modal8=state;return state
end
function c:Select(parent,opts)
 local r=self:frame(parent,{});local trigger=self:button(r,"",{});local h={Root=r,Trigger=trigger}
 function h:SetValue(v) self.Value=v end
 function h:SetOptions(v) self.Options=v end
 function h:Choose(v) self:SetValue(v);if opts.OnChanged then opts.OnChanged(v) end end
 trigger._Select=h;return h
end
local changed8,deleted8,added8
local b8=m.KanbanBoard(c,root,{Columns={{Id="todo",Label="To do"},{Id="active",Label="Active"},{Id="done",Label="Done"}},Items={{Id="A",Title="Audit layout",Priority="Urgent",Category="Design",Description="Inspect dashboard",Column="todo"},{Id="B",Title="Review accounts",Category="Finance",Column="active"}},OnMove=function(id,lane)changed8={id,lane} end,OnRemove=function(id)deleted8=id end,OnAdd=function(rec)added8=rec end})
local lanes8=assert(named(b8.Root,"KanbanLanes"))
for _,width in ipairs({130,220,530,540,760,1440,2400,220}) do
 lanes8.AbsoluteSize.X=width;lanes8.Signals.AbsoluteSize[1]()
 local rects={};for _,lane in ipairs(lanes8.Children) do
  local x,y,w,h=lane.Position[2],lane.Position[4],lane.Size[2],lane.Size[4]
  assert(x>=0 and x+w<=lanes8.CanvasSize[2]+.001 and y>=0 and y+h<=lanes8.CanvasSize[4])
  for _,r in ipairs(rects) do assert(x+w<=r.x or r.x+r.w<=x or y+h<=r.y or r.y+r.h<=y) end
  table.insert(rects,{x=x,y=y,w=w,h=h})
 end
 assert(b8.ColumnCount==(width>=540 and 3 or 1))
end
local task8=assert(named(lanes8.Children[1],"KanbanTask"));deep(task8,"TaskMoveRight").Activated[1]();assert(changed8[1]=="A" and changed8[2]=="active")
assert(b8:SetCategoryFilter("Finance"));assert(not task8.Visible);assert(b8:SetCategoryFilter(nil) and task8.Visible)
local toolbar8=assert(named(b8.Root,"KanbanToolbar"));local filter8=assert(named(toolbar8,"KanbanLaneFilter")).Children[1].Children[1]._Select
filter8:Choose("done");assert(not lanes8.Children[1].Visible and lanes8.Children[3].Visible);filter8:Choose("__all");assert(lanes8.Children[1].Visible)
b8:OpenCreate();assert(modal8.Opened)
local form8=assert(deep(modal8.Content,"KanbanCreateForm"));local submit8=assert(deep(form8,"KanbanSubmit"));submit8.Activated[1]();assert(modal8.Opened)
local boxes8={};for _,obj in ipairs(form8.Children) do if obj.ClassName=="TextBox" then table.insert(boxes8,obj) end end
boxes8[1].Text="New investigation";boxes8[2].Text="QA";boxes8[3].Text="Test native modal"
deep(form8,"TaskStartingColumn").Activated[1]();deep(form8,"TaskPriorityChoice").Activated[1]();submit8.Activated[1]()
assert(not modal8.Opened and added8.Category=="QA" and added8.Priority=="Low" and added8.Column=="active")
deep(task8,"TaskRemove").Activated[1]();assert(deleted8=="A" and not b8:Remove("A"))
print("PASS V8 Kanban lanes 130–2400px, direct arrows/delete, native all filters and validated modal task creation")
local copies8
local chat8=m.AIChatThread(c,root,{Messages={{Role="assistant",Author="Agent",Timestamp="12:00",Text="Local result",ToolCalls={{ToolName="read report",Status="success",DurationMs=120,InputSummary="sample",OutputJson='{"ok":true}'}},ArtifactTitle="report.lua",ArtifactCode="return 42"}},OnCopyArtifact=function(code,title,index)copies8={code,title,index} end})
local code8=assert(deep(chat8.Root,"CodeArtifactCard"));local tool8=assert(deep(chat8.Root,"ToolCallExecutionCard"));assert(not deep(code8,"ArtifactText") and not deep(tool8,"ArtifactText"))
assert(chat8:SetToolExpanded(1,1,true));assert(deep(tool8,"ArtifactText").TextEditable==false);assert(chat8:SetToolExpanded(1,1,false))
assert(chat8:SetArtifactExpanded(1,true));local artifact8=assert(deep(code8,"ArtifactText"));assert(artifact8.Text=="return 42" and artifact8.TextEditable==false)
chat8:SetArtifactExpanded(1,false);assert(chat8:RequestArtifactCopy(1)=="return 42" and copies8[1]=="return 42" and copies8[2]=="report.lua" and copies8[3]==1)
local readOnly=m.AIChatThread(c,root,{Messages={{role="assistant",content="local example",artifactTitle="code.txt",artifactCode="print('hi')"}}});assert(deep(readOnly.Root,"ArtifactCopy").Text=="Select code" and readOnly:RequestArtifactCopy(1)=="print('hi')")
print("PASS V8 local chat lazy tool/details, readonly artifact, callback and selection fallback")

-- V9 bounded artwork authored at a constant ratio with no wide-column stretch.
local mounted9=0;local followed9
local flow9=m.AgentProgress(c,root,{Stages={{Title="Build",Seconds=1,RenderPreview=function(parent)mounted9=mounted9+1;c:frame(parent,{Name="FixtureArtwork",Size=UDim2.new(1,0,1,0)})end},{Title="Review",Seconds=1,PreviewImage="rbxassetid://123",PreviewWidth=240,PreviewHeight=90},{Title="Done",Seconds=1,PreviewImage="https://example.test/invalid.png"}},OnFollowChanged=function(v)followed9=v end})
local region9=assert(deep(flow9.Root,"WorkflowPreview"));local art9=assert(deep(region9,"WorkflowArtwork"));local scale9=assert(deep(region9,"WorkflowArtworkScale"))
for _,w in ipairs({120,180,220,280,320,400,760,2400}) do
 region9.AbsoluteSize.X=w;region9.Signals.AbsoluteSize[1]()
 local scaledW=art9.Size[2]*scale9.Scale;local scaledH=art9.Size[4]*scale9.Scale
 assert(scale9.Scale<=1 and scaledW<=w-16+.001 and scaledH<=region9.Size[4]-16+.001)
 assert(art9.Position[1]==.5 and art9.Position[3]==.5 and art9.ClipsDescendants and region9.ClipsDescendants)
end
assert(scale9.Scale==1 and mounted9==1,"wide preview unexpectedly upscaled/remounted")
flow9:Inspect(2);assert(not flow9.FollowActive and region9.Visible and deep(region9,"WorkflowPreviewImage").Image=="rbxassetid://123")
flow9:Advance(1);assert(flow9.Stage==2 and flow9.InspectedStage==2 and deep(flow9.Root,"WorkflowFollow").Visible)
flow9:Advance(1);assert(flow9.Stage==3 and flow9.InspectedStage==2,"simulation overrode pinned review")
deep(flow9.Root,"WorkflowFollow").Activated[1]();assert(flow9.FollowActive and followed9 and flow9.InspectedStage==3 and not region9.Visible and not deep(region9,"WorkflowPreviewImage"))
flow9:SetStage(1);assert(flow9.InspectedStage==1 and mounted9==2 and region9.Visible)
print("PASS V9 centered/scaled artwork containment 120–2400px, valid image/invalid URI handling, no resize remount, pin/follow and replay")
local compact9
local usage9=m.TokenUsage(c,root,{Segments={{Label="System",Value=420000},{Label="Workspace",Value=240000}},Limit=1000000,OnCompact=function(v)compact9=v end})
local legend9=assert(deep(usage9.Root,"Breakdown"));local toggle9=assert(deep(usage9.Root,"ContextCompact"))
toggle9.Activated[1]();assert(usage9.Compacted and compact9 and not legend9.Visible and toggle9.Text=="Expand" and usage9.Total==660000)
usage9:SetSegments({{Label="Updated",Value=300}},500);assert(not legend9.Visible and usage9.Total==300 and usage9.Limit==500)
toggle9.Activated[1]();assert(not usage9.Compacted and compact9==false and legend9.Visible and toggle9.Text=="Compact")
print("PASS V9 compact token view actually hides/reveals breakdown; totals and updates unchanged")


-- V10 page controls dispatch real page state, preserve cross-page selection,
-- and all toolbar/pager controls fit a shared responsive rectangle.
local accounts10={};for i=1,15 do accounts10[i]={Id=i,Name=string.format("Account %02d",i),Status=i%2==0 and "Active" or "Trialing",Revenue=1000+i} end
local changes10={}
local table10=m.DataTable(c,root,{Columns={{Key="Name"},{Key="Status"},{Key="Revenue",Align="Right"}},Rows=accounts10,PageSize=5,OnPageChanged=function(page,pages)changes10[#changes10+1]={page,pages}end})
local pager10=table10.Pager;local toolbar10=table10.Toolbar
local body10=named(named(named(table10.Root,"TableViewport"),"TableGrid"),"Rows")
local function first10()
 local row=assert(named(body10,"TableRow"))
 return assert(named(row,"Cell_Name")).Children[1].Text
end
assert(table10:GetPage()==1 and table10:GetPageCount()==3 and pager10.Indicator.Text=="1 / 3")
assert(not pager10.Prev.Active and not pager10.Prev.Selectable and pager10.Next.Active and first10()=="Account 01")
local selection10=assert(named(named(body10,"TableRow"),"Selection"));selection10.Activated[1]();assert(table10:GetSelection()[1])
pager10.Next.Activated[1]();assert(table10:GetPage()==2 and first10()=="Account 06" and table10:GetSelection()[1] and pager10.Prev.Active)
pager10.Next.Activated[1]();assert(table10:GetPage()==3 and first10()=="Account 11" and not pager10.Next.Active and not pager10.Next.Selectable)
local n10=#changes10;pager10.Next.Activated[1]();assert(not table10:SetPage(99) and #changes10==n10 and table10:GetPage()==3)
pager10.Prev.Activated[1]();assert(first10()=="Account 06" and table10:GetPage()==2)
assert(table10:SetPage(-5) and table10:GetPage()==1 and not table10:SetPage("invalid"))
table10:SetPage(3);table10:SetFilter("Active");assert(table10:GetPage()==1 and table10:GetPageCount()==2 and first10()=="Account 02")
table10:SetFilter("All");table10:SetPage(3);table10:SetQuery("Account 15");assert(table10:GetPage()==1 and table10:GetPageCount()==1 and first10()=="Account 15")
assert(not pager10.Prev.Active and not pager10.Next.Active)
table10:SetQuery("no matches");assert(table10:GetPageCount()==1 and pager10.Indicator.Text=="1 / 1" and pager10.Status.Text:find("0–0 of 0",1,true))
table10:SetQuery("");table10:SetPage(3);table10:Sort("Name");assert(table10:GetPage()==1 and table10:GetPageCount()==3)
table10:SetPage(3);table10:SetRows({accounts10[1]});assert(table10:GetPage()==1 and table10:GetPageCount()==1 and next(table10:GetSelection())==nil and not pager10.Next.Active)
local function rectangle10(obj,parentWidth,parentHeight)
 return {x=abs(obj.Position or UDim2.new(0,0,0,0),parentWidth),y=(obj.Position and obj.Position[3] or 0)*parentHeight+(obj.Position and obj.Position[4] or 0),
 w=abs(obj.Size,parentWidth),h=obj.Size[3]*parentHeight+obj.Size[4]}
end
local function fit10(rect,w,h)
 assert(rect.x>=0 and rect.x+rect.w<=w+.001 and rect.y>=0 and rect.y+rect.h<=h+.001,"control outside container")
end
local function separated10(a,b) return a.x+a.w<=b.x or b.x+b.w<=a.x or a.y+a.h<=b.y or b.y+b.h<=a.y end
for _,width in ipairs({140,220,440,580,1080,1920,2400}) do
 local toolbar=toolbar10.Root;toolbar.AbsoluteSize.X=width;toolbar.Signals.AbsoluteSize[1]()
 local ht=toolbar.Size[4];local controls={};local equalWidth
 for _,obj in ipairs({toolbar10.Search,toolbar10.Filter,toolbar10.Columns,toolbar10.Export}) do
  local rect=rectangle10(obj,width,ht);fit10(rect,width,ht);assert(rect.h==32)
  for _,prior in ipairs(controls)do assert(separated10(prior,rect),"toolbar overlap")end
  controls[#controls+1]=rect
  if obj~=toolbar10.Search then equalWidth=equalWidth or rect.w;assert(rect.w==equalWidth,"unequal button widths") end
 end
 local footer=assert(named(table10.Root,"TableFooter"));footer.AbsoluteSize.X=width;footer.Signals.AbsoluteSize[1]()
 local fh=footer.Size[4];local pagerRect=rectangle10(pager10.Root,width,fh);local summaryRect=rectangle10(pager10.Status,width,fh)
 fit10(pagerRect,width,fh);fit10(summaryRect,width,fh);assert(separated10(pagerRect,summaryRect))
 local prevRect=rectangle10(pager10.Prev,pagerRect.w,pagerRect.h);local nextRect=rectangle10(pager10.Next,pagerRect.w,pagerRect.h)
 local indicatorRect=rectangle10(pager10.Indicator,pagerRect.w,pagerRect.h)
 assert(prevRect.w==nextRect.w and prevRect.h==nextRect.h and prevRect.h==32)
 for _,r in ipairs({prevRect,nextRect,indicatorRect})do fit10(r,pagerRect.w,pagerRect.h)end
 assert(separated10(prevRect,indicatorRect) and separated10(nextRect,indicatorRect) and separated10(prevRect,nextRect))
end
print("V10 pagination PASS: actual previous/next callbacks, page boundaries, cross-page selection, search/status/sort/data reset, empty page count; equal responsive toolbar/pager layout at 140/220/440/580/1080/1920/2400.")

-- V10: one shared mode pair, pause/visibility/reduced-motion cancellation.
local started,stopped=0,0
game={GetService=function(_,name) assert(name=="TweenService");return {Create=function(_,obj,info,props)
 return {Play=function() started=started+1 end,Cancel=function() stopped=stopped+1 end,Destroy=function() end}
end} end}
TweenInfo={new=function(...) return {...} end}
function c:ObserveReducedMotion(owner,fn) self.MotionObserver=fn;return function() self.MotionObserver=nil end end
local modeOwner=c:frame(nil,{})
local modeChanges=0
local flow10=m.AgentProgress(c,modeOwner,{Stages={{Title="First",Seconds=1},{Title="Second",Seconds=1}},OnActiveIndicatorChanged=function() modeChanges=modeChanges+1 end})
local dot10=assert(deep(flow10.Root,"WorkflowActiveDot"));assert(dot10.Visible and flow10:GetActiveIndicator()=="Dot" and not deep(flow10.Root,"WorkflowActiveSpinner"))
assert(flow10:SetActiveIndicator("Spinner"));local spin10=assert(deep(flow10.Root,"WorkflowActiveSpinner"));assert(spin10.Visible and not dot10.Visible and started==1)
flow10:SetActiveIndicator("Spinner");assert(started==1 and modeChanges==1)
for _=1,5 do flow10:SetActiveIndicator("Dot");assert(dot10.Visible and not spin10.Visible);flow10:SetActiveIndicator("Spinner");assert(spin10.Visible and not dot10.Visible) end
assert(deep(flow10.Root,"WorkflowActiveDot")==dot10 and deep(flow10.Root,"WorkflowActiveSpinner")==spin10 and started==6 and stopped==5)
flow10:SetStage(2);assert(spin10.Parent.Name=="WorkflowStep")
flow10:SetPaused(true);assert(not spin10.Visible and stopped==6)
flow10:SetPaused(false);assert(spin10.Visible and started==7)
modeOwner.Visible=false;modeOwner.Signals.Visible[1]();assert(stopped==7)
modeOwner.Visible=true;modeOwner.Signals.Visible[1]();assert(started==8)
c.ReducedMotion=true;c.MotionObserver(true);assert(stopped==8 and spin10.Visible and spin10.Rotation==0)
c.ReducedMotion=false;c.MotionObserver(false);assert(started==9)
flow10:Advance(1);assert(flow10.Completed and not spin10.Visible and stopped==9)
assert(not flow10:SetActiveIndicator("invalid"));flow10:Destroy();assert(not c.MotionObserver)
print("PASS V10 shared workflow indicator identity, native tween lifecycle mock, reduced motion, pause/hidden/complete")

local board10=m.KanbanBoard(c,root,{Columns={"To do","Active","Done"},Items={{Id="fixture",Title="Task",Column="To do",Priority="High",Category="Design"}}})
local lanes10=assert(deep(board10.Root,"KanbanLanes"));local card10=assert(deep(board10.Root,"KanbanTask"))
local actions10=assert(deep(card10,"TaskActions"));local select10=assert(deep(card10,"TaskMoveSelect"))
for _,width in ipairs({130,220,530,540,760,1440,2400,220}) do
 lanes10.AbsoluteSize.X=width;lanes10.Signals.AbsoluteSize[1]()
 local cw=card10.Parent.Size[2]-16;local ch=card10.Size[4]
 local function box(obj,w,h) return {x=abs(obj.Position,w),y=obj.Position[3]*h+obj.Position[4],w=abs(obj.Size,w),h=obj.Size[3]*h+obj.Size[4]} end
 local a,b=box(actions10,cw,ch),box(select10,cw,ch)
 assert(a.x>=0 and a.x+a.w<=cw and a.y>=0 and a.y+a.h<=ch)
 assert(b.x>=0 and b.x+b.w<=cw and b.y>=0 and b.y+b.h<=ch)
 assert(a.x>=b.x+b.w or a.y>=b.y+b.h)
 local last=0
 for _,name in ipairs({"TaskMoveLeft","TaskMoveRight","TaskRemove"}) do
  local button=assert(deep(actions10,name));local q=box(button,a.w,a.h)
  assert(q.x>=last and q.x+q.w<=a.w and q.y==0 and q.h==25);last=q.x+q.w
 end
end
print("PASS V10 Kanban task actions/select nonoverlap and containment 130–2400px")

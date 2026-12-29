-- Shared benchmark workload: identical function for V14 and V15.
-- Host supplies versions, parent, settle(), cleanup(), native boolean and rounds.
local function now() return os.clock()*1000 end
local series={12,18,16,23,25,21,30,37,34,45,42,51,49,62}
local rows={{Id=1,Name="Alpha",Status="Active",Revenue=1200},{Id=2,Name="Beta",Status="Past Due",Revenue=900},{Id=3,Name="Gamma",Status="Trialing",Revenue=740}}
local function fill(ui,t,workload,i)
 if workload=="registration120" then
  ui:Button(t.Content,{Text="Action "..i})
 elseif workload=="buttons" then
  for j=1,24 do ui:Button(t.Content,{Text="Button "..j,OnClick=function() end}) end
 elseif i==1 then
  ui:MetricGrid(t.Content,{Title=false,Items={{Title="Revenue",Value="$999,999",Trend="+14%"},{Title="Usage",Value="74%",Trend="+3%"},{Title="Accounts",Value="8,392",Trend="+2%"},{Title="Churn",Value="1.4%",Trend="-1%"}}})
  ui:AreaChart(t.Content,{Data={Series={{Name="Current",Data=series},{Name="Previous",Data={7,9,10,12,14,19,20,26,25,31,33,36,35,43}}}},Height=280})
  ui:DataTable(t.Content,{Rows=rows,Columns={{Key="Name",Label="Account"},{Key="Status",Label="Status"},{Key="Revenue",Label="Revenue"}}})
 elseif i==2 then
  ui:GaugeChart(t.Content,{Data={75},Title="Usage"})
  ui:TreemapChart(t.Content,{Data={{label="Alpha",value=50},{label="Beta",value=24},{label="Gamma",value=16},{label="Other",value=10}}})
 elseif i==3 then
  for j=1,6 do ui:Switch(t.Content,{Title="Option "..j,Value=j%2==0}) end
  ui:Select(t.Content,{Options={"One","Two","Three"},Value="One"})
 else
  for j=1,12 do ui:Button(t.Content,{Text="Action "..j}) end
 end
end
local function sample(uiLib,workload)
 local b=now()
 local eager=workload:find("_eager",1,true)~=nil
 local kind=workload:gsub("_eager","")
 local u=uiLib.new({Parent=parent,ReducedMotion=true,Theme="Dark"})
 local w=u:CreateWindow({Title="Paired benchmark",Size=UDim2.fromOffset(960,600),LoadAvatar=false,Lazy=not eager})
 local built=0
 local tabCount=kind=="registration120" and 120 or 6
 for i=1,tabCount do
  local idx=i
  w:AddTab({Title="Page "..i,Build=function(t) fill(u,t,kind,idx);built+=1 end})
 end
 local ms=now()-b
 assert(built==(eager and tabCount or 1),"startup content did not match eager/lazy mode")
 settle()
 local ready=now()-b
 local startCount=#u.Root:GetDescendants()
 local startConnections=u:GetMetrics().Connections
 local t=now();w:SelectTab(2);local nextTab=now()-t;settle()
 local t2=now()
 if kind=="registration120" then w:SelectTab(tabCount) else for i=3,tabCount do w:SelectTab(i) end end
 local rest=now()-t2;settle()
 assert(built==(kind=="registration120" and 3 or tabCount),"tabs missing")
 local endCount=#u.Root:GetDescendants()
 local allConnections=u:GetMetrics().Connections
 local ds=now();u:Destroy();local destruction=now()-ds
 cleanup()
 return {build=ms,ready=ready,instances=startCount,connections=startConnections,nextTab=nextTab,rest=rest,allInstances=endCount,allConnections=allConnections,destroy=destruction}
end

-- Separate interaction workloads: same inputs and iteration counts in V14/V15.
-- Popup cycles measure synchronous public API dispatch/open/close, not pointer input.
local function interactionSample(uiLib,kind)
 local start=now()
 local u=uiLib.new({Parent=parent,ReducedMotion=true,Theme="Dark"})
 local w=u:CreateWindow({Title="Interaction benchmark",Size=UDim2.fromOffset(960,600),LoadAvatar=false,Lazy=true})
 local primary=w:AddTab({Title="Page one"})
 local secondary=w:AddTab({Title="Page two"})
 local function switch(tab)
  local previous=w.Selected;w:SelectTab(tab)
  -- The structural mock does not emit property-changed signals on assignment.
  -- Explicitly reproduce the native visibility notification only in that mock.
  if not native then if previous and previous~=tab then previous.Content:GetPropertyChangedSignal("Visible"):Fire() end;tab.Content:GetPropertyChangedSignal("Visible"):Fire() end
 end
 local multi,select,palette,chartA,chartB
 if kind=="popup_cycles" then
  local options={};for i=1,24 do options[i]={Label="Option "..i,Value=tostring(i)} end
  multi=u:MultiSelect(primary.Content,{Options=options,Value={"1"},MaxSelected=4,Searchable=true})
  select=u:Select(primary.Content,{Options=options,Value="1"})
  palette=u:CommandPalette(primary.Content,{Options=options,Shortcut=false})
 else
  local function chartOptions() return {Title="Revenue",Height=280,Timeframes={["7D"]={Series={{Name="Current",Data=series}}},["30D"]={Series={{Name="Current",Data={4,8,7,12,16,18,20,25,24,30,35,33,38,42}}}}},DefaultTimeframe="7D"} end
  chartA=u:AreaChart(primary.Content,chartOptions());chartB=u:AreaChart(secondary.Content,chartOptions())
  switch(secondary);settle();switch(primary)
 end
 local build=now()-start;settle()
 local initial=u:GetMetrics();local initialObjects=#u.Root:GetDescendants()
 local interaction,hiddenCreated,popupPeak=0,0,0
 if kind=="popup_cycles" then
  local overlayBase=#u.overlay:GetDescendants()
  for i=1,12 do
   local t=now()
   multi:Open();assert(multi:IsOpen());interaction+=now()-t;settle();popupPeak=math.max(popupPeak,#u.overlay:GetDescendants())
   local ts=now();multi:SetQuery("Option 2");multi:ToggleValue("2");multi:Close()
   select:Open();assert(select:IsOpen());select:SetValue(tostring(i));popupPeak=math.max(popupPeak,#u.overlay:GetDescendants());select:Close()
   palette:Open();assert(palette:IsOpen(),"standalone search palette did not open")
   local searchBox
   for _,v in ipairs(u.overlay:GetDescendants()) do if v:IsA("TextBox") then searchBox=v;break end end
   if searchBox then searchBox.Text="Page";if not native then searchBox:GetPropertyChangedSignal("Text"):Fire() end end
   popupPeak=math.max(popupPeak,#u.overlay:GetDescendants());palette:Close()
   interaction+=now()-ts
   settle();assert(#u.overlay:GetDescendants()==overlayBase,"retained popup descendants")
  end
 else
  for i=1,8 do
   local hidden=i%2==1 and chartB or chartA
   local target=i%2==1 and secondary or primary
   local created=u:GetMetrics().CreatedInstances
   local t=now();hidden:SetTimeframe(i%4<2 and "30D" or "7D");interaction+=now()-t
   settle();hiddenCreated+=u:GetMetrics().CreatedInstances-created
   t=now();switch(target);interaction+=now()-t;settle()
  end
 end
 local last=u:GetMetrics()
 local retainedObjects=#u.Root:GetDescendants()-initialObjects
 local retainedConnections=last.Connections-initial.Connections
 if kind=="popup_cycles" then assert(retainedObjects==0 and retainedConnections==0,"popup cycles retained UI or connection") else assert(last.CreatedInstances>initial.CreatedInstances,"visible chart redraw was not exercised") end
 local t=now();u:Destroy();local destruction=now()-t;cleanup()
 return {build=build,interaction=interaction,instances=initialObjects,connections=initial.Connections,
  retainedInstances=retainedObjects,retainedConnections=retainedConnections,hiddenCreated=hiddenCreated,popupPeak=popupPeak,
  createdDuringCycles=last.CreatedInstances-initial.CreatedInstances,destroy=destruction}
end
for _,workload in ipairs({"buttons","dashboard","registration120","buttons_eager","dashboard_eager","popup_cycles","chart_switch"}) do
 local data={V14={},V15={}}
 local nRounds=(workload=="popup_cycles" or workload=="chart_switch") and interactionRounds or rounds
 for i=1,nRounds+3 do
  local order=i%2==1 and {"V14","V15"} or {"V15","V14"}
  for _,name in ipairs(order) do
   local interactive=workload=="popup_cycles" or workload=="chart_switch"
   local r=interactive and interactionSample(versions[name],workload) or sample(versions[name],workload)
   if i>3 then table.insert(data[name],r) end
  end
 end
 for _,name in ipairs({"V14","V15"}) do
  local metrics=(workload=="popup_cycles" or workload=="chart_switch") and {"build","interaction","instances","connections","retainedInstances","retainedConnections","hiddenCreated","popupPeak","createdDuringCycles","destroy"} or {"build","ready","instances","connections","nextTab","rest","allInstances","allConnections","destroy"}
  for _,metric in ipairs(metrics) do
   local values={};for _,r in ipairs(data[name]) do table.insert(values,r[metric]) end
   table.sort(values)
   print(string.format("ETHEREAL_PAIR|%s|%s|%s|%s|n=%d|p50=%.4f|p95=%.4f",native and "native" or "headless",workload,name,metric,#values,values[math.ceil(#values*.5)],values[math.ceil(#values*.95)]))
  end
 end
end
print("ETHEREAL_PAIR_COMPLETE")

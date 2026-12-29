local function ctxNew()
 local c={tokens={Primary=Color3.new(.4,.4,.4),Surface=Color3.new(.1,.1,.1),Border=Color3.new(.2,.2,.2),Success=Color3.new(0,.8,.2),Warning=Color3.new(.8,.6,.1),Danger=Color3.new(.8,.2,.2),Text=Color3.new(.9,.9,.9),Muted=Color3.new(.5,.5,.5),Chart1=Color3.new(.3,.5,.9)},created=0}
 function c:create(class,p,g)
  local node=Instance.new(class);node.Parent=p;self.created+=1
  for k,v in pairs(g or {}) do node[k]=v end
  return node
 end
 function c:frame(p,g,t) local n=self:create("Frame",p,g);n.BackgroundColor3=self.tokens[t];return n end
 function c:text(p,s,g,t) local n=self:create("TextLabel",p,g);n.Text=s;return n end
 function c:connect(r,signal,fn) return signal:Connect(fn) end
 function c:radius(...) end; function c:stroke(...) end; function c:bind(...) end;function c:emit(...) end
 function c:button(p,s,g,t) return self:create("TextButton",p,g) end
 return c
end
local function plot(chart) return chart.Root:FindFirstChild("Plot") end
local function resize(c,w,h)
 local p=plot(c);p.AbsoluteSize=Vector2.new(w,h);p:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain()
 return p
end
local function bounds(obj,w,h)
 local x,y,a,b=obj.Position.X.Offset,obj.Position.Y.Offset,obj.Size.X.Offset,obj.Size.Y.Offset
 local angle=math.rad(obj.Rotation or 0)
 local cw,ch=math.abs(a*math.cos(angle))+math.abs(b*math.sin(angle)),math.abs(a*math.sin(angle))+math.abs(b*math.cos(angle))
 local cx,cy=x+a/2,y+b/2
 assert(cx-cw/2>=-.00001 and cy-ch/2>=-.00001 and cx+cw/2<=w+.00001 and cy+ch/2<=h+.00001, obj.Name.." out of bounds "..tostring(w).."x"..tostring(h).." at "..string.format("%.3f %.3f %.3f %.3f",cx-cw/2,cy-ch/2,cx+cw/2,cy+ch/2))
end
local cases,geometry=0,0
for _,size in ipairs({{60,45},{90,60},{120,80},{160,95},{180,100},{320,165},{410,170},{580,200},{220,320}}) do
 for _,value in ipairs({-10,0,1,50,78,99,100,110}) do
  local ctx=ctxNew();local host=Instance.new("Folder")
  local h=Charts.GaugeChart(ctx,host,{Value=value});local p=resize(h,size[1],size[2])
  local valueFound,needleCount=false,0
  for _,obj in ipairs(p:GetDescendants()) do
   if string.sub(obj.Name,1,5)=="Gauge" then
    bounds(obj,size[1],size[2]);geometry+=1
    if obj.Name=="GaugeValue" then valueFound=true;assert(obj.Text==tostring(value)) end
    if obj.Name=="GaugeNeedle" then needleCount+=1 end
   end
  end
  assert(valueFound and needleCount==3);cases+=1
  local before=ctx.created;p:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain();assert(ctx.created==before,"same geometry redraw")
  h:SetData({50});drain();assert(ctx.created>before,"data change must redraw")
  before=ctx.created;resize(h,size[1]+5,size[2]);assert(ctx.created>before,"size change must redraw")
  h:Destroy()
 end
end
print(string.format("PASS gauge: %d cases, %d rotated object AABB checks; stable-size redraw delta zero",cases,geometry))
local ctx=ctxNew();local host=Instance.new("Folder")
local vals={{label="A",value=50,DisplayValue="50T"},{label="B",value=30},{label="C",value=15},{label="D",value=5}}
local chart=Charts.TreemapChart(ctx,host,{Data=vals})
local p=resize(chart,420,220)
local tiles={}
for _,obj in ipairs(p:GetDescendants()) do if obj.Name=="TreemapTile" then table.insert(tiles,obj) end end
assert(#tiles==#vals)
local area=0
for i,t in ipairs(tiles) do
 bounds(t,420,220);local a,b=t.Size.X.Offset,t.Size.Y.Offset
 area+=a*b;assert(math.abs(a*b-420*220*vals[i].value/100)<1e-5,"area not proportional")
 for _,child in ipairs(t:GetChildren()) do if child.Position and child.Size then bounds(child,a,b) end end
end
assert(math.abs(area-420*220)<.0001)
print("PASS treemap: four labelled tiles, full plot area, correct 50/30/15/5 weights and all labels within tile bounds; no overlap by binary partition")
for _,dim in ipairs({{60,40},{120,50},{210,96},{320,130},{560,480}}) do
 local q=resize(chart,dim[1],dim[2])
 for _,t in ipairs(q:GetDescendants()) do
  if t.Name=="TreemapTile" then
   bounds(t,dim[1],dim[2])
   for _,child in ipairs(t:GetChildren()) do if child.Position and child.Size then bounds(child,t.Size.X.Offset,t.Size.Y.Offset) end end
  end
 end
end
print("PASS treemap: 5 additional compact/full viewport sizes, no label spill")
local areaChart=Charts.AreaChart(ctx,host,{Data={1,5,10,8}});local ap=resize(areaChart,410,170)
local before=ctx.created;ap:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain();assert(ctx.created==before)
areaChart:SetData({5,8,15});drain();assert(ctx.created>before)
print("PASS area: same-size redraw skipped, data revision redraws")

-- V7 hidden tabs postpone expensive charts until visibility returns; default
-- timeframe data is consistent with its active segment. Axes are compact.
local ctx7=ctxNew();local hidden=Instance.new("Frame");hidden.Visible=false
local chart7=Charts.AreaChart(ctx7,hidden,{Title="Revenue growth",Subtitle="Local sample",Metric="$1,500,000",Trend="+5%",Data={99},Timeframes={["7D"]={1000000,1500000,2000000},["30D"]={3000,4000},["60D"]={5000,6000},["90D"]={7000,8000}}})
drain()
local before7=ctx7.created
local p7=resize(chart7,480,240);assert(ctx7.created==before7,"hidden resize redraw allocated")
hidden.Visible=true;hidden:GetPropertyChangedSignal("Visible"):Fire();drain();assert(ctx7.created>before7,"show must render")
local compactLabels=false
for _,obj in ipairs(p7:GetDescendants()) do if obj.Name=="YAxisLabel" and obj.Text:find("M",1,true) then compactLabels=true end end
assert(compactLabels,"default timeframe million-unit axis missing")
local group7=assert(chart7.Root:FindFirstChild("TimeframeGroup"))
for _,w in ipairs({140,180,240,320,480,1200,2400}) do
 chart7.Root.AbsoluteSize=Vector2.new(w,270);chart7.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain()
 local gx=group7.Position.X.Scale*w+group7.Position.X.Offset;local gw=group7.Size.X.Offset
 assert(gx>=0 and gx+gw<=w,"timeframe group escapes chart")
 local right=0
 for _,button in ipairs(group7:GetChildren()) do
  local x,bw=button.Position.X.Offset,button.Size.X.Offset
  assert(x>=right and x+bw<=gw,"timeframe buttons overlap");right=x+bw
 end
end
chart7:SetTimeframe("30D");drain();local thousands=false
for _,obj in ipairs(p7:GetDescendants()) do if obj.Name=="YAxisLabel" and obj.Text:find("k",1,true) then thousands=true end end
assert(thousands,"switch must update tick units")
hidden.Visible=false;hidden:GetPropertyChangedSignal("Visible"):Fire();drain();before7=ctx7.created
chart7:SetData({400,900,1800});drain();assert(ctx7.created==before7)
hidden.Visible=true;hidden:GetPropertyChangedSignal("Visible"):Fire();drain();assert(ctx7.created>before7)
chart7:Destroy();print("PASS V7 chart: hidden-tab zero redraw allocations, default/switch data and units, timeframe bounds at 140–2400px")
local ctx8=ctxNew();local host8=Instance.new("Frame")
local chart8=Charts.AreaChart(ctx8,host8,{Timeframes={["7D"]={1,2,3},["30D"]={3,6,7}}});drain();resize(chart8,600,220)
assert(chart8:GetTimeframe()=="7D");local before8=ctx8.created
for i=1,100 do assert(chart8:SetTimeframe("7D"));drain() end
assert(ctx8.created==before8);assert(chart8:SetTimeframe("30D"));drain();assert(chart8:GetTimeframe()=="30D" and ctx8.created>before8)
assert(not chart8:SetTimeframe("invalid"))
print("PASS V8 100 repeated selected timeframes allocate zero chart instances")

-- V10 smoothstep endpoints: two point series has zero tangents at both ends.
local c10=ctxNew();local result10
function c10:emit(fn,...) if fn then fn(...) end end
local host10=Instance.new("Frame")
local chart10=Charts.AreaChart(c10,host10,{Data={Series={{Name="Current",Data={{label="A",value=0},{label="B",value=100}}},{Name="Previous",Data={20,60}}}},OnSelect=function(row,value,label)result10={row,value,label} end})
drain();local p10=resize(chart10,600,220)
local cursor10=assert(p10:FindFirstChild("ChartCrosshair"));local marker10=assert(p10:FindFirstChild("ChartHoverMarker"));local tooltip10=assert(p10:FindFirstChild("ChartHoverTooltip"))
assert(chart10:InspectPoint(1));local l=chart10:GetHover().X
assert(chart10:InspectPoint(2));local r=chart10:GetHover().X
assert(r>l and chart10:GetHover().Value==100 and not chart10:GetHover().Interpolated)
local before10=c10.created
local lastX=l-1
for k=0,100 do
 local t=k/100;local x=l+(r-l)*t;assert(chart10:HoverAt(x,100))
 local hover=chart10:GetHover();local expected=100*(3*t*t-2*t*t*t)
 assert(math.abs(hover.Value-expected)<1e-6 and math.abs(hover.X-x)<1e-6)
 assert(hover.X>lastX and math.abs(cursor10.Position.X.Offset-x)<1e-6)
 assert(math.abs(marker10.Position.Y.Offset+4-hover.Y)<1e-6)
 assert(hover.Interpolated==(k>0 and k<100))
 assert(#hover.Series==2 and math.abs(hover.Series[2].Value-(20+40*(3*t*t-2*t*t*t)))<1e-6)
 assert(tooltip10.Position.X.Offset>=0 and tooltip10.Position.X.Offset+tooltip10.Size.X.Offset<=600+.001)
 lastX=hover.X
end
assert(c10.created==before10 and p10:FindFirstChild("ChartCrosshair")==cursor10 and p10:FindFirstChild("ChartHoverMarker")==marker10 and p10:FindFirstChild("ChartHoverTooltip")==tooltip10)
chart10:HoverAt(l-99,0);assert(chart10:GetHover().X==l and chart10:GetHover().Value==0 and not chart10:GetHover().Interpolated)
chart10:HoverAt(r+99,999);assert(chart10:GetHover().X==r and chart10:GetHover().Value==100 and not chart10:GetHover().Interpolated)
chart10:SelectPoint(2,1);assert(result10[2]==100 and result10[1].label=="B")
chart10:HideHover();assert(not chart10:GetHover() and not cursor10.Visible and not marker10.Visible and not tooltip10.Visible)
resize(chart10,2400,300);assert(p10:FindFirstChild("ChartCrosshair")==cursor10 and p10:FindFirstChild("ChartHoverMarker")==marker10 and p10:FindFirstChild("ChartHoverTooltip")==tooltip10)
chart10:SetData({10,50,100});drain();assert(p10:FindFirstChild("ChartCrosshair")==cursor10)
host10.Visible=false;host10:GetPropertyChangedSignal("Visible"):Fire();drain();assert(not chart10:HoverAt(200,80) and not chart10:GetHover())
host10.Visible=true;host10:GetPropertyChangedSignal("Visible"):Fire();drain();assert(chart10:HoverAt(100,80))
chart10:Destroy();assert(not chart10:HoverAt(100,80))
print("PASS V10 analytic smoothstep 101 positions and two-series estimates; exact endpoints, discrete selection, tooltip containment, hidden/cleanup, persistent 3 widgets across resize/data")
-- Same workload comparison: fixed source arrays and 5×10,000 local pointer updates;
-- benchmark structural object writes, not native GPU frame latency.
local source10,comparison10={},{}
for i=1,14 do source10[i]=40+3*i+9*math.sin(i*.7);comparison10[i]=20+2*i+6*math.cos(i*.5) end
local data10={Series={{Name="Current",Data=source10},{Name="Previous",Data=comparison10}}}
local function benchmark10(mode)
 local c=ctxNew();local host=Instance.new("Frame");local chart=Charts.AreaChart(c,host,{Data=data10,HoverMode=mode});drain();resize(chart,600,220)
 local initial=c.created
 for i=1,200 do chart:HoverAt(48+(i%500),90) end
 local runs={}
 for pass=1,5 do local start=os.clock()
  for i=1,10000 do local x=48+(i*17)%541;local y=20+(i*7)%174;assert(chart:HoverAt(x,y)) end
  runs[pass]=(os.clock()-start)*1000/10000
 end
 table.sort(runs);assert(c.created==initial,"hover recreated chart instances")
 local med=runs[3];chart:Destroy();return initial,med,runs[5]
end
local ci,cm,cmax=benchmark10("Continuous");local ni,nm,nmax=benchmark10("Nearest")
assert(ci==ni,"different mount workload")
print(string.format("V10 same-workload headless hover: %d initial mock instances each; +0 over 50,000 moves per mode; continuous median %.4f ms/update (slowest run %.4f), nearest %.4f (slowest %.4f)",ci,cm,cmax,nm,nmax))
-- Native events are represented by structural signals; test mouse/touch and
-- transient focused keyboard listener with actual event arguments.
local motionCtx=ctxNew();local selections={}
function motionCtx:emit(fn,...) if fn then fn(...) end end
local motionHost=Instance.new("Frame")
local motionChart=Charts.LineChart(motionCtx,motionHost,{Data={{label="start",value=0},{label="end",value=100}},OnSelect=function(_,v) table.insert(selections,v) end});drain();local mp=resize(motionChart,440,170)
motionChart:InspectPoint(1);local mx1=motionChart:GetHover().X;motionChart:InspectPoint(2);local mx2=motionChart:GetHover().X
mp.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=Vector2.new((mx1+mx2)/2,80)})
assert(motionChart:GetHover().Interpolated and math.abs(motionChart:GetHover().Value-50)<1e-6)
mp.InputChanged:Fire({UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(mx1+(mx2-mx1)*.25,80)})
assert(math.abs(motionChart:GetHover().Value-15.625)<1e-6)
local oldGetService=game.GetService;local keyboard={InputBegan=signal()}
game.GetService=function(self,name) if name=="UserInputService" then return keyboard else return oldGetService(self,name) end end
mp.SelectionGained:Fire();assert(motionChart:GetHover().Value==0)
keyboard.InputBegan:Fire({KeyCode=Enum.KeyCode.Right},true);assert(motionChart:GetHover().Value==100 and not motionChart:GetHover().Interpolated)
keyboard.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},true);assert(#selections==1 and selections[1]==100)
mp.SelectionLost:Fire();assert(not motionChart:GetHover())
keyboard.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},true);assert(#selections==1)
game.GetService=oldGetService;motionChart:Destroy()
print("PASS V10 mock mouse/touch input dispatch and keyboard focus exact point navigation, selection and listener cleanup")

-- V11 polar and heatmap geometry / state. All label checks use the
-- native positions and explicit center alignment rather than screenshots.
local function namedAll(p,name)
 local out={};for _,obj in ipairs(p:GetDescendants()) do if obj.Name==name then table.insert(out,obj) end end
 return out
end
local function strictBounds(obj,w,h)
 local x,y=obj.Position.X.Offset,obj.Position.Y.Offset
 local a,b=obj.Size.X.Offset,obj.Size.Y.Offset
 local ax,ay=0,0
 if obj.AnchorPoint then ax,ay=obj.AnchorPoint.X,obj.AnchorPoint.Y end
 local theta=math.rad(obj.Rotation or 0)
 local rw,rh=math.abs(a*math.cos(theta))+math.abs(b*math.sin(theta)),math.abs(a*math.sin(theta))+math.abs(b*math.cos(theta))
 local cx,cy=x+a*(.5-ax),y+b*(.5-ay)
 assert(cx-rw/2>=-1 and cy-rh/2>=-1 and cx+rw/2<=w+1 and cy+rh/2<=h+1,obj.Name.." exceeds plot bounds "..w.."x"..h)
end
local polarOptions={DonutChart={Data={{label="Tier A",value=5860},{label="Tier B",value=3240},{label="Tier C",value=2180},{label="Tier D",value=1200},{label="Zero",value=0}}},RadialChart={Data={{label="Uptime",value=82},{label="Latency",value=64},{label="Edge",value=47}},Max=100}}
for kind,opts in pairs(polarOptions) do
 local prefix=kind=="DonutChart" and "Donut" or "Radial"
 local c=ctxNew();local parent=Instance.new("Frame");parent.Visible=true
 local ch=Charts[kind](c,parent,opts)
 local selected
 for _,size in ipairs({{100,90},{220,180},{320,220},{410,180},{660,240},{1020,480},{2400,150}}) do
  local p=resize(ch,size[1],size[2])
  local holder=assert(namedAll(p,"RingCenter")[1],kind.." missing center")
  local value=assert(holder:FindFirstChild(prefix.."CenterValue"))
  local cap=assert(holder:FindFirstChild(prefix.."CenterCaption"))
  assert(value.TextXAlignment==Enum.TextXAlignment.Center and value.TextYAlignment==Enum.TextYAlignment.Center and cap.TextXAlignment==Enum.TextXAlignment.Center)
  assert(value.Text==(kind=="DonutChart" and "12,480" or "82"),"incorrect initial center "..value.Text)
  assert(holder.AnchorPoint.X==.5 and holder.AnchorPoint.Y==.5)
  strictBounds(holder,size[1],size[2])
  for _,a in ipairs(namedAll(p,prefix.."Arc")) do strictBounds(a,size[1],size[2]) end
  for _,r in ipairs(namedAll(p,prefix.."LegendRow")) do strictBounds(r,size[1],size[2]) end
  local before=c.created
  assert(ch:InspectPoint(2));assert(value.Text==(kind=="DonutChart" and "3,240" or "64"));assert(cap.Text==(kind=="DonutChart" and "Tier B" or "Latency"))
  ch:HideHover();assert(value.Text==(kind=="DonutChart" and "12,480" or "82"))
  assert(not ch:HoverAt(holder.Position.X.Offset,holder.Position.Y.Offset),"empty ring hole should not pick random segment")
  assert(ch:InspectPoint(1));assert(ch:SelectPoint(2));ch:HideHover()
  for i=1,1000 do ch:HoverAt(i%size[1],i%size[2]) end
  ch:HideHover()
  assert(c.created==before,"hover created instances")
 end
 local p=plot(ch);parent.Visible=false;parent:GetPropertyChangedSignal("Visible"):Fire();drain();local before=c.created
 resize(ch,400,170);ch:SetData(opts.Data);drain();assert(c.created==before,"hidden polar redraw")
 parent.Visible=true;parent:GetPropertyChangedSignal("Visible"):Fire();drain();assert(c.created>before)
 ch:Destroy()
end
local cR=ctxNew();local rootR=Instance.new("Frame");rootR.Visible=true
local radar=Charts.RadarChart(cR,rootR,{Axes={"Reasoning","Coding","Math","Speed","Safety"},Series={{Name="A",Data={95,82,71,63,55}},{Name="B",Values={85,72,61,53,45}}}})
for _,size in ipairs({{120,100},{220,160},{400,240},{1020,420}}) do
 local p=resize(radar,size[1],size[2])
 assert(#namedAll(p,"RadarGridLine")==25 and #namedAll(p,"RadarSpoke")==5 and #namedAll(p,"RadarPoint")==10 and #namedAll(p,"RadarSeriesLine")==10)
 assert(#namedAll(p,"RadarAxisLabel")==5 and #namedAll(p,"RadarLegendLabel")==2)
 for _,name in ipairs({"RadarGridLine","RadarSpoke","RadarPoint","RadarSeriesLine","RadarAxisLabel","RadarFill","RadarLegendLabel"}) do for _,obj in ipairs(namedAll(p,name)) do strictBounds(obj,size[1],size[2]) end end
end
radar:Destroy()
local hm=Charts.HeatmapChart(cR,rootR,{Data={{0,1,2,3},{4,5,6,7},{8,9,10,11}},RowLabels={"Mon","Tue","Wed"},ColumnLabels={"06:00","12:00","18:00","24:00"}})
for _,size in ipairs({{100,70},{180,110},{220,160},{480,180},{1020,420}}) do
 local p=resize(hm,size[1],size[2]);local cells=namedAll(p,"HeatmapCell")
 assert(#cells==12)
 for _,name in ipairs({"HeatmapCell","HeatmapRowLabel","HeatmapColumnLabel","HeatmapLegendSwatch","HeatmapLegendLess","HeatmapLegendMore"}) do for _,obj in ipairs(namedAll(p,name)) do strictBounds(obj,size[1],size[2]) end end
 for i,a in ipairs(cells) do for j=i+1,#cells do local b=cells[j]
  assert(a.Position.X.Offset+a.Size.X.Offset<=b.Position.X.Offset+.001 or b.Position.X.Offset+b.Size.X.Offset<=a.Position.X.Offset+.001 or a.Position.Y.Offset+a.Size.Y.Offset<=b.Position.Y.Offset+.001 or b.Position.Y.Offset+b.Size.Y.Offset<=a.Position.Y.Offset+.001,"heat cells overlap")
 end end
 assert(hm:InspectPoint(2) and hm:GetHover().Value==1)
 hm:HideHover();local before=cR.created
 for i=1,1000 do hm:HoverAt(i%size[1],i%size[2]) end
 assert(cR.created==before)
end
hm:Destroy()
print("PASS V11 ring center/label/legend and angular hit geometry at 100–2400px; hidden redraw zero; radar shared 5-level grid and 2×5 points; heatmap 12 nonoverlapping cells, intensity key and no hover allocations")

-- V12 grouped bar, ordered depth, funnel cards and gauge exact records.
local bCtx=ctxNew();local bHost=Instance.new("Frame");bHost.Visible=true
local selected
function bCtx:emit(cb,...) if cb then cb(...) end end
local b=Charts.BarChart(bCtx,bHost,{Unit="%",Data={Series={{Name="Actual",Data={{label="June",value=68},{label="July",value=82},{label="August",value=-10}}},{Name="Target",Data={{label="June",value=72},{label="July",value=85},{label="August",value=0}}}}},OnSelect=function(record,v,label) selected={record=record,v=v,label=label} end})
for _,dim in ipairs({{120,90},{220,150},{410,180},{880,280},{2400,240}}) do
 local p=resize(b,dim[1],dim[2]);local cols=namedAll(p,"BarColumn")
 assert(#cols==6 and #namedAll(p,"ChartLegendLabel")==2)
 for _,col in ipairs(cols) do strictBounds(col,dim[1],dim[2]) end
 for i,a in ipairs(cols) do for j=i+1,#cols do local z=cols[j]
  assert(a.Position.X.Offset+a.Size.X.Offset<=z.Position.X.Offset+.001 or z.Position.X.Offset+z.Size.X.Offset<=a.Position.X.Offset+.001,"group columns overlap")
 end end
 assert(b:InspectPoint(2,2));local h=b:GetHover()
 assert(h.Value==85 and h.SeriesIndex==2 and #h.Series==2 and h.Series[1].Value==82 and h.Series[2].Value==85 and h.Label=="July")
 assert(b:SelectPoint(2,2) and selected.v==85 and selected.record.label=="July")
 local before=bCtx.created;for i=1,1000 do b:HoverAt(i%dim[1],i%dim[2]) end;assert(bCtx.created==before)
 assert(not b:HoverAt(0,0) and b:GetHover()==nil)
end
b:Destroy()
local d=Charts.DepthChart(bCtx,bHost,{Unit=" BTC",Data={Bids={{price=98,totalVolume=52},{price=100,totalVolume=12},{price=99,totalVolume=29}},Asks={{price=103,totalVolume=41},{price=101,totalVolume=15},{price=102,totalVolume=24}}},OnSelect=function(record,v,label) selected={record=record,v=v,label=label} end})
for _,dim in ipairs({{120,90},{220,150},{410,180},{880,280},{2400,240}}) do
 local p=resize(d,dim[1],dim[2]);local middle=assert(namedAll(p,"DepthMidline")[1]);local mx=middle.Position.X.Offset+.5
 local fills=namedAll(p,"DepthFill");assert(#fills==6 and #namedAll(p,"DepthSideLabel")==2 and #namedAll(p,"DepthStep")==12)
 for _,f in ipairs(fills) do strictBounds(f,dim[1],dim[2]) end
 for _,st in ipairs(namedAll(p,"DepthStep")) do strictBounds(st,dim[1],dim[2]) end
 assert(d:SelectPoint(1,1) and selected.record.price==100 and selected.v==12 and d:GetHover().X<mx)
 assert(d:SelectPoint(1,2) and selected.record.price==101 and selected.v==15 and d:GetHover().X>mx)
 assert(d:SelectPoint(3,1) and selected.record.price==98 and selected.v==52)
 assert(not d:HoverAt(0,0))
 d:HideHover();assert(d.Root:FindFirstChild("ChartReadout").Text:find("Spread 1",1,true))
 local before=bCtx.created;for i=1,1000 do d:HoverAt(i%dim[1],i%dim[2]) end;assert(bCtx.created==before)
end
d:Destroy()
local fu=Charts.FunnelChart(bCtx,bHost,{Data={{name="Visitors",count=1000},{name="Trial",count=420,value="$0"},{name="Won",count=50,DisplayValue="$20K"}},OnSelect=function(record,v,label) selected={record=record,v=v,label=label} end})
local p=resize(fu,410,180);local stages=namedAll(p,"FunnelStage")
assert(#stages==3 and #namedAll(p,"FunnelProgress")==3)
local bars=namedAll(p,"FunnelProgress")
assert(bars[1].Size.X.Scale==1 and math.abs(bars[2].Size.X.Scale-.42)<1e-6 and math.abs(bars[3].Size.X.Scale-.05)<1e-6)
assert(fu:SelectPoint(2) and selected.v==420 and selected.record.name=="Trial")
fu:HideHover();assert(fu.Root:FindFirstChild("ChartReadout").Text:find("5.0%",1,true))
for _,dim in ipairs({{120,90},{240,150},{660,220},{2400,240}}) do local p=resize(fu,dim[1],dim[2]);for _,st in ipairs(namedAll(p,"FunnelStage")) do strictBounds(st,dim[1],dim[2]) end end
fu:Destroy()
local g=Charts.GaugeChart(bCtx,bHost,{Value=92,Unit="%",StatusLabel="Critical",OnSelect=function(record,v,label) selected={record=record,v=v,label=label} end})
local gp=resize(g,410,180)
assert(g:SelectPoint(1) and selected.v==92 and not g:InspectPoint(2),"gauge fabricated duplicate data points")
assert(g.Root:FindFirstChild("GaugeStatus"):FindFirstChild("GaugeStatusText").Text=="Critical")
assert(namedAll(gp,"GaugeValue")[1].Text=="92%")
g:Destroy()
print("PASS V12 grouped bar exact series/category tooltip and callback, no overlap; ordered depth actual cumulative sides, bounded fills/midline and spread; funnel stage ratios and gauge actual single record; zero hover GUI allocations")

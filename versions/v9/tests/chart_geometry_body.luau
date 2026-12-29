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

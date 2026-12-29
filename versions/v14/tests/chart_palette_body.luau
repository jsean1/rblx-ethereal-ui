local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true})
local parent=ui.canvas
local literal=Color3.fromRGB(211,64,175)
local function equal(a,b) return a and b and math.abs(a.R-b.R)<1e-7 and math.abs(a.G-b.G)<1e-7 and math.abs(a.B-b.B)<1e-7 end
local function mul(a,b) return Color3.new(a.R*b.R,a.G*b.G,a.B*b.B) end
local function nodes(root,name)
 local list={};for _,v in ipairs(root:GetDescendants()) do if v.Name==name then list[#list+1]=v end end;return list
end
local function resize(chart,w,h)
 local p=chart.Root:FindFirstChild("Plot");p.AbsoluteSize=Vector2.new(w,h);p:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain();return p
end
local area=ui:AreaChart(parent,{Data={Series={
 {Name="Token",Color="Chart1",Data={{label="A",value=5},{label="B",value=30},{label="C",value=-10}}},
 {Name="Literal",Color=literal,Data={{label="A",value=4},{label="B",value=-15},{label="C",value=25}}}
}}})
local p=resize(area,560,230)
-- Area charts intentionally fill the primary series only, so mount a
-- second area chart whose primary series is a literal caller color.
local literalArea=ui:AreaChart(parent,{Data={Series={{Name="Literal",Color=literal,Data={{label="A",value=4},{label="B",value=-15},{label="C",value=25}}}}}})
local lp=resize(literalArea,560,230)
local strips=nodes(p,"AreaFillStrip");local tokenCount=#strips
for _,strip in ipairs(nodes(lp,"AreaFillStrip")) do strips[#strips+1]=strip end
assert(tokenCount>10 and #strips>tokenCount,"gradient path was not mounted")
local before={};local old=ui:GetPalette()
-- infer each strip series and blend ratio from the base*gradient endpoint.
-- Both series use the same sample count. Surface factor must always recover surface.
local half=tokenCount
for i,strip in ipairs(strips) do
 local gradient=assert(strip:FindFirstChild("AreaFillGradient"))
 local endpoints=gradient.Color.Keypoints
 assert(equal(mul(strip.BackgroundColor3,endpoints[2].Value),old.Surface),"baseline is not exact")
 local series=i<=half and old.Chart1 or literal
 local color=mul(strip.BackgroundColor3,endpoints[1].Value)
 local ratio=(color.R-old.Surface.R)/(series.R-old.Surface.R)
 assert(ratio>=.12-1e-6 and ratio<=.27+1e-6)
 assert(equal(color,old.Surface:Lerp(series,ratio)))
 before[i]={strip=strip,gradient=gradient,ratio=ratio,token=i<=half,base=strip.BackgroundColor3,seq=gradient.Color}
end
assert(area:InspectPoint(2))
local hover=area:GetHover();assert(hover.Active)
local marker=p:FindFirstChild("ChartHoverMarker");assert(marker and marker.Visible)
local metric=ui:GetMetrics()
-- Unrelated patch must not modify strips or remount/lose hover.
assert(ui:SetPalette({Danger="#805522"}));drain()
for _,v in ipairs(before) do assert(v.strip.BackgroundColor3==v.base and v.gradient.Color==v.seq) end
-- Update series only; literal strips unchanged.
assert(ui:SetPalette({Chart1="#20d0c0"}));drain()
for _,v in ipairs(before) do
 local seq=v.gradient.Color.Keypoints;local desired=v.token and ui.tokens.Chart1 or literal
 assert(equal(mul(v.strip.BackgroundColor3,seq[1].Value),ui.tokens.Surface:Lerp(desired,v.ratio)))
 if not v.token then assert(v.gradient.Color==v.seq and v.strip.BackgroundColor3==v.base) end
end
-- Surface recolors both literal and token fills in place.
assert(ui:SetPalette({Surface="#e2e4e6"}));drain()
for _,v in ipairs(before) do
 local seq=v.gradient.Color.Keypoints;local desired=v.token and ui.tokens.Chart1 or literal
 assert(equal(mul(v.strip.BackgroundColor3,seq[1].Value),ui.tokens.Surface:Lerp(desired,v.ratio)))
 assert(equal(mul(v.strip.BackgroundColor3,seq[2].Value),ui.tokens.Surface))
 assert(v.gradient.Parent==v.strip and v.strip.Parent~=nil)
end
local after=ui:GetMetrics();assert(after.CreatedInstances==metric.CreatedInstances and after.Connections==metric.Connections and after.LiveInstances==metric.LiveInstances)
assert(area:GetHover().Active and area:GetHover().Value==hover.Value and p:FindFirstChild("ChartHoverMarker")==marker and marker.Visible)
assert(ui:SetPalette({Surface="#e2e4e6"}));drain();assert(ui:GetMetrics().ThemeWrites==after.ThemeWrites)
assert(ui:ResetPalette());drain();assert(ui:GetMetrics().CreatedInstances==metric.CreatedInstances)
for _,v in ipairs(before) do assert(equal(v.strip.BackgroundColor3,v.base) and equal(v.gradient.Color.Keypoints[1].Value,v.seq.Keypoints[1].Value)) end
print("PASS V14 area token/literal gradients: exact blended endpoints, unrelated/no-op unchanged, reset, zero allocations/listeners, hover stable")
-- Rings/treemap explicit literal colors must not have an accidental Primary role.
local ringData={{label="Semantic",value=45,Color="Chart1"},{label="Literal",value=55,Color=literal}}
local donut=ui:DonutChart(parent,{Data=ringData});local dp=resize(donut,650,230)
local radial=ui:RadialChart(parent,{Data=ringData});local rp=resize(radial,650,230)
local treemap=ui:TreemapChart(parent,{Data=ringData});local tp=resize(treemap,500,210)
local heat=ui:HeatmapChart(parent,{Data={{0,20,50},{10,30,100}},Min=0,Max=100});local hp=resize(heat,500,210)
local gauge=ui:GaugeChart(parent,{Value=92});local gp=resize(gauge,500,210)
local groups={
 {nodes(dp,"DonutLegendDot"),old.Chart1,literal},
 {nodes(rp,"RadialLegendDot"),old.Chart1,literal},
 {nodes(rp,"RadialLegendFill"),old.Chart1,literal},
 {nodes(tp,"TreemapTile"),literal,old.Chart1},
}
for _,group in ipairs(groups) do assert(#group[1]==2 and equal(group[1][1].BackgroundColor3,group[2]) and equal(group[1][2].BackgroundColor3,group[3])) end
local heating=nodes(hp,"HeatmapCell");local gaugeArcs=nodes(gp,"GaugeArc")
local begin=ui:GetMetrics()
assert(ui:SetPalette({Chart1="#aa22ff",Primary="#333333",Secondary="#00ccaa",Danger="#ff8811",Success="#129944",Warning="#ed22cf"}));drain()
for _,group in ipairs(groups) do
 for i,n in ipairs(group[1]) do local original=group[i+1];assert(equal(n.BackgroundColor3,equal(original,literal) and literal or ui.tokens.Chart1)) end
end
assert(equal(heating[1].BackgroundColor3,ui.tokens.Secondary) and equal(heating[#heating].BackgroundColor3,ui.tokens.Chart1))
assert(equal(gaugeArcs[1].BackgroundColor3,ui.tokens.Success) and equal(gaugeArcs[#gaugeArcs].BackgroundColor3,ui.tokens.Danger))
assert(equal(gauge.Root:FindFirstChild("GaugeStatus").BackgroundColor3,ui.tokens.Danger))
local finished=ui:GetMetrics();assert(finished.CreatedInstances==begin.CreatedInstances and finished.Connections==begin.Connections)
assert(ui:ResetPalette());drain()
-- Data redraw releases stale strip metadata and reuses the single observer.
local function observerCount() local n=0;for _ in pairs(ui._paletteObservers or {}) do n+=1 end;return n end
assert(observerCount()==2)
area:SetData({8,12,25,40});drain();assert(observerCount()==2 and not strips[1].Parent)
assert(ui:SetPalette({Chart1="#25ffaa"}));drain()
area:Destroy();drain();assert(observerCount()==1)
literalArea:Destroy();drain();assert(observerCount()==0)
for _,chart in ipairs({donut,radial,treemap,heat,gauge}) do chart:Destroy() end
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("PASS V14 ring/heat/gauge/treemap semantic roles, explicit literal legend+tiles preserved, zero allocation/connection growth and observer cleanup")

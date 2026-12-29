import pathlib,sys,tempfile,subprocess
base=pathlib.Path(__file__).resolve().parent; project=base.parent
demo=(project/'Demo.client.luau').read_text().split('-- Review-only startup evidence:')[0].replace('local ReplicatedStorage=game:GetService("ReplicatedStorage")\nlocal UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))\n','').replace('UI.new({Theme="Dark",Name="EtherealShowcase",Palette=developerPalette,MotionDefaults=developerMotion,SearchFallbackKey=inStudio and "F4" or nil,SearchShortcutDiagnostics=inStudio})','UI.new({Theme="Dark",Name="EtherealShowcase",Palette=developerPalette,MotionDefaults=developerMotion,SearchFallbackKey=inStudio and "F4" or nil,SearchShortcutDiagnostics=inStudio,Parent=host})')
ext='''\n-- The structural engine cannot run native TweenService timing; settle the
-- initial transition explicitly, then test stable real showcase controls.
assert(win:IsVisible() and win._visibilityMotion and win._visibilityMotion.Direction=="opening","default showcase entrance is missing")
win:_settleVisibilityMotion();drain()
assert(win.Root.Visible and not win._visibilityMotion,"showcase entrance did not settle")
assert(inStudio and ui:GetSearchFallbackKey()=="F4" and ui:GetSearchShortcutDiagnostics().Enabled,"Studio-only fallback or diagnostics not configured")
local function searchKey(name,processed)
 local event={UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode[name]}
 demoUIS.InputBegan:Fire(event,processed==true);drain();demoUIS.InputEnded:Fire(event);drain()
end
searchKey("F4",true);assert(not win.Search:IsOpen(),"processed host input should never open search")
searchKey("F4");assert(win.Search:IsOpen(),"Studio F4 fallback did not open actual quick search")
searchKey("F4");assert(not win.Search:IsOpen(),"Studio fallback did not close quick search")
local modifier={UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.LeftControl}
demoUIS.InputBegan:Fire(modifier,false);searchKey("K");demoUIS.InputEnded:Fire(modifier);drain()
assert(win.Search:IsOpen(),"primary Ctrl+K routing regressed")
searchKey("F4");assert(not win.Search:IsOpen(),"fallback could not dismiss primary-opened search")
local diag=ui:GetSearchShortcutDiagnostics()
assert(diag.PrimaryDelivered==1 and diag.FallbackDelivered==4 and diag.Opened==2 and diag.Closed==2 and diag.BlockedProcessed==1,"aggregate search shortcut diagnostics incorrect")
print("V15 Studio search PASS: F4 opens/closes, processed host event ignored, Ctrl+K still routes, aggregate diagnostics valid")

local function assertViewportModal()
 local shade=ui.overlay:FindFirstChild("ModalSafeShade",true)
 local full=host:FindFirstChild("EtherealModalBackdrop")
 assert(shade and shade.Size.X.Scale==1 and shade.Size.Y.Scale==1 and full,"modal missing full viewport coverage")
 assert(full.ScreenInsets==Enum.ScreenInsets.None and full.IgnoreGuiInset and full.ClipToDeviceSafeArea==false,"modal visual extension retained GUI insets")
 local expected={Top={0,0,840,52},Bottom={0,516,840,24},Left={0,52,28,464},Right={820,52,20,464}}
 for side,rect in pairs(expected) do
  local strip=full:FindFirstChild("Backdrop"..side)
  assert(strip and strip.Visible and not strip.Active and not strip.Interactable and strip.Position.X.Offset==rect[1] and strip.Position.Y.Offset==rect[2] and strip.Size.X.Offset==rect[3] and strip.Size.Y.Offset==rect[4],"modal inset strip incorrect: "..side)
  assert(math.abs(strip.BackgroundTransparency-shade.BackgroundTransparency)<.001,"modal inset extension alpha differs")
 end
end
local function assertModalClosed()
 assert(not host:FindFirstChild("EtherealModalBackdrop"),"modal inset extension leaked after closing")
end

assert(win.Selected==win.Tabs[1] and not win.Tabs[2].Built and not win.Tabs[5].Built,"search metadata eagerly built hidden tabs")
local searchEntry
for _,record in ipairs(win._searchItems) do if record.Group=="Workflows" and record.Label=="Active indicator" then searchEntry=record.Value;break end end
assert(searchEntry,"missing Workflow indicator search entry")
win.Search:Open();drain();assert(win.Search:IsOpen(),"quick search did not open")
local searchBox
for _,node in ipairs(win.Search._portalCard:GetDescendants()) do if node:IsA("TextBox") then searchBox=node;break end end
assert(searchBox,"search query input absent")
searchBox.Text="workflows spinner";searchBox:GetPropertyChangedSignal("Text"):Fire();drain()
local result
for _,node in ipairs(win.Search._portalCard:GetDescendants()) do if node:IsA("TextLabel") and node.Text=="Active indicator" then result=node.Parent;break end end
assert(result and result:IsA("TextButton") and not win.Tabs[5].Built,"search result absent or prematurely mounted")
local resultPath=result:FindFirstChild("CommandPath");assert(resultPath and resultPath.Text=="Workflows › Agent workspace › Progress","search result did not show actual breadcrumb")
result.Activated:Fire();drain()
assert(not win.Search:IsOpen() and win.Selected==win.Tabs[5] and win.Tabs[5].WorkflowIndicator and not win.Tabs[2].Built and not win.Tabs[4].Built,"search choice did not navigate to real lazy target or mounted unrelated tabs")
local indicatorRoot=win.Tabs[5].WorkflowIndicator.Root;local targetPage=win.Tabs[5].Content
indicatorRoot.AbsolutePosition=Vector2.new(0,500);targetPage.AbsolutePosition=Vector2.new(0,30);targetPage.CanvasPosition=Vector2.new(0,0)
assert(searchEntry:Activate());drain()
assert(targetPage.CanvasPosition.Y==458,"named search target did not scroll to the existing native control")
print("Named Quick Search PASS: query and actual row activation, lazy target only, existing control and scroll")
local lazyElapsed=0;for i=1,#win.Tabs do local tabStart=os.clock();assert(win:SelectTab(i));drain();if i==4 then lazyElapsed=(os.clock()-tabStart)*1000 end end\nassert(#win.Tabs==6);local container=win.Selected.Content;local failures={}
assert(win:SelectTab(1));drain()
local revenue=win.Tabs[1].RevenueChart;assert(revenue and revenue.HoverAt and revenue.GetHover and revenue.InspectPoint,"revenue continuous hover handle missing")
assert(revenue:InspectPoint(1,1));local left=revenue:GetHover()
assert(revenue:InspectPoint(2,1));local right=revenue:GetHover()
assert(left and right and right.X>left.X,"revenue discrete endpoints missing")
local x1=left.X+(right.X-left.X)*.25;local x2=left.X+(right.X-left.X)*.75
assert(revenue:HoverAt(x1,left.Y));local first=revenue:GetHover()
assert(revenue:HoverAt(x2,left.Y));local second=revenue:GetHover()
assert(first and second and math.abs(first.X-x1)<.001 and math.abs(second.X-x2)<.001 and second.X>first.X,"revenue cursor did not follow pointer")
assert(first.Interpolated and second.Interpolated and #first.Series==2 and #second.Series==2,"revenue between-point comparison series missing")
assert(first.Value>=math.min(left.Value,right.Value) and first.Value<=math.max(left.Value,right.Value) and second.Value>=math.min(left.Value,right.Value) and second.Value<=math.max(left.Value,right.Value),"estimated values escaped endpoints")
revenue:HideHover();assert(not revenue:GetHover(),"revenue hover did not clear")
print("Revenue chart continuous hover PASS: two between-point positions, estimated comparison values, discrete endpoints and clear")
local overview=win.Tabs[1]
assert(overview.RevenueMode:GetValue()=="Area" and revenue.Root.Name=="AreaChart","overview must start on Area")
assert(revenue:SetTimeframe("30D"));drain()
overview.RevenueMode:SetValue("Bar");drain()
local grouped=overview.RevenueChart
assert(grouped.Root.Name=="BarChart" and revenue.Root.Parent==nil and grouped:GetTimeframe()=="30D","Bar/Area mode lost current timeframe or prior chart")
local nativeChartCount=0;for _,node in ipairs(overview.RevenueChartContainer:GetChildren()) do if node.Name=="BarChart" or node.Name=="AreaChart" then nativeChartCount+=1 end end
assert(nativeChartCount==1 and grouped:InspectPoint(1,2),"overview should mount only one real chart")
local compare=grouped:GetHover();assert(compare and compare.Value==15 and compare.Series[1].Value==20 and compare.Series[2].Value==15,"Bar mode data differs from same period Area")
assert(overview:SelectRevenueMode("Bar") and overview.RevenueChart==grouped,"reselect should not recreate chart")
assert(overview:SelectRevenueMode("Area"));drain()
assert(overview.RevenueChart.Root.Name=="AreaChart" and grouped.Root.Parent==nil and overview.RevenueChart:GetTimeframe()=="30D" and overview.RevenueMode:GetValue()=="Area","restore Area should retain active period and remove Bar")
overview.RevenueChart:SetTimeframe("7D");drain()
assert(not overview:SelectRevenueMode("invalid"),"invalid chart mode accepted")
print("Overview mode PASS: actual Area/Bar replacement, one chart, same timeframe/series, no-op reselect and original mode")
overview:OpenReportExport();drain();assert(activeDialog:IsOpen());assertViewportModal();activeDialog:Close();assertModalClosed()

local accounts=win.Tabs[1].AccountsTable
assert(accounts and accounts.Pager and accounts:GetPage()==1 and accounts:GetPageCount()==3,"Top Accounts should begin on page 1 of 3")
local function accountVisible(name)
 local rows=accounts.Root:FindFirstChild("Rows",true)
 if rows then for _,node in ipairs(rows:GetDescendants()) do if node.Text==name then return true end end end
 return false
end
assert(accountVisible("Linear Orbit") and accountVisible("Evergreen Systems") and not accountVisible("Harbor Research"),"wrong first account page")
accounts.Pager.Next.Activated:Fire();drain()
assert(accounts:GetPage()==2 and accountVisible("Harbor Research") and accountVisible("Juniper Design") and not accountVisible("Linear Orbit"),"next arrow did not reveal real page-two rows")
accounts.Pager.Next.Activated:Fire();drain()
assert(accounts:GetPage()==3 and accountVisible("Fern Analytics") and not accountVisible("Harbor Research"),"third page not visible")
accounts.Pager.Prev.Activated:Fire();drain();assert(accounts:GetPage()==2,"previous arrow did not move page")
accounts:SetQuery("Fern");drain();assert(accounts:GetPage()==1 and accounts:GetPageCount()==1 and accountVisible("Fern Analytics"),"search did not reset pager/filter results")
accounts:SetQuery("");accounts:SetFilter("Past Due");drain();assert(accounts:GetPageCount()==1 and accountVisible("Studio Collective") and not accountVisible("Linear Orbit"),"status filter not reflected in page count and rows")
accounts:SetFilter("All");accounts:Sort("Count");drain();assert(accounts:GetPage()==1 and accountVisible("Fern Analytics"),"ascending revenue sort did not reset and reorder pages")
accounts:Sort("Count");drain();assert(accountVisible("Linear Orbit") and accounts:GetPageCount()==3,"descending sort or all-page count failed")
print("Top Accounts pagination PASS: real pages, native next/previous, search/filter reset and numeric sorting")
local exportButton=accounts.Root:FindFirstChild("TableExport",true)
assert(exportButton and exportButton:IsA("TextButton"),"table export action missing")
exportButton.Activated:Fire();drain();assert(activeDialog and activeDialog:IsOpen());assertViewportModal();activeDialog:Close();assertModalClosed()
accounts:Open({Name="Local QA account",Email="qa@example.test",Status="Active",Count=100});drain()
assert(accounts.RecordDrawer and accounts.RecordDrawer:IsOpen());assertViewportModal();accounts:CloseDetails();assertModalClosed()

local charts=win.Tabs[4];assert(win:SelectTab(4));drain();local mount=charts.Content:FindFirstChild("ChartPreviewMount");assert(mount and charts.ChartSelector,"missing chart preview or selector")
assert(mount:GetAttribute("ChartType")=="AreaChart","default chart missing")
local lazyCount=#charts.Content:GetDescendants()
local chartNames={"AreaChart","BarChart","LineChart","DonutChart","RadialChart","HeatmapChart","CandlestickChart","DepthChart","RadarChart","GaugeChart","TreemapChart"}
for _,name in ipairs(chartNames) do
 local prior=charts.ChartPreview.Root
 assert(charts:SelectChart(name));drain()
 assert(mount:GetAttribute("ChartType")==name and charts.ChartSelector:GetValue()==name,"wrong chart selection "..name)
 if prior~=charts.ChartPreview.Root then assert(prior.Parent==nil,"previous chart remained mounted: "..name) end
 assert(charts.ChartPreview.Root.Parent==mount,"wrong chart mount")
 local mounted=0;for _,child in ipairs(mount:GetChildren()) do if child:IsA("GuiObject") then mounted+=1 end end
 assert(mounted==1,"multiple chart previews mounted")
end

-- Chart gallery data and genuine click-selection callbacks are separate from
-- the renderer's fine-grained geometry tests.
local donutFixture=componentOptions("DonutChart");local donutTotal=0
for _,row in ipairs(donutFixture.Data) do donutTotal+=row.value end
assert(donutTotal==12480,"donut fixture total must match exact component values")
local radarFixture=componentOptions("RadarChart")
assert(#radarFixture.Axes==5 and #radarFixture.Data.Series==2 and radarFixture.Max==100,"radar fixture requires two five-axis scores on shared scale")
local heatFixture=componentOptions("HeatmapChart")
assert(#heatFixture.Data==7 and #heatFixture.RowLabels==7 and #heatFixture.ColumnLabels==7,"heatmap requires explicit 7x7 axes")
for _,row in ipairs(heatFixture.Data) do assert(#row==7,"heatmap fixture axis mismatch") end
for _,fixture in ipairs({{Name="DonutChart",Value=5860},{Name="RadialChart",Value=82},{Name="RadarChart",Value=75},{Name="HeatmapChart",Value=1}}) do
 assert(charts:SelectChart(fixture.Name));drain()
 assert(charts.LastChartPoint==nil,"previous chart selection leaked")
 local chartRoot=charts.ChartPreview.Root
 local function named(name)
  local found={};for _,node in ipairs(chartRoot:GetDescendants()) do if node.Name==name then table.insert(found,node) end end;return found
 end
 local function hasText(name,value)
  for _,node in ipairs(named(name)) do if node.Text==value then return true end end;return false
 end
 if fixture.Name=="DonutChart" then
  assert(hasText("DonutCenterValue","12,480") and hasText("DonutCenterCaption","Total"),"donut exact formatted total missing")
  assert(#named("DonutLegendLabel")==4 and hasText("DonutLegendLabel","Organic search") and hasText("DonutLegendValue","3,240"),"donut legend data missing")
 elseif fixture.Name=="RadialChart" then
  assert(hasText("RadialCenterValue","82%") and #named("RadialLegendLabel")==3 and hasText("RadialLegendValue","64%") and hasText("RadialLegendValue","47%"),"radial percentage readout or labels missing")
 elseif fixture.Name=="RadarChart" then
  assert(#named("RadarAxisLabel")==5 and #named("RadarGridLine")==25 and #named("RadarPoint")==10 and hasText("RadarLegendLabel","Current") and hasText("RadarLegendLabel","Target"),"radar shared five-axis comparison not present")
 elseif fixture.Name=="HeatmapChart" then
  assert(#named("HeatmapCell")==49 and #named("HeatmapRowLabel")==7 and #named("HeatmapColumnLabel")==7 and #named("HeatmapLegendSwatch")==5 and hasText("HeatmapRowLabel","Sun") and hasText("HeatmapColumnLabel","23:00"),"heatmap axes, valid cells or scale legend missing")
 end
 assert(charts.ChartPreview:SelectPoint(1));drain()
 local selected=charts.LastChartPoint
 assert(selected and selected.Chart==fixture.Name and selected.Value==fixture.Value and type(selected.Record)=="table","chart did not select actual first record: "..fixture.Name)
 if fixture.Name=="DonutChart" then
  assert(hasText("DonutCenterValue","5,860") and hasText("DonutCenterCaption","Direct"),"donut selected value/caption not refreshed")
  charts.ChartPreview:HideHover();assert(hasText("DonutCenterValue","12,480") and hasText("DonutCenterCaption","Total"),"donut cleared hover did not restore total")
 elseif fixture.Name=="HeatmapChart" then
  assert(selected.Label:find("Mon",1,true) and selected.Label:find("00:00",1,true),"heatmap selected record missing axis labels")
 end
end
print("V11 chart fixtures PASS: exact formatted donut total and reset, radial percentage legend, radar axes and two series, 49 heatmap cells and labels, real selection callbacks")

-- Remaining V12 chart samples are quantitative local datasets, with
-- formatted click feedback and raw values retained separately.
for _,fixture in ipairs({
 {Name="AreaChart",Value=39,Display="$39k"},
 {Name="LineChart",Value=12.4,Display="12.4k users"},
 {Name="BarChart",Value=82,Display="$82k"},
 {Name="GaugeChart",Value=92,Display="92%"},
 {Name="TreemapChart",Value=252,Display="252T tokens"}
}) do
 assert(charts:SelectChart(fixture.Name));drain();assert(charts.ChartPreview:SelectPoint(1));drain()
 local point=charts.LastChartPoint
 assert(point and point.Chart==fixture.Name and point.Value==fixture.Value and point.DisplayValue==fixture.Display,"chart local selection lost formatted value: "..fixture.Name)
end
assert(charts:SelectChart("GaugeChart"));drain()
local gaugeStatus=charts.ChartPreview.Root:FindFirstChild("GaugeStatusText",true)
local gaugeValue=charts.ChartPreview.Root:FindFirstChild("GaugeValue",true)
assert(gaugeStatus and gaugeStatus.Text=="Critical" and gaugeValue and gaugeValue.Text=="92%","gauge usage threshold status or exact value missing")
local barFixture=componentOptions("BarChart")
assert(#barFixture.Data.Series==2 and barFixture.Data.Series[1].Name=="Actual" and barFixture.Data.Series[2].Name=="Target" and #barFixture.Data.Series[1].Data==6,"grouped bar fixture missing")
assert(charts:SelectChart("BarChart"));drain()
local columns,legends=0,{}
for _,node in ipairs(charts.ChartPreview.Root:GetDescendants()) do
 if node.Name=="BarColumn" then columns+=1
 elseif node.Name=="ChartLegendLabel" then legends[node.Text]=true end
end
assert(columns==12 and legends.Actual and legends.Target,"grouped bar visual data/series names missing")
assert(charts.ChartPreview:InspectPoint(1,2));local barHover=charts.ChartPreview:GetHover()
assert(barHover and barHover.Value==85 and #barHover.Series==2 and barHover.Series[1].Name=="Actual" and barHover.Series[1].Value==82 and barHover.Series[2].Name=="Target" and barHover.Series[2].Value==85,"grouped July hover did not compare actual and target")
local lineFixture=componentOptions("LineChart")
assert(#lineFixture.Data.Series==2 and #lineFixture.Data.Series[1].Data==12,"line comparison fixture missing")
local depthFixture=componentOptions("DepthChart")
assert(#depthFixture.Data.Bids==6 and #depthFixture.Data.Asks==6 and depthFixture.Data.Bids[1].value>depthFixture.Data.Bids[6].value and depthFixture.Data.Asks[1].value<depthFixture.Data.Asks[6].value,"book sides should have ordered cumulative quantities")
assert(charts:SelectChart("DepthChart"));drain()
local sides,fills={},0
for _,node in ipairs(charts.ChartPreview.Root:GetDescendants()) do
 if node.Name=="DepthSideLabel" then sides[node.Text]=true
 elseif node.Name=="DepthFill" then fills+=1 end
end
assert(sides["Bids (buy)"] and sides["Asks (sell)"] and fills==12,"order-depth chart lacks labeled filled sides")
assert(charts.ChartPreview:SelectPoint(1,1));drain()
assert(charts.LastChartPoint and charts.LastChartPoint.Chart=="DepthChart" and charts.LastChartPoint.Value==23 and charts.LastChartPoint.Record.label=="100.00","depth bid selection not nearest price")
assert(charts.ChartPreview:SelectPoint(1,2));drain()
assert(charts.LastChartPoint and charts.LastChartPoint.Value==18 and charts.LastChartPoint.Record.label=="100.10","depth ask selection not nearest price")
print("V12 remaining charts PASS: real grouped bar, monthly line comparison, ordered depth sides, gauge/treemap/area local selection and faithful formatted units")
assert(not charts:SelectChart("FunnelChart"),"hidden chart should not be selectable in showcase")
assert(charts:SelectChart("AreaChart"));drain()
local baseline=ui:frame(charts.Content,{Name="EagerComparison"});local eagerStart=os.clock()
for _,name in ipairs(chartNames) do local opt=componentOptions(name);opt.Height=opt.Height or 360;ui:Create(name,baseline,opt) end;drain()
local eagerElapsed=(os.clock()-eagerStart)*1000
local eagerCount=#baseline:GetDescendants();baseline:Destroy();drain()
print(string.format("Chart selector PASS: 11 chart types; lazy tab (header/selector + 1 preview) %d descendants (%.2f ms) vs eager 11 previews %d descendants (%.2f ms); headless mock, differing workloads",lazyCount,lazyElapsed,eagerCount,eagerElapsed))
local controls=win.Tabs[2];assert(win:SelectTab(2));drain()
local bound=controls.PreviewKeybind;local previewSwitch=controls.PreviewControls.Visibility
assert(bound and previewSwitch.Keybind==bound and bound:GetValue()=="F8","integrated preview switch must have actual default F8 keybind")
local function keyPress(name,processed)
 local event={UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode[name]}
 demoUIS.InputBegan:Fire(event,processed==true);drain();demoUIS.InputEnded:Fire(event);drain()
end
assert(previewSwitch:GetValue() and controls.LinkedPreview.Root.Visible)
keyPress("F8");assert(not previewSwitch:GetValue() and not controls.LinkedPreview.Root.Visible,"F8 did not toggle actual local preview")
bound.Button.Activated:Fire();drain();assert(bound:IsCapturing(),"actual click did not arm key capture")
keyPress("F7");assert(bound:GetValue()=="F7" and not bound:IsCapturing() and not previewSwitch:GetValue(),"capture should only rebind, not toggle")
keyPress("F8");assert(not previewSwitch:GetValue(),"old key still active after rebind")
keyPress("F7");assert(previewSwitch:GetValue() and controls.LinkedPreview.Root.Visible,"new key did not toggle actual preview")
demoUIS.MockFocusedTextBox=controls.WorkspaceName.Input;keyPress("F7");demoUIS.MockFocusedTextBox=nil
assert(previewSwitch:GetValue(),"keybind interfered with focused text")
assert(bound:SetValue("F8"),"failed to restore default shortcut")
print("V14 keybind PASS: actual click capture, F8/F7 activation, old binding retired, preview and toggle stay in sync, focused input ignored")
local palette=controls.PaletteEditor
assert(palette and palette.Role and palette.Color and palette.Apply and palette.Reset,"palette editor not present")
local beforePalette=ui:GetPalette();local oldWindow=win.Root
assert(palette.SelectRole("Background"),"semantic palette role selection failed")
palette.Color:SetValue("#101B33")
assert(ui:GetPalette().Background:ToHex()==beforePalette.Background:ToHex(),"picker alone unexpectedly committed global role")
palette.Apply.Root.Activated:Fire();drain()
assert(ui:GetPalette().Background:ToHex()=="101B33" and oldWindow.BackgroundColor3:ToHex()=="101B33" and win.Root==oldWindow,"palette changes should update actual existing window in place")
assert(palette.SelectRole("Primary"));palette.Color:SetValue("#A855F7");palette.Apply.Root.Activated:Fire();drain()
assert(ui:GetPalette().Primary:ToHex()=="A855F7" and ui:GetTheme()=="Custom","second role palette change not applied")
palette.Reset.Root.Activated:Fire();drain()
assert(ui:GetTheme()=="Dark" and ui:GetPalette().Background:ToHex()==beforePalette.Background:ToHex() and ui:GetPalette().Primary:ToHex()==beforePalette.Primary:ToHex(),"exact dark reset did not restore existing palette")
print("V14 palette PASS: role selection, pending preview, actual Apply in place, second role and exact dark reset")
local motion=controls.MotionEditor;assert(motion and controls.MotionCard,"V15 per-action motion configurator missing")
assert(motion.SelectAction("Open"));motion.Style:SetValue("Slide");motion.Easing:SetValue("Sine");motion.EasingDirection:SetValue("InOut",true);motion.Direction:SetValue("Right",true);motion.Duration:SetValue(.45,true);motion.Distance:SetValue(72,true)
motion.Apply.Root.Activated:Fire();drain()
local configuredOpen=win:GetMotionConfig().Open
assert(configuredOpen.Style=="Slide" and configuredOpen.EasingStyle=="Sine" and configuredOpen.EasingDirection=="InOut" and configuredOpen.Direction=="Right" and math.abs(configuredOpen.Duration-.45)<.001 and configuredOpen.Distance==72,"actual motion Apply did not set Open configuration")
assert(motion.SelectAction("Close"));motion.Style:SetValue("Instant");motion.Apply.Root.Activated:Fire();drain()
assert(win:GetMotionConfig().Close.Style=="Instant" and win:GetMotionConfig().Close.Duration==0 and win:GetMotionConfig().Open.EasingStyle=="Sine","Close apply modified independent Open configuration")
assert(motion.SelectAction("Minimize"));motion.Style:SetValue("Outline");motion.Easing:SetValue("Linear");motion.Duration:SetValue(.4,true);motion.Apply.Root.Activated:Fire();drain()
assert(motion.SelectAction("Restore"));motion.Style:SetValue("Slide");motion.Direction:SetValue("Left",true);motion.Distance:SetValue(40,true);motion.Apply.Root.Activated:Fire();drain()
assert(motion.SelectAction("Maximize"));motion.Style:SetValue("Instant");motion.Apply.Root.Activated:Fire();drain()
assert(motion.SelectAction("Unmaximize"));motion.Style:SetValue("Outline");motion.Duration:SetValue(.5,true);motion.Apply.Root.Activated:Fire();drain()
local config=win:GetMotionConfig()
assert(config.Minimize.EasingStyle=="Linear" and math.abs(config.Minimize.Duration-.4)<.001 and config.Restore.Direction=="Left" and config.Restore.Distance==40 and config.Maximize.Style=="Instant" and math.abs(config.Unmaximize.Duration-.5)<.001,"all six action settings not retained independently")
motion.Preview.Root.Activated:Fire();drain();local configuredPreview=controls.AnimationPreview
assert(configuredPreview and configuredPreview.Root and configuredPreview._visibilityMotion and configuredPreview._visibilityMotion.Action=="Open","actual motion preview did not open using configuration")
assert(configuredPreview:GetMotionConfig().Open.Direction=="Right" and configuredPreview:GetMotionConfig().Close.Style=="Instant" and configuredPreview:GetMotionConfig().Restore.Distance==40,"preview did not inherit owner config")
configuredPreview:_settleVisibilityMotion();drain()
assert(controls:OpenAnimationPreview()==configuredPreview,"motion preview duplicated window")
configuredPreview.CloseButton.Activated:Fire();drain()
assert(not configuredPreview.Root and win:IsVisible(),"instant configured preview exit did not dispose independently")
motion.Reset.Root.Activated:Fire();drain();local defaults=win:GetMotionConfig()
assert(defaults.Open.Style=="Slide" and math.abs(defaults.Open.Duration-.3)<.001 and defaults.Close.Style=="Slide" and defaults.Maximize.Style=="Outline","motion reset did not restore defaults")
print("V15 motion config PASS: all six real per-action controls, inherited disposable preview, independent Instant exit and default reset")

local function activateProfileAction(window,id)
 window.ProfileButton.Activated:Fire();drain()
 local panel=ui.overlay:FindFirstChild("ProfileMenu",true)
 assert(panel and window:GetProfileRole()=="Workspace member","profile menu missing actual local role")
 local wanted
 for _,node in ipairs(panel:GetDescendants()) do if node:GetAttribute("ProfileActionId")==id then wanted=node;break end end
 assert(wanted and wanted:IsA("TextButton"),"profile action missing: "..id)
 wanted.Activated:Fire();drain();assert(not ui.overlay:FindFirstChild("ProfileMenu",true),"profile must close before action")
end
local originalPalettePos=controls.PaletteCard.AbsolutePosition
local controlsPage=controls.Content;local originalPagePos=controlsPage.AbsolutePosition
controls.PaletteCard.AbsolutePosition=Vector2.new(0,490);controlsPage.AbsolutePosition=Vector2.new(0,30);controlsPage.CanvasPosition=Vector2.new(0,0)
win:SelectTab(1);drain();activateProfileAction(win,"appearance")
assert(win.Selected==controls and controlsPage.CanvasPosition.Y==448,"Appearance did not navigate to actual palette card")
controls.PaletteCard.AbsolutePosition=originalPalettePos
local shortcutTarget=controls.PreviewControls.Visibility.Root;local oldShortcutPosition=shortcutTarget.AbsolutePosition
shortcutTarget.AbsolutePosition=Vector2.new(0,310);controlsPage.CanvasPosition=Vector2.new(0,0)
win:SelectTab(1);drain();activateProfileAction(win,"shortcuts")
assert(win.Selected==controls and controlsPage.CanvasPosition.Y==268,"Keyboard shortcuts did not navigate to actual keybind")
shortcutTarget.AbsolutePosition=oldShortcutPosition;controlsPage.AbsolutePosition=originalPagePos;controlsPage.CanvasPosition=Vector2.new(0,0)
activateProfileAction(win,"session");assert(activeDialog and activeDialog:IsOpen());assertViewportModal()
local readonly=false;for _,node in ipairs(ui.overlay:GetDescendants()) do if node:IsA("TextLabel") and node.Text:find("demo display label only",1,true) then readonly=true end end
assert(readonly,"Session information did not explain demo-only role");activeDialog:Close();assertModalClosed()
print("V15 profile PASS: actual avatar actions navigate palette/keybind, session displays read-only local details and closes full backdrop")


local multi=controls.MultiSelect
assert(multi and controls.MultiSelectSummary and #multi:GetValue()==2,"controls multi-select initial state missing")
multi:ToggleValue("engineering");drain()
assert(#multi:GetValue()==3 and controls.MultiSelectSummary.Text:find("Engineering",1,true),"multi-select live summary did not update")
multi:ToggleValue("archived");drain()
assert(not table.find(multi:GetValue(),"archived"),"disabled workspace accepted")
multi:ToggleValue("customer");multi:ToggleValue("finance");drain()
assert(#multi:GetValue()==4,"selection limit not enforced")
multi:Open();drain();assert(multi:IsOpen(),"multi-select did not open")
multi:SetQuery("design");drain();multi:Close();assert(not multi:IsOpen(),"multi-select did not close")
multi:Clear();drain();assert(#multi:GetValue()==0 and controls.MultiSelectSummary.Text=="No workspaces selected","clear did not update summary")
assert(win:SelectTab(3));drain();local menus=win.Tabs[3]
assert(menus.MultiSelect and #menus.MultiSelect:GetValue()==1 and menus.MultiSelect:GetValue()[1]=="engineering","menu filter state not independent")
print("Multi-select showcase PASS: independent values, live summary, disabled/limit, query/open/close, clear")
assert(win:SelectTab(2));drain()
local card,grid,body,header=controls.ButtonVariantsCard,controls.ButtonVariantsGrid,controls.ButtonVariantsBody,controls.ButtonVariantsHeader
assert(card and grid and body and header and controls.ControlsColumns,"button card/geometry handles missing")
assert(card.Parent==controls.ControlsColumns.Parent and body.Parent==card and grid.Parent==body,"button card/sibling containment hierarchy broken")
local beforeIndex,cardIndex
for i,child in ipairs(card.Parent:GetChildren()) do if child==controls.ControlsColumns then beforeIndex=i elseif child==card then cardIndex=i end end
assert(beforeIndex and cardIndex and beforeIndex<cardIndex,"button card moved before controls sibling")
local origGrid,origHeader=grid.AbsoluteSize,header.AbsoluteSize
for _,width in ipairs({180,249,250,559,560,841}) do
 grid.AbsoluteSize=Vector2.new(width,grid.AbsoluteSize.Y)
 header.AbsoluteSize=Vector2.new(width,width<250 and 56 or 40)
 controls.ReflowButtonVariants()
 local g=controls.ButtonVariantLayout
 assert(g.Columns==(width>=560 and 3 or width>=250 and 2 or 1),"wrong column count")
 assert(g.Rows==math.ceil(6/g.Columns) and body.Size.Y.Offset==g.GridHeight and grid.Size.Y.Offset==g.GridHeight,"body or grid height omitted visual rows")
 assert(card.AutomaticSize==Enum.AutomaticSize.None and card.Size.Y.Offset==g.PaddingTop+g.HeaderHeight+2*g.Gap+1+g.GridHeight+g.PaddingBottom,"outer card does not reserve actual content, divider and padding")
 local rects={}
 for _,button in pairs(controls.StyleButtons) do
  local r=button.Root;local x,y,w,h=r.Position.X.Offset,r.Position.Y.Offset,r.Size.X.Offset,r.Size.Y.Offset
  assert(x>=0 and y>=0 and x+w<=width and y+h<=g.GridHeight,"button rectangle overflows grid")
  for _,other in ipairs(rects) do assert(x+w<=other.x or other.x+other.w<=x or y+h<=other.y or other.y+other.h<=y,"button rectangles overlap") end
  table.insert(rects,{x=x,y=y,w=w,h=h})
 end
 assert(#rects==6,"six variants not contained")
end
grid.AbsoluteSize=origGrid;header.AbsoluteSize=origHeader;controls.ReflowButtonVariants()
print("Button Variants containment PASS: six nonoverlapping buttons in actual card/body allocations and correct sibling order at six widths")
assert(controls.LauncherInput and controls.LauncherStatus,"launcher settings not shown")
assert(controls:ApplyLauncherImage("12345678"),"numeric asset ID rejected")
assert(win._restoreImage=="rbxassetid://12345678","image not persisted to window")
assert(not controls:ApplyLauncherImage("https://example.com/image.png"),"external URL accepted")
assert(win._restoreImage=="rbxassetid://12345678","invalid image changed prior choice")
assert(controls:ResetLauncherImage() and win._restoreImage=="","reset did not restore native icon")
print("Launcher settings PASS: asset ID, rejected external URL, reset")
assert(controls:SelectIconTarget("Header brand") and controls:ApplyIconImage(nil,"12345678"))
assert(win.BrandImage and win.BrandImage.Image=="rbxassetid://12345678" and not win.BrandMark.Visible,"header image did not replace native icon")
assert(controls:SelectIconTarget("Workflows") and controls.LauncherInput:GetValue()=="","target choice leaked previous image")
assert(controls:ApplyIconImage(nil,"rbxassetid://987654321"))
local workflowTab=win.Tabs[5]
assert(workflowTab.IconImageObject and workflowTab.IconImageObject.Image=="rbxassetid://987654321" and not workflowTab.IconObject.Visible,"section image did not replace native icon")
assert(not controls:ApplyIconImage(nil,"https://example.com/image.png") and workflowTab.IconImageObject.Image=="rbxassetid://987654321","invalid image changed section state")
assert(controls:SelectIconTarget("Header brand") and controls.LauncherInput:GetValue()=="12345678","brand input did not retain its own session choice")
assert(controls:ResetIconImage() and not win.BrandImage and win.BrandMark.Visible,"brand reset failed")
assert(workflowTab.IconImageObject and workflowTab.IconImageObject.Image=="rbxassetid://987654321","brand reset changed other target")
assert(controls:SelectIconTarget("Workflows") and controls:ResetIconImage() and not workflowTab.IconImageObject and workflowTab.IconObject.Visible,"section reset failed")
assert(not controls:SelectIconTarget("unknown"),"unsupported icon target accepted")
print("Icon settings PASS: brand and section native images, isolated choices, invalid URI preserves state, independent resets")

local menu=win.Tabs[3];assert(win:SelectTab(3));drain()
assert(menu.SettingsDrawer and menu.ReportInfo and menu.AuthorInfo,"settings or compact info demo missing")
menu.ConfirmationExample:Open();drain();assertViewportModal();menu.ConfirmationExample:Close();assertModalClosed()
menu.ModalExample:Open();drain();assertViewportModal();assert(menu.ModalName:GetValue()=="Ethereal Sandbox")
menu.ModalName:SetValue("Local preview")
local modalSave
for _,node in ipairs(ui.overlay:GetDescendants()) do if node:IsA("TextButton") and node.Text=="Save" then modalSave=node;break end end
assert(modalSave,"actual project modal save button missing");modalSave.Activated:Fire();drain();assertModalClosed()
assert(menu.ModalProjectName=="Local preview","project settings did not save local input")
menu.ModalExample:Open();drain();assert(menu.ModalName:GetValue()=="Local preview","local saved value not retained");menu.ModalExample:Close();assertModalClosed()
print("V13 modal families PASS: report/table export, record drawer, settings, confirmation and actual project save share full backdrop and cleanup")

menu.ReportInfo:Open();drain();assert(menu.ReportInfo:IsOpen() and menu.ReportInfo:IsPinned(),"info icon failed to pin")
menu.ReportInfo:Close();assert(not menu.ReportInfo:IsOpen(),"info icon did not close")
menu.SettingsDrawer:Open();drain();assert(menu.SettingsDrawer:IsOpen() and menu.DrawerSettings,"settings drawer did not mount controls")
assertViewportModal()
local settings=menu.DrawerSettings
settings.Compact:SetValue(true);settings.Motion:SetValue(true);drain()
assert(win.Collapsed and ui.ReducedMotion and controls.CompactSetting:GetValue()==true and controls.MotionSetting:GetValue()==true,"drawer settings did not update actual UI and control state")
menu.SettingsDrawer:Close();menu.SettingsDrawer:Open();drain()
settings=menu.DrawerSettings;assert(settings.Compact:GetValue()==true and settings.Motion:GetValue()==true,"settings did not persist while closing/reopening")
settings.Reset.Root.Activated:Fire();drain();assert(not win.Collapsed and not ui.ReducedMotion,"reset appearance callback failed")
menu.SettingsDrawer:Close()
print("Settings drawer / InfoTip showcase PASS: pinned details, actual UI state, persistence and Reset")
menu.SettingsDrawer:Open();drain()
settings=menu.DrawerSettings;assert(settings.PreviewAnimation,"motion preview button missing")
settings.PreviewAnimation.Root.Activated:Fire();drain()
local motionPreview=menu.AnimationPreview
assert(motionPreview and motionPreview.Root and motionPreview:IsVisible() and motionPreview._visibilityMotion and motionPreview._visibilityMotion.Direction=="opening","temporary preview did not use actual entrance")
assert(not menu.SettingsDrawer:IsOpen() and win:IsVisible() and win.Root.Visible,"temporary preview should close drawer, not main showcase")
motionPreview:_settleVisibilityMotion();drain()
assert(menu:OpenAnimationPreview()==motionPreview,"reopening should not create duplicate temporary window")
motionPreview.CloseButton.Activated:Fire();drain()
assert(not motionPreview:IsVisible() and motionPreview.Root and motionPreview.Root.Visible and motionPreview._visibilityMotion and motionPreview._visibilityMotion.Direction=="closing","preview close did not start actual non-destructive-in-progress exit")
motionPreview:_settleVisibilityMotion();drain()
assert(not motionPreview.Root and win:IsVisible() and win.Root.Visible,"temporary preview did not dispose independently after exiting")
print("V12 animation preview PASS: default entrance, actual preview button, independent closing exit and deferred disposal, main showcase preserved")

assert(not controls.Content:FindFirstChild("ButtonActionStatus",true),"stray status exists before style actions")
-- Select:SetValue is intentionally silent. Exercise the actual option
-- activation to prove the showcase's OnChanged callback rather than assume
-- that programmatic initialization emits a user action.
assert(win:SelectTab(2));drain()
controls.WorkspaceRole:Open();drain()
assert(controls.WorkspaceRole:IsOpen(),"workspace role popup did not open")
local roleOption
for _,node in ipairs(ui.overlay:GetDescendants()) do
 if node:IsA("TextLabel") and node.Text=="Editor" and node.Parent and node.Parent:IsA("TextButton") then roleOption=node.Parent;break end
end
assert(roleOption,"workspace Editor option missing")
roleOption.Activated:Fire();drain()
assert(controls.WorkspaceRole:GetValue()=="editor" and controls.WorkspaceRoleValue=="editor","role selection callback did not record Editor")
assert(not controls:WorkspaceAction("unknown"),"invalid workspace action accepted")
local function clickStyle(variant)
 assert(win:SelectTab(2));drain()
 assert(controls.StyleButtons[variant],"missing style button "..variant)
 controls.StyleButtons[variant].Root.Activated:Fire();drain()
end
clickStyle("secondary");assert(controls.RefreshCount==1,"refresh action did not execute")
clickStyle("outline");assert(activeDialog and activeDialog:IsOpen(),"export action did not open dialog");assertViewportModal();activeDialog:Close();assertModalClosed()
clickStyle("ghost");assert(activeDialog and activeDialog:IsOpen(),"details action did not open dialog");activeDialog:Close()
local function confirmDialog(text)
 local confirm
 for _,node in ipairs(ui.overlay:GetDescendants()) do if node:IsA("TextButton") and node.Text==text then confirm=node;break end end
 assert(confirm,"confirmation button not found: "..text);confirm.Activated:Fire();drain()
end
local pc=controls.PreviewControls;local linked=controls.LinkedPreview
assert(pc and linked,"linked preview controls missing")
pc.Visibility:SetValue(false);assert(not linked.Root.Visible,"preview checkbox did not hide")
pc.Visibility:SetValue(true);assert(linked.Root.Visible,"preview checkbox did not restore")
pc.Opacity:SetValue(25);assert(math.abs(linked.Swatch.BackgroundTransparency-.75)<.001,"opacity slider did not update swatch")
pc.Density:SetValue("Compact");assert(linked.Root.Size.Y.Offset==44 and linked.Title.Text=="Compact preview","density control did not resize")
pc.Range:SetValue("7 days");assert(linked.Range.Text=="7 days","range control did not update preview")
pc.Color:SetValue("#ff8800");local col=linked.Swatch.BackgroundColor3;assert(math.abs(col.R-1)<.001 and math.abs(col.G-136/255)<.001 and math.abs(col.B)<.001,"color picker did not update swatch")
pc.Rating:SetValue(4.5);assert(pc.Rating:GetValue()==4.5,"rating half-star failed")
assert(controls:WorkspaceAction("Edit") and activeDialog:IsOpen() and controls.WorkspaceEditField,"workspace edit did not open")
controls.WorkspaceEditField:SetValue("Demo Workspace");confirmDialog("Save");assert(controls.WorkspaceName:GetValue()=="Demo Workspace","workspace rename failed")
assert(controls:WorkspaceAction("Duplicate") and #controls.WorkspaceCopies==1 and controls.WorkspaceName:GetValue()=="Demo Workspace (copy)","workspace duplicate failed")
assert(controls:WorkspaceAction("Archive") and activeDialog:IsOpen());confirmDialog("Archive")
assert(controls.WorkspaceArchived and controls.WorkspaceName:GetValue()=="Demo Workspace (copy) (archived)","workspace archive failed")
print("Linked controls and workspace action PASS: actual preview, half-star, edit/save, duplicate, archive")
clickStyle("destructive");assert(activeDialog:IsOpen());confirmDialog("Archive");assert(controls.SampleArchived,"archive callback did not update sample")
clickStyle("primary");assert(win.Selected==win.Tabs[1] and activeDialog:IsOpen(),"draft action did not navigate and open")
confirmDialog("Create draft");assert(#win.Tabs[1].Drafts==1,"draft confirmation did not create local record")
clickStyle("glow");assert(win.Selected==win.Tabs[5],"workflow button did not navigate")
assert(not controls.Content:FindFirstChild("ButtonActionStatus",true),"persistent status leaked after actions")
print("Button variants showcase PASS: refresh, export, details, archive, create and review")
local work=win.Tabs[5];assert(win:SelectTab(5));drain()
assert(work.Workflow and work.Composer and work.Notifications,"workflow handles missing")
assert(work.TokenUsage and work.Board and work.WorkflowColumns and work.WorkflowAside,"workflow widget and geometry handles missing")
local board=work.Board;local originalBoardCount=#board:GetItems()
board:OpenCreate();drain();assertViewportModal()
local taskForm=ui.overlay:FindFirstChild("KanbanCreateForm",true)
assert(taskForm,"native board task modal did not open")
local taskTitle
for _,node in ipairs(taskForm:GetDescendants()) do if node:IsA("TextBox") and node.PlaceholderText=="Required" then taskTitle=node;break end end
assert(taskTitle,"actual task title field missing")
taskTitle.Text="Local UI preview task"
taskForm:FindFirstChild("KanbanSubmit",true).Activated:Fire();drain();assertModalClosed()
local createdId;for _,item in ipairs(board:GetItems()) do if item.Title=="Local UI preview task" then createdId=item.Id end end
assert(createdId and #board:GetItems()==originalBoardCount+1,"actual Kanban task modal did not add record")
assert(board:Remove(createdId) and #board:GetItems()==originalBoardCount,"local task cleanup failed")
local chip
for _,node in ipairs(work.Composer.Root:GetDescendants()) do if node:IsA("TextButton") and node.Text=="Review dashboard" then chip=node;break end end
assert(chip,"composer suggestion button missing");chip.Activated:Fire();drain()
assert(work.Composer.Input.Text=="Review dashboard","actual composer chip did not populate prompt")
print("V13 live-reference interactions PASS: real task form creates record and closes full backdrop; actual composer chip populates input")

assert(board:Add({Id="v9-qa",Title="Local QA sample",Column="To do"}),"task add failed")
assert(board:Move("v9-qa","Done"),"task move failed")
local moved=false;for _,item in ipairs(board:GetItems()) do if item.Id=="v9-qa" and item.Column=="Done" then moved=true end end
assert(moved and board:Remove("v9-qa") and #board:GetItems()==originalBoardCount,"task move or removal did not alter model")
print("Workflow task widget PASS: added, moved, removed actual local record")

local flow=work.Workflow;flow:SetPaused(true)
assert(work.WorkflowIndicator and flow:GetActiveIndicator()=="Dot" and work.WorkflowIndicator:GetValue()=="Dot","workflow indicator defaults inconsistent")
work.WorkflowIndicator:SetValue("Spinner");drain();assert(flow:GetActiveIndicator()=="Spinner","workflow selector did not activate spinner")
assert(flow:SetActiveIndicator("Dot") and work.WorkflowIndicator:GetValue()=="Dot","workflow indicator API did not synchronize demo selection")
assert(not flow:SetActiveIndicator("invalid") and flow:GetActiveIndicator()=="Dot","invalid indicator changed state")
assert(board:SetCategoryFilter("Engineering") and board:SetCategoryFilter(nil),"board synthetic categories unavailable")
print("Workflow indicator PASS: segmented switch activates Spinner, API restores Dot, invalid preserved; Board category available")

assert(flow:Inspect(1));drain();local preview=flow.Root:FindFirstChild("WorkflowPreview",true);assert(preview and preview.Visible and preview:FindFirstChild("SampleArtifact",true),"native document preview missing")
local old=preview:FindFirstChild("SampleArtifact",true);assert(flow:Inspect(1));assert(preview:FindFirstChild("SampleArtifact",true)==old,"same stage preview recreated")
assert(flow:Inspect(3));drain();assert(old.Parent==nil and preview:FindFirstChild("SampleArtifact",true),"old illustration not cleaned")
flow:SetDetailExpanded(true);assert(flow.DetailExpanded)
local oldCount=flow.StageCount;work.Composer.Input.Text="Inspect the local sample dashboard";work.Composer:Submit();drain()
assert(work.LastPrompt=="Inspect the local sample dashboard" and flow.StageCount==oldCount+1 and not flow.Paused,"submit did not queue local review")
assert(work.Composer.Input.Text=="","composer input not cleared")
local gotNotification=false;for _,d in ipairs(work.Notifications.Root:GetDescendants()) do if d.Text=="Request #1 queued locally" then gotNotification=true end end
assert(gotNotification,"local notification missing")
print("Workflow demo PASS: native preview switch, expanded details, local submit, added stage, resume and notification")
assert(win:SelectTab(6));drain()
local gallery=win.Tabs[6];local same=gallery:SelectComponent("MultiSelect");drain()
same:ToggleValue("dev");local sameRoot=same.Root
assert(gallery:SelectComponent("MultiSelect").Root==sameRoot and table.find(same:GetValue(),"dev"),"same gallery selection rebuilt or lost state")
assert(gallery:SelectComponent("Button").Root~=sameRoot and sameRoot.Parent==nil,"switching gallery type failed cleanup")
print("Gallery same-selection reuse PASS: state retained, different selection disposes old preview")
local amount=gallery:SelectComponent("NumberInput");drain()
assert(amount:GetValue()==25000 and amount:GetCurrency()=="USD" and amount:GetFormattedValue():find("25,000",1,true) and #amount.PresetButtons==4,"enhanced number example missing actual defaults and presets")
amount.PresetButtons[1].Activated:Fire();drain();assert(amount:GetValue()==5000,"actual amount preset failed")
assert(amount:SetCurrency("EUR") and amount:GetFormattedValue():find("EUR",1,true),"currency selection failed")
local otp=gallery:SelectComponent("OTPInput");drain()
assert(#otp.Inputs==6 and otp:GetValue()=="012345" and otp.Inputs[1].Text=="0","OTP example must show six actual digits including leading zero")
otp.ClearButton.Activated:Fire();drain();assert(otp:GetValue()=="" and otp.Inputs[1]:IsFocused(),"actual clear/focus failed")
otp.Inputs[1].Text="098765";otp.Inputs[1]:GetPropertyChangedSignal("Text"):Fire();drain()
assert(otp:GetValue()=="098765" and otp.Inputs[6].Text=="5","OTP paste did not distribute real digits")
print("V13 gallery numeric/OTP PASS: four actual presets, currency, six digit cells, clear/focus and paste")

-- Every showcase section builds a real independent view in a child window.
local originalSelection=win.Selected
local originalCount=#ui._windows
for i,source in ipairs(win.Tabs) do
 local child,view
 if i==1 then
  assert(source.PopoutButton and source.PopoutButton.Active,"actual per-tab popout trigger missing")
  source.PopoutButton.Activated:Fire();drain()
  child=source._popout;view=child and child.Selected
 else child,view=source:PopOut();drain() end
 assert(child and view and child~=win and child.Root and view.Window==child and view.Content~=source.Content and child.Selected==view and view.Title==source.Title,"detached section not independent: "..source.Title)
 if child._visibilityMotion then child:_settleVisibilityMotion();drain() end
 assert(win.Selected==originalSelection,"opening detached view altered source selection")
 local sameWindow,sameView=win:PopOutTab(source.Title);drain()
 assert(sameWindow==child and sameView==view and #ui._windows==originalCount+1,"duplicate popout created")
 if i==1 then
  assert(view.RevenueChart~=source.RevenueChart and view.AccountsTable~=source.AccountsTable,"detached dashboard shared source widgets")
  local oldMode=source.RevenueMode:GetValue();view:SelectRevenueMode(oldMode=="Area" and "Bar" or "Area");drain();assert(source.RevenueMode:GetValue()==oldMode,"detached chart mode changed source")
 elseif i==2 then
  assert(view.PreviewControls.Visibility~=source.PreviewControls.Visibility and view.PreviewKeybind:GetValue()==nil,"detached Controls duplicated or shared keybind")
  assert(view.Window:GetProfileRole()=="Workspace member","detached profile role missing")
  local detachedPage=view.Content;local originalTarget=view.PaletteCard.AbsolutePosition
  view.PaletteCard.AbsolutePosition=Vector2.new(0,300);detachedPage.AbsolutePosition=Vector2.new(0,20);detachedPage.CanvasPosition=Vector2.new(0,0)
  activateProfileAction(child,"appearance")
  assert(child.Selected==view and detachedPage.CanvasPosition.Y==268 and win.Selected==originalSelection,"detached profile action navigated original")
  view.PaletteCard.AbsolutePosition=originalTarget

  local sourceVisibility=source.PreviewControls.Visibility:GetValue();view.PreviewControls.Visibility:SetValue(not sourceVisibility)
  assert(source.PreviewControls.Visibility:GetValue()==sourceVisibility and view.LinkedPreview.Root.Visible~=source.LinkedPreview.Root.Visible,"detached local toggle changed original preview")
  local sourceImage=win._restoreImage;assert(view:ApplyLauncherImage("12345678") and win._restoreImage==sourceImage and child._restoreImage=="rbxassetid://12345678","detached icon changed original window")
  assert(view.PaletteEditor.SelectRole("Background"));view.PaletteEditor.Color:SetValue("#1C314A");view.PaletteEditor.Apply.Root.Activated:Fire();drain()
  assert(child.Root.BackgroundColor3:ToHex()=="1C314A" and win.Root.BackgroundColor3:ToHex()=="1C314A","shared palette did not update both windows in place")
  view.PaletteEditor.Reset.Root.Activated:Fire();drain()
 elseif i==3 then
  assert(view.MultiSelect~=source.MultiSelect and view.ModalProjectName==nil,"detached menus shared source local state")
  local count=#source.MultiSelect:GetValue();view.MultiSelect:ToggleValue("design")
  assert(#source.MultiSelect:GetValue()==count,"detached multiselect changed source")
 elseif i==4 then
  assert(view.ChartPreview~=source.ChartPreview,"detached gallery shared chart handle")
  local oldType=source.ChartSelector:GetValue();assert(view:SelectChart(oldType=="AreaChart" and "BarChart" or "AreaChart"));assert(source.ChartSelector:GetValue()==oldType,"detached chart selector changed source")
 elseif i==5 then
  assert(view.Workflow~=source.Workflow and view.Board~=source.Board,"detached workflow shared local model")
  local count=#source.Board:GetItems();assert(view.Board:Add({Id="popout-qa",Title="Detached note",Column="To do"}));assert(#source.Board:GetItems()==count,"detached task changed source")
 elseif i==6 then
  assert(view.ComponentPreview~=source.ComponentPreview,"detached gallery shared current example")
  local prior=source.ComponentPreview;view:SelectComponent("RadioGroup");assert(source.ComponentPreview==prior,"detached gallery selected original component")
 end
 child:Destroy();drain()
 assert(not child.Root and #ui._windows==originalCount and win.Root and win.Selected==originalSelection,"detached cleanup affected original")
end
print("V14 per-tab popouts PASS: six independent real builders, duplicate prevention, scoped charts/controls/icons/menus/workflow/gallery, deliberate shared palette and independent disposal")
for _,name in ipairs(ui:GetComponents()) do local ok,result=pcall(function() local h=ui:Create(name,container,componentOptions(name));drain();h:Destroy();drain() end);if not ok then table.insert(failures,name..": "..tostring(result)) end end
assert(#failures==0,table.concat(failures,"\\n"));print("All component gallery examples mounted and destroyed");ui:Destroy();drain();assert(#host:GetDescendants()==0);print("Demo PASS: all six showcase tabs constructed and cleaned up")'''
# Scope the deferred native completion mock to window-visibility slides.
# Other controls keep their established immediate mock Tween implementation.
motion_mock = """
local baseGetService=game.GetService
local demoUIS=baseGetService(game,"UserInputService")
demoUIS.WindowFocusReleased=signal();demoUIS.TextBoxFocused=signal()
function demoUIS:GetFocusedTextBox() return self.MockFocusedTextBox end
function demoUIS:IsKeyDown() return false end
function methods:CaptureFocus() self._focused=true end
function methods:IsFocused() return self._focused==true end
function methods:ReleaseFocus() self._focused=false end
function game:GetService(n)
 if n=="UserInputService" then return demoUIS end
 local service=baseGetService(self,n)
 if n=="RunService" then service.IsStudio=function() return true end end
 if n=="GuiService" then
  service.GetInsetArea=function(_,mode)
   if mode==Enum.ScreenInsets.None then return {Min=Vector2.new(0,0),Max=Vector2.new(840,540)} end
   return {Min=Vector2.new(28,52),Max=Vector2.new(820,516)}
  end
 end
 if n=="TweenService" then
  local make=service.Create
  function service:Create(obj,info,props)
   local tween=make(self,obj,info,props)
   if obj:GetAttribute("EtherealVisibilityLocked") then
    local done=signal()
    function done:Once(fn)
     local connection;connection=self:Connect(function(...) connection:Disconnect();fn(...) end);return connection
    end
    tween.Completed=done
   end
   return tween
  end
 end
 return service
end
"""
with tempfile.TemporaryDirectory() as d:
 f=pathlib.Path(d)/'run.luau';f.write_text((base/'engine_mock.luau').read_text()+motion_mock+'\nlocal nativeTypeof=typeof; local function typeof(v) if type(v)=="table" and v.ClassName and v.IsA then return "Instance" end return nativeTypeof(v) end\nlocal UI=(function()\n'+(project/'EtherealUI.luau').read_text()+'\nend)()\nlocal host=Instance.new("Folder")\n'+demo+ext)
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

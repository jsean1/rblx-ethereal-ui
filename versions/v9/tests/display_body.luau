local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true})
local page=ui:CreateWindow({Title="Display tests"}):AddTab("Display").Content
local segmented=ui:Tabs(page,{Items={{Label="A"},{Label="B"}},Variant="segmented"})
local activeStroke=segmented.Buttons[1]:FindFirstChildOfClass("UIStroke")
local idleStroke=segmented.Buttons[2]:FindFirstChildOfClass("UIStroke")
assert(activeStroke.Transparency==.55 and idleStroke.Transparency==1)
segmented.Buttons[2].SelectionGained:Fire()
assert(idleStroke.Transparency==0 and idleStroke.Color==ui.tokens.Primary)
segmented.Buttons[2].SelectionLost:Fire()
assert(idleStroke.Transparency==1)
local built=0
local tabs=ui:Tabs(page,{Variant="underline",Items={{Label="First",Content=function() built+=1 end},{Label="Second",Content=function() built+=1 end},{Label="Disabled",Disabled=true}}})
assert(built==1 and tabs:GetPage()==1)
tabs:Next();assert(built==2 and tabs:GetPage()==2)
tabs:Next();assert(tabs:GetPage()==2)
tabs:Previous();tabs:Next();assert(built==2)
-- Explicit mock geometry: verifies navigation calculates horizontal scroll
-- from viewport/child bounds, not actual Roblox layout or pointer input.
tabs.Navigation.AbsoluteSize=Vector2.new(120,40);tabs.Navigation.AbsolutePosition=Vector2.new(20,0);tabs.Navigation.CanvasPosition=Vector2.new(0,0)
tabs.Buttons[2].AbsolutePosition=Vector2.new(180,0);tabs.Buttons[2].AbsoluteSize=Vector2.new(90,32)
tabs:Select(2);assert(tabs.Navigation.CanvasPosition.X==130)
local chip=ui:Chip(page,{Label="Test",Active=true})
assert(chip:GetActive());chip:SetActive(false);assert(not chip:GetActive());chip:SetText("New");assert(chip.Label.Text=="New")
local badge=ui:Badge(page,{Label="OK",Variant="emerald",Dot=true})
assert(badge.Label.TextColor3==ui.tokens.Success);badge:SetVariant("rose");assert(badge.Label.TextColor3==ui.tokens.Danger)
local avatar=ui:Avatar(page,{Size="xs",Status="away",Initials="A"});avatar:SetStatus("online")
local group=ui:Avatar(page,{Max=2,Items={{Name="One",Size=20},{Name="Two",Size=48},{Name="Three"}}})
assert(group.Root.Size.Y.Offset==50 and group.Track.CanvasSize.X.Offset>=84 and group.Track.ClipsDescendants)
local toggles,removals=0,0
local liveChip=ui:Chip(page,{Label="Filter",OnChange=function() toggles+=1 end,OnRemove=function() removals+=1 end})
liveChip.Trigger.Activated:Fire();assert(liveChip:GetActive() and toggles==1)
liveChip.RemoveButton.Activated:Fire();assert(not liveChip.Root.Visible and removals==1)
local localChip=ui:Chip(page,{Label="Local only"});localChip.Trigger.Activated:Fire();assert(localChip:GetActive())
local disabledChip=ui:Chip(page,{Label="Disabled",Disabled=true});assert(disabledChip.Trigger==nil)
local crumbChanged=0
local breadcrumbs=ui:Breadcrumb(page,{Items={"Home",{Label="Blocked",Disabled=true},"Settings"},OnChange=function(i) crumbChanged=i end})
assert(breadcrumbs:GetIndex()==3);breadcrumbs.Buttons[1].Activated:Fire();assert(breadcrumbs:GetIndex()==1 and crumbChanged==1)
breadcrumbs.Buttons[2].Activated:Fire();assert(breadcrumbs:GetIndex()==1 and not breadcrumbs.Buttons[2].Active)
local step=ui:Stepper(page,{Items={{Label="First"},{Label="Second"},{Label="Third"}},Linear=true})
step:SetPage(3);assert(step:GetPage()==1);step:Next();step:SetPage(3);assert(step:GetPage()==3)
local count=0
local collapsed=ui:Collapsible(page,{Title="Reveal",Content=function() count+=1 end})
assert(count==0 and not collapsed:IsOpen());collapsed:SetOpen(true);collapsed:SetOpen(false);collapsed:SetOpen(true);assert(count==1 and collapsed:IsOpen())
local carousel=ui:Carousel(page,{Items={{Label="A",Content="One"},{Label="B",Content="Two"}},Loop=true})
carousel:Previous();assert(carousel:GetPage()==2);carousel:Next();assert(carousel:GetPage()==1)
local saved=0
local card=ui:Card(page,{Title="Example",Eyebrow="Summary",Footer="Foot",Action="Save",OnAction=function() saved+=1 end})
local wideAction=ui:Card(page,{Title="Long label",Action=string.rep("Long action ",10)})
for _,width in ipairs({160,320,480,960,1440,2400}) do
 wideAction.Footer.AbsoluteSize=Vector2.new(width,32);wideAction.Footer:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 local action=wideAction.Footer:FindFirstChild("FooterAction")
 assert(action.Size.X.Offset<=width and action.TextTruncate==Enum.TextTruncate.AtEnd)
end
local slides={};for i=1,20 do slides[i]={Label=tostring(i),Content="Slide "..i} end
local longCarousel=ui:Carousel(page,{Items=slides});assert(longCarousel.Root:FindFirstChild("IndicatorTrack",true).CanvasSize.X.Offset==314)
assert(card.Header and card.Body and card.Footer and card.Footer:FindFirstChild("FooterAction"))
local footerButton=card.Footer:FindFirstChild("FooterAction")
local footerStroke=footerButton:FindFirstChildOfClass("UIStroke")
assert(footerStroke.Transparency==1);footerButton.SelectionGained:Fire();assert(footerStroke.Transparency==0 and footerStroke.Color==ui.tokens.Primary)
footerButton.SelectionLost:Fire();assert(footerStroke.Transparency==1)
footerButton.Activated:Fire();assert(saved==1)
local compactPagination=ui:Pagination(page,{Pages=5})
local arrowCount=0
for _,v in ipairs(compactPagination.Navigation:GetChildren()) do
 if v.ClassName=="TextButton" then assert(v.Size.X.Offset==32 and v.Size.Y.Offset==32);arrowCount+=1 end
end
assert(arrowCount==2)

assert(card.Root:FindFirstChildOfClass("UICorner").CornerRadius.Offset==14)
local pad=card.Root:FindFirstChildOfClass("UIPadding")
assert(pad.PaddingLeft.Offset==20 and card.Title.TextSize==14 and card.Title.Size.Y.Offset==20)
card.Root.AbsoluteSize=Vector2.new(300,200);card.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(pad.PaddingLeft.Offset==14 and pad.PaddingRight.Offset==14 and pad.PaddingBottom.Offset==14)
card.Root.AbsoluteSize=Vector2.new(480,200);card.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire();assert(pad.PaddingTop.Offset==20)
local explicit=ui:Card(page,{Title="Compact",Padding=10});local override=explicit.Root:FindFirstChildOfClass("UIPadding")
explicit.Root.AbsoluteSize=Vector2.new(900,200);explicit.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire();assert(override.PaddingLeft.Offset==10)
assert(card.Header.BackgroundTransparency==1 and card.Body.BackgroundTransparency==1 and card.Footer.BackgroundTransparency==1)
local disabledSection=ui:Collapsible(page,{Disabled=true,Title="Disabled"});disabledSection.Trigger.Activated:Fire();assert(not disabledSection:IsOpen() and disabledSection.Trigger.Active==false)
local tableSorts=0
local tbl=ui:Table(page,{Columns={{Key="Name",Label="Name",Weight=2},{Key="Score",Label="Score",Align="right",Format=function(v) return tostring(v).." pts" end}},Rows={{Name="B",Score=10},{Name="A",Score=2},{Name="C",Score=2},{Name="Other",Score="N/A"}},Sortable=true,Caption="Sample",ShowCount=true,MaxHeight=80,OnSort=function() tableSorts+=1 end})
assert(tbl.VisibleCount==4 and tbl.Caption.Text=="Sample  •  4 / 4 rows")
assert(tbl.Root:FindFirstChildOfClass("UICorner").CornerRadius.Offset==14)
assert(tbl.Root:FindFirstChildOfClass("UIPadding").PaddingTop.Offset==12)
assert(tbl.Header:FindFirstChildOfClass("UICorner").CornerRadius.Offset==8 and tbl.Header.BackgroundTransparency==1)
assert(tbl.Body:FindFirstChild("Row").BackgroundTransparency==1)
tbl:SortBy(2,true);assert(tbl:GetRows()[1].Name=="A" and tbl:GetRows()[2].Name=="C");assert(tableSorts==1)
tbl:SortBy(2,false);assert(tbl:GetRows()[1].Name=="Other" and tbl:GetRows()[2].Score==10)
tbl:SetQuery("2 pts");assert(tbl.VisibleCount==2 and tbl:GetQuery()=="2 pts");tbl:SetRows({{Name="New",Score=2}});assert(tbl.VisibleCount==1 and tableSorts==2)
tbl:SetQuery("unmatched");assert(tbl.VisibleCount==0)
local createdBefore=ui:GetMetrics().CreatedInstances;tbl:SetQuery("UNMATCHED");assert(ui:GetMetrics().CreatedInstances==createdBefore,"identical normalized query recreated rows")
local dynamic=ui:Table(page,{Rows={{1}}});dynamic:SetRows({{1,2,3}})
local readonly=0
for _,child in ipairs(dynamic.Header:GetChildren()) do
 if child:IsA("TextLabel") then assert(not child:FindFirstChildOfClass("UIStroke"));readonly+=1 end
 assert(not child:IsA("TextButton"),"read-only header unexpectedly interactive")
end
assert(readonly==3)
dynamic:SortBy(1,true);assert(dynamic:GetRows()[1][1]==1)
local timeline=ui:Timeline(page,{Items={{Title="A",Time="5m ago",Variant="success"},{Title="B"}}})
assert(#timeline.Events==2 and timeline.Events[1]:FindFirstChild("Connector").Visible and not timeline.Events[2]:FindFirstChild("Connector").Visible)
ui:DescriptionList(page,{Inline=true,Divided=true,Items={{Term="Boolean",Value=false},{Term="Number",Value=0}}})
local tooltip=ui:Tooltip(page,{Text="Hint",Side="right"});tooltip:SetOpen(true);assert(tooltip:IsOpen());tooltip:SetText("Revised");assert(tooltip.Text.Text=="Revised")
page.Visible=false;page:GetPropertyChangedSignal("Visible"):Fire();assert(not tooltip:IsOpen())
tooltip:SetOpen(true);assert(not tooltip:IsOpen());page.Visible=true;tooltip:SetOpen(true);assert(tooltip:IsOpen());tooltip:Destroy();drain()
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("Display PASS: lazy tabs, disabled selection, badges, chips, avatar groups, collapse cache, carousel looping, table formatting, stable sorting, filtering, timeline, hidden-tab tooltip teardown, actual activation callbacks, rounded card/table surfaces, adaptive card insets, bounded actions and scrollable indicators/avatar groups, tab reveal, disabled controls")

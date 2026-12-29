-- Run after engine_mock.luau and assembled UI (same convention as lifecycle test).
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,Theme="Dark"})
local p=ui.canvas
local selected,opened=nil,0
local menu=ui:Combobox(p,{Options={{Label="Launch",Value="launch",Group="Actions",Keywords={"deploy"}},{Label="Stop",Value="stop",Disabled=true}},OnSelect=function(v) selected=v end,OnOpenChanged=function(v) opened=opened+(v and 1 or -1) end})
menu:Open();assert(menu:IsOpen() and opened==1)
local layer=ui.overlay:FindFirstChild("PopupLayer")
local card=layer:FindFirstChild("Content")
local query=card:FindFirstChildOfClass("TextBox")
query.Text="deploy";query:GetPropertyChangedSignal("Text"):Fire()
local scroll=card:FindFirstChildOfClass("ScrollingFrame")
local item=scroll:FindFirstChildOfClass("TextButton")
assert(item~=nil);item.Activated:Fire()
assert(selected=="launch" and menu:GetValue()=="launch" and not menu:IsOpen() and opened==0)
local cal=ui:Calendar(p,{Value="2028-02-29"})
assert(cal:GetValue()=="2028-02-29");cal:SetValue("2000-02-29")
assert(not pcall(function() cal:SetValue("1900-02-29") end))
cal:MoveMonth(1);assert(cal:GetValue()=="2000-02-29")
local picker=ui:DatePicker(p,{Value="2028-01-31"})
picker:SetValue(nil);assert(picker:GetValue()==nil)
local range=ui:DateRangePicker(p,{Value={Start="2028-03-01",End="2028-02-28"}})
assert(range:GetValue().Start=="2028-02-28")
local confirm=0
local dialog=ui:AlertDialog(p,{OnConfirm=function() confirm=confirm+1 end})
menu:Open();dialog:Open();assert(not menu:IsOpen() and dialog:IsOpen())
card=ui.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
for _,v in ipairs(card:GetChildren()) do if v.ClassName=="TextButton" and v.Text=="Confirm" then v.Activated:Fire() end end
assert(confirm==1 and not dialog:IsOpen())
local upload=ui:FileUpload(p,{});upload:SetFile({Name="asset",Size=100});local meta=upload:GetFile();meta.Name="changed";assert(upload:GetFile().Name=="asset")
upload:SetProgress(4);assert(upload:GetProgress()==1)
upload:SetFile(nil);assert(upload:GetFile()==nil)
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("Overlay interaction PASS: query keyword match, activation, exclusive portal, confirm, invalid leap day, reversed range, clear date, upload metadata isolation, teardown.")

local host2=Instance.new("Folder")
local ui2=UI.new({Parent=host2,Theme="Dark"})
ui2.overlay.AbsolutePosition=Vector2.new(10,20)
ui2.overlay.AbsoluteSize=Vector2.new(600,400)
local clicked=0
local menu2=ui2:Dropdown(ui2.canvas,{Width=180,Height=120,TriggerWidth=180,Options={"One",{Separator=true},{Label="Two",Value="two",Destructive=true}, {Label="Three",Value="three"}},OnSelect=function() clicked+=1 end})
assert(menu2.Root.Size.X.Offset==180)
menu2.Trigger.AbsolutePosition=Vector2.new(110,100)
menu2.Trigger.AbsoluteSize=Vector2.new(120,30)
menu2:Open()
local card2=ui2.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
assert(card2.Position.X.Offset==100 and card2.Position.Y.Offset==114, "anchor position incorrect")
local scroll2=card2:FindFirstChildOfClass("ScrollingFrame")
assert(scroll2:FindFirstChildOfClass("Frame")~=nil,"separator absent")
menu2.Trigger.AbsolutePosition=Vector2.new(550,370)
menu2.Trigger:GetPropertyChangedSignal("AbsolutePosition"):Fire()
assert(card2.Position.X.Offset==414 and card2.Position.Y.Offset==226, "drag clamp incorrect")
ui2.overlay.AbsoluteSize=Vector2.new(500,300)
ui2.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(card2.Position.X.Offset==314 and card2.Position.Y.Offset<=174,"viewport reflow incorrect")
local row=scroll2:FindFirstChildOfClass("TextButton")
row.Activated:Fire();row.Activated:Fire()
assert(clicked==1 and not menu2:IsOpen(),"stale callback duplicate action")
local adaptive=ui2:Dropdown(ui2.canvas,{Options={"One"}})
adaptive.Trigger.AbsolutePosition=Vector2.new(10,20);adaptive.Trigger.AbsoluteSize=Vector2.new(100,36)
adaptive:Open();local cardA=ui2.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local oldHeight=cardA.Size.Y.Offset
adaptive:SetOptions({"One","Two","Three","Four"})
local cardB=ui2.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
assert(cardB.Size.Y.Offset>oldHeight)
adaptive:Close()
local hover=ui2:HoverCard(ui2.canvas,{Title="Hover test"})
hover.Trigger.MouseEnter:Fire()
assert(not hover:IsOpen())
runTimers();assert(hover:IsOpen())
local hoverLayer=ui2.overlay:FindFirstChild("PopupLayer")
assert(hoverLayer:FindFirstChildOfClass("TextButton")==nil and hoverLayer.ZIndex>110)
hover.Trigger.MouseLeave:Fire();assert(hover:IsOpen())
runTimers();assert(not hover:IsOpen())
local strict=ui2:AlertDialog(ui2.canvas,{DismissOnOutside=false,DismissOnEscape=false})
strict:Open();local strictLayer=ui2.overlay:FindFirstChild("PopupLayer")
strictLayer:FindFirstChildOfClass("TextButton").Activated:Fire()
game:GetService("UserInputService").InputBegan:Fire({KeyCode=Enum.KeyCode.Escape})
assert(strict:IsOpen())
strict:Close()
local choice
local keys=ui2:CommandPalette(ui2.canvas,{Options={{Label="Disabled",Disabled=true},"Alpha","Beta"},OnSelect=function(v)choice=v end})
keys:Open()
local search=ui2.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content"):FindFirstChildOfClass("TextBox")
assert(search:IsFocused())
local input=game:GetService("UserInputService").InputBegan
input:Fire({KeyCode=Enum.KeyCode.Down}); input:Fire({KeyCode=Enum.KeyCode.Down})
search.FocusLost:Fire(true)
assert(choice=="Beta" and not keys:IsOpen(),"keyboard should skip disabled and choose second enabled")
ui2:Destroy();drain();assert(#host2:GetDescendants()==0)
print("Overlay extended PASS: drag clamp and resize, stale activation, separators, compact trigger, adaptive rows, delayed nonintercepting hover, dismiss flags, cleanup.")
-- V7 in-place refresh and visibility lifecycle. Test-local signals/geometry.
local host3=Instance.new("Folder")
local u=UI.new({Parent=host3,ReducedMotion=true})
local container=u:frame(u.canvas)
local applied,changes=0,0
local cb=u:Combobox(container,{Options={{Label="Alpha",Value="a",Keywords={"TEST"}},{Label="Beta",Value="b"}},OnSelect=function() applied+=1 end,OnOpenChanged=function() changes+=1 end})
cb:Open()
local l=u.overlay:FindFirstChild("PopupLayer")
local c=l:FindFirstChild("Content")
local q=c:FindFirstChildOfClass("TextBox")
q.Text="test";q:GetPropertyChangedSignal("Text"):Fire()
local sc=c:FindFirstChildOfClass("ScrollingFrame")
local old=sc:FindFirstChildOfClass("TextButton")
local before=u:GetMetrics().CreatedInstances
q.Text="TEST";q:GetPropertyChangedSignal("Text"):Fire()
assert(u:GetMetrics().CreatedInstances==before,"equivalent query must allocate zero nodes")
cb:SetOptions({{Label="Gamma",Value="g",Keywords={"test"}}})
assert(cb:IsOpen() and u.overlay:FindFirstChild("PopupLayer")==l and q.Text=="TEST" and changes==1,"refresh must retain portal, query and opening event")
old.Activated:Fire()
assert(applied==0,"stale row cannot select after in-place refresh")
local row=sc:FindFirstChildOfClass("TextButton")
assert(row and row~=old)
row.Activated:Fire();assert(applied==1 and cb:GetValue()=="g" and changes==2)
cb:Open();container.Visible=false;container:GetPropertyChangedSignal("Visible"):Fire()
assert(not cb:IsOpen(),"hidden ancestor must close")
cb:Open();assert(not cb:IsOpen(),"hidden trigger cannot open")
container.Visible=true
cb:Open();local external=u.overlay:FindFirstChild("PopupLayer");external:Destroy();drain()
assert(not cb:IsOpen(),"external destruction leaves stale portal")
cb:Open();assert(cb:IsOpen(),"can reopen after external destruction")
cb:Close();u:Destroy();drain();assert(#host3:GetDescendants()==0)
print("V7 overlay PASS: equivalent query zero allocation, in-place refresh retained focus/query, stale row rejected, hidden-owner dismissal, external-destroy/reopen.")
-- V8 InfoTip: transient delayed reveal, pin, focus, outside and lifecycle.
local host8=Instance.new("Folder")
local u8=UI.new({Parent=host8,ReducedMotion=true})
local target8=u8:frame(u8.canvas)
u8.overlay.AbsoluteSize=Vector2.new(700,500)
local callbacks8=0
local tip8=u8:InfoTip(target8,{Title="Information",Description="A concise help message",OnOpenChanged=function() callbacks8+=1 end})
assert(tip8.Root.Size.X.Offset==24 and tip8.Root.Size.Y.Offset==24)
assert(tip8.Trigger.Selectable and tip8.Trigger:FindFirstChild("InfoIconRing"))
tip8.Trigger.AbsolutePosition=Vector2.new(100,100);tip8.Trigger.AbsoluteSize=Vector2.new(24,24)
tip8.Trigger.MouseEnter:Fire()
assert(not tip8:IsOpen(),"InfoTip hover should be delayed")
runTimers();assert(tip8:IsOpen() and not tip8:IsPinned(),"hover is transient")
local firstLayer=u8.overlay:FindFirstChild("PopupLayer")
assert(firstLayer and not firstLayer:FindFirstChildOfClass("TextButton"),"pass-through help has no fullscreen click blocker")
tip8.Trigger.Activated:Fire();assert(tip8:IsPinned() and u8.overlay:FindFirstChild("PopupLayer")==firstLayer and callbacks8==1,"pin must retain same layer")
tip8.Trigger.MouseLeave:Fire();runTimers();assert(tip8:IsOpen() and tip8:IsPinned())
tip8.Trigger.Activated:Fire();assert(not tip8:IsOpen() and callbacks8==2)
tip8.Trigger.SelectionGained:Fire();runTimers();assert(tip8:IsOpen() and not tip8:IsPinned(),"focus reveal")
game:GetService("UserInputService").InputBegan:Fire({KeyCode=Enum.KeyCode.Return})
assert(tip8:IsPinned(),"keyboard focused trigger pins")
tip8.Trigger.SelectionLost:Fire();runTimers();assert(tip8:IsPinned(),"pin remains when focus leaves")
game:GetService("UserInputService").InputBegan:Fire({KeyCode=Enum.KeyCode.Escape})
assert(not tip8:IsOpen(),"escape dismisses pinned")
tip8:Open();assert(tip8:IsPinned())
tip8._portalCard.AbsolutePosition=Vector2.new(90,135);tip8._portalCard.AbsoluteSize=Vector2.new(260,104)
game:GetService("UserInputService").InputBegan:Fire({UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(450,350)})
assert(not tip8:IsOpen(),"outside touch dismiss")
tip8:SetPinned(true);assert(tip8:IsPinned())
target8.Visible=false;target8:GetPropertyChangedSignal("Visible"):Fire()
assert(not tip8:IsPinned() and not tip8:IsOpen(),"hidden ancestors dismiss pinned help")
target8.Visible=true
tip8:SetPinned(true)
local other8=u8:Modal(target8,{Title="Other"})
if other8 and other8.Open then other8:Open();assert(not tip8:IsOpen());other8:Close() end
tip8:Destroy();u8:Destroy();drain();assert(#host8:GetDescendants()==0)
print("V8 InfoTip PASS: delayed transient hover/focus, same-layer click pin, keyboard pin, Escape/outside touch, visibility/portal exclusivity and complete cleanup.")
-- V8 ordered-result equivalence: not only query casing, but longer prefixes
-- with the same matches retain row IDs, selection and scroll.
local hostPerf=Instance.new("Folder")
local up=UI.new({Parent=hostPerf,ReducedMotion=true})
local selectedPerf
local pal=up:CommandPalette(up.canvas,{Options={"Project alpha","Project beta","Archive"},OnSelect=function(v) selectedPerf=v end})
pal:Open()
local panel=up.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local qb=panel:FindFirstChildOfClass("TextBox")
local rs=panel:FindFirstChildOfClass("ScrollingFrame")
qb.Text="pr";qb:GetPropertyChangedSignal("Text"):Fire();drain()
local keep=rs:FindFirstChildOfClass("TextButton")
local allocated=up:GetMetrics().CreatedInstances
local events=game:GetService("UserInputService").InputBegan
events:Fire({KeyCode=Enum.KeyCode.Down});events:Fire({KeyCode=Enum.KeyCode.Down})
rs.CanvasPosition=Vector2.new(0,12)
qb.Text="proje";qb:GetPropertyChangedSignal("Text"):Fire();drain()
assert(rs:FindFirstChildOfClass("TextButton")==keep and up:GetMetrics().CreatedInstances==allocated,"same ordered matches must retain native rows and allocate zero")
assert(rs.CanvasPosition.Y==12,"same matches must preserve scroll")
qb.FocusLost:Fire(true)
assert(selectedPerf=="Project beta","same matches must preserve keyboard selection")
up:Destroy();drain();assert(#hostPerf:GetDescendants()==0)
print("V8 search allocation PASS: longer equivalent prefix retains row identity, scroll and selected result.")

-- V10 major overlay actions use the shared press state. Compare the exact
-- same widget tree with and without opt-in; count scoped idle connections,
-- not native engine signal dispatch time or transient gesture listeners.
local function overlayPressFixture(enabled)
 local host=Instance.new("Folder");local u=UI.new({Parent=host,ReducedMotion=true})
 if not enabled then u.PressFeedback=function(_,button)return button end end
 local chosen,confirmed,requested,dateChanged=0,0,0,0
 local choices80={};for i=1,80 do choices80[i]="Result "..i end
 local select=u:Dropdown(u.canvas,{Options=choices80,OnSelect=function() chosen+=1 end})
 local dlg=u:AlertDialog(u.canvas,{OnConfirm=function() confirmed+=1 end})
 local picker=u:DatePicker(u.canvas,{OnChanged=function() dateChanged+=1 end})
 local range=u:DateRangePicker(u.canvas,{})
 local cal=u:Calendar(u.canvas,{OnChanged=function() dateChanged+=1 end})
 local upload=u:FileUpload(u.canvas,{OnRequest=function() requested+=1 end})
 local toast=u:Toast(u.canvas,{Duration=0})
 drain()
 return {UI=u,Host=host,Select=select,Dialog=dlg,Picker=picker,Range=range,Calendar=cal,Upload=upload,Toast=toast,Counts=function() return chosen,confirmed,requested,dateChanged end}
end
local baseline10=overlayPressFixture(false);local press10=overlayPressFixture(true)
local function compare10(delta,phase)
 drain();local a,b=baseline10.UI:GetMetrics(),press10.UI:GetMetrics()
 assert(a.CreatedInstances==b.CreatedInstances and a.LiveInstances==b.LiveInstances,"press creates unexpected instances "..phase)
 assert(b.Connections-a.Connections==delta,"connection delta "..phase..": "..tostring(b.Connections-a.Connections).." vs "..delta)
 return a.Connections,b.Connections
end
local baseN,pressN=compare10(11,"idle")
baseline10.Select:Open();press10.Select:Open()
local baseMenu,pressMenu=compare10(11,"80 options")
local card10=press10.UI.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");local row10=card10:FindFirstChildOfClass("ScrollingFrame"):FindFirstChildOfClass("TextButton")
assert(not press10.UI._hoverStates[row10] or not press10.UI._hoverStates[row10].pressFeedback,"search result row added press")
baseline10.Select:Close();press10.Select:Close();compare10(11,"menu close")
baseline10.Dialog:Open();press10.Dialog:Open();local baseDialog,pressDialog=compare10(14,"dialog")
baseline10.Dialog:Close();press10.Dialog:Close();compare10(11,"dialog close")
baseline10.Picker:Open();press10.Picker:Open();local basePicker,pressPicker=compare10(19,"date picker")
baseline10.Picker:Close();press10.Picker:Close();compare10(11,"picker close")
baseline10.Range:Open();press10.Range:Open();compare10(16,"range")
baseline10.Range:Close();press10.Range:Close();compare10(11,"range close")
baseline10.Toast:Show();press10.Toast:Show();compare10(12,"toast")
baseline10.Toast:Close();press10.Toast:Close();compare10(11,"toast close")
local u=press10.UI;local service=game:GetService("UserInputService");local gesture={UserInputType=Enum.UserInputType.MouseButton1}
local trigger10=press10.Select.Trigger;trigger10.MouseEnter:Fire()
local hover10=trigger10.BackgroundColor3;trigger10.InputBegan:Fire(gesture)
assert(u._activePress and not press10.Select:IsOpen(),"press itself must not activate")
assert(trigger10.BackgroundColor3.R~=hover10.R or trigger10.BackgroundColor3.G~=hover10.G or trigger10.BackgroundColor3.B~=hover10.B,"pressed color unchanged")
service.InputEnded:Fire(gesture);assert(not u._activePress)
trigger10.MouseLeave:Fire();trigger10.Activated:Fire();assert(press10.Select:IsOpen());press10.Select:Close()
trigger10.InputBegan:Fire(gesture);assert(u._activePress);trigger10.Active=false;trigger10:GetPropertyChangedSignal("Active"):Fire();assert(not u._activePress);trigger10.Activated:Fire();assert(not press10.Select:IsOpen());trigger10.Active=true;trigger10:GetPropertyChangedSignal("Active"):Fire()
press10.Dialog:Open();card10=u.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local confirm10;for _,v in ipairs(card10:GetChildren()) do if v:IsA("TextButton") and v.Text=="Confirm" then confirm10=v end end
assert(confirm10 and u._hoverStates[confirm10].pressFeedback)
confirm10.InputBegan:Fire(gesture);assert(u._activePress);confirm10.Activated:Fire();assert(not u._activePress and not press10.Dialog:IsOpen())
confirm10.Activated:Fire();local _,conf=press10.Counts();assert(conf==1,"stale destroyed confirm activated twice")
press10.Upload.Trigger.InputBegan:Fire(gesture);service.InputEnded:Fire(gesture);press10.Upload.Trigger.Activated:Fire();local _,_,req=press10.Counts();assert(req==1)
local today10;for _,v in ipairs(press10.Calendar.Root:GetChildren()) do if v:IsA("TextButton") and v.Text=="Today" then today10=v end end
assert(today10 and u._hoverStates[today10].pressFeedback);today10.InputBegan:Fire(gesture);today10.Activated:Fire();assert(not u._activePress);today10.Activated:Fire();local _,_,_,dc=press10.Counts();assert(dc==1)
baseline10.UI:Destroy();press10.UI:Destroy();drain();assert(#baseline10.Host:GetDescendants()==0 and #press10.Host:GetDescendants()==0)
print(string.format("V10 overlay press same-workload: idle %d→%d (+11), 80 menu rows %d→%d (+11 unchanged), dialog %d→%d (+14), date picker %d→%d (+19); equal GUI instance counts; reduced-motion press/release, disable, confirm/upload/Today callbacks and stale destruction cleanup PASS",baseN,pressN,baseMenu,pressMenu,baseDialog,pressDialog,basePicker,pressPicker))

-- V10 named nested command search: metadata is grouped and searchable
-- without invoking/mounting target sections until explicit selection.
local hostSearch=Instance.new("Folder");local us=UI.new({Parent=hostSearch,ReducedMotion=true})
local controlsRating={Tab="Controls",Id="Rating"};local controlsSlider={Tab="Controls",Id="Slider"};local chartRevenue={Tab="Charts",Id="Revenue"};local selectedValue;local navigations=0
local quick=us:CommandPalette(us.canvas,{Shortcut=false,Options={
 {Label="Star rating",Value=controlsRating,Group="Controls",Path="Controls › Preferences › Star rating",Description="Choose a half-star value",Keywords={"review","rating"}},
 {Label="Revenue Growth",Value=chartRevenue,Group="Charts",Path={"Charts","Analytics","Revenue Growth"},Description="Inspect the plotted revenue curve"},
 {Label="Opacity slider",Value=controlsSlider,Group="Controls",Path={"Controls","Preferences","Opacity slider"},Description="Changes preview opacity"},
 {Label="Usage",Value="usage",Category="Workflows",Path={"Workflows","Token usage"}}
},OnSelect=function(value) selectedValue=value;navigations+=1 end})
quick:Open();drain()
local cardS=us.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local queryS=cardS:FindFirstChildOfClass("TextBox");local listS=cardS:FindFirstChildOfClass("ScrollingFrame")
local function childrenNamed(parent,name)
 local a={};for _,g in ipairs(parent:GetChildren()) do if g.Name==name then table.insert(a,g) end end;return a
end
local groupsS=childrenNamed(listS,"CommandGroup");local rowsS=childrenNamed(listS,"CommandResult")
assert(#groupsS==3 and groupsS[1].Text=="Controls" and groupsS[2].Text=="Charts" and groupsS[3].Text=="Workflows" and #rowsS==4)
assert(rowsS[1]:FindFirstChild("CommandLabel").Text=="Star rating" and rowsS[2]:FindFirstChild("CommandLabel").Text=="Opacity slider")
assert(rowsS[1]:FindFirstChild("CommandPath").Text=="Controls › Preferences › Star rating")
assert(rowsS[2]:FindFirstChild("CommandPath").Text=="Controls › Preferences › Opacity slider")
assert(rowsS[2]:FindFirstChild("CommandDescription").Text=="Changes preview opacity" and rowsS[2]:FindFirstChild("CommandNavigateArrow").Text=="›")
assert(navigations==0,"opening command palette invoked a target")
local function searchS(value) queryS.Text=value;queryS:GetPropertyChangedSignal("Text"):Fire();drain();return childrenNamed(listS,"CommandResult") end
local resultS=searchS("controls > half-star");assert(#resultS==1 and resultS[1]:FindFirstChild("CommandLabel").Text=="Star rating")
local identityS=resultS[1];listS.CanvasPosition=Vector2.new(0,17);local beforeS=us:GetMetrics().CreatedInstances
for i=1,100 do local same=searchS(i%2==0 and "rating controls" or "controls preferences rating");assert(same[1]==identityS and #same==1) end
assert(us:GetMetrics().CreatedInstances==beforeS and listS.CanvasPosition.Y==17 and navigations==0)
searchS("controls");local inputS=game:GetService("UserInputService").InputBegan
inputS:Fire({KeyCode=Enum.KeyCode.Down});inputS:Fire({KeyCode=Enum.KeyCode.Down})
local narrowS=searchS("slider controls");assert(#narrowS==1 and narrowS[1].BackgroundTransparency==0,"selected named function lost on narrowed result set")
queryS.FocusLost:Fire(true);assert(navigations==1 and selectedValue==controlsSlider and not quick:IsOpen())
quick:Open();drain();cardS=us.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");queryS=cardS:FindFirstChildOfClass("TextBox");listS=cardS:FindFirstChildOfClass("ScrollingFrame");resultS=searchS("analytics revenue");assert(#resultS==1 and resultS[1]:FindFirstChild("CommandPath").Text=="Charts › Analytics › Revenue Growth")
resultS[1].Activated:Fire();assert(navigations==2 and selectedValue==chartRevenue and not quick:IsOpen())
us:Destroy();drain();assert(#hostSearch:GetDescendants()==0)
print("PASS V10 grouped nested command metadata (noncontiguous groups, path string/array, descriptions, category, right chevron), 100 equivalent queries zero GUI allocations, scroll/selection retained, opaque value navigation only on activation")

local hostLate=Instance.new("Folder");local lateUI=UI.new({Parent=hostLate,ReducedMotion=true});local shared={};local navLate
local late=lateUI:CommandPalette(lateUI.canvas,{Options=shared,Shortcut=false,OnSelect=function(v)navLate=v end})
local opaque={Id="late"};table.insert(shared,{Label="Late registered setting",Group="Settings",Path="Settings › Layout",Value=opaque})
late:Open();drain();local popupLate=lateUI.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");local rowsLate=childrenNamed(popupLate:FindFirstChildOfClass("ScrollingFrame"),"CommandResult");assert(#rowsLate==1 and rowsLate[1]:FindFirstChild("CommandLabel").Text=="Late registered setting","shared closed-index mutation missing");rowsLate[1].Activated:Fire();assert(navLate==opaque);lateUI:Destroy();drain();assert(#hostLate:GetDescendants()==0)
print("PASS V10 late registration in shared option table indexes on palette open without mounting target")

-- Opt-in group expansion uses live native rows, not a popup remount.
local hostGroups=Instance.new("Folder");local ug=UI.new({Parent=hostGroups,ReducedMotion=true});local selectedGroupValue;local groupSelections=0
local gp=ug:CommandPalette(ug.canvas,{Shortcut=false,CollapsibleGroups=true,Options={
 {Label="Shared color rating",Value="rating",Group="Controls",Path="Controls › Rating"},
 {Label="Shared opacity slider",Value="slider",Group="Controls",Path="Controls › Slider"},
 {Label="Shared revenue curve",Value="revenue",Group="Charts",Path="Charts › Revenue"}
},OnSelect=function(v)selectedGroupValue=v;groupSelections+=1 end})
gp:Open();drain()
local gc=ug.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local gs=gc:FindFirstChildOfClass("ScrollingFrame");local gq=gc:FindFirstChildOfClass("TextBox")
local gh=childrenNamed(gs,"CommandGroup");local gr=childrenNamed(gs,"CommandResult")
assert(#gh==2 and gh[1].ClassName=="TextButton" and gh[1].Active and gh[1]:FindFirstChild("CommandGroupChevron").Text=="⌄")
local createdG=ug:GetMetrics().CreatedInstances
gh[1].Activated:Fire();drain();assert(gp:IsGroupCollapsed("Controls") and gh[1]:FindFirstChild("CommandGroupChevron").Text=="›")
assert(not gr[1].Visible and not gr[2].Visible and gr[3].Visible and groupSelections==0)
assert(ug:GetMetrics().CreatedInstances==createdG and childrenNamed(gs,"CommandResult")[1]==gr[1])
gr[1].Activated:Fire();assert(groupSelections==0 and gp:IsOpen(),"collapsed child activated")
gq.Text="shared";gq:GetPropertyChangedSignal("Text"):Fire();drain()
assert(gr[1].Visible and gr[2].Visible and gr[3].Visible and not gh[1].Active and gp:IsGroupCollapsed("Controls"))
assert(ug:GetMetrics().CreatedInstances==createdG and gh[1]:FindFirstChild("CommandGroupChevron").Text=="⌄")
gq.Text="";gq:GetPropertyChangedSignal("Text"):Fire();drain()
assert(not gr[1].Visible and not gr[2].Visible and gr[3].Visible and gh[1].Active)
for i=1,20 do gh[1].Activated:Fire();gh[1].Activated:Fire();drain() end
assert(gp:IsGroupCollapsed("Controls") and ug:GetMetrics().CreatedInstances==createdG)
game:GetService("UserInputService").InputBegan:Fire({KeyCode=Enum.KeyCode.Down})
gq.FocusLost:Fire(true);assert(groupSelections==1 and selectedGroupValue=="revenue" and not gp:IsOpen(),"keyboard did not skip collapsed group")
gp:Open();drain();gc=ug.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");gs=gc:FindFirstChildOfClass("ScrollingFrame");gr=childrenNamed(gs,"CommandResult")
assert(gp:IsGroupCollapsed("Controls") and not gr[1].Visible and gr[3].Visible)
assert(gp:SetGroupCollapsed("Controls",false) and gr[1].Visible and not gp:IsGroupCollapsed("Controls"))
assert(not gp:SetGroupCollapsed("missing",true));gp:Close()
local compactGp=ug:CommandPalette(ug.canvas,{Shortcut=false,CollapsibleGroups=true,DefaultGroupsCollapsed=true,Options={{Label="Setting",Group="Controls",Value="setting",Path={"Controls","Setting"}}}})
compactGp:Open();drain();gc=ug.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");gs=gc:FindFirstChildOfClass("ScrollingFrame")
assert(compactGp:IsGroupCollapsed("Controls") and not childrenNamed(gs,"CommandResult")[1].Visible)
ug:Destroy();drain();assert(#hostGroups:GetDescendants()==0)
print("PASS V10 collapsible command groups: actual heading toggle, 40 toggles and identical query reveal zero GUI allocations, hidden activation rejected, keyboard skip and reopen persistence")

-- Explicit screen-centered palette: nonzero safe-canvas origin, off-center
-- trigger, viewport reflow, responsive clamp, and stable rows on reflow.
local centerHost=Instance.new("Folder")
local centerUI=UI.new({Parent=centerHost,ReducedMotion=true})
centerUI.overlay.AbsolutePosition=Vector2.new(20,36)
centerUI.overlay.AbsoluteSize=Vector2.new(1240,744)
local more={}
local cent=centerUI:CommandPalette(centerUI.canvas,{Width=420,Height=365,Centered=true,CollapsibleGroups=true,Options=more,Shortcut=false})
table.insert(more,{Label="New command",Group="Late group",Value="new"})
assert(cent:SetGroupCollapsed("Late group",true),"late explicit group API")
cent.Trigger.AbsolutePosition=Vector2.new(1000,82);cent.Trigger.AbsoluteSize=Vector2.new(100,32)
cent:Open();drain()
local cp=centerUI.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local function centerRect(w,h,pw,ph)
    assert(cp.Size.X.Offset==pw and cp.Size.Y.Offset==ph,"centered size")
    assert(math.abs(cp.Position.X.Offset+pw/2-w/2)<=1 and math.abs(cp.Position.Y.Offset+ph/2-h/2)<=1,"not centered in safe canvas")
end
centerRect(1240,744,420,365)
local cb=childrenNamed(cp:FindFirstChildOfClass("ScrollingFrame"),"CommandResult")[1]
assert(not cb.Visible)
cent:SetGroupCollapsed("Late group",false)
assert(cb.Visible)
local ci=centerUI:GetMetrics().CreatedInstances
cent.Trigger.AbsolutePosition=Vector2.new(50,500);cent.Trigger:GetPropertyChangedSignal("AbsolutePosition"):Fire();centerRect(1240,744,420,365)
for _,size in ipairs({{2400,1200,420,365},{760,500,420,365},{300,220,288,208},{9,8,1,2}}) do
    centerUI.overlay.AbsoluteSize=Vector2.new(size[1],size[2])
    centerUI.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain()
    centerRect(size[1],size[2],size[3],size[4])
end
assert(centerUI:GetMetrics().CreatedInstances==ci and cb.Parent~=nil,"recenter reconstructed rows")
cent:Close();centerUI:Destroy();drain();assert(#centerHost:GetDescendants()==0)
print("PASS centered safe-canvas palette and late group API: independent of trigger, exact wide/compact/tiny reflow, zero GUI allocations on resize")

-- V11: window-centered modal retains exact center after open-window moving,
-- resizing and inset-origin changes; clamps only when center is infeasible.
local vh=Instance.new("Folder")
local vu=UI.new({Parent=vh,ReducedMotion=true})
vu.overlay.AbsolutePosition=Vector2.new(42,64);vu.overlay.AbsoluteSize=Vector2.new(1600,860)
local target=vu:frame(vu.canvas,{Name="MovableWindow"})
target.AbsolutePosition=Vector2.new(330,180);target.AbsoluteSize=Vector2.new(800,560)
local vp=vu:CommandPalette(target,{Centered=true,CenterWithin=target,Shortcut=false,Width=420,Height=365,Options={{Label="Test",Value="one"}}})
vp:Open();drain();local vcard=assert(vu.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content"))
local vrow=childrenNamed(vcard:FindFirstChildOfClass("ScrollingFrame"),"CommandResult")[1]
local function checkCenterTarget()
 local s,p=vu.overlay.AbsoluteSize,vu.overlay.AbsolutePosition
 local t,z=target.AbsolutePosition,target.AbsoluteSize
 local ix=math.min(6,math.max(0,math.floor((s.X-1)/2)));local iy=math.min(6,math.max(0,math.floor((s.Y-1)/2)))
 local w,h=math.max(1,math.min(420,s.X-2*ix)),math.max(1,math.min(365,s.Y-2*iy))
 local x=math.clamp(t.X+z.X/2-p.X-w/2,ix,math.max(ix,s.X-w-ix))
 local y=math.clamp(t.Y+z.Y/2-p.Y-h/2,iy,math.max(iy,s.Y-h-iy))
 assert(vcard.Size.X.Offset==w and vcard.Size.Y.Offset==h,"window centered popup dimensions")
 assert(math.abs(vcard.Position.X.Offset-x)<.01 and math.abs(vcard.Position.Y.Offset-y)<.01,"window centered popup position")
end
checkCenterTarget()
local vm=vu:GetMetrics()
for _,fixture in ipairs({
 {220,90,800,560,42,64,1600,860},{650,400,650,400,42,64,1600,860},
 {1500,800,80,60,42,64,1600,860},{-40,-15,240,200,42,64,1600,860},
 {450,220,520,420,120,90,1600,860},{450,220,520,420,120,90,300,220},
 {126,96,4,4,120,90,9,8}}) do
 target.AbsolutePosition=Vector2.new(fixture[1],fixture[2]);target:GetPropertyChangedSignal("AbsolutePosition"):Fire()
 target.AbsoluteSize=Vector2.new(fixture[3],fixture[4]);target:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 vu.overlay.AbsolutePosition=Vector2.new(fixture[5],fixture[6]);vu.overlay:GetPropertyChangedSignal("AbsolutePosition"):Fire()
 vu.overlay.AbsoluteSize=Vector2.new(fixture[7],fixture[8]);vu.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain()
 checkCenterTarget()
 assert(vu:GetMetrics().CreatedInstances==vm.CreatedInstances and vu:GetMetrics().Connections==vm.Connections and vrow.Parent~=nil,"reflow recreated nodes or connections")
end
vp:Close();drain();assert(not vp:IsOpen());local baseline=vu:GetMetrics().Connections
for i=1,3 do vp:Open();drain();vp:Close();drain();assert(vu:GetMetrics().Connections==baseline,"open-scoped center observers leaked") end
vp:Open();drain();target:Destroy();drain();assert(not vp:IsOpen(),"target destroy left modal open")
vu:Destroy();drain();assert(#vh:GetDescendants()==0)
print("PASS V11 window-centered popup: absolute target/overlay move and size, safe clamp, zero reflow allocs/listener growth, scoped close/destroy")

-- V12 disclosure group and nested result chevrons use the exact same trailing slot.
local hh12=Instance.new("Folder");local ui12=UI.new({Parent=hh12,ReducedMotion=true})
local lock12=ui12:frame(ui12.canvas,{Name="WindowLock"})
local group12=string.rep("Long workspace group ",8)
local palette12=ui12:CommandPalette(lock12,{Width=640,Height=350,CollapsibleGroups=true,Options={{Label="A nested result with a very long name",Path="Workspace › Dialogs",Group=group12,Value="one"}}})
lock12:SetAttribute("EtherealVisibilityLocked",true)
palette12:Open();assert(not palette12:IsOpen())
local input12=game:GetService("UserInputService");local oldKey12=input12.IsKeyDown
input12.IsKeyDown=function(_,key) return key==Enum.KeyCode.LeftControl end
input12.InputBegan:Fire({KeyCode=Enum.KeyCode.K},false);assert(not palette12:IsOpen(),"Ctrl+K bypassed window visibility lock")
lock12:SetAttribute("EtherealVisibilityLocked",false)
input12.InputBegan:Fire({KeyCode=Enum.KeyCode.K},false);assert(palette12:IsOpen());drain()
local pp12=ui12.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
local ss12=pp12:FindFirstChildOfClass("ScrollingFrame")
local header12=childrenNamed(ss12,"CommandGroup")[1];local result12=childrenNamed(ss12,"CommandResult")[1]
local label12=assert(header12:FindFirstChild("CommandGroupLabel"));local chevron12=assert(header12:FindFirstChild("CommandGroupChevron"));local arrow12=assert(result12:FindFirstChild("CommandNavigateArrow"))
assert(header12.Text==group12 and header12.TextTransparency==1 and not header12:FindFirstChildOfClass("UIPadding") and label12.Text==group12 and label12.TextTruncate==Enum.TextTruncate.AtEnd and not label12.Active)
local function offsetX(ud,w) return ud.X.Scale*w+ud.X.Offset end
for _,w in ipairs({120,170,240,360,460,640,900,2400}) do
 local headerX,headerW=offsetX(header12.Position,w),offsetX(header12.Size,w)
 local resultX,resultW=offsetX(result12.Position,w),offsetX(result12.Size,w)
 local chevronX,chevronW=headerX+offsetX(chevron12.Position,headerW),offsetX(chevron12.Size,headerW)
 local arrowX,arrowW=resultX+offsetX(arrow12.Position,resultW),offsetX(arrow12.Size,resultW)
 local labelRight=headerX+offsetX(label12.Position,headerW)+offsetX(label12.Size,headerW)
 assert(chevronX==arrowX and chevronW==arrowW and headerX+headerW==resultX+resultW)
 assert(headerX+headerW-chevronX-chevronW==4 and labelRight<=chevronX-4,"group label/chevron overlap or trailing gap")
end
local count12=ui12:GetMetrics().CreatedInstances
for _=1,12 do header12.Activated:Fire();assert(chevron12.Text=="›" and not result12.Visible);header12.Activated:Fire();assert(chevron12.Text=="⌄" and result12.Visible) end
assert(ui12:GetMetrics().CreatedInstances==count12 and childrenNamed(ss12,"CommandResult")[1]==result12)
palette12:Close();input12.IsKeyDown=oldKey12;ui12:Destroy();drain();assert(#hh12:GetDescendants()==0)
print("PASS V12 right-aligned group/result chevrons: 4px trailing, long label containment at 120–2400px, 24 toggles zero alloc, locked-window shortcut rejected")

-- V13 full viewport VISUAL backdrop with safe interactive geometry retained.
-- GetInsetArea values share the CoreUISafeInsets origin; mock deliberately
-- includes asymmetric notches and bottom safe area.
local gs13=game:GetService("GuiService")
local oldArea13=gs13.GetInsetArea;local oldSignal13=gs13.GetPropertyChangedSignal
local topbarSignal13=signal()
gs13.GetPropertyChangedSignal=function(_,key) assert(key=="TopbarInset");return topbarSignal13 end
local function rectangle13(x,y,X,Y) return {Min=Vector2.new(x,y),Max=Vector2.new(X,Y)} end
local full13,safe13=rectangle13(-59,-58,792,334),rectangle13(0,0,733,313)
gs13.GetInsetArea=function(_,mode) if mode==Enum.ScreenInsets.None then return full13 else return safe13 end end
local host13=Instance.new("Folder");local ui13=UI.new({Parent=host13,ReducedMotion=true})
ui13.screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
ui13.overlay.AbsoluteSize=Vector2.new(733,313)
local dialog13=ui13:Modal(ui13.canvas,{Title="Export report",Width=360,Height=200})
local menu13=ui13:Dropdown(ui13.canvas,{Options={"One"}})
local drawer13=ui13:Drawer(ui13.canvas,{Title="Drawer"})
local command13=ui13:CommandPalette(ui13.canvas,{Options={"One"},Shortcut=false})
local pass13=ui13:Modal(ui13.canvas,{Title="Pass-through",PassThrough=true})
local baseline13=ui13:GetMetrics().Connections
assert(not host13:FindFirstChild("EtherealModalBackdrop"))
local function checkBackdrop13()
 local bg=assert(host13:FindFirstChild("EtherealModalBackdrop"))
 assert(bg.Parent==host13 and bg.ScreenInsets==Enum.ScreenInsets.None and bg.SafeAreaCompatibility==Enum.SafeAreaCompatibility.None and not bg.ClipToDeviceSafeArea and bg.DisplayOrder==ui13.screen.DisplayOrder+1)
 local l=assert(ui13.overlay:FindFirstChild("PopupLayer"));local safe=assert(l:FindFirstChild("ModalSafeShade"))
 assert(safe.ClassName=="TextButton" and safe.BackgroundTransparency==.45 and safe.Size.X.Scale==1 and safe.Size.Y.Scale==1)
 local w,h=full13.Max.X-full13.Min.X,full13.Max.Y-full13.Min.Y
 local x1,y1,x2,y2=safe13.Min.X-full13.Min.X,safe13.Min.Y-full13.Min.Y,safe13.Max.X-full13.Min.X,safe13.Max.Y-full13.Min.Y
 local area=0;local nonzero={}
 for _,obj in ipairs(bg:GetChildren()) do
  assert(obj.ClassName=="Frame" and not obj.Active and not obj.Selectable and obj.Interactable==false and obj.BackgroundTransparency==safe.BackgroundTransparency,"backdrop must be visual-only and same alpha")
  local x,y,a,b=obj.Position.X.Offset,obj.Position.Y.Offset,obj.Size.X.Offset,obj.Size.Y.Offset
  assert(x>=0 and y>=0 and a>=0 and b>=0 and x+a<=w and y+b<=h)
  if obj.Visible then
   assert(a>0 and b>0)
   assert(x+a<=x1 or x>=x2 or y+b<=y1 or y>=y2,"strip overlaps interactive safe rectangle")
   for _,r in ipairs(nonzero) do assert(x+a<=r.x or x>=r.x+r.a or y+b<=r.y or y>=r.y+r.b,"duplicated backdrop tint") end
   table.insert(nonzero,{x=x,y=y,a=a,b=b})
   area+=a*b
  else assert(a==0 or b==0) end
 end
 assert(#bg:GetChildren()==4 and area+(x2-x1)*(y2-y1)==w*h,"full coverage complement incomplete")
 return bg,l,safe
end
dialog13:Open();drain()
local bg13,l13,s13=checkBackdrop13()
local card13=assert(l13:FindFirstChild("Content"))
assert(card13.Position.X.Offset==(733-360)/2 and card13.Position.Y.Offset==(313-200)/2,"safe modal geometry moved")
local open13=ui13:GetMetrics()
for _,f in ipairs({{0,-58,1920,1080,0,0,1920,1080},{-42,-60,830,440,0,0,788,408},{-35,-40,900,500,0,0,860,470},{0,0,1280,720,0,0,1280,720}}) do
 full13=rectangle13(f[1],f[2],f[3],f[4]);safe13=rectangle13(f[5],f[6],f[7],f[8])
 ui13.overlay.AbsoluteSize=Vector2.new(f[7]-f[5],f[8]-f[6])
 ui13.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire();topbarSignal13:Fire();drain()
 assert(checkBackdrop13()==bg13 and ui13:GetMetrics().CreatedInstances==open13.CreatedInstances and ui13:GetMetrics().Connections==open13.Connections)
end
s13.BackgroundTransparency=.73;s13:GetPropertyChangedSignal("BackgroundTransparency"):Fire()
for _,strip in ipairs(bg13:GetChildren()) do assert(strip.BackgroundTransparency==.73) end
s13.BackgroundTransparency=.45;s13:GetPropertyChangedSignal("BackgroundTransparency"):Fire()
s13.Activated:Fire();drain();assert(not dialog13:IsOpen() and not host13:FindFirstChild("EtherealModalBackdrop") and ui13:GetMetrics().Connections==baseline13)
for i=1,3 do
 drawer13:Open();drain();checkBackdrop13()
 command13:Open();drain();assert(not drawer13:IsOpen());local bg,lay=checkBackdrop13()
 lay:Destroy();drain();assert(not command13:IsOpen() and not host13:FindFirstChild("EtherealModalBackdrop") and ui13:GetMetrics().Connections==baseline13)
end
menu13:Open();drain();assert(not host13:FindFirstChild("EtherealModalBackdrop"));menu13:Close()
pass13:Open();drain();assert(not host13:FindFirstChild("EtherealModalBackdrop"));pass13:Close();drain()
dialog13:Open();drain();checkBackdrop13();ui13:Destroy();drain();assert(#host13:GetDescendants()==0)
gs13.GetInsetArea=oldArea13;gs13.GetPropertyChangedSignal=oldSignal13
print("PASS V13 full-viewport modal visual shade: asymmetric inset area complement exact, four noninteractive strips, zero reflow GUI/connection creations, same opacity, safe modal geometry, exclusive drawer/command, nonmodal/pass-through absent, dismiss/external close/destroy cleanup")

-- V13 explicit reference Dialog size and position presets, preserving default.
local ph13=Instance.new("Folder");local pu13=UI.new({Parent=ph13,ReducedMotion=true})
pu13.overlay.AbsoluteSize=Vector2.new(1200,900)
local fixture13={{"sm",384},{"default",512},{"lg",672},{"xl",896},{"full",1152}}
for _,row in ipairs(fixture13) do
 local h=pu13:Modal(pu13.canvas,{Size=row[1],Position="top"})
 h:Open();drain();local card=pu13.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
 assert(card.Size.X.Offset==row[2])
 assert(card.Position.X.Offset==(1200-row[2])/2)
 if row[1]=="full" then assert(card.Size.Y.Offset==828 and card.Position.Y.Offset==64) else assert(card.Position.Y.Offset==64 and card.Size.Y.Offset==210) end
 pu13.overlay.AbsoluteSize=Vector2.new(280,300);pu13.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire();drain()
 assert(card.Size.X.Offset<=268 and card.Position.X.Offset>=6 and card.Position.Y.Offset>=6 and card.Position.Y.Offset+card.Size.Y.Offset<=294)
 h:Close();pu13.overlay.AbsoluteSize=Vector2.new(1200,900)
end
local default13=pu13:Modal(pu13.canvas,{});default13:Open();drain();local dc13=pu13.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");assert(dc13.Size.X.Offset==370 and dc13.Position.Y.Offset==(900-210)/2);default13:Close()
local override13=pu13:Modal(pu13.canvas,{Size="full",Width=340,Height=190,Align="top"});override13:Open();drain();local oc13=pu13.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content");assert(oc13.Size.X.Offset==340 and oc13.Size.Y.Offset==190 and oc13.Position.Y.Offset==64)
pu13:Destroy();drain();assert(#ph13:GetDescendants()==0)
print("PASS V13 reference explicit modal sm/default/lg/xl/full, top position and compact safe clamping; legacy center/default and explicit size overrides")

-- Structural multi-window behavior. Mock geometry/input events are not physical device certification.
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true})
local idle=ui:GetMetrics()
local win=ui:CreateWindow({Title="Source",Popouts=true})
local model={Title="Shared explicit model"}
local originals,detached=0,0
local first=win:AddTab({Title="Overview",IconName="home",Build=function(tab) originals+=1;tab.Local=ui:Switch(tab.Content,{Title="A",Value=false}) end})
local second
second=win:AddTab({Title="Reports",IconName="chart",Model=model,Build=function(tab) originals+=1;tab.Local=ui:Switch(tab.Content,{Title="B",Value=false}) end,BuildPopout=function(view,ctx)
 detached+=1;assert(ctx.SourceTab==second and ctx.SourceWindow==win and ctx.Window==view.Window and ctx.UI==ui and ctx.IsPopout and ctx.Model==model)
 view.Local=ui:Switch(view.Content,{Title="Floating",Value=false})
end})
assert(originals==1 and not second.Built and rawget(second,"Content")==nil)
assert(first.PopoutButton and first.PopoutButton.Parent==first.Button.Parent and first.PopoutButton.Parent~=first.Button)
assert(first.Indicator.Size.X.Offset==2 and first.Indicator.Size.Y.Offset==28)
assert(first.Indicator.Position.X.Offset+first.Padding.PaddingLeft.Offset==0 and first.Indicator.Position.Y.Offset+first.Padding.PaddingTop.Offset==0)
local firstContent=first.Content;local p=win:GetPosition()
-- Native opt-in sibling button opens a cold tab without constructing/selecting its original page.
second.PopoutButton.Activated:Fire()
local child=assert(second._popout);local view=assert(child.Selected)
assert(detached==1 and originals==1 and rawget(second,"Content")==nil and win.Selected==first and first.Content==firstContent and win:GetPosition()==p)
assert(child.SingleTab and not child.SidebarContainer.Visible and #child.Tabs==1 and child.Pages.Position.X.Offset==8 and child.Pages.Size.X.Offset==-16)
assert(child:AddTab("Illegal")==nil)
assert(view~=second and view.Local and view.Model==model and ui:GetFocusedWindow()==child and child.Root.ZIndex>win.Root.ZIndex)
view.Local:SetValue(true)
assert(not first.Local:GetValue())
local before=ui:GetMetrics()
local again,sameView=win:PopOutTab(second)
assert(again==child and sameView==view and detached==1 and ui:GetMetrics().CreatedInstances==before.CreatedInstances)
-- One focused keyboard palette via explicit left/right modifier events; no duplicate source palette.
local k=Enum.KeyCode;local ty=Enum.UserInputType
local function key(code,processed) UIS.InputBegan:Fire({KeyCode=code,UserInputType=ty.Keyboard},processed) end
local function release(code) UIS.InputEnded:Fire({KeyCode=code,UserInputType=ty.Keyboard}) end
key(k.LeftControl,false);key(k.K,false)
assert(child.Search:IsOpen() and not win.Search:IsOpen())
key(k.K,false);assert(not child.Search:IsOpen());release(k.LeftControl)
key(k.K,false);assert(not child.Search:IsOpen(),"released modifier leaked")
key(k.RightControl,false);key(k.K,true);assert(not child.Search:IsOpen(),"processed input opened")
UIS.focused=child.Root;key(k.K,false);assert(not child.Search:IsOpen(),"text focus opened palette")
UIS.focused=nil;ui._keybindCaptureActive=true;key(k.K,false);assert(not child.Search:IsOpen(),"key capture opened palette")
ui._keybindCaptureActive=false;key(k.K,false);assert(child.Search:IsOpen());key(k.K,false);release(k.RightControl)
assert(win:Focus() and ui:GetFocusedWindow()==win and win.Root.ZIndex>child.Root.ZIndex)
key(k.LeftControl,false);key(k.K,false);assert(win.Search:IsOpen() and not child.Search:IsOpen());key(k.K,false);release(k.LeftControl)
-- Mouse focus follows topmost visible overlapping rectangle, not arbitrary insertion.
win.Root.AbsolutePosition=Vector2.new(20,20);win.Root.AbsoluteSize=Vector2.new(300,200)
child.Root.AbsolutePosition=Vector2.new(200,100);child.Root.AbsoluteSize=Vector2.new(300,200)
UIS.InputBegan:Fire({UserInputType=ty.MouseButton1,Position=Vector2.new(450,250)},true)
assert(ui:GetFocusedWindow()==child)
child:SetMinimized(true);assert(ui:GetFocusedWindow()==win)
assert(second:PopOut()==child and not child.Minimized)
-- External Root destruction clears map and restores parent focus, then new view may be built.
child.Root:Destroy();drain();assert(second._popout==nil and child.Root==nil and ui:GetFocusedWindow()==win and win.Root)
local reopened=assert(second:PopOut());assert(reopened~=child and detached==2 and originals==1)
reopened:Destroy();drain()
-- Collapsed icon hides; explicit search action opens without selecting original.
win:SetSidebarCollapsed(true);assert(not second.PopoutButton.Visible and not second.Indicator.Visible)
local openRecord
for _,record in ipairs(win._searchItems) do if type(record.Value)=="table" and record.Value.PopoutSource==second then openRecord=record.Value end end
assert(openRecord and win:_activateSearchResult(openRecord) and win.Selected==first)
local finalChild=second._popout
assert(finalChild and detached==3)
win:SetSidebarCollapsed(false);assert(second.PopoutButton.Visible)
-- Invalid or missing builder cannot create a blank floating page.
local empty=win:AddTab({Title="No builder",PopoutEnabled=true});local allocation=ui:GetMetrics().CreatedInstances
assert(empty:PopOut()==nil and ui:GetMetrics().CreatedInstances==allocation)
-- Cap keeps distinct detached windows bounded and does not mount cold originals.
local extra={}
for i=1,6 do
 local t=win:AddTab({Title="Extra "..i,PopoutEnabled=true,BuildPopout=function(view) view.Example=ui:Badge(view.Content,{Text="local"}) end})
 local w=t:PopOut()
 if i<=5 then assert(w and not t.Built and rawget(t,"Content")==nil);extra[#extra+1]=w else assert(w==nil,"detached cap exceeded") end
end
for _,w in ipairs(extra) do w:Destroy() end;drain()
-- Ten matched open/close cycles, warmed source metadata/untouched original page.
finalChild:Destroy();drain()
local steady=ui:GetMetrics()
local created=0;local elapsed=0
for i=1,10 do
 local beforeCycle=ui:GetMetrics();local start=os.clock()
 local floating=assert(second:PopOut());floating:Destroy();drain()
 local afterCycle=ui:GetMetrics();created+=afterCycle.CreatedInstances-beforeCycle.CreatedInstances;elapsed+=(os.clock()-start)*1000
 assert(afterCycle.LiveInstances==steady.LiveInstances and afterCycle.Connections==steady.Connections)
end
assert(not second.Built and originals==1)
print("V14 popout 10 structural open/close cycles: created "..created..", retained GUI/connection delta 0, total elapsed ms "..string.format("%.3f",elapsed))
finalChild=assert(second:PopOut())
-- Source teardown closes its owned children, and leaves no router/scope growth.
win:Destroy();drain()
assert(not finalChild.Root and #ui._windows==0 and ui._windowInputRouter==nil)
local ending=ui:GetMetrics()
assert(ending.LiveInstances==idle.LiveInstances and ending.Connections==idle.Connections,"source and child cleanup leaked GUI or router")
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("V14 Popout PASS: cold original untouched, independent view, full row marker, repeat zero-create, left/right Ctrl+K focus and modifier release/capture, pointer focus, minimize/reopen, external destroy, collapsed search and source teardown")

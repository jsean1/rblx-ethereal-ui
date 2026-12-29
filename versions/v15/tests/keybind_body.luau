local uis=game:GetService("UserInputService")
local textbox=nil;local ctrl=false
uis.GetFocusedTextBox=function() return textbox end
uis.IsKeyDown=function(_,key) return ctrl and key==Enum.KeyCode.LeftControl end
uis.WindowFocusReleased=signal();uis.TextBoxFocused=signal()
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true})
local page=ui:frame(ui.canvas,{Name="LocalActions"})
page.AbsoluteSize=Vector2.new(300,200)
local changes,activations,rebinds=0,0,0
local toggle=ui:Switch(page,{Title="Preview color",Value=false,Keybind={Value="F8",OnActivated=function(key,state) assert(type(key)=="string" and type(state)=="boolean");activations+=1 end,OnChanged=function() rebinds+=1 end},OnChanged=function()changes+=1 end})
local key=assert(toggle.Keybind)
assert(key:GetValue()=="F8" and key.Button.Text=="F8" and not toggle:GetValue())
local function event(name,kind)
 return {UserInputType=kind or Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode[name]}
end
local function press(name,kind,processed)
 local e=event(name,kind);uis.InputBegan:Fire(e,processed==true);uis.InputEnded:Fire(e)
end
local e=event("F8")
uis.InputBegan:Fire(e,false);uis.InputBegan:Fire(e,false)
assert(toggle:GetValue() and changes==1 and activations==1,"held debounce")
uis.InputEnded:Fire(e);press("F8");assert(not toggle:GetValue() and changes==2 and activations==2)
press("F8",nil,true);assert(changes==2)
textbox=Instance.new("TextBox");press("F8");assert(changes==2);textbox=nil
ctrl=true;press("F8");ctrl=false;assert(changes==2)
local duplicate=ui:Keybind(page,{Title="Second action",Value="F8"})
assert(duplicate:GetValue()==nil and duplicate:GetError()=="In use")
assert(duplicate:SetValue("F7"))
-- Begin capture by the actual button and ignore opening input before arm.
key.Button.Activated:Fire();assert(key:IsCapturing() and ui._keybindCaptureActive)
press("Unknown",Enum.UserInputType.MouseButton1);assert(key:GetValue()=="F8")
drain();press("F7");assert(key:IsCapturing() and key:GetError()=="In use" and key:GetValue()=="F8")
press("Unknown",Enum.UserInputType.MouseButton3);assert(key:GetValue()=="MouseButton3" and not key:IsCapturing() and rebinds==1)
press("F8");assert(changes==2)
press("Unknown",Enum.UserInputType.MouseButton3);assert(toggle:GetValue() and changes==3 and activations==3)
assert(not key:SetValue("MouseButton4") and not key:SetValue("MouseButton5"))
key.Button.Activated:Fire();drain();press("Escape");assert(not key:IsCapturing() and key:GetValue()=="MouseButton3")
key.Button.Activated:Fire();drain();press("Backspace");assert(key:GetValue()==nil and not key:IsCapturing() and rebinds==2)
assert(key:Reset() and key:GetValue()=="F8" and rebinds==3);key.ClearButton.Activated:Fire();assert(key:GetValue()==nil)
assert(key:SetValue("F8"))
-- A mouse bound to an action never dispatches while clicking its key editor.
assert(key:SetValue("MouseButton1"));key.Button.AbsolutePosition=Vector2.new(20,20);key.Button.AbsoluteSize=Vector2.new(60,24)
local editClick={UserInputType=Enum.UserInputType.MouseButton1,KeyCode=Enum.KeyCode.Unknown,Position=Vector2.new(25,25)}
uis.InputBegan:Fire(editClick,false);uis.InputEnded:Fire(editClick);assert(changes==3)
assert(key:SetValue("F8"))
toggle:SetDisabled(true);assert(toggle:IsDisabled() and not key.Button.Active);press("F8");assert(changes==3)
toggle:SetDisabled(false);press("F8");assert(changes==4)
page.Visible=false;page:GetPropertyChangedSignal("Visible"):Fire();press("F8");assert(changes==4)
page.Visible=true;page:SetAttribute("EtherealVisibilityLocked",true);press("F8");assert(changes==4)
page:SetAttribute("EtherealVisibilityLocked",false)
local popup=ui:frame(ui.overlay,{Name="PopupLayer"});press("F8");assert(changes==4 and not key:BeginCapture());popup:Destroy()
key:BeginCapture();drain();page.Visible=false;page:GetPropertyChangedSignal("Visible"):Fire();assert(not key:IsCapturing());page.Visible=true
key:BeginCapture();drain();uis.WindowFocusReleased:Fire();assert(not key:IsCapturing())
-- Keybind layout independent of toggle click, wraps instead of overlap.
for _,w in ipairs({80,120,180,300,800}) do
 toggle.Root.AbsoluteSize=Vector2.new(w,30);toggle.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 local dx=key.Root.Position.X.Scale*w+key.Root.Position.X.Offset
 local toggleButton=toggle.Root:FindFirstChildOfClass("TextButton")
 local bw=toggleButton.Size.X.Scale*w+toggleButton.Size.X.Offset
 assert(dx>=0 and dx+key.Root.Size.X.Offset<=w)
 assert(key.Root.Position.Y.Offset>=30 or bw<=dx-1,"keybind overlaps toggle")
end
-- Only one router for arbitrary number of bindings and last teardown releases.
local router=assert(ui.screen:FindFirstChild("KeybindRouter"));local count=0
for _,child in ipairs(ui.screen:GetChildren()) do if child.Name=="KeybindRouter" then count+=1 end end
assert(count==1)
local scope=ui._connections[router];assert(scope and #scope<=6,"per-widget router input listeners");local initialScopeCount=#scope;local initialScope=table.clone(scope)
local more={}
for i=1,40 do more[i]=ui:Keybind(page,{Width=88}) end
assert(ui._connections[router]==scope and #scope<=6)
for _,v in ipairs(more) do v:Destroy() end;drain()
local realWindows,realFocus,realGetter=ui._windows,ui._focusedWindow,ui.GetFocusedWindow
local winA={Root=ui:frame(ui.canvas,{Name="A"})};local winB={Root=ui:frame(ui.canvas,{Name="B"})}
ui._windows={winA,winB};ui.GetFocusedWindow=function(self)return self._focusedWindow end;ui._focusedWindow=winB
local focusCalls=0;local scoped=ui:Keybind(winA.Root,{Value="F9",OnActivated=function()focusCalls+=1 end})
press("F9");assert(focusCalls==0 and not scoped:BeginCapture())
ui._focusedWindow=winA;press("F9");assert(focusCalls==1)
scoped:Destroy();winA.Root:Destroy();winB.Root:Destroy();ui._windows=realWindows;ui._focusedWindow=realFocus;ui.GetFocusedWindow=realGetter
local globalCalls=0
local global=ui:Keybind(page,{Value="F6",Global=true,OnActivated=function()globalCalls+=1 end})
page.Visible=false;press("F6");assert(globalCalls==1)
page:SetAttribute("EtherealVisibilityLocked",true);press("F6");assert(globalCalls==1)
page:SetAttribute("EtherealVisibilityLocked",false);page.Visible=true
global:Destroy();duplicate:Destroy();toggle:Destroy();drain()
assert(not ui.screen:FindFirstChild("KeybindRouter") and not ui._keybindCaptureActive)
for _,conn in ipairs(initialScope) do assert(not conn.Connected,"router listener survived last binding") end
print(string.format("V14 shared router scope: %d tracked connections (1 InputBegan, 1 InputEnded, optional focus release and destruction), unchanged through 40 bindings",initialScopeCount))
local before=changes;press("F8");assert(changes==before)
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("PASS V14 Keybind: actual capture button, opening click ignored, keyboard and MouseButton3, duplicate rejection, hold debounce, reset/clear/Escape, focused/processed/modal/disabled/hidden/locked gating, 40 bindings share single scoped router, narrow wrap, cleanup")

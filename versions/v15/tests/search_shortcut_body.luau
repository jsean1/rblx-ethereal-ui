-- Deterministic event-routing fixture, not a claim of physical Studio host
-- delivery. No real key logging or global shortcut interception.
local originalGet=game.GetService
local stableUIS=originalGet(game,"UserInputService")
stableUIS.WindowFocusReleased=signal()
local gui={MenuIsOpen=false,SelectedObject=nil,GetPropertyChangedSignal=function()return signal()end}
local held,focused={},nil
function stableUIS:IsKeyDown(key)return held[key]==true end
function stableUIS:GetFocusedTextBox()return focused end
function game:GetService(name)
 if name=="UserInputService" then return stableUIS end
 if name=="GuiService" then return gui end
 if name=="RunService" then return {IsStudio=function()return true end} end
 return originalGet(self,name)
end
local k=Enum.KeyCode
local function press(key,processed) held[key]=true;stableUIS.InputBegan:Fire({KeyCode=key,UserInputType=Enum.UserInputType.Keyboard},processed==true) end
local function release(key) held[key]=nil;stableUIS.InputEnded:Fire({KeyCode=key,UserInputType=Enum.UserInputType.Keyboard}) end
local function tap(key,processed) press(key,processed);release(key) end
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true,SearchFallbackKey="f4",SearchShortcutDiagnostics=true})
assert(ui:GetSearchFallbackKey()=="F4" and ui:IsSearchFallbackKey(k.F4))
local w=ui:CreateWindow({LoadAvatar=false});w:AddTab("Home")
local hint=w.Search.Trigger:FindFirstChild("ShortcutHint"):FindFirstChild("ShortcutHintLabel")
assert(hint.Text=="Ctrl K / F4")
tap(k.F4,true);assert(not w.Search:IsOpen() and ui:GetSearchShortcutDiagnostics().BlockedProcessed==1)
tap(k.F4);assert(w.Search:IsOpen())
tap(k.F4);assert(not w.Search:IsOpen())
press(k.LeftAlt);tap(k.F4);release(k.LeftAlt);assert(not w.Search:IsOpen())
press(k.LeftControl);tap(k.F4);assert(not w.Search:IsOpen());tap(k.K,true);assert(not w.Search:IsOpen());tap(k.K);assert(w.Search:IsOpen());tap(k.K);assert(not w.Search:IsOpen());release(k.LeftControl)
focused=Instance.new("TextBox");focused.Parent=w.Root;tap(k.F4);assert(not w.Search:IsOpen());focused=nil
gui.MenuIsOpen=true;tap(k.F4);assert(not w.Search:IsOpen());gui.MenuIsOpen=false
ui._keybindCaptureActive=true;tap(k.F4);assert(not w.Search:IsOpen());ui._keybindCaptureActive=false
w.Root:SetAttribute("EtherealVisibilityLocked",true);tap(k.F4);assert(not w.Search:IsOpen());w.Root:SetAttribute("EtherealVisibilityLocked",nil)
local modal=ui:Modal(w.Selected.Content,{Title="Other"});modal:Open();assert(modal:IsOpen());tap(k.F4);assert(modal:IsOpen() and not w.Search:IsOpen());modal:Close()
local counts=ui:GetSearchShortcutDiagnostics();assert(counts.PrimaryDelivered==3 and counts.FallbackDelivered==8 and counts.Opened==2 and counts.Closed==2)
assert(counts.BlockedProcessed==2 and counts.BlockedTyping==1 and counts.BlockedCapture==1 and counts.BlockedMotion==1 and counts.BlockedCoreMenu==1 and counts.BlockedModal==1)
counts.Opened=999;assert(ui:GetSearchShortcutDiagnostics().Opened==2)
local previous=ui:GetSearchShortcutDiagnostics();tap(k.J);tap(k.K);assert(ui:GetSearchShortcutDiagnostics().PrimaryDelivered==previous.PrimaryDelivered and ui:GetSearchShortcutDiagnostics().FallbackDelivered==previous.FallbackDelivered)
assert(ui:SetSearchShortcutDiagnostics(false) and not ui:GetSearchShortcutDiagnostics().Enabled)
ui:Destroy()
local noFallback=UI.new({Parent=host,ReducedMotion=true})
local plain=noFallback:CreateWindow({LoadAvatar=false});plain:AddTab("Home")
tap(k.F4);assert(not plain.Search:IsOpen() and noFallback:GetSearchFallbackKey()==nil)
press(k.RightControl);tap(k.K);release(k.RightControl);assert(plain.Search:IsOpen())
noFallback:Destroy()
print("V15 Quick Search shortcut PASS: optional unmodified F4, Ctrl+K, processed/typing/other modal/capture/motion/core-menu guards, aggregate opt-in diagnostics and no unrelated key records")

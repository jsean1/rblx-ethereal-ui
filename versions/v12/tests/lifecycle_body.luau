local host=Instance.new("Folder")
local ui=UI.new({Parent=host,Theme="Dark",Name="Test"})
local window=ui:CreateWindow({Title="Test"})
local built=0
local callbackCount=0
local first=window:AddTab({Title="First",Build=function(tab)
 built+=1
end})
local second=window:AddTab({Title="Second",Build=function(tab)
 built+=1
end})
assert(built==1 and first.Built and not second.Built)
assert(window:SelectTab("Second") and second.Built and built==2)
window:SelectTab(1);window:SelectTab(2);assert(built==2)
local button=ui:Button(second.Content,{Text="Test",OnClick=function() callbackCount+=1 end})
button.Root.Activated:Fire();assert(callbackCount==1)
button:SetLoading(true);button.Root.Activated:Fire();assert(callbackCount==1)
button:SetLoading(false);button:SetDisabled(true);button.Root.Activated:Fire();assert(callbackCount==1)
button:SetDisabled(false);button.Root.Activated:Fire();assert(callbackCount==2)
local changed=0
local toggle=ui:Switch(second.Content,{Title="Test switch",OnChanged=function(v)assert(type(v)=="boolean");changed+=1 end})
toggle:SetValue(true);assert(toggle:GetValue() and changed==1)
toggle:SetValue(false,true);assert(not toggle:GetValue() and changed==1)
local slider=ui:Slider(second.Content,{Min=0,Max=10,Step=2,Value=2})
slider:SetValue(7);assert(slider:GetValue()==8)
slider:SetValue(100);assert(slider:GetValue()==10)
local oldColor=button.Root.BackgroundColor3
local oldFont=button.Root.Font
button.Root.MouseEnter:Fire()
assert(button.Root.BackgroundColor3~=oldColor and button.Root.Font==oldFont)
button.Root.MouseLeave:Fire()
assert(button.Root.BackgroundColor3==oldColor and button.Root.Font==oldFont)
assert(ui:GetTheme()=="Dark" and ui:GetThemeName()=="Ethereal Dark")
local ok=ui:SetTheme("Light");assert(ok==false and ui:GetTheme()=="Dark" and button.Root.BackgroundColor3==oldColor)
assert(ui:GetMetrics().LiveInstances>0)
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("Lifecycle PASS: lazy state, dark lock and hover, loading/disabled callbacks, state changes, numeric clamping, destroy.")

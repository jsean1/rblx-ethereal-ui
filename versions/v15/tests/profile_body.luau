local players=game:GetService("Players")
players.LocalPlayer={Name="VerifiedLocalName",DisplayName=string.rep("LongDisplayName ",8),UserId=123}
local gui=game:GetService("GuiService");local uis=game:GetService("UserInputService")
local host=Instance.new("Folder");local ui=UI.new({Parent=host,ReducedMotion=true})
ui.overlay.AbsolutePosition=Vector2.new(20,45);ui.overlay.AbsoluteSize=Vector2.new(1000,650)
local calls=0;local selected
local win=ui:CreateWindow({Title="Profile test",LoadAvatar=false,AvatarImage="rbxassetid://123",ProfileRole="Workspace member",AnimateVisibility=false})
local tab=win:AddTab({Title="Local",Build=function(t) ui:Button(t.Content,{Text="Local action"}) end,PopoutEnabled=true})
local initial=ui:GetMetrics()
local actions={
 {Id="appearance",Label="Appearance and advanced settings",IconName="settings",Callback=function(w) assert(w==win and not w:IsProfileMenuOpen());calls+=1;selected="appearance" end,Group="Preferences"},
 {Id="blocked",Label="Disabled test",IconName="lock",Disabled=true,Group="Preferences"},
 {Separator=true},
 {Id="session",Label=string.rep("Long session details ",8),IconName="users",Callback=function(w) assert(w==win and not w:IsProfileMenuOpen());calls+=1;selected="session" end,Group="Session"},
}
assert(win:SetProfileActions(actions))
assert(ui:GetMetrics().CreatedInstances==initial.CreatedInstances and ui:GetMetrics().Connections==initial.Connections,"idle metadata allocated GUI/listeners")
assert(not win:SetProfileActions({{Id="bad",Label="Bad"}}) and #win:GetProfileActions()==4)
assert(not win:SetProfileActions({{Id="same",Label="One",Callback=function()end},{Id="same",Label="Two",Callback=function()end}}))
actions[1].Label="tampered"
assert(win:GetProfileActions()[1].Label=="Appearance and advanced settings")
local copy=win:GetProfileActions();copy[1].Label="tampered again";assert(win:GetProfileActions()[1].Label=="Appearance and advanced settings")
assert(win.ProfileButton and not win:IsProfileMenuOpen())
local avatar=win.ProfileButton:FindFirstChild("Avatar")
win.ProfileButton.AbsolutePosition=Vector2.new(890,90);win.ProfileButton.AbsoluteSize=Vector2.new(34,34)
win.ProfileButton.Activated:Fire();drain();assert(win:IsProfileMenuOpen())
local function panel()
 local layer=assert(ui.overlay:FindFirstChild("PopupLayer"))
 return assert(layer:FindFirstChild("ProfileMenu")),layer
end
local p,layer=panel()
assert(p.Size.X.Offset==236 and p.Position.X.Offset==668 and p.Position.Y.Offset==84,"right aligned safe position")
local header=p:FindFirstChild("ProfileHeader")
assert(header:FindFirstChild("ProfileDisplayName").Text==players.LocalPlayer.DisplayName)
assert(header:FindFirstChild("ProfileUsername").Text=="@VerifiedLocalName")
assert(header:FindFirstChild("ProfileSessionStatus").Text=="In this session")
assert(header:FindFirstChild("ProfileRoleBadge"):FindFirstChild("ProfileRole").Text=="Workspace member")
local portrait=header:FindFirstChild("ProfilePortrait");assert(portrait:FindFirstChild("ProfileAvatar").Image==avatar.Image and not portrait:FindFirstChild("ProfileInitials").Visible)
avatar.Image="rbxassetid://789";avatar:GetPropertyChangedSignal("Image"):Fire();assert(portrait:FindFirstChild("ProfileAvatar").Image=="rbxassetid://789")
avatar.Visible=false;avatar:GetPropertyChangedSignal("Visible"):Fire();assert(portrait:FindFirstChild("ProfileInitials").Visible)
local scroll=p:FindFirstChild("ProfileActions");local rows={}
for _,child in ipairs(scroll:GetChildren()) do if child.Name=="ProfileAction" then rows[#rows+1]=child end end
assert(#rows==3 and rows[1]:GetAttribute("ProfileActionId")=="appearance" and not rows[2].Active and not rows[2].Selectable)
assert(gui.SelectedObject==rows[1] and rows[1].NextSelectionDown==rows[3] and rows[3].NextSelectionDown==rows[1])
rows[2].Activated:Fire();assert(calls==0)
local mount=ui:GetMetrics()
for _,rect in ipairs({{1000,650,900,630},{480,720,460,670},{320,250,310,240},{100,120,78,110},{2400,1200,2350,300}}) do
 ui.overlay.AbsoluteSize=Vector2.new(rect[1],rect[2]);ui.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 win.ProfileButton.AbsolutePosition=Vector2.new(rect[3]+20,rect[4]+45);win.ProfileButton:GetPropertyChangedSignal("AbsolutePosition"):Fire();drain()
 local x,y,w,h=p.Position.X.Offset,p.Position.Y.Offset,p.Size.X.Offset,p.Size.Y.Offset
 assert(x>=0 and y>=0 and x+w<=rect[1] and y+h<=rect[2])
 assert(ui:GetMetrics().CreatedInstances==mount.CreatedInstances and ui:GetMetrics().Connections==mount.Connections)
end
uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Down},false)
assert(gui.SelectedObject==rows[3],"keyboard skip disabled")
uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Return},false)
rows[3].Activated:Fire();drain();assert(calls==1 and selected=="session" and not win:IsProfileMenuOpen() and gui.SelectedObject==win.ProfileButton)
win:OpenProfileMenu();drain();p,layer=panel();uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Escape},false);drain();assert(not win:IsProfileMenuOpen() and gui.SelectedObject==win.ProfileButton)
win:OpenProfileMenu();drain();p,layer=panel();layer:FindFirstChild("ProfileOutside").Activated:Fire();drain();assert(not win:IsProfileMenuOpen())
local modal=ui:Modal(tab.Content,{Title="Generic modal"})
win:OpenProfileMenu();drain();modal:Open();drain();assert(not win:IsProfileMenuOpen() and modal:IsOpen())
local mc=ui.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content")
gui.SelectedObject=mc;modal:Close();drain();assert(gui.SelectedObject==win.ProfileButton,"profile to portal focus restore")
-- Locked owners cannot open; direct external layer destruction clears state.
win.Root:SetAttribute("EtherealVisibilityLocked",true);assert(not win:OpenProfileMenu());win.Root:SetAttribute("EtherealVisibilityLocked",false)
win:OpenProfileMenu();drain();p,layer=panel();layer:Destroy();drain();assert(not win:IsProfileMenuOpen())
-- Setting role/actions while open closes and validates; no extra live data.
win:OpenProfileMenu();drain();assert(win:SetProfileRole(nil));drain();assert(not win:IsProfileMenuOpen())
win:OpenProfileMenu();drain();p=panel();assert(not p:FindFirstChild("ProfileHeader"):FindFirstChild("ProfileRoleBadge"));win:CloseProfileMenu();drain()
local idle=ui:GetMetrics()
for i=1,30 do assert(win:OpenProfileMenu());drain();win:CloseProfileMenu();drain();local check=ui:GetMetrics();assert(check.LiveInstances==idle.LiveInstances and check.Connections==idle.Connections,"profile retained nodes/listeners") end
local after=ui:GetMetrics()
print(string.format("V15 profile 30 cycles: transient %d creations; live %d→%d, connections %d→%d",after.CreatedInstances-idle.CreatedInstances,idle.LiveInstances,after.LiveInstances,idle.Connections,after.Connections))
task.spawn=function(fn) fn() end
local child,childTab=win:PopOutTab(tab,{AnimateVisibility=false,CloseConfirm=false});assert(child and childTab and child._sourceTab==tab)
assert(child:OpenProfileMenu());drain();local cp=panel()
assert(ui:GetFocusedWindow()==child and not cp:FindFirstChild("ProfileActions"),"floating window defaults local identity only")
assert(win:OpenProfileMenu());drain();assert(not child:IsProfileMenuOpen() and ui:GetFocusedWindow()==win)
win:CloseProfileMenu();child:Destroy();drain();assert(ui:GetFocusedWindow()==win and not tab._popout)
assert(win:OpenProfileMenu());drain();ui:SetVisible(false);drain();assert(not win:IsProfileMenuOpen() and not ui.overlay:FindFirstChild("PopupLayer"))
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("PASS V15 profile: real local identity/avatar fallback, optional role, atomic actions, responsive flip/clamp, enabled row focus, exact callback once, close/modal focus restore, no idle instances, 30-cycle cleanup, separate window focus")

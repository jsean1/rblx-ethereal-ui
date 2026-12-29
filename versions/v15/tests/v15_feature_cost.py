"""Exact V15 feature cost, profile construction/cleanup and motion config only."""
from pathlib import Path
import hashlib,tempfile,subprocess
base=Path(__file__).resolve().parent.parent
source=(base/'EtherealUI.luau').read_text();print('V15 module',hashlib.sha256(source.encode()).hexdigest(),len(source.encode()),flush=True)
mock=(base/'tests/engine_mock.luau').read_text()
mock=mock.replace('local game={GetService=function(self,n)return {','local svc={}\nlocal game={GetService=function(self,n)if svc[n] then return svc[n] end;svc[n]={').replace('GenerateGUID=function()return "fixture" end} end}','GenerateGUID=function()return "fixture" end};return svc[n] end}')
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:GetAttributeChangedSignal(k) return self:GetPropertyChangedSignal("Attr:"..k) end')
body=r'''
local function now() return os.clock()*1000 end
local function measure(u) local a=u:GetMetrics();return {a.CreatedInstances,a.LiveInstances,a.Connections,a.ThemeWrites} end
local function diff(a,b) return a[1]-b[1],a[2]-b[2],a[3]-b[3],a[4]-b[4] end
local h=Instance.new("Folder");local u=UI.new({Parent=h,ReducedMotion=true})
local w=u:CreateWindow({Title="Feature costs",LoadAvatar=false})
w:AddTab({Title="Home"});drain()
local plain=measure(u)
assert(w:SetProfileRole("Local member"));assert(w:SetProfileActions({{Id="preferences",Label="Appearance",IconName="settings",Group="Preferences",Callback=function() end},{Id="shortcuts",Label="Shortcuts",IconName="code",Group="Preferences",Callback=function() end},{Separator=true},{Id="session",Label="Session information",IconName="file",Group="Session",Callback=function() end}}));drain()
local configured=measure(u);print("profile_idle",diff(configured,plain));assert(configured[1]==plain[1] and configured[2]==plain[2] and configured[3]==plain[3])
local times={}
for i=1,30 do
 local t=now();assert(w:OpenProfileMenu());drain();assert(w:IsProfileMenuOpen())
 local m=measure(u);if i==1 then print("profile_open",diff(m,configured)) end
 w:CloseProfileMenu();drain();times[i]=now()-t
 local c=measure(u);assert(c[2]==plain[2] and c[3]==plain[3],"profile retained UI/listeners")
end
local after=measure(u);table.sort(times);print("profile_cycles",times[15],times[29],diff(after,plain))
local before=measure(u);local t=now()
for i=1,100 do assert(w:SetMotionConfig({Open={Style=i%2==0 and "Slide" or "Outline",Duration=.38,Direction="Right",Distance=42},Minimize={Style="Instant"},Restore={Style="Slide",Direction="Down"}})) end
print("motion_100_patches",now()-t,diff(measure(u),before));assert(measure(u)[1]==before[1] and measure(u)[3]==before[3]);local noops=measure(u);t=now()
for i=1,100 do assert(w:SetMotionConfig({Open={Style="Slide",Duration=.38,Direction="Right",Distance=42}})) end
print("motion_100_noops",now()-t,diff(measure(u),noops));assert(measure(u)[1]==noops[1] and measure(u)[3]==noops[3]);w:ResetMotionConfig()
-- Reduced motion fixture explicitly exercises no animation/shield overhead;
-- non-reduced actual engine intermediate states are verified in StudioQA.
w:SetMinimized(true);w:SetMinimized(false);w:SetMaximized(true);w:SetMaximized(false);drain()
local started=measure(u)
for i=1,40 do w:SetVisible(false);w:SetVisible(true);w:SetMinimized(true);w:SetMinimized(false);w:SetMaximized(true);w:SetMaximized(false) end
drain();local ended=measure(u);print("reduced_240_actions",diff(ended,started));assert(ended[1]==started[1] and ended[2]==started[2] and ended[3]==started[3])
u:Destroy();drain();assert(#h:GetDescendants()==0);print("V15 feature cost PASS")
'''
with tempfile.TemporaryDirectory() as d:
 f=Path(d)/'feature_cost.luau';f.write_text(mock+'\nlocal UI=(function()\n'+source+'\nend)()\n'+body);subprocess.run([__import__("sys").argv[1] if len(__import__("sys").argv)>1 else "luau",str(f)],check=True)

local function now()return os.clock()*1000 end
local parent=Instance.new("Folder")
local ui=UI.new({Parent=parent})
local host=ui:CreateWindow({Title="Coverage"}):AddTab("Coverage").Content
local failures={}
local names=ui:GetComponents()
for _,name in names do
 local ok,why=pcall(function() local h=ui:Create(name,host,{});assert(h.Root);drain();h:Destroy();drain() end)
 if not ok then table.insert(failures,name..": "..tostring(why)) end
end
ui:Destroy();drain()
if #failures>0 then error(table.concat(failures,"\n")) end
print("Structural mock: "..#names.." exported factory names constructed and destroyed")
-- Test dark-only lock, hover changes and cleanup (structural Lua mock).
do
 local u=UI.new({Parent=parent,Theme="Dark"})
 local w=u:CreateWindow({Title="Interaction stress"});local t=w:AddTab({Title="Stable"})
 local b=u:Button(t.Content,{Text="Stable"}).Root
 local orig=b.BackgroundColor3;local mounted=#parent:GetDescendants()
 for _=1,101 do b.MouseEnter:Fire();assert(b.BackgroundColor3~=orig);b.MouseLeave:Fire();assert(b.BackgroundColor3==orig) end
 assert(#parent:GetDescendants()==mounted and u:GetTheme()=="Dark")
 assert(u:SetTheme("Light")==false and u:GetTheme()=="Dark")
 u:Destroy();drain();assert(#parent:GetDescendants()==0)
 print("Hover stress: 101 transitions, no duplicate mounts, dark lock and cleanup passed")
end
local results={eager={},content={},lazy={}}
local function measure(mode)
 local start=now()
 local u=UI.new({Parent=parent,ReducedMotion=true});local w=u:CreateWindow({Lazy=mode~="eager",PrebuildContainers=mode=="content"})
 local n=0
 for t=1,6 do
  w:AddTab({Title="Tab "..t,Build=function(tab)for j=1,24 do u:Button(tab.Content,{Text="Button "..j});n+=1 end end})
 end
 local ms=now()-start
 assert(n==(if mode=="eager" then 144 else 24));local instances=#parent:GetDescendants()
 local ts=now();w:SelectTab(2);local nextTab=now()-ts
 local tt=now();for i=3,6 do w:SelectTab(i) end;local remaining=now()-tt
 assert(n==144)
 local all=#parent:GetDescendants()
 assert(u:GetTheme()=="Dark")
 local ds=now();u:Destroy();drain();local destroy=now()-ds
 assert(#parent:GetDescendants()==0)
 return {build=ms,instances=instances,nextTab=nextTab,remaining=remaining,all=all,destroy=destroy}
end
for i=1,43 do
 local order={"eager","content","lazy"}
 for j=1,3 do
  local mode=order[(i+j-2)%3+1]
  local row=measure(mode);if i>3 then table.insert(results[mode],row) end
 end
end
for _,mode in {"eager","content","lazy"} do
 for _,metric in {"build","instances","nextTab","remaining","all","destroy"} do
  local values={}
  for _,r in results[mode] do table.insert(values,r[metric]) end
  table.sort(values);print(("%s %s n=40 p50=%.3f p95=%.3f"):format(mode,metric,values[20],values[38]))
 end
end

#!/usr/bin/env python3
# Compare identical command palette search workloads with optional source override.
from pathlib import Path
import sys, tempfile, subprocess
base=Path(__file__).resolve().parent;root=base.parent
mock=(base/'engine_mock.luau').read_text()
mock=mock.replace("Fire=function()for c,f in subs do if c.Connected then f() end end end","Fire=function(_,...)for c,f in subs do if c.Connected then f(...) end end end")
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:CaptureFocus() self._focused=true end\nfunction methods:IsFocused() return self._focused==true end')
mock=mock.replace('local game={GetService=function(self,n)return {', 'local svc={}\nlocal game={GetService=function(self,n)if svc[n] then return svc[n] end;svc[n]={').replace('GenerateGUID=function()return "fixture" end} end}', 'GenerateGUID=function()return "fixture" end};return svc[n] end}')
module=Path(sys.argv[2]) if len(sys.argv)>2 else root/'Overlays.luau'
sources=(root/'Core.luau').read_text()+'\nregister((function()\n'+module.read_text()+'\nend)())\nreturn UI\n'
body=r'''
local opts={}
for i=1,50 do
 table.insert(opts,{Label="Project "..i,Group="Projects",Description="Active workspace"})
 table.insert(opts,{Label="Archive "..i,Group="Archives",Description="Past workspace"})
end
local qs={"p","pr","pro","proj","proje","projec","project","project 1","project 10","project 1","project","projec","proje","proj","pro","pr","p","","a","ar","arc","arch","archi","archiv","archive"}
local elapsed,objects,connections={},{},{}
for trial=1,23 do
 local root=Instance.new("Folder")
 local u=UI.new({Parent=root,ReducedMotion=true})
 local handle=u:CommandPalette(u.canvas,{Options=opts})
 handle:Open()
 local query=u.overlay:FindFirstChild("PopupLayer"):FindFirstChild("Content"):FindFirstChildOfClass("TextBox")
 local before=u:GetMetrics().CreatedInstances
 local start=os.clock()
 for _,q in ipairs(qs) do
  query.Text=q;query:GetPropertyChangedSignal("Text"):Fire();drain()
 end
 elapsed[trial]=(os.clock()-start)*1000;objects[trial]=u:GetMetrics().CreatedInstances-before
 connections[trial]=u:GetMetrics().Connections
 handle:Close();u:Destroy();drain();assert(#root:GetDescendants()==0)
end
local values={};for i=4,23 do values[#values+1]=elapsed[i] end;table.sort(values)
print(string.format("queries=%d options=%d n=%d p50=%.3fms p95=%.3fms allocated=%d active_connections=%d",#qs,#opts,#values,values[10],values[19],objects[23],connections[23]))
'''
with tempfile.TemporaryDirectory() as d:
 f=Path(d)/'run.luau'
 f.write_text(mock+'\nlocal UI=(function()\n'+sources+'\nend)()\n'+body)
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

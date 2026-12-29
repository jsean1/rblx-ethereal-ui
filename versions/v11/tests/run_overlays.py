"""Run native Luau VM overlay logic against isolated engine mock and current sources."""
from pathlib import Path
import sys, tempfile, subprocess
base=Path(__file__).resolve().parent
root=base.parent
mock=(base/'engine_mock.luau').read_text()
# Only test-local mock support: one global input service, accessible focus methods,
# deterministic timers for delayed HoverCard open/close.
mock=mock.replace("Fire=function()for c,f in subs do if c.Connected then f() end end end", "Fire=function(_,...)for c,f in subs do if c.Connected then f(...) end end end")
mock=mock.replace('local task={defer=function(f)table.insert(deferred,f) end,delay=function(t,f) end}', 'local timers={}\nlocal task={defer=function(f)table.insert(deferred,f) end,delay=function(t,f) table.insert(timers,f) end}\nlocal function runTimers() local list=timers;timers={};for _,f in list do f() end end')
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:CaptureFocus() self._focused=true end\nfunction methods:IsFocused() return self._focused==true end')
mock=mock.replace('local game={GetService=function(self,n)return {', 'local svc={}\nlocal game={GetService=function(self,n)if svc[n] then return svc[n] end;svc[n]={').replace('GenerateGUID=function()return "fixture" end} end}', 'GenerateGUID=function()return "fixture" end};return svc[n] end}')
sources=(root/'Core.luau').read_text()+'\nregister((function()\n'+(root/'Overlays.luau').read_text()+'\nend)())\nreturn UI\n'
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/'run.luau'
    f.write_text(mock+'\nlocal UI=(function()\n'+sources+'\nend)()\n'+(base/'overlays_body.luau').read_text())
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

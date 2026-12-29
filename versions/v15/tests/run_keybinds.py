from pathlib import Path
import sys,tempfile,subprocess
p=Path(__file__).resolve().parent
mock=(p/'engine_mock.luau').read_text()
mock=mock.replace('local game={GetService=function(self,n)return {','local svc={}\nlocal game={GetService=function(self,n)if svc[n] then return svc[n] end;svc[n]={').replace('GenerateGUID=function()return "fixture" end} end}','GenerateGUID=function()return "fixture" end};return svc[n] end}')
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:GetAttributeChangedSignal(k) return self:GetPropertyChangedSignal("Attr:"..k) end')
source=(p.parent/'Core.luau').read_text()
for mod in ['Controls','Display','Overlays','Charts','Blocks']:
    source+='\nregister((function()\n'+(p.parent/(mod+'.luau')).read_text()+'\nend)())\n'
with tempfile.TemporaryDirectory() as td:
    f=Path(td)/'keybinds.luau'
    f.write_text(mock+'\nlocal UI=(function()\n'+source+'\nreturn UI\nend)()\n'+(p/('controls_body.luau' if '--controls' in sys.argv else 'keybind_body.luau')).read_text())
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

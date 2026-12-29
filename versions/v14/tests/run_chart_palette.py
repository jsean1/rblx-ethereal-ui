"""Run actual current Core + Charts with an isolated Color3/gradient structural fixture."""
import pathlib,sys,tempfile,subprocess
base=pathlib.Path(__file__).resolve().parent
mock=(base/'engine_mock.luau').read_text()
mock+='''\nlocal oldColorNew=Color3.new
function Color3.new(r,g,b)
 local value=oldColorNew(r,g,b)
 function value:Lerp(other,t) return Color3.new(self.R+(other.R-self.R)*t,self.G+(other.G-self.G)*t,self.B+(other.B-self.B)*t) end
 return value
end
local ColorSequence={new=function(a,b) return {Keypoints={{Time=0,Value=a},{Time=1,Value=b}}} end}
'''
sources=(base.parent/'Core.luau').read_text()+'\nregister((function()\n'+(base.parent/'Charts.luau').read_text()+'\nend)())\nreturn UI\n'
with tempfile.TemporaryDirectory() as d:
 f=pathlib.Path(d)/'chart_palette.luau';f.write_text(mock+'\nlocal UI=(function()\n'+sources+'\nend)()\n'+(base/'chart_palette_body.luau').read_text())
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

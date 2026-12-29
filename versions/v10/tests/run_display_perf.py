"""Deterministic before/after counts; optional source directory supplies Core/Display only."""
import pathlib, sys, tempfile, subprocess
p=pathlib.Path(__file__).resolve().parent
source=pathlib.Path(sys.argv[2]) if len(sys.argv)>2 else p.parent
mock=(p/'engine_mock.luau').read_text()
mock=mock.replace('local Color3={}\nfunction Color3.new(r,g,b)return','local colorAllocations=0\nlocal Color3={}\nfunction Color3.new(r,g,b)colorAllocations+=1;return',1)
bundle=(source/'Core.luau').read_text()+'\nregister((function()\n'+(source/'Display.luau').read_text()+'\nend)())\nreturn UI\n'
with tempfile.TemporaryDirectory() as d:
 f=pathlib.Path(d)/'display_perf.luau'
 f.write_text(mock+'\nlocal UI=(function()\n'+bundle+'\nend)()\n'+(p/'display_perf_body.luau').read_text())
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

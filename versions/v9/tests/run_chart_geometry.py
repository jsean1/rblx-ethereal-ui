"""Run geometry and redraw regression tests in standalone Luau (not Studio)."""
import pathlib, sys, tempfile, subprocess
p=pathlib.Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'run.luau'
    f.write_text((p/'engine_mock.luau').read_text()+'\nlocal Charts=(function()\n'+(p.parent/'Charts.luau').read_text()+'\nend)()\n'+(p/'chart_geometry_body.luau').read_text())
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)

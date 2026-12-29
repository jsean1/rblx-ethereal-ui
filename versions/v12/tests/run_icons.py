"""Structural icon catalog checks. Regenerate the bundle with build.py before running."""
import pathlib, subprocess, sys, tempfile
base=pathlib.Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/"run.luau"
    f.write_text((base/"engine_mock.luau").read_text()+"\nlocal UI=(function()\n"+(base.parent/"EtherealUI.luau").read_text()+"\nend)()\n"+(base/"icons_body.luau").read_text())
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau",str(f)],check=True)

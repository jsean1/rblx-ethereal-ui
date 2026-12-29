"""Build a human-readable V15 bundle using pinned StyLua 2.7.0."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
FORMATTER = sys.argv[1] if len(sys.argv) > 1 else "stylua"
CONFIG = ROOT / ".stylua.toml"
SOURCES = ["Core.luau", "Controls.luau", "Display.luau", "Overlays.luau", "Charts.luau", "Blocks.luau", "Demo.client.luau", "Benchmark.client.luau", "StudioQA.client.luau", "ShortcutProbe.client.luau"]


def format_to_fixedpoint(files):
    command = [FORMATTER, "--config-path", str(CONFIG), "--verify"]
    for _ in range(4):
        subprocess.run(command + files, cwd=ROOT, check=True)
        checked = subprocess.run(command + ["--check", "--output-format", "summary"] + files, cwd=ROOT)
        if checked.returncode == 0:
            return
    raise RuntimeError("StyLua did not reach stable formatting within four passes")


if subprocess.check_output([FORMATTER, "--version"], text=True).strip() != "stylua 2.7.0":
    raise RuntimeError("Require pinned StyLua 2.7.0 for reproducibility")
format_to_fixedpoint(SOURCES)
subprocess.run([sys.executable, str(ROOT / "build.py")], cwd=ROOT, check=True)
format_to_fixedpoint(["EtherealUI.luau"])
subprocess.run([sys.executable, str(ROOT / "build_places.py")], cwd=ROOT, check=True)

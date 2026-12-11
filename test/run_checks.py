"""Portable RTL regression; requires iverilog and vvp on PATH."""
from pathlib import Path
import subprocess
import tempfile
ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
TEST = ROOT / "test"
checks = {
    "timing": [p.name for p in SRC.glob("*.v")],
    "numbers": ["arcade_overlay.v"],
    "difficulty": ["arcade_engine.v", "pacman_wall.v"],
    "sprites": ["pacman_renderer.v", "pacman_wall.v"],
    "display_ui": ["arcade_ui.v", "ili9341_display.v"],
    "integration": [p.name for p in SRC.glob("*.v")],
    "compare": ["arcade_engine.v", "arcade_session.v", "pacman_wall.v"],
    "pellets": ["arcade_engine.v", "arcade_session.v", "pacman_renderer.v", "pacman_wall.v"],
}
with tempfile.TemporaryDirectory(prefix="arcade-tests-") as tmp:
    for name, sources in checks.items():
        output = str(Path(tmp) / name)
        inputs = [str(TEST / (name + ".v"))]
        if name == "compare": inputs += [str(TEST / "reference_games.v")]
        subprocess.run(["iverilog", "-g2012", "-I" + str(SRC), "-s", name,
                        "-o", output, *inputs, *(str(SRC / s) for s in sources)], check=True)
        subprocess.run(["vvp", output], check=True)

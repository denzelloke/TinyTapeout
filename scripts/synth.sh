#!/bin/sh
# Usage: YOSYS=yosys ABC=berkeley-abc scripts/synth.sh /absolute/path/to/gf.lib
# Use the complete GF180 mcu7t5v0 TT 25C 3.3V liberty from the target PDK.
set -eu
cd "$(dirname "$0")/.."
lib=${1:?Pass a complete GF180 liberty file}
case "$lib" in *\"*|*\;*) echo 'Unsupported liberty path' >&2; exit 2;; esac
"${YOSYS:-yosys}" -Q -T -p "read_liberty -lib \"$lib\"; read_verilog -Isrc src/project.v src/arcade_ui.v src/ili9341_display.v src/arcade_overlay.v src/arcade_engine.v src/arcade_session.v src/pacman_wall.v src/pacman_renderer.v; synth -top tt_um_denzel_arcade -flatten -noabc; check -assert; dfflibmap -liberty \"$lib\"; abc -exe ${ABC:-berkeley-abc} -liberty \"$lib\"; clean; stat -liberty \"$lib\"; check -assert"

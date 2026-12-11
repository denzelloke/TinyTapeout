# Verification

Run `python3 test/run_checks.py` from any directory with Icarus Verilog on PATH.

- `display_ui.v`: complete ILI9341 initialization and full 76,800-pixel upload,
  RGB byte ordering, frame wrap, reset abort, menu navigation and held buttons.
  Shortened reset waits keep this test fast; production waits are unchanged.
- `integration.v`: top-level new-game/start/reset for Pacman, menu pause/back,
  enable pause, lives and restart. Accelerates the gameplay tick in simulation.
- `compare.v`: 10,000 Pacman frames against the original behavioural reference.
- `pellets.v`: collection, teleport, collision priority, lives, restart and rendering.
- `sprites.v`: mouth in four directions, body shading, ghost eyes and animated feet.

`make -C test` runs the cocotb external-pin startup test with the production reset
timers. `GATES=yes` uses the GF180 netlist and models supplied by the GDS workflow.
This smoke test validates output enables, reset, lives and first SPI command;
it is not a full gate-level gameplay/timing test.

To regenerate preview PPMs in `/tmp`:

```sh
iverilog -g2012 -Isrc -s preview -o /tmp/preview test/preview.v src/pacman_renderer.v src/pacman_wall.v src/arcade_overlay.v
vvp /tmp/preview
```

The independent Pacman behavioural model remains in the regression. Obsolete
paddle, VGA and gamepad sources/tests have been removed. `display_ui.v` also
inserts pixel-load stalls to check the shared-wall arbitration path in SPI.

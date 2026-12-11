## How it works

Pacman runs on a 320×240 landscape ILI9341 SPI colour display. The GF26g order
has one 1×1 tile. The dedicated engine shares its maze wall decoder with the
renderer; SPI waits briefly before loading a pixel while gameplay uses that
decoder. There is no framebuffer. All logic uses the supplied 25.2 MHz clock.

Pacman moves while a direction is held, stopping on release. Turns occur at
maze-cell boundaries. Direction priority is Left, Right, Up, Down. The ghost
moves at half the player speed using a local chase rule, avoiding reversal when
another legal route exists. It can reverse at dead ends.

Collect all 16 pellets to win. The two large cyan pellets teleport the ghost to
its starting position; pickup takes priority over collision on the same tick.
They do not make the ghost edible or provide lasting immunity. Collisions cost
one of three lives. Collected pellets remain collected after a lost life; a new
game or end-state restart restores them.

The 64-colour palette is expanded to RGB565. Pacman retains its shaded round
body and directional mouth; its mouth animates as it walks. The ghost retains
shading and eyes, with feet animated from its own movement. Maze walls have
highlighted edges. Lives appear as white squares and seven-segment bars.

## How to test

See [assembly and controls](io-assembly.md). Run `python3 test/run_checks.py` for
RTL regression and `make -C test` for the external-pin startup smoke test.
See [verification](verification.md) for measured area and remaining signoff work.

## External hardware

- Standalone ILI9341 four-wire SPI module with 3.3 V logic, 2.8″ or 3.2″.
- Six normally-open momentary buttons and 10 kΩ pull-down resistors.
- Matching Tiny Tapeout dev kit/chip breakout, or FPGA ASIC simulator.
- Suitable display/backlight power, common ground, and connection wires.

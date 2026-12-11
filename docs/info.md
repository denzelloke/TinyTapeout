## How it works

Pacman runs on a 320×240 landscape ILI9341 SPI colour display. The GF26g order
has one 1×1 tile. The dedicated engine shares its maze wall decoder with the
renderer; SPI waits briefly before loading a pixel while gameplay uses that
decoder. There is no framebuffer. All logic uses the supplied 25.2 MHz clock.

Pacman moves while a direction is held, stopping on release. Turns occur at
maze-cell boundaries. Direction priority is Left, Right, Up, Down. The ghost
uses a local chase rule, avoiding reversal when another legal route exists.
It can reverse at dead ends. Speeds depend on the selected difficulty.

Collect all 16 pellets to win. The two large cyan pellets teleport the ghost to
its starting position; pickup takes priority over collision on the same tick.
They do not make the ghost edible or provide lasting immunity. Collisions cost
one of three lives. Collected pellets remain collected after a lost life; a new
game or end-state restart restores them. Each pellet, including a cyan pellet,
scores one point. The white decimal score below the maze runs from **00 to 16**
and survives a lost life. It resets with a new session or difficulty change.
There is no high-score storage or automatic next-level progression.

The 64-colour palette is expanded to RGB565. Pacman retains its shaded round
body and directional mouth; its mouth animates as it walks. The ghost retains
shading and eyes, with feet animated from its own movement. Maze walls have
highlighted edges. Lives appear as white squares and seven-segment bars.

## Difficulty selector

The boot/pause screen displays the selected level as a yellow number.
**Up** increases it, **Down** decreases it; levels clamp at 1 and 5.
Each actual change immediately resets score, pellets, positions and three lives.
**Start** or **Menu** closes the selector. Release the buttons and press Start
again to launch a fresh session. Opening/closing without a change resumes play.
Left/Right have no menu action. A cyan bar below the maze marks the ready state;
red/green central bars mark game over/victory.

| Level | Intended experience | Pacman steps/s | Ghost steps/s |
| --- | --- | ---: | ---: |
| 1 (default) | Child-friendly practice; stationary ghost | 15 | 0 |
| 2 | Easy chase | 30 | 7.5 |
| 3 | Normal chase | 30 | 15 |
| 4 | Hard; equal speeds | 30 | 30 |
| 5 | Expert; ghost twice as fast | 30 | 60 |

One step is four pixels (one quarter of a maze cell), at the specified 25.2 MHz
clock. Even the stationary practice ghost costs a life on contact. These are
speed presets on the same maze, not five different maps. The intended age and
challenge balance requires human playtesting; it is not an established rating.

## How to test

See [assembly and controls](io-assembly.md). Run `python3 test/run_checks.py` for
RTL regression and `make -C test` for the external-pin startup smoke test.
See [verification](verification.md) for measured area and remaining signoff work.

## External hardware

- Standalone ILI9341 four-wire SPI module with 3.3 V logic, 2.8″ or 3.2″.
- Six normally-open momentary buttons and 10 kΩ pull-down resistors.
- Matching Tiny Tapeout dev kit/chip breakout, or FPGA ASIC simulator.
- Suitable display/backlight power, common ground, and connection wires.

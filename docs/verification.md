# Verification and fit — Pacman, GF26g, 1×1

Target: **Tiny Tapeout GF 26g**, GF180MCU, **one 1×1 tile**.
Report date: 12 December 2026. This is a synthesis estimate and simulation report;
routed ASIC signoff and physical LCD bring-up are still outstanding.

## Measured area

Native Yosys 0.33 and ABC, flattened mapping to the public GF180
mcu7t5v0 TT / 25°C / 3.3 V library, using `scripts/synth.sh`:

| Measurement | Result |
| --- | ---: |
| Previous three-game design | 49,424.928 µm² |
| Pacman-only mapped cells | 1,425 |
| Pacman-only cell area | 31,064.2752 µm² |
| Reduction | 37.1% |
| Synthesis structural checks | 0 problems |
| Nominal published block envelope | 361.20 × 160.72 µm |
| Estimated core after VDD power gate and placement margins | 51,966.97 µm² |
| Estimated core utilization | 59.78% |
| Configured placement target | 60% |

**The synthesis estimate is now below the 60% target for a 1×1 tile.**
The estimated margin to that target is only 116 µm². Clock-tree
cells, taps, buffering and timing repair can consume it. This does **not** certify
that the final design fits or meets timing. The actual GF26g floorplan and
shuttle-pinned PDK must be used for the final build.

Geometry calculation uses the published GF mux generator: subtract 14.56 µm
VDD power-gate allocation, then 6.72 µm horizontal and 7.84 µm vertical placement
margins. It is a conservative planning estimate, not a routed report.

## Implementation changes

- Removed both paddle games, their renderer, serial gamepad decoder and all VGA
  timing modules. Pruned their constants, manifests, obsolete tests and previews.
- Dedicated Pacman engine retains movement, legal turns, ghost chase, pellets,
  teleport pickup priority, life loss, victory and restart semantics.
- Preserved coloured sprite masks, shading, directional mouth, ghost eyes and
  animated feet. Animation follows each character's movement rather than a
  separate counter. Stationary characters keep their current animation phase.
- Replaced game selection/text with a compact icon pause screen. Left/Menu
  resumes; Right starts a new session. Four directions and Start retain their pins.
- Shared the maze-wall decoder between gameplay and display. SPI waits before a
  pixel load while the engine uses it; no pause is inserted within an SPI byte.
  When ena=0, the decoder returns to the renderer and LCD output continues.
- Shared startup-delay timing with the 60 Hz tick, reused the LCD horizontal
  counter for initialization indexing, and serialized the six-bit palette
  directly into RGB565. This preserves the displayed colours.
- Used a 19-bit LFSR with a verified terminal to generate exactly one gameplay
  tick per 420,000 input clocks. Compacted engine phases and removed an unnecessary
  arithmetic pipeline register. Final timing still requires STA.

## Verification

The five portable RTL suites pass: full SPI initialization/frame ordering with
pixel-load stalls; UI/held buttons; Pacman integration with pause, new game,
restart and enable handling; 10,000 frames against an independent behavioural
reference; pellets/teleports and collision priority; directional mouth, shading,
ghost eyes and animated feet. Mid-update ena pause is explicitly checked.

The production-timer external-pin cocotb startup test also passed (1 test,
0 failures), checking reset, output enables, lives and the first SPI command.
Manifest source/pin checks and `git diff --check` passed.

The new Pacman playfield preview images are **pixel-identical** to the previous
colour revision for the same animation phases. Pause-screen icons are new.
The LFSR terminal was independently checked to first occur after 419,999 shifts,
giving a 420,000-clock tick period including the reload cycle.

Run `python3 test/run_checks.py`; `make -C test` runs the production-timer
external-pin startup test. The GF180 gate-level and precheck jobs remain enabled
in CI but have not been run against a routed netlist for this revision.

## Submission format and remaining gates

`info.yaml` remains schema version 6 and tiles `1x1`. All active sources are
listed explicitly. The top retains `tt_um_denzel_arcade` to preserve dev-kit
project identity. Standard Tiny Tapeout ports and six-button/LCD pin mapping
are unchanged. Clock is 25.2 MHz; the timing constraint is 39.682 ns.

The existing official GF template uses `ttgf26c` action tags with `gf180mcuD`;
these tags are retained. Confirm the GF26g portal's required template at submission.
LibreLane/OpenROAD and the full target PDK are not installed locally, so there
is no local GDS, placement, routing, DRC/LVS or final timing result.

Before fabrication: run the official GF26g GDS/precheck/gate-level workflow on
this revision and resolve any density or timing failures. Then verify the exact
ILI9341 module and buttons using the FPGA simulator. Full-screen SPI uploads
remain about 5 fps with live-state tearing possible, while gameplay runs at 60 Hz.

## Sources

- [GF template](https://github.com/TinyTapeout/ttgf-verilog-template/blob/main/.github/workflows/gds.yaml)
- [GF mux geometry](https://github.com/TinyTapeout/tt-multiplexer/blob/main/cfg/gf180mcuD.yaml)
- [Mux block geometry code](https://github.com/TinyTapeout/tt-multiplexer/blob/main/py/tt/elements.py)
- [Tiny Tapeout FAQ](https://tinytapeout.com/faq/)
- [ILI9341 datasheet](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf)

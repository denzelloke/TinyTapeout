# Verification and fit — five-level Pacman, GF26g, 1×1

Target remains **Tiny Tapeout GF 26g**, GF180MCU, **one 1×1 tile**.
Report date: 12 December 2026. The previous revision passed the official build;
that result does not certify the changed RTL. Fresh physical validation is pending.

## Current implementation

- Five speed settings use four thermometer-coded level bits and one shared
  three-bit cadence counter. No multipliers, division or extra maze storage.
- A five-bit decimal counter scores each previously present pellet once, 00–16.
  The two digits share a small segment decoder with the yellow level selector.
  White 12×20 score digits sit below the maze; no framebuffer or font ROM is added.
- Changing difficulty resets the entire session. Opening/closing the menu alone
  preserves it. Existing six-button and LCD pin assignments are unchanged.
- Colour, shading, directional mouth and animated ghost feet remain. Sprite
  coordinate bounds are factored before local shape tests to reduce logic.
- The LCD initialization table treats indices beyond 34 as unreachable. The
  sequencer is tested to issue exactly the same initialization and frame bytes.
- Tile size, placement target (60%) and clock constraint (39.682 ns) are unchanged.

## Local synthesis estimate

Native Yosys 0.33 / ABC with the complete GF180 mcu7t5v0 TT / 25°C / 3.3 V
library, using `scripts/synth.sh`:

| Revision | Cell area |
| --- | ---: |
| Approved Pacman-only baseline, local mapping | 31,064.2752 µm² |
| Five levels and numeric score, local mapping | 32,030.1632 µm² |
| Increase | 965.888 µm² (3.11%) |
| Actual baseline core area from official build | 51,967 µm² |
| New mapped area / baseline core | 61.64% |

Local structural checks report zero problems. This estimate exceeds the 60%
placement target; that target is not the tile's geometric area limit. Placement,
routing, repair and timing must be checked on this revision before fabrication.
Do not treat local synthesis as routed signoff.

## Approved baseline evidence

GitHub GDS run **48841378343**, commit
`6d5e7d7a54224c1082c35fe966fcccee3666bb44`, completed successfully.
Downloaded reports show core area 51,967 µm², synthesis area 30,860.1216 µm²,
zero final route/Magic DRC errors, zero LVS errors and zero reported flow errors.
Final standard-cell utilization was 80.3194%, including physical implementation
cells; this is a different metric from the initial placement target.

Despite the successful workflow, its worst slow-corner setup slack was
**−5.7986 ns** at the 39.682 ns constraint. Therefore a green workflow alone is
not proof of timing closure at every corner. The changed design needs its own
routed report, including explicit review of setup/hold slack.

## Functional checks

Seven portable RTL suites cover every score 00–16 and level numeral, actual
movement rates, full SPI initialization and 76,800-pixel ordering, held controls,
level change/reset, menu pause, mid-update enable pause, restart, 50,000 combined
frames against an independent gameplay/score model, pellet/teleport collision
priority, and sprite details. The production-timer cocotb startup test checks
reset, enables, lives and the first SPI command. See `test/README.md`.

One million randomized renderer vectors matched the approved renderer exactly,
including animation phases, shading and coordinate boundaries. Preview images
are generated from the RTL, with the new score and selector.

## Reproduction and remaining gates

Run `python3 test/run_checks.py` and `make -C test`. For local mapping, supply
`YOSYS`, `ABC` and a complete GF180 liberty file to `scripts/synth.sh`.
The official GDS, precheck and gate-level workflows must pass for the final code,
with timing reports reviewed separately. A physical ILI9341 module and human
playtesting are still needed to verify wiring and difficulty balance.

The manifest retains schema 6, `tiles: 1x1`, standard TT ports and the existing
`tt_um_denzel_arcade` identity. The existing official GF workflow action tags
and GF180 PDK target remain unchanged.

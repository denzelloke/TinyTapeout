Arcade RTL and tests adapted from Calin's https://github.com/calincalin644/3-in-1arcade
commit 699b0b55f0662768d0901d54c2c87261080ef826 under Apache-2.0 (see LICENSE).
The current integration is Pacman-only for a standalone ILI9341 SPI display,
with six direct button inputs and animated shaded sprites. The top module remains
`tt_um_denzel_arcade`; the clock is 25.2 MHz. Paddle games and VGA implementation
have been removed. The independent Pacman test reference preserves upstream
behaviour for comparison.

See docs/io-assembly.md for current connections and controls, and
docs/verification.md for GF26g 1×1 synthesis estimates and remaining signoff work.

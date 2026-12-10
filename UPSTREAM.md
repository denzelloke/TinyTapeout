Arcade RTL and tests adapted from Calin's https://github.com/calincalin644/3-in-1arcade
commit 699b0b55f0662768d0901d54c2c87261080ef826 under Apache-2.0 (see LICENSE).
Local integration renames the top module to tt_um_denzel_arcade and retains the workshop process configuration.
Clock: 25.2 MHz. VGA now uses uio[7:0]; uo displays lives.
Select ui[7],ui[3] during reset: 00 Breakout, 01 Pong versus CPU, 11 maze.
ui[0]/ui[1]: left/right; ui[2]: launch (maze vertical modifier).
The upstream helper and FPGA build are not installed here; use direct inputs and reset for selection.
Run RTL tests with make -C test in an environment with Icarus and test/requirements.txt installed.
Workshop process and tile fit are unconfirmed. No local hardening, DRC/LVS, or timing signoff has been performed.

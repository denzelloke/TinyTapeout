# Tiny Tapeout colour Pacman

Pacman for a standalone ILI9341 SPI TFT, with six external buttons, shaded
sprites, a directional animated mouth, ghost eyes and moving feet, five difficulty settings and an on-screen 00–16 score.
Target: **Tiny Tapeout GF 26g, one 1×1 tile**, running at **20 MHz**.

- [IO and assembly](docs/io-assembly.md)
- [Game rules](docs/info.md)
- [Verification and area estimate](docs/verification.md)
- [Difficulty menu preview](docs/previews/menu.png)
- [Sprite animation preview](docs/previews/pacman.gif)

Run `python3 test/run_checks.py` for RTL regression. Full-screen uploads run at
about 4 fps; gameplay remains 60 Hz. Physical LCD testing and routed ASIC
signoff are required before fabrication.

Press **Menu** to pause and choose difficulty: **Up** increases it, **Down**
decreases it, and **Start** or **Menu** closes the selector. Changing difficulty
resets the score, pellets and lives. Release the buttons, then press Start to play.
Each pellet scores one point; losing a life preserves the score.

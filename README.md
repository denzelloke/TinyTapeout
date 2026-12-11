# Tiny Tapeout colour Pacman

Pacman for a standalone ILI9341 SPI TFT, with six external buttons, shaded
sprites, a directional animated mouth, ghost eyes and moving feet.
Target: **Tiny Tapeout GF 26g, one 1×1 tile**.

- [IO and assembly](docs/io-assembly.md)
- [Game rules](docs/info.md)
- [Verification and area estimate](docs/verification.md)
- [Pause screen preview](docs/previews/menu.png)
- [Sprite animation preview](docs/previews/pacman.gif)

Run `python3 test/run_checks.py` for RTL regression. Full-screen uploads run at
about 5 fps; gameplay remains 60 Hz. Physical LCD testing and routed ASIC
signoff are required before fabrication.

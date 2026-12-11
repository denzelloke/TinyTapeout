# IO and assembly — SPI colour Pacman

This document describes the current RTL for the user's **Tiny Tapeout GF 26g**
project, with a **1×1 tile** allocation. A fabricated chip must
contain this revision; an older ASIC cannot be reprogrammed.

## Parts

- Tiny Tapeout dev kit with the matching GF26g chip breakout, or FPGA ASIC simulator.
- Standalone **ILI9341 SPI TFT**, 2.8″ or 3.2″, 240×320 pixels, usable in landscape.
  Choose a module exposing SCK, SDI/MOSI, CS, DC, RESET, supply and ground.
  It must accept **3.3 V logic**. A board with an integrated ESP32 is unnecessary.
- Six normally-open momentary push buttons: Left, Right, Up, Down, Start, Menu.
- Six 10 kΩ resistors, wires, breadboard or passive button PCB, optional enclosure.
- Power for the LCD and backlight as specified by the exact module.

Touch and microSD are unused. Module names and connector numbering vary: wire
by the signal names below, checking the actual board's labelled pinout. Do not
infer a module's pin order from another seller's photo.

## Button inputs: INPUT header

| ASIC input | Button | In game | In menu |
| --- | --- | --- | --- |
| ui[0] | Left | Move left | Back/resume |
| ui[1] | Right | Move right | Start a fresh Pacman session |
| ui[2] | Up | Pacman up | Unused |
| ui[3] | Down | Pacman down | Unused |
| ui[4] | Start | Start / restart | Unused |
| ui[5] | Menu | Open menu and pause | Close menu and resume |
| ui[6:7] | None | Unused; tie low | Unused |

Each input is active high. Wire each button as:

```text
3.3 V ── normally-open button ──┬── ui[n]
                               │
                              10 kΩ
                               │
                              GND
```

Use a common ground. Keep **all INPUT DIP switches OFF** while external buttons
are connected. Disable microcontroller driving of these input pins (manual-input
mode). Never connect a button to 5 V.
On four-legged tactile switches two legs may already be internally joined;
check continuity to choose contacts that connect only while pressed.

All inputs have two synchronizer stages. Directions are sampled as levels at
60 Hz; Start and Menu are debounced using two matching 60 Hz samples. Allow
about 70 ms for action presses/releases. Hold a
direction to move; menu actions trigger once per press. Pacman direction priority is Left, Right, Up, Down.
Up/Down are now dedicated inputs: no Launch modifier is needed.

## LCD connections: BIDIR header

| ASIC signal | LCD label | Direction |
| --- | --- | --- |
| uio[0] | SCK / CLK | ASIC → display |
| uio[1] | SDI / MOSI / DIN | ASIC → display |
| uio[2] | CS / CSX | ASIC → display; active low |
| uio[3] | DC / D-C / RS | ASIC → display |
| uio[4] | RESET / RST | ASIC → display; active low |
| uio[5:7] | Unconnected | High impedance inputs |
| GND | GND | Common ground |
| Supply | VCC | Follow the module's supply specification |

Leave SDO/MISO disconnected; this design writes without reading. A module may
accept 5 V on VCC through an onboard regulator while requiring 3.3 V on every
signal: power voltage and logic voltage are distinct. Connect LED/BL using the
module's documented backlight circuit. **Do not power a backlight from an ASIC
GPIO.** Check the dev kit supply budget against the module's specified current;
use a suitable regulated supply with common ground if needed.

The module must be strapped for **four-wire SPI**, not parallel MCU or RGB mode.
Only the listed LCD module connects to the bidirectional header.
Leave the dev kit microcontroller pins connected to these LCD signals as inputs.

## Remaining signals

- clk: **25.2 MHz**; synchronous active-low rst_n reset, clock running during reset.
- ena: supplied by the dev kit; low pauses gameplay/UI while LCD output continues.
- OUTPUT drives the onboard seven-segment lives indicator: uo[0]=top (3 lives),
  uo[6]=middle (2–3), uo[3]=bottom (1–3). Other outputs are low.
- `uio_oe=0x1f`: only LCD signals 0–4 are outputs.
- There is no direct BOOT-button handler in this RTL; use the external Start button.

## First power-up and use

1. With power off, connect common ground, buttons and LCD using the tables.
2. Set INPUT DIPs OFF, select this project in the dev kit, enable manual inputs,
   set 25.2 MHz and release reset after several clock cycles.
3. LCD initialization takes about **0.55–0.57 seconds**, then the pause screen is drawn.
4. The pause screen shows two arrow cards and yellow pause bars. **Right** begins
   a fresh Pacman session; **Left** or **Menu** resumes the current session.
   On first boot either route leads to Pacman's ready state.
5. Release all buttons, then press **Start** to play. A cyan play triangle marks
   the ready state. Menu pauses gameplay. Up/Down do nothing in the pause screen.
6. After losing a life, release and press Start to play again. At an end state,
   press Start to restore three lives, release, then press again to play.
   A red cross marks game over; a yellow trophy marks victory. The original
   red/green central status bars remain visible.

LCD setup: SPI mode 0, MSB first, **6.3 MHz** at the intended clock; RGB565;
MADCTL=0x28 (landscape, BGR), column range 0–319, page range 0–239.
The driver sends hardware reset, software reset, power/VCOM and frame/display
configuration, RGB565 selection, sleep-out and display-on with reset waits of eight 60 Hz ticks and software/sleep-out waits of nine ticks. A blank, mirrored or wrong-colour display requires checking the
exact module controller, straps and initialization before fabrication.

## Performance and validation limits

Gameplay updates at 60 Hz. Full-screen SPI uploads take about **201 ms**
(about **5 frames/s**). The engine is independent of LCD transfer, so movement
stays at the original speed but is displayed at a lower frame rate. Graphics are generated
from live state without a framebuffer; moving objects or menu transitions can
tear during an upload. Mouth and feet animate with movement, but this is not a 60 fps display.
Faster visual updates would require region-based drawing or a different interface.

This wiring and RTL have simulation coverage, but the chosen physical module,
board power budget, pin orientation and GF26g routed design still need validation.

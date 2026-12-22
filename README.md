# DOSMAN — a Tandy 1000-era side-scrolling platformer

A 2D side-scrolling platformer that *sounds and looks* like it escaped from a
1987 Tandy 1000.

**This repo contains two implementations of the same game:**

1. **The DOS build** — NASM-assembled 8086 code for the Tandy 1000: video
   mode 9h (320×200, 16 colors, 32 KB 4-bank-interleaved VRAM), the SN76489
   programmed at I/O port `C0h`, keyboard via an INT 09h hook, and game logic
   synced to the CRT retrace at ~20 Hz. All sprites, tiles, music, and maps
   are generated into `.inc` files by `tools/genassets.js`.
2. **The web prototype** (repo root) — a browser version used to design the
   game and tune the physics before the assembly port.

## Screenshots

These screenshots show the **browser prototype** at the Tandy 320×200 pixel
resolution, scaled up with nearest-neighbor filtering. They are not captures
of the DOS build.

| Title screen | Green Hills gameplay |
|---|---|
| ![DOSMAN title screen](screenshots/dosman-title.png) | ![Green Hills gameplay](screenshots/dosman-gameplay.png) |

### Caverns of Doom

![Caverns of Doom gameplay](screenshots/dosman-caverns.png)

## The DOS version (the main event)

```
dosman.asm     — entry point, INT 09h hook, main loop, state machine, HUD
video.asm      — mode 9h renderer: line offsets, tile/sprite blitters, text
music.asm      — SN76489 driver, step sequencer, SFX event queue
play.asm       — 20 fps physics (12.4 fixed point), player, slimes, pickups
tools/genassets.js — generates gen/*.inc from pixel art, levels, note data
tools/cap2png.py   — decodes a captured Tandy frame buffer into a PNG
```

Build and run (requires [NASM](https://www.nasm.us/) and
[DOSBox](https://dosbox-staging.github.io/)):

```
nasm -f bin dosman.asm -o DOSMAN.COM
dosbox -machine tandy -c "mount c ." -c "c:" -c "DOSMAN.COM" -exit
```

`machine = tandy` matters — DOSBox then emulates the Tandy 1000's video and
3-voice sound hardware, which is what the program talks to directly.

`DOSMAN.COM C` runs a headless self-test: 400 logic ticks, then dumps the
frame buffer to `DOSCAP.RAW` (decode with `tools/cap2png.py`). The whole
rendering pipeline was developed and verified this way without touching a GUI.

Controls: `←`/`→` run, `Space` jump (hold for height), `M` mute, `R` restart,
`Esc` quit.

## The web prototype

Open `index.html` in any modern browser (double-clicking works — no server
needed). Same game, same chip: every sound comes from an SN76489 emulated in
`audio.js`; the soundtrack in `music.js` is the same three-voice arrangement
the assembly version plays.

## What makes it "Tandy"

| Thing | How it's done |
|---|---|
| **320×200, 16 colors** | The canvas renders at true Tandy resolution with the Tandy 16-color palette, integer-scaled up (2×/3×/4×) with nearest-neighbor. |
| **Sound chip** | `audio.js` is a cycle-accurate-in-spirit SN76489 emulator: three tone generators with 10-bit frequency dividers, 16-step 2 dB-per-step volume ladder, and a 15-bit LFSR noise channel (periodic/white modes) — exactly the PCjr/Tandy register model. |
| **Music** | A step sequencer that programs the chip the way a real Tandy game did: one voice plays the lead, one the bass line, one the arpeggio/harmony, and the noise channel is the drum kit (periodic "kick", white "snare/hat"). Notes are quantized to the chip's real frequency dividers, so the tuning is authentically slightly-off. |
| **Sound effects** | Written at the register level: jump = fast pitch sweep on voice 2, coin = two-note blip on voice 3, stomp = white-noise burst, death = descending three-voice "wah wah waaah". |
| **Feel** | Fixed 60 Hz update, tile-based collision, coyote time and jump buffering — the good parts of late-80s platformers, none of the jank. |

## The game

- **World**: side-scrolling levels built from tile maps (16×16 tiles, two
  levels: *Green Hills* and *Caverns of Doom*).
- **Enemies**: patrolling slimes (stompable), spike pits, and moving platforms.
- **Pickups**: crystals (score) and hearts (extra lives).
- **Checkpoint flags** partway through each level.

## Repository layout

```
index.html    — web prototype shell
audio.js      — SN76489 chip emulation (web)
music.js      — web step-sequencer + the soundtrack as note data
levels.js     — tile maps & level definitions (shared source of truth)
game.js       — web game loop, physics, entities, rendering, SFX
dosman.asm    — the real thing: 8086 assembly for the Tandy 1000
video.asm     — Tandy mode 9h renderer (included by dosman.asm)
music.asm     — SN76489 driver + sequencer (included)
play.asm      — fixed-point game logic (included)
gen/*.inc     — generated: tiles, sprites, font, music, maps (do not edit)
tools/        — asset generator + frame-buffer decoder
DOSMAN.COM    — assembled DOS binary
```

## Status of the DOS version

The emulator-verified pieces: video mode 9h setup, the 4-bank VRAM blit,
tile/sprite rendering, PSG music and SFX, keyboard hook, physics, level load,
pickup/flag logic — all exercised headlessly through the capture harness.
Known rough edges at time of writing: HUD text has gaps, a couple of entity
draws can paint stray pixels, and the game has been verified in DOSBox but not
yet on real Tandy hardware. Issues and PRs welcome — especially a screenshot
from real iron.

## License

MIT — see [LICENSE](LICENSE).

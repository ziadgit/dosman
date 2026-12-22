# DOSMAN — a Tandy 1000-era side-scrolling platformer

A 2D side-scrolling platformer that *sounds and looks* like it escaped from a
1987 Tandy 1000: chunky 320×200 16-color graphics and a real
**SN76489** 3-voice square-wave + noise sound chip emulated live in your
browser — the same chip the Tandy 1000's "3-voice" sound used.

No frameworks, no build step, no assets. Every graphic is drawn as pixels,
every sound is synthesized from the chip's registers, and the music is a
note-by-note sequencer written like a BASIC `SOUND`/`PLAY` listing from 1987.

## Play it

Open `index.html` in any modern browser (double-clicking the file works —
no server required). Click or press a key once to unlock audio.

```
←/→ or A/D ..... run
Space / ↑ / W .. jump (variable height: hold to jump higher)
M .............. mute/unmute the PSG
R .............. restart level
```

Collect all the crystals, bounce on slimes, ride the moving platforms,
avoid the spikes, and reach the flag. Touch the hazards and you restart
from the checkpoint — with a suitably mournful three-voice jingle.

## What makes it "Tandy"

| Thing | How it's done |
|---|---|
| **320×200, 16 colors** | The canvas renders at true Tandy resolution with the Tandy 16-color palette, integer-scaled up (2×/3×/4×) with nearest-neighbor. |
| **Sound chip** | `audio.js` is a cycle-accurate-in-spirit SN76489 emulator: three tone generators with 10-bit frequency dividers, 16-step 2 dB-per-step volume ladder, and a 15-bit LFSR noise channel (periodic/white modes) — exactly the PCjr/Tandy register model. |
| **Music** | A step sequencer that programs the chip the way a real Tandy game did: one voice plays the lead, one the bass line, one the arpeggio/harmony, and the noise channel is the drum kit (periodic "kick", white "snare/hat"). Notes are quantized to the chip's real frequency dividers, so the tuning is authentically slightly-off. |
| **Sound effects** | Written at the register level: jump = fast pitch sweep on voice 2, coin = two-note blip on voice 3, stomp = white-noise burst, death = descending three-voice "wah wah waaah". |
| **Feel** | Fixed 60 Hz update, tile-based collision, coyote time and jump buffering — the good parts of late-80s platformers, none of the jank. |

## The game

- **World**: side-scrolling levels built from tile maps (16×16 tiles on a
  40×12.5-screen Tandy canvas).
- **Enemies**: patrolling slimes (stompable), spike pits, and crumbling
  timing challenges via moving platforms.
- **Pickups**: crystals (score) and hearts.
- **Checkpoint flags** halfway through each level.

## Repository layout

```
index.html    — page shell, canvas setup, scaler, title screen
audio.js      — SN76489 chip emulation (ScriptProcessor, no dependencies)
music.js      — step-sequencer + the soundtrack as note data
levels.js     — tile maps & level definitions
game.js       — game loop, physics, entities, rendering, SFX
README.md     — this file
```

## Why not a real .EXE?

This is a faithful *simulation* of the Tandy experience that runs anywhere —
no DOSBox required. The game logic, tile sizes, palette and chip programming
are all written as if for the real machine, so a port to actual DOS
(Open Watcom / Turbo C + direct SN76489 register writes at ports
`C0h`/`A0h`) is very plausible. Contributions welcome.

## License

MIT — see [LICENSE](LICENSE).

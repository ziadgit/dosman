// music.js — a 1/8-note step sequencer for the SN76489.
// Four channels, programmed like a 1987 BASIC listing:
//   voice 0: lead    voice 1: bass    voice 2: arp/harmony    voice 3: noise (drums)
// SFX may "steal" voice 2 (see game.js) — real Tandy games stole timer channels too.

const NOTE = (() => {
  const names = { C: 0, 'C#': 1, D: 2, 'D#': 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, A: 9, 'A#': 10, B: 11 };
  return (name) => {
    const m = /^([A-G]#?)(-?\d)$/.exec(name);
    if (!m) return 0;
    return 440 * Math.pow(2, (names[m[1]] + (parseInt(m[2], 10) + 1) * 12 - 69) / 12);
  };
})();

// Songs: strings split on whitespace, one token per 1/8 step. "." = rest.
const SONGS = {
  overworld: {
    bpm: 138,
    lead: `C5 . E5 . G5 . E5 . F5 A5 G5 . E5 C5 D5 .
           D5 . F5 . A5 . F5 . E5 G5 F5 . D5 B4 C5 .
           C5 . E5 . G5 . E5 . F5 A5 G5 . E5 C5 D5 .
           G5 F5 E5 . D5 . B4 . C5 . C5 G4 E4 G4 C5 .`.split(/\s+/),
    bass: `C3 . G3 C3 . G3 C3 G3 F3 . C4 F3 . C4 F3 C4
           G3 . D4 G3 . D4 G3 D4 E3 . B3 E3 . B3 E3 B3
           C3 . G3 C3 . G3 C3 G3 F3 . C4 F3 . C4 F3 C4
           G3 . D4 G3 . D4 G3 D4 C3 G3 C3 . G3 C3 .`.split(/\s+/),
    arp: `. . E4 G4 . . C4 E4 . . A4 C5 . . F4 A4
          . . D4 F4 . . B3 D4 . . G3 B3 . . G3 B3
          . . E4 G4 . . C4 E4 . . A4 C5 . . F4 A4
          . . B3 D4 . . G3 B3 . . E4 G4 . . C4 E4`.split(/\s+/),
    drums: `K . H . S . H . K H S . K . H S
            K . H . S . H . K H S . K S H .`.split(/\s+/),
  },
  underground: {
    bpm: 116,
    lead: `A4 . . C5 . . B4 . A4 . . E4 . . . .
           F4 . . A4 . . G4 . E4 . . . . . . .
           A4 . . C5 . . B4 . A4 . . E5 . D5 . C5
           B4 . . G4 . . E4 . . . . . . . . .`.split(/\s+/),
    bass: `A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 A2 A2 . A2
           F2 F2 . F2 F2 F2 . F2 E2 E2 . E2 E2 E2 . E2
           A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 A2 A2 . A2
           G2 G2 . G2 G2 G2 . G2 E2 E2 . E2 E2 E2 . E2`.split(/\s+/),
    arp: `. . E4 . . . E4 . . . A4 . . . A4 .
          . . F4 . . . F4 . . . G4 . . . G4 .
          . . E4 . . . E4 . . . C5 . . . C5 .
          . . D4 . . . B3 . . . E4 . . . E4 .`.split(/\s+/),
    drums: `K . . H S . . H K . . H S . H .
            K . . H S . . H K H . H S . H .`.split(/\s+/),
  },
  title: {
    bpm: 120,
    lead: `G4 . C5 . E5 . G5 . F5 . E5 . D5 . . .
           B4 . D5 . F5 . A5 . G5 . F5 . E5 . . .
           C5 . E5 . G5 . B5 . A5 . G5 . E5 . . .
           D5 . F5 . A5 . C5 . G5 . E5 . C5 . . .`.split(/\s+/),
    bass: `C3 . . G3 . . C3 . F3 . . C4 . . F3 .
           G3 . . D4 . . G3 . C4 . . G3 . . C4 .
           C3 . . G3 . . C3 . F3 . . C4 . . F3 .
           G3 . . B3 . . G3 . C4 . . G3 . . C4 .`.split(/\s+/),
    arp: `. . . . E4 G4 . . . . . . C4 F4 . . . . . . C4 E4 . . . . . . G3 B3 . .
          . . . . D4 F4 . . . . . . B3 D4 . . . . . . G3 C4 . . . . . . E4 G4 . .`.split(/\s+/),
    drums: `K . H . S . H . K H S . K . H S
            K . H . S . H . K H S H K S H .`.split(/\s+/),
  },
};

const MUSIC = {
  song: null, name: '', step: 0, acc: 0, playing: false, muted: false,

  play(name) {
    const s = SONGS[name];
    if (!s) return;
    this.song = s; this.name = name;
    this.step = 0; this.acc = 0; this.playing = true;
  },
  stop() { this.playing = false; PSG.silence(); },
  toggleMute() { this.muted = !this.muted; if (this.muted) PSG.silence(); return this.muted; },

  update(dt, sfxLock) {
    if (!this.playing || !this.song || this.muted) return;
    const stepDur = 30 / this.song.bpm; // 1/8 note
    this.acc += dt;
    while (this.acc >= stepDur) {
      this.acc -= stepDur;
      this.tick(this.step, sfxLock);
      this.step = (this.step + 1) % this.song.lead.length;
    }
    // envelopes: let notes ring ~85% of the step, then release
    this.ring = this.ring || {};
  },

  tick(i, sfxLock) {
    const s = this.song, t = i % s.lead.length;
    const dur = 30 / s.bpm;
    const note = (ch, tok) => {
      if (tok && tok !== '.') { PSG.setTone(ch, NOTE(tok)); PSG.setVol(ch, 15 - (ch === 0 ? 4 : ch === 1 ? 5 : 7)); }
      else PSG.setVol(ch, 0);
    };
    note(0, s.lead[t]);
    note(1, s.bass[t]);
    if (sfxLock && sfxLock() > 0) PSG.setVol(2, 0); // SFX stole our voice — duck politely
    else note(2, s.arp[t]);
    // noise channel = drums
    const d = s.drums[t];
    if (d === 'K') { PSG.setNoise(false, 3); PSG.setNoiseVol(15 - 3); }
    else if (d === 'S') { PSG.setNoise(true, 1); PSG.setNoiseVol(15 - 4); }
    else if (d === 'H') { PSG.setNoise(true, 0); PSG.setNoiseVol(15 - 7); }
    else PSG.setNoiseVol(0);
  },
};
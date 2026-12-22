// SN76489 (Tandy 1000 / PCjr sound chip) emulation: 3 square voices + 1 noise voice.
// Output is generated sample-by-sample in a ScriptProcessor, like the real chip.
(function () {
  const CLOCK = 3579545;
  // 2dB per step attenuation, 15 = off
  const VOL = [];
  for (let i = 0; i < 16; i++) VOL[i] = i === 15 ? 0 : Math.pow(10, -0.1 * i);

  const chip = {
    tone: [1, 1, 1],       // 10-bit dividers
    att: [15, 15, 15, 15], // attenuation
    noiseCtl: 4,           // bit2 = white, bits0-1 = rate
    cnt: [0, 0, 0, 0],
    out: [1, 1, 1, 1],
    lfsr: 0x8000,
    ctx: null, node: null, master: null, ready: false,
  };

  function noiseDiv() {
    const r = chip.noiseCtl & 3;
    return r === 3 ? Math.max(1, chip.tone[2]) * 1 : (0x10 << r);
  }

  function step(dt) { // dt in chip ticks (CLOCK/16 per base tick)
    for (let c = 0; c < 3; c++) {
      chip.cnt[c] -= dt;
      const d = Math.max(1, chip.tone[c]);
      while (chip.cnt[c] <= 0) { chip.cnt[c] += d; chip.out[c] ^= 1; }
    }
    chip.cnt[3] -= dt;
    const nd = noiseDiv();
    while (chip.cnt[3] <= 0) {
      chip.cnt[3] += nd;
      chip.out[3] ^= 1;
      if (chip.out[3]) {
        const white = chip.noiseCtl & 4;
        const fb = white ? ((chip.lfsr ^ (chip.lfsr >> 1)) & 1) : (chip.lfsr & 1);
        chip.lfsr = (chip.lfsr >> 1) | (fb << 14);
      }
    }
  }

  function sample() {
    let s = 0;
    for (let c = 0; c < 3; c++) s += (chip.out[c] ? 1 : -1) * VOL[chip.att[c]];
    s += ((chip.lfsr & 1) ? 1 : -1) * VOL[chip.att[3]];
    return s * 0.18;
  }

  function init() {
    if (chip.ready) return;
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    chip.ctx = new AC();
    const sr = chip.ctx.sampleRate;
    const ticksPerSample = (CLOCK / 16) / sr;
    chip.node = chip.ctx.createScriptProcessor(1024, 0, 1);
    chip.node.onaudioprocess = (e) => {
      const out = e.outputBuffer.getChannelData(0);
      for (let i = 0; i < out.length; i++) {
        // sub-step for decent square accuracy
        step(ticksPerSample * 0.5); const a = sample();
        step(ticksPerSample * 0.5); const b = sample();
        out[i] = (a + b) * 0.5;
      }
    };
    chip.master = chip.ctx.createGain();
    chip.master.gain.value = 0.8;
    chip.node.connect(chip.master);
    chip.master.connect(chip.ctx.destination);
    chip.ready = true;
  }

  function resume() { init(); if (chip.ctx && chip.ctx.state !== 'running') chip.ctx.resume(); }

  const hzToDiv = (hz) => Math.max(1, Math.min(1023, Math.round(CLOCK / (32 * hz))));

  // ---- Public chip API (Hz + 0..15 volume where 15 = loudest) ----
  const PSG = {
    resume,
    muted: false,
    setTone(ch, hz) { chip.tone[ch] = hzToDiv(hz) * 2; }, // *2: our tick is CLOCK/16, divider period = 2*n ticks per half cycle
    setVol(ch, v) { chip.att[ch] = PSG.muted ? 15 : 15 - Math.max(0, Math.min(15, Math.round(v))); },
    setNoise(white, rate) { // rate 0..2 fixed, 3 = follow tone 2
      const nc = (white ? 4 : 0) | rate;
      if (nc !== chip.noiseCtl) { chip.noiseCtl = nc; chip.lfsr = 0x8000; }
    },
    setNoiseVol(v) { chip.att[3] = PSG.muted ? 15 : 15 - Math.max(0, Math.min(15, Math.round(v))); },
    silence() { for (let i = 0; i < 4; i++) chip.att[i] = 15; },
    toggleMute() { PSG.muted = !PSG.muted; if (PSG.muted) PSG.silence(); return PSG.muted; },
  };
  window.PSG = PSG;
})();

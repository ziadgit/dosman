#!/usr/bin/env node
// genassets.js — builds NASM include files from pixel art, level maps and music data.
// Emits: gen/tiles.inc, gen/sprites.inc, gen/font.inc, gen/music.inc, gen/maps.inc
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '..', 'gen');
fs.mkdirSync(OUT, { recursive: true });

// ---------- palette (Tandy RGBI) ----------
const PAL = { k: 0, b: 1, g: 2, c: 3, r: 4, m: 5, o: 6, G: 7, d: 8, B: 9, s: 10, C: 11, R: 12, M: 13, y: 14, w: 15, '.': null };

function pack4bpp(rows) { // rows: array of strings, one char per nibble; '.' = transparent
  return rows.map(r => {
    const out = [];
    for (let i = 0; i < r.length; i += 2) {
      const a = r[i] === undefined ? '.' : r[i], b = r[i + 1] === undefined ? '.' : r[i + 1];
      const pa = PAL[a] === null || PAL[a] === undefined ? null : PAL[a];
      const pb = PAL[b] === null || PAL[b] === undefined ? null : PAL[b];
      out.push([pa, pb]);
    }
    return out; // array of [hi, lo] where null = transparent nibble
  });
}

function emitTiles(rows, label) { // rows: array of strings 16 chars wide, '.' = transparent? no—tiles are opaque; '.' in tiles means color k
  const packed = pack4bpp(rows.map(r => r.padEnd(16, '.')));
  // interleave: even tile rows first (they land in bank 0 when tile y is even), then odd
  const even = packed.filter((_, i) => i % 2 === 0), odd = packed.filter((_, i) => i % 2 === 1);
  let s = `${label}:\n`;
  const line = (pairs) => '  db ' + pairs.map(([hi, lo]) => '0x' + (((hi ?? 0) << 4) | (lo ?? 0)).toString(16).padStart(2, '0')).join(',');
  for (let j = 0; j < 8; j++) s += '  ; even row ' + j * 2 + ' ' + line(even[j].map(p => p)).replace('0x', '0x') + '\n' || '';
  return s;
}

// tiles are OPAQUE: transparent nibbles in tile art render as color 0 (black)
function emitTile(rows, label) {
  const packed = pack4bpp(rows.map(r => r.padEnd(16, '.').slice(0, 16)));
  let s = `${label}:\n`;                 // sequential rows: 16 bytes per row, opaque
  packed.forEach(pairs => {
    s += '  db ' + pairs.map(([hi, lo]) => '0x' + (((hi ?? 0) << 4) | (lo ?? 0)).toString(16).padStart(2, '0')).join(',') + '\n';
  });
  return s + '\n';
}

// ---------- tile art ----------
const SKY = Array.from({ length: 16 }, () => '.'.repeat(16));
const GRASS = [
  '................',
  '..d.............', // sparse dark-green blades poking up
  '................',
  'ssssssssssssssss',
  'ssssssssssssssss',
  'ssssssssssssssss',
  'gggggggggggggggg',
  'gggggggggggggggg',
  'oooooooooooooooo',
  'ooooooooooooooo o'.replace(' ', 'o'),
  'ooooo..ooooooooo',
  'ooooooo..ooooooo',
  'ooooooooo..ooooo',
  'ooooo..ooooooooo',
  'oooooooo...ooooo',
  'ooooo..ooooooooo',
];
const DIRT = Array.from({ length: 16 }, (_, i) => {
  let r = 'oooooooooooooooo';
  if (i % 4 === 1) r = r.slice(0, 3 + (i % 7)) + '..' + r.slice(5 + (i % 7));
  if (i % 5 === 2) r = r.slice(0, 9) + '..' + r.slice(11);
  return r;
});
const BRICK = Array.from({ length: 16 }, (_, i) => {
  if (i === 0 || i === 8) return 'wwwwwwwwwwwwwwww';
  if (i === 7 || i === 15) return 'kkkkkkkkkkkkkkkk';
  const off = i < 8 ? 0 : 4;
  let r = 'RRRRRRRRRRRRRRRR';
  r = r.slice(0, (off + 3) % 16) + 'k' + r.slice((off + 3) % 16 + 1);
  if (i % 3 === 1) r = r.slice(0, 11) + 'R' + r.slice(12);
  return r;
});
const SPIKES = Array.from({ length: 16 }, (_, i) => {
  if (i >= 10) return 'dddddddddddddddd';
  const r = i, phase = r % 4; // four 4px-wide triangles
  let row = '';
  for (let t = 0; t < 4; t++) {
    const n = 3 - Math.min(3, (r + (t % 2)) % 4); // rows from base up
    for (let x = 0; x < 4; x++) row += (3 - Math.abs(x - 1.5) | 0) >= 3 - Math.min(3, r % 4) ? 'w' : '.';
    row = row.slice(0, 4 * t) + '    '.split('').map((_, x) => (Math.abs(x - 1.5) < 3 - Math.min(3, r % 4) + 0.5) ? 'w' : '.').join('') + row.slice(4 * t + 4);
  }
  return row;
});
// simpler correct spikes: rows 0..9, each row wider triangle
const SPIKES2 = Array.from({ length: 16 }, (_, i) => {
  if (i >= 10) return 'dddddddddddddddd';
  const h = i; // 0 top .. 9
  let row = '';
  for (let t = 0; t < 4; t++) {
    const half = 1.5, wid = h / 3.2; // grows down
    for (let x = 0; x < 4; x++) row += Math.abs(x - half) <= wid ? 'w' : '.';
  }
  return row;
});
const TILES = { 0: SKY, 1: GRASS, 2: DIRT, 3: BRICK, 4: SPIKES2 };

// ---------- sprites: color + pre-expanded mask, two parity variants (+flip) ----------
// Even variant: nibble 0 of the row = sprite pixel 0.
// Odd variant (_O): one leading transparent nibble so X&1==1 blits byte-aligned.
function emitVar(rows, label, pad) {
  const w = Math.max(...rows.map(r => r.length));
  const nibsW = w + (pad ? 1 : 0);
  const stride = Math.ceil(nibsW / 2);
  let s = `${label}:\n  dw ${stride}\n  dw ${rows.length}\n`;
  rows.forEach(r => {
    const nibs = [];
    if (pad) nibs.push(null);
    for (let i = 0; i < w; i++) { const c = r[i]; nibs.push(c === undefined || c === '.' || PAL[c] === undefined ? null : PAL[c]); }
    while (nibs.length % 2) nibs.push(null);
    const c = [], m = [];
    for (let b = 0; b < stride; b++) {
      const hi = nibs[2 * b] ?? null, lo = nibs[2 * b + 1] ?? null;
      c.push(((hi ?? 0) << 4) | (lo ?? 0));
      m.push((hi === null ? 0 : 0xF0) | (lo === null ? 0 : 0x0F));
    }
    s += '  db ' + c.join(',') + '\n  db ' + m.join(',') + '\n';
  });
  return s + '\n';
}
function emitSprite(rows, name) { // returns {even, odd, flipEven, flipOdd}
  const flip = rows.map(r => r.slice(0, Math.max(...rows.map(x => x.length))).split('').reverse().join(''));
  return emitVar(rows, name, 0) + emitVar(rows, name + '_O', 1)
       + emitVar(flip, name + '_F', 0) + emitVar(flip, name + '_FO', 1);
}
// font glyphs: mask-only sprites (color rows zeroed), 4x6, drawn solid at even X
function emitFontSprite() {
  let s = 'FONTSPR:\n';                    // chars 32..95, 18 bytes each
  for (let c = 32; c < 96; c++) {
    const g = FONT[String.fromCharCode(c)] || FONT[' '];
    s += `  dw 2\n  dw 6\n`;
    g.forEach(r => {
      let m = 0; for (let i = 0; i < 4; i++) if (r[i] !== '.') m |= 8 >> i;
      const mHi = (m & 0xC) ? 0xF0 : 0, mLo = (m & 0x3) ? 0x0F : 0;
      s += `  db 0,0\n  db 0x${mHi.toString(16)},0x${mLo.toString(16)}\n`;
    });
  }
  return s + '\n';
}

const PLAYER = (leg) => [ // 10 wide, 14 tall
  '..RRRR....',
  '..RRRRR...', // cap
  '.R...RRR..',
  '..........',
  '.wwwwww...',
  '.wwkww....',
  '.wwwwww...',
  '..........',
  '.BBBBBB...',
  '.BBBBBB...',
  '.BBBBBB...',
  '..........',
  leg === 0 ? '.bb..bb...' : '.bbb.bb...',
  leg === 0 ? '.bb..bb...' : '.bb..bb...',
];
const PLAYER_JUMP = [
  '..RRRR....',
  '..RRRRR...',
  '.R...RRR..',
  '..........',
  '.wwwwww...',
  '.wwkww....',
  '.wwwwww...',
  '..........',
  '.BBBBBB...',
  '.BBBBBB...',
  '.BBBBBB...',
  '..b..b....',
  '.b....b...',
  '..........',
];
const SLIME = (sq) => { // 12 wide, 10 tall
  const top = sq ? 2 : 1, base = sq ? 7 : 9;
  const rows = Array.from({ length: 10 }, () => '............');
  for (let y = top; y < base; y++) {
    const t = (y - top) / Math.max(1, base - top);
    const w = Math.round(2 + 4 * t); // widens downward
    for (let x = 0; x < w; x++) {
      rows[y][x + 2 - x] = 's';
      rows[y][3 + x] = 's';
    }
  }
  for (let x = 1; x < 11; x++) rows[base][x] = 's';
  for (let x = 1; x < 11; x++) rows[base - 1 < top ? top : base - 1][x] = rows[base - 1 < top ? top : base - 1][x] === '.' ? 's' : rows[base - 1 < top ? top : base - 1][x];
  rows[base][1] = 'g'; rows[base][10] = 'g';
  // eyes
  const ey = top + 2;
  rows[ey] = rows[ey].slice(0, 3) + 'k' + rows[ey].slice(4);
  rows[ey] = rows[ey].slice(0, 8) + 'k' + rows[ey].slice(9);
  return rows;
};

// ---------- font 4x6 ----------
const FONT = {
  A: ['.ww.', 'w..w', 'wwww', 'w..w', 'w..w', '....'],
  B: ['www.', 'w..w', 'www.', 'w..w', 'www.', '....'],
  C: ['.www', 'w...', 'w...', 'w...', '.www', '....'],
  D: ['www.', 'w..w', 'w..w', 'w..w', 'www.', '....'],
  E: ['wwww', 'w...', 'www.', 'w...', 'wwww', '....'],
  F: ['wwww', 'w...', 'www.', 'w...', 'w...', '....'],
  G: ['.www', 'w...', 'w..w', 'w..w', '.www', '....'],
  H: ['w..w', 'w..w', 'wwww', 'w..w', 'w..w', '....'],
  I: ['.ww.', '.w..', '.w..', '.w..', '.ww.', '....'],
  J: ['...w', '...w', '...w', 'w..w', '.ww.', '....'],
  K: ['w..w', 'w.w.', 'ww..', 'w.w.', 'w..w', '....'],
  L: ['w...', 'w...', 'w...', 'w...', 'wwww', '....'],
  M: ['w...w'.slice(0, 4), 'ww.w', 'w.ww' | 0, 'w..w', 'w..w', '....'],
  N: ['w..w', 'ww.w', 'w.ww', 'w..w', 'w..w', '....'],
  O: ['.ww.', 'w..w', 'w..w', 'w..w', '.ww.', '....'],
  P: ['www.', 'w..w', 'www.', 'w...', 'w...', '....'],
  Q: ['.ww.', 'w..w', 'w.ww', '.ww.', '...w', '....'],
  R: ['www.', 'w..w', 'www.', 'w.w.', 'w..w', '....'],
  S: ['.www', 'w...', '.ww.', '...w', 'www.', '....'],
  T: ['wwww', '.w..', '.w..', '.w..', '.w..', '....'],
  U: ['w..w', 'w..w', 'w..w', 'w..w', '.ww.', '....'],
  V: ['w..w', 'w..w', 'w..w', '.ww.', '.ww.', '....'],
  W: ['w..w', 'w..w', 'w.ww', 'ww.w', 'w..w', '....'],
  X: ['w..w', '.ww.', '.w..', '.ww.', 'w..w', '....'],
  Y: ['w..w', 'w..w', '.ww.', '.w..', '.w..', '....'],
  Z: ['wwww', '...w', '.ww.', 'w...', 'wwww', '....'],
  '0': ['.ww.', 'w.ww', 'w.w.', 'ww.w', '.ww.', '....'],
  '1': ['.w..', 'ww..', '.w..', '.w..', 'www.', '....'],
  '2': ['www.', '...w', '.ww.', 'w...', 'wwww', '....'],
  '3': ['www.', '...w', '.ww.', '...w', 'www.', '....'],
  '4': ['w..w', 'w..w', 'wwww', '...w', '...w', '....'],
  '5': ['wwww', 'w...', 'www.', '...w', 'www.', '....'],
  '6': ['.ww.', 'w...', 'www.', 'w..w', '.ww.', '....'],
  '7': ['wwww', '...w', '..w.', '.w..', '.w..', '....'],
  '8': ['.ww.', 'w..w', '.ww.', 'w..w', '.ww.', '....'],
  '9': ['.ww.', 'w..w', '.www', '...w', '.ww.', '....'],
  ' ': ['....', '....', '....', '....', '....', '....'],
  '-': ['....', '....', 'wwww', '....', '....', '....'],
  '(': ['..w.', '.w..', '.w..', '.w..', '..w.', '....'],
  ')': ['.w..', '..w.', '..w.', '..w.', '.w..', '....'],
  '!': ['.w..', '.w..', '.w..', '....', '.w..', '....'],
  '.': ['....', '....', '....', '....', '.w..', '....'],
  ':': ['....', '.w..', '....', '.w..', '....', '....'],
  '/': ['...w', '..w.', '.w..', 'w...', '....', '....'],
  '>': ['w...', '.w..', '..ww', '.w..', 'w...', '....'],
  'x': ['....', 'w..w', '.ww.', 'w..w', '....', '....'],
  '©': ['....', 'wwww', 'w..w', 'w..w', 'wwww', '....'],
};
function emitFont() {
  let s = 'FONT:\n';
  for (let c = 32; c < 96; c++) {
    const ch = String.fromCharCode(c), g = FONT[ch] || FONT[' '];
    s += `  ; '${ch}'\n  db ` + g.map(r => '0x' + ((r[0] !== '.' ? 8 : 0) | (r[1] !== '.' ? 4 : 0) | (r[2] !== '.' ? 2 : 0) | (r[3] !== '.' ? 1 : 0)).toString(16)).join(',') + '\n';
  }
  return s + '\n';
}

// ---------- music (note strings copied from the web prototype) ----------
const NOTE_FREQ = (() => {
  const names = { C: 0, 'C#': 1, D: 2, 'D#': 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, A: 9, 'A#': 10, B: 11 };
  return (n) => {
    const m = /^([A-G]#?)(-?\d)$/.exec(n); if (!m) return 0;
    return 440 * Math.pow(2, (names[m[1]] + (parseInt(m[2], 10) + 1) * 12 - 69) / 12);
  };
})();
const PERIOD = (f) => f ? Math.round(3579545 / (32 * f)) : 0; // 10-bit SN76489 period

const SONGS = {
  overworld: {
    bpm: 138,
    lead: `C5 . E5 . G5 . E5 . F5 A5 G5 . E5 C5 D5 . D5 . F5 . A5 . F5 . E5 G5 F5 . D5 B4 C5 . C5 . E5 . G5 . E5 . F5 A5 G5 . E5 C5 D5 . G5 F5 E5 . D5 . B4 . C5 . C5 G4 E4 G4 C5 .`.split(/\s+/).filter(x => x),
    bass: `C3 . G3 C3 . G3 C3 G3 F3 . C4 F3 . C4 F3 C4 G3 . D4 G3 . D4 G3 D4 E3 . B3 E3 . B3 E3 B3 C3 . G3 C3 . G3 C3 G3 F3 . C4 F3 . C4 F3 C4 G3 . D4 G3 . D4 G3 D4 C3 G3 C3 . G3 C3 .`.split(/\s+/).filter(x => x),
    arp: `. . E4 G4 . . C4 E4 . . A4 C5 . . F4 A4 . . D4 F4 . . B3 D4 . . G3 B3 . . G3 B3 . . E4 G4 . . C4 E4 . . A4 C5 . . F4 A4 . . B3 D4 . . G3 B3 . . E4 G4 . . C4 E4`.split(/\s+/).filter(x => x),
    drums: `K . H . S . H . K H S . K . H S K . H . S . H . K H S . K S H . K . H . S . H . K H S . K S H . K . H . S . H . K H S . K S H . K . H . S . H . K H S H K S H .`.split(/\s+/).filter(x => x),
  },
  underground: {
    bpm: 116,
    lead: `A4 . . C5 . . B4 . A4 . . E4 . . . . F4 . . A4 . . G4 . E4 . . . . . . . A4 . . C5 . . B4 . A4 . . E5 . D5 . C5 B4 . . G4 . . E4 . . . . . . . .`.split(/\s+/).filter(x => x),
    bass: `A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 F2 F2 . F2 F2 F2 . F2 E2 E2 . E2 E2 E2 . E2 A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 A2 A2 . A2 G2 G2 . G2 G2 G2 . G2 E2 E2 . E2 E2 E2 . E2`.split(/\s+/).filter(x => x),
    arp: `. . E4 . . . E4 . . . A4 . . . A4 . . . F4 . . . F4 . . . G4 . . . G4 . . . E4 . . . E4 . . . C5 . . . C5 . . . D4 . . . B3 . . . E4 . . . E4 .`.split(/\s+/).filter(x => x),
    drums: `K . . H S . . H K . . H S . H . K . . H S . . H K H . H S . H . K . . H S . . H K . . H S . H . K . . H S . . H K H . H S . H .`.split(/\s+/).filter(x => x),
  },
  title: {
    bpm: 120,
    lead: `G4 . C5 . E5 . G5 . F5 . E5 . D5 . . . B4 . D5 . F5 . A5 . G5 . F5 . E5 . . . C5 . E5 . G5 . B5 . A5 . G5 . E5 . . . D5 . F5 . A5 . C5 . G5 . E5 . C5 . . .`.split(/\s+/).filter(x => x),
    bass: `C3 . . G3 . . C3 . F3 . . C4 . . F3 . G3 . . D4 . . G3 . C4 . . G3 . . C4 . C3 . . G3 . . C3 . F3 . . C4 . . F3 . G3 . . B3 . . G3 . C4 . . G3 . . C4 .`.split(/\s+/).filter(x => x),
    arp: `. . . . E4 G4 . . . . . . C4 F4 . . . . . . C4 E4 . . . . . . G3 B3 . . . . . . D4 F4 . . . . . . B3 D4 . . . . . . G3 C4 . . . . . . E4 G4 . .`.split(/\s+/).filter(x => x),
    drums: `K . H . S . H . K H S . K . H S K . H . S . H . K H S . K S H . K . H . S . H . K H S . K . H S K . H . S . H . K H S H K S H .`.split(/\s+/).filter(x => x),
  },
};

function emitMusic() {
  let s = '';
  for (const [name, sng] of Object.entries(SONGS)) {
    const pad = (arr, n) => { while (arr.length < n) arr.push('.'); return arr; };
    const n = Math.max(sng.lead.length, sng.bass.length, sng.arp.length, sng.drums.length);
    pad(sng.lead, n); pad(sng.bass, n); pad(sng.arp, n); pad(sng.drums, n);
    s += `SONG_${name.toUpperCase()}:\n`;
    s += `  db ${Math.round(20 * 30 / sng.bpm)},0    ; frames per 1/8 note @20fps, pad\n`;
    s += `  dw ${n}\n`;
    s += `  dw ${name.toUpperCase()}_LEAD - SONG_${name.toUpperCase()}\n`;
    s += `  dw ${name.toUpperCase()}_BASS - SONG_${name.toUpperCase()}\n`;
    s += `  dw ${name.toUpperCase()}_ARP - SONG_${name.toUpperCase()}\n`;
    s += `  dw ${name.toUpperCase()}_VOLS - SONG_${name.toUpperCase()}\n`;
    const emitVoice = (arr, which) => {
      s += `${name.toUpperCase()}_${which}:\n`;
      arr.forEach(tok => {
        if (tok === '.') s += '  dw 0\n';
        else { const p = PERIOD(NOTE_FREQ(tok)); s += `  dw 0x${(p & 0x3FF).toString(16).padStart(3, '0')}  ; ${tok}\n`; }
      });
    };
    emitVoice(sng.lead, 'LEAD');
    emitVoice(sng.bass, 'BASS');
    emitVoice(sng.arp, 'ARP');
    s += `${name.toUpperCase()}_VOLS:\n`;
    const vol = (tok, v) => tok === '.' ? 15 : 15 - v; // attenuation: 15 = silent
    s += '  ; volumes lead/bass/arp, then noise ctl,vol\n';
    for (let i = 0; i < n; i++) {
      const d = sng.drums[i];
      let ctl = 0x80, nv = 15; // 0x80 = silent flag for our sequencer
      if (d === 'K') { ctl = 0x00 | 3; nv = 15 - 3; }        // periodic kick (follows tone3)
      else if (d === 'S') { ctl = 0x04 | 1; nv = 15 - 4; }   // white snare
      else if (d === 'H') { ctl = 0x04 | 0; nv = 15 - 7; }   // white hat
      s += `  db ${vol(sng.lead[i], 4)},${vol(sng.bass[i], 5)},${vol(sng.arp[i], 7)},0x${ctl.toString(16)},${nv}\n`;
    }
    s += '\n';
  }
  // standalone periods for SFX sweeps / jingle notes
  const consts = { P220: 220, P660: 660, P160: 160, P60: 60, P400: 400, P300: 300, P45: 45,
    P_B5: NOTE_FREQ('B5'), P_E6: NOTE_FREQ('E6'), P_G5: NOTE_FREQ('G5'), P_C6: NOTE_FREQ('C6'),
    P_E5: NOTE_FREQ('E5'), P_A5: NOTE_FREQ('A5'), P_C5: NOTE_FREQ('C5'), P_A4: NOTE_FREQ('A4'),
    P_G6: NOTE_FREQ('G6'), P_C7: NOTE_FREQ('C7') };
  for (const [n, f] of Object.entries(consts)) {
    const p = PERIOD(f);
    s += `${n} dw 0x${(p & 0x3FF).toString(16)}  ; ${f.toFixed(0)} Hz\n`;
  }
  // one octave below: half the frequency
  for (const [base, f] of Object.entries({ C5: NOTE_FREQ('C5'), E5: NOTE_FREQ('E5'), G5: NOTE_FREQ('G5'),
    C6: NOTE_FREQ('C6'), E6: NOTE_FREQ('E6'), G6: NOTE_FREQ('G6'), C7: NOTE_FREQ('C7') })) {
    const p = PERIOD(f / 2);
    s += `P2_${base} dw 0x${(p & 0x3FF).toString(16)}  ; ${(f / 2).toFixed(0)} Hz\n`;
  }
  return s;
}

// ---------- maps (from levels.js) ----------
function emitMaps() {
  const raw = fs.readFileSync(path.join(__dirname, '..', 'levels.js'), 'utf8');
  const body = raw.slice(0, raw.indexOf('LEVELS.forEach')); // strip the browser-side normalizer; pad here instead
  eval(body.replace(/^const LEVELS/m, 'globalThis.LEVELS'));
  const lv = globalThis.LEVELS;
  let s = '';
  lv.forEach((lvl, li) => {
    const rows = lvl.map.length, cols = Math.max(...lvl.map.map(r => r.length));
    lvl.map = lvl.map.map((r, y) => r.padEnd(cols, y >= rows - 3 ? '#' : '.'));
    const map = lvl.map.map(r => r.padEnd(cols, '.').slice(0, cols));
    s += `MAP${li + 1}:\n`;
    s += `  db ${rows}      ; rows\n  dw ${cols}      ; cols\n`;
    for (let y = 0; y < rows; y++) {
      let line = '  db ';
      for (let x = 0; x < cols; x++) {
        const c = map[y][x];
        const id = c === '#' ? 2 : c === '=' ? 1 : c === 'B' ? 3 : c === '^' ? 4 : 0;
        line += id + (x < cols - 1 ? ',' : '');
      }
      s += line + '\n';
    }
    const grab = (ch) => {
      const out = [];
      for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) if (map[y][x] === ch) out.push([x * 16, y * 16]);
      return out;
    };
    // crystals/hearts/checkpoints: 2 words each, read in place
    const list2 = (ch, label) => {
      const pts = grab(ch);
      s += `${label}_C${li + 1} dw ${pts.length}\n${label}${li + 1}:\n` +
        pts.map(p => `  dw ${p[0]},${p[1]}`).join('\n') + (pts.length ? '\n' : '\n');
    };
    // slimes: 4 words each (x, y in 8.8 fixed, vx = +1.35, anim 0) — copied at load
    const sl = grab('s');
    s += `SLIME_C${li + 1} dw ${sl.length}\nSLIME${li + 1}:\n` +
      sl.map(p => `  dw (${p[0]}*16),(${p[1]}*16),22,0`).join('\n') + (sl.length ? '\n' : '\n');
    // platforms: 4 words each (ox, oy, type 0=H/1=V, phase 0)
    const ph = grab('M'), pv = grab('V');
    s += `PLATH_C${li + 1} dw ${ph.length}\nPLATH${li + 1}:\n` +
      ph.map(p => `  dw ${p[0]},${p[1]},0,0`).join('\n') + (ph.length ? '\n' : '\n');
    s += `PLATV_C${li + 1} dw ${pv.length}\nPLATV${li + 1}:\n` +
      pv.map(p => `  dw ${p[0]},${p[1]},1,0`).join('\n') + (pv.length ? '\n' : '\n');
    list2('c', 'CRYST'); list2('k', 'CKPT'); list2('h', 'HEART');
    const sp = grab('@')[0] || [32, 100], fl = grab('F')[0] || null;
    s += `SPAWN${li + 1} dw ${sp[0] + 3},${sp[1] + 1}\nFLAG${li + 1} dw ${fl ? fl[0] : -1},${fl ? fl[1] : 0}\n`;
    s += `MUSIC${li + 1} db ${li === 0 ? '0' : '1'}     ; 0=overworld 1=underground\n`;
    s += `NAME${li + 1} db '${li === 0 ? 'GREEN HILLS' : 'CAVERNS OF DOOM'}',0\n`;
  });
  return s;
}

// ---------- write it all ----------
const CRYST = ['..C...', '.CCCC.', 'CCCCCC', 'CCwwCC', '.CCCC.', '..CC..', '...C..'];
const HEART = ['.R.R.R.', 'RRRRRRR', 'RRRRRRR', '.RRRRR.', '..RRR..', '...R...'];
let tiles = '', sprites = '';
for (const [id, art] of Object.entries(TILES)) tiles += emitTile(art, `TILE${id}`);
tiles += 'TILE_TABLE dw ' + Object.keys(TILES).map(i => `TILE${i}`).join(',') + '\n';
// sine for platform motion: SIN256[v] = round(127*sin(2pi v/256))
let sinS = 'SIN256:\n';
for (let i = 0; i < 256; i++) {
  sinS += (i % 16 === 0 ? '  db ' : '') + String(Math.round(127 * Math.sin(2 * Math.PI * i / 256))) + (i % 16 === 15 ? '\n' : ',');
}
tiles += sinS;
const P = (n, a) => sprites += emitSprite(a, n);
P('SPR_RUN1', PLAYER(0)); P('SPR_RUN2', PLAYER(1)); P('SPR_JUMP', PLAYER_JUMP);
P('SPR_SLIME1', SLIME(0)); P('SPR_SLIME2', SLIME(1));
P('SPR_CRYST', CRYST); P('SPR_HEART', HEART);
sprites += emitFontSprite();
// sprite variant table: per name, order [even, odd, flip-even, flip-odd]
const SPRNAMES = ['SPR_RUN1', 'SPR_RUN2', 'SPR_JUMP', 'SPR_SLIME1', 'SPR_SLIME2', 'SPR_CRYST', 'SPR_HEART'];
sprites += 'SPR_TABLE dw ' + SPRNAMES.map(n => `${n},${n}_O,${n}_F,${n}_FO`).join(',') + '\n';
fs.writeFileSync(path.join(OUT, 'tiles.inc'), tiles);
fs.writeFileSync(path.join(OUT, 'sprites.inc'), sprites);
fs.writeFileSync(path.join(OUT, 'font.inc'), emitFont());
fs.writeFileSync(path.join(OUT, 'music.inc'), emitMusic());
fs.writeFileSync(path.join(OUT, 'maps.inc'), emitMaps());
console.log('generated: tiles, sprites, font, music, maps');
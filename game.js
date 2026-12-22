// game.js — DOSMAN: loop, physics, entities, rendering, SFX.
'use strict';
const TILE = 16, W = 320, H = 200, ROWS_VISIBLE = 12, YOFF = (H - ROWS_VISIBLE * TILE) / 2;

// The Tandy 1000's 16-color palette (RGBI, as the Tandy/PCjr interpreted it)
const TANDY = ['#000000', '#0000AA', '#00AA00', '#00AAAA', '#AA0000', '#AA00AA', '#AA5500', '#AAAAAA',
               '#555555', '#5555FF', '#55FF55', '#55FFFF', '#FF5555', '#FF55FF', '#FFFF55', '#FFFFFF'];
const THEMES = [
  { sky: 9, hill: 2, hill2: 10, ground: 2, dirt: 6, brick: 12 },   // GREEN HILLS: blue sky, grass tops, brown dirt
  { sky: 0, hill: 1, hill2: 1, ground: 8, dirt: 8, brick: 5 },     // CAVERNS
];

const canvas = document.getElementById('screen');
const ctx = canvas.getContext('2d');
ctx.imageSmoothingEnabled = false;

// ---------- input ----------
const keys = {};
const KEYMAP = { ArrowLeft: 'L', ArrowRight: 'R', KeyA: 'L', KeyD: 'R', ArrowUp: 'J', KeyW: 'J', Space: 'J',
                 Enter: 'E', KeyM: 'M', KeyR: 'RST', KeyP: 'P' };
addEventListener('keydown', (e) => {
  if (KEYMAP[e.code]) e.preventDefault();
  const k = KEYMAP[e.code];
  if (!keys[k]) keys[k + '_P'] = true;   // pressed-this-frame flag
  keys[k] = true;
  audioStart();
});
addEventListener('keyup', (e) => { const k = KEYMAP[e.code]; if (k) keys[k] = false; });
canvas.addEventListener('pointerdown', () => { audioStart(); if (state === 'title' || state === 'gameover' || state === 'win') keys.E_P = true; });

// ---------- level / entities ----------
let lv = null, solids = null, camX = 0;
let player, slimes, crystals, hearts, plats, spikesList, checkpoints, flag;
let score = 0, lives = 3, crystalsGot = 0, crystalsAll = 0, levelIdx = 0;
let state = 'title', stateT = 0, frame = 0;

function loadLevel(i, keepScore) {
  lv = LEVELS[i]; levelIdx = i;
  const cols = lv.cols, rows = lv.rows;
  solids = []; spikesList = [];
  slimes = []; crystals = []; hearts = []; plats = []; checkpoints = [];
  crystalsGot = 0; crystalsAll = 0;
  if (!keepScore) { /* score persists across levels */
  }
  let spawn = { x: 32, y: 100 }, flagPos = null;
  for (let y = 0; y < rows; y++) {
    solids[y] = new Array(cols).fill(0);
    for (let x = 0; x < cols; x++) {
      const c = lv.map[y][x], px = x * TILE, py = y * TILE;
      if (c === '#' || c === '=' || c === 'B') solids[y][x] = (c === 'B') ? 3 : 1;
      else if (c === '^') { spikesList.push({ x: px, y: py + 8, w: TILE, h: 8 }); solids[y][x] = 1; }
      else if (c === '@') { spawn.x = px + 3; spawn.y = py + 1; }
      else if (c === 's') slimes.push(makeSlime(px + 2, py + 4));
      else if (c === 'c') { crystals.push({ x: px + 5, y: py + 5, got: false }); crystalsAll++; }
      else if (c === 'h') hearts.push({ x: px + 4, y: py + 5, got: false });
      else if (c === 'M') plats.push(makePlat(px, py, 'h'));
      else if (c === 'V') plats.push(makePlat(px, py, 'v'));
      else if (c === 'k') checkpoints.push({ x: px, y: py, on: false });
      else if (c === 'F') flagPos = { x: px, y: py };
    }
  }
  flag = flagPos ? { x: flagPos.x, y: flagPos.y } : null;
  player = { x: spawn.x, y: spawn.y, vx: 0, vy: 0, w: 10, h: 14, onGround: false, face: 1,
             coyote: 0, jbuf: 0, respawn: { x: spawn.x, y: spawn.y }, anim: 0 };
  camX = 0;
  MUSIC.play(lv.music);
}

function makeSlime(x, y) { return { x, y, vx: 0.45, vy: 0, w: 12, h: 10, dead: false, anim: Math.random() * 60 }; }
function makePlat(x, y, dir) {
  return { x, y, ox: x, oy: y, dir, w: 3 * TILE, h: 8, t: Math.random() * 120, dx: 0, dy: 0 };
}

// ---------- tile collision ----------
const SOLID = (tx, ty) => {
  if (tx < 0 || tx >= lv.cols) return true;         // side walls
  if (ty >= lv.rows) return true;                    // below map = solid
  if (ty < 0) return false;                          // sky
  return solids[ty][tx] !== 0;
};

// Move an aabb by dx,dy with tile collision. Sets obj.onGround, returns hit flags.
function moveAndCollide(o, dx, dy) {
  const res = { gx: false, gy: false };
  o.x += dx;
  if (dx !== 0) {
    const y0 = Math.floor(o.y / TILE), y1 = Math.floor((o.y + o.h - 1) / TILE);
    if (dx > 0) {
      const tx = Math.floor((o.x + o.w) / TILE);
      for (let ty = y0; ty <= y1; ty++) if (SOLID(tx, ty)) { o.x = tx * TILE - o.w - 0.01; res.gx = true; break; }
    } else {
      const tx = Math.floor(o.x / TILE);
      for (let ty = y0; ty <= y1; ty++) if (SOLID(tx, ty)) { o.x = (tx + 1) * TILE + 0.01; res.gx = true; break; }
    }
  }
  o.y += dy;
  o.onGround = false;
  if (dy !== 0) {
    const x0 = Math.floor((o.x + 1) / TILE), x1 = Math.floor((o.x + o.w - 1) / TILE);
    if (dy > 0) {
      const ty = Math.floor((o.y + o.h) / TILE);
      for (let tx = x0; tx <= x1; tx++) if (SOLID(tx, ty)) { o.y = ty * TILE - o.h; o.vy = 0; o.onGround = true; res.gy = true; break; }
    } else {
      const ty = Math.floor(o.y / TILE);
      for (let tx = x0; tx <= x1; tx++) if (SOLID(tx, ty)) { o.y = (ty + 1) * TILE; o.vy = 0; res.gy = true; break; }
    }
  }
  return res;
}

// ---------- SFX (programmed at the register level, like the real thing) ----------
let sweeps = [], events = [], sfxVoice2Until = 0;
function sweep(ch, from, to, frames, vol) {
  sweeps.push({ ch, from, to, f: frames, t: 0, vol });
  if (ch === 2) sfxVoice2Until = frames;
}
function after(frames, fn) { events.push({ t: frames, fn }); }
function sfxUpdate() {
  sweeps = sweeps.filter(s => {
    PSG.setTone(s.ch, s.from + (s.to - s.from) * (s.t / s.f));
    PSG.setVol(s.ch, s.vol);
    if (++s.t >= s.f) { PSG.setVol(s.ch, 0); return false; }
    return true;
  });
  events = events.filter(e => { if (--e.t <= 0) { e.fn(); return false; } return true; });
  if (sfxVoice2Until > 0) sfxVoice2Until--;
}
const sfxLock = () => sfxVoice2Until;

const SFX = {
  jump() { sweep(2, 220, 660, 10, 6); },
  coin() { sweep(2, NOTE('B5'), NOTE('B5'), 3, 4); after(4, () => sweep(2, NOTE('E6'), NOTE('E6'), 8, 4)); },
  stomp() { PSG.setNoise(true, 1); PSG.setNoiseVol(15 - 4); after(7, () => PSG.setNoiseVol(0)); sweep(1, 160, 60, 8, 8); },
  checkpoint() { sweep(2, NOTE('G5'), NOTE('G5'), 4, 4); after(5, () => sweep(2, NOTE('C6'), NOTE('C6'), 8, 4)); },
  heart() { sweep(0, NOTE('E5'), NOTE('E5'), 4, 4); after(5, () => sweep(0, NOTE('A5'), NOTE('A5'), 4, 4)); after(10, () => sweep(0, NOTE('C6'), NOTE('C6'), 8, 4)); },
  death() {
    MUSIC.stop();
    sweep(0, NOTE('E5'), NOTE('E5'), 6, 4);
    after(8, () => sweep(0, NOTE('C5'), NOTE('C5'), 6, 4));
    after(16, () => sweep(0, NOTE('A4'), NOTE('A4'), 6, 4));
    after(24, () => { sweep(0, 400, 60, 26, 5); sweep(1, 300, 45, 26, 5); PSG.setNoise(true, 2); PSG.setNoiseVol(15 - 8); });
    after(52, () => PSG.setNoiseVol(0));
  },
  victory() {
    MUSIC.stop();
    const arp = ['C5', 'E5', 'G5', 'C6', 'E6', 'G6', 'C7'];
    arp.forEach((n, i) => { after(i * 6, () => { sweep(0, NOTE(n), NOTE(n), 5, 3); sweep(1, NOTE(n) / 2, NOTE(n) / 2, 5, 6); }); });
  },
};

// ---------- player ----------
function killPlayer() {
  if (state !== 'play') return;
  state = 'dying'; stateT = 0;
  SFX.death();
}
function updatePlayer() {
  const p = player, accel = 0.4, maxRun = 2.3, grav = 0.38, gravHold = 0.22, maxFall = 6;
  if (keys.L) { p.vx = Math.max(p.vx - accel, -maxRun); p.face = -1; }
  else if (keys.R) { p.vx = Math.min(p.vx + accel, maxRun); p.face = 1; }
  else p.vx *= p.onGround ? 0.7 : 0.92;
  if (Math.abs(p.vx) < 0.05) p.vx = 0;

  if (p.onGround) p.coyote = 7; else if (p.coyote > 0) p.coyote--;
  if (keys.J_P) p.jbuf = 7; else if (p.jbuf > 0) p.jbuf--;
  if (p.jbuf > 0 && p.coyote > 0) { p.vy = -6.6; p.jbuf = 0; p.coyote = 0; SFX.jump(); }
  if (!keys.J && p.vy < -2) p.vy = -2;              // variable jump height
  p.vy += (keys.J && p.vy < 0) ? gravHold : grav;   // float a little while rising +holding
  p.vy = Math.min(p.vy, maxFall);

  moveAndCollide(p, p.vx, p.vy);
  if (p.x < camX) { p.x = camX; p.vx = Math.max(0, p.vx); }  // camera never leaves you behind

  // ride moving platforms (land on top only)
  for (const pl of plats) {
    if (p.vy >= 0 && p.x + p.w > pl.x && p.x < pl.x + pl.w &&
        p.y + p.h >= pl.y && p.y + p.h <= pl.y + pl.h + Math.max(4, p.vy)) {
      p.y = pl.y - p.h; p.vy = 0; p.onGround = true; p.x += pl.dx;
    }
  }

  // hazards
  const bx = p.x + 1, by = p.y + 2, bw = p.w - 2, bh = p.h - 2;
  for (const s of spikesList) if (bx < s.x + s.w && bx + bw > s.x && by < s.y + s.h && by + bh > s.y) { killPlayer(); return; }
  if (p.y > H + 40) { killPlayer(); return; }

  // pickups
  for (const c of crystals) if (!c.got && Math.abs(c.x + 3 - (p.x + 5)) < 9 && Math.abs(c.y + 3 - (p.y + 7)) < 11) {
    c.got = true; crystalsGot++; score += 100; SFX.coin();
  }
  for (const h of hearts) if (!h.got && Math.abs(h.x + 4 - (p.x + 5)) < 10 && Math.abs(h.y + 4 - (p.y + 7)) < 12) {
    h.got = true; lives++; score += 500; SFX.heart();
  }
  for (const k of checkpoints) if (!k.on && Math.abs(k.x - p.x) < 14 && Math.abs(k.y - p.y) < 24) {
    k.on = true; p.respawn = { x: k.x + 3, y: k.y + 1 }; score += 50; SFX.checkpoint();
  }
  if (flag && p.x + p.w > flag.x + 4 && p.x < flag.x + 12 && p.y + p.h > flag.y) {
    state = 'levelclear'; stateT = 0; score += 1000; SFX.victory();
  }
  if (p.onGround) p.anim += Math.abs(p.vx) * 0.35; else p.anim = 0;
}

// ---------- enemies / platforms ----------
function updateSlimes() {
  for (const s of slimes) {
    if (s.dead) continue;
    s.anim++;
    const aheadX = s.vx > 0 ? s.x + s.w + 1 : s.x - 1;
    const wall = SOLID(Math.floor(aheadX / TILE), Math.floor((s.y + s.h / 2) / TILE));
    const edge = !SOLID(Math.floor(aheadX / TILE), Math.floor((s.y + s.h + 2) / TILE));
    if (wall || edge) s.vx = -s.vx;
    s.vy = Math.min(s.vy + 0.38, 6);
    moveAndCollide(s, s.vx, s.vy);

    const p = player;
    if (state === 'play' && p.x < s.x + s.w && p.x + p.w > s.x && p.y < s.y + s.h && p.y + p.h > s.y) {
      if (p.vy > 1 && p.y + p.h - s.y < 8) {          // stomp
        s.dead = true; p.vy = -4.4; score += 200; SFX.stomp();
      } else killPlayer();
    }
  }
}
function updatePlats() {
  for (const pl of plats) {
    pl.t += 1;
    const range = 56, speed = 0.02, ph = Math.sin(pl.t * speed * Math.PI * 2) * range;
    let nx = pl.ox, ny = pl.oy;
    if (pl.dir === 'h') nx = pl.ox - range / 2 + ph; else ny = pl.oy - range / 2 + Math.abs(ph) - range / 2 + ph * 0;
    if (pl.dir === 'v') ny = pl.oy - 40 + Math.sin(pl.t * speed * Math.PI * 2) * 40;
    pl.dx = nx - pl.x; pl.dy = ny - pl.y; pl.x = nx; pl.y = ny;
  }
}

// ---------- rendering ----------
function px(x, y, w, h, c) { ctx.fillStyle = TANDY[c]; ctx.fillRect(Math.round(x - camX), y + YOFF, w, h); }
function rect(x, y, w, h, c) { ctx.fillStyle = TANDY[c]; ctx.fillRect(x, y, w, h); }
function text(s, x, y, c, bg) {
  if (bg !== undefined) rect(x - 1, y - 1, s.length * 8 + 2, 10, bg);
  ctx.fillStyle = TANDY[c]; ctx.font = '8px monospace'; ctx.textBaseline = 'top';
  ctx.fillText(s, x, y);
}
function textC(s, y, c, bg) { text(s, Math.floor((W - s.length * 8) / 2), y, c, bg); }

function drawBG(theme) {
  rect(0, YOFF, W, ROWS_VISIBLE * TILE, THEMES[theme].sky);
  if (theme === 0) {
    for (let i = 0; i < 5; i++) {                       // clouds, slow parallax
      const cx = ((i * 137 + frame * 0.2) % (W + 80)) - 40 - camX * 0.15 % (W + 80);
      px(((cx % (W + 80)) + W + 80) % (W + 80) - 40, 24 + (i % 3) * 14, 26, 6, 15);
      px(((cx % (W + 80)) + W + 80) % (W + 80) - 34, 20 + (i % 3) * 14, 14, 5, 15);
    }
    for (let i = 0; i < 10; i++) {                      // far hills
      const hx = i * 90 - (camX * 0.4) % 900 - 45, base = YOFF + ROWS_VISIBLE * TILE - 48;
      ctx.fillStyle = TANDY[2];
      ctx.beginPath(); ctx.moveTo(hx, base + 48); ctx.lineTo(hx + 45, base); ctx.lineTo(hx + 90, base + 48); ctx.fill();
    }
  } else {
    for (let i = 0; i < 14; i++) {                      // cave stalactites
      const hx = i * 60 - (camX * 0.3) % 840, w = 12 + (i % 3) * 4;
      ctx.fillStyle = TANDY[1];
      ctx.beginPath(); ctx.moveTo(hx, YOFF); ctx.lineTo(hx + w / 2, YOFF + 22 + (i % 4) * 9); ctx.lineTo(hx + w, YOFF); ctx.fill();
    }
  }
}

function drawTiles() {
  const th = THEMES[lv.theme];
  const x0 = Math.floor(camX / TILE), x1 = Math.ceil((camX + W) / TILE);
  for (let ty = 0; ty < lv.rows; ty++) for (let tx = x0; tx <= x1; tx++) {
    if (tx < 0 || tx >= lv.cols) continue;
    const t = lv.map[ty][tx], X = Math.round(tx * TILE - camX), Y = ty * TILE + YOFF;
    if (t === '#') {
      rect(X, Y, TILE, TILE, th.dirt);
      rect(X, Y, TILE, 1, th.ground); rect(X, Y, 1, TILE, th.ground);
      if ((tx * 7 + ty * 13) % 5 === 0) rect(X + 5, Y + 7, 2, 2, th.ground);
    } else if (t === '=') {
      rect(X, Y, TILE, TILE, th.dirt);
      rect(X, Y, TILE, 4, th.ground); rect(X, Y + 4, TILE, 1, 0);
    } else if (t === 'B') {
      rect(X, Y, TILE, TILE, th.brick);
      rect(X, Y + 7, TILE, 1, 0); rect(X + 7, Y, 1, 7, 0); rect(X + 3, Y + 8, 1, 8, 0); rect(X + 11, Y + 8, 1, 8, 0);
      rect(X, Y, TILE, 1, 15); rect(X, Y, 1, TILE, 15);
    } else if (t === '^') {
      rect(X, Y + 12, TILE, 4, 8);
      ctx.fillStyle = TANDY[15];
      for (let k = 0; k < 2; k++) {
        ctx.beginPath(); ctx.moveTo(X + k * 8, Y + 12); ctx.lineTo(X + 4 + k * 8, Y + 2); ctx.lineTo(X + 8 + k * 8, Y + 12); ctx.fill();
      }
    }
  }
}

function drawPlayer() {
  const p = player, X = Math.round(p.x - camX), Y = Math.round(p.y) + YOFF, f = Math.floor(p.anim / 6) % 2;
  const bounce = !p.onGround ? Math.floor(frame / 8) % 2 : 0;
  rect(X + 1, Y, 8, 3, 12);                       // cap
  rect(X + (p.face > 0 ? 6 : 0), Y, 4, 2, 12);    // cap brim faces travel
  rect(X + 1, Y + 3, 8, 4, 15);                   // face
  rect(X + (p.face > 0 ? 6 : 3), Y + 4, 2, 2, 0); // eye
  rect(X, Y + 7, 10, 4, 9);                       // shirt
  rect(X + (f ? 0 : 5) + bounce, Y + 11, 3, 3, 1);  // legs
  rect(X + (f ? 5 : 0) - bounce, Y + 11, 3, 3, 1);
  rect(X + (f ? 0 : 5) + bounce, Y + 13, 3, 1, 6);  // boots
  rect(X + (f ? 5 : 0) - bounce, Y + 13, 3, 1, 6);
}
function drawSlime(s) {
  if (s.dead) return;
  const X = Math.round(s.x - camX), Y = Math.round(s.y) + YOFF;
  const sq = Math.sin(s.anim * 0.15) > 0 ? 1 : 0;
  rect(X, Y + 2 + sq, 12, 8 - sq, 10);
  rect(X + 1, Y + 1 + sq, 10, 2, 10);
  rect(X + 2, Y + 4, 2, 2, 0); rect(X + 8, Y + 4, 2, 2, 0);
  rect(X + 2, Y + 9, 8, 1, 2);
}
function drawEntities() {
  for (const pl of plats) {
    const X = Math.round(pl.x - camX), Y = Math.round(pl.y) + YOFF;
    rect(X, Y, pl.w, pl.h, 8); rect(X, Y, pl.w, 1, 15); rect(X + 3, Y + 4, 2, 2, 0); rect(X + pl.w - 5, Y + 4, 2, 2, 0);
  }
  for (const c of crystals) if (!c.got) {
    const X = Math.round(c.x - camX), Y = Math.round(c.y) + YOFF + Math.sin((frame + c.x) * 0.08) * 2;
    rect(X + 2, Y, 2, 2, 11); rect(X, Y + 2, 6, 3, 11); rect(X + 1, Y + 5, 4, 1, 9); rect(X + 2, Y + 6, 2, 1, 9);
    rect(X + 1, Y + 1, 1, 1, 15);
  }
  for (const h of hearts) if (!h.got) {
    const X = Math.round(h.x - camX), Y = Math.round(h.y) + YOFF;
    rect(X, Y, 3, 3, 12); rect(X + 4, Y, 3, 3, 12); rect(X + 1, Y + 2, 5, 2, 12); rect(X + 2, Y + 4, 3, 1, 12); rect(X + 3, Y + 5, 1, 1, 12);
  }
  for (const k of checkpoints) {
    const X = Math.round(k.x - camX), Y = k.y + YOFF;
    rect(X + 7, Y, 2, 16, 15);
    if (k.on) { rect(X + 9, Y + 1, 6, 4, 10); } else rect(X + 9, Y + 1, 6, 4, 8);
  }
  if (flag) {
    const X = Math.round(flag.x - camX), Y = flag.y + YOFF;
    rect(X + 7, Y - 24, 2, 40, 15);
    const wav = Math.sin(frame * 0.1) > 0 ? 1 : 0;
    rect(X + 9, Y - 22, 8 + wav, 7, 12); rect(X + 12, Y - 20, 3, 3, 15);
  }
  for (const s of slimes) drawSlime(s);
  if (state !== 'dying' || Math.floor(stateT / 4) % 2 === 0) drawPlayer();
}

function drawHUD() {
  rect(0, 0, W, YOFF, 0);
  text('SCORE ' + String(score).padStart(6, '0'), 4, 0, 15);
  text('CRYSTALS ' + crystalsGot + '/' + crystalsAll, 118, 0, 11);
  let hp = ''; for (let i = 0; i < Math.min(lives, 5); i++) hp += '\u2665';
  text(hp, 226, 0, 12);
  text('L' + (levelIdx + 1), 296, 0, 14);
  text(lv.name, 4, H - 11, 15, 0);
}

// ---------- states / loop ----------
let acc = 0, last = 0, mutedShown = 0;
function audioStart() { PSG.resume(); }

function step() {
  doStep();
  keys.M_P = keys.E_P = keys.RST_P = keys.J_P = false;   // one-frame press flags, cleared after the step consumed them
}

function doStep() {
  frame++;
  sfxUpdate();
  if (keys.M_P) { mutedShown = PSG.toggleMute() ? 90 : 0; }

  if (state === 'title') {
    if (!MUSIC.playing) MUSIC.play('title');
    if (keys.E_P) { score = 0; lives = 3; loadLevel(0); state = 'play'; }
    return;
  }
  if (state === 'gameover' || state === 'win') {
    if (keys.E_P || keys.RST_P) { state = 'title'; MUSIC.stop(); }
    if (keys.RST_P) keys.RST_P = false;
    return;
  }
  if (keys.RST_P && state === 'play') { killPlayer(); lives--; }

  if (state === 'dying') {
    stateT++;
    player.vy = Math.min(player.vy + 0.3, 7); player.y += player.vy;
    if (stateT === 80) {
      lives--;
      if (lives <= 0) { state = 'gameover'; stateT = 0; }
      else {
        state = 'play';
        const p = player;
        p.x = p.respawn.x; p.y = p.respawn.y; p.vx = 0; p.vy = 0;
        camX = Math.max(0, Math.min(p.x - 140, lv.cols * TILE - W));
        slimes.forEach(s => { s.dead = false; });   // fair respawn
        MUSIC.play(lv.music);
      }
    }
    return;
  }
  if (state === 'levelclear') {
    stateT++;
    if (stateT === 140) {
      if (levelIdx + 1 < LEVELS.length) { loadLevel(levelIdx + 1, true); state = 'play'; }
      else { state = 'win'; stateT = 0; }
    }
    return;
  }
  // state === 'play'
  updateWorld({});
}

function updateWorld() {
  updatePlayer();
  if (state !== 'play') return;   // player may have died mid-frame
  updateSlimes();
  updatePlats();
  const target = Math.max(0, Math.min(player.x + player.w / 2 - 140, lv.cols * TILE - W));
  camX += (target - camX) * 0.15;
  MUSIC.update(1 / 60, sfxLock);
}

function render() {
  ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H);
  if (state === 'title') { renderTitle(); return; }
  drawBG(lv.theme);
  drawTiles();
  drawEntities();
  drawHUD();
  if (mutedShown > 0) { mutedShown--; text('SOUND OFF', W - 84, 12, 12, 0); }
  if (state === 'levelclear') {
    textC('LEVEL CLEAR!', 80, 15, 5);
    textC('BONUS 1000', 100, 14, 0);
  }
  if (state === 'gameover') {
    rect(60, 70, 200, 56, 0); rect(60, 70, 200, 1, 12); rect(60, 125, 200, 1, 12);
    textC('GAME OVER', 82, 12); textC('PRESS ENTER', 104, 15);
  }
  if (state === 'win') {
    rect(40, 56, 240, 88, 0); rect(40, 56, 240, 1, 11); rect(40, 143, 240, 1, 11);
    textC('YOU ESCAPED!', 70, 11);
    textC('FINAL SCORE ' + String(score).padStart(6, '0'), 92, 15);
    textC('PRESS ENTER', 118, 14);
  }
}

function renderTitle() {
  rect(0, 0, W, H, 0);
  // blocky logo
  const logo = 'DOSMAN', big = 26;
  ctx.font = 'bold ' + big + 'px monospace'; ctx.textBaseline = 'top';
  for (const [dx, dy, c] of [[3, 3, 1], [2, 2, 5], [0, 0, 12]]) {
    ctx.fillStyle = TANDY[c]; ctx.fillText(logo, Math.floor((W - logo.length * 20) / 2) + dx + 6, 36 + dy);
  }
  textC('A  TANDY 1000  ADVENTURE', 70, 11);
  textC('320 x 200 - 16 COLORS - 3 VOICE SOUND', 86, 8);
  if (Math.floor(frame / 30) % 2 === 0) textC('PRESS ENTER TO START', 120, 14);
  textC('\u2190\u2192 RUN     SPACE JUMP     M MUTE', 150, 15);
  textC('(C) 1987 DOSMAN SOFTWARE', 176, 7);
  // title slimes marching
  const sx = (frame * 0.6) % (W + 40) - 20;
  ctx.fillStyle = TANDY[10]; ctx.fillRect(sx, 168, 12, 8); ctx.fillRect(sx + 1, 166, 10, 3);
  ctx.fillStyle = TANDY[0]; ctx.fillRect(sx + 2, 169, 2, 2); ctx.fillRect(sx + 8, 169, 2, 2);
}

function tick(ts) {
  requestAnimationFrame(tick);
  const dt = Math.min((ts - last) / 1000, 0.1); last = ts;
  acc += dt;
  while (acc >= 1 / 60) { acc -= 1 / 60; step(); }
  render();
}
addEventListener('blur', () => { for (const k in keys) keys[k] = false; });

function fitScale() {
  const s = Math.max(1, Math.min(Math.floor(innerWidth / W), Math.floor(innerHeight / H)));
  canvas.style.width = W * s + 'px'; canvas.style.height = H * s + 'px';
}
addEventListener('resize', fitScale);
fitScale();
loadLevel(0);          // world exists behind the title screen
MUSIC.stop();
requestAnimationFrame(tick);

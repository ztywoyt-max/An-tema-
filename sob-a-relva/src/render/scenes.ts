// Cenários pintados à mão (proceduralmente) — um por região, mais a vila e o mapa do jardim.
import { mix, rgba, shade } from '../core/color.ts';
import { glow } from './gear.ts';
import type { Pt } from './sketch.ts';
import { Pen, srand } from './sketch.ts';

export type SceneId = 'carvalho' | 'brejo' | 'cogumelos' | 'rosas' | 'galpao' | 'vila';
export type Ambient = 'pollen' | 'mist' | 'spores' | 'petals' | 'dust' | 'fireflies';

export interface Palette {
  skyTop: string; skyBot: string; fog: string; light: string; ground: string; groundDark: string;
  a: string; b: string; c: string; accent: string; ambient: Ambient; amb: string; horizon: number;
}

export const PALETTES: Record<SceneId, Palette> = {
  carvalho: { skyTop: '#f7d690', skyBot: '#d9863f', fog: '#f9e2aa', light: '#fff2c0', ground: '#7a5530', groundDark: '#4a311c', a: '#6b4528', b: '#6e9a3e', c: '#a8743c', accent: '#e8c060', ambient: 'pollen', amb: '#fff0a8', horizon: 0.6 },
  brejo: { skyTop: '#b4d4c2', skyBot: '#4c7064', fog: '#d4e8da', light: '#f0faee', ground: '#3d5a44', groundDark: '#22352a', a: '#62843e', b: '#3e6a52', c: '#7fb0c0', accent: '#d8e8a0', ambient: 'mist', amb: '#e8f4ee', horizon: 0.6 },
  cogumelos: { skyTop: '#3b2b5c', skyBot: '#141026', fog: '#6a4f9a', light: '#c8a8ff', ground: '#2a2242', groundDark: '#15112a', a: '#e8dcc8', b: '#a8508a', c: '#5ad0c0', accent: '#f0a0e0', ambient: 'spores', amb: '#9ff0e0', horizon: 0.6 },
  rosas: { skyTop: '#ffd8c8', skyBot: '#c45a66', fog: '#ffe6dc', light: '#fff4ec', ground: '#5c3a2c', groundDark: '#38211a', a: '#4a6a32', b: '#d8324a', c: '#f08aa0', accent: '#ffd070', ambient: 'petals', amb: '#f48aa0', horizon: 0.6 },
  galpao: { skyTop: '#6e6352', skyBot: '#262219', fog: '#9a8c6a', light: '#ffe8b0', ground: '#4a4237', groundDark: '#24201a', a: '#7c7c84', b: '#8a5a3a', c: '#a8c040', accent: '#c8e060', ambient: 'dust', amb: '#f0e0b0', horizon: 0.6 },
  vila: { skyTop: '#f7c47c', skyBot: '#a4553a', fog: '#ffdba2', light: '#fff0c8', ground: '#6a4a2a', groundDark: '#3a2616', a: '#7a5232', b: '#6e9a3e', c: '#f0a040', accent: '#ffe080', ambient: 'fireflies', amb: '#ffe680', horizon: 0.64 },
};

// ------------------------------------------------------------------ elementos
function blade(p: Pen, x: number, by: number, h: number, bend: number, w: number, color: string): void {
  const pts: Pt[] = [[x, by], [x + bend * 0.25, by - h * 0.35], [x + bend * 0.6, by - h * 0.7], [x + bend, by - h]];
  p.brush(pts, w + p.lw, 1, p.ink);
  p.brush(pts, w, 0.5, color);
}

function mushroom(p: Pen, x: number, y: number, s: number, cap: string, stem: string, spot: string, glowC?: string): void {
  p.shape(p.wob([[x - 6 * s, y], [x + 6 * s, y], [x + 4 * s, y - 34 * s], [x - 4 * s, y - 34 * s]], s * 0.5), stem, { w: p.lw });
  if (glowC) glow(p.ctx, x, y - 38 * s, 46 * s, glowC, 0.45);
  const c = p.wob([[x - 26 * s, y - 30 * s], [x - 20 * s, y - 46 * s], [x, y - 56 * s], [x + 20 * s, y - 46 * s], [x + 26 * s, y - 30 * s]], s * 0.6);
  p.fill(c, cap);
  p.shadeIn(c, x, y - 40 * s, 26 * s, 14 * s, 0, 0.25, 0.25, false);
  p.shape(c, null, {});
  for (const [dx, dy, r] of [[-12, -40, 4], [5, -48, 5], [14, -36, 3]] as [number, number, number][]) p.dot(x + dx * s, y + dy * s, r * s, spot);
}

function rock(p: Pen, x: number, y: number, rx: number, ry: number, c: string): void {
  p.blob(x, y - ry * 0.8, rx, ry, 0.05, c, { hatch: true });
}

function root(p: Pen, pts: Pt[], w0: number, w1: number, c: string): void {
  p.brush(pts, w0 + p.lw * 2, w1 + p.lw * 2, p.ink);
  p.brush(pts, w0, w1, c);
  // veios da casca
  for (let i = 1; i < pts.length - 1; i++) {
    const [x, y] = pts[i];
    p.line(x - w0 * 0.2, y - w0 * 0.15, x + w0 * 0.3, y + w0 * 0.05, Math.max(1, p.lw * 0.5), rgba('#2b1d14', 0.45));
  }
}

function rose(p: Pen, x: number, y: number, r: number, c: string): void {
  p.blob(x, y, r, r * 0.85, 0, c, { hatch: false });
  for (let i = 0; i < 3; i++) {
    const rr = r * (0.75 - i * 0.22);
    const arc: Pt[] = [];
    for (let k = 0; k < 9; k++) {
      const a = -Math.PI * 0.9 + (k / 8) * Math.PI * 1.5 + i;
      arc.push([x + Math.cos(a) * rr, y + Math.sin(a) * rr * 0.85]);
    }
    p.stroke(arc, false, p.lw * 0.7, shade(c, -0.45));
  }
}

function leaf(p: Pen, x: number, y: number, s: number, rot: number, c: string): void {
  const pts = p.ell(x, y, 16 * s, 6 * s, rot, 12);
  p.shape(pts, c, {});
  p.line(x - Math.cos(rot) * 14 * s, y - Math.sin(rot) * 14 * s, x + Math.cos(rot) * 14 * s, y + Math.sin(rot) * 14 * s, p.lw * 0.5, shade(c, -0.35));
}

function cobweb(p: Pen, x: number, y: number, r: number): void {
  const ctx = p.ctx;
  ctx.save();
  ctx.globalAlpha *= 0.35;
  for (let i = 0; i < 7; i++) {
    const a = Math.PI * 0.5 + (i / 6) * Math.PI * 0.5;
    p.line(x, y, x + Math.cos(a) * r, y + Math.sin(a) * r, 1, '#f4f0e8');
  }
  for (let k = 1; k <= 4; k++) {
    const pts: Pt[] = [];
    for (let i = 0; i < 7; i++) {
      const a = Math.PI * 0.5 + (i / 6) * Math.PI * 0.5;
      pts.push([x + Math.cos(a) * r * k * 0.24, y + Math.sin(a) * r * k * 0.24]);
    }
    p.stroke(pts, false, 1, '#f4f0e8');
  }
  ctx.restore();
}

function stumpHouse(p: Pen, x: number, y: number, s: number, P: Palette): void {
  const body = p.wob([[x - 46 * s, y], [x - 40 * s, y - 90 * s], [x - 20 * s, y - 100 * s], [x + 22 * s, y - 98 * s], [x + 42 * s, y - 88 * s], [x + 48 * s, y]], s);
  p.fill(body, P.a);
  p.shadeIn(body, x, y - 50 * s, 46 * s, 50 * s, 0, 0.3, 0.12, true);
  p.shape(body, null, {});
  p.shape(p.ell(x, y - 96 * s, 42 * s, 9 * s, 0), shade(P.a, 0.25), {});
  for (let k = 1; k < 4; k++) p.stroke(p.ell(x, y - 96 * s, 42 * s * k * 0.25, 9 * s * k * 0.25, 0), true, 1, rgba('#2b1d14', 0.4));
  // porta e janelas iluminadas
  p.shape(p.wob([[x - 10 * s, y], [x - 10 * s, y - 26 * s], [x, y - 32 * s], [x + 10 * s, y - 26 * s], [x + 10 * s, y]]), '#3a2414', {});
  for (const [wx, wy] of [[-26, -58], [22, -64]] as Pt[]) {
    glow(p.ctx, x + wx * s, y + wy * s, 22 * s, P.c, 0.55);
    p.shape(p.ell(x + wx * s, y + wy * s, 7 * s, 8 * s, 0), '#ffd27a', {});
    p.line(x + wx * s - 7 * s, y + wy * s, x + wx * s + 7 * s, y + wy * s, 1.2);
  }
  // chaminé de bolota
  p.shape(p.wob([[x + 20 * s, y - 100 * s], [x + 20 * s, y - 118 * s], [x + 30 * s, y - 118 * s], [x + 30 * s, y - 100 * s]]), shade(P.a, -0.2), {});
}

function lantern(p: Pen, x: number, y: number, s: number, c: string): void {
  p.line(x, y - 14 * s, x, y - 6 * s, 1);
  glow(p.ctx, x, y, 26 * s, c, 0.6);
  p.blob(x, y, 5 * s, 6 * s, 0, '#ffe8a0', { hatch: false, w: 1.4 });
}

// ------------------------------------------------------------------ pintura das camadas
export function paintBackdrop(ctx: CanvasRenderingContext2D, w: number, h: number, id: SceneId, seed: number): void {
  const P = PALETTES[id];
  const u = Math.min(w, h) / 720;
  const R = srand(seed);
  const hy = h * P.horizon;
  // céu
  const g = ctx.createLinearGradient(0, 0, 0, hy);
  g.addColorStop(0, P.skyTop);
  g.addColorStop(1, P.skyBot);
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, w, h);
  glow(ctx, w * 0.72, h * 0.12, Math.max(w, h) * 0.55, P.light, 0.6);

  const pen = (lw: number, j = 2.2) => new Pen(ctx, Math.floor(R() * 1e6), j * u, lw * u);
  // camada distante (silhuetas na névoa)
  const far = mix(P.skyBot, P.fog, 0.55);
  ctx.save();
  ctx.globalAlpha = 0.85;
  {
    const p = pen(2.5, 3);
    p.ink = rgba('#2b1d14', 0.25);
    switch (id) {
      case 'carvalho': {
        root(p, [[w * 0.08, h * 0.0], [w * 0.12, hy * 0.6], [w * 0.1, hy + 10]], 120 * u, 160 * u, far);
        for (let i = 0; i < 6; i++) p.blob(w * (0.05 + i * 0.2), h * 0.04, 140 * u, 70 * u, 0, mix(far, P.b, 0.25), { hatch: false, shade: 0.1, light: 0 });
        break;
      }
      case 'brejo':
        for (let i = 0; i < 26; i++) blade(p, R() * w, hy + 6, (180 + R() * 220) * u, (R() - 0.5) * 60 * u, 9 * u, mix(far, P.a, 0.2));
        break;
      case 'cogumelos':
        for (let i = 0; i < 5; i++) mushroom(p, w * (0.08 + i * 0.22 + R() * 0.05), hy + 4, (3 + R() * 2.4) * u, mix(far, P.b, 0.35), mix(far, P.a, 0.2), mix(far, P.c, 0.4));
        break;
      case 'rosas':
        for (let i = 0; i < 7; i++) {
          const x = R() * w;
          root(p, [[x, hy + 10], [x + 20 * u, hy * 0.5], [x - 10 * u, hy * 0.1]], 16 * u, 10 * u, mix(far, P.a, 0.3));
          rose(p, x - 10 * u, hy * 0.1 + R() * 120 * u, (40 + R() * 30) * u, mix(far, P.b, 0.4));
        }
        break;
      case 'galpao':
        for (let i = 0; i < 6; i++) p.shape(p.wob([[w * i * 0.18, 0], [w * i * 0.18 + 120 * u, 0], [w * i * 0.18 + 120 * u, hy], [w * i * 0.18, hy]], 3 * u), mix(far, P.b, 0.2 + (i % 2) * 0.1), {});
        p.shape(p.wob([[w * 0.55, hy], [w * 0.55, hy * 0.25], [w * 0.8, hy * 0.25], [w * 0.8, hy]], 3 * u), mix(far, P.a, 0.4), {});
        p.shape(p.ell(w * 0.675, hy * 0.25, w * 0.125, 18 * u, 0), mix(far, P.a, 0.6), {});
        break;
      case 'vila':
        for (let i = 0; i < 5; i++) stumpHouse(p, w * (0.1 + i * 0.22), hy + 4, (0.9 + R() * 0.5) * u, { ...P, a: mix(far, P.a, 0.35) });
        break;
    }
  }
  ctx.restore();
  // névoa no horizonte
  const fg = ctx.createLinearGradient(0, hy - 140 * u, 0, hy + 30 * u);
  fg.addColorStop(0, rgba(P.fog, 0));
  fg.addColorStop(1, rgba(P.fog, 0.75));
  ctx.fillStyle = fg;
  ctx.fillRect(0, hy - 140 * u, w, 170 * u);

  // chão
  const gg = ctx.createLinearGradient(0, hy, 0, h);
  gg.addColorStop(0, mix(P.ground, P.fog, 0.35));
  gg.addColorStop(0.35, P.ground);
  gg.addColorStop(1, P.groundDark);
  ctx.fillStyle = gg;
  ctx.beginPath();
  ctx.moveTo(0, hy);
  for (let x = 0; x <= w; x += 40 * u) ctx.lineTo(x, hy + Math.sin(x * 0.01 + seed) * 6 * u);
  ctx.lineTo(w, h);
  ctx.lineTo(0, h);
  ctx.fill();
  {
    const p = pen(1.4);
    p.ink = rgba('#2b1d14', 0.25);
    for (let i = 0; i < 90; i++) {
      const x = R() * w, y = hy + 10 * u + R() * (h - hy);
      p.line(x, y, x + (8 + R() * 14) * u, y - 3 * u, 1.2 * u, rgba('#2b1d14', 0.22));
    }
    for (let i = 0; i < 14; i++) rock(p, R() * w, hy + 20 * u + R() * (h - hy - 20 * u), (4 + R() * 9) * u, (3 + R() * 5) * u, mix(P.ground, '#a89880', 0.5));
  }

  // camada do meio (adereços com contorno)
  {
    const p = pen(3, 2.2);
    switch (id) {
      case 'carvalho': {
        root(p, [[-20 * u, hy - 120 * u], [w * 0.12, hy - 30 * u], [w * 0.3, hy + 50 * u], [w * 0.42, hy + 80 * u]], 70 * u, 18 * u, P.a);
        root(p, [[w + 20 * u, hy - 160 * u], [w * 0.86, hy - 20 * u], [w * 0.7, hy + 40 * u]], 80 * u, 22 * u, shade(P.a, 0.08));
        for (let i = 0; i < 4; i++) {
          const x = w * (0.2 + R() * 0.6), y = hy + (10 + R() * 30) * u;
          p.blob(x, y - 16 * u, 14 * u, 17 * u, 0, P.c, {});
          p.shape(p.ell(x, y - 30 * u, 15 * u, 7 * u, 0), shade(P.c, -0.3), {});
        }
        for (let i = 0; i < 6; i++) p.blob(R() * w, hy + R() * 20 * u, (30 + R() * 40) * u, (10 + R() * 8) * u, 0, P.b, { hatch: false });
        break;
      }
      case 'brejo': {
        const ctx2 = p.ctx;
        const water = p.ell(w * 0.5, hy + 70 * u, w * 0.45, 60 * u, 0, 30);
        ctx2.globalAlpha = 0.8;
        p.fill(water, P.c);
        ctx2.globalAlpha = 1;
        p.stroke(water, true, 2 * u, rgba('#2b1d14', 0.5));
        for (let i = 0; i < 6; i++) p.line(w * (0.15 + R() * 0.7), hy + (50 + R() * 40) * u, w * (0.2 + R() * 0.7), hy + (50 + R() * 40) * u, 2 * u, rgba('#ffffff', 0.5));
        for (let i = 0; i < 3; i++) p.shape(p.ell(w * (0.25 + i * 0.25), hy + (60 + R() * 20) * u, 34 * u, 10 * u, 0), P.b, {});
        for (let i = 0; i < 9; i++) {
          const x = i < 4 ? R() * w * 0.2 : w * 0.8 + R() * w * 0.2;
          blade(p, x, hy + 30 * u, (200 + R() * 120) * u, (R() - 0.5) * 50 * u, 10 * u, P.a);
          if (R() < 0.5) p.blob(x + 4 * u, hy - 150 * u, 8 * u, 26 * u, 0.05, '#6a4426', { hatch: false });
        }
        break;
      }
      case 'cogumelos':
        mushroom(p, w * 0.08, hy + 60 * u, 3.4 * u, P.b, P.a, P.accent, P.c);
        mushroom(p, w * 0.9, hy + 50 * u, 4 * u, shade(P.b, -0.1), P.a, P.accent, P.c);
        mushroom(p, w * 0.75, hy + 30 * u, 1.6 * u, P.c, P.a, '#ffffff', P.c);
        mushroom(p, w * 0.22, hy + 26 * u, 1.3 * u, P.c, P.a, '#ffffff', P.c);
        break;
      case 'rosas': {
        root(p, [[w * 0.06, h], [w * 0.1, hy], [w * 0.06, h * 0.1]], 22 * u, 14 * u, P.a);
        root(p, [[w * 0.94, h], [w * 0.9, hy], [w * 0.95, h * 0.15]], 22 * u, 14 * u, P.a);
        for (const [x, y] of [[0.1, 0.18], [0.9, 0.22]] as Pt[]) rose(p, w * x, h * y, 70 * u, P.b);
        for (let i = 0; i < 6; i++) leaf(p, w * (i < 3 ? 0.13 : 0.87), hy - (i % 3) * 90 * u, 2 * u, i < 3 ? -0.5 : 0.5 + Math.PI, P.a);
        for (let i = 0; i < 12; i++) p.shape(p.ell(R() * w, hy + R() * (h - hy), 10 * u, 5 * u, R() * 3), P.c, {});
        break;
      }
      case 'galpao':
        p.shape(p.wob([[w * 0.04, hy + 40 * u], [w * 0.04, hy - 160 * u], [w * 0.2, hy - 160 * u], [w * 0.2, hy + 40 * u]], 2 * u), P.a, {});
        p.shape(p.ell(w * 0.12, hy - 160 * u, w * 0.08, 14 * u, 0), shade(P.a, 0.2), {});
        p.shape(p.wob([[w * 0.06, hy - 110 * u], [w * 0.18, hy - 110 * u], [w * 0.18, hy - 50 * u], [w * 0.06, hy - 50 * u]]), '#c84a2a', {});
        for (let i = 0; i < 3; i++) {
          const x = w * (0.75 + i * 0.07);
          p.limb([[x, hy + 30 * u], [x + 4 * u, hy - 100 * u]], 7 * u, 5 * u, '#8a8a90');
          p.shape(p.ell(x + 4 * u, hy - 100 * u, 12 * u, 4 * u, 0), '#8a8a90', {});
        }
        cobweb(p, w, 0, 220 * u);
        cobweb(p, 0, 0, 160 * u);
        glow(ctx, w * 0.5, hy + 40 * u, 200 * u, P.c, 0.18);
        break;
      case 'vila':
        stumpHouse(p, w * 0.14, hy + 50 * u, 1.5 * u, P);
        stumpHouse(p, w * 0.86, hy + 40 * u, 1.3 * u, P);
        mushroom(p, w * 0.32, hy + 30 * u, 1.6 * u, '#d8584a', '#efe4d4', '#fff4e0');
        for (let i = 0; i < 7; i++) lantern(p, w * (0.2 + i * 0.1), hy - 120 * u + Math.sin(i) * 16 * u, 1.3 * u, P.c);
        p.stroke(Array.from({ length: 12 }, (_, i) => [w * (0.15 + i * 0.065), hy - 130 * u + Math.sin(i * 0.9) * 14 * u] as Pt), false, 1.5 * u);
        break;
    }
  }

  // primeiro plano: capim escuro nas bordas (moldura)
  {
    const p = pen(2.5, 2);
    const dark = shade(P.groundDark, -0.25);
    for (let i = 0; i < 16; i++) {
      const left = i < 8;
      const x = left ? R() * w * 0.12 : w - R() * w * 0.12;
      blade(p, x, h + 10 * u, (120 + R() * 200) * u, (left ? 1 : -1) * (20 + R() * 50) * u, 12 * u, mix(dark, P.b, 0.25));
    }
    for (let i = 0; i < 26; i++) blade(p, R() * w, h + 6 * u, (30 + R() * 50) * u, (R() - 0.5) * 30 * u, 7 * u, mix(dark, P.b, 0.35));
  }
  // vinheta
  const vg = ctx.createRadialGradient(w / 2, h * 0.55, Math.min(w, h) * 0.3, w / 2, h * 0.55, Math.max(w, h) * 0.75);
  vg.addColorStop(0, 'rgba(20,10,5,0)');
  vg.addColorStop(1, 'rgba(20,10,5,0.55)');
  ctx.fillStyle = vg;
  ctx.fillRect(0, 0, w, h);
}

// ------------------------------------------------------------------ camada viva (por quadro)
interface Mote { x: number; y: number; vx: number; vy: number; r: number; ph: number }

export class Ambience {
  motes: Mote[] = [];
  kind: Ambient;
  color: string;
  light: string;
  constructor(id: SceneId, n = 46) {
    const P = PALETTES[id];
    this.kind = P.ambient;
    this.color = P.amb;
    this.light = P.light;
    const R = srand(id.length * 991);
    for (let i = 0; i < n; i++) this.motes.push({ x: R(), y: R(), vx: (R() - 0.5) * 0.01, vy: (R() - 0.5) * 0.01, r: 0.5 + R(), ph: R() * 6.28 });
  }

  draw(ctx: CanvasRenderingContext2D, w: number, h: number, t: number, dt: number): void {
    const u = Math.min(w, h) / 720;
    // raios de luz
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < 3; i++) {
      const x = w * (0.45 + i * 0.18) + Math.sin(t * 0.3 + i) * 20 * u;
      const a = 0.05 + Math.sin(t * 0.5 + i * 2) * 0.025;
      const g = ctx.createLinearGradient(x, 0, x - 200 * u, h);
      g.addColorStop(0, rgba(this.light, a));
      g.addColorStop(1, rgba(this.light, 0));
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.moveTo(x - 30 * u, 0);
      ctx.lineTo(x + 40 * u, 0);
      ctx.lineTo(x - 160 * u, h);
      ctx.lineTo(x - 320 * u, h);
      ctx.fill();
    }
    ctx.restore();
    const s = dt / 1000;
    for (const m of this.motes) {
      switch (this.kind) {
        case 'petals':
          m.y += s * 0.05;
          m.x += s * 0.03 + Math.sin(t + m.ph) * s * 0.02;
          break;
        case 'spores':
        case 'fireflies':
          m.y -= s * 0.012;
          m.x += Math.sin(t * 0.6 + m.ph) * s * 0.01;
          break;
        case 'mist':
          m.x += s * 0.01;
          break;
        default:
          m.x += Math.sin(t * 0.4 + m.ph) * s * 0.008;
          m.y += Math.cos(t * 0.3 + m.ph) * s * 0.006;
      }
      if (m.y > 1.05) m.y = -0.05;
      if (m.y < -0.05) m.y = 1.05;
      if (m.x > 1.05) m.x = -0.05;
      if (m.x < -0.05) m.x = 1.05;
      const x = m.x * w, y = m.y * h;
      if (this.kind === 'petals') {
        ctx.save();
        ctx.translate(x, y);
        ctx.rotate(t * 1.4 + m.ph);
        ctx.fillStyle = this.color;
        ctx.strokeStyle = 'rgba(43,29,20,0.6)';
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.ellipse(0, 0, 7 * u * m.r, 3.5 * u * m.r, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.stroke();
        ctx.restore();
      } else if (this.kind === 'mist') {
        const g = ctx.createRadialGradient(x, y, 0, x, y, 140 * u * m.r);
        g.addColorStop(0, rgba(this.color, 0.1));
        g.addColorStop(1, rgba(this.color, 0));
        ctx.fillStyle = g;
        ctx.fillRect(x - 140 * u * m.r, y - 140 * u * m.r, 280 * u * m.r, 280 * u * m.r);
      } else {
        const tw = this.kind === 'fireflies' || this.kind === 'spores' ? 0.5 + Math.sin(t * 2.5 + m.ph * 3) * 0.5 : 0.7;
        glow(ctx, x, y, 9 * u * m.r, this.color, 0.7 * tw);
        ctx.fillStyle = rgba(this.color, 0.9 * tw);
        ctx.beginPath();
        ctx.arc(x, y, 1.6 * u * m.r, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  }
}

// ------------------------------------------------------------------ mapa do jardim (pergaminho)
export interface MapSpot { id: string; x: number; y: number }

export function mapSpots(portrait: boolean): MapSpot[] {
  return portrait
    ? [
        { id: 'vila', x: 0.26, y: 0.86 }, { id: 'carvalho', x: 0.7, y: 0.73 }, { id: 'brejo', x: 0.3, y: 0.59 },
        { id: 'cogumelos', x: 0.7, y: 0.45 }, { id: 'rosas', x: 0.3, y: 0.31 }, { id: 'galpao', x: 0.68, y: 0.16 },
      ]
    : [
        { id: 'vila', x: 0.11, y: 0.74 }, { id: 'carvalho', x: 0.27, y: 0.4 }, { id: 'brejo', x: 0.43, y: 0.7 },
        { id: 'cogumelos', x: 0.58, y: 0.36 }, { id: 'rosas', x: 0.74, y: 0.66 }, { id: 'galpao', x: 0.88, y: 0.3 },
      ];
}

function drawSpotArt(p: Pen, id: string, x: number, y: number, s: number, locked: boolean): void {
  const ctx = p.ctx;
  ctx.save();
  if (locked) ctx.globalAlpha = 0.45;
  const P = PALETTES[id as SceneId];
  switch (id) {
    case 'vila':
      stumpHouse(p, x, y + 20 * s, 0.7 * s, P);
      lantern(p, x + 40 * s, y - 20 * s, 0.8 * s, P.c);
      break;
    case 'carvalho':
      root(p, [[x - 6 * s, y + 30 * s], [x - 4 * s, y - 20 * s], [x, y - 50 * s]], 26 * s, 18 * s, P.a);
      root(p, [[x - 4 * s, y + 24 * s], [x - 34 * s, y + 34 * s]], 14 * s, 4 * s, P.a);
      root(p, [[x, y + 24 * s], [x + 36 * s, y + 32 * s]], 14 * s, 4 * s, P.a);
      for (const [dx, dy, r] of [[-30, -60, 30], [20, -70, 34], [-4, -90, 30], [36, -46, 22], [-44, -40, 22]] as [number, number, number][]) p.blob(x + dx * s, y + dy * s, r * s, r * 0.8 * s, 0, P.b, { hatch: false });
      break;
    case 'brejo':
      p.shape(p.ell(x, y + 10 * s, 60 * s, 24 * s, 0), P.c, {});
      p.shape(p.ell(x - 18 * s, y + 8 * s, 16 * s, 6 * s, 0), P.b, {});
      for (let i = 0; i < 5; i++) blade(p, x + (30 + i * 6) * s, y + 14 * s, (40 + i * 8) * s, 6 * s, 4 * s, P.a);
      break;
    case 'cogumelos':
      mushroom(p, x - 20 * s, y + 24 * s, 1.1 * s, P.b, P.a, P.accent, locked ? undefined : P.c);
      mushroom(p, x + 22 * s, y + 26 * s, 0.8 * s, P.c, P.a, '#ffffff');
      mushroom(p, x + 2 * s, y + 30 * s, 0.5 * s, P.b, P.a, P.accent);
      break;
    case 'rosas':
      for (let i = 0; i < 3; i++) root(p, [[x + (i - 1) * 20 * s, y + 30 * s], [x + (i - 1) * 16 * s, y - 20 * s]], 5 * s, 3 * s, P.a);
      rose(p, x - 20 * s, y - 26 * s, 16 * s, P.b);
      rose(p, x + 18 * s, y - 34 * s, 18 * s, P.b);
      rose(p, x, y - 4 * s, 13 * s, P.c);
      break;
    case 'galpao': {
      p.shape(p.wob([[x - 44 * s, y + 30 * s], [x - 44 * s, y - 16 * s], [x + 44 * s, y - 16 * s], [x + 44 * s, y + 30 * s]]), P.b, {});
      p.shape(p.wob([[x - 54 * s, y - 14 * s], [x, y - 56 * s], [x + 54 * s, y - 14 * s]]), shade(P.b, -0.3), {});
      for (let i = -2; i <= 2; i++) p.line(x + i * 16 * s, y - 14 * s, x + i * 16 * s, y + 30 * s, 1, 'rgba(40,20,10,0.4)');
      p.shape(p.wob([[x - 10 * s, y + 30 * s], [x - 10 * s, y + 4 * s], [x + 10 * s, y + 4 * s], [x + 10 * s, y + 30 * s]]), '#2a1a10', {});
      if (!locked) glow(ctx, x, y + 10 * s, 50 * s, P.c, 0.35);
      break;
    }
  }
  ctx.restore();
}

export function paintWorldMap(ctx: CanvasRenderingContext2D, w: number, h: number, unlocked: number, cleared: Set<string>): void {
  const u = Math.min(w, h) / 720;
  const portrait = h > w * 1.1;
  // fundo de mesa
  ctx.fillStyle = '#2a1c12';
  ctx.fillRect(0, 0, w, h);
  // pergaminho
  const pad = 14 * u;
  const p = new Pen(ctx, 77, 3 * u, 2.6 * u);
  const sheet = p.wob([[pad, pad], [w * 0.5, pad + 6 * u], [w - pad, pad], [w - pad - 4 * u, h * 0.5], [w - pad, h - pad], [w * 0.5, h - pad - 6 * u], [pad, h - pad], [pad + 4 * u, h * 0.5]], 2 * u);
  p.fill(sheet, '#ecd9ae');
  ctx.save();
  p.path(sheet);
  ctx.clip();
  const R = srand(5);
  for (let i = 0; i < 18; i++) glow(ctx, R() * w, R() * h, (60 + R() * 160) * u, '#000000', 0);
  for (let i = 0; i < 14; i++) {
    ctx.fillStyle = `rgba(120,80,30,${0.04 + R() * 0.05})`;
    ctx.beginPath();
    ctx.ellipse(R() * w, R() * h, (40 + R() * 120) * u, (30 + R() * 90) * u, R() * 3, 0, Math.PI * 2);
    ctx.fill();
  }
  const vg = ctx.createRadialGradient(w / 2, h / 2, Math.min(w, h) * 0.3, w / 2, h / 2, Math.max(w, h) * 0.7);
  vg.addColorStop(0, 'rgba(90,50,20,0)');
  vg.addColorStop(1, 'rgba(90,50,20,0.35)');
  ctx.fillStyle = vg;
  ctx.fillRect(0, 0, w, h);
  // detalhes do jardim: tufos e pedrinhas
  const pp = new Pen(ctx, 9, 1.4 * u, 1.6 * u);
  pp.ink = 'rgba(60,40,20,0.55)';
  for (let i = 0; i < 40; i++) {
    const x = R() * w, y = R() * h;
    for (let k = 0; k < 3; k++) pp.line(x + k * 3 * u, y, x + (k - 1) * 5 * u, y - (8 + R() * 6) * u, 1.2 * u, 'rgba(60,70,30,0.45)');
  }
  ctx.restore();
  p.shape(sheet, null, { w: 3 * u });

  const spots = mapSpots(portrait);
  const S = (id: string) => spots.find((s) => s.id === id)!;
  // trilha pontilhada
  const order = ['vila', 'carvalho', 'brejo', 'cogumelos', 'rosas', 'galpao'];
  const trail = new Pen(ctx, 3, 1.2 * u, 2.4 * u);
  for (let i = 0; i < order.length - 1; i++) {
    const a = S(order[i]), b = S(order[i + 1]);
    const open = i <= unlocked;
    const ax = a.x * w, ay = a.y * h, bx = b.x * w, by = b.y * h;
    const mx = (ax + bx) / 2 + (i % 2 ? 40 : -40) * u, my = (ay + by) / 2 + 30 * u;
    const n = Math.round(Math.hypot(bx - ax, by - ay) / (14 * u));
    for (let k = 1; k < n; k++) {
      const t = k / n;
      const x = (1 - t) * (1 - t) * ax + 2 * (1 - t) * t * mx + t * t * bx;
      const y = (1 - t) * (1 - t) * ay + 2 * (1 - t) * t * my + t * t * by;
      if (k % 2) trail.dot(x, y, (open ? 2.6 : 1.8) * u, open ? '#6a3a1e' : 'rgba(80,60,40,0.35)');
    }
  }
  // regiões
  const s = (portrait ? 0.82 : 1) * u;
  order.forEach((id, i) => {
    const sp = S(id);
    const locked = id !== 'vila' && i - 1 > unlocked;
    drawSpotArt(new Pen(ctx, 100 + i, 1.6 * u, 2.2 * u), id, sp.x * w, sp.y * h - 30 * s, s, locked);
    if (cleared.has(id)) {
      const pen = new Pen(ctx, 200 + i, 1 * u, 3 * u);
      pen.stroke(pen.ell(sp.x * w + 46 * s, sp.y * h - 60 * s, 14 * s, 14 * s, 0), true, 2.4 * u, '#a02a1a');
      pen.stroke(pen.wob([[sp.x * w + 38 * s, sp.y * h - 60 * s], [sp.x * w + 45 * s, sp.y * h - 53 * s], [sp.x * w + 56 * s, sp.y * h - 70 * s]]), false, 3 * u, '#a02a1a');
    }
  });
  // rosa dos ventos
  const cx = portrait ? w * 0.82 : w * 0.9, cy = portrait ? h * 0.92 : h * 0.84;
  const cp = new Pen(ctx, 55, 1 * u, 2 * u);
  cp.ink = 'rgba(60,40,20,0.7)';
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * Math.PI * 2 - Math.PI / 2;
    cp.shape(cp.wob([[cx, cy], [cx + Math.cos(a + 0.25) * 10 * u, cy + Math.sin(a + 0.25) * 10 * u], [cx + Math.cos(a) * 34 * u, cy + Math.sin(a) * 34 * u], [cx + Math.cos(a - 0.25) * 10 * u, cy + Math.sin(a - 0.25) * 10 * u]], 0.5), i === 0 ? '#a02a1a' : '#c8a878', {});
  }
}

/** Fundo para o mapa de uma região: o cenário escurecido com a trilha desenhada por cima. */
export function paintPathOverlay(ctx: CanvasRenderingContext2D, w: number, h: number, edges: [Pt, Pt, boolean][]): void {
  const u = Math.min(w, h) / 720;
  ctx.fillStyle = 'rgba(20,12,6,0.42)';
  ctx.fillRect(0, 0, w, h);
  const p = new Pen(ctx, 4, 1.2 * u, 2 * u);
  for (const [a, b, open] of edges) {
    const n = Math.max(2, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / (13 * u)));
    for (let k = 1; k < n; k++) {
      if (k % 2 === 0) continue;
      const t = k / n;
      p.dot(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, (open ? 3 : 2) * u, open ? '#f4e2b8' : 'rgba(244,226,184,0.35)');
    }
  }
}

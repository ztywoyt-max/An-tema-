// Criaturas que não seguem o molde de inseto: lagartas, centopeias, lesmas, aranhas, cogumelos-vivos,
// o sapo ancião e a lagartixa. Origem nos pés, olhando para +x.
import { shade } from '../core/color.ts';
import type { CreatureLook, GearLooks, Look } from '../data/types.ts';
import type { DrawOpts } from './bug.ts';
import { drawBug } from './bug.ts';
import { drawHelmet, glow } from './gear.ts';
import type { Pt } from './sketch.ts';
import { Pen } from './sketch.ts';

function eye(p: Pen, x: number, y: number, r: number, color: string, hurt: boolean, blink: number, pupil: 'round' | 'slit' | 'flat' = 'round'): void {
  if (hurt) {
    p.line(x - r * 0.7, y - r * 0.7, x + r * 0.7, y + r * 0.7, 2);
    p.line(x + r * 0.7, y - r * 0.7, x - r * 0.7, y + r * 0.7, 2);
    return;
  }
  const e = p.ell(x, y, r, r * blink, 0, 14);
  p.fill(e, color);
  p.stroke(e, true, 1.8);
  if (blink < 0.5) return;
  if (pupil === 'slit') p.shape(p.ell(x + r * 0.1, y, r * 0.18, r * 0.8, 0, 10), '#1a1208', { w: 0.8, second: false });
  else if (pupil === 'flat') p.shape(p.ell(x + r * 0.1, y + r * 0.05, r * 0.7, r * 0.22, 0, 10), '#1a1208', { w: 0.8, second: false });
  else p.dot(x + r * 0.15, y + r * 0.1, r * 0.5, '#1a1208');
  p.dot(x - r * 0.3, y - r * 0.35, r * 0.28, '#ffffff');
}

function caterpillar(p: Pen, L: CreatureLook, o: DrawOpts, centipede: boolean): void {
  const t = o.t;
  const n = L.segments ?? 7;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const attack = o.pose === 'attack' ? 1 : o.pose === 'windup' ? -0.6 : 0;
  const segs: { x: number; y: number; r: number }[] = [];
  for (let i = 0; i < n; i++) {
    const k = i / (n - 1);
    const raise = centipede ? Math.max(0, 1 - i / 4) : Math.max(0, 1 - i / 2) * 0.4;
    const r = centipede ? 11 - k * 3 : 13 - Math.abs(k - 0.4) * 6;
    const x = 18 - i * (centipede ? 13 : 12.5) + attack * raise * 12;
    const y = -r - raise * (centipede ? 46 : 14) + Math.sin(t * 3 - i * 0.7) * 2.2 - attack * raise * 8;
    segs.push({ x, y, r });
  }
  // patas
  for (let i = segs.length - 1; i >= 0; i--) {
    const s = segs[i];
    if (centipede) {
      for (const side of [-1, 1]) {
        const ph = t * 10 + i * 0.9 + (side > 0 ? Math.PI : 0);
        const fx = s.x + Math.cos(ph) * 4 + side * 2, fy = Math.min(0, s.y + 30);
        const k: Pt = [s.x + side * 7, s.y + s.r * 0.4 - 4];
        p.limb([[s.x, s.y + s.r * 0.3], k, [fx + side * 4, fy]], 2.6, 1.2, side < 0 ? shade(L.accent, -0.3) : L.accent);
      }
    } else if (i > 0) {
      p.limb([[s.x, s.y + s.r * 0.6], [s.x + 1, -1]], 4.6, 3.2, shade(L.body, -0.2));
    }
  }
  for (let i = segs.length - 1; i >= 0; i--) {
    const s = segs[i];
    const col = centipede ? (i % 2 ? L.secondary : L.body) : L.body;
    const pts = p.blob(s.x, s.y, s.r * (centipede ? 1.05 : 1), s.r, 0.1, col, { w: 2.4 * (o.lineScale ?? 1) });
    if (!centipede && i > 0) {
      p.dot(s.x - 2, s.y - s.r * 0.5, s.r * 0.22, L.secondary);
      p.dot(s.x + 3, s.y + s.r * 0.1, s.r * 0.12, L.accent);
    }
    if (centipede && i > 0) p.stroke(p.wob([[s.x - s.r * 0.6, s.y - s.r * 0.8], [s.x - s.r * 0.2, s.y + s.r * 0.9]]), false, 1.2);
    void pts;
  }
  const h = segs[0];
  const blink = Math.sin(t * 0.8 + o.seed) > 0.985 ? 0.15 : 1;
  eye(p, h.x + h.r * 0.35, h.y - h.r * 0.25, h.r * 0.36, L.eye, hurt, blink);
  if (centipede) {
    // forcípulas (pinças venenosas) e antenas
    for (const s of [-1, 1]) {
      p.limb([[h.x + h.r * 0.6, h.y + h.r * 0.5], [h.x + h.r * 1.4, h.y + h.r * 0.6 + s * 3], [h.x + h.r * 1.6 + attack * 4, h.y + h.r * 0.1 + s * 5]], 3.4, 1, shade(L.accent, -0.1));
      const sw = Math.sin(t * 2 + s) * 0.15;
      const a0: Pt = [h.x + h.r * 0.2, h.y - h.r * 0.8];
      p.limb([a0, [a0[0] + 10, a0[1] - 14 + s * 3], [a0[0] + 24 + sw * 20, a0[1] - 18 + s * 5]], 2.2, 0.8, L.body);
    }
  } else {
    p.limb([[h.x + h.r * 0.1, h.y - h.r * 0.8], [h.x + h.r * 0.4, h.y - h.r * 1.5]], 2, 1, L.body);
    p.stroke(p.wob([[h.x + h.r * 0.6, h.y + h.r * 0.35], [h.x + h.r * 0.85, h.y + h.r * 0.5]]), false, 1.6);
  }
  if (L.extra === 'crown') drawHelmet(p, { shape: 'crown', c1: '#f2c23a', c2: '#d8322a' }, h.x, h.y, h.r, t);
}

function slug(p: Pen, L: CreatureLook, o: DrawOpts, snail: boolean): void {
  const t = o.t;
  const ctx = p.ctx;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const stretch = o.pose === 'attack' ? 10 : o.pose === 'windup' ? -6 : 0;
  const wave = Math.sin(t * 2) * 2;
  if (L.glow) glow(ctx, -5, -20, 60, L.secondary, 0.35 + Math.sin(t * 2) * 0.1);
  const bodyPts: Pt[] = p.wob([
    [32 + stretch, -6], [36 + stretch, -22], [28 + stretch, -34], [14, -32 + wave * 0.3], [-6, -26], [-30, -16], [-52, -6], [-58, 0], [-20, 0], [20, 0],
  ], 0.6);
  p.fill(bodyPts, L.body);
  p.shadeIn(bodyPts, -6, -16, 44, 18, 0, 0.25, 0.35, false);
  // brilho úmido
  p.stroke(p.wob([[-30, -12], [-10, -20], [10, -25]]), false, 2, 'rgba(255,255,255,0.45)');
  p.shape(bodyPts, null, { w: 2.5 * (o.lineScale ?? 1) });
  // manto
  p.shape(p.ell(-4, -24 + wave * 0.2, 18, 8, -0.1), L.secondary, { w: 1.8 });
  if (snail) {
    const sx = -10, sy = -46;
    p.blob(sx, sy, 26, 24, 0, L.secondary, { w: 2.6 });
    const sp: Pt[] = [];
    for (let i = 0; i < 34; i++) {
      const a = i * 0.38;
      const r = 22 - i * 0.6;
      sp.push([sx + Math.cos(a) * r, sy + Math.sin(a) * r]);
    }
    p.stroke(sp, false, 2.2, p.col(shade(L.secondary, -0.4)));
    p.stroke(p.wob([[sx - 20, sy + 12], [sx + 4, sy + 22], [sx + 22, sy + 10]]), false, 1.2, 'rgba(40,20,10,0.4)');
  }
  // tentáculos com olhos
  const hx = 28 + stretch, hy = -30;
  const sway = Math.sin(t * 1.8) * 3;
  for (const s of [-1, 1]) {
    const tip: Pt = [hx + 8 + s * 5 + sway, hy - 24 + s * 2];
    p.limb([[hx, hy], [hx + 4 + s * 2, hy - 12], tip], 3.6, 2.4, L.body);
    const blink = Math.sin(t * 0.7 + o.seed + s) > 0.98 ? 0.2 : 1;
    if (s > 0) eye(p, tip[0], tip[1], 4.4, L.eye === '#24241a' ? '#2a2418' : L.eye, hurt, blink);
    else p.dot(tip[0], tip[1], 3.6, shade(L.body, -0.3));
  }
  p.limb([[hx + 6, hy + 10], [hx + 12, hy + 14]], 2.4, 1.6, L.body);
  p.stroke(p.wob([[hx + 4, hy + 18], [hx + 10, hy + 19]]), false, 1.4);
}

function spider(p: Pen, L: CreatureLook, o: DrawOpts): void {
  const t = o.t;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const atk = o.pose === 'attack' ? 1 : o.pose === 'windup' ? -1 : 0;
  const ls = o.lineScale ?? 1;
  const C = { x: 8 + atk * 8, y: -34 - Math.sin(t * 3) * 1.5 };
  const Ab = { x: C.x - 30, y: C.y - 8 };
  const leg = (i: number, side: number) => {
    const ph = t * 5 + i * 1.3 + (side > 0 ? 0 : Math.PI);
    const baseX = C.x - 6 + i * 5;
    const reach = (i - 1.5) * 27 + (side < 0 ? -4 : 4);
    const foot: Pt = [baseX + reach * 1.45 + Math.sin(ph) * 2.5, -1];
    const knee: Pt = [baseX + reach * 0.85, C.y - 22 + Math.abs(i - 1.5) * 3 + Math.sin(ph) * 1.5];
    const col = side < 0 ? shade(L.body, -0.35) : L.body;
    p.limb([[baseX, C.y + 2], knee, [(knee[0] + foot[0]) / 2 + reach * 0.15, (knee[1] + foot[1]) / 2], foot], 4, 1.4, col);
  };
  for (let i = 0; i < 4; i++) leg(i, -1);
  // abdômen
  const ab = p.blob(Ab.x, Ab.y, 24, 20, -0.25, L.secondary, { w: 2.6 * ls });
  p.ctx.save();
  p.path(ab);
  p.ctx.clip();
  for (let i = 0; i < 3; i++) p.shape(p.wob([[Ab.x - 10 + i * 8, Ab.y - 16], [Ab.x - 4 + i * 8, Ab.y - 8], [Ab.x - 10 + i * 8, Ab.y]]), L.accent, { w: 1, second: false });
  p.ctx.restore();
  // cefalotórax
  p.blob(C.x, C.y, 15, 12, 0.1, L.body, { w: 2.6 * ls });
  for (let i = 0; i < 4; i++) leg(i, 1);
  // quelíceras
  for (const s of [-1, 1]) p.limb([[C.x + 12, C.y + 4 + s * 2], [C.x + 17 + atk * 3, C.y + 10 + s * 2]], 4, 1.6, shade(L.body, -0.2));
  // olhos (2 grandes + pequenos)
  const blink = Math.sin(t * 0.7 + o.seed) > 0.985 ? 0.15 : 1;
  eye(p, C.x + 8, C.y - 5, 4.2, L.eye, hurt, blink);
  eye(p, C.x + 2, C.y - 7, 3.4, L.eye, hurt, blink);
  if (!hurt) {
    p.dot(C.x + 12, C.y - 1, 1.6, L.eye);
    p.dot(C.x - 3, C.y - 8, 1.6, L.eye);
  }
}

function sporeling(p: Pen, L: CreatureLook, o: DrawOpts): void {
  const t = o.t;
  const ctx = p.ctx;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const hop = Math.abs(Math.sin(t * 3)) * 3;
  const sq = o.pose === 'windup' ? 0.85 : o.pose === 'attack' ? 1.1 : 1;
  ctx.save();
  ctx.scale(1, sq);
  // perninhas
  for (const s of [-1, 1]) p.limb([[s * 7, -14 - hop], [s * 9, -6], [s * 10, 0]], 4, 3, shade(L.body, -0.15));
  // caule-corpo
  const stem = p.wob([[-13, -12 - hop], [13, -12 - hop], [11, -44 - hop], [-11, -44 - hop]], 0.6);
  p.shape(stem, L.body, { w: 2.4 });
  // olhos no caule
  const blink = Math.sin(t * 0.9 + o.seed) > 0.985 ? 0.15 : 1;
  eye(p, 4, -32 - hop, 4.4, L.eye, hurt, blink);
  eye(p, -6, -32 - hop, 3.6, L.eye, hurt, blink);
  p.stroke(p.wob([[-3, -22 - hop], [1, -20 - hop], [5, -22 - hop]]), false, 1.4);
  // chapéu
  if (L.glow) glow(ctx, 0, -54 - hop, 44, L.accent, 0.3 + Math.sin(t * 2.4) * 0.12);
  const cap = p.wob([[-30, -42 - hop], [-24, -60 - hop], [-8, -72 - hop], [10, -72 - hop], [26, -60 - hop], [30, -42 - hop]], 0.8);
  p.fill(cap, L.secondary);
  p.shadeIn(cap, 0, -56 - hop, 30, 16, 0, 0.3, 0.25, false);
  p.shape(cap, null, { w: 2.5 });
  for (const [x, y, r] of [[-14, -55, 4], [2, -64, 5], [16, -52, 3.5], [-2, -50, 2.6]] as [number, number, number][]) p.dot(x, y - hop, r, L.accent);
  for (let i = -3; i <= 3; i++) p.line(i * 8, -42 - hop, i * 7, -46 - hop, 1, 'rgba(40,20,30,0.5)');
  ctx.restore();
}

function toad(p: Pen, L: CreatureLook, o: DrawOpts): void {
  const t = o.t;
  const ctx = p.ctx;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const breath = Math.sin(t * 1.6) * 2;
  const atk = o.pose === 'attack' ? 1 : o.pose === 'windup' ? -1 : 0;
  const ls = o.lineScale ?? 1;
  const croak = o.pose === 'cast' ? 1 : 0;
  // pata traseira
  p.blob(-30, -18, 26, 18, -0.2, shade(L.body, -0.1), { w: 2.6 * ls });
  p.limb([[-40, -6], [-20, -2], [-4, 0]], 9, 6, shade(L.body, -0.15));
  // corpo
  const bodyPts = p.wob([[44 + atk * 8, -30], [36 + atk * 6, -58 - breath], [10, -78 - breath], [-26, -72 - breath], [-50, -46], [-46, -14], [-10, -6], [30, -8]], 1.2);
  p.fill(bodyPts, L.body);
  p.shadeIn(bodyPts, 0, -40, 50, 38, 0, 0.3, 0.2, true);
  // verrugas
  const warts: Pt[] = [[-24, -56], [-10, -62], [-34, -40], [-16, -38], [4, -52], [-30, -24], [16, -64]];
  for (const [x, y] of warts) p.blob(x, y - breath * 0.5, 3.4, 2.8, 0, L.accent, { w: 1, hatch: false, shade: 0.1 });
  p.shape(bodyPts, null, { w: 2.8 * ls });
  // papo
  const throat = p.ell(28 + atk * 6, -22 + croak * 4, 18 + croak * 10, 11 + croak * 9, 0.1, 16);
  p.fill(throat, L.secondary);
  p.shape(throat, null, { w: 2 * ls });
  // boca
  p.stroke(p.wob([[46 + atk * 9, -36], [30, -32], [6, -36]]), false, 2.4 * ls);
  // pata dianteira
  p.limb([[18, -20], [24, -8], [30, 0]], 7, 4.5, shade(L.body, -0.05));
  for (const d of [-4, 0, 4]) p.dot(31 + d, 0, 2.6, shade(L.body, -0.05));
  // olhos no topo
  const blink = Math.sin(t * 0.6 + o.seed) > 0.985 ? 0.15 : 1;
  for (const [x, s] of [[10, 1], [-6, 0.85]] as [number, number][]) {
    p.blob(x, -74 - breath, 11 * s, 9 * s, 0, L.body, { w: 2.2 * ls, hatch: false });
    eye(p, x + 1, -76 - breath, 7.5 * s, L.eye, hurt, blink, 'flat');
  }
  void ctx;
}

function gecko(p: Pen, L: CreatureLook, o: DrawOpts): void {
  const t = o.t;
  const hurt = o.pose === 'hurt' || o.pose === 'dead';
  const atk = o.pose === 'attack' ? 1 : o.pose === 'windup' ? -1 : 0;
  const ls = o.lineScale ?? 1;
  const tailW = Math.sin(t * 2.2) * 6;
  // cauda
  const tail: Pt[] = [[-30, -18], [-56, -14 + tailW * 0.3], [-80, -8 + tailW * 0.6], [-100, -16 + tailW], [-112, -30 + tailW * 1.2]];
  p.limb(tail, 16, 3, L.body);
  for (let i = 1; i < 4; i++) p.dot(tail[i][0], tail[i][1] - 2, 3 - i * 0.5, L.accent);
  // patas de trás
  const foot = (x: number, ph: number, col: string) => {
    const k: Pt = [x - 6, -30 + Math.sin(t * 2 + ph) * 2];
    p.limb([[x, -22], k, [x + 8, 0]], 7, 4, col);
    for (const d of [-4, 0, 4]) p.blob(x + 8 + d, 0, 2.6, 2.2, 0, col, { w: 1, hatch: false });
  };
  foot(-26, 0, shade(L.body, -0.3));
  foot(24 + atk * 4, 2, shade(L.body, -0.3));
  // corpo
  const bodyPts = p.wob([[48 + atk * 12, -32], [30, -40], [0, -42], [-30, -34], [-40, -20], [-20, -12], [20, -14], [44 + atk * 12, -20]], 1);
  p.fill(bodyPts, L.body);
  const ctx = p.ctx;
  ctx.save();
  p.path(bodyPts);
  ctx.clip();
  for (let i = 0; i < 7; i++) p.dot(-28 + i * 10, -32 + (i % 2) * 6, 3.2, L.accent);
  ctx.restore();
  p.shadeIn(bodyPts, 0, -28, 44, 14, 0, 0.28, 0.25, true);
  p.shape(bodyPts, null, { w: 2.6 * ls });
  foot(-18, 1, shade(L.body, -0.08));
  foot(30 + atk * 6, 3, shade(L.body, -0.08));
  // cabeça
  const hx = 56 + atk * 16, hy = -34;
  const head = p.wob([[hx + 26, hy + 4], [hx + 16, hy - 12], [hx - 2, hy - 14], [hx - 12, hy - 4], [hx - 8, hy + 10], [hx + 14, hy + 12]], 0.6);
  p.shape(head, L.secondary, { w: 2.6 * ls });
  p.stroke(p.wob([[hx + 24, hy + 5], [hx + 6, hy + 6], [hx - 6, hy + 2]]), false, 1.8);
  const blink = Math.sin(t * 0.6 + o.seed) > 0.985 ? 0.15 : 1;
  eye(p, hx + 6, hy - 6, 6.5, '#d8c060', hurt, blink, 'slit');
  void L.eye;
}

export function drawLook(ctx: CanvasRenderingContext2D, look: Look, gear: GearLooks, o: DrawOpts): void {
  if (look.kind === 'bug') {
    drawBug(ctx, look, gear, o);
    return;
  }
  const p = new Pen(ctx, o.seed, 1.05, 2.5 * (o.lineScale ?? 1));
  p.flash = o.flash ?? 0;
  if (o.flashColor) p.flashColor = o.flashColor;
  switch (look.kind) {
    case 'caterpillar': caterpillar(p, look, o, false); break;
    case 'centipede': caterpillar(p, look, o, true); break;
    case 'slug': slug(p, look, o, false); break;
    case 'snail': slug(p, look, o, true); break;
    case 'spider': spider(p, look, o); break;
    case 'sporeling': sporeling(p, look, o); break;
    case 'toad': toad(p, look, o); break;
    case 'gecko': gecko(p, look, o); break;
  }
}

/** Tamanho aproximado (unidades locais) — usado para cliques, barras e câmera. */
export function lookBox(look: Look): { w: number; h: number; cx: number } {
  switch (look.kind) {
    case 'bug': return { w: 84, h: 106, cx: -6 };
    case 'caterpillar': return { w: 30 + (look.segments ?? 7) * 12.5, h: 46, cx: 18 - ((look.segments ?? 7) * 12.5) / 2 };
    case 'centipede': return { w: 30 + (look.segments ?? 9) * 13, h: 76, cx: 18 - ((look.segments ?? 9) * 13) / 2 };
    case 'slug': return { w: 96, h: 64, cx: -10 };
    case 'snail': return { w: 96, h: 76, cx: -10 };
    case 'spider': return { w: 100, h: 66, cx: -8 };
    case 'sporeling': return { w: 64, h: 78, cx: 0 };
    case 'toad': return { w: 110, h: 92, cx: 0 };
    case 'gecko': return { w: 190, h: 52, cx: -20 };
  }
}

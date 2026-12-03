// Efeitos visuais chapados e angulosos (inspirados em Arcane): cortes em pincel, estilhaços,
// fitas de energia serpenteando, anéis, números de dano, tremor de tela e quadros de impacto.
import { mixHex, srand } from './sketch.ts';
import { cam, project } from './world3d.ts';

type V3 = { x: number; y: number; z: number };

interface Fx {
  t: number;
  dur: number;
  draw: (ctx: CanvasRenderingContext2D, k: number, dt: number) => void;
  done?: () => void;
}

const list: Fx[] = [];
let shakeAmt = 0;
let shakeT = 0;
let flashA = 0;
let flashColor = '#ffffff';
let invertT = 0;
let lines = 0;

export function clearFx(): void {
  list.length = 0;
  shakeAmt = 0;
  flashA = 0;
  invertT = 0;
  lines = 0;
}

function add(dur: number, draw: Fx['draw'], done?: () => void): void {
  list.push({ t: 0, dur, draw, done });
}

export function shake(amount: number, dur = 0.25): void {
  shakeAmt = Math.max(shakeAmt, amount);
  shakeT = Math.max(shakeT, dur);
}

export function screenFlash(color: string, a = 0.6): void {
  flashColor = color;
  flashA = Math.max(flashA, a);
}

/** Quadro de impacto: inverte as cores por um instante (como nos animes). */
export function impactFrame(dur = 0.07): void {
  invertT = Math.max(invertT, dur);
}

/** Linhas de velocidade convergindo (críticos, chefes). */
export function speedLines(a = 1): void {
  lines = Math.max(lines, a);
}

// ------------------------------------------------------------------ primitivas
function at(p: V3) {
  return project(p.x, p.y, p.z);
}

/** Corte de pincel: meia-lua afinando nas pontas, núcleo claro. */
export function slash(p: V3, color: string, angle: number, size = 1, dur = 0.28): void {
  const seed = Math.random() * 1e5;
  add(dur, (ctx, k) => {
    const q = at(p);
    if (!q) return;
    const R = q.k * 0.55 * size;
    const grow = Math.min(1, k * 3.2);
    const fade = k < 0.5 ? 1 : 1 - (k - 0.5) * 2;
    const a0 = angle - 1.4, a1 = angle - 1.4 + 2.8 * grow;
    const pts: [number, number][] = [];
    const inner: [number, number][] = [];
    const N = 14;
    const r = srand(seed);
    for (let i = 0; i <= N; i++) {
      const u = i / N;
      const a = a0 + (a1 - a0) * u;
      const w = Math.sin(u * Math.PI) * R * 0.32 * (0.85 + r() * 0.3);
      pts.push([q.x + Math.cos(a) * (R + w * 0.5), q.y + Math.sin(a) * (R + w * 0.5) * 0.75]);
      inner.push([q.x + Math.cos(a) * (R - w), q.y + Math.sin(a) * (R - w) * 0.75]);
    }
    ctx.save();
    ctx.globalAlpha = fade;
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.moveTo(pts[0][0], pts[0][1]);
    for (const v of pts) ctx.lineTo(v[0], v[1]);
    for (let i = inner.length - 1; i >= 0; i--) ctx.lineTo(inner[i][0], inner[i][1]);
    ctx.closePath();
    ctx.fill();
    // núcleo branco
    ctx.fillStyle = mixHex(color, '#ffffff', 0.75);
    ctx.beginPath();
    for (let i = 0; i <= N; i++) {
      const [x, y] = pts[i], [ix, iy] = inner[i];
      const m: [number, number] = [x * 0.7 + ix * 0.3, y * 0.7 + iy * 0.3];
      if (i === 0) ctx.moveTo(m[0], m[1]);
      else ctx.lineTo(m[0], m[1]);
    }
    for (let i = N; i >= 0; i--) ctx.lineTo(pts[i][0], pts[i][1]);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  });
}

/** Explosão de estilhaços angulosos + anel. */
export function impact(p: V3, color: string, size = 1, n = 9): void {
  const seed = Math.random() * 1e5;
  add(0.42, (ctx, k) => {
    const q = at(p);
    if (!q) return;
    const R = q.k * 0.5 * size;
    const r = srand(seed);
    ctx.save();
    // clarão central
    if (k < 0.35) {
      ctx.globalAlpha = 1 - k / 0.35;
      ctx.fillStyle = '#ffffff';
      star(ctx, q.x, q.y, R * (0.5 + k * 1.2), R * 0.12, 4, r() * 0.5);
      ctx.fillStyle = color;
      star(ctx, q.x, q.y, R * (0.35 + k), R * 0.1, 4, 0.78);
    }
    // estilhaços
    ctx.globalAlpha = Math.max(0, 1 - k * 1.1);
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2 + r() * 0.5;
      const d = R * (0.3 + k * (1.1 + r() * 0.8));
      const l = R * (0.25 + r() * 0.25) * (1 - k);
      const x = q.x + Math.cos(a) * d, y = q.y + Math.sin(a) * d * 0.8;
      ctx.fillStyle = i % 3 ? color : '#ffffff';
      ctx.beginPath();
      ctx.moveTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
      ctx.lineTo(x + Math.cos(a + 1.7) * l * 0.25, y + Math.sin(a + 1.7) * l * 0.25);
      ctx.lineTo(x - Math.cos(a) * l * 0.4, y - Math.sin(a) * l * 0.4);
      ctx.lineTo(x + Math.cos(a - 1.7) * l * 0.25, y + Math.sin(a - 1.7) * l * 0.25);
      ctx.closePath();
      ctx.fill();
    }
    // anel
    ctx.globalAlpha = Math.max(0, 0.9 - k);
    ctx.strokeStyle = color;
    ctx.lineWidth = Math.max(1.5, R * 0.08 * (1 - k));
    ctx.beginPath();
    ctx.ellipse(q.x, q.y, R * (0.4 + k * 1.3), R * (0.3 + k), 0, 0, Math.PI * 2);
    ctx.stroke();
    ctx.restore();
  });
}

function star(ctx: CanvasRenderingContext2D, x: number, y: number, R: number, r: number, n: number, rot: number): void {
  ctx.beginPath();
  for (let i = 0; i < n * 2; i++) {
    const a = rot + (i / (n * 2)) * Math.PI * 2;
    const rr = i % 2 ? r : R;
    const px = x + Math.cos(a) * rr, py = y + Math.sin(a) * rr;
    if (i === 0) ctx.moveTo(px, py);
    else ctx.lineTo(px, py);
  }
  ctx.closePath();
  ctx.fill();
}

/** Partículas com gravidade (lascas, gotas, pétalas). */
export function burst(p: V3, colors: string[], n = 12, opts: { speed?: number; grav?: number; up?: number; size?: number; dur?: number; shape?: 'shard' | 'petal' | 'dot' } = {}): void {
  const parts = Array.from({ length: n }, () => {
    const a = Math.random() * Math.PI * 2;
    const sp = (opts.speed ?? 2.2) * (0.4 + Math.random());
    return { x: p.x, y: p.y, z: p.z, vx: Math.cos(a) * sp, vy: (opts.up ?? 1.5) * (0.5 + Math.random()), vz: Math.sin(a) * sp * 0.4, c: colors[Math.floor(Math.random() * colors.length)], r: Math.random() * 6, s: (0.5 + Math.random()) * (opts.size ?? 1) };
  });
  const g = opts.grav ?? 6;
  add(opts.dur ?? 0.8, (ctx, k, dt) => {
    ctx.save();
    for (const q of parts) {
      q.vy -= g * dt;
      q.x += q.vx * dt;
      q.y = Math.max(0, q.y + q.vy * dt);
      q.z += q.vz * dt;
      q.r += dt * 8;
      const s = at(q);
      if (!s) continue;
      const sz = s.k * 0.035 * q.s;
      ctx.globalAlpha = Math.max(0, 1 - k);
      ctx.fillStyle = q.c;
      ctx.beginPath();
      if (opts.shape === 'dot') ctx.rect(s.x - sz / 2, s.y - sz / 2, sz, sz);
      else if (opts.shape === 'petal') {
        ctx.moveTo(s.x + Math.cos(q.r) * sz * 1.6, s.y + Math.sin(q.r) * sz * 0.8);
        ctx.lineTo(s.x - Math.sin(q.r) * sz * 0.6, s.y + Math.cos(q.r) * sz * 0.6);
        ctx.lineTo(s.x - Math.cos(q.r) * sz * 1.6, s.y - Math.sin(q.r) * sz * 0.8);
      } else {
        ctx.moveTo(s.x + Math.cos(q.r) * sz * 1.5, s.y + Math.sin(q.r) * sz * 1.5);
        ctx.lineTo(s.x + Math.cos(q.r + 2.4) * sz * 0.7, s.y + Math.sin(q.r + 2.4) * sz * 0.7);
        ctx.lineTo(s.x + Math.cos(q.r + 3.9) * sz * 0.7, s.y + Math.sin(q.r + 3.9) * sz * 0.7);
      }
      ctx.closePath();
      ctx.fill();
    }
    ctx.restore();
  });
}

/** Nuvem chapada que cresce e se desfaz (pó, pólen, esporos, fumaça). */
export function puff(p: V3, color: string, size = 1, n = 6, dur = 0.7): void {
  const seed = Math.random() * 1e5;
  add(dur, (ctx, k) => {
    const q = at(p);
    if (!q) return;
    const r = srand(seed);
    ctx.save();
    for (let i = 0; i < n; i++) {
      const a = r() * Math.PI * 2;
      const d = q.k * 0.25 * size * (0.3 + k) * r();
      const R = q.k * 0.16 * size * (0.5 + k * 0.9) * (0.6 + r() * 0.6);
      ctx.globalAlpha = Math.max(0, (1 - k) * 0.65);
      ctx.fillStyle = i % 2 ? color : mixHex(color, '#ffffff', 0.35);
      poly(ctx, q.x + Math.cos(a) * d, q.y + Math.sin(a) * d * 0.6 - k * q.k * 0.2, R, 6, r() * 3);
    }
    ctx.restore();
  });
}

function poly(ctx: CanvasRenderingContext2D, x: number, y: number, R: number, n: number, rot: number): void {
  ctx.beginPath();
  for (let i = 0; i < n; i++) {
    const a = rot + (i / n) * Math.PI * 2;
    const px = x + Math.cos(a) * R, py = y + Math.sin(a) * R * 0.8;
    if (i === 0) ctx.moveTo(px, py);
    else ctx.lineTo(px, py);
  }
  ctx.closePath();
  ctx.fill();
}

/** Anel no chão (cura, bênção, provocação). */
export function groundRing(p: V3, color: string, size = 1, dur = 0.7): void {
  add(dur, (ctx, k) => {
    ctx.save();
    ctx.globalAlpha = Math.max(0, 1 - k);
    ctx.strokeStyle = color;
    const pts: [number, number][] = [];
    const R = 0.35 + k * 0.6 * size;
    for (let i = 0; i < 16; i++) {
      const a = (i / 16) * Math.PI * 2;
      const q = project(p.x + Math.cos(a) * R, 0.02, p.z + Math.sin(a) * R * 0.7);
      if (q) pts.push([q.x, q.y]);
    }
    const c = at(p);
    ctx.lineWidth = Math.max(2, (c?.k ?? 100) * 0.03 * (1 - k));
    ctx.beginPath();
    pts.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
    ctx.closePath();
    ctx.stroke();
    ctx.restore();
  });
}

/** Faíscas subindo (cura, buffs). */
export function rise(p: V3, color: string, n = 10, h = 1.2): void {
  const parts = Array.from({ length: n }, () => ({ x: p.x + (Math.random() - 0.5) * 0.6, z: p.z + (Math.random() - 0.5) * 0.3, d: Math.random() * 0.4, s: 0.6 + Math.random() }));
  add(0.9, (ctx, k) => {
    ctx.save();
    for (const q of parts) {
      const u = Math.max(0, k - q.d) / (1 - q.d);
      if (u <= 0) continue;
      const s = project(q.x, p.y + u * h, q.z);
      if (!s) continue;
      const sz = s.k * 0.03 * q.s;
      ctx.globalAlpha = Math.max(0, 1 - u);
      ctx.fillStyle = q.s > 1.1 ? '#ffffff' : color;
      ctx.beginPath();
      ctx.moveTo(s.x, s.y - sz * 2);
      ctx.lineTo(s.x + sz, s.y);
      ctx.lineTo(s.x, s.y + sz * 2);
      ctx.lineTo(s.x - sz, s.y);
      ctx.fill();
    }
    ctx.restore();
  });
}

/**
 * Fita de energia serpenteando (como a serpente verde de Arcane): uma faixa de pincel
 * que corre do lançador ao alvo, afinando nas pontas. Resolve quando chega.
 */
export function ribbon(a: V3, b: V3, color: string, dur = 0.5, width = 1, wiggle = 1): Promise<void> {
  const seed = Math.random() * 1e5;
  return new Promise((res) => {
    let fired = false;
    add(dur + 0.35, (ctx, k) => {
      const T = (dur + 0.35) * k;
      const head = Math.min(1, T / dur);
      const tail = Math.max(0, (T - dur * 0.45) / (dur * 0.9));
      if (head >= 1 && !fired) {
        fired = true;
        res();
      }
      const N = 26;
      const pts: { x: number; y: number; w: number }[] = [];
      for (let i = 0; i <= N; i++) {
        const u = tail + (head - tail) * (i / N);
        const x = a.x + (b.x - a.x) * u;
        const y = a.y + (b.y - a.y) * u + Math.sin(u * Math.PI) * 0.6 * wiggle;
        const z = a.z + (b.z - a.z) * u;
        const q = project(x, y, z);
        if (!q) continue;
        const wav = Math.sin(u * 12 + seed + T * 9) * q.k * 0.08 * wiggle;
        pts.push({ x: q.x, y: q.y + wav, w: q.k * 0.07 * width * Math.sin((i / N) * Math.PI) });
      }
      if (pts.length < 3) return;
      const L: [number, number][] = [], R: [number, number][] = [];
      for (let i = 0; i < pts.length; i++) {
        const p0 = pts[Math.max(0, i - 1)], p1 = pts[Math.min(pts.length - 1, i + 1)];
        let dx = p1.x - p0.x, dy = p1.y - p0.y;
        const l = Math.hypot(dx, dy) || 1;
        dx /= l;
        dy /= l;
        L.push([pts[i].x - dy * pts[i].w, pts[i].y + dx * pts[i].w]);
        R.push([pts[i].x + dy * pts[i].w, pts[i].y - dx * pts[i].w]);
      }
      ctx.save();
      ctx.globalAlpha = tail > 0.8 ? (1 - tail) * 5 : 1;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.moveTo(L[0][0], L[0][1]);
      for (const v of L) ctx.lineTo(v[0], v[1]);
      for (let i = R.length - 1; i >= 0; i--) ctx.lineTo(R[i][0], R[i][1]);
      ctx.closePath();
      ctx.fill();
      // brilho interno deslocado (dois tons)
      ctx.fillStyle = mixHex(color, '#ffffff', 0.6);
      ctx.beginPath();
      ctx.moveTo(L[0][0], L[0][1]);
      for (let i = 0; i < L.length; i++) ctx.lineTo(L[i][0] * 0.6 + pts[i].x * 0.4, L[i][1] * 0.6 + pts[i].y * 0.4);
      for (let i = L.length - 1; i >= 0; i--) ctx.lineTo(pts[i].x, pts[i].y);
      ctx.closePath();
      ctx.fill();
      // cabeça
      const h = pts[pts.length - 1];
      if (head < 1) {
        ctx.fillStyle = '#ffffff';
        poly(ctx, h.x, h.y, h.w * 0 + (pts[Math.floor(pts.length / 2)].w || 6) * 0.9, 5, T * 10);
      }
      ctx.restore();
    });
  });
}

export type ProjKind = 'thorn' | 'orb' | 'silk' | 'fire' | 'acid' | 'ball' | 'sting' | 'note' | 'web' | 'spore';

/** Projétil do lançador até o alvo. Resolve na chegada. */
export function projectile(a: V3, b: V3, kind: ProjKind, color: string, dur = 0.35, arc = 0.4): Promise<void> {
  return new Promise((res) => {
    const trail: [number, number][] = [];
    add(dur, (ctx, k) => {
      const x = a.x + (b.x - a.x) * k;
      const y = a.y + (b.y - a.y) * k + Math.sin(k * Math.PI) * arc;
      const z = a.z + (b.z - a.z) * k;
      const q = project(x, y, z);
      if (!q) return;
      trail.push([q.x, q.y]);
      if (trail.length > 8) trail.shift();
      const s = q.k * 0.06;
      ctx.save();
      // rastro chapado
      ctx.strokeStyle = color;
      ctx.lineCap = 'round';
      for (let i = 1; i < trail.length; i++) {
        ctx.globalAlpha = (i / trail.length) * 0.6;
        ctx.lineWidth = s * (i / trail.length) * (kind === 'silk' || kind === 'web' ? 0.3 : 1.1);
        ctx.beginPath();
        ctx.moveTo(trail[i - 1][0], trail[i - 1][1]);
        ctx.lineTo(trail[i][0], trail[i][1]);
        ctx.stroke();
      }
      ctx.globalAlpha = 1;
      const dir = Math.atan2(trail.length > 1 ? q.y - trail[trail.length - 2][1] : 0, trail.length > 1 ? q.x - trail[trail.length - 2][0] : 1);
      ctx.translate(q.x, q.y);
      ctx.rotate(dir);
      switch (kind) {
        case 'thorn':
        case 'sting':
          ctx.fillStyle = kind === 'sting' ? '#2b1d14' : '#8a5a3a';
          ctx.beginPath();
          ctx.moveTo(s * 2.4, 0);
          ctx.lineTo(-s * 1.6, -s * 0.35);
          ctx.lineTo(-s * 1.6, s * 0.35);
          ctx.fill();
          ctx.fillStyle = color;
          ctx.fillRect(-s * 1.9, -s * 0.5, s * 0.6, s);
          break;
        case 'note':
          ctx.fillStyle = color;
          poly(ctx, 0, 0, s * 0.8, 5, k * 9);
          ctx.fillRect(s * 0.5, -s * 2, s * 0.25, s * 2);
          break;
        case 'silk':
        case 'web':
          ctx.restore();
          ctx.save();
          {
            const q0 = project(a.x, a.y, a.z);
            if (q0) {
              ctx.strokeStyle = '#f4f8ff';
              ctx.lineWidth = Math.max(1.2, s * 0.2);
              ctx.beginPath();
              ctx.moveTo(q0.x, q0.y);
              ctx.quadraticCurveTo((q0.x + q.x) / 2, Math.min(q0.y, q.y) - s * 3, q.x, q.y);
              ctx.stroke();
            }
            ctx.fillStyle = '#ffffff';
            poly(ctx, q.x, q.y, s * 0.7, 6, 0);
          }
          break;
        default:
          ctx.fillStyle = color;
          poly(ctx, 0, 0, s * (kind === 'ball' ? 1.6 : 1.1), 7, k * 6);
          ctx.fillStyle = mixHex(color, '#ffffff', 0.55);
          poly(ctx, -s * 0.25, -s * 0.25, s * 0.5, 5, k * 6);
      }
      ctx.restore();
    }, () => res());
  });
}

/** Número de dano / texto flutuante (Bebas Neue). */
export function floatText(p: V3, text: string, color: string, opts: { size?: number; crit?: boolean; small?: boolean; dur?: number } = {}): void {
  const dx = (Math.random() - 0.5) * 0.3;
  add(opts.dur ?? (opts.crit ? 1.3 : 1.05), (ctx, k) => {
    const q = project(p.x + dx, p.y + k * 0.55, p.z);
    if (!q) return;
    const base = Math.max(16, q.k * 0.24) * (opts.size ?? 1) * (opts.small ? 0.65 : 1) * (opts.crit ? 1.45 : 1);
    const pop = k < 0.12 ? 0.5 + (k / 0.12) * 0.9 : k < 0.22 ? 1.4 - ((k - 0.12) / 0.1) * 0.4 : 1;
    const sz = base * pop;
    ctx.save();
    ctx.globalAlpha = k > 0.75 ? (1 - k) / 0.25 : 1;
    ctx.font = `${Math.round(sz)}px 'Bebas Neue', 'Barlow Condensed', sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'alphabetic';
    const x = q.x + (opts.crit && k < 0.2 ? (Math.random() - 0.5) * 6 : 0);
    ctx.lineJoin = 'miter';
    ctx.lineWidth = Math.max(3, sz * 0.14);
    ctx.strokeStyle = '#120a12';
    ctx.strokeText(text, x, q.y);
    ctx.fillStyle = color;
    ctx.fillText(text, x, q.y);
    if (opts.crit) {
      // lasca clara na metade de cima (letra em dois tons)
      ctx.save();
      ctx.beginPath();
      ctx.rect(x - sz * 3, q.y - sz, sz * 6, sz * 0.45);
      ctx.clip();
      ctx.fillStyle = mixHex(color, '#ffffff', 0.6);
      ctx.fillText(text, x, q.y);
      ctx.restore();
    }
    ctx.restore();
  });
}

/** Carimbo grande no meio da tela (PERFEITO!, VITÓRIA, FASE 2...). */
export function stamp(text: string, color: string, sub = '', dur = 1.2): void {
  add(dur, (ctx, k) => {
    const W = cam.W, H = cam.H;
    const sz = Math.min(W * 0.14, H * 0.16);
    const pop = k < 0.1 ? 1.6 - k * 6 : 1;
    ctx.save();
    ctx.globalAlpha = k > 0.8 ? (1 - k) / 0.2 : 1;
    ctx.translate(W / 2, H * 0.38);
    ctx.rotate(-0.06);
    ctx.scale(pop, pop);
    // faixa de pincel atrás
    ctx.fillStyle = 'rgba(14,8,18,0.82)';
    ctx.beginPath();
    ctx.moveTo(-W * 0.6, -sz * 0.62);
    ctx.lineTo(W * 0.62, -sz * 0.5);
    ctx.lineTo(W * 0.6, sz * 0.42);
    ctx.lineTo(-W * 0.62, sz * 0.5);
    ctx.closePath();
    ctx.fill();
    ctx.font = `${Math.round(sz)}px 'Bebas Neue', sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = color;
    ctx.fillText(text, 0, 0);
    if (sub) {
      ctx.font = `600 ${Math.round(sz * 0.22)}px 'Barlow Condensed', sans-serif`;
      ctx.fillStyle = '#f0e6d8';
      ctx.fillText(sub.toUpperCase(), 0, sz * 0.62);
    }
    ctx.restore();
  });
}

// ------------------------------------------------------------------ laço
export function updateCamShake(dt: number): void {
  if (shakeT > 0) {
    shakeT -= dt;
    const a = shakeAmt * Math.max(0, shakeT / 0.25);
    cam.sx = (Math.random() - 0.5) * a * 2;
    cam.sy = (Math.random() - 0.5) * a * 2;
    if (shakeT <= 0) {
      shakeAmt = 0;
      cam.sx = 0;
      cam.sy = 0;
    }
  }
}

export function drawFx(ctx: CanvasRenderingContext2D, dt: number): void {
  for (let i = list.length - 1; i >= 0; i--) {
    const f = list[i];
    f.t += dt;
    const k = Math.min(1, f.t / f.dur);
    f.draw(ctx, k, dt);
    if (k >= 1) {
      list.splice(i, 1);
      f.done?.();
    }
  }
  const W = cam.W, H = cam.H;
  if (lines > 0.02) {
    ctx.save();
    ctx.globalAlpha = Math.min(1, lines) * 0.5;
    ctx.fillStyle = '#ffffff';
    const r = srand(Math.floor(performance.now() / 50));
    for (let i = 0; i < 26; i++) {
      const a = r() * Math.PI * 2;
      const R0 = Math.max(W, H) * (0.32 + r() * 0.15), R1 = Math.max(W, H) * 0.9;
      const w = 0.006 + r() * 0.01;
      ctx.beginPath();
      ctx.moveTo(W / 2 + Math.cos(a) * R0, H / 2 + Math.sin(a) * R0);
      ctx.lineTo(W / 2 + Math.cos(a + w) * R1, H / 2 + Math.sin(a + w) * R1);
      ctx.lineTo(W / 2 + Math.cos(a - w) * R1, H / 2 + Math.sin(a - w) * R1);
      ctx.fill();
    }
    ctx.restore();
    lines = Math.max(0, lines - dt * 2.5);
  }
  if (flashA > 0.01) {
    ctx.save();
    ctx.globalAlpha = flashA;
    ctx.fillStyle = flashColor;
    ctx.fillRect(0, 0, W, H);
    ctx.restore();
    flashA = Math.max(0, flashA - dt * 3.5);
  }
  if (invertT > 0) {
    ctx.save();
    ctx.globalCompositeOperation = 'difference';
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, W, H);
    ctx.restore();
    invertT -= dt;
  }
}

export function fxBusy(): boolean {
  return list.length > 0;
}

// "Pincel" pintado em planos, inspirado em Arcane: cada forma vira um poliedro baixo
// iluminado por uma luz principal quente, sombras frias em 3-4 tons chapados, luz de recorte
// (rim light) na borda oposta e contorno fino da cor escura do próprio material.
// Os vértices "fervem" a cada quadro (12 qps), como animação desenhada quadro a quadro.

export const INK = '#170e14';
export const PAPER = '#efe3c8';

/** Quadro de fervura global, avançado pelo laço principal (12 qps). */
export const boil = { frame: 0 };

/** Luz da cena: direção (x→direita, y→baixo, z→para o observador), cores de luz/sombra e recorte. */
export const LIGHT = {
  dir: [-0.5, -0.62, 0.6] as [number, number, number],
  key: '#ffd8a0',
  cool: '#2b2448',
  rim: '#8ff0e0',
  rimA: 0.85,
};

export function setLight(l: Partial<typeof LIGHT>): void {
  Object.assign(LIGHT, l);
  toneCache.clear();
  norm();
}
function norm(): void {
  const [x, y, z] = LIGHT.dir;
  const d = Math.hypot(x, y, z) || 1;
  LIGHT.dir = [x / d, y / d, z / d];
}
norm();

export function srand(seed: number): () => number {
  let s = (seed >>> 0) || 1;
  return () => {
    s ^= s << 13;
    s >>>= 0;
    s ^= s >>> 17;
    s ^= s << 5;
    s >>>= 0;
    return s / 4294967296;
  };
}

export type Pt = [number, number];

// ------------------------------------------------------------------ cores
function hexN(a: string): number {
  if (a.length === 4) return parseInt(a[1] + a[1] + a[2] + a[2] + a[3] + a[3], 16);
  return parseInt(a.slice(1, 7), 16);
}
export function mixHex(a: string, b: string, t: number): string {
  if (a[0] !== '#' || b[0] !== '#') return t < 0.5 ? a : b;
  const pa = hexN(a), pb = hexN(b);
  const r = ((pa >> 16) & 255) + ((((pb >> 16) & 255) - ((pa >> 16) & 255)) * t);
  const g = ((pa >> 8) & 255) + ((((pb >> 8) & 255) - ((pa >> 8) & 255)) * t);
  const bl = (pa & 255) + (((pb & 255) - (pa & 255)) * t);
  return '#' + ((1 << 24) + (Math.round(r) << 16) + (Math.round(g) << 8) + Math.round(bl)).toString(16).slice(1);
}
function lum(a: string): number {
  if (a[0] !== '#') return 0.5;
  const p = hexN(a);
  return (((p >> 16) & 255) * 0.3 + ((p >> 8) & 255) * 0.55 + (p & 255) * 0.15) / 255;
}

const toneCache = new Map<string, string>();
/**
 * Tons chapados de um material. lvl: 0 = sombra profunda (fria), 1 = sombra, 2 = base, 3 = luz (quente), 4 = brilho.
 */
export function tone(base: string, lvl: number): string {
  if (base[0] !== '#') return base;
  const k = base + lvl;
  let c = toneCache.get(k);
  if (c) return c;
  const l = lum(base);
  switch (lvl) {
    case 0: c = mixHex(mixHex(base, '#000000', 0.42), LIGHT.cool, 0.38); break;
    case 1: c = mixHex(mixHex(base, '#000000', 0.2), LIGHT.cool, 0.2); break;
    case 3: c = mixHex(mixHex(base, '#ffffff', 0.12 + (1 - l) * 0.08), LIGHT.key, 0.2); break;
    case 4: c = mixHex(mixHex(base, '#ffffff', 0.3 + (1 - l) * 0.15), LIGHT.key, 0.35); break;
    case 5: c = mixHex(mixHex(base, '#000000', 0.62), LIGHT.cool, 0.25); break; // contorno
    default: c = base;
  }
  toneCache.set(k, c);
  return c;
}

/** Nível de tom a partir do cosseno de Lambert. */
function lvlOf(n: number): number {
  return n < -0.05 ? 0 : n < 0.3 ? 1 : n < 0.68 ? 2 : n < 0.9 ? 3 : 4;
}

/** Ilumina uma face com normal (nx, ny, nz). */
export function lit(nx: number, ny: number, nz: number): number {
  const d = Math.hypot(nx, ny, nz) || 1;
  const [lx, ly, lz] = LIGHT.dir;
  return (nx * lx + ny * ly + nz * lz) / d;
}

export class Pen {
  ctx: CanvasRenderingContext2D;
  r: () => number;
  /** amplitude da fervura (unidades locais) */
  j: number;
  lw: number;
  ink: string;
  /** clarão de impacto: 0..1 mistura tudo com flashColor */
  flash = 0;
  flashColor = '#ffffff';
  /** liga/desliga a luz de recorte (ícones pequenos ficam mais limpos sem) */
  rim = true;
  /** última cor de preenchimento (shadeIn usa) */
  last = '#808080';

  constructor(ctx: CanvasRenderingContext2D, seed: number, jitter = 1.1, lw = 2.4, ink = INK) {
    this.ctx = ctx;
    this.r = srand(seed * 7919 + boil.frame * 104729 + 1);
    this.j = jitter * 0.55;
    this.lw = lw * 0.5;
    this.ink = ink;
  }

  jit(v = 1): number {
    return (this.r() - 0.5) * 2 * this.j * v;
  }

  /** Polígono facetado aproximando uma elipse (poucos lados = planos visíveis). */
  ell(cx: number, cy: number, rx: number, ry: number, rot = 0, n = 0): Pt[] {
    const pts: Pt[] = [];
    const N = n ? Math.max(5, Math.round(n * 0.6)) : Math.max(6, Math.min(13, Math.round((rx + ry) / 3.4)));
    const c = Math.cos(rot), s = Math.sin(rot);
    const k = Math.min(1, (rx + ry) / 30);
    const off = this.r() * 0.6;
    for (let i = 0; i < N; i++) {
      const a = ((i + off) / N) * Math.PI * 2;
      const x = Math.cos(a) * rx + this.jit(k);
      const y = Math.sin(a) * ry + this.jit(k);
      pts.push([cx + x * c - y * s, cy + x * s + y * c]);
    }
    return pts;
  }

  wob(pts: Pt[], amt = 1): Pt[] {
    return pts.map(([x, y]) => [x + this.jit(amt), y + this.jit(amt)]);
  }

  /** Caminho reto (arestas duras — nada de curvas suaves). */
  path(pts: Pt[], closed = true): void {
    const ctx = this.ctx;
    ctx.beginPath();
    if (pts.length < 2) return;
    ctx.moveTo(pts[0][0], pts[0][1]);
    for (let i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
    if (closed) ctx.closePath();
  }

  col(c: string): string {
    if (this.flash <= 0) return c;
    return mixHex(c, this.flashColor, this.flash);
  }

  fill(pts: Pt[], color: string, closed = true): void {
    this.last = color;
    this.path(pts, closed);
    this.ctx.fillStyle = this.col(color);
    this.ctx.fill();
  }

  stroke(pts: Pt[], closed = true, w = this.lw, color = this.ink): void {
    const ctx = this.ctx;
    this.path(pts, closed);
    ctx.strokeStyle = color;
    ctx.lineWidth = w;
    ctx.lineJoin = 'miter';
    ctx.miterLimit = 3;
    ctx.lineCap = 'butt';
    ctx.stroke();
  }

  /** Contorno fino na cor escura do material. */
  outline(pts: Pt[], color: string | null, w = this.lw, closed = true): void {
    this.stroke(pts, closed, w, color ? this.col(tone(color, 5)) : this.ink);
  }

  /**
   * Forma chapada: preenche, divide em facetas a partir de um centro deslocado para a luz,
   * aplica recorte e contorno. Com color null, apenas contorna.
   */
  shape(pts: Pt[], color: string | null, opts: { w?: number; closed?: boolean; second?: boolean; ink?: string; flat?: boolean } = {}): void {
    const closed = opts.closed ?? true;
    const w = (opts.w ?? this.lw * 2) * 0.5;
    if (color && closed) {
      this.fill(pts, color);
      if (!opts.flat && pts.length >= 3) this.facets(pts, color, 0.55);
      this.rimEdge(pts, color, w);
      this.outline(pts, color, w);
    } else if (color) {
      this.fill(pts, color, false);
      this.outline(pts, color, w, false);
    } else {
      this.stroke(pts, closed, w, opts.ink ?? this.ink);
    }
  }

  /** Facetas de uma forma qualquer: triângulos até um ápice elevado (altura h relativa). */
  facets(pts: Pt[], color: string, h = 0.6): void {
    const ctx = this.ctx;
    let cx = 0, cy = 0;
    for (const p of pts) {
      cx += p[0];
      cy += p[1];
    }
    cx /= pts.length;
    cy /= pts.length;
    let rad = 0;
    for (const p of pts) rad = Math.max(rad, Math.hypot(p[0] - cx, p[1] - cy));
    // ápice puxado na direção da luz, como um volume
    const ax = cx + LIGHT.dir[0] * rad * 0.22 + this.jit(0.4);
    const ay = cy + LIGHT.dir[1] * rad * 0.22 + this.jit(0.4);
    const az = rad * h;
    const n = pts.length;
    for (let i = 0; i < n; i++) {
      const a = pts[i], b = pts[(i + 1) % n];
      // normal da face (a, b, ápice)
      const ux = b[0] - a[0], uy = b[1] - a[1], uz = 0;
      const vx = ax - a[0], vy = ay - a[1], vz = az;
      let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      if (nz < 0) {
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      const lv = lvlOf(lit(nx, ny, nz));
      if (lv === 2) continue;
      ctx.beginPath();
      ctx.moveTo(a[0], a[1]);
      ctx.lineTo(b[0], b[1]);
      ctx.lineTo(ax, ay);
      ctx.closePath();
      ctx.fillStyle = this.col(tone(color, lv));
      ctx.fill();
    }
  }

  /** Luz de recorte: arestas cuja normal aponta contra a luz recebem um fio claro. */
  rimEdge(pts: Pt[], color: string, w: number): void {
    if (!this.rim || LIGHT.rimA <= 0) return;
    const ctx = this.ctx;
    let cx = 0, cy = 0;
    for (const p of pts) {
      cx += p[0];
      cy += p[1];
    }
    cx /= pts.length;
    cy /= pts.length;
    const n = pts.length;
    ctx.save();
    ctx.strokeStyle = this.col(mixHex(LIGHT.rim, color[0] === '#' ? color : '#ffffff', 0.25));
    ctx.globalAlpha *= LIGHT.rimA;
    ctx.lineWidth = Math.max(0.8, w * 1.7);
    ctx.lineCap = 'round';
    ctx.beginPath();
    const [lx, ly] = LIGHT.dir;
    for (let i = 0; i < n; i++) {
      const a = pts[i], b = pts[(i + 1) % n];
      const mx = (a[0] + b[0]) / 2 - cx, my = (a[1] + b[1]) / 2 - cy;
      const d = Math.hypot(mx, my) || 1;
      // recorte vem de trás/baixo-direita (oposto à luz principal)
      if ((mx / d) * -lx + (my / d) * -ly > 0.55) {
        const ix = (b[0] - a[0]) * 0.12, iy = (b[1] - a[1]) * 0.12;
        ctx.moveTo(a[0] + ix, a[1] + iy);
        ctx.lineTo(b[0] - ix, b[1] - iy);
      }
    }
    ctx.stroke();
    ctx.restore();
  }

  /**
   * Volume em domo facetado: anel externo + anel interno + ápice, cada face pintada pelo seu tom.
   */
  blob(cx: number, cy: number, rx: number, ry: number, rot: number, color: string | null, opts: { w?: number; shade?: number; light?: number; hatch?: boolean } = {}): Pt[] {
    const outer = this.ell(cx, cy, rx, ry, rot);
    const w = (opts.w ?? this.lw * 2) * 0.5;
    if (!color) {
      this.stroke(outer, true, w);
      return outer;
    }
    const ctx = this.ctx;
    this.last = color;
    this.path(outer);
    ctx.fillStyle = this.col(color);
    ctx.fill();
    const n = outer.length;
    const [lx, ly] = LIGHT.dir;
    const ix = cx + lx * rx * 0.16, iy = cy + ly * ry * 0.16;
    const inner: Pt[] = [];
    const k = 0.56;
    for (let i = 0; i < n; i++) inner.push([ix + (outer[i][0] - cx) * k + this.jit(0.3), iy + (outer[i][1] - cy) * k + this.jit(0.3)]);
    const R = Math.max(rx, ry);
    const z1 = R * 0.62, z2 = R * 0.9;
    const face = (pts: Pt[], zs: number[]) => {
      // normal pelo produto vetorial de duas diagonais
      const [a, b, c] = [pts[0], pts[1], pts[2]];
      const ux = b[0] - a[0], uy = b[1] - a[1], uz = zs[1] - zs[0];
      const vx = c[0] - a[0], vy = c[1] - a[1], vz = zs[2] - zs[0];
      let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      if (nz < 0) {
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      const lv = lvlOf(lit(nx, ny, nz));
      if (lv === 2) return;
      ctx.beginPath();
      ctx.moveTo(pts[0][0], pts[0][1]);
      for (let i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
      ctx.closePath();
      ctx.fillStyle = this.col(tone(color, lv));
      ctx.fill();
    };
    for (let i = 0; i < n; i++) {
      const j = (i + 1) % n;
      face([outer[i], outer[j], inner[j], inner[i]], [0, 0, z1, z1]);
    }
    const apx = ix + lx * rx * 0.08, apy = iy + ly * ry * 0.08;
    for (let i = 0; i < n; i++) {
      const j = (i + 1) % n;
      face([inner[i], inner[j], [apx, apy]], [z1, z1, z2]);
    }
    if ((opts.light ?? 0) > 0.35) {
      // brilho especular: pequena lasca clara
      ctx.fillStyle = this.col(tone(color, 4));
      ctx.beginPath();
      ctx.moveTo(cx - rx * 0.45, cy - ry * 0.25);
      ctx.lineTo(cx - rx * 0.15, cy - ry * 0.55);
      ctx.lineTo(cx - rx * 0.05, cy - ry * 0.42);
      ctx.lineTo(cx - rx * 0.35, cy - ry * 0.12);
      ctx.closePath();
      ctx.fill();
    }
    this.rimEdge(outer, color, w);
    this.outline(outer, color, w);
    return outer;
  }

  /** Sombreamento de uma forma já preenchida (usa a última cor preenchida). */
  shadeIn(pts: Pt[], _cx: number, _cy: number, _rx: number, _ry: number, _rot: number, shade: number, _light: number, _hatch: boolean): void {
    if (shade <= 0) return;
    this.facets(pts, this.last, 0.5);
  }

  /** Traço de pincel afinando, com pontas em lâmina. */
  brush(pts: Pt[], w0: number, w1: number, color = this.ink): void {
    if (pts.length < 2) return;
    const { L, R } = this.strip(pts, w0, w1);
    const ctx = this.ctx;
    ctx.beginPath();
    ctx.moveTo(L[0][0], L[0][1]);
    for (let i = 1; i < L.length; i++) ctx.lineTo(L[i][0], L[i][1]);
    for (let i = R.length - 1; i >= 0; i--) ctx.lineTo(R[i][0], R[i][1]);
    ctx.closePath();
    ctx.fillStyle = color;
    ctx.fill();
  }

  /** Lados esquerdo/direito de uma faixa ao longo de pts. */
  strip(pts: Pt[], w0: number, w1: number, wobble = 0.35): { L: Pt[]; R: Pt[]; N: Pt[] } {
    const P = this.wob(pts, wobble);
    const L: Pt[] = [], R: Pt[] = [], N: Pt[] = [];
    for (let i = 0; i < P.length; i++) {
      const a = P[Math.max(0, i - 1)], b = P[Math.min(P.length - 1, i + 1)];
      let dx = b[0] - a[0], dy = b[1] - a[1];
      const len = Math.hypot(dx, dy) || 1;
      dx /= len;
      dy /= len;
      const t = i / (P.length - 1);
      const w = (w0 + (w1 - w0) * t) / 2;
      L.push([P[i][0] - dy * w, P[i][1] + dx * w]);
      R.push([P[i][0] + dy * w, P[i][1] - dx * w]);
      N.push([-dy, dx]);
    }
    return { L, R, N };
  }

  /** Membro articulado: faixa em dois tons (lado iluminado e lado na sombra) com contorno fino. */
  limb(pts: Pt[], w0: number, w1: number, color: string): void {
    if (pts.length < 2) return;
    const ctx = this.ctx;
    const { L, R, N } = this.strip(pts, w0, w1);
    const c = this.col(color);
    // contorno (um pouco mais largo)
    const o = this.lw * 0.9;
    const OL = L.map((p, i) => [p[0] + N[i][0] * o, p[1] + N[i][1] * o] as Pt);
    const OR = R.map((p, i) => [p[0] - N[i][0] * o, p[1] - N[i][1] * o] as Pt);
    ctx.beginPath();
    ctx.moveTo(OL[0][0], OL[0][1]);
    for (let i = 1; i < OL.length; i++) ctx.lineTo(OL[i][0], OL[i][1]);
    for (let i = OR.length - 1; i >= 0; i--) ctx.lineTo(OR[i][0], OR[i][1]);
    ctx.closePath();
    ctx.fillStyle = this.col(tone(color, 5));
    ctx.fill();
    // base
    ctx.beginPath();
    ctx.moveTo(L[0][0], L[0][1]);
    for (let i = 1; i < L.length; i++) ctx.lineTo(L[i][0], L[i][1]);
    for (let i = R.length - 1; i >= 0; i--) ctx.lineTo(R[i][0], R[i][1]);
    ctx.closePath();
    ctx.fillStyle = c;
    ctx.fill();
    if (w0 < 1.6) return;
    // metade do lado oposto à luz em sombra (o lado iluminado fica na cor base)
    const [lx, ly] = LIGHT.dir;
    const mid = Math.floor(N.length / 2);
    const lightSideL = N[mid][0] * lx + N[mid][1] * ly > 0; // N aponta para o lado L
    const C: Pt[] = pts.map((_, i) => [L[i][0] * 0.45 + R[i][0] * 0.55, L[i][1] * 0.45 + R[i][1] * 0.55]);
    const side = lightSideL ? R : L;
    ctx.beginPath();
    ctx.moveTo(side[0][0], side[0][1]);
    for (let i = 1; i < side.length; i++) ctx.lineTo(side[i][0], side[i][1]);
    for (let i = C.length - 1; i >= 0; i--) ctx.lineTo(C[i][0], C[i][1]);
    ctx.closePath();
    ctx.fillStyle = this.col(tone(color, 1));
    ctx.fill();
    if (this.rim && LIGHT.rimA > 0 && w0 >= 5.5) {
      ctx.save();
      ctx.globalAlpha *= LIGHT.rimA * 0.7;
      ctx.strokeStyle = this.col(mixHex(LIGHT.rim, color[0] === '#' ? color : '#ffffff', 0.3));
      ctx.lineWidth = Math.max(0.7, this.lw * 0.8);
      ctx.beginPath();
      ctx.moveTo(side[0][0], side[0][1]);
      for (let i = 1; i < side.length; i++) ctx.lineTo(side[i][0], side[i][1]);
      ctx.stroke();
      ctx.restore();
    }
  }

  line(x1: number, y1: number, x2: number, y2: number, w = this.lw, color = this.ink): void {
    this.stroke([[x1 + this.jit(0.5), y1 + this.jit(0.5)], [x2 + this.jit(0.5), y2 + this.jit(0.5)]], false, w * 0.75, color);
  }

  dot(x: number, y: number, r: number, color: string): void {
    const ctx = this.ctx;
    const n = r > 3 ? 7 : 5;
    const off = this.r();
    ctx.beginPath();
    for (let i = 0; i < n; i++) {
      const a = ((i + off) / n) * Math.PI * 2;
      const px = x + Math.cos(a) * r, py = y + Math.sin(a) * r;
      if (i === 0) ctx.moveTo(px, py);
      else ctx.lineTo(px, py);
    }
    ctx.closePath();
    ctx.fillStyle = this.col(color);
    ctx.fill();
  }
}

/** Respingo anguloso (VFX e decoração): estilhaço de tinta. */
export function splat(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, color: string, seed: number): void {
  const rnd = srand(seed);
  ctx.fillStyle = color;
  ctx.beginPath();
  const n = 9;
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * Math.PI * 2 + rnd() * 0.3;
    const rr = r * (i % 2 === 0 ? 1.1 + rnd() * 0.5 : 0.45 + rnd() * 0.2);
    const px = x + Math.cos(a) * rr, py = y + Math.sin(a) * rr;
    if (i === 0) ctx.moveTo(px, py);
    else ctx.lineTo(px, py);
  }
  ctx.closePath();
  ctx.fill();
  for (let i = 0; i < 4; i++) {
    const a = rnd() * Math.PI * 2;
    const d = r * (1.3 + rnd() * 0.9);
    const s = r * (0.08 + rnd() * 0.12);
    const px = x + Math.cos(a) * d, py = y + Math.sin(a) * d;
    ctx.beginPath();
    ctx.moveTo(px - Math.cos(a) * s * 2.5, py - Math.sin(a) * s * 2.5);
    ctx.lineTo(px + Math.sin(a) * s, py - Math.cos(a) * s);
    ctx.lineTo(px + Math.cos(a) * s * 1.5, py + Math.sin(a) * s * 1.5);
    ctx.lineTo(px - Math.sin(a) * s, py + Math.cos(a) * s);
    ctx.closePath();
    ctx.fill();
  }
}

// Mundo 3D com personagens e objetos 2D em pé (billboards).
// Câmera em perspectiva com guinada (yaw) e inclinação (pitch); camadas de silhuetas gigantes ao fundo
// com neblina atmosférica, chão pintado em perspectiva, fachos de luz e partículas.
import { setLight } from './sketch.ts';
import { mixHex, srand } from './sketch.ts';
import type { PropKind, PropPalette } from './props.ts';
import { drawProp, PROP_SIZE } from './props.ts';

export type SceneId = 'vila' | 'carvalho' | 'brejo' | 'cogumelos' | 'rosas' | 'galpao' | 'jornada';

export interface SceneDef {
  sky: [string, string, string];
  ground: [string, string];
  fog: string;
  fogDist: number;
  sun: { x: number; y: number; color: string; r: number };
  light: { dir: [number, number, number]; key: string; cool: string; rim: string; rimA: number };
  pal: PropPalette;
  props: [PropKind, number][];
  giants: GiantKind[];
  ambient: 'motes' | 'petals' | 'mist' | 'fireflies' | 'spores' | 'dust' | 'embers';
  shafts: number;
  patch: string[];
}

export type GiantKind = 'capim' | 'carvalho' | 'juncos' | 'cogumelos' | 'rosas' | 'tabuas' | 'cerca' | 'toco';

export const SCENES: Record<SceneId, SceneDef> = {
  vila: {
    sky: ['#3a2a4a', '#c8685a', '#f6c07a'], ground: ['#5a4a32', '#3a2e22'], fog: '#d89a78', fogDist: 26,
    sun: { x: -0.25, y: 0.06, color: '#ffd9a0', r: 90 },
    light: { dir: [-0.6, -0.5, 0.6], key: '#ffcf90', cool: '#3a2448', rim: '#ffb48a', rimA: 0.75 },
    pal: { grass: '#6a8a3a', grass2: '#8aa84a', stone: '#8a7a6a', wood: '#7a4e2e', flower: '#e86a8a', flower2: '#f2c23a', cap: '#b84a3a', glow: '#ffd77a' },
    props: [['capim', 6], ['trevo', 3], ['seixo', 3], ['flor', 3], ['lanterna', 2], ['cogumelo', 2], ['bolota', 2], ['folha', 2]],
    giants: ['capim', 'toco', 'capim'], ambient: 'fireflies', shafts: 2, patch: ['#6a5a3a', '#4a3e2a'],
  },
  carvalho: {
    sky: ['#1e3a3a', '#5a9a7a', '#e8e0a0'], ground: ['#4a5a2a', '#2e3a1e'], fog: '#8ab890', fogDist: 22,
    sun: { x: 0.3, y: 0.02, color: '#fff0b0', r: 70 },
    light: { dir: [-0.5, -0.65, 0.58], key: '#fff0b0', cool: '#1e3048', rim: '#c8ff9a', rimA: 0.8 },
    pal: { grass: '#5a8a2e', grass2: '#7aaa3a', stone: '#7a7a6a', wood: '#6a4a2e', flower: '#f2f0e0', flower2: '#f2c23a', cap: '#a8483a', glow: '#d8ff9a' },
    props: [['capim', 9], ['trevo', 4], ['bolota', 3], ['folha', 3], ['seixo', 2], ['dente', 2], ['raiz', 1], ['graveto', 1]],
    giants: ['carvalho', 'capim', 'capim'], ambient: 'motes', shafts: 4, patch: ['#3e5a22', '#5a6a2e'],
  },
  brejo: {
    sky: ['#1a2a3a', '#3a6a72', '#a8c8b0'], ground: ['#3a4a32', '#1e2a22'], fog: '#6a9a92', fogDist: 16,
    sun: { x: -0.1, y: 0.1, color: '#e8f8e0', r: 60 },
    light: { dir: [-0.4, -0.7, 0.6], key: '#e8ffe0', cool: '#142838', rim: '#7af0e0', rimA: 0.9 },
    pal: { grass: '#4a7a4a', grass2: '#6a9a5a', stone: '#5a6a62', wood: '#4a3a2a', flower: '#e8d8f0', flower2: '#c8e870', cap: '#6a8a5a', glow: '#9af0d8' },
    props: [['junco', 8], ['capim', 4], ['seixo', 3], ['gota', 3], ['musgo', 3], ['folha', 1]],
    giants: ['juncos', 'juncos', 'capim'], ambient: 'mist', shafts: 1, patch: ['#2a4a52', '#3a5a5a'],
  },
  cogumelos: {
    sky: ['#140e24', '#3a2a5a', '#7a5a9a'], ground: ['#2e2438', '#1a1424'], fog: '#5a4a7a', fogDist: 18,
    sun: { x: 0.2, y: 0.12, color: '#d8c8ff', r: 40 },
    light: { dir: [-0.45, -0.6, 0.65], key: '#e0d0ff', cool: '#180e30', rim: '#ff8af0', rimA: 0.95 },
    pal: { grass: '#4a5a4a', grass2: '#5a6a5a', stone: '#5a5068', wood: '#4a3a3a', flower: '#c080f0', flower2: '#80e0f0', cap: '#8a3a6a', glow: '#9af0ff' },
    props: [['cogumeloLuz', 6], ['cogumelo', 5], ['musgo', 3], ['teia', 1], ['seixo', 3], ['capim', 2]],
    giants: ['cogumelos', 'cogumelos', 'capim'], ambient: 'spores', shafts: 0, patch: ['#3a2a4a', '#2a3a3a'],
  },
  rosas: {
    sky: ['#3a1a2a', '#c84a5a', '#ffc08a'], ground: ['#5a3a2a', '#3a2218'], fog: '#e08a7a', fogDist: 22,
    sun: { x: 0.2, y: 0.04, color: '#ffe0a0', r: 100 },
    light: { dir: [-0.55, -0.55, 0.6], key: '#ffd090', cool: '#3a1430', rim: '#ffd0a0', rimA: 0.85 },
    pal: { grass: '#4a7a3a', grass2: '#6a9a3a', stone: '#8a6a5a', wood: '#5a3a2a', flower: '#d8323a', flower2: '#f08aa0', cap: '#b84a3a', glow: '#ffb070' },
    props: [['roseira', 5], ['espinheiro', 3], ['flor', 3], ['capim', 4], ['seixo', 2], ['folha', 2]],
    giants: ['rosas', 'rosas', 'capim'], ambient: 'petals', shafts: 3, patch: ['#6a3a2a', '#4a2a1e'],
  },
  galpao: {
    sky: ['#0e0e14', '#2a2a32', '#5a5048'], ground: ['#3a342e', '#1e1a18'], fog: '#4a4440', fogDist: 15,
    sun: { x: -0.3, y: 0.2, color: '#ffe8b0', r: 30 },
    light: { dir: [-0.7, -0.5, 0.5], key: '#ffe0a0', cool: '#101420', rim: '#8ab8ff', rimA: 0.9 },
    pal: { grass: '#5a5a3a', grass2: '#6a6a4a', stone: '#6a6a6a', wood: '#6a5040', flower: '#c8c8d0', flower2: '#e8c060', cap: '#8a5040', glow: '#ffe8a0' },
    props: [['prego', 4], ['parafuso', 3], ['tampinha', 3], ['tabua', 2], ['barril', 2], ['teia', 1], ['seixo', 2]],
    giants: ['tabuas', 'cerca', 'tabuas'], ambient: 'dust', shafts: 3, patch: ['#4a3e34', '#2a2620'],
  },
  jornada: {
    sky: ['#2a2a4a', '#8a5a6a', '#f0b880'], ground: ['#4a4a2e', '#2a2a1e'], fog: '#b88a7a', fogDist: 40,
    sun: { x: 0, y: 0.05, color: '#ffe0a0', r: 110 },
    light: { dir: [-0.5, -0.6, 0.6], key: '#ffd8a0', cool: '#2a2448', rim: '#ffc0a0', rimA: 0.8 },
    pal: { grass: '#5a7a3a', grass2: '#7a9a4a', stone: '#7a7068', wood: '#6a4a2e', flower: '#e86a8a', flower2: '#f2c23a', cap: '#a8483a', glow: '#ffd77a' },
    props: [['capim', 6], ['trevo', 2], ['seixo', 2], ['flor', 2]],
    giants: ['capim', 'capim'], ambient: 'motes', shafts: 2, patch: ['#4a5a2e', '#5a4a32'],
  },
};

// ------------------------------------------------------------------ câmera
export const cam = { x: 0, y: 1, z: 0, yaw: 0, pitch: 0.1, F: 800, W: 1, H: 1, cy: 0.52, shake: 0, sx: 0, sy: 0 };

export interface Proj { x: number; y: number; k: number; z: number }

export function project(x: number, y: number, z: number): Proj | null {
  const dx = x - cam.x, dy = y - cam.y, dz = z - cam.z;
  const cyw = Math.cos(cam.yaw), syw = Math.sin(cam.yaw);
  const x1 = dx * cyw - dz * syw;
  const z1 = dx * syw + dz * cyw;
  const cp = Math.cos(cam.pitch), sp = Math.sin(cam.pitch);
  const y2 = dy * cp + z1 * sp;
  const z2 = -dy * sp + z1 * cp;
  if (z2 < 0.15) return null;
  const k = cam.F / z2;
  return { x: cam.W / 2 + x1 * k + cam.sx, y: cam.H * cam.cy - y2 * k + cam.sy, k, z: z2 };
}

/** Converte um ponto da tela para o chão (y = 0). */
export function unprojectGround(sx: number, sy: number): [number, number] | null {
  const x1n = (sx - cam.W / 2) / cam.F;
  const y2n = (cam.H * cam.cy - sy) / cam.F;
  const cp = Math.cos(cam.pitch), sp = Math.sin(cam.pitch);
  // direção no espaço da câmera -> mundo (antes da guinada)
  const dy = y2n * cp - 1 * sp;
  const dz1 = y2n * sp + 1 * cp;
  if (dy >= -1e-4) return null;
  const tt = -cam.y / dy;
  const x1 = x1n * tt, z1 = dz1 * tt;
  const cyw = Math.cos(cam.yaw), syw = Math.sin(cam.yaw);
  return [cam.x + x1 * cyw + z1 * syw, cam.z - x1 * syw + z1 * cyw];
}

export function horizonY(): number {
  return cam.H * cam.cy - cam.F * Math.tan(cam.pitch) + cam.sy;
}

// ------------------------------------------------------------------ cache de sprites
interface Sprite { c: HTMLCanvasElement; ox: number; oy: number; ppu: number }
const spriteCache = new Map<string, Sprite>();

function bucket(ppu: number): number {
  return Math.min(520, Math.max(40, Math.pow(1.4, Math.ceil(Math.log(ppu) / Math.log(1.4)))));
}

export function makeCanvas(w: number, h: number): HTMLCanvasElement {
  const c = document.createElement('canvas');
  c.width = Math.max(1, Math.ceil(w));
  c.height = Math.max(1, Math.ceil(h));
  return c;
}

function propSprite(kind: PropKind, variant: number, pal: PropPalette, ppu: number, fogK: number, fog: string, frame: number): Sprite {
  const b = bucket(ppu);
  const fk = Math.round(fogK * 5) / 5;
  const key = `${kind}|${variant}|${b}|${fk}|${frame}`;
  let s = spriteCache.get(key);
  if (s) return s;
  const [w, h] = PROP_SIZE[kind];
  const sc = b / 100;
  const pad = 40 * sc;
  const c = makeCanvas(w * b + pad * 2, h * b + pad * 2);
  const ctx = c.getContext('2d')!;
  ctx.translate(c.width / 2, c.height - pad);
  ctx.scale(sc, sc);
  drawProp(ctx, kind, variant * 977 + 13, pal, frame * 0.5);
  if (fk > 0) {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.globalCompositeOperation = 'source-atop';
    ctx.globalAlpha = Math.min(0.92, fk);
    ctx.fillStyle = fog;
    ctx.fillRect(0, 0, c.width, c.height);
  }
  s = { c, ox: c.width / 2, oy: c.height - pad, ppu: b };
  if (spriteCache.size > 420) spriteCache.clear();
  spriteCache.set(key, s);
  return s;
}

export function clearSpriteCache(): void {
  spriteCache.clear();
}

// ------------------------------------------------------------------ mundo
export interface Prop { kind: PropKind; x: number; z: number; s: number; v: number; flip: boolean; animated: boolean }
export interface Giant { kind: GiantKind; x: number; z: number; s: number; seed: number }
export interface Patch { x: number; z: number; r: number; color: string; seed: number; water: boolean }
export interface Mote { x: number; y: number; z: number; vx: number; vy: number; ph: number }

const NEAR_OK = new Set<PropKind>(['capim', 'trevo', 'seixo', 'musgo', 'junco']);

export class World {
  id: SceneId;
  def: SceneDef;
  props: Prop[] = [];
  giants: Giant[] = [];
  patches: Patch[] = [];
  strokes: { x: number; z: number; a: number; l: number; c: string }[] = [];
  motes: Mote[] = [];
  /** objetos extras posicionados pelo jogo (casas da vila, fogueira, nós do mapa...) */
  fixed: Prop[] = [];

  constructor(id: SceneId, seed: number, area: { x0: number; x1: number; z0: number; z1: number; clear?: { x: number; z: number; r: number }[] } = { x0: -9, x1: 9, z0: 2, z1: 22 }) {
    this.id = id;
    this.def = SCENES[id];
    const rnd = srand(seed + 101);
    const R = (a: number, b: number) => a + (b - a) * rnd();
    const d = this.def;
    const total = d.props.reduce((a, [, w]) => a + w, 0);
    const pickKind = (): PropKind => {
      let x = rnd() * total;
      for (const [k, w] of d.props) {
        x -= w;
        if (x <= 0) return k;
      }
      return d.props[0][0];
    };
    const clear = area.clear ?? [];
    const n = Math.round((area.x1 - area.x0) * (area.z1 - area.z0) * 0.32);
    for (let i = 0; i < n; i++) {
      const x = R(area.x0, area.x1), z = R(area.z0, area.z1);
      if (clear.some((c) => Math.hypot(c.x - x, c.z - z) < c.r)) continue;
      const kind = pickKind();
      // perto da câmera, só coisas finas (moldura de capim); objetos largos tapariam a cena
      if (z < area.z0 + 2 && !NEAR_OK.has(kind)) continue;
      this.props.push({ kind, x, z, s: R(0.55, 1.15), v: Math.floor(rnd() * 3), flip: rnd() > 0.5, animated: kind === 'cogumeloLuz' || kind === 'lanterna' || kind === 'fogueira' });
    }
    // silhuetas gigantes (camadas de profundidade)
    for (let layer = 0; layer < 3; layer++) {
      const kind = d.giants[layer % d.giants.length];
      const zBase = 26 + layer * 16;
      const count = kind === 'carvalho' || kind === 'toco' ? 1 : 7;
      for (let i = 0; i < count; i++) {
        this.giants.push({ kind, x: count === 1 ? R(-8, 8) : -30 + (i / (count - 1)) * 60 + R(-4, 4), z: zBase + R(-3, 3), s: R(0.8, 1.3) * (1 + layer * 0.35), seed: Math.floor(rnd() * 1e6) });
      }
    }
    for (let i = 0; i < 16; i++) {
      this.patches.push({ x: R(area.x0 - 4, area.x1 + 4), z: R(area.z0, area.z1 + 10), r: R(0.8, 2.6), color: d.patch[i % d.patch.length], seed: i * 7 + seed, water: id === 'brejo' && rnd() > 0.45 });
    }
    for (let i = 0; i < 260; i++) {
      this.strokes.push({ x: R(area.x0 - 6, area.x1 + 6), z: R(0.5, area.z1 + 8), a: R(-0.4, 0.4), l: R(0.12, 0.35), c: rnd() > 0.5 ? mixHex(d.ground[0], '#ffffff', 0.12) : mixHex(d.ground[1], '#000000', 0.15) });
    }
    for (let i = 0; i < 70; i++) this.motes.push({ x: R(-10, 10), y: R(0.2, 4), z: R(1, 20), vx: R(-0.15, 0.15), vy: R(-0.1, 0.12), ph: R(0, 6.28) });
  }

  applyLight(): void {
    setLight(this.def.light);
  }
}

// ------------------------------------------------------------------ desenho
export interface Billboard {
  x: number;
  y: number;
  z: number;
  /** desenha na tela já com escala k (px por unidade) */
  draw: (ctx: CanvasRenderingContext2D, p: Proj) => void;
}

function fogAt(world: World, z: number): number {
  return Math.min(0.92, 1 - Math.exp(-Math.max(0, z - 3) / world.def.fogDist));
}

let grain: HTMLCanvasElement | null = null;
/** Textura de pinceladas (sobreposta à cena inteira, bem sutil). */
function grainCanvas(): HTMLCanvasElement {
  if (grain) return grain;
  const c = makeCanvas(256, 256);
  const x = c.getContext('2d')!;
  const r = srand(9);
  // manchas curtas e largas (textura de tinta), não riscos finos — riscos parecem chuva
  for (let i = 0; i < 420; i++) {
    const px = r() * 256, py = r() * 256, l = 2 + r() * 5, a = r() * Math.PI;
    x.fillStyle = r() > 0.5 ? 'rgba(255,240,220,0.035)' : 'rgba(0,0,10,0.045)';
    x.beginPath();
    x.ellipse(px, py, l, l * (0.35 + r() * 0.4), a, 0, Math.PI * 2);
    x.fill();
  }
  grain = c;
  return c;
}

export function renderWorld(ctx: CanvasRenderingContext2D, world: World, t: number, billboards: Billboard[] = [], opts: { frame?: number; vignette?: number } = {}): void {
  const W = cam.W, H = cam.H;
  const d = world.def;
  const hy = horizonY();
  const frame = opts.frame ?? 0;

  // ---- céu
  const sky = ctx.createLinearGradient(0, Math.min(0, hy - H * 0.6), 0, hy + 2);
  sky.addColorStop(0, d.sky[0]);
  sky.addColorStop(0.62, d.sky[1]);
  sky.addColorStop(1, d.sky[2]);
  ctx.fillStyle = sky;
  ctx.fillRect(0, 0, W, Math.max(0, hy + 2));
  // sol (fixo no infinito: só a guinada o move)
  const sunX = W / 2 + (d.sun.x - cam.yaw) * cam.F + cam.sx;
  const sunY = hy - d.sun.y * cam.F;
  const sg = ctx.createRadialGradient(sunX, sunY, 0, sunX, sunY, d.sun.r * 4);
  sg.addColorStop(0, d.sun.color);
  sg.addColorStop(0.18, mixHex(d.sun.color, d.sky[2], 0.3));
  sg.addColorStop(1, 'rgba(0,0,0,0)');
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  ctx.globalAlpha = 0.55;
  ctx.fillStyle = sg;
  ctx.fillRect(sunX - d.sun.r * 4, sunY - d.sun.r * 4, d.sun.r * 8, d.sun.r * 8);
  ctx.restore();
  // nuvens chapadas
  const cr = srand(world.id.length * 13);
  for (let i = 0; i < 6; i++) {
    const ang = -1.2 + i * 0.45 + cr() * 0.2;
    const cx = W / 2 + (ang - cam.yaw) * cam.F * 0.9 + cam.sx + ((t * 4 + i * 50) % (cam.F * 0.2));
    const cy = hy - cam.F * (0.12 + cr() * 0.25);
    const w = cam.F * (0.12 + cr() * 0.12), h = w * 0.18;
    ctx.fillStyle = mixHex(d.sky[1], '#ffffff', 0.12 + cr() * 0.1);
    ctx.globalAlpha = 0.5;
    ctx.beginPath();
    ctx.moveTo(cx - w, cy);
    ctx.lineTo(cx - w * 0.6, cy - h);
    ctx.lineTo(cx - w * 0.1, cy - h * 1.6);
    ctx.lineTo(cx + w * 0.5, cy - h * 1.1);
    ctx.lineTo(cx + w, cy);
    ctx.closePath();
    ctx.fill();
    ctx.globalAlpha = 1;
  }

  // ---- chão
  const gTop = Math.max(0, hy);
  const ground = ctx.createLinearGradient(0, gTop, 0, H);
  ground.addColorStop(0, mixHex(d.ground[0], d.fog, 0.75));
  ground.addColorStop(0.25, mixHex(d.ground[0], d.fog, 0.3));
  ground.addColorStop(1, d.ground[1]);
  ctx.fillStyle = ground;
  ctx.fillRect(0, gTop, W, H - gTop);
  // ---- silhuetas gigantes (de trás para frente)
  const gs = [...world.giants].sort((a, b) => b.z - a.z);
  for (const g of gs) drawGiant(ctx, world, g, t);

  // manchas no chão (musgo, poças) em perspectiva
  for (const pa of world.patches) {
    const pts: [number, number][] = [];
    const r = srand(pa.seed);
    let ok = true;
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2;
      const rr = pa.r * (0.7 + r() * 0.45);
      const q = project(pa.x + Math.cos(a) * rr, 0, pa.z + Math.sin(a) * rr * 0.8);
      if (!q) {
        ok = false;
        break;
      }
      pts.push([q.x, q.y]);
    }
    if (!ok) continue;
    const f = fogAt(world, pa.z - cam.z);
    ctx.fillStyle = pa.water ? mixHex(mixHex(d.sky[1], '#ffffff', 0.15), d.fog, f) : mixHex(pa.color, d.fog, f * 0.9);
    ctx.globalAlpha = pa.water ? 0.75 : 0.6;
    ctx.beginPath();
    ctx.moveTo(pts[0][0], pts[0][1]);
    for (const q of pts) ctx.lineTo(q[0], q[1]);
    ctx.closePath();
    ctx.fill();
    if (pa.water) {
      ctx.strokeStyle = 'rgba(255,255,255,0.35)';
      ctx.lineWidth = 1.5;
      const c = project(pa.x, 0, pa.z);
      if (c) {
        const w = pa.r * c.k * 0.5;
        const off = Math.sin(t * 1.5 + pa.seed) * w * 0.2;
        ctx.beginPath();
        ctx.moveTo(c.x - w + off, c.y);
        ctx.lineTo(c.x + w * 0.4 + off, c.y);
        ctx.stroke();
      }
    }
    ctx.globalAlpha = 1;
  }
  // pinceladas no chão (paralaxe)
  ctx.lineCap = 'round';
  for (const s of world.strokes) {
    const a = project(s.x, 0, s.z);
    if (!a || a.z > 30) continue;
    const b = project(s.x + Math.cos(s.a) * s.l, 0, s.z + Math.sin(s.a) * s.l * 0.4);
    if (!b) continue;
    ctx.strokeStyle = mixHex(s.c, d.fog, fogAt(world, a.z));
    ctx.lineWidth = Math.max(1, a.k * 0.035);
    ctx.beginPath();
    ctx.moveTo(a.x, a.y);
    ctx.lineTo(b.x, b.y);
    ctx.stroke();
  }

  // ---- objetos + personagens ordenados por profundidade
  type Item = { z: number; fn: () => void };
  const items: Item[] = [];
  const addProp = (pr: Prop) => {
    const q = project(pr.x, 0, pr.z);
    if (!q || q.z > 60) return;
    const ppu = q.k * pr.s;
    const [w, h] = PROP_SIZE[pr.kind];
    const sxp = q.x, syp = q.y;
    if (sxp < -w * ppu || sxp > W + w * ppu || syp < -20 || syp - h * ppu > H + 40) return;
    items.push({
      z: q.z,
      fn: () => {
        const sp = propSprite(pr.kind, pr.v, d.pal, ppu, fogAt(world, q.z), d.fog, pr.animated ? frame % 12 : 0);
        const sc = ppu / sp.ppu;
        // sombra de contato
        ctx.fillStyle = 'rgba(10,6,16,0.28)';
        ctx.beginPath();
        ctx.ellipse(sxp, syp, w * ppu * 0.42, Math.max(2, w * ppu * 0.08), 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.save();
        ctx.translate(sxp, syp);
        if (pr.flip) ctx.scale(-1, 1);
        ctx.drawImage(sp.c, -sp.ox * sc, -sp.oy * sc, sp.c.width * sc, sp.c.height * sc);
        ctx.restore();
      },
    });
  };
  for (const pr of world.props) addProp(pr);
  for (const pr of world.fixed) addProp(pr);
  for (const b of billboards) {
    const q = project(b.x, b.y, b.z);
    if (!q) continue;
    items.push({ z: q.z - 0.001, fn: () => b.draw(ctx, q) });
  }
  items.sort((a, b) => b.z - a.z);
  for (const it of items) it.fn();

  // ---- partículas ambientes
  drawAmbient(ctx, world, t);

  // ---- fachos de luz
  if (d.shafts > 0) {
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < d.shafts; i++) {
      const base = W * (0.15 + i * 0.27) + (d.sun.x - cam.yaw) * cam.F * 0.4;
      const sway = Math.sin(t * 0.3 + i * 2) * W * 0.02;
      const w = W * (0.05 + (i % 2) * 0.04);
      const g = ctx.createLinearGradient(0, 0, 0, H);
      g.addColorStop(0, mixHex(d.sun.color, '#ffffff', 0.2));
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.globalAlpha = 0.09 + Math.sin(t * 0.7 + i) * 0.025;
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.moveTo(base + sway, -10);
      ctx.lineTo(base + w + sway, -10);
      ctx.lineTo(base + w * 3 - W * 0.12, H);
      ctx.lineTo(base + w * 1.2 - W * 0.12, H);
      ctx.closePath();
      ctx.fill();
    }
    ctx.restore();
  }

  // ---- textura de pincel + vinheta
  ctx.save();
  ctx.globalAlpha = 0.35;
  const pat = ctx.createPattern(grainCanvas(), 'repeat');
  if (pat) {
    ctx.fillStyle = pat;
    ctx.fillRect(0, 0, W, H);
  }
  ctx.restore();
  const vg = ctx.createRadialGradient(W / 2, H * 0.5, Math.min(W, H) * 0.35, W / 2, H * 0.5, Math.max(W, H) * 0.78);
  vg.addColorStop(0, 'rgba(0,0,0,0)');
  vg.addColorStop(1, `rgba(8,4,14,${opts.vignette ?? 0.55})`);
  ctx.fillStyle = vg;
  ctx.fillRect(0, 0, W, H);
}

function drawAmbient(ctx: CanvasRenderingContext2D, world: World, t: number): void {
  const d = world.def;
  for (const m of world.motes) {
    const wx = m.x + Math.sin(t * 0.3 + m.ph) * 0.8 + m.vx * t;
    const wy = ((m.y + m.vy * t + 40) % 4.2) + 0.1;
    const wxw = ((wx - cam.x + 1000 * 20) % 20) - 10 + cam.x;
    const q = project(wxw, wy, m.z + cam.z);
    if (!q || q.z > 24) continue;
    const s = Math.max(1, q.k * 0.025);
    const a = Math.min(1, (1 - q.z / 24) * 1.2);
    ctx.globalAlpha = a;
    switch (d.ambient) {
      case 'fireflies': {
        const blink = (Math.sin(t * 2 + m.ph * 3) + 1) / 2;
        ctx.globalAlpha = a * blink;
        const g = ctx.createRadialGradient(q.x, q.y, 0, q.x, q.y, s * 6);
        g.addColorStop(0, '#fff6b0');
        g.addColorStop(1, 'rgba(255,220,100,0)');
        ctx.fillStyle = g;
        ctx.fillRect(q.x - s * 6, q.y - s * 6, s * 12, s * 12);
        break;
      }
      case 'petals': {
        ctx.fillStyle = m.ph > 3 ? '#f08aa0' : '#d8323a';
        const r = t * 2 + m.ph;
        ctx.beginPath();
        ctx.moveTo(q.x + Math.cos(r) * s * 3, q.y + Math.sin(r) * s * 1.5);
        ctx.lineTo(q.x - Math.sin(r) * s, q.y + Math.cos(r) * s);
        ctx.lineTo(q.x - Math.cos(r) * s * 3, q.y - Math.sin(r) * s * 1.5);
        ctx.fill();
        break;
      }
      case 'mist': {
        ctx.globalAlpha = a * 0.12;
        ctx.fillStyle = '#e8f8f0';
        ctx.beginPath();
        ctx.ellipse(q.x, q.y + s * 20, s * 60, s * 10, 0, 0, Math.PI * 2);
        ctx.fill();
        break;
      }
      case 'spores': {
        ctx.fillStyle = m.ph > 3 ? '#9af0ff' : '#e0a0ff';
        ctx.globalAlpha = a * (0.5 + Math.sin(t * 3 + m.ph) * 0.4);
        ctx.fillRect(q.x - s, q.y - s, s * 2, s * 2);
        break;
      }
      case 'dust':
        ctx.fillStyle = '#f0e0c0';
        ctx.globalAlpha = a * 0.5;
        ctx.fillRect(q.x, q.y, s * 1.4, s * 1.4);
        break;
      case 'embers':
        ctx.fillStyle = '#ffb060';
        ctx.fillRect(q.x, q.y, s * 1.6, s * 1.6);
        break;
      default:
        ctx.fillStyle = '#fff4d0';
        ctx.globalAlpha = a * 0.6;
        ctx.beginPath();
        ctx.moveTo(q.x, q.y - s * 1.6);
        ctx.lineTo(q.x + s, q.y);
        ctx.lineTo(q.x, q.y + s * 1.6);
        ctx.lineTo(q.x - s, q.y);
        ctx.fill();
    }
  }
  ctx.globalAlpha = 1;
}

/** Silhuetas gigantes, pintadas direto em coordenadas do mundo (paralaxe real). */
function drawGiant(ctx: CanvasRenderingContext2D, world: World, g: Giant, t: number): void {
  const d = world.def;
  const base = project(g.x, 0, g.z);
  if (!base) return;
  const f = fogAt(world, base.z);
  const col = (c: string, extra = 0) => mixHex(c, d.fog, Math.min(0.95, f + extra));
  const r = srand(g.seed);
  const P = (x: number, y: number) => project(g.x + x, y, g.z);
  const poly = (pts: [number, number][], c: string) => {
    const q = pts.map(([x, y]) => P(x, y));
    if (q.some((v) => !v)) return;
    ctx.fillStyle = c;
    ctx.beginPath();
    ctx.moveTo(q[0]!.x, q[0]!.y);
    for (const v of q) ctx.lineTo(v!.x, v!.y);
    ctx.closePath();
    ctx.fill();
  };
  const s = g.s;
  switch (g.kind) {
    case 'capim':
      for (let i = 0; i < 5; i++) {
        const x = (r() - 0.5) * 6 * s, h = (8 + r() * 14) * s, lean = (r() - 0.5) * 0.6 + Math.sin(t * 0.4 + g.seed) * 0.02;
        const w = (0.5 + r() * 0.5) * s;
        const c = col(i % 2 ? d.pal.grass : d.pal.grass2, 0.05);
        poly([[x - w, 0], [x + lean * h * 0.3 - w * 0.6, h * 0.55], [x + lean * h, h], [x + lean * h * 0.3 + w * 0.7, h * 0.5], [x + w, 0]], c);
        // lado iluminado do talo
        poly([[x, 0], [x + lean * h * 0.3, h * 0.55], [x + lean * h, h], [x + lean * h * 0.3 + w * 0.7, h * 0.5], [x + w, 0]], col(mixHex(i % 2 ? d.pal.grass : d.pal.grass2, d.light.key, 0.25), 0.05));
      }
      break;
    case 'juncos':
      for (let i = 0; i < 6; i++) {
        const x = (r() - 0.5) * 8 * s, h = (10 + r() * 12) * s, w = 0.25 * s;
        poly([[x - w, 0], [x - w * 0.6, h], [x + w * 0.6, h], [x + w, 0]], col(d.pal.grass, 0.1));
        if (r() > 0.4) poly([[x - w * 1.8, h * 0.82], [x - w * 1.8, h * 0.98], [x + w * 1.8, h * 0.98], [x + w * 1.8, h * 0.82]], col('#5a3a22', 0.1));
      }
      break;
    case 'carvalho': {
      const w = 4 * s, h = 40 * s;
      poly([[-w * 1.8, 0], [-w, h * 0.3], [-w * 0.8, h], [w * 0.8, h], [w, h * 0.3], [w * 1.8, 0]], col(d.pal.wood, 0.08));
      poly([[0, 0], [w * 0.1, h * 0.3], [w * 0.2, h], [w * 0.8, h], [w, h * 0.3], [w * 1.8, 0]], col(mixHex(d.pal.wood, d.light.key, 0.2), 0.08));
      for (let i = 0; i < 4; i++) {
        const cx = (r() - 0.5) * 30 * s, cy = h * (0.75 + r() * 0.35), rr = (10 + r() * 8) * s;
        const pts: [number, number][] = [];
        for (let k = 0; k < 8; k++) {
          const a = (k / 8) * Math.PI * 2;
          pts.push([cx + Math.cos(a) * rr * (0.8 + r() * 0.3), cy + Math.sin(a) * rr * 0.6 * (0.8 + r() * 0.3)]);
        }
        poly(pts, col(i % 2 ? d.pal.grass : d.pal.grass2, 0.12));
      }
      break;
    }
    case 'toco': {
      const w = 7 * s, h = 9 * s;
      poly([[-w * 1.2, 0], [-w, h], [w, h], [w * 1.2, 0]], col(d.pal.wood, 0.05));
      poly([[-w, h], [-w * 0.6, h + 1.2 * s], [w * 0.6, h + 1.2 * s], [w, h]], col(mixHex(d.pal.wood, '#e8c890', 0.4), 0.05));
      break;
    }
    case 'cogumelos':
      for (let i = 0; i < 3; i++) {
        const x = (r() - 0.5) * 10 * s, h = (5 + r() * 9) * s, cw = (2.5 + r() * 3) * s;
        poly([[x - 0.5 * s, 0], [x - 0.4 * s, h], [x + 0.4 * s, h], [x + 0.5 * s, 0]], col('#d8c8b8', 0.1));
        poly([[x - cw, h], [x - cw * 0.7, h + cw * 0.5], [x, h + cw * 0.7], [x + cw * 0.7, h + cw * 0.5], [x + cw, h]], col(i % 2 ? d.pal.cap : d.pal.glow, i % 2 ? 0.1 : -0.1));
      }
      break;
    case 'rosas':
      for (let i = 0; i < 3; i++) {
        const x = (r() - 0.5) * 9 * s, h = (9 + r() * 10) * s;
        poly([[x - 0.3 * s, 0], [x - 0.2 * s, h], [x + 0.2 * s, h], [x + 0.3 * s, 0]], col('#3a5a2a', 0.1));
        const rr = (1.6 + r()) * s;
        const pts: [number, number][] = [];
        for (let k = 0; k < 7; k++) {
          const a = (k / 7) * Math.PI * 2;
          pts.push([x + Math.cos(a) * rr, h + Math.sin(a) * rr * 0.9]);
        }
        poly(pts, col(d.pal.flower, 0.05));
      }
      break;
    case 'tabuas':
      for (let i = 0; i < 5; i++) {
        const x = -10 * s + i * 4.2 * s, h = (18 + r() * 6) * s;
        poly([[x, 0], [x, h], [x + 4 * s, h - 0.5 * s], [x + 4 * s, 0]], col(i % 2 ? d.pal.wood : mixHex(d.pal.wood, '#000000', 0.15), 0.08));
      }
      break;
    case 'cerca':
      for (let i = 0; i < 6; i++) {
        const x = -14 * s + i * 5.5 * s;
        poly([[x, 0], [x, 9 * s], [x + 0.6 * s, 10 * s], [x + 1.2 * s, 9 * s], [x + 1.2 * s, 0]], col('#8a7a6a', 0.1));
      }
      poly([[-15 * s, 5 * s], [-15 * s, 5.8 * s], [20 * s, 5.8 * s], [20 * s, 5 * s]], col('#7a6a5a', 0.1));
      break;
  }
}

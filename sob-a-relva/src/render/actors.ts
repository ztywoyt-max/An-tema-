// Personagens como recortes 2D no mundo 3D. Cada um é pintado quadro a quadro a 12 qps
// numa tela própria (animação "em passos", como desenho à mão) e reaproveitado entre os quadros.
import type { GearLooks, Look } from '../data/types.ts';
import type { Pose } from './bug.ts';
import { drawLook, lookBox } from './creatures.ts';
import { boil } from './sketch.ts';
import type { Proj } from './world3d.ts';
import { makeCanvas } from './world3d.ts';

export const FPS = 12;

export interface Actor {
  id: string;
  look: Look;
  gear: GearLooks;
  /** tamanho em unidades do mundo (1 = inseto comum) */
  size: number;
  x: number;
  y: number;
  z: number;
  /** 1 = olha para a direita; -1 = esquerda */
  facing: 1 | -1;
  pose: Pose;
  flash: number;
  flashColor: string;
  alpha: number;
  seed: number;
  /** deslocamento temporário (unidades do mundo), usado em investidas e recuos */
  ox: number;
  oy: number;
  /** achatamento/esticamento (squash & stretch) */
  sqx: number;
  sqy: number;
  /** quadro de borrão (smear) na direção do golpe: 0..1 */
  smear: number;
  /** contorno de destaque (alvo/turno) */
  outline: string | null;
  hidden: boolean;
}

export function makeActor(id: string, look: Look, gear: GearLooks, size: number, x: number, z: number, facing: 1 | -1, seed: number): Actor {
  return { id, look, gear, size, x, y: 0, z, facing, pose: 'idle', flash: 0, flashColor: '#ffffff', alpha: 1, seed, ox: 0, oy: 0, sqx: 1, sqy: 1, smear: 0, outline: null, hidden: false };
}

interface Cache { key: string; c: HTMLCanvasElement; ox: number; oy: number; ppu: number; tint?: { color: string; c: HTMLCanvasElement } }
const caches = new Map<string, Cache>();

/** Unidades locais por unidade do mundo: um inseto comum (~100 de altura) mede ~0.85. */
const LOCAL_PER_WORLD = 118;

function bounds(look: Look): { x0: number; x1: number; y0: number; y1: number } {
  if (look.kind === 'bug') return { x0: -120, x1: 100, y0: -150, y1: 16 };
  const b = lookBox(look);
  return { x0: b.cx - b.w * 0.75 - 30, x1: b.cx + b.w * 0.75 + 30, y0: -b.h * 1.35 - 30, y1: 16 };
}

function ppuBucket(ppu: number): number {
  return Math.min(600, Math.max(30, Math.round(Math.pow(1.25, Math.ceil(Math.log(ppu) / Math.log(1.25))))));
}

/** Desenha o ator já projetado (pés em p.x, p.y; p.k = px por unidade). */
export function drawActor(ctx: CanvasRenderingContext2D, a: Actor, p: Proj, t: number): void {
  if (a.hidden) return;
  const frame = Math.floor(t * FPS);
  const ppu = p.k * a.size;
  const bk = ppuBucket(ppu);
  const fl = Math.round(a.flash * 4) / 4;
  const key = `${a.pose}|${frame}|${bk}|${fl}|${a.flashColor}`;
  let c = caches.get(a.id);
  if (!c || c.key !== key) {
    const B = bounds(a.look);
    const sc = bk / LOCAL_PER_WORLD;
    const w = (B.x1 - B.x0) * sc, h = (B.y1 - B.y0) * sc;
    const cv = c && c.c.width >= Math.ceil(w) && c.c.height >= Math.ceil(h) && c.c.width < w * 1.6 ? c.c : makeCanvas(w, h);
    const x = cv.getContext('2d')!;
    x.setTransform(1, 0, 0, 1, 0, 0);
    x.clearRect(0, 0, cv.width, cv.height);
    x.translate(-B.x0 * sc, -B.y0 * sc);
    x.scale(sc, sc);
    const prev = boil.frame;
    boil.frame = frame % 3;
    drawLook(x, a.look, a.gear, { t: frame / FPS, pose: a.pose, seed: a.seed, flash: fl, flashColor: a.flashColor, lineScale: Math.max(0.6, Math.min(1.4, 120 / bk)) });
    boil.frame = prev;
    c = { key, c: cv, ox: -B.x0 * sc, oy: -B.y0 * sc, ppu: bk, tint: c?.tint ? { color: '', c: c.tint.c } : undefined };
    caches.set(a.id, c);
  }
  const s = ppu / c.ppu;
  const sx = p.x + a.ox * p.k, sy = p.y - a.oy * p.k;
  // sombra de contato (fica no chão mesmo quando pula)
  const lb = lookBox(a.look);
  ctx.save();
  ctx.globalAlpha = 0.32 * a.alpha;
  ctx.fillStyle = '#0a0612';
  ctx.beginPath();
  ctx.ellipse(p.x + a.ox * p.k, p.y, (lb.w / LOCAL_PER_WORLD) * ppu * 0.45, Math.max(2, ppu * 0.06), 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
  ctx.save();
  ctx.globalAlpha = a.alpha;
  ctx.translate(sx, sy);
  ctx.scale(a.facing * a.sqx, a.sqy);
  // borrão de movimento: cópias esticadas atrás do golpe (smear frame)
  if (a.smear > 0.05) {
    ctx.save();
    ctx.globalAlpha = a.alpha * 0.35 * a.smear;
    for (let i = 1; i <= 3; i++) {
      ctx.drawImage(c.c, -c.ox * s - i * ppu * 0.12 * a.smear, -c.oy * s, c.c.width * s * (1 + 0.15 * a.smear), c.c.height * s);
    }
    ctx.restore();
  }
  if (a.outline) {
    // contorno de seleção: silhueta deslocada
    ctx.save();
    ctx.globalAlpha = a.alpha * 0.9;
    const o = Math.max(2, ppu * 0.018);
    const tc = tinted(c, a.outline);
    for (const [dx, dy] of [[o, 0], [-o, 0], [0, o], [0, -o]]) {
      ctx.drawImage(tc, -c.ox * s + dx, -c.oy * s + dy, c.c.width * s, c.c.height * s);
    }
    ctx.restore();
  }
  ctx.drawImage(c.c, -c.ox * s, -c.oy * s, c.c.width * s, c.c.height * s);
  ctx.restore();
}

/** Silhueta chapada de uma cor (contorno de seleção), refeita só quando o quadro muda. */
function tinted(cache: Cache, color: string): HTMLCanvasElement {
  const src = cache.c;
  if (cache.tint && cache.tint.color === color && cache.tint.c.width === src.width && cache.tint.c.height === src.height) return cache.tint.c;
  const c = cache.tint && cache.tint.c.width === src.width && cache.tint.c.height === src.height ? cache.tint.c : makeCanvas(src.width, src.height);
  const x = c.getContext('2d')!;
  x.globalCompositeOperation = 'source-over';
  x.clearRect(0, 0, c.width, c.height);
  x.drawImage(src, 0, 0);
  x.globalCompositeOperation = 'source-in';
  x.fillStyle = color;
  x.fillRect(0, 0, c.width, c.height);
  cache.tint = { color, c };
  return c;
}

export function forgetActor(id: string): void {
  caches.delete(id);
}

/** Altura (unidades do mundo) do topo da cabeça do ator — para barras e números. */
export function actorHeight(a: Pick<Actor, 'look' | 'size'>): number {
  const lb = lookBox(a.look);
  return ((a.look.kind === 'bug' ? 96 : lb.h) / LOCAL_PER_WORLD) * a.size;
}

/** Largura (unidades do mundo). */
export function actorWidth(a: Pick<Actor, 'look' | 'size'>): number {
  return (lookBox(a.look).w / LOCAL_PER_WORLD) * a.size;
}

/** Desenha um retrato do personagem num canvas comum (cartas, criação, inventário). */
export function drawPortrait(ctx: CanvasRenderingContext2D, look: Look, gear: GearLooks, w: number, h: number, t: number, pose: Pose = 'idle', seed = 1, facing: 1 | -1 = 1): void {
  const frame = Math.floor(t * FPS);
  const B = bounds(look);
  const bw = B.x1 - B.x0, bh = B.y1 - B.y0;
  const sc = Math.min(w / bw, h / bh);
  ctx.save();
  ctx.translate(w / 2 - ((B.x0 + B.x1) / 2) * sc * facing, h - B.y1 * sc - 2);
  ctx.scale(sc * facing, sc);
  const prev = boil.frame;
  boil.frame = frame % 3;
  drawLook(ctx, look, gear, { t: frame / FPS, pose, seed, lineScale: Math.max(0.7, Math.min(1.6, 1 / (sc * 0.9))) });
  boil.frame = prev;
  ctx.restore();
}

// Casca do aplicativo: tela de desenho, laço principal, troca de cenas e camada de interface.
import { advance, clock, resetTimers } from './core/loop.ts';
import { clear } from './core/dom.ts';
import { clearFx, drawFx, updateCamShake } from './render/fx.ts';
import type { Billboard, World } from './render/world3d.ts';
import { cam, renderWorld } from './render/world3d.ts';

export interface Scene {
  world?: World;
  billboards?(t: number): Billboard[];
  /** dt em segundos (relógio do jogo, já com hit-stop e velocidade) */
  update?(dt: number, t: number): void;
  /** desenho por cima do mundo e dos efeitos (espaço de tela) */
  overlay?(ctx: CanvasRenderingContext2D, t: number): void;
  resize?(): void;
  dispose?(): void;
  /** vinheta mais forte em menus */
  vignette?: number;
}

export const app = {
  canvas: null as unknown as HTMLCanvasElement,
  ctx: null as unknown as CanvasRenderingContext2D,
  ui: null as unknown as HTMLElement,
  scene: null as Scene | null,
  dpr: 1,
  /** tempo real em segundos (animações de menu) */
  t: 0,
  /** funções chamadas a cada quadro (retratos animados etc.) */
  hooks: [] as ((t: number) => void)[],
};

let last = 0;
let frameErr = 0;

export function boot(canvas: HTMLCanvasElement, ui: HTMLElement): void {
  app.canvas = canvas;
  app.ctx = canvas.getContext('2d', { alpha: false })!;
  app.ui = ui;
  resize();
  addEventListener('resize', resize);
  addEventListener('orientationchange', () => setTimeout(resize, 200));
  last = performance.now();
  requestAnimationFrame(loop);
}

export function resize(): void {
  const w = innerWidth, h = innerHeight;
  let dpr = Math.min(2, devicePixelRatio || 1);
  // limita a quantidade de pixels (celulares com tela enorme)
  const maxPx = 2.4e6;
  if (w * h * dpr * dpr > maxPx) dpr = Math.sqrt(maxPx / (w * h));
  app.dpr = dpr;
  app.canvas.width = Math.round(w * dpr);
  app.canvas.height = Math.round(h * dpr);
  cam.W = app.canvas.width;
  cam.H = app.canvas.height;
  app.scene?.resize?.();
}

/** Px de CSS → px do canvas. */
export function px(v: number): number {
  return v * app.dpr;
}

export function isPortrait(): boolean {
  return innerWidth / innerHeight < 0.9;
}

export function go(scene: Scene): void {
  app.scene?.dispose?.();
  resetTimers();
  clearFx();
  clear(app.ui);
  app.scene = scene;
  scene.resize?.();
}

function loop(now: number): void {
  const realDt = Math.min(100, now - last);
  last = now;
  app.t += realDt / 1000;
  const gdt = advance(realDt) / 1000;
  updateCamShake(realDt / 1000);
  const s = app.scene;
  const ctx = app.ctx;
  try {
    const t = clock.t / 1000;
    s?.update?.(gdt, t);
    if (s?.world) {
      renderWorld(ctx, s.world, t, s.billboards?.(t) ?? [], { frame: Math.floor(t * 12), vignette: s.vignette });
    } else {
      ctx.fillStyle = '#07040a';
      ctx.fillRect(0, 0, cam.W, cam.H);
    }
    drawFx(ctx, gdt);
    s?.overlay?.(ctx, t);
    for (const fn of app.hooks) fn(app.t);
  } catch (e) {
    if (frameErr++ < 5) console.error(e);
  }
  requestAnimationFrame(loop);
}

/** Espera um quadro (útil para medir DOM recém-criado). */
export function nextFrame(): Promise<void> {
  return new Promise((r) => requestAnimationFrame(() => r()));
}

export { clock };

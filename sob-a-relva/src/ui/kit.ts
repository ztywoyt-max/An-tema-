// Peças de interface reaproveitadas: janelas, avisos, ícones de itens, retratos animados, barras.
import { app } from '../app.ts';
import { sfx } from '../core/audio.ts';
import { h } from '../core/dom.ts';
import { hashStr } from '../core/rng.ts';
import { CONS, ITEMS } from '../data/items.ts';
import type { GearLooks, Hero, ItemBase, ItemInst, Look, Stats } from '../data/types.ts';
import { RARITY_COLOR, STAT_KEYS, STAT_SHORT } from '../data/types.ts';
import { gearLooks, heroLook, heroStats } from '../game/heroes.ts';
import { drawPortrait, FPS } from '../render/actors.ts';
import type { Pose } from '../render/bug.ts';
import { drawAmulet, drawArmor, drawCape, drawConsumable, drawHelmet, drawNaturalIcon, drawWeapon } from '../render/gear.ts';
import { Pen } from '../render/sketch.ts';

// ------------------------------------------------------------------ telas vivas (animadas a 12 qps)
interface Live { c: HTMLCanvasElement; draw: (ctx: CanvasRenderingContext2D, w: number, h: number, t: number) => void; frame: number }
const live = new Set<Live>();

export function liveCanvas(w: number, h: number, draw: Live['draw'], cls = ''): HTMLCanvasElement {
  const c = document.createElement('canvas');
  const dpr = Math.min(2, devicePixelRatio || 1);
  c.width = Math.round(w * dpr);
  c.height = Math.round(h * dpr);
  if (cls) c.className = cls;
  const L: Live = { c, draw, frame: -1 };
  live.add(L);
  paint(L, app.t);
  return c;
}

function paint(L: Live, t: number): void {
  const ctx = L.c.getContext('2d')!;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, L.c.width, L.c.height);
  L.draw(ctx, L.c.width, L.c.height, t);
}

/** Chamado pelo laço principal: redesenha retratos visíveis a 12 qps. */
export function tickLive(t: number): void {
  const f = Math.floor(t * FPS);
  for (const L of live) {
    if (!L.c.isConnected) {
      if (L.frame >= 0) live.delete(L);
      L.frame = f;
      continue;
    }
    if (L.frame === f) continue;
    L.frame = f;
    paint(L, t);
  }
}

export function portrait(look: Look, gear: GearLooks, w: number, h: number, opts: { pose?: Pose; facing?: 1 | -1; seed?: number; cls?: string } = {}): HTMLCanvasElement {
  return liveCanvas(w, h, (ctx, W, H, t) => drawPortrait(ctx, look, gear, W, H, t, opts.pose ?? 'idle', opts.seed ?? 1, opts.facing ?? 1), opts.cls);
}

export function heroPortrait(hero: Hero, w: number, h: number, opts: { pose?: Pose; cls?: string } = {}): HTMLCanvasElement {
  return liveCanvas(w, h, (ctx, W, H, t) => drawPortrait(ctx, heroLook(hero), gearLooks(hero), W, H, t, opts.pose ?? 'idle', hashStr(hero.id) % 97, 1), opts.cls);
}

// ------------------------------------------------------------------ ícones de itens
export function drawItemIcon(ctx: CanvasRenderingContext2D, b: ItemBase, W: number, H: number, t: number): void {
  const s = Math.min(W, H) / 84;
  ctx.save();
  ctx.translate(W / 2, H / 2);
  ctx.scale(s, s);
  const p = new Pen(ctx, hashStr(b.id), 0.9, 2.6);
  const L = b.look;
  switch (b.slot) {
    case 'arma':
      if (b.weapon === 'po') drawWeapon(p, L, 'po', 0, 22, 0, t, 1.25);
      else if (b.weapon === 'arco' || b.weapon === 'frasco') drawWeapon(p, L, b.weapon, b.weapon === 'arco' ? -6 : 0, b.weapon === 'arco' ? 0 : 16, 0, t, 1.15);
      else if (b.weapon === 'cajado') drawWeapon(p, L, b.weapon, -14, 30, 0.55, t, 0.82);
      else drawWeapon(p, L, b.weapon, -16, 24, 0.7, t, 1.05);
      break;
    case 'cabeca':
      p.blob(0, 14, 20, 18, 0, '#4a3e48', { w: 1.6 });
      drawHelmet(p, L, 0, 14, 20, t);
      break;
    case 'corpo':
      p.blob(0, 2, 22, 26, 0, '#4a3e48', { w: 1.6 });
      drawArmor(p, L, -4, 2, 22, 26);
      break;
    case 'manto':
      drawCape(p, L, 22, -24, t, 1.25);
      break;
    case 'amuleto':
      drawAmulet(p, L, 0, -10, 3.2, t);
      break;
    case 'natural':
      drawNaturalIcon(p, { ...L, natural: b.natural }, 0, 2, 2.1, t);
      break;
  }
  ctx.restore();
}

export function itemCanvas(it: ItemInst | ItemBase, size = 64): HTMLCanvasElement {
  const b = 'base' in it ? ITEMS[it.base] : it;
  return liveCanvas(size, size, (ctx, W, H, t) => drawItemIcon(ctx, b, W, H, t));
}

export function consCanvas(id: string, size = 64): HTMLCanvasElement {
  const c = CONS[id];
  return liveCanvas(size, size, (ctx, W, H, t) => {
    const s = Math.min(W, H) / 84;
    ctx.save();
    ctx.translate(W / 2, H / 2);
    ctx.scale(s, s);
    drawConsumable(new Pen(ctx, hashStr(id), 0.9, 2.6), c.look, 0, 2, 2.3, t);
    ctx.restore();
  });
}

export function itemSlot(it: ItemInst | null, opts: { label?: string; on?: boolean; onClick?: () => void; disabled?: boolean } = {}): HTMLButtonElement {
  const el = h('button', { class: 'slot' + (opts.on ? ' on' : '') + (it ? '' : ' empty'), onclick: opts.onClick });
  if (it) {
    el.style.setProperty('--rc', RARITY_COLOR[it.rarity]);
    el.append(itemCanvas(it, 72));
  }
  if (opts.label) el.append(h('span', { class: 'lbl' }, opts.label));
  if (opts.disabled) el.append(h('span', { class: 'no' }));
  return el;
}

// ------------------------------------------------------------------ barras e números
export function bar(pct: number, kind = 'hp'): HTMLElement {
  const fill = h('i', { class: pct < 0.3 && kind === 'hp' ? 'low' : '' });
  fill.style.width = Math.max(0, Math.min(1, pct)) * 100 + '%';
  return h('div', { class: 'bar ' + kind }, fill);
}

export function seedsPill(n: number): HTMLElement {
  return h('span', { class: 'pill', title: 'Sementes (moeda)' }, h('i', { class: 'seed' }), String(n));
}

export function statGrid(s: Stats, cmp?: Stats): HTMLElement {
  const g = h('div', { class: 'stats' });
  for (const k of STAT_KEYS) {
    const d = cmp ? s[k] - cmp[k] : 0;
    g.append(h('div', null, STAT_SHORT[k] + ' ', h('b', null, String(s[k]) + (k === 'crit' || k === 'eva' ? '%' : '')), d ? h('span', { class: d > 0 ? 'up' : 'down' }, ` ${d > 0 ? '+' : ''}${d}`) : null));
  }
  return g;
}

export function heroStatGrid(hero: Hero, cmp?: Hero): HTMLElement {
  return statGrid(heroStats(hero), cmp ? heroStats(cmp) : undefined);
}

// ------------------------------------------------------------------ janelas e avisos
export function modal(children: (Node | string | null)[], opts: { wide?: boolean; onClose?: () => void; closable?: boolean } = {}): { close: () => void; el: HTMLElement } {
  const panel = h('div', { class: 'panel modal' + (opts.wide ? ' wide' : '') }, ...children);
  const back = h('div', { class: 'modal-back' }, panel);
  const close = () => {
    back.remove();
    opts.onClose?.();
  };
  if (opts.closable !== false) {
    back.addEventListener('pointerdown', (e) => {
      if (e.target === back) {
        sfx('uiBack');
        close();
      }
    });
  }
  app.ui.append(back);
  return { close, el: panel };
}

let toastBox: HTMLElement | null = null;
export function toast(text: string, color?: string): void {
  if (!toastBox || !toastBox.isConnected) {
    toastBox = h('div', { class: 'toasts' });
    app.ui.append(toastBox);
  }
  const t = h('div', { class: 'toast' }, text);
  if (color) t.style.color = color;
  toastBox.append(t);
  setTimeout(() => t.remove(), 2400);
}

export function button(label: string | Node, onClick: () => void, cls = '', sub?: string): HTMLButtonElement {
  return h('button', {
    class: 'btn ' + cls,
    onclick: () => {
      sfx('ui');
      onClick();
    },
  }, label, sub ? h('small', null, sub) : null);
}

export function confirmBox(text: string, yes: string, onYes: () => void, danger = false): void {
  const m = modal([
    h('p', { class: 'note' }, text),
    h('div', { class: 'row', style: 'justify-content:flex-end' },
      button('Cancelar', () => m.close(), 'ghost'),
      button(yes, () => {
        m.close();
        onYes();
      }, danger ? 'red' : 'gold'),
    ),
  ]);
}

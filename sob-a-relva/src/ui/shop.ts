// Caracol Mercador: provisões, achados (conforme as armas e espécies do grupo) e compra do que sobra.
import { sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { RNG } from '../core/rng.ts';
import { CONSUMABLES } from '../data/items.ts';
import type { CreatureLook, ItemInst } from '../data/types.ts';
import { RARITY_COLOR } from '../data/types.ts';
import { itemName, itemValue } from '../game/heroes.ts';
import { rollItem } from '../game/loot.ts';
import { addCons, G, partyRaces, partyWeapons, saveGame } from '../game/state.ts';
import { drawPortrait } from '../render/actors.ts';
import { itemDetail } from './items.ts';
import { button, consCanvas, itemSlot, liveCanvas, modal, seedsPill, toast } from './kit.ts';

export const SNAIL: CreatureLook = { kind: 'snail', body: '#c8a070', secondary: '#e8b860', accent: '#7a3a2a', eye: '#1a1010' };

let stock: { key: string; items: ItemInst[] } = { key: '', items: [] };

function getStock(tier: number): ItemInst[] {
  const key = `${G.seed}|${G.wins}|${tier}|${G.unlocked}`;
  if (stock.key !== key) {
    const rng = new RNG(G.seed + G.wins * 131 + tier * 7);
    const weapons = partyWeapons();
    const races = partyRaces();
    const items: ItemInst[] = [];
    for (const w of [...new Set(weapons)].slice(0, 3)) items.push(rollItem(rng, tier, 0.4, { slot: 'arma', weapon: w }));
    items.push(rollItem(rng, tier, 0.4, { slot: 'natural', races }));
    while (items.length < 7) items.push(rollItem(rng, tier, 0.5, { races }));
    stock = { key, items };
  }
  return stock.items;
}

const buyPrice = (it: ItemInst) => Math.round(itemValue(it) * 1.1);
const sellPrice = (it: ItemInst) => Math.max(3, Math.round(itemValue(it) * 0.35));

export function openShop(opts: { tier: number; title?: string; onClose?: () => void }): void {
  let tab: 'comprar' | 'vender' = 'comprar';
  let sel: { kind: 'item'; it: ItemInst } | { kind: 'cons'; id: string } | null = null;
  const seeds = h('span');
  const tabs = h('div', { class: 'tabs' });
  const body = h('div', { class: 'body col' });
  const detail = h('div');
  const snail = liveCanvas(120, 90, (ctx, W, H, t) => drawPortrait(ctx, SNAIL, {}, W, H, t, 'idle', 2, -1));
  snail.style.cssText = 'width:120px;height:90px;flex:none';
  const stockItems = getStock(opts.tier);

  const render = () => {
    clear(seeds);
    seeds.append(seedsPill(G.seeds));
    clear(tabs);
    for (const [id, lb] of [['comprar', 'Comprar'], ['vender', 'Vender']] as const) {
      tabs.append(h('button', { class: 'tab' + (tab === id ? ' on' : ''), onclick: () => { sfx('ui'); tab = id; sel = null; render(); } }, lb));
    }
    clear(body);
    if (tab === 'comprar') {
      const cons = h('div', { class: 'grid-items' });
      for (const c of CONSUMABLES) {
        const b = h('button', { class: 'slot' + (sel?.kind === 'cons' && sel.id === c.id ? ' on' : ''), onclick: () => { sfx('ui'); sel = { kind: 'cons', id: c.id }; render(); } },
          consCanvas(c.id, 72), h('span', { class: 'q' }, `${c.price}`));
        cons.append(b);
      }
      const items = h('div', { class: 'grid-items' });
      for (const it of stockItems) {
        const s = itemSlot(it, { on: sel?.kind === 'item' && sel.it.uid === it.uid, onClick: () => { sel = { kind: 'item', it }; render(); } });
        s.append(h('span', { class: 'q' }, String(buyPrice(it))));
        items.append(s);
      }
      body.append(h('div', { class: 'label' }, 'Provisões'), cons, h('div', { class: 'label' }, 'Achados do Caracol'), stockItems.length ? items : h('div', { class: 'note' }, 'Tudo vendido! Volte depois de umas batalhas.'));
    } else {
      const items = h('div', { class: 'grid-items' });
      for (const it of G.bag) {
        const s = itemSlot(it, { on: sel?.kind === 'item' && sel.it.uid === it.uid, onClick: () => { sel = { kind: 'item', it }; render(); } });
        s.append(h('span', { class: 'q' }, String(sellPrice(it))));
        items.append(s);
      }
      body.append(h('div', { class: 'matchbox' }, G.bag.length ? items : h('div', { class: 'note' }, 'A caixa está vazia. Itens equipados não podem ser vendidos.')));
    }
    clear(detail);
    if (sel?.kind === 'cons') {
      const cid = sel.id;
      const c = CONSUMABLES.find((x) => x.id === cid)!;
      const have = G.cons[c.id] ?? 0;
      detail.append(h('div', { class: 'detail' },
        h('div', { class: 'nm' }, c.name),
        h('div', { class: 'ds' }, c.desc),
        h('div', { class: 'row' }, h('span', { class: 'small muted grow' }, `Na bolsa: ${have}`),
          button(`Comprar · ${c.price}`, () => {
            if (G.seeds < c.price) return void toast('Sementes insuficientes', '#ff8a6a');
            G.seeds -= c.price;
            addCons(c.id, 1);
            sfx('coin');
            saveGame();
            render();
          }, G.seeds >= c.price ? 'gold' : 'off'),
        ),
      ));
    } else if (sel?.kind === 'item') {
      const it = sel.it;
      if (tab === 'comprar') {
        const price = buyPrice(it);
        detail.append(itemDetail(it, {
          extra: [h('div', { class: 'row', style: 'justify-content:flex-end;margin-top:8px' }, button(`Comprar · ${price}`, () => {
            if (G.seeds < price) return void toast('Sementes insuficientes', '#ff8a6a');
            G.seeds -= price;
            G.bag.push(it);
            stock.items = stock.items.filter((x) => x.uid !== it.uid);
            stockItems.splice(stockItems.indexOf(it), 1);
            sel = null;
            sfx('coin');
            toast(`${itemName(it)} foi para a Caixa de Fósforos`, RARITY_COLOR[it.rarity]);
            saveGame();
            render();
          }, G.seeds >= price ? 'gold' : 'off'))],
        }));
      } else {
        const price = sellPrice(it);
        detail.append(itemDetail(it, {
          extra: [h('div', { class: 'row', style: 'justify-content:flex-end;margin-top:8px' }, button(`Vender · ${price}`, () => {
            G.bag = G.bag.filter((x) => x.uid !== it.uid);
            G.seeds += price;
            sel = null;
            sfx('coin');
            saveGame();
            render();
          }, 'gold'))],
        }));
      }
    } else {
      detail.append(h('div', { class: 'detail note' }, tab === 'comprar' ? '— Tenho de tudo um pouco, e devagar a gente se entende. Toque num item para ver.' : '— Pago justo pelo que você não usa. Toque num item da sua caixa.'));
    }
  };
  const m = modal([
    h('div', { class: 'row' }, snail, h('div', { class: 'grow' }, h('div', { class: 'label' }, 'Loja'), h('h2', null, opts.title ?? 'Caracol Mercador')), seeds),
    tabs,
    h('div', { class: 'scroll col', style: 'min-height:0;flex:1;gap:10px' }, body, detail),
    button('Sair', () => m.close(), 'ghost'),
  ], { wide: true, onClose: opts.onClose });
  render();
}

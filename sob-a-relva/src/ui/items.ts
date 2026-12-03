// Detalhe de item compartilhado pelo inventário e pela loja.
import { h } from '../core/dom.ts';
import { race } from '../data/races.ts';
import { ITEMS } from '../data/items.ts';
import type { Hero, ItemInst } from '../data/types.ts';
import { ELEMENT_LABEL, RARITY_COLOR, RARITY_NAME, SLOT_LABEL, STAT_KEYS, STAT_SHORT, WEAPON_LABEL } from '../data/types.ts';
import { canEquip, cantEquipReason, heroStats, itemName } from '../game/heroes.ts';
import { itemCanvas, statGrid } from './kit.ts';

export function statLine(it: ItemInst): HTMLElement {
  const row = h('div', { class: 'row wrap', style: 'gap:4px' });
  for (const k of STAT_KEYS) {
    const v = it.stats[k];
    if (!v) continue;
    row.append(h('span', { class: 'tag', style: 'color:var(--gold2)' }, `${STAT_SHORT[k]} +${v}${k === 'crit' || k === 'eva' ? '%' : ''}`));
  }
  return row;
}

export function itemDetail(it: ItemInst, opts: { hero?: Hero; extra?: (Node | null)[] } = {}): HTMLElement {
  const b = ITEMS[it.base];
  const tags: HTMLElement[] = [
    h('span', { class: 'tag', style: `color:${RARITY_COLOR[it.rarity]}` }, RARITY_NAME[it.rarity]),
    h('span', { class: 'tag' }, SLOT_LABEL[b.slot]),
  ];
  if (b.weapon) tags.push(h('span', { class: 'tag' }, WEAPON_LABEL[b.weapon]));
  if (b.element) tags.push(h('span', { class: 'tag' }, ELEMENT_LABEL[b.element]));
  if (b.races) tags.push(h('span', { class: 'tag' }, b.races.map((r) => race(r).name).join(' · ')));
  tags.push(h('span', { class: 'tag' }, 'Nível ' + b.tier));
  const icon = itemCanvas(it, 84);
  icon.style.cssText = 'width:84px;height:84px;flex:none';
  const out = h('div', { class: 'detail' },
    h('div', { class: 'row', style: 'align-items:flex-start' },
      icon,
      h('div', { class: 'grow' },
        h('div', { class: 'nm', style: `color:${RARITY_COLOR[it.rarity]}` }, itemName(it)),
        h('div', null, ...tags),
        h('div', { class: 'ds' }, b.desc),
        statLine(it),
      ),
    ),
  );
  const hero = opts.hero;
  if (hero) {
    if (!canEquip(hero, it)) out.append(h('div', { class: 'small', style: 'color:#ff8a6a;margin-top:6px' }, `${hero.name} não pode usar: ${cantEquipReason(hero, it)}.`));
    else {
      const cur = hero.equip[b.slot];
      if (cur?.uid !== it.uid) {
        const after: Hero = { ...hero, equip: { ...hero.equip, [b.slot]: it } };
        out.append(h('div', { class: 'label', style: 'margin-top:8px' }, `Se ${hero.name} equipar`), statGrid(heroStats(after), heroStats(hero)));
      }
    }
  }
  for (const e of opts.extra ?? []) if (e) out.append(e);
  return out;
}

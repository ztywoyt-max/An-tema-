// Caixa de Fósforos: equipamento visível no personagem, achados e provisões.
import { sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { CONS, ITEMS } from '../data/items.ts';
import { cls, race } from '../data/races.ts';
import { skill } from '../data/skills.ts';
import type { Hero, ItemInst, Slot } from '../data/types.ts';
import { SLOT_LABEL, SLOTS, WEAPON_LABEL } from '../data/types.ts';
import { canEquip, heroSkills, heroStats, itemName, weaponTypeFor, xpToNext } from '../game/heroes.ts';
import { addCons, G, saveGame } from '../game/state.ts';
import { itemDetail } from './items.ts';
import { bar, button, confirmBox, consCanvas, heroPortrait, itemSlot, modal, statGrid, toast } from './kit.ts';

export function openInventory(opts: { heroId?: string; onClose?: () => void } = {}): void {
  const all = () => [...G.party, ...G.reserve];
  let heroId = opts.heroId ?? G.party[0]?.id;
  let tab: 'equip' | 'provisoes' = 'equip';
  let sel: { from: 'bag'; it: ItemInst } | { from: 'equip'; slot: Slot } | null = null;
  let filter: Slot | 'todos' = 'todos';
  const tabs = h('div', { class: 'tabs' });
  const body = h('div', { class: 'scroll', style: 'min-height:0;flex:1' });

  const render = () => {
    const hero = all().find((x) => x.id === heroId) ?? G.party[0];
    heroId = hero.id;
    clear(tabs);
    for (const x of all()) {
      tabs.append(h('button', { class: 'tab' + (tab === 'equip' && x.id === heroId ? ' on' : ''), onclick: () => { sfx('ui'); heroId = x.id; tab = 'equip'; sel = null; render(); } }, x.name + (G.reserve.includes(x) ? ' ·R' : '')));
    }
    tabs.append(h('button', { class: 'tab' + (tab === 'provisoes' ? ' on' : ''), onclick: () => { sfx('ui'); tab = 'provisoes'; sel = null; render(); } }, 'Provisões'));
    clear(body);
    if (tab === 'provisoes') return renderCons();
    renderHero(hero);
  };

  const renderHero = (hero: Hero) => {
    const r = race(hero.race), c = cls(hero.cls);
    const st = heroStats(hero);
    const left = h('div', { class: 'col', style: 'flex:1 1 260px;min-width:240px;max-width:360px' });
    const pic = heroPortrait(hero, 300, 220);
    pic.style.cssText = 'width:100%;height:200px;background:radial-gradient(ellipse at 50% 80%, rgba(240,181,74,.18), transparent 70%)';
    const eq = h('div', { class: 'equip-grid' });
    for (const s of SLOTS) {
      const it = hero.equip[s] ?? null;
      eq.append(itemSlot(it, { label: SLOT_LABEL[s], on: sel?.from === 'equip' && sel.slot === s, onClick: () => { sel = it ? { from: 'equip', slot: s } : null; filter = s; render(); } }));
    }
    const gripNote = r.grip === 'mouth' ? 'carrega a arma na boca' : r.grip === 'claw' ? 'prende a arma nas garras' : r.grip === 'none' ? 'não usa armas — só Pó das Asas' : 'empunha a arma nas patas';
    left.append(
      pic,
      h('div', null, h('div', { class: 'display', style: 'font-size:1.6rem;color:var(--gold2);line-height:1' }, hero.name),
        h('div', { class: 'small cond muted' }, `${r.variants[hero.variant]?.name ?? r.name} · ${c.name} · Nível ${hero.level}`)),
      h('div', { class: 'row' }, h('span', { class: 'small cond', style: 'width:34px' }, 'Vida'), h('div', { class: 'grow' }, bar(hero.hp / st.hp)), h('span', { class: 'small cond' }, `${Math.max(0, hero.hp)}/${st.hp}`)),
      h('div', { class: 'row' }, h('span', { class: 'small cond', style: 'width:34px' }, 'XP'), h('div', { class: 'grow' }, bar(hero.xp / xpToNext(hero.level), 'xp')), h('span', { class: 'small cond' }, `${hero.xp}/${xpToNext(hero.level)}`)),
      statGrid(st),
      eq,
      h('div', { class: 'small muted' }, `${r.name}: ${gripNote}. Arma: ${WEAPON_LABEL[weaponTypeFor(hero)]}.`),
      h('div', { class: 'small' }, h('b', { class: 'gold' }, 'Habilidades: '), heroSkills(hero).map((id) => skill(id).name).join(' · ')),
    );
    // achados
    const right = h('div', { class: 'col', style: 'flex:2 1 300px;min-width:260px' });
    const filters = h('div', { class: 'chips' });
    for (const f of ['todos', ...SLOTS] as const) {
      filters.append(h('button', { class: 'chip' + (filter === f ? ' on' : ''), onclick: () => { sfx('ui'); filter = f; render(); } }, f === 'todos' ? 'Tudo' : SLOT_LABEL[f]));
    }
    const grid = h('div', { class: 'grid-items' });
    const items = G.bag.filter((it) => filter === 'todos' || ITEMS[it.base]?.slot === filter)
      .sort((a, b) => Number(canEquip(hero, b)) - Number(canEquip(hero, a)) || ITEMS[b.base].tier - ITEMS[a.base].tier || b.rarity - a.rarity);
    for (const it of items) {
      grid.append(itemSlot(it, { on: sel?.from === 'bag' && sel.it.uid === it.uid, disabled: !canEquip(hero, it), onClick: () => { sel = { from: 'bag', it }; render(); } }));
    }
    const box = h('div', { class: 'matchbox' }, items.length ? grid : h('div', { class: 'note' }, G.bag.length ? 'Nada deste tipo na caixa.' : 'A caixa está vazia. Vença batalhas e abra tesouros para encontrar equipamentos.'));
    const detail = h('div');
    if (sel?.from === 'bag') {
      const it = sel.it;
      const b = ITEMS[it.base];
      detail.append(itemDetail(it, {
        hero,
        extra: [h('div', { class: 'row', style: 'justify-content:flex-end;margin-top:8px' },
          button('Descartar', () => confirmBox(`Jogar fora ${itemName(it)}?`, 'Descartar', () => {
            G.bag = G.bag.filter((x) => x.uid !== it.uid);
            sel = null;
            saveGame();
            render();
          }, true), 'ghost'),
          button(`Equipar em ${hero.name}`, () => {
            if (!canEquip(hero, it)) return void toast('Não pode usar este item', '#ff8a6a');
            const old = hero.equip[b.slot];
            const oldMax = heroStats(hero).hp;
            hero.equip[b.slot] = it;
            G.bag = G.bag.filter((x) => x.uid !== it.uid);
            if (old) G.bag.push(old);
            const max = heroStats(hero).hp;
            hero.hp = Math.min(max, hero.hp + Math.max(0, max - oldMax));
            sel = { from: 'equip', slot: b.slot };
            sfx('equip');
            saveGame();
            render();
          }, canEquip(hero, it) ? 'gold' : 'off'),
        )],
      }));
    } else if (sel?.from === 'equip') {
      const slot = sel.slot;
      const it = hero.equip[slot];
      if (it) {
        detail.append(itemDetail(it, {
          extra: [h('div', { class: 'row', style: 'justify-content:flex-end;margin-top:8px' },
            button('Tirar', () => {
              delete hero.equip[slot];
              G.bag.push(it);
              hero.hp = Math.min(hero.hp, heroStats(hero).hp);
              sel = null;
              sfx('equip', { pitch: 0.8 });
              saveGame();
              render();
            }, 'ghost'),
          )],
        }));
      }
    } else {
      detail.append(h('div', { class: 'detail note' }, 'Toque num item para ver detalhes e comparar. O que estiver equipado aparece no personagem — inclusive nas batalhas.'));
    }
    right.append(filters, box, detail);
    body.append(h('div', { class: 'row wrap', style: 'align-items:flex-start;gap:14px' }, left, right));
  };

  const renderCons = () => {
    const ids = Object.keys(G.cons).filter((k) => G.cons[k] > 0);
    if (!ids.length) {
      body.append(h('div', { class: 'note' }, 'Nenhuma provisão. O Caracol Mercador vende néctar, mel e outras coisas úteis.'));
      return;
    }
    for (const id of ids) {
      const c = CONS[id];
      const ic = consCanvas(id, 56);
      ic.style.cssText = 'width:56px;height:56px;flex:none';
      const useRow = h('div', { class: 'row wrap', style: 'gap:4px' });
      if (c.target === 'ally' || c.target === 'anyAlly') {
        for (const hero of G.party) {
          const max = heroStats(hero).hp;
          const ok = c.revive ? hero.hp <= 0 : hero.hp > 0 && (c.healPct ? hero.hp < max : false);
          if (!ok) continue;
          useRow.append(button(`Usar em ${hero.name}`, () => {
            if (c.revive) hero.hp = Math.round(max * c.revive);
            else if (c.healPct) hero.hp = Math.min(max, hero.hp + Math.round(max * c.healPct));
            addCons(id, -1);
            sfx('heal');
            saveGame();
            render();
          }, 'ghost icon'));
        }
      }
      body.append(h('div', { class: 'detail row', style: 'margin-bottom:6px;align-items:flex-start' }, ic,
        h('div', { class: 'grow col', style: 'gap:4px' },
          h('div', { class: 'row' }, h('span', { class: 'nm grow', style: 'font-size:1.2rem' }, c.name), h('span', { class: 'pill' }, '×' + G.cons[id])),
          h('div', { class: 'small', style: 'color:var(--paper2)' }, c.desc),
          useRow,
        )));
    }
  };

  const m = modal([
    h('div', { class: 'row' }, h('h2', { class: 'grow' }, 'Caixa de Fósforos'), button('Fechar', () => m.close(), 'ghost icon')),
    tabs,
    body,
  ], { wide: true, onClose: opts.onClose });
  m.el.style.height = 'calc(100% - 20px)';
  render();
}

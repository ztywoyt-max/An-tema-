// Bestiário: quadro de espécimes alfinetados. Só aparece desenhado quem já foi vencido.
import { sfx } from '../core/audio.ts';
import { h } from '../core/dom.ts';
import { ELEMENT_LABEL } from '../data/types.ts';
import { ENEMY_LIST, REGIONS } from '../data/world.ts';
import { G } from '../game/state.ts';
import { drawPortrait } from '../render/actors.ts';
import { button, liveCanvas, modal } from './kit.ts';

export function openBestiary(): void {
  const seen = ENEMY_LIST.filter((e) => (G.bestiary[e.id] ?? 0) > 0).length;
  const sections: HTMLElement[] = [];
  for (const r of REGIONS) {
    const ids = [...r.enemies, ...r.elites, r.boss];
    const grid = h('div', { class: 'grid' });
    for (const id of ids) {
      const e = ENEMY_LIST.find((x) => x.id === id);
      if (!e) continue;
      const n = G.bestiary[id] ?? 0;
      const gear = e.look.kind === 'bug' && e.look.weapon ? { arma: e.look.weapon } : {};
      const pic = liveCanvas(140, 90, (ctx, W, H, t) => drawPortrait(ctx, e.look, gear, W, H, n ? t : 0, 'idle', 3, -1));
      grid.append(h('div', {
        class: 'spec' + (n ? '' : ' unk'),
        onclick: () => {
          if (!n) return;
          sfx('page');
          const big = liveCanvas(300, 200, (ctx, W, H, t) => drawPortrait(ctx, e.look, gear, W, H, t, 'idle', 3, -1));
          big.style.cssText = 'width:100%;max-width:340px;height:200px;align-self:center';
          const d = modal([
            h('div', { class: 'label' }, e.boss ? 'Chefe · ' + e.boss.title : e.elite ? 'Elite' : r.name),
            h('h2', null, e.name),
            big,
            h('p', { class: 'note' }, e.desc),
            h('div', { class: 'small' }, h('b', { class: 'gold' }, 'Fraco contra: '), e.weak.map((x) => ELEMENT_LABEL[x]).join(', ') || '—'),
            h('div', { class: 'small' }, h('b', { class: 'gold' }, 'Resiste a: '), e.resist.map((x) => ELEMENT_LABEL[x]).join(', ') || '—'),
            h('div', { class: 'small muted' }, `Vencido ${n}×`),
            button('Fechar', () => d.close(), 'ghost'),
          ]);
        },
      }, pic, h('div', { class: 'nm' }, n ? e.name : '???'), h('div', { class: 'lbl' }, n ? (e.boss ? 'chefe' : e.elite ? 'elite' : `vencido ${n}×`) : 'não catalogado')));
    }
    sections.push(h('div', { class: 'label', style: 'color:#6a3a2a;margin:8px 0 4px' }, r.name), grid);
  }
  const m = modal([
    h('div', { class: 'row' }, h('h2', { class: 'grow' }, 'Bestiário'), h('span', { class: 'pill' }, `${seen}/${ENEMY_LIST.length}`)),
    h('div', { class: 'board scroll', style: 'min-height:0;flex:1' }, ...sections),
    button('Fechar', () => m.close(), 'ghost'),
  ], { wide: true });
}

// Taverna da Gota: recrutar Errantes e trocar quem viaja (até 4) e quem fica na reserva.
import { sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { cls, race } from '../data/races.ts';
import type { Hero } from '../data/types.ts';
import { G, recruitPrice, refreshTavern, saveGame } from '../game/state.ts';
import { button, heroPortrait, modal, seedsPill, toast } from './kit.ts';

const MAX_PARTY = 4;
const MAX_RESERVE = 6;

export function openTavern(onClose?: () => void): void {
  refreshTavern();
  saveGame();
  const body = h('div', { class: 'scroll col', style: 'min-height:0;flex:1;gap:12px' });
  const seeds = h('span');
  const card = (x: Hero, actions: HTMLElement[], sub?: string) => {
    const r = race(x.race), c = cls(x.cls);
    return h('div', { class: 'hcard', style: 'cursor:default' },
      heroPortrait(x, 150, 110),
      h('div', { class: 'nm' }, x.name),
      h('div', { class: 'sub' }, `${r.name} · ${c.name} · Nv ${x.level}`),
      sub ? h('div', { class: 'sub' }, sub) : null,
      h('div', { class: 'col', style: 'gap:4px;margin-top:6px' }, ...actions),
    );
  };
  const render = () => {
    clear(seeds);
    seeds.append(seedsPill(G.seeds));
    clear(body);
    const party = h('div', { class: 'cards' });
    for (const x of G.party) {
      party.append(card(x, [button('Para a reserva', () => {
        if (G.party.length <= 1) return void toast('Alguém precisa viajar!', '#ff8a6a');
        if (G.reserve.length >= MAX_RESERVE) return void toast('A reserva está cheia', '#ff8a6a');
        G.party = G.party.filter((y) => y !== x);
        G.reserve.push(x);
        saveGame();
        render();
      }, 'ghost icon')], cls(x.cls).role));
    }
    const reserve = h('div', { class: 'cards' });
    for (const x of G.reserve) {
      reserve.append(card(x, [button('Chamar para o grupo', () => {
        if (G.party.length >= MAX_PARTY) return void toast('O grupo já tem 4 Errantes', '#ff8a6a');
        G.reserve = G.reserve.filter((y) => y !== x);
        G.party.push(x);
        saveGame();
        render();
      }, 'ghost icon')], cls(x.cls).role));
    }
    const recruits = h('div', { class: 'cards' });
    for (const x of G.tavern) {
      const price = recruitPrice(x);
      recruits.append(card(x, [button(`Recrutar · ${price}`, () => {
        if (G.seeds < price) return void toast('Sementes insuficientes', '#ff8a6a');
        if (G.party.length >= MAX_PARTY && G.reserve.length >= MAX_RESERVE) return void toast('Não cabe mais ninguém', '#ff8a6a');
        G.seeds -= price;
        G.tavern = G.tavern.filter((y) => y !== x);
        if (G.party.length < MAX_PARTY) G.party.push(x);
        else G.reserve.push(x);
        sfx('levelup');
        toast(`${x.name} entrou para os Errantes!`, '#ffd06a');
        saveGame();
        render();
      }, G.seeds >= price ? 'gold icon' : 'off icon')], race(x.race).passive.name));
    }
    body.append(
      h('div', { class: 'label' }, `Grupo de viagem (${G.party.length}/${MAX_PARTY})`), party,
      h('div', { class: 'label' }, `Reserva (${G.reserve.length}/${MAX_RESERVE}) — não ganha experiência`), G.reserve.length ? reserve : h('div', { class: 'note' }, 'Ninguém na reserva.'),
      h('div', { class: 'label' }, 'Procurando trabalho'), G.tavern.length ? recruits : h('div', { class: 'note' }, 'Ninguém novo por aqui. Volte depois de libertar uma região.'),
    );
  };
  const m = modal([
    h('div', { class: 'row' }, h('div', { class: 'grow' }, h('div', { class: 'label' }, 'Dentro do toco'), h('h2', null, 'Taverna da Gota')), seeds),
    body,
    button('Sair', () => m.close(), 'ghost'),
  ], { wide: true, onClose });
  render();
}

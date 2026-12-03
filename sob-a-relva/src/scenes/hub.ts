// Vila do Toco: o grupo descansa em volta da fogueira. Daqui se parte para a jornada,
// se compra no Caracol, se recruta na taverna e se arruma a Caixa de Fósforos.
import { app, go } from '../app.ts';
import { playMusic, sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { heroStats } from '../game/heroes.ts';
import { currentTier, G, healAll, saveGame } from '../game/state.ts';
import type { Actor } from '../render/actors.ts';
import { makeActor } from '../render/actors.ts';
import type { PropKind } from '../render/props.ts';
import { groundRing, rise } from '../render/fx.ts';
import { World } from '../render/world3d.ts';
import { openBestiary } from '../ui/bestiary.ts';
import { openInventory } from '../ui/inventory.ts';
import { bar, button, heroPortrait, modal, seedsPill, toast } from '../ui/kit.ts';
import { openOptions } from '../ui/options.ts';
import { openShop, SNAIL } from '../ui/shop.ts';
import { openTavern } from '../ui/tavern.ts';
import { toJourney } from './journey.ts';
import { Stage } from './stage.ts';

const SPOTS: [number, number][] = [[-1.35, 6.3], [1.25, 6.1], [-0.55, 5.15], [0.75, 7.35]];

class HubScene extends Stage {
  heroes: Actor[] = [];
  nextWander = 3;
  constructor() {
    super(new World('vila', 5, { x0: -10, x1: 10, z0: 1.5, z1: 24, clear: [{ x: 0, z: 6.5, r: 3.2 }, { x: -3.4, z: 9.6, r: 2.4 }, { x: 3.6, z: 8.8, r: 2.2 }] }));
    const w = this.world;
    const fix = (kind: PropKind, x: number, z: number, s = 1, flip = false) =>
      w.fixed.push({ kind, x, z, s, v: 0, flip, animated: kind === 'fogueira' || kind === 'lanterna' || kind === 'cogumeloLuz' });
    fix('fogueira', 0, 6.6, 1.15);
    fix('casaToco', -3.6, 10.2, 1.25);
    fix('concha', 3.9, 9.1, 1.05);
    fix('lanterna', -1.9, 8.2, 1);
    fix('lanterna', 2.3, 7.9, 0.9, true);
    fix('placa', 5.6, 11.5, 0.9);
    fix('barril', -2.6, 8.6, 0.8);
    fix('cogumeloLuz', -4.6, 7.4, 0.9);
    fix('cogumeloLuz', 5.1, 7.2, 0.7, true);
    this.camT = { x: 0, y: 1.55, z: 0.3, yaw: 0, pitch: 0.12 };
    this.zoom = { land: 1.12, port: 1.55, cyLand: 0.42, cyPort: 0.34 };
    this.snapCamera();
    G.party.forEach((hero, i) => {
      const [x, z] = SPOTS[i % 4];
      this.heroes.push(this.heroActor(hero, x, z, x < 0 ? 1 : -1));
    });
    // o Caracol Mercador na porta da concha
    this.actors.push(makeActor('caracol', SNAIL, {}, 1.1, 2.9, 8.4, -1, 4));
  }

  update(dt: number, t: number): void {
    this.camT.x = Math.sin(t * 0.08) * 0.35;
    this.nextWander -= dt;
    if (this.nextWander <= 0 && this.heroes.length) {
      this.nextWander = 2.5 + Math.random() * 3;
      const i = Math.floor(Math.random() * this.heroes.length);
      const a = this.heroes[i];
      if (!this.isWalking(a)) {
        const [hx, hz] = SPOTS[i % 4];
        const away = Math.random() < 0.5;
        const tx = away ? hx + (Math.random() - 0.5) * 1.6 : hx;
        const tz = away ? hz + (Math.random() - 0.5) * 0.9 : hz;
        void this.walkTo(a, tx, tz, 0.9).then(() => {
          a.facing = a.x < 0 ? 1 : -1;
        });
      }
    }
    super.update(dt, t);
  }
}

let scene: HubScene | null = null;

export function toHub(welcome = false, notice?: { title: string; text: string }): void {
  scene = new HubScene();
  go(scene);
  playMusic('village');
  const screen = h('div', { class: 'screen pass' });
  app.ui.append(screen);
  const render = () => {
    clear(screen);
    const strip = h('div', { class: 'party-strip' });
    for (const hero of G.party) {
      const max = heroStats(hero).hp;
      strip.append(h('div', { class: 'mini', style: 'cursor:pointer', onclick: () => openInventory({ heroId: hero.id, onClose: render }) },
        heroPortrait(hero, 46, 40),
        h('div', null,
          h('div', { class: 'nm' }, hero.name),
          h('div', { class: 'small cond muted' }, `Nível ${hero.level}`),
          bar(hero.hp / max),
        ),
      ));
    }
    const menu = h('div', { class: 'hub-menu' },
      button('Jornada', () => toJourney(), 'gold', 'Explorar as regiões do jardim'),
      button('Mercado', () => openShop({ tier: currentTier(), onClose: render }), '', 'Caracol Mercador'),
      button('Taverna', () => openTavern(render), '', 'Recrutar e trocar o grupo'),
      button('Caixa de Fósforos', () => openInventory({ onClose: render }), '', 'Inventário e equipamento'),
      button('Bestiário', () => openBestiary(), '', 'Quadro de espécimes'),
      button('Descansar', () => rest(render), 'teal', 'A fogueira cura todo o grupo'),
    );
    screen.append(
      h('div', { class: 'topbar' },
        h('h1', null, 'Vila do Toco'),
        seedsPill(G.seeds),
        h('div', { class: 'grow' }),
        button('Opções', () => openOptions(), 'ghost icon'),
      ),
      h('div', { class: 'hub-bottom' }, strip, menu),
    );
  };
  render();
  saveGame();
  if (welcome) {
    const m = modal([
      h('h2', null, 'Vila do Toco'),
      h('p', { class: 'note' }, 'Um toco oco virou casa de todo bicho perdido. Daqui partem os Errantes.'),
      h('ul', { class: 'note', style: 'margin:0;padding-left:18px;line-height:1.5' },
        h('li', null, h('b', null, 'Jornada: '), 'escolha uma região e avance pelo mapa de trilhas até o chefe.'),
        h('li', null, h('b', null, 'Batalha: '), 'toque quando o losango se fechar para golpes perfeitos. Nos ataques inimigos, use ', h('b', null, 'Esquivar'), ' ou ', h('b', null, 'Aparar'), ' na hora do impacto.'),
        h('li', null, h('b', null, 'Seiva: '), 'ataques básicos enchem a Seiva, que paga as habilidades.'),
        h('li', null, h('b', null, 'Caixa de Fósforos: '), 'equipe o que encontrar. Cada espécie tem peças naturais próprias — formigas usam a arma na boca, borboletas não usam armas.'),
      ),
      button('Partir!', () => m.close(), 'gold'),
    ]);
  }
  if (notice) {
    const m = modal([h('h2', null, notice.title), h('p', { class: 'note' }, notice.text), button('Continuar', () => m.close(), 'gold')]);
  }
}

function rest(render: () => void): void {
  const hurt = [...G.party, ...G.reserve].some((x) => x.hp < heroStats(x).hp);
  if (!hurt) {
    toast('Todos já estão descansados');
    return;
  }
  healAll(1);
  saveGame();
  sfx('heal');
  if (scene) {
    for (const a of scene.heroes) {
      a.alpha = 1;
      rise({ x: a.x, y: 0.1, z: a.z }, '#a8ec7a', 10, 1.3);
      groundRing({ x: a.x, y: 0, z: a.z }, '#ffd77a', 1);
    }
  }
  toast('O grupo descansou junto à fogueira', '#a8ec7a');
  render();
}

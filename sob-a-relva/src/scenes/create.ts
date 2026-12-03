// Criação do Errante (espécie, variante, tom, classe, nome) e escolha dos companheiros.
import { app, go } from '../app.ts';
import { sfx } from '../core/audio.ts';
import { hue as hueShift } from '../core/color.ts';
import { clear, h } from '../core/dom.ts';
import { RNG, randomSeed } from '../core/rng.ts';
import { CLASSES, NAMES, RACES, race as raceDef, cls as clsDef } from '../data/races.ts';
import { skill } from '../data/skills.ts';
import type { Hero } from '../data/types.ts';
import { WEAPON_LABEL } from '../data/types.ts';
import { gearLooks, heroLook, makeHero, randomHero, weaponTypeFor } from '../game/heroes.ts';
import { newGame } from '../game/state.ts';
import { drawPortrait } from '../render/actors.ts';
import type { Pose } from '../render/bug.ts';
import { World } from '../render/world3d.ts';
import { button, heroPortrait, heroStatGrid, liveCanvas, toast } from '../ui/kit.ts';
import { toHub } from './hub.ts';
import { Stage } from './stage.ts';
import { toTitle } from './title.ts';

const HUES = [0, -28, 28, 62, 130, 200, 280];

class BackdropScene extends Stage {
  constructor() {
    super(new World('vila', 12, { x0: -9, x1: 9, z0: 2, z1: 24 }));
    this.vignette = 0.85;
    this.camT = { x: 0, y: 1.3, z: 0, yaw: 0, pitch: 0.05 };
    this.snapCamera();
    this.camLerp = 0.5;
  }
  update(dt: number, t: number): void {
    this.camT.x = Math.sin(t * 0.1) * 0.8;
    super.update(dt, t);
  }
}

interface Draft { race: string; variant: number; hue: number; cls: string; name: string }

export function toCreate(): void {
  go(new BackdropScene());
  const rng = new RNG(randomSeed());
  const d: Draft = { race: 'formiga', variant: 0, hue: 0, cls: 'ferrao', name: rng.pick(NAMES) };
  let hero: Hero = makeHero(d.name, d.race, d.variant, d.hue, d.cls);
  const rebuildHero = () => {
    hero = makeHero(d.name || 'Errante', d.race, d.variant, d.hue, d.cls);
  };

  // pré-visualização (desenhada a 12 qps)
  const preview = liveCanvas(420, 360, (ctx, W, H, t) => {
    const cycle = t % 5;
    const pose: Pose = cycle > 4.1 && cycle < 4.6 ? 'attack' : cycle > 3.8 && cycle <= 4.1 ? 'windup' : cycle > 2 && cycle < 2.8 ? 'victory' : 'idle';
    drawPortrait(ctx, heroLook(hero), gearLooks(hero), W, H * 0.94, t, pose, 5, 1);
  });
  const nameIn = h('input', { type: 'text', maxlength: '14', value: d.name, 'aria-label': 'Nome' }) as HTMLInputElement;
  nameIn.addEventListener('input', () => {
    d.name = nameIn.value.trim().slice(0, 14);
  });
  const statsBox = h('div');
  const infoBox = h('div', { class: 'col', style: 'gap:6px' });
  const opts = h('div', { class: 'panel opts scroll' });

  const refresh = () => {
    rebuildHero();
    clear(statsBox);
    statsBox.append(heroStatGrid(hero));
    const r = raceDef(d.race);
    const c = clsDef(d.cls);
    const wt = weaponTypeFor(hero);
    const gripTxt = r.grip === 'mouth' ? 'Carrega a arma na boca' : r.grip === 'claw' ? 'Arma presa às garras' : r.grip === 'none' ? 'Não usa armas: ataca com Pó das Asas' : 'Empunha a arma nas patas';
    clear(infoBox);
    infoBox.append(
      h('div', null, h('span', { class: 'tag' }, r.name), h('span', { class: 'tag' }, c.name), h('span', { class: 'tag' }, WEAPON_LABEL[wt])),
      h('div', { class: 'note' }, h('b', null, r.passive.name + ': '), r.passive.desc),
      h('div', { class: 'note' }, h('b', null, 'Habilidade: ' + skill(r.skill).name + '. '), skill(r.skill).desc),
      h('div', { class: 'note' }, h('b', null, r.natural.name + ': '), r.natural.desc, ' ', gripTxt + '.'),
    );
    buildOpts();
  };

  const chipRow = <T,>(items: T[], on: (x: T) => boolean, label: (x: T) => string, pick: (x: T) => void) => {
    const row = h('div', { class: 'chips' });
    for (const it of items) {
      row.append(h('button', {
        class: 'chip' + (on(it) ? ' on' : ''),
        onclick: () => {
          sfx('ui');
          pick(it);
          refresh();
        },
      }, label(it)));
    }
    return row;
  };

  function buildOpts(): void {
    clear(opts);
    const r = raceDef(d.race);
    const v = r.variants[d.variant] ?? r.variants[0];
    const sw = h('div', { class: 'swatches' });
    for (const hu of HUES) {
      sw.append(h('button', {
        class: 'swatch' + (d.hue === hu ? ' on' : ''),
        title: hu === 0 ? 'Cor original' : 'Tom alternativo',
        style: `background:linear-gradient(135deg, ${hueShift(v.wing ?? v.secondary, hu)} 0 45%, ${hueShift(v.accent, hu)} 45% 60%, ${hueShift(v.body, hu)} 60%)`,
        onclick: () => {
          sfx('ui');
          d.hue = hu;
          refresh();
        },
      }));
    }
    const c = clsDef(d.cls);
    opts.append(
      h('div', { class: 'label' }, 'Espécie'),
      chipRow(RACES, (x) => x.id === d.race, (x) => x.name, (x) => {
        d.race = x.id;
        d.variant = 0;
        d.hue = 0;
      }),
      h('div', { class: 'note' }, r.desc),
      h('div', { class: 'label' }, 'Variante'),
      chipRow(r.variants.map((_, i) => i), (i) => i === d.variant, (i) => r.variants[i].name, (i) => {
        d.variant = i;
      }),
      h('div', { class: 'label' }, 'Tom da carapaça'),
      sw,
      h('div', { class: 'label' }, 'Classe'),
      chipRow(CLASSES, (x) => x.id === d.cls, (x) => x.name, (x) => {
        d.cls = x.id;
      }),
      h('div', { class: 'note' }, h('b', null, c.role + '. '), c.desc),
      h('div', { class: 'row', style: 'margin-top:auto;padding-top:6px' },
        button('Aleatório', () => {
          const rr = rng.pick(RACES);
          d.race = rr.id;
          d.variant = rng.int(0, rr.variants.length - 1);
          d.hue = rng.chance(0.4) ? rng.pick(HUES) : 0;
          d.cls = rng.pick(CLASSES).id;
          refresh();
        }, 'ghost'),
        button('Continuar', () => {
          if (!d.name) {
            toast('Dê um nome ao seu Errante', '#ff8a6a');
            nameIn.focus();
            return;
          }
          rebuildHero();
          companions(hero, rng);
        }, 'gold grow'),
      ),
    );
  }

  const dice = button('Sortear', () => {
    d.name = rng.pick(NAMES);
    nameIn.value = d.name;
  }, 'ghost icon');
  app.ui.append(
    h('div', { class: 'screen' },
      h('div', { class: 'topbar' },
        button('‹', () => toTitle(), 'ghost icon'),
        h('h1', null, 'Seu Errante'),
        h('span', { class: 'pill' }, 'Passo 1 de 2'),
      ),
      h('div', { class: 'create' },
        h('div', { class: 'panel preview' },
          preview,
          h('div', { class: 'row' }, nameIn, dice),
          statsBox,
          infoBox,
        ),
        opts,
      ),
    ),
  );
  refresh();
}

/** Passo 2: escolher dois companheiros de viagem. */
function companions(leader: Hero, rng: RNG): void {
  for (const el of Array.from(app.ui.children)) el.remove();
  let pool: Hero[] = [];
  const chosen = new Set<string>();
  const grid = h('div', { class: 'cards' });
  const start = button('Começar a jornada', () => {
    if (chosen.size !== 2) {
      toast('Escolha dois companheiros', '#ff8a6a');
      return;
    }
    sfx('levelup');
    newGame([leader, ...pool.filter((x) => chosen.has(x.id))]);
    toHub(true);
  }, 'gold big');
  const roll = () => {
    const avoid = [leader.cls];
    pool = [];
    for (let i = 0; i < 4; i++) {
      const hh = randomHero(rng, 1, avoid);
      avoid.push(hh.cls);
      pool.push(hh);
    }
    chosen.clear();
    draw();
  };
  const draw = () => {
    clear(grid);
    for (const hh of pool) {
      const r = raceDef(hh.race), c = clsDef(hh.cls);
      const card = h('div', {
        class: 'hcard' + (chosen.has(hh.id) ? ' on' : ''),
        onclick: () => {
          sfx('ui');
          if (chosen.has(hh.id)) chosen.delete(hh.id);
          else if (chosen.size < 2) chosen.add(hh.id);
          else toast('Só cabem dois companheiros', '#ffd06a');
          draw();
        },
      },
      heroPortrait(hh, 150, 110),
      h('div', { class: 'nm' }, hh.name),
      h('div', { class: 'sub' }, `${r.variants[hh.variant].name} · ${c.name}`),
      h('div', { class: 'sub' }, c.role + ' · ' + r.passive.name),
      );
      grid.append(card);
    }
    start.classList.toggle('off', chosen.size !== 2);
  };
  app.ui.append(
    h('div', { class: 'screen' },
      h('div', { class: 'topbar' },
        h('h1', null, 'Companheiros'),
        h('span', { class: 'pill' }, 'Passo 2 de 2'),
      ),
      h('div', { class: 'panel col', style: 'max-width:900px;width:100%;margin:0 auto;gap:12px;min-height:0;overflow:auto' },
        h('div', { class: 'row' }, heroPortrait(leader, 90, 70), h('div', null, h('div', { class: 'display', style: 'font-size:1.6rem;color:var(--gold2)' }, leader.name), h('div', { class: 'note' }, 'Ninguém atravessa o jardim sozinho. Escolha dois Errantes para seguir com você.'))),
        grid,
        h('div', { class: 'row', style: 'justify-content:space-between' }, button('Sortear outros', roll, 'ghost'), start),
      ),
    ),
  );
  roll();
}

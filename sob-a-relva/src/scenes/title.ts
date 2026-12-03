// Tela de título, introdução da história e entrada no jogo.
import { app, go } from '../app.ts';
import { playMusic, sfx } from '../core/audio.ts';
import { h } from '../core/dom.ts';
import { RNG, randomSeed } from '../core/rng.ts';
import { LORE } from '../data/world.ts';
import { randomHero } from '../game/heroes.ts';
import { hasSave, loadGame } from '../game/state.ts';
import { World } from '../render/world3d.ts';
import { button, confirmBox, toast } from '../ui/kit.ts';
import { openOptions } from '../ui/options.ts';
import { toCreate } from './create.ts';
import { toHub } from './hub.ts';
import { Stage } from './stage.ts';

class TitleScene extends Stage {
  constructor() {
    super(new World('carvalho', 31, { x0: -9, x1: 9, z0: 1.5, z1: 24, clear: [{ x: 0, z: 5.5, r: 2.6 }] }));
    this.vignette = 0.75;
    this.camT = { x: 0, y: 1.05, z: 0.6, yaw: 0, pitch: 0.06 };
    this.zoom = { land: 1.35, port: 2.1, cyLand: 0.6, cyPort: 0.58 };
    this.snapCamera();
    const rng = new RNG(randomSeed());
    const spots: [number, number, 1 | -1][] = [[-0.9, 5.4, 1], [0.15, 6.2, -1], [1.0, 5.2, -1]];
    for (const [x, z, f] of spots) {
      const hero = randomHero(rng, 1);
      this.heroActor(hero, x, z, f);
    }
    this.camLerp = 0.6;
  }

  update(dt: number, t: number): void {
    this.camT.x = Math.sin(t * 0.12) * 0.5;
    this.camT.yaw = Math.sin(t * 0.09) * 0.05;
    super.update(dt, t);
  }
}

export function toTitle(): void {
  const s = new TitleScene();
  go(s);
  playMusic('title');
  const save = hasSave();
  const menu = h('div', { class: 'menu-col' });
  if (save) {
    menu.append(button('Continuar', () => {
      if (loadGame()) toHub();
      else toast('Não foi possível carregar o progresso.', '#ff8a6a');
    }, 'gold big'));
  }
  menu.append(
    button('Nova jornada', () => {
      if (save) confirmBox('Começar de novo apaga a jornada salva. Continuar?', 'Começar de novo', () => intro(), true);
      else intro();
    }, save ? '' : 'gold big'),
    button('Opções', () => openOptions(), 'ghost'),
  );
  app.ui.append(
    h('div', { class: 'screen title-screen' },
      h('div', { class: 'logo' },
        h('h1', null, 'SOB A ', h('span', null, 'RELVA')),
        h('p', null, 'Um RPG de turnos de insetos, pintado quadro a quadro'),
        h('div', { class: 'tag' }, 'pequenos · teimosos · corajosos'),
      ),
      menu,
      h('div', { class: 'small muted', style: 'margin-top:6px' }, 'v0.1 · toque para jogar · funciona no PC e no celular'),
    ),
  );
}

/** Introdução: frases da história uma de cada vez, toque para avançar. */
function intro(): void {
  sfx('page');
  const ui = app.ui;
  for (const el of Array.from(ui.children)) el.remove();
  let i = 0;
  const line = h('p', { class: 'lore-line' });
  const skip = button('Pular', () => done(), 'ghost');
  const box = h('div', { class: 'screen lore', onclick: () => next() }, line, h('div', { class: 'lore-tap small muted' }, 'toque para continuar'), h('div', { class: 'corner r' }, skip));
  ui.append(box);
  const show = () => {
    line.classList.remove('in');
    void line.offsetWidth;
    line.textContent = LORE[i];
    line.classList.add('in');
  };
  const next = () => {
    i++;
    sfx('page', { vol: 0.5 });
    if (i >= LORE.length) done();
    else show();
  };
  let finished = false;
  const done = () => {
    if (finished) return;
    finished = true;
    toCreate();
  };
  show();
}

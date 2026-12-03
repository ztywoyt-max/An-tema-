// Mapa da Jornada: as cinco regiões ao longo de uma trilha que some na névoa.
import { app, go } from '../app.ts';
import { playMusic, sfx } from '../core/audio.ts';
import { h } from '../core/dom.ts';
import { enemyDef, REGIONS } from '../data/world.ts';
import { G, resetRegion, saveGame } from '../game/state.ts';
import { drawPortrait } from '../render/actors.ts';
import { World } from '../render/world3d.ts';
import { nodeIcon } from '../ui/icons.ts';
import { button, confirmBox, liveCanvas, modal, seedsPill, toast } from '../ui/kit.ts';
import { Markers } from '../ui/markers.ts';
import { toHub } from './hub.ts';
import { toRegion } from './region.ts';
import { Stage } from './stage.ts';

export const REGION_POS: [number, number][] = [[-2.1, 5.2], [1.9, 8.6], [-1.7, 12.4], [2.2, 16.4], [-0.4, 20.6]];
const ROMAN = ['I', 'II', 'III', 'IV', 'V'];

function trail(): { x: number; z: number }[] {
  const pts: { x: number; z: number }[] = [{ x: 0, z: 2.2 }];
  let prev = { x: 0, z: 2.2 };
  for (const [x, z] of REGION_POS) {
    const n = Math.ceil(Math.hypot(x - prev.x, z - prev.z) / 0.5);
    for (let i = 1; i <= n; i++) {
      const u = i / n;
      pts.push({ x: prev.x + (x - prev.x) * u + Math.sin(u * Math.PI) * 0.5, z: prev.z + (z - prev.z) * u });
    }
    prev = { x, z };
  }
  return pts;
}

class JourneyScene extends Stage {
  markers: Markers;
  constructor() {
    const path = trail();
    super(new World('jornada', 3, { x0: -11, x1: 11, z0: 1, z1: 26, clear: [...path.map((p) => ({ x: p.x, z: p.z, r: 0.7 })), ...REGION_POS.map(([x, z]) => ({ x, z, r: 1.4 }))] }));
    path.forEach((p, i) => {
      if (i % 2) return;
      this.world.fixed.push({ kind: 'seixo', x: p.x + Math.sin(i * 2.3) * 0.12, z: p.z, s: 0.26, v: i % 3, flip: i % 4 === 0, animated: false });
    });
    REGION_POS.forEach(([x, z], i) => {
      const unlocked = i <= G.unlocked;
      this.world.fixed.push({ kind: unlocked ? 'lanterna' : 'placa', x: x + 0.7, z: z + 0.2, s: 0.8, v: 0, flip: false, animated: unlocked });
    });
    this.camT = { x: 0, y: 4.6, z: -2, yaw: 0, pitch: 0.42 };
    this.zoom = { land: 1.15, port: 1.55, cyLand: 0.36, cyPort: 0.3 };
    this.snapCamera();
    // o grupo está na última região aberta
    const at = Math.min(G.unlocked, REGIONS.length - 1);
    const [px, pz] = REGION_POS[at];
    G.party.slice(0, 3).forEach((hero, i) => this.heroActor(hero, px - 0.9 - i * 0.45, pz - 0.5 - (i % 2) * 0.35, 1));
    this.camT.x = px * 0.4;
    this.camT.z = Math.max(-2, pz - 8);
    this.snapCamera();
    this.markers = new Markers(app.ui);
  }
  overlay(): void {
    this.markers.update();
  }
  update(dt: number, t: number): void {
    super.update(dt, t);
  }
}

export function toJourney(): void {
  const s = new JourneyScene();
  go(s);
  playMusic('explore');
  app.ui.append(
    h('div', { class: 'screen pass' },
      h('div', { class: 'topbar' },
        button('‹ Vila', () => toHub(), 'ghost'),
        h('h1', null, 'Jornada'),
        seedsPill(G.seeds),
      ),
      h('div', { class: 'grow' }),
      h('div', { class: 'note center', style: 'text-shadow:0 2px 4px #000;color:#f6e6d0' }, 'Toque numa região para explorar. Liberte uma para abrir a próxima.'),
    ),
  );
  REGIONS.forEach((r, i) => {
    const unlocked = i <= G.unlocked;
    const prog = G.regions[r.id];
    const ic = h('div', { class: 'ic' }, unlocked ? ROMAN[i] : nodeIcon('bloqueado', 34));
    const b = h('button', {
      class: 'node-btn' + (unlocked ? ' reach' : ' far'),
      style: `--s:${i === G.unlocked ? 58 : 50}px;--c:${prog.cleared ? '#8fd36a' : unlocked ? '#f0b54a' : '#6a5a60'}`,
      onclick: () => {
        sfx('ui');
        if (!unlocked) toast('Liberte a região anterior primeiro', '#ffb08a');
        else regionPanel(i);
      },
    }, ic, h('span', { class: 'lb' }, r.name), h('span', { class: 'lb', style: 'opacity:.75;font-size:.66rem' }, prog.cleared ? `Libertada · ${prog.clears}×` : `Nível ${r.levels[0]}–${r.levels[1]}`));
    s.markers.add(b, REGION_POS[i][0], 0.6, REGION_POS[i][1]);
  });
}

function regionPanel(i: number): void {
  const r = REGIONS[i];
  const prog = G.regions[r.id];
  const boss = enemyDef(r.boss);
  const pic = liveCanvas(220, 150, (ctx, W, H, t) => drawPortrait(ctx, boss.look, {}, W, H, t, 'idle', 9, -1));
  pic.style.cssText = 'width:220px;height:150px;flex:none';
  const going = !!prog.map;
  const m = modal([
    h('div', { class: 'label' }, `Região ${ROMAN[i]} · nível ${r.levels[0]}–${r.levels[1]}`),
    h('h2', null, r.name),
    h('div', { class: 'slash-title cond' }, r.subtitle),
    h('div', { class: 'row wrap', style: 'align-items:flex-start' },
      h('p', { class: 'note grow', style: 'min-width:200px' }, r.desc),
      h('div', { class: 'col center', style: 'gap:2px' }, pic, h('div', { class: 'small cond' }, 'Chefe: ', h('b', { class: 'gold' }, boss.name)), h('div', { class: 'small muted' }, boss.boss?.title ?? '')),
    ),
    prog.cleared ? h('div', { class: 'note' }, `Vocês já libertaram esta região ${prog.clears}× — os bichos voltaram, e os despojos também.`) : null,
    h('div', { class: 'row wrap', style: 'justify-content:flex-end' },
      going ? button('Recomeçar a trilha', () => confirmBox('Recomeçar perde o progresso nesta trilha. Continuar?', 'Recomeçar', () => {
        resetRegion(r.id);
        saveGame();
        m.close();
        toRegion(i);
      }), 'ghost') : null,
      button('Fechar', () => m.close(), 'ghost'),
      button(going ? 'Continuar a trilha' : 'Explorar', () => {
        m.close();
        toRegion(i);
      }, 'gold'),
    ),
  ]);
}

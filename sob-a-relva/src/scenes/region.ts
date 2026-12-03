// Mapa de uma região como diorama 3D: trilhas de seixos, inimigos esperando nos nós,
// o grupo caminhando de parada em parada até o chefe.
import { app, go, isPortrait } from '../app.ts';
import { playMusic, sfx } from '../core/audio.ts';
import { h } from '../core/dom.ts';
import { RNG, randomSeed } from '../core/rng.ts';
import { CONSUMABLES } from '../data/items.ts';
import type { EventAPI, GameEvent } from '../data/events.ts';
import { EVENTS } from '../data/events.ts';
import { RARITY_COLOR } from '../data/types.ts';
import { enemyDef, REGIONS } from '../data/world.ts';
import { consName, gainXp, heroStats, itemName } from '../game/heroes.ts';
import { rollItem } from '../game/loot.ts';
import type { MapNode } from '../game/mapgen.ts';
import { NODE_LABEL } from '../game/mapgen.ts';
import { addCons, G, healAll, partyRaces, partyWeapons, regionMap, resetRegion, saveGame } from '../game/state.ts';
import type { Actor } from '../render/actors.ts';
import { actorHeight, drawPortrait, makeActor } from '../render/actors.ts';
import { burst, groundRing, rise } from '../render/fx.ts';
import type { PropKind } from '../render/props.ts';
import { drawProp, PROP_SIZE } from '../render/props.ts';
import type { SceneId } from '../render/world3d.ts';
import { SCENES, World } from '../render/world3d.ts';
import { nodeIcon } from '../ui/icons.ts';
import { button, consCanvas, itemCanvas, liveCanvas, modal, seedsPill } from '../ui/kit.ts';
import { Markers } from '../ui/markers.ts';
import { openShop } from '../ui/shop.ts';
import { startBattle } from './battle.ts';
import { toHub } from './hub.ts';
import { toJourney } from './journey.ts';
import { Stage } from './stage.ts';

const Z0 = 3.3;
const DZ = 2.5;

function nodePos(n: MapNode): [number, number] {
  return [(n.lane - 0.5) * 6.2 + n.jitter * 8, Z0 + n.layer * DZ];
}

/** Composição fixa de cada encontro (mesma semente → mesmos inimigos). */
export function encounter(idx: number, n: MapNode, seed: number): { id: string; level: number }[] {
  const R = REGIONS[idx];
  const rng = new RNG(seed * 31 + n.id * 977 + 5);
  const [lo, hi] = R.levels;
  const lvl = () => Math.max(lo, Math.min(hi + 1, Math.round(lo + (hi - lo) * (n.layer / 6) + rng.range(-0.5, 0.6))));
  if (n.type === 'chefe') {
    const out = [{ id: R.boss, level: R.bossLevel }];
    if (idx >= 1) out.push({ id: rng.pick(R.enemies), level: R.bossLevel - 2 });
    return out;
  }
  if (n.type === 'elite') return [{ id: rng.pick(R.elites), level: hi + 1 }, { id: rng.pick(R.enemies), level: lvl() }];
  const count = n.layer <= 1 ? 2 : rng.chance(0.25 + idx * 0.08) ? 4 : 3;
  const out: { id: string; level: number }[] = [];
  for (let i = 0; i < count; i++) out.push({ id: rng.pick(R.enemies), level: lvl() });
  return out;
}

class RegionScene extends Stage {
  idx: number;
  markers: Markers;
  party: Actor[] = [];
  guards = new Map<number, Actor>();
  busy = false;
  nodes: MapNode[];
  constructor(idx: number) {
    const R = REGIONS[idx];
    const map = regionMap(R.id, idx);
    const prog = G.regions[R.id];
    const clear: { x: number; z: number; r: number }[] = [];
    const pebbles: [number, number][] = [];
    for (const n of map.nodes) {
      const [x, z] = nodePos(n);
      clear.push({ x, z, r: 1.25 });
      for (const id of n.next) {
        const m = map.nodes[id];
        const [x2, z2] = nodePos(m);
        const steps = Math.ceil(Math.hypot(x2 - x, z2 - z) / 0.45);
        for (let i = 1; i < steps; i++) {
          const u = i / steps;
          const px = x + (x2 - x) * u, pz = z + (z2 - z) * u;
          clear.push({ x: px, z: pz, r: 0.6 });
          if (i % 2 === 0) pebbles.push([px, pz]);
        }
      }
    }
    super(new World(R.id as SceneId, map.seed % 997, { x0: -11, x1: 11, z0: 0.5, z1: Z0 + map.layers * DZ + 5, clear }));
    this.idx = idx;
    this.nodes = map.nodes;
    pebbles.forEach(([x, z], i) => this.world.fixed.push({ kind: 'seixo', x, z, s: 0.24, v: i % 3, flip: i % 2 === 0, animated: false }));
    // marcos no mundo
    for (const n of map.nodes) {
      const [x, z] = nodePos(n);
      const done = prog.done.includes(n.id);
      const put = (kind: PropKind, dx: number, dz: number, s: number) => this.world.fixed.push({ kind, x: x + dx, z: z + dz, s, v: n.id % 3, flip: n.id % 2 === 0, animated: kind === 'fogueira' || kind === 'cogumeloLuz' || kind === 'lanterna' });
      if (n.type === 'fogueira') put('fogueira', 0.7, 0.3, 0.9);
      else if (n.type === 'mercador') put('concha', 1.0, 0.5, 0.75);
      else if (n.type === 'tesouro' && !done) put('bolota', 0.5, 0.3, 0.75);
      else if (n.type === 'evento') put('cogumeloLuz', 0.9, 0.4, 0.8);
      else if (n.type === 'inicio') put('placa', -0.9, 0.2, 0.7);
      if ((n.type === 'combate' || n.type === 'elite' || n.type === 'chefe') && !done) {
        const lead = encounter(idx, n, map.seed)[0];
        const def = enemyDef(lead.id);
        const a = makeActor('g' + n.id, def.look, def.look.kind === 'bug' && def.look.weapon ? { arma: def.look.weapon } : {}, def.size * (n.type === 'chefe' ? 1 : 0.85), x + 0.15, z + 0.35, -1, n.id);
        this.actors.push(a);
        this.guards.set(n.id, a);
      }
    }
    // grupo no nó atual
    const here = map.nodes.find((n) => n.id === prog.at) ?? map.nodes[0];
    const [hx, hz] = nodePos(here);
    G.party.forEach((hero, i) => {
      const [ox, oz] = FOLLOW[i % 4];
      this.party.push(this.heroActor(hero, hx + ox, hz + oz, 1));
    });
    this.zoom = { land: 1.12, port: 1.5, cyLand: 0.4, cyPort: 0.36 };
    this.follow(true);
    this.markers = new Markers(app.ui);
  }

  get leader(): Actor {
    return this.party[0];
  }

  follow(snap = false): void {
    const L = this.leader;
    const p = isPortrait();
    this.camT = { x: L.x * 0.5, y: p ? 5.2 : 4.4, z: L.z - (p ? 6.4 : 5.6), yaw: -L.x * 0.01, pitch: p ? 0.56 : 0.5 };
    if (snap) this.snapCamera();
  }

  update(dt: number, t: number): void {
    this.follow();
    // inimigos de guarda respiram e encaram o grupo
    for (const g of this.guards.values()) g.facing = g.x > this.leader.x ? -1 : 1;
    super.update(dt, t);
  }

  overlay(): void {
    this.markers.update();
  }
}

const FOLLOW: [number, number][] = [[0, 0], [-0.6, -0.45], [0.55, -0.55], [-0.05, -1.0]];

let cur: RegionScene | null = null;

export function toRegion(idx: number): void {
  const R = REGIONS[idx];
  const s = new RegionScene(idx);
  cur = s;
  go(s);
  playMusic('explore', R.music);
  const prog = G.regions[R.id];
  app.ui.append(
    h('div', { class: 'screen pass' },
      h('div', { class: 'topbar' },
        button('‹ Jornada', () => toJourney(), 'ghost'),
        h('h1', null, R.name),
        seedsPill(G.seeds),
      ),
    ),
  );
  buildMarkers(s, idx);
  if (prog.done.length <= 1 && prog.at === s.nodes[0].id) {
    const m = modal([
      h('div', { class: 'label' }, R.subtitle),
      h('h2', null, R.name),
      h('p', { class: 'note' }, R.desc),
      h('p', { class: 'note' }, 'Avance pelos nós iluminados. Cada trilha tem combates, mistérios, tesouros e uma fogueira antes do chefe.'),
      button('Avançar', () => m.close(), 'gold'),
    ]);
  }
}

function buildMarkers(s: RegionScene, idx: number): void {
  const R = REGIONS[idx];
  const prog = G.regions[R.id];
  s.markers.clear();
  const here = s.nodes.find((n) => n.id === prog.at)!;
  for (const n of s.nodes) {
    if (n.id === prog.at || prog.done.includes(n.id)) continue;
    const reach = here.next.includes(n.id);
    const [x, z] = nodePos(n);
    const g = s.guards.get(n.id);
    const y = g ? actorHeight(g) * 1.05 + 0.25 : 1.15;
    const size = reach ? 50 : 38;
    const b = h('button', {
      class: 'node-btn ' + (reach ? 'reach' : 'far'),
      style: `--s:${size}px;--c:${n.type === 'chefe' ? '#ff7a5a' : n.type === 'elite' ? '#e8a07a' : reach ? '#f6e6c8' : '#b8aaa0'}`,
      onclick: () => {
        if (s.busy) return;
        if (!reach) {
          sfx('uiBack');
          return;
        }
        sfx('ui');
        void travel(s, idx, n);
      },
    }, h('div', { class: 'ic' }, nodeIcon(n.type, size * 0.78, n.id)), reach || n.type === 'chefe' ? h('span', { class: 'lb' }, NODE_LABEL[n.type]) : null);
    s.markers.add(b, x, y, z);
  }
}

async function travel(s: RegionScene, idx: number, n: MapNode): Promise<void> {
  s.busy = true;
  s.markers.clear();
  const [x, z] = nodePos(n);
  const guard = s.guards.get(n.id);
  const stopX = guard ? x - 1.0 : x;
  const stopZ = guard ? z - 0.2 : z;
  const walks = s.party.map((a, i) => {
    const [ox, oz] = FOLLOW[i % 4];
    return s.walkTo(a, stopX + ox, stopZ + oz, 2.3);
  });
  sfx('whoosh', { vol: 0.4, pitch: 0.7 });
  await walks[0];
  await Promise.all(walks);
  await resolveNode(s, idx, n);
}

function markDone(idx: number, n: MapNode): void {
  const prog = G.regions[REGIONS[idx].id];
  prog.at = n.id;
  if (!prog.done.includes(n.id)) prog.done.push(n.id);
  saveGame();
}

function backToMap(s: RegionScene, idx: number): void {
  s.busy = false;
  buildMarkers(s, idx);
}

async function resolveNode(s: RegionScene, idx: number, n: MapNode): Promise<void> {
  const R = REGIONS[idx];
  const tier = idx + 1;
  const map = G.regions[R.id].map!;
  switch (n.type) {
    case 'combate':
    case 'elite':
    case 'chefe': {
      const g = s.guards.get(n.id);
      if (g) {
        g.pose = 'victory';
        sfx(n.type === 'chefe' ? 'roar' : 'buzz', { vol: 0.6 });
      }
      await new Promise((r) => setTimeout(r, 450));
      fight(idx, n, encounter(idx, n, map.seed), n.type === 'combate' ? 'combate' : n.type);
      return;
    }
    case 'tesouro': {
      markDone(idx, n);
      const rng = new RNG(randomSeed());
      const weapons = partyWeapons();
      const it = rng.chance(0.45) ? rollItem(rng, tier, 1, { slot: 'arma', weapon: rng.pick(weapons) }) : rollItem(rng, tier, 1, { races: partyRaces() });
      const seeds = rng.int(10, 22) * tier;
      G.bag.push(it);
      G.seeds += seeds;
      saveGame();
      sfx('coin');
      const L = s.leader;
      burst({ x: L.x + 0.4, y: 0.4, z: L.z + 0.2 }, ['#ffd06a', '#fff0b0', '#c8862a'], 16, { up: 3, grav: 4 });
      const ic = itemCanvas(it, 96);
      ic.style.cssText = 'width:96px;height:96px';
      const m = modal([
        h('h2', null, 'Tesouro!'),
        h('p', { class: 'note' }, 'Uma bolota oca, recheada de achados de algum bicho previdente.'),
        h('div', { class: 'row' }, ic, h('div', null, h('div', { class: 'display', style: `font-size:1.4rem;color:${RARITY_COLOR[it.rarity]}` }, itemName(it)), h('div', { class: 'pill' }, h('i', { class: 'seed' }), `+${seeds} sementes`))),
        h('p', { class: 'small muted' }, 'Guardado na Caixa de Fósforos.'),
        button('Continuar', () => {
          m.close();
          toRegion(idx);
        }, 'gold'),
      ], { closable: false });
      return;
    }
    case 'mercador': {
      markDone(idx, n);
      openShop({ tier, title: 'Caracol Errante', onClose: () => toRegion(idx) });
      return;
    }
    case 'fogueira': {
      const m = modal([
        h('h2', null, 'Fogueira'),
        h('p', { class: 'note' }, 'Brasas de graveto e um silêncio bom. O chefe está logo adiante.'),
        button(h('span', null, 'Descansar', h('small', null, 'Cura 50% de todos e levanta os caídos')), () => {
          healAll(0.5);
          sfx('heal');
          for (const a of s.party) {
            a.alpha = 1;
            rise({ x: a.x, y: 0.1, z: a.z }, '#a8ec7a', 8);
          }
          m.close();
          markDone(idx, n);
          setTimeout(() => toRegion(idx), 700);
        }, 'teal'),
        button(h('span', null, 'Vasculhar as cinzas', h('small', null, 'Encontra 2 provisões')), () => {
          const rng = new RNG(randomSeed());
          const pool = CONSUMABLES.filter((c) => c.price <= 18 + idx * 12);
          const got: string[] = [];
          for (let i = 0; i < 2; i++) {
            const c = rng.pick(pool);
            addCons(c.id, 1);
            got.push(c.id);
          }
          m.close();
          markDone(idx, n);
          sfx('coin');
          const r = modal([
            h('h2', null, 'Nas cinzas...'),
            h('div', { class: 'row' }, ...got.map((id) => {
              const c = consCanvas(id, 64);
              c.style.cssText = 'width:64px;height:64px';
              return h('div', { class: 'col center', style: 'gap:2px' }, c, h('span', { class: 'small cond' }, consName(id)));
            })),
            button('Continuar', () => {
              r.close();
              toRegion(idx);
            }, 'gold'),
          ], { closable: false });
        }),
      ], { closable: false });
      return;
    }
    case 'evento': {
      const rng = new RNG(randomSeed());
      const ev = rng.pick(EVENTS);
      openEvent(ev, idx, n, rng, s);
      return;
    }
    default:
      markDone(idx, n);
      backToMap(s, idx);
  }
}

function fight(idx: number, n: MapNode | null, enemies: { id: string; level: number }[], kind: 'combate' | 'elite' | 'chefe'): void {
  const R = REGIONS[idx];
  startBattle({
    sceneId: R.id as SceneId,
    enemies,
    kind,
    tier: idx + 1,
    onEnd: (r) => {
      if (r.result === 'win') {
        if (n) markDone(idx, n);
        if (kind === 'chefe') regionCleared(idx);
        else toRegion(idx);
      } else if (r.result === 'flee') {
        toRegion(idx);
      } else defeat(idx);
    },
  });
}

function regionCleared(idx: number): void {
  const R = REGIONS[idx];
  const prog = G.regions[R.id];
  prog.cleared = true;
  prog.clears++;
  const first = prog.clears === 1;
  G.unlocked = Math.max(G.unlocked, Math.min(REGIONS.length - 1, idx + 1));
  resetRegion(R.id);
  healAll(1);
  saveGame();
  const last = idx === REGIONS.length - 1;
  if (last && first) {
    toHub(false, {
      title: 'A Névoa Amarga se dissipa',
      text: 'Com a Lagartixa vencida, o Galpão volta a ser só poeira e pregos. O jardim respira. Os Errantes viraram lenda na Vila do Toco — mas o jardim é grande, e sempre há despojos mais raros esperando nas trilhas.',
    });
  } else {
    toHub(false, {
      title: 'Região libertada!',
      text: first && idx + 1 < REGIONS.length
        ? `${R.name} está livre. Uma nova trilha se abriu: ${REGIONS[idx + 1].name}.`
        : `${R.name} está livre de novo. Os despojos desta vez foram melhores.`,
    });
  }
}

function defeat(idx: number): void {
  const R = REGIONS[idx];
  G.seeds = Math.floor(G.seeds / 2);
  healAll(0.3);
  resetRegion(R.id);
  saveGame();
  toHub(false, {
    title: 'Derrota',
    text: 'Formigas operárias carregaram o grupo de volta à vila. Metade das sementes se perdeu no caminho, e a trilha terá de ser refeita.',
  });
}

// ------------------------------------------------------------------ eventos
const EVENT_ART: Record<GameEvent['art'], PropKind | string> = {
  gota: 'gota', teia: 'teia', cogumelo: 'cogumeloLuz', altar: 'flor', formiga: 'formiga_saqueadora', besouro: 'besouro_lenhador',
};

function eventArt(ev: GameEvent, idx: number): HTMLCanvasElement {
  const key = EVENT_ART[ev.art];
  const pal = SCENES[REGIONS[idx].id as SceneId].pal;
  return liveCanvas(260, 170, (ctx, W, H, t) => {
    if (key in PROP_SIZE) {
      const k = key as PropKind;
      const [pw, ph] = PROP_SIZE[k];
      const sc = Math.min((H * 0.85) / (ph * 100), (W * 0.8) / (pw * 100)) * (k === 'gota' ? 0.5 : 1);
      ctx.save();
      ctx.translate(W / 2, H * 0.95);
      ctx.scale(sc, sc);
      drawProp(ctx, k, 3, pal, t);
      ctx.restore();
    } else {
      const def = enemyDef(key);
      drawPortrait(ctx, def.look, def.look.kind === 'bug' && def.look.weapon ? { arma: def.look.weapon } : {}, W, H, t, 'idle', 4, -1);
    }
  });
}

function openEvent(ev: GameEvent, idx: number, n: MapNode, rng: RNG, s: RegionScene): void {
  const tier = idx + 1;
  let battle = false;
  const api: EventAPI = {
    tier,
    chance: (p) => rng.chance(p),
    healParty: (pct) => healAll(pct),
    hurtParty: (pct) => {
      for (const hero of G.party) if (hero.hp > 0) hero.hp = Math.max(1, hero.hp - Math.round(heroStats(hero).hp * pct));
    },
    seeds: (v) => {
      if (v < 0 && G.seeds < -v) return false;
      G.seeds += v;
      return true;
    },
    giveItem: (boost) => {
      const it = rollItem(rng, tier, boost, { races: partyRaces() });
      G.bag.push(it);
      return itemName(it);
    },
    giveConsumable: (id, k) => {
      addCons(id, k);
      return consName(id);
    },
    giveXp: (v) => {
      for (const hero of G.party) gainXp(hero, v);
    },
    fight: () => {
      battle = true;
    },
  };
  const art = eventArt(ev, idx);
  art.style.cssText = 'width:100%;max-width:300px;height:170px;align-self:center';
  const choices = h('div', { class: 'col' });
  for (const c of ev.choices) {
    choices.append(button(c.label, () => {
      const text = c.run(api);
      m.close();
      saveGame();
      sfx('page');
      const L = s.leader;
      if (!battle) groundRing({ x: L.x, y: 0, z: L.z }, '#b78ae8', 0.8);
      const r = modal([
        h('h2', null, ev.title),
        h('p', { class: 'note' }, text),
        button(battle ? 'Lutar!' : 'Continuar', () => {
          r.close();
          if (battle) {
            fight(idx, n, encounter(idx, { ...n, type: 'combate' }, randomSeed()), 'combate');
          } else {
            markDone(idx, n);
            toRegion(idx);
          }
        }, battle ? 'red' : 'gold'),
      ], { closable: false });
    }));
  }
  const m = modal([h('div', { class: 'label' }, 'Mistério'), h('h2', null, ev.title), art, h('p', { class: 'note' }, ev.text), choices], { closable: false });
}

export { cur as currentRegionScene };

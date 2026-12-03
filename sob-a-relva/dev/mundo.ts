import { ENEMY_LIST } from '../src/data/world.ts';
import { RACES, CLASSES } from '../src/data/races.ts';
import { gearLooks, heroLook, makeHero } from '../src/game/heroes.ts';
import { drawActor, makeActor } from '../src/render/actors.ts';
import type { Actor } from '../src/render/actors.ts';
import type { SceneId } from '../src/render/world3d.ts';
import { cam, renderWorld, World } from '../src/render/world3d.ts';

const params = new URLSearchParams(location.search);
const scene = (params.get('s') ?? 'carvalho') as SceneId;
const c = document.getElementById('c') as HTMLCanvasElement;
const ctx = c.getContext('2d')!;
const world = new World(scene, 7, { x0: -9, x1: 9, z0: 2, z1: 24, clear: [{ x: 0, z: 6, r: 3.6 }] });
world.applyLight();
const actors: Actor[] = [];
const races = ['formiga', 'borboleta', 'besouro', 'louva'];
races.forEach((r, i) => {
  const h = makeHero('x', r, i % 4, 0, CLASSES[i].id);
  actors.push(makeActor('h' + i, heroLook(h), gearLooks(h), 1, -2.6 + (i % 2) * 0.9, 4.8 + i * 0.9, 1, i));
});
const foes = [ENEMY_LIST[0], ENEMY_LIST[3], ENEMY_LIST[5]];
foes.forEach((e, i) => {
  actors.push(makeActor('e' + i, e.look, e.look.kind === 'bug' && e.look.weapon ? { arma: e.look.weapon } : {}, e.size, 2.2 + (i % 2) * 0.9, 5.2 + i * 1.1, -1, 10 + i));
});
function resize() {
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  c.width = innerWidth * dpr; c.height = innerHeight * dpr;
  cam.W = c.width; cam.H = c.height;
  const portrait = c.width / c.height < 0.9;
  cam.F = portrait ? c.width * 1.7 : c.height * 1.25;
}
resize();
addEventListener('resize', resize);
const t0 = performance.now();
function frame() {
  const t = (performance.now() - t0) / 1000 + 2;
  cam.x = Math.sin(t * 0.2) * 0.4; cam.y = 1.05; cam.z = 0; cam.pitch = 0.1; cam.yaw = Math.sin(t * 0.15) * 0.05;
  if (params.get('pose')) actors.forEach((a) => (a.pose = params.get('pose') as Actor['pose']));
  renderWorld(ctx, world, t, actors.map((a) => ({ x: a.x, y: 0, z: a.z, draw: (cx, p) => drawActor(cx, a, p, t) })), { frame: Math.floor(t * 12) });
  requestAnimationFrame(frame);
}
frame();

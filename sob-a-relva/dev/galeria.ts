import { RACES, CLASSES } from '../src/data/races.ts';
import { ENEMY_LIST } from '../src/data/world.ts';
import { heroLook, gearLooks, makeHero } from '../src/game/heroes.ts';
import { drawLook, lookBox } from '../src/render/creatures.ts';
import type { Pose } from '../src/render/bug.ts';

const c = document.getElementById('c') as HTMLCanvasElement;
const params = new URLSearchParams(location.search);
const mode = params.get('m') ?? 'herois';
const pose = (params.get('pose') ?? 'idle') as Pose;
const W = 1600, H = mode === 'herois' ? 1400 : mode === 'zoom' ? 1150 : 1300;
c.width = W; c.height = H;
const ctx = c.getContext('2d')!;
{ const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, '#2a3a44'); g.addColorStop(1, '#141a22'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H); }
ctx.font = '14px sans-serif'; ctx.fillStyle = '#d8d0c0';
if (mode === 'zoom') {
  const rs = (params.get('r') ?? 'formiga,besouro,mariposa').split(',');
  rs.forEach((rid, ri) => {
    CLASSES.slice(0, 3).forEach((cl, k) => {
      const h = makeHero('x', rid, k, 0, cl.id);
      const x = 230 + k * 520, y = 330 + ri * 370;
      ctx.save(); ctx.translate(x, y); ctx.scale(3, 3);
      drawLook(ctx, heroLook(h), gearLooks(h), { t: 1, pose, seed: ri * 10 + k });
      ctx.restore();
    });
  });
} else if (mode === 'herois') {
  RACES.forEach((r, ri) => {
    r.variants.forEach((v, vi) => {
      const cl = CLASSES[(ri + vi) % CLASSES.length];
      const h = makeHero('x', r.id, vi, 0, cl.id);
      const x = 110 + vi * 160 + (ri % 2) * 800, y = 230 + Math.floor(ri / 2) * 270;
      ctx.save(); ctx.translate(x, y); ctx.scale(1.25, 1.25);
      drawLook(ctx, heroLook(h), gearLooks(h), { t: 1, pose, seed: ri * 10 + vi });
      ctx.restore();
      ctx.fillText(`${v.name}`.slice(0, 22), x - 60, y + 24);
    });
  });
} else {
  ENEMY_LIST.forEach((e, i) => {
    const col = i % 6, row = Math.floor(i / 6);
    const x = 140 + col * 260, y = 200 + row * 250;
    const box = lookBox(e.look);
    const s = Math.min(1.3, 200 / box.w, 170 / box.h);
    ctx.save(); ctx.translate(x - box.cx * s, y); ctx.scale(-s, s);
    drawLook(ctx, e.look, e.look.kind === 'bug' && e.look.weapon ? { arma: e.look.weapon } : {}, { t: 1, pose, seed: i });
    ctx.restore();
    ctx.fillText(e.name, x - 80, y + 24);
  });
}

// Base das cenas de exploração: mundo 3D, atores que andam e câmera que segue suavemente.
import type { Scene } from '../app.ts';
import { isPortrait } from '../app.ts';
import type { Hero } from '../data/types.ts';
import { hashStr } from '../core/rng.ts';
import { gearLooks, heroLook } from '../game/heroes.ts';
import type { Actor } from '../render/actors.ts';
import { drawActor, makeActor } from '../render/actors.ts';
import type { Billboard } from '../render/world3d.ts';
import { cam, World } from '../render/world3d.ts';

interface Walk { tx: number; tz: number; speed: number; res: () => void }

export interface CamPose { x: number; y: number; z: number; yaw: number; pitch: number }

export class Stage implements Scene {
  world: World;
  actors: Actor[] = [];
  vignette = 0.6;
  camT: CamPose = { x: 0, y: 1.3, z: 0, yaw: 0, pitch: 0.12 };
  /** F relativo: altura (paisagem) ou largura (retrato) */
  zoom = { land: 1.25, port: 1.8, cyLand: 0.5, cyPort: 0.46 };
  camLerp = 4;
  private walks = new Map<Actor, Walk>();

  constructor(world: World) {
    this.world = world;
    world.applyLight();
  }

  heroActor(h: Hero, x: number, z: number, facing: 1 | -1 = 1): Actor {
    const a = makeActor(h.id, heroLook(h), gearLooks(h), 1, x, z, facing, hashStr(h.id) % 97);
    if (h.hp <= 0) a.alpha = 0.55;
    this.actors.push(a);
    return a;
  }

  snapCamera(): void {
    Object.assign(cam, { x: this.camT.x, y: this.camT.y, z: this.camT.z, yaw: this.camT.yaw, pitch: this.camT.pitch });
  }

  resize(): void {
    const p = isPortrait();
    cam.F = p ? cam.W * this.zoom.port : cam.H * this.zoom.land;
    cam.cy = p ? this.zoom.cyPort : this.zoom.cyLand;
  }

  walkTo(a: Actor, x: number, z: number, speed = 1.8): Promise<void> {
    return new Promise((res) => {
      const old = this.walks.get(a);
      old?.res();
      this.walks.set(a, { tx: x, tz: z, speed, res });
    });
  }

  isWalking(a: Actor): boolean {
    return this.walks.has(a);
  }

  update(dt: number, t: number): void {
    const k = Math.min(1, dt * this.camLerp);
    cam.x += (this.camT.x - cam.x) * k;
    cam.y += (this.camT.y + Math.sin(t * 0.4) * 0.015 - cam.y) * k;
    cam.z += (this.camT.z - cam.z) * k;
    cam.yaw += (this.camT.yaw - cam.yaw) * k;
    cam.pitch += (this.camT.pitch - cam.pitch) * k;
    for (const [a, w] of this.walks) {
      const dx = w.tx - a.x, dz = w.tz - a.z;
      const d = Math.hypot(dx, dz);
      const step = w.speed * dt;
      if (d <= step || d < 0.01) {
        a.x = w.tx;
        a.z = w.tz;
        a.pose = 'idle';
        this.walks.delete(a);
        w.res();
        continue;
      }
      a.x += (dx / d) * step;
      a.z += (dz / d) * step;
      a.pose = 'walk';
      if (Math.abs(dx) > 0.02) a.facing = dx > 0 ? 1 : -1;
    }
    for (const a of this.actors) {
      if (a.flash > 0) a.flash = Math.max(0, a.flash - dt * 4);
    }
  }

  billboards(t: number): Billboard[] {
    return this.actors.filter((a) => !a.hidden).map((a) => ({ x: a.x, y: 0, z: a.z, draw: (ctx, p) => drawActor(ctx, a, p, t) }));
  }

  dispose(): void {
    for (const w of this.walks.values()) w.res();
    this.walks.clear();
  }
}

// Cena de batalha: turnos por linha do tempo, câmera que acompanha a ação, QTE de ataque
// (anel que se fecha) e de defesa (esquivar / aparar), efeitos chapados e recompensas.
import type { Scene } from '../app.ts';
import { app, go, isPortrait } from '../app.ts';
import { playMusic, sfx } from '../core/audio.ts';
import type { Sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { clock, ease, hitstop, tween, wait } from '../core/loop.ts';
import { randomSeed, RNG } from '../core/rng.ts';
import { CONS } from '../data/items.ts';
import { skill as getSkill } from '../data/skills.ts';
import type { SkillDef, StatusId } from '../data/types.ts';
import { ELEMENT_COLOR, STATUS } from '../data/types.ts';
import { enemyDef } from '../data/world.ts';
import { autoChoice, enemyChoice } from '../game/ai.ts';
import type { Ev, Fighter, Qte } from '../game/combat.ts';
import { Battle, fighterFromEnemy, fighterFromHero, isOffensive } from '../game/combat.ts';
import { consName, gainXp, itemName } from '../game/heroes.ts';
import type { Rewards } from '../game/loot.ts';
import { battleRewards } from '../game/loot.ts';
import { addCons, G, partyRaces, partyWeapons, saveGame, settings } from '../game/state.ts';
import type { Actor } from '../render/actors.ts';
import { actorHeight, actorWidth, drawActor, drawPortrait, makeActor } from '../render/actors.ts';
import {
  burst, floatText, groundRing, impact, impactFrame, projectile, puff, ribbon, rise, screenFlash, shake, slash, speedLines, stamp,
} from '../render/fx.ts';
import type { ProjKind } from '../render/fx.ts';
import type { Billboard, SceneId } from '../render/world3d.ts';
import { cam, makeCanvas, project, World } from '../render/world3d.ts';
import { bar, button, consCanvas, itemCanvas, modal, toast } from '../ui/kit.ts';

export interface BattleSetup {
  sceneId: SceneId;
  enemies: { id: string; level: number }[];
  kind: 'combate' | 'elite' | 'chefe';
  tier: number;
  onEnd: (r: { result: 'win' | 'lose' | 'flee'; rewards?: Rewards }) => void;
}

export function startBattle(setup: BattleSetup): void {
  const s = new BattleScene(setup);
  go(s);
  s.start();
}

type Mode = 'idle' | 'choose' | 'target' | 'qteAtk' | 'qteDef' | 'busy' | 'end';

interface Home { x: number; z: number }

class BattleScene implements Scene {
  world: World;
  b: Battle;
  setup: BattleSetup;
  actors = new Map<string, Actor>();
  homes = new Map<string, Home>();
  mode: Mode = 'idle';
  current: Fighter | null = null;
  auto = false;
  camT = { x: 0, y: 1.2, z: 0, yaw: 0, pitch: 0.12 };
  camBase = { x: 0, y: 1.2, z: 0, yaw: 0, pitch: 0.12, F: 1, cy: 0.44 };
  ui: HTMLElement;
  cards = new Map<string, HTMLElement>();
  thumbs = new Map<string, HTMLCanvasElement>();
  hover: string | null = null;
  pick: ((id: string | null) => void) | null = null;
  pickIds: string[] = [];
  qte: { start: number; dur: number; target: string; res: (q: Qte) => void; got: boolean; kind: 'atk' | 'def'; impact: number; result: Qte } | null = null;
  vignette = 0.5;
  keyFn: (e: KeyboardEvent) => void;
  ptrFn: (e: PointerEvent) => void;
  moveFn: (e: PointerEvent) => void;
  bossBar: HTMLElement | null = null;

  constructor(setup: BattleSetup) {
    this.setup = setup;
    const party = G.party.map((hero) => fighterFromHero(hero));
    const enemies = setup.enemies.map((e, i) => fighterFromEnemy(enemyDef(e.id), e.level, i));
    this.b = new Battle(party, enemies, randomSeed());
    this.world = new World(setup.sceneId, randomSeed() % 1000, { x0: -10, x1: 10, z0: 1.2, z1: 26, clear: [{ x: 0, z: 6, r: 4.4 }, { x: 0, z: 2, r: 2.5 }] });
    this.world.applyLight();
    this.ui = h('div', { class: 'battle-ui' });
    for (const f of this.b.fighters) {
      const a = makeActor(f.id, f.look, f.gear, f.size, 0, 6, f.side === 'party' ? 1 : -1, (f.id.length * 37 + f.name.length * 11) % 97);
      if (!f.alive) {
        a.pose = 'dead';
        a.alpha = 0.6;
      }
      this.actors.set(f.id, a);
    }
    this.layout();
    this.keyFn = (e) => this.onKey(e);
    this.ptrFn = (e) => this.onPointer(e);
    this.moveFn = (e) => this.onMove(e);
  }

  /** Chamado depois de a cena entrar (go() limpa a interface e os temporizadores). */
  start(): void {
    app.ui.append(this.ui);
    addEventListener('keydown', this.keyFn);
    app.canvas.addEventListener('pointerdown', this.ptrFn);
    app.canvas.addEventListener('pointermove', this.moveFn);
    clock.scale = settings.speed;
    playMusic(this.setup.kind === 'chefe' ? 'boss' : 'battle', this.setup.kind === 'chefe' ? -2 : 0);
    this.buildHud();
    void this.run();
  }

  dispose(): void {
    removeEventListener('keydown', this.keyFn);
    app.canvas.removeEventListener('pointerdown', this.ptrFn);
    app.canvas.removeEventListener('pointermove', this.moveFn);
    clock.scale = 1;
  }

  // ------------------------------------------------------------------ disposição e câmera
  resize(): void {
    this.layout();
  }

  layout(): void {
    const portrait = isPortrait();
    const party = this.b.fighters.filter((f) => f.side === 'party');
    const foes = this.b.fighters.filter((f) => f.side === 'enemy');
    const P: [number, number][] = portrait
      ? [[-0.55, 3.5], [-1.25, 4.1], [0.15, 4.25], [-0.6, 4.85]]
      : [[-1.45, 4.6], [-2.25, 5.3], [-1.2, 6.0], [-2.1, 6.7]];
    party.forEach((f, i) => this.setHome(f, P[i % 4][0], P[i % 4][1]));
    const big = foes.some((f) => f.boss);
    const E: [number, number][] = portrait
      ? (big ? [[0.6, 8.2], [-0.9, 7.2], [1.7, 7.4], [-0.2, 9.2]] : [[0.2, 6.6], [1.15, 7.3], [-0.6, 7.6], [0.6, 8.4], [1.6, 8.6]])
      : (big ? [[2.4, 6.9], [1.3, 5.0], [1.5, 8.1], [3.2, 5.4]] : [[1.4, 4.8], [2.25, 5.5], [1.35, 6.3], [2.4, 7.0], [1.8, 7.7]]);
    foes.forEach((f, i) => this.setHome(f, E[i % E.length][0], E[i % E.length][1]));
    if (portrait) {
      this.camBase = { x: 0.15, y: 1.55, z: 0.4, yaw: 0, pitch: 0.2, F: cam.W * 2.05, cy: 0.36 };
    } else {
      this.camBase = { x: 0, y: 1.3, z: 0.6, yaw: 0, pitch: 0.16, F: cam.H * 1.3, cy: 0.4 };
    }
    cam.F = this.camBase.F;
    cam.cy = this.camBase.cy;
    Object.assign(this.camT, { x: this.camBase.x, y: this.camBase.y, z: this.camBase.z, yaw: 0, pitch: this.camBase.pitch });
  }

  setHome(f: Fighter, x: number, z: number): void {
    this.homes.set(f.id, { x, z });
    const a = this.actors.get(f.id)!;
    a.x = x;
    a.z = z;
  }

  /** Câmera se aproxima de um ponto (golpes) e volta. */
  focus(x: number, z: number, amt = 0.35): void {
    const bx = this.camBase;
    void tween(this.camT, { x: bx.x + (x - bx.x) * amt, z: bx.z + (z - 4) * amt * 0.5 + 0.7 * amt, yaw: -(x - bx.x) * 0.02 }, 380, ease.outCubic);
  }
  unfocus(): void {
    const bx = this.camBase;
    void tween(this.camT, { x: bx.x, y: bx.y, z: bx.z, yaw: 0, pitch: bx.pitch }, 520, ease.inOutSine);
  }

  update(dt: number, t: number): void {
    const k = Math.min(1, dt * 7);
    cam.x += (this.camT.x + Math.sin(t * 0.35) * 0.06 - cam.x) * k;
    cam.y += (this.camT.y + Math.sin(t * 0.5) * 0.02 - cam.y) * k;
    cam.z += (this.camT.z - cam.z) * k;
    cam.yaw += (this.camT.yaw - cam.yaw) * k;
    cam.pitch += (this.camT.pitch - cam.pitch) * k;
    for (const a of this.actors.values()) {
      if (a.flash > 0) a.flash = Math.max(0, a.flash - dt * 4);
      if (a.smear > 0) a.smear = Math.max(0, a.smear - dt * 5);
    }
  }

  billboards(t: number): Billboard[] {
    const out: Billboard[] = [];
    for (const a of this.actors.values()) out.push({ x: a.x, y: 0, z: a.z, draw: (ctx, p) => drawActor(ctx, a, p, t) });
    return out;
  }

  // ------------------------------------------------------------------ desenho por cima (barras, anéis, QTE)
  overlay(ctx: CanvasRenderingContext2D, t: number): void {
    const dpr = app.dpr;
    // anel do ator atual
    if (this.current && this.current.alive && this.mode !== 'end') {
      const a = this.actors.get(this.current.id)!;
      const q = project(a.x, 0, a.z);
      if (q) {
        ctx.save();
        ctx.strokeStyle = this.current.side === 'party' ? '#ffd06a' : '#ff6a5a';
        ctx.lineWidth = 2.5 * dpr;
        ctx.globalAlpha = 0.7 + Math.sin(t * 6) * 0.2;
        const w = actorWidth(a) * q.k * 0.55;
        ctx.beginPath();
        ctx.ellipse(q.x, q.y, w, w * 0.22, 0, 0, Math.PI * 2);
        ctx.stroke();
        ctx.restore();
      }
    }
    // barras dos inimigos
    for (const f of this.b.fighters) {
      if (f.side !== 'enemy' || !f.alive || f.boss) continue;
      const a = this.actors.get(f.id)!;
      const q = project(a.x, actorHeight(a) * 1.08, a.z);
      if (!q) continue;
      const w = Math.max(60 * dpr, actorWidth(a) * q.k * 0.55);
      const x = q.x - w / 2, y = q.y - 8 * dpr;
      ctx.fillStyle = 'rgba(10,6,12,0.75)';
      ctx.fillRect(x - 2 * dpr, y - 2 * dpr, w + 4 * dpr, 9 * dpr);
      ctx.fillStyle = f.hp / f.base.hp < 0.3 ? '#e0483e' : '#c8443a';
      ctx.fillRect(x, y, w * (f.hp / f.base.hp), 5 * dpr);
      ctx.fillStyle = 'rgba(255,255,255,0.25)';
      ctx.fillRect(x, y, w * (f.hp / f.base.hp), 1.5 * dpr);
      if (f.elite) {
        ctx.font = `${Math.round(13 * dpr)}px 'Bebas Neue'`;
        ctx.fillStyle = '#ffd06a';
        ctx.textAlign = 'center';
        ctx.fillText('ELITE · ' + f.name.toUpperCase(), q.x, y - 5 * dpr);
      }
      // status
      let sx = x;
      for (const s of f.statuses) {
        const info = STATUS[s.id];
        ctx.fillStyle = info.color;
        ctx.fillRect(sx, y + 8 * dpr, 22 * dpr, 10 * dpr);
        ctx.fillStyle = '#120c14';
        ctx.font = `600 ${Math.round(9 * dpr)}px 'Barlow Condensed'`;
        ctx.textAlign = 'center';
        ctx.fillText(info.short, sx + 11 * dpr, y + 16 * dpr);
        sx += 24 * dpr;
      }
    }
    // seta de alvo
    if (this.mode === 'target') {
      for (const id of this.pickIds) {
        const a = this.actors.get(id)!;
        const q = project(a.x, actorHeight(a) * 1.25, a.z);
        if (!q) continue;
        const on = this.hover === id;
        const bob = Math.sin(t * 8) * 5 * dpr;
        const s = (on ? 16 : 11) * dpr;
        ctx.fillStyle = on ? '#ffd06a' : 'rgba(255,240,220,0.75)';
        ctx.beginPath();
        ctx.moveTo(q.x, q.y + bob);
        ctx.lineTo(q.x - s, q.y - s * 1.3 + bob);
        ctx.lineTo(q.x + s, q.y - s * 1.3 + bob);
        ctx.fill();
      }
    }
    // QTE
    if (this.qte) this.drawQte(ctx, t);
  }

  drawQte(ctx: CanvasRenderingContext2D, _t: number): void {
    const q = this.qte!;
    const a = this.actors.get(q.target);
    if (!a) return;
    const p = project(a.x, actorHeight(a) * 0.5, a.z);
    if (!p) return;
    const el = clock.t - q.start;
    const u = el / q.dur;
    const R1 = Math.max(34 * app.dpr, actorHeight(a) * p.k * 0.42);
    const R0 = R1 * 3.2;
    const r = R0 + (R1 - R0) * Math.min(1.15, u);
    ctx.save();
    // alvo fixo
    ctx.strokeStyle = q.kind === 'atk' ? '#ffd06a' : '#5ad8c8';
    ctx.lineWidth = 3 * app.dpr;
    ctx.globalAlpha = 0.9;
    diamond(ctx, p.x, p.y, R1);
    ctx.stroke();
    // zona perfeita
    ctx.globalAlpha = 0.25;
    ctx.fillStyle = q.kind === 'atk' ? '#ffd06a' : '#5ad8c8';
    diamond(ctx, p.x, p.y, R1 * 1.12);
    ctx.fill();
    // anel que fecha
    if (!q.got) {
      ctx.globalAlpha = Math.min(1, u * 3);
      ctx.strokeStyle = '#ffffff';
      ctx.lineWidth = 5 * app.dpr;
      diamond(ctx, p.x, p.y, Math.max(R1 * 0.6, r));
      ctx.stroke();
    }
    ctx.globalAlpha = 1;
    ctx.font = `${Math.round(18 * app.dpr)}px 'Bebas Neue'`;
    ctx.textAlign = 'center';
    ctx.fillStyle = '#ffffff';
    if (!q.got) ctx.fillText(q.kind === 'atk' ? 'TOQUE!' : '', p.x, p.y - R1 - 8 * app.dpr);
    ctx.restore();
  }

  // ------------------------------------------------------------------ interface
  buildHud(): void {
    clear(this.ui);
    const tl = h('div', { class: 'timeline' });
    const cards = h('div', { class: 'pcards' });
    for (const f of this.b.fighters) {
      if (f.side !== 'party') continue;
      const c = h('div', { class: 'pcard', onclick: () => this.cardClick(f.id) });
      this.cards.set(f.id, c);
      cards.append(c);
    }
    const corner = h('div', { class: 'corner r' },
      button('Auto', () => this.toggleAuto(), 'icon ghost' + (this.auto ? ' gold' : '')),
      button(settings.speed === 2 ? '2×' : '1×', () => this.toggleSpeed(), 'icon ghost'),
    );
    this.ui.append(tl, cards, corner);
    if (this.b.fighters.some((f) => f.boss)) {
      const boss = this.b.fighters.find((f) => f.boss)!;
      const def = enemyDef(boss.enemyId!);
      this.bossBar = h('div', { class: 'bossbar', style: 'position:absolute;left:50%;transform:translateX(-50%);top:calc(64px + var(--safe-t));width:min(560px,80vw);pointer-events:none;text-align:center' },
        h('div', { class: 'display', style: 'font-size:1.5rem;color:#ffd98a;text-shadow:0 2px 0 #000' }, boss.name.toUpperCase()),
        h('div', { class: 'cond small', style: 'color:#e8c8b8;letter-spacing:.2em;margin-top:-4px' }, (def.boss?.title ?? '').toUpperCase()),
        h('div', { class: 'bar hp', style: 'height:10px;margin-top:4px' }, h('i', { style: 'width:100%;background:linear-gradient(180deg,#ff7a5a,#a8201a)' })),
      );
      this.ui.append(this.bossBar);
    }
    this.refresh();
  }

  thumb(f: Fighter): HTMLCanvasElement {
    let c = this.thumbs.get(f.id);
    if (!c) {
      c = makeCanvas(96, 96);
      drawPortrait(c.getContext('2d')!, f.look, f.gear, 96, 96, 0.5, 'idle', 3, f.side === 'party' ? 1 : -1);
      this.thumbs.set(f.id, c);
    }
    return c;
  }

  refresh(): void {
    // linha do tempo
    const tl = this.ui.querySelector('.timeline');
    if (tl) {
      clear(tl);
      const order = this.current && this.current.alive ? [this.current, ...this.b.timeline(7)] : this.b.timeline(8);
      order.forEach((f, i) => {
        const cv = makeCanvas(96, 96);
        cv.getContext('2d')!.drawImage(this.thumb(f), 0, 0);
        tl.append(h('div', { class: 'tl ' + f.side + (i === 0 && this.current ? ' now' : '') }, cv));
      });
    }
    for (const f of this.b.fighters) {
      if (f.side !== 'party') continue;
      const c = this.cards.get(f.id)!;
      clear(c);
      const pct = f.hp / f.base.hp;
      const pips = h('div', { class: 'seiva' });
      for (let i = 0; i < f.seivaMax; i++) pips.append(h('i', { class: i < f.seiva ? 'on' : '' }));
      const sts = h('div', { class: 'sts' });
      for (const s of f.statuses) {
        const info = STATUS[s.id];
        sts.append(h('span', { style: `background:${info.color}`, title: info.name + ': ' + info.desc }, info.short + (s.turns < 9 ? s.turns : '')));
      }
      c.append(
        h('div', { class: 'top' }, h('span', { class: 'nm' }, f.name), h('span', { class: 'hpn' }, `${Math.ceil(f.hp)}/${f.base.hp}`)),
        bar(pct),
        pips,
        sts,
      );
      c.classList.toggle('now', this.current === f);
      c.classList.toggle('dead', !f.alive);
      c.classList.toggle('pick', this.mode === 'target' && this.pickIds.includes(f.id));
    }
    if (this.bossBar) {
      const boss = this.b.fighters.find((f) => f.boss)!;
      const i = this.bossBar.querySelector('.bar i') as HTMLElement;
      i.style.width = Math.max(0, boss.hp / boss.base.hp) * 100 + '%';
      this.bossBar.style.display = boss.alive ? '' : 'none';
    }
  }

  toggleAuto(): void {
    this.auto = !this.auto;
    toast(this.auto ? 'Modo automático ligado' : 'Modo automático desligado');
    this.buildHud();
    if (this.auto && this.mode === 'choose' && this.current) {
      const c = autoChoice(this.b, this.current);
      this.resolveChoice?.({ skill: c.skill, targets: c.targets });
    }
  }

  toggleSpeed(): void {
    settings.speed = settings.speed === 2 ? 1 : 2;
    clock.scale = settings.speed;
    this.buildHud();
  }

  // ------------------------------------------------------------------ entrada
  toCanvas(e: { clientX: number; clientY: number }): [number, number] {
    return [e.clientX * app.dpr, e.clientY * app.dpr];
  }

  actorAt(x: number, y: number, ids: string[]): string | null {
    let best: string | null = null;
    let bestZ = Infinity;
    for (const id of ids) {
      const a = this.actors.get(id)!;
      const q = project(a.x, 0, a.z);
      if (!q) continue;
      const w = actorWidth(a) * q.k * 0.6, hgt = actorHeight(a) * q.k * 1.1;
      if (x > q.x - w && x < q.x + w && y > q.y - hgt && y < q.y + 10 * app.dpr && q.z < bestZ) {
        best = id;
        bestZ = q.z;
      }
    }
    return best;
  }

  onMove(e: PointerEvent): void {
    if (this.mode !== 'target') return;
    const [x, y] = this.toCanvas(e);
    const id = this.actorAt(x, y, this.pickIds);
    if (id) this.setHover(id);
  }

  setHover(id: string | null): void {
    this.hover = id;
    for (const [aid, a] of this.actors) a.outline = this.mode === 'target' && aid === id ? '#ffd06a' : null;
  }

  onPointer(e: PointerEvent): void {
    if (this.qte) {
      this.qteInput(this.qte.kind === 'def' ? 'dodge' : 'tap');
      return;
    }
    if (this.mode === 'target') {
      const [x, y] = this.toCanvas(e);
      const id = this.actorAt(x, y, this.pickIds);
      if (id) {
        sfx('ui');
        this.pick?.(id);
      }
    }
  }

  cardClick(id: string): void {
    if (this.mode === 'target' && this.pickIds.includes(id)) {
      sfx('ui');
      this.pick?.(id);
    }
  }

  onKey(e: KeyboardEvent): void {
    if (this.qte) {
      if (e.code === 'Space' || e.code === 'Enter' || e.code === 'KeyZ') this.qteInput(this.qte.kind === 'def' ? 'dodge' : 'tap');
      else if (e.code === 'KeyX' || e.code === 'KeyC') this.qteInput(this.qte.kind === 'def' ? 'parry' : 'tap');
      e.preventDefault();
      return;
    }
    if (this.mode === 'target') {
      const i = Math.max(0, this.pickIds.indexOf(this.hover ?? ''));
      if (e.code === 'ArrowRight' || e.code === 'ArrowDown') this.setHover(this.pickIds[(i + 1) % this.pickIds.length]);
      else if (e.code === 'ArrowLeft' || e.code === 'ArrowUp') this.setHover(this.pickIds[(i - 1 + this.pickIds.length) % this.pickIds.length]);
      else if (e.code === 'Enter' || e.code === 'Space') this.pick?.(this.hover ?? this.pickIds[0]);
      else if (e.code === 'Escape' || e.code === 'Backspace') this.pick?.(null);
    }
  }

  // ------------------------------------------------------------------ QTE
  /** Anel que fecha sobre o alvo: toque na hora certa. */
  qteAttack(targetId: string): Promise<Qte> {
    if (settings.qte === 'auto') return Promise.resolve('good');
    const dur = settings.qte === 'facil' ? 950 : 720;
    return new Promise((res) => {
      this.qte = { start: clock.t, dur, target: targetId, res, got: false, kind: 'atk', impact: dur, result: 'none' };
      const check = async () => {
        await wait(dur + (settings.qte === 'facil' ? 300 : 210));
        if (this.qte && !this.qte.got) this.endQte('none');
      };
      void check();
    });
  }

  /** Janela de defesa: esquivar (larga) ou aparar (estreita, contra-ataca). */
  qteDefend(targetId: string, impactMs: number): Promise<Qte> {
    if (settings.qte === 'auto') return wait(impactMs).then(() => 'none' as Qte);
    return new Promise((res) => {
      this.qte = { start: clock.t, dur: impactMs, target: targetId, res, got: false, kind: 'def', impact: impactMs, result: 'none' };
      const btns = h('div', { class: 'qte-btns' },
        h('button', { class: 'qte-btn dodge', onpointerdown: (e: Event) => { e.stopPropagation(); this.qteInput('dodge'); } }, h('span', null, 'Esquivar', h('kbd', null, 'espaço'))),
        h('button', { class: 'qte-btn parry', onpointerdown: (e: Event) => { e.stopPropagation(); this.qteInput('parry'); } }, h('span', null, 'Aparar', h('kbd', null, 'X'))),
      );
      btns.dataset.qte = '1';
      this.ui.append(btns);
      void wait(impactMs).then(() => {
        if (this.qte && this.qte.kind === 'def') {
          const r = this.qte.result;
          this.endQte(r);
        }
      });
    });
  }

  qteInput(kind: 'tap' | 'dodge' | 'parry'): void {
    const q = this.qte;
    if (!q || q.got) return;
    const el = clock.t - q.start;
    const k = settings.qte === 'facil' ? 1.7 : 1;
    if (q.kind === 'atk') {
      const d = Math.abs(el - q.dur);
      q.got = true;
      const r: Qte = d < 75 * k ? 'perfect' : d < 180 * k ? 'good' : 'none';
      sfx(r === 'perfect' ? 'perfect' : r === 'good' ? 'qte' : 'miss');
      this.endQte(r);
    } else {
      const d = el - q.impact;
      q.got = true;
      if (kind === 'parry' && d >= -80 * k && d <= 40 * k) q.result = 'parry';
      else if (d >= -190 * k && d <= 40 * k) q.result = 'dodge';
      else q.result = 'none';
      if (q.result !== 'none') sfx('qte');
    }
  }

  endQte(r: Qte): void {
    const q = this.qte;
    if (!q) return;
    this.qte = null;
    this.ui.querySelectorAll('[data-qte]').forEach((n) => n.remove());
    if (q.kind === 'atk' && r !== 'none') {
      const a = this.actors.get(q.target)!;
      floatText({ x: a.x, y: actorHeight(a) * 1.3, z: a.z }, r === 'perfect' ? 'PERFEITO!' : 'BOM!', r === 'perfect' ? '#ffd06a' : '#bfe8ff', { size: 0.8 });
      if (r === 'perfect') speedLines(0.6);
    }
    q.res(r);
  }

  // ------------------------------------------------------------------ fluxo
  resolveChoice: ((c: { skill?: string; targets: string[]; item?: string; flee?: boolean }) => void) | null = null;

  async run(): Promise<void> {
    await this.intro();
    while (this.b.outcome() === 'ongoing') {
      const actor = this.b.nextActor();
      this.current = actor;
      this.refresh();
      const st = this.b.startTurn(actor);
      if (st.events.length) await this.play(st.events, null);
      this.refresh();
      if (this.b.outcome() !== 'ongoing') break;
      if (st.skip || !actor.alive) {
        await wait(250);
        continue;
      }
      if (actor.side === 'party') {
        let c: { skill?: string; targets: string[]; item?: string; flee?: boolean };
        if (this.auto) {
          await wait(220);
          c = autoChoice(this.b, actor);
        } else c = await this.choose(actor);
        if (c.flee) {
          if (await this.tryFlee()) return;
          continue;
        }
        if (c.item) await this.doItem(actor, c.item, c.targets[0]);
        else await this.doSkill(actor, getSkill(c.skill!), c.targets);
      } else {
        await wait(280);
        const c = enemyChoice(this.b, actor);
        await this.doSkill(actor, getSkill(c.skill), c.targets);
      }
      this.refresh();
      await wait(120);
    }
    this.current = null;
    this.refresh();
    await this.finish(this.b.outcome() === 'win');
  }

  async intro(): Promise<void> {
    this.mode = 'busy';
    const boss = this.b.fighters.find((f) => f.boss);
    // câmera entra varrendo de longe
    const bx = this.camBase;
    cam.x = bx.x - 2.5;
    cam.z = bx.z - 2.5;
    cam.y = bx.y + 1.2;
    cam.yaw = 0.25;
    this.camT.x = bx.x;
    this.camT.z = bx.z;
    this.camT.y = bx.y;
    this.camT.yaw = 0;
    sfx('whoosh');
    await wait(500);
    if (boss) {
      const a = this.actors.get(boss.id)!;
      this.focus(a.x, a.z, 0.55);
      await wait(350);
      sfx('roar');
      shake(18, 0.5);
      speedLines(1.2);
      a.pose = 'victory';
      const def = enemyDef(boss.enemyId!);
      stamp(boss.name.toUpperCase(), '#ffd06a', def.boss?.title ?? '', 1.8);
      await wait(1600);
      a.pose = 'idle';
      this.unfocus();
      await wait(300);
    } else if (this.setup.kind === 'elite') {
      stamp('ELITE', '#ff8a6a', 'Um inimigo perigoso', 1.1);
      await wait(900);
    }
  }

  choose(actor: Fighter): Promise<{ skill?: string; targets: string[]; item?: string; flee?: boolean }> {
    return new Promise((res) => {
      this.resolveChoice = (c) => {
        this.resolveChoice = null;
        this.closeMenu();
        res(c);
      };
      this.mode = 'choose';
      this.actors.get(actor.id)!.pose = 'idle';
      this.openMenu(actor);
    });
  }

  menuEl: HTMLElement | null = null;
  closeMenu(): void {
    this.menuEl?.remove();
    this.menuEl = null;
    this.ui.querySelector('.hint')?.remove();
  }

  openMenu(actor: Fighter, sub: 'main' | 'skills' | 'items' = 'main'): void {
    this.closeMenu();
    const box = h('div', { class: 'actions' });
    this.menuEl = box;
    const basic = getSkill(actor.basic);
    const pickSkill = async (s: SkillDef) => {
      const ids = await this.chooseTargets(actor, s);
      if (ids === null) return this.openMenu(actor, sub);
      this.resolveChoice?.({ skill: s.id, targets: ids });
    };
    if (sub === 'main') {
      box.append(
        h('div', { class: 'display', style: 'font-size:1.4rem;color:#ffd98a;text-shadow:0 2px 0 #000' }, actor.name.toUpperCase()),
        button(h('span', null, 'Atacar', h('small', null, basic.name)), () => void pickSkill(basic), 'gold'),
        button(h('span', null, 'Habilidades', h('small', null, `${actor.seiva} de Seiva`)), () => this.openMenu(actor, 'skills')),
        button(h('span', null, 'Itens', h('small', null, `${Object.values(G.cons).reduce((a, b) => a + b, 0)} na bolsa`)), () => this.openMenu(actor, 'items')),
        h('div', { class: 'row' },
          button('Encolher', () => this.resolveChoice?.({ skill: 'defender', targets: [actor.id] }), 'ghost grow'),
          button('Fugir', () => this.resolveChoice?.({ flee: true, targets: [] }), 'ghost grow'),
        ),
      );
    } else if (sub === 'skills') {
      const list = h('div', { class: 'col scroll skill-list' });
      for (const id of actor.skills) {
        const s = getSkill(id);
        const can = this.b.canUse(actor, s);
        const cost = h('span', { class: 'cost' });
        for (let i = 0; i < s.cost; i++) cost.append(h('i'));
        const btn = button(h('span', null, s.name, h('small', null, s.desc)), () => {
          if (!can) {
            toast('Seiva insuficiente', '#ff8a6a');
            return;
          }
          void pickSkill(s);
        }, (can ? '' : 'cant off') + (s.element ? '' : ''));
        btn.append(cost);
        list.append(btn);
      }
      box.append(list, button('Voltar', () => this.openMenu(actor), 'ghost'));
    } else {
      const list = h('div', { class: 'col scroll skill-list' });
      const ids = Object.keys(G.cons).filter((k) => G.cons[k] > 0);
      if (!ids.length) list.append(h('div', { class: 'skill-desc' }, 'A bolsa está vazia.'));
      for (const id of ids) {
        const c = CONS[id];
        const ic = consCanvas(id, 40);
        ic.style.cssText = 'width:34px;height:34px;flex:none';
        list.append(button(h('span', { class: 'row' }, ic, h('span', null, `${c.name} ×${G.cons[id]}`, h('small', null, c.desc))), async () => {
          let target: string | undefined;
          if (c.target === 'ally' || c.target === 'anyAlly') {
            const cands = this.b.fighters.filter((f) => f.side === 'party' && (c.target === 'anyAlly' ? (c.revive ? !f.alive : true) : f.alive));
            const r = await this.pickFrom(cands.map((f) => f.id), 'Escolha um aliado');
            if (r === null) return this.openMenu(actor, 'items');
            target = r;
          }
          this.resolveChoice?.({ item: id, targets: target ? [target] : [] });
        }));
      }
      box.append(list, button('Voltar', () => this.openMenu(actor), 'ghost'));
    }
    this.ui.append(box);
  }

  async chooseTargets(actor: Fighter, s: SkillDef): Promise<string[] | null> {
    const cands = this.b.candidates(actor, s);
    if (s.target === 'enemy' || s.target === 'ally' || s.target === 'anyAlly') {
      const ids = (s.target === 'anyAlly' && s.revive ? cands.filter((f) => !f.alive).concat(cands.filter((f) => f.alive)) : cands).map((f) => f.id);
      if (!ids.length) return [];
      if (ids.length === 1 && s.target === 'enemy') return ids;
      const r = await this.pickFrom(ids, s.target === 'enemy' ? 'Toque num inimigo' : 'Escolha um aliado');
      return r === null ? null : [r];
    }
    return [];
  }

  pickFrom(ids: string[], hint: string): Promise<string | null> {
    this.closeMenu();
    return new Promise((res) => {
      this.mode = 'target';
      this.pickIds = ids;
      this.setHover(ids[0]);
      const hb = h('div', { class: 'hint' }, hint);
      const back = h('div', { class: 'actions' }, button('Voltar', () => this.pick?.(null), 'ghost'));
      this.ui.append(hb, back);
      this.refresh();
      this.pick = (id) => {
        this.pick = null;
        this.mode = 'choose';
        this.pickIds = [];
        this.setHover(null);
        hb.remove();
        back.remove();
        this.refresh();
        res(id);
      };
    });
  }

  async tryFlee(): Promise<boolean> {
    this.mode = 'busy';
    const ch = this.b.fleeChance();
    if (ch <= 0) {
      toast('Não dá para fugir de um chefe!', '#ff8a6a');
      await wait(400);
      return false;
    }
    if (this.b.rng.chance(ch)) {
      sfx('whoosh');
      for (const f of this.b.alive('party')) {
        const a = this.actors.get(f.id)!;
        a.pose = 'walk';
        a.facing = -1;
        void tween(a, { x: a.x - 6 }, 700, ease.inCubic);
      }
      await wait(750);
      this.syncHeroes();
      this.mode = 'end';
      this.setup.onEnd({ result: 'flee' });
      return true;
    }
    toast('A fuga falhou!', '#ff8a6a');
    sfx('miss');
    await wait(500);
    return false;
  }

  // ------------------------------------------------------------------ execução de habilidades
  async doItem(actor: Fighter, id: string, target?: string): Promise<void> {
    this.mode = 'busy';
    const c = CONS[id];
    addCons(id, -1);
    const a = this.actors.get(actor.id)!;
    a.pose = 'cast';
    sfx('page');
    floatText({ x: a.x, y: actorHeight(a) * 1.3, z: a.z }, c.name.toUpperCase(), '#ffe8b0', { small: true });
    await wait(350);
    if (c.damage) {
      for (const e of this.b.alive('enemy')) {
        const ea = this.actors.get(e.id)!;
        void projectile({ x: a.x, y: 0.5, z: a.z }, { x: ea.x, y: 0.4, z: ea.z }, 'ball', '#ff9a3c', 0.45, 1);
      }
      await wait(450);
      sfx('fire');
      shake(10);
      for (const e of this.b.alive('enemy')) {
        const ea = this.actors.get(e.id)!;
        impact({ x: ea.x, y: 0.4, z: ea.z }, '#ff9a3c', 1.3);
        burst({ x: ea.x, y: 0.4, z: ea.z }, ['#ff9a3c', '#ffd06a', '#3a1a10'], 10);
      }
    } else {
      const t = this.actors.get(target ?? actor.id)!;
      rise({ x: t.x, y: 0.2, z: t.z }, '#a8ec7a', 12);
      groundRing({ x: t.x, y: 0, z: t.z }, '#a8ec7a');
      sfx('heal');
    }
    const evs = this.b.useItem(actor, id, target);
    await this.play(evs, actor.id);
    a.pose = 'idle';
  }

  async doSkill(actor: Fighter, s: SkillDef, chosen: string[]): Promise<void> {
    this.mode = 'busy';
    const a = this.actors.get(actor.id)!;
    const home = this.homes.get(actor.id)!;
    const color = s.color ?? (s.element ? ELEMENT_COLOR[s.element] : actor.side === 'party' ? '#ffe8b0' : '#ff8a6a');
    const hits = s.hits ?? 1;
    const party = actor.side === 'party';
    if (!s.basic && s.id !== 'defender') {
      floatText({ x: a.x, y: actorHeight(a) * 1.35, z: a.z }, s.name.toUpperCase(), party ? '#ffe8b0' : '#ffb0a0', { small: true, dur: 1.2 });
      await wait(160);
    }
    if (s.id === 'defender') {
      a.pose = 'defend';
      sfx('shield');
      groundRing({ x: a.x, y: 0, z: a.z }, '#c9b48a', 0.8);
      const evs = this.b.applyHit(actor, s, [actor.id], 'none');
      evs.push(...this.b.finishAction(actor, s));
      await this.play(evs, actor.id);
      await wait(250);
      return;
    }
    const offensive = isOffensive(s);
    // alvos de cada golpe
    const allTargets = this.b.hitTargets(actor, s, chosen);
    const firstT = allTargets[0] ? this.actors.get(allTargets[0]) : undefined;
    let qte: Qte = 'none';
    const vfxKind = s.vfx;

    if (s.anim === 'melee' && firstT && offensive) {
      // investida: corre até o alvo
      const tx = firstT.x - a.facing * (actorWidth(firstT) * 0.5 + actorWidth(a) * 0.35 + 0.15);
      const tz = firstT.z - 0.05;
      this.focus((a.x + firstT.x) / 2, (a.z + firstT.z) / 2, 0.45);
      a.pose = 'walk';
      sfx('whoosh', { pitch: 0.9 });
      const defP = !party && settings.qte !== 'auto' ? this.qteDefend(firstT.id, 640) : null;
      await tween(a, { x: tx, z: tz }, 330, ease.inOutSine);
      a.pose = 'windup';
      if (party && s.qte) qte = await this.qteAttack(firstT.id);
      else if (defP) qte = await defP;
      else await wait(260);
      for (let i = 0; i < hits; i++) {
        const tid = hits > 1 && s.target === 'randomEnemies' ? this.b.hitTargets(actor, s, chosen)[0] : allTargets[0];
        if (!tid) break;
        a.pose = 'attack';
        a.smear = 1;
        void tween(a, { sqx: 1.12, sqy: 0.92 }, 60).then(() => tween(a, { sqx: 1, sqy: 1 }, 160, ease.outBack));
        this.fxHit(vfxKind, a, this.actors.get(tid)!, color, qte);
        if (qte === 'dodge') await this.dodgeAnim(tid);
        else if (qte === 'parry') await this.parryAnim(tid, a);
        const evs = this.b.applyHit(actor, s, [tid], qte);
        await this.play(evs, actor.id, qte);
        if (i < hits - 1) {
          a.pose = 'windup';
          await wait(170);
        }
      }
      await wait(220);
      a.pose = 'walk';
      await tween(a, { x: home.x, z: home.z }, 360, ease.inOutSine);
      a.pose = 'idle';
      this.unfocus();
    } else if (offensive) {
      // à distância / magia
      const isCast = s.anim === 'cast';
      a.pose = isCast ? 'cast' : 'aim';
      const tgt = allTargets.map((id) => this.actors.get(id)!).filter(Boolean);
      if (tgt[0]) this.focus((a.x + tgt[0].x) / 2, (a.z + tgt[0].z) / 2, 0.25);
      sfx(isCast ? 'magic' : 'whoosh');
      const defP = !party && tgt[0] && settings.qte !== 'auto' ? this.qteDefend(tgt[0].id, isCast ? 820 : 700) : null;
      if (party && s.qte && tgt[0]) qte = await this.qteAttack(tgt[0].id);
      else await wait(isCast ? 360 : 240);
      for (let i = 0; i < hits; i++) {
        const ids = s.target === 'randomEnemies' ? this.b.hitTargets(actor, s, chosen) : allTargets;
        if (!ids.length) break;
        a.pose = isCast ? 'cast' : 'attack';
        const travels = ids.map((id) => {
          const t = this.actors.get(id)!;
          return this.travel(vfxKind, a, t, color, isCast);
        });
        await Promise.all(travels);
        if (defP && i === 0) qte = await defP;
        for (const id of ids) {
          const t = this.actors.get(id)!;
          this.fxHit(vfxKind, a, t, color, qte);
          if (qte === 'dodge') void this.dodgeAnim(id);
          else if (qte === 'parry') void this.parryAnim(id, a);
        }
        const evs = this.b.applyHit(actor, s, ids, qte);
        await this.play(evs, actor.id, qte);
        if (i < hits - 1) await wait(90);
      }
      await wait(260);
      a.pose = 'idle';
      this.unfocus();
    } else {
      // apoio: cura, bênçãos
      a.pose = s.anim === 'buff' ? 'victory' : 'cast';
      sfx(s.heal || s.healPct || s.revive ? 'heal' : vfxKind === 'shield' ? 'shield' : vfxKind === 'sonic' ? 'chirp' : 'magic');
      await wait(300);
      const ids = allTargets.length ? allTargets : [actor.id];
      for (const id of ids) {
        const t = this.actors.get(id)!;
        if (t !== a && (s.heal || s.revive)) void ribbon({ x: a.x, y: actorHeight(a) * 0.8, z: a.z }, { x: t.x, y: actorHeight(t) * 0.5, z: t.z }, color === '#ffe8b0' ? '#a8ec7a' : color, 0.35, 0.7, 0.6);
      }
      await wait(250);
      for (const id of ids) {
        const t = this.actors.get(id)!;
        const c = s.heal || s.healPct || s.revive ? '#a8ec7a' : vfxKind === 'shield' ? '#cfe8ff' : color;
        groundRing({ x: t.x, y: 0, z: t.z }, c, 1.1);
        rise({ x: t.x, y: 0.1, z: t.z }, c, 12, actorHeight(t) * 1.3);
        if (vfxKind === 'sonic') for (let k = 0; k < 3; k++) setTimeout(() => groundRing({ x: t.x, y: 0, z: t.z }, '#8fd6ff', 1.4, 0.6), k * 120);
      }
      const evs = this.b.applyHit(actor, s, ids, 'none');
      await this.play(evs, actor.id);
      await wait(200);
      a.pose = 'idle';
    }
    const fin = this.b.finishAction(actor, s);
    if (fin.length) await this.play(fin, actor.id);
  }

  /** Viagem do golpe à distância (projétil ou fita de energia). */
  travel(kind: SkillDef['vfx'], a: Actor, t: Actor, color: string, isCast: boolean): Promise<void> {
    const from = { x: a.x + a.facing * actorWidth(a) * 0.3, y: actorHeight(a) * 0.6, z: a.z };
    const to = { x: t.x, y: actorHeight(t) * 0.45, z: t.z };
    const pk: Partial<Record<SkillDef['vfx'], ProjKind>> = {
      thorns: 'thorn', pierce: 'thorn', sting: 'sting', fire: 'fire', acid: 'acid', poison: 'acid', silk: 'silk', web: 'web', roll: 'ball', sonic: 'note',
    };
    if (kind === 'tongue' || kind === 'drain' || (isCast && !pk[kind])) {
      return ribbon(kind === 'drain' ? to : from, kind === 'drain' ? from : to, kind === 'tongue' ? '#e86a8a' : color, 0.42, kind === 'tongue' ? 1.3 : 1, kind === 'tongue' ? 0.3 : 1);
    }
    if (kind === 'swarm') {
      const ps = [0, 1, 2].map((i) => projectile({ ...from, y: from.y + i * 0.1 }, to, 'ball', '#3a2a22', 0.25 + i * 0.05, 0.6));
      return Promise.all(ps).then(() => undefined);
    }
    if (kind === 'pollen' || kind === 'dust' || kind === 'spores') {
      puff(from, color, 0.6, 4, 0.4);
      return projectile(from, to, 'orb', color, 0.32, 0.35);
    }
    return projectile(from, to, pk[kind] ?? 'orb', color, kind === 'roll' ? 0.45 : 0.3, kind === 'roll' ? 0.15 : 0.3);
  }

  /** Efeito no momento do impacto. */
  fxHit(kind: SkillDef['vfx'], a: Actor, t: Actor, color: string, qte: Qte): void {
    if (qte === 'dodge' || qte === 'parry') return;
    const p = { x: t.x - a.facing * 0.05, y: actorHeight(t) * 0.5, z: t.z - 0.02 };
    const big = qte === 'perfect';
    const sfxBy: Partial<Record<SkillDef['vfx'], Sfx>> = {
      slash: 'slash', claw: 'slash', bite: 'slash', smash: 'heavy', stomp: 'thud', roll: 'thud', fire: 'fire', acid: 'splash', poison: 'poison',
      silk: 'silk', web: 'silk', sonic: 'chirp', swarm: 'hit', pollen: 'magic', spores: 'poison', dust: 'magic', tongue: 'splash', sting: 'hit', pierce: 'hit', thorns: 'hit',
    };
    sfx(sfxBy[kind] ?? 'hit', { pitch: big ? 1.1 : 1 });
    switch (kind) {
      case 'slash':
      case 'claw':
        slash(p, color === '#f1efe4' ? '#ffffff' : color, a.facing > 0 ? 0.2 : Math.PI - 0.2, big ? 1.4 : 1.1);
        if (kind === 'claw') setTimeout(() => slash({ ...p, y: p.y + 0.1 }, '#ffffff', a.facing > 0 ? -0.5 : Math.PI + 0.5, 1), 60);
        impact(p, color, big ? 1.3 : 1);
        break;
      case 'bite':
        slash(p, '#ffffff', -0.9, 0.7);
        slash(p, '#ffffff', 2.2, 0.7);
        impact(p, '#ff6a5a', 0.9);
        break;
      case 'smash':
      case 'stomp':
        impact(p, color, big ? 1.7 : 1.35, 12);
        puff({ x: t.x, y: 0.1, z: t.z }, '#a8906a', 1.1, 7, 0.6);
        burst({ x: t.x, y: 0.2, z: t.z }, ['#7a6a5a', '#c8b898'], 8, { speed: 1.5, up: 2 });
        shake(big ? 16 : 10, 0.25);
        break;
      case 'fire':
        impact(p, '#ff9a3c', 1.2);
        burst(p, ['#ff9a3c', '#ffd06a', '#e8502a'], 14, { grav: -1, up: 1.5 });
        break;
      case 'acid':
      case 'poison':
      case 'spores':
        puff(p, kind === 'acid' ? '#a8e04a' : '#b26fe0', 1, 7, 0.8);
        burst(p, [kind === 'acid' ? '#c8f06a' : '#d8a0ff'], 8, { shape: 'dot' });
        impact(p, color, 0.8, 6);
        break;
      case 'pollen':
      case 'dust':
        puff(p, color, 1.2, 8, 0.8);
        burst(p, [color, '#ffffff'], 12, { shape: 'dot', grav: 0.5, up: 0.8 });
        impact(p, color, 0.8, 6);
        break;
      case 'silk':
      case 'web':
        puff(p, '#f4f8ff', 0.9, 6, 0.6);
        impact(p, '#ffffff', 0.8, 6);
        break;
      case 'sonic':
        for (let k = 0; k < 3; k++) setTimeout(() => impact(p, '#8fd6ff', 0.8 + k * 0.4, 0), k * 90);
        break;
      case 'tongue':
        impact(p, '#e86a8a', 1.1);
        burst(p, ['#b8e0f0', '#ffffff'], 10, { shape: 'dot' });
        break;
      default:
        impact(p, color, big ? 1.3 : 1);
        burst(p, [color, '#ffffff'], 7);
    }
  }

  async dodgeAnim(id: string): Promise<void> {
    const t = this.actors.get(id)!;
    sfx('dodge');
    const ox = t.x;
    await tween(t, { x: ox - t.facing * 0.45, oy: 0.25 }, 120, ease.outCubic);
    await tween(t, { x: ox, oy: 0 }, 200, ease.inOutSine);
  }

  async parryAnim(id: string, attacker: Actor): Promise<void> {
    const t = this.actors.get(id)!;
    sfx('parry');
    t.pose = 'defend';
    impact({ x: (t.x + attacker.x) / 2, y: actorHeight(t) * 0.6, z: t.z }, '#ffffff', 1.1, 10);
    burst({ x: (t.x + attacker.x) / 2, y: actorHeight(t) * 0.6, z: t.z }, ['#ffe8a0', '#ffffff'], 10, { speed: 3 });
    hitstop(110);
    impactFrame(0.05);
    await wait(200);
    t.pose = 'attack';
    t.smear = 1;
    await wait(200);
    t.pose = 'idle';
  }

  // ------------------------------------------------------------------ reprodução de eventos
  async play(evs: Ev[], sourceId: string | null, qte: Qte = 'none'): Promise<void> {
    for (const e of evs) {
      const f = this.b.get(e.target);
      const a = f ? this.actors.get(f.id) : undefined;
      if (!f || !a) continue;
      const top = { x: a.x, y: actorHeight(a) * 1.05, z: a.z };
      switch (e.t) {
        case 'damage': {
          const amt = Math.round(e.amount ?? 0);
          if (e.dot) {
            floatText(top, String(amt), e.element === 'fogo' ? '#ff9a3c' : '#c890f0', { small: true });
            a.flash = 0.6;
            a.flashColor = e.element === 'fogo' ? '#ff9a3c' : '#b26fe0';
            sfx(e.element === 'fogo' ? 'fire' : 'poison', { vol: 0.6 });
            await wait(260);
            break;
          }
          a.flash = 1;
          a.flashColor = '#ffffff';
          const home = this.homes.get(f.id)!;
          if (f.alive) {
            a.pose = 'hurt';
            const kb = (f.side === 'party' ? -1 : 1) * (e.crit ? 0.35 : 0.18);
            void tween(a, { x: home.x + kb }, 90, ease.outCubic).then(() => tween(a, { x: home.x }, 260, ease.inOutSine));
          }
          if (e.crit) {
            hitstop(120);
            impactFrame(0.06);
            shake(16, 0.3);
            speedLines(1);
            sfx('crit');
          } else {
            hitstop(55);
            shake(e.amount && e.amount > f.base.hp * 0.25 ? 9 : 5, 0.18);
          }
          const col = e.crit ? '#ffd06a' : e.weak ? '#ff9a3c' : e.resist ? '#b8b0a8' : f.side === 'party' ? '#ff8a7a' : '#ffffff';
          floatText(top, String(amt), col, { crit: e.crit });
          if (e.weak) floatText({ ...top, y: top.y + 0.35 }, 'FRAQUEZA!', '#ff9a3c', { small: true, size: 0.8 });
          if (e.resist) floatText({ ...top, y: top.y + 0.35 }, 'RESISTE', '#b8b0a8', { small: true, size: 0.7 });
          if ((e.absorbed ?? 0) > 0) floatText({ ...top, y: top.y + 0.3 }, `ESCUDO -${Math.round(e.absorbed!)}`, '#cfe8ff', { small: true, size: 0.7 });
          this.refresh();
          await wait(e.crit ? 300 : 200);
          if (f.alive && a.pose === 'hurt') a.pose = 'idle';
          break;
        }
        case 'heal':
          if ((e.amount ?? 0) > 0) {
            floatText(top, '+' + Math.round(e.amount ?? 0), '#a8ec7a', { small: !!e.dot });
            if (!e.dot) rise({ x: a.x, y: 0.1, z: a.z }, '#a8ec7a', 8);
          }
          this.refresh();
          await wait(150);
          break;
        case 'miss':
          floatText(top, e.qte === 'dodge' ? 'ESQUIVOU!' : e.qte === 'parry' ? 'APARADO!' : 'ERROU', e.qte === 'parry' ? '#ffd06a' : e.qte === 'dodge' ? '#5ad8c8' : '#d8d0c8', { small: e.qte === 'none' || !e.qte, size: e.qte === 'parry' ? 1.1 : 0.9 });
          if (!e.qte || e.qte === 'none') sfx('miss');
          if (e.qte === 'parry' && f.seivaMax > 0) speedLines(0.6);
          await wait(220);
          break;
        case 'status': {
          const info = STATUS[e.status as StatusId];
          floatText({ ...top, y: top.y + 0.2 }, info.name.toUpperCase(), info.color, { small: true, size: 0.75 });
          if (!info.good) {
            puff({ x: a.x, y: actorHeight(a) * 0.6, z: a.z }, info.color, 0.6, 4, 0.5);
            if (e.status === 'veneno') sfx('poison', { vol: 0.5 });
          }
          this.refresh();
          await wait(160);
          break;
        }
        case 'death': {
          a.pose = 'dead';
          sfx('death', { pitch: f.side === 'enemy' ? 1 : 0.8 });
          burst({ x: a.x, y: actorHeight(a) * 0.5, z: a.z }, [f.look.body, '#ffffff', '#2b1d14'], 14, { speed: 2.5 });
          if (f.side === 'enemy') {
            void tween(a, { alpha: 0, oy: -0.15 }, 650, ease.inCubic);
            if (f.boss) {
              screenFlash('#ffffff', 0.8);
              shake(22, 0.6);
              hitstop(200);
              speedLines(1.5);
            }
          } else void tween(a, { alpha: 0.6 }, 400);
          this.refresh();
          await wait(f.boss ? 700 : 300);
          break;
        }
        case 'revive':
          a.pose = 'idle';
          a.alpha = 1;
          rise({ x: a.x, y: 0.1, z: a.z }, '#ffe8a0', 16, 1.6);
          groundRing({ x: a.x, y: 0, z: a.z }, '#ffe8a0', 1.4);
          floatText(top, 'DE PÉ!', '#ffe8a0');
          sfx('levelup');
          this.refresh();
          await wait(300);
          break;
        case 'seiva':
          if (f.seivaMax > 0 && (e.amount ?? 0) > 0 && sourceId !== null) {
            const card = this.cards.get(f.id);
            card?.querySelectorAll('.seiva i').forEach((n, i) => {
              if (i >= f.seiva - (e.amount ?? 0) && i < f.seiva) n.classList.add('gain');
            });
          }
          this.refresh();
          break;
        case 'cleanse':
          rise({ x: a.x, y: 0.1, z: a.z }, '#ffffff', 8);
          floatText(top, 'PURIFICADO', '#e8fff0', { small: true });
          this.refresh();
          await wait(140);
          break;
        case 'counter':
          floatText({ ...top, y: top.y + 0.35 }, 'CONTRA-ATAQUE!', '#ffd06a', { small: true });
          await wait(120);
          break;
        case 'phase': {
          const def = enemyDef(f.enemyId!);
          sfx('roar');
          screenFlash('#ff3a2a', 0.45);
          shake(20, 0.6);
          speedLines(1.4);
          a.pose = 'victory';
          stamp('FASE 2', '#ff6a5a', def.boss?.phase2 ?? 'Ficou furioso!', 1.6);
          await wait(1500);
          a.pose = 'idle';
          break;
        }
        case 'expire':
          this.refresh();
          break;
        case 'immune':
          floatText(top, 'RESISTIU', '#b8b0a8', { small: true, size: 0.7 });
          await wait(100);
          break;
        case 'luck':
          floatText(top, 'SORTE PINTADA!', '#ffd06a', { size: 0.9 });
          rise({ x: a.x, y: 0.1, z: a.z }, '#ffd06a', 14);
          sfx('perfect');
          await wait(300);
          break;
        case 'stun':
          floatText(top, 'ATORDOADO', '#f0d050', { small: true });
          burst({ x: a.x, y: actorHeight(a) * 1.05, z: a.z }, ['#f0d050'], 5, { grav: 0, speed: 0.6, up: 0 });
          await wait(300);
          break;
      }
    }
    void qte;
    this.refresh();
  }

  // ------------------------------------------------------------------ fim
  syncHeroes(): void {
    for (const f of this.b.fighters) {
      if (f.side !== 'party' || !f.heroId) continue;
      const hero = G.party.find((x) => x.id === f.heroId);
      if (hero) hero.hp = f.alive ? Math.max(1, Math.round(f.hp)) : 0;
    }
  }

  async finish(win: boolean): Promise<void> {
    this.mode = 'end';
    this.closeMenu();
    this.syncHeroes();
    if (win) {
      for (const f of this.b.alive('party')) this.actors.get(f.id)!.pose = 'victory';
      sfx('victory');
      stamp('VITÓRIA', '#ffd06a', this.setup.kind === 'chefe' ? 'O jardim respira de novo' : '', 1.6);
      const foes = this.b.fighters.filter((f) => f.side === 'enemy');
      for (const f of foes) if (f.enemyId) G.bestiary[f.enemyId] = (G.bestiary[f.enemyId] ?? 0) + 1;
      const luck = G.party.filter((x) => x.race === 'joaninha' && x.hp > 0).length;
      const rw = battleRewards(new RNG(randomSeed()), foes, this.setup.tier, luck, partyWeapons(), partyRaces());
      await wait(1300);
      this.showRewards(rw);
    } else {
      sfx('defeat');
      stamp('DERROTA', '#ff6a5a', 'O grupo caiu...', 1.8);
      await wait(1800);
      this.setup.onEnd({ result: 'lose' });
    }
  }

  showRewards(rw: Rewards): void {
    G.seeds += rw.seeds;
    G.wins++;
    for (const it of rw.items) G.bag.push(it);
    for (const [id, n] of Object.entries(rw.cons)) addCons(id, n);
    const rows: HTMLElement[] = [];
    for (const hero of G.party) {
      const lvl0 = hero.level;
      const gain = hero.hp > 0 ? rw.xp : Math.round(rw.xp * 0.5);
      const ups = gainXp(hero, gain);
      if (hero.hp <= 0) hero.hp = 1;
      rows.push(h('div', { class: 'row', style: 'justify-content:space-between' },
        h('span', { class: 'display', style: 'font-size:1.2rem' }, hero.name),
        h('span', { class: 'cond' }, `+${gain} XP`, ups ? h('b', { class: 'gold' }, `  NÍVEL ${lvl0} → ${hero.level}!`) : ''),
      ));
      if (ups) sfx('levelup');
    }
    const loot = h('div', { class: 'row wrap' });
    for (const it of rw.items) {
      const c = itemCanvas(it, 56);
      c.style.cssText = 'width:56px;height:56px';
      loot.append(h('div', { class: 'col center', style: 'width:110px;gap:2px' }, c, h('span', { class: 'small cond' }, itemName(it))));
    }
    for (const [id, n] of Object.entries(rw.cons)) {
      const c = consCanvas(id, 56);
      c.style.cssText = 'width:56px;height:56px';
      loot.append(h('div', { class: 'col center', style: 'width:110px;gap:2px' }, c, h('span', { class: 'small cond' }, `${consName(id)} ×${n}`)));
    }
    sfx('coin');
    saveGame();
    const m = modal([
      h('h2', null, 'Despojos'),
      h('div', { class: 'row' }, h('span', { class: 'pill' }, h('i', { class: 'seed' }), `+${rw.seeds} sementes`)),
      ...rows,
      rw.items.length || Object.keys(rw.cons).length ? h('div', { class: 'label' }, 'Achados') : null,
      loot,
      button('Continuar', () => {
        m.close();
        this.setup.onEnd({ result: 'win', rewards: rw });
      }, 'gold big'),
    ], { closable: false });
  }
}

function diamond(ctx: CanvasRenderingContext2D, x: number, y: number, r: number): void {
  ctx.beginPath();
  ctx.moveTo(x, y - r);
  ctx.lineTo(x + r * 1.15, y);
  ctx.lineTo(x, y + r);
  ctx.lineTo(x - r * 1.15, y);
  ctx.closePath();
}

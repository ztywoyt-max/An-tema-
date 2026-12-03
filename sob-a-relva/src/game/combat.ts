// Motor de combate por turnos, sem desenho: a cena chama estas funções e anima os eventos devolvidos.
import { RNG } from '../core/rng.ts';
import { CONS } from '../data/items.ts';
import { race } from '../data/races.ts';
import { skill as getSkill } from '../data/skills.ts';
import type { Element, EnemyDef, GearLooks, Hero, Look, SkillDef, Stats, StatusEffect, StatusId, StatKey } from '../data/types.ts';
import { STATUS } from '../data/types.ts';
import { basicSkill, gearLooks, heroLook, heroSkills, heroStats } from './heroes.ts';

export type Side = 'party' | 'enemy';
export type Qte = 'none' | 'good' | 'perfect' | 'dodge' | 'parry';

export interface Fighter {
  id: string;
  side: Side;
  name: string;
  level: number;
  base: Stats;
  hp: number;
  seiva: number;
  seivaMax: number;
  statuses: StatusEffect[];
  skills: string[];
  basic: string;
  gauge: number;
  alive: boolean;
  heroId?: string;
  enemyId?: string;
  boss: boolean;
  elite: boolean;
  phase: number;
  weak: Element[];
  resist: Element[];
  passive?: string;
  used: Record<string, boolean>;
  look: Look;
  gear: GearLooks;
  size: number;
  ai?: { id: string; w: number }[];
  xp: number;
  seeds: number;
  sfx?: string;
}

export interface Ev {
  t: 'damage' | 'heal' | 'miss' | 'status' | 'death' | 'revive' | 'seiva' | 'cleanse' | 'counter' | 'phase' | 'expire' | 'immune' | 'luck' | 'stun';
  target: string;
  source?: string;
  amount?: number;
  crit?: boolean;
  weak?: boolean;
  resist?: boolean;
  status?: StatusId;
  element?: Element;
  qte?: Qte;
  absorbed?: number;
  text?: string;
  dot?: boolean;
}

const OFFENSIVE = new Set(['enemy', 'allEnemies', 'randomEnemies']);
export const isOffensive = (s: SkillDef) => OFFENSIVE.has(s.target);

export function enemyStats(def: EnemyDef, L: number): Stats {
  const m = def.mult;
  return {
    hp: Math.round((30 + 12 * L) * m.hp * (def.boss ? 0.9 : 1)),
    atk: Math.round((12 + 3.8 * L) * m.atk * (def.boss ? 0.92 : 1)),
    def: Math.round((2 + 1.35 * L) * m.def),
    mag: Math.round((12 + 3.8 * L) * m.mag * (def.boss ? 0.92 : 1)),
    spd: Math.round((8 + 0.45 * L) * m.spd * (def.boss ? 1.85 : def.elite ? 1.2 : 1) * 10) / 10,
    crit: def.crit ?? 5,
    eva: def.eva ?? 4,
  };
}

export function fighterFromEnemy(def: EnemyDef, L: number, idx: number): Fighter {
  const base = enemyStats(def, L);
  const xpM = def.xp ?? (def.elite ? 2.5 : 1);
  const seedM = def.seeds ?? (def.elite ? 2.2 : 1);
  return {
    id: `e${idx}_${def.id}`,
    side: 'enemy',
    name: def.name,
    level: L,
    base,
    hp: base.hp,
    seiva: 0,
    seivaMax: 0,
    statuses: [],
    skills: def.skills.map((s) => s.id),
    basic: def.skills[0].id,
    gauge: 0,
    alive: true,
    enemyId: def.id,
    boss: !!def.boss,
    elite: !!def.elite,
    phase: 1,
    weak: def.weak,
    resist: def.resist,
    used: {},
    look: def.look,
    gear: def.look.kind === 'bug' && def.look.weapon ? { arma: def.look.weapon } : {},
    size: def.size,
    ai: def.skills,
    xp: Math.round((12 + 5.5 * L) * xpM),
    seeds: Math.round((4 + 2.2 * L) * seedM),
    sfx: def.sfx,
  };
}

export function fighterFromHero(h: Hero): Fighter {
  const base = heroStats(h);
  return {
    id: 'p_' + h.id,
    side: 'party',
    name: h.name,
    level: h.level,
    base,
    hp: Math.max(0, Math.min(base.hp, h.hp)),
    seiva: 3,
    seivaMax: 9,
    statuses: [],
    skills: heroSkills(h),
    basic: basicSkill(h),
    gauge: 0,
    alive: h.hp > 0,
    heroId: h.id,
    boss: false,
    elite: false,
    phase: 1,
    weak: [],
    resist: [],
    passive: race(h.race).passive.id,
    used: {},
    look: heroLook(h),
    gear: gearLooks(h),
    size: 1,
    xp: 0,
    seeds: 0,
  };
}

export class Battle {
  fighters: Fighter[];
  rng: RNG;
  turns = 0;

  constructor(party: Fighter[], enemies: Fighter[], seed: number) {
    this.rng = new RNG(seed);
    this.fighters = [...party, ...enemies];
    for (const f of this.fighters) f.gauge = this.rng.range(0, 35);
    for (const f of party) {
      if (f.passive === 'rasante') f.gauge = 100;
      if (f.passive === 'canto') {
        f.seiva += 2;
        for (const o of party) if (o !== f) o.seiva += 1;
      }
    }
    for (const f of party) f.seiva = Math.min(f.seivaMax, f.seiva);
  }

  get(id: string): Fighter | undefined {
    return this.fighters.find((f) => f.id === id);
  }
  alive(side: Side): Fighter[] {
    return this.fighters.filter((f) => f.side === side && f.alive);
  }
  other(side: Side): Side {
    return side === 'party' ? 'enemy' : 'party';
  }
  has(f: Fighter, id: StatusId): boolean {
    return f.statuses.some((s) => s.id === id);
  }
  status(f: Fighter, id: StatusId): StatusEffect | undefined {
    return f.statuses.find((s) => s.id === id);
  }

  stat(f: Fighter, k: StatKey): number {
    let v = f.base[k];
    if ((k === 'atk' || k === 'mag') && this.has(f, 'forca')) v *= 1.3;
    if (k === 'def') {
      if (this.has(f, 'quitina')) v *= 1.5;
      if (this.has(f, 'fragil')) v *= 0.6;
    }
    if (k === 'spd') {
      if (this.has(f, 'lento')) v *= 0.6;
      if (this.has(f, 'veloz')) v *= 1.4;
    }
    if (k === 'crit' && this.has(f, 'foco')) v += 25;
    if (k === 'eva' && this.has(f, 'esquiva')) v += 40;
    return v;
  }

  outcome(): 'ongoing' | 'win' | 'lose' {
    if (!this.alive('party').length) return 'lose';
    if (!this.alive('enemy').length) return 'win';
    return 'ongoing';
  }

  /** Próximos n turnos (sem alterar estado). */
  timeline(n: number): Fighter[] {
    const alive = this.fighters.filter((f) => f.alive);
    if (!alive.length) return [];
    const g = new Map(alive.map((f) => [f, f.gauge]));
    const out: Fighter[] = [];
    let guard = 0;
    while (out.length < n && guard++ < 200) {
      let best = alive[0];
      let bestT = Infinity;
      for (const f of alive) {
        const t = (100 - g.get(f)!) / Math.max(1, this.stat(f, 'spd'));
        if (t < bestT) { bestT = t; best = f; }
      }
      for (const f of alive) g.set(f, g.get(f)! + Math.max(1, this.stat(f, 'spd')) * Math.max(0, bestT));
      g.set(best, g.get(best)! - 100);
      out.push(best);
    }
    return out;
  }

  nextActor(): Fighter {
    const alive = this.fighters.filter((f) => f.alive);
    let best = alive[0];
    let bestT = Infinity;
    for (const f of alive) {
      const t = (100 - f.gauge) / Math.max(1, this.stat(f, 'spd'));
      if (t < bestT) { bestT = t; best = f; }
    }
    for (const f of alive) f.gauge += Math.max(1, this.stat(f, 'spd')) * Math.max(0, bestT);
    best.gauge = Math.max(0, best.gauge - 100);
    this.turns++;
    return best;
  }

  addStatus(f: Fighter, id: StatusId, turns: number, value = 0): Ev {
    const cur = this.status(f, id);
    if (cur) {
      cur.turns = Math.max(cur.turns, turns);
      cur.value = Math.max(cur.value, value);
    } else f.statuses.push({ id, turns, value });
    return { t: 'status', target: f.id, status: id };
  }

  startTurn(f: Fighter): { events: Ev[]; skip: boolean } {
    const events: Ev[] = [];
    f.statuses = f.statuses.filter((s) => s.id !== 'encolhido');
    for (const s of [...f.statuses]) {
      if (!f.alive) break;
      if (s.id === 'veneno' || s.id === 'queimadura') {
        const dmg = Math.max(1, Math.round(s.value));
        events.push(...this.hurt(f, dmg, s.id === 'veneno' ? 'veneno' : 'fogo', true));
      } else if (s.id === 'regen') {
        const amt = Math.max(1, Math.round(s.value));
        const before = f.hp;
        f.hp = Math.min(f.base.hp, f.hp + amt);
        events.push({ t: 'heal', target: f.id, amount: f.hp - before, dot: true });
      }
    }
    if (!f.alive) return { events, skip: true };
    let skip = false;
    if (this.has(f, 'atordoado')) {
      skip = true;
      f.statuses = f.statuses.filter((s) => s.id !== 'atordoado');
      events.push({ t: 'stun', target: f.id });
    }
    for (const s of f.statuses) s.turns--;
    const expired = f.statuses.filter((s) => s.turns <= 0);
    f.statuses = f.statuses.filter((s) => s.turns > 0);
    for (const s of expired) events.push({ t: 'expire', target: f.id, status: s.id });
    if (f.side === 'party') {
      f.seiva = Math.min(f.seivaMax, f.seiva + 1);
    }
    return { events, skip };
  }

  /** Dano direto (venenos, itens, contra-ataques). */
  hurt(f: Fighter, amount: number, element: Element | undefined, dot = false, source?: string): Ev[] {
    const evs: Ev[] = [];
    let dmg = Math.max(1, Math.round(amount));
    let absorbed = 0;
    const sh = this.status(f, 'escudo');
    if (sh && sh.value > 0) {
      absorbed = Math.min(sh.value, dmg);
      sh.value -= absorbed;
      dmg -= absorbed;
      if (sh.value <= 0) f.statuses = f.statuses.filter((s) => s !== sh);
    }
    f.hp -= dmg;
    evs.push({ t: 'damage', target: f.id, source, amount: dmg, absorbed, element, dot });
    evs.push(...this.checkDeath(f));
    return evs;
  }

  private checkDeath(f: Fighter): Ev[] {
    const evs: Ev[] = [];
    if (f.hp <= 0 && f.alive) {
      if (f.passive === 'sorte' && !f.used.sorte) {
        f.used.sorte = true;
        f.hp = 1;
        evs.push({ t: 'luck', target: f.id, text: 'Sorte Pintada!' });
        return evs;
      }
      f.hp = 0;
      f.alive = false;
      f.statuses = [];
      f.gauge = 0;
      evs.push({ t: 'death', target: f.id });
    }
    if (f.alive && f.boss && f.phase === 1 && f.hp < f.base.hp * 0.5) {
      f.phase = 2;
      f.base = { ...f.base, atk: Math.round(f.base.atk * 1.15), mag: Math.round(f.base.mag * 1.15), spd: f.base.spd * 1.1 };
      evs.push({ t: 'phase', target: f.id });
    }
    return evs;
  }

  hitCount(s: SkillDef): number {
    return s.hits ?? 1;
  }

  /** Alvos de um golpe (o índice importa para golpes aleatórios). */
  hitTargets(actor: Fighter, s: SkillDef, chosen: string[]): string[] {
    const opp = this.alive(this.other(actor.side));
    const al = this.alive(actor.side);
    switch (s.target) {
      case 'enemy': {
        let t = this.get(chosen[0] ?? '');
        if (!t || !t.alive || t.side === actor.side) t = opp.length ? this.rng.pick(opp) : undefined;
        return t ? [t.id] : [];
      }
      case 'randomEnemies':
        return opp.length ? [this.rng.pick(opp).id] : [];
      case 'allEnemies':
        return opp.map((f) => f.id);
      case 'ally': {
        const t = this.get(chosen[0] ?? '');
        return t && t.alive ? [t.id] : al.length ? [al[0].id] : [];
      }
      case 'anyAlly': {
        const t = this.get(chosen[0] ?? '');
        return t && t.side === actor.side ? [t.id] : [];
      }
      case 'allAllies':
        return al.map((f) => f.id);
      case 'otherAllies':
        return al.filter((f) => f !== actor).map((f) => f.id);
      case 'self':
        return [actor.id];
    }
  }

  /** Candidatos para o jogador escolher. */
  candidates(actor: Fighter, s: SkillDef): Fighter[] {
    switch (s.target) {
      case 'enemy':
        return this.alive(this.other(actor.side));
      case 'ally':
        return this.alive(actor.side);
      case 'anyAlly':
        return this.fighters.filter((f) => f.side === actor.side);
      default:
        return [];
    }
  }

  applyHit(actor: Fighter, s: SkillDef, targetIds: string[], qte: Qte): Ev[] {
    const evs: Ev[] = [];
    for (const id of targetIds) {
      const t = this.get(id);
      if (!t) continue;
      if (isOffensive(s)) {
        if (!t.alive) continue;
        evs.push(...this.offense(actor, t, s, qte));
      } else {
        evs.push(...this.support(actor, t, s));
      }
    }
    if (qte === 'perfect' && actor.side === 'party') {
      actor.seiva = Math.min(actor.seivaMax, actor.seiva + 1);
      evs.push({ t: 'seiva', target: actor.id, amount: 1 });
    }
    return evs;
  }

  private chanceFor(t: Fighter, id: StatusId, base: number): number {
    if (t.boss && id === 'atordoado') return base * 0.4;
    if (t.elite && id === 'atordoado') return base * 0.7;
    return base;
  }

  private applyEffects(actor: Fighter, t: Fighter, s: SkillDef, which: ('target' | 'allies' | 'self')[]): Ev[] {
    const evs: Ev[] = [];
    for (const e of s.effects ?? []) {
      if (!which.includes(e.on as 'target' | 'allies' | 'self')) continue;
      if (!t.alive) continue;
      const ch = this.chanceFor(t, e.status, e.chance ?? 1);
      if (!this.rng.chance(ch)) {
        if ((e.chance ?? 1) >= 0.5 && t.side !== actor.side) evs.push({ t: 'immune', target: t.id, status: e.status });
        continue;
      }
      const value = e.k ? Math.round(this.stat(actor, e.stat ?? 'mag') * e.k) : 0;
      evs.push(this.addStatus(t, e.status, e.turns, value));
    }
    return evs;
  }

  private offense(actor: Fighter, t: Fighter, s: SkillDef, qte: Qte): Ev[] {
    const evs: Ev[] = [];
    if (qte === 'dodge' || qte === 'parry') {
      evs.push({ t: 'miss', target: t.id, source: actor.id, qte });
      if (qte === 'parry' && actor.alive) {
        t.seiva = Math.min(t.seivaMax, t.seiva + 1);
        evs.push({ t: 'seiva', target: t.id, amount: 1 });
        const power = Math.max(this.stat(t, 'atk'), this.stat(t, 'mag')) * 0.7;
        const dmg = (power * 50) / (50 + this.stat(actor, 'def'));
        evs.push({ t: 'counter', target: actor.id, source: t.id });
        evs.push(...this.hurt(actor, dmg, 'impacto', false, t.id));
      }
      return evs;
    }
    const isMag = s.stat === 'mag';
    let eva = this.stat(t, 'eva') * (isMag ? 0.4 : 1);
    if (this.has(actor, 'cego')) eva += 40;
    eva = Math.min(eva, 75);
    if (qte !== 'perfect' && this.rng.chance(eva / 100)) {
      evs.push({ t: 'miss', target: t.id, source: actor.id, qte: 'none' });
      return evs;
    }
    const atkV = this.stat(actor, s.stat ?? 'atk');
    let dmg = atkV * (s.power ?? 1) * this.rng.range(0.92, 1.08);
    const def = this.stat(t, 'def') * (isMag ? 0.55 : 1);
    dmg = (dmg * 50) / (50 + def);
    let weak = false;
    let resist = false;
    if (s.element && t.weak.includes(s.element)) { dmg *= 1.5; weak = true; }
    else if (s.element && t.resist.includes(s.element)) { dmg *= 0.6; resist = true; }
    const critC = this.stat(actor, 'crit') + (s.critBonus ?? 0) + (qte === 'perfect' ? 10 : 0);
    const crit = this.rng.chance(critC / 100);
    if (crit) dmg *= actor.passive === 'bote' ? 2 : 1.6;
    if (qte === 'good') dmg *= 1.15;
    if (qte === 'perfect') dmg *= 1.3;
    if (actor.passive === 'colonia') dmg *= 1 + 0.08 * (this.alive(actor.side).length - 1);
    if (s.execute && t.hp / t.base.hp < 0.35) dmg *= 1 + s.execute;
    if (this.has(t, 'marcado')) dmg *= 1.3;
    if (this.has(t, 'encolhido')) dmg *= 0.5;
    if (t.passive === 'elitro' && !t.used.elitro) {
      t.used.elitro = true;
      dmg *= 0.5;
    }
    const hurt = this.hurt(t, dmg, s.element, false, actor.id);
    const main = hurt[0];
    main.crit = crit;
    main.weak = weak;
    main.resist = resist;
    main.qte = qte;
    evs.push(...hurt);
    const dealt = main.amount ?? 0;
    if (s.drain && actor.alive) {
      const amt = Math.round(dealt * s.drain);
      const before = actor.hp;
      actor.hp = Math.min(actor.base.hp, actor.hp + amt);
      if (actor.hp > before) evs.push({ t: 'heal', target: actor.id, amount: actor.hp - before });
    }
    if (s.seivaDrain && t.seivaMax > 0) {
      const n = Math.min(t.seiva, s.seivaDrain);
      t.seiva -= n;
      if (n) evs.push({ t: 'seiva', target: t.id, amount: -n });
    }
    if (s.basic && actor.passive === 'polinizar' && actor.alive) {
      const allies = this.alive(actor.side).filter((a) => a.hp < a.base.hp).sort((a, b) => a.hp / a.base.hp - b.hp / b.base.hp);
      const w = allies[0];
      if (w) {
        const before = w.hp;
        w.hp = Math.min(w.base.hp, w.hp + Math.max(1, Math.round(dealt * 0.35)));
        evs.push({ t: 'heal', target: w.id, amount: w.hp - before });
      }
    }
    if (t.alive) {
      evs.push(...this.applyEffects(actor, t, s, ['target']));
      if (s.basic && actor.passive === 'ferrao' && this.rng.chance(0.3)) {
        evs.push(this.addStatus(t, 'veneno', 3, Math.round(this.stat(actor, 'atk') * 0.3)));
      }
      if (t.passive === 'po' && s.anim === 'melee' && actor.alive && this.rng.chance(0.25)) {
        evs.push(this.addStatus(actor, 'cego', 2));
      }
    }
    return evs;
  }

  private support(actor: Fighter, t: Fighter, s: SkillDef): Ev[] {
    const evs: Ev[] = [];
    if (!t.alive) {
      if (s.revive) {
        t.alive = true;
        t.hp = Math.max(1, Math.round(t.base.hp * s.revive));
        t.gauge = 0;
        evs.push({ t: 'revive', target: t.id, amount: t.hp });
      }
      return evs;
    }
    let amt = 0;
    if (s.heal) amt += this.stat(actor, 'mag') * s.heal * this.rng.range(0.95, 1.05);
    if (s.healPct) amt += t.base.hp * s.healPct;
    if (amt > 0) {
      const before = t.hp;
      t.hp = Math.min(t.base.hp, t.hp + Math.round(amt));
      evs.push({ t: 'heal', target: t.id, amount: t.hp - before });
    }
    if (s.cleanse) {
      const bad = t.statuses.filter((x) => !STATUS[x.id].good);
      if (bad.length) {
        t.statuses = t.statuses.filter((x) => STATUS[x.id].good);
        evs.push({ t: 'cleanse', target: t.id });
      }
    }
    if (s.seivaGain && t.seivaMax > 0) {
      t.seiva = Math.min(t.seivaMax, t.seiva + s.seivaGain);
      evs.push({ t: 'seiva', target: t.id, amount: s.seivaGain });
    }
    const which: ('target' | 'allies' | 'self')[] = ['target', 'allies'];
    if (s.target === 'self') which.push('self');
    evs.push(...this.applyEffects(actor, t, s, which));
    return evs;
  }

  /** Paga o custo / ganha Seiva e aplica efeitos no próprio usuário. */
  finishAction(actor: Fighter, s: SkillDef): Ev[] {
    const evs: Ev[] = [];
    if (actor.side === 'party') {
      if (s.basic || s.id === 'defender') {
        actor.seiva = Math.min(actor.seivaMax, actor.seiva + 1);
        evs.push({ t: 'seiva', target: actor.id, amount: 1 });
      } else {
        actor.seiva = Math.max(0, actor.seiva - s.cost);
      }
    }
    if (s.target !== 'self' && actor.alive) evs.push(...this.applyEffects(actor, actor, s, ['self']));
    return evs;
  }

  canUse(actor: Fighter, s: SkillDef): boolean {
    return actor.seiva >= s.cost;
  }

  useItem(actor: Fighter, consId: string, targetId: string | undefined): Ev[] {
    const c = CONS[consId];
    if (!c) return [];
    const evs: Ev[] = [];
    if (c.damage) {
      const dmg = c.damage + actor.level * 5;
      for (const e of this.alive(this.other(actor.side))) evs.push(...this.hurt(e, dmg * this.rng.range(0.9, 1.1), 'fogo', false, actor.id));
      return evs;
    }
    const t = this.get(targetId ?? actor.id);
    if (!t) return evs;
    if (!t.alive) {
      if (c.revive) {
        t.alive = true;
        t.hp = Math.max(1, Math.round(t.base.hp * c.revive));
        t.gauge = 0;
        evs.push({ t: 'revive', target: t.id, amount: t.hp });
      }
      return evs;
    }
    if (c.healPct) {
      const before = t.hp;
      t.hp = Math.min(t.base.hp, t.hp + Math.round(t.base.hp * c.healPct));
      evs.push({ t: 'heal', target: t.id, amount: t.hp - before });
    }
    if (c.cleanse) {
      t.statuses = t.statuses.filter((x) => STATUS[x.id].good);
      evs.push({ t: 'cleanse', target: t.id });
    }
    if (c.seiva) {
      t.seiva = Math.min(t.seivaMax, t.seiva + c.seiva);
      evs.push({ t: 'seiva', target: t.id, amount: c.seiva });
    }
    return evs;
  }

  fleeChance(): number {
    const en = this.alive('enemy');
    if (en.some((e) => e.boss)) return 0;
    if (en.some((e) => e.elite)) return 0.35;
    return 0.65;
  }
}

export function skillOf(id: string): SkillDef {
  return getSkill(id);
}

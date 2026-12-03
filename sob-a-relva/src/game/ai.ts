// Inteligência simples: inimigos (com pesos e fases) e o modo automático do grupo.
import { skill as S } from '../data/skills.ts';
import type { SkillDef } from '../data/types.ts';
import type { Battle, Fighter } from './combat.ts';
import { isOffensive } from './combat.ts';

export interface Choice { skill: string; targets: string[]; item?: string }

function lowestHp(fs: Fighter[]): Fighter | undefined {
  return [...fs].sort((a, b) => a.hp / a.base.hp - b.hp / b.base.hp)[0];
}

function pickFoe(b: Battle, actor: Fighter): Fighter | undefined {
  const foes = b.alive(b.other(actor.side));
  const taunt = foes.find((f) => b.has(f, 'provocar'));
  if (taunt && b.rng.chance(0.85)) return taunt;
  return b.rng.weighted(foes, (f) => 1 + (1 - f.hp / f.base.hp) * 1.6);
}

function wantsSkill(b: Battle, actor: Fighter, s: SkillDef): number {
  const allies = b.alive(actor.side);
  if (s.heal || s.healPct) {
    const hurt = allies.filter((a) => a.hp / a.base.hp < 0.6);
    if (!hurt.length) return 0;
  }
  if (s.target === 'self' && s.effects?.length) {
    if (s.effects.every((e) => b.has(actor, e.status))) return 0;
  }
  return 1;
}

export function enemyChoice(b: Battle, actor: Fighter): Choice {
  const opts = (actor.ai ?? [{ id: actor.basic, w: 1 }]).filter((o) => {
    const s = S(o.id);
    return (s.phase ?? 1) <= actor.phase;
  });
  const pick = b.rng.weighted(opts, (o) => {
    const s = S(o.id);
    const mul = s.phase && actor.phase >= s.phase ? 1.6 : 1;
    return o.w * wantsSkill(b, actor, s) * mul;
  });
  const s = S(pick.id);
  return { skill: s.id, targets: targetsFor(b, actor, s) };
}

export function targetsFor(b: Battle, actor: Fighter, s: SkillDef): string[] {
  if (s.target === 'enemy') {
    const t = pickFoe(b, actor);
    return t ? [t.id] : [];
  }
  if (s.target === 'ally') {
    const t = lowestHp(b.alive(actor.side));
    return t ? [t.id] : [];
  }
  if (s.target === 'anyAlly') {
    const dead = b.fighters.find((f) => f.side === actor.side && !f.alive);
    if (dead) return [dead.id];
    const t = lowestHp(b.alive(actor.side));
    return t ? [t.id] : [];
  }
  return [];
}

/** Escolha automática para um membro do grupo (modo Auto e simulações). */
export function autoChoice(b: Battle, actor: Fighter): Choice {
  const skills = actor.skills.map((id) => S(id)).filter((s) => b.canUse(actor, s));
  const allies = b.fighters.filter((f) => f.side === actor.side);
  const dead = allies.find((f) => !f.alive);
  const hurt = lowestHp(b.alive(actor.side));
  const revive = skills.find((s) => s.revive);
  if (dead && revive) return { skill: revive.id, targets: [dead.id] };
  const heal = skills.find((s) => (s.heal || s.healPct) && !isOffensive(s));
  if (heal && hurt && hurt.hp / hurt.base.hp < 0.5) return { skill: heal.id, targets: heal.target === 'ally' || heal.target === 'anyAlly' ? [hurt.id] : [] };
  const attacks = skills.filter((s) => isOffensive(s));
  const buffs = skills.filter((s) => !isOffensive(s) && !(s.heal || s.healPct || s.revive) && wantsSkill(b, actor, s));
  if (buffs.length && b.rng.chance(0.22)) {
    const s = b.rng.pick(buffs);
    return { skill: s.id, targets: targetsFor(b, actor, s) };
  }
  if (attacks.length && b.rng.chance(0.6)) {
    const s = attacks.sort((x, y) => y.cost - x.cost)[0];
    const foes = b.alive(b.other(actor.side));
    const t = lowestHp(foes);
    return { skill: s.id, targets: t ? [t.id] : [] };
  }
  const foes = b.alive(b.other(actor.side));
  const t = lowestHp(foes);
  return { skill: actor.basic, targets: t ? [t.id] : [] };
}

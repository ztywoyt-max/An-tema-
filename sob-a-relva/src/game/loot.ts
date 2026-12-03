// Saques: raridade, afixos e recompensas de batalha.
import { RNG, uid } from '../core/rng.ts';
import { AFFIXES, CONSUMABLES, ITEM_LIST, itemBase } from '../data/items.ts';
import type { ItemInst, Rarity, Slot, StatKey, WeaponType } from '../data/types.ts';
import { RARITY_MULT, STAT_KEYS } from '../data/types.ts';

export function rollRarity(rng: RNG, boost = 0): Rarity {
  const w = [56, 28, 12, 3.6, 0.6];
  for (let i = 0; i < boost; i++) {
    w[0] *= 0.45;
    w[1] *= 0.8;
    w[2] *= 1.5;
    w[3] *= 1.9;
    w[4] *= 2.3;
  }
  let r = rng.next() * w.reduce((a, b) => a + b, 0);
  for (let i = 0; i < 5; i++) {
    r -= w[i];
    if (r <= 0) return i as Rarity;
  }
  return 0;
}

export function rollItem(rng: RNG, tier: number, rarityBoost = 0, opts: { slot?: Slot; weapon?: WeaponType; races?: string[] } = {}): ItemInst {
  const t = Math.max(1, Math.min(5, tier));
  const fits = (b: (typeof ITEM_LIST)[number]) => !opts.races || b.slot !== 'natural' || !!b.races?.some((r) => opts.races!.includes(r));
  let pool = ITEM_LIST.filter((b) => (b.tier === t || (b.tier === t - 1 && rng.chance(0.35))) && fits(b));
  if (opts.slot) pool = pool.filter((b) => b.slot === opts.slot);
  if (opts.weapon) pool = pool.filter((b) => b.slot !== 'arma' || b.weapon === opts.weapon);
  if (!pool.length) pool = ITEM_LIST.filter((b) => b.tier === t && fits(b));
  if (!pool.length) pool = ITEM_LIST.filter((b) => b.tier === t);
  const base = rng.pick(pool);
  const rarity = rollRarity(rng, rarityBoost);
  return makeRolled(rng, base.id, rarity);
}

export function makeRolled(rng: RNG, baseId: string, rarity: Rarity): ItemInst {
  const base = itemBase(baseId);
  const stats: Partial<Record<StatKey, number>> = {};
  const m = RARITY_MULT[rarity];
  for (const k of STAT_KEYS) {
    const v = base.stats[k];
    if (v) stats[k] = Math.max(1, Math.round(v * m * rng.range(0.92, 1.1)));
  }
  const nAff = [0, 1, 1, 2, 3][rarity];
  const affixes: string[] = [];
  const pool = [...AFFIXES];
  rng.shuffle(pool);
  for (let i = 0; i < nAff && i < pool.length; i++) {
    const a = pool[i];
    affixes.push(a.id);
    stats[a.stat] = (stats[a.stat] ?? 0) + Math.max(1, Math.round(a.per * base.tier * (0.8 + rarity * 0.25) * rng.range(0.85, 1.15)));
  }
  return { uid: uid('i'), base: baseId, rarity, stats, affixes };
}

export interface Rewards { xp: number; seeds: number; items: ItemInst[]; cons: Record<string, number> }

export function battleRewards(
  rng: RNG,
  foes: { xp: number; seeds: number; elite: boolean; boss: boolean }[],
  tier: number,
  luck: number,
  weapons: WeaponType[],
  races?: string[],
): Rewards {
  const r: Rewards = { xp: 0, seeds: 0, items: [], cons: {} };
  const elite = foes.some((f) => f.elite);
  const boss = foes.some((f) => f.boss);
  for (const f of foes) {
    r.xp += f.xp;
    r.seeds += Math.round(f.seeds * rng.range(0.85, 1.2) * (1 + luck * 0.25));
  }
  const dropChance = boss ? 1 : elite ? 0.85 : 0.38 + luck * 0.08;
  const nItems = boss ? 2 : 1;
  for (let i = 0; i < nItems; i++) {
    if (rng.chance(dropChance)) {
      // metade dos drops de arma servem a alguém do grupo
      const weapon = rng.chance(0.6) ? rng.pick(weapons) : undefined;
      r.items.push(rollItem(rng, tier, boss ? 2 + (i === 0 ? 1 : 0) : elite ? 1 : 0, { weapon, races }));
    }
  }
  if (rng.chance(boss ? 1 : 0.45)) {
    const c = rng.weighted(CONSUMABLES, (c) => (c.id === 'fenix' ? 0.4 : c.id === 'mel' ? 0.6 : 1.5));
    r.cons[c.id] = (r.cons[c.id] ?? 0) + 1;
  }
  return r;
}

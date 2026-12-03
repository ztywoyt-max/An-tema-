import { hue as hueShift } from '../core/color.ts';
import { RNG, uid } from '../core/rng.ts';
import { AFFIXES, CONS, ITEM_LIST, ITEMS, itemBase } from '../data/items.ts';
import { cls, NAMES, race, RACES, CLASSES } from '../data/races.ts';
import { BASIC_BY_WEAPON } from '../data/skills.ts';
import type { BugLook, GearLooks, Hero, ItemInst, Slot, Stats, WeaponType } from '../data/types.ts';
import { SLOTS, STAT_KEYS, zeroStats } from '../data/types.ts';

export const MAX_LEVEL = 30;

export function xpToNext(level: number): number {
  return Math.round(32 + 22 * Math.pow(level, 1.38));
}

export function makeItem(baseId: string, rarity: ItemInst['rarity'] = 0): ItemInst {
  const b = itemBase(baseId);
  return { uid: uid('i'), base: baseId, rarity, stats: { ...b.stats }, affixes: [] };
}

export function makeHero(name: string, raceId: string, variant: number, hueDeg: number, clsId: string): Hero {
  const c = cls(clsId);
  const h: Hero = { id: uid('h'), name, race: raceId, variant, hue: hueDeg, cls: clsId, level: 1, xp: 0, hp: 1, equip: {} };
  const r = race(raceId);
  for (const s of SLOTS) {
    const id = c.start[s];
    if (id) h.equip[s] = makeItem(id);
  }
  // mariposas e borboletas não empunham armas: começam com Pó das Asas
  if (r.grip === 'none') h.equip.arma = makeItem('po_polen');
  const nat = startNatural(raceId);
  if (nat) h.equip.natural = makeItem(nat);
  h.hp = heroStats(h).hp;
  return h;
}

/** Peça natural mais simples da espécie (todo herói começa com ela). */
export function startNatural(raceId: string): string | undefined {
  return ITEM_LIST.filter((i) => i.slot === 'natural' && i.races?.includes(raceId)).sort((a, b) => a.tier - b.tier)[0]?.id;
}

/** Tipo de arma que o herói pode usar (Pó das Asas para quem não empunha armas). */
export function weaponTypeFor(h: Pick<Hero, 'race' | 'cls'>): WeaponType {
  return race(h.race).grip === 'none' ? 'po' : cls(h.cls).weapon;
}

export function randomHero(rng: RNG, level: number, avoidClasses: string[] = []): Hero {
  const r = rng.pick(RACES);
  const pool = CLASSES.filter((c) => !avoidClasses.includes(c.id));
  const c = rng.pick(pool.length ? pool : CLASSES);
  const h = makeHero(rng.pick(NAMES), r.id, rng.int(0, r.variants.length - 1), rng.chance(0.35) ? rng.int(-30, 30) : 0, c.id);
  h.level = Math.max(1, level);
  h.hp = heroStats(h).hp;
  return h;
}

export function itemStats(it: ItemInst): Partial<Stats> {
  return it.stats;
}

export function heroStats(h: Hero): Stats {
  const c = cls(h.cls);
  const r = race(h.race);
  const s = zeroStats();
  const lv = h.level - 1;
  for (const k of STAT_KEYS) s[k] = c.base[k] + c.growth[k] * lv + (r.bonus[k] ?? 0);
  for (const slot of SLOTS) {
    const it = h.equip[slot];
    if (!it) continue;
    for (const k of STAT_KEYS) s[k] += it.stats[k] ?? 0;
  }
  for (const k of STAT_KEYS) s[k] = Math.max(k === 'hp' ? 1 : 0, Math.round(s[k]));
  return s;
}

export function heroSkills(h: Hero): string[] {
  const c = cls(h.cls);
  const r = race(h.race);
  const out = [r.skill];
  for (const sk of c.skills) if (h.level >= sk.level) out.push(sk.id);
  return out;
}

export function basicSkill(h: Hero): string {
  const w = h.equip.arma ? ITEMS[h.equip.arma.base] : undefined;
  if (w?.basic) return w.basic;
  return BASIC_BY_WEAPON[weaponTypeFor(h)];
}

const lookCache = new Map<string, BugLook>();
export function heroLook(h: Pick<Hero, 'race' | 'variant' | 'hue'>): BugLook {
  const key = `${h.race}|${h.variant}|${h.hue}`;
  let l = lookCache.get(key);
  if (!l) {
    const r = race(h.race);
    const v = r.variants[h.variant] ?? r.variants[0];
    const H = (c: string) => hueShift(c, h.hue);
    l = {
      ...r.look,
      ...(v.patch ?? {}),
      kind: 'bug',
      body: H(v.body),
      secondary: H(v.secondary),
      accent: H(v.accent),
      eye: v.eye,
      wing: v.wing ? H(v.wing) : undefined,
      grip: r.grip,
    } as BugLook;
    lookCache.set(key, l);
  }
  return l;
}

export function gearLooks(h: Hero): GearLooks {
  const g: GearLooks = {};
  for (const s of SLOTS) {
    const it = h.equip[s];
    if (!it) continue;
    const b = ITEMS[it.base];
    if (!b) continue;
    g[s as Slot] = { ...b.look, type: b.weapon, natural: b.natural };
  }
  return g;
}

/** Aplica XP. Retorna quantos níveis subiu. */
export function gainXp(h: Hero, n: number): number {
  if (h.level >= MAX_LEVEL) return 0;
  h.xp += n;
  let ups = 0;
  while (h.level < MAX_LEVEL && h.xp >= xpToNext(h.level)) {
    h.xp -= xpToNext(h.level);
    h.level++;
    ups++;
  }
  if (ups) h.hp = heroStats(h).hp; // subir de nível cura totalmente
  return ups;
}

export function canEquip(h: Hero, it: ItemInst): boolean {
  const b = itemBase(it.base);
  if (b.slot === 'natural') return !!b.races?.includes(h.race);
  if (b.slot !== 'arma') return true;
  return b.weapon === weaponTypeFor(h);
}

/** Motivo (curto) de não poder equipar. */
export function cantEquipReason(h: Hero, it: ItemInst): string {
  const b = itemBase(it.base);
  if (b.slot === 'natural') return 'Só ' + (b.races ?? []).map((r) => race(r).name).join(' / ');
  if (b.slot === 'arma') return race(h.race).grip === 'none' ? 'Não empunha armas' : 'Arma de outra classe';
  return '';
}

export function itemName(it: ItemInst): string {
  const b = ITEMS[it.base];
  if (!b) return '???';
  return it.affixes.length ? `${b.name} ${affixName(it.affixes[0])}` : b.name;
}

function affixName(id: string): string {
  return AFFIXES.find((a) => a.id === id)?.name ?? '';
}

export function itemValue(it: ItemInst): number {
  const b = itemBase(it.base);
  return Math.round(30 * Math.pow(b.tier, 1.6) * (1 + it.rarity * 0.45));
}

export function consName(id: string): string {
  return CONS[id]?.name ?? id;
}

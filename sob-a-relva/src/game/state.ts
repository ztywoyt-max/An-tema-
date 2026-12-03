// Estado global do jogo e salvamento.
import { randomSeed, RNG } from '../core/rng.ts';
import { readJSON, removeKey, writeJSON } from '../core/save.ts';
import { cls } from '../data/races.ts';
import type { Hero, ItemInst } from '../data/types.ts';
import { REGIONS } from '../data/world.ts';
import { heroStats, randomHero, weaponTypeFor } from './heroes.ts';
import type { RegionMap } from './mapgen.ts';
import { genRegionMap } from './mapgen.ts';

export interface RegionProgress { cleared: boolean; map: RegionMap | null; at: number; done: number[]; clears: number }
export interface Settings { sfx: number; music: number; qte: 'facil' | 'normal' | 'auto'; speed: 1 | 2 }

export interface GameState {
  v: 1;
  seed: number;
  party: Hero[];
  reserve: Hero[];
  bag: ItemInst[];
  cons: Record<string, number>;
  seeds: number;
  unlocked: number;
  regions: Record<string, RegionProgress>;
  bestiary: Record<string, number>;
  tavern: Hero[];
  tavernStamp: number;
  started: number;
  wins: number;
}

const SAVE_KEY = 'save-v1';
const SETTINGS_KEY = 'settings';

export let G: GameState = blank();
export const settings: Settings = { sfx: 0.8, music: 0.5, qte: 'normal', speed: 1, ...(readJSON<Partial<Settings>>(SETTINGS_KEY) ?? {}) };

function blank(): GameState {
  return {
    v: 1, seed: randomSeed(), party: [], reserve: [], bag: [], cons: {}, seeds: 0, unlocked: 0,
    regions: {}, bestiary: {}, tavern: [], tavernStamp: 0, started: Date.now(), wins: 0,
  };
}

export function newGame(party: Hero[]): void {
  G = blank();
  G.party = party;
  G.seeds = 40;
  G.cons = { nectar: 3, hortela: 1 };
  for (const r of REGIONS) G.regions[r.id] = { cleared: false, map: null, at: -1, done: [], clears: 0 };
  saveGame();
}

export function hasSave(): boolean {
  return !!readJSON<GameState>(SAVE_KEY);
}

export function loadGame(): boolean {
  const s = readJSON<GameState>(SAVE_KEY);
  if (!s || s.v !== 1 || !Array.isArray(s.party) || !s.party.length) return false;
  G = { ...blank(), ...s };
  for (const r of REGIONS) if (!G.regions[r.id]) G.regions[r.id] = { cleared: false, map: null, at: -1, done: [], clears: 0 };
  return true;
}

export function saveGame(): void {
  writeJSON(SAVE_KEY, G);
}

export function deleteSave(): void {
  removeKey(SAVE_KEY);
}

export function saveSettings(): void {
  writeJSON(SETTINGS_KEY, settings);
}

/** Nível médio do grupo (para recrutas e lojas). */
export function partyLevel(): number {
  if (!G.party.length) return 1;
  return Math.round(G.party.reduce((a, h) => a + h.level, 0) / G.party.length);
}

export function currentTier(): number {
  return Math.min(5, Math.max(1, G.unlocked + 1));
}

export function regionMap(regionId: string, regionIdx: number): RegionMap {
  const p = G.regions[regionId];
  if (!p.map) {
    p.map = genRegionMap(randomSeed(), regionIdx);
    p.at = p.map.nodes[0].id;
    p.done = [p.at];
  }
  return p.map;
}

export function resetRegion(regionId: string): void {
  const p = G.regions[regionId];
  p.map = null;
  p.at = -1;
  p.done = [];
}

export function healAll(pct = 1): void {
  for (const h of [...G.party, ...G.reserve]) {
    const max = heroStats(h).hp;
    h.hp = Math.min(max, Math.max(h.hp, 0) + Math.round(max * pct));
  }
}

export function refreshTavern(force = false): void {
  const stamp = G.unlocked * 100 + Object.values(G.regions).reduce((a, r) => a + r.clears, 0);
  if (!force && G.tavern.length && G.tavernStamp === stamp) return;
  const rng = new RNG(randomSeed());
  const lvl = Math.max(1, partyLevel() - 1);
  const have = G.party.map((h) => h.cls);
  G.tavern = [randomHero(rng, lvl, have), randomHero(rng, lvl), randomHero(rng, lvl)];
  G.tavernStamp = stamp;
}

export function recruitPrice(h: Hero): number {
  return 40 + h.level * 22;
}

export function partyWeapons() {
  return G.party.map((h) => weaponTypeFor(h));
}

export function partyRaces(): string[] {
  return [...new Set([...G.party, ...G.reserve].map((h) => h.race))];
}

export function addCons(id: string, n: number): void {
  G.cons[id] = Math.max(0, (G.cons[id] ?? 0) + n);
  if (!G.cons[id]) delete G.cons[id];
}

// Simula campanhas inteiras com IA automática para checar equilíbrio e procurar travamentos.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { RNG } from '../src/core/rng.ts';
import { autoChoice, enemyChoice } from '../src/game/ai.ts';
import { Battle, fighterFromEnemy, fighterFromHero, isOffensive } from '../src/game/combat.ts';
import { gainXp, heroStats, makeHero } from '../src/game/heroes.ts';
import { battleRewards } from '../src/game/loot.ts';
import { genRegionMap } from '../src/game/mapgen.ts';
import { skill } from '../src/data/skills.ts';
import { CLASSES, RACES } from '../src/data/races.ts';
import { ENEMY_LIST, REGIONS, enemyDef } from '../src/data/world.ts';
import { ITEM_LIST } from '../src/data/items.ts';
import type { Hero } from '../src/data/types.ts';

function fight(party: Hero[], foes: { id: string; L: number }[], seed: number) {
  const pf = party.map(fighterFromHero);
  const ef = foes.map((f, i) => fighterFromEnemy(enemyDef(f.id), f.L, i));
  const b = new Battle(pf, ef, seed);
  let turns = 0;
  while (b.outcome() === 'ongoing' && turns < 400) {
    turns++;
    const a = b.nextActor();
    const st = b.startTurn(a);
    if (st.skip || !a.alive || b.outcome() !== 'ongoing') continue;
    const ch = a.side === 'party' ? autoChoice(b, a) : enemyChoice(b, a);
    const s = skill(ch.skill);
    for (let i = 0; i < b.hitCount(s); i++) {
      const tg = b.hitTargets(a, s, ch.targets);
      if (!tg.length) break;
      // jogador médio: às vezes acerta o tempo, às vezes esquiva
      const q = a.side === 'party' ? (b.rng.chance(0.4) ? 'good' : 'none') : isOffensive(s) && b.rng.chance(0.3) ? 'dodge' : 'none';
      b.applyHit(a, s, tg, q);
    }
    b.finishAction(a, s);
  }
  for (const f of pf) {
    const h = party.find((x) => 'p_' + x.id === f.id)!;
    h.hp = f.alive ? f.hp : 0;
  }
  return { result: b.outcome(), turns, b, ef };
}

test('dados consistentes', () => {
  for (const r of RACES) assert.ok(skill(r.skill));
  for (const c of CLASSES) for (const s of c.skills) assert.ok(skill(s.id));
  for (const e of ENEMY_LIST) for (const s of e.skills) assert.ok(skill(s.id), e.id + ' ' + s.id);
  for (const r of REGIONS) {
    for (const id of [...r.enemies, ...r.elites, r.boss]) assert.ok(enemyDef(id));
  }
  for (const c of CLASSES) for (const id of Object.values(c.start)) assert.ok(ITEM_LIST.find((i) => i.id === id), id);
});

test('mapas sempre conectados até o chefe', () => {
  for (let s = 1; s < 200; s++) {
    const m = genRegionMap(s * 7919, s % 5);
    const reach = new Set([m.nodes[0].id]);
    for (const n of m.nodes) if (reach.has(n.id)) n.next.forEach((x) => reach.add(x));
    const boss = m.nodes.find((n) => n.type === 'chefe')!;
    assert.ok(reach.has(boss.id));
    assert.equal(m.nodes.filter((n) => n.type === 'chefe').length, 1);
  }
});

test('campanha simulada: grupo progride pelas regiões', () => {
  const rng = new RNG(42);
  const results: string[] = [];
  let campaignsWon = 0;
  const N = 24;
  for (let run = 0; run < N; run++) {
    const party = [0, 1, 2].map((i) => {
      const r = RACES[(run + i * 3) % RACES.length];
      const c = CLASSES[(run * 2 + i) % CLASSES.length];
      return makeHero('T' + i, r.id, 0, 0, c.id);
    });
    let alive = true;
    for (let ri = 0; ri < REGIONS.length && alive; ri++) {
      const R = REGIONS[ri];
      let attempts = 0;
      let cleared = false;
      while (!cleared && attempts < 4) {
        attempts++;
        // 5 lutas comuns + 1 elite, fogueira, chefe
        for (let k = 0; k < 6; k++) {
          const elite = k === 4;
          const n = elite ? 2 : rng.int(2, 3);
          const foes = Array.from({ length: n }, (_, j) => ({
            id: elite && j === 0 ? rng.pick(R.elites) : rng.pick(R.enemies),
            L: rng.int(R.levels[0], R.levels[1]),
          }));
          const res = fight(party, foes, rng.int(1, 1e9));
          const rw = battleRewards(rng, res.ef, ri + 1, 0, []);
          if (res.result === 'win') for (const h of party) { gainXp(h, rw.xp); if (h.hp <= 0) h.hp = 1; }
          else for (const h of party) h.hp = heroStats(h).hp;
          // cura parcial entre lutas (consumíveis)
          for (const h of party) h.hp = Math.min(heroStats(h).hp, h.hp + Math.round(heroStats(h).hp * 0.25));
          // equipamento melhora com a região
          for (const h of party) for (const it of Object.values(h.equip)) if (it) for (const key of Object.keys(it.stats) as (keyof typeof it.stats)[]) it.stats[key] = Math.max(it.stats[key] ?? 0, Math.round((it.stats[key] ?? 0) + 0.6));
        }
        for (const h of party) h.hp = heroStats(h).hp; // fogueira
        const res = fight(party, [{ id: R.boss, L: R.bossLevel }], rng.int(1, 1e9));
        if (res.result === 'win') cleared = true;
        for (const h of party) { h.hp = heroStats(h).hp; gainXp(h, res.result === 'win' ? 0 : 40); }
      }
      results.push(`run${run} ${R.id}: ${cleared ? 'ok' : 'FALHOU'} tentativas=${attempts} nível=${party.map((h) => h.level).join('/')}`);
      if (!cleared) alive = false;
    }
    if (alive) campaignsWon++;
  }
  console.log(results.filter((r) => r.includes('galpao') || r.includes('FALHOU')).join('\n'));
  console.log(`campanhas completas: ${campaignsWon}/${N}`);
  assert.ok(campaignsWon >= N * 0.5, 'jogo difícil demais para a IA automática');
});

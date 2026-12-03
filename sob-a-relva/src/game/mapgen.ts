// Gera o mapa de caminhos de uma região (camadas com bifurcações, fogueira antes do chefe).
import { RNG } from '../core/rng.ts';

export type NodeType = 'inicio' | 'combate' | 'elite' | 'tesouro' | 'mercador' | 'fogueira' | 'evento' | 'chefe';
export interface MapNode { id: number; layer: number; lane: number; type: NodeType; next: number[]; jitter: number }
export interface RegionMap { seed: number; nodes: MapNode[]; layers: number }

export const NODE_LABEL: Record<NodeType, string> = {
  inicio: 'Entrada', combate: 'Combate', elite: 'Elite', tesouro: 'Tesouro', mercador: 'Mercador',
  fogueira: 'Fogueira', evento: 'Mistério', chefe: 'Chefe',
};

export function genRegionMap(seed: number, regionIdx: number): RegionMap {
  const rng = new RNG(seed);
  const L = 8;
  const nodes: MapNode[] = [];
  const byLayer: MapNode[][] = [];
  let id = 0;
  let merchant = false;
  for (let l = 0; l < L; l++) {
    const count = l === 0 || l >= L - 2 ? 1 : rng.int(2, 3);
    const layer: MapNode[] = [];
    for (let i = 0; i < count; i++) {
      let type: NodeType;
      if (l === 0) type = 'inicio';
      else if (l === L - 1) type = 'chefe';
      else if (l === L - 2) type = 'fogueira';
      else if (l === 1) type = 'combate';
      else {
        type = rng.weighted<NodeType>(['combate', 'evento', 'tesouro', 'mercador', 'elite', 'fogueira'], (t) => {
          if (t === 'combate') return 46;
          if (t === 'evento') return 17;
          if (t === 'tesouro') return 10;
          if (t === 'mercador') return merchant ? 0 : 9;
          if (t === 'elite') return l >= 3 ? 12 + regionIdx * 2 : 0;
          return l >= 3 ? 8 : 0;
        });
        if (type === 'mercador') merchant = true;
      }
      const lane = count === 1 ? 0.5 : (i + 0.5) / count;
      layer.push({ id: id++, layer: l, lane, type, next: [], jitter: rng.range(-0.06, 0.06) });
    }
    // evita duas elites na mesma camada
    if (layer.filter((n) => n.type === 'elite').length > 1) layer[layer.length - 1].type = 'combate';
    byLayer.push(layer);
    nodes.push(...layer);
  }
  for (let l = 0; l < L - 1; l++) {
    const cur = byLayer[l];
    const nxt = byLayer[l + 1];
    for (const n of cur) {
      const sorted = [...nxt].sort((a, b) => Math.abs(a.lane - n.lane) - Math.abs(b.lane - n.lane));
      n.next.push(sorted[0].id);
      if (sorted[1] && rng.chance(0.45) && Math.abs(sorted[1].lane - n.lane) < 0.5) n.next.push(sorted[1].id);
    }
    for (const m of nxt) {
      if (!cur.some((n) => n.next.includes(m.id))) {
        const closest = [...cur].sort((a, b) => Math.abs(a.lane - m.lane) - Math.abs(b.lane - m.lane))[0];
        closest.next.push(m.id);
      }
    }
  }
  return { seed, nodes, layers: L };
}

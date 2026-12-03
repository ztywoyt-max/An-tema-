// Objetos de cenário pintados em planos (capim, trevos, cogumelos, seixos, casinhas...).
// Desenhados com a base na origem, em unidades locais (100 = 1 unidade do mundo).
import { shade } from '../core/color.ts';
import { glow } from './gear.ts';
import type { Pt } from './sketch.ts';
import { mixHex, Pen, srand } from './sketch.ts';

export type PropKind =
  | 'capim' | 'trevo' | 'seixo' | 'cogumelo' | 'cogumeloLuz' | 'flor' | 'dente' | 'bolota' | 'folha' | 'graveto'
  | 'junco' | 'roseira' | 'espinheiro' | 'tampinha' | 'prego' | 'parafuso' | 'casaToco' | 'concha' | 'lanterna'
  | 'teia' | 'gota' | 'raiz' | 'musgo' | 'tabua' | 'fogueira' | 'placa' | 'barril';

/** Altura aproximada (unidades do mundo) para o cache de sprites. */
export const PROP_SIZE: Record<PropKind, [number, number]> = {
  capim: [1.4, 2.6], trevo: [0.9, 1.2], seixo: [0.9, 0.6], cogumelo: [1.6, 1.8], cogumeloLuz: [1.2, 1.3], flor: [1.4, 2.8],
  dente: [1.4, 2.6], bolota: [0.7, 0.7], folha: [1.4, 0.5], graveto: [2.2, 0.6], junco: [1.4, 3.2], roseira: [1.8, 3],
  espinheiro: [1.8, 1.4], tampinha: [1, 0.5], prego: [0.8, 2], parafuso: [0.7, 1.2], casaToco: [3.2, 3.4], concha: [2.6, 2.2],
  lanterna: [0.7, 1.9], teia: [2.6, 2.6], gota: [0.5, 0.5], raiz: [3, 1.6], musgo: [1.4, 0.5], tabua: [3, 0.6],
  fogueira: [1.2, 1.4], placa: [1, 1.4], barril: [1.1, 1.3],
};

export interface PropPalette {
  grass: string;
  grass2: string;
  stone: string;
  wood: string;
  flower: string;
  flower2: string;
  cap: string;
  glow: string;
}

export function drawProp(ctx: CanvasRenderingContext2D, kind: PropKind, seed: number, pal: PropPalette, t = 0): void {
  const p = new Pen(ctx, seed, 1.3, 3.2);
  const r = srand(seed * 31 + 7);
  const R = (a: number, b: number) => a + (b - a) * r();
  switch (kind) {
    case 'capim': {
      const n = 4 + Math.floor(r() * 4);
      for (let i = 0; i < n; i++) {
        const h = R(110, 250), lean = R(-0.5, 0.5), x = R(-40, 40);
        const w = R(9, 16);
        const tip: Pt = [x + lean * h * 0.6, -h];
        const mid: Pt = [x + lean * h * 0.2, -h * 0.55];
        const c = i % 2 ? pal.grass : pal.grass2;
        p.shape([[x - w / 2, 0], [mid[0] - w * 0.4, mid[1]], tip, [mid[0] + w * 0.45, mid[1] + 4], [x + w / 2, 0]], shade(c, R(-0.08, 0.08)), { w: 2 });
      }
      break;
    }
    case 'trevo': {
      const h = R(60, 90);
      p.limb([[0, 0], [R(-6, 6), -h * 0.5], [0, -h]], 5, 4, shade(pal.grass, -0.1));
      for (let i = 0; i < 3; i++) {
        const a = -Math.PI / 2 + (i - 1) * 1.15;
        const lx = Math.cos(a) * 17, ly = -h + Math.sin(a) * 13;
        const leaf: Pt[] = [[0, -h], [lx * 0.6 - 10, ly - 6], [lx - 4, ly - 12], [lx + 10, ly - 4], [lx + 6, ly + 8], [lx * 0.5 + 6, ly + 8]];
        p.shape(leaf, i === 1 ? pal.grass2 : pal.grass, { w: 2 });
        p.line(0, -h, lx, ly, 1.4, 'rgba(255,255,255,0.35)');
      }
      break;
    }
    case 'seixo': {
      const w = R(36, 52), h = R(22, 36);
      const pts: Pt[] = [[-w, 0], [-w * 0.9, -h * 0.6], [-w * 0.4, -h], [w * 0.3, -h * 0.95], [w * 0.95, -h * 0.5], [w, 0]];
      p.shape(p.wob(pts, 2), shade(pal.stone, R(-0.1, 0.1)), { w: 2.4 });
      break;
    }
    case 'cogumelo':
    case 'cogumeloLuz': {
      const luz = kind === 'cogumeloLuz';
      const h = luz ? R(70, 110) : R(110, 170), cw = luz ? R(32, 44) : R(55, 80);
      p.limb([[0, 0], [R(-5, 5), -h * 0.5], [0, -h + 6]], luz ? 12 : 20, luz ? 9 : 15, '#efe2cc');
      const cap: Pt[] = [[-cw, -h + 8], [-cw * 0.85, -h - cw * 0.35], [-cw * 0.35, -h - cw * 0.62], [cw * 0.35, -h - cw * 0.62], [cw * 0.85, -h - cw * 0.35], [cw, -h + 8]];
      const cc = luz ? pal.glow : pal.cap;
      if (luz) glow(ctx, 0, -h - 10, cw * 2.2, cc, 0.55 + Math.sin(t * 2 + seed) * 0.1);
      p.shape(cap, cc, { w: 2.4 });
      p.shape([[-cw, -h + 8], [cw, -h + 8], [cw * 0.7, -h + 14], [-cw * 0.7, -h + 14]], shade('#efe2cc', -0.15), { w: 1.6, flat: true });
      if (!luz) for (let i = 0; i < 4; i++) p.dot(R(-cw * 0.6, cw * 0.6), -h - R(cw * 0.1, cw * 0.45), R(4, 8), '#f8f0e0');
      break;
    }
    case 'flor':
    case 'dente': {
      const h = R(150, 260);
      const sway = R(-14, 14);
      p.limb([[0, 0], [sway * 0.4, -h * 0.5], [sway, -h]], 7, 5, shade(pal.grass, -0.15));
      p.shape([[sway * 0.3, -h * 0.35], [sway * 0.3 - 30, -h * 0.45], [sway * 0.3 - 8, -h * 0.4]], pal.grass, { w: 1.6 });
      if (kind === 'dente') {
        // dente-de-leão em semente: esfera de fiapos
        glow(ctx, sway, -h - 22, 40, '#ffffff', 0.2);
        for (let i = 0; i < 18; i++) {
          const a = (i / 18) * Math.PI * 2;
          p.line(sway, -h - 22, sway + Math.cos(a) * 26, -h - 22 + Math.sin(a) * 26, 1.4, 'rgba(250,245,235,0.8)');
          p.dot(sway + Math.cos(a) * 28, -h - 22 + Math.sin(a) * 28, 2.6, '#f8f4ea');
        }
        p.dot(sway, -h - 22, 5, '#c8b890');
      } else {
        const n = 7 + Math.floor(r() * 4);
        const pc = r() > 0.5 ? pal.flower : pal.flower2;
        for (let i = 0; i < n; i++) {
          const a = (i / n) * Math.PI * 2;
          const px = sway + Math.cos(a) * 20, py = -h + Math.sin(a) * 12;
          p.shape([[sway, -h], [px + Math.cos(a + 0.4) * 10, py + Math.sin(a + 0.4) * 6], [px + Math.cos(a) * 14, py + Math.sin(a) * 9], [px + Math.cos(a - 0.4) * 10, py + Math.sin(a - 0.4) * 6]], shade(pc, R(-0.05, 0.08)), { w: 1.4 });
        }
        p.blob(sway, -h, 11, 8, 0, '#f2c23a', { w: 1.6 });
      }
      break;
    }
    case 'bolota': {
      p.blob(0, -24, 22, 26, 0.1, '#b9853f', { w: 2.2 });
      const cap: Pt[] = [[-25, -34], [-20, -52], [0, -58], [20, -52], [25, -34]];
      p.shape(cap, '#6b4a2a', { w: 2.2 });
      p.limb([[0, -56], [4, -68]], 5, 3, '#5a3a1e');
      break;
    }
    case 'folha': {
      const w = R(60, 80);
      const c = r() > 0.5 ? '#c27a32' : '#a8622a';
      const pts: Pt[] = [[-w, -6], [-w * 0.5, -24], [w * 0.2, -30], [w, -10], [w * 0.4, 4], [-w * 0.5, 2]];
      p.shape(p.wob(pts, 2), c, { w: 2 });
      p.line(-w * 0.9, -8, w * 0.9, -12, 1.6, shade(c, -0.35));
      break;
    }
    case 'graveto': {
      const l = R(90, 120);
      p.limb([[-l, -10], [-l * 0.3, -16], [l * 0.4, -12], [l, -20]], 20, 14, pal.wood);
      p.limb([[-l * 0.2, -16], [-l * 0.05, -40], [l * 0.1, -54]], 8, 4, pal.wood);
      p.shape(p.ell(l * 0.12, -58, 10, 5, -0.5), pal.grass, { w: 1.4 });
      break;
    }
    case 'junco': {
      const n = 3 + Math.floor(r() * 3);
      for (let i = 0; i < n; i++) {
        const x = R(-30, 30), h = R(200, 320), lean = R(-0.12, 0.12);
        p.limb([[x, 0], [x + lean * h * 0.5, -h * 0.5], [x + lean * h, -h]], 7, 4, shade(pal.grass, -0.12 + (i % 2) * 0.08));
        if (r() > 0.4) p.blob(x + lean * h * 0.95, -h * 0.88, 7, 26, lean, '#6b3e22', { w: 1.6 });
      }
      p.shape([[-20, 0], [-60, -120], [-14, -10]], pal.grass2, { w: 1.6 });
      break;
    }
    case 'roseira': {
      const h = R(220, 300);
      p.limb([[0, 0], [R(-14, 14), -h * 0.45], [R(-10, 10), -h]], 11, 7, '#4a6a32');
      for (let i = 1; i < 6; i++) {
        const y = -h * (i / 6), s = i % 2 ? 1 : -1;
        p.shape([[s * 4, y], [s * 16, y - 6], [s * 4, y - 8]], '#6a3a2a', { w: 1.2 });
      }
      p.shape([[0, -h * 0.55], [42, -h * 0.62], [16, -h * 0.5]], pal.grass, { w: 1.4 });
      const rc = pal.flower;
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2;
        p.blob(Math.cos(a) * 16, -h - 18 + Math.sin(a) * 12, 18, 14, a, shade(rc, i % 2 ? -0.08 : 0.05), { w: 1.6 });
      }
      p.blob(0, -h - 20, 14, 12, 0, shade(rc, -0.2), { w: 1.6 });
      break;
    }
    case 'espinheiro': {
      for (let i = 0; i < 5; i++) {
        const a = -Math.PI / 2 + R(-0.9, 0.9);
        const l = R(80, 140);
        const pts: Pt[] = [[0, 0], [Math.cos(a) * l * 0.5 + R(-10, 10), Math.sin(a) * l * 0.5], [Math.cos(a) * l, Math.sin(a) * l]];
        p.limb(pts, 8, 3, '#5a3a2a');
        for (let k = 0.3; k < 1; k += 0.25) {
          const x = Math.cos(a) * l * k, y = Math.sin(a) * l * k;
          p.shape([[x, y], [x + 10, y - 4], [x, y - 5]], '#3a2218', { w: 1, flat: true });
        }
      }
      break;
    }
    case 'tampinha': {
      const w = R(40, 50);
      p.shape([[-w, 0], [-w * 0.95, -32], [w * 0.95, -32], [w, 0]], '#c83a2a', { w: 2.2 });
      for (let x = -w + 6; x < w; x += 10) p.line(x, -2, x, -30, 1.6, 'rgba(60,10,10,0.5)');
      p.shape(p.ell(0, -32, w * 0.95, 8, 0, 12), '#e8e0d0', { w: 1.6 });
      break;
    }
    case 'prego': {
      const h = R(150, 200), lean = R(-0.25, 0.25);
      p.limb([[0, 0], [lean * h, -h]], 10, 12, '#8a9098');
      p.blob(lean * h, -h - 4, 26, 7, lean, '#9aa0a8', { w: 2 });
      p.dot(lean * h * 0.4, -h * 0.4, 6, '#b8562e');
      break;
    }
    case 'parafuso': {
      const h = R(90, 120);
      p.shape([[-12, 0], [-12, -h], [12, -h], [12, 0]], '#a0a6ae', { w: 2 });
      for (let y = -10; y > -h; y -= 14) p.line(-12, y, 12, y - 7, 2, 'rgba(30,30,40,0.5)');
      p.shape([[-26, -h], [-22, -h - 18], [22, -h - 18], [26, -h]], '#b0b6be', { w: 2 });
      break;
    }
    case 'casaToco': {
      // casinha em toco de árvore com janela acesa
      const w = 140, h = 220;
      const trunk: Pt[] = [[-w, 0], [-w * 0.92, -h * 0.5], [-w * 0.85, -h], [w * 0.85, -h], [w * 0.92, -h * 0.5], [w, 0], [w * 0.5, 8], [-w * 0.5, 8]];
      p.shape(trunk, pal.wood, { w: 3 });
      for (let i = 0; i < 6; i++) p.line(-w * 0.8 + i * w * 0.32, -h * 0.95, -w * 0.82 + i * w * 0.33, -10, 1.6, 'rgba(40,20,10,0.35)');
      // telhado de cogumelo/folha
      p.shape([[-w * 1.2, -h + 10], [-w * 0.6, -h - 80], [0, -h - 110], [w * 0.6, -h - 80], [w * 1.2, -h + 10]], pal.cap, { w: 3 });
      for (let i = 0; i < 5; i++) p.dot(R(-w * 0.7, w * 0.7), -h - R(20, 80), R(8, 14), '#f4ead8');
      // porta e janela
      p.shape([[-30, 0], [-30, -90], [0, -110], [30, -90], [30, 0]], '#5a3420', { w: 2.4 });
      p.dot(18, -45, 4, '#e8c060');
      glow(ctx, 70, -140, 70, '#ffcf6a', 0.55 + Math.sin(t * 1.6 + seed) * 0.08);
      p.shape([[50, -120], [50, -160], [90, -160], [90, -120]], '#ffd77a', { w: 2.4, flat: true });
      p.line(70, -120, 70, -160, 2, '#5a3420');
      p.line(50, -140, 90, -140, 2, '#5a3420');
      // chaminé fumegando
      p.shape([[-80, -h - 40], [-80, -h - 110], [-56, -h - 110], [-56, -h - 50]], shade(pal.stone, -0.1), { w: 2 });
      break;
    }
    case 'concha': {
      // loja do caracol: concha enorme com toldo
      const w = 120;
      p.blob(0, -110, w, 100, 0.1, '#d8a870', { w: 3 });
      const sp: Pt[] = [];
      for (let i = 0; i < 26; i++) {
        const a = i * 0.42, rr = 90 - i * 3.3;
        sp.push([Math.cos(a) * rr, -110 + Math.sin(a) * rr * 0.85]);
      }
      p.stroke(sp, false, 4, '#8a5a3a');
      p.shape([[-w * 1.1, -40], [-w * 0.9, -90], [w * 0.9, -90], [w * 1.1, -40]], '#c8483a', { w: 2.4 });
      for (let i = 0; i < 5; i++) p.shape([[-w * 0.9 + i * w * 0.45, -40], [-w * 0.9 + i * w * 0.45 + w * 0.22, -40], [-w * 0.9 + i * w * 0.45 + w * 0.11, -24]], i % 2 ? '#f0e0c8' : '#c8483a', { w: 1.4, flat: true });
      p.shape([[-w * 0.8, 0], [-w * 0.8, -36], [w * 0.8, -36], [w * 0.8, 0]], pal.wood, { w: 2.4 });
      for (let i = 0; i < 4; i++) p.blob(-w * 0.55 + i * w * 0.36, -46, 10, 10, 0, ['#f4b840', '#9fe0f4', '#e86a8a', '#7fcf5a'][i], { w: 1.4, light: 0.6 });
      break;
    }
    case 'lanterna': {
      const h = 170;
      p.limb([[0, 0], [0, -h]], 8, 6, pal.wood);
      p.limb([[0, -h], [24, -h - 6], [34, -h + 8]], 5, 4, pal.wood);
      glow(ctx, 34, -h + 30, 80, '#ffd77a', 0.6 + Math.sin(t * 3 + seed) * 0.1);
      p.blob(34, -h + 30, 14, 18, 0, '#ffe8a0', { w: 2, light: 0.6 });
      p.dot(34, -h + 30, 6, '#fff8d8');
      break;
    }
    case 'teia': {
      const cx = 0, cy = -150, rr = 120;
      const spokes = 9;
      const ends: Pt[] = [];
      for (let i = 0; i < spokes; i++) {
        const a = (i / spokes) * Math.PI * 2 + 0.2;
        ends.push([cx + Math.cos(a) * rr * R(0.85, 1.1), cy + Math.sin(a) * rr * R(0.85, 1.1)]);
      }
      ctx.globalAlpha *= 0.75;
      for (const e of ends) p.line(cx, cy, e[0], e[1], 1.6, 'rgba(235,245,255,0.8)');
      for (let k = 1; k <= 5; k++) {
        const ring = ends.map(([x, y]) => [cx + (x - cx) * k / 5.4, cy + (y - cy) * k / 5.4] as Pt);
        p.stroke(ring, true, 1.2, 'rgba(235,245,255,0.75)');
      }
      ctx.globalAlpha /= 0.75;
      for (let i = 0; i < 6; i++) p.dot(cx + R(-80, 80), cy + R(-80, 80), 3, '#e8f8ff');
      break;
    }
    case 'gota': {
      glow(ctx, 0, -24, 40, '#e8f8ff', 0.35);
      ctx.globalAlpha *= 0.85;
      p.shape([[0, -50], [20, -18], [16, -4], [0, 0], [-16, -4], [-20, -18]], '#9fd8ec', { w: 2 });
      ctx.globalAlpha /= 0.85;
      p.dot(-6, -22, 5, '#ffffff');
      break;
    }
    case 'raiz': {
      const l = 150;
      p.limb([[-l, 0], [-l * 0.5, -110], [l * 0.2, -130], [l, 0]], 34, 20, pal.wood);
      p.limb([[-l * 0.3, -100], [-l * 0.5, -40], [-l * 0.62, 0]], 16, 10, shade(pal.wood, -0.1));
      p.shape(p.ell(-l * 0.1, -140, 30, 10, 0.2), '#5a8a3a', { w: 1.6 });
      break;
    }
    case 'musgo': {
      for (let i = 0; i < 6; i++) p.blob(R(-60, 60), -R(6, 20), R(18, 30), R(10, 16), 0, shade(pal.grass2, R(-0.15, 0.05)), { w: 1.6 });
      break;
    }
    case 'tabua': {
      const l = 150;
      p.shape([[-l, 0], [-l, -40], [l, -44], [l, -4]], pal.wood, { w: 2.4 });
      for (let i = 0; i < 4; i++) p.line(-l + 10, -10 - i * 9, l - 10, -12 - i * 9, 1.4, 'rgba(40,20,10,0.35)');
      p.dot(-l + 22, -22, 5, '#5a5a62');
      p.dot(l - 22, -24, 5, '#5a5a62');
      break;
    }
    case 'fogueira': {
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI;
        p.limb([[Math.cos(a) * 50, 0], [Math.cos(a) * 12, -50]], 12, 9, pal.wood);
      }
      for (let i = 0; i < 7; i++) p.blob(-54 + i * 18, -4, 12, 9, 0, pal.stone, { w: 1.6 });
      glow(ctx, 0, -60, 120, '#ff9a3c', 0.6 + Math.sin(t * 9) * 0.1);
      const fl = (k: number, c: string, s: number) => {
        const w = 30 * s, h = (90 + Math.sin(t * 11 + k) * 12) * s;
        p.shape([[-w, -10], [-w * 0.6, -h * 0.5], [Math.sin(t * 7 + k) * 8, -h], [w * 0.6, -h * 0.55], [w, -10]], c, { w: 1, flat: true });
      };
      fl(0, '#e8502a', 1);
      fl(1, '#ff9a3c', 0.75);
      fl(2, '#ffe08a', 0.45);
      break;
    }
    case 'placa': {
      p.limb([[0, 0], [0, -120]], 9, 8, pal.wood);
      p.shape([[-50, -100], [-50, -140], [40, -140], [58, -120], [40, -100]], shade(pal.wood, 0.1), { w: 2.4 });
      p.line(-36, -120, 30, -120, 2, 'rgba(40,20,10,0.5)');
      break;
    }
    case 'barril': {
      // dedal dos Gigantes virado barril
      p.shape([[-44, 0], [-40, -110], [40, -110], [44, 0]], '#b8b8c0', { w: 2.4 });
      for (let y = -12; y > -100; y -= 14) for (let x = -34; x < 36; x += 12) p.dot(x + ((y / 14) % 2 ? 6 : 0), y, 3, '#7a7a84');
      break;
    }
  }
  void mixHex;
}

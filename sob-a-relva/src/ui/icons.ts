// Ícones pintados (mesmo pincel facetado dos personagens) para nós do mapa e regiões.
import type { NodeType } from '../game/mapgen.ts';
import { Pen } from '../render/sketch.ts';
import type { Pt } from '../render/sketch.ts';

export function nodeIcon(type: NodeType | 'regiao' | 'bloqueado', size = 64, seed = 1): HTMLCanvasElement {
  const dpr = Math.min(2, devicePixelRatio || 1);
  const c = document.createElement('canvas');
  c.width = c.height = Math.round(size * dpr);
  c.style.width = c.style.height = size + 'px';
  const ctx = c.getContext('2d')!;
  ctx.scale((size * dpr) / 100, (size * dpr) / 100);
  ctx.translate(50, 54);
  const p = new Pen(ctx, seed, 0.8, 4);
  drawNode(p, ctx, type);
  return c;
}

function drawNode(p: Pen, ctx: CanvasRenderingContext2D, type: NodeType | 'regiao' | 'bloqueado'): void {
  switch (type) {
    case 'combate': {
      // dois gravetos cruzados
      p.limb([[-28, 26], [0, 0], [26, -30]], 7, 5, '#a8743e');
      p.limb([[28, 26], [0, 0], [-26, -30]], 7, 5, '#8a5a2e');
      p.blob(-26, -30, 6, 6, 0, '#c89a5a');
      p.blob(26, -30, 6, 6, 0, '#c89a5a');
      break;
    }
    case 'elite': {
      p.blob(0, 6, 26, 24, 0, '#a8302a');
      p.shape([[-18, -10], [-30, -40], [-8, -18]], '#e8d8b0');
      p.shape([[18, -10], [30, -40], [8, -18]], '#e8d8b0');
      p.dot(-9, 4, 6, '#1a0a0a');
      p.dot(9, 4, 6, '#1a0a0a');
      p.dot(-8, 3, 2, '#ffd06a');
      p.dot(10, 3, 2, '#ffd06a');
      break;
    }
    case 'chefe': {
      p.blob(0, 10, 30, 26, 0, '#6a1a2a');
      p.shape([[-28, -8], [-30, -38], [-15, -22], [0, -42], [15, -22], [30, -38], [28, -8]], '#f0b54a');
      p.dot(-11, 10, 7, '#1a0a0a');
      p.dot(11, 10, 7, '#1a0a0a');
      p.dot(-10, 9, 2.5, '#ff6a4a');
      p.dot(12, 9, 2.5, '#ff6a4a');
      break;
    }
    case 'tesouro': {
      // bolota (semente) dourada
      p.blob(0, 10, 22, 26, 0, '#c8862a');
      p.blob(0, -14, 26, 12, 0, '#6a4426');
      p.line(0, -26, 4, -38, 4, '#4a2e1a');
      p.dot(-8, 6, 4, '#ffe8a0');
      break;
    }
    case 'mercador': {
      // concha de caracol com espiral
      p.blob(0, 4, 30, 28, 0, '#d8a46a');
      const sp: Pt[] = [];
      for (let i = 0; i < 26; i++) {
        const a = i * 0.45, r = 24 - i * 0.85;
        sp.push([Math.cos(a) * r, 4 + Math.sin(a) * r * 0.92]);
      }
      p.brush(sp, 4, 1.5, '#7a4a2a');
      break;
    }
    case 'fogueira': {
      p.limb([[-24, 30], [24, 18]], 6, 6, '#6a4426');
      p.limb([[24, 30], [-24, 18]], 6, 6, '#7a4e2e');
      p.shape([[-20, 18], [-22, -6], [-8, -18], [-6, -40], [8, -20], [18, -28], [22, 0], [20, 18]], '#e8602a');
      p.shape([[-10, 18], [-10, 0], [0, -16], [8, -4], [10, 18]], '#ffd06a');
      break;
    }
    case 'evento': {
      ctx.save();
      ctx.font = "88px 'Bebas Neue'";
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.lineWidth = 8;
      ctx.strokeStyle = '#1a0e14';
      ctx.strokeText('?', 0, 6);
      ctx.fillStyle = '#b78ae8';
      ctx.fillText('?', 0, 6);
      ctx.restore();
      break;
    }
    case 'inicio': {
      p.limb([[-14, 34], [-14, -38]], 5, 4, '#7a4e2e');
      p.shape([[-12, -36], [28, -24], [-12, -8]], '#5ad8c8');
      break;
    }
    case 'regiao': {
      p.shape([[0, -40], [34, -6], [20, 34], [-20, 34], [-34, -6]], '#f0b54a');
      break;
    }
    case 'bloqueado': {
      p.blob(0, 12, 26, 22, 0, '#5a4a50');
      p.brush([[-14, -2], [-14, -22], [0, -32], [14, -22], [14, -2]], 7, 7, '#3a2e34');
      p.dot(0, 10, 5, '#1a1014');
      break;
    }
  }
}

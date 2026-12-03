// Equipamentos desenhados à mão — visíveis no corpo do inseto e reaproveitados como ícones.
import { shade } from '../core/color.ts';
import type { ItemLook, NaturalKind, WeaponType } from '../data/types.ts';
import type { Pen, Pt } from './sketch.ts';

export function glow(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, color: string, a = 0.55): void {
  const g = ctx.createRadialGradient(x, y, 0, x, y, r);
  g.addColorStop(0, color);
  g.addColorStop(1, 'rgba(0,0,0,0)');
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  ctx.globalAlpha *= a;
  ctx.fillStyle = g;
  ctx.beginPath();
  ctx.arc(x, y, r, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
}

function poly(p: Pen, pts: Pt[], color: string, w?: number): void {
  p.shape(p.wob(pts, 0.6), color, { w });
}

// ---------------------------------------------------------------- armas
/** Desenha a arma com o cabo na origem, apontando para cima (-y). */
export function drawWeapon(p: Pen, L: ItemLook, type: WeaponType | undefined, x: number, y: number, angle: number, t = 0, scale = 1): void {
  const ctx = p.ctx;
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(angle);
  if (scale !== 1) ctx.scale(scale, scale);
  const c1 = p.col(L.c1), c2 = p.col(L.c2), c3 = p.col(L.c3 ?? shade(L.c1, -0.3));
  const handle = (len: number, w: number, col = c1) => p.limb([[0, 7], [p.jit(0.4), -len * 0.5], [0, -len]], w, w * 0.85, col);
  switch (type) {
    case 'clava': {
      if (L.shape === 'graveto') {
        p.limb([[0, 8], [1, -10], [-1, -24], [1.5, -34]], 4.6, 6.4, c1);
        p.dot(-1, -16, 1.6, shade(L.c1, -0.35));
        p.dot(2, -27, 1.8, shade(L.c1, -0.35));
        const leaf = p.ell(7, -36, 5.5, 2.6, -0.6);
        p.shape(leaf, c2, { w: 1.4 });
      } else if (L.shape === 'bolota') {
        handle(22, 3.8);
        p.blob(0, -31, 8.5, 10.5, 0, c2, { w: 2 });
        const cap = p.ell(0, -40, 9.5, 5, 0);
        p.shape(cap, c3, { w: 2 });
        p.line(0, -45, 1.5, -49, 1.8);
      } else if (L.shape === 'seixo') {
        handle(24, 3.8);
        p.blob(0, -32, 12, 8.5, 0.15, c2, { w: 2 });
        p.line(-5, -28, 5, -36, 1.4, p.col(L.c3 ?? '#c9b98a'));
        p.line(-5, -36, 5, -28, 1.4, p.col(L.c3 ?? '#c9b98a'));
      } else if (L.shape === 'pinha') {
        handle(20, 3.8);
        p.blob(0, -33, 9, 13, 0, c2, { w: 2 });
        for (let r = 0; r < 4; r++) for (let k = -1; k <= 1; k++) {
          const sc = p.ell(k * 4.5 + (r % 2) * 2, -42 + r * 6, 3, 2.2, 0, 8);
          p.shape(sc, c3, { w: 1, second: false });
        }
      } else {
        // osso
        p.limb([[0, 8], [0, -34]], 5, 5, c1);
        p.blob(-3, -37, 4.5, 4.5, 0, c1, { w: 1.8, hatch: false });
        p.blob(3, -37, 4.5, 4.5, 0, c1, { w: 1.8, hatch: false });
        if (L.glow) glow(ctx, 0, -30, 18, L.glow, 0.35 + Math.sin(t * 3) * 0.1);
      }
      break;
    }
    case 'espinho': {
      p.limb([[0, 7], [0, -4]], 4.2, 4.2, p.col('#6b4a2a'));
      if (L.shape === 'espinho') poly(p, [[-3.5, -3], [3.5, -3], [2.5, -14], [6, -30], [-1, -16]], c1);
      else if (L.shape === 'vidro') {
        ctx.globalAlpha *= 0.85;
        poly(p, [[-4, -3], [4, -3], [5, -16], [1, -34], [-4, -18]], c2);
        ctx.globalAlpha /= 0.85;
        p.line(-1, -8, 1, -26, 1.2, 'rgba(255,255,255,0.8)');
      } else if (L.shape === 'agulha') {
        p.limb([[0, -3], [0.5, -22], [1, -42]], 3, 0.8, c1);
      } else if (L.shape === 'alfinete') {
        p.blob(0, 6, 4.5, 4.5, 0, p.col(L.c3 ?? '#b04a3a'), { w: 1.8, hatch: false });
        p.limb([[0, 2], [0, -24], [0, -44]], 2.6, 1, c1);
        p.dot(0.5, -16, 1.2, c2);
        p.dot(-0.5, -28, 1, c2);
      } else {
        ctx.globalAlpha *= 0.9;
        poly(p, [[-4.5, -3], [4.5, -3], [6, -20], [0, -38], [-5, -22]], c1);
        ctx.globalAlpha /= 0.9;
        p.line(-2, -10, 2, -28, 1.6, '#ffffff');
        if (L.glow) glow(ctx, 0, -22, 16, L.glow, 0.3 + Math.sin(t * 4) * 0.15);
      }
      break;
    }
    case 'cajado': {
      p.limb([[0, 22], [p.jit(), 0], [p.jit(), -24], [0, -46]], 3.6, 3.2, c1);
      if (L.shape === 'raiz') {
        p.limb([[0, -46], [-5, -52], [-2, -58], [4, -55]], 3, 2, c1);
        p.shape(p.ell(6, -52, 4, 2, -0.8), c2, { w: 1.2 });
      } else if (L.shape === 'dente') {
        for (let i = 0; i < 14; i++) {
          const a = (i / 14) * Math.PI * 2;
          p.line(0, -54, Math.cos(a) * 9, -54 + Math.sin(a) * 9, 1, p.col('#c8c0a8'));
          p.dot(Math.cos(a) * 9.5, -54 + Math.sin(a) * 9.5, 1.5, c2);
        }
        p.dot(0, -54, 2.5, p.col('#8a7a4a'));
      } else if (L.shape === 'samambaia') {
        const spiral: Pt[] = [];
        for (let i = 0; i < 18; i++) {
          const a = i * 0.45;
          const r = 9 - i * 0.45;
          spiral.push([Math.cos(a) * r + 2, -54 + Math.sin(a) * r]);
        }
        p.limb(spiral, 3.4, 1.6, c2);
      } else if (L.shape === 'gota') {
        p.limb([[0, -46], [-6, -50], [-4, -56]], 2.4, 1.6, c1);
        p.limb([[0, -46], [6, -50], [4, -56]], 2.4, 1.6, c1);
        if (L.glow) glow(ctx, 0, -55, 16, L.glow, 0.45 + Math.sin(t * 3) * 0.15);
        p.blob(0, -55, 5.5, 6.5, 0, c2, { w: 1.6, hatch: false, light: 0.6 });
      } else {
        p.limb([[0, -46], [-7, -52], [-5, -60]], 3, 1.8, c1);
        p.limb([[0, -46], [7, -54], [3, -61]], 3, 1.8, c1);
        if (L.glow) glow(ctx, 0, -58, 18, L.glow, 0.5);
        for (let i = 0; i < 5; i++) {
          const a = (i / 5) * Math.PI * 2 + t * 0.3;
          p.shape(p.ell(Math.cos(a) * 4, -58 + Math.sin(a) * 4, 3.6, 2.2, a, 8), c2, { w: 1, second: false });
        }
        p.dot(0, -58, 2, p.col('#f6e06a'));
      }
      break;
    }
    case 'fuso': {
      if (L.shape === 'carretel') {
        handle(10, 2.6);
        p.blob(0, -18, 8, 3, 0, c1, { w: 1.6, hatch: false });
        p.shape(p.wob([[-6, -18], [6, -18], [6, -32], [-6, -32]]), c2, { w: 1.6 });
        for (let i = 0; i < 4; i++) p.line(-6, -21 - i * 3, 6, -21 - i * 3, 0.8, p.col(shade(L.c2, -0.3)));
        p.blob(0, -32, 8, 3, 0, c1, { w: 1.6, hatch: false });
      } else if (L.shape === 'costura') {
        p.limb([[0, 6], [0, -20], [0, -46]], 2.6, 0.7, c1);
        p.stroke(p.ell(0, -40, 1.3, 3, 0, 8), true, 1.2);
        p.stroke(p.wob([[0, -40], [8, -34], [5, -20], [12, -8], [8, 6]]), false, 1.4, c2);
      } else {
        p.limb([[0, 8], [0, -14], [0, -36]], 2.4, 1.6, c1);
        p.blob(0, -18, 6, 10, 0, c2, { w: 1.8, hatch: false, light: 0.4 });
        for (let i = 0; i < 4; i++) p.line(-5, -12 - i * 4, 5, -14 - i * 4, 0.8, 'rgba(60,40,30,0.4)');
        if (L.glow) glow(ctx, 0, -18, 16, L.glow, 0.4 + Math.sin(t * 2) * 0.1);
      }
      break;
    }
    case 'arco': {
      // arco vertical, empunhado no meio
      const h = 30;
      const bow: Pt[] = [[1, h], [8, h * 0.55], [10, 0], [8, -h * 0.55], [1, -h]];
      if (L.shape === 'grampo') {
        p.limb(bow, 2.2, 2.2, c1);
      } else {
        p.limb(bow, 4.2, 2.2, c1);
        if (L.shape === 'pena') for (let i = -3; i <= 3; i++) p.line(9, i * 7, 14, i * 7 - 4, 1, p.col(L.c2));
      }
      p.stroke([[1, h], [-1, 0], [1, -h]], false, 1, p.col(L.c2 === L.c1 ? '#e8e0c8' : L.shape === 'pena' ? (L.c3 ?? '#e8e0c8') : L.c2));
      p.limb([[6, -4], [6, 4]], 4.5, 4.5, p.col('#6b4a2a'));
      if (L.glow) glow(ctx, 6, 0, 22, L.glow, 0.3);
      break;
    }
    case 'frasco': {
      if (L.shape === 'semente') {
        p.blob(0, -8, 7, 9, 0.2, c1, { w: 2 });
        p.dot(0, -17, 3, c2);
        for (let i = 0; i < 3; i++) p.dot(-3 + i * 3 + Math.sin(t * 3 + i) * 1.5, -21 - i * 2 - ((t * 6 + i * 2) % 6), 1.6, c2);
      } else if (L.shape === 'tampinha') {
        p.shape(p.wob([[-9, -2], [9, -2], [8, -10], [-8, -10]]), c1, { w: 1.8 });
        for (let i = -8; i <= 8; i += 4) p.line(i, -2, i, 1, 1.2);
        if (L.glow) glow(ctx, 0, -12, 14, L.glow, 0.5);
        for (let i = 0; i < 3; i++) p.dot(-4 + i * 4, -12 - ((t * 9 + i * 3) % 7), 1.8, c2);
      } else if (L.shape === 'lanterna') {
        p.line(0, -24, 0, -18, 1.4);
        if (L.glow) glow(ctx, 0, -9, 20, L.glow, 0.55 + Math.sin(t * 5) * 0.2);
        ctx.globalAlpha *= 0.75;
        p.blob(0, -9, 7, 9, 0, '#e8f0e0', { w: 1.8, hatch: false, light: 0.5 });
        ctx.globalAlpha /= 0.75;
        p.dot(0, -9, 3, c2);
      } else {
        if (L.glow) glow(ctx, 0, -9, 16, L.glow, 0.45 + Math.sin(t * 3) * 0.12);
        ctx.globalAlpha *= L.shape === 'ambar' ? 0.92 : 0.8;
        p.shape(p.wob([[0, -22], [6, -12], [7, -4], [0, 1], [-7, -4], [-6, -12]]), c1, { w: 1.8 });
        ctx.globalAlpha /= L.shape === 'ambar' ? 0.92 : 0.8;
        p.dot(-2, -9, 2.2, c2);
      }
      break;
    }
    case 'po': {
      // bolsinha de pétala amarrada, com o pó escapando
      if (L.glow) glow(ctx, 0, -14, 20, L.glow, 0.45 + Math.sin(t * 3) * 0.12);
      p.shape(p.wob([[-9, -4], [-11, -14], [-6, -22], [6, -22], [11, -14], [9, -4], [0, 1]], 0.4), c1, { w: 1.8 });
      p.limb([[-6, -22], [0, -24], [6, -22]], 2.4, 2.4, c3);
      p.shape(p.wob([[-4, -24], [-7, -31], [0, -28], [7, -31], [4, -24]], 0.3), shade(L.c1, 0.15), { w: 1.4 });
      for (let i = 0; i < 6; i++) {
        const a = t * 1.5 + i * 1.05;
        const r = 8 + ((t * 9 + i * 5) % 12);
        diamond(ctx, Math.cos(a) * r * 0.7, -30 - ((t * 14 + i * 7) % 18), 1.6 + (i % 3) * 0.6, p.col(L.c2));
      }
      break;
    }
    default:
      break;
  }
  ctx.restore();
}

function diamond(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, color: string): void {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.moveTo(x, y - r * 1.4);
  ctx.lineTo(x + r, y);
  ctx.lineTo(x, y + r * 1.4);
  ctx.lineTo(x - r, y);
  ctx.closePath();
  ctx.fill();
}

// ---------------------------------------------------------------- peças naturais (exclusivas de espécie)
type NatLook = ItemLook & { natural?: NaturalKind };

/** Besouro: capa/ponta encaixada no chifre (base → ponta). */
export function drawHornSheath(p: Pen, L: NatLook, base: Pt, tip: Pt, hr: number, t = 0): void {
  const ctx = p.ctx;
  const dx = tip[0] - base[0], dy = tip[1] - base[1];
  const len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len, ny = dx / len;
  const w = hr * 0.34;
  const at = (k: number, side: number, ww = w): Pt => [base[0] + dx * k + nx * side * ww, base[1] + dy * k + ny * side * ww];
  const c1 = L.c1, c2 = L.c2;
  switch (L.shape) {
    case 'quartzo': {
      const pts: Pt[] = [at(0.1, -1), at(0.45, -1.1), [tip[0] + dx / len * 9, tip[1] + dy / len * 9], at(0.45, 1.1), at(0.1, 1)];
      ctx.globalAlpha *= 0.9;
      p.shape(pts, c1, { w: 1.6 });
      ctx.globalAlpha /= 0.9;
      p.line(at(0.2, 0)[0], at(0.2, 0)[1], tip[0], tip[1], 1.2, p.col(c2));
      glow(ctx, tip[0], tip[1], hr * 0.7, '#f0e8ff', 0.35);
      break;
    }
    case 'prego': {
      p.limb([at(0, 0), at(0.7, 0), [tip[0] + dx / len * 8, tip[1] + dy / len * 8]], w * 1.1, w * 0.2, c1);
      p.blob(at(0, 0)[0], at(0, 0)[1], w * 1.3, w * 0.6, Math.atan2(dy, dx) + Math.PI / 2, c1, { w: 1.4 });
      for (let k = 0.2; k < 0.8; k += 0.22) p.dot(at(k, 0.4)[0], at(k, 0.4)[1], 1.3, c2);
      break;
    }
    case 'solar': {
      glow(ctx, tip[0], tip[1], hr * 1.3, L.glow ?? c2, 0.4 + Math.sin(t * 2.5) * 0.12);
      const pts: Pt[] = [at(-0.05, -1.25), at(0.5, -1.0), [tip[0] + dx / len * 6, tip[1] + dy / len * 6], at(0.5, 1.0), at(-0.05, 1.25)];
      p.shape(pts, c1, { w: 1.6 });
      p.line(at(0.1, -0.2)[0], at(0.1, -0.2)[1], at(0.8, -0.2)[0], at(0.8, -0.2)[1], 1.4, p.col(c2));
      break;
    }
    default: {
      // bainha de casca de noz: cobre a metade de cima com sulcos
      const pts: Pt[] = [at(0, -1.3), at(0.55, -1.1), [tip[0] + dx / len * 3, tip[1] + dy / len * 3], at(0.55, 1.1), at(0, 1.3)];
      p.shape(pts, c1, { w: 1.6 });
      for (let k = 0.15; k < 0.8; k += 0.2) p.line(at(k, -1)[0], at(k, -1)[1], at(k + 0.08, 1)[0], at(k + 0.08, 1)[1], 1, p.col(c2));
    }
  }
}

/** Formiga: capas nas mandíbulas (cada mandíbula = 3 pontos). */
export function drawFangs(p: Pen, L: NatLook, mands: Pt[][], t = 0): void {
  const ctx = p.ctx;
  for (const m of mands) {
    const [a, b, c] = m;
    const dx = c[0] - a[0], dy = c[1] - a[1];
    const len = Math.hypot(dx, dy) || 1;
    const ux = dx / len, uy = dy / len;
    const nx = -uy, ny = ux;
    const tip: Pt = [c[0] + ux * 4, c[1] + uy * 4];
    switch (L.shape) {
      case 'caco':
        ctx.globalAlpha *= 0.85;
        p.shape([[b[0] + nx * 2.5, b[1] + ny * 2.5], tip, [b[0] - nx * 2.5, b[1] - ny * 2.5]], L.c1, { w: 1.2 });
        ctx.globalAlpha /= 0.85;
        p.line(b[0], b[1], tip[0], tip[1], 0.9, p.col(L.c2));
        break;
      case 'serra': {
        p.shape([[a[0] + nx * 2.5, a[1] + ny * 2.5], tip, [a[0] - nx * 2.5, a[1] - ny * 2.5]], L.c1, { w: 1.2 });
        for (let k = 0.25; k < 0.95; k += 0.22) {
          const px = a[0] + dx * k, py = a[1] + dy * k;
          p.shape([[px - nx * 2, py - ny * 2], [px - nx * 4.5 + ux * 1.5, py - ny * 4.5 + uy * 1.5], [px - nx * 2 + ux * 3, py - ny * 2 + uy * 3]], L.c2, { w: 0.8, flat: true });
        }
        break;
      }
      case 'ambar':
        glow(ctx, tip[0], tip[1], 9, L.glow ?? L.c2, 0.4 + Math.sin(t * 3) * 0.1);
        p.shape([[b[0] + nx * 3, b[1] + ny * 3], [tip[0] + ux * 2, tip[1] + uy * 2], [b[0] - nx * 3, b[1] - ny * 3]], L.c1, { w: 1.2 });
        break;
      default:
        p.shape([[b[0] + nx * 2, b[1] + ny * 2], [tip[0] + ux * 3, tip[1] + uy * 3], [b[0] - nx * 2, b[1] - ny * 2]], L.c1, { w: 1.2 });
    }
  }
}

/** Louva-a-deus: lâmina presa ao antebraço raptorial. */
export function drawScytheBlade(p: Pen, L: NatLook, elbow: Pt, mid: Pt, claw: Pt, t = 0): void {
  const ctx = p.ctx;
  const dx = claw[0] - elbow[0], dy = claw[1] - elbow[1];
  const len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len, ny = dx / len;
  // lado de "baixo" do antebraço (gume)
  const s = ny > 0 ? 1 : -1;
  const at = (k: number, off: number): Pt => [elbow[0] + dx * k + nx * off * s, elbow[1] + dy * k + ny * off * s];
  switch (L.shape) {
    case 'lua': {
      const pts: Pt[] = [];
      for (let i = 0; i <= 6; i++) pts.push(at(0.05 + i * 0.16, 3 + Math.sin((i / 6) * Math.PI) * 9));
      for (let i = 6; i >= 0; i--) pts.push(at(0.05 + i * 0.16, 2 + Math.sin((i / 6) * Math.PI) * 4));
      p.shape(pts, L.c1, { w: 1.4 });
      break;
    }
    case 'espelho': {
      glow(ctx, mid[0], mid[1], 18, L.glow ?? L.c2, 0.3 + Math.sin(t * 4) * 0.12);
      p.shape([at(0.0, 2), at(0.5, 9), at(1.15, 3), at(0.6, 2)], L.c1, { w: 1.4 });
      p.line(at(0.15, 4)[0], at(0.15, 4)[1], at(0.9, 4)[0], at(0.9, 4)[1], 1.3, '#ffffff');
      break;
    }
    case 'vidro': {
      ctx.globalAlpha *= 0.85;
      for (let i = 0; i < 4; i++) {
        const k = 0.1 + i * 0.22;
        p.shape([at(k, 2), at(k + 0.08, 8 + (i % 2) * 2), at(k + 0.18, 2)], L.c1, { w: 1 });
      }
      ctx.globalAlpha /= 0.85;
      break;
    }
    default:
      p.shape([at(0, 2), at(0.45, 7), at(1.1, 2.5), at(0.5, 2)], L.c1, { w: 1.3 });
      p.line(at(0.1, 3)[0], at(0.1, 3)[1], at(0.95, 3)[0], at(0.95, 3)[1], 0.9, p.col(L.c2));
  }
  void mid;
}

/** Mariposa/Borboleta: ornato sobre a asa (já recortada pelo chamador). */
export function drawWingOrnament(p: Pen, L: NatLook, P: Pt[], fore: boolean, t = 0): void {
  const ctx = p.ctx;
  let cx = 0, cy = 0;
  for (const q of P) {
    cx += q[0];
    cy += q[1];
  }
  cx /= P.length;
  cy /= P.length;
  ctx.save();
  p.path(P);
  ctx.clip();
  switch (L.shape) {
    case 'ocelos': {
      const r = fore ? 8 : 6;
      const x = cx - 4, y = fore ? cy - 10 : cy + 2;
      p.blob(x, y, r, r, 0, L.c2, { w: 1 });
      p.dot(x, y, r * 0.5, L.c1);
      p.dot(x - r * 0.2, y - r * 0.25, r * 0.18, L.c3 ?? '#ffffff');
      break;
    }
    case 'orvalho':
      for (let i = 0; i < 6; i++) {
        const a = i * 1.7, r = 6 + (i % 3) * 7;
        const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r;
        ctx.globalAlpha = 0.85;
        p.blob(x, y, 2.6, 2.6, 0, L.c1, { w: 0.8, light: 0.6 });
        glow(ctx, x, y, 6, L.glow ?? '#ffffff', 0.3 + Math.sin(t * 3 + i) * 0.15);
      }
      break;
    case 'aurora': {
      const k = (Math.sin(t * 1.2) + 1) / 2;
      ctx.globalAlpha = 0.45;
      ctx.fillStyle = p.col(k > 0.5 ? L.c1 : L.c2);
      ctx.beginPath();
      ctx.moveTo(cx - 40, cy + 30);
      ctx.lineTo(cx + 30, cy - 40);
      ctx.lineTo(cx + 40, cy - 30);
      ctx.lineTo(cx - 30, cy + 40);
      ctx.fill();
      ctx.fillStyle = p.col(k > 0.5 ? L.c2 : L.c1);
      ctx.beginPath();
      ctx.moveTo(cx - 40, cy + 10);
      ctx.lineTo(cx + 10, cy - 40);
      ctx.lineTo(cx + 18, cy - 34);
      ctx.lineTo(cx - 34, cy + 18);
      ctx.fill();
      ctx.restore();
      glow(ctx, cx, cy, 30, L.glow ?? '#ffffff', 0.25);
      return;
    }
    default: {
      // escamas prateadas: lascas de brilho em diagonal
      ctx.fillStyle = p.col(L.c2);
      ctx.globalAlpha = 0.55;
      for (let i = 0; i < 5; i++) {
        const x = cx - 20 + i * 9, y = cy - 18 + ((i * 7) % 20);
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(x + 6, y - 3);
        ctx.lineTo(x + 3, y + 5);
        ctx.fill();
      }
    }
  }
  ctx.restore();
}

/** Libélula: gume de lascas na borda de ataque da asa. */
export function drawWingEdge(p: Pen, L: NatLook, root: Pt, ang: number, len: number, t = 0): void {
  const ctx = p.ctx;
  const ux = Math.cos(ang), uy = Math.sin(ang);
  const nx = -uy, ny = ux;
  const s = ny < 0 ? 1 : -1; // borda de cima
  if (L.glow) glow(ctx, root[0] + ux * len * 0.6, root[1] + uy * len * 0.6, len * 0.5, L.glow, 0.25 + Math.sin(t * 8) * 0.1);
  for (let i = 0; i < 5; i++) {
    const k = 0.2 + i * 0.16;
    const bx = root[0] + ux * len * k + nx * s * 5, by = root[1] + uy * len * k + ny * s * 5;
    p.shape([[bx, by], [bx + ux * 7 + nx * s * 4, by + uy * 7 + ny * s * 4], [bx + ux * 9, by + uy * 9]], L.c1, { w: 0.9, flat: true });
  }
  if (L.shape === 'raio') {
    const pts: Pt[] = [];
    for (let i = 0; i < 6; i++) pts.push([root[0] + ux * len * (0.2 + i * 0.15) + nx * s * (6 + (i % 2 ? 3 : -1)), root[1] + uy * len * (0.2 + i * 0.15) + ny * s * (6 + (i % 2 ? 3 : -1))]);
    p.stroke(pts, false, 1.4, p.col(L.c2));
  }
}

/** Joaninha: pintura / placas sobre o élitro. */
export function drawElytraPaint(p: Pen, L: NatLook, el: Pt[], ex: number, ey: number, rx: number, ry: number, t = 0): void {
  const ctx = p.ctx;
  ctx.save();
  p.path(el);
  ctx.clip();
  switch (L.shape) {
    case 'brasa': {
      const spots: Pt[] = [[ex - 8, ey - 8], [ex + 6, ey - 4], [ex - 12, ey + 6], [ex + 2, ey + 9], [ex - 2, ey - 14]];
      for (const [x, y] of spots) {
        p.dot(x, y, 4.2, L.c1);
        p.dot(x - 1, y - 1, 2, L.c2);
      }
      ctx.restore();
      for (const [x, y] of spots) glow(ctx, x, y, 9, L.glow ?? L.c1, 0.35 + Math.sin(t * 4 + x) * 0.15);
      return;
    }
    case 'lata': {
      for (let i = 0; i < 3; i++) {
        const y = ey - ry + i * ry * 0.7;
        p.shape([[ex - rx, y], [ex + rx, y - 4], [ex + rx, y + ry * 0.55], [ex - rx, y + ry * 0.6]], i % 2 ? L.c2 : L.c1, { w: 1.2 });
        p.dot(ex + rx * 0.5, y + 4, 1.4, '#e8e8f0');
        p.dot(ex - rx * 0.3, y + 5, 1.4, '#e8e8f0');
      }
      break;
    }
    case 'trevo': {
      const spots: Pt[] = [[ex - 8, ey - 8], [ex + 6, ey - 2], [ex - 10, ey + 8]];
      for (const [x, y] of spots) {
        for (let k = 0; k < 4; k++) {
          const a = (k / 4) * Math.PI * 2 + 0.4;
          p.dot(x + Math.cos(a) * 2.6, y + Math.sin(a) * 2.6, 2.4, L.c1);
        }
      }
      ctx.restore();
      glow(ctx, ex, ey, rx, L.glow ?? L.c2, 0.2 + Math.sin(t * 2) * 0.08);
      return;
    }
    default: {
      // verniz: faixas de brilho
      ctx.fillStyle = p.col(L.c2);
      ctx.globalAlpha *= 0.5;
      ctx.beginPath();
      ctx.moveTo(ex - rx * 0.7, ey - ry * 0.2);
      ctx.lineTo(ex - rx * 0.1, ey - ry * 0.85);
      ctx.lineTo(ex + rx * 0.1, ey - ry * 0.7);
      ctx.lineTo(ex - rx * 0.5, ey - ry * 0.05);
      ctx.fill();
    }
  }
  ctx.restore();
}

/** Grilo: arco preso ao fêmur saltador. */
export function drawLegBow(p: Pen, L: NatLook, hip: Pt, knee: Pt, t = 0): void {
  const ctx = p.ctx;
  const dx = knee[0] - hip[0], dy = knee[1] - hip[1];
  const len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len, ny = dx / len;
  const s = ny < 0 ? 1 : -1;
  const a: Pt = [hip[0] + dx * 0.05 + nx * s * 6, hip[1] + dy * 0.05 + ny * s * 6];
  const b: Pt = [hip[0] + dx * 0.95 + nx * s * 6, hip[1] + dy * 0.95 + ny * s * 6];
  const m: Pt = [hip[0] + dx * 0.5 + nx * s * 12, hip[1] + dy * 0.5 + ny * s * 12];
  if (L.glow) glow(ctx, m[0], m[1], 18, L.glow, 0.3 + Math.sin(t * 3) * 0.1);
  p.limb([a, m, b], 2.4, 2.4, L.c1);
  p.stroke([a, b], false, 0.9, p.col(L.c2));
  if (L.shape === 'harpa' || L.shape === 'luar') for (let k = 0.25; k < 0.8; k += 0.25) p.dot(a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, 1.2, L.c2);
}

/** Vespa: capa na ponta do ferrão. */
export function drawStingerCap(p: Pen, L: NatLook, base: Pt, tip: Pt, t = 0): void {
  const ctx = p.ctx;
  const dx = tip[0] - base[0], dy = tip[1] - base[1];
  const len = Math.hypot(dx, dy) || 1;
  const ux = dx / len, uy = dy / len, nx = -uy, ny = ux;
  const end: Pt = [tip[0] + ux * 7, tip[1] + uy * 7];
  switch (L.shape) {
    case 'veneno':
      p.limb([base, end], 2.6, 0.6, L.c1);
      p.blob(end[0] + 1, end[1] + 4, 2.4, 3, 0, L.c2, { w: 0.8 });
      glow(ctx, end[0], end[1] + 3, 8, L.glow ?? L.c2, 0.5 + Math.sin(t * 4) * 0.15);
      break;
    case 'cristal':
      glow(ctx, end[0], end[1], 10, L.glow ?? '#ffffff', 0.4);
      p.shape([[base[0] + nx * 3, base[1] + ny * 3], [end[0] + ux * 3, end[1] + uy * 3], [base[0] - nx * 3, base[1] - ny * 3]], L.c1, { w: 1 });
      break;
    case 'urtiga':
      p.shape([[base[0] + nx * 3, base[1] + ny * 3], end, [base[0] - nx * 3, base[1] - ny * 3]], L.c1, { w: 1 });
      for (let k = 0.2; k < 0.9; k += 0.25) {
        const x = base[0] + (end[0] - base[0]) * k, y = base[1] + (end[1] - base[1]) * k;
        p.line(x, y, x + nx * 4, y + ny * 4, 0.8, p.col(L.c2));
        p.line(x, y, x - nx * 4, y - ny * 4, 0.8, p.col(L.c2));
      }
      break;
    default:
      p.shape([[base[0] + nx * 2.5, base[1] + ny * 2.5], end, [base[0] - nx * 2.5, base[1] - ny * 2.5]], L.c1, { w: 1 });
  }
}

/** Pó das Asas: partículas que caem das asas (mariposas e borboletas). */
export function drawPowderAura(p: Pen, L: ItemLook, x: number, y: number, t: number, k = 1): void {
  const ctx = p.ctx;
  if (L.glow) glow(ctx, x, y, 34, L.glow, 0.18 * k);
  for (let i = 0; i < 9; i++) {
    const ph = (t * 0.35 + i * 0.113) % 1;
    const px = x + Math.sin(i * 2.3 + t * 0.8) * 22 - ph * 10;
    const py = y - 18 + ph * 70;
    const a0 = ctx.globalAlpha;
    ctx.globalAlpha = a0 * (1 - ph) * k;
    diamond(ctx, px, py, 1.3 + (i % 3) * 0.5, p.col(i % 3 ? L.c2 : (L.glow ?? L.c2)));
    ctx.globalAlpha = a0;
  }
}

/** Ícone de peça natural (inventário, loja). */
export function drawNaturalIcon(p: Pen, L: NatLook, x: number, y: number, s: number, t = 0): void {
  const ctx = p.ctx;
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(s, s);
  switch (L.natural) {
    case 'chifre':
      p.shape([[-8, 10], [2, 12], [10, -8], [8, -16], [2, -4]], '#5a4a3a', { w: 1.6 });
      drawHornSheath(p, L, [5, -2], [9, -16], 12, t);
      break;
    case 'presas':
      drawFangs(p, L, [[[-8, -4], [0, -6], [8, -2]], [[-8, 6], [0, 8], [8, 4]]], t);
      break;
    case 'laminas':
      p.limb([[-12, -6], [0, -2], [12, 4]], 4, 1.5, '#7aa84a');
      drawScytheBlade(p, L, [-12, -6], [0, -2], [12, 4], t);
      break;
    case 'asas': {
      const W: Pt[] = [[-2, 10], [-6, -6], [-2, -16], [10, -14], [14, -2], [6, 10]];
      p.shape(W, '#c8b8a0', { w: 1.4 });
      drawWingOrnament(p, L, W, true, t);
      p.outline(W, '#c8b8a0', 0.8);
      break;
    }
    case 'asaLamina': {
      const w = p.ell(2, -2, 14, 5, -0.4, 10);
      ctx.globalAlpha *= 0.6;
      p.fill(w, '#e0f0f8');
      ctx.globalAlpha /= 0.6;
      p.outline(w, '#a0b8c8', 0.8);
      drawWingEdge(p, L, [-11, 4], -0.4, 28, t);
      break;
    }
    case 'elitro': {
      const el = p.ell(0, 0, 12, 13, 0.2);
      p.fill(el, '#d8322a');
      drawElytraPaint(p, L, el, 0, 0, 12, 13, t);
      p.outline(el, '#d8322a', 1);
      break;
    }
    case 'arcoPerna':
      p.limb([[-12, 8], [0, -2], [12, -10]], 6, 3, '#7a6a4a');
      drawLegBow(p, L, [-12, 8], [12, -10], t);
      break;
    case 'ferrao':
      p.shape([[-12, -4], [4, -2], [-12, 4]], '#2b1d14', { w: 1 });
      drawStingerCap(p, L, [0, -1], [6, 0], t);
      break;
  }
  ctx.restore();
}

// ---------------------------------------------------------------- cabeça
export function drawHelmet(p: Pen, L: ItemLook, hx: number, hy: number, hr: number, t = 0): void {
  const c1 = p.col(L.c1), c2 = p.col(L.c2);
  const ctx = p.ctx;
  switch (L.shape) {
    case 'bolota': {
      const cap: Pt[] = [];
      for (let i = 0; i <= 12; i++) {
        const a = Math.PI + (i / 12) * Math.PI;
        cap.push([hx + Math.cos(a) * hr * 1.12, hy - hr * 0.25 + Math.sin(a) * hr * 0.95]);
      }
      cap.push([hx + hr * 1.12, hy - hr * 0.1], [hx - hr * 1.12, hy - hr * 0.1]);
      p.shape(p.wob(cap, 0.5), c1, { w: 2.2 });
      ctx.save();
      p.path(cap);
      ctx.clip();
      ctx.strokeStyle = 'rgba(40,20,10,0.45)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      for (let k = -hr * 2; k < hr * 2; k += hr * 0.32) {
        ctx.moveTo(hx + k, hy - hr * 1.4);
        ctx.lineTo(hx + k + hr, hy);
        ctx.moveTo(hx + k + hr, hy - hr * 1.4);
        ctx.lineTo(hx + k, hy);
      }
      ctx.stroke();
      ctx.restore();
      p.limb([[hx, hy - hr * 1.15], [hx + 1.5, hy - hr * 1.55]], 2.6, 1.8, c2);
      break;
    }
    case 'petala': {
      const hood: Pt[] = [[hx + hr * 0.9, hy - hr * 0.7], [hx + hr * 0.2, hy - hr * 1.35], [hx - hr * 1.1, hy - hr * 1.0], [hx - hr * 1.6, hy + hr * 0.2], [hx - hr * 1.3, hy + hr * 0.9], [hx - hr * 0.6, hy + hr * 0.3], [hx + hr * 0.2, hy - hr * 0.45]];
      p.shape(p.wob(hood), c1, { w: 2 });
      p.stroke(p.wob([[hx - hr * 0.2, hy - hr * 1.0], [hx - hr * 0.9, hy - hr * 0.3], [hx - hr * 1.2, hy + hr * 0.5]]), false, 1, c2);
      break;
    }
    case 'trevo': {
      for (let i = 0; i < 3; i++) {
        const a = -Math.PI / 2 + (i - 1) * 0.9;
        const lx = hx + Math.cos(a) * hr * 0.7, ly = hy - hr * 0.7 + Math.sin(a) * hr * 0.7;
        p.blob(lx, ly, hr * 0.55, hr * 0.42, a, i === 1 ? c2 : c1, { w: 1.6, hatch: false });
      }
      p.limb([[hx, hy - hr * 0.8], [hx + 2, hy - hr * 1.9]], 1.8, 1.2, c1);
      break;
    }
    case 'concha': {
      p.blob(hx - hr * 0.1, hy - hr * 0.65, hr * 1.15, hr * 0.85, -0.2, c1, { w: 2.2 });
      const sp: Pt[] = [];
      for (let i = 0; i < 22; i++) {
        const a = i * 0.42;
        const r = hr * 0.85 - i * hr * 0.036;
        sp.push([hx - hr * 0.1 + Math.cos(a) * r, hy - hr * 0.65 + Math.sin(a) * r * 0.75]);
      }
      p.stroke(sp, false, 1.6, c2);
      break;
    }
    case 'tampinha': {
      const top: Pt[] = [[hx - hr * 1.15, hy - hr * 0.35], [hx + hr * 1.15, hy - hr * 0.35], [hx + hr * 1.0, hy - hr * 1.0], [hx - hr * 1.0, hy - hr * 1.0]];
      p.shape(p.wob(top, 0.4), c1, { w: 2.2 });
      for (let k = -hr; k <= hr; k += hr * 0.3) p.line(hx + k, hy - hr * 0.35, hx + k * 0.95, hy - hr * 0.95, 1, 'rgba(30,10,5,0.5)');
      p.shape(p.ell(hx, hy - hr * 1.0, hr * 1.0, hr * 0.22, 0, 14), c2, { w: 1.4 });
      p.dot(hx, hy - hr * 1.0, hr * 0.18, c1);
      break;
    }
    case 'coroa': {
      if (L.glow) glow(ctx, hx, hy - hr, hr * 2, L.glow, 0.3 + Math.sin(t * 2) * 0.1);
      for (let i = 0; i < 9; i++) {
        const a = Math.PI + 0.25 + (i / 8) * (Math.PI - 0.5);
        const x1 = hx + Math.cos(a) * hr * 0.6, y1 = hy - hr * 0.6 + Math.sin(a) * hr * 0.4;
        const x2 = hx + Math.cos(a) * hr * 1.5, y2 = hy - hr * 0.6 + Math.sin(a) * hr * 1.3;
        p.line(x1, y1, x2, y2, 1, p.col('#b8b098'));
        p.dot(x2, y2, 2.2, c1);
      }
      p.shape(p.ell(hx, hy - hr * 0.62, hr * 0.85, hr * 0.28, 0, 12), c2, { w: 1.6 });
      break;
    }
    case 'crown': {
      const cr: Pt[] = [[hx - hr * 0.8, hy - hr * 0.7], [hx - hr * 0.9, hy - hr * 1.5], [hx - hr * 0.4, hy - hr * 1.1], [hx, hy - hr * 1.7], [hx + hr * 0.4, hy - hr * 1.1], [hx + hr * 0.9, hy - hr * 1.5], [hx + hr * 0.8, hy - hr * 0.7]];
      p.shape(p.wob(cr, 0.4), p.col('#f2c23a'), { w: 2 });
      p.dot(hx, hy - hr * 1.0, hr * 0.15, p.col('#d8322a'));
      glow(ctx, hx, hy - hr * 1.2, hr * 1.8, '#ffe08a', 0.25);
      break;
    }
  }
}

// ---------------------------------------------------------------- corpo
export function drawArmor(p: Pen, L: ItemLook, tx: number, ty: number, rx: number, ry: number): void {
  const c1 = p.col(L.c1), c2 = p.col(L.c2);
  const ctx = p.ctx;
  switch (L.shape) {
    case 'folha': {
      const leaf: Pt[] = [[tx + rx * 0.2, ty - ry * 0.95], [tx + rx * 1.15, ty - ry * 0.2], [tx + rx * 0.9, ty + ry * 0.7], [tx, ty + ry * 1.15], [tx - rx * 0.6, ty + ry * 0.4], [tx - rx * 0.5, ty - ry * 0.5]];
      p.shape(p.wob(leaf), c1, { w: 2 });
      p.stroke(p.wob([[tx + rx * 0.1, ty - ry * 0.85], [tx + rx * 0.35, ty], [tx + rx * 0.1, ty + ry * 1.05]]), false, 1.4, c2);
      for (let i = -1; i <= 1; i++) p.line(tx + rx * 0.3, ty + i * ry * 0.4, tx + rx * 0.85, ty + i * ry * 0.4 - ry * 0.2, 0.9, c2);
      break;
    }
    case 'semente': {
      const sh = p.ell(tx + rx * 0.25, ty + ry * 0.05, rx * 0.95, ry * 1.0, 0.15);
      p.shape(sh, c1, { w: 2.2 });
      ctx.save();
      p.path(sh);
      ctx.clip();
      for (let i = -2; i <= 2; i++) p.line(tx + rx * 0.25 + i * rx * 0.35, ty - ry, tx + rx * 0.25 + i * rx * 0.3 + 2, ty + ry, 1.6, c2);
      ctx.restore();
      break;
    }
    case 'pinha': {
      for (let r = 0; r < 3; r++) for (let k = 0; k < 3; k++) {
        const sx = tx - rx * 0.35 + k * rx * 0.55 + (r % 2) * rx * 0.25;
        const sy = ty - ry * 0.55 + r * ry * 0.55;
        const sc: Pt[] = [[sx - rx * 0.32, sy - ry * 0.15], [sx + rx * 0.32, sy - ry * 0.15], [sx, sy + ry * 0.42]];
        p.shape(p.wob(sc, 0.4), r % 2 ? c2 : c1, { w: 1.3, second: false });
      }
      break;
    }
    case 'lantejoula': {
      for (let r = 0; r < 3; r++) for (let k = 0; k < 3; k++) {
        const sx = tx - rx * 0.3 + k * rx * 0.5 + (r % 2) * rx * 0.25;
        const sy = ty - ry * 0.55 + r * ry * 0.5;
        p.blob(sx, sy, rx * 0.3, rx * 0.3, 0, (r + k) % 2 ? c1 : c2, { w: 1.2, hatch: false, light: 0.55 });
      }
      if (L.glow) glow(ctx, tx, ty, rx * 2, L.glow, 0.2);
      break;
    }
    case 'botao': {
      p.blob(tx + rx * 0.3, ty, rx * 1.05, ry * 0.95, 0, c1, { w: 2.4 });
      p.stroke(p.ell(tx + rx * 0.3, ty, rx * 0.75, ry * 0.68, 0), true, 1.3, c2);
      for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) p.dot(tx + rx * 0.3 + dx * rx * 0.22, ty + dy * ry * 0.2, rx * 0.11, p.col('#2b1d14'));
      break;
    }
  }
}

// ---------------------------------------------------------------- manto (atrás do corpo)
export function drawCape(p: Pen, L: ItemLook, nx: number, ny: number, t: number, size = 1): void {
  const c1 = p.col(L.c1), c2 = p.col(L.c2);
  const ctx = p.ctx;
  const wv = Math.sin(t * 2.4) * 3 * size;
  const s = size;
  // manto drapeado: sai do pescoço, cobre as costas e esvoaça para trás
  const base: Pt[] = [
    [nx + 4 * s, ny],
    [nx - 6 * s, ny - 4 * s],
    [nx - 22 * s, ny + 1 * s],
    [nx - 34 * s + wv * 0.5, ny + 14 * s],
    [nx - 42 * s + wv, ny + 30 * s],
    [nx - 28 * s + wv * 0.6, ny + 32 * s],
    [nx - 16 * s + wv * 0.4, ny + 30 * s],
    [nx - 4 * s, ny + 24 * s],
    [nx + 2 * s, ny + 10 * s],
  ];
  switch (L.shape) {
    case 'teia': {
      ctx.globalAlpha *= 0.55;
      p.shape(p.wob(base), c1, { w: 1.4 });
      ctx.globalAlpha /= 0.55;
      for (let i = 1; i < 5; i++) p.stroke(p.wob([base[0], base[i + 1]]), false, 0.8, c2);
      for (let k = 1; k < 4; k++) {
        const ring: Pt[] = base.slice(1).map(([x, y]) => [nx + (x - nx) * k * 0.25, ny + (y - ny) * k * 0.25] as Pt);
        p.stroke(ring, false, 0.7, c2);
      }
      break;
    }
    case 'pena': {
      const feather: Pt[] = [[nx + 3 * s, ny], [nx - 18 * s, ny - 2 * s], [nx - 44 * s + wv, ny + 18 * s], [nx - 50 * s + wv, ny + 34 * s], [nx - 30 * s + wv * 0.5, ny + 30 * s], [nx - 4 * s, ny + 20 * s]];
      p.shape(p.wob(feather), c1, { w: 2 });
      p.stroke([[nx, ny + 2 * s], [nx - 24 * s + wv * 0.5, ny + 14 * s], [nx - 48 * s + wv, ny + 32 * s]], false, 1.6, p.col(L.c3 ?? '#ffffff'));
      for (let i = 0; i < 6; i++) p.line(nx - 8 * s - i * 6 * s, ny + 4 * s + i * 4 * s, nx - 12 * s - i * 6 * s + wv * 0.5, ny + 14 * s + i * 4 * s, 0.8, c2);
      break;
    }
    case 'asa': {
      p.shape(p.wob(base), c1, { w: 2 });
      p.blob(nx - 26 * s + wv * 0.6, ny + 18 * s, 7 * s, 7 * s, 0, c2, { w: 1.4, hatch: false });
      p.dot(nx - 26 * s + wv * 0.6, ny + 18 * s, 3 * s, p.col(L.c3 ?? '#f0d8a0'));
      break;
    }
    case 'folhaSeca': {
      const leaf: Pt[] = base.map(([x, y], i) => [x + (i % 2 ? -3 * s : 2 * s), y] as Pt);
      p.shape(p.wob(leaf), c1, { w: 2 });
      p.stroke(p.wob([[nx, ny + 2 * s], [nx - 20 * s, ny + 12 * s], [nx - 38 * s + wv, ny + 28 * s]]), false, 1.3, c2);
      for (let i = 0; i < 4; i++) p.line(nx - 8 * s - i * 8 * s, ny + 6 * s + i * 5 * s, nx - 6 * s - i * 8 * s, ny + 16 * s + i * 5 * s, 0.9, c2);
      break;
    }
    default: {
      // pétala
      p.shape(p.wob(base), c1, { w: 2 });
      ctx.save();
      p.path(base);
      ctx.clip();
      ctx.fillStyle = c2;
      ctx.globalAlpha *= 0.55;
      ctx.beginPath();
      ctx.ellipse(nx - 10 * s, ny + 6 * s, 16 * s, 9 * s, 0.4, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
      for (let i = 0; i < 4; i++) p.line(nx - 2 * s, ny + 2 * s, nx - 24 * s - i * 5 * s + wv * 0.5, ny + 18 * s + i * 4 * s, 0.7, 'rgba(90,20,30,0.35)');
    }
  }
}

// ---------------------------------------------------------------- amuleto
export function drawAmulet(p: Pen, L: ItemLook, x: number, y: number, s = 1, t = 0): void {
  const c1 = p.col(L.c1), c2 = p.col(L.c2);
  p.stroke(p.wob([[x - 6 * s, y - 8 * s], [x, y - 1 * s], [x + 6 * s, y - 8 * s]]), false, 0.9 * s);
  if (L.glow) glow(p.ctx, x, y + 3 * s, 10 * s, L.glow, 0.4 + Math.sin(t * 3) * 0.15);
  switch (L.shape) {
    case 'gota':
      p.shape(p.wob([[x, y - 2 * s], [x + 3.5 * s, y + 3 * s], [x, y + 6.5 * s], [x - 3.5 * s, y + 3 * s]], 0.3), c1, { w: 1.2 * s, second: false });
      p.dot(x - 1 * s, y + 2.5 * s, 1 * s, c2);
      break;
    case 'micanga':
      p.blob(x, y + 2.5 * s, 4 * s, 4 * s, 0, c1, { w: 1.2 * s, hatch: false, light: 0.5 });
      p.dot(x, y + 2.5 * s, 1.1 * s, p.col('#2b1d14'));
      break;
    case 'dente':
      p.shape(p.wob([[x - 2.5 * s, y], [x + 2.5 * s, y], [x + 1 * s, y + 8 * s], [x - 0.5 * s, y + 8 * s]], 0.3), c1, { w: 1.2 * s, second: false });
      break;
    default:
      p.blob(x, y + 3 * s, 3.2 * s, 4.2 * s, 0.3, c1, { w: 1.2 * s, hatch: false, light: 0.5 });
  }
}

// ---------------------------------------------------------------- consumíveis (ícones)
export function drawConsumable(p: Pen, L: ItemLook, x: number, y: number, s: number, t = 0): void {
  const c1 = p.col(L.c1), c2 = p.col(L.c2);
  const ctx = p.ctx;
  switch (L.shape) {
    case 'mel':
      p.shape(p.wob([[x - 9 * s, y - 6 * s], [x + 9 * s, y - 6 * s], [x + 8 * s, y + 10 * s], [x - 8 * s, y + 10 * s]]), c1, { w: 2 });
      p.shape(p.ell(x, y - 7 * s, 10 * s, 3 * s, 0), c2, { w: 1.6 });
      for (let i = 0; i < 3; i++) p.blob(x - 4 * s + i * 4 * s, y + 2 * s, 2.5 * s, 2.2 * s, 0, c2, { w: 1, hatch: false });
      break;
    case 'polen':
      for (let i = 0; i < 7; i++) {
        const a = (i / 7) * Math.PI * 2;
        p.blob(x + Math.cos(a) * 6 * s, y + Math.sin(a) * 6 * s, 4 * s, 4 * s, 0, i % 2 ? c1 : c2, { w: 1.2, hatch: false });
      }
      p.blob(x, y, 5 * s, 5 * s, 0, c1, { w: 1.4, hatch: false });
      break;
    case 'hortela':
      p.shape(p.wob([[x - 10 * s, y + 8 * s], [x - 6 * s, y - 6 * s], [x + 4 * s, y - 11 * s], [x + 10 * s, y - 4 * s], [x + 2 * s, y + 6 * s]]), c1, { w: 2 });
      p.line(x - 9 * s, y + 8 * s, x + 6 * s, y - 7 * s, 1.2, c2);
      break;
    case 'resina':
      p.blob(x, y + 2 * s, 9 * s, 8 * s, 0.2, c1, { w: 2, light: 0.4 });
      p.limb([[x + 4 * s, y - 5 * s], [x + 8 * s, y - 11 * s]], 2, 1.4, p.col('#7a5634'));
      glow(ctx, x + 8 * s, y - 12 * s, 6 * s, c2, 0.8);
      break;
    case 'fenix':
      glow(ctx, x, y, 16 * s, L.glow ?? '#fff0b0', 0.5 + Math.sin(t * 3) * 0.15);
      p.blob(x, y + 2 * s, 7 * s, 9 * s, 0.2, c1, { w: 2, light: 0.4 });
      for (let i = 0; i < 3; i++) p.shape(p.wob([[x - 5 * s + i * 5 * s, y - 6 * s], [x - 3 * s + i * 5 * s, y - 15 * s], [x - 1 * s + i * 5 * s, y - 6 * s]]), c2, { w: 1.2, second: false });
      break;
    default: // gota (néctar)
      p.shape(p.wob([[x, y - 12 * s], [x + 8 * s, y + 2 * s], [x + 6 * s, y + 9 * s], [x, y + 11 * s], [x - 6 * s, y + 9 * s], [x - 8 * s, y + 2 * s]]), c1, { w: 2 });
      p.dot(x - 3 * s, y + 1 * s, 2.5 * s, c2);
  }
}

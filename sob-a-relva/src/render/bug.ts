// Inseto paramétrico pintado em planos. Origem nos pés, olhando para +x.
// Cada espécie segura a arma de um jeito: mãos, boca (formiga), garras (louva-a-deus) ou nada (Pó das Asas).
import { shade } from '../core/color.ts';
import type { BugLook, GearLooks } from '../data/types.ts';
import {
  drawAmulet, drawArmor, drawCape, drawElytraPaint, drawFangs, drawHelmet, drawHornSheath, drawLegBow,
  drawPowderAura, drawScytheBlade, drawStingerCap, drawWeapon, drawWingEdge, drawWingOrnament, glow,
} from './gear.ts';
import type { Pt } from './sketch.ts';
import { mixHex, Pen } from './sketch.ts';

export type Pose = 'idle' | 'windup' | 'attack' | 'cast' | 'hurt' | 'dead' | 'defend' | 'victory' | 'walk' | 'aim';

export interface DrawOpts {
  t: number;
  pose: Pose;
  seed: number;
  flash?: number;
  flashColor?: string;
  /** espessura do traço compensada pela escala */
  lineScale?: number;
}

interface Arm { hand: Pt; elbow: Pt; wAng: number }

function armFor(pose: Pose, S: Pt, b: number, far: boolean): Arm {
  const [sx, sy] = S;
  const f = far ? -1 : 1;
  switch (pose) {
    case 'windup': return { elbow: [sx - 9, sy + 1], hand: [sx - 6, sy - 17], wAng: -1.15 };
    case 'attack': return { elbow: [sx + 14, sy + 1], hand: [sx + 28, sy - 4], wAng: 1.6 };
    case 'cast': return { elbow: [sx + 11, sy - 8], hand: [sx + 13 + (far ? -6 : 0), sy - 26], wAng: -0.15 };
    case 'aim': return far ? { elbow: [sx - 2, sy + 4], hand: [sx + 8, sy - 2], wAng: 0 } : { elbow: [sx + 12, sy + 2], hand: [sx + 25, sy - 3], wAng: 0 };
    case 'hurt': return { elbow: [sx - 3, sy + 8], hand: [sx + 3, sy + 15], wAng: 0.9 };
    case 'defend': return { elbow: [sx + 10, sy + 8], hand: [sx + 15, sy - 6], wAng: 0.15 };
    case 'victory': return { elbow: [sx + 8, sy - 12], hand: [sx + 6, sy - 31 + b], wAng: -0.25 };
    default: return { elbow: [sx + 6 * f, sy + 11 + b * 0.5], hand: [sx + 14 - (far ? 4 : 0), sy + 7 + b], wAng: 0.38 };
  }
}

/** Ângulo da arma segurada na boca (formigas): sobe no preparo, desce no golpe. */
function mouthAngle(pose: Pose, type: string | undefined): number {
  if (type === 'arco') return pose === 'aim' ? 0.05 : 0.15;
  if (type === 'frasco') return pose === 'attack' ? 1.9 : 0.5;
  switch (pose) {
    case 'windup': return 0.15;
    case 'attack': return 2.25;
    case 'hurt': return 1.7;
    case 'victory': return 0.4;
    case 'cast': return 0.55;
    default: return 1.05;
  }
}

export function drawBug(ctx: CanvasRenderingContext2D, L: BugLook, gear: GearLooks, o: DrawOpts): void {
  const ls = o.lineScale ?? 1;
  const p = new Pen(ctx, o.seed, 1.2, 2.6 * ls);
  p.flash = o.flash ?? 0;
  if (o.flashColor) p.flashColor = o.flashColor;
  const t = o.t;
  const pose = o.pose;
  const walk = pose === 'walk';
  const grip = L.grip ?? 'hand';
  const b = Math.sin(t * 2.2 + o.seed) * 1.2; // respiração
  const ts = L.thorax ?? 1;
  const body = L.body, sec = L.secondary, acc = L.accent;
  const legCol = shade(body, -0.06);
  const farCol = mixHex(shade(body, -0.3), '#2b2448', 0.25);
  const nat = gear.natural;
  const wpn = gear.arma;

  // ---------- esqueleto
  const lean = pose === 'attack' ? 0.14 : pose === 'windup' ? -0.12 : pose === 'hurt' ? -0.2 : pose === 'victory' ? -0.05 : 0;
  const trx = 11 * Math.min(ts, 1.1), tr_y = 13 * ts;
  const T: Pt = [lean * 18, -25 - tr_y * 0.5 + b * 0.5];
  const hr = L.head === 'small' ? 12 : L.head === 'wide' ? 14.5 : 14;
  const bite = grip === 'mouth' ? (pose === 'attack' ? 7 : pose === 'windup' ? -3 : 0) : 0;
  const H: Pt = [T[0] + 8 + lean * 16 + bite, T[1] - tr_y - hr * 0.45 + (grip === 'mouth' && pose === 'attack' ? 5 : 0)];
  const A0: Pt = [T[0] - trx * 0.6, T[1] + tr_y * 0.42];
  const S: Pt = [T[0] + trx * 0.45, T[1] - tr_y * 0.2];

  // ---------- asas grandes (atrás do corpo)
  const spread = pose === 'cast' || pose === 'attack' || pose === 'victory' ? 1 : 0;
  if (L.wings === 'scaled' || L.wings === 'butterfly') {
    const bf = L.wings === 'butterfly';
    const wc = L.wing ?? sec;
    const wx = T[0] - 3, wy = T[1] - tr_y * 0.55;
    const flapS = Math.sin(t * (bf ? 4.2 : 3.2) + o.seed);
    for (const far of [true, false]) {
      ctx.save();
      ctx.translate(wx + (far ? 5 : 0), wy);
      // abre e fecha: as asas giram em torno da raiz
      const open = (bf ? 0.12 : 0.06) * flapS + spread * 0.25;
      ctx.rotate(far ? 0.18 + open * 0.5 : -open * 0.6);
      ctx.scale(far ? 0.88 : 1, 1 + (far ? -0.08 : 0.04) * flapS);
      const fore: Pt[] = bf
        ? [[0, 0], [-2, -32], [-8, -62], [-30, -70], [-48, -56], [-36, -26], [-14, -4]]
        : [[0, 0], [-12, -38], [-44, -50], [-52, -28], [-30, 4]];
      const hind: Pt[] = bf
        ? (L.tails ? [[0, 0], [-22, -16], [-44, -12], [-48, 4], [-60, 16], [-42, 12], [-18, 8]] : [[0, 0], [-22, -16], [-46, -10], [-44, 8], [-20, 10]])
        : [[0, 4], [-34, 6], [-48, 28], [-26, 40], [-6, 22]];
      const cf = far ? mixHex(wc, '#2b2448', 0.35) : wc;
      for (const [pts, k] of [[hind, 1], [fore, 0]] as [Pt[], number][]) {
        const P = p.wob(pts, 0.5);
        const c = k ? shade(cf, -0.06) : cf;
        if (L.pattern === 'glass') ctx.globalAlpha *= 0.55;
        p.fill(P, c);
        p.facets(P, c, 0.2);
        if (L.pattern === 'glass') ctx.globalAlpha /= 0.55;
        wingPattern(p, ctx, L, P, k === 0, far);
        if (!far && nat?.natural === 'asas') drawWingOrnament(p, nat, P, k === 0, t);
        p.rimEdge(P, c, 1);
        p.outline(P, L.pattern === 'glass' ? body : c, 1.1 * ls);
      }
      ctx.restore();
    }
    if (grip === 'none' && wpn) drawPowderAura(p, wpn, wx - 22, wy - 24, t, pose === 'cast' || pose === 'attack' ? 1 : 0.5);
  } else if (L.wings === 'membrane' || L.wings === 'dragonfly') {
    const wc = L.wing ?? '#e8f2f6';
    const df = L.wings === 'dragonfly';
    const n = df ? 2 : 1;
    const flap = Math.sin(t * (df ? 30 : 34)) * (df ? 0.1 : 0.16);
    for (let i = 0; i < n; i++) {
      for (const side of [-1, 1]) {
        const len = df ? 48 : 30;
        const ang = (df ? -2.85 + i * 0.32 : -2.3 + (side > 0 ? 0.3 : 0)) + flap * side;
        const rx0 = T[0] - 4, ry0 = T[1] - tr_y * 0.55;
        const cx = rx0 + Math.cos(ang) * len * 0.5, cy = ry0 + Math.sin(ang) * len * 0.5;
        const w = p.ell(cx, cy, len * 0.5, df ? 6.5 : 9, ang, 12);
        ctx.globalAlpha *= 0.5;
        p.fill(w, wc);
        ctx.globalAlpha /= 0.5;
        // reflexo chapado
        ctx.save();
        p.path(w);
        ctx.clip();
        ctx.fillStyle = 'rgba(255,255,255,0.35)';
        ctx.beginPath();
        ctx.moveTo(rx0, ry0);
        ctx.lineTo(cx + Math.cos(ang + 0.3) * len * 0.6, cy + Math.sin(ang + 0.3) * len * 0.6);
        ctx.lineTo(cx + Math.cos(ang + 0.1) * len * 0.6, cy + Math.sin(ang + 0.1) * len * 0.6 - 4);
        ctx.fill();
        ctx.restore();
        p.outline(w, shade(wc, -0.3), 1 * ls);
        p.line(rx0, ry0, cx + Math.cos(ang) * len * 0.42, cy + Math.sin(ang) * len * 0.42, 0.9, 'rgba(40,40,60,0.45)');
        if (df && nat?.natural === 'asaLamina' && side < 0) drawWingEdge(p, nat, [rx0, ry0], ang, len, t);
      }
    }
  }

  // ---------- patas (lado distante)
  const legs = L.legs ?? 'normal';
  const step = walk ? t * 9 : 0;
  const lift = (ph: number) => (walk ? Math.max(0, Math.sin(step + ph)) * 5 : 0);
  const swing = (ph: number) => (walk ? Math.cos(step + ph) * 6 : 0);
  const longK = legs === 'long' ? 1.5 : 1;
  const hipY = T[1] + tr_y * 0.62;
  // pata de inseto: fêmur sobe e sai, joelho acima do quadril, tíbia desce em diagonal até o pé
  const drawLeg = (hx: number, reach: number, dir: number, ph: number, col: string, up = 9, w = 1) => {
    const r = reach * longK;
    const hip: Pt = [hx, hipY];
    const knee: Pt = [hx + dir * r + swing(ph) * 0.4, hipY - up * longK - lift(ph) * 0.6];
    const foot: Pt = [knee[0] + dir * (r * 0.85 + 4) + swing(ph), -lift(ph)];
    p.limb([hip, knee], 4.6 * w, 3.6 * w, col);
    p.limb([knee, [knee[0] + (foot[0] - knee[0]) * 0.55 + dir * 1.5, knee[1] + (foot[1] - knee[1]) * 0.5], foot], 3.2 * w, 1.6 * w, col);
    p.brush([foot, [foot[0] + dir * 5, foot[1] + 0.4]], 1.8, 0.5, p.col(shade(col, -0.4)));
  };

  if (pose !== 'dead') {
    drawLeg(T[0] - 7, 15, -1, 0, farCol, 13, 0.9);
    drawLeg(T[0] - 1, 8, 1, 3, farCol, 11, 0.9);
    if (grip === 'mouth') drawLeg(T[0] + 3, 13, 1, 1.2, farCol, 12, 0.85);
  } else {
    for (let i = 0; i < 3; i++) {
      const hx = T[0] - 6 + i * 6, hy = T[1] + tr_y * 0.5;
      p.limb([[hx, hy], [hx - 4 + i * 4, hy + 14 + Math.sin(t * 20 + i) * 2], [hx - 2 + i * 6, hy + 24]], 3, 1.4, farCol);
    }
  }
  const farArm = armFor(pose, [S[0] - 4, S[1] + 1], b, true);
  if (L.arms !== 'raptor' && grip !== 'mouth') p.limb([[S[0] - 4, S[1] + 1], farArm.elbow, farArm.hand], 3.2, 2.2, farCol);

  // ---------- abdômen
  let sting: [Pt, Pt] | null = null;
  const abd = (): Pt[] | null => {
    switch (L.abdomen) {
      case 'long': {
        const bf = L.wings === 'butterfly';
        const segs = bf ? 6 : 8;
        const len = bf ? 34 : 60;
        for (let i = segs - 1; i >= 0; i--) {
          const k = i / (segs - 1);
          const x = A0[0] - 3 - k * len;
          const y = A0[1] - 4 - k * (bf ? -6 : 6) + Math.sin(t * 2 + k * 3) * 2 * k;
          const r = (bf ? 5.5 : 6.4) - k * 2.4;
          p.blob(x, y, r * 1.25, r, 0.1, i % 2 ? sec : body, { w: 1.8 * ls });
        }
        return null;
      }
      case 'ant': {
        p.blob(A0[0] - 3, A0[1] + 1, 4.5, 4, 0, body, { w: 2 * ls });
        return p.blob(A0[0] - 19, A0[1] + 3, 16, 13, 0.35, sec, { w: 2.4 * ls });
      }
      case 'pointed': {
        p.blob(A0[0] - 2, A0[1] + 1, 4, 3.5, 0, body, { w: 1.8 * ls });
        const cx = A0[0] - 20, cy = A0[1] + 6;
        const pts = p.wob([[cx + 15, cy - 9], [cx, cy - 12], [cx - 16, cy - 6], [cx - 24, cy + 4], [cx - 12, cy + 10], [cx + 6, cy + 10], [cx + 17, cy + 2]], 0.6);
        p.fill(pts, sec);
        if (L.pattern === 'stripes') {
          ctx.save();
          p.path(pts);
          ctx.clip();
          ctx.fillStyle = p.col(acc);
          for (let i = 0; i < 3; i++) {
            ctx.beginPath();
            const x = cx + 8 - i * 11;
            ctx.moveTo(x + 2, cy - 14);
            ctx.lineTo(x + 6, cy - 14);
            ctx.lineTo(x + 1, cy + 14);
            ctx.lineTo(x - 3, cy + 14);
            ctx.fill();
          }
          ctx.restore();
        }
        p.facets(pts, sec, 0.55);
        p.rimEdge(pts, sec, 1.2);
        p.outline(pts, sec, 1.2 * ls);
        if (L.stinger) {
          const base: Pt = [cx - 22, cy + 3], tip: Pt = [cx - 33, cy + 8];
          sting = [base, tip];
          p.shape([[cx - 22, cy + 1], tip, [cx - 21, cy + 6]], '#2b1d14', { w: 1.4 });
        }
        return null;
      }
      case 'round':
        return p.blob(A0[0] - 13, A0[1] + 1, 21, 19, 0.2, sec, { w: 2.4 * ls });
      case 'flat':
        return p.blob(A0[0] - 13, A0[1] + 5, 25, 13, 0.12, sec, { w: 2.4 * ls });
      case 'fuzzy':
        return p.blob(A0[0] - 14, A0[1] + 3, 19, 16, 0.3, sec, { w: 2.4 * ls });
      default:
        return p.blob(A0[0] - 15, A0[1] + 3, 20, 14.5, 0.35, sec, { w: 2.4 * ls });
    }
  };
  const abdPts = abd();
  const st = sting as [Pt, Pt] | null;
  if (st && nat?.natural === 'ferrao') drawStingerCap(p, nat, st[0], st[1], t);
  if (abdPts && (L.pattern === 'stripes' || L.pattern === 'bands') && L.wings !== 'elytra' && L.wings !== 'butterfly') {
    ctx.save();
    p.path(abdPts);
    ctx.clip();
    for (let i = 0; i < 4; i++) {
      const x = A0[0] - 6 - i * 8;
      if (L.pattern === 'stripes') {
        ctx.fillStyle = p.col(acc);
        ctx.fillRect(x - 2, A0[1] - 20, 4, 40);
      } else p.line(x, A0[1] - 16, x - 3, A0[1] + 22, 1.2, 'rgba(30,20,20,0.5)');
    }
    ctx.restore();
    p.outline(abdPts, sec, 1.2 * ls);
  }
  if (L.fuzz && abdPts) fuzz(p, abdPts, A0[0] - 14, A0[1] + 3, body);

  // ---------- élitros / asas dobradas
  if (L.wings === 'elytra') {
    const ex = A0[0] - 11, ey = A0[1] - 1;
    const rx = L.abdomen === 'flat' ? 26 : 22, ry = L.abdomen === 'flat' ? 13 : 19;
    const el = p.ell(ex, ey, rx, ry, 0.18);
    p.fill(el, sec);
    if (L.pattern === 'spots') {
      ctx.save();
      p.path(el);
      ctx.clip();
      const spots: Pt[] = [[ex - 8, ey - 8], [ex + 6, ey - 4], [ex - 12, ey + 6], [ex + 2, ey + 9], [ex - 2, ey - 14]];
      for (const [x, y] of spots) p.dot(x, y, 4.4, acc);
      ctx.restore();
    }
    if (L.pattern === 'bands') {
      ctx.save();
      p.path(el);
      ctx.clip();
      for (let i = 0; i < 5; i++) p.line(ex + 14 - i * 8, ey - 22, ex + 10 - i * 8, ey + 22, 1.4, 'rgba(20,15,20,0.5)');
      ctx.restore();
    }
    p.facets(el, sec, 0.6);
    if (nat?.natural === 'elitro') drawElytraPaint(p, nat, el, ex, ey, rx, ry, t);
    p.rimEdge(el, sec, 1.3);
    p.outline(el, sec, 1.3 * ls);
    p.stroke([[ex + rx * 0.75, ey - ry * 0.62], [ex, ey - ry * 0.98], [ex - rx * 0.85, ey - ry * 0.4]], false, 1.1, p.col(shade(sec, -0.45)));
  } else if (L.wings === 'folded' || L.wings === 'roach') {
    const roach = L.wings === 'roach';
    const fw = p.ell(A0[0] - (roach ? 13 : 19), A0[1] + (roach ? 0 : -3), roach ? 27 : 30, roach ? 12 : 7.5, roach ? 0.12 : 0.25, 18);
    const c = roach ? sec : shade(sec, -0.08);
    p.fill(fw, c);
    p.facets(fw, c, 0.35);
    p.rimEdge(fw, c, 1);
    p.outline(fw, c, 1.1 * ls);
    for (let i = 0; i < 3; i++) p.line(A0[0] + 4 - i * 2, A0[1] - 6 + i * 3, A0[0] - 40 + i * 3, A0[1] + i * 3, 0.9, 'rgba(30,20,10,0.35)');
  }

  // ---------- manto drapeado nas costas
  if (gear.manto) drawCape(p, gear.manto, T[0] + 1, T[1] - tr_y * 0.75, t, 0.85);

  // ---------- extras nas costas
  if (L.extra === 'fungus') {
    const caps: [number, number, number][] = [[A0[0] - 10, A0[1] - 22, 1], [A0[0] - 24, A0[1] - 14, 0.8], [T[0] - 6, T[1] - tr_y - 2, 0.7]];
    for (const [x, y, s] of caps) {
      p.limb([[x, y + 8 * s], [x + 1, y - 4 * s]], 3 * s, 2.4 * s, '#efe4d4');
      p.blob(x + 1, y - 6 * s, 8 * s, 4.5 * s, 0, acc, { w: 1.6 });
      glow(ctx, x + 1, y - 6 * s, 14 * s, acc, 0.3 + Math.sin(t * 2 + x) * 0.1);
    }
  }

  // ---------- tórax
  const th = p.blob(T[0], T[1], trx, tr_y, 0.05, body, { w: 2.5 * ls });
  if (L.fuzz) fuzz(p, th, T[0], T[1], body);
  if (gear.corpo) drawArmor(p, gear.corpo, T[0], T[1], trx, tr_y);
  if (gear.amuleto) drawAmulet(p, gear.amuleto, T[0] + trx * 0.55, T[1] - tr_y * 0.55, 1, t);

  // ---------- patas próximas
  if (pose !== 'dead') {
    if (legs === 'jumper') {
      const hipB: Pt = [T[0] - 5, hipY];
      const knee: Pt = [hipB[0] - 28, hipB[1] - 20 - lift(1.5) * 0.5];
      const foot: Pt = [-30 + swing(1.5), -lift(1.5)];
      p.limb([hipB, [hipB[0] - 16, hipB[1] - 13], knee], 8.5, 4.5, legCol);
      if (nat?.natural === 'arcoPerna') drawLegBow(p, nat, hipB, knee, t);
      p.limb([knee, [knee[0] + 3, knee[1] + 18], foot], 3.2, 1.6, legCol);
      p.brush([foot, [foot[0] + 5, 0.4]], 1.8, 0.5, p.col(shade(legCol, -0.4)));
    } else drawLeg(T[0] - 5, 16, -1, 1.5, legCol, 14);
    drawLeg(T[0] + 1, 9, 1, 4.6, legCol, 12);
    if (grip === 'mouth') drawLeg(T[0] + 5, 14, 1, 2.2, legCol, 13);
  }

  // ---------- cabeça
  const blink = Math.sin(t * 0.9 + o.seed * 3) > 0.985 ? 0.15 : 1;
  const hurtEyes = pose === 'hurt' || pose === 'dead';
  const headTilt = pose === 'hurt' ? -0.25 : pose === 'attack' ? (grip === 'mouth' ? 0.3 : 0.15) : pose === 'windup' && grip === 'mouth' ? -0.15 : 0;
  ctx.save();
  ctx.translate(H[0], H[1]);
  ctx.rotate(headTilt);
  // pescoço
  p.limb([[-hr * 0.2, hr * 0.6], [(T[0] - H[0]) * 0.5, (T[1] - tr_y * 0.7 - H[1]) * 0.6]], 6, 6, shade(body, -0.1));
  const antenna = (side: number) => {
    const sway = Math.sin(t * 2.3 + side * 1.7 + o.seed) * 0.12;
    const bx = hr * 0.2 - side * 3, by = -hr * 0.78;
    const col = side < 0 ? farCol : body;
    const dir = (a: number, l: number, from: Pt): Pt => [from[0] + Math.cos(a) * l, from[1] + Math.sin(a) * l];
    const base: Pt = [bx, by];
    switch (L.antennae) {
      case 'elbow': {
        const e = dir(-1.75 + sway, 12, base);
        const tip = dir(-0.55 + sway * 1.6, 13, e);
        p.limb([base, e, tip], 2.4, 1.3, col);
        break;
      }
      case 'feather': {
        const pts: Pt[] = [base];
        for (let i = 1; i <= 6; i++) pts.push(dir(-1.5 + i * 0.12 + sway, i * 3.4, base));
        p.limb(pts, 2, 1.1, col);
        for (let i = 2; i <= 6; i++) {
          const q = pts[i];
          p.line(q[0], q[1], q[0] + 4.5, q[1] - 2, 1.2, p.col(col));
          p.line(q[0], q[1], q[0] - 3, q[1] - 3.5, 1.2, p.col(col));
        }
        break;
      }
      case 'long': {
        const pts: Pt[] = [base];
        for (let i = 1; i <= 8; i++) {
          const a = -1.6 - i * 0.16 + sway * (1 + i * 0.2);
          pts.push(dir(a, 7.4, pts[pts.length - 1]));
        }
        p.limb(pts, 2, 0.8, col);
        break;
      }
      case 'short':
        p.limb([base, dir(-1.2 + sway, 8, base)], 2, 1.1, col);
        break;
      case 'club': {
        const tip = dir(-1.25 + sway, 16, base);
        p.limb([base, dir(-1.3 + sway, 8, base), tip], 1.8, 1.3, col);
        p.blob(tip[0], tip[1], 3, 3.4, 0, col, { w: 1.4 });
        break;
      }
      case 'curved': {
        const m = dir(-1.5 + sway, 10, base);
        const tip = dir(-0.3 + sway, 9, m);
        p.limb([base, m, tip], 2, 1.1, col);
        break;
      }
    }
  };
  antenna(-1);
  // arma na boca (formigas): fica atrás da cabeça, presa pelas mandíbulas
  if (grip === 'mouth' && wpn) drawWeapon(p, wpn, wpn.type, hr * 1.02, hr * 0.62, mouthAngle(pose, wpn.type), t, 0.9);
  const mand: Pt[][] = [];
  if (L.mandibles) {
    for (const s of [-1, 1]) {
      const mx = hr * 0.72, my = hr * 0.48 + s * 2;
      const open = grip === 'mouth' && wpn ? 0.6 : pose === 'attack' ? 1.6 : 1;
      const pts: Pt[] = [[mx, my], [mx + 6, my + s * open], [mx + 10, my + 4 + s * 2 * open]];
      mand.push(pts);
      p.limb(pts, 3, 1, shade(body, -0.25));
    }
    if (nat?.natural === 'presas') drawFangs(p, nat, mand, t);
  }
  if (L.proboscis) {
    const curl = pose === 'attack' || pose === 'cast' ? 1 : 0;
    p.limb([[hr * 0.8, hr * 0.3], [hr * 1.5, hr * 0.9 - curl * 2], [hr * (1.7 - curl * 0.3), hr * 1.5], [hr * (1.35 + curl * 0.6), hr * 1.6]], 1.8, 0.8, shade(body, -0.3));
  }
  let head: Pt[];
  if (L.head === 'triangle') head = p.wob([[-hr * 0.8, -hr * 0.72], [hr * 0.15, -hr * 0.95], [hr * 0.98, -hr * 0.65], [hr * 0.4, hr * 0.98], [-hr * 0.1, hr * 0.95]], 0.4);
  else if (L.head === 'wide') head = p.ell(0, 0, hr * 1.08, hr * 0.88, 0, 10);
  else if (L.head === 'beetle') head = p.ell(1, 1, hr * 0.98, hr * 0.84, 0.15, 10);
  else head = p.ell(0, 0, hr, hr * 0.95, 0, 11);
  p.fill(head, body);
  p.facets(head, body, 0.75);
  p.rimEdge(head, body, 1.3);
  p.outline(head, body, 1.3 * ls);
  // olho composto: grande, com reflexo duplo (olhar expressivo)
  const er = hr * 0.47 * L.eyes;
  const ex = hr * (L.head === 'wide' ? 0.3 : 0.42), ey = -hr * (L.head === 'wide' ? 0.22 : 0.08);
  if (hurtEyes) {
    p.line(ex - er * 0.6, ey - er * 0.6, ex + er * 0.6, ey + er * 0.6, 2.4);
    p.line(ex + er * 0.6, ey - er * 0.6, ex - er * 0.6, ey + er * 0.6, 2.4);
  } else {
    const eye = p.ell(ex, ey, er, er * 1.06 * blink, 0.1, 16);
    p.fill(eye, L.eye);
    ctx.save();
    p.path(eye);
    ctx.clip();
    ctx.fillStyle = p.col(shade(L.eye, 0.25));
    ctx.beginPath();
    ctx.moveTo(ex - er, ey + er * 0.2);
    ctx.lineTo(ex + er, ey + er * 0.55);
    ctx.lineTo(ex + er, ey + er * 1.2);
    ctx.lineTo(ex - er, ey + er * 1.2);
    ctx.fill();
    ctx.restore();
    p.outline(eye, L.eye, 1.2 * ls);
    if (blink > 0.5) {
      p.dot(ex - er * 0.3, ey - er * 0.38, er * 0.34, '#ffffff');
      p.dot(ex + er * 0.32, ey + er * 0.28, er * 0.13, '#ffffff');
    }
  }
  if (L.horn || nat?.natural === 'chifre') {
    const horn: Pt[] = [[hr * 0.45, -hr * 0.15], [hr * 1.05, hr * 0.1], [hr * 1.7, -hr * 1.2], [hr * 1.55, -hr * 1.85], [hr * 1.15, -hr * 1.0]];
    p.shape(p.wob(horn, 0.3), shade(body, -0.12), { w: 2.2 * ls });
    if (nat?.natural === 'chifre') drawHornSheath(p, nat, [hr * 1.25, -hr * 0.55], [hr * 1.6, -hr * 1.85], hr, t);
  }
  if (gear.cabeca) drawHelmet(p, gear.cabeca, 0, 0, hr, t);
  if (L.extra === 'crown') drawHelmet(p, { shape: 'crown', c1: '#f2c23a', c2: '#d8322a' }, 0, 0, hr, t);
  antenna(1);
  ctx.restore();

  // ---------- braço próximo + arma
  const arm = armFor(pose, S, b, false);
  if (L.arms === 'raptor') {
    const ext = pose === 'attack' || pose === 'windup';
    const elbow: Pt = ext ? [S[0] + 18, S[1] - 9] : [S[0] + 10, S[1] - 13];
    const claw: Pt = ext ? [S[0] + 35, S[1] - 2] : [S[0] + 8, S[1] + 6];
    p.limb([S, elbow], 7, 5.4, sec);
    for (let i = 0; i < 3; i++) {
      const k = 0.3 + i * 0.22;
      const sx = S[0] + (elbow[0] - S[0]) * k, sy = S[1] + (elbow[1] - S[1]) * k;
      p.line(sx, sy + 2, sx + 1, sy + 5.5, 1.3);
    }
    const mid: Pt = [(elbow[0] + claw[0]) / 2 + 3, (elbow[1] + claw[1]) / 2];
    if (wpn) drawWeapon(p, wpn, wpn.type, claw[0], claw[1], arm.wAng, t);
    p.limb([elbow, mid, claw], 4.2, 1.4, sec);
    if (nat?.natural === 'laminas') drawScytheBlade(p, nat, elbow, mid, claw, t);
  } else if (grip === 'mouth') {
    // formigas: patas da frente livres; um braço curto de apoio
    p.limb([S, [S[0] + 7, S[1] + 9 + b * 0.4], [S[0] + 12, S[1] + 6 + b]], 3.4, 2.4, legCol);
  } else if (grip === 'none') {
    // sem arma: as patas da frente gesticulam e conjuram o pó
    const g = pose === 'attack' || pose === 'cast' ? armFor('cast', S, b, false) : arm;
    p.limb([S, g.elbow, g.hand], 3.2, 2.2, legCol);
    p.dot(g.hand[0], g.hand[1], 2.2, legCol);
  } else {
    if (wpn && wpn.type !== 'arco' && wpn.type !== 'frasco') drawWeapon(p, wpn, wpn.type, arm.hand[0], arm.hand[1], arm.wAng, t);
    p.limb([S, arm.elbow, arm.hand], 3.8, 2.8, legCol);
    p.blob(arm.hand[0], arm.hand[1], 2.7, 2.7, 0, legCol, { w: 1.2 });
    if (wpn && (wpn.type === 'arco' || wpn.type === 'frasco')) drawWeapon(p, wpn, wpn.type, arm.hand[0] + (wpn.type === 'arco' ? 1 : 2), arm.hand[1] + (wpn.type === 'frasco' ? 4 : 0), wpn.type === 'arco' ? 0 : arm.wAng * 0.3, t);
  }
}

/** Pelos chapados em volta de uma forma (mariposas). */
function fuzz(p: Pen, pts: Pt[], cx: number, cy: number, col: string): void {
  for (let i = 0; i < pts.length; i++) {
    const [x, y] = pts[i];
    const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy) || 1;
    const nx = dx / d, ny = dy / d;
    p.brush([[x - ny * 2, y + nx * 2], [x + nx * 5, y + ny * 5]], 3, 0.4, p.col(shade(col, i % 2 ? 0.12 : -0.05)));
  }
}

/** Desenho das asas de borboleta/mariposa (veios, faixas, ocelos, vitral). */
function wingPattern(p: Pen, ctx: CanvasRenderingContext2D, L: BugLook, P: Pt[], fore: boolean, far: boolean): void {
  const dark = mixHex(L.body, '#000000', 0.3);
  ctx.save();
  p.path(P);
  ctx.clip();
  let cx = 0, cy = 0;
  for (const q of P) {
    cx += q[0];
    cy += q[1];
  }
  cx /= P.length;
  cy /= P.length;
  const borderBand = (w: number, col: string) => {
    ctx.strokeStyle = p.col(col);
    ctx.lineWidth = w;
    ctx.lineJoin = 'miter';
    p.path(P);
    ctx.stroke();
  };
  switch (L.pattern) {
    case 'veins': {
      ctx.strokeStyle = p.col(dark);
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      for (const q of P) {
        ctx.moveTo(P[0][0], P[0][1]);
        ctx.lineTo(q[0] * 0.92 + cx * 0.08, q[1] * 0.92 + cy * 0.08);
      }
      ctx.stroke();
      borderBand(9, dark);
      if (!far) for (let i = 1; i < P.length; i++) {
        const a = P[i], b2 = P[(i + 1) % P.length];
        const mx = (a[0] + b2[0]) / 2, my = (a[1] + b2[1]) / 2;
        p.dot(mx + (cx - mx) * 0.06, my + (cy - my) * 0.06, 1.3, L.accent);
      }
      break;
    }
    case 'bands': {
      ctx.fillStyle = p.col(mixHex(L.wing ?? L.secondary, '#ffffff', 0.35));
      ctx.beginPath();
      ctx.moveTo(cx - 30, cy + 10);
      ctx.lineTo(cx + 10, cy - 30);
      ctx.lineTo(cx + 18, cy - 22);
      ctx.lineTo(cx - 22, cy + 18);
      ctx.fill();
      borderBand(10, dark);
      ctx.fillStyle = p.col(dark);
      ctx.beginPath();
      ctx.arc(P[0][0], P[0][1], 12, 0, Math.PI * 2);
      ctx.fill();
      break;
    }
    case 'stripes': {
      ctx.fillStyle = p.col(dark);
      for (let i = 0; i < 4; i++) {
        const x = cx + 14 - i * 12;
        ctx.beginPath();
        ctx.moveTo(x, cy - 40);
        ctx.lineTo(x + 5, cy - 40);
        ctx.lineTo(x - 6, cy + 40);
        ctx.lineTo(x - 11, cy + 40);
        ctx.fill();
      }
      borderBand(7, dark);
      if (!fore && !far) {
        p.dot(cx - 12, cy + 12, 3.2, L.accent);
        p.dot(cx - 4, cy + 16, 2.6, '#e8502a');
      }
      break;
    }
    case 'glass':
      borderBand(5, L.body);
      if (fore) {
        ctx.fillStyle = p.col(L.accent);
        ctx.globalAlpha *= 0.6;
        ctx.beginPath();
        ctx.moveTo(P[2][0], P[2][1]);
        ctx.lineTo(P[3][0], P[3][1]);
        ctx.lineTo(cx, cy);
        ctx.fill();
      }
      break;
    case 'eyespots': {
      const er = fore ? 9 : 7;
      const ex = fore ? cx - 6 : cx - 4, ey = fore ? cy - 8 : cy + 4;
      p.blob(ex, ey, er, er, 0, L.accent, { w: 1.2 });
      p.dot(ex, ey, er * 0.48, '#20140e');
      p.dot(ex - er * 0.2, ey - er * 0.2, er * 0.16, '#ffffff');
      borderBand(4, mixHex(L.wing ?? L.secondary, '#000000', 0.25));
      break;
    }
    default:
      borderBand(4, mixHex(L.wing ?? L.secondary, '#000000', 0.25));
  }
  ctx.restore();
}

/** Caixa aproximada (unidades locais) para cliques, barras e câmera. */
export function bugBox(): { w: number; h: number } {
  return { w: 84, h: 104 };
}

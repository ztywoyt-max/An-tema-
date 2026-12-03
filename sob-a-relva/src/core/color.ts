// Utilidades de cor com cache (chamadas a cada quadro pelo desenhista).
const cache = new Map<string, string>();

export function hexToRgb(hex: string): [number, number, number] {
  let h = hex.replace('#', '');
  if (h.length === 3) h = h.split('').map((c) => c + c).join('');
  const n = parseInt(h, 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}

export function rgbToHex(r: number, g: number, b: number): string {
  const c = (v: number) => Math.max(0, Math.min(255, Math.round(v))).toString(16).padStart(2, '0');
  return '#' + c(r) + c(g) + c(b);
}

export function rgbToHsl(r: number, g: number, b: number): [number, number, number] {
  r /= 255; g /= 255; b /= 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  let h = 0, s = 0;
  const l = (max + min) / 2;
  if (max !== min) {
    const d = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    if (max === r) h = (g - b) / d + (g < b ? 6 : 0);
    else if (max === g) h = (b - r) / d + 2;
    else h = (r - g) / d + 4;
    h *= 60;
  }
  return [h, s, l];
}

export function hslToHex(h: number, s: number, l: number): string {
  h = ((h % 360) + 360) % 360;
  s = Math.max(0, Math.min(1, s));
  l = Math.max(0, Math.min(1, l));
  const c = (1 - Math.abs(2 * l - 1)) * s;
  const x = c * (1 - Math.abs(((h / 60) % 2) - 1));
  const m = l - c / 2;
  let r = 0, g = 0, b = 0;
  if (h < 60) [r, g, b] = [c, x, 0];
  else if (h < 120) [r, g, b] = [x, c, 0];
  else if (h < 180) [r, g, b] = [0, c, x];
  else if (h < 240) [r, g, b] = [0, x, c];
  else if (h < 300) [r, g, b] = [x, 0, c];
  else [r, g, b] = [c, 0, x];
  return rgbToHex((r + m) * 255, (g + m) * 255, (b + m) * 255);
}

/** Gira o matiz (graus). */
export function hue(hex: string, deg: number): string {
  if (!deg) return hex;
  const k = 'h' + hex + deg;
  let v = cache.get(k);
  if (!v) {
    const [h, s, l] = rgbToHsl(...hexToRgb(hex));
    v = hslToHex(h + deg, s, l);
    cache.set(k, v);
  }
  return v;
}

/** Clareia (amt > 0) ou escurece (amt < 0) em luminosidade HSL. */
export function shade(hex: string, amt: number): string {
  const k = 's' + hex + amt;
  let v = cache.get(k);
  if (!v) {
    const [h, s, l] = rgbToHsl(...hexToRgb(hex));
    v = hslToHex(h, s, amt > 0 ? l + (1 - l) * amt : l * (1 + amt));
    cache.set(k, v);
  }
  return v;
}

export function mix(a: string, b: string, t: number): string {
  if (t <= 0) return a;
  if (t >= 1) return b;
  const q = Math.round(t * 50) / 50;
  const k = 'm' + a + b + q;
  let v = cache.get(k);
  if (!v) {
    const A = hexToRgb(a), B = hexToRgb(b);
    v = rgbToHex(A[0] + (B[0] - A[0]) * q, A[1] + (B[1] - A[1]) * q, A[2] + (B[2] - A[2]) * q);
    cache.set(k, v);
  }
  return v;
}

export function rgba(hex: string, a: number): string {
  const [r, g, b] = hexToRgb(hex);
  return `rgba(${r},${g},${b},${a.toFixed(3)})`;
}

/** Dessatura/escurece (usado para regiões trancadas, silhuetas etc.). */
export function mute(hex: string, amt: number): string {
  const [h, s, l] = rgbToHsl(...hexToRgb(hex));
  return hslToHex(h, s * (1 - amt), l);
}

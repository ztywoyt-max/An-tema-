// Botões de interface presos a pontos do mundo 3D (nós do mapa, regiões).
import { app } from '../app.ts';
import { project } from '../render/world3d.ts';

interface Marker { el: HTMLElement; x: number; y: number; z: number }

export class Markers {
  list: Marker[] = [];
  layer: HTMLElement;
  constructor(layer: HTMLElement) {
    this.layer = layer;
  }
  add(el: HTMLElement, x: number, y: number, z: number): Marker {
    const m = { el, x, y, z };
    this.list.push(m);
    this.layer.append(el);
    return m;
  }
  clear(): void {
    for (const m of this.list) m.el.remove();
    this.list = [];
  }
  update(): void {
    const W = innerWidth, H = innerHeight;
    for (const m of this.list) {
      const q = project(m.x, m.y, m.z);
      if (!q) {
        m.el.style.display = 'none';
        continue;
      }
      const x = q.x / app.dpr, y = q.y / app.dpr;
      if (x < -80 || x > W + 80 || y < -40 || y > H + 120) {
        m.el.style.display = 'none';
        continue;
      }
      m.el.style.display = '';
      m.el.style.left = x.toFixed(1) + 'px';
      m.el.style.top = y.toFixed(1) + 'px';
      m.el.style.zIndex = String(Math.max(0, 1000 - Math.round(q.z * 10)));
    }
  }
}

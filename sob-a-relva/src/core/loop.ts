// Relógio do jogo: tempo escalável (velocidade 1x/2x), hit-stop (congela o mundo por alguns ms),
// esperas e interpolações que respeitam esse relógio.
export const clock = { t: 0, real: 0, scale: 1, stop: 0 };

interface Waiter { at: number; res: () => void }
interface Tween {
  obj: Record<string, number>;
  keys: string[];
  from: number[];
  to: number[];
  start: number;
  dur: number;
  ease: (x: number) => number;
  res: () => void;
}

let waiters: Waiter[] = [];
let tweens: Tween[] = [];

export const ease = {
  linear: (x: number) => x,
  outCubic: (x: number) => 1 - Math.pow(1 - x, 3),
  inCubic: (x: number) => x * x * x,
  inOutSine: (x: number) => -(Math.cos(Math.PI * x) - 1) / 2,
  outBack: (x: number) => {
    const c1 = 1.70158, c3 = c1 + 1;
    return 1 + c3 * Math.pow(x - 1, 3) + c1 * Math.pow(x - 1, 2);
  },
  outElastic: (x: number) =>
    x === 0 ? 0 : x === 1 ? 1 : Math.pow(2, -10 * x) * Math.sin((x * 10 - 0.75) * ((2 * Math.PI) / 3)) + 1,
  inBack: (x: number) => 2.70158 * x * x * x - 1.70158 * x * x,
};

export function wait(ms: number): Promise<void> {
  return new Promise((res) => waiters.push({ at: clock.t + ms, res }));
}

export function hitstop(ms: number): void {
  clock.stop = Math.max(clock.stop, ms);
}

export function tween<T extends object>(
  obj: T,
  to: Partial<Record<keyof T, number>>,
  dur: number,
  easing: (x: number) => number = ease.outCubic,
): Promise<void> {
  const o = obj as unknown as Record<string, number>;
  const keys = Object.keys(to);
  // cancela interpolações anteriores nas mesmas propriedades
  for (const tw of tweens) {
    if (tw.obj === o) {
      for (const k of keys) {
        const i = tw.keys.indexOf(k);
        if (i >= 0) {
          tw.keys.splice(i, 1);
          tw.from.splice(i, 1);
          tw.to.splice(i, 1);
        }
      }
    }
  }
  return new Promise((res) => {
    tweens.push({
      obj: o,
      keys,
      from: keys.map((k) => o[k]),
      to: keys.map((k) => (to as Record<string, number>)[k]),
      start: clock.t,
      dur: Math.max(1, dur),
      ease: easing,
      res,
    });
  });
}

/** Avança o relógio. Retorna o dt de jogo (0 durante hit-stop). */
export function advance(realDt: number): number {
  clock.real += realDt;
  if (clock.stop > 0) {
    clock.stop -= realDt;
    return 0;
  }
  const dt = realDt * clock.scale;
  clock.t += dt;
  if (tweens.length) {
    const done: Tween[] = [];
    for (const tw of tweens) {
      const p = Math.min(1, (clock.t - tw.start) / tw.dur);
      const e = tw.ease(p);
      for (let i = 0; i < tw.keys.length; i++) tw.obj[tw.keys[i]] = tw.from[i] + (tw.to[i] - tw.from[i]) * e;
      if (p >= 1) done.push(tw);
    }
    if (done.length) {
      tweens = tweens.filter((t) => !done.includes(t));
      for (const d of done) d.res();
    }
  }
  if (waiters.length) {
    const ready = waiters.filter((w) => w.at <= clock.t);
    if (ready.length) {
      waiters = waiters.filter((w) => w.at > clock.t);
      for (const w of ready) w.res();
    }
  }
  return dt;
}

/** Interrompe tudo (troca de tela). Promessas pendentes nunca resolvem. */
export function resetTimers(): void {
  waiters = [];
  tweens = [];
  clock.stop = 0;
  clock.scale = 1;
}

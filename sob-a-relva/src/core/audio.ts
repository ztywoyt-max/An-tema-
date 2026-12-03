// Áudio 100% sintetizado (WebAudio): efeitos de impacto e trilha generativa por clima.
// Nada é baixado — funciona offline e dentro de qualquer página.

export type Sfx =
  | 'hit' | 'heavy' | 'crit' | 'slash' | 'whoosh' | 'magic' | 'heal' | 'poison' | 'parry' | 'dodge'
  | 'ui' | 'uiBack' | 'coin' | 'levelup' | 'roar' | 'death' | 'buzz' | 'victory' | 'defeat' | 'fire'
  | 'silk' | 'shield' | 'chirp' | 'thud' | 'equip' | 'page' | 'miss' | 'qte' | 'perfect' | 'splash';

export type Mood = 'title' | 'village' | 'explore' | 'battle' | 'boss' | 'silence';

interface Vol { sfx: number; music: number }

let ac: AudioContext | null = null;
let master: GainNode;
let sfxBus: GainNode;
let musicBus: GainNode;
let verbSend: GainNode;
let noise: AudioBuffer;
const vol: Vol = { sfx: 0.8, music: 0.5 };

function ctx(): AudioContext | null {
  return ac;
}

/** Deve ser chamada a partir de um toque/clique (política de autoplay). */
export function unlockAudio(): void {
  try {
    if (!ac) {
      const AC = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!AC) return;
      ac = new AC();
      master = ac.createGain();
      master.gain.value = 0.9;
      const comp = ac.createDynamicsCompressor();
      comp.threshold.value = -14;
      comp.ratio.value = 4;
      master.connect(comp).connect(ac.destination);
      sfxBus = ac.createGain();
      musicBus = ac.createGain();
      sfxBus.gain.value = vol.sfx;
      musicBus.gain.value = vol.music * 0.55;
      sfxBus.connect(master);
      musicBus.connect(master);
      // reverberação simples (impulso de ruído decrescente)
      const len = ac.sampleRate * 1.8;
      const ir = ac.createBuffer(2, len, ac.sampleRate);
      for (let c = 0; c < 2; c++) {
        const d = ir.getChannelData(c);
        for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 2.6);
      }
      const verb = ac.createConvolver();
      verb.buffer = ir;
      verbSend = ac.createGain();
      verbSend.gain.value = 0.32;
      verbSend.connect(verb).connect(master);
      noise = ac.createBuffer(1, ac.sampleRate, ac.sampleRate);
      const nd = noise.getChannelData(0);
      for (let i = 0; i < nd.length; i++) nd[i] = Math.random() * 2 - 1;
    }
    if (ac.state === 'suspended') void ac.resume();
    if (pendingMood) {
      const m = pendingMood;
      pendingMood = null;
      playMusic(m.mood, m.key);
    }
  } catch {
    ac = null;
  }
}

export function setVolumes(sfx: number, music: number): void {
  vol.sfx = sfx;
  vol.music = music;
  if (ac) {
    sfxBus.gain.setTargetAtTime(sfx, ac.currentTime, 0.05);
    musicBus.gain.setTargetAtTime(music * 0.55, ac.currentTime, 0.2);
  }
}

// ---------- blocos de síntese ----------
function env(g: GainNode, t: number, a: number, peak: number, d: number): void {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(Math.max(0.0002, peak), t + a);
  g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
}

function osc(type: OscillatorType, f0: number, f1: number, t: number, dur: number, peak: number, out: AudioNode, a = 0.005, verb = 0): void {
  const c = ac!;
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type;
  o.frequency.setValueAtTime(f0, t);
  if (f1 !== f0) o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + dur);
  env(g, t, a, peak, dur);
  o.connect(g).connect(out);
  if (verb) {
    const s = c.createGain();
    s.gain.value = verb;
    g.connect(s).connect(verbSend);
  }
  o.start(t);
  o.stop(t + a + dur + 0.05);
}

function burst(t: number, dur: number, peak: number, filter: BiquadFilterType, f0: number, f1: number, out: AudioNode, q = 1, verb = 0): void {
  const c = ac!;
  const s = c.createBufferSource();
  s.buffer = noise;
  s.playbackRate.value = 0.8 + Math.random() * 0.4;
  const bf = c.createBiquadFilter();
  bf.type = filter;
  bf.Q.value = q;
  bf.frequency.setValueAtTime(f0, t);
  bf.frequency.exponentialRampToValueAtTime(Math.max(30, f1), t + dur);
  const g = c.createGain();
  env(g, t, 0.004, peak, dur);
  s.connect(bf).connect(g).connect(out);
  if (verb) {
    const sv = c.createGain();
    sv.gain.value = verb;
    g.connect(sv).connect(verbSend);
  }
  s.start(t, Math.random() * 0.5);
  s.stop(t + dur + 0.1);
}

const PENTA = [0, 2, 4, 7, 9, 12, 14, 16];
const note = (base: number, semi: number) => base * Math.pow(2, semi / 12);

export function sfx(name: Sfx, opts: { pitch?: number; vol?: number } = {}): void {
  const c = ctx();
  if (!c || c.state !== 'running') return;
  const t = c.currentTime + 0.005;
  const p = opts.pitch ?? 1;
  const v = opts.vol ?? 1;
  const out = sfxBus;
  switch (name) {
    case 'hit':
      burst(t, 0.09, 0.7 * v, 'bandpass', 1800 * p, 500, out, 0.8);
      osc('sine', 150 * p, 48, t, 0.16, 0.9 * v, out);
      break;
    case 'heavy':
      burst(t, 0.18, 0.8 * v, 'lowpass', 2200 * p, 200, out, 0.7, 0.2);
      osc('sine', 110 * p, 35, t, 0.32, 1.1 * v, out);
      osc('triangle', 70 * p, 30, t, 0.3, 0.5 * v, out);
      break;
    case 'crit':
      burst(t, 0.06, 0.9 * v, 'highpass', 5000, 2000, out, 0.5);
      burst(t + 0.01, 0.22, 0.8 * v, 'bandpass', 1400 * p, 300, out, 0.9, 0.3);
      osc('sine', 180 * p, 40, t, 0.35, 1.1 * v, out);
      osc('square', 1200 * p, 900, t, 0.05, 0.12 * v, out);
      break;
    case 'slash':
      burst(t, 0.16, 0.55 * v, 'bandpass', 2500 * p, 7000, out, 1.6);
      break;
    case 'whoosh':
      burst(t, 0.26, 0.4 * v, 'bandpass', 400 * p, 2400, out, 1.2);
      break;
    case 'dodge':
      burst(t, 0.2, 0.45 * v, 'bandpass', 900 * p, 3800, out, 2);
      osc('sine', 600 * p, 1100, t, 0.1, 0.12 * v, out);
      break;
    case 'miss':
      burst(t, 0.18, 0.3 * v, 'bandpass', 1400, 600, out, 2);
      break;
    case 'parry':
      osc('square', 1500 * p, 1300, t, 0.06, 0.25 * v, out, 0.002, 0.4);
      osc('triangle', 2400 * p, 2200, t, 0.45, 0.35 * v, out, 0.002, 0.6);
      osc('sine', 3600 * p, 3500, t + 0.01, 0.35, 0.18 * v, out, 0.002, 0.6);
      burst(t, 0.05, 0.6 * v, 'highpass', 4000, 3000, out);
      break;
    case 'magic':
      for (let i = 0; i < 4; i++) osc('triangle', note(520 * p, PENTA[i * 2]), note(520 * p, PENTA[i * 2]), t + i * 0.05, 0.4, 0.18 * v, out, 0.01, 0.6);
      burst(t, 0.4, 0.12 * v, 'highpass', 6000, 9000, out, 0.5, 0.5);
      break;
    case 'heal':
      for (let i = 0; i < 5; i++) osc('sine', note(660 * p, PENTA[i + 2]), note(660 * p, PENTA[i + 2]), t + i * 0.07, 0.6, 0.14 * v, out, 0.01, 0.8);
      break;
    case 'poison':
      for (let i = 0; i < 4; i++) {
        const f = 200 + Math.random() * 300;
        osc('sine', f * p, f * 2.2 * p, t + i * 0.06, 0.07, 0.25 * v, out);
      }
      break;
    case 'fire':
      burst(t, 0.5, 0.5 * v, 'lowpass', 900 * p, 3000, out, 0.6, 0.3);
      osc('sawtooth', 90 * p, 50, t, 0.4, 0.12 * v, out);
      break;
    case 'silk':
      osc('sine', 1800 * p, 600, t, 0.25, 0.12 * v, out, 0.01, 0.4);
      burst(t, 0.22, 0.25 * v, 'highpass', 5000, 8000, out, 0.8);
      break;
    case 'shield':
      osc('triangle', 330 * p, 660, t, 0.35, 0.22 * v, out, 0.02, 0.6);
      osc('sine', 990 * p, 1320, t + 0.05, 0.4, 0.12 * v, out, 0.02, 0.6);
      break;
    case 'ui':
      osc('sine', 820 * p, 640, t, 0.05, 0.25 * v, out, 0.001);
      burst(t, 0.02, 0.2 * v, 'highpass', 3000, 3000, out);
      break;
    case 'uiBack':
      osc('sine', 560 * p, 380, t, 0.06, 0.22 * v, out, 0.001);
      break;
    case 'page':
      burst(t, 0.22, 0.25 * v, 'bandpass', 2600, 1200, out, 0.7);
      break;
    case 'equip':
      osc('triangle', 300 * p, 200, t, 0.08, 0.3 * v, out, 0.002);
      burst(t + 0.02, 0.05, 0.3 * v, 'bandpass', 2400, 1800, out, 1.5);
      break;
    case 'coin':
      for (let i = 0; i < 5; i++) burst(t + i * 0.035 + Math.random() * 0.02, 0.03, 0.35 * v, 'bandpass', 3000 + Math.random() * 2500, 2500, out, 3);
      osc('sine', 1320 * p, 1320, t + 0.05, 0.2, 0.08 * v, out, 0.005, 0.5);
      break;
    case 'levelup':
      [0, 4, 7, 12, 16].forEach((s, i) => osc('triangle', note(440 * p, s), note(440 * p, s), t + i * 0.08, 0.5, 0.2 * v, out, 0.01, 0.7));
      break;
    case 'victory':
      [0, 4, 7, 12, 7, 12, 16].forEach((s, i) => osc('triangle', note(392 * p, s), note(392 * p, s), t + i * 0.11, 0.45, 0.18 * v, out, 0.01, 0.6));
      break;
    case 'defeat':
      [12, 7, 3, 0].forEach((s, i) => osc('triangle', note(220 * p, s), note(220 * p, s), t + i * 0.22, 0.7, 0.18 * v, out, 0.02, 0.6));
      break;
    case 'roar': {
      const o = c.createOscillator();
      const g = c.createGain();
      const lfo = c.createOscillator();
      const lg = c.createGain();
      const sh = c.createWaveShaper();
      const curve = new Float32Array(256);
      for (let i = 0; i < 256; i++) {
        const x = (i / 128) - 1;
        curve[i] = Math.tanh(x * 4);
      }
      sh.curve = curve;
      o.type = 'sawtooth';
      o.frequency.setValueAtTime(90 * p, t);
      o.frequency.linearRampToValueAtTime(60 * p, t + 1.2);
      lfo.frequency.value = 22;
      lg.gain.value = 18;
      lfo.connect(lg).connect(o.frequency);
      env(g, t, 0.08, 0.5 * v, 1.2);
      o.connect(sh).connect(g).connect(out);
      const sv = c.createGain();
      sv.gain.value = 0.5;
      g.connect(sv).connect(verbSend);
      o.start(t);
      lfo.start(t);
      o.stop(t + 1.4);
      lfo.stop(t + 1.4);
      burst(t, 1.0, 0.4 * v, 'lowpass', 600, 150, out, 0.6, 0.4);
      break;
    }
    case 'death':
      osc('triangle', 500 * p, 90, t, 0.45, 0.25 * v, out);
      burst(t, 0.3, 0.3 * v, 'lowpass', 1500, 200, out);
      break;
    case 'buzz': {
      const o = c.createOscillator();
      const g = c.createGain();
      o.type = 'sawtooth';
      o.frequency.setValueAtTime(180 * p, t);
      o.frequency.linearRampToValueAtTime(230 * p, t + 0.4);
      const bf = c.createBiquadFilter();
      bf.type = 'bandpass';
      bf.frequency.value = 900;
      env(g, t, 0.05, 0.15 * v, 0.45);
      o.connect(bf).connect(g).connect(out);
      o.start(t);
      o.stop(t + 0.6);
      break;
    }
    case 'chirp':
      for (let i = 0; i < 3; i++) osc('sine', 4200 * p, 4600 * p, t + i * 0.06, 0.04, 0.08 * v, out, 0.003);
      break;
    case 'thud':
      osc('sine', 90 * p, 40, t, 0.2, 0.7 * v, out);
      burst(t, 0.08, 0.3 * v, 'lowpass', 800, 200, out);
      break;
    case 'splash':
      burst(t, 0.35, 0.45 * v, 'bandpass', 1200 * p, 400, out, 0.8, 0.3);
      for (let i = 0; i < 3; i++) osc('sine', 700 + Math.random() * 600, 1400, t + 0.05 + i * 0.05, 0.06, 0.1 * v, out);
      break;
    case 'qte':
      osc('sine', 1100 * p, 1100, t, 0.06, 0.12 * v, out, 0.002);
      break;
    case 'perfect':
      osc('triangle', 1320 * p, 1320, t, 0.3, 0.22 * v, out, 0.002, 0.6);
      osc('triangle', 1980 * p, 1980, t + 0.05, 0.35, 0.18 * v, out, 0.002, 0.6);
      break;
  }
}

// ---------- trilha generativa ----------
interface MoodDef { base: number; scale: number[]; bpm: number; drums: number; pad: number[]; dark: boolean }
const MOODS: Record<Exclude<Mood, 'silence'>, MoodDef> = {
  title: { base: 220, scale: [0, 2, 4, 7, 9], bpm: 72, drums: 0, pad: [0, 7, 16], dark: false },
  village: { base: 247, scale: [0, 2, 4, 7, 9], bpm: 84, drums: 0.3, pad: [0, 4, 7], dark: false },
  explore: { base: 196, scale: [0, 2, 3, 7, 9], bpm: 76, drums: 0.15, pad: [0, 7, 15], dark: false },
  battle: { base: 165, scale: [0, 3, 5, 7, 10], bpm: 118, drums: 1, pad: [0, 7, 12], dark: true },
  boss: { base: 147, scale: [0, 1, 5, 7, 8], bpm: 132, drums: 1.3, pad: [0, 6, 12], dark: true },
};

let musicTimer: number | null = null;
let current: { mood: Mood; key: number } | null = null;
let pendingMood: { mood: Mood; key: number } | null = null;
let step = 0;
let nextTime = 0;
let padNodes: { o: OscillatorNode[]; g: GainNode } | null = null;

export function playMusic(mood: Mood, key = 0): void {
  if (!ac) {
    pendingMood = { mood, key };
    return;
  }
  if (current && current.mood === mood && current.key === key) return;
  stopMusic();
  current = { mood, key };
  if (mood === 'silence') return;
  const def = MOODS[mood];
  const base = def.base * Math.pow(2, key / 12);
  // pad contínuo
  const g = ac.createGain();
  g.gain.setValueAtTime(0.0001, ac.currentTime);
  g.gain.exponentialRampToValueAtTime(def.dark ? 0.05 : 0.04, ac.currentTime + 2.5);
  const lp = ac.createBiquadFilter();
  lp.type = 'lowpass';
  lp.frequency.value = def.dark ? 700 : 1100;
  lp.connect(g).connect(musicBus);
  const os: OscillatorNode[] = [];
  for (const semi of def.pad) {
    for (const det of [-6, 6]) {
      const o = ac.createOscillator();
      o.type = 'triangle';
      o.frequency.value = note(base / 2, semi);
      o.detune.value = det;
      o.connect(lp);
      o.start();
      os.push(o);
    }
  }
  const sv = ac.createGain();
  sv.gain.value = 0.6;
  g.connect(sv).connect(verbSend);
  padNodes = { o: os, g };
  step = 0;
  nextTime = ac.currentTime + 0.1;
  musicTimer = window.setInterval(() => schedule(def, base), 60);
}

export function stopMusic(): void {
  if (musicTimer !== null) clearInterval(musicTimer);
  musicTimer = null;
  if (padNodes && ac) {
    const { o, g } = padNodes;
    g.gain.cancelScheduledValues(ac.currentTime);
    g.gain.setTargetAtTime(0.0001, ac.currentTime, 0.4);
    for (const x of o) x.stop(ac.currentTime + 1.5);
  }
  padNodes = null;
  current = null;
}

function pluck(f: number, t: number, peak: number): void {
  osc('sine', f, f, t, 0.9, peak, musicBus, 0.004, 0.5);
  osc('sine', f * 3, f * 3, t, 0.18, peak * 0.25, musicBus, 0.002, 0.3);
}

function schedule(def: MoodDef, base: number): void {
  if (!ac) return;
  const spb = 60 / def.bpm / 2; // colcheias
  while (nextTime < ac.currentTime + 0.25) {
    const t = nextTime;
    const bar = step % 16;
    // melodia (calimba): notas esparsas da escala
    const density = def.dark ? 0.42 : 0.3;
    if (Math.random() < density || bar === 0) {
      const deg = def.scale[Math.floor(Math.random() * def.scale.length)] + (Math.random() < 0.3 ? 12 : 0);
      pluck(note(base, deg), t, def.dark ? 0.06 : 0.07);
    }
    // percussão de madeira e chocalho de sementes
    if (def.drums > 0) {
      if (bar % 4 === 0 && (def.drums >= 1 || bar % 8 === 0)) osc('sine', 130, 55, t, 0.16, 0.22 * Math.min(1, def.drums), musicBus);
      if (def.drums >= 1 && bar % 8 === 6) osc('sine', 110, 50, t, 0.12, 0.16, musicBus);
      if (bar % 2 === 1 && Math.random() < def.drums * 0.7) burst(t, 0.04, 0.05 * def.drums, 'highpass', 6000, 6000, musicBus);
      if (def.drums > 1.1 && bar % 4 === 2) osc('triangle', 240, 120, t, 0.08, 0.08, musicBus);
    }
    // grilos no fundo nas cenas calmas
    if (!def.dark && Math.random() < 0.03) {
      for (let i = 0; i < 3; i++) osc('sine', 4300, 4500, t + i * 0.05, 0.03, 0.012, musicBus, 0.003);
    }
    step++;
    nextTime += spb;
  }
}

#!/usr/bin/env python3
"""Áudio procedural do jogo (provisório): efeitos, ambiências e músicas em OGG Vorbis.

Uso:
    python3 tools/audio/sintetizar.py            # gera tudo
    python3 tools/audio/sintetizar.py sfx        # só efeitos  (sfx | amb | musica)
    python3 tools/audio/sintetizar.py musica --only=menu,combate

Saída: assets/audio/{sfx,ambience,music}/*.ogg  (nomes usados por AudioDirector).
Paleta sonora: madeira, quitina, folhas, asas, kalimba, cordas dedilhadas e arcadas, sopro e coro —
um mundo pequeno e orgânico, sem sintetizadores "eletrônicos" óbvios.
"""
import os
import subprocess
import sys
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'audio')
RNG = np.random.default_rng(1234)


# =============================================================== DSP básico
def n_of(d):
    return max(1, int(round(d * SR)))


def tt(d):
    return np.arange(n_of(d)) / SR


def noise(n, color='white', rng=RNG):
    w = rng.standard_normal(n)
    if color == 'white':
        return w / 3.0
    f = np.fft.rfft(w)
    k = np.arange(len(f)) + 1.0
    f = f / (np.sqrt(k) if color == 'pink' else k)
    x = np.fft.irfft(f, n)
    return x / (np.max(np.abs(x)) + 1e-9)


def _sos(kind, fc, order=2):
    nyq = SR * 0.5
    if kind == 'band':
        lo, hi = max(10.0, fc[0]) / nyq, min(nyq * 0.98, fc[1]) / nyq
        return signal.butter(order, [lo, hi], btype='band', output='sos')
    return signal.butter(order, min(fc, nyq * 0.98) / nyq, btype=kind, output='sos')


def lp(x, fc, order=2):
    return signal.sosfilt(_sos('low', fc, order), x)


def hp(x, fc, order=2):
    return signal.sosfilt(_sos('high', fc, order), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(_sos('band', (lo, hi), order), x)


def sweep_filter(x, f_start, f_end, kind='band', width=0.5, block=512):
    """Filtro que varre a frequência ao longo do som (blocos com estado contínuo)."""
    out = np.zeros_like(x)
    nb = int(np.ceil(len(x) / block))
    zi = None
    for b in range(nb):
        f = f_start * (f_end / f_start) ** (b / max(1, nb - 1))
        if kind == 'band':
            sos = _sos('band', (f * (1 - width * 0.5), f * (1 + width * 0.5)), 2)
        else:
            sos = _sos(kind, f, 2)
        if zi is None or zi.shape != (sos.shape[0], 2):
            zi = np.zeros((sos.shape[0], 2))
        seg = x[b * block:(b + 1) * block]
        y, zi = signal.sosfilt(sos, seg, zi=zi)
        out[b * block:b * block + len(seg)] = y
    return out


def env_exp(n, decay, attack=0.002):
    t = np.arange(n) / SR
    e = np.exp(-t / max(decay, 1e-4))
    a = n_of(attack)
    if a > 1:
        e[:a] *= np.linspace(0, 1, a)
    return e


def env_adsr(n, a, d, s, r):
    e = np.ones(n) * s
    na, nd, nr = n_of(a), n_of(d), n_of(r)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na)
    if na < n:
        k = min(nd, n - na)
        e[na:na + k] = np.linspace(1, s, k)
    if nr < n:
        e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def fade(x, fi=0.003, fo=0.02):
    x = x.copy()
    a, b = min(len(x), n_of(fi)), min(len(x), n_of(fo))
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b)
    return x


def norm(x, peak=0.89):
    m = np.max(np.abs(x)) + 1e-9
    return x * (peak / m)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def place(buf, x, at):
    i = int(at * SR)
    if i >= len(buf):
        return
    k = min(len(x), len(buf) - i)
    buf[i:i + k] += x[:k]


_IR_CACHE = {}


def reverb_ir(size=1.6, damp=4000.0, seed=0):
    key = (round(size, 2), int(damp), seed)
    if key not in _IR_CACHE:
        r = np.random.default_rng(seed + 77)
        n = n_of(size)
        ir = r.standard_normal(n) * np.exp(-np.arange(n) / SR / (size / 6.0))
        ir = lp(ir, damp)
        ir[:n_of(0.012)] *= np.linspace(0, 1, n_of(0.012))
        _IR_CACHE[key] = ir / np.sqrt(np.sum(ir ** 2))
    return _IR_CACHE[key]


def reverb(x, size=1.6, wet=0.25, damp=4000.0, seed=0):
    ir = reverb_ir(size, damp, seed)
    y = signal.fftconvolve(np.concatenate([x, np.zeros(len(ir))]), ir)[:len(x) + len(ir)]
    dry = np.concatenate([x, np.zeros(len(ir))])
    return dry * (1 - wet) + y * wet * 0.6


def stereo_reverb(x, size=2.2, wet=0.3, damp=3500.0):
    left = reverb(x, size, wet, damp, 1)
    right = reverb(x, size, wet, damp, 2)
    return np.stack([left, right], axis=1)


def pan(x, p):
    """p em [-1, 1]; potência constante."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1)


def save(kind, name, x, quality=0.45):
    d = os.path.join(OUT, kind)
    os.makedirs(d, exist_ok=True)
    x = np.asarray(x, dtype=np.float64)
    x = np.clip(x, -1.0, 1.0)
    path = os.path.join(d, name + '.ogg')
    if x.shape[0] < SR * 8:
        sf.write(path, x.astype(np.float32), SR, format='OGG', subtype='VORBIS')
        return path
    # o codificador Vorbis da libsndfile falha com arquivos longos: usa WAV temporário + ffmpeg
    tmp = path[:-4] + '.tmp.wav'
    sf.write(tmp, x.astype(np.float32), SR, subtype='FLOAT')
    q = max(0, min(10, int(round(quality * 10))))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis',
                    '-q:a', str(q), path], check=True)
    os.remove(tmp)
    return path


# =============================================================== instrumentos
def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def karplus(freq, dur, bright=0.5, decay=0.996, rng=RNG):
    """Corda dedilhada (Karplus-Strong) vetorizada com lfilter."""
    n = n_of(dur)
    N = max(2, int(SR / freq))
    burst = rng.uniform(-1, 1, N)
    burst = lp(burst, 1200 + 9000 * bright) if N > 16 else burst
    exc = np.zeros(n)
    exc[:N] = burst
    a = np.zeros(N + 2)
    a[0] = 1.0
    a[N] = -decay * 0.5
    a[N + 1] = -decay * 0.5
    y = signal.lfilter([1.0], a, exc)
    return fade(y, 0.001, 0.05) * 0.6


def kalimba(freq, dur=1.6, vel=1.0):
    t = tt(dur)
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.9)
    x += 0.35 * np.sin(2 * np.pi * freq * 2.01 * t) * np.exp(-t / 0.35)
    x += 0.18 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t / 0.08)
    click = bp(noise(n_of(0.01)), 1500, 6000) * 0.5
    x[:len(click)] += click
    return fade(x * vel * 0.5, 0.001, 0.05)


def marimba(freq, dur=1.0, vel=1.0):
    t = tt(dur)
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.45)
    x += 0.25 * np.sin(2 * np.pi * freq * 3.93 * t) * np.exp(-t / 0.12)
    x += 0.1 * np.sin(2 * np.pi * freq * 9.2 * t) * np.exp(-t / 0.04)
    return fade(x * vel * 0.5, 0.001, 0.03)


def saw(freq, t, harmonics=24, vib=0.0, vib_rate=5.0):
    phase = 2 * np.pi * freq * t
    if vib > 0:
        phase += vib * np.sin(2 * np.pi * vib_rate * t) * freq / vib_rate * 0.02
    x = np.zeros_like(t)
    for k in range(1, harmonics + 1):
        if freq * k > SR * 0.45:
            break
        x += np.sin(k * phase) / k
    return x


def bowed(freq, dur, vel=0.8, attack=0.35, release=0.4, bright=2200.0, vib=1.0):
    t = tt(dur)
    x = saw(freq, t, 30, vib=vib, vib_rate=5.2)
    x = lp(x, bright)
    x += 0.04 * bp(noise(len(t)), freq * 2, freq * 6)
    return x * env_adsr(len(t), attack, 0.2, 0.85, release) * vel * 0.25


def pad(freqs, dur, vel=0.5, attack=1.2, release=1.5, bright=1800.0, detune=0.004):
    t = tt(dur)
    left = np.zeros_like(t)
    right = np.zeros_like(t)
    for f in freqs:
        for d, side in ((1 - detune, 0), (1 + detune, 1), (1.0, 2)):
            s = saw(f * d, t, 12)
            if side == 0:
                left += s
            elif side == 1:
                right += s
            else:
                left += s * 0.5
                right += s * 0.5
    e = env_adsr(len(t), attack, 0.5, 0.9, release)
    left = lp(left, bright) * e
    right = lp(right, bright) * e
    k = vel * 0.08 / max(1, len(freqs))
    return np.stack([left * k, right * k], axis=1)


def flute(freq, dur, vel=0.7):
    t = tt(dur)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.0 * t) * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * freq * np.cumsum(vib) / SR
    x = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)
    breath = bp(noise(len(t)), freq * 0.9, freq * 3.5) * 0.12
    e = env_adsr(len(t), 0.08, 0.1, 0.8, min(0.25, dur * 0.4))
    return (x + breath) * e * vel * 0.3


def choir(freq, dur, vel=0.6, vowel='o'):
    t = tt(dur)
    src = saw(freq, t, 40, vib=1.5, vib_rate=4.6) + saw(freq * 1.003, t, 40) * 0.7
    forms = {'a': [(700, 1.0), (1220, 0.5), (2600, 0.25)], 'o': [(450, 1.0), (800, 0.45), (2830, 0.15)],
             'u': [(325, 1.0), (700, 0.3), (2530, 0.1)]}[vowel]
    y = np.zeros_like(t)
    for f, g in forms:
        y += bp(src, f * 0.85, f * 1.15) * g
    return y * env_adsr(len(t), 0.6, 0.3, 0.85, 0.8) * vel * 0.35


def brass(freq, dur, vel=0.7):
    t = tt(dur)
    e = env_adsr(len(t), 0.12, 0.2, 0.8, 0.3)
    x = saw(freq, t, 30, vib=0.6)
    cutoff_env = 600 + 2400 * e
    # filtro que abre com o envelope (blocos)
    y = np.zeros_like(x)
    blk = 512
    zi = np.zeros((1, 2))
    for b in range(0, len(x), blk):
        sos = _sos('low', float(cutoff_env[min(b, len(x) - 1)]), 2)
        seg, zi = signal.sosfilt(sos, x[b:b + blk], zi=zi)
        y[b:b + blk] = seg
    return y * e * vel * 0.28


def drum(f0=90, f1=48, dur=0.5, vel=1.0, slap=0.35):
    t = tt(dur)
    f = f1 + (f0 - f1) * np.exp(-t / 0.05)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (dur * 0.35))
    s = bp(noise(len(t)), 300, 2500) * np.exp(-t / 0.025) * slap
    return (x + s) * vel * 0.7


def taiko(vel=1.0):
    return drum(110, 42, 1.2, vel, 0.5) + lp(noise(n_of(1.2)), 200) * env_exp(n_of(1.2), 0.25) * 0.3 * vel


def shaker(vel=0.5, dur=0.09):
    n = n_of(dur)
    return hp(noise(n), 5000) * env_adsr(n, 0.01, 0.02, 0.4, dur * 0.6) * vel * 0.5


def woodblock(freq=950, vel=0.6):
    n = n_of(0.12)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.025) + bp(noise(n), freq * 0.8, freq * 2.2) * np.exp(-t / 0.01)
    return x * vel * 0.6


# =============================================================== composição
SCALES = {
    'dorian': [0, 2, 3, 5, 7, 9, 10], 'aeolian': [0, 2, 3, 5, 7, 8, 10], 'major': [0, 2, 4, 5, 7, 9, 11],
    'lydian': [0, 2, 4, 6, 7, 9, 11], 'phrygian': [0, 1, 3, 5, 7, 8, 10], 'harmonic': [0, 2, 3, 5, 7, 8, 11],
}


def chord_notes(root_midi, quality):
    iv = {'m': [0, 3, 7], 'M': [0, 4, 7], 'm7': [0, 3, 7, 10], 'M7': [0, 4, 7, 11], 'm9': [0, 3, 7, 10, 14],
          'sus2': [0, 2, 7], 'sus4': [0, 5, 7], 'add9': [0, 4, 7, 14], 'dim': [0, 3, 6]}[quality]
    return [root_midi + i for i in iv]


class Song:
    def __init__(self, bpm, bars, beats=4, tail=4.0):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bars = bars
        self.beats = beats
        self.length = bars * beats * self.beat
        self.buf = np.zeros((n_of(self.length + tail), 2))

    def at(self, bar, beat):
        return (bar * self.beats + beat) * self.beat

    def add(self, x, at, p=0.0, gain=1.0):
        if x.ndim == 1:
            x = pan(x, p)
        i = int(at * SR)
        if i >= len(self.buf):
            return
        k = min(len(x), len(self.buf) - i)
        self.buf[i:i + k] += x[:k] * gain

    def render(self, loop=True, rev=(2.4, 0.28), peak=0.8):
        y = self.buf
        left = reverb(y[:, 0], rev[0], rev[1], 3800, 1)
        right = reverb(y[:, 1], rev[0], rev[1], 3800, 2)
        n = min(len(left), len(right))
        out = np.stack([left[:n], right[:n]], axis=1)
        if loop:
            L = n_of(self.length)
            body = out[:L].copy()
            tail = out[L:]
            k = min(len(tail), L)
            body[:k] += tail[:k]   # cauda volta ao início: emenda sem corte
            out = body
        else:
            out = out.copy()
            out[-n_of(0.5):] *= np.linspace(1, 0, n_of(0.5))[:, None]
        return norm(out, peak)


def melody_phrase(rng, scale, root, length_beats, rhythm_pool, start_deg=4, span=(0, 9)):
    """Frase em graus da escala com passos curtos; termina em nota do acorde."""
    notes = []
    t = 0.0
    deg = start_deg
    while t < length_beats - 0.01:
        d = rhythm_pool[rng.integers(len(rhythm_pool))]
        d = min(d, length_beats - t)
        step = rng.choice([-2, -1, -1, 0, 1, 1, 2, 3], p=[0.08, 0.22, 0.12, 0.06, 0.22, 0.14, 0.1, 0.06])
        deg = int(np.clip(deg + step, span[0], span[1]))
        rest = rng.random() < 0.12 and t > 0
        if not rest:
            octv, idx = divmod(deg, len(scale))
            notes.append((t, d, root + scale[idx] + 12 * octv))
        t += d
    return notes


def track_generic(name, bpm, bars, key, mode, prog, inst, seed, rev=(2.4, 0.28), loop=True):
    rng = np.random.default_rng(seed)
    s = Song(bpm, bars)
    scale = SCALES[mode]
    beats = s.beats
    # melodia: duas frases (A, B) repetidas A A' B A
    phrA = melody_phrase(rng, scale, key + 12, beats * 2, inst.get('rhythm', [1.0, 0.5, 0.5, 1.5, 2.0]))
    phrB = melody_phrase(rng, scale, key + 12, beats * 2, inst.get('rhythm', [1.0, 0.5, 0.5, 1.5, 2.0]), start_deg=6)
    for bar in range(bars):
        root_deg, q = prog[bar % len(prog)]
        root = key + scale[root_deg % 7] + (12 if root_deg >= 7 else 0)
        ch = chord_notes(root, q)
        bt = s.at(bar, 0)
        if 'pad' in inst:
            s.add(pad([midi(m) for m in ch], s.beat * beats + 0.8, inst['pad'], attack=0.9, release=1.2,
                      bright=inst.get('pad_bright', 1800)), bt)
        if 'drone' in inst:
            s.add(bowed(midi(root - 24), s.beat * beats + 0.3, inst['drone'], attack=0.6, release=0.6, bright=900), bt, -0.1)
        if 'bass' in inst:
            for b in inst.get('bass_beats', [0, 2]):
                s.add(karplus(midi(root - 12 if root - 12 >= 36 else root), s.beat * 2, 0.35, 0.997, rng), s.at(bar, b), 0.0, inst['bass'])
        if 'arp' in inst:
            step = inst.get('arp_step', 0.5)
            k = 0
            b = 0.0
            seq = ch + [ch[1] + 12, ch[0] + 12]
            while b < beats - 0.01:
                if rng.random() > inst.get('arp_skip', 0.15):
                    m = seq[(k * inst.get('arp_dir', 1)) % len(seq)] + 12
                    v = inst['arp'] * (0.75 + 0.25 * rng.random()) * (1.15 if b == 0 else 1.0)
                    fn = marimba if inst.get('arp_inst') == 'marimba' else kalimba
                    s.add(fn(midi(m), 1.2, v), bt + b * s.beat, 0.35 * np.sin(k * 1.7))
                k += 1
                b += step
        if 'perc' in inst:
            inst['perc'](s, bar, rng)
        if 'lead' in inst and bar >= inst.get('lead_from', 4) and bar < bars - inst.get('lead_until', 0):
            pi = (bar - inst.get('lead_from', 4)) // 2
            half = (bar - inst.get('lead_from', 4)) % 2
            phrase = [phrA, phrA, phrB, phrA][pi % 4]
            for (t0, d, m) in phrase:
                if half * beats <= t0 < (half + 1) * beats:
                    fnl = inst.get('lead_fn', flute)
                    s.add(fnl(midi(m), d * s.beat * 0.95, inst['lead']), bt + (t0 - half * beats) * s.beat, 0.1)
    return save('music', name, s.render(loop, rev))


def perc_explore(s, bar, rng):
    for i in range(8):
        if rng.random() < 0.7:
            s.add(shaker(0.25 if i % 2 else 0.4), s.at(bar, i * 0.5), 0.4)
    if bar % 2 == 1:
        s.add(woodblock(1100, 0.25), s.at(bar, 3.5), -0.5)


def perc_vila(s, bar, rng):
    s.add(woodblock(800, 0.35), s.at(bar, 0), -0.4)
    s.add(woodblock(1200, 0.22), s.at(bar, 1.5), 0.4)
    s.add(woodblock(800, 0.28), s.at(bar, 2.5), -0.4)
    for i in range(4):
        s.add(shaker(0.18), s.at(bar, i + 0.5), 0.5)


def perc_danger(s, bar, rng):
    for i in range(16):
        if rng.random() < 0.35:
            s.add(woodblock(2400 + rng.integers(0, 800), 0.12), s.at(bar, i * 0.25), rng.uniform(-0.8, 0.8))
    if bar % 2 == 0:
        s.add(drum(70, 40, 1.0, 0.45, 0.1), s.at(bar, 0), 0.0)


def perc_combat(s, bar, rng):
    pat = [1, 0, 0.5, 0, 1, 0.5, 0, 0.6]
    for i, v in enumerate(pat):
        if v:
            s.add(drum(95, 50, 0.4, v * 0.9, 0.4), s.at(bar, i * 0.5), -0.1)
    for i in range(8):
        s.add(shaker(0.35 if i % 2 else 0.2, 0.07), s.at(bar, i * 0.5 + 0.25), 0.5)
    s.add(drum(220, 160, 0.18, 0.5, 0.8), s.at(bar, 1), 0.3)
    s.add(drum(220, 160, 0.18, 0.5, 0.8), s.at(bar, 3), 0.3)
    if bar % 4 == 3:
        for k in range(4):
            s.add(drum(180 - k * 20, 90, 0.25, 0.6, 0.6), s.at(bar, 3 + k * 0.25), -0.3 + k * 0.2)


def perc_boss(s, bar, rng):
    s.add(taiko(1.0), s.at(bar, 0), 0.0)
    s.add(taiko(0.6), s.at(bar, 1.5), -0.2)
    s.add(taiko(0.8), s.at(bar, 2), 0.2)
    if bar % 2 == 1:
        s.add(taiko(0.7), s.at(bar, 3.5), 0.0)
    for i in range(8):
        s.add(shaker(0.25, 0.06), s.at(bar, i * 0.5 + 0.25), 0.45)


def music(only=None):
    jobs = {
        'menu': lambda: track_generic('menu', 70, 16, 50, 'dorian', [(0, 'm9'), (5, 'M7'), (2, 'M'), (6, 'M')],
                                       {'pad': 0.9, 'drone': 0.3, 'arp': 0.45, 'arp_step': 1.0, 'arp_skip': 0.25,
                                        'lead': 0.7, 'lead_from': 4, 'lead_until': 2, 'rhythm': [1.0, 2.0, 1.5, 0.5, 3.0]},
                                       11, (3.2, 0.36)),
        'exploracao': lambda: track_generic('exploracao', 86, 16, 57, 'aeolian', [(0, 'm'), (5, 'M'), (2, 'M'), (6, 'M')],
                                             {'pad': 0.6, 'bass': 0.6, 'arp': 0.5, 'arp_step': 0.5, 'arp_skip': 0.2,
                                              'lead': 0.6, 'lead_from': 4, 'perc': perc_explore}, 23),
        'vila': lambda: track_generic('vila', 96, 16, 55, 'major', [(0, 'add9'), (3, 'M'), (5, 'm'), (4, 'M')],
                                       {'pad': 0.5, 'bass': 0.55, 'arp': 0.45, 'arp_inst': 'marimba', 'arp_step': 0.5,
                                        'lead': 0.5, 'lead_fn': marimba, 'lead_from': 2, 'perc': perc_vila,
                                        'rhythm': [0.5, 0.5, 1.0, 1.0, 1.5]}, 37, (2.0, 0.24)),
        'perigo': lambda: track_generic('perigo', 68, 12, 50, 'phrygian', [(0, 'm'), (1, 'M'), (0, 'm'), (6, 'M')],
                                         {'pad': 0.45, 'pad_bright': 900, 'drone': 0.55, 'bass': 0.35, 'bass_beats': [0],
                                          'perc': perc_danger, 'lead': 0.4, 'lead_fn': bowed, 'lead_from': 6,
                                          'rhythm': [2.0, 1.0, 3.0]}, 41, (3.0, 0.34)),
        'combate': lambda: track_generic('combate', 132, 16, 52, 'harmonic', [(0, 'm'), (5, 'M'), (6, 'M'), (4, 'M')],
                                          {'pad': 0.45, 'bass': 0.8, 'bass_beats': [0, 0.5, 1.5, 2, 2.5, 3.5], 'arp': 0.42,
                                           'arp_step': 0.25, 'arp_skip': 0.1, 'lead': 0.55, 'lead_fn': brass, 'lead_from': 4,
                                           'perc': perc_combat, 'rhythm': [0.5, 0.5, 1.0, 0.25, 0.75]}, 53, (1.6, 0.2)),
        'chefe': lambda: track_generic('chefe', 118, 16, 48, 'phrygian', [(0, 'm'), (1, 'M'), (0, 'm'), (6, 'M'),
                                                                          (5, 'M'), (1, 'M'), (4, 'dim'), (0, 'm')],
                                        {'pad': 0.4, 'pad_bright': 1200, 'drone': 0.7, 'bass': 0.8,
                                         'bass_beats': [0, 0.75, 1.5, 2, 2.75, 3.5], 'lead': 0.6, 'lead_fn': choir,
                                         'lead_from': 4, 'perc': perc_boss, 'rhythm': [1.0, 1.0, 2.0, 0.5, 1.5]},
                                        67, (2.4, 0.3)),
        'vitoria': music_victory,
        'derrota': music_defeat,
    }
    for k, fn in jobs.items():
        if only and k not in only:
            continue
        print('música', k, fn())


def music_victory():
    s = Song(110, 4, tail=3.0)
    notes = [60, 64, 67, 72, 76, 79]
    for i, m in enumerate(notes):
        s.add(kalimba(midi(m + 12), 1.8, 0.8), i * 0.09, -0.6 + i * 0.25)
    s.add(brass(midi(72), 1.2, 0.6), 0.55, -0.1)
    s.add(brass(midi(76), 1.2, 0.5), 0.55, 0.1)
    s.add(brass(midi(79), 2.6, 0.6), 1.3, 0.0)
    s.add(pad([midi(60), midi(64), midi(67), midi(72)], 4.5, 1.0, attack=0.3, release=2.0), 0.4)
    s.add(taiko(0.6), 1.3)
    return save('music', 'vitoria', s.render(False, (2.4, 0.3)))


def music_defeat():
    s = Song(60, 3, tail=4.0)
    for i, m in enumerate([62, 60, 58, 57]):
        s.add(bowed(midi(m), 2.2, 0.7, attack=0.4, release=1.2, bright=1400), i * 1.6, 0.0)
    s.add(pad([midi(50), midi(53), midi(57)], 8.0, 0.8, attack=2.0, release=3.0, bright=900), 0.0)
    return save('music', 'derrota', s.render(False, (3.4, 0.4)))


# =============================================================== ambiências
def wind(n, base=300.0, depth=250.0, rate=0.07, seed=0, color='brown'):
    r = np.random.default_rng(seed)
    x = noise(n, color, r)
    t = np.arange(n) / SR
    lfo = base + depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t + r.uniform(0, 6)))
    y = np.zeros(n)
    blk = 2048
    zi = np.zeros((1, 2))
    for b in range(0, n, blk):
        sos = _sos('low', float(lfo[b]), 2)
        seg, zi = signal.sosfilt(sos, x[b:b + blk], zi=zi)
        y[b:b + blk] = seg
    gust = 0.6 + 0.4 * np.sin(2 * np.pi * rate * 0.7 * t + 1.3) ** 2
    return y * gust


def rustle(n, density=0.6, seed=0):
    r = np.random.default_rng(seed)
    y = np.zeros(n)
    for _ in range(int(density * n / SR * 3)):
        d = min(r.uniform(0.15, 0.6), n / SR * 0.8)
        k = n_of(d)
        g = hp(noise(k, 'white', r), r.uniform(1500, 3500)) * env_adsr(k, d * 0.3, 0.1, 0.6, d * 0.5)
        g *= (r.random(k) < 0.25)  # crepitar de folhas
        place(y, lp(g, 9000) * r.uniform(0.2, 0.6), r.uniform(0, max(0.001, n / SR - d)))
    return y


def bird_call(r, kind=0):
    if kind == 0:   # pio curto ascendente
        d = r.uniform(0.12, 0.25)
        t = tt(d)
        f = r.uniform(2500, 3800) * (1 + 0.5 * t / d)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2
    else:           # trinado
        d = r.uniform(0.4, 0.8)
        t = tt(d)
        f = r.uniform(3000, 4200) + 600 * np.sin(2 * np.pi * r.uniform(18, 28) * t)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d)
    return x * 0.3


def crickets(n, rate=4.6, carrier=4600, seed=0, level=0.05):
    r = np.random.default_rng(seed)
    t = np.arange(n) / SR
    chirp_gate = (np.sin(2 * np.pi * rate * t) > 0.3).astype(float)
    pulse = (np.sin(2 * np.pi * 40 * t) > 0).astype(float)
    x = np.sin(2 * np.pi * carrier * t) * chirp_gate * pulse
    slow = 0.5 + 0.5 * np.sin(2 * np.pi * r.uniform(0.03, 0.06) * t + r.uniform(0, 6))
    return lp(x, 7000) * slow * level


def bees(n, seed=0):
    r = np.random.default_rng(seed)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for k in range(3):
        f = r.uniform(190, 260) * (1 + 0.02 * np.sin(2 * np.pi * r.uniform(0.2, 0.5) * t))
        s = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR)
        y += lp(s, 1500) * (0.5 + 0.5 * np.sin(2 * np.pi * r.uniform(0.02, 0.08) * t + k)) ** 2
    return y * 0.05


def drips(n, count=14, seed=0):
    r = np.random.default_rng(seed)
    y = np.zeros(n)
    for _ in range(count):
        d = 0.12
        t = tt(d)
        f0 = r.uniform(900, 1600)
        f = f0 * (1 + 1.2 * np.exp(-t / 0.01))
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.03)
        place(y, x * r.uniform(0.1, 0.25), r.uniform(0, n / SR - d))
    return y


def loopify(st, xfade=2.0):
    """Torna um trecho estéreo um loop sem emenda (crossfade do fim sobre o começo)."""
    k = n_of(xfade)
    body = st[:-k].copy()
    w = np.linspace(0, 1, k)[:, None]
    body[:k] = body[:k] * w + st[-k:] * (1 - w)
    return body


def ambience(only=None):
    D = 32.0
    n = n_of(D + 2.0)

    def bosque(seed=0, birds=10, level=1.0):
        r = np.random.default_rng(seed)
        L = wind(n, 260, 300, 0.06, seed + 1) * 0.5 + rustle(n, 0.7, seed + 2) * 0.35
        R = wind(n, 260, 300, 0.05, seed + 3) * 0.5 + rustle(n, 0.7, seed + 4) * 0.35
        st = np.stack([L, R], axis=1)
        cr = crickets(n, 4.6, 4700, seed + 5, 0.035)
        st += pan(cr, -0.6)
        st += pan(crickets(n, 3.7, 5200, seed + 6, 0.025), 0.7)
        bt = np.zeros(n)
        for _ in range(birds):
            place(bt, bird_call(r, r.integers(2)), r.uniform(0, D))
        st += stereo_reverb(bt, 2.6, 0.55, 5000)[:n] * 0.5
        return st * level

    jobs = {}
    jobs['bosque'] = lambda: bosque(0)
    jobs['vila'] = lambda: (bosque(10, 6, 0.8) + pan(bees(n, 3), 0.3) +
                            stereo_reverb(sum_knocks(n, 11), 1.4, 0.4)[:n] * 0.5)
    jobs['sombra'] = lambda: (np.stack([wind(n, 120, 120, 0.04, 21), wind(n, 120, 120, 0.05, 22)], axis=1) * 0.7 +
                              stereo_reverb(drips(n, 16, 23), 3.0, 0.6)[:n] * 0.6 +
                              pan(crickets(n, 2.1, 3100, 24, 0.03), 0.2) +
                              pan(bowed(55, D + 2.0, 0.08, attack=4, release=4, bright=300, vib=0.3)[:n], 0.0))
    jobs['clareira'] = lambda: (np.stack([wind(n, 500, 700, 0.09, 31, 'pink'), wind(n, 500, 700, 0.08, 32, 'pink')], axis=1) * 0.35 +
                                bosque(33, 5, 0.5))
    jobs['batalha'] = lambda: bosque(41, 3, 0.6)
    for k, fn in jobs.items():
        if only and k not in only:
            continue
        st = fn()[:n]
        st = loopify(st, 2.0)
        print('ambiência', k, save('ambience', k, norm(st, 0.6), 0.35))


def sum_knocks(n, seed):
    r = np.random.default_rng(seed)
    y = np.zeros(n)
    for _ in range(18):
        place(y, woodblock(r.uniform(500, 900), r.uniform(0.05, 0.15)), r.uniform(0, n / SR - 0.2))
    for _ in range(4):  # sininhos de vento (orvalho seco pendurado)
        at = r.uniform(0, n / SR - 3)
        for j in range(r.integers(3, 6)):
            place(y, kalimba(midi(r.choice([79, 81, 84, 86, 88])), 1.5, 0.12), at + j * r.uniform(0.08, 0.3))
    return y


# =============================================================== efeitos
def whoosh(d=0.35, f0=600, f1=2500, level=0.8, color='pink'):
    n = n_of(d)
    x = sweep_filter(noise(n, color), f0, f1, 'band', 0.8)
    return x * np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5 * level


def thud(f0=120, f1=45, d=0.35, level=1.0):
    return drum(f0, f1, d, level, 0.25)


def crack(d=0.18, lo=1800, ring=None, level=0.8):
    n = n_of(d)
    x = hp(noise(n), lo) * env_exp(n, d * 0.18)
    if ring:
        t = tt(d)
        x += np.sin(2 * np.pi * ring * t) * np.exp(-t / (d * 0.3)) * 0.4
    return x * level


def chime(freqs, d=1.2, level=0.6, spread=0.04):
    out = np.zeros(n_of(d + spread * len(freqs)))
    for i, f in enumerate(freqs):
        t = tt(d)
        x = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.2)) * np.exp(-t / (d * 0.35))
        place(out, x * level / len(freqs) * 2, i * spread)
    return out


def shimmer(d=1.0, count=24, lo=1800, hi=6000, seed=0, level=0.6):
    r = np.random.default_rng(seed)
    out = np.zeros(n_of(d + 0.6))
    for _ in range(count):
        f = r.uniform(lo, hi)
        t = tt(0.5)
        x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.12)
        place(out, x * r.uniform(0.3, 1.0), r.uniform(0, d))
    return out * level / np.sqrt(count) * 2


def buzz(f=180, d=0.6, level=0.5, am=0.0):
    t = tt(d)
    x = signal.sawtooth(2 * np.pi * f * t * (1 + 0.03 * np.sin(2 * np.pi * 6 * t)))
    if am:
        x *= 0.6 + 0.4 * np.sin(2 * np.pi * am * t)
    return lp(x, 2400) * env_adsr(len(t), 0.03, 0.05, 0.9, 0.12) * level


def wing_flaps(count=4, rate=0.1, level=0.7):
    out = np.zeros(n_of(count * rate + 0.4))
    for i in range(count):
        place(out, whoosh(0.16, 250, 900, 1.0, 'brown') * (1 - i * 0.12), i * rate)
    return out * level


def squelch(d=0.5, seed=0, level=0.6):
    r = np.random.default_rng(seed)
    out = lp(noise(n_of(d), 'brown', r), 900) * env_exp(n_of(d), d * 0.4) * 0.6
    for _ in range(10):
        t = tt(0.06)
        f = r.uniform(250, 700) * (1 + 2 * t / 0.06)
        place(out, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.02) * 0.4, r.uniform(0, d * 0.8))
    return out * level


def leaf_step(seed):
    r = np.random.default_rng(seed)
    n = n_of(0.16)
    x = bp(noise(n, 'white', r), 1200, 6000) * env_exp(n, 0.035) * (r.random(n) < 0.5)
    return mix(lp(x, 7000) * 0.5, thud(180, 90, 0.08, 0.15))


def blip(f0, f1, d=0.07, level=0.5, shape='sine'):
    t = tt(d)
    f = f0 * (f1 / f0) ** (t / d)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) if shape == 'sine' else signal.square(ph) * 0.3
    return fade(x * env_exp(len(t), d * 0.5), 0.001, 0.01) * level


def sfx(only=None):
    r = np.random.default_rng(99)
    S = {}
    # ---- interface
    S['ui_mover'] = lambda: marimba(1318, 0.18, 0.5)
    S['ui_confirmar'] = lambda: mix(marimba(988, 0.35, 0.6), np.concatenate([np.zeros(n_of(0.05)), marimba(1480, 0.35, 0.5)]))
    S['ui_cancelar'] = lambda: mix(marimba(880, 0.3, 0.5), np.concatenate([np.zeros(n_of(0.05)), marimba(660, 0.35, 0.5)]))
    S['ui_abrir'] = lambda: mix(whoosh(0.25, 800, 2600, 0.25), marimba(1175, 0.4, 0.35))
    S['ui_negar'] = lambda: mix(woodblock(400, 0.6), np.concatenate([np.zeros(n_of(0.08)), woodblock(330, 0.6)]))
    S['fala'] = lambda: blip(520, 610, 0.05, 0.25)
    S['item'] = lambda: chime([1568, 2093, 2637], 0.9, 0.5, 0.05)
    S['compra'] = lambda: mix(chime([1760, 2349], 0.7, 0.45, 0.06), woodblock(1500, 0.2))
    S['equipar'] = lambda: mix(crack(0.12, 2500, 1400, 0.4), thud(220, 120, 0.12, 0.4))
    S['salvar'] = lambda: chime([784, 988, 1175, 1568], 1.6, 0.55, 0.09)
    S['missao'] = lambda: mix(chime([659, 988, 1319], 1.8, 0.5, 0.12), reverb(kalimba(1319, 1.6, 0.4), 1.5, 0.4)[:n_of(2.0)])
    S['nivel'] = lambda: mix(chime([523, 659, 784, 1047, 1319], 1.8, 0.6, 0.07), shimmer(1.2, 30, 2000, 7000, 3, 0.4))
    S['descanso'] = lambda: reverb(mix(chime([392, 494, 587, 784], 2.4, 0.5, 0.25), whoosh(1.6, 200, 600, 0.15, 'brown')), 2.5, 0.4)
    S['bau'] = lambda: mix(crack(0.25, 600, 180, 0.5), thud(140, 70, 0.3, 0.5),
                           np.concatenate([np.zeros(n_of(0.25)), chime([1319, 1760, 2093], 1.0, 0.4, 0.05)]))
    # ---- exploração
    for i in range(1, 5):
        S['passo_%d' % i] = (lambda s=i: leaf_step(200 + s))
    S['alerta'] = lambda: mix(blip(900, 1800, 0.12, 0.5), np.concatenate([np.zeros(n_of(0.1)), blip(1200, 2200, 0.1, 0.4)]))
    S['emboscada'] = lambda: mix(crack(0.3, 900, None, 0.7), whoosh(0.3, 400, 1600, 0.6), thud(90, 40, 0.5, 0.8))
    S['corte'] = lambda: mix(whoosh(0.22, 2500, 7000, 0.6, 'white'), crack(0.25, 3000, 2600, 0.35), rustle(n_of(0.6), 4.0, 7) * 0.8)
    S['asas'] = lambda: wing_flaps(6, 0.09, 0.8)
    S['vento_asas'] = lambda: mix(whoosh(2.2, 120, 500, 0.9, 'brown'), wing_flaps(3, 0.6, 0.9))
    S['transicao_batalha'] = lambda: mix(whoosh(0.7, 300, 4000, 0.7), reverb(crack(0.2, 1500, 880, 0.6), 1.2, 0.5)[:n_of(1.0)], thud(80, 35, 0.7, 0.7))
    S['grito'] = lambda: grito_passaro()
    # ---- combate: base
    S['turno'] = lambda: marimba(1760, 0.25, 0.35)
    S['reacao_cue'] = lambda: mix(blip(2200, 2600, 0.06, 0.6), np.concatenate([np.zeros(n_of(0.07)), blip(2600, 3100, 0.06, 0.5)]))
    for i in range(1, 4):
        S['golpe_%d' % i] = (lambda s=i: mix(thud(150 + s * 15, 60, 0.25, 0.9), crack(0.12, 1500 + s * 300, None, 0.4), whoosh(0.12, 500, 1500, 0.3)))
        S['impacto_%d' % i] = (lambda s=i: mix(thud(110 + s * 10, 45, 0.4, 1.0), crack(0.2, 900, 300 + s * 40, 0.55)))
    S['critico'] = lambda: mix(thud(130, 40, 0.5, 1.0), crack(0.3, 1200, 1800, 0.7), chime([2637, 3136], 0.5, 0.3, 0.03))
    S['esquiva'] = lambda: whoosh(0.28, 900, 3500, 0.8)
    S['aparar_perfeito'] = lambda: mix(crack(0.15, 2500, 2400, 0.7), chime([2093, 3136, 4186], 0.9, 0.6, 0.02), thud(200, 120, 0.12, 0.4))
    S['guarda'] = lambda: mix(thud(160, 100, 0.25, 0.6), crack(0.2, 1800, 950, 0.35))
    S['dano_heroi'] = lambda: mix(thud(120, 50, 0.35, 0.9), crack(0.18, 1200, 420, 0.5), squelch(0.2, 4, 0.2))
    S['quebra_postura'] = lambda: mix(crack(0.6, 700, 210, 0.9), thud(70, 30, 0.8, 0.9), rustle(n_of(0.8), 6.0, 9) * 0.8)
    S['quebra_parte'] = lambda: mix(crack(0.45, 900, 330, 0.9), thud(100, 40, 0.5, 0.7), rustle(n_of(0.7), 5.0, 12) * 0.7)
    S['inimigo_cai'] = lambda: mix(thud(90, 35, 0.6, 0.8), rustle(n_of(0.6), 3.0, 13) * 0.6, whoosh(0.4, 600, 200, 0.3))
    S['heroi_cai'] = lambda: mix(thud(80, 35, 0.7, 0.8), reverb(blip(440, 220, 0.6, 0.3), 1.5, 0.4)[:n_of(1.2)])
    S['fuga'] = lambda: mix(wing_flaps(5, 0.07, 0.6), whoosh(0.6, 800, 300, 0.4))
    S['suprema'] = lambda: mix(whoosh(1.0, 200, 3000, 0.6), shimmer(1.2, 40, 1500, 7000, 5, 0.6), chime([523, 784, 1047, 1568], 1.8, 0.5, 0.1), thud(70, 30, 1.0, 0.6))
    S['padrao'] = lambda: mix(shimmer(0.6, 20, 2500, 6000, 8, 0.5), whoosh(0.4, 1000, 4000, 0.3))
    S['decolar'] = lambda: mix(wing_flaps(4, 0.08, 0.8), whoosh(0.5, 300, 1200, 0.4))
    S['pouso'] = lambda: mix(thud(130, 60, 0.25, 0.6), rustle(n_of(0.4), 6.0, 14) * 0.5)
    S['combo'] = lambda: mix(thud(140, 50, 0.4, 0.8), crack(0.25, 1500, 1200, 0.5), chime([1568, 2093], 0.6, 0.35, 0.05))
    S['contragolpe'] = lambda: mix(crack(0.15, 2200, 1900, 0.6), thud(170, 60, 0.3, 0.8))
    # ---- habilidades (nomes vindos dos dados)
    S['golpe_chifre'] = lambda: mix(thud(100, 40, 0.5, 1.0), crack(0.25, 1100, 260, 0.6), whoosh(0.2, 400, 1200, 0.4))
    S['investida'] = lambda: mix(whoosh(0.45, 300, 1500, 0.6), np.concatenate([np.zeros(n_of(0.3)), thud(90, 35, 0.6, 1.0)]))
    S['muralha'] = lambda: mix(thud(70, 40, 0.8, 0.8), crack(0.4, 500, 160, 0.5), chime([392, 587], 1.0, 0.3, 0.05))
    S['terremoto'] = lambda: mix(lp(noise(n_of(1.4), 'brown'), 160) * env_adsr(n_of(1.4), 0.05, 0.3, 0.7, 0.8) * 1.2, thud(60, 25, 1.2, 1.0), rustle(n_of(1.4), 8.0, 15))
    S['lamina'] = lambda: mix(whoosh(0.2, 3000, 8000, 0.6, 'white'), crack(0.3, 4000, 3500, 0.4))
    S['bote'] = lambda: mix(whoosh(0.15, 1200, 5000, 0.7, 'white'), crack(0.15, 2000, None, 0.6), thud(160, 80, 0.15, 0.5))
    S['foco'] = lambda: mix(reverb(blip(600, 1200, 0.6, 0.3), 1.2, 0.4)[:n_of(1.0)], shimmer(0.4, 10, 3000, 5000, 16, 0.3))
    S['luz'] = lambda: mix(shimmer(1.0, 36, 2000, 8000, 17, 0.7), chime([1047, 1568, 2093], 1.4, 0.45, 0.08))
    S['cura'] = lambda: reverb(mix(chime([784, 988, 1319, 1568], 1.6, 0.5, 0.12), shimmer(1.0, 20, 2500, 5000, 18, 0.35)), 1.8, 0.35)
    S['po'] = lambda: mix(whoosh(0.8, 2000, 6000, 0.35, 'white'), shimmer(0.8, 30, 4000, 9000, 19, 0.5))
    S['veu'] = lambda: reverb(mix(whoosh(1.0, 600, 1800, 0.4), shimmer(0.9, 16, 1500, 3500, 20, 0.4)), 2.0, 0.45)
    S['miragem'] = lambda: reverb(mix(*[np.concatenate([np.zeros(n_of(0.1 * i)), blip(800 + i * 150, 1600 + i * 200, 0.5, 0.2)]) for i in range(5)]), 2.0, 0.5)
    S['eclipse'] = lambda: reverb(mix(whoosh(1.5, 1500, 150, 0.6, 'brown'), choir(110, 1.5, 0.6, 'u'), thud(55, 30, 1.0, 0.6)), 2.5, 0.4)
    S['relampago'] = lambda: mix(crack(0.6, 2000, None, 0.9), hp(noise(n_of(0.6)), 4000) * env_exp(n_of(0.6), 0.03) * 0.8, thud(80, 30, 1.0, 0.8))
    S['fogo'] = lambda: mix(lp(noise(n_of(0.9), 'pink'), 2500) * env_adsr(n_of(0.9), 0.05, 0.2, 0.6, 0.4) * 0.6, crack(0.4, 3000, None, 0.3), rustle(n_of(0.9), 6.0, 21) * 0.4)
    S['vendaval'] = lambda: mix(whoosh(1.2, 300, 1800, 0.9), whoosh(1.0, 600, 3000, 0.5, 'white'))
    S['rajada'] = lambda: whoosh(0.5, 500, 3200, 0.9)
    S['nuvem'] = lambda: mix(lp(noise(n_of(1.0), 'pink'), 1200) * env_adsr(n_of(1.0), 0.2, 0.2, 0.7, 0.5) * 0.6, squelch(0.8, 22, 0.25))
    S['acido'] = lambda: mix(squelch(0.7, 23, 0.7), hp(noise(n_of(0.7)), 3000) * env_exp(n_of(0.7), 0.25) * 0.25)
    S['zumbido'] = lambda: buzz(170, 0.9, 0.6, 18)
    S['pinca'] = lambda: mix(crack(0.12, 2500, 1700, 0.7), np.concatenate([np.zeros(n_of(0.07)), crack(0.12, 2500, 1500, 0.6)]))
    S['estalo'] = lambda: crack(0.2, 2500, 2000, 0.8)
    S['garra'] = lambda: mix(whoosh(0.2, 1500, 4500, 0.6, 'white'), crack(0.2, 1800, 700, 0.6), thud(120, 50, 0.3, 0.6))
    S['bicada'] = lambda: mix(thud(220, 70, 0.3, 1.0), crack(0.2, 1500, 600, 0.8), whoosh(0.15, 800, 2500, 0.4))
    S['mergulho'] = lambda: mix(whoosh(1.0, 400, 2600, 0.9), np.concatenate([np.zeros(n_of(0.8)), thud(70, 30, 0.8, 1.0)]))
    S['devorar'] = lambda: mix(thud(90, 40, 0.5, 0.9), squelch(0.6, 24, 0.5), crack(0.3, 800, 250, 0.5))
    S['impacto'] = S['impacto_1']
    S['golpe'] = S['golpe_1']
    for k, fn in S.items():
        if only and k not in only:
            continue
        x = fade(norm(fn(), 0.85), 0.001, 0.03)
        save('sfx', k, x, 0.5)
    print('efeitos:', len(S))


def grito_passaro():
    """Grito do Devorador: chamado rouco com formantes e reverberação de clareira."""
    d = 1.4
    t = tt(d)
    f = 900 + 700 * np.sin(np.pi * t / d) ** 0.5 - 300 * t
    src = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) + 0.3 * noise(len(t))
    y = bp(src, 1200, 3800) * 0.8 + bp(src, 600, 1100) * 0.4
    y *= env_adsr(len(t), 0.04, 0.2, 0.8, 0.5) * (0.8 + 0.2 * np.sin(2 * np.pi * 32 * t))
    return reverb(y, 2.4, 0.45)


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    only = None
    for a in sys.argv[1:]:
        if a.startswith('--only='):
            only = set(a[7:].split(','))
    what = args[0] if args else 'tudo'
    if what in ('tudo', 'sfx'):
        sfx(only)
    if what in ('tudo', 'amb'):
        ambience(only)
    if what in ('tudo', 'musica'):
        music(only)

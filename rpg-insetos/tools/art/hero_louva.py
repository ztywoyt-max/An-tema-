"""Quina, louva-a-deus celadon. Vista de costas: tórax alto, patas raptoriais em guarda."""
from __future__ import annotations

import math

import numpy as np

from anatomy import antenna_beads, filament_antenna, leg, segment_bands
from painter import (SS, Layer, Rig, bbox, compound_eye, dome, dots, ellipse, grain, hairs, line, mirror, mix,
                     outline, paint_volume, repaint, rgb, spline, strokes, tapered_path, smoothstep)

JADE = {'dark': rgb('#3e5a3c'), 'mid': rgb('#b5c99a'), 'light': rgb('#f6f2da'), 'rim': rgb('#fff5d8'),
        'bounce': rgb('#c8a060')}
LEGPAL = {'dark': rgb('#3c5638'), 'mid': rgb('#a9c08e'), 'light': rgb('#f2eed4')}
ROSE = rgb('#e8909c')
WINGPAL = {'dark': rgb('#4e6a48'), 'mid': rgb('#c2d6a6'), 'light': rgb('#fbf6e2')}
OUT = rgb('#122a1c')
EYE = rgb('#a8d48a')


def turn(pts, cx=400.0, left=1.03, right=0.9):
    p = np.asarray(pts, float).copy()
    dx = p[:, 0] - cx
    p[:, 0] = cx + np.where(dx < 0, dx * left, dx * right)
    return p


def tp(p):
    return tuple(turn([p])[0])


def _raptor(rig, side, rng, evo=False, variant=False):
    """Pata raptorial: coxa+fêmur espinhoso (upper) e tíbia-lâmina dobrada (lower)."""
    s = -1 if side == 'l' else 1
    coxa = tp((400 + s * 14, 352))
    knee = tp((400 + s * 104, 262))
    tip = tp((400 + s * 120, 372))
    fem = turn(tapered_path([(400 + s * 14, 352), (400 + s * 52, 310), (400 + s * 84, 276), (400 + s * 104, 262)],
                            [26, 30, 24, 16]))
    up = Layer(f'raptor_{side}_upper', bbox(fem), pad=16, parent='thorax', pivot=coxa, z=34 if side == 'l' else 35)
    m = up.mask(fem)
    paint_volume(up, m, LEGPAL, k=1.0, gloss=0.5, ao=0.45, spec=rgb('#ffffff'), shininess=14)
    # faixa rosada interna e espinhos femorais
    inner = turn(tapered_path([(400 + s * 22, 350), (400 + s * 60, 312), (400 + s * 98, 270)], [8, 10, 6]))
    up.over(ROSE, up.mask(inner) * 0.65)
    for i in range(6):
        t = 0.2 + 0.13 * i
        b = np.array(coxa) + (np.array(knee) - np.array(coxa)) * t
        nrm = np.array([0.55 * s, 0.85])
        sp = tapered_path([b, b + nrm * 9, b + nrm * 14 + np.array([s * 3, 0])], [5, 3, 0.6])
        paint_volume(up, up.mask(sp), {'dark': rgb('#3a2a20'), 'mid': rgb('#8a6048'), 'light': rgb('#e0b090')}, k=1.0)
    repaint(up, m, rng, brushes=(4, 2.4, 1.4))
    outline(up, OUT, 2.0)
    grain(up, rng, 0.04)
    if not variant:
        rig.add(up)

    blade_w = [18, 14, 9, 2] if not evo else [22, 18, 12, 2]
    tib = turn(tapered_path([(400 + s * 104, 262), (400 + s * 116, 300), (400 + s * 122, 340), (400 + s * 118, 380)],
                            blade_w))
    lo = Layer(f'raptor_{side}_lower', bbox(tib), pad=22, parent=f'raptor_{side}_upper', pivot=knee,
               z=36 if side == 'l' else 37, sheen=0.6)
    ml = lo.mask(tib)
    paint_volume(lo, ml, LEGPAL, k=1.0, gloss=0.6, ao=0.45, spec=rgb('#ffffff'), shininess=16)
    n_teeth = 7 if not evo else 11
    for i in range(n_teeth):
        t = 0.15 + 0.8 * i / n_teeth
        b = np.array(knee) + (np.array(tip) - np.array(knee)) * t
        out = np.array([-s * 1.0, 0.15])
        ln = (7 if not evo else 12) * (1 - 0.3 * t)
        tooth = tapered_path([b - out * 3, b + out * ln * 0.5, b + out * ln + np.array([0, 3])], [5, 3, 0.5])
        paint_volume(lo, lo.mask(tooth), {'dark': rgb('#3a2a20'), 'mid': rgb('#b08060'), 'light': rgb('#f0d0b0')}, k=1.0)
    # garra apical
    claw = tapered_path([tip, (tip[0] - s * 6, tip[1] + 8), (tip[0] - s * 14, tip[1] + 10)], [6, 4, 0.6])
    paint_volume(lo, lo.mask(claw), LEGPAL, k=1.0, gloss=0.6)
    repaint(lo, ml, rng, brushes=(3.5, 2, 1.3))
    outline(lo, OUT, 2.0)
    grain(lo, rng, 0.04)
    return up, lo


def _tegmen(side, rng, evo=False):
    s = -1 if side == 'l' else 1
    pts = [(400 + s * 2, 560), (400 + s * 30, 572), (400 + s * 66, 630), (400 + s * 82, 720), (400 + s * 74, 820),
           (400 + s * 44, 890), (400 + s * 12, 912), (400 + s * 2, 900)]
    if evo:  # lobos ornamentais
        pts = [(400 + s * 2, 560), (400 + s * 34, 572), (400 + s * 82, 626), (400 + s * 104, 700), (400 + s * 88, 760),
               (400 + s * 98, 820), (400 + s * 60, 896), (400 + s * 14, 920), (400 + s * 2, 906)]
    poly = turn(spline(pts))
    if side == 'r':
        poly = poly[::-1]
    L = Layer(f'tegmen_{side}', bbox(poly), pad=14, parent='thorax', pivot=tp((400 + s * 8, 566)),
              z=22 if side == 'l' else 23, sheen=0.4, iridescence=0.2)
    m = L.mask(poly)
    paint_volume(L, m, WINGPAL, k=0.6, gloss=0.35, ao=0.4, irid=0.2)
    # nervura principal e secundárias (folha)
    mid_rib = turn([(400 + s * 10, 570), (400 + s * 40, 680), (400 + s * 42, 800), (400 + s * 20, 900)])
    line(L, mid_rib, 2.6, WINGPAL['dark'], 0.7, clip_mask=m, height=1.0)
    rib = spline(mid_rib, closed=False, steps=8)
    for i in range(3, len(rib) - 3, 3):
        p = rib[i]
        q = p + np.array([s * 30, 26])
        line(L, [p, (p + q) / 2 + np.array([0, -4]), q], 1.4, WINGPAL['dark'], 0.45, clip_mask=m, height=0.5)
    # margem rosada
    edge_line = turn(spline(pts, closed=False, steps=8)[2:-2])
    line(L, edge_line, 3.0, ROSE, 0.5, clip_mask=m)
    # estigma claro
    st = turn(ellipse(400 + s * 52, 650, 6, 4, 0.3, 16))
    L.over(rgb('#ffffff'), L.mask(st) * 0.85)
    repaint(L, m, rng, brushes=(5, 3, 1.6), length=2.2, alpha=0.7)
    grain(L, rng, 0.04)
    outline(L, OUT, 2.0)
    return L


def build_costas(outdir, seed=31):
    rig = Rig('louva_costas', (800, 1000), (400, 962), ppu=600.0, seed=seed)
    rng = rig.rng

    # tórax (protórax longo) — osso raiz
    pro = turn(tapered_path([(400, 572), (400, 500), (400, 420), (401, 360), (402, 318)], [54, 30, 24, 34, 30]))
    T = Layer('thorax', bbox(pro), pad=14, parent=None, pivot=tp((400, 560)), z=30, sheen=0.5)
    m = T.mask(pro)
    paint_volume(T, m, JADE, k=1.0, gloss=0.5, ao=0.45, spec=rgb('#ffffff'), shininess=12)
    line(T, turn([(400, 560), (400, 450), (401, 320)]), 1.6, JADE['dark'], 0.5, clip_mask=m, height=-0.8)
    repaint(T, m, rng, brushes=(4.5, 2.6, 1.5))
    outline(T, OUT, 2.2)
    grain(T, rng, 0.04)
    rig.add(T)

    # abdômen (aparece por baixo das tégminas)
    ab = turn(spline([(400, 566), (446, 600), (468, 700), (458, 810), (426, 900), (400, 920), (374, 900), (342, 810),
                      (332, 700), (354, 600)]))
    A = Layer('abdomen', bbox(ab), pad=12, parent='thorax', pivot=tp((400, 580)), z=18)
    ma = A.mask(ab)
    paint_volume(A, ma, JADE, k=0.8, gloss=0.3, ao=0.5)
    segment_bands(A, ma, [640, 690, 740, 790, 840, 880], 400, 70, JADE['dark'], 0.5, curve=10, thickness=2.2)
    repaint(A, ma, rng, brushes=(4, 2.4))
    outline(A, OUT, 2.0)
    rig.add(A)

    # cabeça triangular com olhos compostos
    hd = turn(spline([(402, 300), (446, 276), (468, 246), (454, 226), (402, 236), (350, 226), (336, 246), (358, 276)]))
    H = Layer('head', bbox(hd), pad=16, parent='thorax', pivot=tp((402, 302)), z=40, sheen=0.5)
    mh = H.mask(hd)
    paint_volume(H, mh, JADE, k=0.9, gloss=0.5, ao=0.45, spec=rgb('#ffffff'))
    for ex, ey, rx in ((350, 240, 20), (452, 240, 18)):
        c = tp((ex, ey))
        compound_eye(H, c[0], c[1], rx, rx * 1.15, rng, EYE, facet=2.4, pupil=True)
    # ocelos
    for ox in (392, 402, 412):
        c = tp((ox, 252))
        dots(H, mh, rng, 0, positions=[c], radius=(1.6, 2.0), color=rgb('#fff6d0'), alpha=(0.9, 1.0), height=0.6)
    repaint(H, mh, rng, brushes=(3, 1.8))
    outline(H, OUT, 2.0)
    rig.add(H)

    filament_antenna(rig, 'antenna_l', turn([(392, 238), (360, 170), (320, 110), (296, 80)]), 3.2, 1.2, JADE, 39, 'head')
    filament_antenna(rig, 'antenna_r', turn([(412, 238), (440, 172), (476, 116), (500, 86)]), 3.2, 1.2, JADE, 39, 'head')

    # patas médias e posteriores (longas e finas)
    legs = {
        'm': ((396, 572), (296, 604), (268, 780), (262, 830), (8, 6, 4.5)),
        'h': ((398, 610), (306, 700), (300, 900), (302, 950), (9, 6.5, 4.5)),
    }
    for key, (c, k, a, f) in [(kk, v[:4]) for kk, v in legs.items()]:
        r = legs[key][4]
        for side in ('l', 'r'):
            pts = [c, k, a, f]
            if side == 'r':
                pts = [(800 - p[0], p[1]) for p in pts]
            pts = [tp(p) for p in pts]
            leg(rig, f'leg_{key}_{side}', *pts, r=r, pal=LEGPAL, z=10 if key == 'm' else 12, parent='thorax',
                spines=2, outline_color=OUT, tarsi=5)

    # tégminas (asas anteriores dobradas sobre o abdômen)
    for side in ('l', 'r'):
        rig.add(_tegmen(side, rng))
        rig.add_variant('evo', _tegmen(side, rng, evo=True))

    # patas raptoriais
    for side in ('l', 'r'):
        up, lo = _raptor(rig, side, rng)
        rig.add(lo)
        _, lo_evo = _raptor(rig, side, rng, evo=True, variant=True)
        rig.add_variant('evo', lo_evo)
    return rig.export(outdir)

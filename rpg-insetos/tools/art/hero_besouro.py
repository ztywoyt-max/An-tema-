"""Tarumã, besouro-rinoceronte esmeralda.

Vista "costas": câmera atrás e um pouco acima (combate frontal e exploração se afastando).
Vista "frente": 3/4 de frente (exploração vindo na direção da câmera, retratos).
"""
from __future__ import annotations

import math

import numpy as np

from anatomy import antenna_beads, leg, membrane_wing, segment_bands
from painter import (SS, Layer, Rig, bbox, compound_eye, dots, ellipse, grain, hairs, line, mirror, mix,
                     outline, paint_volume, repaint, rgb, spline, strokes, tapered_path)

EMERALD = {'dark': rgb('#041a10'), 'mid': rgb('#1f6e3a'), 'light': rgb('#a6e070'), 'rim': rgb('#d8f0a0'),
           'bounce': rgb('#7a5a2a')}
HORN = {'dark': rgb('#0d0806'), 'mid': rgb('#3a1f13'), 'light': rgb('#9a5a36'), 'rim': rgb('#f0c890')}
LEG = {'dark': rgb('#0b0806'), 'mid': rgb('#2c2118'), 'light': rgb('#82643f'), 'bounce': rgb('#6a4a28')}
BELLY = {'dark': rgb('#2a160c'), 'mid': rgb('#6a3e22'), 'light': rgb('#c08a58')}
WING = {'dark': rgb('#3a2412'), 'mid': rgb('#b98a52'), 'light': rgb('#f0d8a0')}
OUT = rgb('#06110b')
HAIR = rgb('#d39445')
SPEC = rgb('#fffbe6')


def turn(pts, cx=450.0, left=1.04, right=0.9):
    """Sugestão de 3/4: comprime o lado direito (o personagem gira levemente para a direita)."""
    p = np.asarray(pts, float).copy()
    dx = p[:, 0] - cx
    p[:, 0] = cx + np.where(dx < 0, dx * left, dx * right)
    return p


def T(*pts):
    return [tuple(turn([p])[0]) for p in pts]


def _chitin_part(rig, name, pts, pal, parent, pivot, z, rng, k=0.55, env=0.8, irid=0.8, brush=(7, 4, 2.2),
                 details=None, spec=SPEC, shininess=30, pad=14, outline_w=2.6, union=None, variant=None, **meta):
    L = Layer(name, bbox(pts), pad=pad, parent=parent, pivot=pivot, z=z, **meta)
    m = L.mask(pts)
    hov = None
    if union is not None:
        from painter import dome
        hov = dome(L.mask(union), k)
    h = paint_volume(L, m, pal, k=k, gloss=0.85, irid=irid, ao=0.5, rim=0.22, env=env, spec=spec,
                     shininess=shininess, bounce=0.35, h_override=hov)
    if details:
        details(L, m, h)
    repaint(L, m, rng, brushes=brush, length=2.4, alpha=0.8)
    grain(L, rng, 0.045)
    outline(L, OUT, outline_w)
    if variant:
        rig.add_variant(variant, L)
    else:
        rig.add(L)
    return L, m, h


def build_costas(outdir, seed=11, evolved=False):
    rig = Rig('besouro_costas' + ('_evo' if evolved else ''), (900, 900), (450, 842), ppu=560.0, seed=seed)
    rng = rig.rng
    cx = 450

    # ---- pronoto (osso principal). Visto de trás e de cima, fica atrás dos élitros.
    pron = turn(spline([(450, 292), (520, 296), (574, 314), (606, 346), (612, 380), (596, 408), (450, 426),
                        (304, 408), (288, 380), (294, 346), (326, 314), (380, 296)]))

    def pron_details(L, m, h):
        dots(L, m, rng, 700, radius=(0.7, 1.3), color=EMERALD['dark'] * 0.6, alpha=(0.2, 0.45), height=-0.5)
        line(L, turn(spline([(300, 372), (330, 318), (450, 300), (570, 318), (600, 372)], closed=False)), 2.0,
             EMERALD['dark'] * 0.5, 0.5, clip_mask=m, height=1.4)

    _chitin_part(rig, 'thorax', pron, EMERALD, None, tuple(turn([(450, 420)])[0]), 30, rng, k=0.85, shininess=10,
                 details=pron_details, sheen=0.9, iridescence=0.75)

    # ---- chifre torácico (cresce e ganha dentes na evolução: variante 'evo')
    def make_horn(evo, variant=None):
        s = 1.28 if evo else 1.0
        base = turn([(452, 318)])[0]
        hp = [tuple(base), (base[0] + 3, base[1] - 70 * s), (base[0] + 14, base[1] - 140 * s),
              (base[0] + 34, base[1] - 192 * s), (base[0] + 62, base[1] - 222 * s)]
        horn_poly = tapered_path(hp, [76, 54, 36, 21, 3] if not evo else [84, 62, 42, 25, 3])

        def horn_details(L, m, h):
            hairs(L, horn_poly, rng, 46, (3, 7), 0.8, HAIR, (0.35, 0.7),
                  side=lambda p, n: p[1] < base[1] - 55 * s and n[0] > 0.25)
            if evo:
                for kk in range(3):
                    y = base[1] - (78 + 40 * kk) * s
                    tooth = tapered_path([(base[0] + 10 + kk * 6, y), (base[0] + 28 + kk * 6, y - 8),
                                          (base[0] + 40 + kk * 7, y - 22)], [13, 7, 1])
                    mt = L.mask(tooth)
                    paint_volume(L, mt, HORN, k=0.9, gloss=0.8, spec=SPEC)

        _chitin_part(rig, 'horn', horn_poly, HORN, 'thorax', tuple(base), 34, rng, k=0.9, env=0.7, irid=0.1,
                     brush=(5, 3, 1.8), details=horn_details, shininess=40, outline_w=2.4, sheen=0.9,
                     variant=variant, pad=40 if evo else 14)

    make_horn(evolved)
    if not evolved:
        make_horn(True, variant='evo')

    # ---- cabeça + chifre cefálico (aparecem por cima do pronoto, mais distantes)
    head = turn(ellipse(450, 296, 50, 22, 0, 40))
    _chitin_part(rig, 'head', head, HORN, 'thorax', tuple(turn([(450, 304)])[0]), 24, rng, k=0.8, env=0.4,
                 irid=0.05, brush=(4, 2.5), outline_w=2.0)
    ch = turn(tapered_path([(442, 286), (432, 252), (428, 226), (436, 206)], [26, 18, 10, 2]))
    _chitin_part(rig, 'horn_head', ch, HORN, 'head', tuple(turn([(442, 290)])[0]), 23, rng, k=0.9, env=0.6,
                 irid=0.05, brush=(4, 2.5), outline_w=2.0)

    # ---- antenas lameladas
    a_l, a_r = turn([(404, 300), (366, 282)]), turn([(496, 300), (532, 282)])
    antenna_beads(rig, 'antenna_l', a_l[0], a_l[1], 6, 3.0, 3.5, HORN, 22, 'head', club=3, club_scale=2.2,
                  curve=-6, lamellate=True)
    antenna_beads(rig, 'antenna_r', a_r[0], a_r[1], 6, 3.0, 3.5, HORN, 22, 'head', club=3, club_scale=2.2,
                  curve=6, lamellate=True)

    # ---- abdômen (visível quando os élitros abrem)
    ab = turn(spline([(450, 410), (546, 430), (596, 500), (600, 610), (566, 708), (500, 772), (450, 784),
                      (400, 772), (334, 708), (300, 610), (304, 500), (354, 430)]))
    A = Layer('abdomen', bbox(ab), pad=12, parent='thorax', pivot=tuple(turn([(450, 430)])[0]), z=8)
    ma = A.mask(ab)
    paint_volume(A, ma, BELLY, k=0.6, gloss=0.3, ao=0.5)
    segment_bands(A, ma, [470, 535, 600, 665, 725], 450, 160, BELLY['dark'] * 0.6, 0.6, curve=14, thickness=3)
    repaint(A, ma, rng, brushes=(6, 3.5, 2))
    hairs(A, ab, rng, 80, (4, 9), 0.8, HAIR, (0.3, 0.6))
    outline(A, OUT, 2.2)
    rig.add(A)

    # ---- asas posteriores (recolhidas; abrem nas habilidades de voo/Fúria)
    for side in ('l', 'r'):
        sg = -1 if side == 'l' else 1
        pts = turn(spline([(cx + sg * 30, 430), (cx + sg * 160, 340), (cx + sg * 330, 270), (cx + sg * 420, 290),
                           (cx + sg * 400, 370), (cx + sg * 300, 470), (cx + sg * 150, 510), (cx + sg * 50, 480)]))
        root = tuple(turn([(cx + sg * 36, 440)])[0])
        veins = [{'pts': turn([root, (cx + sg * 200, 340), (cx + sg * 400, 288)]), 'w': 2.4},
                 {'pts': turn([root, (cx + sg * 220, 400), (cx + sg * 380, 370)]), 'w': 1.6},
                 {'pts': turn([root, (cx + sg * 200, 450), (cx + sg * 300, 465)]), 'w': 1.4},
                 {'pts': turn([(cx + sg * 260, 325), (cx + sg * 290, 390), (cx + sg * 260, 460)]), 'w': 1.0}]
        w = membrane_wing(rig, f'wing_{side}', pts, root, veins, WING, 12 if side == 'l' else 13, 'thorax',
                          opacity=0.72, irid=0.6)
        w.meta['hidden'] = True

    # ---- patas: traseiras mais próximas (embaixo), dianteiras longe (em cima)
    legs = {
        'h': ((330, 716), (226, 760), (236, 828), (250, 858), (15, 11, 8), 4),
        'm': ((318, 586), (196, 604), (178, 676), (174, 706), (14, 10, 7), 3),
        'f': ((330, 430), (236, 430), (206, 492), (196, 520), (12, 9, 6), 3),
    }
    zbase = {'h': 4, 'm': 2, 'f': 0}
    for key, (coxa, knee, ankle, foot, r, sp) in legs.items():
        for side in ('l', 'r'):
            pts = [coxa, knee, ankle, foot]
            if side == 'r':
                pts = [(2 * cx - p[0], p[1]) for p in pts]
            pts = [tuple(p) for p in turn(pts)]
            leg(rig, f'leg_{key}_{side}', *pts, r=r, pal=LEG, z=zbase[key], parent='thorax', spines=sp,
                hair_color=HAIR, outline_color=OUT, tibia_flat=True)

    # ---- élitros: o grande domo visto de trás (volume calculado na união das duas metades)
    def half(sg):
        return [(cx + sg * 2, 404), (cx + sg * 50, 400), (cx + sg * 110, 406), (cx + sg * 158, 424),
                (cx + sg * 188, 468), (cx + sg * 198, 556), (cx + sg * 194, 650), (cx + sg * 178, 722),
                (cx + sg * 146, 776), (cx + sg * 100, 808), (cx + sg * 52, 824), (cx + sg * 18, 826),
                (cx + sg * 2, 818)]
    union = turn(spline(half(-1) + half(1)[::-1]))
    for side in ('l', 'r'):
        sg = -1 if side == 'l' else 1
        pts = turn(spline(half(sg)))
        pivot = tuple(turn([(cx + sg * 14, 414)])[0])

        def ely_details(L, m, h, sg=sg):
            for i in range(1, 8):
                f = i / 8.0
                stria = []
                for t in np.linspace(0.03, 0.95, 28):
                    y = 410 + t * 412
                    w = 196 * math.sin(math.pi * (0.2 + 0.8 * t)) ** 0.5
                    stria.append((cx + sg * (5 + f * w * (1.0 - 0.3 * t ** 3)), y))
                stria = turn(stria)
                line(L, stria, 1.3, EMERALD['dark'] * 0.8, 0.28, clip_mask=m, height=-1.1)
                dots(L, m, rng, 0, radius=(0.9, 1.5), color=EMERALD['dark'] * 0.55, alpha=(0.25, 0.5), height=-0.8,
                     positions=[(p[0] + rng.normal(0, 0.7), p[1] + rng.normal(0, 1.2))
                                for p in spline(stria, closed=False, steps=3)])
            line(L, turn([(cx + sg * 1, 406), (cx + sg * 1, 600), (cx + sg * 1, 828)]), 3.0, EMERALD['dark'] * 0.4,
                 0.85, clip_mask=m, height=-1.4)

        _chitin_part(rig, f'elytron_{side}', pts, EMERALD, 'thorax', pivot, 20 if side == 'l' else 21, rng,
                     k=0.9, env=0.8, irid=0.9, brush=(8, 4.5, 2.4), details=ely_details, shininess=16,
                     sheen=0.9, iridescence=0.85, union=union)

    return rig.export(outdir)

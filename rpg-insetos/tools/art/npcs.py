"""Moradores da Vila do Toco (vista frontal 3/4): formigas (operária e guarda), abelha mercadora,
joaninhas (adulta e filhote) e a anciã besouro. Mesma anatomia em partes dos heróis, com animação
de fala/caminhada (família "npc" em RigAnims)."""
from __future__ import annotations

import math

import numpy as np

from anatomy import antenna_beads, filament_antenna, leg, membrane_wing, segment_bands
from enemies import _part
from painter import (SS, Layer, Rig, bbox, compound_eye, dots, ellipse, grain, hairs, line, mix, outline,
                     paint_volume, repaint, rgb, spline, strokes, tapered_path)

W, H = 800, 820
CX = 400


def _legs(rig, pal, out, spread=1.0, lift=0, r=(7, 5, 4), z_front=36, spines=0, hair=None, tibia_flat=False,
          hind_extra=None, squash=1.0):
    legs = {
        'f': ((352, 600 - lift), (290, 640 - lift), (268, 716), (256, 772)),
        'm': ((350, 570 - lift), (250, 560 - lift), (214, 680), (198, 748)),
        'h': ((360, 540 - lift), (270, 500 - lift), (232, 620), (214, 700)),
    }
    zz = {'f': z_front, 'm': 8, 'h': 6}
    for key, pts0 in legs.items():
        c0 = pts0[0]
        pts0 = [(CX + (p[0] - CX) * spread, c0[1] + (p[1] - c0[1]) * squash) for p in pts0]
        for side in ('l', 'r'):
            pts = pts0 if side == 'l' else [(2 * CX - p[0], p[1]) for p in pts0]
            leg(rig, f'leg_{key}_{side}', *pts, r=r, pal=pal, z=zz[key], parent='thorax', spines=spines,
                outline_color=out, tarsi=3, hair_color=hair, tibia_flat=(tibia_flat and key == 'h'))


# --------------------------------------------------------------------------- formiga
def formiga(outdir, guarda=False, seed=71):
    RUST = {'dark': rgb('#2a0e06'), 'mid': rgb('#8a3a1a'), 'light': rgb('#e89060'), 'rim': rgb('#ffd0a0')}
    if guarda:
        RUST = {'dark': rgb('#220a04'), 'mid': rgb('#6e2a12'), 'light': rgb('#d8784a'), 'rim': rgb('#ffc890')}
    LEGP = {'dark': rgb('#200a04'), 'mid': rgb('#7a3416'), 'light': rgb('#d88a5a')}
    OUT = rgb('#140603')
    rig = Rig('formiga_guarda' if guarda else 'formiga', (W, H), (CX, 780), ppu=540.0, seed=seed)
    rng = rig.rng
    th = spline([(CX, 492), (432, 500), (448, 530), (440, 566), (CX, 580), (360, 566), (352, 530), (368, 500)])

    def th_det(L, m, h):
        for s in (-1, 1):  # espinhos do mesossomo (saúva)
            sp = tapered_path([(CX + s * 22, 506), (CX + s * 34, 478), (CX + s * 40, 458)], [14, 8, 2])
            paint_volume(L, L.mask(sp), RUST, k=1.0, gloss=0.6)
        dots(L, m, rng, 140, radius=(0.8, 1.4), color=RUST['dark'], alpha=(0.3, 0.5), height=-0.5)

    _part(rig, 'thorax', th, RUST, None, (CX, 560), 20, rng, details=th_det, oc=OUT, pad=30)
    node = ellipse(CX, 470, 30, 22, 0, 30)
    _part(rig, 'petiolo', node, RUST, 'thorax', (CX, 486), 14, rng, oc=OUT)
    gaster = spline([(CX, 300), (476, 318), (518, 370), (508, 430), (456, 466), (CX, 474), (344, 466), (292, 430),
                     (282, 370), (324, 318)])

    def ga_det(L, m, h):
        segment_bands(L, m, [360, 400, 440], CX, 110, RUST['dark'], 0.55, curve=-14, thickness=3.0)
        hairs(L, gaster, rng, 40, (3, 7), 0.7, rgb('#f0c090'), (0.25, 0.5))

    _part(rig, 'abdomen', gaster, RUST, 'thorax', (CX, 470), 10, rng, k=0.9, env=0.7, details=ga_det, oc=OUT)
    head = spline([(CX, 566), (462, 576), (500, 620), (492, 680), (452, 716), (CX, 726), (348, 716), (308, 680),
                   (300, 620), (338, 576)])

    def hd_det(L, m, h):
        for s in (-1, 1):
            compound_eye(L, CX + s * 74, 628, 13, 16, rng, rgb('#120604'), facet=2.0, pupil=False)
        line(L, [(CX, 584), (CX, 650)], 2.0, RUST['dark'], 0.5, clip_mask=m, height=-1)  # sutura frontal
        line(L, [(CX - 60, 596), (CX - 20, 586)], 1.6, RUST['dark'], 0.4, clip_mask=m)
        line(L, [(CX + 60, 596), (CX + 20, 586)], 1.6, RUST['dark'], 0.4, clip_mask=m)
        dots(L, m, rng, 220, radius=(0.8, 1.5), color=RUST['dark'], alpha=(0.25, 0.5), height=-0.5)
        for s in (-1, 1):  # mandíbulas serrilhadas
            md = tapered_path([(CX + s * 46, 706), (CX + s * 40, 738), (CX + s * 14, 752)], [26, 20, 4])
            mm = L.mask(md)
            paint_volume(L, mm, {'dark': rgb('#100402'), 'mid': rgb('#4a1a0a'), 'light': rgb('#c07040')}, k=1.0,
                         gloss=0.9, spec=rgb('#ffe8d0'), shininess=16)
            for k in range(3):
                dots(L, mm, rng, 0, positions=[(CX + s * (34 - k * 8), 742 + k * 3)], radius=(2, 2.5),
                     color=rgb('#e0b080'), alpha=(0.7, 0.8), height=0.8)

    _part(rig, 'head', head, RUST, 'thorax', (CX, 590), 34, rng, details=hd_det, oc=OUT, pad=40)
    for s, nm in ((-1, 'antenna_l'), (1, 'antenna_r')):
        pts = [(CX + s * 50, 600), (CX + s * 120, 520), (CX + s * 170, 560), (CX + s * 196, 640)]
        filament_antenna(rig, nm, pts, 9, 7, LEGP, 36, 'head', rng=rng, segments=11)
    _legs(rig, LEGP, OUT, spread=1.05, r=(7, 5, 4), hair=rgb('#f0c090'))
    if guarda:
        # elmo de cúpula de bolota e lança de espinho (cultura militar das saúvas)
        helm = spline([(CX - 106, 628), (CX - 96, 588), (CX - 56, 562), (CX, 554), (CX + 56, 562), (CX + 96, 588),
                       (CX + 106, 628), (CX, 612)])
        HL = Layer('elmo', bbox(helm), pad=16, parent='head', pivot=(CX, 590), z=38, sheen=0.4)
        mh = HL.mask(helm)
        CAPP = {'dark': rgb('#3a2a1a'), 'mid': rgb('#7a6040'), 'light': rgb('#d8b888')}
        paint_volume(HL, mh, CAPP, k=0.8, ao=0.45)
        for row in range(3):
            for k in range(-6, 7):
                sc = HL.mask(ellipse(CX + k * 17 + (row % 2) * 8, 606 - row * 16, 10, 7, 0, 14))
                paint_volume(HL, sc * mh, CAPP, k=0.9, ao=0.5, height_scale=1.1)
        repaint(HL, mh, rng, brushes=(4, 2.4, 1.4))
        outline(HL, OUT, 2.2)
        rig.add(HL)
        spear = tapered_path([(548, 790), (560, 600), (574, 380), (584, 250)], [12, 13, 11, 2])
        SL = Layer('lanca', bbox(spear), pad=12, parent='leg_f_r_lower', pivot=(544, 716), z=40, sheen=0.5)
        ms = SL.mask(spear)
        paint_volume(SL, ms, {'dark': rgb('#3a2a10'), 'mid': rgb('#a08040'), 'light': rgb('#f0e0a0')}, k=0.9, gloss=0.6,
                     spec=rgb('#fffbe8'), shininess=20)
        line(SL, [(552, 640), (558, 600)], 6, rgb('#e8e0c8'), 0.9)  # amarração de seda
        outline(SL, OUT, 1.8)
        rig.add(SL)
    return rig.export(outdir)


# --------------------------------------------------------------------------- abelha
def abelha(outdir, seed=81):
    GOLD = {'dark': rgb('#3a2006'), 'mid': rgb('#c88a20'), 'light': rgb('#ffe08a'), 'rim': rgb('#fff4c8')}
    BLACK = {'dark': rgb('#0c0806'), 'mid': rgb('#3a2c20'), 'light': rgb('#a08868'), 'rim': rgb('#e8d8b8')}
    FUZZ = rgb('#f8dca0')
    LEGP = {'dark': rgb('#100a06'), 'mid': rgb('#4a3424'), 'light': rgb('#b09070')}
    WING = {'dark': rgb('#3a3020'), 'mid': rgb('#e0d8c0'), 'light': rgb('#fffcf0')}
    OUT = rgb('#140c04')
    rig = Rig('abelha', (W, H), (CX, 780), ppu=540.0, seed=seed)
    rng = rig.rng
    th = ellipse(CX, 520, 96, 74, 0, 48)

    def th_det(L, m, h):
        strokes(L, m, rng, 900, length=(4, 9), width=(1.2, 2.2), angle='radial', center=(CX, 520), color=FUZZ,
                alpha=(0.25, 0.55))
        hairs(L, th, rng, 90, (5, 12), 0.9, FUZZ, (0.4, 0.8))

    _part(rig, 'thorax', th, GOLD, None, (CX, 560), 20, rng, k=0.7, env=0.2, details=th_det, oc=OUT, pad=24)
    ab = spline([(CX, 290), (474, 306), (512, 360), (500, 430), (452, 470), (CX, 478), (348, 470), (300, 430),
                 (288, 360), (326, 306)])

    def ab_det(L, m, h):
        for y in (330, 382, 432):
            band = L.mask(spline([(CX - 130, y), (CX, y - 16), (CX + 130, y), (CX + 130, y + 22), (CX, y + 8),
                                  (CX - 130, y + 22)]))
            L.tint(BLACK['mid'], band * m * 0.85)
        strokes(L, m, rng, 700, length=(3, 7), width=(1, 2), alpha=(0.2, 0.45))
        hairs(L, ab, rng, 60, (3, 8), 0.7, FUZZ, (0.3, 0.6))

    _part(rig, 'abdomen', ab, GOLD, 'thorax', (CX, 470), 10, rng, k=0.85, env=0.3, details=ab_det, oc=OUT)
    for s, nm in ((-1, 'wing_l'), (1, 'wing_r')):
        o = [(CX + s * 60, 480), (CX + s * 150, 380), (CX + s * 260, 300), (CX + s * 300, 320), (CX + s * 250, 420),
             (CX + s * 150, 490)]
        membrane_wing(rig, nm, spline(o), (CX + s * 60, 480),
                      [{'pts': [(CX + s * 70, 478), (CX + s * 200, 360), (CX + s * 280, 316)]},
                       {'pts': [(CX + s * 80, 482), (CX + s * 190, 430), (CX + s * 250, 410)]}], WING, 4, 'thorax', rng=rng,
                      opacity=0.55, irid=0.6)
    head = spline([(CX, 572), (452, 580), (482, 618), (474, 672), (436, 712), (CX, 724), (364, 712), (326, 672),
                   (318, 618), (348, 580)])

    def hd_det(L, m, h):
        for s in (-1, 1):
            compound_eye(L, CX + s * 64, 640, 24, 44, rng, rgb('#1a120c'), rot=s * 0.15, facet=2.4)
        for k in (-1, 0, 1):
            dots(L, m, rng, 0, positions=[(CX + k * 14, 598 - abs(k) * 4)], radius=(4, 4.5), color=rgb('#2a1a10'),
                 alpha=(0.9, 0.9), height=1.2)
        face = L.mask(ellipse(CX, 664, 34, 44, 0, 30))
        strokes(L, face * m, rng, 300, length=(3, 7), width=(1, 1.8), angle=lambda x, y: math.pi / 2, color=FUZZ,
                alpha=(0.35, 0.65))
        tongue = tapered_path([(CX, 716), (CX - 2, 742), (CX + 4, 760)], [10, 7, 3])
        paint_volume(L, L.mask(tongue), {'dark': rgb('#3a1a10'), 'mid': rgb('#8a4a30'), 'light': rgb('#e0a080')}, k=0.9)

    _part(rig, 'head', head, BLACK, 'thorax', (CX, 592), 34, rng, details=hd_det, oc=OUT, pad=46)
    for s, nm in ((-1, 'antenna_l'), (1, 'antenna_r')):
        filament_antenna(rig, nm, [(CX + s * 24, 590), (CX + s * 64, 520), (CX + s * 118, 494), (CX + s * 150, 530)], 8, 7,
                         LEGP, 36, 'head', rng=rng)
    _legs(rig, LEGP, OUT, spread=1.0, r=(7, 5, 4), hair=FUZZ, tibia_flat=True)
    # corbículas (cestos de pólen) nas patas de trás
    for s in (-1, 1):
        pol = ellipse(CX + s * 172, 600, 22, 28, s * 0.3, 24)
        PL = Layer(f'polen_{"l" if s < 0 else "r"}', bbox(pol), pad=8, parent=f'leg_h_{"l" if s < 0 else "r"}_lower',
                   pivot=(CX + s * 168, 560), z=9)
        mp = PL.mask(pol)
        paint_volume(PL, mp, {'dark': rgb('#a05008'), 'mid': rgb('#f0a020'), 'light': rgb('#fff0a0')}, k=0.9, emit=0.15)
        dots(PL, mp, rng, 60, radius=(1, 2), color=rgb('#fff4c0'), alpha=(0.4, 0.8), height=1)
        outline(PL, OUT, 1.6)
        rig.add(PL)
    # bolsa de folha trançada (mercadora)
    bag = spline([(196, 640), (262, 634), (272, 684), (256, 730), (212, 734), (190, 690)])
    BL = Layer('bolsa', bbox(bag, [(CX - 70, 520)]), pad=14, parent='thorax', pivot=(CX - 70, 530), z=7, sheen=0.3)
    mb = BL.mask(bag)
    LEAF = {'dark': rgb('#2e3a14'), 'mid': rgb('#7a8a3a'), 'light': rgb('#d8e090')}
    paint_volume(BL, mb, LEAF, k=0.8, ao=0.45)
    for k in range(7):
        line(BL, [(194 + k * 12, 644), (200 + k * 10, 730)], 2.0, LEAF['dark'], 0.5, clip_mask=mb)
    for k in range(5):
        line(BL, [(192, 652 + k * 17), (270, 650 + k * 17)], 1.6, LEAF['light'], 0.35, clip_mask=mb)
    line(BL, [(240, 638), (290, 580), (CX - 70, 530)], 4.0, rgb('#e8e0c8'), 0.95, height=1)
    outline(BL, OUT, 2.0)
    rig.add(BL)
    return rig.export(outdir)


# --------------------------------------------------------------------------- joaninha
def joaninha(outdir, filhote=False, seed=91):
    RED = {'dark': rgb('#4a0808'), 'mid': rgb('#d02818'), 'light': rgb('#ffb08a'), 'rim': rgb('#fff0e0')}
    if filhote:
        RED = {'dark': rgb('#5a1a04'), 'mid': rgb('#f06020'), 'light': rgb('#ffd0a0'), 'rim': rgb('#fff4e0')}
    BLK = {'dark': rgb('#060404'), 'mid': rgb('#2a2224'), 'light': rgb('#908890'), 'rim': rgb('#e0e0f0')}
    WHITE = rgb('#f4f0e6')
    LEGP = {'dark': rgb('#060404'), 'mid': rgb('#241c1c'), 'light': rgb('#706468')}
    OUT = rgb('#0c0404')
    rig = Rig('joaninha_filhote' if filhote else 'joaninha', (W, H), (CX, 712), ppu=540.0, seed=seed)
    rng = rig.rng
    pron = spline([(CX, 536), (454, 542), (494, 568), (500, 604), (CX, 616), (300, 604), (306, 568), (346, 542)])

    def pr_det(L, m, h):
        for s in (-1, 1):
            patch = L.mask(spline([(CX + s * 50, 556), (CX + s * 92, 560), (CX + s * 98, 596), (CX + s * 60, 604)]))
            paint_volume(L, patch * m, {'dark': rgb('#a09a90'), 'mid': WHITE, 'light': rgb('#ffffff')}, k=0.9, gloss=0.8)

    _part(rig, 'thorax', pron, BLK, None, (CX, 590), 22, rng, details=pr_det, oc=OUT, env=0.7, pad=30)
    ely = spline([(CX, 330), (470, 340), (540, 400), (556, 480), (520, 548), (CX, 566), (280, 548), (244, 480),
                  (260, 400), (330, 340)])
    nspots = 2 if filhote else 7

    def el_det(L, m, h):
        line(L, [(CX, 340), (CX, 470), (CX, 562)], 2.4, RED['dark'], 0.8, clip_mask=m, height=-1.5)
        pos = [(CX - 90, 430), (CX + 90, 430)] if filhote else [
            (CX - 100, 400), (CX + 100, 400), (CX - 130, 480), (CX + 130, 480), (CX - 60, 500), (CX + 60, 500),
            (CX, 360)]
        for i, (x, y) in enumerate(pos[:nspots]):
            r = 30 if filhote else rng.uniform(20, 28)
            sp = L.mask(spline(ellipse(x, y, r, r * 0.85, 0, 10, 0.08, rng), closed=True, steps=6))
            paint_volume(L, sp * m, BLK, k=0.95, gloss=0.9, ao=0.2, env=0.6, height_scale=1.02)
        # reflexo de domo envernizado
        hl = L.mask(ellipse(CX - 70, 380, 60, 26, -0.5, 24))
        L.tint(rgb('#ffffff'), hl * m * 0.25)

    _part(rig, 'abdomen', ely, RED, 'thorax', (CX, 560), 12, rng, k=0.95, env=0.8, spec=rgb('#ffffff'), shin=24,
          details=el_det, oc=OUT)
    head = spline([(CX, 600), (436, 606), (452, 640), (436, 668), (CX, 676), (364, 668), (348, 640), (364, 606)])

    def hd_det(L, m, h):
        for s in (-1, 1):
            compound_eye(L, CX + s * 34, 630, 12, 14, rng, rgb('#1a1418'), facet=1.8, spec=(1, 1, 1))
            dots(L, m, rng, 0, positions=[(CX + s * 20, 654)], radius=(6, 7), color=WHITE, alpha=(0.95, 1.0), height=0.8)

    _part(rig, 'head', head, BLK, 'thorax', (CX, 612), 34, rng, details=hd_det, oc=OUT, pad=30)
    antenna_beads(rig, 'antenna_l', (CX - 24, 612), (CX - 74, 560), 8, 2.6, 2.2, LEGP, 33, 'head', club=3,
                  club_scale=1.7, curve=-6)
    antenna_beads(rig, 'antenna_r', (CX + 24, 612), (CX + 74, 560), 8, 2.6, 2.2, LEGP, 33, 'head', club=3,
                  club_scale=1.7, curve=6)
    _legs(rig, LEGP, OUT, spread=0.82, lift=-20, r=(6, 4.5, 3.5), squash=0.55)
    return rig.export(outdir)


# --------------------------------------------------------------------------- anciã (besouro-ébano)
def ancia(outdir, seed=101):
    EBONY = {'dark': rgb('#040306'), 'mid': rgb('#1e1a26'), 'light': rgb('#7a7490'), 'rim': rgb('#c8c0e0')}
    SILK = {'dark': rgb('#8a7a60'), 'mid': rgb('#e8dcc0'), 'light': rgb('#fffaf0')}
    LEGP = {'dark': rgb('#040306'), 'mid': rgb('#221e28'), 'light': rgb('#6a6478')}
    OUT = rgb('#020104')
    rig = Rig('ancia', (W, H), (CX, 780), ppu=540.0, seed=seed)
    rng = rig.rng
    pron = spline([(CX, 520), (462, 528), (500, 560), (498, 604), (CX, 620), (302, 604), (300, 560), (338, 528)])
    _part(rig, 'thorax', pron, EBONY, None, (CX, 596), 22, rng, env=0.8, oc=OUT, pad=30)
    ely = spline([(CX, 316), (466, 326), (520, 380), (528, 460), (496, 528), (CX, 540), (304, 528), (272, 460),
                  (280, 380), (334, 326)])

    def el_det(L, m, h):
        line(L, [(CX, 324), (CX, 536)], 2.2, rgb('#000000'), 0.8, clip_mask=m, height=-1.5)
        for k in range(1, 6):  # estrias dos élitros
            for s in (-1, 1):
                x = CX + s * k * 22
                line(L, [(x, 340), (x + s * 6, 430), (x + s * 2, 524)], 1.2, rgb('#5a5470'), 0.35, clip_mask=m)
        dots(L, m, rng, 300, radius=(0.8, 1.4), color=rgb('#000000'), alpha=(0.3, 0.5), height=-0.4)

    _part(rig, 'abdomen', ely, EBONY, 'thorax', (CX, 536), 12, rng, k=0.9, env=0.9, spec=rgb('#e8e8ff'), shin=26,
          details=el_det, oc=OUT)
    # xale de seda dobrado sobre o pronoto (símbolo de anciania)
    shawl = spline([(290, 548), (CX, 528), (510, 548), (520, 600), (470, 640), (CX, 610), (330, 640), (280, 600)])
    SH = Layer('xale', bbox(shawl), pad=20, parent='thorax', pivot=(CX, 590), z=28, sheen=0.6, translucency=0.3)
    ms = SH.mask(shawl)
    paint_volume(SH, ms, SILK, k=0.6, gloss=0.4, ao=0.35)
    for k in range(9):
        x = 300 + k * 25
        line(SH, [(x, 560), (x + 8, 600), (x + 4, 636)], 1.4, SILK['dark'], 0.35, clip_mask=ms)
    for k in range(22):  # franja
        x = 290 + k * 11
        y = 600 + 40 * math.sin(min(1, abs(x - CX) / 120) * math.pi / 2) * (1 if abs(x - CX) > 30 else 0.3)
        line(SH, [(x, y + 2), (x + rng.normal(0, 2), y + 22)], 1.4, SILK['mid'], 0.8)
    repaint(SH, ms, rng, brushes=(4, 2.4, 1.4))
    outline(SH, SILK['dark'] * 0.6, 1.8)
    rig.add(SH)
    head = spline([(CX, 590), (444, 598), (466, 632), (452, 668), (CX, 682), (348, 668), (334, 632), (356, 598)])

    def hd_det(L, m, h):
        for s in (-1, 1):
            compound_eye(L, CX + s * 50, 626, 12, 15, rng, rgb('#2a2236'), facet=1.8)
            # "sobrancelhas" de cerdas brancas
            for k in range(7):
                line(L, [(CX + s * (30 + k * 5), 608), (CX + s * (40 + k * 7), 596 - k)], 1.2, rgb('#f0ece4'), 0.8)
        for s in (-1, 1):
            md = tapered_path([(CX + s * 22, 670), (CX + s * 20, 690), (CX + s * 6, 698)], [12, 8, 2])
            paint_volume(L, L.mask(md), EBONY, k=1.0, gloss=0.8)

    _part(rig, 'head', head, EBONY, 'thorax', (CX, 610), 34, rng, details=hd_det, oc=OUT, pad=40, env=0.7)
    for s, nm in ((-1, 'antenna_l'), (1, 'antenna_r')):
        filament_antenna(rig, nm, [(CX + s * 30, 606), (CX + s * 110, 500), (CX + s * 210, 520), (CX + s * 250, 640)],
                         8, 4, LEGP, 36, 'head', rng=rng, segments=14)
    _legs(rig, LEGP, OUT, spread=0.95, r=(7, 5, 4), squash=0.85)
    cane = tapered_path([(520, 790), (512, 660), (500, 560), (486, 520)], [14, 13, 13, 18])
    CL = Layer('bengala', bbox(cane), pad=14, parent='leg_f_r_lower', pivot=(530, 716), z=40, sheen=0.3)
    mc = CL.mask(cane)
    paint_volume(CL, mc, {'dark': rgb('#3a2414'), 'mid': rgb('#8a6038'), 'light': rgb('#e0b880')}, k=0.8, ao=0.4)
    for k in range(4):
        line(CL, [(508 - k * 2, 560 + k * 50), (522 - k * 2, 566 + k * 50)], 1.6, rgb('#3a2414'), 0.6, clip_mask=mc)
    outline(CL, OUT, 1.8)
    rig.add(CL)
    return rig.export(outdir)

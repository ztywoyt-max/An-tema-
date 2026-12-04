"""Inimigos comuns do Bosque Âmbar (vista frontal 3/4)."""
from __future__ import annotations

import math

import numpy as np

from anatomy import antenna_beads, leg, membrane_wing, segment_bands
from painter import (SS, Layer, Rig, bbox, compound_eye, dome, dots, ellipse, grain, hairs, line, mirror, mix,
                     outline, paint_volume, repaint, rgb, spline, strokes, tapered_path)


def _part(rig, name, pts, pal, parent, pivot, z, rng, k=0.85, env=0.5, spec=rgb('#fff2dc'), shin=14, brush=(5, 3, 1.7),
          details=None, oc=None, ow=2.2, pad=14, **meta):
    L = Layer(name, bbox(pts), pad=pad, parent=parent, pivot=pivot, z=z, **meta)
    m = L.mask(pts)
    h = paint_volume(L, m, pal, k=k, gloss=0.7, ao=0.5, env=env, spec=spec, shininess=shin, bounce=0.3)
    if details:
        details(L, m, h)
    repaint(L, m, rng, brushes=brush, length=2.3)
    grain(L, rng, 0.045)
    outline(L, oc if oc is not None else pal['dark'] * 0.4, ow)
    rig.add(L)
    return L


# --------------------------------------------------------------------------- tesourinha
def tesourinha(outdir, seed=41):
    CH = {'dark': rgb('#200a05'), 'mid': rgb('#7a3418'), 'light': rgb('#e09a5a'), 'rim': rgb('#ffd8a0')}
    FORC = {'dark': rgb('#120403'), 'mid': rgb('#4a1a0e'), 'light': rgb('#c0704a')}
    LEGP = {'dark': rgb('#3a2410'), 'mid': rgb('#a07840'), 'light': rgb('#f0d090')}
    OUT = rgb('#140603')
    rig = Rig('tesourinha', (800, 820), (400, 780), ppu=520.0, seed=seed)
    rng = rig.rng
    cx = 400
    # tórax/pronoto (osso raiz)
    pron = spline([(cx, 548), (452, 552), (486, 580), (484, 622), (cx, 640), (316, 622), (314, 580), (348, 552)])
    _part(rig, 'thorax', pron, CH, None, (cx, 620), 30, rng, oc=OUT)
    # élitros curtos nas laterais
    for s, nm in ((-1, 'elytron_l'), (1, 'elytron_r')):
        e = spline([(cx + s * 30, 600), (cx + s * 96, 606), (cx + s * 118, 650), (cx + s * 96, 690), (cx + s * 36, 676)])
        _part(rig, nm, e if s < 0 else e[::-1], CH, 'thorax', (cx + s * 50, 620), 26, rng, oc=OUT)
    # abdômen erguido sobre o corpo (segmentos empilhados)
    ab = spline([(cx, 600), (446, 560), (474, 470), (470, 380), (448, 300), (420, 252), (cx, 244), (380, 252),
                 (352, 300), (330, 380), (326, 470), (354, 560)])

    def ab_details(L, m, h):
        segment_bands(L, m, [300, 350, 400, 450, 500, 548], cx, 80, CH['dark'], 0.7, curve=-12, thickness=3.2)
        dots(L, m, rng, 260, radius=(0.8, 1.4), color=CH['dark'], alpha=(0.25, 0.5), height=-0.5)

    _part(rig, 'abdomen', ab, CH, 'thorax', (cx, 580), 20, rng, k=0.9, env=0.6, details=ab_details, oc=OUT)
    # fórceps (cercos) — ponto fraco
    forc_l = tapered_path([(388, 262), (352, 212), (340, 160), (352, 120), (382, 102)], [30, 26, 20, 12, 2])
    forc_r = tapered_path([(412, 262), (448, 212), (460, 160), (448, 120), (418, 102)], [30, 26, 20, 12, 2])
    F = Layer('forceps', bbox(forc_l, forc_r), pad=16, parent='abdomen', pivot=(cx, 262), z=22, sheen=0.9)
    for poly in (forc_l, forc_r):
        mm = F.mask(poly)
        paint_volume(F, mm, FORC, k=1.0, gloss=0.85, ao=0.5, env=0.8, spec=rgb('#ffe8d0'), shininess=18)
        for i in range(4):
            t = 0.35 + 0.15 * i
            p = poly[int(t * len(poly) / 2)]
            dots(F, mm, rng, 0, positions=[tuple(p)], radius=(2, 3), color=FORC['dark'], alpha=(0.8, 0.9), height=0.6)
    repaint(F, F.a, rng, brushes=(4, 2.4, 1.4))
    outline(F, OUT, 2.4)
    rig.add(F)
    # cabeça (de frente) com mandíbulas
    hd = spline([(cx, 590), (440, 598), (458, 634), (446, 676), (cx, 692), (354, 676), (342, 634), (360, 598)])

    def head_details(L, m, h):
        for s in (-1, 1):
            compound_eye(L, cx + s * 40, 632, 11, 13, rng, rgb('#1a0a06'), facet=2.0, pupil=False)
            md = tapered_path([(cx + s * 16, 680), (cx + s * 22, 700), (cx + s * 8, 716)], [12, 8, 2])
            paint_volume(L, L.mask(md), FORC, k=1.0, gloss=0.8)
        line(L, [(cx - 30, 610), (cx, 604), (cx + 30, 610)], 1.6, CH['dark'], 0.5, clip_mask=m)

    _part(rig, 'head', hd, CH, 'thorax', (cx, 640), 34, rng, details=head_details, oc=OUT, pad=24)
    antenna_beads(rig, 'antenna_l', (378, 604), (270, 470), 14, 3.4, 2.2, LEGP, 33, 'head', curve=-14)
    antenna_beads(rig, 'antenna_r', (422, 604), (530, 470), 14, 3.4, 2.2, LEGP, 33, 'head', curve=14)
    legs = {'f': ((350, 650), (276, 664), (250, 736), (238, 770)), 'm': ((340, 630), (240, 620), (204, 704), (190, 744)),
            'h': ((356, 616), (270, 586), (226, 664), (210, 706))}
    zz = {'f': 36, 'm': 8, 'h': 6}
    for key, (c, k, a, f) in legs.items():
        for side in ('l', 'r'):
            pts = [c, k, a, f] if side == 'l' else [(800 - p[0], p[1]) for p in (c, k, a, f)]
            leg(rig, f'leg_{key}_{side}', *pts, r=(8, 6, 4.5), pal=LEGP, z=zz[key], parent='thorax', spines=2,
                outline_color=OUT, tarsi=3)
    return rig.export(outdir)


# --------------------------------------------------------------------------- mosca-ladra
def mosca(outdir, seed=51):
    GRAY = {'dark': rgb('#16120e'), 'mid': rgb('#6a5c48'), 'light': rgb('#d8c8a0'), 'rim': rgb('#fff0c8')}
    EYE = rgb('#6a3020')
    LEGP = {'dark': rgb('#100c08'), 'mid': rgb('#3c3024'), 'light': rgb('#9a8460')}
    WING = {'dark': rgb('#2a2418'), 'mid': rgb('#c8c0a8'), 'light': rgb('#f4f0e0')}
    OUT = rgb('#0e0a06')
    BEARD = rgb('#f0d890')
    rig = Rig('mosca_ladra', (900, 860), (450, 820), ppu=540.0, seed=seed)
    rng = rig.rng
    cx = 450
    # tórax corcunda (raiz)
    th = spline([(cx, 300), (510, 312), (548, 360), (548, 430), (cx, 470), (352, 430), (352, 360), (390, 312)])

    def th_details(L, m, h):
        for s in (-1, 0, 1):
            line(L, [(cx + s * 30, 318), (cx + s * 34, 380), (cx + s * 28, 450)], 6, GRAY['dark'], 0.45, clip_mask=m)
        hairs(L, th, rng, 70, (4, 10), 0.9, BEARD, (0.3, 0.6))

    _part(rig, 'thorax', th, GRAY, None, (cx, 430), 30, rng, details=th_details, oc=OUT)
    # abdômen longo afunilado, listrado
    ab = tapered_path([(cx, 450), (cx + 4, 540), (cx + 8, 640), (cx + 10, 730)], [96, 80, 50, 16])

    def ab_details(L, m, h):
        segment_bands(L, m, [500, 550, 600, 645, 690], cx + 6, 50, GRAY['dark'], 0.75, curve=8, thickness=5)

    _part(rig, 'abdomen', ab, GRAY, 'thorax', (cx, 460), 24, rng, details=ab_details, oc=OUT)
    # cabeça: olhos enormes + barba (mistax)
    hd = spline([(cx, 214), (536, 230), (560, 290), (540, 344), (cx, 372), (360, 344), (340, 290), (364, 230)])

    def head_details(L, m, h):
        for s in (-1, 1):
            compound_eye(L, cx + s * 54, 280, 58, 64, rng, EYE, facet=3.2, pupil=True, rot=s * 0.2)
        face = spline([(cx, 300), (cx + 22, 320), (cx + 18, 350), (cx, 360), (cx - 18, 350), (cx - 22, 320)])
        paint_volume(L, L.mask(face), GRAY, k=0.8)
        strokes(L, L.mask(ellipse(cx, 352, 34, 22, 0, 30)), rng, 260, length=(8, 16), width=(1, 2), angle=math.pi / 2,
                alpha=(0.5, 0.9), color=BEARD)
        hairs(L, hd, rng, 60, (5, 12), 1.0, BEARD, (0.4, 0.7))

    _part(rig, 'head', hd, GRAY, 'thorax', (cx, 320), 40, rng, details=head_details, oc=OUT, pad=24, k=0.9)
    # probóscide (ferrão sugador)
    pr = tapered_path([(cx, 360), (cx, 392), (cx + 2, 418)], [12, 8, 2])
    _part(rig, 'proboscis', pr, LEGP, 'head', (cx, 362), 41, rng, oc=OUT)
    antenna_beads(rig, 'antenna_l', (cx - 8, 230), (cx - 26, 176), 4, 3.0, 2.0, LEGP, 39, 'head')
    antenna_beads(rig, 'antenna_r', (cx + 8, 230), (cx + 26, 176), 4, 3.0, 2.0, LEGP, 39, 'head')
    # asas abertas translúcidas
    for s, nm in ((-1, 'wing_l'), (1, 'wing_r')):
        pts = spline([(cx + s * 40, 330), (cx + s * 160, 270), (cx + s * 330, 250), (cx + s * 420, 290),
                      (cx + s * 400, 340), (cx + s * 280, 380), (cx + s * 130, 390), (cx + s * 50, 360)])
        root = (cx + s * 44, 344)
        veins = [{'pts': [root, (cx + s * 200, 290), (cx + s * 410, 292)], 'w': 2.2},
                 {'pts': [root, (cx + s * 220, 330), (cx + s * 380, 335)], 'w': 1.5},
                 {'pts': [root, (cx + s * 180, 370), (cx + s * 290, 375)], 'w': 1.3},
                 {'pts': [(cx + s * 240, 285), (cx + s * 260, 330), (cx + s * 250, 372)], 'w': 1.0},
                 {'pts': [(cx + s * 320, 270), (cx + s * 330, 310), (cx + s * 320, 350)], 'w': 1.0}]
        membrane_wing(rig, nm, pts if s < 0 else pts[::-1], root, veins, WING, 10, 'thorax', opacity=0.55, irid=0.9)
    # patas fortes e espinhosas, dianteiras erguidas para agarrar
    legs = {'f': ((410, 420), (340, 470), (330, 560), (350, 600)), 'm': ((420, 440), (330, 520), (300, 620), (296, 660)),
            'h': ((430, 456), (360, 560), (360, 700), (370, 750))}
    zz = {'f': 44, 'm': 42, 'h': 20}
    for key, (c, k, a, f) in legs.items():
        for side in ('l', 'r'):
            pts = [c, k, a, f] if side == 'l' else [(900 - p[0], p[1]) for p in (c, k, a, f)]
            leg(rig, f'leg_{key}_{side}', *pts, r=(10, 7, 5), pal=LEGP, z=zz[key], parent='thorax', spines=4,
                hair_color=BEARD, outline_color=OUT, tarsi=4)
    return rig.export(outdir)


# --------------------------------------------------------------------------- percevejo-escudo
def percevejo(outdir, seed=61):
    RUST = {'dark': rgb('#1e0c06'), 'mid': rgb('#8a3e1c'), 'light': rgb('#e8a462'), 'rim': rgb('#ffe0b0')}
    CREAM = rgb('#f3dfb0')
    LEGP = {'dark': rgb('#1a0e08'), 'mid': rgb('#5a3420'), 'light': rgb('#c08a5a')}
    OUT = rgb('#120604')
    rig = Rig('percevejo', (900, 760), (450, 720), ppu=520.0, seed=seed)
    rng = rig.rng
    cx = 450
    # escudo (escutelo + hemiélitros) atrás, subindo
    sh = spline([(cx, 210), (560, 236), (640, 300), (650, 360), (cx, 400), (250, 360), (260, 300), (340, 236)])

    def sh_details(L, m, h):
        dots(L, m, rng, 900, radius=(0.8, 1.5), color=RUST['dark'], alpha=(0.3, 0.6), height=-0.6)
        for p in [(cx - 120, 300), (cx + 120, 300), (cx, 260)]:
            sm = L.mask(ellipse(p[0], p[1], 16, 10, 0, 24))
            L.over(CREAM, sm * 0.9)
            L.mat[..., 1] = np.maximum(L.mat[..., 1], sm * 0.25)

    _part(rig, 'shield', sh, RUST, None, (cx, 380), 20, rng, k=0.8, env=0.6, details=sh_details, oc=OUT)
    # pronoto largo com espinhos umerais (osso raiz lógico do corpo frontal)
    pr = spline([(cx, 352), (560, 348), (690, 330), (720, 318), (690, 376), (600, 440), (cx, 466), (300, 440),
                 (210, 376), (180, 318), (210, 330), (340, 348)])

    def pr_details(L, m, h):
        dots(L, m, rng, 700, radius=(0.8, 1.4), color=RUST['dark'], alpha=(0.3, 0.6), height=-0.6)
        line(L, [(250, 360), (cx, 390), (650, 360)], 3.0, CREAM, 0.7, clip_mask=m, height=0.8)

    _part(rig, 'thorax', pr, RUST, 'shield', (cx, 430), 30, rng, k=0.75, env=0.7, details=pr_details, oc=OUT)
    hd = spline([(cx, 430), (482, 442), (496, 480), (476, 512), (cx, 522), (424, 512), (404, 480), (418, 442)])

    def head_details(L, m, h):
        for s in (-1, 1):
            compound_eye(L, cx + s * 40, 470, 10, 11, rng, rgb('#3a1408'), facet=2.0, pupil=False)
        rost = tapered_path([(cx, 500), (cx, 530), (cx + 2, 560)], [10, 7, 2])
        paint_volume(L, L.mask(rost), LEGP, k=1.0, gloss=0.7)

    _part(rig, 'head', hd, RUST, 'thorax', (cx, 480), 36, rng, details=head_details, oc=OUT, pad=40)
    antenna_beads(rig, 'antenna_l', (428, 452), (300, 330), 5, 4.5, 4.0, LEGP, 35, 'head', curve=-10)
    antenna_beads(rig, 'antenna_r', (472, 452), (600, 330), 5, 4.5, 4.0, LEGP, 35, 'head', curve=10)
    legs = {'f': ((400, 470), (330, 500), (318, 590), (322, 630)), 'm': ((380, 450), (280, 470), (250, 570), (244, 610)),
            'h': ((370, 430), (250, 430), (200, 520), (190, 560))}
    zz = {'f': 38, 'm': 12, 'h': 10}
    for key, (c, k, a, f) in legs.items():
        for side in ('l', 'r'):
            pts = [c, k, a, f] if side == 'l' else [(900 - p[0], p[1]) for p in (c, k, a, f)]
            leg(rig, f'leg_{key}_{side}', *pts, r=(9, 7, 5), pal=LEGP, z=zz[key], parent='thorax', spines=1,
                outline_color=OUT, tarsi=3)
    return rig.export(outdir)

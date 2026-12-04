"""O Devorador do Céu — pássaro colossal (inspirado no sabiá-laranjeira, sem copiar uma espécie exata)."""
from __future__ import annotations

import math

import cv2
import numpy as np

from painter import (SS, Layer, Rig, _stamp, bbox, compound_eye, dome, ellipse, grain, jitter, line, mix, outline,
                     paint_volume, repaint, rgb, smoothstep, spline, strokes, tapered_path)

BACK = {'dark': rgb('#241a10'), 'mid': rgb('#6e5a3a'), 'light': rgb('#c4ac7c'), 'rim': rgb('#ffe2b0')}
BELLY = {'dark': rgb('#4a1a08'), 'mid': rgb('#c0601e'), 'light': rgb('#f4a456'), 'rim': rgb('#ffd8a0')}
THROAT = {'dark': rgb('#6a5a44'), 'mid': rgb('#d8ccb0'), 'light': rgb('#fbf4e2')}
BEAK = {'dark': rgb('#3a2808'), 'mid': rgb('#b48a30'), 'light': rgb('#f4d77a')}
LEGP = {'dark': rgb('#3a2418'), 'mid': rgb('#9a7460'), 'light': rgb('#e0c0a8')}
OUT = rgb('#1a0f08')


def feather_scales(L, m, rng, spacing=18.0, elong=1.35, tip_color=None, darken=0.9, alpha=0.9, jit=0.35):
    """Plumagem: penas em escamas, pintadas de cima para baixo para sobreporem-se."""
    H, W = m.shape
    sp = spacing * SS
    ys = np.arange(0, H, sp * 0.62)
    for row, y in enumerate(ys):
        off = (row % 2) * sp * 0.5
        for x in np.arange(-sp, W + sp, sp) + off:
            xi, yi = int(x + rng.normal(0, sp * jit * 0.3)), int(y + rng.normal(0, sp * jit * 0.3))
            if xi < 0 or yi < 0 or xi >= W or yi >= H or m[yi, xi] < 0.5:
                continue
            base = L.rgb[yi, xi].copy()
            c = jitter(base * darken, rng, 0.06, 0.012)
            _stamp(L, float(xi), float(yi), sp * elong / SS, sp * 0.95 / SS, math.pi / 2 + rng.normal(0, 0.15), c,
                   alpha, m)
            tc = tip_color if tip_color is not None else mix(base, np.ones(3, np.float32), 0.35)
            _stamp(L, float(xi), float(yi + sp * elong * 0.42), sp * 0.25 / SS, sp * 0.8 / SS, 0.0,
                   jitter(tc, rng, 0.05, 0.01), alpha * 0.45, m)


def primary(L, base, tip, width, pal, rng):
    poly = tapered_path([base, (np.asarray(base) * 0.4 + np.asarray(tip) * 0.6) + rng.normal(0, 3, 2), tip],
                        [width * 0.7, width, width * 0.35])
    mm = L.mask(poly)
    paint_volume(L, mm, pal, k=0.6, gloss=0.3, ao=0.35)
    line(L, [base, tip], 1.6, mix(pal['light'], np.ones(3), 0.3), 0.6, clip_mask=mm, height=0.8)
    strokes(L, mm, rng, 60, length=(8, 16), width=(1, 2),
            angle=math.atan2(tip[1] - base[1], tip[0] - base[0]) + 0.5, alpha=(0.15, 0.35))
    return mm


def feather_flow(L, m, rng, angle_fn, count=2600, length=(14, 30), width=(4, 8), tip=0.25, alpha=(0.35, 0.7)):
    """Pinceladas de pena seguindo o fluxo da plumagem (com ponta clara)."""
    ys, xs = np.nonzero(m > 0.6)
    if len(xs) == 0:
        return
    for i in rng.integers(0, len(xs), count):
        x, y = float(xs[i]), float(ys[i])
        gx, gy = x / SS + L.x0, y / SS + L.y0
        ang = angle_fn(gx, gy) + rng.normal(0, 0.12)
        base = L.rgb[ys[i], xs[i]]
        ln = rng.uniform(*length)
        c = jitter(base * rng.uniform(0.82, 1.08), rng, 0.05, 0.012)
        _stamp(L, x, y, ln, rng.uniform(*width), ang, c, rng.uniform(*alpha), m)
        if rng.random() < tip:
            tx = x + math.cos(ang) * ln * 0.45 * SS
            ty = y + math.sin(ang) * ln * 0.45 * SS
            _stamp(L, tx, ty, ln * 0.35, rng.uniform(1.5, 3), ang, mix(base, np.ones(3, np.float32), 0.35),
                   rng.uniform(0.2, 0.45), m)


def build(outdir, seed=71):
    rig = Rig('devorador', (2000, 1650), (1000, 1600), ppu=300.0, seed=seed)
    rng = rig.rng

    def flow_body(x, y):  # penas descem da cabeça para a cauda
        return math.atan2(1.0, 0.35 + (x - 1000) / 900.0)

    # ---------------- cauda
    tl = Layer('tail', (1050, 1150, 1600, 1650), pad=24, parent='body', pivot=(1180, 1260), z=4)
    for i in range(9):
        a = -0.2 + i * (0.95 / 8)
        base = (1180 + math.sin(a) * 30, 1260)
        tip = (1180 + math.sin(a) * 380, 1260 + math.cos(a) * 330)
        primary(tl, base, tip, 80, BACK, rng)
    repaint(tl, tl.a.copy(), rng, brushes=(7, 4))
    outline(tl, OUT, 3.4)
    grain(tl, rng, 0.05)

    # ---------------- corpo (raiz) inclinado para a frente, peito estufado
    body = spline([(860, 560), (1000, 600), (1160, 700), (1270, 880), (1300, 1080), (1240, 1260), (1100, 1370),
                   (930, 1390), (790, 1320), (700, 1170), (680, 980), (720, 790), (790, 640)])
    B = Layer('body', bbox(body), pad=30, parent=None, pivot=(1000, 1250), z=10)
    mb = B.mask(body)
    h = paint_volume(B, mb, BACK, k=0.75, gloss=0.2, ao=0.55)
    xs, ys = B.grid()
    chest = mb * np.clip(1 - np.hypot((xs - 900) / 300, (ys - 1100) / 330), 0, 1) ** 0.5
    paint_volume(B, np.clip(chest * 1.6, 0, 1), BELLY, k=0.75, gloss=0.2, ao=0.35, h_override=h)
    throat = B.mask(spline([(800, 640), (880, 640), (920, 740), (880, 860), (800, 880), (740, 800), (750, 690)]))
    paint_volume(B, throat * mb, THROAT, k=0.7, ao=0.25, h_override=h)
    for i in range(22):
        x0 = rng.uniform(760, 900)
        y0 = rng.uniform(670, 840)
        line(B, [(x0, y0), (x0 + rng.normal(0, 3), y0 + rng.uniform(16, 30))], 3.2, BACK['dark'], 0.5, clip_mask=throat)
    feather_flow(B, mb, rng, flow_body, count=4200, length=(16, 34), width=(4, 9))
    repaint(B, mb, rng, brushes=(8, 4.5, 2.4), length=2.4, alpha=0.6)
    outline(B, OUT, 3.6)
    grain(B, rng, 0.05)

    # ---------------- asas erguidas em dossel (postura de predador)
    wings = []
    for s, nm in ((-1, 'wing_l'), (1, 'wing_r')):
        cxw = 1000
        shoulder = (cxw + s * 150, 760)
        wrist = (cxw + s * 560, 380)
        arm = spline([(cxw + s * 90, 720), (cxw + s * 260, 560), (cxw + s * 440, 400), (cxw + s * 590, 318),
                      (cxw + s * 660, 340), (cxw + s * 600, 420), (cxw + s * 540, 470), (cxw + s * 520, 560),
                      (cxw + s * 430, 610), (cxw + s * 400, 700), (cxw + s * 300, 740), (cxw + s * 260, 830),
                      (cxw + s * 160, 880)])
        prim_tips = []
        for i in range(9):
            t = i / 8
            ang = (-0.15 + t * 1.25)
            tip = (wrist[0] + s * (380 - 60 * t) * math.cos(ang), wrist[1] + 420 * math.sin(ang) - 60)
            prim_tips.append(tip)
        sec = []
        for i in range(7):
            t = i / 6
            sec.append(((cxw + s * (430 - 220 * t), 560 + 200 * t), (cxw + s * (600 - 200 * t), 820 + 160 * t)))
        allpts = np.concatenate([arm, np.array(prim_tips), np.array([b for _, b in sec])], 0)
        W = Layer(nm, bbox(allpts), pad=50, parent='body', pivot=shoulder, z=6 if s < 0 else 24)
        # rêmiges (dedos) por baixo
        for i, tip in enumerate(prim_tips):
            t = i / 8
            base = (wrist[0] + s * (-40 + 60 * t) * 0.3 - s * 120 * t, wrist[1] + 60 + 260 * t)
            primary(W, base, tip, 62 - 10 * t, {'dark': BACK['dark'] * 0.75, 'mid': BACK['mid'] * 0.72,
                                                'light': BACK['light'] * 0.78}, rng)
        # secundárias
        for base, tip in sec:
            primary(W, base, tip, 70, {'dark': BACK['dark'] * 0.85, 'mid': BACK['mid'] * 0.85,
                                       'light': BACK['light'] * 0.9}, rng)
        mw = W.mask(arm)
        paint_volume(W, mw, BACK, k=0.6, gloss=0.25, ao=0.45)
        feather_scales(W, mw, rng, spacing=30, elong=1.6, alpha=0.8, tip_color=rgb('#e6d2a6'), jit=0.2)
        feather_flow(W, mw, rng, lambda x, y, s=s: math.atan2(0.8, s * -0.6), count=900, length=(12, 24), width=(3, 6))
        repaint(W, np.clip(W.a, 0, 1), rng, brushes=(7, 4, 2.2), length=2.2, alpha=0.65)
        outline(W, OUT, 3.4)
        grain(W, rng, 0.05)
        wings.append(W)

    # ---------------- pernas e garras
    legs = []
    for s, nm, top, foot in ((-1, 'leg_l', (900, 1330), (880, 1540)), (1, 'leg_r', (1060, 1340), (1090, 1555))):
        Lg = Layer(nm, (foot[0] - 160, top[1] - 30, foot[0] + 160, foot[1] + 90), pad=20, parent='body', pivot=top,
                   z=30 if s > 0 else 28)
        tars = tapered_path([top, ((top[0] + foot[0]) / 2 - s * 10, (top[1] + foot[1]) / 2), foot], [70, 48, 46])
        mt = Lg.mask(tars)
        paint_volume(Lg, mt, LEGP, k=1.0, gloss=0.4, ao=0.4)
        for yy in range(top[1] + 40, foot[1] - 10, 18):
            line(Lg, [(top[0] - 22, yy), (top[0] + s * 4, yy + 6), (top[0] + 22, yy)], 1.8, LEGP['dark'], 0.5,
                 clip_mask=mt)
        for ang in (-1.0, -0.2, 0.6, 2.6):
            ln = 110 if abs(ang) < 2 else 60
            toe_tip = (foot[0] + math.sin(ang) * ln, foot[1] + 34 - abs(math.cos(ang)) * 6)
            toe = tapered_path([foot, ((foot[0] + toe_tip[0]) / 2, foot[1] + 26), toe_tip], [34, 26, 18])
            paint_volume(Lg, Lg.mask(toe), LEGP, k=1.0, gloss=0.4)
            claw = tapered_path([toe_tip, (toe_tip[0] + math.sin(ang) * 26, toe_tip[1] + 8),
                                 (toe_tip[0] + math.sin(ang) * 34, toe_tip[1] + 34)], [18, 11, 1])
            paint_volume(Lg, Lg.mask(claw), {'dark': rgb('#0a0806'), 'mid': rgb('#2a2420'), 'light': rgb('#9a9080')},
                         k=1.0, gloss=0.9, spec=rgb('#ffffff'))
        repaint(Lg, np.clip(Lg.a, 0, 1), rng, brushes=(4, 2.4))
        outline(Lg, OUT, 2.8)
        legs.append(Lg)

    # ---------------- cabeça baixa, em 3/4, apontando para o grupo
    head = spline([(760, 392), (860, 376), (930, 410), (968, 480), (958, 570), (910, 636), (830, 668), (730, 660),
                   (660, 616), (628, 556), (644, 490), (690, 430)])
    Hd = Layer('head', bbox(head), pad=40, parent='body', pivot=(860, 640), z=40)
    mh = Hd.mask(head)
    hh = paint_volume(Hd, mh, BACK, k=0.85, gloss=0.2, ao=0.5)
    cheek = Hd.mask(spline([(680, 560), (760, 580), (860, 590), (880, 640), (780, 668), (680, 640)]))
    paint_volume(Hd, cheek * mh, THROAT, k=0.8, h_override=hh)
    feather_flow(Hd, mh, rng, lambda x, y: math.atan2(0.5, 1.0), count=1500, length=(10, 20), width=(3, 6))
    # sobrancelha (crista supraorbital): olhar severo
    brow = tapered_path([(700, 470), (770, 452), (840, 462), (880, 488)], [14, 26, 22, 8])
    paint_volume(Hd, Hd.mask(brow), {'dark': rgb('#120c06'), 'mid': rgb('#3a2c1a'), 'light': rgb('#7a6444')}, k=0.9)
    repaint(Hd, mh, rng, brushes=(6, 3.5, 2), length=2.0, alpha=0.6)
    outline(Hd, OUT, 3.4)
    grain(Hd, rng, 0.05)

    # olho (ponto fraco): anel amarelo, íris escura, brilho
    E = Layer('eye', (760, 470, 860, 560), pad=16, parent='head', pivot=(808, 512), z=42, sheen=1.0, emission=0.6,
              emission_color=[1.0, 0.75, 0.3])
    ring = E.mask(ellipse(808, 512, 38, 32, -0.15, 40))
    paint_volume(E, ring, {'dark': rgb('#8a4a08'), 'mid': rgb('#f0a828'), 'light': rgb('#ffe08a')}, k=1.0, gloss=0.6)
    iris = E.mask(ellipse(812, 512, 24, 22, -0.15, 36))
    paint_volume(E, iris, {'dark': rgb('#050302'), 'mid': rgb('#2a1408'), 'light': rgb('#7a4a20')}, k=1.0, gloss=1.0,
                 env=1.0, spec=rgb('#ffffff'), shininess=40)
    E.over(rgb('#ffffff'), cv2.GaussianBlur(E.mask(ellipse(802, 503, 7, 5, -0.5, 16)), (0, 0), 1.0) * 0.95)
    # pálpebra superior cobre parte do olho (olhar semicerrado)
    lid = E.mask(spline([(766, 500), (808, 484), (852, 494), (852, 470), (766, 470)]))
    E.over(rgb('#2a1e12'), lid * 0.95)
    E.mat[..., 1] = np.maximum(E.mat[..., 1], ring * 0.5)
    outline(E, OUT, 2.0)

    # bico longo e afiado
    up = tapered_path([(694, 556), (620, 600), (540, 650), (476, 694)], [96, 66, 32, 3])
    BU = Layer('beak_upper', bbox(up), pad=18, parent='head', pivot=(680, 566), z=44, sheen=0.7)
    mu = BU.mask(up)
    paint_volume(BU, mu, BEAK, k=1.0, gloss=0.7, ao=0.4, env=0.5, spec=rgb('#fff6d8'), shininess=16)
    xs2, _ = BU.grid()
    BU.tint(rgb('#1e1206'), mu * smoothstep(560, 470, xs2) * 0.85)
    line(BU, [(690, 590), (600, 640), (500, 696)], 2.2, BEAK['dark'], 0.7, clip_mask=mu)
    repaint(BU, mu, rng, brushes=(4, 2.2))
    outline(BU, OUT, 2.8)
    lo = tapered_path([(690, 604), (620, 640), (550, 684), (500, 712)], [50, 36, 18, 3])
    BL = Layer('beak_lower', bbox(lo), pad=18, parent='head', pivot=(684, 604), z=43)
    ml = BL.mask(lo)
    paint_volume(BL, ml, BEAK, k=1.0, gloss=0.5, ao=0.5)
    repaint(BL, ml, rng, brushes=(3.5, 2))
    outline(BL, OUT, 2.6)

    for L in [tl, B] + wings + legs + [Hd, E, BU, BL]:
        rig.add(L)
    return rig.export(outdir)

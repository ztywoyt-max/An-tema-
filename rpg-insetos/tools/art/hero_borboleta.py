"""Aurélia, borboleta. Cromatismo: quatro padrões de asa trocados em combate (variantes de textura)."""
from __future__ import annotations

import math

import cv2
import numpy as np
from scipy import ndimage

from anatomy import antenna_beads, segment_bands
from painter import (SS, Layer, Rig, bbox, dome, ellipse, grain, hairs, line, mirror, mix, outline, paint_volume,
                     repaint, rgb, spline, strokes, tapered_path, compound_eye, smoothstep)

BODY = {'dark': rgb('#120c10'), 'mid': rgb('#3b2a2e'), 'light': rgb('#8d7468'), 'rim': rgb('#f0e0c0')}
FUR = rgb('#c9b28e')
OUT = rgb('#140a0c')

PATTERNS = {
    'aurora': {  # cura
        'basal': rgb('#173f45'), 'disc': rgb('#3fae98'), 'outer': rgb('#f1cc5c'), 'margin': rgb('#24170f'),
        'spot': rgb('#fff1c6'), 'vein': rgb('#14231f'), 'eye': [rgb('#24170f'), rgb('#f6d36a'), rgb('#2a6b62')],
        'irid': 0.35, 'emit': 0.35, 'eyespot_hw': 0.6,
    },
    'brasa': {  # dano
        'basal': rgb('#4a0e0a'), 'disc': rgb('#dd4a22'), 'outer': rgb('#f7a43a'), 'margin': rgb('#120806'),
        'spot': rgb('#fff4dc'), 'vein': rgb('#0e0605'), 'eye': [rgb('#120806'), rgb('#ffd27a'), rgb('#a8221a')],
        'irid': 0.15, 'emit': 0.6, 'eyespot_hw': 0.0, 'flames': True,
    },
    'veu': {  # proteção
        'basal': rgb('#24365a'), 'disc': rgb('#8fbfe8'), 'outer': rgb('#eef6fc'), 'margin': rgb('#4a5f80'),
        'spot': rgb('#ffffff'), 'vein': rgb('#22324c'), 'eye': [rgb('#2a3c5c'), rgb('#ffffff'), rgb('#8fbfe8')],
        'irid': 0.9, 'emit': 0.15, 'eyespot_hw': 0.0,
    },
    'miragem': {  # ilusão
        'basal': rgb('#22102e'), 'disc': rgb('#8a3aa6'), 'outer': rgb('#d6a6ee'), 'margin': rgb('#170a1e'),
        'spot': rgb('#f6e4ff'), 'vein': rgb('#14081a'), 'eye': [rgb('#0a050c'), rgb('#ffe27a'), rgb('#4a1a66')],
        'irid': 0.8, 'emit': 0.25, 'eyespot_hw': 1.0, 'eyespot_fw': True,
    },
}


def _resample(poly, n):
    poly = np.asarray(poly, float)
    seg = np.linalg.norm(np.diff(poly, axis=0), axis=1)
    cum = np.concatenate([[0], np.cumsum(seg)])
    t = np.linspace(0, cum[-1], n)
    return np.stack([np.interp(t, cum, poly[:, 0]), np.interp(t, cum, poly[:, 1])], 1)


def _eyespot(L, c, r, cols, rng, mask, irid):
    m3 = L.mask(ellipse(c[0], c[1], r * 1.18, r * 1.18, 0, 40))
    L.over(cols[2], m3 * mask)
    m2 = L.mask(ellipse(c[0], c[1], r, r, 0, 40))
    L.over(cols[1], m2 * mask)
    m1 = L.mask(ellipse(c[0], c[1], r * 0.62, r * 0.62, 0, 32))
    L.over(cols[0], m1 * mask)
    hl = L.mask(ellipse(c[0] - r * 0.2, c[1] - r * 0.22, r * 0.18, r * 0.13, -0.6, 16))
    L.over(np.array([1, 1, 1], np.float32), cv2.GaussianBlur(hl, (0, 0), 0.8 * SS) * mask * 0.95)
    L.mat[..., 0] = np.maximum(L.mat[..., 0], (m3 - m2).clip(0, 1) * irid * mask)


def paint_wing(L, outline_pts, root, margin_idx, pat, rng, kind, evo=False):
    m = L.mask(outline_pts)
    xs, ys = L.grid()
    r = np.hypot(xs - root[0], ys - root[1])
    rmax = r[m > 0.5].max()
    rn = np.clip(r / rmax, 0, 1)
    de = ndimage.distance_transform_edt(m > 0.5).astype(np.float32) / SS
    # gradiente basal -> disco -> borda
    t1 = smoothstep(0.08, 0.45, rn)[..., None]
    t2 = smoothstep(0.5, 0.92, rn)[..., None]
    col = mix(mix(pat['basal'], pat['disc'], t1), pat['outer'], t2)
    L.over(col, m)
    # banda marginal escura
    band = smoothstep(26, 12, de) * smoothstep(0.35, 0.6, rn)
    L.over(pat['margin'], band * m)
    # manchas submarginais ao longo da borda externa
    outer = _resample(outline_pts[margin_idx[0]:margin_idx[1]], 12 if kind == 'fw' else 9)
    cen = np.mean(outline_pts, axis=0)
    for i, p in enumerate(outer[1:-1]):
        d = cen - p
        d /= np.linalg.norm(d) + 1e-9
        c = p + d * 13
        rr = 4.5 if i % 2 == 0 else 3.4
        sm = L.mask(ellipse(c[0], c[1], rr * 1.25, rr, math.atan2(d[1], d[0]), 16))
        L.over(pat['spot'], sm * m * 0.95)
        L.mat[..., 1] = np.maximum(L.mat[..., 1], sm * pat['emit'])
    # nervuras radiais
    tips = _resample(outline_pts[margin_idx[0]:margin_idx[1]], 8)
    for tip in tips:
        mid = np.asarray(root) + (tip - np.asarray(root)) * 0.5 + rng.normal(0, 4, 2)
        line(L, [root, mid, tip], 2.0, pat['vein'], 0.75, clip_mask=m, height=0.7)
    # célula discal
    dc = np.asarray(root) + (np.mean(tips, axis=0) - np.asarray(root)) * 0.42
    line(L, ellipse(dc[0], dc[1], rmax * 0.13, rmax * 0.07, math.atan2(dc[1] - root[1], dc[0] - root[0]), 20),
         1.8, pat['vein'], 0.7, closed=True, clip_mask=m)
    if pat.get('flames'):
        # chamas: pinceladas alongadas do disco para fora
        for _ in range(26):
            a = rng.uniform(0, 1)
            p0 = np.asarray(root) + (tips[int(a * (len(tips) - 1))] - np.asarray(root)) * rng.uniform(0.35, 0.55)
            p1 = p0 + (p0 - np.asarray(root)) * rng.uniform(0.25, 0.45)
            fl = tapered_path([p0, (p0 + p1) / 2 + rng.normal(0, 3, 2), p1], [3, 7, 1])
            fm = L.mask(fl)
            L.over(rgb('#ffd27a'), fm * m * 0.7)
            L.mat[..., 1] = np.maximum(L.mat[..., 1], fm * 0.8)
    # ocelos
    if kind == 'hw' and pat['eyespot_hw'] > 0:
        c = np.asarray(root) + (np.mean(tips[3:7], axis=0) - np.asarray(root)) * 0.66
        _eyespot(L, c, 30 * pat['eyespot_hw'] + 10, pat['eye'], rng, m, pat['irid'])
    if kind == 'hw' and pat['eyespot_hw'] == 0:
        c = np.asarray(root) + (np.mean(tips[3:6], axis=0) - np.asarray(root)) * 0.74
        _eyespot(L, c, 11, pat['eye'], rng, m, pat['irid'])
    if kind == 'fw' and pat.get('eyespot_fw'):
        c = np.asarray(root) + (tips[1] - np.asarray(root)) * 0.78
        _eyespot(L, c, 15, pat['eye'], rng, m, pat['irid'])
    # textura de escamas
    strokes(L, m, rng, 1600, length=(4, 9), width=(1.2, 2.4), angle='radial', center=root, alpha=(0.12, 0.3),
            value=(0.9, 1.15))
    repaint(L, m, rng, brushes=(5, 3, 1.7), length=2.0, alpha=0.75, jitter_v=0.07)
    # volume suave (asas são quase planas; leve ondulação nas nervuras)
    h = dome(m, 0.18)
    L.hgt = np.maximum(L.hgt, h * m)
    L.mat[..., 0] = np.maximum(L.mat[..., 0], m * pat['irid'] * smoothstep(0.15, 0.7, rn))
    L.mat[..., 2] = np.maximum(L.mat[..., 2], m * (0.25 + 0.4 * pat['irid']))
    # pelos perto da raiz
    strokes(L, m * smoothstep(0.22, 0.05, rn), rng, 260, length=(5, 11), width=(1, 1.8), angle='radial', center=root,
            alpha=(0.3, 0.6), color=FUR)
    grain(L, rng, 0.04)
    outline(L, pat['margin'] * 0.6, 2.2, inner_dark=0.15)


def fw_shape(cx):
    return [(cx - 12, 330), (cx - 60, 290), (cx - 140, 222), (cx - 240, 162), (cx - 340, 128), (cx - 405, 128),
            (cx - 420, 170), (cx - 408, 250), (cx - 372, 330), (cx - 322, 388), (cx - 244, 420), (cx - 150, 404),
            (cx - 70, 372), (cx - 22, 352)]


def hw_shape(cx, evo=False):
    pts = [(cx - 12, 372), (cx - 70, 380), (cx - 170, 402), (cx - 258, 444), (cx - 322, 512), (cx - 338, 590),
           (cx - 308, 660), (cx - 250, 700)]
    if evo:  # caudas (rabo-de-andorinha)
        pts += [(cx - 226, 720), (cx - 214, 790), (cx - 196, 812), (cx - 186, 770), (cx - 178, 708)]
    pts += [(cx - 140, 680), (cx - 82, 630), (cx - 40, 552), (cx - 18, 462), (cx - 10, 410)]
    return pts


def build_costas(outdir, seed=21):
    rig = Rig('borboleta_costas', (1000, 900), (500, 870), ppu=640.0, seed=seed)
    rng = rig.rng
    cx = 500

    # corpo: tórax (osso raiz), cabeça, abdômen
    th = ellipse(cx, 362, 27, 42, 0, 36)
    T = Layer('thorax', bbox(th), pad=16, parent=None, pivot=(cx, 380), z=30)
    m = T.mask(th)
    paint_volume(T, m, BODY, k=0.9, gloss=0.2, ao=0.5, spec=None)
    strokes(T, m, rng, 500, length=(5, 10), width=(1.2, 2.2), angle='radial', center=(cx, 362), alpha=(0.35, 0.7),
            color=lambda x, y, r: mix(FUR, BODY['mid'], r.random() * 0.7))
    hairs(T, th, rng, 140, (4, 9), 0.9, FUR, (0.4, 0.8))
    outline(T, OUT, 1.8)
    rig.add(T)

    hd = ellipse(cx, 314, 21, 19, 0, 30)
    Hd = Layer('head', bbox(hd), pad=12, parent='thorax', pivot=(cx, 330), z=31)
    mh = Hd.mask(hd)
    paint_volume(Hd, mh, BODY, k=0.9, gloss=0.3, ao=0.5)
    strokes(Hd, mh, rng, 160, length=(3, 7), width=(1, 2), alpha=(0.3, 0.6), color=FUR)
    for s in (-1, 1):
        compound_eye(Hd, cx + s * 15, 312, 9, 10, rng, rgb('#3c3a20'), facet=2.0, pupil=False)
    outline(Hd, OUT, 1.6)
    rig.add(Hd)

    ab = tapered_path([(cx, 396), (cx, 470), (cx, 545), (cx, 610)], [44, 40, 28, 10])
    A = Layer('abdomen', bbox(ab), pad=12, parent='thorax', pivot=(cx, 400), z=29)
    ma = A.mask(ab)
    paint_volume(A, ma, BODY, k=0.9, gloss=0.25, ao=0.5)
    segment_bands(A, ma, [430, 462, 494, 526, 558, 588], cx, 24, BODY['dark'], 0.7, curve=5, thickness=2)
    strokes(A, ma, rng, 300, length=(4, 9), width=(1, 2), angle=math.pi / 2, alpha=(0.25, 0.5),
            color=lambda x, y, r: mix(FUR, BODY['mid'], 0.5 + r.random() * 0.5))
    outline(A, OUT, 1.6)
    rig.add(A)

    for s, nm in ((-1, 'antenna_l'), (1, 'antenna_r')):
        antenna_beads(rig, nm, (cx + s * 8, 300), (cx + s * 74, 168), 14, 1.6, 1.6, BODY, 28, 'head', club=3,
                      club_scale=2.6, curve=s * 10)

    # asas: padrão padrão (aurora) + variantes
    specs = [('forewing', fw_shape, 20, 2, 7), ('hindwing', hw_shape, 18, 1, 8)]
    for wname, shape_fn, zb, m0, m1 in specs:
        for side in ('l', 'r'):
            def make(pattern, evo=False):
                pts = shape_fn(cx, evo) if wname == 'hindwing' else shape_fn(cx)
                poly = spline(pts, closed=True, steps=10)
                n_ctrl = len(pts)
                margin_idx = (int(m0 / n_ctrl * len(poly)), int((m1 + (5 if evo and wname == 'hindwing' else 0))
                                                                 / n_ctrl * len(poly)))
                root = (cx - 14, 340) if wname == 'forewing' else (cx - 14, 392)
                if side == 'r':
                    poly = mirror(poly, cx)[::-1]
                    root = (2 * cx - root[0], root[1])
                L = Layer(f'{wname}_{side}', bbox(poly), pad=14, parent='thorax', pivot=root,
                          z=zb if side == 'l' else zb + 1, sheen=0.55, iridescence=0.8)
                paint_wing(L, poly, root, margin_idx, PATTERNS[pattern], rng, 'fw' if wname == 'forewing' else 'hw')
                return L
            rig.add(make('aurora'))
            for pat in ('brasa', 'veu', 'miragem'):
                rig.add_variant(pat, make(pat))
            if wname == 'hindwing':
                for pat in ('aurora', 'brasa', 'veu', 'miragem'):
                    rig.add_variant(pat + '_evo', make(pat, evo=True))
    return rig.export(outdir)

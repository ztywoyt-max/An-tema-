"""Blocos anatômicos reutilizáveis: patas segmentadas, antenas, asas membranosas, segmentos."""
from __future__ import annotations

import math

import numpy as np

from painter import (SS, Layer, bbox, capsule, dots, ellipse, hairs, highlight_strokes, jitter, line, mix,
                     outline, paint_volume, repaint, spline, strokes, tapered_path, grain)


def leg(rig, name, coxa, knee, ankle, foot, r=(9, 6, 5), pal=None, z=0, parent='thorax', spines=0,
        hair_color=None, outline_color=None, claw=True, tarsi=4, rng=None, tibia_flat=False, meta_lower=None,
        spec=None):
    """Pata em duas partes: superior (coxa+fêmur fusiforme) e inferior (tíbia + tarsos). Retorna (upper, lower)."""
    rng = rng or rig.rng
    oc = outline_color if outline_color is not None else pal['dark'] * 0.45
    spec = spec if spec is not None else mix(pal['light'], np.ones(3), 0.6)
    coxa, knee, ankle, foot = [np.asarray(p, float) for p in (coxa, knee, ankle, foot)]
    mid = (coxa + knee) / 2 + np.array([0, -r[0] * 0.15])
    fem = tapered_path([coxa, coxa + (knee - coxa) * 0.35, mid + (knee - coxa) * 0.1, knee],
                       [r[0] * 2.0, r[0] * 2.35, r[0] * 2.0, r[1] * 1.9])
    coxa_blob = ellipse(coxa[0], coxa[1], r[0] * 1.3, r[0] * 1.1, 0, 24)
    up = Layer(f'{name}_upper', bbox(fem, coxa_blob), pad=10, parent=parent, pivot=tuple(coxa), z=z)
    m = np.maximum(up.mask(fem), up.mask(coxa_blob))
    paint_volume(up, m, pal, k=1.0, gloss=0.7, ao=0.5, env=0.6, spec=spec, shininess=14)
    repaint(up, m, rng, brushes=(4, 2.4, 1.5), length=2.2)
    if hair_color is not None:
        hairs(up, fem, rng, 16, (3, 7), 0.7, hair_color, (0.35, 0.7))
    outline(up, oc, 2.0)
    grain(up, rng, 0.04)

    d_t = ankle - knee
    ang = math.atan2(d_t[1], d_t[0])
    if tibia_flat:
        tib = tapered_path([knee, knee + d_t * 0.5, ankle], [r[1] * 1.7, r[1] * 2.1, r[2] * 3.0])
    else:
        tib = tapered_path([knee, knee + d_t * 0.5, ankle], [r[1] * 1.8, r[1] * 1.6, r[2] * 1.7])
    tars = []
    d = foot - ankle
    for i in range(tarsi):
        t0, t1 = i / tarsi, (i + 0.85) / tarsi
        rr = r[2] * (0.62 - 0.25 * i / tarsi)
        tars.append(capsule(ankle + d * t0, ankle + d * t1, rr, rr * 0.8, 6))
    knee_blob = ellipse(knee[0], knee[1], r[1] * 1.1, r[1] * 1.1, 0, 20)
    allp = [tib, knee_blob] + tars
    lo = Layer(f'{name}_lower', bbox(*allp, pad=8), pad=12, parent=up.name, pivot=tuple(knee), z=z + 1,
               **(meta_lower or {}))
    m2 = np.maximum(lo.mask(tib), lo.mask(knee_blob))
    paint_volume(lo, m2, pal, k=1.0, gloss=0.7, ao=0.5, env=0.6, spec=spec, shininess=14)
    for tp in tars:
        paint_volume(lo, lo.mask(tp), pal, k=1.0, gloss=0.55, ao=0.4, spec=spec, shininess=10)
    repaint(lo, m2, rng, brushes=(3.5, 2.2, 1.4), length=2.2)
    if spines:
        nrm = np.array([-math.sin(ang), math.cos(ang)])
        for i in range(spines):
            t = 0.3 + 0.65 * i / max(1, spines - 1)
            b = knee + d_t * t
            wloc = (r[1] * 1.7 + (r[2] * 3.0 - r[1] * 1.7) * t) * 0.5 if tibia_flat else r[1]
            p0 = b + nrm * wloc * 0.7
            p1 = b + nrm * (wloc + 7 + rng.uniform(0, 4)) + d_t * 0.05
            tooth = tapered_path([p0, (p0 + p1) / 2, p1], [6, 3.5, 0.8])
            mt = lo.mask(tooth)
            paint_volume(lo, mt, pal, k=1.0, gloss=0.6, spec=spec)
        # espora apical
        sp = tapered_path([ankle - nrm * 2, ankle - nrm * 8 + d_t * 0.08, ankle - nrm * 12 + d_t * 0.2], [5, 3, 0.6])
        paint_volume(lo, lo.mask(sp), pal, k=1.0, gloss=0.6, spec=spec)
    if claw:
        dd = d / (np.linalg.norm(d) + 1e-9)
        nn = np.array([-dd[1], dd[0]])
        for s in (-1, 1):
            line(lo, [foot - dd * 2, foot + dd * 5 + nn * s * 3, foot + dd * 7 + nn * s * 6], 1.8, pal['dark'] * 0.6, 0.95)
    if hair_color is not None:
        hairs(lo, tib, rng, 20, (3, 8), 0.7, hair_color, (0.35, 0.75))
    outline(lo, oc, 2.0)
    grain(lo, rng, 0.04)
    rig.add(up)
    rig.add(lo)
    return up, lo


def antenna_beads(rig, name, base, tip, n, r0, r1, pal, z, parent, club=0, club_scale=1.8, curve=0.0,
                  rng=None, lamellate=False):
    """Antena segmentada (contas), com clava opcional nas últimas `club` contas."""
    rng = rng or rig.rng
    base, tip = np.asarray(base, float), np.asarray(tip, float)
    d = tip - base
    nrm = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9)
    centers, radii = [], []
    for i in range(n):
        t = i / max(1, n - 1)
        c = base + d * t + nrm * math.sin(t * math.pi) * curve
        rr = r0 + (r1 - r0) * t
        if club and i >= n - club:
            rr *= club_scale
        centers.append(c)
        radii.append(rr)
    shapes = [ellipse(c[0], c[1], rr, rr * (0.75 if lamellate else 0.9), math.atan2(d[1], d[0]), 16)
              for c, rr in zip(centers, radii)]
    L = Layer(name, bbox(*shapes), pad=8, parent=parent, pivot=base, z=z)
    stalk = np.array(centers)
    line(L, stalk, max(1.5, r0 * 0.9), pal['dark'], 1.0)
    for sh in shapes:
        m = L.mask(sh)
        paint_volume(L, m, pal, k=1.0, gloss=0.55, ao=0.5)
    outline(L, pal['dark'] * 0.4, 1.4)
    rig.add(L)
    return L


def filament_antenna(rig, name, pts, w0, w1, pal, z, parent, rng=None, segments=12):
    rng = rng or rig.rng
    poly = tapered_path(pts, [w0, (w0 + w1) / 2, w1])
    L = Layer(name, bbox(poly), pad=8, parent=parent, pivot=pts[0], z=z)
    m = L.mask(poly)
    paint_volume(L, m, pal, k=1.0, gloss=0.5, ao=0.4)
    c = spline(pts, closed=False, steps=10)
    for i in range(1, segments):
        p = c[int(i / segments * (len(c) - 1))]
        L.hgt -= 0  # anel sutil
        dots(L, m, rng, 0, positions=[tuple(p)], radius=(w0 * 0.25, w0 * 0.35), color=pal['dark'], alpha=(0.4, 0.5),
             height=-0.4)
    outline(L, pal['dark'] * 0.4, 1.2)
    rig.add(L)
    return L


def membrane_wing(rig, name, outline_pts, root, veins, pal, z, parent, rng=None, opacity=0.62, irid=0.8,
                  tint_edge=None, cells=True, translucent=True):
    """Asa membranosa translúcida com nervuras e película iridescente."""
    rng = rng or rig.rng
    W = Layer(name, bbox(outline_pts), pad=10, parent=parent, pivot=root, z=z, translucent=translucent,
              opacity=opacity)
    m = W.mask(outline_pts)
    xs, ys = W.grid()
    dist = np.hypot(xs - root[0], ys - root[1])
    t = np.clip(dist / (dist[m > 0.5].max() + 1e-6), 0, 1)
    col = mix(pal['mid'], tint_edge if tint_edge is not None else pal['light'], t[..., None])
    W.over(col, m * 0.85)
    # película fina: faixas de cor suaves
    film = (np.sin(dist * 0.045 + ys * 0.01) * 0.5 + 0.5)[..., None]
    W.tint(mix(np.array([0.55, 0.9, 0.85]), np.array([0.95, 0.75, 0.95]), film), 0.18 * m)
    for v in veins:
        line(W, v['pts'], v.get('w', 1.6), pal['dark'], v.get('a', 0.85), height=0.8)
    if cells:
        strokes(W, m, rng, 160, length=(10, 26), width=(2, 5), angle='radial', center=root, alpha=(0.04, 0.12),
                value=(1.0, 1.25))
    W.a = np.where(m > 0.01, np.maximum(W.a, m * 0.85), W.a)
    W.mat[..., 0] = np.maximum(W.mat[..., 0], m * irid)
    W.mat[..., 2] = np.maximum(W.mat[..., 2], m * 0.6)
    W.hgt += m * 1.0 * SS
    outline(W, pal['dark'], 1.3, inner_dark=0.4)
    rig.add(W)
    return W


def segment_bands(layer, mask, centers_y, cx, width, color, alpha=0.5, curve=10.0, rng=None, thickness=2.5):
    """Sulcos entre segmentos do abdômen."""
    for y in centers_y:
        pts = [(cx - width, y - curve * 0.2), (cx - width * 0.5, y + curve * 0.6), (cx, y + curve),
               (cx + width * 0.5, y + curve * 0.6), (cx + width, y - curve * 0.2)]
        line(layer, pts, thickness, color, alpha, clip_mask=mask, height=-1.6)

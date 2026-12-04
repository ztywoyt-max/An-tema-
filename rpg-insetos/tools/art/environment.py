"""Kit de cenário pintado do Bosque Âmbar: cartões (props) com normal map e texturas de chão contínuas.

Cada prop é exportado como um "rig" de uma parte (rig.json + main.png/_n/_m), lido no Godot por
PaintedProp3D. A escala é de inseto: uma folha de capim é uma árvore; uma bolota é uma casa.
"""
from __future__ import annotations

import math
import os

import cv2
import numpy as np

from scipy import ndimage

from painter import (SS, Layer, Rig, _save_png, bbox, dome, dots, ellipse, grain, line, mix, noise2d,
                     normals_from_height, outline, paint_volume, repaint, rgb, smoothstep, spline, strokes,
                     tapered_path, jitter)

# Paleta do Bosque Âmbar
P_DARK = rgb('#59402E')
P_AMBER = rgb('#9B703A')
P_GOLD = rgb('#D9B856')
P_CREAM = rgb('#E6D9A1')
P_OLIVE = rgb('#78834A')
OUT_ENV = rgb('#2a1c12')

GRASS = {'dark': rgb('#3c4a26'), 'mid': rgb('#7f8c4c'), 'light': rgb('#e0d590'), 'bounce': rgb('#b08848')}
GRASS_DRY = {'dark': rgb('#5a4426'), 'mid': rgb('#b08c4a'), 'light': rgb('#f0dc98'), 'bounce': rgb('#b08848')}
LEAF_DRY = {'dark': rgb('#4a2a16'), 'mid': rgb('#a8642c'), 'light': rgb('#f2c46a'), 'bounce': rgb('#c08040')}
BARK = {'dark': rgb('#2e2018'), 'mid': rgb('#6e5440'), 'light': rgb('#c8a880'), 'bounce': rgb('#a07850')}
CAP = {'dark': rgb('#5a2412'), 'mid': rgb('#c0602a'), 'light': rgb('#ffc072'), 'rim': rgb('#ffe0a0'), 'bounce': rgb('#c07040')}
STEM = {'dark': rgb('#7a6a50'), 'mid': rgb('#e0d2ae'), 'light': rgb('#fff6dc'), 'bounce': rgb('#c8a870')}
STONE = {'dark': rgb('#3a3430'), 'mid': rgb('#8a7c6c'), 'light': rgb('#e0d4bc'), 'bounce': rgb('#a08060')}
MOSS = {'dark': rgb('#2e3a1a'), 'mid': rgb('#6a7a34'), 'light': rgb('#c8d070')}
ACORN = {'dark': rgb('#4a2a10'), 'mid': rgb('#a86a28'), 'light': rgb('#f4c070'), 'rim': rgb('#ffe2a8'), 'bounce': rgb('#c08040')}
ACORN_CAP = {'dark': rgb('#3a2a1a'), 'mid': rgb('#7a6040'), 'light': rgb('#d0b080')}
WOOD = {'dark': rgb('#3a2414'), 'mid': rgb('#7a5030'), 'light': rgb('#d0a070')}
WINDOW = {'dark': rgb('#a05010'), 'mid': rgb('#ffb040'), 'light': rgb('#fff0b0')}


def prop(name, size, origin, ppu, seed, painter, outdir, **meta):
    """Cria um prop de uma parte: painter(L, rng) pinta a camada 'main'."""
    rig = Rig(name, size, origin, ppu=ppu, seed=seed)
    L = Layer('main', (0, 0, size[0], size[1]), pad=0, parent=None, pivot=origin, z=0, **meta)
    painter(L, rig.rng)
    rig.add(L)
    return rig.export(os.path.join(outdir, name), occlusion=False)


def bark_texture(L, m, rng, pal, horizontal=False, density=1.0):
    """Fissuras de casca: linhas longas irregulares (acumuladas numa só passada)."""
    H, W = m.shape
    n = int(60 * density * (W * H) / (SS * SS * 400000) + 20)
    ys, xs = np.nonzero(m > 0.6)
    if len(xs) == 0:
        return
    acc = np.zeros((H, W), np.uint8)
    for _ in range(n):
        i = rng.integers(0, len(xs))
        x0, y0 = float(xs[i]), float(ys[i])
        ln = rng.uniform(40, 140) * SS
        pts = []
        for k in range(6):
            t = k / 5
            if horizontal:
                pts.append((x0 + t * ln, y0 + rng.normal(0, 3 * SS)))
            else:
                pts.append((x0 + rng.normal(0, 3 * SS), y0 + t * ln))
        th = max(1, int(round(rng.uniform(1.6, 3.4) * SS)))
        poly = np.round(np.array(pts) * 16).astype(np.int32)
        cv2.polylines(acc, [poly], False, 255, th, cv2.LINE_AA, shift=4)
    a = acc.astype(np.float32) / 255.0 * 0.55 * m
    L.over(pal['dark'] * 0.7, a)
    L.hgt -= cv2.GaussianBlur(a, (0, 0), SS) * 1.2 * SS


# ------------------------------------------------------------------ capim (árvore do mundo inseto)
def capim(outdir, name, seed, height=1700, lean=0.18, dry=0.4, width=120):
    W, H = 640, height + 40

    def paint(L, rng):
        base = (W * 0.5, H - 10)
        pts = []
        for k in range(9):
            t = k / 8
            x = base[0] + math.sin(t * 1.4) * lean * height * t + rng.normal(0, 4)
            y = base[1] - t * height
            pts.append((x, y))
        widths = [width * (1 - 0.85 * (k / 8) ** 1.6) + 3 for k in range(9)]
        widths[-1] = 2
        poly = tapered_path(pts, widths, steps=14, caps=False)
        m = L.mask(poly)
        xs, ys = L.grid()
        t = np.clip((base[1] - ys) / height, 0, 1)
        h = dome(m, 0.35)
        paint_volume(L, m, GRASS, k=0.35, gloss=0.25, ao=0.35, h_override=h, bounce=0.4)
        # seca da ponta para baixo
        L.tint(GRASS_DRY['mid'], m * smoothstep(1 - dry, 1.0, t) * 0.8)
        # nervura central + paralelas
        line(L, pts, 3.0, mix(GRASS['light'], P_CREAM, 0.5), 0.6, clip_mask=m, height=1.2)
        for off in (-0.55, -0.28, 0.28, 0.55):
            vp = [(p[0] + off * w * 0.5, p[1]) for p, w in zip(pts, widths)]
            line(L, vp[:-1], 1.2, GRASS['dark'], 0.3, clip_mask=m, height=-0.4)
        strokes(L, m, rng, 900, length=(18, 40), width=(2, 4), angle=lambda x, y: -math.pi / 2, alpha=(0.15, 0.35))
        repaint(L, m, rng, brushes=(7, 4, 2.2), length=3.2, alpha=0.7, angle_bias=math.pi / 2)
        # pontos de orvalho e pólen
        dots(L, m, rng, 26, radius=(2, 5), color=rgb('#fff8e0'), alpha=(0.4, 0.8), height=2.0)
        outline(L, mix(OUT_ENV, GRASS['dark'], 0.4), 2.2)
        grain(L, rng, 0.045)
    return prop(name, (W, H), (W * 0.5, H - 10), 150.0, seed, paint, outdir, sheen=0.35, translucency=0.45)


# ------------------------------------------------------------------ folha seca caída (decalque no chão)
def folha_seca(outdir, name, seed, lobes=5, curl=0.35, hue=0.0):
    W, H = 1000, 640

    def paint(L, rng):
        cx, cy = W * 0.5, H * 0.5
        pts = []
        n = 80
        for k in range(n):
            a = 2 * math.pi * k / n
            r = 1.0 + 0.16 * math.sin(a * lobes * 2) * (abs(math.sin(a)) ** 0.5)
            px = cx + math.cos(a) * 440 * r
            py = cy + math.sin(a) * 250 * r * (1.0 - 0.25 * math.cos(a))
            pts.append((px + rng.normal(0, 2), py + rng.normal(0, 2)))
        pts = np.array(pts)
        m = L.mask(pts)
        xs, ys = L.grid()
        # altura: bordas enroladas para cima, nervura central baixa
        d = dome(m, 0.6)
        dn = d / (d.max() + 1e-6)
        edge_up = (1 - dn) ** 2 * curl * 60 * SS
        mid = np.exp(-((ys - cy) / 18.0) ** 2) * 6 * SS
        h = (edge_up + 4 * SS - mid) * m
        pal = {k: v for k, v in LEAF_DRY.items()}
        if hue:
            pal = {k: np.clip(v * np.array([1 + hue, 1 + hue * 0.3, 1 - hue]), 0, 1) for k, v in pal.items()}
        paint_volume(L, m, pal, k=0.6, gloss=0.2, ao=0.3, h_override=h, bounce=0.2)
        # manchas de seca/umidade
        nz = noise2d(m.shape, rng, scale=70 * SS, octaves=4)
        L.tint(rgb('#5a3018'), m * np.clip(nz * 1.4, 0, 1) * 0.5)
        L.tint(rgb('#f0c060'), m * np.clip(-nz * 1.4, 0, 1) * 0.35)
        # nervuras
        line(L, [(cx - 470, cy + 4), (cx - 200, cy), (cx + 200, cy - 2), (cx + 440, cy)], 5.0, P_CREAM * 0.9, 0.7,
             clip_mask=m, height=2.0)
        for k in range(7):
            x0 = cx - 330 + k * 105
            for s in (-1, 1):
                vp = [(x0, cy), (x0 + 60, cy + s * 90), (x0 + 110, cy + s * 190)]
                line(L, vp, 2.4, P_CREAM * 0.85, 0.5, clip_mask=m, height=1.2)
        # mordidas/furos
        for _ in range(rng.integers(1, 4)):
            hx, hy = cx + rng.uniform(-300, 300), cy + rng.uniform(-150, 150)
            hole = L.mask(ellipse(hx, hy, rng.uniform(12, 36), rng.uniform(10, 26), rng.uniform(0, 3), 24, 0.3, rng))
            L.a = L.a * (1 - hole)
            m = m * (1 - hole)
        strokes(L, m, rng, 1400, length=(10, 26), width=(2, 4), alpha=(0.15, 0.35))
        repaint(L, m, rng, brushes=(8, 4.5, 2.4), length=2.6, alpha=0.7)
        outline(L, OUT_ENV, 2.4)
        grain(L, rng, 0.05)
    return prop(name, (W, H), (W * 0.5, H * 0.5), 200.0, seed, paint, outdir, sheen=0.25, translucency=0.25)


# ------------------------------------------------------------------ cogumelo
def cogumelo(outdir, name, seed, cap_w=380, stem_h=520, spots=True, glow=0.0, cap_pal=CAP):
    W, H = cap_w * 2 + 120, stem_h + cap_w + 80

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        # caule
        stem = tapered_path([(cx, by), (cx - 6, by - stem_h * 0.5), (cx + 4, by - stem_h)],
                            [cap_w * 0.42, cap_w * 0.34, cap_w * 0.3], caps=False)
        ms = L.mask(stem)
        paint_volume(L, ms, STEM, k=0.7, gloss=0.2, ao=0.45, bounce=0.5)
        strokes(L, ms, rng, 500, length=(20, 50), width=(2, 4), angle=lambda x, y: -math.pi / 2, alpha=(0.15, 0.3))
        # anel (ânulo)
        ring = L.mask(ellipse(cx, by - stem_h * 0.72, cap_w * 0.24, 22, 0, 30))
        paint_volume(L, ring * 1.0, STEM, k=0.8, ao=0.5)
        # lamelas (parte de baixo do chapéu)
        gills = L.mask(ellipse(cx, by - stem_h - 10, cap_w * 0.96, 60, 0, 60))
        paint_volume(L, gills, {'dark': rgb('#4a3020'), 'mid': rgb('#a07a54'), 'light': rgb('#e0c49a')}, k=0.5, ao=0.5)
        for k in range(48):
            a = math.pi * (k / 47)
            x = cx - math.cos(a) * cap_w * 0.92
            line(L, [(cx, by - stem_h - 8), (x, by - stem_h + 10 + math.sin(a) * 30)], 1.3, rgb('#4a3020'), 0.45,
                 clip_mask=gills)
        # chapéu
        capp = []
        for k in range(41):
            t = k / 40
            a = math.pi * t
            x = cx - math.cos(a) * cap_w
            y = by - stem_h - 20 - math.sin(a) ** 0.8 * cap_w * 0.78
            capp.append((x, y))
        capp += [(cx + cap_w * 0.98, by - stem_h + 10), (cx, by - stem_h + 30), (cx - cap_w * 0.98, by - stem_h + 10)]
        mc = L.mask(capp)
        paint_volume(L, mc, cap_pal, k=0.85, gloss=0.55, ao=0.35, env=0.25, spec=rgb('#fff4d8'), shininess=10, bounce=0.3)
        if spots:
            placed = []
            for _ in range(60):
                if len(placed) >= 11:
                    break
                u = rng.uniform(-0.82, 0.82)
                v = rng.uniform(0.18, 0.85) * math.sqrt(max(0.0, 1 - u * u))
                sx, sy = cx + u * cap_w, by - stem_h - 20 - v * cap_w * 0.78
                r = rng.uniform(14, 30) * (1 - 0.35 * abs(u))
                if any(math.hypot(sx - px, sy - py) < (r + pr) * 1.6 for px, py, pr in placed):
                    continue
                placed.append((sx, sy, r))
                # pinta achatada pela curvatura do chapéu (mais estreita nas bordas)
                sp = L.mask(spline(ellipse(sx, sy, r * (1 - 0.45 * abs(u)), r * 0.7, u * 0.5, 9, 0.12, rng), closed=True, steps=8))
                paint_volume(L, sp * mc, STEM, k=0.9, gloss=0.3, ao=0.15, height_scale=1.15, emit=glow)
        strokes(L, mc, rng, 900, length=(14, 34), width=(2, 5), alpha=(0.15, 0.35))
        repaint(L, np.clip(ms + mc + gills, 0, 1), rng, brushes=(8, 4.5, 2.4), length=2.4, alpha=0.7)
        outline(L, OUT_ENV, 2.6)
        grain(L, rng, 0.045)
    return prop(name, (W, H), (W * 0.5, H - 20), 160.0, seed, paint, outdir, sheen=0.5,
                emission=1.2 if glow else 0.0, emission_color=[0.7, 1.0, 0.6])


# ------------------------------------------------------------------ pedra (rochedo)
def pedra(outdir, name, seed, w=620, h=420):
    W, H = w + 80, h + 60

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        # silhueta de seixo: poucos pontos de controle suavizados por spline, base achatada no chão
        ctrl = []
        n = 9
        for k in range(n):
            a = math.pi + math.pi * k / (n - 1)
            r = 1.0 + rng.uniform(-0.07, 0.07)
            ctrl.append((cx + math.cos(a) * w * 0.5 * r, by - 8 + math.sin(a) * h * 0.95 * r))
        ctrl.append((cx + w * 0.47, by))
        ctrl.append((cx - w * 0.47, by))
        pts = spline(ctrl, closed=True, steps=12)
        pts = np.array([(x, min(y, by)) for x, y in pts])
        m = L.mask(pts)
        hgt = paint_volume(L, m, STONE, k=0.8, gloss=0.25, ao=0.5, bounce=0.35)
        nz = noise2d(m.shape, rng, scale=40 * SS, octaves=4)
        L.tint(rgb('#5a4a3c'), m * np.clip(nz, 0, 1) * 0.4)
        # facetas: planos levemente mais claros no topo (pedra lascada)
        for _ in range(3):
            fx, fy = cx + rng.uniform(-0.3, 0.3) * w, by - h * rng.uniform(0.55, 0.85)
            facet = L.mask(spline(ellipse(fx, fy, rng.uniform(60, 120), rng.uniform(30, 60), rng.uniform(-0.4, 0.4), 8,
                                          0.12, rng), closed=True, steps=8))
            L.tint(STONE['light'], facet * m * 0.25)
        # musgo no topo
        xs, ys = L.grid()
        top = m * smoothstep(by - h * 0.45, by - h * 0.95, ys) * np.clip(0.6 + nz * 1.5, 0, 1)
        paint_volume(L, (top > 0.35).astype(np.float32) * m, MOSS, k=0.9, ao=0.2, h_override=hgt * 1.04)
        dots(L, top, rng, 300, radius=(1.5, 3), color=rgb('#d8e080'), alpha=(0.3, 0.7), height=1.0)
        strokes(L, m, rng, 600, length=(10, 24), width=(2, 4), alpha=(0.15, 0.3))
        repaint(L, m, rng, brushes=(7, 4, 2.2), length=2.0, alpha=0.75)
        outline(L, OUT_ENV, 2.4)
        grain(L, rng, 0.05)
    return prop(name, (W, H), (W * 0.5, H - 20), 200.0, seed, paint, outdir, sheen=0.3)


# ------------------------------------------------------------------ graveto (tronco caído)
def graveto(outdir, name, seed):
    W, H = 1500, 420

    def paint(L, rng):
        by = H - 30
        main = tapered_path([(40, by - 90), (500, by - 110), (1000, by - 100), (1440, by - 120)], [150, 140, 130, 110],
                            caps=True)
        m = L.mask(main)
        paint_volume(L, m, BARK, k=0.6, gloss=0.15, ao=0.5, bounce=0.4)
        bark_texture(L, m, rng, BARK, horizontal=True, density=1.4)
        br = tapered_path([(700, by - 150), (780, by - 260), (860, by - 330)], [50, 32, 10])
        mb = L.mask(br)
        paint_volume(L, mb, BARK, k=0.7, ao=0.4)
        # ponta quebrada (madeira clara)
        end = L.mask(ellipse(1440, by - 120, 30, 55, 0.1, 30))
        paint_volume(L, end, {'dark': rgb('#8a6a40'), 'mid': rgb('#d8b078'), 'light': rgb('#fff0c8')}, k=0.6)
        for r in (12, 24, 38):
            line(L, ellipse(1440, by - 120, r * 0.55, r, 0.1, 24), 1.4, rgb('#8a6a40'), 0.5, closed=True, clip_mask=end)
        allm = np.clip(m + mb + end, 0, 1)
        strokes(L, allm, rng, 800, length=(20, 50), width=(2, 4), angle=0.0, alpha=(0.15, 0.3))
        repaint(L, allm, rng, brushes=(7, 4, 2.2), length=3.0, alpha=0.7, angle_bias=0.0)
        outline(L, OUT_ENV, 2.6)
        grain(L, rng, 0.05)
    return prop(name, (W, H), (W * 0.5, H - 30), 200.0, seed, paint, outdir, sheen=0.2)


# ------------------------------------------------------------------ raiz em arco
def raiz(outdir, name, seed):
    W, H = 1900, 1000

    def paint(L, rng):
        by = H - 20
        pts = [(80, by), (260, by - 420), (700, by - 820), (1200, by - 800), (1620, by - 360), (1820, by)]
        root = tapered_path(pts, [260, 220, 180, 170, 190, 230], steps=16, caps=False)
        m = L.mask(root)
        paint_volume(L, m, BARK, k=0.55, gloss=0.2, ao=0.5, bounce=0.45)
        bark_texture(L, m, rng, BARK, horizontal=False, density=2.4)
        nz = noise2d(m.shape, rng, scale=60 * SS, octaves=3)
        xs, ys = L.grid()
        moss = m * np.clip(nz * 2.0, 0, 1) * smoothstep(by - 300, by - 820, ys)
        paint_volume(L, (moss > 0.3).astype(np.float32) * m, MOSS, k=0.9, ao=0.2)
        # radicelas
        for _ in range(9):
            x0 = rng.uniform(300, 1600)
            y0 = by - rng.uniform(200, 700)
            fine = tapered_path([(x0, y0), (x0 + rng.normal(0, 40), y0 + 140), (x0 + rng.normal(0, 60), y0 + 280)],
                                [16, 9, 2])
            paint_volume(L, L.mask(fine), BARK, k=0.8, ao=0.3)
        allm = np.clip(L.a, 0, 1)
        strokes(L, allm, rng, 1400, length=(20, 50), width=(2, 5), alpha=(0.15, 0.3))
        repaint(L, allm, rng, brushes=(9, 5, 2.6), length=2.8, alpha=0.7)
        outline(L, OUT_ENV, 3.0)
        grain(L, rng, 0.05)
    return prop(name, (W, H), (W * 0.5, H - 20), 160.0, seed, paint, outdir, sheen=0.25)


# ------------------------------------------------------------------ flor alta
def flor(outdir, name, seed, petal=rgb('#f6efd8'), center=rgb('#e8a830'), height=1500):
    W, H = 900, height + 80

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        top = (cx + 40, by - height + 260)
        st = tapered_path([(cx, by), (cx + 20, by - height * 0.5), top], [44, 34, 26], caps=False)
        ms = L.mask(st)
        paint_volume(L, ms, GRASS, k=0.6, ao=0.4)
        # folha no caule
        lf = spline([(cx + 10, by - 380), (cx + 160, by - 520), (cx + 300, by - 560), (cx + 170, by - 470)])
        paint_volume(L, L.mask(lf), GRASS, k=0.5, ao=0.3)
        # pétalas
        for k in range(16):
            a = 2 * math.pi * k / 16 + rng.normal(0, 0.05)
            r0, r1 = 70, 250 + rng.normal(0, 15)
            p0 = (top[0] + math.cos(a) * r0, top[1] + math.sin(a) * r0 * 0.6)
            p1 = (top[0] + math.cos(a) * r1, top[1] + math.sin(a) * r1 * 0.6)
            pp = tapered_path([p0, ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2), p1], [30, 46, 26])
            paint_volume(L, L.mask(pp), {'dark': petal * 0.6, 'mid': petal * 0.9, 'light': np.minimum(petal * 1.08, 1)},
                         k=0.5, ao=0.35, gloss=0.2)
        cm = L.mask(ellipse(top[0], top[1], 92, 62, 0, 40))
        paint_volume(L, cm, {'dark': center * 0.45, 'mid': center, 'light': mix(center, np.ones(3), 0.5)}, k=0.9, ao=0.4)
        dots(L, cm, rng, 260, radius=(2, 4), color=center * 0.5, alpha=(0.3, 0.6), height=1.5)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm, rng, brushes=(7, 4, 2.2), length=2.4, alpha=0.7)
        outline(L, OUT_ENV, 2.4)
        grain(L, rng, 0.045)
    return prop(name, (W, H), (W * 0.5, H - 20), 160.0, seed, paint, outdir, sheen=0.3, translucency=0.35)


# ------------------------------------------------------------------ trevo
def trevo(outdir, name, seed):
    W, H = 1100, 1300

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        st = tapered_path([(cx, by), (cx - 10, by - 500), (cx + 10, by - 760)], [40, 32, 26], caps=False)
        paint_volume(L, L.mask(st), GRASS, k=0.6, ao=0.4)
        hub = (cx + 10, by - 760)
        for ang in (-150, -30, 90):
            a = math.radians(ang)
            d = np.array([math.cos(a), math.sin(a) * 0.55])
            c = np.array(hub) + d * 230
            heart = []
            for k in range(50):
                t = 2 * math.pi * k / 50
                x = 16 * math.sin(t) ** 3
                y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
                heart.append((x, y))
            heart = np.array(heart) * 14
            rot = a + math.pi / 2
            R = np.array([[math.cos(rot), -math.sin(rot)], [math.sin(rot), math.cos(rot)]])
            hp = heart @ R.T
            hp[:, 1] *= 0.6
            hp += c
            m = L.mask(hp)
            paint_volume(L, m, GRASS, k=0.5, gloss=0.3, ao=0.35)
            # mancha clara em "V" típica do trevo
            vm = L.mask(np.array([c - d * 120, c + R @ np.array([-90, 40]) * np.array([1, 0.6]),
                                  c + R @ np.array([90, 40]) * np.array([1, 0.6])]))
            L.tint(rgb('#e8ecc0'), vm * m * 0.35)
            line(L, [hub, tuple(c + d * 120)], 2.0, GRASS['light'], 0.5, clip_mask=m, height=1)
        allm = np.clip(L.a, 0, 1)
        strokes(L, allm, rng, 900, length=(12, 30), width=(2, 4), alpha=(0.15, 0.3))
        repaint(L, allm, rng, brushes=(7, 4, 2.2), length=2.4, alpha=0.7)
        outline(L, mix(OUT_ENV, GRASS['dark'], 0.4), 2.4)
        grain(L, rng, 0.045)
    return prop(name, (W, H), (W * 0.5, H - 20), 160.0, seed, paint, outdir, sheen=0.35, translucency=0.4)


# ------------------------------------------------------------------ casa de bolota
def casa_bolota(outdir, name, seed, door_side=0):
    W, H = 900, 1150

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        body = spline([(cx - 330, by - 520), (cx - 320, by - 240), (cx - 200, by - 40), (cx, by), (cx + 200, by - 40),
                       (cx + 320, by - 240), (cx + 330, by - 520), (cx, by - 560)])
        mb = L.mask(body)
        paint_volume(L, mb, ACORN, k=0.85, gloss=0.6, ao=0.4, env=0.3, spec=rgb('#fff0d0'), shininess=12)
        strokes(L, mb, rng, 700, length=(20, 50), width=(2, 4), angle=lambda x, y: -math.pi / 2, alpha=(0.12, 0.28))
        # chapéu escamoso
        cap = spline([(cx - 370, by - 500), (cx - 340, by - 640), (cx - 200, by - 760), (cx, by - 790), (cx + 200, by - 760),
                      (cx + 340, by - 640), (cx + 370, by - 500), (cx, by - 470)])
        mc = L.mask(cap)
        paint_volume(L, mc, ACORN_CAP, k=0.8, gloss=0.2, ao=0.45)
        for row in range(6):
            y = by - 520 - row * 45
            for k in range(-8, 9):
                x = cx + k * 42 + (row % 2) * 21
                sc = L.mask(ellipse(x, y, 24, 18, 0, 16))
                paint_volume(L, sc * mc, ACORN_CAP, k=0.9, ao=0.5, height_scale=1.1)
        stalk = tapered_path([(cx, by - 780), (cx + 14, by - 870), (cx + 44, by - 920)], [40, 30, 22])
        paint_volume(L, L.mask(stalk), WOOD, k=0.8, ao=0.4)
        # porta em arco
        dx = cx + (door_side * 120)
        door = spline([(dx - 70, by - 40), (dx - 72, by - 200), (dx - 40, by - 260), (dx, by - 272), (dx + 40, by - 260),
                       (dx + 72, by - 200), (dx + 70, by - 40)])
        md = L.mask(door)
        paint_volume(L, md, WOOD, k=0.5, ao=0.5)
        for k in range(-2, 3):
            line(L, [(dx + k * 28, by - 40), (dx + k * 28, by - 262 + abs(k) * 18)], 2.4, WOOD['dark'], 0.6, clip_mask=md)
        dots(L, md, rng, 1, positions=[(dx + 46, by - 150)], radius=(6, 6), color=rgb('#f0c060'), alpha=(1, 1), height=2)
        line(L, door[:-1], 5.0, rgb('#3a2010'), 0.7, height=1.5)
        # janela redonda iluminada
        wx, wy = cx - 150 + door_side * 30, by - 380
        win = L.mask(ellipse(wx, wy, 52, 52, 0, 32))
        paint_volume(L, win, WINDOW, k=0.4, emit=1.0, ao=0.1, gloss=0.6)
        line(L, ellipse(wx, wy, 54, 54, 0, 32), 7, rgb('#4a2a10'), 0.9, closed=True, height=2)
        line(L, [(wx - 50, wy), (wx + 50, wy)], 4, rgb('#4a2a10'), 0.9, clip_mask=win)
        line(L, [(wx, wy - 50), (wx, wy + 50)], 4, rgb('#4a2a10'), 0.9, clip_mask=win)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm * (1 - win), rng, brushes=(7, 4, 2.2), length=2.4, alpha=0.7)
        outline(L, OUT_ENV, 2.8)
        grain(L, rng, 0.04)
    return prop(name, (W, H), (W * 0.5, H - 20), 170.0, seed, paint, outdir, sheen=0.6, emission=2.2,
                emission_color=[1.0, 0.7, 0.35])


# ------------------------------------------------------------------ casa-cogumelo (salão da anciã)
def casa_cogumelo(outdir, name, seed):
    W, H = 1300, 1500

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        stem = spline([(cx - 250, by), (cx - 230, by - 300), (cx - 200, by - 640), (cx + 200, by - 640),
                       (cx + 230, by - 300), (cx + 250, by)])
        ms = L.mask(stem)
        paint_volume(L, ms, STEM, k=0.8, gloss=0.2, ao=0.45, bounce=0.5)
        strokes(L, ms, rng, 700, length=(20, 60), width=(2, 4), angle=lambda x, y: -math.pi / 2, alpha=(0.12, 0.3))
        # porta dupla
        door = spline([(cx - 100, by - 10), (cx - 104, by - 220), (cx - 60, by - 300), (cx, by - 318), (cx + 60, by - 300),
                       (cx + 104, by - 220), (cx + 100, by - 10)])
        md = L.mask(door)
        paint_volume(L, md, WOOD, k=0.5, ao=0.5)
        line(L, [(cx, by - 10), (cx, by - 318)], 3, WOOD['dark'], 0.8, clip_mask=md)
        line(L, door[:-1], 6.0, rgb('#3a2010'), 0.8, height=1.5)
        for wx, wy in ((cx - 150, by - 470), (cx + 150, by - 470)):
            win = L.mask(spline([(wx - 40, wy + 50), (wx - 42, wy - 20), (wx, wy - 60), (wx + 42, wy - 20), (wx + 40, wy + 50)]))
            paint_volume(L, win, WINDOW, k=0.4, emit=1.0, ao=0.1)
            line(L, [(wx, wy - 60), (wx, wy + 50)], 3.4, rgb('#4a2a10'), 0.9, clip_mask=win)
        # chapéu
        capp = []
        for k in range(41):
            a = math.pi * k / 40
            capp.append((cx - math.cos(a) * 600, by - 600 - math.sin(a) ** 0.75 * 560))
        capp += [(cx + 590, by - 590), (cx, by - 560), (cx - 590, by - 590)]
        mc = L.mask(capp)
        paint_volume(L, mc, {'dark': rgb('#4a1e10'), 'mid': rgb('#a8482a'), 'light': rgb('#f0a060'),
                             'rim': rgb('#ffe0a0'), 'bounce': rgb('#c07040')}, k=0.85, gloss=0.5, ao=0.35, env=0.2,
                      spec=rgb('#fff0d8'), shininess=10)
        for _ in range(14):
            sx = cx + rng.uniform(-0.75, 0.75) * 600
            sy = by - 600 - rng.uniform(0.2, 0.8) * 520
            sp = L.mask(ellipse(sx, sy, rng.uniform(24, 46), rng.uniform(16, 30), 0, 24, 0.2, rng))
            paint_volume(L, sp * mc, STEM, k=0.9, ao=0.2)
        # chaminé e janelinha no chapéu
        ch = L.mask(spline([(cx + 220, by - 1000), (cx + 220, by - 1130), (cx + 290, by - 1130), (cx + 290, by - 980)]))
        paint_volume(L, ch, STONE, k=0.6, ao=0.4)
        win2 = L.mask(ellipse(cx - 160, by - 860, 50, 40, 0, 30))
        paint_volume(L, win2, WINDOW, k=0.4, emit=1.0, ao=0.1)
        line(L, ellipse(cx - 160, by - 860, 52, 42, 0, 30), 6, rgb('#4a2a10'), 0.9, closed=True, height=2)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm, rng, brushes=(8, 4.5, 2.4), length=2.4, alpha=0.65)
        outline(L, OUT_ENV, 3.0)
        grain(L, rng, 0.04)
    return prop(name, (W, H), (W * 0.5, H - 20), 150.0, seed, paint, outdir, sheen=0.5, emission=2.2,
                emission_color=[1.0, 0.72, 0.35])


# ------------------------------------------------------------------ lanterna (semente luminosa)
def lanterna(outdir, name, seed):
    W, H = 360, 980

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        st = tapered_path([(cx, by), (cx - 10, by - 500), (cx + 30, by - 780), (cx + 90, by - 820)], [26, 20, 14, 10],
                          caps=False)
        paint_volume(L, L.mask(st), WOOD, k=0.6, ao=0.4)
        line(L, [(cx + 90, by - 820), (cx + 96, by - 740)], 2.0, rgb('#e8e0d0'), 0.9)
        orb = L.mask(ellipse(cx + 96, by - 680, 62, 72, 0, 36))
        paint_volume(L, orb, {'dark': rgb('#c07010'), 'mid': rgb('#ffc040'), 'light': rgb('#fff8d0')}, k=0.7, emit=1.0,
                     gloss=0.8, ao=0.1)
        for k in range(5):
            a = -0.9 + k * 0.45
            line(L, [(cx + 96, by - 752), (cx + 96 + math.sin(a) * 60, by - 680), (cx + 96, by - 610)], 1.6,
                 rgb('#a05010'), 0.5, clip_mask=orb)
        allm = np.clip(L.a, 0, 1)
        outline(L, OUT_ENV, 2.0)
        grain(L, rng, 0.03)
    return prop(name, (W, H), (W * 0.5, H - 20), 160.0, seed, paint, outdir, sheen=0.6, emission=3.0,
                emission_color=[1.0, 0.75, 0.35])


# ------------------------------------------------------------------ baú de noz
def bau_noz(outdir, name, seed, aberto=False):
    W, H = 560, 520

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        lower = spline([(cx - 220, by - 170), (cx - 200, by - 60), (cx, by), (cx + 200, by - 60), (cx + 220, by - 170),
                        (cx, by - 150)])
        ml = L.mask(lower)
        NUT = {'dark': rgb('#3a2414'), 'mid': rgb('#8a5a30'), 'light': rgb('#e0a868'), 'bounce': rgb('#b07840')}
        paint_volume(L, ml, NUT, k=0.8, gloss=0.4, ao=0.45)
        for k in range(8):
            x0 = cx - 180 + k * 52
            line(L, [(x0, by - 160), (x0 + rng.normal(0, 8), by - 90), (x0 + rng.normal(0, 10), by - 30)], 3.0,
                 NUT['dark'], 0.5, clip_mask=ml, height=-1.5)
        if aberto:
            inside = L.mask(ellipse(cx, by - 165, 210, 50, 0, 40))
            paint_volume(L, inside, {'dark': rgb('#1a0e06'), 'mid': rgb('#3a2414'), 'light': rgb('#6a4424')}, k=0.4)
            glow = L.mask(ellipse(cx, by - 175, 120, 30, 0, 30))
            paint_volume(L, glow * inside, WINDOW, k=0.5, emit=1.0)
            lid = spline([(cx - 230, by - 200), (cx - 210, by - 330), (cx, by - 400), (cx + 210, by - 330), (cx + 230, by - 200),
                          (cx, by - 230)])
        else:
            lid = spline([(cx - 230, by - 160), (cx - 210, by - 280), (cx, by - 330), (cx + 210, by - 280), (cx + 230, by - 160),
                          (cx, by - 140)])
        mlid = L.mask(lid)
        paint_volume(L, mlid, NUT, k=0.85, gloss=0.45, ao=0.4, spec=rgb('#fff0d0'), shininess=14)
        for k in range(7):
            x0 = cx - 160 + k * 54
            line(L, [(x0, by - 170), (x0 + rng.normal(0, 8), by - 250), (x0 + rng.normal(0, 6), by - 300)], 3.0,
                 NUT['dark'], 0.5, clip_mask=mlid, height=-1.5)
        # fecho de seda
        if not aberto:
            clasp = L.mask(ellipse(cx, by - 160, 26, 22, 0, 20))
            paint_volume(L, clasp, {'dark': rgb('#a08060'), 'mid': rgb('#f0e8d0'), 'light': rgb('#ffffff')}, k=0.7)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm, rng, brushes=(6, 3.5, 2), length=2.2, alpha=0.7)
        outline(L, OUT_ENV, 2.4)
        grain(L, rng, 0.04)
    return prop(name, (W, H), (W * 0.5, H - 20), 220.0, seed, paint, outdir, sheen=0.5,
                emission=2.0 if aberto else 0.0, emission_color=[1.0, 0.75, 0.35])


# ------------------------------------------------------------------ flor de descanso (ponto de salvamento)
def flor_descanso(outdir, name, seed):
    W, H = 760, 980

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        for ang in (-60, -25, 25, 60):
            a = math.radians(ang)
            lf = tapered_path([(cx, by), (cx + math.sin(a) * 160, by - 120), (cx + math.sin(a) * 300, by - 200)], [40, 70, 6])
            paint_volume(L, L.mask(lf), GRASS, k=0.5, ao=0.35)
        st = tapered_path([(cx, by), (cx + 8, by - 300), (cx, by - 470)], [34, 28, 22], caps=False)
        paint_volume(L, L.mask(st), GRASS, k=0.6, ao=0.4)
        top = (cx, by - 600)
        for k in range(7):
            a = -math.pi / 2 + (k - 3) * 0.36
            p0 = (top[0], top[1] + 120)
            p1 = (top[0] + math.cos(a) * 270, top[1] + math.sin(a) * 250 + 120)
            pet = tapered_path([p0, ((p0[0] + p1[0]) / 2 + math.cos(a) * 30, (p0[1] + p1[1]) / 2), p1], [40, 120, 30])
            pm = L.mask(pet)
            paint_volume(L, pm, {'dark': rgb('#8a4060'), 'mid': rgb('#f0a0b8'), 'light': rgb('#fff0f4')}, k=0.55, ao=0.35,
                         emit=0.25, gloss=0.3)
        core = L.mask(ellipse(top[0], top[1] + 60, 70, 60, 0, 30))
        paint_volume(L, core, {'dark': rgb('#d08010'), 'mid': rgb('#ffd060'), 'light': rgb('#fffbe0')}, k=0.7, emit=1.0)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm * (1 - core), rng, brushes=(6, 3.5, 2), length=2.2, alpha=0.65)
        outline(L, OUT_ENV, 2.2)
        grain(L, rng, 0.035)
    return prop(name, (W, H), (W * 0.5, H - 20), 170.0, seed, paint, outdir, sheen=0.4, emission=2.6,
                emission_color=[1.0, 0.8, 0.5], translucency=0.4)


# ------------------------------------------------------------------ obstáculos de exploração
def casca_parede(outdir, name, seed):
    W, H = 1000, 820

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        pts = [(60, by), (40, by - 400), (120, by - 700), (380, by - 780), (700, by - 760), (920, by - 640), (960, by - 300),
               (940, by)]
        m = L.mask(spline(pts))
        paint_volume(L, m, BARK, k=0.5, gloss=0.15, ao=0.5, bounce=0.4)
        bark_texture(L, m, rng, BARK, horizontal=False, density=3.0)
        # rachaduras (indicam que pode ser derrubada)
        for _ in range(3):
            x0 = rng.uniform(300, 700)
            crack = [(x0, by - 720)]
            for k in range(6):
                crack.append((crack[-1][0] + rng.normal(0, 40), crack[-1][1] + 110))
            line(L, crack, 6.0, rgb('#120a06'), 0.85, clip_mask=m, height=-3)
            line(L, [(p[0] + 4, p[1]) for p in crack], 2.0, rgb('#e0b070'), 0.5, clip_mask=m)
        allm = np.clip(L.a, 0, 1)
        repaint(L, allm, rng, brushes=(8, 4.5, 2.4), length=3.0, alpha=0.7)
        outline(L, OUT_ENV, 2.8)
        grain(L, rng, 0.05)
    return prop(name, (W, H), (W * 0.5, H - 20), 180.0, seed, paint, outdir, sheen=0.2)


def capinzal(outdir, name, seed):
    W, H = 1100, 1000

    def paint(L, rng):
        by = H - 20
        for k in range(26):
            x0 = rng.uniform(80, W - 80)
            hgt = rng.uniform(500, 900)
            lean = rng.normal(0, 0.25)
            pts = [(x0, by), (x0 + lean * hgt * 0.4, by - hgt * 0.5), (x0 + lean * hgt, by - hgt)]
            bl = tapered_path(pts, [rng.uniform(30, 50), rng.uniform(22, 36), 2], caps=False)
            mm = L.mask(bl)
            pal = GRASS if rng.random() < 0.6 else GRASS_DRY
            paint_volume(L, mm, pal, k=0.4, ao=0.35, gloss=0.2)
            line(L, pts, 1.6, pal['light'], 0.45, clip_mask=mm)
        allm = np.clip(L.a, 0, 1)
        strokes(L, allm, rng, 900, length=(20, 50), width=(2, 4), angle=lambda x, y: -math.pi / 2, alpha=(0.15, 0.3))
        outline(L, mix(OUT_ENV, GRASS['dark'], 0.4), 2.0)
        grain(L, rng, 0.045)
    return prop(name, (W, H), (W * 0.5, H - 20), 170.0, seed, paint, outdir, sheen=0.3, translucency=0.4)


def teia(outdir, name, seed):
    W, H = 1000, 1000

    def paint(L, rng):
        cx, cy = W * 0.5, H * 0.45
        silk = rgb('#f4f0e6')
        spokes = 14
        ends = []
        for k in range(spokes):
            a = 2 * math.pi * k / spokes + rng.normal(0, 0.05)
            r = rng.uniform(400, 470)
            ends.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
            line(L, [(cx, cy), ends[-1]], 2.4, silk, 0.85, height=1.0)
        for ring_i in range(1, 15):
            rr = ring_i * 30
            pts = []
            for k in range(spokes + 1):
                a = 2 * math.pi * (k % spokes) / spokes
                pts.append((cx + math.cos(a) * rr * rng.uniform(0.95, 1.05), cy + math.sin(a) * rr * rng.uniform(0.95, 1.05)))
            line(L, pts, 1.6, silk, 0.75, height=0.8)
        dots(L, np.clip(L.a * 4, 0, 1), rng, 120, radius=(2, 4), color=rgb('#ffffff'), alpha=(0.6, 1.0), height=2)
        # fios de ancoragem até o chão
        line(L, [(cx - 300, cy + 300), (cx - 360, H - 20)], 2.0, silk, 0.7)
        line(L, [(cx + 320, cy + 280), (cx + 380, H - 20)], 2.0, silk, 0.7)
        L.mat[..., 2] = np.maximum(L.mat[..., 2], L.a * 0.8)
    return prop(name, (W, H), (W * 0.5, H - 20), 170.0, seed, paint, outdir, sheen=0.9, translucency=0.6, iridescence=0.3)


def pena_chao(outdir, name, seed):
    W, H = 1300, 520

    def paint(L, rng):
        by = H - 40
        shaft = [(60, by - 30), (500, by - 120), (900, by - 200), (1240, by - 300)]
        vane_top = []
        vane_bot = []
        for k in range(30):
            t = k / 29
            x = 60 + t * 1180
            y = by - 30 - t * 270
            w = math.sin(min(t * 1.15, 1) * math.pi) * 150 + 10
            vane_top.append((x + 20, y - w))
            vane_bot.append((x - 10, y + w * 0.7))
        vane = np.array(vane_top + vane_bot[::-1])
        m = L.mask(spline(vane[::2]))
        paint_volume(L, m, {'dark': rgb('#2a1e14'), 'mid': rgb('#6e5a3a'), 'light': rgb('#c8ae80')}, k=0.4, ao=0.35)
        for k in range(90):
            t = k / 89
            x = 60 + t * 1180
            y = by - 30 - t * 270
            line(L, [(x, y), (x - 50, y - 120)], 1.4, rgb('#2a1e14'), 0.35, clip_mask=m)
            line(L, [(x, y), (x - 40, y + 90)], 1.4, rgb('#2a1e14'), 0.35, clip_mask=m)
        line(L, shaft, 7.0, rgb('#e8dcc0'), 0.95, height=2.5)
        repaint(L, m, rng, brushes=(6, 3.5, 2), length=3.0, alpha=0.6)
        outline(L, OUT_ENV, 2.2)
        grain(L, rng, 0.04)
    return prop(name, (W, H), (W * 0.5, H - 40), 200.0, seed, paint, outdir, sheen=0.4)


def gota_resina(outdir, name, seed):
    W, H = 260, 320

    def paint(L, rng):
        cx, by = W * 0.5, H - 20
        drop = spline([(cx, by - 270), (cx + 40, by - 180), (cx + 90, by - 80), (cx + 70, by - 10), (cx, by),
                       (cx - 70, by - 10), (cx - 90, by - 80), (cx - 40, by - 180)])
        m = L.mask(drop)
        paint_volume(L, m, {'dark': rgb('#8a3a08'), 'mid': rgb('#f0a020'), 'light': rgb('#fff4c0'), 'rim': rgb('#ffffff')},
                     k=0.9, gloss=1.0, emit=0.6, env=0.6, spec=rgb('#ffffff'), shininess=40)
        outline(L, rgb('#4a1a04'), 1.8)
    return prop(name, (W, H), (W * 0.5, H - 20), 240.0, seed, paint, outdir, sheen=1.0, emission=1.6,
                emission_color=[1.0, 0.7, 0.25])


# ------------------------------------------------------------------ fundo pintado (panorama)
def fundo_mata(outdir, name, seed, W=2400, H=1000, sky_top=rgb('#c89a52'), sky_low=rgb('#f2dc9c'),
               far=rgb('#b48a54'), mid=rgb('#7a6034'), near=rgb('#4a3a22')):
    rng = np.random.default_rng(seed)
    ys = np.linspace(0, 1, H)[:, None, None]
    img = np.ones((H, W, 3), np.float32) * mix(sky_top, sky_low, ys ** 1.3)
    # raios de luz
    for k in range(7):
        x0 = rng.uniform(0.1, 0.9) * W
        wdt = rng.uniform(60, 180)
        ray = np.zeros((H, W), np.float32)
        pts = np.array([[x0 - wdt, 0], [x0 + wdt, 0], [x0 + wdt * 3 + 300, H], [x0 - wdt + 300, H]], np.int32)
        cv2.fillPoly(ray, [pts], 1.0)
        ray = cv2.GaussianBlur(ray, (0, 0), 40)
        img = img + (rgb('#fff4cc') - img) * (ray * rng.uniform(0.12, 0.25))[..., None]

    def layer_band(color, count, hmin, hmax, wmin, wmax, base, alpha, kind):
        nonlocal img
        m = np.zeros((H, W), np.float32)
        for _ in range(count):
            x0 = rng.uniform(-100, W + 100)
            hh = rng.uniform(hmin, hmax) * H
            ww = rng.uniform(wmin, wmax)
            if kind == 'capim':
                lean = rng.normal(0, 0.2)
                pts = tapered_path([(x0, base * H), (x0 + lean * hh * 0.5, base * H - hh * 0.5),
                                    (x0 + lean * hh, base * H - hh)], [ww, ww * 0.7, 2], caps=False)
            else:
                pts = np.array([[x0 - ww, base * H], [x0 - ww * 0.8, base * H - hh], [x0 + ww * 0.8, base * H - hh],
                                [x0 + ww, base * H]])
            poly = np.round(np.asarray(pts) * 4).astype(np.int32)
            m8 = np.zeros((H, W), np.uint8)
            cv2.fillPoly(m8, [poly], 255, lineType=cv2.LINE_AA, shift=2)
            m = np.maximum(m, m8.astype(np.float32) / 255.0)
        m[int(base * H):, :] = 1.0
        nz = noise2d((H, W), rng, scale=90, octaves=3)
        col = color * (1 + nz[..., None] * 0.12)
        m = cv2.GaussianBlur(m, (0, 0), 1.2)
        img = img * (1 - m[..., None] * alpha) + col * (m[..., None] * alpha)

    layer_band(far, 14, 0.5, 0.95, 40, 110, 0.78, 0.55, 'tronco')
    layer_band(mix(far, mid, 0.5), 40, 0.3, 0.7, 12, 30, 0.84, 0.7, 'capim')
    layer_band(mid, 30, 0.25, 0.55, 14, 34, 0.9, 0.85, 'capim')
    layer_band(near, 26, 0.12, 0.3, 16, 40, 0.97, 0.95, 'capim')
    # névoa quente no horizonte
    haze = np.exp(-((ys[..., 0] - 0.8) / 0.12) ** 2)
    img = img + (sky_low - img) * (haze[..., None] * 0.35)
    # pinceladas de pintura
    for _ in range(9000):
        x, y = rng.integers(0, W), rng.integers(0, H)
        c = img[y, x] * rng.uniform(0.93, 1.07)
        ln = rng.uniform(8, 26)
        ang = rng.normal(-math.pi / 2, 0.3)
        p1 = (int(x + math.cos(ang) * ln), int(y + math.sin(ang) * ln))
        cv2.line(img, (int(x), int(y)), p1, tuple(float(v) for v in np.clip(c, 0, 1)), int(rng.integers(2, 5)), cv2.LINE_AA)
    img = cv2.GaussianBlur(img, (0, 0), 0.8)
    os.makedirs(outdir, exist_ok=True)
    _save_png(os.path.join(outdir, f'{name}.png'), np.clip(img, 0, 1))


# ------------------------------------------------------------------ texturas de chão contínuas (1024²)
def _tile_noise(N, rng, scale, octaves=4):
    """Ruído fBm periódico (contínuo nas bordas)."""
    acc = np.zeros((N, N), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        f = max(2, int(round(N / scale * (2 ** o))))
        g = rng.uniform(-1, 1, (f, f)).astype(np.float32)
        big = cv2.resize(np.tile(g, (3, 3)), (N * 3, N * 3), interpolation=cv2.INTER_CUBIC)[N:2 * N, N:2 * N]
        acc += big * amp
        tot += amp
        amp *= 0.5
    return acc / tot


class _WrapCanvas:
    """Tela N×N em que cada carimbo dá a volta nas bordas (textura sem emenda)."""

    def __init__(self, N):
        self.N = N
        self.rgb = np.zeros((N, N, 3), np.float32)
        self.h = np.zeros((N, N), np.float32)

    def stamp(self, x0, y0, prgb, pa, ph=None, hmode='max'):
        hh, ww = pa.shape
        rows = (np.arange(y0, y0 + hh) % self.N)
        cols = (np.arange(x0, x0 + ww) % self.N)
        ix = np.ix_(rows, cols)
        a = pa[..., None]
        self.rgb[ix] = self.rgb[ix] * (1 - a) + prgb * a
        if ph is not None:
            if hmode == 'max':
                self.h[ix] = np.maximum(self.h[ix] * (1 - pa * 0.6), ph)
            else:
                self.h[ix] = self.h[ix] + ph

    def shape_patch(self, draw, x, y, r):
        """Desenha numa máscara local de raio r em volta de (x,y); devolve (x0,y0,mask)."""
        r = int(math.ceil(r)) + 3
        m = np.zeros((2 * r, 2 * r), np.uint8)
        draw(m, r, r)
        return int(x) - r, int(y) - r, m.astype(np.float32) / 255.0


def terreno(outdir, name, seed, kind='serapilheira', N=1024):
    rng = np.random.default_rng(seed)
    C = _WrapCanvas(N)
    base = {'serapilheira': (rgb('#4a3426'), rgb('#86664a')), 'musgo': (rgb('#34401c'), rgb('#76863a')),
            'trilha': (rgb('#76583c'), rgb('#b8946a'))}[kind]
    nz = _tile_noise(N, rng, N / 5, 5)
    C.rgb[:] = mix(base[0], base[1], np.clip(0.5 + nz[..., None] * 0.9, 0, 1))
    C.h[:] = nz * 4

    def leaf(cx, cy, ln, wd, ang, col, height):
        def draw(m, ox, oy):
            pts = cv2.ellipse2Poly((ox, oy), (int(ln), int(wd)), int(math.degrees(ang)), 0, 360, 8)
            pts = pts.astype(np.float64)
            # ponta afilada: desloca pontos pela direção do eixo
            cv2.fillPoly(m, [np.round(pts).astype(np.int32)], 255, lineType=cv2.LINE_AA)
        x0, y0, m = C.shape_patch(draw, cx, cy, ln)
        d = ndimage.distance_transform_edt(m > 0.5).astype(np.float32)
        hm = np.sqrt(np.clip(d / (d.max() + 1e-6), 0, 1)) * height
        shade = (0.82 + 0.3 * np.clip(d / (d.max() + 1e-6), 0, 1))[..., None]
        prgb = np.broadcast_to(col, m.shape + (3,)) * shade
        # nervura central
        vm = np.zeros(m.shape, np.uint8)
        r = m.shape[0] // 2
        cv2.line(vm, (int(r - math.cos(ang) * ln * 0.9), int(r - math.sin(ang) * ln * 0.9)),
                 (int(r + math.cos(ang) * ln * 0.9), int(r + math.sin(ang) * ln * 0.9)), 255, 2, cv2.LINE_AA)
        vm = vm.astype(np.float32) / 255.0 * m
        prgb = prgb * (1 - vm[..., None] * 0.45)
        C.stamp(x0, y0, prgb, m, hm + vm * 1.5)

    def pebble(cx, cy, r, col):
        def draw(m, ox, oy):
            pts = ellipse(ox, oy, r, r * rng.uniform(0.6, 0.95), rng.uniform(0, 3), 24, 0.12, rng)
            cv2.fillPoly(m, [np.round(pts).astype(np.int32)], 255, lineType=cv2.LINE_AA)
        x0, y0, m = C.shape_patch(draw, cx, cy, r)
        d = ndimage.distance_transform_edt(m > 0.5).astype(np.float32)
        dn = np.clip(d / (d.max() + 1e-6), 0, 1)
        hm = np.sqrt(dn) * r * 0.9
        # luz vindo de cima-esquerda (coerente com os personagens)
        gy, gx = np.gradient(hm)
        lit = np.clip(0.75 - gx * 0.25 - gy * 0.25, 0.45, 1.25)[..., None]
        C.stamp(x0, y0, col * lit, m, hm)

    def twig(cx, cy, ln, ang, wd, col):
        def draw(m, ox, oy):
            p0 = (int(ox - math.cos(ang) * ln / 2), int(oy - math.sin(ang) * ln / 2))
            p1 = (int(ox + math.cos(ang) * ln / 2), int(oy + math.sin(ang) * ln / 2))
            cv2.line(m, p0, p1, 255, int(wd), cv2.LINE_AA)
        x0, y0, m = C.shape_patch(draw, cx, cy, ln / 2 + wd)
        d = ndimage.distance_transform_edt(m > 0.5).astype(np.float32)
        hm = np.sqrt(np.clip(d / (d.max() + 1e-6), 0, 1)) * wd * 0.8
        C.stamp(x0, y0, np.broadcast_to(col, m.shape + (3,)) * (0.8 + 0.35 * (hm / (hm.max() + 1e-6)))[..., None], m, hm)

    if kind in ('serapilheira', 'trilha'):
        n_leaves = 320 if kind == 'serapilheira' else 46
        for _ in range(n_leaves):
            c = mix(LEAF_DRY['mid'], LEAF_DRY['light'], rng.random() ** 1.5) * rng.uniform(0.55, 1.0)
            if rng.random() < 0.25:
                c = mix(c, P_OLIVE, 0.55)
            if rng.random() < 0.15:
                c = mix(c, rgb('#6a2a18'), 0.5)
            leaf(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(26, 70), rng.uniform(10, 28), rng.uniform(0, math.pi),
                 c, rng.uniform(3, 7))
        for _ in range(26 if kind == 'serapilheira' else 8):
            twig(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(50, 160), rng.uniform(0, math.pi), rng.uniform(4, 8),
                 BARK['mid'] * rng.uniform(0.7, 1.1))
        for _ in range(60 if kind == 'serapilheira' else 220):
            r = rng.uniform(5, 14) if kind == 'trilha' else rng.uniform(3, 7)
            pebble(rng.uniform(0, N), rng.uniform(0, N), r, mix(STONE['mid'], STONE['light'], rng.random()) * rng.uniform(0.7, 1.0))
    if kind == 'musgo':
        for _ in range(int(N * N / 40)):
            x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
            c = mix(MOSS['mid'], MOSS['light'], rng.random() ** 2) * rng.uniform(0.65, 1.1)
            C.rgb[y, x] = c
            C.h[y, x] += 3
        C.rgb[:] = np.stack([_wrap_blur(C.rgb[..., i], 0.7) for i in range(3)], -1)
        C.h[:] = _wrap_blur(C.h, 1.6)
        for _ in range(40):
            pebble(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(3, 6), STONE['mid'])
    # pinceladas gerais (amostra a cor e espalha) — com volta nas bordas
    for _ in range(int(N * N / 120)):
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        c = np.clip(C.rgb[y, x] * rng.uniform(0.9, 1.1), 0, 1)
        ang = rng.uniform(0, math.pi)
        ln = rng.uniform(4, 12)

        def draw(m, ox, oy):
            cv2.line(m, (ox, oy), (int(ox + math.cos(ang) * ln), int(oy + math.sin(ang) * ln)), 255, 3, cv2.LINE_AA)
        x0, y0, m = C.shape_patch(draw, x, y, ln)
        C.stamp(x0, y0, np.broadcast_to(c, m.shape + (3,)), m * rng.uniform(0.3, 0.7))
    # oclusão pintada nas cavidades
    blur = _wrap_blur(C.h, 6)
    cav = np.clip((blur - C.h) * 0.07, 0, 0.35)
    out_rgb = C.rgb * (1 - cav[..., None])
    hb = _wrap_blur(C.h, 1.0)
    gy = (np.roll(hb, -1, 0) - np.roll(hb, 1, 0)) * 0.5
    gx = (np.roll(hb, -1, 1) - np.roll(hb, 1, 1)) * 0.5
    n = np.stack([-gx * 0.9, gy * 0.9, np.ones_like(hb)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    os.makedirs(outdir, exist_ok=True)
    _save_png(os.path.join(outdir, f'{name}.png'), np.clip(out_rgb, 0, 1))
    _save_png(os.path.join(outdir, f'{name}_n.png'), n * 0.5 + 0.5)


def _wrap_blur(a, sigma):
    N = a.shape[0]
    big = np.tile(a, (3, 3))
    big = cv2.GaussianBlur(big, (0, 0), sigma)
    return big[N:2 * N, N:2 * N]

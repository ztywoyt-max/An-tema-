"""Pintor procedural pictórico.

Gera camadas (partes de rig) com:
  - albedo RGBA com pinceladas orientadas, sombreamento suave e contorno orgânico colorido;
  - mapa normal (convenção OpenGL, Y para cima) derivado de um campo de altura;
  - mapa de material RGB (R = iridescência, G = emissão, B = brilho especular).

Todas as coordenadas de desenho são em pixels "1x" do quadro global do personagem;
internamente pintamos em supersampling (SS) e reduzimos no final.
"""
from __future__ import annotations

import json
import math
import os

import cv2
import numpy as np
from scipy import ndimage

SS = 2
LIGHT = np.array([-0.55, -0.68, 0.48], np.float32)
LIGHT /= np.linalg.norm(LIGHT)


# --------------------------------------------------------------------------- cores
def rgb(h: str) -> np.ndarray:
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


def mix(a, b, t):
    return a + (b - a) * t


def jitter(c, rng, dv=0.08, dc=0.025):
    c = np.asarray(c, np.float32)
    return np.clip(c * (1.0 + rng.uniform(-dv, dv)) + rng.normal(0.0, dc, 3), 0.0, 1.0)


def shift_hue(c, deg):
    hsv = cv2.cvtColor(np.asarray(c, np.float32).reshape(1, 1, 3), cv2.COLOR_RGB2HSV)
    hsv[0, 0, 0] = (hsv[0, 0, 0] + deg) % 360.0
    return cv2.cvtColor(hsv, cv2.COLOR_HSV2RGB)[0, 0]


# --------------------------------------------------------------------------- geometria
def spline(pts, closed=True, steps=14):
    """Catmull-Rom passando pelos pontos (forma orgânica)."""
    P = np.asarray(pts, np.float64)
    n = len(P)
    out = []
    count = n if closed else n - 1
    for i in range(count):
        if closed:
            p0, p1, p2, p3 = P[(i - 1) % n], P[i], P[(i + 1) % n], P[(i + 2) % n]
        else:
            p0, p1 = P[max(i - 1, 0)], P[i]
            p2, p3 = P[min(i + 1, n - 1)], P[min(i + 2, n - 1)]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    if not closed:
        out.append(P[-1])
    return np.array(out)


def ellipse(cx, cy, rx, ry, rot=0.0, n=40, wobble=0.0, rng=None):
    a = np.linspace(0, 2 * math.pi, n, endpoint=False)
    r = np.ones(n)
    if wobble and rng is not None:
        r = 1.0 + rng.uniform(-wobble, wobble, n)
    x, y = np.cos(a) * rx * r, np.sin(a) * ry * r
    c, s = math.cos(rot), math.sin(rot)
    return np.stack([cx + x * c - y * s, cy + x * s + y * c], 1)


def capsule(p0, p1, r0, r1, n=10):
    """Segmento afunilado (perna, antena, ferrão)."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = p1 - p0
    L = np.linalg.norm(d) + 1e-9
    ang = math.atan2(d[1], d[0])
    pts = []
    for t in np.linspace(-math.pi / 2, math.pi / 2, n):
        pts.append(p1 + r1 * np.array([math.cos(ang + t), math.sin(ang + t)]))
    for t in np.linspace(math.pi / 2, 3 * math.pi / 2, n):
        pts.append(p0 + r0 * np.array([math.cos(ang + t), math.sin(ang + t)]))
    return np.array(pts)


def tapered_path(points, widths, steps=10, caps=True):
    """Polígono de um traço afunilado ao longo de uma curva (chifre, garra, pena), com pontas arredondadas."""
    c = spline(points, closed=False, steps=steps)
    w = np.interp(np.linspace(0, 1, len(c)), np.linspace(0, 1, len(widths)), widths)
    tang = np.gradient(c, axis=0)
    tang /= np.linalg.norm(tang, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([-tang[:, 1], tang[:, 0]], 1)
    left = c + nrm * w[:, None] * 0.5
    right = c - nrm * w[:, None] * 0.5
    if not caps:
        return np.concatenate([left, right[::-1]], 0)
    def cap(center, t, r, forward):
        a0 = math.atan2(t[1], t[0])
        arc = []
        for k in np.linspace(-math.pi / 2, math.pi / 2, 7)[1:-1]:
            ang = a0 + (k if forward else k + math.pi)
            arc.append(center + r * np.array([math.cos(ang), math.sin(ang)]))
        return np.array(arc).reshape(-1, 2)
    end_cap = cap(c[-1], tang[-1], w[-1] * 0.5, True)[::-1]
    start_cap = cap(c[0], tang[0], w[0] * 0.5, False)[::-1]
    return np.concatenate([left, end_cap, right[::-1], start_cap], 0)


def bbox(*pts_list, pad=0):
    allp = np.concatenate([np.asarray(p, float).reshape(-1, 2) for p in pts_list], 0)
    return (allp[:, 0].min() - pad, allp[:, 1].min() - pad, allp[:, 0].max() + pad, allp[:, 1].max() + pad)


def mirror(pts, cx):
    p = np.asarray(pts, float).copy()
    p[:, 0] = 2 * cx - p[:, 0]
    return p[::-1]


# --------------------------------------------------------------------------- camada
class Layer:
    """Parte de rig pintada (limitada ao seu retângulo)."""

    def __init__(self, name, box, pad=18, parent=None, pivot=(0, 0), z=0, **meta):
        x0, y0, x1, y1 = box
        self.name = name
        self.x0 = int(math.floor(x0 - pad))
        self.y0 = int(math.floor(y0 - pad))
        self.w = int(math.ceil(x1 + pad)) - self.x0
        self.h = int(math.ceil(y1 + pad)) - self.y0
        H, W = self.h * SS, self.w * SS
        self.rgb = np.zeros((H, W, 3), np.float32)
        self.a = np.zeros((H, W), np.float32)
        self.hgt = np.zeros((H, W), np.float32)
        self.mat = np.zeros((H, W, 3), np.float32)
        self.parent = parent
        self.pivot = (float(pivot[0]), float(pivot[1]))
        self.z = z
        self.meta = meta

    # coordenadas globais (1x) -> locais (SS)
    def P(self, pts):
        return (np.asarray(pts, np.float64).reshape(-1, 2) - [self.x0, self.y0]) * SS

    def mask(self, pts):
        m = np.zeros((self.h * SS, self.w * SS), np.uint8)
        poly = np.round(self.P(pts) * 16).astype(np.int32)
        cv2.fillPoly(m, [poly], 255, lineType=cv2.LINE_AA, shift=4)
        return m.astype(np.float32) / 255.0

    def grid(self):
        H, W = self.a.shape
        ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
        return xs / SS + self.x0, ys / SS + self.y0

    def over(self, color, alpha):
        alpha = np.clip(alpha, 0.0, 1.0).astype(np.float32)
        color = np.asarray(color, np.float32)
        if color.ndim == 1:
            color = np.broadcast_to(color, self.rgb.shape)
        out_a = alpha + self.a * (1.0 - alpha)
        safe = np.maximum(out_a, 1e-6)[..., None]
        self.rgb = (color * alpha[..., None] + self.rgb * (self.a * (1.0 - alpha))[..., None]) / safe
        self.a = out_a

    def tint(self, color, amount):
        """Mistura cor dentro do que já foi pintado (sem mudar alfa)."""
        amount = np.clip(amount, 0, 1)[..., None]
        self.rgb = self.rgb * (1 - amount) + np.asarray(color, np.float32) * amount

    def shade(self, factor):
        self.rgb *= np.clip(factor, 0, 4)[..., None]


# --------------------------------------------------------------------------- formas e volumes
def dome(mask, k=0.8, cap=None):
    """Altura (em px SS) de um volume arredondado preenchendo a máscara."""
    d = ndimage.distance_transform_edt(mask > 0.5).astype(np.float32)
    R = float(d.max())
    if R <= 0:
        return d
    if cap is not None:
        R = min(R, cap * SS)
        d = np.minimum(d, R)
    h = np.sqrt(np.clip(d * (2 * R - d), 0, None)) * k
    return cv2.GaussianBlur(h, (0, 0), 1.2 * SS)


def normals_from_height(h, strength=1.0):
    gy, gx = np.gradient(h)
    n = np.stack([-gx * strength, gy * strength, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n


def form_light(h, strength=1.0):
    n = normals_from_height(h, strength)
    # n está em convenção (x direita, y para cima); a luz em convenção de imagem (y para baixo)
    L = np.array([LIGHT[0], -LIGHT[1], LIGHT[2]], np.float32)
    return np.clip(n @ L, 0, 1)


def _n_up(h, strength=1.0):
    """Normais em convenção (x direita, y para cima, z para fora)."""
    return normals_from_height(h, strength)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


SKY = np.array([0.93, 0.95, 0.9], np.float32)
HORIZON = np.array([0.18, 0.16, 0.14], np.float32)
GROUND = np.array([0.42, 0.33, 0.22], np.float32)


def paint_volume(layer, mask, pal, k=0.8, gloss=0.4, irid=0.0, emit=0.0, ao=0.45,
                 cap=None, light_strength=1.0, rim=0.25, height_scale=1.0, env=0.0, spec=None,
                 shininess=24.0, bounce=0.3, cool_shadow=0.25, warm_light=0.15, h_override=None):
    """Volume sombreado em estilo pintado: rampa tonal com temperatura, luz rebatida,
    reflexo de ambiente (quitina metálica) e especular com forma."""
    h = dome(mask, k, cap) if h_override is None else h_override
    n = _n_up(h, light_strength)
    L = np.array([LIGHT[0], -LIGHT[1], LIGHT[2]], np.float32)
    lam = n @ L
    wrap = np.clip((lam + 0.3) / 1.3, 0, 1)
    dark, mid, light = pal['dark'], pal['mid'], pal['light']
    shadow_c = mix(dark, dark * np.array([0.75, 0.9, 1.25], np.float32), cool_shadow)
    light_c = mix(light, light * np.array([1.12, 1.05, 0.85], np.float32), warm_light)
    t1 = smoothstep(0.18, 0.5, wrap)[..., None]
    t2 = smoothstep(0.55, 0.9, wrap)[..., None]
    col = mix(mix(shadow_c, mid, t1), light_c, t2)
    # luz rebatida (do chão) no lado de baixo da forma
    if bounce > 0:
        b = np.clip(-n[..., 1], 0, 1) * (1 - t2[..., 0]) * bounce
        bc = pal.get('bounce', GROUND * 1.2)
        col = col + (np.asarray(bc, np.float32) * mid * 2.2 - col) * (b[..., None] * 0.5)
    edge = 1.0 - np.clip(h / (h.max() + 1e-6), 0, 1)
    col = col * (1.0 - ao * edge[..., None] ** 2.2)
    if 'rim' in pal and rim > 0:
        side = np.clip(n[..., 0] * 0.7 - n[..., 1] * 0.7, 0, 1) * edge ** 1.2
        col = col + (pal['rim'] - col) * (rim * side)[..., None]
    spec_mask = np.zeros_like(h)
    if env > 0:
        # reflexo de ambiente: céu claro em cima, linha de horizonte escura, chão quente embaixo
        ry = 2 * n[..., 2] * n[..., 1]
        sky = smoothstep(0.2, 0.75, ry)[..., None]
        grd = smoothstep(0.05, 0.5, -ry)[..., None]
        envc = mix(mix(HORIZON, SKY, sky), GROUND, grd)
        fres = (0.35 + 0.65 * (1 - np.clip(n[..., 2], 0, 1)) ** 2)[..., None]
        amt = env * fres
        col = col * (1 - amt * 0.6) + envc * mix(mid * 2.0, np.ones(3, np.float32), 0.25) * amt * 0.6
        spec_mask = np.maximum(spec_mask, sky[..., 0] * fres[..., 0] * env)
    if spec is not None:
        Hv = L + np.array([0, 0, 1], np.float32)
        Hv /= np.linalg.norm(Hv)
        s = np.clip(n @ Hv, 0, 1) ** shininess
        s = smoothstep(0.18, 0.9, s)
        col = col + (np.asarray(spec, np.float32) - col) * (s[..., None] * 0.7)
        spec_mask = np.maximum(spec_mask, s)
    layer.over(np.clip(col, 0, 1), mask)
    layer.hgt = np.maximum(layer.hgt, h * height_scale * mask)
    layer.mat[..., 0] = np.maximum(layer.mat[..., 0], irid * mask)
    layer.mat[..., 1] = np.maximum(layer.mat[..., 1], emit * mask)
    layer.mat[..., 2] = np.maximum(layer.mat[..., 2], np.clip(gloss * 0.35 + spec_mask * gloss, 0, 1) * mask)
    return h


def repaint(layer, mask, rng, brushes=(7.0, 4.0, 2.2), length=2.6, alpha=0.85, jitter_v=0.09,
            threshold=0.035, angle_bias=None, keep_edges=True):
    """Repintura por pinceladas em múltiplas escalas (grossas -> finas), orientadas pelas
    isofotas da imagem de referência. Inspirado em Hertzmann (1998)."""
    ref = layer.rgb.copy()
    lum = cv2.GaussianBlur(ref @ np.array([0.3, 0.59, 0.11], np.float32), (0, 0), 2.5 * SS)
    gy, gx = np.gradient(lum)
    canvas_rgb = cv2.GaussianBlur(ref, (0, 0), brushes[0] * SS * 0.5)
    base_a = layer.a.copy()
    layer.rgb = np.where(mask[..., None] > 0.01, canvas_rgb, layer.rgb)
    H, W = mask.shape
    for bi, b in enumerate(brushes):
        step = max(2, int(b * SS * 0.8))
        diff = np.abs(layer.rgb - ref).sum(-1) if bi > 0 else None
        ys = np.arange(step // 2, H, step)
        xs = np.arange(step // 2, W, step)
        pts = [(x + rng.integers(-step // 2, step // 2 + 1), y + rng.integers(-step // 2, step // 2 + 1))
               for y in ys for x in xs]
        rng.shuffle(pts)
        for (x, y) in pts:
            if x < 0 or y < 0 or x >= W or y >= H or mask[y, x] < 0.5:
                continue
            if diff is not None and diff[y, x] < threshold:
                continue
            g = (gx[y, x], gy[y, x])
            if abs(g[0]) + abs(g[1]) < 1e-5:
                ang = rng.uniform(0, math.pi) if angle_bias is None else angle_bias
            else:
                ang = math.atan2(g[1], g[0]) + math.pi / 2
            ang += rng.normal(0, 0.12)
            warm = rng.uniform(-1, 1) * 0.035
            c = ref[y, x] * (1 + rng.uniform(-jitter_v, jitter_v)) + np.array([warm, warm * 0.4, -warm]) \
                + rng.normal(0, 0.012, 3)
            _stamp(layer, float(x), float(y), b * length * rng.uniform(0.7, 1.3), b * rng.uniform(0.8, 1.2),
                   ang, np.clip(c, 0, 1), alpha * rng.uniform(0.75, 1.0), mask)
    layer.a = np.maximum(base_a, layer.a * (mask > 0.01)) if keep_edges else layer.a


def flat_fill(layer, mask, color, height=0.0, gloss=0.1):
    layer.over(color, mask)
    layer.hgt = np.maximum(layer.hgt, height * SS * mask)
    layer.mat[..., 2] = np.maximum(layer.mat[..., 2], gloss * mask)


def gradient_fill(layer, mask, c0, c1, p0, p1, alpha=1.0):
    xs, ys = layer.grid()
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = p1 - p0
    t = ((xs - p0[0]) * d[0] + (ys - p0[1]) * d[1]) / (d @ d + 1e-9)
    t = np.clip(t, 0, 1)[..., None]
    layer.over(mix(np.asarray(c0, np.float32), np.asarray(c1, np.float32), t), mask * alpha)


def radial_fill(layer, mask, c0, c1, center, radius, alpha=1.0, power=1.0):
    xs, ys = layer.grid()
    t = np.clip(np.hypot(xs - center[0], ys - center[1]) / radius, 0, 1) ** power
    layer.over(mix(np.asarray(c0, np.float32), np.asarray(c1, np.float32), t[..., None]), mask * alpha)


# --------------------------------------------------------------------------- pinceladas
def _stamp(layer, cx, cy, length, width, ang, color, alpha, clip_mask=None, soft=True):
    """Pincelada elíptica afunilada, blendada sobre a camada (coordenadas SS)."""
    L = max(1.0, length * SS * 0.5)
    Wd = max(0.6, width * SS * 0.5)
    r = int(math.ceil(max(L, Wd))) + 2
    x0, y0 = int(cx) - r, int(cy) - r
    H, W = layer.a.shape
    if x0 >= W or y0 >= H or x0 + 2 * r < 0 or y0 + 2 * r < 0:
        return
    patch = np.zeros((2 * r + 1, 2 * r + 1), np.uint8)
    cv2.ellipse(patch, ((cx - x0, cy - y0), (2 * L, 2 * Wd), math.degrees(ang)), 255, -1, cv2.LINE_AA)
    pa = patch.astype(np.float32) / 255.0
    if soft:
        pa = cv2.GaussianBlur(pa, (0, 0), 0.6)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(W, x0 + 2 * r + 1), min(H, y0 + 2 * r + 1)
    pa = pa[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] * alpha
    if clip_mask is not None:
        pa = pa * clip_mask[sy0:sy1, sx0:sx1]
    if pa.max() <= 0:
        return
    region_rgb = layer.rgb[sy0:sy1, sx0:sx1]
    region_a = layer.a[sy0:sy1, sx0:sx1]
    out_a = pa + region_a * (1 - pa)
    safe = np.maximum(out_a, 1e-6)[..., None]
    layer.rgb[sy0:sy1, sx0:sx1] = (np.asarray(color, np.float32) * pa[..., None]
                                   + region_rgb * (region_a * (1 - pa))[..., None]) / safe
    layer.a[sy0:sy1, sx0:sx1] = out_a


def strokes(layer, mask, rng, count, length=(6, 16), width=(1.5, 3.5), angle='contour',
            alpha=(0.25, 0.55), color=None, value=(0.88, 1.12), lift=0.0, h=None, center=None,
            clip=True, dc=0.02):
    """Espalha pinceladas dentro da máscara, amostrando a cor já pintada (com variação)."""
    ys, xs = np.nonzero(mask > 0.6)
    if len(xs) == 0:
        return
    if angle == 'contour':
        hh = h if h is not None else dome(mask)
        gy, gx = np.gradient(cv2.GaussianBlur(hh, (0, 0), 3 * SS))
    idx = rng.integers(0, len(xs), count)
    for i in idx:
        x, y = float(xs[i]), float(ys[i])
        if angle == 'contour':
            ang = math.atan2(gy[ys[i], xs[i]], gx[ys[i], xs[i]]) + math.pi / 2
        elif angle == 'radial':
            cxl, cyl = (np.asarray(center) - [layer.x0, layer.y0]) * SS
            ang = math.atan2(y - cyl, x - cxl)
        elif callable(angle):
            gxp, gyp = x / SS + layer.x0, y / SS + layer.y0
            ang = angle(gxp, gyp)
        else:
            ang = float(angle)
        ang += rng.normal(0, 0.18)
        if color is None:
            base = layer.rgb[ys[i], xs[i]]
        elif callable(color):
            base = color(x / SS + layer.x0, y / SS + layer.y0, rng)
        else:
            base = color
        c = jitter(base, rng, dc=dc) * rng.uniform(*value)
        if lift:
            c = mix(c, np.ones(3, np.float32), lift * rng.random())
        _stamp(layer, x, y, rng.uniform(*length), rng.uniform(*width), ang, np.clip(c, 0, 1),
               rng.uniform(*alpha), mask if clip else None)


def highlight_strokes(layer, mask, h, rng, count, color, threshold=0.6, length=(8, 22),
                      width=(1.5, 4), alpha=(0.25, 0.6)):
    """Reflexos especulares pintados onde a forma encara a luz."""
    lt = form_light(h)
    hot = (lt > threshold) & (mask > 0.8)
    ys, xs = np.nonzero(hot)
    if len(xs) == 0:
        return
    gy, gx = np.gradient(cv2.GaussianBlur(h, (0, 0), 3 * SS))
    for i in rng.integers(0, len(xs), count):
        ang = math.atan2(gy[ys[i], xs[i]], gx[ys[i], xs[i]]) + math.pi / 2 + rng.normal(0, 0.15)
        k = (lt[ys[i], xs[i]] - threshold) / (1 - threshold)
        _stamp(layer, float(xs[i]), float(ys[i]), rng.uniform(*length), rng.uniform(*width), ang,
               jitter(color, rng, 0.05, 0.01), rng.uniform(*alpha) * (0.4 + 0.6 * k), mask)
    layer.mat[..., 2] = np.maximum(layer.mat[..., 2], np.clip((lt - threshold) * 2.5, 0, 1) * mask * 0.6)


def line(layer, pts, width, color, alpha=1.0, closed=False, clip_mask=None, height=0.0, taper=True):
    """Linha orgânica (veias, sulcos, suturas). width em px 1x; pode afunilar."""
    c = spline(pts, closed=closed, steps=10) if len(pts) > 2 else np.asarray(pts, float)
    m = np.zeros(layer.a.shape, np.uint8)
    P = layer.P(c)
    n = len(P)
    for i in range(n - 1):
        t = i / max(1, n - 2)
        w = width * (1.0 - 0.65 * abs(2 * t - 1) ** 2 if taper else 1.0)
        th = max(1, int(round(w * SS)))
        cv2.line(m, tuple(np.round(P[i] * 16).astype(int)), tuple(np.round(P[i + 1] * 16).astype(int)),
                 255, th, cv2.LINE_AA, shift=4)
    a = m.astype(np.float32) / 255.0 * alpha
    if clip_mask is not None:
        a *= clip_mask
    layer.over(color, a)
    if height:
        layer.hgt += cv2.GaussianBlur(a, (0, 0), SS) * height * SS
    return a


def dots(layer, mask, rng, count, radius=(1, 2.5), color=(0, 0, 0), alpha=(0.3, 0.7), height=-1.0,
         positions=None):
    """Pontuações (élitros), poros, esporos."""
    acc = np.zeros(layer.a.shape, np.float32)
    if positions is None:
        ys, xs = np.nonzero(mask > 0.85)
        if len(xs) == 0:
            return
        sel = rng.integers(0, len(xs), count)
        positions = [((xs[i] / SS) + layer.x0, (ys[i] / SS) + layer.y0) for i in sel]
    for (x, y) in positions:
        cx, cy = (x - layer.x0) * SS, (y - layer.y0) * SS
        r = rng.uniform(*radius) * SS
        tmp = np.zeros_like(acc)
        cv2.circle(tmp, (int(cx * 4), int(cy * 4)), int(r * 4), 1.0, -1, cv2.LINE_AA, shift=2)
        acc = np.maximum(acc, tmp * rng.uniform(*alpha))
    acc *= mask
    layer.over(color, acc)
    layer.hgt += cv2.GaussianBlur(acc, (0, 0), 0.8 * SS) * height * SS


def hairs(layer, outline_pts, rng, count, length=(4, 10), width=0.8, color=(0.2, 0.15, 0.1),
          alpha=(0.4, 0.8), outward=1.0, side=None):
    """Cerdas (setas) saindo do contorno."""
    c = spline(outline_pts, closed=True, steps=6)
    tang = np.gradient(c, axis=0)
    tang /= np.linalg.norm(tang, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([tang[:, 1], -tang[:, 0]], 1) * outward
    for i in rng.integers(0, len(c), count):
        if side is not None and not side(c[i], nrm[i]):
            continue
        L = rng.uniform(*length)
        d = nrm[i] + tang[i] * rng.normal(0, 0.35)
        d /= np.linalg.norm(d) + 1e-9
        p0 = c[i] - d * 1.5
        p1 = c[i] + d * L
        line(layer, [p0, p1], width, jitter(color, rng, 0.1), rng.uniform(*alpha), taper=True)


def outline(layer, color, width=2.5, bias=(0.6, 1.0), soft=0.8, inner_dark=0.25):
    """Contorno orgânico colorido: mais grosso no lado da sombra (baixo/direita)."""
    a = layer.a
    m8 = (a > 0.5).astype(np.uint8)
    k = max(1, int(round(width * SS)))
    ker = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1))
    dil = cv2.dilate(m8, ker)
    sx, sy = int(round(bias[0] * k)), int(round(bias[1] * k))
    M = np.float32([[1, 0, sx], [0, 1, sy]])
    shifted = cv2.warpAffine(dil, M, (a.shape[1], a.shape[0]))
    ring = np.maximum(dil, shifted).astype(np.float32)
    ring = cv2.GaussianBlur(ring, (0, 0), soft * SS)
    ring = np.clip(ring - a, 0, 1)
    # escurece levemente a borda interna (linha pintada)
    if inner_dark > 0:
        inner = np.clip(a - cv2.erode(m8, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k + 1, k + 1))), 0, 1)
        inner = cv2.GaussianBlur(inner.astype(np.float32), (0, 0), 0.8 * SS)
        layer.rgb = layer.rgb * (1 - inner_dark * inner[..., None]) + np.asarray(color) * inner_dark * inner[..., None]
    # contorno por baixo do preenchimento
    col = np.asarray(color, np.float32)
    new_a = a + ring * (1 - a)
    safe = np.maximum(new_a, 1e-6)[..., None]
    layer.rgb = (layer.rgb * a[..., None] + col * (ring * (1 - a))[..., None]) / safe
    layer.a = new_a


def grain(layer, rng, amount=0.05, scale=1.0):
    """Textura de tela/papel sobre o albedo (sensação artesanal)."""
    H, W = layer.a.shape
    n = rng.normal(0, 1, (H // 2 + 1, W // 2 + 1)).astype(np.float32)
    n = cv2.resize(n, (W, H), interpolation=cv2.INTER_LINEAR)
    n = cv2.GaussianBlur(n, (0, 0), 0.7 * scale * SS)
    layer.rgb = np.clip(layer.rgb * (1 + amount * n[..., None]), 0, 1)


def noise2d(shape, rng, scale=32.0, octaves=4, persistence=0.5):
    """fBm simples por interpolação de ruído (valores ~[-1,1])."""
    H, W = shape
    acc = np.zeros((H, W), np.float32)
    amp, tot = 1.0, 0.0
    s = scale
    for _ in range(octaves):
        gh, gw = max(2, int(H / s) + 2), max(2, int(W / s) + 2)
        g = rng.uniform(-1, 1, (gh, gw)).astype(np.float32)
        acc += cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC) * amp
        tot += amp
        amp *= persistence
        s /= 2
    return acc / tot


# --------------------------------------------------------------------------- olhos compostos
def compound_eye(layer, cx, cy, rx, ry, rng, base, rot=0.0, facet=3.0, spec=(1, 1, 0.95), pupil=True):
    pts = ellipse(cx, cy, rx, ry, rot, 48)
    m = layer.mask(pts)
    h = paint_volume(layer, m, {'dark': base * 0.35, 'mid': base, 'light': mix(base, np.ones(3), 0.45)},
                     k=1.0, gloss=0.9, ao=0.6)
    # facetas: rede de células (voronoi aproximado)
    H, W = m.shape
    step = facet * SS
    xs, ys = layer.grid()
    gx = (xs - cx) / facet
    gy = (ys - cy) / facet
    cell = (np.abs(np.sin(gx * math.pi) * np.sin((gy + 0.5 * np.floor(gx)) * math.pi)))
    facets = (cell < 0.18).astype(np.float32) * m * 0.35
    layer.over(base * 0.25, facets)
    layer.hgt -= facets * 0.6 * SS
    if pupil:  # pseudopupila: ponto escuro que "olha" para a câmera
        pp = layer.mask(ellipse(cx + rx * 0.12, cy + ry * 0.05, rx * 0.22, ry * 0.26, rot, 24))
        layer.over(base * 0.12, cv2.GaussianBlur(pp, (0, 0), 1.5 * SS) * 0.85)
    # brilho especular
    hl = layer.mask(ellipse(cx - rx * 0.35, cy - ry * 0.38, rx * 0.22, ry * 0.14, rot - 0.5, 20))
    layer.over(np.asarray(spec, np.float32), cv2.GaussianBlur(hl, (0, 0), 1.0 * SS) * 0.9)
    layer.mat[..., 2] = np.maximum(layer.mat[..., 2], m * 0.95)
    return m


# --------------------------------------------------------------------------- exportação
def _alpha_bleed(rgb, a):
    holes = a < 0.02
    if holes.all() or not holes.any():
        return rgb
    _, (iy, ix) = ndimage.distance_transform_edt(holes, return_indices=True)
    out = rgb.copy()
    out[holes] = rgb[iy[holes], ix[holes]]
    return out


def _save_png(path, rgb, a=None):
    img = np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)
    img = cv2.cvtColor(img, cv2.COLOR_RGB2BGR)
    if a is not None:
        alpha = np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)
        img = np.dstack([img, alpha])
    cv2.imwrite(path, img, [cv2.IMWRITE_PNG_COMPRESSION, 9])


def finalize(layer, normal_strength=1.0):
    """Reduz do SS para 1x; devolve (rgb, a, normal_rgb, mat_rgb)."""
    W, H = layer.w, layer.h
    a = layer.a
    pm = layer.rgb * a[..., None]
    pm_s = cv2.resize(pm, (W, H), interpolation=cv2.INTER_AREA)
    a_s = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA)
    rgb_s = pm_s / np.maximum(a_s, 1e-6)[..., None]
    rgb_s = _alpha_bleed(np.clip(rgb_s, 0, 1), a_s)
    h_s = cv2.resize(layer.hgt, (W, H), interpolation=cv2.INTER_AREA) / SS
    # estende a altura para fora da silhueta (evita "degraus" falsos nas bordas internas)
    holes = a_s < 0.5
    if holes.any() and not holes.all():
        _, (iy, ix) = ndimage.distance_transform_edt(holes, return_indices=True)
        h_s = np.where(holes, h_s[iy, ix] * 0.85, h_s)
    h_s = cv2.GaussianBlur(h_s, (0, 0), 0.6)
    n = normals_from_height(h_s, normal_strength)
    n[a_s < 0.02] = (0, 0, 1)
    nrgb = n * 0.5 + 0.5
    mat_s = cv2.resize(layer.mat, (W, H), interpolation=cv2.INTER_AREA)
    mat_s = _alpha_bleed(np.clip(mat_s, 0, 1), a_s)
    return rgb_s, a_s, nrgb, mat_s


def apply_occlusion(layers, strength=0.38, blur=7.0, offset=(3, 5), tint=None):
    """Sombra de contato entre partes: o que está acima escurece o que está abaixo."""
    if not layers:
        return
    x0 = min(l.x0 for l in layers)
    y0 = min(l.y0 for l in layers)
    x1 = max(l.x0 + l.w for l in layers)
    y1 = max(l.y0 + l.h for l in layers)
    acc = np.zeros((y1 - y0, x1 - x0), np.float32)
    for l in sorted(layers, key=lambda q: -q.z):
        if l.meta.get('no_ao'):
            pass
        else:
            region = acc[l.y0 - y0:l.y0 - y0 + l.h, l.x0 - x0:l.x0 - x0 + l.w]
            occ = cv2.GaussianBlur(region, (0, 0), blur)
            occ = cv2.resize(occ, (l.w * SS, l.h * SS), interpolation=cv2.INTER_LINEAR)
            f = 1.0 - strength * np.clip(occ, 0, 1)
            if tint is not None:
                l.rgb = l.rgb * f[..., None] + np.asarray(tint) * (1 - f[..., None]) * 0.35
            else:
                l.rgb = l.rgb * f[..., None]
        a1 = cv2.resize(l.a, (l.w, l.h), interpolation=cv2.INTER_AREA)
        M = np.float32([[1, 0, offset[0]], [0, 1, offset[1]]])
        a1 = cv2.warpAffine(a1, M, (l.w, l.h))
        if l.meta.get('casts', True):
            sub = acc[l.y0 - y0:l.y0 - y0 + l.h, l.x0 - x0:l.x0 - x0 + l.w]
            np.maximum(sub, a1, out=sub)


class Rig:
    """Conjunto de partes de um personagem numa vista."""

    def __init__(self, rig_id, size, origin, ppu=300.0, seed=1):
        self.id = rig_id
        self.size = size
        self.origin = origin  # ponto de apoio no chão (px)
        self.ppu = ppu        # pixels por unidade 3D
        self.layers: list[Layer] = []
        self.rng = np.random.default_rng(seed)
        self.variants: dict[str, dict[str, Layer]] = {}

    def add(self, layer: Layer):
        self.layers.append(layer)
        return layer

    def add_variant(self, variant: str, layer: Layer):
        self.variants.setdefault(variant, {})[layer.name] = layer

    def export(self, outdir, occlusion=True, preview=True, extra=None):
        os.makedirs(outdir, exist_ok=True)
        if occlusion:
            apply_occlusion(self.layers)
        parts = []
        finals = {}
        for l in self.layers:
            rgb_s, a_s, nrm, mat = finalize(l, l.meta.get('normal_strength', 1.0))
            finals[l.name] = (l, rgb_s, a_s)
            _save_png(os.path.join(outdir, f'{l.name}.png'), rgb_s, a_s)
            _save_png(os.path.join(outdir, f'{l.name}_n.png'), nrm)
            _save_png(os.path.join(outdir, f'{l.name}_m.png'), mat)
            entry = {
                'name': l.name, 'rect': [l.x0, l.y0, l.w, l.h], 'pivot': list(l.pivot),
                'parent': l.parent, 'z': l.z,
            }
            for k, v in l.meta.items():
                if k in ('normal_strength', 'no_ao', 'casts'):
                    continue
                entry[k] = v
            parts.append(entry)
        variants = {}
        for vname, vl in self.variants.items():
            variants[vname] = {}
            for pname, l in vl.items():
                rgb_s, a_s, nrm, mat = finalize(l, l.meta.get('normal_strength', 1.0))
                fname = f'{pname}__{vname}'
                _save_png(os.path.join(outdir, f'{fname}.png'), rgb_s, a_s)
                _save_png(os.path.join(outdir, f'{fname}_n.png'), nrm)
                _save_png(os.path.join(outdir, f'{fname}_m.png'), mat)
                variants[vname][pname] = {'file': fname, 'rect': [l.x0, l.y0, l.w, l.h]}
        data = {'id': self.id, 'size': list(self.size), 'origin': list(self.origin), 'ppu': self.ppu,
                'parts': parts, 'variants': variants}
        if extra:
            data.update(extra)
        with open(os.path.join(outdir, 'rig.json'), 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        if preview:
            self.preview(os.path.join(outdir, '_preview.png'), finals)
        return data

    def preview(self, path, finals, bg=None):
        W, H = self.size
        canvas = np.zeros((H, W, 3), np.float32)
        alpha = np.zeros((H, W), np.float32)
        if bg is not None:
            canvas[:] = bg
            alpha[:] = 1
        for name, (l, rgb_s, a_s) in sorted(finals.items(), key=lambda kv: kv[1][0].z):
            if l.meta.get('hidden'):
                continue
            x0, y0 = l.x0, l.y0
            sx0, sy0 = max(0, x0), max(0, y0)
            sx1, sy1 = min(W, x0 + l.w), min(H, y0 + l.h)
            if sx1 <= sx0 or sy1 <= sy0:
                continue
            src = rgb_s[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0]
            sa = a_s[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0][..., None]
            if l.meta.get('translucent'):
                sa = sa * l.meta.get('opacity', 0.7)
            dst = canvas[sy0:sy1, sx0:sx1]
            da = alpha[sy0:sy1, sx0:sx1][..., None]
            out_a = sa + da * (1 - sa)
            canvas[sy0:sy1, sx0:sx1] = (src * sa + dst * da * (1 - sa)) / np.maximum(out_a, 1e-6)
            alpha[sy0:sy1, sx0:sx1] = out_a[..., 0]
        _save_png(path, canvas, alpha)
        return canvas, alpha

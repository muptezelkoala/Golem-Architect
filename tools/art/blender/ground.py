"""Ground layer textures (Aşama 29; 30: 9 layers): structured, tileable layers (4 m per tile, 1024 px = 256 texel/m)
stacked into two Texture2DArray strips (1024 x 9216, layer 0 at the top):
  godot/assets/gen/pbr/tex/ground_albedo.png   RGB albedo (sRGB) + A roughness
  godot/assets/gen/pbr/tex/ground_normal.png   RG tangent normal (OpenGL) + B AO + A height (height-blend in terrain.gdshader)
Layers (render/shaders/terrain.gdshader L_*): 0 packed earth, 1 mud, 2 green grass (was moss), 3 rotten leaves,
4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass ground, 8 sparse grass (transition).
Structure, not speckle (docs/VISUAL_STANDARD.md): every layer is built from stamped elements (pebbles, stones,
flagstones, leaves, roots, twigs, grass blades, dry-mud cracks) over a soft soil base; noise only modulates them.
Seeded numpy only. Run: tools/art/make-pbr ground
"""
import math
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

N = 1024
PX_M = N / 4.0  # texels per metre


class Layer:
    def __init__(self, seed, base_hex, var_hex, rough):
        self.g = K.rng(seed)
        self.seed = seed
        n1 = K.fbm(N, 6, 4, seed + 1)
        n2 = K.fbm(N, 24, 3, seed + 2)
        self.h = 0.18 + n1 * 0.12 + n2 * 0.05
        t = np.clip(n1 * 0.8 + n2 * 0.5 - 0.15, 0, 1)
        self.col = K.lerp3(K.srgb(base_hex), K.srgb(var_hex), t)
        self.rough = np.full((N, N), rough, np.float32) + (n2 - 0.5) * 0.06
        self.ao_extra = np.ones((N, N), np.float32)

    def window(self, cx, cy, s):
        yy, xx = np.mgrid[-s:s + 1, -s:s + 1].astype(np.float32)
        iy = (int(cy) + yy.astype(np.int32)) % N
        ix = (int(cx) + xx.astype(np.int32)) % N
        return yy - (cy - int(cy)), xx - (cx - int(cx)), iy, ix

    def blob(self, cx, cy, rx, ry, rot, height, col, rough=None, sharp=0.35, top=0.0, facet=0):
        """Pebble / stone: rounded (facet 0) or angular (facet = sides) dome, sits on top of the current height."""
        s = int(max(rx, ry) * 1.25) + 2
        yy, xx, iy, ix = self.window(cx, cy, s)
        c, sn = math.cos(rot), math.sin(rot)
        u = (xx * c + yy * sn) / rx
        v = (-xx * sn + yy * c) / ry
        if facet:
            ang = np.arctan2(v, u)
            k = math.pi / facet
            d = np.hypot(u, v) * np.cos(((ang + self.g.uniform(0, 6.28)) % (2 * k)) - k) / math.cos(k)
        else:
            d = np.hypot(u, v)
        m = np.clip(1.0 - d, 0.0, 1.0)
        prof = np.clip(m / max(sharp, 0.05), 0, 1) ** 0.6
        hh = top + height * prof
        old = self.h[iy, ix]
        mask = (m > 0) & (hh > old)
        self.h[iy, ix] = np.where(mask, hh, old)
        shade = (0.85 + 0.25 * prof)[..., None]
        self.col[iy, ix] = np.where(mask[..., None], np.clip(col * shade, 0, 1), self.col[iy, ix])
        if rough is not None:
            self.rough[iy, ix] = np.where(mask, rough, self.rough[iy, ix])
        # contact shadow ring around the base
        ring = np.clip(1.0 - (d - 1.0) / 0.35, 0, 1) ** 2 * (~mask)
        self.ao_extra[iy, ix] = np.minimum(self.ao_extra[iy, ix], 1.0 - ring * 0.45)

    def stroke(self, pts, width, height, col, rough=None, taper=True):
        """Root / twig / grass blade along a polyline (texel coords)."""
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            seg = max(1, int(math.hypot(x1 - x0, y1 - y0) / 1.5))
            for k in range(seg + 1):
                t = k / seg
                f = (i + t) / (len(pts) - 1)
                w = width * ((1.0 - f * 0.8) if taper else 1.0)
                self.blob(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, max(w, 0.7), max(w, 0.7), 0.0,
                          height * (0.7 + 0.3 * (1 - f)), col, rough, sharp=0.9, top=self.h[int(y0 + (y1 - y0) * t) % N, int(x0 + (x1 - x0) * t) % N] * 0.98)

    def leaf(self, cx, cy, size, rot, col):
        s = int(size * 1.2) + 2
        yy, xx, iy, ix = self.window(cx, cy, s)
        c, sn = math.cos(rot), math.sin(rot)
        u = (xx * c + yy * sn) / size
        v = (-xx * sn + yy * c) / (size * 0.45)
        d = u * u + v * v * (1.0 + 0.6 * u)
        m = np.clip(1.0 - d, 0, 1)
        top = self.h[int(cy) % N, int(cx) % N]
        hh = top + 0.035 + 0.02 * m - 0.015 * np.exp(-(v * v) * 40)  # midrib groove
        mask = m > 0
        vein = 1.0 - 0.25 * np.exp(-(v * v) * 60)
        self.h[iy, ix] = np.where(mask, np.maximum(hh, self.h[iy, ix] * 0.97 + 0.0), self.h[iy, ix])
        self.col[iy, ix] = np.where(mask[..., None], col * (0.85 + 0.2 * m)[..., None] * vein[..., None], self.col[iy, ix])
        ring = np.clip(1.0 - np.abs(np.sqrt(np.maximum(d, 0)) - 1.05) / 0.2, 0, 1) * (~mask)
        self.ao_extra[iy, ix] = np.minimum(self.ao_extra[iy, ix], 1.0 - ring * 0.3)

    def tone(self, lo, hi):
        return K.lerp3(lo, hi, self.g.uniform(0, 1))

    def rpos(self):
        return self.g.uniform(0, N), self.g.uniform(0, N)


def voronoi(cells, seed, jitter=0.8):
    """Tileable cell noise on a cells x cells grid (3x3 neighbour search): returns (f1, f2, cell id) in texels."""
    g = K.rng(seed)
    pts = g.uniform(0.5 - jitter / 2, 0.5 + jitter / 2, (cells, cells, 2)).astype(np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    cs = N / cells
    ci = np.floor(xx / cs).astype(np.int32)
    cj = np.floor(yy / cs).astype(np.int32)
    f1 = np.full((N, N), 1e9, np.float32)
    f2 = np.full((N, N), 1e9, np.float32)
    cid = np.zeros((N, N), np.int32)
    for oj in (-1, 0, 1):
        for oi in (-1, 0, 1):
            ni = ci + oi
            nj = cj + oj
            wi = ni % cells
            wj = nj % cells
            px = (ni + pts[wj, wi, 0]) * cs
            py = (nj + pts[wj, wi, 1]) * cs
            d = np.hypot(xx - px, yy - py)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            cid = np.where(closer, wj * cells + wi, cid)
            f1 = np.where(closer, d, f1)
    return f1, f2, cid


def mud_polygons(L, cells, amount, seed):
    """Dry-mud crack network: cell borders (structure), partly masked, slightly raised plates."""
    f1, f2, cid = voronoi(cells, seed, 0.85)
    wob = (K.fbm(N, 12, 3, seed + 3) - 0.5) * 3.0
    edge = (f2 - f1) * 0.5 + wob
    crack = (1.0 - K.sstep(0.4, 1.4, edge)) * K.sstep(0.62, 0.74, K.fbm(N, 4, 2, seed + 1))
    plate = ((cid * 29 % 61) / 61.0 - 0.5) * 0.03
    L.h += plate * (1 - crack) - crack * 0.1 * amount
    L.col *= (1.0 - crack * 0.45 * amount)[..., None]
    return crack


def dry_cracks(L, amount, seed):
    c = K.sstep(0.93, 0.985, 1.0 - np.abs(K.fbm(N, 5, 4, seed) * 2 - 1)) * K.sstep(0.45, 0.6, K.fbm(N, 3, 2, seed + 1))
    L.h -= c * 0.08 * amount
    L.col *= (1.0 - c * 0.35 * amount)[..., None]
    return c


def pebbles(L, count, rmin, rmax, lo, hi, angular=0.3, hscale=1.0):
    for _ in range(count):
        cx, cy = L.rpos()
        r = L.g.uniform(rmin, rmax) * PX_M
        asp = L.g.uniform(0.6, 1.0)
        fac = int(L.g.integers(5, 8)) if L.g.uniform() < angular else 0
        L.blob(cx, cy, r, r * asp, L.g.uniform(0, 6.28), min(0.5, 0.12 + r / PX_M * 3.5) * hscale,
               L.tone(K.srgb(lo), K.srgb(hi)), rough=L.g.uniform(0.6, 0.85), sharp=0.4, top=L.h[int(cy) % N, int(cx) % N] * 0.6, facet=fac)


def roots(L, count, col_hex, width_cm=(0.6, 1.6)):
    for _ in range(count):
        x, y = L.rpos()
        ang = L.g.uniform(0, 6.28)
        pts = [(x, y)]
        for _k in range(int(L.g.integers(5, 10))):
            ang += L.g.uniform(-0.5, 0.5)
            step = L.g.uniform(0.06, 0.14) * PX_M
            x += math.cos(ang) * step
            y += math.sin(ang) * step
            pts.append((x, y))
        L.stroke(pts, L.g.uniform(*width_cm) / 100 * PX_M, 0.1, K.srgb(col_hex) * L.g.uniform(0.8, 1.1), rough=0.75)


def finish(L, ao_depth=3.0):
    h = np.clip(L.h, 0, 1)
    ao = np.clip(K.ao_from_height(h, 5.0, ao_depth) * L.ao_extra, 0, 1)
    nrm = K.normal_from_height(h, 9.0)
    # baked top light (reads as relief even where the normal map is off: Low quality, distance mips)
    ld = np.array([-0.35, 0.45, 0.82], np.float32)
    ld /= np.linalg.norm(ld)
    ndl = np.clip(((nrm * 2 - 1) * ld).sum(-1), 0, 1)
    col = np.clip(L.col * (0.62 + 0.38 * ao)[..., None] * (0.7 + 0.42 * ndl)[..., None], 0, 1)
    return col, np.clip(L.rough, 0.05, 1.0), nrm, ao, h


# ---------------------------------------------------------------- layers

def packed_earth():
    L = Layer(301, "#2e2821", "#4c4235", 0.9)
    # clods: soft raised lumps 4-12 cm
    # fine granular soil: two grain octaves of tone + height, a few low clods in the base tone, sparse cracks
    gr = K.fbm(N, 160, 2, 305)
    gr2 = K.fbm(N, 64, 2, 306)
    L.h += (gr - 0.5) * 0.025 + (gr2 - 0.5) * 0.03
    L.col *= (0.88 + 0.16 * gr + 0.1 * gr2)[..., None]
    for _ in range(50):
        cx, cy = L.rpos()
        r = L.g.uniform(0.04, 0.09) * PX_M
        b = L.col[int(cy) % N, int(cx) % N].copy()
        L.blob(cx, cy, r, r * L.g.uniform(0.6, 1.0), L.g.uniform(0, 6.28), 0.035, b * L.g.uniform(0.92, 1.04), rough=0.92, sharp=1.0, top=L.h[int(cy) % N, int(cx) % N])
    mud_polygons(L, 10, 0.3, 311)
    pebbles(L, 40, 0.015, 0.03, "#332e28", "#433c33", 0.4)
    # compressed tracks: faint long dents
    L.h -= K.sstep(0.6, 0.8, K.fbm(N, 2, 2, 315)) * 0.04
    return finish(L)


def mud():
    L = Layer(321, "#1f1b17", "#352d25", 0.55)
    wet = K.sstep(0.45, 0.65, K.fbm(N, 3, 3, 322))
    L.h = L.h * (1.0 - wet * 0.6) + 0.08 * wet
    L.rough = np.clip(L.rough - wet * 0.35, 0.18, 1)
    L.col *= (1.0 - wet * 0.25)[..., None]
    pebbles(L, 70, 0.015, 0.04, "#2e2924", "#463e34", 0.3, 0.6)
    for _ in range(60):
        cx, cy = L.rpos()
        L.leaf(cx, cy, L.g.uniform(0.03, 0.05) * PX_M, L.g.uniform(0, 6.28), L.tone(K.srgb("#2a2016"), K.srgb("#3e3020")))
    roots(L, 4, "#231c15", (0.5, 1.0))
    # footprints / hoof dents
    for _ in range(26):
        cx, cy = L.rpos()
        L.blob(cx, cy, 0.06 * PX_M, 0.1 * PX_M, L.g.uniform(0, 6.28), -0.05, K.srgb("#1b1814"), rough=0.3, sharp=0.6, top=L.h[int(cy) % N, int(cx) % N])
    col, r, n, ao, h = finish(L, 2.0)
    return col, r, n, ao, np.clip(h, 0, 1)


def grass_blades(L, tufts, count, lo_hex, hi_hex, len_cm=(5, 13), width_cm=(0.45, 0.8), spread=0.035):
    """Short grass blades around tuft centres (curved strokes, raised)."""
    for k in range(count):
        tx, ty = tufts[k % len(tufts)]
        x = tx + L.g.normal(0, spread) * PX_M
        y = ty + L.g.normal(0, spread) * PX_M
        ang = L.g.uniform(0, 6.28)
        ln = L.g.uniform(len_cm[0], len_cm[1]) / 100 * PX_M
        bend = L.g.uniform(-0.5, 0.5)
        pts = [(x, y)]
        for _ in range(3):
            ang += bend * 0.5
            x += math.cos(ang) * ln / 3
            y += math.sin(ang) * ln / 3
            pts.append((x, y))
        L.stroke(pts, L.g.uniform(width_cm[0], width_cm[1]) / 100 * PX_M, 0.09, L.tone(K.srgb(lo_hex), K.srgb(hi_hex)), rough=0.9)


def green_grass():
    """Aşama 30 (was moss): dense short late-season grass, muted olive (same palette family as the dry grass),
    moss and soil showing through in small gaps; the greenest ground (water edges, hollows, shade)."""
    L = Layer(331, "#1f1f17", "#2b2b1f", 0.92)
    f = K.fbm(N, 10, 4, 333)
    under = K.sstep(0.35, 0.6, f)
    L.col = K.lerp3(L.col, K.srgb("#262b1c"), under * 0.8)
    L.h += (K.fbm(N, 96, 2, 334) - 0.5) * 0.03
    roots(L, 4, "#2a2219", (0.4, 0.8))
    tufts = [L.rpos() for _ in range(700)]
    grass_blades(L, tufts, 7000, "#262c1b", "#363f26", (4, 9), (0.5, 0.8), 0.05)
    grass_blades(L, tufts[::2], 4200, "#323a23", "#48512f", (4, 10), (0.45, 0.75), 0.045)
    # a few straw blades: same season as the dry grass next to it
    grass_blades(L, tufts[::9], 350, "#433d2c", "#585038", (5, 11), (0.4, 0.65), 0.04)
    pebbles(L, 20, 0.015, 0.035, "#3a3830", "#55524a", 0.5)
    return finish(L, 2.5)


def sparse_grass():
    """Aşama 30: transition layer: bare packed soil with scattered olive tufts and straw (green grass -> dry grass
    -> bare earth chain); about half the ground covered."""
    L = Layer(391, "#2c271f", "#433a2e", 0.9)
    gr = K.fbm(N, 140, 2, 392)
    L.col *= (0.9 + 0.14 * gr)[..., None]
    L.h += (gr - 0.5) * 0.025
    pebbles(L, 30, 0.015, 0.03, "#332e28", "#433c33", 0.4)
    tufts = [L.rpos() for _ in range(280)]
    grass_blades(L, tufts, 4400, "#30361f", "#475030", (4, 10), (0.45, 0.75), 0.035)
    grass_blades(L, tufts[::2], 1400, "#43392a", "#5e5340", (5, 13), (0.45, 0.8), 0.035)
    return finish(L, 2.5)


def leaves():
    L = Layer(341, "#1e1914", "#2e261d", 0.85)
    pal = [("#3b2a1c", "#57402a"), ("#2e2418", "#4a3a26"), ("#3e3220", "#5a4a30"), ("#2a2016", "#3a2c1e")]
    roots(L, 6, "#2a2018", (0.4, 0.9))
    for i in range(2300):
        cx, cy = L.rpos()
        lo, hi = pal[i % len(pal)]
        L.leaf(cx, cy, L.g.uniform(0.04, 0.08) * PX_M, L.g.uniform(0, 6.28), L.tone(K.srgb(lo), K.srgb(hi)))
    return finish(L, 2.5)


def gravel():
    L = Layer(351, "#2a251f", "#3e362c", 0.85)
    gg = K.fbm(N, 200, 2, 405)
    L.col *= (0.85 + 0.25 * gg)[..., None]
    L.h += (gg - 0.5) * 0.03
    pebbles(L, 700, 0.01, 0.025, "#35312b", "#4a453d", 0.5)
    pebbles(L, 140, 0.025, 0.05, "#3a362f", "#524c43", 0.6)
    return finish(L)


def paving():
    L = Layer(361, "#221d18", "#342c24", 0.9)  # joints: dark earth
    cells = 7
    g = K.rng(362)
    pts = []
    for j in range(cells):
        for i in range(cells):
            pts.append(((i + g.uniform(0.2, 0.8)) / cells * N, (j + g.uniform(0.2, 0.8)) / cells * N))
    pts = np.array(pts, np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    f1 = np.full((N, N), 1e9, np.float32)
    f2 = np.full((N, N), 1e9, np.float32)
    cid = np.zeros((N, N), np.int32)
    for k, (px, py) in enumerate(pts):
        for oy in (-N, 0, N):
            for ox in (-N, 0, N):
                d = np.hypot(xx - (px + ox), yy - (py + oy))
                closer = d < f1
                f2 = np.where(closer, f1, np.minimum(f2, d))
                cid = np.where(closer, k, cid)
                f1 = np.where(closer, d, f1)
    edge = (f2 - f1) * 0.5
    wob = (K.fbm(N, 16, 3, 363) - 0.5) * 10.0
    chip = K.sstep(0.6, 0.85, K.fbm(N, 32, 3, 364)) * 6.0
    e = edge - 6.0 + wob - chip
    stone = K.sstep(0.0, 8.0, e)
    rnd = (cid * 37 % 101) / 101.0
    missing = rnd < 0.12
    stone = np.where(missing, 0.0, stone)
    tilt = ((cid * 53 % 89) / 89.0 - 0.5) * 0.08
    n2 = K.fbm(N, 20, 3, 365)
    L.h = np.where(stone > 0, 0.55 + stone * 0.25 + tilt + n2 * 0.08, L.h)
    tone = np.clip(rnd * 0.8 + n2 * 0.3, 0, 1)
    sc = K.lerp3(K.srgb("#35312b"), K.srgb("#57514a"), tone)
    crack = K.sstep(0.985, 0.997, 1.0 - np.abs(K.fbm(N, 5, 3, 366) * 2 - 1)) * stone * K.sstep(0.5, 0.6, K.fbm(N, 3, 2, 368))
    L.h -= crack * 0.12
    sc = sc * (1.0 - crack * 0.5)[..., None]
    L.col = K.lerp3(L.col, sc, stone)
    L.rough = np.where(stone > 0.5, 0.72 + n2 * 0.1, L.rough)
    # dirt and moss creeping in the joints
    joint = 1.0 - stone
    L.col = K.lerp3(L.col, K.srgb("#2c3020"), joint * K.sstep(0.55, 0.7, K.fbm(N, 8, 3, 367)) * 0.7)
    pebbles(L, 120, 0.004, 0.012, "#332e27", "#4a443a", 0.3)
    return finish(L, 4.0)


def scree():
    L = Layer(371, "#25211c", "#363029", 0.85)
    pebbles(L, 700, 0.012, 0.03, "#34302b", "#4e4942", 0.8)
    for _ in range(150):
        cx, cy = L.rpos()
        r = L.g.uniform(0.06, 0.18) * PX_M
        L.blob(cx, cy, r, r * L.g.uniform(0.5, 0.9), L.g.uniform(0, 6.28), L.g.uniform(0.3, 0.5),
               L.tone(K.srgb("#35312c"), K.srgb("#57514a")), rough=L.g.uniform(0.7, 0.9), sharp=0.55, top=0.2, facet=int(L.g.integers(4, 7)))
    return finish(L, 4.0)


def dry_grass():
    L = Layer(381, "#28231c", "#3a3226", 0.92)
    roots(L, 10, "#2c241b")
    tufts = [L.rpos() for _ in range(110)]
    for k in range(3600):
        tx, ty = tufts[k % len(tufts)]
        x = tx + L.g.normal(0, 0.03) * PX_M
        y = ty + L.g.normal(0, 0.03) * PX_M
        ang = L.g.uniform(0, 6.28)
        ln = L.g.uniform(0.06, 0.16) * PX_M
        bend = L.g.uniform(-0.4, 0.4)
        pts = [(x, y)]
        for k in range(3):
            ang += bend * 0.5
            x += math.cos(ang) * ln / 3
            y += math.sin(ang) * ln / 3
            pts.append((x, y))
        L.stroke(pts, L.g.uniform(0.5, 0.9) / 100 * PX_M, 0.08, L.tone(K.srgb("#3d3628"), K.srgb("#5c533a")), rough=0.9)
    return finish(L, 2.5)


LAYERS = [packed_earth, mud, green_grass, leaves, gravel, paving, scree, dry_grass, sparse_grass]


class Card:
    """Alpha card painter (top-down image rows) for the ground clutter atlas."""
    def __init__(self, size, seed):
        self.S = size
        self.g = K.rng(seed)
        self.rgb = np.zeros((size, size, 3), np.float32)
        self.a = np.zeros((size, size), np.float32)

    def seg(self, x0, y0, x1, y1, w0, w1, c0, c1):
        pad = int(max(w0, w1)) + 2
        xa, xb = int(max(0, min(x0, x1) - pad)), int(min(self.S, max(x0, x1) + pad + 1))
        ya, yb = int(max(0, min(y0, y1) - pad)), int(min(self.S, max(y0, y1) + pad + 1))
        if xa >= xb or ya >= yb:
            return
        yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
        dx, dy = x1 - x0, y1 - y0
        L2 = max(dx * dx + dy * dy, 1e-6)
        t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / L2, 0, 1)
        d = np.hypot(xx - (x0 + t * dx), yy - (y0 + t * dy))
        w = w0 + (w1 - w0) * t
        cov = np.clip(w - d + 0.5, 0, 1)
        col = c0[None, None] * (1 - t[..., None]) + c1[None, None] * t[..., None]
        # across-blade shading (rounded)
        col = col * (0.8 + 0.25 * np.clip(1 - d / np.maximum(w, 0.5), 0, 1))[..., None]
        sub = self.a[ya:yb, xa:xb]
        self.rgb[ya:yb, xa:xb] = self.rgb[ya:yb, xa:xb] * (1 - cov[..., None]) + col * cov[..., None]
        self.a[ya:yb, xa:xb] = np.maximum(sub, cov)

    def poly(self, pts, w0, w1, c0, c1):
        n = len(pts) - 1
        for i in range(n):
            f0, f1 = i / n, (i + 1) / n
            self.seg(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], w0 + (w1 - w0) * f0, w0 + (w1 - w0) * f1,
                     c0 + (c1 - c0) * f0, c0 + (c1 - c0) * f1)

    def leaf(self, cx, cy, size, rot, col):
        s = int(size * 1.3) + 2
        xa, xb = int(max(0, cx - s)), int(min(self.S, cx + s + 1))
        ya, yb = int(max(0, cy - s)), int(min(self.S, cy + s + 1))
        if xa >= xb or ya >= yb:
            return
        yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
        c, sn = math.cos(rot), math.sin(rot)
        u = ((xx - cx) * c + (yy - cy) * sn) / size
        v = (-(xx - cx) * sn + (yy - cy) * c) / (size * 0.42)
        d = u * u + v * v * (1.0 + 0.6 * u)
        cov = np.clip((1.0 - d) * size * 0.5, 0, 1)
        vein = 1.0 - 0.3 * np.exp(-(v * v) * 50)
        shade = (0.75 + 0.35 * np.clip(1 - d, 0, 1))
        cc = col[None, None] * (vein * shade)[..., None]
        self.rgb[ya:yb, xa:xb] = self.rgb[ya:yb, xa:xb] * (1 - cov[..., None]) + cc * cov[..., None]
        self.a[ya:yb, xa:xb] = np.maximum(self.a[ya:yb, xa:xb], cov)

    def tone(self, lo, hi):
        return K.lerp3(K.srgb(lo), K.srgb(hi), self.g.uniform(0, 1))

    def done(self):
        m = self.a > 0.5
        mean = self.rgb[m].mean(0) if m.any() else np.array([0.2, 0.2, 0.2], np.float32)
        rgb = np.where(self.a[..., None] > 0.02, self.rgb / np.maximum(self.a[..., None], 0.02) * (self.a[..., None] > 0.02), mean[None, None])
        rgb = np.where(self.a[..., None] > 0.02, np.minimum(rgb, 1.0), mean[None, None])
        return np.concatenate([rgb, self.a[..., None]], -1)


def card_grass(S):
    """Dry grass tuft, vertical card, base at the bottom middle."""
    C = Card(S, 501)
    for _ in range(46):
        bx = S * 0.5 + C.g.normal(0, S * 0.06)
        ang = C.g.normal(0, 0.38)
        ln = C.g.uniform(0.45, 0.95) * S
        bend = C.g.normal(0, 0.25)
        pts = []
        for k in range(6):
            f = k / 5
            a = ang + bend * f * f
            pts.append((bx + math.sin(a) * ln * f, S - 2 - math.cos(a) * ln * f))
        base = C.tone("#2e281d", "#3a3224")
        tip = C.tone("#6a5c40", "#8a7a56")
        C.poly(pts, C.g.uniform(4.0, 6.5), 1.2, base, tip)
    return C.done()


def card_weed(S):
    """Dead sprigs / small withered weed with seed heads, vertical card."""
    C = Card(S, 502)
    for _ in range(9):
        bx = S * 0.5 + C.g.normal(0, S * 0.08)
        ang = C.g.normal(0, 0.3)
        ln = C.g.uniform(0.5, 0.9) * S
        pts = [(bx, S - 2)]
        x, y = bx, S - 2.0
        for k in range(5):
            ang += C.g.normal(0, 0.15)
            x += math.sin(ang) * ln / 5
            y -= math.cos(ang) * ln / 5
            pts.append((x, y))
            if k >= 1 and C.g.uniform() < 0.7:
                sa = ang + C.g.choice([-1, 1]) * C.g.uniform(0.5, 1.0)
                sl = ln * C.g.uniform(0.1, 0.22)
                C.poly([(x, y), (x + math.sin(sa) * sl, y - math.cos(sa) * sl)], 1.8, 0.7, K.srgb("#2c2419"), K.srgb("#4a3e2c"))
                C.leaf(x + math.sin(sa) * sl, y - math.cos(sa) * sl, C.g.uniform(5, 9), sa + 1.57, C.tone("#3a2e20", "#5a4a32"))
        C.poly(pts, 3.0, 1.0, K.srgb("#2a2218"), K.srgb("#4e4230"))
    return C.done()


def card_leaves(S):
    """Rotten leaf clump, flat card lying on the ground."""
    C = Card(S, 503)
    pal = [("#3a2616", "#5a3a1e"), ("#2e2416", "#4a3a22"), ("#40301a", "#64482a"), ("#2a2a18", "#424026")]
    for i in range(55):
        r = S * 0.36 * math.sqrt(C.g.uniform(0, 1))
        a = C.g.uniform(0, 6.28)
        lo, hi = pal[i % 4]
        C.leaf(S / 2 + math.cos(a) * r, S / 2 + math.sin(a) * r, C.g.uniform(0.07, 0.13) * S, C.g.uniform(0, 6.28), C.tone(lo, hi))
    return C.done()


def card_twigs(S):
    """Fallen twigs and a few needles, flat card."""
    C = Card(S, 504)
    for _ in range(7):
        x, y = C.g.uniform(0.3, 0.7) * S, C.g.uniform(0.3, 0.7) * S
        ang = C.g.uniform(0, 6.28)
        ln = C.g.uniform(0.25, 0.45) * S
        pts = [(x, y)]
        for k in range(4):
            ang += C.g.normal(0, 0.25)
            x += math.cos(ang) * ln / 4
            y += math.sin(ang) * ln / 4
            pts.append((x, y))
            if C.g.uniform() < 0.5:
                sa = ang + C.g.choice([-1, 1]) * C.g.uniform(0.4, 0.9)
                C.poly([(x, y), (x + math.cos(sa) * ln * 0.18, y + math.sin(sa) * ln * 0.18)], 2.5, 1.0, K.srgb("#2e2519"), K.srgb("#3e3222"))
        C.poly(pts, C.g.uniform(4, 7), 2.0, C.tone("#2a2117", "#3e3122"), C.tone("#3a2e20", "#4e3e2a"))
    for _ in range(40):
        x, y = C.g.uniform(0.1, 0.9) * S, C.g.uniform(0.1, 0.9) * S
        a = C.g.uniform(0, 6.28)
        C.seg(x, y, x + math.cos(a) * 14, y + math.sin(a) * 14, 1.2, 1.0, K.srgb("#3a2e1c"), K.srgb("#4a3a24"))
    return C.done()


def clutter_atlas():
    """ground_clutter.png 1024: TL grass tuft, TR weed (vertical cards, base at the quadrant bottom), BL leaf clump,
    BR twigs (flat cards). RGB sRGB albedo (bled into empty texels for clean mips), A coverage."""
    S = 512
    top = np.concatenate([card_grass(S), card_weed(S)], 1)
    bot = np.concatenate([card_leaves(S), card_twigs(S)], 1)
    img = np.concatenate([top, bot], 0)
    K.save_png(img[::-1].copy(), os.path.join(K.TEX, "ground_clutter.png"))


def main():
    # Aşama 30.5+31: the ground layers come from the CC0 library (tools/assets/process.py, biome arrays); this
    # script now only makes the clutter atlas. Set GROUND_LAYERS=1 to rebuild the old procedural arrays (reference).
    if os.environ.get("GROUND_LAYERS") != "1":
        clutter_atlas()
        print("pbr_ ground done")
        return
    alb = np.zeros((N * len(LAYERS), N, 4), np.float32)
    nrm = np.zeros((N * len(LAYERS), N, 4), np.float32)
    for i, fn in enumerate(LAYERS):
        col, rough, n, ao, h = fn()
        lum = (col * np.array([0.2126, 0.7152, 0.0722])).sum(-1)
        K.log("ground", i, fn.__name__, "luma p50 %.3f p98 %.3f" % (np.percentile(lum, 50), np.percentile(lum, 98)))
        # strip rows: save_png writes row 0 = bottom, so layer 0 goes to the last block (top of the image)
        r0 = (len(LAYERS) - 1 - i) * N
        alb[r0:r0 + N] = np.concatenate([col, rough[..., None]], -1)
        nrm[r0:r0 + N] = np.stack([n[..., 0], n[..., 1], ao, h], -1)
    K.save_png(alb, os.path.join(K.TEX, "ground_albedo.png"))
    K.save_png(nrm, os.path.join(K.TEX, "ground_normal.png"))
    clutter_atlas()
    print("pbr_ ground done")


main()

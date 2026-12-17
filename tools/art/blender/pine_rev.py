"""A3 pine revision (Session 03G), from candidate B of tools/art/blender/pine.py (A3, kept unchanged).
Run from the repository root:
  blender -b --factory-startup --python-exit-code 1 -P tools/art/blender/pine_rev.py -- [atlas] [trees] [preview]
Outputs: godot/debug/tree_a3/rev/ (GLB per tree and LOD, needle atlas + card rectangles) and
~/golem-tree-a3-revision/ (stats, previews). The bark maps are the A3 copies in godot/debug/tree_a3/.
Bark surface: existing CC0 library pine_bark (Poly Haven, Dimitrios Savva, tools/assets/sources.json). The needle
atlas is drawn here from generated twigs and needle fascicles (no photo source). No ready-made tree is used.
Blender axes: Z up, ground z = 0; the glTF exporter writes +Y up.
"""
import sys
import json
import math
from pathlib import Path
import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pbrkit as K

OUT = Path(K.ROOT) / 'godot/debug/tree_a3/rev'
REPORT = Path.home() / 'golem-tree-a3-revision'
K.OUT = str(OUT)
BARK_M = 2.0  # library size_m of pine_bark
UP = np.array([0.0, 0.0, 1.0])


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def rotate(v, axis, ang):
    axis = unit(axis)
    return v * math.cos(ang) + np.cross(axis, v) * math.sin(ang) + axis * np.dot(axis, v) * (1 - math.cos(ang))


# ------------------------------------------------------------------ needle atlas (2 x 2 cells, drawn in numpy)

def draw_cell(kind, seed, C):
    """One spray cell, C x C supersampled. Twig base at the bottom centre. Returns rgba, normal(xyz), all row 0 = top."""
    rng = np.random.default_rng(seed)
    rgb = np.zeros((C, C, 3), np.float32)
    nrm = np.zeros((C, C, 3), np.float32)
    nrm[..., 2] = 1
    alpha = np.zeros((C, C), np.float32)
    depth = np.full((C, C), -9.0, np.float32)
    segs = []  # (p0 xyz, p1 xyz, width, colour, kind) in cell units, x right, y up, z towards viewer

    def twig(p0, d, length, width, n, bend, tone):
        pts = [np.array(p0, float)]
        d = unit(d)
        for i in range(n):
            d = unit(rotate(d, [0, 0, 1], bend / n + rng.normal(0, .05)) + np.array([0, 0, rng.normal(0, .06)]))
            pts.append(pts[-1] + d * length / n)
        for i in range(n):
            w = width * (1 - .55 * i / n)
            segs.append((pts[i], pts[i + 1], w, tone, 1))
        return pts

    def fascicles(pts, start, density, nlen, spread, colour, dry=0.0, brush=0.0):
        # Needle pairs along the twig from `start` (fraction) to the tip, radiating around the twig axis.
        total = sum(np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(pts) - 1))
        acc = 0.0
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            L = np.linalg.norm(b - a)
            ax = unit(b - a)
            count = int(L * density)
            for k in range(count):
                f = (acc + L * (k + rng.random()) / max(count, 1)) / total
                if f < start:
                    continue
                p = a + (b - a) * (k + rng.random()) / max(count, 1)
                tip = 1 + brush * max(0.0, f - .75) * 4  # longer, denser needles near the tip: brush end
                for pair in range(2):
                    az = rng.uniform(0, 2 * math.pi)
                    side = rotate(unit(np.cross(ax, [0, 0, 1]) if abs(ax[2]) < .9 else [1, 0, 0]), ax, az)
                    ang = math.radians(rng.uniform(*spread)) * (1 - .35 * max(0.0, f - .8) * 5 * brush)
                    nd = unit(ax * math.cos(ang) + side * math.sin(ang))
                    ln = nlen * rng.uniform(.75, 1.15) * tip * (0.75 + .25 * f)
                    mid = p + nd * ln * .5 + side * ln * .06 * rng.normal()
                    end = p + nd * ln
                    age = (1 - f) * .5 + rng.random() * .25
                    col = np.array(colour) * (1 - .34 * age) * rng.uniform(.86, 1.12)
                    if f > .8:  # this year's shoot: lighter, a little yellower
                        col = col * np.array([1.2, 1.17, 1.06])
                    if rng.random() < dry:
                        col = np.array([.36, .27, .16]) * rng.uniform(.75, 1.1)
                    segs.append((p, mid, .0064, col, 2))
                    segs.append((mid, end, .0052, col * 1.04, 2))
            acc += L

    green = [.2, .29, .13]
    bark = [.30, .21, .14]
    def shoot(base, d, length, width, start, density, nlen, spread, colour, dry=0.0, brush=.8, bend=0.0):
        pts = twig(base, d, length, width, 5, bend, bark)
        fascicles(pts, start, density, nlen, spread, colour, dry=dry, brush=brush)
        return pts

    if kind in (0, 2):
        # Branchlet seen from above: a bent axis with alternating side shoots, each ending in a needle brush.
        # 0: young, needles along most of each shoot. 2: older, bare inner axis, needles on the outer shoots only,
        # so the twig that carries the cluster stays readable.
        old = kind == 2
        bend = rng.normal(0, .25)
        axis = twig([.5, .03, 0], [rng.normal(0, .08), 1, 0], .62 if not old else .66, .02, 8, bend, bark)
        shoot(axis[-3], unit(axis[-1] - axis[-3]), .26, .012, .05, 560, .125, (22, 52), green, brush=1.0)
        if not old:
            fascicles(axis[3:], .1, 380, .115, (24, 54), green, brush=.6)
        sgn = rng.choice([-1, 1])
        for j in range(5 if not old else 4):
            f = (.2 if not old else .4) + (.68 if not old else .5) * (j + rng.uniform(.2, .8)) / (5 if not old else 4)
            i = int(f * (len(axis) - 1))
            d0 = unit(axis[min(i + 1, len(axis) - 1)] - axis[i])
            d = unit(rotate(d0, [0, 0, 1], sgn * math.radians(rng.uniform(38, 66))) + np.array([0, 0, rng.normal(0, .3)]))
            L = rng.uniform(.26, .4) * (1.15 - .5 * f)
            if old:
                shoot(axis[i], d, L, .011, .4, 500, .115, (24, 54), [.17, .26, .12], dry=.01, bend=rng.normal(0, .3))
            else:
                shoot(axis[i], d, L, .011, .1, 520, .12, (22, 52), green, bend=sgn * rng.uniform(-.1, .35))
            sgn = -sgn
    elif kind == 1:  # terminal tuft: three short upturned brushes, needles long and dense
        main = twig([.5, .03, 0], [0, 1, 0], .22, .02, 2, 0, bark)
        for j in range(3):
            a = math.radians(-22 + 22 * j + rng.normal(0, 5))
            d = unit(np.array([math.sin(a), math.cos(a), rng.normal(0, .3)]))
            shoot(main[-1], d, rng.uniform(.4, .52), .014, .05, 640, .11, (14, 40), [.18, .27, .13], brush=1.0)
    else:  # dry, partly broken twig with a few brown needles
        main = twig([.5, .03, 0], [rng.normal(0, .1), 1, 0], .72, .014, 7, rng.normal(0, .3), [.33, .29, .25])
        fascicles(main, .5, 140, .065, (30, 60), [.34, .26, .15], dry=.5, brush=.3)
        for j in range(4):
            i = 1 + j
            sgn = -1 if j % 2 else 1
            d = unit(rotate(unit(main[i + 1] - main[i]), [0, 0, 1], sgn * math.radians(rng.uniform(35, 65))))
            sub = twig(main[i], d, rng.uniform(.1, .22), .007, 3, 0, [.33, .29, .25])
            if j % 2 == 0:
                fascicles(sub, .4, 200, .06, (30, 60), [.30, .25, .15], dry=.6)
    # Keep the drawing inside the cell: scale positions about the twig base (0.5, 0.03), widths unchanged.
    P = np.array([q for sg in segs for q in (sg[0], sg[1])])
    lim = [(.97 - .5) / max(P[:, 0].max() - .5, 1e-6), (.5 - .03) / max(.5 - P[:, 0].min(), 1e-6), (.97 - .03) / max(P[:, 1].max() - .03, 1e-6)]
    k = min(1.0, *lim)
    if k < 1.0:
        o = np.array([.5, .03, 0.0])
        segs = [((s0 - o) * k + o, (s1 - o) * k + o, w, col, kd) for s0, s1, w, col, kd in segs]
    # Rasterise back to front with a depth test: cylinder normals, depth and age shading.
    yy, xx = np.mgrid[:C, :C]
    zs = np.array([(s[0][2] + s[1][2]) * .5 for s in segs])
    zmin, zmax = zs.min(), zs.max()
    for p0, p1, w, col, kind_s in segs:
        a = np.array([p0[0] * C, (1 - p0[1]) * C])
        b = np.array([p1[0] * C, (1 - p1[1]) * C])
        hw = w * C * .5
        x0, x1 = int(max(0, min(a[0], b[0]) - hw - 2)), int(min(C, max(a[0], b[0]) + hw + 3))
        y0, y1 = int(max(0, min(a[1], b[1]) - hw - 2)), int(min(C, max(a[1], b[1]) + hw + 3))
        if x1 <= x0 or y1 <= y0:
            continue
        px = xx[y0:y1, x0:x1] + .5
        py = yy[y0:y1, x0:x1] + .5
        d = b - a
        L2 = max(d @ d, 1e-6)
        t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / L2, 0, 1)
        qx, qy = a[0] + t * d[0] - px, a[1] + t * d[1] - py
        dist = np.sqrt(qx * qx + qy * qy)
        cov = np.clip(hw - dist + .5, 0, 1)
        z = p0[2] + t * (p1[2] - p0[2])
        m = (cov > 0) & (z >= depth[y0:y1, x0:x1])
        if not m.any():
            continue
        # cylinder cross-section normal (screen right = +x, screen up = -row)
        perp = np.array([-d[1], d[0]]) / math.sqrt(L2)
        s = np.clip(((px - a[0]) * perp[0] + (py - a[1]) * perp[1]) / max(hw, .5), -1, 1)
        nx = perp[0] * s * .85
        ny = -perp[1] * s * .85
        nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
        shade = .62 + .38 * (z - zmin) / max(zmax - zmin, 1e-6)
        shade = shade * (.86 + .14 * np.sqrt(np.clip(1 - s * s, 0, 1)))
        sub_rgb = rgb[y0:y1, x0:x1]
        sub_n = nrm[y0:y1, x0:x1]
        for c in range(3):
            sub_rgb[..., c] = np.where(m, np.asarray(col)[c] * shade, sub_rgb[..., c])
        sub_n[..., 0] = np.where(m, nx, sub_n[..., 0])
        sub_n[..., 1] = np.where(m, ny, sub_n[..., 1])
        sub_n[..., 2] = np.where(m, nz, sub_n[..., 2])
        depth[y0:y1, x0:x1] = np.where(m, z, depth[y0:y1, x0:x1])
        alpha[y0:y1, x0:x1] = np.maximum(alpha[y0:y1, x0:x1], cov)
    return rgb, alpha, nrm


def dilate(rgb, alpha, steps=24):
    """Push opaque colours into transparent texels (no dark fringe in the mips)."""
    filled = alpha > .02
    out = rgb.copy()
    for _ in range(steps):
        if filled.all():
            break
        acc = np.zeros_like(out)
        cnt = np.zeros(filled.shape, np.float32)
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            sh = np.roll(np.roll(filled, dy, 0), dx, 1)
            acc += np.roll(np.roll(out, dy, 0), dx, 1) * sh[..., None]
            cnt += sh
        new = (~filled) & (cnt > 0)
        out[new] = acc[new] / cnt[new][:, None]
        filled = filled | new
    out[~filled] = out[filled].mean(0)
    return out


def build_atlas():
    S = 2048  # supersampled; written at 1024 and 512
    C = S // 2
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    n = np.zeros((S, S, 3), np.float32)
    for cell in range(4):
        r, al, nr = draw_cell(cell, 30300 + cell, C)
        y, x = (cell // 2) * C, (cell % 2) * C
        rgb[y:y + C, x:x + C] = r
        a[y:y + C, x:x + C] = al
        n[y:y + C, x:x + C] = nr
        K.log('A3 atlas cell', cell, 'coverage', float((al > .5).mean()))
    results = {}
    # Card rectangles: the opaque extent of each cell (1024 texels, 6 texel pad) so the cards carry less empty texture.
    a1024 = a.reshape(1024, 2, 1024, 2).mean((1, 3))
    rects = []
    fill_full, fill_crop, fill_trap = [], [], []
    for cell in range(4):
        y, x = (cell // 2) * 512, (cell % 2) * 512
        sub = a1024[y:y + 512, x:x + 512]
        rows = np.where(sub.max(1) > .02)[0]
        cols = np.where(sub.max(0) > .02)[0]
        r0, r1 = max(rows[0] - 6, 0), min(rows[-1] + 7, 512)
        c0, c1 = max(cols[0] - 6, 0), min(cols[-1] + 7, 512)
        # Blender uv: u right, v up; atlas row 0 = top. Base of the twig: cell (0.5, 0.03) from the bottom.
        u0, u1 = (x + c0) / 1024, (x + c1) / 1024
        v0, v1 = 1 - (y + r1) / 1024, 1 - (y + r0) / 1024
        base_u = ((x + 256) / 1024 - u0) / (u1 - u0)
        base_v = (1 - (y + 512 * .97) / 1024 - v0) / (v1 - v0)
        trap, frac = trapezoid(sub[r0:r1, c0:c1])
        rects.append({'uv': [u0, v0, u1, v1], 'aspect': (c1 - c0) / (r1 - r0), 'base': [base_u, base_v], 'trap': trap, 'trap_area': frac})
        fill_trap.append(float((sub[r0:r1, c0:c1] > .5).mean() / frac))
        fill_full.append(float((sub > .5).mean()))
        fill_crop.append(float((sub[r0:r1, c0:c1] > .5).mean()))
    (OUT / 'atlas_rects.json').write_text(json.dumps(rects, indent=1))
    K.log('A3R atlas rects', json.dumps(rects), 'fill full', fill_full, 'fill cropped', fill_crop, 'fill trapezoid', fill_trap)
    for size in (1024, 512):
        f = S // size
        al = a.reshape(size, f, size, f).mean((1, 3))
        w = a[..., None]
        col = (rgb * w).reshape(size, f, size, f, 3).sum((1, 3)) / np.maximum(w.reshape(size, f, size, f, 1).sum((1, 3)), 1e-6)
        col = dilate(col, al)
        nv = (n * w).reshape(size, f, size, f, 3).sum((1, 3))
        nv[al < .02] = [0, 0, 1]
        nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-6)
        rgba = np.concatenate([col, al[..., None]], 2)[::-1]  # pbrkit: row 0 = bottom
        prefix = 'needle' if size == 1024 else 'needle_half'
        K.save_png(rgba, str(OUT / (prefix + '_albedo.png')))
        K.save_png((.5 + .5 * nv)[::-1], str(OUT / (prefix + '_normal.png')))
        results[size] = al
        if size == 1024:
            K.save_png((col * al[..., None] + np.array([.32, .31, .29]) * (1 - al[..., None]))[::-1], str(REPORT / 'atlas_preview.png'))
    # Mip coverage check: share of texels over the 0.5 test per box-filtered mip, plain and with the shader's boost.
    al = results[1024]
    rows = []
    level, m = 0, al
    base = (al > .5).mean()
    # Same rule as needles.gdshader: alpha * min(1 + lod * k, cap) against 0.5, relative to the mip-0 coverage.
    variants = {'k0.35': (.35, 99), 'k0.15': (.15, 99), 'off': (0, 1), 'k0.35_cap1.5': (.35, 1.5), 'k0.25_cap1.3': (.25, 1.3)}
    while m.shape[0] >= 8:
        row = {'mip': level, 'size': m.shape[0], 'plain': float((m > .5).mean() / base), 'mean_alpha': float(m.mean() / al.mean())}
        for key, (k, cap) in variants.items():
            row[key] = float((np.clip(m * min(1 + level * k, cap), 0, 1) > .5).mean() / base)
        rows.append(row)
        m = m.reshape(m.shape[0] // 2, 2, m.shape[1] // 2, 2).mean((1, 3))
        level += 1
    edge = float(((al > .02) & (al < .98)).mean())
    stats = {'coverage_1024': float(base), 'edge_texels': edge, 'fill_cell': fill_full, 'fill_cropped': fill_crop, 'fill_trapezoid': fill_trap, 'mips': rows,
             'note': 'mean_alpha = true coverage at that mip relative to mip 0; a variant over it fattens, under it thins'}
    (REPORT / 'atlas_mips.json').write_text(json.dumps(stats, indent=1))
    K.save_png(np.concatenate([results[1024][..., None].repeat(3, 2), np.ones((1024, 1024, 1))], 2)[::-1], str(REPORT / 'atlas_alpha.png'))
    for prefix, limit in (('needle', 1024), ('needle_half', 512)):
        for key in ('albedo', 'normal'):
            write_tex_import(prefix + '_' + key + '.png', limit, key == 'normal')
    K.log('A3 atlas', json.dumps(stats))


def trapezoid(sub, pad=5):
    """Tightest trapezoid (horizontal bottom and top edges, the crop's own) around the drawing: fewer alpha-tested
    fragments for the same two triangles. sub: alpha of the crop, row 0 = top. Returns the corners as
    [x bottom-left, x bottom-right, x top-left, x top-right] in crop fractions, and the area fraction."""
    h, w = sub.shape
    on = sub > .02
    rows = [(1 - (r + .5) / h, (np.where(on[r])[0][0] - pad) / w, (np.where(on[r])[0][-1] + 1 + pad) / w) for r in range(h) if on[r].any()]
    ys = np.array([r[0] for r in rows])
    lo = np.array([r[1] for r in rows])
    hi = np.array([r[2] for r in rows])
    best_l, best_r = (0.0, 0.0), (1.0, 1.0)
    for a in np.linspace(0, 1, 101):  # left edge x = a + (b - a) y
        ok = ys > 1e-3
        if (a > lo[~ok]).any() or a * (1 - ys[ys >= .999]).sum() > 1e9:
            continue
        b = np.min((lo[ok] - a * (1 - ys[ok])) / ys[ok]) if ok.any() else 1.0
        b = float(np.clip(b, 0, 1))
        if (a + (b - a) * ys <= lo + 1e-6).all() and a + b > sum(best_l):
            best_l = (float(a), b)
    for c in np.linspace(0, 1, 101):  # right edge x = c + (d - c) y
        ok = ys > 1e-3
        if (c < hi[~ok]).any():
            continue
        d = np.max((hi[ok] - c * (1 - ys[ok])) / ys[ok]) if ok.any() else 0.0
        d = float(np.clip(d, 0, 1))
        if (c + (d - c) * ys >= hi - 1e-6).all() and c + d < sum(best_r):
            best_r = (float(c), d)
    trap = [best_l[0], best_r[0], best_l[1], best_r[1]]
    area = ((trap[1] - trap[0]) + (trap[3] - trap[2])) / 2
    return trap, float(area)


def write_tex_import(stem, limit, normal):
    settings = OUT / (stem + '.import')
    settings.write_text(f'''[remap]
importer="texture"
type="CompressedTexture2D"
[deps]
source_file="res://debug/tree_a3/rev/{stem}"
[params]
compress/mode=2
compress/normal_map={1 if normal else 2}
mipmaps/generate=true
process/fix_alpha_border=true
process/size_limit={limit}
detect_3d/compress_to=0
''', encoding='utf8')


def bark_half():
    """1024 and 512 copies of the library bark (the library itself imports at 512) for the 512/1024 comparison (box filter, normal renormalised)."""
    for key in ('albedo', 'normal', 'orm'):
        im = bpy.data.images.load(str(Path(K.ROOT) / 'godot/assets/materials/bark' / (key + '.webp')))
        im.colorspace_settings.name = 'Non-Color'
        data = K.image_array(im)[..., :3]
        h = data.shape[0]
        K.log('A3 library bark', key, data.shape)
        for size, prefix in ((1024, 'bark_full_'), (512, 'bark_half_')):
            f = h // size
            small = data.reshape(size, f, size, f, 3).mean((1, 3))
            if key == 'normal':
                v = small * 2 - 1
                small = .5 + .5 * v / np.linalg.norm(v, axis=2, keepdims=True)
            K.save_png(small, str(OUT / (prefix + key + '.png')))
            write_tex_import(prefix + key + '.png', size, key == 'normal')
        bpy.data.images.remove(im)


# ------------------------------------------------------------------ skeleton

class Limb:
    def __init__(self, pts, radii, kind, depth=0, parent=None, t_on_parent=0.0, foliage_from=1.1, tone=None, broken=False):
        self.pts = np.asarray(pts, float)
        self.radii = np.asarray(radii, float)
        self.kind = kind  # trunk, root, branch, twig, dead, leader
        self.depth = depth
        self.parent = parent
        self.t = t_on_parent
        self.foliage_from = foliage_from
        self.tone = tone
        self.broken = broken
        seg = np.linalg.norm(np.diff(self.pts, axis=0), axis=1)
        self.length = float(seg.sum())
        self.s = np.concatenate([[0], np.cumsum(seg)])

    def at(self, f):
        """Point, tangent and radius at arc fraction f."""
        s = f * self.length
        i = int(np.clip(np.searchsorted(self.s, s) - 1, 0, len(self.pts) - 2))
        u = (s - self.s[i]) / max(self.s[i + 1] - self.s[i], 1e-9)
        p = self.pts[i] + (self.pts[i + 1] - self.pts[i]) * u
        r = self.radii[i] + (self.radii[i + 1] - self.radii[i]) * u
        return p, unit(self.pts[i + 1] - self.pts[i]), r


def resample(limb, n, end=1.0):
    pts, rad = [], []
    for f in np.linspace(0, end, n):
        p, _, r = limb.at(f)
        pts.append(p)
        rad.append(r)
    return np.array(pts), np.array(rad)


class Tree:
    def __init__(self, seed, height):
        self.rng = np.random.default_rng(seed)
        self.seed = seed
        self.H = height
        self.limbs = []
        self.trunk = None
        self.root_dirs = []

    def axis_at(self, z):
        return self.trunk.at(np.clip((z + .35) / (self.H + .35), 0, 1))

    def make_trunk(self, R0, lean, wobble, top=1.0):
        rng = self.rng
        n = 30
        z = np.linspace(-.35, self.H * top, n)
        t = np.clip(z / self.H, 0, 1)
        la = rng.uniform(0, 2 * math.pi)
        ph = rng.uniform(0, 6.3, 4)
        x = lean * math.cos(la) * self.H * t ** 1.2 + wobble * self.H * (.04 * np.sin(math.pi * t * 1.3 + ph[0]) + .014 * np.sin(math.pi * t * 3.3 + ph[1]) - .04 * math.sin(ph[0]))
        y = lean * math.sin(la) * self.H * t ** 1.2 + wobble * self.H * (.04 * np.sin(math.pi * t * 1.1 + ph[2]) + .014 * np.sin(math.pi * t * 2.9 + ph[3]) - .04 * math.sin(ph[2]))
        x -= x[np.argmin(abs(z))]
        y -= y[np.argmin(abs(z))]
        r = R0 * (1 - .86 * t ** .85) + .012
        self.trunk = Limb(np.stack([x, y, z], 1), r, 'trunk', tone='trunk')
        self.R0 = R0
        self.limbs.append(self.trunk)

    def make_roots(self, count, reach):
        rng = self.rng
        az0 = rng.uniform(0, 2 * math.pi)
        for k in range(count):
            az = az0 + 2 * math.pi * k / count + rng.normal(0, .32)
            self.root_dirs.append((az, 0))
            d = np.array([math.cos(az), math.sin(az), 0])
            L = reach * rng.uniform(.4, .75) * (self.R0 / .16) ** .6
            z0 = rng.uniform(.26, .4)  # starts inside the buttress lobe, so the flare runs into the root
            base = self.axis_at(z0)[0]
            pts, rad = [], []
            side = np.cross(d, UP)
            curl = rng.normal(0, .2)
            r0 = self.R0 * rng.uniform(.44, .6)
            for i in range(7):
                f = i / 6
                p = base + d * (self.R0 * (.05 + .3 * f) + L * f) + side * L * (curl * f * f + .1 * math.sin(f * 4 + k))
                p[2] = z0 * (1 - f) ** 2.4 + .01 - .3 * f ** 1.6 + .015 * math.sin(f * 9 + k)
                pts.append(p)
                rad.append(r0 * (1 - .72 * f) + .01)
            self.limbs.append(Limb(pts, rad, 'root', depth=1, parent=self.trunk, tone='root'))

    def branch(self, parent, f, az, elev, L, droop, upturn, depth, n=6, radius=None, foliage_from=.55, kind='branch', wobble=.08):
        rng = self.rng
        p0, tan, pr = parent.at(f)
        d0 = np.array([math.cos(elev) * math.cos(az), math.cos(elev) * math.sin(az), math.sin(elev)])
        if radius is None:
            radius = min(pr * .78, .011 + .03 * L) if kind != 'dead' else min(pr * .5, .016 + .03 * L)
        start = p0 + d0 * pr * .2
        side = unit(np.cross(d0, UP)) if abs(d0[2]) < .95 else np.array([1, 0, 0])
        ph = rng.uniform(0, 6.3)
        pts, rad = [], []
        for i in range(n + 1):
            t = i / n
            p = start + d0 * L * t
            p = p + UP * L * (-droop * t * t + upturn * t ** 3)
            p = p + side * L * wobble * math.sin(t * 3.4 + ph) * t
            pts.append(p)
            rad.append(radius * ((1 - .45 * t) if kind == 'dead' else (1 - .82 * t ** .9)) + .004)
        lb = Limb(pts, rad, kind, depth=depth, parent=parent, t_on_parent=f, foliage_from=foliage_from, tone=kind)
        self.limbs.append(lb)
        return lb

    def secondaries(self, limb, count, rel, from_f=.25, to_f=.85, spread=(38, 62), foliage_from=.25, lift=.12):
        rng = self.rng
        out = []
        sgn = 1 if rng.random() < .5 else -1
        for k in range(count):
            f = from_f + (to_f - from_f) * (k + rng.uniform(.15, .85)) / count
            p, d, r = limb.at(f)
            side = unit(np.cross(d, UP)) if abs(d[2]) < .95 else np.array([1, 0, 0])
            ang = math.radians(rng.uniform(*spread)) * sgn
            nd = unit(d * math.cos(ang) + side * math.sin(ang) + UP * rng.normal(lift, .12))
            az = math.atan2(nd[1], nd[0])
            el = math.asin(np.clip(nd[2], -1, 1))
            L = limb.length * rel * (1 - .55 * f) * rng.uniform(.75, 1.2)
            out.append(self.branch(limb, f, az, el, L, .1, .3, limb.depth + 1, n=3, radius=r * .6, foliage_from=foliage_from, kind='twig', wobble=.06))
            sgn = -sgn
        return out


def envelope(u, shape):
    if shape == 'plates':
        return (.45 + .75 * u) * (1 - u) ** .55
    if shape == 'umbrella':
        return (.55 + .55 * u) * (1 - u) ** .3
    return math.sin(math.pi * min(u * 1.05, 1)) ** .7 * (1 - .25 * u) + .05


def grow(spec):
    """Three branching approaches share the trunk and root builder, not the crown logic."""
    T = Tree(spec['seed'], spec['height'])
    rng = T.rng
    H = T.H
    T.make_trunk(spec['R0'], spec['lean'], spec['wobble'], top=spec.get('top', 1.0))
    T.make_roots(spec['roots'], spec['root_reach'])
    cb = spec['crown_base'] * H
    Lmax = spec['Lmax']
    mode = spec['mode']
    holders = [T.trunk]
    if mode == 'fork':
        # Sympodial top: the trunk ends at the fork, two or three leaders carry the upper crown.
        fz = spec['fork'] * H
        f_fork = (fz + .35) / (H * spec.get('top', 1.0) + .35)
        p, d, r = T.trunk.at(f_fork)
        leaders = []
        for k in range(spec['leaders']):
            az = rng.uniform(0, 2 * math.pi) + k * 2 * math.pi / spec['leaders']
            el = math.radians(rng.uniform(58, 72))
            L = H * rng.uniform(.3, .4)
            lb = T.branch(T.trunk, f_fork, az, el, L, -.05, .12, 1, n=8, radius=r * .82, foliage_from=.6, kind='leader', wobble=.1)
            lb.radii[-1] = .012
            leaders.append(lb)
        holders = leaders
    # Primary branches.
    primaries = []
    if mode in ('plates', 'fork'):
        z = cb + rng.uniform(0, .2)
        tier = 0
        while z < H * .97:
            nb = rng.choice([1, 2, 2, 3, 3]) if mode == 'plates' else rng.choice([1, 2])
            base_az = rng.uniform(0, 2 * math.pi)
            for j in range(nb):
                zz = z + rng.normal(0, .06)
                u = (zz - cb) / (H - cb)
                az = base_az + j * 2 * math.pi / nb + rng.normal(0, .5)
                holder = T.trunk
                fz = (zz + .35) / (H * spec.get('top', 1.0) + .35)
                if mode == 'fork' and zz > spec['fork'] * H:
                    holder = holders[int(rng.integers(len(holders)))]
                    fz = np.clip((zz - spec['fork'] * H) / (holder.length * .9), .12, .92)
                    u = .6 + .4 * fz
                if holder is T.trunk and fz >= .985:
                    continue
                L = Lmax * envelope(np.clip(u, 0, 1), 'plates' if mode == 'plates' else 'umbrella') * rng.uniform(.75, 1.2)
                el = math.radians(spec.get('el0', -14) + spec.get('el_rise', 48) * u + rng.normal(0, 9))
                if L < .25:
                    continue
                lb = T.branch(holder, fz, az, el, L, spec['droop'] * L / Lmax, spec['upturn'], 1, n=6, foliage_from=spec['foliage_from'])
                if rng.random() < spec['broken']:
                    lb.broken = True
                primaries.append(lb)
            z += rng.uniform(*spec['tier_gap'])
            tier += 1
        if mode == 'fork':
            for lb in holders:
                nl = spec.get('leader_branches', 3)
                for k in range(nl):
                    f = .45 + .5 * k / nl + rng.uniform(0, .1)
                    p, d, r = lb.at(f)
                    az = math.atan2(d[1], d[0]) + rng.normal(0, 1.1)
                    primaries.append(T.branch(lb, f, az, math.radians(rng.uniform(5, 35)), Lmax * rng.uniform(.4, .7) * (1.1 - .4 * f), .12, .3, 2, n=5, foliage_from=spec['foliage_from']))
    else:  # scattered: single branches at irregular spacing, random azimuth
        z = cb
        while z < H * .95:
            u = (z - cb) / (H - cb)
            az = rng.uniform(0, 2 * math.pi)
            L = Lmax * envelope(u, 'ovoid') * rng.uniform(.7, 1.25)
            el = math.radians(-4 + 34 * u + rng.normal(0, 10))
            fz = (z + .35) / (H + .35)
            lb = T.branch(T.trunk, fz, az, el, L, spec['droop'] * L / Lmax, spec['upturn'], 1, n=5, foliage_from=spec['foliage_from'])
            if rng.random() < spec['broken']:
                lb.broken = True
            primaries.append(lb)
            z += rng.uniform(*spec['tier_gap'])
    for lb in primaries:
        count = int(np.clip(round(lb.length / spec['sec_spacing']), 0, spec.get('sec_max', 5)))
        T.secondaries(lb, count, spec['sec_rel'], foliage_from=spec['sec_foliage'], lift=spec.get('sec_lift', .12), spread=spec.get('sec_spread', (38, 62)))
    # Dead branches and stubs below the crown, a few dry twigs inside it.
    z = rng.uniform(.9, 1.4)
    while z < cb:
        fz = (z + .35) / (H + .35)
        L = rng.uniform(.08, .38) * (.6 + .6 * z / cb)
        T.branch(T.trunk, fz, rng.uniform(0, 2 * math.pi), math.radians(rng.uniform(-35, 5)), L, .1, 0, 1, n=2, kind='dead', foliage_from=9)
        z += rng.uniform(*spec['dead_gap'])
    for k in range(spec['dry_twigs']):
        z = cb + rng.uniform(.05, .45) * (H - cb)
        T.branch(T.trunk, (z + .35) / (H + .35), rng.uniform(0, 2 * math.pi), math.radians(rng.uniform(-30, 5)), rng.uniform(.2, .42), .2, 0, 1, n=3, kind='dead', foliage_from=9)
    T.spec = spec
    return T


# ------------------------------------------------------------------ mesh building

class MB:
    def __init__(self):
        self.v, self.uv, self.uv2, self.col, self.nrm, self.f, self.mat = [], [], [], [], [], [], []

    def vert(self, p, uv, uv2, col, n=None):
        self.v.append(tuple(map(float, p)))
        self.uv.append(uv)
        self.uv2.append(uv2)
        self.col.append(col)
        self.nrm.append(n)
        return len(self.v) - 1

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


def tube(mb, T, limb, sides, rings, lod, cap=False):
    """Irregular swept tube. Physical UV (BARK_M per repeat): u around (circumference), v along the arc. UV2 = seam
    fraction (x) and the circumference in repeats (y) for the shader's seam blend."""
    pts, rad = resample(limb, rings, {"twig": .72, "branch": .9}.get(limb.kind, 1.0) if not limb.broken else 1.0)
    n = len(pts)
    tan = np.array([unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]) for i in range(n)])
    N = unit(np.cross(tan[0], [0, 0, 1]) if abs(tan[0][2]) < .9 else np.cross(tan[0], [1, 0, 0]))
    frames = []
    for i in range(n):
        N = unit(N - np.dot(N, tan[i]) * tan[i])
        frames.append((N, np.cross(tan[i], N)))
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    seed = T.seed + 17 * len(mb.f)
    trunk = limb.kind == 'trunk'
    base_idx = len(mb.v)
    ring_ids = []
    for i in range(n):
        Nn, Bb = frames[i]
        th = np.linspace(0, 2 * math.pi, sides + 1)
        r = np.full(sides + 1, rad[i])
        z = pts[i][2]
        circ_pts = np.stack([np.cos(th) * 1.3, np.sin(th) * 1.3, np.full(sides + 1, s[i] * .9 + seed % 97)], 1)
        irregular = (K.fbm3(circ_pts, seed, 2) - .5) * (.22 if trunk else .3)
        r = r * (1 + irregular)
        if trunk and lod < 2:
            # bark plates: ridged noise stretched along the stem
            rp = np.stack([np.cos(th) * 4, np.sin(th) * 4, np.full(sides + 1, s[i] * 1.6)], 1)
            ridge = 1 - abs(2 * K.noise3(rp, seed + 5) - 1)
            r = r * (1 + .05 * ridge * (z < T.H * .45))
        if trunk and z < 1.2:
            # root flare and buttress lobes towards the roots
            flare = 1 + .3 * math.exp(-max(z, 0) / .24)
            lobe = np.zeros(sides + 1)
            for az, _ in T.root_dirs:
                # angle of each ring direction in world xy
                dirs = np.outer(np.cos(th), Nn) + np.outer(np.sin(th), Bb)
                ang = np.arctan2(dirs[:, 1], dirs[:, 0])
                lobe += np.clip(np.cos(ang - az), 0, 1) ** 12
            r = r * flare * (1 + .7 * lobe * math.exp(-max(z, 0) / .34))
        C = 2 * math.pi * float(r.mean()) / BARK_M
        ids = []
        for j in range(sides + 1):
            off = r[j] * (math.cos(th[j]) * Nn + math.sin(th[j]) * Bb)
            if limb.kind == 'root':
                off[2] *= .62
            p = pts[i] + off
            ids.append(mb.vert(p, (C * j / sides, s[i] / BARK_M), (j / sides, C), None))
        ring_ids.append(ids)
    for i in range(n - 1):
        a, b = ring_ids[i], ring_ids[i + 1]
        for j in range(sides):
            mb.f.append((a[j], a[j + 1], b[j + 1], b[j]))
            mb.mat.append(0)
    if cap:
        last = ring_ids[-1]
        c = mb.vert(pts[-1] + tan[-1] * rad[-1] * .4, (0, s[-1] / BARK_M + .02), (0, -1), None)
        for j in range(sides):
            mb.f.append((last[j], last[j + 1], c))
            mb.mat.append(0)
    limb.mesh_range = (base_idx, len(mb.v))


def crown_shade(T, p):
    return float(np.clip(crown_shade_raw(T, p), T.spec.get('shade_min', .45), 1.05))


def crown_shade_raw(T, p):
    """Interior darkening of the crown: distance to the trunk axis against the local crown radius."""
    ax = T.axis_at(p[2])[0]
    d = np.linalg.norm((p - ax)[:2])
    cb = T.spec['crown_base'] * T.H
    u = np.clip((p[2] - cb) / (T.H - cb), 0, 1)
    rad = max(T.spec['Lmax'] * envelope(u, 'plates') * .9, .4)
    return .5 + .55 * d / rad + .25 * u


def clusters_for(T, limbs, spacing, size, lod_scale=1.0):
    rng = np.random.default_rng(T.seed + 99)
    out = []
    for lb in limbs:
        if lb.foliage_from > 1 or lb.kind == 'trunk':
            continue
        end = .78 if lb.broken else 1.0
        f = lb.foliage_from + rng.uniform(0, .08)
        step = spacing / max(lb.length, .2)
        vigor = .75 + .35 * min(lb.length / T.spec['Lmax'], 1)
        if rng.random() < T.spec.get('skip_limb', 0.0) and lb.kind == 'twig':
            continue  # an open twig: bare, keeps the crown airy
        while f <= end:
            tip = f + step > end
            if tip or rng.random() > T.spec['gaps']:
                p, d, r = lb.at(min(f, 1))
                cell = 3 if rng.random() < T.spec['dry'] else (1 if tip else (2 if rng.random() < .35 else 0))
                out.append({'p': p, 'd': d, 'size': size * vigor * rng.uniform(.75, 1.2) * (.85 if tip else 1.0), 'cell': cell, 'limb': lb, 'f': f})
            f += step * rng.uniform(.75, 1.35)
    # crown top tuft(s)
    top_limbs = [lb for lb in T.limbs if lb.kind in ('trunk', 'leader')]
    for lb in top_limbs:
        p, d, r = lb.at(.985)
        out.append({'p': p, 'd': unit(d + UP), 'size': size * .9, 'cell': 1, 'limb': lb, 'f': 1})
    return out


def merge_clusters(cl, bin_m, keep):
    """Far LOD foliage: spatial bins -> one larger cluster each (largest member kept, size grows with the bin)."""
    bins = {}
    for c in cl:
        key = tuple(np.floor(c['p'] / bin_m).astype(int))
        bins.setdefault(key, []).append(c)
    out = []
    for members in bins.values():
        m = max(members, key=lambda c: c['size'])
        c = dict(m)
        c['p'] = np.mean([x['p'] for x in members], 0)
        c['d'] = unit(np.sum([x['d'] for x in members], 0))
        c['size'] = m['size'] * min(1 + .15 * (len(members) - 1), 1.3)
        c['cell'] = 1 if m['cell'] == 3 else m['cell']
        out.append(c)
    out.sort(key=lambda c: -c['size'])
    return out[:keep]


RECTS = None


def cards(mb, T, cl, quads, rng):
    """Cropped cards (atlas_rects.json): the card's twig base sits on the carrying limb. Pads lie along the twig with
    the face turned up; terminal tufts (cell 1) get a second, crossing quad."""
    global RECTS
    if RECTS is None:
        RECTS = json.loads((OUT / 'atlas_rects.json').read_text())
    for c in cl:
        rect = RECTS[c['cell']]
        d = unit(c['d'] + UP * rng.uniform(.12, .45) * (2.0 if c['cell'] == 1 else 1.0))
        side0 = unit(np.cross(d, UP)) if abs(d[2]) < .97 else np.array([1, 0, 0])
        roll = rng.uniform(-.4, .4)
        shade = crown_shade(T, c['p'])
        tint = rng.uniform(.88, 1.1)
        hue = rng.normal(0, .035)
        nq = quads if c['cell'] == 1 or quads == 1 else 1
        if c.get('cross') and quads == 2:
            nq = 2
        for q in range(nq):
            sz = c['size'] * (1 if q == 0 else .85)
            ang = roll + (0 if q == 0 else math.pi / 2 + rng.uniform(-.3, .3))
            side = rotate(side0, d, ang)
            dd = d if q == 0 else unit(d + UP * .2)
            fn0 = unit(np.cross(side, dd))
            swing = rng.uniform(-.3, .3)
            dd = rotate(dd, fn0, swing)
            side = rotate(side, fn0, swing)
            w = sz * rect['aspect']
            bu, bv = rect['base']
            p0 = c['p'] - dd * sz * bv - side * w * (bu - .5)
            xs = rect.get('trap', [0, 1, 0, 1]) if T.spec.get('trap', False) else [0, 1, 0, 1]
            corners = [p0 + side * w * (xs[0] - .5), p0 + side * w * (xs[1] - .5), p0 + side * w * (xs[3] - .5) + dd * sz, p0 + side * w * (xs[2] - .5) + dd * sz]
            u0, v0, u1, v1 = rect['uv']
            uvs = [(u0 + (u1 - u0) * xs[0], v0), (u0 + (u1 - u0) * xs[1], v0), (u0 + (u1 - u0) * xs[3], v1), (u0 + (u1 - u0) * xs[2], v1)]
            face_n = unit(np.cross(side, dd))
            ax = T.axis_at(c['p'][2])[0]
            ids = []
            for k, p in enumerate(corners):
                radial = p - ax + np.array([0, 0, .35])
                radial = unit(radial)
                fnn = face_n if np.dot(face_n, radial) >= 0 else -face_n
                n = unit(.62 * radial + .3 * fnn + .2 * UP)
                reach = np.clip(np.linalg.norm((p - ax)[:2]) / (2.2 * T.spec.get('scale', 1.0)), .15, 1)
                wind = reach * (.3 if k < 2 else 1.0)
                tip_light = 1.0 if k < 2 else 1.08
                up = max(n[2], 0.0)
                g = shade * tint * tip_light
                col = (g * (1 + hue) * (1 + .2 * up), g * (1 + .17 * up), g * (1 - hue) * (1 - .03 * up), wind)
                ids.append(mb.vert(p, (uvs[k][0], uvs[k][1]), (0, 0), col, n))
            mb.f.append(tuple(ids))
            mb.mat.append(1)


def bark_colours(T, mb, ao):
    """rgb = tone * AO, a = 1 - moss. Tone: grey-brown plates low, warm orange-red upper trunk and limbs."""
    cols = []
    rng = np.random.default_rng(T.seed + 3)
    for i, p in enumerate(mb.v):
        pass
    return cols


def build_mesh(T, lod, budget):
    """lod 0/1/2 -> Blender object with two materials (pine_bark, pine_needles)."""
    mb = MB()
    rng = np.random.default_rng(T.seed + 1000 * lod)
    spec = T.spec
    sides = {0: (10, 6, 4, 3), 1: (7, 4, 3, 0), 2: (5, 0, 3, 0)}[lod]
    rings = {0: 24, 1: 12, 2: 5}[lod]
    tone_of = []
    trunk_tris = 0
    # Only the longest twigs get a bark tube (the rest read through the card's own drawn twig).
    twigs = sorted([lb for lb in T.limbs if lb.kind == 'twig'], key=lambda lb: -lb.length)
    long_twigs = {id(lb) for lb in twigs[:spec.get('twig_tubes', 24)] if lb.length > .4}
    for lb in T.limbs:
        start = len(mb.v)
        if lb.kind == 'trunk':
            tube(mb, T, lb, sides[0], rings, lod)
        elif lb.kind == 'leader':
            tube(mb, T, lb, max(sides[0] - 3, 4), max(rings // 3, 3), lod)
        elif lb.kind == 'root':
            if lod == 2 or (lod == 1 and lb.radii[0] < T.R0 * .4):
                continue
            tube(mb, T, lb, sides[1], 5 if lod == 0 else 3, lod)
        elif lb.kind in ('branch', 'dead'):
            if lod == 2 and (lb.kind == 'dead' or lb.length < spec['Lmax'] * .55):
                continue
            if lod == 1 and lb.kind == 'dead' and lb.length < .35:
                continue
            segs = {0: 3, 1: 2, 2: 1}[lod] if lb.kind == 'branch' else 1
            tube(mb, T, lb, sides[2] if lb.kind == 'branch' else 3, segs + 1, lod, cap=lb.kind == 'dead' or lb.broken)
        elif lb.kind == 'twig':
            if sides[3] == 0:
                continue
            if id(lb) not in long_twigs:
                continue
            tube(mb, T, lb, sides[3], 2, lod)
        tone_of += [lb] * (len(mb.v) - start)
        if lb.kind in ('trunk', 'root', 'leader'):
            trunk_tris = mb.tris()
    bark_tris = mb.tris()
    # Foliage within the remaining budget.
    room = budget['total'] - bark_tris
    holders = [lb for lb in T.limbs if lb.kind in ('branch', 'twig', 'leader')]
    spacing = spec['spacing']
    cl = clusters_for(T, holders, spacing, spec['card'])
    def quads_of(cs):
        return sum(2 if c['cell'] == 1 or c.get('cross') else 1 for c in cs)
    while quads_of(cl) < room // 2 and spacing > .05:
        # small trees: denser clusters until the LOD0 card budget is used
        spacing *= .88
        cl = clusters_for(T, holders, spacing, spec['card'])
    crng = np.random.default_rng(T.seed + 7)
    for c in cl:
        c['cross'] = c['cell'] != 1 and crng.random() < spec.get('cross_pads', 0.0)
    if lod == 0:
        quads = 2
        while quads_of(cl) > room // 2:
            order = rng.permutation(len(cl))
            cl = [cl[i] for i in sorted(order[:len(cl) - max(1, (quads_of(cl) - room // 2) // 2)])]
    else:
        # Far LODs: an even subsample of the LOD0 clusters, each card grown to keep the crown's coverage; the top
        # stays at its LOD0 size so the silhouette does not rise at the switch. One quad each, tufts not crossed.
        quads = 1
        keep = room // 2
        grow = min(1.6 if lod == 1 else 1.8, math.sqrt(max(quads_of(cl), 1) / max(keep, 1)))
        order = rng.permutation(len(cl))
        cl = [dict(cl[i]) for i in sorted(order[:keep])]
        top = max(c['p'][2] for c in cl)
        for c in cl:
            c['size'] *= 1 + (grow - 1) * np.clip((top - .6 - c['p'][2]) / 1.2, 0, 1)
            if c['cell'] in (3, 1):
                c['cell'] = 0 if c['cell'] == 3 else 1
    cards(mb, T, cl, quads, rng)
    mb.trunk_tris = trunk_tris
    return mb, tone_of, bark_tris


def finish(mb, T, tone_of, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mb.v, [], mb.f)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for fam in ('pine_bark', 'pine_needles'):
        me.materials.append(bpy.data.materials.get(fam) or bpy.data.materials.new(fam))
    me.polygons.foreach_set('material_index', mb.mat)
    nl = len(me.loops)
    vi = np.empty(nl, np.int64)
    me.loops.foreach_get('vertex_index', vi)
    uv = np.array(mb.uv, np.float32)[vi]
    uv2 = np.array(mb.uv2, np.float32)[vi]
    l1 = me.uv_layers.new(name='UVMap')
    l1.data.foreach_set('uv', uv.ravel())
    l2 = me.uv_layers.new(name='UV2')
    l2.data.foreach_set('uv', uv2.ravel())
    me.uv_layers.active = l1
    # Normals: bark smooth across the duplicated seam (welded by position), cards keep their bent normals.
    V = np.array(mb.v)
    vn = np.zeros_like(V)
    for f, m in zip(mb.f, mb.mat):
        if m != 0:
            continue
        a, b, c = V[f[0]], V[f[1]], V[f[2]]
        fn = np.cross(b - a, c - a)
        for i in f:
            vn[i] += fn
    key = {}
    for i, p in enumerate(mb.v):
        if mb.nrm[i] is None:
            key.setdefault(tuple(np.round(p, 5)), []).append(i)
    for ids in key.values():
        s = vn[ids].sum(0)
        vn[ids] = s
    for i in range(len(V)):
        if mb.nrm[i] is not None:
            vn[i] = mb.nrm[i]
    vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
    me.normals_split_custom_set_from_vertices([tuple(v) for v in vn])
    return ob, vn


def bark_vertex_colours(T, mb, tone_of, ao_v, vn):
    rng = np.random.default_rng(T.seed + 5)
    cols = list(mb.col)
    H = T.H
    for i, p in enumerate(mb.v):
        if mb.col[i] is not None:
            continue
        lb = tone_of[i]
        z = p[2]
        u = np.clip((z - H * .3) / (H * .35), 0, 1)
        if lb.kind in ('trunk', 'root'):
            tone = np.array([1.0, .97, .94]) * (1 - u) + np.array([1.42, 1.0, .74]) * u
            if lb.kind == 'root':
                tone = tone * .9
        elif lb.kind == 'dead':
            tone = np.array([.92, .9, .88])
        else:
            tone = np.array([1.3, .95, .74])
        n = vn[i]
        moss_noise = K.fbm3(np.array([p]) * 2.3, T.seed + 9)[0]
        moss = np.clip((.75 - z) / .6, 0, 1) * np.clip(.35 + .9 * n[1] + .5 * (moss_noise - .5), 0, 1)  # north (+y) side
        if lb.kind == 'root':
            moss = np.clip(moss * .7 + .2 * max(n[2], 0) * (moss_noise > .55), 0, 1)
        damp = np.clip((.5 - z) / .5, 0, 1)
        c = tone * ao_v[i] * (1 - .28 * damp)
        cols[i] = (float(c[0]), float(c[1]), float(c[2]), float(1 - moss * .85))
    return cols


def set_colours(ob, mb, cols):
    me = ob.data
    nl = len(me.loops)
    vi = np.empty(nl, np.int64)
    me.loops.foreach_get('vertex_index', vi)
    c = np.array(cols, np.float32)[vi]
    at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    at.data.foreach_set('color', c.ravel())
    me.color_attributes.active_color = at
    me.color_attributes.render_color_index = me.color_attributes.find('Col')


def vertex_ao(ob, mb):
    """Cycles AO of the bark (ground plane present, foliage hidden) averaged to vertices."""
    me = ob.data
    ground = bpy.data.objects.get('ao_ground')
    if ground is None:
        gm = bpy.data.meshes.new('ao_ground')
        gm.from_pydata([(-20, -20, 0), (20, -20, 0), (20, 20, 0), (-20, 20, 0)], [], [(0, 1, 2, 3)])
        ground = bpy.data.objects.new('ao_ground', gm)
        bpy.context.collection.objects.link(ground)
    # Temporary bark-only copy so cards do not occlude.
    tmp_me = me.copy()
    tmp = bpy.data.objects.new('ao_tmp', tmp_me)
    bpy.context.collection.objects.link(tmp)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(tmp_me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 1], context='FACES')
    bm.to_mesh(tmp_me)
    bm.free()
    ob.hide_render = True
    bpy.context.scene.render.engine = 'CYCLES'
    ao = K.bake_vertex_ao(tmp, samples=64, distance=1.2)
    vi = np.empty(len(tmp_me.loops), np.int64)
    tmp_me.loops.foreach_get('vertex_index', vi)
    co = np.empty(len(tmp_me.vertices) * 3)
    tmp_me.vertices.foreach_get('co', co)
    co = co.reshape(-1, 3)
    acc = {}
    for li, v in enumerate(vi):
        k = tuple(np.round(co[v], 4))
        acc.setdefault(k, []).append(ao[li])
    out = np.ones(len(mb.v))
    for i, p in enumerate(mb.v):
        k = tuple(np.round(p, 4))
        if k in acc:
            out[i] = .25 + .75 * float(np.mean(acc[k]))
    bpy.data.objects.remove(tmp)
    ob.hide_render = False
    return out


BUDGET = {0: {'total': 2700}, 1: {'total': 1200}, 2: {'total': 380}}


def export_tree(spec, name, lods=(0, 1, 2), preview=None):
    stats = {}
    for lod in lods:
        K.reset()
        T = grow(spec)
        mb, tone_of, bark_tris = build_mesh(T, lod, BUDGET[lod])
        ob, vn = finish(mb, T, tone_of, name + '_lod' + str(lod))
        ao_v = vertex_ao(ob, mb)
        cols = bark_vertex_colours(T, mb, tone_of, ao_v, vn)
        set_colours(ob, mb, cols)
        stem = name + '_lod' + str(lod)
        tris = K.export_glb([ob], stem)
        write_scene_import(stem)
        box_min = np.min(mb.v, 0)
        box_max = np.max(mb.v, 0)
        stats[lod] = {'tris': tris, 'bark': bark_tris, 'trunk': mb.trunk_tris, 'branches': bark_tris - mb.trunk_tris, 'needles': tris - bark_tris, 'cards': (tris - bark_tris) // 2, 'vertices': len(mb.v),
                      'height': float(box_max[2]), 'crown_w': float(max(box_max[0] - box_min[0], box_max[1] - box_min[1])),
                      'limbs': {k: sum(1 for lb in T.limbs if lb.kind == k) for k in ('root', 'branch', 'twig', 'dead', 'leader')}}
        K.log('A3', stem, json.dumps(stats[lod]))
        if preview is not None and lod == 0:
            preview.append(stem)
    return stats


def write_scene_import(stem):
    settings = OUT / (stem + '.glb.import')
    settings.write_text(f'''[remap]
importer="scene"
importer_version=1
type="PackedScene"
[deps]
source_file="res://debug/tree_a3/rev/{stem}.glb"
[params]
meshes/ensure_tangents=true
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
''', encoding='utf8')


# ------------------------------------------------------------------ candidates and variations

BASE = {'height': 6.0, 'R0': .17, 'lean': .03, 'wobble': .5, 'roots': 6, 'root_reach': 1.25, 'gaps': .12, 'dry': .05,
        'card': .85, 'spacing': .16, 'dead_gap': (.18, .4), 'dry_twigs': 3}
CANDIDATES = {
    # A: layered plates. Loose pseudo-whorls of 1-3 limbs at irregular gaps, foliage on the outer limb only.
    'pine_a': dict(BASE, seed=31001, mode='plates', crown_base=.42, Lmax=2.6, droop=.32, upturn=.35, tier_gap=(.28, .7),
                   foliage_from=.42, sec_spacing=.38, sec_rel=.42, sec_foliage=.3, broken=.12),
    # B: forked umbrella. The stem forks into leaders; few heavy sinuous lower limbs, broad flat top.
    'pine_b': dict(BASE, seed=32001, mode='fork', crown_base=.5, fork=.66, leaders=2, Lmax=2.5, droop=.42, upturn=.5,
                   tier_gap=(.35, .8), foliage_from=.45, sec_spacing=.42, sec_rel=.4, sec_foliage=.35, broken=.15, card=1.1, dry_twigs=3, spacing=.12),
    # C: scattered shoots. Single limbs at random spacing and azimuth, lower crown base, foliage along most of the limb.
    'pine_c': dict(BASE, seed=33001, mode='scatter', crown_base=.3, Lmax=1.9, droop=.22, upturn=.28, tier_gap=(.12, .3),
                   foliage_from=.25, sec_spacing=.33, sec_rel=.5, sec_foliage=.15, broken=.08, card=.72, spacing=.15, dry_twigs=5),
}


def rev_spec(seed, scale, **kw):
    """Candidate B, revised. scale 1 = the A3 B variation size; 1.25 and 1.5 grow height, trunk, limbs and cards
    together (trunk and limb proportions follow the height, the clear bole lengthens)."""
    b = CANDIDATES['pine_b']
    sp = dict(b, seed=seed, scale=scale, height=5.25 * scale * (1 + .16 * (scale - 1)), cross_pads=.3, R0=.22 * scale ** .9, Lmax=2.55 * scale ** .85,
              card=.78 * scale ** .55, spacing=.13 * scale ** .5, root_reach=1.5 * scale ** .6, roots=7,
              crown_base=.5 + .04 * (scale - 1), fork=.66, leaders=2, leader_branches=4, tier_gap=(.26 * scale ** .6, .62 * scale ** .6),
              droop=.46, upturn=.55, el0=-20, el_rise=56, foliage_from=.5, sec_spacing=.26 * scale ** .6, sec_max=7,
              sec_rel=.46, sec_foliage=.3, sec_lift=.04, sec_spread=(40, 72), gaps=.2, skip_limb=.12, dry=.05,
              shade_min=.6, broken=.12, dry_twigs=3, dead_gap=(.16, .36))
    sp.update(kw)
    return sp


SIZES = {'pine_r100': 1.0, 'pine_r125': 1.25, 'pine_r150': 1.5}


def rev_trees():
    out = {name: rev_spec(32101, s) for name, s in SIZES.items()}
    out['pine_rv1'] = rev_spec(32202, 1.12, lean=.07, broken=.2)
    out['pine_rv2'] = rev_spec(32303, 1.38, lean=.015, dry=.08)
    return out


def variations(best):
    base = CANDIDATES[best]
    return {
        # natural sizes around the world's pine heights (median 5.3 m): the study picks the nearest and scales a little
        'pine_v0': dict(base, seed=base['seed'] + 101, height=4.6, R0=.16, Lmax=base['Lmax'] * .9),
        'pine_v1': dict(base, seed=base['seed'] + 202, height=3.9, R0=.14, lean=.07, Lmax=base['Lmax'] * .8, crown_base=base['crown_base'] - .04, broken=.2),
        'pine_v2': dict(base, seed=base['seed'] + 303, height=5.6, R0=.18, lean=.015, Lmax=base['Lmax'] * 1.0, crown_base=base['crown_base'] + .03, dry=.08),
    }


# ------------------------------------------------------------------ Blender preview (Cycles, neutral light)

def preview_materials():
    lib = Path(K.ROOT) / 'godot/assets/materials/bark'
    bark = bpy.data.materials.get('pine_bark')
    bark.use_nodes = True
    nt = bark.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bs = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(bs.outputs[0], out.inputs[0])

    def tex(path, colour):
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(str(path), check_existing=True)
        t.image.colorspace_settings.name = 'sRGB' if colour else 'Non-Color'
        return t
    alb = tex(lib / 'albedo.webp', True)
    orm = tex(lib / 'orm.webp', False)
    nor = tex(lib / 'normal.webp', False)
    va = nt.nodes.new('ShaderNodeVertexColor')
    va.layer_name = ''
    mul = nt.nodes.new('ShaderNodeMix')
    mul.data_type = 'RGBA'
    mul.blend_type = 'MULTIPLY'
    mul.inputs[0].default_value = 1
    nt.links.new(alb.outputs[0], mul.inputs[6])
    nt.links.new(va.outputs[0], mul.inputs[7])
    moss = nt.nodes.new('ShaderNodeMix')
    moss.data_type = 'RGBA'
    inv = nt.nodes.new('ShaderNodeMath')
    inv.operation = 'SUBTRACT'
    inv.inputs[0].default_value = 1
    nt.links.new(va.outputs[1], inv.inputs[1])
    nt.links.new(inv.outputs[0], moss.inputs[0])
    nt.links.new(mul.outputs[2], moss.inputs[6])
    moss.inputs[7].default_value = (.07, .09, .04, 1)
    nt.links.new(moss.outputs[2], bs.inputs['Base Color'])
    sep = nt.nodes.new('ShaderNodeSeparateColor')
    nt.links.new(orm.outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], bs.inputs['Roughness'])
    nm = nt.nodes.new('ShaderNodeNormalMap')
    nt.links.new(nor.outputs[0], nm.inputs[1])
    nt.links.new(nm.outputs[0], bs.inputs['Normal'])
    nd = bpy.data.materials.get('pine_needles')
    nd.use_nodes = True
    nt = nd.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bs = nt.nodes.new('ShaderNodeBsdfPrincipled')
    alb = tex(OUT / 'needle_albedo.png', True)
    nor = tex(OUT / 'needle_normal.png', False)
    va = nt.nodes.new('ShaderNodeVertexColor')
    va.layer_name = ''
    mul = nt.nodes.new('ShaderNodeMix')
    mul.data_type = 'RGBA'
    mul.blend_type = 'MULTIPLY'
    mul.inputs[0].default_value = 1
    nt.links.new(alb.outputs[0], mul.inputs[6])
    nt.links.new(va.outputs[0], mul.inputs[7])
    nt.links.new(mul.outputs[2], bs.inputs['Base Color'])
    nt.links.new(alb.outputs[1], bs.inputs['Alpha'])
    bs.inputs['Roughness'].default_value = .62
    nm = nt.nodes.new('ShaderNodeNormalMap')
    nm.inputs[0].default_value = .6
    nt.links.new(nor.outputs[0], nm.inputs[1])
    nt.links.new(nm.outputs[0], bs.inputs['Normal'])
    tr = nt.nodes.new('ShaderNodeBsdfTranslucent')
    nt.links.new(mul.outputs[2], tr.inputs[0])
    mix = nt.nodes.new('ShaderNodeMixShader')
    mix.inputs[0].default_value = .18
    nt.links.new(bs.outputs[0], mix.inputs[1])
    nt.links.new(tr.outputs[0], mix.inputs[2])
    tp = nt.nodes.new('ShaderNodeBsdfTransparent')
    mx2 = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(alb.outputs[1], mx2.inputs[0])
    nt.links.new(tp.outputs[0], mx2.inputs[1])
    nt.links.new(mix.outputs[0], mx2.inputs[2])
    nt.links.new(mx2.outputs[0], out.inputs[0])


def preview(stems, out_name, game=True, spacing=6.5):
    """Cycles render of the GLBs side by side: neutral overcast sky + one sun, grey ground."""
    K.reset()
    for i, stem in enumerate(stems):
        bpy.ops.import_scene.gltf(filepath=str(OUT / (stem + '.glb')))
        for ob in bpy.context.selected_objects:
            ob.location.x += (i - (len(stems) - 1) / 2) * spacing
            for slot in getattr(ob, 'material_slots', []):
                if slot.material is not None:
                    slot.material = bpy.data.materials.get(slot.material.name.split('.')[0])
    preview_materials()
    gm = bpy.data.meshes.new('ground')
    gm.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new('ground', gm)
    bpy.context.collection.objects.link(g)
    gmat = bpy.data.materials.new('g')
    gmat.use_nodes = True
    gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.06, .058, .055, 1)
    gmat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .95
    gm.materials.append(gmat)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    try:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type = 'CUDA'
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = 'GPU'
    except Exception as e:
        K.log('A3 preview CPU', e)
    sc.world = bpy.data.worlds.new('w')
    sc.world.use_nodes = True
    sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.42, .45, .5, 1)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value = .55
    sun = bpy.data.lights.new('sun', 'SUN')
    sun.energy = 2.6
    sun.angle = math.radians(4)
    so = bpy.data.objects.new('sun', sun)
    so.rotation_euler = (math.radians(50), 0, math.radians(35))
    bpy.context.collection.objects.link(so)
    cam = bpy.data.cameras.new('cam')
    co = bpy.data.objects.new('cam', cam)
    bpy.context.collection.objects.link(co)
    sc.camera = co
    width = spacing * len(stems)
    target = np.array([0, 0, 4.0])
    if game:
        cam.lens_unit = 'FOV'
        cam.sensor_fit = 'VERTICAL'
        cam.angle = math.radians(28)
        dist = (width * .62) / math.tan(math.radians(14)) * .6
        yaw, pitch = math.radians(-90), math.radians(30)
    else:
        cam.lens_unit = 'FOV'
        cam.sensor_fit = 'VERTICAL'
        cam.angle = math.radians(32)
        dist = width * 1.35
        yaw, pitch = math.radians(-90), math.radians(6)
    pos = target + dist * np.array([math.cos(pitch) * math.cos(yaw), math.cos(pitch) * math.sin(yaw), math.sin(pitch)])
    co.location = pos
    from mathutils import Vector
    co.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 900
    sc.view_settings.view_transform = 'AgX'
    sc.render.filepath = str(REPORT / (out_name + '.png'))
    bpy.ops.render.render(write_still=True)
    K.log('A3 preview', out_name)


def run(args):
    if OUT.is_symlink() or (OUT.exists() and not OUT.is_dir()):
        raise ValueError('Unsafe pilot directory')
    OUT.mkdir(exist_ok=True)
    REPORT.mkdir(exist_ok=True)
    stats_path = REPORT / 'tree_stats.json'
    stats = json.loads(stats_path.read_text()) if stats_path.exists() else {}
    if 'atlas' in args:
        K.reset()
        build_atlas()
    only = next((a.split('=')[1].split(',') for a in args if a.startswith('only=')), None)
    if 'trees' in args:
        for name, spec in rev_trees().items():
            if only is None or name in only:
                stats[name] = export_tree(spec, name, lods=(0,) if 'lod0' in args else (0, 1, 2))
    stats_path.write_text(json.dumps(stats, indent=1))
    if 'preview' in args:
        preview(['pine_r100_lod0', 'pine_r125_lod0', 'pine_r150_lod0'], 'blender_sizes', game=False, spacing=8.5)
        preview(['pine_r125_lod0', 'pine_rv1_lod0', 'pine_rv2_lod0'], 'blender_variations', game=True, spacing=8.5)
        preview(['pine_r125_lod0', 'pine_r125_lod1', 'pine_r125_lod2'], 'blender_lods', game=False, spacing=8.5)
    K.log('A3 done')


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['atlas', 'trees']
    run(argv)

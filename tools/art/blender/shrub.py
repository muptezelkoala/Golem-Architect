"""A4 shrub pilot (Session 03H): the bush family (heath_dry, Godot kit, vertex colour) rebuilt as a woody shrub.
Run from the repository root:
  blender -b --factory-startup --python-exit-code 1 -P tools/art/blender/shrub.py -- [atlas] [candidates] [variations] [preview]
Outputs: godot/debug/shrub_a4/ (GLB per shrub and LOD, leaf atlas + card rectangles) and ~/golem-shrub-a4/ (stats,
previews). Bark surface: existing CC0 library bark (godot/assets/materials/bark, Poly Haven, tools/assets/sources.json),
used as it is. The leaf atlas is drawn here from generated twigs and leaves (no photo source). No ready-made plant.
Earlier pilots (A1 bank, A2 bridge, A3 pine and its revision) are only read, never written.
Blender axes: Z up, ground z = 0; the glTF exporter writes +Y up.
"""
import sys
import json
import math
from pathlib import Path
import bpy
import bmesh
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pbrkit as K

OUT = Path(K.ROOT) / 'godot/debug/shrub_a4'
REPORT = Path.home() / 'golem-shrub-a4'
K.OUT = str(OUT)
BARK_M = 0.8  # bark repeat (m): the library pine bark scaled down reads as the fine rough skin of thin stems
UP = np.array([0.0, 0.0, 1.0])
CELLS = 4


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def rotate(v, axis, ang):
    axis = unit(axis)
    return v * math.cos(ang) + np.cross(axis, v) * math.sin(ang) + axis * np.dot(axis, v) * (1 - math.cos(ang))


# ------------------------------------------------------------------ leaf atlas (2 x 2 cells, drawn in numpy)

LEAF_NORM = 1 / (0.3929 ** .55 * 0.6071 ** .85)


def draw_cell(kind, seed, C):
    """One leafy spray, C x C supersampled. Twig base at the bottom centre (0.5, 0.03), cell units x right, y up,
    z towards the viewer. Returns rgb, alpha, normal (row 0 = top)."""
    rng = np.random.default_rng(seed)
    rgb = np.zeros((C, C, 3), np.float32)
    nrm = np.zeros((C, C, 3), np.float32)
    nrm[..., 2] = 1
    alpha = np.zeros((C, C), np.float32)
    depth = np.full((C, C), -9.0, np.float32)
    prims = []  # ('seg', p0, p1, width, col) / ('leaf', base, d3, L, W, turn, col)
    bark = np.array([.27, .21, .16])

    def twig(p0, d, length, width, n, bend, tone=bark, kink=.0):
        pts = [np.array(p0, float)]
        d = unit(d)
        for i in range(n):
            ang = bend / n + rng.normal(0, .07)
            if rng.random() < kink:
                ang += rng.choice([-1, 1]) * rng.uniform(.18, .38)
            d = unit(rotate(d, [0, 0, 1], ang) + np.array([0, 0, rng.normal(0, .08)]))
            pts.append(pts[-1] + d * length / n)
        for i in range(n):
            w = width * (1 - .6 * i / n)
            f = i / n
            prims.append(('seg', pts[i], pts[i + 1], w, np.asarray(tone) * (1 + .25 * f * np.array([.2, .5, -.1]))))
        return pts

    def leaf_col(base, f, dry):
        c = np.array(base) * rng.uniform(.82, 1.16)
        c = c * (1 + rng.normal(0, .06, 3) * np.array([1, .5, 1]))
        if f > .82:  # young leaves at the shoot tip: lighter and a little yellower
            c = c * np.array([1.14, 1.12, 1.0])
        r = rng.random()
        if r < dry:
            c = np.array([.36, .24, .11]) * rng.uniform(.75, 1.15)
        elif r < dry * 2.2:
            c = np.array([.40, .34, .12]) * rng.uniform(.8, 1.1)  # yellowing
        return c

    def leaves(pts, start, spacing, L, colour, dry=0.0, tip_cluster=0, lean=(40, 68), shrink_tip=.55, end=1.0):
        """Alternate leaves along the twig from `start` (fraction) to the tip, each on a short petiole."""
        total = sum(np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(pts) - 1))
        acc = 0.0
        sgn = rng.choice([-1, 1])
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            seg = np.linalg.norm(b - a)
            ax = unit(b - a)
            count = max(int(round(seg / spacing)), 1)
            for k in range(count):
                f = (acc + seg * (k + rng.uniform(.25, .75)) / count) / total
                if f < start or f > end:
                    continue
                p = a + (b - a) * (k + .5) / count
                ang = math.radians(rng.uniform(*lean)) * sgn
                d = unit(rotate(ax, [0, 0, 1], ang) + np.array([0, 0, rng.normal(.15, .35)]))
                size = L * rng.uniform(.75, 1.15) * (1 - shrink_tip * max(0.0, f - .7) / .3) * (.75 + .25 * min(f / .3, 1))
                pet = p + d * size * .14
                prims.append(('seg', p, pet, .0045, bark * 1.1))
                prims.append(('leaf', pet, d, size, size * rng.uniform(.46, .58), rng.uniform(.35, 1.0) * rng.choice([-1, 1]), leaf_col(colour, f, dry)))
                sgn = -sgn
            acc += seg
        for j in range(tip_cluster):  # a small rosette of young leaves at the tip
            ax = unit(pts[-1] - pts[-2])
            d = unit(rotate(ax, [0, 0, 1], math.radians(-35 + 70 * j / max(tip_cluster - 1, 1) + rng.normal(0, 8))) + np.array([0, 0, .3]))
            prims.append(('leaf', pts[-1], d, L * rng.uniform(.5, .7), L * .3, rng.uniform(.5, 1.0), leaf_col(colour, 1.0, dry)))

    green = [.215, .265, .105]
    if kind == 0:
        # Leafy spray seen from above: a bent axis with alternating side shoots (and their own side shoots), small
        # leaves on all of the outer part, so the spray reads as a loose mass with gaps.
        axis = twig([.5, .03, 0], [rng.normal(0, .1), 1, 0], .78, .022, 8, rng.normal(0, .3), kink=.25)
        leaves(axis, .28, .042, .09, green, dry=.04, tip_cluster=3)
        sgn = rng.choice([-1, 1])
        for j in range(7):
            f = .15 + .72 * (j + rng.uniform(.2, .8)) / 7
            i = int(f * (len(axis) - 1))
            d0 = unit(axis[min(i + 1, len(axis) - 1)] - axis[i])
            d = unit(rotate(d0, [0, 0, 1], sgn * math.radians(rng.uniform(35, 62))))
            sub = twig(axis[i], d, rng.uniform(.2, .34) * (1.2 - .5 * f), .012, 4, sgn * rng.uniform(-.1, .4), kink=.2)
            leaves(sub, .1, .04, .085, green, dry=.05, tip_cluster=2)
            if rng.random() < .6:
                k2 = int(rng.integers(1, 3))
                d2 = unit(rotate(unit(sub[k2 + 1] - sub[k2]), [0, 0, 1], -sgn * math.radians(rng.uniform(35, 55))))
                leaves(twig(sub[k2], d2, rng.uniform(.1, .17), .008, 2, 0), .05, .04, .075, green, dry=.05, tip_cluster=1)
            sgn = -sgn
    elif kind == 1:
        # Upright terminal shoot: straighter, leaves up to the tip, younger side shoots.
        axis = twig([.5, .03, 0], [rng.normal(0, .05), 1, 0], .84, .02, 7, rng.normal(0, .15), kink=.15)
        leaves(axis, .12, .042, .1, [.225, .275, .11], dry=.02, tip_cluster=3, lean=(30, 55))
        for j in range(3):
            i = 1 + 2 * j
            d = unit(rotate(unit(axis[i + 1] - axis[i]), [0, 0, 1], (1 if j % 2 else -1) * math.radians(rng.uniform(30, 48))))
            sub = twig(axis[i], d, rng.uniform(.24, .38), .012, 4, rng.normal(0, .2))
            leaves(sub, .08, .042, .09, [.225, .275, .11], dry=.03, tip_cluster=2, lean=(30, 55))
    elif kind == 2:
        # Older forked twig: bare, kinked inner wood, leaves only near the tips, so the twig structure stays readable.
        axis = twig([.5, .03, 0], [rng.normal(0, .12), 1, 0], .8, .024, 7, rng.normal(0, .35), kink=.45)
        leaves(axis, .7, .045, .085, green, dry=.08, tip_cluster=3)
        sgn = rng.choice([-1, 1])
        for j in range(4):
            f = .25 + .6 * (j + rng.uniform(.2, .8)) / 4
            i = int(f * (len(axis) - 1))
            d = unit(rotate(unit(axis[i + 1] - axis[i]), [0, 0, 1], sgn * math.radians(rng.uniform(30, 58))))
            sub = twig(axis[i], d, rng.uniform(.18, .32), .013, 4, sgn * rng.uniform(-.2, .4), kink=.4)
            if rng.random() < .85:
                leaves(sub, .5, .042, .08, green, dry=.1, tip_cluster=3)
            sgn = -sgn
    else:
        # Late-season / dry spray: yellow-brown leaves, some fallen, one side twig nearly bare.
        axis = twig([.5, .03, 0], [rng.normal(0, .1), 1, 0], .72, .02, 7, rng.normal(0, .3), tone=[.3, .25, .2], kink=.35)
        leaves(axis, .3, .055, .085, [.30, .25, .10], dry=.35, tip_cluster=1)
        sgn = rng.choice([-1, 1])
        for j in range(3):
            i = 2 + 2 * j
            d = unit(rotate(unit(axis[i + 1] - axis[i]), [0, 0, 1], sgn * math.radians(rng.uniform(35, 60))))
            sub = twig(axis[i], d, rng.uniform(.14, .24), .011, 3, 0, tone=[.3, .25, .2])
            leaves(sub, .2 if j != 1 else .6, .05, .08, [.32, .26, .1], dry=.45)
            sgn = -sgn
    # Fill the cell (texel density): scale positions about the twig base (0.5, 0.03), up or down; widths unchanged.
    P = []
    for pr in prims:
        if pr[0] == 'seg':
            P += [pr[1], pr[2]]
        else:
            P += [pr[1], pr[1] + pr[2] * pr[3]]
    P = np.array(P)
    lim = [(.96 - .5) / max(P[:, 0].max() - .5, 1e-6), (.5 - .04) / max(.5 - P[:, 0].min(), 1e-6), (.96 - .03) / max(P[:, 1].max() - .03, 1e-6)]
    k = min(lim)
    o = np.array([.5, .03, 0.0])
    if abs(k - 1.0) > 1e-3:
        out = []
        for pr in prims:
            if pr[0] == 'seg':
                out.append(('seg', (pr[1] - o) * k + o, (pr[2] - o) * k + o, pr[3], pr[4]))
            else:
                out.append(('leaf', (pr[1] - o) * k + o, pr[2], pr[3] * k, pr[4] * k, pr[5], pr[6]))
        prims = out
    zs = [(pr[1][2] + pr[2][2]) * .5 if pr[0] == 'seg' else pr[1][2] + pr[2][2] * pr[3] * .5 for pr in prims]
    zmin, zmax = min(zs), max(zs)
    yy, xx = np.mgrid[:C, :C]
    light = unit([-.35, .45, .82])

    def put(y0, y1, x0, x1, m, col, nx, ny, nz, z, cov):
        sub_rgb = rgb[y0:y1, x0:x1]
        sub_n = nrm[y0:y1, x0:x1]
        for c in range(3):
            sub_rgb[..., c] = np.where(m, col[c], sub_rgb[..., c])
        sub_n[..., 0] = np.where(m, nx, sub_n[..., 0])
        sub_n[..., 1] = np.where(m, ny, sub_n[..., 1])
        sub_n[..., 2] = np.where(m, nz, sub_n[..., 2])
        depth[y0:y1, x0:x1] = np.where(m, z, depth[y0:y1, x0:x1])
        alpha[y0:y1, x0:x1] = np.maximum(alpha[y0:y1, x0:x1], cov)

    for pr in prims:
        if pr[0] == 'seg':
            _, p0, p1, w, col = pr
            a = np.array([p0[0] * C, (1 - p0[1]) * C])
            b = np.array([p1[0] * C, (1 - p1[1]) * C])
            hw = max(w * C * .5, .6)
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
            perp = np.array([-d[1], d[0]]) / math.sqrt(L2)
            s = np.clip(((px - a[0]) * perp[0] + (py - a[1]) * perp[1]) / hw, -1, 1)
            nx, ny = perp[0] * s * .85, -perp[1] * s * .85
            nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
            shade = (.6 + .4 * (z - zmin) / max(zmax - zmin, 1e-6)) * (.82 + .18 * np.sqrt(np.clip(1 - s * s, 0, 1)))
            put(y0, y1, x0, x1, m, [np.asarray(col)[c] * shade for c in range(3)], nx, ny, nz, z, cov)
        else:
            _, base, d3, L, W, turn, col = pr
            A = np.array([d3[0], -d3[1]]) * L * C  # projected blade axis in pixels (row down)
            al = np.linalg.norm(A)
            if al < 2:
                continue
            ax2 = A / al
            sd = np.array([-ax2[1], ax2[0]])
            f = abs(turn)
            hwp = W * .5 * C * max(f, .18)
            a = np.array([base[0] * C, (1 - base[1]) * C])
            ends = np.array([a, a + A])
            x0, x1 = int(max(0, ends[:, 0].min() - hwp - 2)), int(min(C, ends[:, 0].max() + hwp + 3))
            y0, y1 = int(max(0, ends[:, 1].min() - hwp - 2)), int(min(C, ends[:, 1].max() + hwp + 3))
            if x1 <= x0 or y1 <= y0:
                continue
            px = xx[y0:y1, x0:x1] + .5 - a[0]
            py = yy[y0:y1, x0:x1] + .5 - a[1]
            u = (px * ax2[0] + py * ax2[1]) / al
            v = (px * sd[0] + py * sd[1]) / hwp
            uc = np.clip(u, 0, 1)
            wu = LEAF_NORM * uc ** .55 * (1 - uc) ** .85
            wu = wu * (1 - .07 * np.abs(np.sin(uc * math.pi * 11)))  # fine serration
            edge = (wu - np.abs(v)) * hwp
            cov = np.clip(edge + .5, 0, 1) * ((u >= 0) & (u <= 1))
            z = base[2] + uc * L * d3[2]
            m = (cov > 0) & (z >= depth[y0:y1, x0:x1])
            if not m.any():
                continue
            # Blade normal: the leaf turned about its axis by `turn` (1 = facing the viewer), cupped across the blade.
            side_t = math.sqrt(max(1 - f * f, 0)) * np.sign(turn)
            cup = np.clip(v, -1, 1) * .35
            sx, sy = sd[0], -sd[1]  # screen side direction, y up
            nx = sx * (side_t + cup)
            ny = sy * (side_t + cup) + .12 * (uc - .5)
            nz = np.full_like(nx, f)
            ln = np.sqrt(nx * nx + ny * ny + nz * nz)
            nx, ny, nz = nx / ln, ny / ln, nz / ln
            lam = np.clip(nx * light[0] + ny * light[1] + nz * light[2], 0, 1)
            vein = (np.abs(v) < .07) * .12 - (np.abs(np.sin((uc * 7 - np.abs(v) * 1.6) * math.pi)) < .1) * .05
            shade = (.66 + .34 * (z - zmin) / max(zmax - zmin, 1e-6)) * (.8 + .2 * lam) * (1 + vein) * (.84 + .16 * uc)
            edge_dark = 1 - .18 * np.clip(1 - edge / 2.5, 0, 1)
            put(y0, y1, x0, x1, m, [np.asarray(col)[c] * shade * edge_dark for c in range(3)], nx, ny, nz, z, cov)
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


def trapezoid(sub, pad=5):
    """Tightest trapezoid (horizontal bottom and top edges) around the drawing (A3 revision method). sub: alpha of the
    crop, row 0 = top. Returns [x bottom-left, x bottom-right, x top-left, x top-right] in crop fractions and area."""
    h, w = sub.shape
    on = sub > .02
    rows = [(1 - (r + .5) / h, (np.where(on[r])[0][0] - pad) / w, (np.where(on[r])[0][-1] + 1 + pad) / w) for r in range(h) if on[r].any()]
    ys = np.array([r[0] for r in rows])
    lo = np.array([r[1] for r in rows])
    hi = np.array([r[2] for r in rows])
    best_l, best_r = (0.0, 0.0), (1.0, 1.0)
    ok = ys > 1e-3
    for a in np.linspace(0, 1, 101):
        if (a > lo[~ok]).any():
            continue
        b = float(np.clip(np.min((lo[ok] - a * (1 - ys[ok])) / ys[ok]), 0, 1))
        if (a + (b - a) * ys <= lo + 1e-6).all() and a + b > sum(best_l):
            best_l = (float(a), b)
    for c in np.linspace(0, 1, 101):
        if (c < hi[~ok]).any():
            continue
        d = float(np.clip(np.max((hi[ok] - c * (1 - ys[ok])) / ys[ok]), 0, 1))
        if (c + (d - c) * ys >= hi - 1e-6).all() and c + d < sum(best_r):
            best_r = (float(c), d)
    trap = [best_l[0], best_r[0], best_l[1], best_r[1]]
    return trap, float(((trap[1] - trap[0]) + (trap[3] - trap[2])) / 2)


def write_tex_import(stem, limit, normal):
    (OUT / (stem + '.import')).write_text(f'''[remap]
importer="texture"
type="CompressedTexture2D"
[deps]
source_file="res://debug/shrub_a4/{stem}"
[params]
compress/mode=2
compress/normal_map={1 if normal else 2}
mipmaps/generate=true
process/fix_alpha_border=true
process/size_limit={limit}
detect_3d/compress_to=0
''', encoding='utf8')


def build_atlas():
    S = 2048  # supersampled; written at 1024 and 512
    C = S // 2
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    n = np.zeros((S, S, 3), np.float32)
    for cell in range(CELLS):
        r, al, nr = draw_cell(cell, 40400 + cell, C)
        y, x = (cell // 2) * C, (cell % 2) * C
        rgb[y:y + C, x:x + C] = r
        a[y:y + C, x:x + C] = al
        n[y:y + C, x:x + C] = nr
        K.log('A4 atlas cell', cell, 'coverage', float((al > .5).mean()))
    a1024 = a.reshape(1024, 2, 1024, 2).mean((1, 3))
    rects, fill_full, fill_crop, fill_trap = [], [], [], []
    for cell in range(CELLS):
        y, x = (cell // 2) * 512, (cell % 2) * 512
        sub = a1024[y:y + 512, x:x + 512]
        rows = np.where(sub.max(1) > .02)[0]
        cols = np.where(sub.max(0) > .02)[0]
        r0, r1 = max(rows[0] - 6, 0), min(rows[-1] + 7, 512)
        c0, c1 = max(cols[0] - 6, 0), min(cols[-1] + 7, 512)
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
    K.log('A4 atlas rects', json.dumps(rects), 'fill full', fill_full, 'fill cropped', fill_crop, 'fill trapezoid', fill_trap)
    results = {}
    for size in (1024, 512):
        f = S // size
        al = a.reshape(size, f, size, f).mean((1, 3))
        w = a[..., None]
        col = (rgb * w).reshape(size, f, size, f, 3).sum((1, 3)) / np.maximum(w.reshape(size, f, size, f, 1).sum((1, 3)), 1e-6)
        col = dilate(col, al)
        nv = (n * w).reshape(size, f, size, f, 3).sum((1, 3))
        nv[al < .02] = [0, 0, 1]
        nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-6)
        rgba = np.concatenate([col, al[..., None]], 2)[::-1]
        prefix = 'leaf' if size == 1024 else 'leaf_half'
        K.save_png(rgba, str(OUT / (prefix + '_albedo.png')))
        K.save_png((.5 + .5 * nv)[::-1], str(OUT / (prefix + '_normal.png')))
        results[size] = al
        if size == 1024:
            K.save_png((col * al[..., None] + np.array([.32, .31, .29]) * (1 - al[..., None]))[::-1], str(REPORT / 'atlas_preview.png'))
    # Mip coverage: share of texels over the 0.5 test per box-filtered mip, plain and with the shader's boost
    # alpha * min(1 + max(lod - start, 0) * k, cap), relative to mip 0. mean_alpha = true coverage at that mip.
    al = results[1024]
    base = (al > .5).mean()
    variants = {'off': (0, 1, 0), 'a3r_fit': (.1, 1.2, 5), 'k015': (.15, 99, 0), 'k035': (.35, 99, 0), 'k02_s3_c14': (.2, 1.4, 3),
                'k025_s4_c16': (.25, 1.6, 4), 'k03_s35_c16': (.3, 1.6, 3.5), 'k04_s4_c18': (.4, 1.8, 4), 'k035_s4_c2': (.35, 2.0, 4)}
    rows, level, m = [], 0, al
    while m.shape[0] >= 8:
        row = {'mip': level, 'size': m.shape[0], 'plain': float((m > .5).mean() / base), 'mean_alpha': float(m.mean() / al.mean())}
        for key, (k, cap, st) in variants.items():
            row[key] = float((np.clip(m * min(1 + max(level - st, 0) * k, cap), 0, 1) > .5).mean() / base)
        rows.append(row)
        m = m.reshape(m.shape[0] // 2, 2, m.shape[1] // 2, 2).mean((1, 3))
        level += 1
    stats = {'coverage_1024': float(base), 'edge_texels': float(((al > .02) & (al < .98)).mean()), 'fill_cell': fill_full,
             'fill_cropped': fill_crop, 'fill_trapezoid': fill_trap, 'mips': rows, 'variants': {k: list(v) for k, v in variants.items()},
             'note': 'mean_alpha = true coverage at that mip relative to mip 0; a variant over it fattens, under it thins'}
    (REPORT / 'atlas_mips.json').write_text(json.dumps(stats, indent=1))
    K.save_png(np.concatenate([results[1024][..., None].repeat(3, 2), np.ones((1024, 1024, 1))], 2)[::-1], str(REPORT / 'atlas_alpha.png'))
    for prefix, limit in (('leaf', 1024), ('leaf_half', 512)):
        for key in ('albedo', 'normal'):
            write_tex_import(prefix + '_' + key + '.png', limit, key == 'normal')
    K.log('A4 atlas', json.dumps(stats))


# ------------------------------------------------------------------ skeleton

class Limb:
    def __init__(self, pts, radii, kind, depth=0, parent=None, foliage_from=1.1, broken=False):
        self.pts = np.asarray(pts, float)
        self.radii = np.asarray(radii, float)
        self.kind = kind  # crown, root, stem, branch, twig, dead
        self.depth = depth
        self.parent = parent
        self.foliage_from = foliage_from
        self.broken = broken
        seg = np.linalg.norm(np.diff(self.pts, axis=0), axis=1)
        self.length = float(seg.sum())
        self.s = np.concatenate([[0], np.cumsum(seg)])

    def at(self, f):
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


class Shrub:
    def __init__(self, spec):
        self.spec = spec
        self.seed = spec['seed']
        self.rng = np.random.default_rng(self.seed)
        self.H = spec['height']
        self.limbs = []
        self.center = np.array([0.0, 0.0, self.H * .55])
        self.radius = 1.0

    def walk(self, base, d, L, n, arch, wob, kink, outward=None, up_pull=0.0):
        """Woody growth: each internode turns a little; at some nodes a sharp kink (sympodial growth). arch bends the
        tip down, up_pull lifts it (light-seeking), outward pushes away from the shrub centre."""
        rng = self.rng
        d = unit(d)
        p = np.array(base, float)
        pts = [p.copy()]
        for i in range(n):
            t = (i + 1) / n
            g = -arch * t * t * .35 + up_pull * (1 - t) * .2
            d = unit(d + UP * g + rng.normal(0, wob, 3) + (outward * .05 if outward is not None else 0))
            if rng.random() < kink:
                axis = unit(np.cross(d, rng.normal(0, 1, 3)))
                d = unit(rotate(d, axis, math.radians(rng.uniform(14, 30))))
            p = p + d * L / n
            if p[2] < .03 and i > 0:
                p[2] = .03 + .02 * t
                d = unit(d + UP * .4)
            pts.append(p.copy())
        return np.array(pts)

    def limb(self, pts, r0, r1, kind, depth, parent=None, foliage_from=1.1, broken=False, taper=.9):
        n = len(pts)
        t = np.linspace(0, 1, n)
        rad = r1 + (r0 - r1) * (1 - t ** taper)
        lb = Limb(pts, rad, kind, depth, parent, foliage_from, broken)
        self.limbs.append(lb)
        return lb


def grow(spec):
    """All candidates share the root crown, stems from the crown, side branches and twigs. They differ in stem
    count, angle and lean, arching, kinks, branch spacing and how much of the wood carries leaves."""
    S = Shrub(spec)
    rng = S.rng
    H = S.H
    sc = spec.get('scale', 1.0)
    # Root crown: a lumpy, short, wide stool at the ground (stems emerge from it), sunk below the ground line.
    cr = spec['crown_r'] * sc
    S.crown_r = cr
    S.limb(np.array([[0, 0, -.14], [0, 0, -.02], [rng.normal(0, .01), rng.normal(0, .01), .05 * sc + .02]]), cr * 1.1, cr * .8, 'crown', 0, taper=1.0)
    lean_az = rng.uniform(0, 2 * math.pi)
    S.lean_az = lean_az
    asym = spec['asym']
    stems = []
    n_st = spec['stems']
    for k in range(n_st):
        if asym > 0:
            az = lean_az + rng.vonmises(0, max(asym * 4.0, .01)) * (1.0 if k % 3 else .6)  # asym 0 = all round
        else:
            az = 2 * math.pi * k / n_st + rng.normal(0, .5)
        central = rng.random() < spec.get('central', .3)
        el = math.radians(rng.uniform(*spec['el']) if not central else rng.uniform(spec['el'][1] - 6, 88))
        d0 = np.array([math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)])
        base = np.array([math.cos(az) * cr * rng.uniform(.2, .75), math.sin(az) * cr * rng.uniform(.2, .75), rng.uniform(-.06, .02)])
        L = H * rng.uniform(*spec['stem_len']) / max(math.sin(el), .55) ** .6
        if asym > 0 and math.cos(az - lean_az) > .3:
            L *= 1 + .3 * asym  # the favoured side reaches further
        outward = unit([d0[0], d0[1], 0])
        pts = S.walk(base, d0, L, spec.get('stem_n', 9), spec['arch'], spec['wob'], spec['kink'], outward, spec.get('up_pull', .3))
        r0 = spec['r_stem'] * sc * rng.uniform(.7, 1.2) * (L / H) ** .4
        lb = S.limb(pts, r0, .005, 'stem', 1, foliage_from=spec['foliage_from'])
        stems.append(lb)
    # Side branches and twigs.
    branches = []
    for st in stems:
        count = int(np.clip(round(st.length / spec['br_spacing']), 1, spec.get('br_max', 6)))
        phi = rng.uniform(0, 2 * math.pi)
        for j in range(count):
            f = spec['br_from'] + (.94 - spec['br_from']) * (j + rng.uniform(.15, .85)) / count
            p, d, r = st.at(f)
            phi += math.radians(rng.uniform(140, 220))
            side = unit(np.cross(d, UP)) if abs(d[2]) < .97 else np.array([1.0, 0, 0])
            side = rotate(side, d, phi)
            ang = math.radians(rng.uniform(*spec['br_angle']))
            nd = unit(d * math.cos(ang) + side * math.sin(ang) + UP * rng.normal(spec.get('br_lift', .15), .15))
            L = st.length * spec['br_rel'] * (1.15 - .6 * f) * rng.uniform(.65, 1.25)
            if L < .12:
                continue
            pts = S.walk(p, nd, L, 4, spec['arch'] * .8, spec['wob'] * 1.2, spec['kink'] * .8, unit([nd[0], nd[1], 0]), .2)
            lb = S.limb(pts, min(r * .72, .012 + .02 * L * sc), .004, 'branch', 2, st, foliage_from=spec['br_foliage'])
            if rng.random() < spec.get('broken', .06):
                lb.broken = True
            branches.append(lb)
    twigs = []
    for lb in branches + stems:
        if lb.broken:
            continue
        count = int(np.clip(round(lb.length * (1 - spec['twig_from']) / spec['twig_spacing']), 0, 7))
        for j in range(count):
            f = spec['twig_from'] + (.96 - spec['twig_from']) * (j + rng.uniform(.1, .9)) / max(count, 1)
            p, d, r = lb.at(f)
            side = rotate(unit(np.cross(d, UP)) if abs(d[2]) < .97 else np.array([1.0, 0, 0]), d, rng.uniform(0, 2 * math.pi))
            ang = math.radians(rng.uniform(30, 60))
            nd = unit(d * math.cos(ang) + side * math.sin(ang) + UP * .2)
            L = rng.uniform(*spec['twig_len']) * sc
            pts = S.walk(p, nd, L, 2, .3, spec['wob'], 0, None, .1)
            twigs.append(S.limb(pts, max(r * .6, .004), .003, 'twig', lb.depth + 1, lb, foliage_from=0.0))
    # Dead stems (grey, bare, some broken) and broken stubs.
    for k in range(spec['dead']):
        az = rng.uniform(0, 2 * math.pi)
        el = math.radians(rng.uniform(50, 80))
        d0 = np.array([math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)])
        base = np.array([math.cos(az) * cr * .5, math.sin(az) * cr * .5, -.03])
        L = H * rng.uniform(.35, .8)
        broken = rng.random() < .6
        if broken:
            L *= .55
        pts = S.walk(base, d0, L, 5, .2, spec['wob'], .35, None, 0)
        dl = S.limb(pts, spec['r_stem'] * sc * .55, .006 if not broken else .012, 'dead', 1, broken=broken, taper=.6)
        for j in range(rng.integers(1, 4)):
            p, d, r = dl.at(rng.uniform(.3, .9))
            nd = unit(rotate(d, unit(np.cross(d, rng.normal(0, 1, 3))), math.radians(rng.uniform(30, 60))))
            S.limb(S.walk(p, nd, rng.uniform(.1, .3) * sc, 2, .1, .05, 0), r * .6, .003, 'dead', 2, dl, taper=.7)
    # Exposed roots: short, curving into the ground from the crown.
    S.root_dirs = []
    for k in range(spec['roots']):
        az = rng.uniform(0, 2 * math.pi) if k else lean_az + math.pi
        S.root_dirs.append(az)
        d = np.array([math.cos(az), math.sin(az), 0])
        L = rng.uniform(.14, .3) * sc
        side = np.cross(d, UP)
        curl = rng.normal(0, .25)
        pts = []
        for i in range(6):
            f = i / 5
            p = d * (cr * .55 + L * f) + side * L * curl * f * f
            p[2] = .045 * sc * (1 - f) ** 1.3 - .11 * f ** 1.2 + .01  # buttress at the stool, into the soil by mid length
            pts.append(p)
        S.limb(np.array(pts), cr * rng.uniform(.34, .48), .01, 'root', 1, taper=1.0)
    # Foliage envelope: centre and radius of the leafy wood (for interior shade and the bent card normals).
    tips = np.array([lb.at(1.0)[0] for lb in S.limbs if lb.kind in ('stem', 'branch', 'twig')])
    S.center = np.array([tips[:, 0].mean(), tips[:, 1].mean(), max(tips[:, 2].mean(), H * .4)])
    S.radius = float(np.percentile(np.linalg.norm(tips - S.center, axis=1), 80))
    S.stems, S.branches, S.twigs = stems, branches, twigs
    return S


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


def tube(mb, S, limb, sides, rings, cap=False, end=1.0):
    """Irregular swept tube, physical UV (BARK_M per repeat), UV2 = seam fraction and circumference (bark shader)."""
    pts, rad = resample(limb, rings, end)
    n = len(pts)
    tan = np.array([unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]) for i in range(n)])
    N = unit(np.cross(tan[0], [0, 0, 1]) if abs(tan[0][2]) < .9 else np.cross(tan[0], [1, 0, 0]))
    frames = []
    for i in range(n):
        N = unit(N - np.dot(N, tan[i]) * tan[i])
        frames.append((N, np.cross(tan[i], N)))
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    seed = S.seed + 17 * len(mb.f)
    crown = limb.kind == 'crown'
    ring_ids = []
    for i in range(n):
        Nn, Bb = frames[i]
        th = np.linspace(0, 2 * math.pi, sides + 1)
        r = np.full(sides + 1, rad[i])
        circ = np.stack([np.cos(th) * 1.3, np.sin(th) * 1.3, np.full(sides + 1, s[i] * 3 + seed % 97)], 1)
        r = r * (1 + (K.fbm3(circ, seed, 2) - .5) * (.7 if crown else .3))
        if crown:
            # knobbly stool: lobes towards the stems and the roots
            dirs = np.outer(np.cos(th), Nn) + np.outer(np.sin(th), Bb)
            ang = np.arctan2(dirs[:, 1], dirs[:, 0])
            lobe = np.zeros(sides + 1)
            for az in S.root_dirs:
                lobe += np.clip(np.cos(ang - az), 0, 1) ** 8
            r = r * (1 + .35 * lobe * (pts[i][2] < .03))
        C = 2 * math.pi * float(r.mean()) / BARK_M
        ids = []
        for j in range(sides + 1):
            off = r[j] * (math.cos(th[j]) * Nn + math.sin(th[j]) * Bb)
            if limb.kind == 'root':
                off[2] *= .85
            ids.append(mb.vert(pts[i] + off, (C * j / sides, s[i] / BARK_M), (j / sides, C), None))
        ring_ids.append(ids)
    for i in range(n - 1):
        a, b = ring_ids[i], ring_ids[i + 1]
        for j in range(sides):
            mb.f.append((a[j], a[j + 1], b[j + 1], b[j]))
            mb.mat.append(0)
    if cap:
        last = ring_ids[-1]
        c = mb.vert(pts[-1] + tan[-1] * rad[-1] * .5, (0, s[-1] / BARK_M + .02), (0, -1), None)
        for j in range(sides):
            mb.f.append((last[j], last[j + 1], c))
            mb.mat.append(0)


def shade_at(S, p):
    """Interior darkening: distance from the foliage centre against the envelope radius, darker near the ground."""
    d = np.linalg.norm(p - S.center) / max(S.radius, .2)
    return float(np.clip(.46 + .5 * d + .2 * p[2] / S.H, S.spec.get('shade_min', .62), 1.05))


def clusters_for(S, spacing, size):
    rng = np.random.default_rng(S.seed + 99)
    spec = S.spec
    out = []
    for lb in S.limbs:
        if lb.kind not in ('stem', 'branch', 'twig') or lb.broken:
            continue
        if lb.kind == 'twig':
            # one spray at the twig: the card's own drawn twig continues the modelled one
            if rng.random() < spec['gaps']:
                continue
            p, d, r = lb.at(.0)
            cell = 3 if rng.random() < spec['dry'] else (2 if rng.random() < spec['sparse'] else 0)
            out.append({'p': p, 'd': unit(lb.at(1)[0] - p), 'size': size * rng.uniform(.8, 1.15), 'cell': cell, 'limb': lb})
            continue
        f = lb.foliage_from + rng.uniform(0, .08)
        step = spacing / max(lb.length, .2)
        while f <= 1.0:
            tip = f + step > 1.0
            if tip or rng.random() > spec['gaps']:
                p, d, r = lb.at(min(f, 1))
                cell = 1 if tip and lb.kind == 'stem' else (3 if rng.random() < spec['dry'] else (2 if rng.random() < spec['sparse'] else 0))
                out.append({'p': p, 'd': d, 'size': size * rng.uniform(.8, 1.2) * (1.05 if tip else 1.0), 'cell': cell, 'limb': lb})
            f += step * rng.uniform(.75, 1.35)
    return out


RECTS = None


def cards(mb, S, cl, quads, rng):
    """Cropped trapezoid cards (atlas_rects.json): the spray's twig base sits on the carrying limb, the face turned up
    (leaves seen from above at camera A); upright shoots (cell 1) and some sprays get a second crossing quad."""
    global RECTS
    if RECTS is None:
        RECTS = json.loads((OUT / 'atlas_rects.json').read_text())
    spec = S.spec
    for c in cl:
        # Orientation randomness per spray, not per LOD: a spray kept by LOD1/LOD2 keeps its LOD0 pose.
        rng = np.random.default_rng([S.seed, int(abs(c['p'][0]) * 1e4), int(abs(c['p'][1]) * 1e4), int(abs(c['p'][2]) * 1e4)])
        rect = RECTS[c['cell']]
        d = unit(c['d'] + UP * rng.uniform(.05, .35) * (1.8 if c['cell'] == 1 else 1.0))
        if c.get('flat'):
            d = unit(np.array([c['d'][0], c['d'][1], 0.0]))
        elif c['p'][2] + d[2] * c['size'] < .08:
            # a spray must not hang into the ground: turn it up and out
            d = unit(np.array([d[0], d[1], 0.0]) + UP * rng.uniform(.35, .7))
        side0 = unit(np.cross(d, UP)) if abs(d[2]) < .97 else np.array([1.0, 0, 0])
        roll = rng.uniform(-.45, .45) if not c.get('flat') else 0.0
        if not c.get('flat'):
            # Face the spray out and up from the shrub centre (not just up): side sprays stay broad from the side and
            # from camera A instead of turning edge-on into streaks. Roll keeps some variety.
            out = np.array([c['p'][0] - S.center[0], c['p'][1] - S.center[1], 0.0])
            tn = unit(unit(out) * spec.get('face_out', .75) + UP * (.55 + .35 * rng.random()))
            sd = np.cross(d, tn)
            if np.linalg.norm(sd) > .2:
                side0 = unit(sd)
                d = unit(np.cross(tn, side0))
            roll = rng.uniform(-.35, .35)
        shade = shade_at(S, c['p']) if not c.get('flat') else .55
        tint = rng.uniform(.88, 1.1)
        hue = rng.normal(0, .04)
        nq = 2 if quads == 2 and (c['cell'] == 1 or c.get('cross')) else 1
        for q in range(nq):
            sz = c['size'] * (1 if q == 0 else .85)
            ang = roll + (0 if q == 0 else math.pi / 2 + rng.uniform(-.3, .3))
            side = rotate(side0, d, ang)
            dd = d if q == 0 else unit(d + UP * .15)
            fn0 = unit(np.cross(side, dd))
            swing = rng.uniform(-.3, .3) if not c.get('flat') else rng.uniform(-3, 3)
            dd = rotate(dd, fn0, swing)
            side = rotate(side, fn0, swing)
            w = sz * rect['aspect']
            bu, bv = rect['base']
            p0 = c['p'] - dd * sz * bv - side * w * (bu - .5)
            xs = rect['trap']
            corners = [p0 + side * w * (xs[0] - .5), p0 + side * w * (xs[1] - .5), p0 + side * w * (xs[3] - .5) + dd * sz, p0 + side * w * (xs[2] - .5) + dd * sz]
            u0, v0, u1, v1 = rect['uv']
            uvs = [(u0 + (u1 - u0) * xs[0], v0), (u0 + (u1 - u0) * xs[1], v0), (u0 + (u1 - u0) * xs[3], v1), (u0 + (u1 - u0) * xs[2], v1)]
            face_n = unit(np.cross(side, dd))
            ids = []
            for k, p in enumerate(corners):
                if c.get('flat'):
                    p = p.copy()
                    p[2] = .02 + .01 * k
                    n = UP.copy()
                    col = (shade * tint, shade * tint * 1.02, shade * tint * .98, 0.0)
                else:
                    radial = unit(p - S.center + np.array([0, 0, .1]))
                    fnn = face_n if np.dot(face_n, radial) >= 0 else -face_n
                    n = unit(.6 * radial + .3 * fnn + .25 * UP)
                    reach = np.clip(np.linalg.norm((p - np.array([0, 0, p[2]]))[:2]) / max(S.radius * 1.2, .3), .1, 1)
                    height = np.clip(p[2] / max(S.H, .3), 0, 1)
                    wind = (.25 if k < 2 else 1.0) * (.35 + .65 * reach) * (.3 + .7 * height)
                    up = max(n[2], 0.0)
                    g = shade * tint * (1.0 if k < 2 else 1.06)
                    col = (g * (1 + hue) * (1 + .18 * up), g * (1 + .15 * up), g * (1 - hue) * (1 - .03 * up), float(wind))
                ids.append(mb.vert(p, uvs[k], (0, 0), col, n))
            mb.f.append(tuple(ids))
            mb.mat.append(1)


# LOD budgets: bark triangles and leaf cards are capped separately (cards are the alpha cost, not the triangles).
BUDGET = {0: {'bark': 950, 'cards': 150}, 1: {'bark': 300, 'cards': 70}, 2: {'bark': 70, 'cards': 34}}


def build_mesh(S, lod):
    mb = MB()
    spec = S.spec
    rng = np.random.default_rng(S.seed + 1000 * lod)
    tone_of = []
    # Tube detail per LOD: (crown, stem, branch, twig, root, dead) sides and stem rings.
    sides = {0: (8, 5, 4, 3, 5, 4), 1: (6, 4, 3, 0, 3, 3), 2: (5, 3, 0, 0, 0, 0)}[lod]
    rings = {0: 9, 1: 5, 2: 3}[lod]
    budget = BUDGET[lod]['bark']
    order = sorted(S.limbs, key=lambda lb: ({'crown': 0, 'stem': 1, 'root': 2, 'dead': 3, 'branch': 4, 'twig': 5}[lb.kind], -lb.length))
    for lb in order:
        start = len(mb.v)
        before = mb.tris()
        if lb.kind == 'crown':
            tube(mb, S, lb, sides[0], 3, cap=False)
        elif lb.kind == 'stem':
            if lod == 2 and lb.length < S.H * .6:
                continue
            tube(mb, S, lb, sides[1], rings, end=.92 if lod else .97)
        elif lb.kind == 'root':
            if sides[4] == 0 or (lod == 1 and lb.radii[0] < S.crown_r * .38):
                continue
            tube(mb, S, lb, sides[4], 5 if lod == 0 else 3)
        elif lb.kind == 'dead':
            if sides[5] == 0 or (lod == 1 and lb.depth > 1):
                continue
            tube(mb, S, lb, sides[5] if lb.depth == 1 else 3, 4 if lb.depth == 1 and lod == 0 else 2, cap=lb.broken)
        elif lb.kind == 'branch':
            if sides[2] == 0 or (lod == 1 and lb.length < .35 * spec.get('scale', 1.0)):
                continue
            tube(mb, S, lb, sides[2], 4 if lod == 0 else 2, cap=lb.broken, end=.85)
        elif lb.kind == 'twig':
            if sides[3] == 0 or lb.length < .16:
                continue
            tube(mb, S, lb, sides[3], 2, end=.6)
        if mb.tris() > budget and lb.kind in ('branch', 'twig', 'dead'):
            # over budget: drop this limb again (the card's drawn twig still carries the look)
            del mb.v[start:], mb.uv[start:], mb.uv2[start:], mb.col[start:], mb.nrm[start:]
            nf = len(mb.f)
            while nf > 0 and max(mb.f[nf - 1]) >= start:
                nf -= 1
            del mb.f[nf:], mb.mat[nf:]
            continue
        tone_of += [lb] * (len(mb.v) - start)
    bark_tris = mb.tris()
    # Foliage.
    keep = budget_cards = BUDGET[lod]['cards']
    spacing = spec['spacing']
    cl = clusters_for(S, spacing, spec['card'])
    while len(cl) < keep * .9 and spacing > .06:
        spacing *= .85
        cl = clusters_for(S, spacing, spec['card'])
    crng = np.random.default_rng(S.seed + 7)
    for c in cl:
        c['cross'] = c['cell'] != 1 and crng.random() < spec.get('cross', .15)
    # The highest sprays carry the silhouette: every LOD keeps them (no height jump at a switch).
    tops = set(int(i) for i in np.argsort([-(c['p'][2] + c['d'][2] * c['size']) for c in cl])[:4])
    if lod == 0:
        def quads(cs):
            return sum(2 if c['cell'] == 1 or c['cross'] else 1 for c in cs)
        keep_i = list(range(len(cl)))
        while quads([cl[i] for i in keep_i]) > budget_cards:
            free = [i for i in keep_i if i not in tops]
            drop = set(int(i) for i in rng.permutation(free)[:max(1, (quads([cl[i] for i in keep_i]) - budget_cards) // 2)])
            keep_i = [i for i in keep_i if i not in drop]
        cl = [cl[i] for i in keep_i]
        nq = 2
    else:
        # Far LODs: an even subsample of the LOD0 sprays, each grown to keep the coverage; the top keeps its size so
        # the silhouette does not rise at the switch. One quad each.
        grow_f = min(1.55 if lod == 1 else 1.9, math.sqrt(max(len(cl), 1) / max(keep, 1)))
        free = [i for i in rng.permutation(len(cl)) if int(i) not in tops]
        cl = [dict(cl[i]) for i in sorted(list(tops) + [int(i) for i in free[:keep - len(tops)]])]
        top = max(c['p'][2] for c in cl)
        for c in cl:
            c['size'] *= 1 + (grow_f - 1) * np.clip((top - .25 - c['p'][2]) / .45, 0, 1)
            c['cell'] = 0 if c['cell'] == 3 and lod == 2 else c['cell']
        nq = 1
    if lod == 0 and spec.get('litter', 0):
        # Fallen dry sprays flat on the ground around the stool: ties the shrub into the leaf litter.
        for k in range(spec['litter']):
            az = S.lean_az + 2 * math.pi * k / spec['litter'] + rng.normal(0, .6)
            r = S.crown_r + rng.uniform(.05, .35) * spec.get('scale', 1.0)
            cl.append({'p': np.array([math.cos(az) * r, math.sin(az) * r, .02]), 'd': np.array([math.cos(az + 1.3), math.sin(az + 1.3), 0]),
                       'size': spec['card'] * rng.uniform(.65, .85), 'cell': 3, 'flat': True, 'cross': False})
    cards(mb, S, cl, nq, rng)
    mb.cards = len(mb.f) - sum(1 for m in mb.mat if m == 0)
    return mb, tone_of, bark_tris


def finish(mb, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mb.v, [], mb.f)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for fam in ('shrub_bark', 'shrub_leaves'):
        me.materials.append(bpy.data.materials.get(fam) or bpy.data.materials.new(fam))
    me.polygons.foreach_set('material_index', mb.mat)
    nl = len(me.loops)
    vi = np.empty(nl, np.int64)
    me.loops.foreach_get('vertex_index', vi)
    l1 = me.uv_layers.new(name='UVMap')
    l1.data.foreach_set('uv', np.array(mb.uv, np.float32)[vi].ravel())
    l2 = me.uv_layers.new(name='UV2')
    l2.data.foreach_set('uv', np.array(mb.uv2, np.float32)[vi].ravel())
    me.uv_layers.active = l1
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
        vn[ids] = vn[ids].sum(0)
    for i in range(len(V)):
        if mb.nrm[i] is not None:
            vn[i] = mb.nrm[i]
    vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
    me.normals_split_custom_set_from_vertices([tuple(v) for v in vn])
    return ob, vn


def vertex_ao(ob, mb):
    """Cycles AO of the wood (ground plane present, cards removed) averaged to vertices."""
    me = ob.data
    if bpy.data.objects.get('ao_ground') is None:
        gm = bpy.data.meshes.new('ao_ground')
        gm.from_pydata([(-20, -20, 0), (20, -20, 0), (20, 20, 0), (-20, 20, 0)], [], [(0, 1, 2, 3)])
        bpy.context.collection.objects.link(bpy.data.objects.new('ao_ground', gm))
    tmp_me = me.copy()
    tmp = bpy.data.objects.new('ao_tmp', tmp_me)
    bpy.context.collection.objects.link(tmp)
    bm = bmesh.new()
    bm.from_mesh(tmp_me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 1], context='FACES')
    bm.to_mesh(tmp_me)
    bm.free()
    ob.hide_render = True
    bpy.context.scene.render.engine = 'CYCLES'
    ao = K.bake_vertex_ao(tmp, samples=48, distance=.6)
    vi = np.empty(len(tmp_me.loops), np.int64)
    tmp_me.loops.foreach_get('vertex_index', vi)
    co = np.empty(len(tmp_me.vertices) * 3)
    tmp_me.vertices.foreach_get('co', co)
    co = co.reshape(-1, 3)
    acc = {}
    for li, v in enumerate(vi):
        acc.setdefault(tuple(np.round(co[v], 4)), []).append(ao[li])
    out = np.ones(len(mb.v))
    for i, p in enumerate(mb.v):
        k = tuple(np.round(p, 4))
        if k in acc:
            out[i] = .3 + .7 * float(np.mean(acc[k]))
    bpy.data.objects.remove(tmp)
    ob.hide_render = False
    return out


def bark_colours(S, mb, tone_of, ao_v, vn):
    """rgb = tone * AO, a = 1 - moss. Grey-brown stems, warmer young wood, silver-grey dead wood, damp dark foot,
    moss / lichen on the stool and the lower north (+y) side."""
    cols = list(mb.col)
    for i, p in enumerate(mb.v):
        if mb.col[i] is not None:
            continue
        lb = tone_of[i]
        z = p[2]
        if lb.kind in ('crown', 'root'):
            tone = np.array([.82, .78, .74])
        elif lb.kind == 'dead':
            tone = np.array([1.05, 1.02, .98])
        elif lb.kind in ('twig', 'branch'):
            tone = np.array([1.08, .9, .76])
        else:
            u = np.clip(z / max(S.H, .3), 0, 1)
            tone = np.array([.92, .88, .84]) * (1 - u) + np.array([1.06, .9, .78]) * u
        n = vn[i]
        mn = K.fbm3(np.array([p]) * 6.0, S.seed + 9)[0]
        moss = np.clip((.35 - z) / .3, 0, 1) * np.clip(.3 + .9 * n[1] + .8 * (mn - .5) + .3 * max(n[2], 0), 0, 1)
        damp = np.clip((.18 - z) / .18, 0, 1)
        c = tone * ao_v[i] * (1 - .3 * damp)
        cols[i] = (float(c[0]), float(c[1]), float(c[2]), float(1 - moss * .85))
    return cols


def set_colours(ob, cols):
    me = ob.data
    vi = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get('vertex_index', vi)
    at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    at.data.foreach_set('color', np.array(cols, np.float32)[vi].ravel())
    me.color_attributes.active_color = at
    me.color_attributes.render_color_index = me.color_attributes.find('Col')


def write_scene_import(stem):
    (OUT / (stem + '.glb.import')).write_text(f'''[remap]
importer="scene"
importer_version=1
type="PackedScene"
[deps]
source_file="res://debug/shrub_a4/{stem}.glb"
[params]
meshes/ensure_tangents=true
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
''', encoding='utf8')


def export_shrub(spec, name, lods=(0, 1, 2)):
    stats = {}
    for lod in lods:
        K.reset()
        S = grow(spec)
        mb, tone_of, bark_tris = build_mesh(S, lod)
        stem = name + '_lod' + str(lod)
        ob, vn = finish(mb, stem)
        ao_v = vertex_ao(ob, mb)
        set_colours(ob, bark_colours(S, mb, tone_of, ao_v, vn))
        tris = K.export_glb([ob], stem)
        write_scene_import(stem)
        V = np.array(mb.v)
        lo, hi = V.min(0), V.max(0)
        stats[lod] = {'tris': tris, 'bark': bark_tris, 'leaves': tris - bark_tris, 'cards': mb.cards, 'vertices': len(mb.v),
                      'height': float(hi[2]), 'width': float(max(hi[0] - lo[0], hi[1] - lo[1])), 'depth_min': float(lo[2]),
                      'limbs': {k: sum(1 for lb in S.limbs if lb.kind == k) for k in ('stem', 'branch', 'twig', 'dead', 'root')}}
        K.log('A4', stem, json.dumps(stats[lod]))
    return stats


# ------------------------------------------------------------------ candidates and variations

BASE = {'height': 1.5, 'scale': 1.0, 'crown_r': .11, 'r_stem': .023, 'card': .5, 'spacing': .2, 'gaps': .12, 'dry': .06,
        'sparse': .2, 'roots': 4, 'dead': 2, 'litter': 3, 'shade_min': .62, 'broken': .06, 'twig_len': (.14, .3),
        'stem_n': 9, 'up_pull': .3, 'cross': .15}
CANDIDATES = {
    # A: coppice vase. Many stems from one stool, arching outward, leaves on the outer half; slight lean.
    'shrub_a': dict(BASE, seed=41001, stems=11, asym=.25, central=.25, el=(40, 80), stem_len=(.62, .9), arch=.85, wob=.05,
                    kink=.12, foliage_from=.45, br_from=.35, br_spacing=.32, br_max=4, br_angle=(28, 50), br_rel=.38,
                    br_foliage=.25, twig_from=.35, twig_spacing=.2, card=.48, spacing=.19),
    # B: sprawling, one-sided. Fewer heavy, kinked stems leaning the same way, long near-horizontal side branches in
    # layered sprays: wider than tall, clearly asymmetric.
    'shrub_b': dict(BASE, seed=42001, stems=7, asym=.85, central=.12, el=(24, 58), stem_len=(.75, 1.05), arch=.55, wob=.06,
                    kink=.28, r_stem=.029, foliage_from=.35, br_from=.25, br_spacing=.26, br_max=6, br_angle=(40, 72), br_rel=.5,
                    br_lift=.02, br_foliage=.2, twig_from=.3, twig_spacing=.18, card=.52, spacing=.18, height=1.3, up_pull=.15),
    # C: open twiggy upright. Few dominant upright stems, many thin kinked twigs, sparse leaves concentrated at the
    # tips (see-through, the wood structure reads): the K3 / d4 understorey shrub.
    'shrub_c': dict(BASE, seed=43001, stems=6, asym=.45, central=.45, el=(62, 84), stem_len=(.68, .92), arch=.35, wob=.07,
                    kink=.38, foliage_from=.55, br_from=.3, br_spacing=.24, br_max=6, br_angle=(25, 48), br_rel=.42,
                    br_foliage=.4, twig_from=.4, twig_spacing=.16, card=.44, spacing=.22, gaps=.24, sparse=.38, dry=.1,
                    height=1.75, dead=2),
}


# Production tuning of the chosen candidate (03H Godot review): at camera A the open C read thinner and darker than
# the old bush at the same height, so its variations carry larger, denser sprays (same growth logic and card budget).
DENSER = {'card': 1.27, 'gaps': .14, 'sparse': .25, 'foliage_from': .45, 'br_foliage': .3, 'shade_min': .7}


def variation_specs(best, base_h):
    """Three natural variations of the chosen candidate: other seeds, sizes around the world's shrub heights, lean."""
    b = dict(CANDIDATES[best])
    b.update({k: (b[k] * v if k == 'card' else v) for k, v in DENSER.items()})
    out = {}
    for name, seed, k, kw in (('shrub_v0', 101, 1.0, {}), ('shrub_v1', 202, .78, {'asym': min(b['asym'] + .25, .95), 'dead': b['dead'] + 1}),
                               ('shrub_v2', 303, 1.28, {'stems': b['stems'] + 2, 'dry': b['dry'] + .04})):
        sp = dict(b, seed=b['seed'] + seed, scale=k, height=base_h * k, card=b['card'] * k ** .5, spacing=b['spacing'] * k ** .5,
                  br_spacing=b['br_spacing'] * k ** .6)
        sp.update(kw)
        out[name] = sp
    return out


# ------------------------------------------------------------------ Blender preview (Cycles, neutral light)

def preview_materials():
    lib = Path(K.ROOT) / 'godot/assets/materials/bark'

    def tex(nt, path, colour):
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(str(path), check_existing=True)
        t.image.colorspace_settings.name = 'sRGB' if colour else 'Non-Color'
        return t
    bark = bpy.data.materials.get('shrub_bark')
    if bark is not None:
        bark.use_nodes = True
        nt = bark.node_tree
        nt.nodes.clear()
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        bs = nt.nodes.new('ShaderNodeBsdfPrincipled')
        nt.links.new(bs.outputs[0], out.inputs[0])
        alb = tex(nt, lib / 'albedo.webp', True)
        nor = tex(nt, lib / 'normal.webp', False)
        va = nt.nodes.new('ShaderNodeVertexColor')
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
        bs.inputs['Roughness'].default_value = .85
        nm = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(nor.outputs[0], nm.inputs[1])
        nt.links.new(nm.outputs[0], bs.inputs['Normal'])
    lv = bpy.data.materials.get('shrub_leaves')
    if lv is not None:
        lv.use_nodes = True
        nt = lv.node_tree
        nt.nodes.clear()
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        bs = nt.nodes.new('ShaderNodeBsdfPrincipled')
        alb = tex(nt, OUT / 'leaf_albedo.png', True)
        nor = tex(nt, OUT / 'leaf_normal.png', False)
        va = nt.nodes.new('ShaderNodeVertexColor')
        mul = nt.nodes.new('ShaderNodeMix')
        mul.data_type = 'RGBA'
        mul.blend_type = 'MULTIPLY'
        mul.inputs[0].default_value = 1
        nt.links.new(alb.outputs[0], mul.inputs[6])
        nt.links.new(va.outputs[0], mul.inputs[7])
        nt.links.new(mul.outputs[2], bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value = .6
        nm = nt.nodes.new('ShaderNodeNormalMap')
        nm.inputs[0].default_value = .6
        nt.links.new(nor.outputs[0], nm.inputs[1])
        nt.links.new(nm.outputs[0], bs.inputs['Normal'])
        tr = nt.nodes.new('ShaderNodeBsdfTranslucent')
        nt.links.new(mul.outputs[2], tr.inputs[0])
        mix = nt.nodes.new('ShaderNodeMixShader')
        mix.inputs[0].default_value = .2
        nt.links.new(bs.outputs[0], mix.inputs[1])
        nt.links.new(tr.outputs[0], mix.inputs[2])
        tp = nt.nodes.new('ShaderNodeBsdfTransparent')
        mx2 = nt.nodes.new('ShaderNodeMixShader')
        gt = nt.nodes.new('ShaderNodeMath')
        gt.operation = 'GREATER_THAN'
        gt.inputs[1].default_value = .5
        nt.links.new(alb.outputs[1], gt.inputs[0])
        nt.links.new(gt.outputs[0], mx2.inputs[0])
        nt.links.new(tp.outputs[0], mx2.inputs[1])
        nt.links.new(mix.outputs[0], mx2.inputs[2])
        nt.links.new(mx2.outputs[0], out.inputs[0])


def preview(stems, out_name, game=True, spacing=3.2, target_z=.7):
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
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    try:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type = 'CUDA'
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = 'GPU'
    except Exception as e:
        K.log('A4 preview CPU', e)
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
    target = np.array([0, 0, target_z])
    cam.lens_unit = 'FOV'
    cam.sensor_fit = 'VERTICAL'
    if game:
        cam.angle = math.radians(28)
        dist = (width * .62) / math.tan(math.radians(14)) * .6
        yaw, pitch = math.radians(-90), math.radians(30)
    else:
        cam.angle = math.radians(32)
        dist = width * 1.35
        yaw, pitch = math.radians(-90), math.radians(8)
    pos = target + dist * np.array([math.cos(pitch) * math.cos(yaw), math.cos(pitch) * math.sin(yaw), math.sin(pitch)])
    co.location = pos
    from mathutils import Vector
    co.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 900
    sc.view_settings.view_transform = 'AgX'
    sc.render.filepath = str(REPORT / (out_name + '.png'))
    bpy.ops.render.render(write_still=True)
    K.log('A4 preview', out_name)


def run(args):
    if OUT.is_symlink() or (OUT.exists() and not OUT.is_dir()):
        raise ValueError('Unsafe pilot directory')
    OUT.mkdir(exist_ok=True)
    REPORT.mkdir(exist_ok=True)
    stats_path = REPORT / 'shrub_stats.json'
    stats = json.loads(stats_path.read_text()) if stats_path.exists() else {}
    if 'atlas' in args:
        K.reset()
        build_atlas()
    only = next((a.split('=')[1].split(',') for a in args if a.startswith('only=')), None)
    if 'candidates' in args:
        for name, spec in CANDIDATES.items():
            if only is None or name in only:
                stats[name] = export_shrub(spec, name, lods=(0,))
    best = next((a.split('=')[1] for a in args if a.startswith('best=')), 'shrub_c')
    base_h = float(next((a.split('=')[1] for a in args if a.startswith('base_h=')), CANDIDATES[best]['height']))
    if 'variations' in args:
        for name, spec in variation_specs(best, base_h).items():
            if only is None or name in only:
                stats[name] = export_shrub(spec, name)
        stats['_variations_of'] = best
    stats_path.write_text(json.dumps(stats, indent=1))
    if 'preview' in args:
        preview(['shrub_a_lod0', 'shrub_b_lod0', 'shrub_c_lod0'], 'blender_candidates', game=False, spacing=3.4)
        preview(['shrub_a_lod0', 'shrub_b_lod0', 'shrub_c_lod0'], 'blender_candidates_game', game=True, spacing=3.4)
        if 'variations' in args or (OUT / 'shrub_v0_lod2.glb').exists():
            preview(['shrub_v0_lod0', 'shrub_v1_lod0', 'shrub_v2_lod0'], 'blender_variations', game=True, spacing=3.6)
            preview(['shrub_v0_lod0', 'shrub_v0_lod1', 'shrub_v0_lod2'], 'blender_lods', game=False, spacing=3.4)
    K.log('A4 done')


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['atlas', 'candidates']
    run(argv)

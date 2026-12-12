"""Shared tileable PBR family textures (Aşama 28): stone_brick, wood, metal, cloth, bone, rock + props_trim sheet.
1024 px sources -> godot/assets/gen/pbr/tex/<set>_{albedo,normal,orm}.png (albedo sRGB; normal OpenGL; ORM linear).
Seeded numpy only. Run: tools/art/make-pbr textures
Palette: dark fantasy, limited saturation (ART_DIRECTION): grey-brown stone, weathered grey wood, dark iron with
desaturated rust, dirty canvas, yellowed bone.
"""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

N = 1024
# props_trim strips in Blender UV space (v from the bottom); tools/art/blender/*.py map parts into them.
TRIM = {"wood": (0.5, 1.0), "iron": (0.375, 0.5), "rust": (0.125, 0.375), "rope": (0.0, 0.125)}


def cracks(period, seed, width=0.012, mask=0.6):
    """Natural fracture lines: ridged, domain-warped fbm (no cell network), masked so only some segments show."""
    w1 = K.fbm(N, 3, 3, seed + 7)
    w2 = K.fbm(N, 3, 3, seed + 8)
    # warp by rolling the field (tileable): sample a second fbm at shifted coordinates
    base = K.fbm(N, period, 4, seed, 0.5)
    sh = (w1 * 40).astype(np.int32)
    sv = (w2 * 40).astype(np.int32)
    yy, xx = np.mgrid[0:N, 0:N]
    base = base[(yy + sv) % N, (xx + sh) % N]
    r = 1.0 - np.abs(base * 2.0 - 1.0)
    line = K.sstep(1.0 - width * 2.5, 1.0 - width * 0.4, r)
    return line * K.sstep(mask, mask + 0.12, K.fbm(N, 4, 2, seed + 9))


def rows_cols():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    return y, x


def stone_brick():
    y, x = rows_cols()
    rows = 8
    rh = N / rows
    r = np.floor(y / rh).astype(np.int32)
    ly = y - r * rh
    gen = K.rng(11)
    dist = np.zeros((N, N), np.float32)
    bid = np.zeros((N, N), np.float32)
    for ri in range(rows):
        sl = slice(int(ri * rh), int((ri + 1) * rh))
        nb = 4
        w = N / nb
        off = (ri % 2) * w * 0.5 + gen.uniform(-0.12, 0.12) * w
        bounds = np.array([off + k * w + (gen.uniform(-0.16, 0.16) * w if k else 0) for k in range(nb)]) % N
        bounds.sort()
        xs = x[sl]
        # brick index: number of boundaries left of x (wrapping)
        idx = np.searchsorted(bounds, xs[0], side="right")
        left = np.where(idx == 0, bounds[-1] - N, bounds[np.maximum(idx - 1, 0)])
        right = np.where(idx >= nb, bounds[0] + N, bounds[np.minimum(idx, nb - 1)])
        dx = np.minimum(xs[0] - left, right - xs[0])[None, :].repeat(sl.stop - sl.start, 0)
        dy = np.minimum(ly[sl], rh - ly[sl])
        dist[sl] = np.minimum(dx, dy)
        bid[sl] = (((idx % nb) * 7 + ri * 13) % 97 / 97.0)[None, :]
    n1 = K.fbm(N, 8, 4, 21)
    n2 = K.fbm(N, 32, 3, 22)
    mortar_w = 7.0 + n1 * 6.0
    # chipped edges: noise eats into the brick near its border
    chip = K.sstep(0.62, 0.8, K.fbm(N, 24, 3, 23)) * 10.0
    e = dist - mortar_w - chip
    brick = K.sstep(0.0, 9.0, e)
    tilt = (K.vnoise(N, 4, 24) - 0.5) * 0.12
    crack = cracks(3, 25, 0.01, 0.62)
    h = brick * (0.72 + n2 * 0.22 + tilt) + (1 - brick) * (0.05 + n1 * 0.08) - crack * brick * 0.25
    tone = np.clip(bid * 0.85 + K.vnoise(N, 16, 27) * 0.3 - 0.1, 0, 1)
    c_dark, c_mid, c_light = K.srgb("#46403a"), K.srgb("#6a6256"), K.srgb("#8a8172")
    col = np.where((tone < 0.5)[..., None], K.lerp3(c_dark, c_mid, tone * 2), K.lerp3(c_mid, c_light, tone * 2 - 1))
    col = col * (0.82 + 0.3 * n2[..., None])
    mortar = K.srgb("#4a463f") * (0.7 + 0.4 * n1[..., None])
    alb = K.lerp3(mortar, col, brick)
    alb *= (1.0 - crack * 0.5)[..., None]
    ao = K.ao_from_height(h, 6.0, 3.0) * (0.75 + 0.25 * brick)
    rough = 0.82 + 0.1 * n2 + (1 - brick) * 0.08
    K.save_set("stone_brick", alb, h, rough, np.zeros_like(h), ao, 9.0)


def _wood(y, x, gen_seed, rows):
    """Planks along +u (columns): grain streaks, plank gaps, knots. Returns albedo, height, rough."""
    rh = N / rows
    ly = np.mod(y, rh)
    pid = np.floor(y / rh)
    grain = K.fbm(N, 4, 5, gen_seed, 0.55, aspect=(1, 24))
    fine = K.vnoise(N, 6, gen_seed + 1, aspect=(1, 160))
    # knots: a few dark rings
    f1, _, cid = K.worley(N, 3, gen_seed + 2, aspect=(4, 1))
    knot = (1 - K.sstep(0.05, 0.16, f1)) * (cid > 0.7) * 0.0
    ring = np.sin((f1 * 80.0 + grain * 6.0)) * 0.5 + 0.5
    edge = np.minimum(ly, rh - ly)
    gap = K.sstep(1.5, 6.0, edge)
    tone = (pid * 0.37 % 1.0)
    h = gap * (0.7 + grain * 0.18 + fine * 0.08 - knot * 0.15 * ring)
    dark, mid, light = K.srgb("#3b3128"), K.srgb("#5c4e3f"), K.srgb("#7a6b59")
    t = np.clip((grain - 0.5) * 1.8 + 0.5 + (fine - 0.5) * 0.5 + (tone - 0.5) * 0.35, 0, 1)
    col = np.where((t < 0.5)[..., None], K.lerp3(dark, mid, t * 2), K.lerp3(mid, light, t * 2 - 1))
    col = K.lerp3(col, dark * 0.8, knot * (0.6 + 0.4 * ring))
    # weathering: grey sun-bleached streaks
    grey = K.sstep(0.55, 0.8, K.fbm(N, 6, 3, gen_seed + 3, aspect=(1, 6)))
    col = K.lerp3(col, K.srgb("#6e6a63"), grey * 0.45)
    col *= (0.25 + 0.75 * gap)[..., None]
    rough = 0.78 + 0.15 * fine + (1 - gap) * 0.1
    return col, h, rough


def wood():
    y, x = rows_cols()
    col, h, rough = _wood(y, x, 31, 4)
    ao = K.ao_from_height(h, 4.0, 3.5)
    K.save_set("wood", col, h, rough, np.zeros_like(h), ao, 7.0)


def _metal(seed, rust_amt):
    n1 = K.fbm(N, 6, 5, seed)
    n2 = K.fbm(N, 16, 3, seed + 1)
    rust = K.sstep(0.6 - rust_amt * 0.3, 0.72 - rust_amt * 0.25, n1 * 0.8 + n2 * 0.25)
    pits = (1 - K.sstep(0.0, 0.12, K.worley(N, 64, seed + 2)[0])) * rust
    hammer = K.fbm(N, 12, 2, seed + 3)
    iron = K.srgb("#3d3c3b") * (0.8 + 0.4 * hammer[..., None])
    rc = K.lerp3(K.srgb("#4e3426"), K.srgb("#76503a"), n2)
    col = K.lerp3(iron, rc, rust)
    h = 0.6 + hammer * 0.1 + rust * (n2 - 0.5) * 0.25 - pits * 0.2
    rough = 0.45 + 0.15 * hammer + rust * 0.42
    metal = 0.9 * (1 - rust)
    return col, h, rough, metal


def metal():
    col, h, rough, met = _metal(41, 0.3)
    ao = K.ao_from_height(h, 3.0, 4.0)
    K.save_set("metal", col, h, rough, met, ao, 5.0)


def cloth():
    y, x = rows_cols()
    f = 2 * np.pi * 96 / N
    weave = (np.sin(x * f) * np.sign(np.sin(y * f * 0.5)) + np.sin(y * f) * np.sign(np.sin(x * f * 0.5))) * 0.25 + 0.5
    stain = K.sstep(0.5, 0.8, K.fbm(N, 5, 4, 51))
    dirt = K.fbm(N, 16, 3, 52)
    col = K.srgb("#7d7262") * (0.8 + 0.25 * dirt[..., None]) * (0.92 + 0.12 * weave[..., None])
    col = K.lerp3(col, K.srgb("#4a4237"), stain * 0.6)
    h = 0.5 + weave * 0.25 + (K.fbm(N, 3, 3, 53) - 0.5) * 0.3
    ao = K.ao_from_height(h, 2.0, 2.5)
    K.save_set("cloth", col, h, 0.95 + 0.05 * dirt, np.zeros_like(h), ao, 4.0)


def bone():
    f1, f2, _ = K.worley(N, 48, 61)
    pores = 1 - K.sstep(0.0, 0.18, f1)
    crack = cracks(3, 62, 0.008, 0.66)
    n = K.fbm(N, 8, 4, 64)
    col = K.lerp3(K.srgb("#8f846b"), K.srgb("#c2b597"), n)
    col *= (1 - pores * 0.25 - crack * 0.5)[..., None]
    h = 0.7 + n * 0.15 - pores * 0.15 - crack * 0.3
    ao = K.ao_from_height(h, 3.0, 3.0)
    K.save_set("bone", col, h, 0.7 + 0.15 * n, np.zeros_like(h), ao, 6.0)


def rock():
    """Aşama 29: layered sedimentary rock, not speckle. Irregular horizontal strata (rows = world Y on the terrain's
    triplanar faces) with recessed bedding grooves, offset vertical joints in every bed, chipped flat facets
    (Worley plateaus), vertical weathering streaks, sparse lichen."""
    g = K.rng(74)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    nb = 7
    th = g.uniform(0.35, 2.0, nb)
    th = th / th.sum() * N
    edges = np.concatenate([[0.0], np.cumsum(th)])
    wob = (K.fbm(N, 2, 3, 80) - 0.5) * 90 + (K.fbm(N, 10, 3, 81) - 0.5) * 14
    yy = (y + wob) % N
    band = np.clip(np.searchsorted(edges, yy, side="right") - 1, 0, nb - 1)
    b0 = edges[band]
    b1 = edges[band + 1]
    de = np.minimum(yy - b0, b1 - yy)
    # bed edges: lit lip at the top of a bed (row 0 = top of the image = up on the face), shadowed undercut at
    # its bottom; widths vary along the bed and the edge fades out in places
    gw = 4.0 + 14.0 * K.fbm(N, 8, 2, 86)
    show = K.sstep(0.3, 0.55, K.fbm(N, 5, 3, 87))
    groove = (1.0 - K.sstep(0.0, gw, b1 - yy)) ** 1.5 * show
    lip = (1.0 - K.sstep(0.0, gw * 0.6, yy - b0)) * show
    btone = g.uniform(0.0, 1.0, nb)[band]
    joints = np.zeros((N, N), np.float32)
    jwob = (K.fbm(N, 12, 2, 83) - 0.5) * 10
    for bi in range(nb):
        m = band == bi
        for _ in range(int(g.integers(1, 4))):
            jx = g.uniform(0, N)
            sl = g.uniform(-0.5, 0.5)
            d = np.abs(((x - jx - (yy - edges[bi]) * sl + jwob * 2.5 + N / 2) % N) - N / 2)
            jw = g.uniform(0.8, 3.0)
            # joints die out part-way through a bed
            fade = K.sstep(0.0, 0.3, (yy - edges[bi]) / th[bi]) if g.uniform() < 0.5 else K.sstep(0.0, 0.3, (edges[bi + 1] - yy) / th[bi])
            joints = np.where(m, np.maximum(joints, (1.0 - K.sstep(jw * 0.5, jw * 2.2, d)) * (0.4 + 0.6 * fade)), joints)
    f1, f2, cid = K.worley(N, 9, 82)
    facet = cid * 0.12 + K.sstep(0.0, 0.25, f2 - f1) * 0.05
    pits = K.sstep(0.62, 0.75, 1.0 - np.abs(K.fbm(N, 10, 3, 88) * 2 - 1)) * K.sstep(0.5, 0.65, K.fbm(N, 4, 2, 89))
    grain = K.fbm(N, 96, 2, 84)
    streak = K.fbm(N, 6, 3, 85, aspect=(6, 1))
    lichen = K.sstep(0.78, 0.8, K.fbm(N, 14, 3, 76)) * (1 - groove) * (1 - joints)
    h = 0.55 + btone * 0.12 + lip * 0.06 + facet + (grain - 0.5) * 0.04 - groove * 0.35 - joints * 0.28 - pits * 0.05
    dark, mid, light = K.srgb("#36332e"), K.srgb("#504b44"), K.srgb("#686256")
    t = np.clip(btone * 0.55 + cid * 0.18 + (grain - 0.5) * 0.2 + (K.fbm(N, 4, 3, 90) - 0.5) * 0.15 + 0.08, 0, 1)
    col = np.where((t < 0.5)[..., None], K.lerp3(dark, mid, t * 2), K.lerp3(mid, light, t * 2 - 1))
    col *= (0.88 + 0.2 * streak)[..., None]
    col = K.lerp3(col, K.srgb("#5e6450"), lichen * 0.5)
    col *= (1 + lip * 0.14 - groove * 0.5 - joints * 0.4 - pits * 0.06)[..., None]
    ao = K.ao_from_height(h, 8.0, 2.5) * (1 - groove * 0.35 - joints * 0.3)
    K.save_set("rock", col, h, 0.84 + 0.08 * grain + groove * 0.08, np.zeros_like(h), ao, 9.0)


def props_trim():
    y, x = rows_cols()
    v = (y + 0.5) / N
    col = np.zeros((N, N, 3), np.float32)
    h = np.zeros((N, N), np.float32)
    rough = np.ones((N, N), np.float32)
    met = np.zeros((N, N), np.float32)
    # wood: 2 planks in the top half
    wc, wh, wr = _wood(y, x, 81, 4)
    m = (v >= TRIM["wood"][0])
    col[m], h[m], rough[m] = wc[m], wh[m], wr[m]
    # iron band with rivets and bevelled edges
    ic, ih, ir, im = _metal(82, 0.25)
    lo, hi = TRIM["iron"]
    m = (v >= lo) & (v < hi)
    bv = np.minimum(v - lo, hi - v) * N
    edge = K.sstep(0.0, 8.0, bv)
    rx = np.mod(x, N / 8) - N / 16
    ry = (v - (lo + hi) / 2) * N
    rivet = K.sstep(15.0, 10.0, np.hypot(rx, ry))
    col[m] = (ic * (0.6 + 0.4 * edge[..., None]))[m]
    h[m] = (0.4 + 0.3 * edge + ih * 0.2 + rivet * 0.35)[m]
    rough[m], met[m] = ir[m], im[m]
    # rusted plate
    rc, rh, rr, rm = _metal(83, 1.0)
    lo, hi = TRIM["rust"]
    m = (v >= lo) & (v < hi)
    bv = np.minimum(v - lo, hi - v) * N
    edge = K.sstep(0.0, 10.0, bv)
    col[m] = (rc * (0.6 + 0.4 * edge[..., None]))[m]
    h[m] = (rh * 0.8 + edge * 0.2)[m]
    rough[m], met[m] = rr[m], rm[m]
    # rope: twisted strands
    lo, hi = TRIM["rope"]
    m = v < hi
    t = (v - lo) / (hi - lo)
    tw = np.sin((x / N * 2 * np.pi * 24) + t * 2 * np.pi * 3) * 0.5 + 0.5
    prof = np.sin(np.clip(t, 0, 1) * np.pi)
    col[m] = (K.srgb("#6a5d48") * (0.55 + 0.45 * tw[..., None]) * (0.5 + 0.5 * prof[..., None]))[m]
    h[m] = (prof * 0.6 + tw * 0.25)[m]
    rough[m] = 0.95
    ao = K.ao_from_height(h, 4.0, 3.0)
    K.save_set("props_trim", col, h, rough, met, ao, 7.0)


K.reset()
for fn in (stone_brick, wood, metal, cloth, bone, rock, props_trim):
    fn()
K.log("textures done")

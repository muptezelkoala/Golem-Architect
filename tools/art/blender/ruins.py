"""Pilot (a), Aşama 28: ruined stone-brick walls and the gothic arch gate, replacing the vertex-colour versions with
the same footprints (props.json colliders unchanged): ruin_wall (4.4 m), ruin_wall_b (3.4 m, pointed window),
ruin_gate (pillars at x = +-1.85, broken pointed arch).
Brick walls are a quad grid (one cell = half a brick x one course, 0.25 m) with a broken top that follows the
courses, extruded to the wall thickness; cube-projected UVs in object space keep the courses level and aligned with
the geometry (stone_brick family, 2 m per texture tile: 0.25 m courses, 0.5 m bricks). A few bricks stick out of the
face, fallen bricks and rubble lie at the foot. Arch voussoirs, plinths and rubble use the rock family (dressed
stone). Vertex colour: tone noise, grime low on the wall, baked AO (ground plane occludes), moss (alpha) on tops and
at the foot. Run: tools/art/make-pbr ruins
"""
import os
import sys
import math
import numpy as np
import bpy
import bmesh
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

CELL = 0.25
BRICK_DENSITY = 0.5  # texture tiles per metre (tile = 8 courses x 4 bricks)


def brick_wall(name, length, tops, thickness, seed, hole=None, x0=None, y0=-0.12):
    """Quad-grid wall in the x/y plane (Godot), front at +z, extruded back by `thickness`."""
    bm = bmesh.new()
    cols = len(tops)
    x0 = -length * 0.5 if x0 is None else x0
    vs = {}

    def v(i, j):
        if (i, j) not in vs:
            vs[(i, j)] = bm.verts.new(K.gd(x0 + i * CELL, y0 + j * CELL, thickness * 0.5))
        return vs[(i, j)]

    faces = []
    for i in range(cols):
        for j in range(tops[i]):
            if hole and hole(i, j):
                continue
            faces.append(bm.faces.new([v(i, j), v(i + 1, j), v(i + 1, j + 1), v(i, j + 1)]))
    res = bmesh.ops.extrude_face_region(bm, geom=faces)
    nv = [e for e in res["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=nv, vec=K.gd(0, 0, -thickness))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    K.bevel(ob, 0.03, 1, limit_angle=60)
    K.displace(ob, 0.018, 2.2, seed)
    K.uv_box(ob, BRICK_DENSITY)
    K.set_material(ob, "stone_brick")
    return ob


def profile(cols, base, peak_at, fall, seed, jitter=1):
    """Broken top (in courses): highest near peak_at, falling off to both ends, stepped by brick noise."""
    out = []
    for i in range(cols):
        t = abs(i - peak_at) / max(cols, 1)
        h = base - fall * t * t * 4.0 - fall * 0.6 * t
        h += (K.hrand(i // 2, seed) - 0.5) * 2.0 * jitter
        out.append(max(2, int(round(h))))
    return out


def brick(center, seed, tilt=0.0):
    """One loose brick (0.48 x 0.23 x 0.3), chipped."""
    rot = (K.hrand(seed, 3) * 30 - 15 + tilt, K.hrand(seed, 4) * 360, K.hrand(seed, 5) * 20 - 10)
    ob = K.hexa("brick", K.block_corners(center, (0.48, 0.23, 0.3), rot=rot))
    K.bevel(ob, 0.025, 1)
    K.subdivide(ob, 1)
    K.displace(ob, 0.015, 4.0, seed, chip=0.02)
    K.uv_smart(ob, BRICK_DENSITY * 1.0)
    K.set_material(ob, "stone_brick")
    return ob


def chunk(center, size, seed, family="rock", density=0.6):
    """Rubble chunk: rounded, displaced box."""
    rot = (K.hrand(seed, 1) * 40 - 20, K.hrand(seed, 2) * 360, K.hrand(seed, 6) * 40 - 20)
    ob = K.hexa("chunk", K.block_corners(center, size, top=(0.75, 0.8), rot=rot))
    K.apply_mod(ob, "SUBSURF", levels=1, render_levels=1)
    K.displace(ob, max(size) * 0.18, 1.6 / max(size), seed, octaves=3)
    K.uv_smart(ob, density)
    K.set_material(ob, family)
    return ob


def protruding(ob_list, length, tops, thickness, seed, n, x0=None):
    """A few bricks sticking 3-5 cm out of the front face, on the brick grid (half-brick cells in pairs)."""
    x0 = -length * 0.5 if x0 is None else x0
    cols = len(tops)
    for k in range(n):
        i = int(K.hrand(k, seed) * (cols - 2))
        j = 1 + int(K.hrand(k, seed + 1) * max(1, min(tops[i], tops[i + 1]) - 2))
        out = 0.03 + K.hrand(k, seed + 2) * 0.03
        cx = x0 + (i + 1) * CELL
        cy = -0.12 + (j + 0.5) * CELL
        ob = K.hexa("pb", K.block_corners((cx, cy, thickness * 0.5 + out * 0.5 - 0.06), (0.48, 0.22, 0.12 + out)))
        K.bevel(ob, 0.02, 1)
        K.uv_box(ob, BRICK_DENSITY)
        K.set_material(ob, "stone_brick")
        ob_list.append(ob)


def ground():
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    return bpy.context.object


def finish(name, parts, seed, moss_amount=1.0):
    ob = K.join(parts, name)
    g = ground()
    ao = K.bake_vertex_ao(ob, samples=64, distance=1.2)
    bpy.data.objects.remove(g)

    def tone(co, nrm):
        n = K.fbm3(co * 1.3, seed + 3, 2)
        low = np.clip(1.0 - co[:, 2] / 1.2, 0, 1)
        t = 0.92 + (n - 0.5) * 0.3 - low * 0.18
        return np.stack([t, t * 0.99, t * 0.97], 1)

    def moss(co, nrm):
        n = K.fbm3(co * 1.7, seed + 9, 3)
        up = np.clip((nrm[:, 2] - 0.55) / 0.35, 0, 1)
        foot = np.clip(1.0 - co[:, 2] / 0.7, 0, 1)
        m = up * K_s(0.4, 0.62, n) * 0.95 + foot * K_s(0.5, 0.7, n) * 0.7
        return np.clip(m * moss_amount, 0, 1)

    K.vertex_colors(ob, tone, np.clip(ao * 1.1, 0, 1), moss)
    for p in ob.data.polygons:
        pass
    return K.export_glb([ob], name)


def K_s(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def ruin_wall():
    K.reset()
    L, T = 4.4, 0.7
    cols = int(L / CELL) - 1
    tops = profile(cols, 14, cols * 0.3, 6.0, 101)
    parts = [brick_wall("w", L - CELL, tops, T, 102)]
    protruding(parts, L - CELL, tops, T, 103, 5)
    for k in range(6):
        x = -1.9 + K.hrand(k, 104) * 3.8
        z = 0.55 + K.hrand(k, 105) * 0.7
        parts.append(brick((x, 0.08, z * (1 if k % 2 else -1)), 110 + k))
    for k in range(4):
        x = -1.6 + K.hrand(k, 106) * 3.2
        z = (0.6 + K.hrand(k, 107) * 0.4) * (1 if k % 2 == 0 else -1)
        s = 0.35 + K.hrand(k, 108) * 0.3
        parts.append(chunk((x, s * 0.25, z), (s, s * 0.7, s * 0.9), 120 + k))
    return finish("ruin_wall", parts, 109)


def ruin_wall_b():
    K.reset()
    L, T = 3.4, 0.7
    cols = int(L / CELL) - 1
    tops = profile(cols, 16, cols * 0.65, 7.0, 201)
    mid = cols / 2.0

    def window(i, j):
        # pointed gothic slit: 2 cells wide, courses 5..10, pointed top
        dx = abs(i + 0.5 - mid)
        if j < 5 or dx > 1.0:
            return False
        return j < 10 or (j < 12 and dx < 0.6)

    parts = [brick_wall("w", L - CELL, tops, T, 202, hole=window)]
    protruding(parts, L - CELL, tops, T, 203, 4)
    # window sill (dressed stone)
    sill = K.hexa("sill", K.block_corners((mid * CELL - (L - CELL) * 0.5, -0.12 + 5 * CELL - 0.05, 0.08), (0.7, 0.12, T + 0.18)))
    K.bevel(sill, 0.025, 1)
    K.uv_smart(sill, 0.6)
    K.set_material(sill, "rock")
    parts.append(sill)
    for k in range(5):
        x = -1.4 + K.hrand(k, 204) * 2.8
        z = (0.5 + K.hrand(k, 205) * 0.7) * (1 if k % 2 else -1)
        parts.append(brick((x, 0.08, z), 210 + k))
    for k in range(3):
        x = -1.2 + K.hrand(k, 206) * 2.4
        z = (0.6 + K.hrand(k, 207) * 0.5) * (1 if k % 2 == 0 else -1)
        s = 0.3 + K.hrand(k, 208) * 0.35
        parts.append(chunk((x, s * 0.25, z), (s, s * 0.7, s * 0.9), 220 + k))
    return finish("ruin_wall_b", parts, 209)


def voussoir_arch(parts, span, spring, rise, depth, thick, seed, keep):
    """Pointed arch of wedge blocks from both springers; keep(side, k, n) -> False drops a fallen block."""
    half = span * 0.5
    # two circles through the springer (+-half, spring) meeting at the apex (0, spring + rise)
    r = (half * half + rise * rise) / (2 * half)
    for side in (-1, 1):
        cx = -side * (r - half)
        a0 = 0.0
        a1 = math.atan2(rise, half - (r - half) * 1.0 + (r - half))  # angle at apex seen from the centre
        a1 = math.asin(min(1.0, rise / r))
        n = 6
        for k in range(n):
            if not keep(side, k, n):
                continue
            t0, t1 = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
            gap = 0.012
            pts = []
            for (t, rr) in ((t0 + gap, r), (t1 - gap, r), (t1 - gap, r + thick), (t0 + gap, r + thick)):
                x = cx + side * rr * math.cos(t)
                y = spring + rr * math.sin(t)
                pts.append((x, y))
            # corners: inner/outer at the two angles, front/back depth
            c = []
            for zz in (-depth * 0.5, depth * 0.5):
                for (x, y) in (pts[0], pts[1], pts[2], pts[3]):
                    c.append((x, y, zz))
            # reorder to the hexa convention (-x-y, +x-y, +x+y, -x+y per z): any consistent closed order works
            ob = K.hexa("v", [c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7]])
            K.bevel(ob, 0.03, 1)
            K.subdivide(ob, 1)
            K.displace(ob, 0.02, 3.0, seed + k + (side + 1) * 10, chip=0.04)
            K.uv_smart(ob, 0.6)
            K.set_material(ob, "rock")
            parts.append(ob)


def pillar(parts, x, h, seed, broken=0):
    """Brick pillar (0.9 x 1.0) on a dressed plinth; broken = courses missing from the top on the outer side."""
    cols = 4
    tops = [int(h / CELL)] * cols
    for i in range(broken):
        tops[i if x < 0 else cols - 1 - i] -= 2 + i
    # front/back walls of the pillar as one brick slab 1.0 deep
    w = brick_wall("p", cols * CELL - 0.1 + 0.1, tops, 1.0, seed, x0=x - cols * CELL * 0.5, y0=0.3)
    parts.append(w)
    plinth = K.hexa("pl", K.block_corners((x, 0.12, 0), (1.15, 0.42, 1.2), top=(0.92, 0.94)))
    K.bevel(plinth, 0.04, 1)
    K.subdivide(plinth, 1)
    K.displace(plinth, 0.02, 2.5, seed + 1, chip=0.04)
    K.uv_smart(plinth, 0.6)
    K.set_material(plinth, "rock")
    parts.append(plinth)
    cap = K.hexa("cap", K.block_corners((x, 0.3 + h + 0.1, 0), (1.12, 0.22, 1.16), top=(1.06, 1.06)))
    K.bevel(cap, 0.03, 1)
    K.uv_smart(cap, 0.6)
    K.set_material(cap, "rock")
    if broken == 0:
        parts.append(cap)


def ruin_gate():
    K.reset()
    parts = []
    h = 4.0
    pillar(parts, -1.85, h, 301)
    pillar(parts, 1.85, h, 302)
    span = 2.8 + 0.4

    def keep(side, k, n):
        # right half partly collapsed: its upper blocks fell
        return not (side > 0 and k >= 2)

    voussoir_arch(parts, span, 0.3 + h + 0.22, 1.95, 0.85, 0.5, 303, keep)
    # fallen voussoirs and rubble at the right foot
    for k in range(3):
        parts.append(chunk((1.0 + K.hrand(k, 304) * 1.2, 0.2, (K.hrand(k, 305) - 0.5) * 1.6), (0.55, 0.42, 0.8), 310 + k))
    for k in range(5):
        parts.append(brick((-2.2 + K.hrand(k, 306) * 4.4, 0.08, (0.7 + K.hrand(k, 307) * 0.4) * (1 if k % 2 else -1)), 320 + k))
    return finish("ruin_gate", parts, 309, moss_amount=0.8)


tris = {}
for fn in (ruin_wall, ruin_wall_b, ruin_gate):
    tris[fn.__name__] = fn()
K.log("ruins tris", tris)
K.log("ruins done")

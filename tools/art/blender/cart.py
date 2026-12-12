"""Pilot (b), Aşama 28: wooden hand cart on ONE material (props_trim sheet: wood planks, iron band, rusted plate),
same footprint as the old cart (1.76 x 1.34 x 3.17 m, long axis z). Boards, posts and shafts map their length along
u (grain runs along the board) and their cross section into one plank strip; wheels are wood felloes with an iron
tyre, hub and 8 spokes; iron corner brackets and bands; rusted axle. Vertex colour: per-board tone, baked AO
(ground occludes), a little moss low on the wheels. Run: tools/art/make-pbr cart
"""
import os
import sys
import math
import numpy as np
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

TRIM = {"wood1": (0.5, 0.75), "wood2": (0.75, 1.0), "iron": (0.375, 0.5), "rust": (0.125, 0.375)}
WOOD_D = 0.5   # trim repeats per metre along a board
_n = [0]


def xform(ob, rot=(0.0, 0.0, 0.0), offset=(0.0, 0.0, 0.0)):
    """Rotate (degrees about Godot x, y, z) then move (Godot axes) an object's mesh after its UVs are set."""
    r = (Matrix.Rotation(math.radians(rot[2]), 4, "Y") @ Matrix.Rotation(math.radians(rot[1]), 4, "Z")
         @ Matrix.Rotation(math.radians(rot[0]), 4, "X"))
    # Godot x -> Blender x, Godot y -> Blender z, Godot z -> Blender -y: rotation about Godot z = about Blender -y.
    ob.data.transform(r)
    ob.data.transform(Matrix.Translation(K.gd(*offset)))
    return ob


def board(size, along, strip, center=(0, 0, 0), rot=(0, 0, 0), bev=0.012, seed=0, warp=0.0):
    """Box `size` (Godot x, y, z) at the origin, UVs along `along`, then rotated / moved."""
    _n[0] += 1
    ob = K.hexa("b%d" % _n[0], K.block_corners((0, 0, 0), size))
    K.bevel(ob, bev, 1)
    if warp > 0:
        # no subdivision (budget): a slight random twist / sag reads as old timber
        ob.data.transform(__import__("mathutils").Matrix.Rotation((K.hrand(seed, 9) - 0.5) * warp * 6.0, 4, "Y"))
    K.uv_trim(ob, TRIM[strip], along, WOOD_D)
    K.set_material(ob, "props_trim")
    return xform(ob, rot, center)


def ring(major, minor, strip, center, seed, segs=20, square=True):
    """Ring around the Godot x axis (wheel felloe / tyre) with UVs: u along the circumference, v across the section."""
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=segs, minor_segments=4,
                                     generate_uvs=True, location=(0, 0, 0))
    ob = bpy.context.object
    _n[0] += 1
    ob.name = "ring%d" % _n[0]
    me = ob.data
    if square:
        # 4-sided section turned 45 deg reads as a square bar
        me.transform(Matrix.Identity(4))
    uv = me.uv_layers.active.data
    v0, v1 = TRIM[strip]
    circ = 2 * math.pi * major
    for d in uv:
        u, v = d.uv
        d.uv = (u * circ * WOOD_D, v0 + (v1 - v0) * (0.1 + 0.8 * v))
    me.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
    me.transform(Matrix.Translation(K.gd(*center)))
    K.set_material(ob, "props_trim")
    return ob


def wheel(parts, x, y, z, seed):
    r = 0.55
    parts.append(ring(r - 0.07, 0.065, "wood1", (x, y, z), seed))
    parts.append(ring(r - 0.005, 0.03, "iron", (x, y, z), seed + 1, segs=24))
    parts.append(board((0.26, 0.2, 0.2), 0, "wood2", (x, y, z), seed=seed))
    # iron hub caps
    parts.append(board((0.3, 0.12, 0.12), 0, "iron", (x, y, z), (45, 0, 0)))
    for k in range(8):
        a = k * 45.0 + 11.0
        rr = (r - 0.12) * 0.5 + 0.06
        cy = y + math.sin(math.radians(a)) * rr
        cz = z + math.cos(math.radians(a)) * rr
        parts.append(board((0.05, r - 0.16, 0.06), 1, "wood2", (x, cy, cz), (90 - a, 0, 0), bev=0.008))


def cart():
    K.reset()
    parts = []
    L = 2.2
    bed_y = 0.78
    zc = -0.45  # bed centre (shafts extend forward to +z)
    # floor planks
    for k in range(5):
        x = -0.6 + k * 0.3
        parts.append(board((0.29, 0.05, L), 2, "wood1" if k % 2 else "wood2", (x, bed_y, zc), seed=10 + k, warp=0.006))
    # side boards (two per side) and end boards
    for side in (-1, 1):
        for k in range(2):
            y = bed_y + 0.16 + k * 0.23
            tilt = (2.5 if k == 1 and side > 0 else 0.0)
            parts.append(board((0.05, 0.21, L - 0.04), 2, "wood2" if k else "wood1", (side * 0.78, y, zc), (tilt, 0, 0), seed=20 + k, warp=0.005))
        # iron bands over the side boards
        for zz in (-0.7, 0.3):
            parts.append(board((0.07, 0.5, 0.06), 1, "iron", (side * 0.8, bed_y + 0.27, zc + zz * L * 0.5)))
    for end in (-1, 1):
        for k in range(2):
            y = bed_y + 0.16 + k * 0.23
            if end > 0 and k == 1:
                continue  # front top board missing (broken)
            parts.append(board((1.5, 0.21, 0.05), 0, "wood1", (0, y, zc + end * (L * 0.5 - 0.02)), seed=30 + k, warp=0.005))
    # corner posts with iron brackets
    for sx in (-1, 1):
        for sz in (-1, 1):
            px, pz = sx * 0.78, zc + sz * (L * 0.5 - 0.03)
            parts.append(board((0.09, 0.62, 0.09), 1, "wood2", (px, bed_y + 0.22, pz)))
            parts.append(board((0.12, 0.08, 0.12), 0, "iron", (px, bed_y + 0.45, pz)))
            parts.append(board((0.12, 0.08, 0.12), 0, "iron", (px, bed_y + 0.06, pz)))
    # under-frame beams and rusted axle
    for sx in (-1, 1):
        parts.append(board((0.1, 0.1, L + 0.1), 2, "wood1", (sx * 0.45, bed_y - 0.08, zc)))
    parts.append(board((1.86, 0.08, 0.08), 0, "rust", (0, 0.55, zc - 0.15), (45, 0, 0)))
    # wheels
    for sx in (-1, 1):
        wheel(parts, sx * 0.9, 0.55, zc - 0.15, 40 + sx)
    # shafts: from under the bed forward and down
    for sx in (-1, 1):
        # from under the bed front (y ~0.7) sloping down to the tips (y ~0.45)
        parts.append(board((0.07, 0.07, 1.6), 2, "wood2", (sx * 0.55, 0.6, zc + L * 0.5 + 0.45), (9, 0, 0), seed=50))
    parts.append(board((1.16, 0.06, 0.06), 0, "wood1", (0, 0.52, zc + L * 0.5 + 0.95)))
    ob = K.join(parts, "cart")
    K.shade_smooth(ob, 35)
    bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, 0))
    g = bpy.context.object
    ao = K.bake_vertex_ao(ob, samples=64, distance=0.35)
    bpy.data.objects.remove(g)

    def tone(co, nrm):
        n = K.fbm3(co * 2.0, 61, 2)
        t = 0.9 + (n - 0.5) * 0.35
        return np.stack([t, t, t * 0.98], 1)

    def moss(co, nrm):
        return np.clip(1.0 - co[:, 2] / 0.25, 0, 1) * K.fbm3(co * 3.0, 62, 2) * 0.6

    K.vertex_colors(ob, tone, np.clip(0.3 + ao * 0.8, 0, 1), moss)
    return K.export_glb([ob], "cart")


t = cart()
K.log("cart tris", t)
K.log("cart done")

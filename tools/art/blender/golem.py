"""Pilot (d), Aşama 28: the GOLEM (hero asset, own bake). Replaces tools/art/make_golem.gd (rock chunks + triplanar
rock texture). The body is fitted CUT STONE BLOCKS AND PLATES that follow the muscles (pectoral slabs, abdomen
plates, back slab, massive shoulder blocks, plated upper arm, heavy forearm, big fist with knuckle blocks, thigh and
shin plates, foot block) with deep dark joints between them; forward-leaning heavy stance (the chest and shoulders
sit forward of the hips, the head sunk between the shoulders). Non-human stone face: jutting brow slab, deep eye
hollows (gap between brow, cheek stones and nose ridge), jaw rock. NO chains.
Same parts and pivots as render/golem_view.gd: "body" (centred), "head" (on the body), "arm" and "leg" hang from
their pivot (top) along -y; one arm / leg mesh serves both sides.
Per block: high poly = bevelled (3 segments), subdivided, noise-displaced, chipped edges; low poly = the same block
with a 1-segment bevel (game mesh, smooth shading across the bevels). All low parts share ONE unique UV atlas
(smart project + pack); per part (parts apart, so limbs do not occlude the torso) Cycles bakes tangent normals,
AO, block tone (emission of a per-block colour attribute) and an edge mask (pointiness) at 1024 px. numpy then
composes: albedo = brown-grey block tone x stone grain, lighter worn edges, dirt / moss only in the joints (low AO),
AO darkening; ORM = (AO, rough 0.82..0.98, metal 0); normal = bake + fine grain detail (UDN blend).
Output: assets/gen/pbr/golem.glb + tex/golem_{albedo,normal,orm}.png. Run: tools/art/make-pbr golem
"""
import os
import sys
import math
import time
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

SIZE = 1024
SEED = 900

# Blocks per part: (centre, size, top=(sx,sz), front=(sx,sy), rot=(x,y,z) degrees, tone index).
# Godot axes, part-local (golem_view.gd pivots). Tones: 0 base grey-brown, 1 darker, 2 warmer, 3 lighter.
BODY = [
    # pelvis and belly
    ((0.0, -0.50, 0.00), (0.84, 0.30, 0.60), (0.92, 0.95), (1, 1), (0, 0, 0), 1),
    ((-0.17, -0.28, 0.10), (0.34, 0.24, 0.46), (1.1, 1), (0.92, 0.9), (-4, 6, 8), 0),
    ((0.18, -0.29, 0.09), (0.36, 0.22, 0.46), (1.08, 1), (0.92, 0.9), (-4, -5, -6), 2),
    ((0.0, -0.04, 0.15), (0.66, 0.24, 0.46), (1.0, 1), (0.92, 0.9), (-9, 0, 0), 2),
    # pectoral slabs (forward lean)
    ((-0.25, 0.27, 0.22), (0.50, 0.40, 0.46), (1.08, 1.0), (0.95, 0.9), (-14, 4, 4), 3),
    ((0.25, 0.27, 0.22), (0.50, 0.40, 0.46), (1.08, 1.0), (0.95, 0.9), (-14, -4, -4), 0),
    # flanks
    ((-0.49, 0.0, 0.0), (0.24, 0.6, 0.56), (0.9, 0.9), (1, 1), (0, 0, 6), 1),
    ((0.49, 0.0, 0.0), (0.24, 0.6, 0.56), (0.9, 0.9), (1, 1), (0, 0, -6), 1),
    # back slab and trapezius hump
    ((-0.25, 0.27, -0.27), (0.48, 0.44, 0.34), (1.08, 1.0), (0.95, 0.92), (8, -6, -5), 1),
    ((0.25, 0.27, -0.27), (0.48, 0.44, 0.34), (1.08, 1.0), (0.95, 0.92), (8, 6, 5), 0),
    ((0.0, -0.10, -0.26), (0.72, 0.36, 0.32), (1.0, 1.0), (0.92, 0.92), (4, 0, 0), 2),
    ((0.0, 0.50, -0.06), (0.78, 0.26, 0.58), (0.8, 0.85), (1, 1), (-12, 0, 0), 0),
    # massive shoulder blocks
    ((-0.68, 0.46, 0.04), (0.60, 0.50, 0.70), (0.78, 0.82), (1, 1), (-8, 6, 10), 3),
    ((0.68, 0.46, 0.04), (0.60, 0.50, 0.70), (0.78, 0.82), (1, 1), (-8, -6, -10), 2),
    # neck block (the head sinks onto it)
    ((0.0, 0.60, 0.10), (0.34, 0.18, 0.34), (0.9, 0.9), (1, 1), (-10, 0, 0), 1),
    # dark core filling the joints from behind
    ((0.0, 0.0, -0.02), (0.92, 1.0, 0.62), (1, 1), (1, 1), (-6, 0, 0), 1),
]

HEAD = [
    ((0.0, 0.10, 0.06), (0.58, 0.44, 0.50), (0.85, 0.85), (1, 1), (6, 0, 0), 0),
    # brow slab, jutting
    ((0.0, 0.17, 0.33), (0.64, 0.14, 0.18), (1.0, 0.9), (1, 1), (12, 0, 0), 3),
    # cheek stones and nose ridge (the eye hollows are the gaps between them and the brow)
    ((-0.19, -0.03, 0.30), (0.18, 0.13, 0.15), (1, 1), (1, 1), (0, 8, -6), 0),
    ((0.19, -0.03, 0.30), (0.18, 0.13, 0.15), (1, 1), (1, 1), (0, -8, 6), 2),
    ((0.0, 0.04, 0.34), (0.09, 0.17, 0.10), (1, 1), (0.8, 1), (0, 0, 0), 1),
    # jaw rock
    ((0.0, -0.16, 0.22), (0.48, 0.18, 0.38), (1.05, 1.0), (0.9, 1), (6, 0, 0), 1),
]

ARM = [
    # shoulder joint and plated upper arm (overlapping, no stacked-box gaps)
    ((0.0, -0.10, 0.0), (0.36, 0.30, 0.38), (0.82, 0.82), (1, 1), (0, 0, 0), 1),
    ((0.0, -0.36, -0.02), (0.32, 0.44, 0.34), (1.1, 1.05), (1, 1), (0, 0, 0), 0),
    ((0.0, -0.33, 0.12), (0.27, 0.36, 0.13), (1.0, 1.0), (0.9, 0.9), (-6, 0, 0), 3),
    ((0.15, -0.36, -0.02), (0.08, 0.34, 0.26), (1, 1), (1, 1), (0, 0, -4), 1),
    # heavy forearm, narrow at the elbow, wide toward the fist, two side plates
    ((0.0, -0.80, 0.02), (0.50, 0.50, 0.50), (0.62, 0.66), (1, 1), (0, 0, 0), 2),
    ((0.0, -0.78, 0.25), (0.36, 0.36, 0.10), (0.75, 1.0), (1, 1), (-8, 0, 0), 0),
    ((0.0, -0.80, -0.24), (0.34, 0.34, 0.10), (0.75, 1.0), (1, 1), (8, 0, 0), 1),
    # big fist and knuckle blocks
    ((0.0, -1.12, 0.04), (0.54, 0.30, 0.50), (1.0, 1.0), (1, 1), (0, 0, 0), 0),
    ((-0.17, -1.2, 0.25), (0.15, 0.16, 0.13), (1, 1), (1, 1), (0, 0, 0), 3),
    ((0.0, -1.21, 0.26), (0.15, 0.16, 0.13), (1, 1), (1, 1), (0, 0, 0), 1),
    ((0.17, -1.2, 0.25), (0.15, 0.16, 0.13), (1, 1), (1, 1), (0, 0, 0), 2),
]

LEG = [
    ((0.0, -0.06, 0.0), (0.36, 0.20, 0.38), (0.9, 0.9), (1, 1), (0, 0, 0), 1),
    ((0.0, -0.28, 0.0), (0.42, 0.34, 0.44), (1.08, 1.05), (1, 1), (0, 0, 0), 0),
    # thigh front plate
    ((0.0, -0.27, 0.17), (0.32, 0.28, 0.10), (1.0, 1.0), (0.9, 0.9), (-4, 0, 0), 3),
    # knee
    ((0.0, -0.49, 0.06), (0.30, 0.14, 0.30), (1, 1), (1, 1), (0, 0, 0), 1),
    # shin
    ((0.0, -0.64, 0.0), (0.36, 0.24, 0.40), (1.05, 1.05), (1, 1), (0, 0, 0), 2),
    # foot block on the ground (bottom ~ -0.86)
    ((0.0, -0.79, 0.09), (0.46, 0.15, 0.62), (0.86, 0.78), (1, 1), (0, 0, 0), 0),
]

PARTS = {"body": BODY, "head": HEAD, "arm": ARM, "leg": LEG}
TONES = [K.srgb("#6a645b"), K.srgb("#57524b"), K.srgb("#6f6254"), K.srgb("#7a756c")]
SPREAD = 4.0  # parts sit this far apart in x while baking


def corners_of(spec, dx):
    """Block corners; every block gets a small seeded twist (hand-cut, not machined) from its own spec."""
    c, size, top, front, rot, tone = spec
    key = int(abs(c[0] * 1000) + abs(c[1] * 3100) + abs(c[2] * 7700) + size[0] * 911)
    jit = tuple(rot[i] + (K.hrand(key, 40 + i) - 0.5) * 7.0 for i in range(3))
    tp = (top[0] * (0.95 + 0.08 * K.hrand(key, 44)), top[1] * (0.95 + 0.08 * K.hrand(key, 45)))
    return K.block_corners((c[0] + dx, c[1], c[2]), size, top=tp, front=front, rot=jit)


def low_block(name, spec, dx):
    lo = K.hexa(name + "_lo", corners_of(spec, dx))
    K.bevel(lo, min(spec[1]) * 0.17, 1)
    return lo


def high_block(name, spec, seed, dx):
    c, size, top, front, rot, tone = spec
    corners = corners_of(spec, dx)
    m = min(size)
    bev = m * 0.17
    hi = K.hexa(name + "_hi", corners)
    K.bevel(hi, bev, 3)
    K.subdivide(hi, 3)
    K.displace(hi, 0.012, 6.0, seed, octaves=3)
    K.displace(hi, 0.005, 22.0, seed + 3, octaves=2)
    K.displace(hi, 0.0, 1.0, seed + 5, chip=m * 0.09, chip_scale=5.0)
    # per-block tone with a small random shift (bake colour)
    tc = TONES[tone] * (0.94 + 0.12 * K.hrand(seed, 77))
    at = hi.data.color_attributes.new("tone", "FLOAT_COLOR", "POINT")
    lin = np.where(tc <= 0.04045, tc / 12.92, ((tc + 0.055) / 1.055) ** 2.4)
    at.data.foreach_set("color", np.tile(np.append(lin, 1.0), len(hi.data.vertices)).astype(np.float32))
    return hi


def cull_hidden(ob):
    """Delete low faces buried inside other blocks (AO ~ 0 at every corner): they would waste atlas space."""
    import bmesh
    ao = K.bake_vertex_ao(ob, samples=24, distance=0.2)
    me = ob.data
    lt = np.empty(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_total", lt)
    ls = np.empty(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_start", ls)
    dead = [i for i in range(len(me.polygons)) if ao[ls[i]:ls[i] + lt[i]].max() < 0.1]
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in dead], context="FACES")
    bm.to_mesh(me)
    bm.free()
    return len(dead)


def build():
    K.reset()
    los, his = {}, {}
    culled = 0
    for pi, (part, blocks) in enumerate(PARTS.items()):
        los[part] = [low_block("%s%d" % (part, bi), spec, pi * SPREAD) for bi, spec in enumerate(blocks)]
    for part in los:
        for lo in los[part]:
            culled += cull_hidden(lo)
            K.shade_smooth(lo, 50)
    for pi, (part, blocks) in enumerate(PARTS.items()):
        his[part] = [high_block("%s%d" % (part, bi), spec, SEED + pi * 50 + bi * 3, pi * SPREAD) for bi, spec in enumerate(blocks)]
    K.log("golem culled hidden faces", culled)
    return los, his


def atlas(los):
    objs = [o for part in los for o in los[part]]
    K.activate(objs[0], objs[1:])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake_all(los, his):
    imgs = {}
    tone_mat = K.emit_material("tone_emit", attr="tone")
    edge_mat = K.emit_material("edge_emit", pointiness=(0.5, 0.56))
    every_hi = [h for part in his for h in his[part]]
    every_lo = [o for part in los for o in los[part]]
    # Normals block by block: each low block against its own high block only (no rays caught by a neighbour).
    t0 = time.time()
    img = None
    for part in los:
        for i, (lo, hi) in enumerate(zip(los[part], his[part])):
            for o in every_hi + every_lo:
                o.hide_render = o not in (lo, hi)
            img = K.bake_image(lo, [hi], "NORMAL", SIZE, samples=1, extrusion=0.03, distance=0.1, clear=(img is None), image=img)
    for o in every_hi + every_lo:
        o.hide_render = False
    imgs["NORMAL"] = K.image_array(img)
    K.log("golem bake NORMAL %.1f s" % (time.time() - t0))
    # The rest per part (joints between its blocks occlude); the parts are SPREAD apart.
    for part in los:
        los[part] = K.join(los[part], part)
    for kind, mat, samples in (("AO", None, 64), ("TONE", tone_mat, 1), ("EDGE", edge_mat, 4)):
        t0 = time.time()
        img = None
        for i, part in enumerate(los):
            img = K.bake_image(los[part], his[part], "EMIT" if kind in ("TONE", "EDGE") else kind, SIZE,
                               samples=samples, extrusion=0.03, distance=0.12, clear=(i == 0), image=img, emit_mat=mat)
        imgs[kind] = K.image_array(img)
        K.log("golem bake", kind, "%.1f s" % (time.time() - t0))
    return imgs


def compose(imgs):
    nb = imgs["NORMAL"][..., :3]
    ao = imgs["AO"][..., 0]
    tone_lin = imgs["TONE"][..., :3]
    tone = np.where(tone_lin <= 0.0031308, tone_lin * 12.92, 1.055 * np.power(np.clip(tone_lin, 0, 1), 1 / 2.4) - 0.055)
    edge = np.clip(imgs["EDGE"][..., 0], 0, 1)
    covered = (imgs["TONE"][..., 0] > 0.001).astype(np.float32)
    N = SIZE
    grain = K.fbm(N, 24, 5, SEED + 1, 0.55)
    speck = K.vnoise(N, 300, SEED + 2)
    blot = K.fbm(N, 6, 3, SEED + 3)
    cav = np.clip(1.0 - ao, 0, 1)
    alb = tone * (0.82 + 0.3 * grain[..., None]) * (0.92 + 0.14 * speck[..., None]) * (0.9 + 0.2 * blot[..., None])
    # worn, chipped edges: fresher, lighter stone
    alb = K.lerp3(alb, np.clip(alb * 1.3 + 0.03, 0, 1), np.clip(edge * 0.7, 0, 1))
    # dirt and moss only in the joints
    joint = K.sstep(0.22, 0.6, cav)
    alb = K.lerp3(alb, K.srgb("#2e2924"), joint * 0.7)
    moss = joint * K.sstep(0.5, 0.65, K.fbm(N, 16, 3, SEED + 4))
    alb = K.lerp3(alb, K.srgb("#3c4430"), moss * 0.7)
    alb *= (0.5 + 0.5 * ao)[..., None]
    rough = np.clip(0.9 + 0.07 * grain - edge * 0.08 + moss * 0.05, 0.8, 0.99)
    # fine grain normal detail blended over the bake (UDN)
    nd = K.normal_from_height(grain * 0.7 + speck * 0.15, 6.0) * 2 - 1
    n = nb * 2 - 1
    n = np.stack([n[..., 0] + nd[..., 0] * 0.6, n[..., 1] + nd[..., 1] * 0.6, n[..., 2]], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-6
    n = n * 0.5 + 0.5
    # uncovered texels: neutral (mip bleeding stays stone-coloured)
    fill = K.srgb("#5e574e")
    alb = alb * covered[..., None] + fill * (1 - covered[..., None])
    n = n * covered[..., None] + np.array([0.5, 0.5, 1.0]) * (1 - covered[..., None])
    ao_out = ao * covered + (1 - covered)
    K.save_png(alb, os.path.join(K.TEX, "golem_albedo.png"))
    K.save_png(n, os.path.join(K.TEX, "golem_normal.png"))
    K.save_png(np.stack([ao_out, rough, np.zeros_like(ao)], -1), os.path.join(K.TEX, "golem_orm.png"))


def export(los, his):
    for pi, part in enumerate(los):
        ob = los[part]
        ob.data.transform(__import__("mathutils").Matrix.Translation(K.gd(-pi * SPREAD, 0, 0)))
        ob.data.materials.clear()
        K.set_material(ob, "golem")
        K.vertex_colors(ob)
        for h in his[part]:
            bpy.data.objects.remove(h)
    return K.export_glb(list(los.values()), "golem")


t0 = time.time()
los, his = build()
K.log("golem build %.1f s" % (time.time() - t0), {p: len(PARTS[p]) for p in PARTS})
atlas(los)
imgs = bake_all(los, his)
compose(imgs)
tris = export(los, his)
K.log("golem tris", tris, "blocks", sum(len(b) for b in PARTS.values()), "total %.1f s" % (time.time() - t0))
K.log("golem done")

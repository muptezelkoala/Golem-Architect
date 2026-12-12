"""Pilot (c), Aşama 28: layered, cracked, mossy rock clusters in one language for the cliff-foot rocks and the decor
boulders (same footprints as the old models): cliff_rock (3.2 x 4.9 x 3.3, sunk 0.65 m), cliff_rock_b (3.2 x 4.1 x
5.2), rock_boulder (1.7 x 1.2 x 1.4), rock_slab (1.9 x 0.3 x 1.4).
Each rock: tapered box -> Catmull-Clark -> large fbm displacement -> strata (every layer's top recedes: ledges) ->
ridged-noise cracks pushed in -> decimated game mesh, smooth shading split at 45 deg (facets stay). Rock family
texture (tileable, no cell pattern) through smart-projected UVs at a constant texel density; vertex colour: darker
foot, baked AO (ground and neighbour rocks occlude), moss (alpha) on upward faces. Run: tools/art/make-pbr rocks
"""
import os
import sys
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

DENSITY = 0.55


def strata_cracks(ob, size, seed, layer, inset, crack):
    me = ob.data
    n = len(me.vertices)
    co = np.empty(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    nr = np.empty(n * 3)
    me.vertices.foreach_get("normal", nr)
    nr = nr.reshape(n, 3)
    ctr = co.mean(0)
    # strata: inside each layer the upper part recedes toward the vertical axis (ledges), layers tilted a little
    # irregular spacing (noise-warped height) and only some layers show a ledge (noise mask)
    z = co[:, 2] + (co[:, 0] - ctr[0]) * 0.12 + (co[:, 1] - ctr[1]) * 0.05 + (K.fbm3(co * (0.8 / layer) * 0.15, seed + 1, 2) - 0.5) * layer * 2.2
    li = np.floor(z / layer)
    frac = (z / layer) - li
    show = K.sstep(0.45, 0.7, K.noise3(np.stack([li * 1.7, li * 0.3, li * 2.9], 1) + seed, seed + 3))
    rec = K.sstep(0.7, 1.0, frac) * inset * show * (0.5 + K.noise3(co * 0.9, seed + 2))
    hv = co[:, :2] - ctr[:2]
    hl = np.linalg.norm(hv, axis=1, keepdims=True) + 1e-6
    side = np.clip(1.0 - np.abs(nr[:, 2]), 0, 1)
    co[:, :2] -= hv / hl * (rec * side)[:, None]
    me.vertices.foreach_set("co", co.ravel())
    me.update()


def cut(ob, seed, n, depth):
    """Angular silhouette: n random planes slice the blob (outer part removed, hole filled): flat fracture faces."""
    import bmesh
    from mathutils import Vector
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    vs = np.array([v.co[:] for v in bm.verts])
    ctr = vs.mean(0)
    ext = (vs.max(0) - vs.min(0)) * 0.5
    for k in range(n):
        a = K.hrand(k, seed) * 6.2832
        el = (K.hrand(k, seed + 1) - 0.35) * 1.6  # mostly side planes, some top bevels, no bottom cuts
        d = Vector((np.cos(a) * np.cos(el), np.sin(a) * np.cos(el), np.sin(el))).normalized()
        reach = abs(d.x) * ext[0] + abs(d.y) * ext[1] + abs(d.z) * ext[2]
        co = Vector(ctr) + d * reach * (1.0 - depth * (0.5 + K.hrand(k, seed + 2)))
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=co, plane_no=d, clear_outer=True)
        edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if edges:
            try:
                bmesh.ops.edgeloop_fill(bm, edges=edges)
            except Exception:
                bmesh.ops.holes_fill(bm, edges=edges)
    bm.to_mesh(ob.data)
    bm.free()


def rock(center, size, seed, layer=0.32, top=(0.75, 0.8), tris=500, cuts=14):
    ob = K.hexa("r%d" % seed, K.block_corners(center, size, top=top, shear=((K.hrand(seed, 1) - 0.5) * 0.2, (K.hrand(seed, 2) - 0.5) * 0.2),
                                              rot=(0, K.hrand(seed, 3) * 360, 0)))
    K.apply_mod(ob, "SUBSURF", levels=2, render_levels=2)
    s = max(size)
    # Aşama 29: less bulge (0.12 -> 0.06), more and deeper fracture planes: angular, not bloated
    K.displace(ob, s * 0.06, 0.9 / s, seed, octaves=3)
    cut(ob, seed + 11, cuts, 0.55)
    # re-mesh the flat cuts densely enough for strata and the fine noise
    K.apply_mod(ob, "REMESH", mode="SHARP", octree_depth=6, use_remove_disconnected=True)
    K.displace(ob, s * 0.015, 3.0 / s, seed + 7, octaves=3)
    strata_cracks(ob, s, seed, layer, s * 0.04, 0.0)
    faces = len(ob.data.polygons) * 2
    K.apply_mod(ob, "DECIMATE", ratio=min(1.0, tris / max(faces, 1)))
    K.shade_smooth(ob, 32)
    K.uv_smart(ob, DENSITY, angle=50)
    K.set_material(ob, "rock")
    return ob


def finish(name, parts, seed, moss_amount=1.0):
    ob = K.join(parts, name)
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    g = bpy.context.object
    ao = K.bake_vertex_ao(ob, samples=64, distance=1.5)
    bpy.data.objects.remove(g)

    def tone(co, nrm):
        n = K.fbm3(co * 0.8, seed + 3, 2)
        foot = np.clip(1.0 - (co[:, 2] + 0.3) / 1.4, 0, 1)
        t = 0.95 + (n - 0.5) * 0.3 - foot * 0.2
        return np.stack([t, t * 0.985, t * 0.96], 1)

    def moss(co, nrm):
        up = np.clip((nrm[:, 2] - 0.45) / 0.4, 0, 1)
        n = K.fbm3(co * 1.1, seed + 9, 3)
        return np.clip(up * K.sstep(0.38, 0.6, n) * moss_amount, 0, 1)

    K.vertex_colors(ob, tone, np.clip(ao * 1.08, 0, 1), moss)
    return K.export_glb([ob], name)


def cliff_rock():
    K.reset()
    p = [rock((0.0, 1.6, 0.0), (2.6, 4.6, 2.5), 401, tris=900),
         rock((0.9, 0.3, 1.0), (1.4, 1.5, 1.3), 402, tris=320),
         rock((-1.0, 0.0, 0.8), (1.0, 0.8, 1.1), 403, tris=220)]
    return finish("cliff_rock", p, 404)


def cliff_rock_b():
    K.reset()
    p = [rock((0.0, 1.3, -0.6), (2.7, 3.8, 3.0), 411, tris=800),
         rock((0.2, 0.8, 1.5), (2.2, 2.4, 2.0), 412, tris=500),
         rock((-0.9, 0.0, 2.2), (1.1, 0.9, 1.0), 413, tris=200)]
    return finish("cliff_rock_b", p, 414)


def rock_boulder():
    K.reset()
    p = [rock((0.0, 0.45, 0.0), (1.5, 1.15, 1.25), 421, layer=0.28, top=(0.7, 0.75), tris=420),
         rock((0.75, 0.1, 0.45), (0.45, 0.35, 0.4), 422, tris=90)]
    return finish("rock_boulder", p, 423)


def rock_slab():
    K.reset()
    p = [rock((0.0, 0.08, 0.0), (1.9, 0.3, 1.4), 431, layer=0.12, top=(0.92, 0.9), tris=300)]
    return finish("rock_slab", p, 432, moss_amount=1.2)


tris = {}
for fn in (cliff_rock, cliff_rock_b, rock_boulder, rock_slab):
    tris[fn.__name__] = fn()
K.log("rocks tris", tris)
K.log("rocks done")

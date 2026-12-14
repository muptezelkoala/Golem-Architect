"""Aşama 32 ground cover cards from CC0 photo plants (Poly Haven, tools/assets/sources.json group "cover").

Each plant model (photo-textured alpha cards, modelled by the authors) is rendered with its own photo albedo as an
unlit orthographic side view (Cycles, emission = albedo, alpha from the photo alpha map, transparent film) into one
cell of the cover atlas; the twigs are rendered from above (flat ground debris). No painting: the pixels are the
photographs. Output: godot/assets/terrain/cover_atlas.png (4 x 2 cells of 512 px, RGBA; base of each plant at the
cell bottom, centred) + cover_atlas.json (cell, kind, width/height in metres).

  blender -b -P tools/terrain/cover_cards.py
  blender -b -P tools/terrain/cover_cards.py -- --list SPEC.json   (Aşama 32.3a: candidate / trial atlases with any
      grid, tight crop, per-cell padding and colour bleed, composed blade tufts and leaf clusters, decimated stones;
      tools/terrain/cover_cards_list.py)
"""
import bpy, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.environ.get("GOLEM_ASSET_CACHE", os.path.expanduser("~/.cache/golem-assets"))
OUT = os.path.join(ROOT, "godot", "assets", "terrain")
CELL = 512
# name, object name hint, view ("front" / "side" / "top"), kind
CARDS = [
    ("cover_grass_a", "small_a_LOD0", "front", "grass"),
    ("cover_grass_b", "_a", "front", "grass"),
    ("cover_grass_a", "small_b_LOD0", "side", "grass"),
    ("cover_nettle", "medium_a_LOD0", "front", "plant"),
    ("cover_weed", "_a_LOD0", "front", "plant"),
    ("cover_dandelion", "_a_LOD0", "front", "plant"),
    ("cover_celandine", "_a_LOD0", "front", "plant"),
    ("cover_twigs", "_c", "top", "debris"),
]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.render.resolution_x = CELL
    sc.render.resolution_y = CELL
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.render.filter_size = 0.8
    return sc


def plant_mat(name, alb_path=None, alpha_path=None):
    m = bpy.data.materials.new("card_" + name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    alb = nt.nodes.new("ShaderNodeTexImage")
    alb.image = bpy.data.images.load(alb_path or os.path.join(CACHE, name, "albedo.png"))
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(alb.outputs["Color"], em.inputs["Color"])
    mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    ap = alpha_path or os.path.join(CACHE, name, "alpha.png")
    if os.path.exists(ap):
        al = nt.nodes.new("ShaderNodeTexImage")
        al.image = bpy.data.images.load(ap)
        al.image.colorspace_settings.name = "Non-Color"
        nt.links.new(al.outputs["Color"], mix.inputs["Fac"])
    else:
        nt.links.new(alb.outputs["Alpha"], mix.inputs["Fac"])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    return m


def link_buffer(name):
    # fetch.sh stores the glTF buffer as bin.bin; the .gltf names it by its original file name
    d = os.path.join(CACHE, name)
    g = json.load(open(os.path.join(d, "gltf.gltf")))
    for b in g.get("buffers", []):
        p = os.path.join(d, b["uri"])
        if not os.path.exists(p):
            try:
                os.symlink("bin.bin", p)
            except OSError:  # Windows without symlink rights
                import shutil
                shutil.copy(os.path.join(d, "bin.bin"), p)


def render_card(name, hint, view, path, clump=None):
    link_buffer(name)
    sc = reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(CACHE, name, "gltf.gltf"))
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    keep = [o for o in objs if hint in o.name] or objs[:1]
    keep = keep[:1]
    for o in objs:
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    o = keep[0]
    mat = plant_mat(name)
    o.data.materials.clear()
    o.data.materials.append(mat)
    parts = [o]
    if clump:
        # Aşama 32.3a clump card: n copies of the scanned tuft side by side across "width" m (random yaw, scale,
        # depth), one card shows a natural grass clump instead of a single thin tuft
        import random
        rnd = random.Random(clump.get("seed", 1))
        for _ in range(int(clump["n"]) - 1):
            d = o.copy()
            sc.collection.objects.link(d)
            k = rnd.uniform(*clump.get("scale", [0.7, 1.1]))
            # keep the import transform (glTF Y-up rotation / scale), add yaw about world Z and a scale
            d.matrix_world = Matrix.Rotation(rnd.uniform(0, 6.283), 4, "Z") @ Matrix.Diagonal((k, k, k * rnd.uniform(0.85, 1.15), 1.0)) @ o.matrix_world
            d.matrix_world.translation = o.matrix_world.translation + Vector((rnd.uniform(-0.5, 0.5) * clump["width"], rnd.uniform(-0.12, 0.12) * clump["width"], 0))
            parts.append(d)
    bpy.context.view_layer.update()
    co = np.array([p.matrix_world @ v.co for p in parts for v in p.data.vertices])
    mn, mx = co.min(0), co.max(0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cx, cy = (mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2
    if view == "top":
        size = max(mx[0] - mn[0], mx[1] - mn[1]) * 1.04
        cam.location = (cx, cy, mx[2] + 5)
        cam.rotation_euler = (0, 0, 0)
        w, h = mx[0] - mn[0], mx[1] - mn[1]
    else:
        # Blender Z up; front = looking along +Y, side = along -X; base at the bottom of the frame
        across = (mx[0] - mn[0]) if view == "front" else (mx[1] - mn[1])
        hgt = mx[2] - mn[2]
        size = max(across, hgt) * 1.04
        zc = mn[2] + size / 2 - 0.01 * size
        if view == "front":
            cam.location = (cx, mn[1] - 5, zc)
            cam.rotation_euler = (math.radians(90), 0, 0)
        else:
            cam.location = (mx[0] + 5, cy, zc)
            cam.rotation_euler = (math.radians(90), 0, math.radians(90))
        w, h = across, hgt
    cam.data.ortho_scale = size
    cam.data.clip_end = 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return float(size), float(w), float(h)


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(ROOT, "tools", "terrain", ".cache", "cards")
    os.makedirs(tmp, exist_ok=True)
    atlas = np.zeros((CELL * 2, CELL * 4, 4), dtype=np.float32)
    meta = []
    for i, (name, hint, view, kind) in enumerate(CARDS):
        p = os.path.join(tmp, "%d.png" % i)
        size, w, h = render_card(name, hint, view, p)
        img = bpy.data.images.load(p)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(CELL, CELL, 4)  # bottom row first
        # straight alpha: un-premultiply edge pixels are fine (Cycles film transparent gives straight colour)
        r, c = divmod(i, 4)
        atlas[(1 - r) * CELL:(2 - r) * CELL, c * CELL:(c + 1) * CELL] = px
        meta.append({"cell": i, "src": name, "kind": kind, "view": view, "size_m": round(size, 4), "w_m": round(w, 4), "h_m": round(h, 4)})
        print("CARD", i, name, view, "size %.3f m" % size)
    # colour bleed: fill transparent texels with the nearest opaque colour (no dark fringes in the mips)
    rgb = atlas[..., :3].copy()
    a = atlas[..., 3]
    mask = a > 0.05
    filled = rgb * mask[..., None]
    have = mask.astype(np.float32)
    for _ in range(24):
        acc = np.zeros_like(filled)
        cnt = np.zeros_like(have)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            acc += np.roll(np.roll(filled, dy, 0), dx, 1)
            cnt += np.roll(np.roll(have, dy, 0), dx, 1)
        grow = (have == 0) & (cnt > 0)
        filled[grow] = acc[grow] / cnt[grow][..., None]
        have[grow] = 1
    atlas[..., :3] = np.where(mask[..., None], rgb, filled)
    out = bpy.data.images.new("cover_atlas", CELL * 4, CELL * 2, alpha=True)
    out.pixels = atlas.ravel()
    out.filepath_raw = os.path.join(OUT, "cover_atlas.png")
    out.file_format = "PNG"
    out.save()
    with open(os.path.join(OUT, "cover_atlas.json"), "w") as f:
        json.dump({"comment": "Aşama 32 photo cover cards (tools/terrain/cover_cards.py): 4 x 2 cells, row 0 = top row of the image", "grid": [4, 2], "cells": meta}, f, indent=1)
    print("ATLAS done")


if "--list" in sys.argv:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import cover_cards_list
    cover_cards_list.run(sys.argv[sys.argv.index("--list") + 1], sys.modules[__name__])
else:
    main()

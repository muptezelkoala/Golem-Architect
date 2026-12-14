"""Aşama 32.3a: list mode of tools/terrain/cover_cards.py (same card renderer, no second asset pipeline).

  blender -b -P tools/terrain/cover_cards.py -- --list SPEC.json

SPEC: {"grid": [cols, rows], "cell": 512, "pad": 12, "render": 1024, "out": "atlas.png", "meta": "atlas.json",
       "cards": [CARD...], "stones": {"out": "stones.png", "meta": "stones.json", "tex": 512, "pieces": [STONE...]}}
CARD (one atlas cell):
  {"id", "kind": grass|plant|fern|debris, "src": cache name, "hint": object name part, "view": front|side|top,
   "clump": optional {"n", "width" m, "scale": [min, max], "seed"}: n copies of the tuft in one card (a clump)}
      photo-textured model rendered unlit (cover_cards.render_card);
  {"id", "kind", "compose": "blades", "src": ambientCG atlas cache name, "n": [min, max], "h": [min, max] m,
   "spread": m, "lean": deg, "axis": "v"|"h", "base": "bottom"|"left"|"right", "seed"}
      a tuft built from the photo-scanned blades / stalks of the atlas (connected components of the opacity map),
      rendered from the front like a model card;
  {"id", "kind": "debris", "compose": "leaves", "src", "n", "leaf": [min, max] m, "radius": m, "seed"}
      a cluster of photo-scanned leaves lying on the ground, rendered from above.
Each render is cropped to its alpha bounds (no empty transparent area), fitted into its cell with "pad" px of free
border (bottom-anchored for upright cards), colour-bled inside its own cell only (no colour from a neighbour cell
in the mips) and the rest of the cell filled with the card's mean colour. Meta per cell: uv rect (top-left origin),
physical width / height of the cropped card (m), kind, source.
STONE: {"id", "src", "hint", "tris"}: real geometry (never in the plant atlas): the scanned stone decimated to about
"tris" triangles, base at y = 0, its photo albedo packed into the stone atlas (one tile per source); meta: triangle
lists (x, y, z Y-up, normal, uv in the stone atlas).
"""
import bpy, bmesh, json, math, os, random
import numpy as np


def _load_np(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, img.channels)  # bottom row first
    bpy.data.images.remove(img)
    return px


def _np_to_img(name, arr):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = arr.astype(np.float32).ravel()
    return img


def _resize(arr, w, h):
    img = _np_to_img("tmp_resize", arr)
    img.scale(int(w), int(h))
    out = np.array(img.pixels[:], dtype=np.float32).reshape(int(h), int(w), 4)
    bpy.data.images.remove(img)
    return out


def components(alpha, thr=0.35, down=4, min_frac=0.03):
    """Connected opaque regions of an opacity map (bottom-row-first array) -> [(x0, y0, x1, y1)] in full pixels."""
    a = alpha[::down, ::down] > thr
    h, w = a.shape
    lab = np.zeros((h, w), dtype=np.int32)
    boxes = []
    cur = 0
    for y in range(h):
        for x in range(w):
            if a[y, x] and lab[y, x] == 0:
                cur += 1
                stack = [(y, x)]
                lab[y, x] = cur
                x0 = x1 = x
                y0 = y1 = y
                while stack:
                    cy, cx = stack.pop()
                    x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                    for ny in (cy - 1, cy, cy + 1):
                        for nx in (cx - 1, cx, cx + 1):
                            if 0 <= ny < h and 0 <= nx < w and a[ny, nx] and lab[ny, nx] == 0:
                                lab[ny, nx] = cur
                                stack.append((ny, nx))
                boxes.append((x0 * down, y0 * down, (x1 + 1) * down, (y1 + 1) * down))
    big = max([max(b[2] - b[0], b[3] - b[1]) for b in boxes] or [1])
    return [b for b in boxes if max(b[2] - b[0], b[3] - b[1]) >= big * min_frac * 4]


def _acg_paths(src):
    d = os.path.join(os.environ.get("GOLEM_ASSET_CACHE", os.path.expanduser("~/.cache/golem-assets")), src, "zip")
    col = [f for f in os.listdir(d) if f.endswith("_Color.jpg")][0]
    return os.path.join(d, col), os.path.join(d, col.replace("_Color.jpg", "_Opacity.jpg"))


def _render_scene(cc, view, path, res):
    """Orthographic unlit render of every mesh in the scene (front: along +Y, base at the frame bottom; top: down)."""
    sc = bpy.context.scene
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    objs = [o for o in sc.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    co = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objs])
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
    else:
        size = max(mx[0] - mn[0], mx[2] - mn[2]) * 1.04
        cam.location = (cx, mn[1] - 5, mn[2] + size / 2 - 0.01 * size)
        cam.rotation_euler = (math.radians(90), 0, 0)
    cam.data.ortho_scale = size
    cam.data.clip_end = 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return float(size)


def _plane(name, w, h, uv, mat, axis, base):
    """Vertical quad (base at z = 0, width along X) mapped to the uv rect (u0, v0, u1, v1, bottom-left origin)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in ((-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, 0, h), (-w / 2, 0, h))]
    f = bm.faces.new(vs)
    lay = bm.loops.layers.uv.new()
    u0, v0, u1, v1 = uv
    if axis == "v":  # stalk vertical in the scan, base at the bottom
        uvs = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
    elif base == "left":  # horizontal stalk, base at the left
        uvs = ((u0, v1), (u0, v0), (u1, v0), (u1, v1))
    else:
        uvs = ((u1, v0), (u1, v1), (u0, v1), (u0, v0))
    for loop, t in zip(f.loops, uvs):
        loop[lay].uv = t
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(mat)
    return o


def card_blades(cc, c, path, res):
    rnd = random.Random(c.get("seed", 1))
    colp, opp = _acg_paths(c["src"])
    op = _load_np(opp)
    boxes = components(op[..., 0])
    ih, iw = op.shape[:2]
    cc.reset()
    mat = cc.plant_mat(c["id"], colp, opp)
    axis, base = c.get("axis", "v"), c.get("base", "bottom")
    n = rnd.randint(*c["n"])
    for k in range(n):
        x0, y0, x1, y1 = rnd.choice(boxes)
        uv = (x0 / iw, y0 / ih, x1 / iw, y1 / ih)
        bw, bh = (x1 - x0, y1 - y0) if axis == "v" else (y1 - y0, x1 - x0)
        hgt = rnd.uniform(*c["h"])
        o = _plane("b%d" % k, hgt * bw / bh, hgt, uv, mat, axis, base)
        r = c.get("spread", 0.04) * math.sqrt(rnd.random())
        a = rnd.uniform(0, 2 * math.pi)
        o.location = (r * math.cos(a), r * math.sin(a), 0)
        lean = math.radians(rnd.uniform(-1, 1) * c.get("lean", 15))
        o.rotation_euler = (lean * math.cos(a), lean * math.sin(a), rnd.uniform(0, math.pi))
    return _render_scene(cc, "front", path, res)


def card_leaves(cc, c, path, res):
    rnd = random.Random(c.get("seed", 1))
    colp, opp = _acg_paths(c["src"])
    op = _load_np(opp)
    boxes = components(op[..., 0])
    ih, iw = op.shape[:2]
    cc.reset()
    mat = cc.plant_mat(c["id"], colp, opp)
    n = rnd.randint(*c["n"])
    for k in range(n):
        x0, y0, x1, y1 = rnd.choice(boxes)
        ln = rnd.uniform(*c["leaf"])
        bw, bh = x1 - x0, y1 - y0
        s = ln / max(bw, bh)
        o = _plane("l%d" % k, bw * s, bh * s, (x0 / iw, y0 / ih, x1 / iw, y1 / ih), mat, "v", "bottom")
        r = c.get("radius", 0.2) * min(1.0, abs(rnd.gauss(0, 0.55)))
        a = rnd.uniform(0, 2 * math.pi)
        o.rotation_euler = (math.radians(90), 0, rnd.uniform(0, 2 * math.pi))  # lying flat (plane XZ -> XY)
        o.location = (r * math.cos(a), r * math.sin(a), 0.001 * k)
    return _render_scene(cc, "top", path, res)


def _crop(px, size, res):
    a = px[..., 3]
    ys, xs = np.nonzero(a > 0.02)
    if len(xs) == 0:
        return px, 0.0, 0.0
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    m = size / res
    return px[y0:y1, x0:x1], (x1 - x0) * m, (y1 - y0) * m


def _bleed(cell):
    rgb = cell[..., :3].copy()
    mask = cell[..., 3] > 0.05
    if not mask.any():
        return cell
    mean = rgb[mask].mean(0)
    filled = rgb * mask[..., None]
    have = mask.astype(np.float32)
    for _ in range(40):
        acc = np.zeros_like(filled)
        cnt = np.zeros_like(have)
        p = np.pad(filled, ((1, 1), (1, 1), (0, 0)))
        ph = np.pad(have, 1)
        for dy, dx in ((0, 1), (2, 1), (1, 0), (1, 2)):
            acc += p[dy:dy + have.shape[0], dx:dx + have.shape[1]]
            cnt += ph[dy:dy + have.shape[0], dx:dx + have.shape[1]]
        grow = (have == 0) & (cnt > 0)
        if not grow.any():
            break
        filled[grow] = acc[grow] / cnt[grow][..., None]
        have[grow] = 1
    filled[have == 0] = mean
    cell[..., :3] = np.where(mask[..., None], rgb, filled)
    return cell


def mip_alpha_report(atlas, levels=6, thr=0.5):
    """Alpha coverage (alpha > thr) of each mip level relative to level 0 (box filter), whole atlas."""
    out = []
    a = atlas[..., 3]
    base = (a > thr).mean()
    for lv in range(levels):
        out.append(round(float((a > thr).mean() / max(base, 1e-6)), 3))
        h, w = a.shape
        a = a[:h // 2 * 2, :w // 2 * 2].reshape(h // 2, 2, w // 2, 2).mean((1, 3))
    return out


def build_cards(cc, spec):
    cols, rows = spec["grid"]
    cell, pad, res = spec.get("cell", 512), spec.get("pad", 12), spec.get("render", 1024)
    atlas = np.zeros((cell * rows, cell * cols, 4), dtype=np.float32)
    tmp = os.path.join(cc.ROOT, "tools", "terrain", ".cache", "cards")
    os.makedirs(tmp, exist_ok=True)
    meta = []
    for i, c in enumerate(spec["cards"]):
        p = os.path.join(tmp, "l%d.png" % i)
        cc.CELL = res
        comp = c.get("compose")
        if comp == "blades":
            size = card_blades(cc, c, p, res)
        elif comp == "leaves":
            size = card_leaves(cc, c, p, res)
        else:
            size = cc.render_card(c["src"], c["hint"], c.get("view", "front"), p, c.get("clump"))[0]
        px = _load_np(p)
        if px.shape[2] == 3:
            px = np.concatenate([px, np.ones(px.shape[:2] + (1,), np.float32)], 2)
        crop, wm, hm = _crop(px, size, res)
        inner = cell - 2 * pad
        k = inner / max(crop.shape[0], crop.shape[1])
        nw, nh = max(1, int(round(crop.shape[1] * k))), max(1, int(round(crop.shape[0] * k)))
        fit = _resize(crop, nw, nh)
        r, col = divmod(i, cols)
        cellarr = np.zeros((cell, cell, 4), dtype=np.float32)
        top_view = c.get("view") == "top" or comp == "leaves"
        ox = (cell - nw) // 2
        oy = pad if not top_view else (cell - nh) // 2  # bottom-first rows: pad from the bottom
        cellarr[oy:oy + nh, ox:ox + nw] = fit
        cellarr = _bleed(cellarr)
        y0 = (rows - 1 - r) * cell
        atlas[y0:y0 + cell, col * cell:(col + 1) * cell] = cellarr
        W, H = cell * cols, cell * rows
        # uv rect, top-left origin (Godot): x from the left, y from the top of the image
        u0, u1 = (col * cell + ox) / W, (col * cell + ox + nw) / W
        vt = (H - (y0 + oy + nh)) / H
        vb = (H - (y0 + oy)) / H
        meta.append({"cell": i, "id": c["id"], "src": c["src"], "kind": c["kind"], "view": "top" if top_view else "front",
                     "w_m": round(wm, 4), "h_m": round(hm, 4), "uv": [round(u0, 5), round(vt, 5), round(u1, 5), round(vb, 5)]})
        if "tone" in c:  # 32.3b-1: per cell colour correction, applied by CoverScatter (pixels stay the photo)
            meta[-1]["tone"] = c["tone"]
        print("CARD", i, c["id"], "%.3f x %.3f m" % (wm, hm))
    img = _np_to_img("atlas", atlas)
    img.filepath_raw = spec["out"]
    img.file_format = "PNG"
    img.save()
    rep = mip_alpha_report(atlas)
    with open(spec["meta"], "w") as f:
        json.dump({"comment": "Aşama 32.3a cover atlas (tools/terrain/cover_cards.py --list)", "grid": [cols, rows],
                   "cell": cell, "pad": pad, "mip_alpha_coverage": rep, "cells": meta}, f, indent=1)
    print("ATLAS", spec["out"], "mip alpha coverage", rep)


def build_stones(cc, st):
    tex = st.get("tex", 512)
    srcs = []
    for p in st["pieces"]:
        if p["src"] not in srcs:
            srcs.append(p["src"])
    tiles = int(math.ceil(math.sqrt(len(srcs))))
    atlas = np.zeros((tex * tiles, tex * tiles, 4), dtype=np.float32)
    for i, s in enumerate(srcs):
        px = _load_np(os.path.join(cc.CACHE, s, "albedo.png"))
        if px.shape[2] == 3:
            px = np.concatenate([px, np.ones(px.shape[:2] + (1,), np.float32)], 2)
        px = _resize(px, tex, tex)
        r, c = divmod(i, tiles)
        atlas[(tiles - 1 - r) * tex:(tiles - r) * tex, c * tex:(c + 1) * tex] = px
    atlas[..., 3] = 1.0
    out = []
    for p in st["pieces"]:
        cc.link_buffer(p["src"])
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(cc.CACHE, p["src"], "gltf.gltf"))
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and p["hint"] in o.name and "LOD" not in o.name.replace("LOD0", "")]
        o = objs[0]
        bpy.context.view_layer.objects.active = o
        tris = sum(len(f.vertices) - 2 for f in o.data.polygons)
        mod = o.modifiers.new("dec", "DECIMATE")
        mod.ratio = min(1.0, p["tris"] / max(tris, 1))
        bpy.ops.object.modifier_apply(modifier="dec")
        o.data.transform(o.matrix_world)
        o.matrix_world.identity()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        uvl = bm.loops.layers.uv.active
        co = np.array([v.co[:] for v in bm.verts])
        mn, mx = co.min(0), co.max(0)
        c0 = (mn + mx) / 2
        i = srcs.index(p["src"])
        r, cidx = divmod(i, tiles)
        verts, norms, uvs = [], [], []
        for f in bm.faces:
            for lp in f.loops:
                v = lp.vert.co - __import__("mathutils").Vector((c0[0], c0[1], mn[2]))
                n = lp.vert.normal if f.smooth else f.normal
                verts += [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]  # Blender Z-up -> Godot Y-up
                norms += [round(n.x, 3), round(n.z, 3), round(-n.y, 3)]
                u, w = lp[uvl].uv
                u = (cidx + (u % 1.0)) / tiles
                w = (r + (1.0 - (w % 1.0))) / tiles  # top-left origin
                uvs += [round(u, 5), round(w, 5)]
        bm.free()
        size = (mx - mn)
        out.append({"id": p["id"], "src": p["src"], "size_m": [round(float(size[0]), 3), round(float(size[2]), 3), round(float(size[1]), 3)],
                    "tris": len(verts) // 9, "verts": verts, "normals": norms, "uvs": uvs})
        print("STONE", p["id"], "tris", len(verts) // 9, "size", size)
    img = _np_to_img("stones", atlas)
    img.filepath_raw = st["out"]
    img.file_format = "PNG"
    img.save()
    with open(st["meta"], "w") as f:
        json.dump({"comment": "Aşama 32.3a photogrammetry stones (tools/terrain/cover_cards.py --list)", "pieces": out}, f)


def run(spec_path, cc):
    spec = json.load(open(spec_path, encoding="utf-8"))
    if spec.get("cards"):
        build_cards(cc, spec)
    if spec.get("stones"):
        build_stones(cc, spec["stones"])

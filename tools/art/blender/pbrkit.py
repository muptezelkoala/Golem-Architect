"""PBR pipeline kit (Aşama 28): seeded, reproducible helpers shared by tools/art/blender/*.py.

Run through tools/art/make-pbr (Blender 5.0.1 headless + python3-numpy; tools/setup-env.sh installs both).
Nothing here uses unseeded randomness: numpy Generators are created from fixed integer seeds, mesh noise is a hash
value noise. Conventions:
  * Texture arrays are float32 [row][col] with row 0 = BOTTOM of the image (Blender pixel order, Blender UV v = 0),
    so they go into bpy images without a flip; Godot sees the same picture (glTF flips v, PNG is written top-down).
  * Normal maps are tangent space, OpenGL convention (green = +v), which is what Godot expects.
  * ORM = R ambient occlusion, G roughness, B metallic (Godot's ORM layout), linear.
  * Builders write geometry in GODOT axes (x right, y up, z front) and convert with gd() to Blender (x, -z, y);
    the glTF exporter converts back (+Y up).
"""
import bpy
import bmesh
import hashlib
import math
import os
import numpy as np
from mathutils import Vector, Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "godot", "assets", "gen", "pbr")
TEX = os.path.join(OUT, "tex")


def log(*a):
    print("pbr_", *a, flush=True)


# ---------------------------------------------------------------- textures (numpy, tileable)

def rng(seed):
    return np.random.default_rng(int(seed) & 0x7FFFFFFF)


def _smooth(t):
    return t * t * (3.0 - 2.0 * t)


def vnoise(size, period, seed, aspect=(1, 1)):
    """Tileable value noise in [0,1]: a period*aspect lattice wrapped over the size x size image."""
    px, py = int(period * aspect[0]), int(period * aspect[1])
    g = rng(seed).random((py, px), dtype=np.float32)
    x = (np.arange(size, dtype=np.float32) + 0.5) * px / size
    y = (np.arange(size, dtype=np.float32) + 0.5) * py / size
    x0 = np.floor(x).astype(np.int32)
    y0 = np.floor(y).astype(np.int32)
    fx = _smooth(x - x0)[None, :]
    fy = _smooth(y - y0)[:, None]
    x0m, x1m = x0 % px, (x0 + 1) % px
    y0m, y1m = y0 % py, (y0 + 1) % py
    a = g[y0m][:, x0m]
    b = g[y0m][:, x1m]
    c = g[y1m][:, x0m]
    d = g[y1m][:, x1m]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def fbm(size, period, octaves, seed, gain=0.5, aspect=(1, 1)):
    out = np.zeros((size, size), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += vnoise(size, period * (2 ** o), seed + o * 101, aspect) * amp
        tot += amp
        amp *= gain
    return out / tot


def worley(size, cells, seed, jitter=0.85, aspect=(1, 1)):
    """Tileable Worley: returns (F1, F2, cell id in [0,1)) in cell units."""
    cx, cy = int(cells * aspect[0]), int(cells * aspect[1])
    r = rng(seed)
    pts = r.random((cy, cx, 2), dtype=np.float32) * jitter + (1 - jitter) * 0.5
    ids = r.random((cy, cx), dtype=np.float32)
    x = (np.arange(size, dtype=np.float32) + 0.5) * cx / size
    y = (np.arange(size, dtype=np.float32) + 0.5) * cy / size
    X, Y = np.meshgrid(x, y)
    ix, iy = np.floor(X).astype(np.int32), np.floor(Y).astype(np.int32)
    f1 = np.full((size, size), 9.0, np.float32)
    f2 = np.full((size, size), 9.0, np.float32)
    cid = np.zeros((size, size), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            nx, ny = ix + dx, iy + dy
            p = pts[ny % cy, nx % cx]
            d = np.hypot(nx + p[..., 0] - X, ny + p[..., 1] - Y)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            cid = np.where(closer, ids[ny % cy, nx % cx], cid)
            f1 = np.where(closer, d, f1)
    return f1, f2, cid


def blur(a, sigma):
    """Gaussian blur with wrap-around (FFT), sigma in pixels."""
    n = a.shape[0]
    f = np.fft.fftfreq(n).astype(np.float32)
    k = np.exp(-2 * (math.pi ** 2) * (sigma ** 2) * (f[None, :] ** 2 + f[:, None] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k)).astype(np.float32)


def sstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def normal_from_height(h, strength):
    """Tangent-space normal map (OpenGL, +v = +row) from a height field in [0,1]; strength ~ texels of relief."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-gx, -gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def ao_from_height(h, radius, depth):
    """Cavity occlusion: how far a texel sits below its blurred neighbourhood."""
    d = blur(h, radius) - h
    return np.clip(1.0 - d * depth, 0.0, 1.0)


def srgb(hexstr):
    h = hexstr.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def lerp3(a, b, t):
    t = t[..., None] if np.ndim(t) else t
    return a + (b - a) * t


def save_png(arr, path):
    """Save an HxW (grey) or HxWx3/4 float array in [0,1] as an 8-bit PNG (row 0 = bottom)."""
    arr = np.clip(arr.astype(np.float32), 0.0, 1.0)
    if arr.ndim == 2:
        arr = np.stack([arr, arr, arr], -1)
    hgt, wid = arr.shape[:2]
    if arr.shape[2] == 3:
        arr = np.concatenate([arr, np.ones((hgt, wid, 1), np.float32)], -1)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img = bpy.data.images.new(os.path.basename(path), wid, hgt, alpha=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(arr.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def save_set(name, albedo, height, rough, metal, ao, normal_strength, extra_normal=None):
    """Write <name>_albedo / _normal / _orm PNGs into assets/gen/pbr/tex."""
    nrm = normal_from_height(height, normal_strength) if extra_normal is None else extra_normal
    save_png(albedo, os.path.join(TEX, name + "_albedo.png"))
    save_png(nrm, os.path.join(TEX, name + "_normal.png"))
    save_png(np.stack([ao, rough, metal], -1), os.path.join(TEX, name + "_orm.png"))
    log("tex", name)


# ---------------------------------------------------------------- mesh noise (hash value noise, deterministic)

def _hash3(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 144665) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / float(0xFFFFFF)


def noise3(p, seed):
    """Smooth value noise at numpy points p (N,3) -> (N,) in [0,1]."""
    p = np.asarray(p, np.float64)
    i = np.floor(p).astype(np.int64)
    f = p - i
    u = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for dz in (0, 1):
        for dy in (0, 1):
            for dx in (0, 1):
                w = (u[:, 0] if dx else 1 - u[:, 0]) * (u[:, 1] if dy else 1 - u[:, 1]) * (u[:, 2] if dz else 1 - u[:, 2])
                out += w * _hash3(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm3(p, seed, octaves=3, gain=0.5):
    out = np.zeros(len(p))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += noise3(np.asarray(p) * (2 ** o), seed + o * 31) * amp
        tot += amp
        amp *= gain
    return out / tot


def hrand(i, seed):
    """Deterministic float in [0,1) for an integer key."""
    return _hash3(int(i), 7, 13, int(seed))


# ---------------------------------------------------------------- scene / mesh helpers

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.render.bake.margin = 6


def gd(x, y, z):
    """Godot axes (x right, y up, z front) -> Blender axes."""
    return Vector((x, -z, y))


def hexa(name, corners):
    """Object from 8 hexahedron corners in Godot axes: order (-x-y-z, +x-y-z, +x+y-z, -x+y-z, then +z the same)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new(gd(*c)) for c in corners]
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)):
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def block_corners(center, size, top=(1.0, 1.0), front=(1.0, 1.0), shear=(0.0, 0.0), rot=(0.0, 0.0, 0.0)):
    """Hexahedron: box of `size` around `center` (Godot axes), top face scaled by top=(sx, sz), front face scaled by
    front=(sx, sy), top shifted by shear=(dx, dz) * height, rotated by rot (degrees, x then y then z)."""
    cx, cy, cz = center
    hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    out = []
    for zz in (-1, 1):
        for (xx, yy) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            x, y, z = xx * hx, yy * hy, zz * hz
            if yy > 0:
                x *= top[0]
                z *= top[1]
                x += shear[0] * size[1]
                z += shear[1] * size[1]
            if zz > 0:
                x *= front[0]
                y *= front[1]
            v = Matrix.Rotation(math.radians(rot[2]), 3, "Z") @ Matrix.Rotation(math.radians(rot[1]), 3, "Y") @ Matrix.Rotation(math.radians(rot[0]), 3, "X") @ Vector((x, y, z))
            out.append((cx + v.x, cy + v.y, cz + v.z))
    return out


def apply_mod(ob, kind, **kw):
    m = ob.modifiers.new(kind.lower(), kind)
    for k, v in kw.items():
        setattr(m, k, v)
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def bevel(ob, width, segments=1, limit_angle=None):
    kw = {"width": width, "segments": segments, "profile": 0.6 if segments > 1 else 0.5}
    if limit_angle is not None:
        kw["limit_method"] = "ANGLE"
        kw["angle_limit"] = math.radians(limit_angle)
    return apply_mod(ob, "BEVEL", **kw)


def subdivide(ob, levels):
    return apply_mod(ob, "SUBSURF", levels=levels, render_levels=levels, subdivision_type="SIMPLE")


def displace(ob, amount, scale, seed, octaves=3, axis_bias=None, chip=0.0, chip_scale=None):
    """Push vertices along their normals by fbm noise (world units). chip > 0: also bite into convex edges where a
    second noise is high (broken corners). axis_bias=(x,y,z) Godot-space multiplier of the normal push."""
    me = ob.data
    me.update()
    n = len(me.vertices)
    co = np.empty(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    nr = np.empty(n * 3)
    me.vertices.foreach_get("normal", nr)
    nr = nr.reshape(n, 3)
    d = (fbm3(co * scale, seed, octaves) - 0.5) * 2.0 * amount
    if chip > 0.0:
        cs = chip_scale if chip_scale else scale * 0.6
        c = np.clip((noise3(co * cs + 17.0, seed + 5) - 0.6) / 0.4, 0, 1)
        # convexity proxy: distance from the object's centre relative to the bounding radius
        ctr = co.mean(0)
        r = np.linalg.norm(co - ctr, axis=1)
        conv = np.clip((r / max(r.max(), 1e-6) - 0.75) / 0.25, 0, 1)
        d -= c * conv * chip
    if axis_bias is not None:
        b = np.array([axis_bias[0], axis_bias[2], axis_bias[1]])
        nr = nr * b
    co = co + nr * d[:, None]
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    return ob


def join(objs, name):
    if len(objs) == 1:
        objs[0].name = name
        return objs[0]
    with bpy.context.temp_override(active_object=objs[0], selected_editable_objects=objs, selected_objects=objs):
        bpy.ops.object.join()
    objs[0].name = name
    objs[0].data.name = name
    return objs[0]


def duplicate(ob, name):
    c = ob.copy()
    c.data = ob.data.copy()
    c.name = name
    bpy.context.scene.collection.objects.link(c)
    return c


def shade_smooth(ob, angle=40.0):
    """Smooth normals split at sharp edges (auto smooth by angle, applied as custom normals on export)."""
    me = ob.data
    me.shade_smooth()
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
    return ob


def set_material(ob, family):
    """One glTF material slot named after the Godot family material (ArtDirector.pbr_mat)."""
    m = bpy.data.materials.get(family) or bpy.data.materials.new(family)
    if family not in [s.name for s in ob.data.materials]:
        ob.data.materials.append(m)
    idx = list(ob.data.materials).index(m)
    for p in ob.data.polygons:
        p.material_index = idx
    return ob


# ---------------------------------------------------------------- UVs

def _bm_uv(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    return bm, uv


def uv_box(ob, density, offset=(0.0, 0.0)):
    """Cube projection in object space (Godot axes), `density` texture repeats per metre: walls get u along the
    horizontal axis and v up (brick courses stay level), tops get x/z."""
    bm, uv = _bm_uv(ob)
    for f in bm.faces:
        n = f.normal  # Blender axes: x, y(-gz), z(up)
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            c = lp.vert.co
            if ax == 2:
                u, v = c.x, c.y
            elif ax == 0:
                u, v = (-c.y if n.x > 0 else c.y), c.z
            else:
                u, v = (c.x if n.y < 0 else -c.x), c.z
            lp[uv].uv = (u * density + offset[0], v * density + offset[1])
    bm.to_mesh(ob.data)
    bm.free()


def uv_smart(ob, density, angle=55.0, margin=0.01):
    """Smart UV project, then a uniform scale so `density` texture repeats per metre (tileable family textures)."""
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0.0, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
    if density is None:
        return
    bm, uv = _bm_uv(ob)
    a3, au = 0.0, 0.0
    for f in bm.faces:
        a3 += f.calc_area()
        ls = [lp[uv].uv for lp in f.loops]
        for i in range(1, len(ls) - 1):
            au += abs((ls[i] - ls[0]).cross(ls[i + 1] - ls[0])) * 0.5
    k = math.sqrt(a3 / max(au, 1e-9)) * density
    for f in bm.faces:
        for lp in f.loops:
            lp[uv].uv = lp[uv].uv * k
    bm.to_mesh(ob.data)
    bm.free()


def uv_trim(ob, faces_rect, along, density):
    """Trim-sheet mapping for a long part: u = coordinate along `along` (Godot axis index 0/1/2) * density (repeats
    across the full sheet width), v = the face's cross coordinate fitted into the strip (v0, v1) of the sheet."""
    v0, v1 = faces_rect
    bm, uv = _bm_uv(ob)
    bax = [0, 2, 1][along]
    lo = min(v.co[bax] for v in bm.verts)
    for f in bm.faces:
        n = f.normal
        # cross axis: the remaining axis with the larger extent on this face
        cands = [i for i in range(3) if i != bax]
        cross = min(cands, key=lambda i: abs(n[i]))
        cs = [lp.vert.co[cross] for lp in f.loops]
        cmin, cmax = min(cs), max(cs)
        span = max(cmax - cmin, 1e-6)
        for lp in f.loops:
            c = lp.vert.co
            t = (c[cross] - cmin) / span
            lp[uv].uv = ((c[bax] - lo) * density, v0 + (v1 - v0) * (0.08 + 0.84 * t))
    bm.to_mesh(ob.data)
    bm.free()


# ---------------------------------------------------------------- vertex colours (tone, baked AO, moss)

def vertex_colors(ob, tone_fn=None, ao=None, moss_fn=None):
    """Write the exported colour attribute "Col" (linear, per face corner): rgb = tone * AO, a = 1 - moss.
    tone_fn(co Nx3 Blender, normal Nx3) -> Nx3; moss_fn(co, normal) -> N in [0,1]; ao = per-loop array or None."""
    me = ob.data
    nl = len(me.loops)
    vi = np.empty(nl, np.int64)
    me.loops.foreach_get("vertex_index", vi)
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)[vi]
    # face normals per loop
    fn = np.empty(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", fn)
    fn = fn.reshape(-1, 3)
    lt = np.empty(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_total", lt)
    nrm = np.repeat(fn, lt, axis=0)
    rgb = tone_fn(co, nrm) if tone_fn else np.ones((nl, 3))
    if ao is not None:
        rgb = rgb * ao[:, None]
    a = 1.0 - (moss_fn(co, nrm) if moss_fn else np.zeros(nl))
    col = np.concatenate([rgb, a[:, None]], 1).astype(np.float32)
    if "Col" in me.color_attributes:
        me.color_attributes.remove(me.color_attributes["Col"])
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    at.data.foreach_set("color", col.ravel())
    me.color_attributes.active_color = at
    me.color_attributes.render_color_index = me.color_attributes.find("Col")


def bake_vertex_ao(ob, samples=48, distance=1.5):
    """Cycles AO baked into a temporary corner colour attribute (everything else in the scene occludes);
    returns the per-loop AO."""
    me = ob.data
    if "AOtmp" in me.color_attributes:
        me.color_attributes.remove(me.color_attributes["AOtmp"])
    at = me.color_attributes.new("AOtmp", "FLOAT_COLOR", "CORNER")
    me.color_attributes.active_color = at
    sc = bpy.context.scene
    sc.cycles.samples = samples
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.light_settings.distance = distance
    if not me.materials:
        me.materials.append(bpy.data.materials.new("tmp"))
    sc.render.bake.target = "VERTEX_COLORS"
    sc.render.bake.use_selected_to_active = False
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        bpy.ops.object.bake(type="AO")
    c = np.empty(len(me.loops) * 4, np.float32)
    at.data.foreach_get("color", c)
    me.color_attributes.remove(at)
    sc.render.bake.target = "IMAGE_TEXTURES"
    return c.reshape(-1, 4)[:, 0]


# ---------------------------------------------------------------- image bakes (hero assets)

def bake_image(lo, his, kind, size, samples=32, extrusion=0.04, distance=0.6, clear=True, image=None, emit_mat=None):
    """Bake `kind` (NORMAL / AO / EMIT) from the high objects onto lo's active UV into `image` (created if None).
    emit_mat: material assigned to the highs for EMIT bakes. Returns the bpy image."""
    sc = bpy.context.scene
    sc.cycles.samples = samples
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.light_settings.distance = distance
    if image is None:
        image = bpy.data.images.new(lo.name + "_" + kind, size, size, float_buffer=True, alpha=False)
        image.colorspace_settings.name = "Non-Color"
    m = bpy.data.materials.get("_bake_" + lo.name) or bpy.data.materials.new("_bake_" + lo.name)
    m.use_nodes = True
    nt = m.node_tree
    tn = nt.nodes.get("bake_img") or nt.nodes.new("ShaderNodeTexImage")
    tn.name = "bake_img"
    tn.image = image
    nt.nodes.active = tn
    lo.data.materials.clear()
    lo.data.materials.append(m)
    if emit_mat is not None:
        for h in his:
            h.data.materials.clear()
            h.data.materials.append(emit_mat)
    b = sc.render.bake
    b.target = "IMAGE_TEXTURES"
    b.use_selected_to_active = True
    b.cage_extrusion = extrusion
    b.max_ray_distance = extrusion * 2.5
    b.use_clear = clear
    b.margin = 6
    b.normal_space = "TANGENT"
    sel = list(his) + [lo]
    with bpy.context.temp_override(active_object=lo, object=lo, selected_objects=sel, selected_editable_objects=sel):
        bpy.ops.object.bake(type=kind)
    return image


def image_array(img):
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


def emit_material(name, attr=None, pointiness=None):
    """Emission material for EMIT bakes: colour attribute `attr`, or Cycles pointiness mapped through (lo, hi)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs[0], out.inputs[0])
    if attr:
        a = nt.nodes.new("ShaderNodeAttribute")
        a.attribute_name = attr
        nt.links.new(a.outputs["Color"], em.inputs["Color"])
    elif pointiness:
        g = nt.nodes.new("ShaderNodeNewGeometry")
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs[1].default_value = pointiness[0]
        mr.inputs[2].default_value = pointiness[1]
        nt.links.new(g.outputs["Pointiness"], mr.inputs[0])
        nt.links.new(mr.outputs[0], em.inputs["Color"])
    return m


def uv_pack(ob, margin=0.006, smart_angle=50.0):
    """Unique UV atlas for a hero asset: smart project per island, then pack into 0..1."""
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(smart_angle), island_margin=margin, area_weight=0.0)
        bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(rotate=True, margin=margin)
        bpy.ops.object.mode_set(mode="OBJECT")


# ---------------------------------------------------------------- export

def export_glb(objs, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=True,
                              export_materials="PLACEHOLDER", export_yup=True, export_normals=True,
                              export_texcoords=True, export_animations=False, export_skins=False,
                              export_morph=False, export_cameras=False, export_lights=False, export_extras=False)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
    log("glb", name, "triangles", tris)
    return tris


def file_hash(paths):
    h = hashlib.sha1()
    for p in paths:
        with open(p, "rb") as f:
            h.update(f.read())
    return h.hexdigest()

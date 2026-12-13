"""Örnek: Blender'ı komut satırından (headless) çalıştırıp projeye özgü basit bir modeli GLB'ye aktarır.

Kullanım (Windows Git Bash ya da tablet; blender PATH'te, `source ~/.local/golem-env.sh`):
    blender -b --factory-startup --python tools/blender/export_glb_example.py -- OUT.glb [--seed N]

Örnek model: köşeli, pahlı, aşınmış bir taş blok (ART_DIRECTION "özgün stil katmanı": köşeli, ağır, kırık kenar).
Dokular burada üretilmez: oyunda kütüphane malzemesi (godot/assets/materials/) bağlanır; GLB yalnız geometri + UV taşır.
Not (CLAUDE.md kural 4): zemin örtüsü (ot/bitki kartları) Blender'da üretilmez; Blender yalnız projeye özgü modeller içindir.
Gerçek üretim betikleri tools/art/blender/ altında (make-pbr); bu dosya yalnız hattın çalıştığını gösteren şablondur.
"""
import random
import sys

import bpy
import bmesh


def args() -> tuple[str, int]:
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = a[0] if a else "example_block.glb"
    seed = int(a[a.index("--seed") + 1]) if "--seed" in a else 1
    return out, seed


def make_block(seed: int) -> bpy.types.Object:
    rng = random.Random(seed)  # seed'li: aynı seed aynı geometri
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(1.2, 0.6, 0.5), verts=bm.verts)
    # Kırık/pahlı kenarlar: köşeleri hafifçe kaydır, sonra kenarları pahla (yuvarlak değil, 1 segment).
    for v in bm.verts:
        v.co.x += rng.uniform(-0.04, 0.04)
        v.co.y += rng.uniform(-0.03, 0.03)
        v.co.z += rng.uniform(-0.03, 0.03)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.035, segments=1, affect="EDGES")
    me = bpy.data.meshes.new("example_block")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("example_block", me)
    bpy.context.scene.collection.objects.link(obj)
    # Tabanı y=0'a oturt (Godot'ta yere konur), düz gölgeleme (köşeli dil).
    obj.location.z = 0.25
    for p in me.polygons:
        p.use_smooth = False
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def main() -> None:
    out, seed = args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obj = make_block(seed)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="NONE")
    print(f"export_glb_example: {out} tris={sum(len(p.vertices) - 2 for p in obj.data.polygons)}")


main()

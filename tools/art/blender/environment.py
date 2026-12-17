"""Production props. Metres in Godot axes, origin at the existing placement anchor."""
import math
import os
import random
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import pbrkit as K

TAU = math.tau
sin, cos = math.sin, math.cos
parts = []
rng = random.Random(320503)
rand = rng.uniform


def finish(obj, family, tint=1, bevel=0):
    if bevel:
        K.bevel(obj, bevel, 1, 35)
    K.set_material(obj, family)
    K.uv_box(obj, .55 if family in ('rock', 'stone_brick') else .82, (rng.random(), rng.random()))
    if family == 'wood':
        # Keep each board within one of the four grain strips. End caps keep box UVs.
        verts = obj.data.vertices
        span = [max(v.co[i] for v in verts)-min(v.co[i] for v in verts) for i in range(3)]
        axis = max(range(3), key=span.__getitem__)
        uvs = obj.data.uv_layers.active.data
        strip = (len(parts) % 4) * .25
        for face in obj.data.polygons:
            if abs(face.normal[axis]) > .86:
                continue
            cross = min((i for i in range(3) if i != axis), key=lambda i: abs(face.normal[i]))
            points = [verts[i].co for i in face.vertices]
            lo = min(p[cross] for p in points)
            width = max(p[cross] for p in points) - lo
            if width < 1e-5:
                continue
            for i, p in zip(face.loop_indices, points):
                uvs[i].uv = (p[axis]*.56 + len(parts)*.319, strip+.025+.2*(p[cross]-lo)/width)
    dye = np.array(tint) * rand(.81, 1.05)

    def tone(p, n):
        # Damp foot, soot and worn upward-facing edges. All variation is baked.
        h = p[:, 2]
        ash = K.noise3(p * 3.5, 67)
        gain = (.6 + .4 * np.clip(h * 3.4, 0, 1)) * (.72 + .39 * ash + .14 * n[:, 2])
        return np.ones_like(p) * gain[:, None] * dye

    def moss(p, n):
        return np.clip(.48 - p[:, 2], 0, .48) * (.45 + .55 * n[:, 2]) if family in ('rock', 'stone_brick') else np.zeros(len(p))

    K.vertex_colors(obj, tone, moss_fn=moss)
    parts.append(obj)


def mesh(vertices, faces, family, tint=1, bevel=0):
    me = bpy.data.meshes.new(family)
    me.from_pydata([K.gd(*p) for p in vertices], [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(family, me)
    bpy.context.scene.collection.objects.link(obj)
    finish(obj, family, tint, bevel)


def block(p, size, mat='wood', tint=1, bevel=.009, rot=(0, 0, 0), chip=0):
    corners = K.block_corners(p, size, rot=rot)
    if chip:
        corners = [tuple(x + rand(-chip, chip) for x in v) for v in corners]
    finish(K.hexa(mat, corners), mat, tint, bevel)


def shaft(a, b, radius, end=None, mat='wood', tint=1, sides=7):
    a, b = Vector(a), Vector(b)
    d = (b-a).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    points = [p + r * (u*cos(i*TAU/sides) + v*sin(i*TAU/sides))
              for p, r in [(a, radius), (b, end if end is not None else radius)] for i in range(sides)]
    faces = [list(range(sides)), list(range(sides, 2*sides))]
    for i in range(sides):
        j = (i+1) % sides
        faces.append((i, j, j+sides, i+sides))
    mesh(points, faces, mat, tint)


def hoop(y, radius, height, mat='metal', tint=1, n=12, thickness=.024):
    vs = [(r*cos(i*TAU/n), h, r*sin(i*TAU/n)) for r, h in
          [(radius, y), (radius, y+height), (radius-thickness, y+height), (radius-thickness, y)] for i in range(n)]
    fs = []
    for j in range(4):
        for i in range(n):
            k, l = (i+1) % n, (j+1) % 4
            fs.append((j*n+i, j*n+k, l*n+k, l*n+i))
    mesh(vs, fs, mat, tint)


def sheet(rows, mat='cloth', tint=1):
    # Closed folded panels with a narrow hem, visible from both sides.
    w = len(rows[0])
    face = [Vector(p) for row in rows for p in row]
    offset = (face[1]-face[0]).cross(face[w]-face[0]).normalized() * .012
    n = len(face)
    fs = []
    for j in range(len(rows)-1):
        for i in range(w-1):
            a = j*w+i
            q = [a, a+1, a+w+1, a+w]
            fs.extend([q, [v+n for v in q]])
            for edge, boundary in enumerate((j == 0, i == w-2, j == len(rows)-2, i == 0)):
                if boundary:
                    x, y = q[edge], q[(edge+1) % 4]
                    fs.append((x, y, y+n, x+n))
    mesh(face + [p+offset for p in face], fs, mat, tint)


def export(name, scale=1.0, budget=2600):
    obj = K.join(parts, name)
    parts.clear()
    # Triangulate end caps before glTF tangent generation. Bake crevice contact once.
    K.apply_mod(obj, 'TRIANGULATE')
    ao = K.bake_vertex_ao(obj, samples=16, distance=.42)
    colors = obj.data.color_attributes
    attr = colors["Col"]
    rgba = np.empty((len(attr.data), 4), np.float32)
    attr.data.foreach_get("color", rgba.ravel())
    rgba[:, :3] *= (.46 + .54*np.clip(ao, 0, 1))[:, None]
    attr.data.foreach_set("color", rgba.ravel())
    colors.active_color = attr
    colors.render_color_index = colors.find("Col")
    if scale != 1.0:
        for vertex in obj.data.vertices:
            vertex.co /= scale
        obj.data.update()
    tris = K.export_glb([obj], name)
    assert tris < budget, name
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.context.view_layer.update()


def canvas():
    for side in [-1, 1]:
        rows = []
        for i in range(7):
            t = i/6
            rows.append([(side*(1.39*t - .115*sin(t*math.pi) + .036*sin(j*2.4)*t),
                          1.94*(1-t) - .13*sin(j*math.pi/10)*(1-t) + .045*sin(j*2.1)*t,
                          -1.3 + j*.26) for j in range(11)])
        sheet(rows, tint=(.89, .74, .55))
        for j in [0, 5, 10]:
            for i in range(0, 6, 2):
                shaft(rows[i][j], rows[i+2][j], .017, mat='wood', tint=.52, sides=4)
        for z in [-1.31, 1.31]:
            shaft((side*.045, 1.96, z), (side*1.42, -.07, z), .046, .057)
            shaft((side*1.5, -.12, z), (side*1.5, .28, z), .055, .04)
        sheet([[(side*.04, 1.87, 1.29), (side*.09, 1.81, 1.29)],
               [(side*.19, 1.13, 1.34), (side*.57, 1.11, 1.29)],
               [(side*.77, .06, 1.36), (side*1.34, .03, 1.29)]], tint=(.7, .52, .36))
    sheet([[(-.03, 1.91, -1.28), (.03, 1.91, -1.28)],
           [(-1.36, 0, -1.28), (1.36, 0, -1.28)]], tint=.52)
    for z in [-1.38, 1.38]:
        shaft((0, -.12, z), (0, 2.1, z), .072, .055)
        shaft((0, 1.91, z), (0, .04, z*1.57), .019, sides=4)
        shaft((0, -.09, z*1.57), (0, .22, z*1.57), .048)
    shaft((0, 1.94, -1.52), (0, 1.94, 1.52), .064)
    block((0, .028, .05), (2.47, .05, 2.42), 'cloth', .3)
    export('tent')


def stores():
    for i in range(5):
        x = (i-2)*.15
        block((x, .763, 0), (.146, .07, .74), tint=rand(.65, 1.17), bevel=.005)
        for s in [-1, 1]:
            block((x, .38, s*.35), (.147, .74, .05), bevel=0)
            block((s*.35, .38, x), (.05, .74, .147), bevel=0)
    for s in [-1, 1]:
        for y in [.07, .71]:
            block((0, y, s*.395), (.84, .095, .058), tint=.65)
            block((s*.392, y, 0), (.055, .095, .75), tint=.65)
        block((0, .39, s*.397), (.9, .09, .048), rot=(0, 0, 39*s))
        for x in [-.32, .32]:
            block((x, .39, s*.393), (.06, .78, .054), 'metal', .65, 0)
            for y in [.07, .71]:
                shaft((x, y, s*.42), (x, y, s*.436), .022, mat='metal', sides=5)
    export('crate')
    for i in range(14):
        a = i*TAU/14
        rows = [[(r*cos(t), y, r*sin(t)) for t in [a-.217, a+.217]]
                for y, r in [(0, .336), (.25, .39), (.5, .41), (.75, .39), (rand(.98, 1.02), .336)]]
        sheet(rows, 'wood', rand(.65, 1.16))
    for y, r in [(.075, .37), (.27, .407), (.68, .407), (.88, .37)]:
        hoop(y, r, .054, n=14)
    shaft((0, .9, 0), (0, .976, 0), .333, sides=14)
    shaft((.14, .97, .08), (.14, .996, .08), .046, tint=.47)
    export('barrel')
    shaft((0, -.045, 0), (0, .14, 0), .63, sides=12)
    for y, r in [(.09, .66), (.64, .636), (1.79, .59)]:
        hoop(y, r, .091, thickness=.048)
    for i in range(12):
        a = i*TAU/12
        x, z = cos(a), sin(a)
        shaft((.61*x, .1, .61*z), (.55*x, 1.87, .55*z), .034, mat='metal', sides=5)
        shaft((.55*x, 1.87, .55*z), (.09*x, 2.18, .09*z), .036, mat='metal', sides=5)
    shaft((0, 2.12, 0), (0, 2.29, 0), .15, .07, 'metal')
    export('cage')


def barriers():
    for i in range(13):
        x = (i-6)*.236
        h = rand(2.16, 2.75) if i != 4 else 1.57
        p = (x+rand(-.035, .035), h-.27, rand(-.04, .04))
        shaft((x, -.21, 0), p, .129, .116, tint=rand(.5, .93))
        shaft(p, (p[0]+.022, h, p[2]), .116, .013, tint=.44 if i%3 else 1.3)
    for y in [.53, 1.69]:
        block((0, y, -.146), (3.03, .157, .097), rot=(0, 0, -2))
        for x in [-1.18, 0, 1.18]:
            block((x, y, -.202), (.075, .21, .037), 'metal', .66, 0)
    export('palisade')
    for x in [-.97, .97]:
        shaft((x, -.16, 0), (x+.038, rand(.98, 1.1), .01), .092, .074)
        for y in [.34, .81]:
            shaft((x, y, .08), (x, y, .17), .027, mat='metal')
    for y in [.34, .81]:
        block((0, y, .09), (2.18, .126, .072), rot=(0, 0, -1.4), chip=.017)
    block((.27, .57, -.03), (1.43, .092, .055), tint=.58, rot=(0, 0, 21))
    export('fence')


def stone(p, size, angle=0, tint=1, mat='stone_brick'):
    block(p, size, mat, tint, min(size)*.115, (rand(-4, 4), angle, rand(-4, 4)), min(size)*.105)


def rubble(x, z, n):
    for i in range(n):
        d = rand(.08, .24)
        stone((x+rand(-.26, .26), d*.19, z+rand(-.22, .22)), (d, d*.68, d*1.4), i*43, .74, 'rock')


def masonry():
    for i in range(3):
        for j in range(10):
            a = (j+.5*(i%2))*TAU/10
            stone((.694*cos(a), .09+i*.247, .694*sin(a)), (.304, .254, .436), -j*36-18*(i%2), .86+i*.09)
    shaft((0, .08, 0), (0, .11, 0), .56, mat='stone_brick', tint=.09, sides=12)
    for s in [-1, 1]:
        block((s*.69, 1.38, 0), (.14, 1.88, .152))
        block((s*.69, 2.05, 0), (.18, .076, .177), 'metal')
        block((s*.69, 2.268, 0), (.23, .12, .235))
    shaft((-.86, 1.79, 0), (.88, 1.79, 0), .081)
    shaft((-.23, 1.79, 0), (.19, 1.79, 0), .135, tint=.59, sides=10)
    shaft((.87, 1.79, 0), (.87, 1.53, .14), .043, mat='metal')
    shaft((.885, 1.54, .14), (.72, 1.54, .14), .04)
    shaft((0, 1.69, .078), (0, .3, .078), .022, sides=5)
    export('well')
    stone((0, .11, 0), (1.05, .38, 1.02))
    for y, r, h in [(.27, .527, .16), (.43, .445, .17), (.59, .39, .08), (2.42, .38, .12)]:
        shaft((0, y, 0), (0, y+h, 0), r, r*.95, 'stone_brick', sides=12)
    for i in range(4):
        y = .66+i*.448
        shaft((0, y, 0), (.018, y+.445, 0), .343-i*.01, .338-i*.01, 'stone_brick', sides=12)
    for i in range(10):
        a = i*TAU/10
        x, z = cos(a)*.314, sin(a)*.314
        shaft((x, .61, z), (x*.9, 2.42, z*.9), .041, .031, 'stone_brick', .82, 5)
    for i in range(3):
        stone(((i-1)*.194, 2.71+.082*i, 0), (.22, .43+.19*i, .5), 3*i)
    rubble(.41, .31, 5)
    export('ruin_column')
    stone((0, .174, 0), (1.13, .413, .735))
    stone((-.234, .592, 0), (.62, .425, .68), -7)
    stone((.322, .485, .01), (.43, .25, .605), 9)
    rubble(.465, .286, 4)
    export('ruin_block')
    for x, z, size in [(0, 0, .64), (-.32, .09, .35), (.34, .04, .22)]:
        block((x, size*.28, z), (size*.86, size*.81, size*.61), 'rock', .96, size*.07,
              (12, -17, -19), size*.115)
    rubble(-.17, -.12, 3)
    export('rock_shard')


def fires():
    for i in range(10):
        a = i*TAU/10
        stone((.58*cos(a), .08, .58*sin(a)), (.255, rand(.18, .29), .36), -36*i, .65, 'rock')
    shaft((0, -.05, 0), (0, .109, 0), .495, mat='rock', tint=.18, sides=12)
    for i in range(6):
        a = i*TAU/6
        shaft((.48*cos(a), .115, .48*sin(a)), (-.13*cos(a), .27+.03*i, -.13*sin(a)), .089, .052, tint=.27)
    for i in range(9):
        a = i*TAU/9
        block((.265*cos(a), .164, .265*sin(a)), (.123, .103, .12), 'ember', 1, .023, chip=.021)
    export('campfire')
    for i in range(4):
        a = i*TAU/4
        shaft((.48*cos(a), -.06, .48*sin(a)), (.238*cos(a), .88, .238*sin(a)), .059, .043, 'metal')
    hoop(.34, .392, .061)
    shaft((0, .76, 0), (0, 1.12, 0), .226, .474, 'metal', .75, 12)
    hoop(1.09, .512, .095, thickness=.058)
    shaft((0, 1.12, 0), (0, 1.154, 0), .438, mat='ember', sides=12)
    for i in range(8):
        a = i*TAU/8
        shaft((.454*cos(a), 1.07, .454*sin(a)), (.512*cos(a), 1.37, .512*sin(a)), .045, .006, 'metal', sides=5)
        shaft((.36*cos(a), 1.18, .36*sin(a)), (0, 1.22, 0), .049, tint=.24)
    export('brazier')
    for lamp in [False, True]:
        shaft((0, -.13, 0), (0, 2.57 if lamp else 2.05, 0), .093, .063)
        for y in [.13, 1.78, 1.93]:
            hoop(y, .101, .075, n=8)
        if lamp:
            block((.301, 2.48, 0), (.86, .103, .126))
            block((.192, 2.26, 0), (.548, .074, .085), rot=(0, 0, 43))
            shaft((.55, 2.3, 0), (.55, 2.5, 0), .021, mat='metal')
            shaft((.55, 2, 0), (.55, 2.29, 0), .094, .123, 'ember', sides=6)
            for i in range(6):
                a = i*TAU/6
                shaft((.55+.1*cos(a), 2, .1*sin(a)), (.55+.13*cos(a), 2.3, .13*sin(a)), .016, mat='metal', sides=4)
            shaft((.55, 2.29, 0), (.55, 2.4, 0), .175, .046, 'metal')
            shaft((.55, 1.96, 0), (.55, 2.01, 0), .105, .126, 'metal')
        else:
            shaft((0, 1.72, 0), (0, 2.24, .22), .062, .082, 'metal')
            shaft((0, 2.07, .22), (0, 2.29, .22), .078, .134, 'metal')
            shaft((0, 2.28, .22), (0, 2.34, .22), .117, .074, 'ember')
        export('lamp_post' if lamp else 'torch_post')


def standards():
    for legion in [True, False]:
        shaft((0, -.15, 0), (0, 3.62, 0), .069, .049)
        shaft((0, 3.56, 0), (0, 3.95, 0), .092, .004, 'metal')
        shaft((-.054, 3.46, 0), (1.25, 3.46, 0), .043)
        for x in [.12, .61, 1.155]:
            block((x, 3.424, 0), (.082, .155, .105), 'metal', .7)
        rows = []
        for j in range(9):
            rows.append([(.1+i*.112, 3.4-.265*j + (rand(.02, .38) if j == 8 else 0),
                          .049*sin(i*1.37+j*.32) + .042*sin(j*.7)) for i in range(11)])
        sheet(rows, 'standard', (1, .073, .038) if legion else (.88, .73, .49))
        if legion:
            # Existing skull and crossed bones on the two faces.
            for z in [-.092, .092]:
                for angle in [-26, 26]:
                    block((.66, 2.315, z), (.845, .059, .021), 'insignia', 1, 0, (0, 0, angle))
                shaft((.66, 2.661, z-.013), (.66, 2.661, z+.013), .233, mat='insignia', sides=9)
                block((.66, 2.483, z), (.25, .199, .031), 'insignia', bevel=0)
                for x in [.571, .749]:
                    block((x, 2.68, z*1.2), (.103, .085, .025), 'insignia', .028, 0)
        export('banner_legion' if legion else 'banner_town')


def deadwood():
    for fallen in [True, False]:
        a, b = ((-1.56, .19, 0), (1.56, .207, .02)) if fallen else ((0, -.105, 0), (0, .536, 0))
        shaft(a, b, .267 if fallen else .438, .201 if fallen else .318, 'bark', 1.42, 11)
        for i in range(9):
            t = i*TAU/9
            if fallen:
                x = i*.34-1.33
                shaft((x, .175, 0), (x+.24, .24+rand(.1, .46), .285*sin(t)), .084, .031, 'bark')
            else:
                shaft((.25*cos(t), .276, .25*sin(t)), (.66*cos(t), -.06, .66*sin(t)), .147, .044, 'bark')
                shaft((.274*cos(t), .47, .274*sin(t)), (.289*cos(t), rand(.555, .705), .29*sin(t)), .048, .01)
        if fallen:
            for x in [-1.56, 1.56]:
                shaft((x, .2, .01), (x*1.008, .2, .01), .175, tint=1.36, sides=10)
        else:
            shaft((0, .535, 0), (0, .549, 0), .28, tint=1.45, sides=11)
        export('tree_log' if fallen else 'tree_stump')


def landmark():
    # Preserve the original inaccessible octagonal tower, buttresses, red slits and broken spire.
    block((0, 1.1, 0), (12, 5, 10), 'rock', .8, .91, (4, -16, -5), 1.23)
    for i in range(6):
        y = 2+i*4
        shaft((0, y, 0), (0, y+4, 0), 5-i*.31, 4.69-i*.31, 'stone_brick', .67, 8)
        hoop(y+3.82, 4.99-i*.31, .47, 'stone_brick', .83, 8, .48)
    for i in range(8):
        a = i*TAU/8
        x, z = cos(a), sin(a)
        shaft((6*x, .3, 6*z), (3.29*x, 21, 3.29*z), 1.16, .46, 'stone_brick', sides=5)
        shaft((3.16*x, 25, 3.16*z), (3.68*x, rand(27, 34.8), 3.68*z), .76, .096, 'stone_brick', .59, 5)
        for j in [2, 4, 5]:
            r = (4.87-j*.31)*.924
            block((r*cos(a+.393), 4+j*4, r*sin(a+.393)), (.34, 1.75, .22), 'rift', 1, 0, (0, -i*45-22.5, 0))
    for i in range(4):
        shaft((i*.32, 22+i*1.35, 3.24), ((i+1)*.32, 23.35+i*1.35, 3.23), .115, .069, 'rift', sides=4)
    export('tower_corrupt')


if __name__ == "__main__":
    K.reset()
    for build in (canvas, stores, barriers, masonry, fires, standards, deadwood, landmark):
        build()
    K.log("environment done")

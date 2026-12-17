"""Bank A1. From repo root: bash tools/art/make-pbr bank. CC0 rock_wall_08, Amal Kumar."""
import sys
import time
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pbrkit as K

OUT = Path(K.ROOT) / 'godot/debug/bank_a1'
REPORT = Path.home() / 'golem-bank-a1'
SIZE = 1024
SEED = 320301
K.OUT = str(OUT)


def coords(mesh):
    return np.array([v.co[:] for v in mesh.vertices])


def sculpt(obj, fine):
    mesh = obj.data
    p = coords(mesh)
    n = np.array([v.normal[:] for v in mesh.vertices])
    x, y, z = p.T
    # Bedding strikes across the exposed facets. Erosion deepens only some beds.
    level = z - .22*x + .14*y + .052*(K.fbm3(p*4, SEED)-.5)
    ridge = np.abs(np.sin(level*15 + 1.6*K.fbm3(p*1.6,75)))
    groove = np.maximum(0, 1-ridge/.39)**2 * np.clip(3*K.fbm3(p*2.9,29)-.85,0,1)
    if fine:
        relief = .024*(K.fbm3(p*24, 55, 4)-.5) - .012*groove
        relief += .006*(K.noise3(p*95, 86)-.5)
    else:
        relief = .16*(K.fbm3(p*2.8, SEED+2)-.5) + .055*(K.noise3(p*9, 69)-.5)
        relief -= .048*groove*K.noise3(p*1.9, 33)
    mesh.vertices.foreach_set('co', (p + relief[:, None]*n).astype('f').ravel())
    mesh.update()


def mass():
    # Half spaces cut a tilted bed into a crown, a split shoulder and two lower ledges.
    planes = [((1,.18,.39),1.17), ((-1,.31,.17),1.01), ((.16,1,.31),.94),
              ((-.23,-1,.16),.82), ((-.41,.19,1),1.0), ((.61,.47,1),1.24),
              ((-.8,-.62,.56),1.13), ((.7,-.75,.33),1.01), ((-.59,.75,.14),.96),
              ((.78,.68,-.11),1.11), ((0,0,-1),.17), ((-.44,-.7,1),1.12)]
    seams = [((1,-.22,-.34),-.18), ((.05,1,.38),.64), ((.58,.65,.51),.83)]
    pieces = []
    for i, cuts in enumerate([[(0,1),(1,1)], [(0,-1),(2,1),(1,1)], [(1,-1)], [(0,-1),(1,1),(2,-1)]]):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=4)
        limits = planes.copy()
        for index, sign in cuts:
            normal, h = seams[index]
            limits.append((Vector(normal)*sign, h*sign-.012))
        if i >= 2:
            limits.append(((-.19,.14,1), .53 if i == 2 else .72))
        for normal, h in limits:
            n = Vector(normal)
            result = bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                                            plane_co=n*h/n.length_squared, plane_no=n.normalized(),
                                            clear_outer=True, dist=.00001)
            edges = [e for e in result['geom_cut'] if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
            if edges:
                bmesh.ops.holes_fill(bm, edges=edges)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=[.064,.046,.027,.039][i],
                        segments=2, clamp_overlap=True, affect='EDGES')
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        mesh = bpy.data.meshes.new('bed')
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new('bed',mesh)
        bpy.context.collection.objects.link(obj)
        K.activate(obj)
        obj.data.remesh_voxel_size = .029
        bpy.ops.object.voxel_remesh()
        K.apply_mod(obj,'SMOOTH',factor=.64,iterations=3)
        sculpt(obj, False)
        pieces.append(obj)
    return K.join(pieces,'bank')


def mobile(src, target):
    ob = K.duplicate(src, 'lod'+str(target))
    K.apply_mod(ob,'TRIANGULATE')
    K.apply_mod(ob,'DECIMATE',ratio=target/len(ob.data.polygons))
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.0001)
    if any(not e.is_manifold for e in bm.edges):
        raise ValueError('non-manifold mobile mesh')
    bm.to_mesh(ob.data)
    bm.free()
    K.apply_mod(ob,'TRIANGULATE')
    K.shade_smooth(ob, 55)
    K.uv_pack(ob, margin=.0045, smart_angle=39)
    return ob


def raster(mesh):
    # Barycentric world coordinates, normal and edge diagnostic in the unique bake atlas.
    uv = np.array([v.uv[:] for v in mesh.uv_layers.active.data])*SIZE-.5
    p = np.zeros((SIZE,SIZE,3),'f')
    normals = np.zeros_like(p)
    count = np.zeros(p.shape[:2],int)
    lines = np.zeros_like(count)
    for face in mesh.polygons:
        a,b,c = uv[list(face.loop_indices)]
        x0,y0 = np.maximum(np.floor(np.minimum.reduce([a,b,c])).astype(int),0)
        x1,y1 = np.minimum(np.ceil(np.maximum.reduce([a,b,c])).astype(int)+1,SIZE)
        yy,xx = np.mgrid[y0:y1,x0:x1]
        mat = np.linalg.inv(np.array([b-a,c-a]).T)
        v,w = mat @ np.stack([xx.ravel()-a[0], yy.ravel()-a[1]])
        weights = np.stack([1-v-w,v,w],axis=1)
        valid = weights.min(1)>=0
        key = yy.ravel()[valid],xx.ravel()[valid]
        verts = [mesh.vertices[i] for i in face.vertices]
        p[key] = weights[valid] @ np.array([t.co[:] for t in verts])
        normals[key] = weights[valid] @ np.array([t.normal[:] for t in verts])
        lines[key] = weights[valid].min(1)<.025
        count[key] += 1
    K.save_png(lines, str(REPORT/'uv.png'))
    print('A1 coverage', (count>0).mean(), 'overlap pixels', (count>1).sum(),flush=True)
    if (count>1).any():
        raise ValueError('overlapping UV')
    return p, normals, count>0


def pad(image, valid):
    # Extend borders without wrapping the atlas.
    valid = valid.copy()
    for _ in range(10):
        for axis,step in [(0,1),(1,1),(0,-1),(1,-1)]:
            add = np.roll(valid,step,axis) & ~valid
            if axis:
                add[:,0 if step>0 else -1] = False
            else:
                add[0 if step>0 else -1] = False
            image[add] = np.roll(image,step,axis)[add]
            valid |= add
    return image


def maps(low, high):
    started = time.time()
    p,n,valid = raster(low.data)
    norm = K.image_array(K.bake_image(low,[high],'NORMAL',SIZE,1,.055))[...,:3].copy()
    ao = K.image_array(K.bake_image(low,[high],'AO',SIZE,12,.055,.42))[...,0].copy()
    print('A1 bake seconds',time.time()-started,'dark pixels', (ao[valid]<.01).mean(),flush=True)
    K.save_png(ao,str(REPORT/'ao.png'))
    # Reproject the existing graded CC0 rock set at its documented 1.8 metre repeat.
    q = p[valid]
    direction = n[valid]
    weights = abs(direction)**5
    weights /= weights.sum(1,keepdims=True)+1e-8

    def sample(name):
        img = bpy.data.images.load(str(Path(K.ROOT)/'godot/assets/materials/rock'/(name+'.webp')))
        img.colorspace_settings.name = 'Non-Color'
        tex = K.image_array(img)
        u,v,w = np.floor(q.T*tex.shape[0]/1.8).astype(int)%tex.shape[0]
        return sum(weights[:,i,None]*tex[a,b,:3] for i,(a,b) in enumerate([(w,v),(w,u),(v,u)]))

    # Reduce the source's regular masonry courses while keeping mineral grain.
    color = .46*sample('albedo')
    q = q[:,[1,2,0]]*1.71 + .045*K.fbm3(q*9,88)[:,None]
    color += .54*sample('albedo')
    q = p[valid]
    orm = sample('orm')
    grain = K.fbm3(q*38,17,4) + .38*(K.noise3(q*151,321)-.5)
    damp = np.clip((.46-q[:,2]+.3*(grain-.5))*3,0,1)
    growth = K.fbm3(q*3.7,42)+.55*(grain-.5)+.13*direction[:,2]
    moss = np.clip((growth-.643)*10,0,1)*(1-damp*.8)
    lichen = np.clip((K.noise3(q*13,88)+.55*(grain-.5)-.79)*12,0,1)
    color = (.102 + .99*color)*(1.05 + .89*(grain-.5)-.25*damp)[:,None]
    color += lichen[:,None]*[.092,.101,.066]
    color = color*(1-moss[:,None]) + moss[:,None]*np.array([.265,.274,.126])*(.5+grain[:,None])
    orm[:,0] = (.7+.3*orm[:,0])*(.17+.83*ao[valid])
    orm[:,1] = np.clip(orm[:,1]-.43*damp+.08*moss,.29,.98)
    orm[:,2] = 0
    normal = norm[valid]*2-1
    normal[:,:2] += K.normal_from_height(np.mean(pad(sample_grid(color,valid),valid),2),2.2)[valid,:2]*2-1
    normal /= np.maximum(1e-6,np.linalg.norm(normal,axis=1,keepdims=True))
    for name, values in [('normal',normal*.5+.5),('albedo',color),('orm',orm)]:
        K.save_png(pad(sample_grid(values,valid),valid),str(OUT/('bank_'+name+'.png')))


def sample_grid(values,valid):
    result = np.zeros((SIZE,SIZE,3),'f')
    result[valid] = values
    return result



def inspect_models(models):
    """Orthographic inspection only. Keep the wire overlay out of GLBs."""
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.render.resolution_x = 960
    sc.render.resolution_y = 720
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    sc.render.film_transparent = False
    cam = bpy.data.objects.new('Inspection', bpy.data.cameras.new('Inspection'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 3.35
    view = sc.display.shading
    view.light = 'STUDIO'
    view.color_type = 'OBJECT'
    view.show_cavity = True
    view.cavity_type = 'WORLD'
    view.show_specular_highlight = False
    for ob in sc.objects:
        if ob.type == 'MESH':
            ob.hide_render = True
    wire = K.duplicate(models['lod0'],'wire')
    wire.modifiers.new('Edges','WIREFRAME').thickness = .004
    wire.color = (.02,.02,.02,1)
    for name,ob in models.items():
        ob.hide_render = False
        ob.color = (.54,.52,.48,1)
        wire.hide_render = name!='wire'
        cam.location = Vector((3.4,5,3.5) if name=='back' else (-2.1,-5,3.6))
        cam.rotation_euler = (Vector((0,0,.46))-cam.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath = str(REPORT/(name+'.png'))
        bpy.ops.render.render(write_still=True)
        wire.hide_render = True
        ob.hide_render = True

def run():
    started = time.time()
    K.reset()
    REPORT.mkdir(exist_ok=True)
    base = mass()
    low = mobile(base,1400)
    high = K.duplicate(base,'high')
    K.apply_mod(high,'SUBSURF',levels=2,render_levels=2,subdivision_type='SIMPLE')
    sculpt(high,True)
    K.apply_mod(high,'TRIANGULATE')
    high.data.shade_smooth()
    base.hide_render = True
    print('A1 source',len(high.data.polygons), 'low',len(low.data.polygons),flush=True)
    maps(low,high)
    high.hide_render = True
    shared = K.duplicate(low,'common')
    shared.data.materials.clear()
    K.set_material(shared,'rock')
    K.uv_smart(shared,1/1.8,angle=62)
    low.hide_render = True
    K.vertex_colors(shared,ao=.25+.75*K.bake_vertex_ao(shared,32,.45))
    K.export_glb([shared],'bank_a')
    models = [low,mobile(base,600),mobile(base,200)]
    for i,ob in enumerate(models):
        ob.data.materials.clear()
        K.set_material(ob,'bank_a1' if i==0 else 'rock')
        if i:
            K.uv_smart(ob,1/1.8,angle=62)
        K.vertex_colors(ob)
        K.export_glb([ob],['bank_b','lod1','lod2'][i])
    print('A1 production',time.time()-started,flush=True)
    inspect_models(dict(high=high,lod0=low,lod1=models[1],lod2=models[2],back=low,wire=low))
    print('pbr_ bank done',time.time()-started,flush=True)


if __name__ == '__main__':
    run()

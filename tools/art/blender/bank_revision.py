"""A1 revision. From repository root run blender -b --factory-startup --python-exit-code 1
-P tools/art/blender/bank_revision.py [-- --preview]. Source cache in bank_source.json.
"""
from pathlib import Path
import sys
import time

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bank
import pbrkit as K

OUT = bank.OUT
REPORT = Path.home() / 'golem-bank-a1-revision'
REPORT.mkdir(exist_ok=True)
bank.REPORT = REPORT
seed = 320304


def fissures(p):
    x, y, z = p.T
    bend = .21*(K.fbm3(p*2.6,81)-.5) + .05*(K.noise3(p*12,64)-.5)
    strength = np.clip(2.9*K.fbm3(p*1.53,33)-.72,0,1)
    a = abs(x-.36*z+.16*y+.04+bend)
    b = abs(.69*x+.43*y+z-.16-1.36*bend)
    c = abs(y-.61*z-.38*x+.04+.55*bend)
    return (np.clip(1-a/(.045+.061*strength),0,1)**1.6 * strength,
            np.clip(1-b/.056,0,1)**2 * np.clip(.75-x,0,1),
            np.clip(1-c/.041,0,1)**2 * np.clip(x+.42,0,1))


def mass(kind):
    # Trace a star-shaped envelope from a common interior. No hidden contact faces.
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=7, radius=1)
    mesh = bpy.data.meshes.new(kind)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(kind,mesh)
    bpy.context.collection.objects.link(ob)
    d = bank.coords(mesh)
    x,y,z = d.T
    planes = np.array([[1,.26,.28],[-1,.09,.34],[.16,1.24,.17],[-.24,-1.33,.12],
                       [.38,-.28,1.19],[-.58,.32,1.24],[.64,.77,.68],[-.86,-.76,.48],
                       [.82,-.82,.67],[-.86,.73,-.14],[.65,1,-.36],[0,0,-1.66],
                       [-.26,-.87,1.05],[.39,.27,1.18],[.94,-.14,-.47]])
    if kind == 'c1':
        radius = 1/(np.maximum(0,d@planes.T)**32).sum(1)**(1/32)
    elif kind == 'c2':
        # Linked spheroidal cores, each with its own tilt and degree of weathering.
        radius = np.zeros(len(x))
        for center, axes, tilt in [((-.38,.06,.02),(.76,.79,.9),.28),
                                  ((.44,.19,-.12),(.68,.68,.72),-.33),
                                  ((.07,-.37,-.24),(.85,.51,.45),.24)]:
            v = np.stack([x+tilt*z,y,z-.2*y],1)/axes
            u = np.array(center)/axes
            a = (v*v).sum(1)
            b = v@u
            radius = np.maximum(radius,(b+np.sqrt(np.maximum(0,b*b+a*(1-u@u))))/a)
    else:
        # Eroded inclined outcrop. Two asymmetric fans of joints meet at a saddle.
        left = np.vstack([planes, [1.9,-.5,-.55],[-.63,-.18,1.19],[-.93,.56,.45]])
        right = np.vstack([planes[:4],planes[6:13],[-1.8,.21,.58],[.68,.26,1.34],
                           [.11,-.53,1.65],[.31,1.08,.63],[.94,-.52,.41]])
        radius = np.maximum(*[1/(np.maximum(0,d@fan.T)**23).sum(1)**(1/23) for fan in (left,right)])
    p = d*radius[:,None]
    p[:,2] += .46
    p[:,0] -= .24*p[:,2]
    p[:,1] += .13*p[:,0]*p[:,2]
    a,b,c = fissures(p)
    relief = .22*(K.fbm3(p*2.1,seed)-.5)+.09*(K.noise3(p*6.4,77)-.5)
    if kind == 'c1':
        relief = relief*.52-.055*b
    elif kind == 'c2':
        relief -= .072*c+.068*b
    else:
        relief += .055*(abs(K.noise3(p*4,26)-.47)-.22)-.159*a-.062*b*np.clip(3*K.noise3(p*2,98)-.84,0,1)-.065*c
        p[:,2] -= .17*np.maximum(p[:,0]+.08,0)
    p += d*relief[:,None]
    p = (p-p.min(0))/np.ptp(p,axis=0)*[2.436,1.86,1.51]-[1.218,.93,.24]
    mesh.vertices.foreach_set('co',p.astype('f').ravel())
    mesh.update()
    K.apply_mod(ob,'SMOOTH',factor=.54,iterations=3)
    return ob


def simplify(src, target):
    ob = K.duplicate(src,'detail'+str(target))
    K.apply_mod(ob,'DECIMATE',ratio=target/len(ob.data.polygons))
    K.apply_mod(ob,'TRIANGULATE')
    ob.data.shade_smooth()
    return ob


def check(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    tree = BVHTree.FromBMesh(bm)
    overlaps = len(tree.overlap(tree))
    print('A1 topology',ob.name,len(bm.faces),overlaps,bm.calc_volume(signed=True),flush=True)
    if overlaps or any(not e.is_contiguous for e in bm.edges) or bm.calc_volume(signed=True)<=0:
        raise ValueError('invalid topology')
    bm.free()


def preview():
    models = {}
    for name in ['c1','c2','c3']:
        base = mass(name)
        ob = simplify(base,1400)
        check(ob)
        K.uv_smart(ob,1/2)
        K.set_material(ob,'clay')
        K.export_glb([ob],name)
        models[name] = ob
    models['lod0'] = models['c3']
    bank.inspect_models(models)

def source():
    import hashlib
    import json
    sys.path.insert(0,str(Path(K.ROOT)/'tools/assets'))
    import process
    files = json.loads(Path(__file__).with_name('bank_source.json').read_text())['files']
    maps = []
    for item in files:
        path = Path.home()/'.cache/golem-bank-lichen'/item['name']
        if hashlib.sha256(path.read_bytes()).hexdigest() != item['sha256']:
            raise ValueError('CC0 input mismatch '+str(path))
        maps.append(process.load(str(path),1024)[::-1,:,:3])
    color, arm, height = maps
    color,arm[:,:,1],_ = process.grade('rock','rock',color,arm[:,:,1],arm[:,:,2])
    return np.concatenate([color,arm[:,:,:2],height[:,:,:1]],axis=2)


def maps(low, high, tex):
    p,n,valid = bank.raster(low.data)
    started = time.time()
    size = bank.SIZE
    ex = .085
    norm = K.image_array(K.bake_image(low,[high],'NORMAL',size,1,ex))[...,:3]
    ao = K.image_array(K.bake_image(low,[high],'AO',size,24,ex,.42))[...,0]
    white = bpy.data.materials.new('projection_check')
    white.use_nodes = True
    nt = white.node_tree
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs[0],nt.nodes.get("Material Output").inputs[0])
    hit = K.image_array(K.bake_image(low,[high],'EMIT',size,1,ex,emit_mat=white))[...,0]
    print('A1 bake',time.time()-started,'dark',np.mean(ao[valid]<.01),
          'miss',np.mean(hit[valid]<.5),'inverted',np.mean(norm[valid,2]<.5),flush=True)
    K.save_png(ao,str(REPORT/'ao.png'))
    q = p[valid]
    direction = n[valid]
    weights = abs(direction)**4
    weights /= weights.sum(1,keepdims=True)+1e-8
    u,v,w = np.floor(q.T*tex.shape[0]/2).astype(int)%tex.shape[0]
    scan = sum(weights[:,i,None]*tex[a,b] for i,(a,b) in enumerate([(w,v),(w,u),(v,u)]))
    grain = K.fbm3(q*38,17,4)+.34*(K.noise3(q*140,29)-.5)
    cavities = 1-ao[valid]
    exposure = .55*direction[:,2]+.28*direction[:,1]-.17*direction[:,0]
    damp = np.clip((.42-q[:,2]+.24*(grain-.5))*3+.35*cavities,0,1)
    growth = K.fbm3(q*3.4,73)+.42*(grain-.5)+.18*exposure+.15*cavities+.09*damp
    moss = np.clip((growth-.657)*12,0,1)*np.clip(.83+direction[:,2],0,1)
    vein = np.clip(1-abs(q[:,0]+.24*q[:,1]-.74*q[:,2]+.18*K.fbm3(q*7,62)-.68)/.014,0,1)
    color = (.099+scan[:,:3]*.91)*(.99+.55*(grain-.5)-.27*damp)[:,None]
    color += vein[:,None]*[.049,.045,.038]
    color = color*(1-moss[:,None])+moss[:,None]*[.255,.272,.128]*(.47+grain[:,None])
    orm = np.stack([ao[valid]*scan[:,3],np.clip(scan[:,4]-.47*damp+.09*moss,.26,.98),
                    np.zeros(len(q))],1)
    normal = norm[valid]*2-1
    h = bank.pad(bank.sample_grid(np.repeat((scan[:,5]+.18*grain)[:,None],3,1),valid),valid)
    normal[:,:2] += K.normal_from_height(h[:,:,0],1.25)[valid,:2]*2-1
    normal /= np.maximum(1e-6,np.linalg.norm(normal,axis=1,keepdims=True))
    for key, values in [('normal',normal*.5+.5),('albedo',color),('orm',orm)]:
        image = bank.pad(bank.sample_grid(values,valid),valid)
        # Far mips can reach beyond the 10 px gutters. Use a neutral fallback
        # for the unused interior so the downsampling kernel never reads black.
        empty = ~image.any(axis=2)
        image[empty] = [.5,.5,1.] if key == 'normal' else values.mean(0)
        K.save_png(image,str(OUT/('c3_'+key+'.png')))
        small = image.reshape(512,2,512,2,3).mean((1,3))
        if key == 'normal':
            v = small*2-1
            small = .5+.5*v/np.maximum(1e-6,np.linalg.norm(v,axis=2,keepdims=True))
        K.save_png(small,str(OUT/('half_'+key+'.png')))


def lod(low, target):
    # Collapse the baked mesh including its loops. Reject folded or singular UVs.
    for count in range(target,target+62,2):
        ob = simplify(low,count)
        uv = np.array([l.uv[:] for l in ob.data.uv_layers.active.data]).reshape(-1,3,2)
        if np.all(np.linalg.det(uv[:,1:]-uv[:,:1])>1e-9):
            return ob
        bpy.data.objects.remove(ob,do_unlink=True)
    raise ValueError('UV fold after decimation')


def far_lod(mid):
    # Compare collapse paths by surface-area weighted UV stretch.
    best = None
    score = float('inf')
    for count in range(300,601,10):
        step = simplify(mid,count) if count < 600 else mid
        for target in [200,210,220]:
            ob = simplify(step,target)
            uv = np.array([l.uv[:] for l in ob.data.uv_layers.active.data]).reshape(-1,3,2)
            du = uv[:,1:]-uv[:,:1]
            if np.min(np.linalg.det(du)) > 1e-9:
                xyz = bank.coords(ob.data)[np.array([f.vertices[:] for f in ob.data.polygons])]
                edges = xyz[:,1:]-xyz[:,:1]
                area = np.linalg.norm(np.cross(edges[:,0],edges[:,1]),axis=1)
                stretch = np.linalg.svd(np.linalg.inv(du)@edges,compute_uv=False)
                value = np.average(np.log(stretch/4)**2 @ [1,1],weights=area)
                if value < score:
                    if best is not None:
                        bpy.data.objects.remove(best,do_unlink=True)
                    print('A1 stretch',count,target,value,flush=True)
                    best,score = ob,value
                    continue
            bpy.data.objects.remove(ob,do_unlink=True)
        if step != mid:
            bpy.data.objects.remove(step,do_unlink=True)
    if best is None:
        raise ValueError('No valid far UV')
    return best


def finish():
    K.reset()
    tex = source()
    base = mass('c3')
    low = simplify(base,1400)
    for angle in [64,59,54,49]:
        K.uv_pack(low,margin=.005,smart_angle=angle)
        try:
            bank.raster(low.data)
            break
        except ValueError as error:
            if str(error) != 'overlapping UV':
                raise
    high = K.duplicate(base,'source')
    K.apply_mod(high,'SUBSURF',levels=1,render_levels=1,subdivision_type='SIMPLE')
    K.apply_mod(high,'TRIANGULATE')
    mesh = high.data
    p = bank.coords(mesh)
    n = p - [0,0,.41]
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    a,b,c = fissures(p)
    relief = .038*(K.fbm3(p*13,47,4)-.5)+.009*(K.noise3(p*79,45)-.5)
    relief -= .021*a+.009*b+.012*c
    mesh.vertices.foreach_set('co',(p+relief[:,None]*n).astype('f').ravel())
    mesh.update()
    mesh.shade_smooth()
    base.hide_render = True
    check(high)
    maps(low,high,tex)
    low.data.materials.clear()
    K.set_material(low,'bank_c3')
    mid = lod(low,600)
    models = [low,mid,far_lod(mid)]
    for i,ob in enumerate(models):
        check(ob)
        K.vertex_colors(ob)
        K.export_glb([ob],'c3_lod'+str(i))
    bank.inspect_models(dict(high=high,lod0=low,lod1=models[1],lod2=models[2],wire=low))


if __name__ == '__main__':
    K.reset()
    preview()
    if '--preview' not in sys.argv:
        finish()
    print('A1 revision complete',flush=True)

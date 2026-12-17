"""A2 timber kit. Run from root: blender -b --factory-startup --python-exit-code 1 -P tools/art/blender/bridge.py
Existing CC0 old_wood (Rob Tuytel) from tools/assets/sources.json, 0.5 m.
"""
import sys
from pathlib import Path
import bpy
import bmesh
import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parent))
import pbrkit as K

OUT = Path(K.ROOT)/'godot/debug/bridge_a2'
REPORT = Path.home()/'golem-bridge-a2'
K.OUT = str(OUT)
SIZE = 1024


def object_from(name, vertices, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(vertices, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def timber(name, level, seed):
    # A longitudinal loft, X along grain. Vary corner loss independently at each end.
    rng = np.random.default_rng(seed)
    deck = name.startswith('deck')
    rings = [-.5,0,.5] if level == 0 and deck else [-.5,.5]
    if level == 0 or (deck and level == 1):
        profile = [(-.45,-.5),(.45,-.5),(.5,-.37),(.5,.36),(.45,.5),(-.45,.5),(-.5,.38),(-.5,-.36)]
        if level == 1:
            profile = [(-.5,-.5),(.5,-.5),(.5,.35),(.44,.5),(-.44,.5),(-.5,.35)]
    else:
        profile = [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]
    vertices, faces = [], []
    n = len(profile)
    for j,x in enumerate(rings):
        for i,(y,z) in enumerate(profile):
            end = x
            if deck and level < 2 and x:
                end *= 1-rng.uniform(.0005,.009)
                if i == seed%n:
                    end *= .977
            bend = .015 if j == 1 and len(rings)==3 else 0
            vertices.append((end,y+rng.uniform(-.014,.014),z-bend+rng.uniform(-.018,.018)))
            if j:
                a = (j-1)*n+i
                b = (j-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(vertices)-n,len(vertices)))])
    ob = object_from(name,vertices,faces)
    K.apply_mod(ob,'TRIANGULATE')
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    if bm.calc_volume(signed=True)<=0 or any(not e.is_contiguous for e in bm.edges):
        raise ValueError(name)
    bm.free()
    # Unroll each face in its own metric frame. The assembler repeats the projection
    # after scaling to the exact span, including end grain and chamfer faces.
    me = ob.data
    uv = me.uv_layers.new()
    for f in me.polygons:
        for k in f.loop_indices:
            x,y,z = me.vertices[me.loops[k].vertex_index].co
            uv.data[k].uv = (y,z) if abs(f.normal.x)>.9 else (x,y*f.normal.z-z*f.normal.y)
    K.set_material(ob,'aged_oak')
    return ob


def board_surface():
    # Build a 2 m square repeat with four 0.5 m scans in each direction.
    row,col = np.mgrid[:SIZE,:SIZE]/SIZE
    p = np.stack([col,row,row*0],2).reshape(-1,3)
    wave = K.fbm3(p*6,337).reshape(SIZE,SIZE)-.5
    u = col*4
    v = row*4+.047*wave
    rings = np.zeros_like(v)
    for x,y in [(.13,.17),(.53,.66),(.86,.35),(.39,.82)]:
        r = np.hypot((col-x)*.49,row-y)
        v += .061*np.exp(-r*r/.0012)
        rings += np.exp(-r*r/.00023)*(.55+.45*np.cos(470*r))
    def scan(key):
        im = bpy.data.images.load(str(Path(K.ROOT)/'godot/assets/materials/old_wood'/(key+'.webp')))
        im.colorspace_settings.name = 'Non-Color'
        data = K.image_array(im)
        def read(a,b):
            return data[(a*SIZE).astype(int)%SIZE,(b*SIZE).astype(int)%SIZE,:3]
        mix = np.clip(.52+2.1*wave,.08,.92)[:,:,None]
        return read(u,v)*mix + read(u+.33+wave*.48,v+.38)*(1-mix)
    color = scan('albedo')
    orm = scan('orm')
    shade = color.mean(2)
    relief = .018*(shade-.18) + .003*(orm[:,:,0]-.88)-.002*rings
    relief += .00085*wave
    # Cycles selected-to-active bake from a sculpted grain patch onto a flat repeat.
    n = 512
    low = object_from('receiver',[(0,0,0),(2,0,0),(2,2,0),(0,2,0)],[(0,1,2,3)])
    uv = low.data.uv_layers.new()
    for i in range(4):
        uv.data[i].uv = low.data.vertices[i].co.xy*.5
    grid = np.arange((n+1)**2).reshape(n+1,n+1)
    yy,xx = np.mgrid[:n+1,:n+1]
    pts = np.stack([2*xx/n,2*yy/n,relief[yy*2%SIZE,xx*2%SIZE]],2)
    faces = np.stack([grid[:-1,:-1],grid[:-1,1:],grid[1:,1:],grid[1:,:-1]],2)
    high = object_from('hewn',pts.reshape(-1,3).tolist(),faces.reshape(-1,4).tolist())
    high.data.shade_smooth()
    norm = K.image_array(K.bake_image(low,[high],'NORMAL',SIZE,1,.02))[:,:,:3]
    ao = K.image_array(K.bake_image(low,[high],'AO',SIZE,12,.02,.04))[:,:,0]
    print('A2 bake source',n*n*2,'AO',ao.min(),ao.mean(), 'normal Z',norm[:,:,2].min(),flush=True)
    if np.any(ao<.01) or norm[:,:,2].min()<.5:
        raise ValueError('Projection failed')
    color = (.041+1.26*color)*[1.065,.99,.925]
    color *= (1+.34*wave-.64*rings)[:,:,None]
    orm[:,:,0] *= ao
    orm[:,:,1] = np.clip(orm[:,:,1]+.055+.08*wave,.46,.95)
    orm[:,:,2] = 0
    detail = K.normal_from_height(shade,1.55)
    normal = norm*2-1
    normal[:,:,:2] += detail[:,:,:2]*2-1
    normal /= np.linalg.norm(normal,axis=2,keepdims=True)
    K.save_png(ao,str(REPORT/'ao.png'))
    for key,values in [('albedo',color),('normal',.5+.5*normal),('orm',orm)]:
        K.save_png(values,str(OUT/('oak_'+key+'.png')))
        small = values.reshape(512,2,512,2,3).mean((1,3))
        if key == 'normal':
            vec = small*2-1
            small = .5+.5*vec/np.linalg.norm(vec,axis=2,keepdims=True)
        K.save_png(small,str(OUT/('half_'+key+'.png')))
        for prefix,limit in [('oak',1024),('half',512)]:
            stem = prefix+'_'+key+'.png'
            settings = OUT/(stem+'.import')
            if not settings.exists():
                settings.write_text(f'''[remap]
importer="texture"
type="CompressedTexture2D"
[deps]
source_file="res://debug/bridge_a2/{stem}"
[params]
compress/mode=2
compress/normal_map={1 if key == 'normal' else 2}
mipmaps/generate=true
process/size_limit={limit}
detect_3d/compress_to=0
''',encoding='utf8')


def run():
    if OUT.is_symlink() or not OUT.is_dir() or any(p.is_symlink() for p in OUT.iterdir()):
        raise ValueError('Unsafe pilot directory')
    REPORT.mkdir(exist_ok=True)
    K.reset()
    board_surface()
    for level in range(3):
        K.reset()
        names = ['deck0','deck1','deck2','deck3','rail','post','beam','brace','key']
        parts = [timber(name,level,320500+i) for i,name in enumerate(names)]
        K.export_glb(parts,'kit'+str(level))
    print('A2 done')


if __name__ == '__main__':
    run()

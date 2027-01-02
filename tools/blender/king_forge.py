"""bpy 5.3. Arguments: grey directory then a fresh hollow_king bake directory."""
from pathlib import Path
import sys
from math import sin,cos,tau
import bpy as b
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from weapon_bake import apply, line, bake

src,out=map(Path,sys.argv[-2:])
out=out.resolve()
out.mkdir(parents=True,exist_ok=True)
b.ops.wm.open_mainfile(filepath=str((src/'hollow_king.blend').resolve()))
sc=b.context.scene
sc.unit_settings.scale_length=1

def inset(name,p,r):
    b.ops.mesh.primitive_uv_sphere_add(segments=22,ring_count=14,location=p)
    o=b.context.object
    o.name=name
    o.scale=r
    b.ops.object.transform_apply(location=False,rotation=True,scale=True)
    for face in o.data.polygons: face.use_smooth=True

# Project the gold wire onto both sides so it follows the blade's camber.
for blade in [o for o in sc.objects if o.name.startswith('Crescent')]:
    side=1 if blade.data.vertices[0].co.z>0 else -1
    tree=BVHTree.FromObject(blade,b.context.evaluated_depsgraph_get())
    for front in [-1,1]:
        def wire(points,r):
            path=[]
            for x,z,w in points:
                pos=tree.ray_cast((x,front*12,z*side),(0,-front,0))[0]
                if pos is not None: path.append((x,pos.y,z*side,w))
            if len(path)>1: line('Inlaid hawthorn',path,r)
        wire([(62,32,.1),(80,35,1),(97,39,1),(111,38.5,1),(126,34,1),
              (138,27,.7),(148,17,.04)],.32)
        wire([(70,32,.1),(79,26,1),(88,30,1),(97,34,1),(105,31,.8),
              (113,28,1),(122,27,1),(131,24,.7),(137,18,.1)],.42)
        for x,z,k in [(82,29,1),(102,33,-1),(119,29,1),(133,25,-1)]:
            wire([(x-4,z,.2),(x,z,1),(x+3,z+3*k,1),(x+1.4,z+5*k,.9),
                  (x-.8,z+3*k,.7),(x+.6,z+2.4*k,.1)],.37)
        for x,z in [(88,31),(111,29),(126,26)]:
            for d in [-1,1]:
                wire([(x,z,.25),(x+1.6*d,z+1.8,1.48),(x+2*d,z+4,.04)],.47)
    for v in blade.data.vertices:
        x,y,z=v.co
        if abs(y)<.55:
            v.co.z+=side*(.12*sin(3*x)-sum(max(0,1-abs(x-a)/1.4)*.65 for a in [86+side,113,124-side,138]))
for s in [-1,1]:
    inset('Eye well',(109,-6.4,5.55*s),(3.22,2.8,3.48))
    line('Orbital rim',[(111,-12,.6*s,.4),(113,-12,4*s),(114,-10,7.4*s),(112,-8,10*s,.1)],.85)
    line('Jaw ridge',[(104,-7,10*s,.3),(97,-4,9*s),(90,-5,7*s),(86,-7,3*s,.1)],.62)
    line('Crown wire',[(115,-9,6*s,.1),(119,-8,4*s),(123,-6,5*s),(127,-3,3*s,.1)],.49)
    for j in range(3):
        line('Fray',[(63,s*4,0),(61,s*5,-3),(55+j*2,s*6,-6),(46+j*3,s*5,-9+j,.06)],.58)
inset('Throat',(94,-4,0),(6,3.1,5.35))
for a,r in [(-32,3.5),(12,3.4),(55,4.1),(63,4.9)]:
    for i in range(3):
        line('Lashing',[(a+i*.68+.3*sin(2*t),.94*r*cos(t),r*sin(t)) for t in [j*tau/18 for j in range(19)]],.39)
for i in range(10):
    a=tau*(i+.5)/10
    line('Wire',[(x,.92*r*cos(a),r*sin(a)) for x,r in [(16,3.36),(33,3.58),(57,3.8)]],.2)

def kind(n):
    if n.startswith(('Captive','Upper tooth','Lower tooth','Jaw','Orbital')): return 1
    if n.startswith(('Eye well','Throat')): return 2
    if n.startswith(('Blackwood','Lashing','Cross binding')): return 3
    if n.startswith(('Inlaid','Peened','Crown','Ferrule','Temple pin','Wire','Diadem')): return 4
    if n.startswith(('Yoke','Flute','Finial','Counterweight','Spur')): return 5
    if n.startswith('Fray'): return 6
    return 0

mats=[b.data.materials.new(n) for n in ('Iron','Skull','Soul','Hide','Gold','Trim','Straps')]
objs=[o for o in sc.objects if o.type=='MESH']
for o in objs:
    o.data.materials.clear()
    o.data.materials.append(mats[kind(o.name)])
    n=len(o.data.polygons)
    if o.name.startswith('Captive'):
        apply(o,'DECIMATE',ratio=min(1,9800/n))
    elif not o.name.startswith('Crescent') and n>120:
        apply(o,'DECIMATE',ratio=.16 if n>500 else .28)
bake(objs,mats,out,'King','blade',lambda x,y,z: V((-z,y,x))*.01)

"""Build the approved greatswords. Arguments: clay directory, item key, fresh bake directory."""
import sys
from pathlib import Path
from math import sin, cos, tau
import bpy as b
from mathutils import Vector as V
from weapon_bake import active, apply, line, bake

src,key,out=sys.argv[-3:]
assert key in ('ember_sentence','sunshard')
sun=key=='sunshard'
out=Path(out).resolve()
out.mkdir(parents=True,exist_ok=True)
b.ops.wm.open_mainfile(filepath=str((Path(src)/(key+'.blend')).resolve()))
sc=b.context.scene
sc.unit_settings.scale_length=1

def cabochon(center,size):
    b.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,location=center)
    o=b.context.object
    o.name='Coal'
    o.scale=size
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for p in o.data.polygons: p.use_smooth=True

if sun:
    cabochon((32,0,10),(4.1,7.8,2.29))
    for s in [-1,1]:
        for j in range(3):
            line('Chasing',[(17+j*3,8*s,14-j*2,.2),(21+j*3,9*s,12-j*2),(23+j*3,9*s,9-j*2,.14)],.49)
        line('Chasing',[(29,8*s,13,.15),(35,7*s,12),(42,6*s,10,.12)],.57)
        for d in [-1,1]:
            line('Chasing',[(20,3*s,20*d,.22),(26,4*s,28*d),(37,4*s,32*d),
                            (48,3*s,30*d),(55,2*s,25*d,.1)],.39)
else:
    for s in [-1,1]:
        # Riveted locking plates and tapered scrolls around the throat.
        for d in [-1,1]:
            line('Chasing',[(14,3*s,24*d,.1),(20,5*s,17*d),(30,5.5*s,15*d),
                    (37,5.8*s,12*d),(46,5.4*s,14*d,.05)],.55)
            line('Chasing',[(20,5*s,18*d,.25),(25,5.5*s,19*d),(29,5.7*s,17*d),
                    (27,5.8*s,15*d),(25,5.5*s,16*d,.1)],.5)
            for x,z in [(36,12),(62,12),(106,15),(139,19),(152,22)]:
                line('Rivet rim',[(x+1.7*cos(t*.31416),5.8*s,d*z+1.7*sin(t*.31416)) for t in range(21)],.31)
        line('Chasing',[(17,5*s,0,.15),(26,7.6*s,4),(34,6*s,0),(26,7.6*s,-4),(17,5*s,0,.15)],.65)
    cabochon((26,0,0),(3.3,8.05,2.6))
    # Torn ends of the grip stitching. Only these move under acceleration.
    for i in range(2):
        line('Loose',[(-32,2,0),(-35,3,-3),(-39-i,3,-6),
                     (-45,2+i,-9-i*2),(-50-i*5,1,-8-i*3,.12)],.65)
    for i in range(12):
        x=-29+i*3.12
        r=2.64+.00145*(x+13)**2
        line('Seam',[(x+.22*sin(t),r*.93*cos(t),r*sin(t)) for t in [j*tau/18 for j in range(19)]],.21)

def group(n):
    if n.startswith(('Coal','Buried cinder','Solar seed','Sun heart')): return 2
    if n.startswith(('Twisted leather','Eight flutes','Seam')): return 3
    if n.startswith('Loose'): return 6
    if n.startswith(('Peened','Chasing','Ferrule','Rivet rim','Heart clamp','Grip rail','Seed husk','Sun ray','Corona','Twisted welt')): return 4
    if n.startswith(('Stepped','Wedge','Spine lip','Outer talon','Crescent','Crown horn','Jaw tusk','Cheek','Gorget','Crest','Gill','Orbital')): return 5
    if n.startswith(('Wyrm','Tooth','Fang')): return 1
    return 0

mats=[b.data.materials.new(s) for s in ['Blade','Wyrm','Core','Hide','Gold','Trim','Loose']]
objs=[o for o in sc.objects if o.type=='MESH']
for o in objs:
    o.data.materials.clear()
    o.data.materials.append(mats[group(o.name)])
    n=len(o.data.polygons)
    if o.name.startswith('Wyrm'):
        apply(o,'DECIMATE',ratio=min(1,7800/n))
    elif n>190 and not o.name.startswith(('Scalloped','Inward','Sun heart','Forked','Blade satellite')):
        apply(o,'DECIMATE',ratio=.23 if n>450 else .36)
    if o.name.startswith(('Scalloped','Sun heart','Forked','Blade satellite','Inward')):
        for v in o.data.vertices:
            x,y,z=v.co
            v.co.y+=.08*sin(x*.42+z*.37)
            v.co.z+=.095*sin(x*.68+y*.48)
roll=-1 if sun else 1
bake(objs,mats,out,key,key,lambda x,y,z: V((-z*roll,y*roll,x))*.01)

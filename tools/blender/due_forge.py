"""Detail the approved Gravekeeper clay without changing the grip or cutting face."""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy as b
from mathutils import Vector as V
from weapon_bake import apply, line, bake

src, out = map(Path, sys.argv[-2:])
out = out.resolve()
out.mkdir(parents=True, exist_ok=True)
b.ops.wm.open_mainfile(filepath=str((src/'gravekeepers_due.blend').resolve()))
sc = b.context.scene
sc.unit_settings.scale_length = 1

# Stagger chips along the outside grind. Keep each bevel continuous through its depth.
for v in sc.objects['Cleaver'].data.vertices:
    x,y,z = v.co
    depth = max(0, 1-abs(y)/1.75)
    nick = max(0, sin(.77*x+.39*z)-.74)*depth
    v.co.z += (.14*sin(x*2.1)+nick*3.4)*depth if z < -25 else 0
    v.co.x -= nick*3.7 if x > 130 else 0

for side in [-1,1]:
    for j in range(4):
        x = 94+5.9*j
        z = 22+2.4*sin(.87*j)
        line('Tendon',[(85,side*7,21),(x,side*8.8,z),
                       (x+4-.48*j,side*11.8,z-8),(x+4.8-.43*j,side*9.2,z-15+(j-1)**2,.23)],.41)
        line('Tendon',[(95+j*5.35,side*4,-39),(91+j*5.35,side*7.6,-33),
                       (88+j*5.35,side*7.8,-26,.22)],.37)
    for j in range(3):
        line('Loose',[(65,side*5,0),(61,side*6,-6),(55+j*3,side*(6+j),-12),
                      (47+j*4,side*8,-24+j*2,.12)],.78-.11*j)
    line('Tendon',[(57,side*4,0),(67,side*6,6),(75,side*7,12),(89,side*8,21)],.69)
for x,r in [(-31,3.36),(8,3.25),(16,4.6),(62,6.1),(67,6.3)]:
    for j in range(3):
        line('Tie',[(x+j*.81+.39*sin(2*t),.94*r*cos(t),r*sin(t))
                    for t in [i*tau/16 for i in range(17)]],.54)

def group(n):
    if n.startswith(('Vertebra','Rib','Spine','Phalanx','Carpal')): return 1
    if n.startswith(('Yew','Binding','Tie','Tendon')): return 3
    if n.startswith(('Peened','Ferrule')): return 4
    if n.startswith(('Tang','Seal')): return 5
    if n.startswith('Loose'): return 6
    return 0

mats=[b.data.materials.new(n) for n in ('Iron','Bone','Soul','Hide','Brass','Trim','Loose')]
objs=[o for o in sc.objects if o.type=='MESH']
for o in objs:
    o.data.materials.clear()
    o.data.materials.append(mats[group(o.name)])
    if o.name.startswith('Cleaver'): continue
    count=len(o.data.polygons)
    if count>120:
        apply(o,'DECIMATE',ratio=min(.45,112/count))
bake(objs,mats,out,'Due','blade',lambda x,y,z: V((-z,y,x))*.01)

"""Run after marrow_clay.py. Args: clay directory, output directory.
Requires bpy 5.3, numpy. Source lengths are in centimetres.
"""
import bpy as b
from weapon_bake import active, apply, line, bake
import numpy as np
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector as V
import sys
src,out=map(Path,sys.argv[-2:])
out=out.resolve()
out.mkdir(parents=True,exist_ok=True)
b.ops.wm.open_mainfile(filepath=str((src/'Marrow-Grey.blend').resolve()))
sc=b.context.scene
sc.unit_settings.scale_length=1
# Irregular raised brow, orbital septum, maxillary sutures and hooked canines
for f in (-1,1):
    line('Bone',[(151,3*f,12,.25),(162,5*f,15,.75),(170,8*f,17.7),(177,9*f,18+.42*f,.86),(183,7*f,19,.15)],1.25)
    line('Bone',[(168,6*f,8,.2),(173,9*f,7.7),(177,9.7*f,9),(180,9*f,15,.12)],.81)
    line('Bone',[(146,2*f,7,.25),(153,3.7*f,9.3),(160,5*f,9.1),(167,6*f,10,.12)],.8)
    line('Fang',[(160,4*f,9),(159,4*f,6,.83),(159,4*f,3,.47),(160.4,3.9*f,.5+f*.45,.03)],1.7)
    line('Fang',[(154,3*f,9),(153.4,3*f,6,.65),(154,3*f,3.4,.025)],1.14)
    line('Bronze',[(146,4*f,-10),(153,6*f,-12.4),(164,8*f,-13.8,.72),(175,9*f,-13.8,.09)],.77)
    # Nested blade fillets follow the camber, leaving the bevel clear.
    line('Bronze',[(193,6.65*f,6,.5),(209,6.5*f,9),(226,5.83*f,9.5),(249,4.98*f,8.3),(269,4*f,2,.58),(283,2.4*f,-9,.05)],.48)
    line('Bronze',[(194,6.6*f,4,.1),(205,6.9*f,3),(217,6.47*f,3),(231,5.86*f,-3),(241,5.73*f,1),(257,4.97*f,2),(273,3.69*f,-4,.06)],.46)
    for x,z,r in [(199,7,6.9),(216,8,6.55),(231,2,6),(249,6,5.45)]:
        line('Bronze',[(x+1.9*cos(j*.3927),f*r,z+1.9*sin(j*.3927)) for j in range(17)],.32)
    for i in range(3):
        line('Loose',[(137,3*f,-11),(139,5*f,-14),(136+i,5.8*f,-19),(131+3*i,6*f,-24),(128+4*i,5*f,-31+i*2,.08)],.56)
for x,z,r in [(137,-13.2,4),(141,-12.8,4.1),(13,-10.9,3.6),(74,-10.2,3.5)]:
    for j in range(4):
        line('Sinew',[(x+j*.81+.36*sin(t*2+j),r*cos(t),z+r*sin(t)) for t in np.linspace(0,6.29,20)],.44)
b.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,location=(171,0,12))
eye=b.context.object
eye.name='Ember'
eye.scale=(3.65,4.5,3.1)
active(eye)
b.ops.object.transform_apply(location=False,rotation=False,scale=True)

def kind(n):
    if n.startswith(('Hollow','Dorsal','Fang','Bone','Mandible','Cheek','Cage')): return 1
    if n.startswith(('Ember','Counterweight')) and 'neck' not in n: return 2
    if n.startswith(('Overlapping','Wrapped','Sinew','Bent')): return 3
    if n.startswith(('Ferrule','Rivet','Pin','Socket','Butt','Bronze','Tang','Mantle')): return 4
    if n.startswith('Raised'): return 5
    if n.startswith('Loose'): return 6
    return 0

mats=[b.data.materials.new(s) for s in ['Steel','Bone','Ember','Hide','Brass','Inlay','Loose']]
objs=[o for o in sc.objects if o.type=='MESH']
for o in objs:
    i=kind(o.name)
    o.data.materials.clear()
    o.data.materials.append(mats[i])
    if o.name.startswith(('Hollow','Dorsal')):
        apply(o,'DECIMATE',ratio=min(1,6200/len(o.data.polygons)))
    elif len(o.data.polygons)>300 and not o.name.startswith(('Forged','Raised')):
        apply(o,'DECIMATE',ratio=.31)
    if o.name.startswith(('Raised','Forged')):
        apply(o,'BEVEL',width=.19,segments=2,angle_limit=.47)
bake(objs,mats,out,'Reaper','marrow',lambda x,y,z: V((-(z+10),y,x-67))*.00835)

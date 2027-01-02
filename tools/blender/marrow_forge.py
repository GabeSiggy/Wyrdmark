"""Run after marrow_clay.py. Args: clay directory, output directory.
Requires bpy 5.3, numpy. Source lengths are in centimetres.
"""
import bpy as b
import bmesh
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
def active(o):
    b.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    b.context.view_layer.objects.active=o

def apply(o,kind,**kw):
    active(o)
    mod=o.modifiers.new(kind,kind)
    for k,v in kw.items(): setattr(mod,k,v)
    b.ops.object.modifier_apply(modifier=mod.name)

def line(name,pts,r):
    cu=b.data.curves.new(name,'CURVE')
    cu.dimensions='3D'
    cu.bevel_depth=r
    cu.bevel_resolution=1
    cu.resolution_u=4
    cu.use_fill_caps=True
    sp=cu.splines.new('BEZIER')
    sp.bezier_points.add(len(pts)-1)
    for bp,p in zip(sp.bezier_points,pts):
        bp.co=p[:3]
        bp.radius=p[3] if len(p)>3 else 1
        bp.handle_left_type=bp.handle_right_type='AUTO'
    obj=b.data.objects.new(name,cu)
    sc.collection.objects.link(obj)
    active(obj)
    b.ops.object.convert(target='MESH')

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
active(objs[0])
for o in objs: o.select_set(True)
b.ops.object.join()
lo=b.context.object
lo.name='Reaper'
b.ops.object.transform_apply(location=True,rotation=True,scale=True)
bm=bmesh.new()
bm.from_mesh(lo.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.001)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
bmesh.ops.triangulate(bm,faces=bm.faces[:])
bm.to_mesh(lo.data)
bm.free()
for p in lo.data.polygons: p.use_smooth=True
print('Triangles',len(lo.data.polygons),flush=True)
lo.data.uv_layers.clear() if hasattr(lo.data.uv_layers,'clear') else None
while lo.data.uv_layers: lo.data.uv_layers.remove(lo.data.uv_layers[0])
b.ops.object.mode_set(mode='EDIT')
b.ops.mesh.select_all(action='SELECT')
b.ops.uv.smart_project(angle_limit=1.17,island_margin=.0022,margin_method='ADD',area_weight=.36)
b.ops.object.mode_set(mode='OBJECT')
mesh=lo.data
# Atlas coverage, local coordinates and material for the procedural finish.
uv=np.empty(len(mesh.loops)*2,np.float32)
mesh.uv_layers.active.data.foreach_get('uv',uv)
xyz=np.empty(len(mesh.vertices)*3,np.float32)
mesh.vertices.foreach_get('co',xyz)
idx=np.empty(len(mesh.loops),np.int32)
mesh.loops.foreach_get('vertex_index',idx)
ids=np.array([mats.index(mesh.materials[p.material_index]) for p in mesh.polygons],np.uint8)
np.savez(out/'atlas.npz',uv=uv.reshape(-1,3,2),pos=xyz.reshape(-1,3)[idx].reshape(-1,3,3),ids=ids)
print('Atlas ready',flush=True)
# High density relief on the same fitted parts. Bake before conversion to grip space.
hi=lo.copy()
hi.data=lo.data.copy()
hi.name='Relief'
sc.collection.objects.link(hi)
apply(hi,'SUBSURF',levels=2,render_levels=2,subdivision_type='SIMPLE')
from mathutils.noise import noise,noise_vector
groups=[0]*len(hi.data.vertices)
for p in hi.data.polygons:
    k=mats.index(hi.data.materials[p.material_index])
    for j in p.vertices: groups[j]=k
hi.data.update()
normals=[v.normal.copy() for v in hi.data.vertices]
for v,k,n in zip(hi.data.vertices,groups,normals):
    if k==2: continue
    q=v.co
    value=noise(q*.63)*.11 + noise(q*2.9)*.044
    if k==1:
        value+=noise(q*.28)*.25-.28*max(0,1-abs(noise(q*.19))/.073)
    elif k in (0,5):
        value-=.16*max(0,noise(q*.39))**2
        if 225<q.x<289 and q.z<0:
            value-=.23*max(0,1-abs(sin(q.x*.31+q.z*.081))/.12)
    v.co+=n*value
hi.data.update()
print('Sculpt',len(hi.data.polygons),flush=True)
b.ops.wm.save_as_mainfile(filepath=str(out/'Relief.blend'))
active(lo)
lo.data.materials.clear()
mat=b.data.materials.new('Bake')
mat.use_nodes=True
lo.data.materials.append(mat)
target=mat.node_tree.nodes.new('ShaderNodeTexImage')
mat.node_tree.nodes.active=target
sc.render.engine='CYCLES'
sc.cycles.samples=4
sc.render.bake.margin=9
sc.render.bake.use_clear=True
sc.render.bake.margin_type='EXTEND'
for mode in ['NORMAL','AO']:
    active(lo)
    hi.hide_render=mode=='AO'
    hi.select_set(mode=='NORMAL')
    target.image=b.data.images.new(mode,4096,4096,alpha=False)
    target.image.colorspace_settings.name='Non-Color'
    b.ops.object.bake(type=mode,use_selected_to_active=mode=='NORMAL',cage_extrusion=.38,max_ray_distance=.86)
    target.image.filepath_raw=str(out/(mode+'.png'))
    target.image.file_format='PNG'
    target.image.save()
    print(mode,'baked',flush=True)
active(lo)
lo.data.materials.clear()
for v in lo.data.vertices:
    x,y,z=v.co
    v.co=V((-(z+10),y,x-67))*.00835
lo.data.update()
b.ops.export_scene.gltf(filepath=str(out/'marrow.glb'),use_selection=True,export_materials='NONE',export_tangents=True,export_yup=True)

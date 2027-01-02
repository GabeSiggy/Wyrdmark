"""Common centimetre-space weapon modelling, UVs and selected-to-active baking."""
import bpy as b
import bmesh
import numpy as np
from math import sin
from mathutils import Vector as V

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
    b.context.scene.collection.objects.link(obj)
    active(obj)
    b.ops.object.convert(target='MESH')

def bake(objs,mats,out,label,filename,convert):
    sc=b.context.scene
    active(objs[0])
    for o in objs: o.select_set(True)
    b.ops.object.join()
    lo=b.context.object
    lo.name=label
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bm=bmesh.new()
    bm.from_mesh(lo.data)
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.001)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bm.to_mesh(lo.data)
    bm.free()
    if label=="Reaper":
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
            if label!="Reaper":
                value-=.14*max(0,noise(q*.42)-.25)
            elif 225<q.x<289 and q.z<0:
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
        v.co=convert(x,y,z)
    lo.data.update()
    b.ops.export_scene.gltf(filepath=str(out/(filename+'.glb')),use_selection=True,export_materials='NONE',export_tangents=True,export_yup=True)

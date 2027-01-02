"""Neutral centimetre-scale shapes for Blender weapon studies."""
import bpy as b
from mathutils import Vector as V
from math import sin,cos,tau

def initialize():
    global grey,sc
    sc=b.context.scene
    grey=b.data.materials.new('Clay')
    grey.diffuse_color=(.132,.132,.132,1)
    grey.roughness=.74

def finish(o,name):
    o.name=name
    o.data.materials.clear()
    o.data.materials.append(grey)
    for p in o.data.polygons: p.use_smooth=True
    return o

def geo(name,verts,faces):
    mesh=b.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    o=b.data.objects.new(name,mesh)
    sc.collection.objects.link(o)
    return finish(o,name)

def egg(name,p,r,angle=0):
    b.ops.mesh.primitive_uv_sphere_add(segments=40,ring_count=24,location=p)
    o=b.context.object
    o.scale=r
    o.rotation_euler.y=angle
    b.ops.object.transform_apply(location=False,rotation=True,scale=True)
    return finish(o,name)

def select(objs):
    b.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    b.context.view_layer.objects.active=objs[0]

def fuse(name,objs,res=.26):
    select(objs)
    b.ops.object.join()
    o=b.context.object
    o.data.remesh_voxel_size=res
    b.ops.object.voxel_remesh()
    mod=o.modifiers.new('Blend','SMOOTH')
    mod.factor=.67
    mod.iterations=6
    b.ops.object.modifier_apply(modifier=mod.name)
    return finish(o,name)

def cut(o,cutter):
    select([o])
    mod=o.modifiers.new('Hollow','BOOLEAN')
    mod.operation='DIFFERENCE'
    mod.object=cutter
    b.ops.object.modifier_apply(modifier=mod.name)
    b.data.objects.remove(cutter,do_unlink=True)

def smooth(rows,n=6):
    pts=[V(r) for r in rows]
    result=[]
    for i in range(len(pts)-1):
        a,p,q,d=pts[max(0,i-1)],pts[i],pts[i+1],pts[min(i+2,len(pts)-1)]
        for j in range(n):
            t=j/n
            result.append(p+((q-a)*t+(2*a-5*p+4*q-d)*t*t+(3*(p-q)+d-a)*t**3)*.5)
    return result+[pts[-1]]

def skin(name,rings):
    n=len(rings[0])
    v=[p for ring in rings for p in ring]
    faces=[]
    for i in range(0,len(v)-n,n):
        for j in range(n):
            a=i+j
            k=i+(j+1)%n
            faces.append((a,k,k+n,a+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))])
    return geo(name,v,faces)

def horn(rows,name='Bone',aspect=1,sides=18):
    pts=smooth(rows)
    rings=[]
    axis=V((0,1,0))
    for j,p in enumerate(pts):
        d=(pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)]).xyz.normalized()
        if abs(axis.dot(d))>.999: axis=V((0,0,1))
        z=d.cross(axis).normalized()
        axis=z.cross(d)
        rings.append([p.xyz+max(.045,p.w)*(axis*cos(tau*k/sides)*aspect+z*sin(tau*k/sides)) for k in range(sides)])
    return skin(name,rings)

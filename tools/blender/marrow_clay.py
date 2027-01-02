"""Marrow Reaper silhouette study. Run with bpy 5.3 in a fresh background session.
Pass an output directory as the final argument. Working units are cm.
"""
import bpy as b
import math as m
import os, sys
from mathutils import Vector as V
from math import sin, cos, pi, tau

out = os.path.abspath(sys.argv[-1])
os.makedirs(out, exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
sc = b.context.scene
sc.unit_settings.scale_length = .01
grey = b.data.materials.new('Clay')
grey.diffuse_color = (.132,.132,.132,1)
grey.roughness = .74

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

# Skull has a long, down-curving premaxilla and open temporal arches.
parts=[egg('Braincase',(181,0,11),(14,9.4,10.4),-.1),
       egg('Crown',(172,0,13),(13,7,7),-.15),
       horn([(178,0,14,7.6),(165,0,13,6.3),(154,0,11,4.7),(146,0,7,3),(141,0,1,1.7),(140,0,-4,.12)],aspect=.88)]
for f in (-1,1):
    parts += [
        horn([(190,5*f,11,4),(179,7*f,17,3.9),(171,7*f,17.9,2.7),(165,5*f,15.2,2),(152,3*f,12,1.3),(145,1*f,6,.2)]),
        horn([(190,4*f,10,4),(184,9*f,6,3),(178,10*f,3.7,1.85),(170,7*f,6.8,2),(159,4*f,7,2.1),(150,2*f,7,1)]),
        horn([(179,8*f,14,2.7),(177,10*f,8,2.2),(179,10*f,4,1.6)]),
        horn([(170,5*f,13,2),(164,6*f,7,2.4),(166,6*f,3,1.25),(170,5*f,1,.16)]),
        horn([(183,6*f,15,3.2),(188,7*f,19,2.2),(190,8*f,24,.1)])]
skull=fuse('Skull',parts,.28)
cut(skull,egg('Orbit',(171.45,0,12.1),(5.9,19,4.45),-.31))
cut(skull,egg('Temple',(183,0,11.7),(4.1,17,4.1),.32))
cut(skull,egg('Nares',(155,0,12),(4.55,12,1.83),-.39))
cut(skull,egg('Palate',(157,0,1),(12,3.3,6)))
fuse('Hollow raptor skull',[skull,egg('Bridge',(162,0,13),(1,2,2))],.25)
for f in (-1,1):
    for j,(x,h) in enumerate([(149,5),(152.6,3),(156,6.4),(160,3.6),(163,2.6)]):
        z=8.6 if j else 7.8
        horn([(x,f*(1.5+j*.48),z,1.38),(x-.36,f*(2.4+j*.56),z-h*.55,.81),(x+.7,f*(2.4+j*.55),z-h+.32*f,.09)],'Fang')
    horn([(148,0,-9,2.9),(159,6*f,-12,2.4),(174,8*f,-13.7,1.7),(186,6*f,-10,2.2),(192,4*f,-3,3),(188,6*f,6,2.7)],'Mandible')
    horn([(150,2*f,-10,1.85),(156,4*f,-6,1.45),(164,6*f,-3,.84),(166,5*f,1,.08)],'Cage prong')
    horn([(158,4*f,-11,1.9),(166,8*f,-9,1.4),(171,10*f,-3,.95),(180,9*f,3,.38)],'Cage prong')
    horn([(183,8*f,4,1.6),(189,9*f,-1,1.65),(186,9*f,-8,1.3),(179,9*f,-13,.61)],'Cheek brace')
egg('Ember volume',(177,0,-4.8),(8.3,8.3,8.3))

# Spine with graduated backward hooks, roots fork to grip the steel.
bones=[horn([(188,0,16,3.8),(199,0,16.4,3.9),(219,0,16.8,3.2),(241,0,16,2.6),(259,0,10,.2)])]
for i,(x,y,z,h,r) in enumerate([(197,-.4,16,17,4.9),(214,1.3,17,22,5.8),(234,-1,16,15.5,4.3),(248,0,13,9,3.1)]):
    bones.append(horn([(x+2,y,z-1,r),(x,y,z+h*.39,r*.78),(x-h*.21,y*.7,z+h*.78,r*.48),(x-h*.57,y-1,z+h*.98,r*.23),(x-h*.84,y-2,z+h*.94,.085)],aspect=.88))
    for f in (-1,1):
        bones.append(horn([(x-1,y,z+4,r*.68),(x+3,3*f,z+3,r*.53),(x+8,4.3*f,z+2,1.4),(x+11,4*f,z-4,.13)]))
crest=fuse('Dorsal crest',bones,.24)
for x,z,r in [(200,19.9,2.85),(217.3,21,3.3),(237,19,2.53)]:
    cut(crest,egg('Arch',(x,0,z),(r,13,r*.64),.38))
select([crest])
crest.data.remesh_voxel_size=.21
b.ops.object.voxel_remesh()
finish(crest,'Dorsal crest')

def blade(name,rows):
    rings=[]
    # Sharpened lip, convex bevel, fuller shoulder and rounded back.
    sec=[(0,-.021),(.006,.065),(.134,.64),(.19,.79),(.27,.87),(.56,1),(.7,.94),(.93,.64),(.988,.51),(1,.33)]
    for x,lo,hi,w in smooth(rows,9):
        ring=[]
        for f in [1,-1]:
            for t,k in (sec if f==1 else reversed(sec)):
                if t==0: k=.018
                ring.append((x,f*w*k,lo+(hi-lo)*t))
        rings.append(ring)
    return skin(name,rings)

blade('Forged hook',[(188,-4,14,3.8),(194,-9,16,5.1),(203,-6,16.5,5.6),(214,-5,17,5.45),(223,-8,17.4,5.2),(229,-12,17.6,5),(232,-15,17.7,4.9),(233,-15.4,17.7,4.9),(235,-13,17.6,4.84),(246,-9.7,16,4.52),(259,-9.1,12.8,4),(272,-11.4,6.8,3.5),(284,-16.5,-3,2.48),(294,-23.8,-16,1.45),(302,-33.8,-32.9,.14),(302.5,-34.8,-34.69,.04)])
blade('Raised mantle',[(189,.3,10,5),(195,-3.5,13.7,7),(205,-.5,13.3,7.1),(218,-.8,14,6.7),(228,-5,14.2,6.1),(232,-8,14.3,6),(236,-6,14,6),(251,-3.2,11.5,5.45),(266,-4.9,6.7,4.45),(279,-9.1,-2.4,3.32),(289,-16,-13.7,2),(295,-22.6,-22.3,.76)])
for f in (-1,1):
    horn([(190,5*f,6,2),(198,6*f,11,1.45),(216,6*f,11.6,.8),(240,5*f,11,.63),(267,3.5*f,5,.12)],'Mantle lip')
    for x,z,w in [(197,6,7),(216,9,6.55),(230,0,5.8),(248,8,5.35)]:
        egg('Pin',(x,w*f,z),(1.13,.76,1.14))
    horn([(193,4*f,14,2.4),(195,6.7*f,7,1.8),(193,6*f,0,1.27),(195,4*f,-8,.12)],'Tang clamp')

def height(x):
    return -9.5-5*sin((x-70)/94*pi) if x>70 else -9.5-.00044*(x-70)**2

def haft(x):
    return V((x,.58*sin(.041*x),height(x)))

def sleeve(name,rows):
    rings=[]
    for x,r in smooth(rows,4):
        rings.append([haft(x)+V((0,.94*r*cos(tau*i/32),r*sin(tau*i/32))) for i in range(32)])
    return skin(name,rings)

sleeve('Bent ash',[(10,2.7),(20,3.8),(35,3.27),(75,3.24),(112,3.44),(132,3.71),(145,3.55),(148,2.9),(151,.23)])
for a,length in [(19,48),(83,48)]:
    sleeve('Wrapped grip',[(a,3.55),(a+4,3.93),(a+length-4,3.91),(a+length,3.7)])
    for i in range(12):
        rings=[]
        for j in range(41):
            u=j/40
            th=(u+i)*tau
            ring=[]
            for dx,r in [(-2.15,3.72),(-2.06,4.01),(-1.85,4.19),(-1.53,4.22),(1.78,4.08),(2.06,3.99),(2.09,3.73)]:
                x=a+4*(i+u)+dx+.29*sin(th*2+i)
                ring.append(haft(x)+V((0,r*.94*cos(th),r*sin(th))))
            rings.append(ring)
        skin('Overlapping hide',rings)
for x in (15,69,80,133,143):
    sleeve('Ferrule',[(x-2,3.7),(x-1.7,4.55),(x-1.43,4.85),(x-1,4.92),(x-.56,4.56),(x+.55,4.6),(x+1,4.97),(x+1.5,4.9),(x+1.8,4.5),(x+2,3.69)])
for f in (-1,1):
    horn([(134,3*f,-14,1.55),(146,4*f,-11,2.2),(154,4*f,-10,1.5),(160,6*f,-6,.12)],'Socket')
    horn([(144,4*f,-10,1.9),(148,5*f,-6,1.42),(151,5*f,-2,.08)],'Socket')
    for i in range(3):
        egg('Rivet',(137+2*i,4*f,height(137+2*i)),(.64,.47,.64))
sleeve('Counterweight neck',[(6,2),(10,3.6),(15,4),(18,3.3)])
egg('Counterweight',(-1,0,-12),(7,5.8,5.8))
for i in range(5):
    a=i*tau/5
    horn([(11,0,-11,1.7),(6,4*cos(a),-12+4*sin(a),1.21),(-2,6*cos(a+.4),-12+6*sin(a+.4),.91),(-9,0,-12,.86)],'Butt cage')
horn([(-7,0,-12,2),(-10,0,-12,3.25),(-13,0,-12,2.15),(-26,0,-13,.08)],'Heel')

sc.render.engine='CYCLES'
sc.cycles.samples=16
sc.cycles.use_denoising=True
sc.render.resolution_percentage=100
sc.world=b.data.worlds.new('Studio')
sc.world.color=(.062,)*3
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
def softbox(p,energy,size):
    b.ops.object.light_add(type='AREA',location=p)
    lamp=b.context.object
    lamp.data.energy=energy*.53
    lamp.data.shape='DISK'
    lamp.data.size=size
    lamp.rotation_euler=(V((163,0,0))-lamp.location).to_track_quat('-Z','Y').to_euler()
softbox((72,-122,176),770000,152)
softbox((208,82,96),655000,110)
softbox((271,-135,-65),185000,124)
softbox((-24,-89,80),215000,100)
b.ops.object.camera_add()
cam=b.context.object
sc.camera=cam
cam.data.type='ORTHO'
cam.data.clip_end=2000
def render(name,center,direction,width,w,h,roll=0):
    cam.location=V(center)+V(direction).normalized()*490
    cam.rotation_euler=(-V(direction)).to_track_quat('-Z','Y').to_euler()
    cam.rotation_euler.rotate_axis('Z',roll)
    cam.data.ortho_scale=width
    sc.render.resolution_x=w
    sc.render.resolution_y=h
    sc.render.filepath=os.path.join(out,name+'.png')
    b.ops.render.render(write_still=True)
render('profile',(138,0,-1),(0,-1,0),350,2100,560)
b.ops.wm.save_as_mainfile(filepath=os.path.join(out,'Marrow-Grey.blend'))
render('skull',(178,0,7),(-.46,-1,.28),115,1360,880,-.15)
render('edge',(217,0,2),(.72,-1,.56),184,1440,800,-.18)
render('reverse',(140,0,1),(0,1,.33),350,2100,590)
render('diagonal',(147,0,-11),(0,-1,.12),323,1140,1350,-.998)

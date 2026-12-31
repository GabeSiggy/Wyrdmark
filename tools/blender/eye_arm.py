"""Generate the original FP5 gauntlet. Run with Blender 5.3 bpy from repo root."""
from math import pi, sin, cos
from pathlib import Path
import bpy
import sys

storm = '--storm' in sys.argv
from mathutils import Vector as V

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
arm = bpy.data.armatures.new("Hand")
rig = bpy.data.objects.new("ViewArm", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
verts, faces, tags, colors = [], [], [], []


def xyz(p):
    return (p[0], -p[2], p[1])


def bone(name, a, b, parent=None):
    item = arm.edit_bones.new(name)
    item.head, item.tail = xyz(a), xyz(b)
    if parent:
        item.parent = arm.edit_bones[parent]
    return name


def rings(joint, a, b, profile, mat, sides=16):
    a, b = V(a), V(b)
    axis = (b-a).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    base = len(verts)
    for t, r in profile:
        for i in range(sides):
            angle = 2*pi*i/sides
            verts.append(xyz(a.lerp(b,t) + r*(u*cos(angle)+v*sin(angle))))
            tags.append(joint)
    for j in range(len(profile)-1):
        for i in range(sides):
            x = base+j*sides+i
            y = base+j*sides+(i+1)%sides
            faces.append((x,y,y+sides,x+sides))
            colors.append(mat)
    top = len(verts)-sides
    faces.extend([tuple(reversed(range(base,base+sides))), tuple(range(top,top+sides))])
    colors.extend([mat,mat])


def tube(joint, a, b, r, s, mat):
    rings(joint,a,b,[(0,r*.92),(.09,r),(.91,s),(1,s*.92)],mat)


def oval(joint, center, radius, length, mat, axis=(0,1,0)):
    d = V(axis).normalized()*length
    rings(joint,V(center)-d,V(center)+d,
          [((1-cos(i*pi/10))/2, radius*max(.01,sin(i*pi/10))) for i in range(11)],mat)


bone("Shoulder",(.77,0,0),(.44,0,0))
bone("Elbow",(.44,0,0),(.104,0,0),"Shoulder")
bone("Wrist",(.104,0,0),(.02,0,0),"Elbow")
bone("Socket",(0,0,0),(0,.1,0),"Wrist")
if storm:
    rings("Shoulder",(.405,0,0),(.79,0,0),[(0,.059),(.09,.078),(.32,.075),(.6,.088),(1,.09)],1)
    oval("Elbow",(.434,0,0),.075,.061,1,(1,0,0))
else:
    tube("Shoulder",(.42,0,0),(.79,0,0),.076,.095,0)
tube("Elbow",(.095,0,0),(.46,0,0),.047,.084,0)
if storm:
    # Bound leather cuff with silver piping and offset folds of blue cloth.
    for i in range(7):
        x = .112+i*.014
        r = .049+i*.0018
        tube("Elbow",(x,0,0),(x+.016,0,0),r,r+.002,0)
        if i in (0,1,5,6):
            tube("Elbow",(x,0,0),(x+.003,0,0),r+.002,r+.003,2)
    folds = [(0,.061),(.06,.068),(.11,.065),(.18,.069),(.37,.072),
             (.39,.076),(.42,.072),(.64,.079),(.71,.076),(.76,.081),(1,.082)]
    rings("Elbow",(.209,0,0),(.449,0,0),folds,1,28)
    for x,r in [(.245,.07),(.335,.078)]:
        tube("Elbow",(x,0,0),(x+.019,0,0),r,r+.003,3)
        tube("Elbow",(x+.004,0,0),(x+.006,0,0),r+.002,r+.002,2)
    for i in range(16):
        a = i*pi/8
        oval("Elbow",(.163,.056*sin(a),.056*cos(a)),.003,.013,2,(1,cos(a)*.6,-sin(a)*.6))
else:
    for i in range(4):
        x = .126+.021*i
        r = .056+.004*i
        tube("Elbow",(x,0,0),(x+.023,0,0),r,r+.005,1)
        tube("Elbow",(x,0,0),(x+.003,0,0),r+.001,r+.002,2)
    tube("Elbow",(.211,0,0),(.404,0,0),.073,.088,1)
    for x,r in [(.222,.076),(.369,.087)]:
        tube("Elbow",(x,0,0),(x+.026,0,0),r,r+.003,3)
        for edge in (.002,.022):
            tube("Elbow",(x+edge,0,0),(x+edge+.002,0,0),r+.004,r+.004,2)
        for i in range(14):
            a = i*pi/7
            oval("Elbow",(x+.013,(r+.002)*sin(a),(r+.002)*cos(a)),.004,.004,2)
    for i in range(10):
        a = i*pi/5
        tube("Elbow",(.25,.074*sin(a),.074*cos(a)),(.367,.083*sin(a),.083*cos(a)),.002,.002,4)
oval("Wrist",(.061,0,0),.043,.075,0)
oval("Wrist",(.084,0,0),.046,.051,0,(1,0,0))
for i in range(3):
    x = .079+i*.013
    tube("Wrist",(x,0,0),(x+.012,0,0),.049,.05,3)
    tube("Wrist",(x,0,0),(x+.002,0,0),.05,.05,2)
for i in range(5):
    y = .049-.031*i
    points = [(.052,y,-.006),(.007,y,-.045),(-.039,y,-.023),(-.033,y,.027)]
    if i == 4:
        points = [(.08,-.022,.027),(.049,.021,.054),(.004,.046,.056),(-.035,.031,.038)]
    parent = "Wrist"
    for j in range(3):
        a,b = V(points[j]),V(points[j+1])
        joint = bone(f"Digit{i}_{j}",a,b,parent)
        parent = joint
        r = (.019-i*.001 if i<4 else .025)-j*.001
        if storm:
            r *= .89
        oval(joint,a,r,r,0)
        tube(joint,a,b,r,r*.9,0)
        tube(joint,a.lerp(b,.13),a.lerp(b,.86),r+.002,r,0 if storm else (4 if j==1 else 1))
        tube(joint,a.lerp(b,.69),a.lerp(b,.735),r+.0017,r+.0017,2)
        tip = a.lerp(b,.21)
        normal = V((0,0,1)) if i==4 else V((tip.x,0,tip.z)).normalized()
        oval(joint,tip+normal*(r+.001),.003,.003,2)
        if j == 2:
            oval(joint,b,r*.92,r*.92,0)
bpy.ops.object.mode_set(mode="OBJECT")
mesh = bpy.data.meshes.new("Riveted hide")
mesh.from_pydata(verts,[],faces)
obj = bpy.data.objects.new("Gauntlet",mesh)
scene.collection.objects.link(obj)
obj.parent = rig
for name,rgb,metal in [("Hide",(.021,.013,.011),0),("Blued steel",(.038,.061,.083),.72),
                       ("Bronze",(.56,.28,.08),.78),("Oxblood",(.15,.041,.02),0),
                       ("Pewter",(.12,.155,.17),.62)]:
    if storm:
        rgb,metal = [((.023,.014,.011),0),((.012,.031,.046),0),((.31,.41,.48),.82),
                     ((.055,.032,.019),0),((.15,.21,.29),.65)][len(mesh.materials)]
        name = ["Weathered leather","Slate linen","Silver","Binding","Inlay"][len(mesh.materials)]
    m = bpy.data.materials.new(name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb,1)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = .41 if metal else .76
    mesh.materials.append(m)
for face,c in zip(mesh.polygons,colors):
    face.material_index = c
    face.use_smooth = len(face.vertices)==4
for name in sorted(set(tags)):
    obj.vertex_groups.new(name=name).add([i for i,t in enumerate(tags) if t==name],1,"REPLACE")
obj.modifiers.new("Arm","ARMATURE").object = rig
bpy.ops.export_scene.gltf(filepath=str(Path("assets/models/storm_arm.glb" if storm else "assets/models/view_arm.glb").resolve()),
                          export_animations=False,export_def_bones=False,export_yup=True)

"""FG1. Run once per class from the repo root using Blender 5.3 bpy."""
from math import pi, sin, cos
from pathlib import Path
import bpy
import sys

styles = ("knight", "storm", "seer", "captain", "binder")
style = next((key for key in styles if "--"+key in sys.argv), "knight")
storm = style == "storm"
from mathutils import Vector as V

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
arm = bpy.data.armatures.new("Hand")
rig = bpy.data.objects.new("ViewArm", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
verts, faces, tags, colors = [], [], [], []
uvs, wear = [], []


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
    # Meter-based cylindrical unwrap with a separate seam at the last sector.
    # Offset repeated panels so neighboring fingers don't share the same scratches.
    ox,oy = (base%41)*.017,(base%67)*.013
    width = 2*pi*max(r for t,r in profile)
    length = (b-a).length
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
            for sector,row in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]:
                uvs.append((ox+sector*width/sides, oy+profile[row][0]*length))
                lip = row in (0,len(profile)-1)
                wear.append((.76 if lip else .96, 1-(.34 if lip else .025)))
    top = len(verts)-sides
    faces.extend([tuple(reversed(range(base,base+sides))), tuple(range(top,top+sides))])
    colors.extend([mat,mat])
    for face,row in zip(faces[-2:],(0,-1)):
        for k in face:
            angle = 2*pi*(k-base)/sides
            uvs.append((ox+profile[row][1]*cos(angle),oy+profile[row][1]*sin(angle)))
            wear.append((.76,.66))


def tube(joint, a, b, r, s, mat):
    rings(joint,a,b,[(0,r*.92),(.09,r),(.91,s),(1,s*.92)],mat)


def oval(joint, center, radius, length, mat, axis=(0,1,0)):
    d = V(axis).normalized()*length
    rings(joint,V(center)-d,V(center)+d,
          [((1-cos(i*pi/10))/2, radius*max(.01,sin(i*pi/10))) for i in range(11)],mat)


def spiral(x, radius, pitch, amplitude, count, width, mat):
    """Laid strands. A sinusoidal lift makes alternating strands pass over one another."""
    for strand in range(count):
        points = []
        for n in range(97):
            a = n*pi/48
            phase = 8*a+strand*2*pi/count
            r = radius+amplitude*sin(phase)
            points.append((x+pitch*cos(phase),r*sin(a),r*cos(a)))
        for a,b in zip(points,points[1:]):
            rings("Elbow",a,b,[(-.12,width),(1.12,width)],mat,6)


def field_cuff():
    # Soft sleeve behind the bracer. Irregular creases catch raking light.
    rings("Elbow",(.113,0,0),(.458,0,0),
          [(0,.05),(.11,.057),(.17,.055),(.24,.063),(.38,.063),(.53,.071),
           (.56,.078),(.6,.074),(.72,.082),(.81,.079),(.87,.09),(1,.082)],1,32)
    if style == "captain":
        # Folded sea boot leather with tar-dark welt and a pair of hawser turns.
        rings("Elbow",(.122,0,0),(.28,0,0),
              [(0,.055),(.07,.059),(.28,.061),(.74,.071),(.92,.082),(1,.081)],3,32)
        for x,r in [(.144,.061),(.175,.064)]:
            spiral(x,r,.004,.0025,3,.0045,4)
        tube("Elbow",(.254,0,0),(.263,0,0),.081,.083,0)
        for i in range(12):
            a = pi*i/6
            oval("Elbow",(.24,.075*sin(a),.075*cos(a)),.005,.004,2)
    elif style == "seer":
        # Antler splints nested in willow-green leaf scales.
        for i in range(12):
            a = pi*i/6
            d = V((0,sin(a),cos(a)))
            for x,r in [(.165,.053),(.226,.062)]:
                axis = V((1,.18*sin(a),.18*cos(a)))
                pt = V((x,0,0))+d*r
                oval("Elbow",pt,.016,.05,3 if i%2 else 1,axis)
                oval("Elbow",pt+d*.015,.002,.044,4,axis)
        spiral(.129,.056,.005,.0015,2,.0026,2)
    else:
        # Mourning velvet tucked under a filigree torque with garnet drops.
        tube("Elbow",(.12,0,0),(.187,0,0),.054,.064,3)
        spiral(.153,.061,.012,.001,2,.002,2)
        for i in range(10):
            a = pi*i/5
            d = V((0,sin(a),cos(a)))
            oval("Elbow",V((.152,0,0))+d*.062,.005,.009,4,(1,0,0))


bone("Shoulder",(.77,0,0),(.44,0,0))
bone("Elbow",(.44,0,0),(.104,0,0),"Shoulder")
bone("Wrist",(.104,0,0),(.02,0,0),"Elbow")
bone("Socket",(0,0,0),(0,.1,0),"Wrist")
if style != "knight":
    rings("Shoulder",(.405,0,0),(.79,0,0),[(0,.059),(.09,.078),(.32,.075),(.6,.088),(1,.09)],1)
    oval("Elbow",(.434,0,0),.075,.061,1,(1,0,0))
else:
    tube("Shoulder",(.42,0,0),(.79,0,0),.076,.095,0)
tube("Elbow",(.095,0,0),(.46,0,0),.047,.084,0)
if style not in ("knight","storm"):
    field_cuff()
elif storm:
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
    spiral(.156,.056,.006,.001,2,.0015,2)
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
    tube("Wrist",(x,0,0),(x+.012,0,0),.049,.05,3 if i != 1 else 0)
    if i != 1:
        tube("Wrist",(x,0,0),(x+.002,0,0),.05,.05,2)
    if style in ("knight","captain"):
        for k in range(12):
            a = pi*k/6
            oval("Wrist",(x+.007,.05*sin(a),.05*cos(a)),.002,.002,2)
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
        r *= dict(knight=1,storm=.89,captain=.97,seer=.92,binder=.885)[style]
        oval(joint,a,r,r,0)
        tube(joint,a,b,r,r*.9,0)
        tip = a.lerp(b,.46)
        normal = V((0,0,1)) if i==4 else V((tip.x,0,tip.z)).normalized()
        axis = (b-a).normalized()
        normal = (normal-axis*axis.dot(normal)).normalized()
        tangent = axis.cross(normal)
        if style == "knight":
            rings(joint,a,b,[(.09,r),(.16,r+.003),(.62,r+.002),(.8,r+.001),(.89,r-.001)],4 if j==1 else 1)
            for side in (-1,1):
                oval(joint,tip+(normal*.86+tangent*side*.51)*(r+.002),.0024,.0024,2)
            tube(joint,a.lerp(b,.7),a.lerp(b,.745),r+.002,r+.002,2)
        elif style == "seer":
            oval(joint,tip+normal*r,.006,.025,3,axis)
            oval(joint,tip+normal*(r+.0055),.001,.021,4,axis)
        else:
            # Tailored leather. Offset seams follow the outside of each finger.
            for side in (-1,1):
                edge = (normal*.82+tangent*side*.57)*r
                for k in range(4):
                    pt = a.lerp(b,.17+k*.2)+edge
                    rings(joint,pt-axis*.003,pt+axis*.003,[(0,.0006),(.5,.00095),(1,.0006)],4 if storm else 3,6)
            if style == "binder" and j==1 and i in (0,3,4):
                tube(joint,a.lerp(b,.27),a.lerp(b,.63),r+.002,r+.002,2)
                oval(joint,tip+normal*(r+.003),.006,.009,4,axis)
            if style == "captain" and j==0:
                tube(joint,a.lerp(b,.18),a.lerp(b,.78),r+.002,r+.002,3)
            if storm and j==1:
                tube(joint,a.lerp(b,.69),a.lerp(b,.735),r+.001,r+.001,2)
        if j == 2:
            oval(joint,b,r*.92,r*.92,0)
bpy.ops.object.mode_set(mode="OBJECT")
mesh = bpy.data.meshes.new("Riveted hide")
mesh.from_pydata(verts,[],faces)
for label,values in [("Grain",uvs),("Mask",wear)]:
    layer = mesh.uv_layers.new(name=label)
    assert len(layer.data) == len(values)
    for loop,uv in zip(layer.data,values):
        loop.uv = uv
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
    palettes = {
        "seer": [("Buckskin",(.104,.05,.018),0),("Lichen wool",(.039,.073,.026),0),
                 ("Old gold",(.39,.22,.061),.68),("Myrtle",(.075,.135,.046),0),("Antler",(.49,.354,.194),0)],
        "captain": [("Tar",(.017,.025,.023),0),("Sailcloth",(.026,.068,.071),0),
                    ("Salvage",(.42,.216,.065),.68),("Boot leather",(.126,.047,.018),0),("Hemp",(.32,.21,.114),0)],
        "binder": [("Kid",(.032,.017,.033),0),("Velvet",(.136,.011,.038),0),
                   ("Rose gold",(.53,.286,.15),.82),("Brocade",(.265,.038,.062),0),("Garnet",(.27,.009,.034),.22)],
    }
    if style in palettes:
        name,rgb,metal = palettes[style][len(mesh.materials)]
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
prefix = "view" if style == "knight" else style
bpy.ops.export_scene.gltf(filepath=str(Path(f"assets/models/{prefix}_arm.glb").resolve()),
                          export_animations=False,export_def_bones=False,export_yup=True)

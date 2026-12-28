"""Build the Last Ferry from the repository root with Blender Python."""
import bpy, json, random, struct
from pathlib import Path
def save(kind,name):
 out=Path('assets/models/hawmoor')/kind/(name+'.glb')
 out.parent.mkdir(parents=True,exist_ok=True)
 bpy.ops.export_scene.gltf(filepath=str(out.absolute()),export_format="GLB",export_animations=True,export_animation_mode="NLA_TRACKS",export_vertex_color="ACTIVE",export_yup=True,export_apply=False,export_skins=True,export_image_format="NONE",export_texcoords=True)
 data=out.read_bytes()
 n=struct.unpack_from('<I',data,12)[0];j=json.loads(data[20:20+n]);buf=bytearray(data[28+n:])
 j['images']=[];j['textures']=[]
 def tex(mat):
  path=Path('assets/scans/'+mat)
  if not path.exists():path=Path('assets/pbr/'+mat)
  first=len(j['images'])
  for f in ['color','normal','orm']:
   raw=(path/(f+'.jpg')).read_bytes()
   j['textures'].append(dict(source=len(j['images'])))
   j['images'].append(dict(bufferView=len(j['bufferViews']),mimeType='image/jpeg'))
   j['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(raw)))
   buf.extend(raw);buf.extend(bytes(-len(buf)%4))
  return first
 idx={}
 for mat in j.get('materials',[]):
  if 'emissiveFactor' in mat:continue
  k=mat['name'].split('.')[0]
  t={'Iron':'bronze','Moss':'mossy_stone','Cord':'linen','Ash':'planks'}.get(k,'rough_wood')
  if k=='Cinder':
   mat['pbrMetallicRoughness']={'baseColorFactor':[.85,.007,.003,1],'metallicFactor':0}
   mat['emissiveFactor']=[1,.008,.002]
   continue
  if k=='Ember':
   mat['pbrMetallicRoughness']={'baseColorFactor':[1,.54,.14,1],'metallicFactor':0}
   mat['emissiveFactor']=[1,.53,.12]
   continue
  if t not in idx:idx[t]=tex(t)
  i=idx[t];p=mat.setdefault('pbrMetallicRoughness',{})
  p.update(baseColorTexture={'index':i},metallicRoughnessTexture={'index':i+2},roughnessFactor=.85,metallicFactor=.74 if t in ['bronze','brushed'] else 0)
  p['baseColorFactor']={'Iron':[.29,.25,.22,1],'Deck':[.54,.42,.30,1],'Ash':[.73,.66,.55,1],'Oak':[.32,.245,.18,1],'Cord':[.55,.39,.24,1],'Moss':[.4,.55,.17,1]}[k]
  mat['normalTexture']=dict(index=i+1,scale=.65)
 j['buffers'][0]['byteLength']=len(buf)
 raw=json.dumps(j,separators=(',',':')).encode();raw+=b' '*(-len(raw)%4)
 out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(raw)+len(buf),len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
 print('RESULT',name,len(buf),[a['name'] for a in j.get('animations',[])],sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']),idx)
from math import pi, sin, cos
from mathutils import Vector, Matrix
random.seed(72)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
def finish(m, bevel=0):
 o=bpy.context.object
 o.data.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
 if bevel:
  b=o.modifiers.new('wear','BEVEL')
  b.width=bevel
  b.segments=1
  bpy.ops.object.modifier_apply(modifier=b.name)
 return o
def plank(p,size,m='Deck',b=.013):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p)
 bpy.context.object.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 return finish(m,b)
def rod(a,b,r,m='Oak',r2=None,n=10):
 a,b=Vector(a),Vector(b)
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=(a-b).length,location=(a+b)/2)
 o=finish(m)
 o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
def coil(x,y,z,r,w=.018,m='Cord'):
 bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=w,major_segments=16,minor_segments=5,location=(x,y,z))
 finish(m)
def line(points,r,m='Cord'):
 for a,b in zip(points,points[1:]):rod(a,b,r,m,n=6)
def group(name,p):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.context.scene.objects:
  if o.name!='move_boat':o.select_set(True)
 bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
 bpy.ops.object.join()
 # Project every face in local metres. Long boards keep grain along the long edge.
 mesh=bpy.context.object.data
 uv=mesh.uv_layers.active or mesh.uv_layers.new()
 world=bpy.context.object.matrix_world
 for face in mesh.polygons:
  n=world.to_3x3()@face.normal
  axes=sorted(range(3),key=lambda i:abs(n[i]))[:2]
  coords=[world@mesh.vertices[mesh.loops[j].vertex_index].co for j in face.loop_indices]
  axes.sort(key=lambda i:max(p[i] for p in coords)-min(p[i] for p in coords),reverse=True)
  for idx,point in zip(face.loop_indices,coords):
   uv.data[idx].uv=(point[axes[0]]*.55,point[axes[1]]*.55)
 bpy.context.scene.cursor.location=p
 bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 bpy.context.object.name=name
 if name=='move_boat':
  bpy.context.object.dimensions.x=10
  bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 bpy.ops.object.editmode_toggle()
 bpy.ops.mesh.select_all(action='SELECT')
 bpy.ops.uv.cube_project(cube_size=2.6,scale_to_bounds=False)
 bpy.ops.object.editmode_toggle()
# Bow and stern sweep up at the ends of the ten metre punt.
Y=1.945
def sheer(x):
 return (abs(x)/5)**4
for i in range(32):
 x=(i-15.5)*.30
 plank((x,Y,.27+.36*sheer(x)),(.294,3.36-1.43*sheer(x),.12),random.choice(['Deck','Ash','Deck'])).rotation_euler.y=-.28*(x/5)**3
for side in (-1,1):
 for j in range(5):
  def rail(x):
   return Vector((x,Y+side*(1.46+.07*j-.84*sheer(x)),-.28+j*.223+.65*sheer(x)))
  for i in range(16):
   if side==-1 and j>=3 and 6<=i<10:continue
   a,b=rail(-5+i*.625),rail(-5+(i+1)*.625)
   o=plank((a+b)/2,((a-b).length+.02,.135,.22),'Oak' if j!=3 else 'Deck')
   o.rotation_euler=(b-a).to_track_quat('X','Z').to_euler()
  if j in (2,4):
   for k in range(-7,8):
    if side<0 and j==4 and abs(k)<=2:continue
    q=rail(k*.625)
    rod(q,q+Vector((0,side*.088,0)),.034,'Iron',.025,8)
 for x in [-4.6,-3.5,-2.25,2.25,3.5,4.6]:
  y=Y+side*(1.61-.84*sheer(x))
  z=.65*sheer(x)
  rod((x,y,-.1+z),(x,y,.92+z),.087)
  for h in range(3):coil(x,y,.78+z+.042*h,.088)
 x=side*4.91
 plank((x,Y,.87),(.17,1.96,1.1),'Oak')
 for x in [side*2.4,side*3.6]:
  for end in (-1,1):
   plank((x,Y+end*.95,.5),(.18,.13,.37),'Oak')
  plank((x,Y,.69),(.4,2.95-1.1*sheer(x),.13),'Ash')
# Hooked lantern spar and braced eight-sided cage
line([(2.85,Y,.65),(2.94,Y,2.3),(2.72,Y,3.12),(2.32,Y,3.50),(1.62,Y,3.61)],.089,'Oak')
line([(2.89,Y,2.67),(2.08,Y,3.53)],.047,'Oak')
for i in range(5):coil(2.88,Y,1.03+i*.052,.099,.028)
X=1.78
rod((X,Y,3.56),(X,Y,3.19),.023,'Iron')
for z,r,t,h,m in [(2.38,.18,.32,.11,'Iron'),(2.49,.235,.21,.47,'Ember'),(2.96,.34,.09,.23,'Iron')]:
 rod((X,Y,z),(X,Y,z+h),r,m,t,8)
for i in range(8):
 a=i*pi/4
 rod((X+.254*cos(a),Y+.254*sin(a),2.47),(X+.23*cos(a),Y+.23*sin(a),2.99),.019,'Iron')
for z in [2.49,2.72,2.96]:coil(X,Y,z,.246,.015,'Iron')
for i in range(5):coil(-1.9,Y,.372+i*.052,.36-.014*i,.029)
for x in [-3.3,-2.85]:
 rod((x,.76,.4),(x+.8,3.0,1.14),.043,'Ash')
# Clinging moss skirts, with long uneven drips and gaps around boarding.
growth=random.Random(810)
for side in (-1,1):
 for x in [-4.46,-3.6,-2.45,-1.86,1.78,2.58,3.36,4.47]:
  for j in range(growth.randint(6,12)):
   u=x+growth.uniform(-.34,.34)
   y=Y+side*(1.74-.84*sheer(u))
   z=.712+.65*sheer(u)
   bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=(u,y,z))
   clump=finish('Moss')
   clump.scale=(growth.uniform(.075,.2),growth.uniform(.07,.14),growth.uniform(.05,.14))
   if j%2:continue
   span=growth.uniform(.21,.67)
   rod((u,y,z),(u+.035,y+side*.058,z-span*.52),.049,'Moss',.027,6)
   rod((u+.035,y+side*.058,z-span*.52),(u-.035,y+side*.063,z-span),.027,'Moss',.006,5)
group('move_boat',(0,Y,0))
# Fixed jetty, posts and sagging handlines
for i in range(25):
 y=-6.75+(i+.5)*.264
 o=plank((random.uniform(-.04,.04),y,.34+random.uniform(-.009,.009)),(random.uniform(2.31,2.46),.252,.129),random.choice(['Ash','Deck','Oak']))
 o.rotation_euler.z=random.uniform(-.006,.006)
for s in [-1,1]:
 x=s*1.16
 plank((s*.92,-3.45,.19),(.17,6.6,.22),'Oak')
 for i in range(4):
  y=-6.55+2.085*i
  rod((x,y,-.39),(x,y,1.46+random.uniform(-.06,.1)),.127,'Oak',.103)
  for j in range(4):coil(x,y,1.17+j*.048,.119,.026)
  if i<3:
   line([(x,y+2.085*t/10,1.25-.29*sin(pi*t/10)) for t in range(11)],.037)
 for i in range(25):
  y=-6.75+(i+.5)*.264
  rod((s*.92,y,.39),(s*.92,y,.423),.027,'Iron',.021,8)
group('LastFerry',(0,0,0))
# The boardwalk runs from z=6.8 to z=.2. Water is .12 m below ground.
jetty=bpy.data.objects['LastFerry']
jetty.data.transform(Matrix.Translation((0,-.05,-.375)) @ Matrix.Diagonal((2.6/2.61,1,1,1)))
boat=bpy.data.objects['move_boat']
boat.location.z=-.12
# Preserve the transverse silhouette while giving GateArt a longitudinal local Z in Godot.
boat.data.transform(Matrix.Rotation(-pi/2,4,'Z'))
boat.rotation_euler.z=pi/2
bpy.ops.object.empty_add(type='PLAIN_AXES')
light=bpy.context.object
light.name='light_prow'
light.parent=boat
light.location=(0,-X*10/10.12902,2.72)
save('','gate_wispmire')

def lantern(x,y,z,h):
 # Branch-hung cages cast a distinct red silhouette against the black water.
 rod((x,y,z),(x,y,h),.016,'Iron',n=6)
 rod((x,y,z-.38),(x,y,z),.103,'Cinder',.146,8)
 rod((x,y,z),(x,y,z+.145),.205,'Iron',.063,8)
 rod((x,y,z-.43),(x,y,z-.38),.132,'Iron',.16,8)
 for i in range(4):
  a=pi*.5*i
  rod((x+.126*cos(a),y+.126*sin(a),z-.38),(x+.168*cos(a),y+.168*sin(a),z),.016,'Iron',n=5)

def finish_layer(i):
 group('on_boat_briar_'+str(i),(0,Y,0))
 bpy.context.object.location.z=-.12
 save('','gate_wispmire_mark'+str(i))
 bpy.ops.object.select_all(action='SELECT')
 bpy.ops.object.delete()

def briar(points,r):
 for i,(a,b) in enumerate(zip(points,points[1:])):
  rod(a,b,r*(1-i/len(points)),'Oak',r*(1-(i+1)/len(points)),8)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
for sign in (-1,1):
 def P(x,y,z):return (sign*x,Y+y,z)
 briar([P(4.32,0,.73),P(4.54,.06,1.67),P(4.19,0,2.35),P(3.63,-.05,2.46)],.128)
 lantern(*P(3.77,-.05,2.04),2.44)
 for i in range(4):coil(sign*4.45,Y,1.26+.052*i,.124,.021)
finish_layer(1)
for sign in (-1,1):
 def P(x,y,z):return (sign*x,Y+y,z)
 for j in range(3):
  x=3.72-.59*j
  h=3.34+.46*j
  briar([P(x,.91,.48),P(x+.16,.96,1.62),P(x+.55,1,h-.61),P(x+.43,1,h)],.154)
  briar([P(x+.4,1,h-.96),P(x+.84,1,h-.5),P(x+1.01,1,h-.13)],.072)
  briar([P(x+.4,1,h-.96),P(x-.04,.85,h-.63),P(x-.37,.72,h-.76)],.076)
  if j==1:lantern(*P(x-.27,.74,h-1.09),h-.71)
finish_layer(2)
for sign in (-1,1):
 def P(x,y,z):return (sign*x,Y+y,z)
 for j in range(2):
  y=.91+j*.23
  briar([P(3.55,y,.49),P(3.27,y,2.94),P(2.6,y,4.32),P(1.44,y,5.04+j*.21),P(.62,y,5.34),P(-.09,y,5.15)],.215)
 for i in range(6):
  x=.28+i*.36
  z=5.21-.22*x*x
  briar([P(x,.94,z),P(x+.28,1,z+.6),P(x+.24,1,z+1.1-i*.07)],.089)
  if i%2:lantern(*P(x,.92,z-.5-.18*i),z+.09)
lantern(0,Y+.98,4.1,5.17)
finish_layer(3)

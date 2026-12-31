"""Rebuild the Drowned Bell from the repository root with Blender Python."""
import bpy,math,json,struct,random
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
  t={'iron':'rust','patina':'bronze'}.get(k,k)
  if k=='Cinder':
   mat['pbrMetallicRoughness']={'baseColorFactor':[.7,.012,.003,1],'metallicFactor':0}
   mat['emissiveFactor']=[1,.012,.003]
   continue
  if k in ('Ember','Foam','Pitch'):
   mat['pbrMetallicRoughness']={'baseColorFactor':[.008,.01,.011,1],'metallicFactor':0}
   if k!='Pitch':mat['emissiveFactor']=[1,.49,.14] if k=='Ember' else [.18,.77,.98]
   continue
  if t not in idx:idx[t]=tex(t)
  i=idx[t];p=mat.setdefault('pbrMetallicRoughness',{})
  p.update(baseColorTexture={'index':i},metallicRoughnessTexture={'index':i+2},roughnessFactor=.85,metallicFactor=.74 if t in ['bronze','brushed'] else 0)
  if k=='patina':p.update(baseColorFactor=[.24,.41,.35,1],metallicFactor=.36)
  if k=='mossy_stone':p.update(baseColorFactor=[.36,.47,.19,1])
  if k=='iron':p.update(baseColorFactor=[.27,.24,.21,1],metallicFactor=.6)
  mat['normalTexture']=dict(index=i+1,scale=.65)

 j['buffers'][0]['byteLength']=len(buf)
 raw=json.dumps(j,separators=(',',':')).encode();raw+=b' '*(-len(raw)%4)
 out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(raw)+len(buf),len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
 print('RESULT',name,len(buf),[a['name'] for a in j.get('animations',[])],sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']),idx)
from math import pi,sin,cos
from mathutils import Vector,Quaternion
def mat(n):
 if not bpy.data.materials.get(n):bpy.data.materials.new(n)
 return bpy.data.materials[n]
def apply(m,b=0):
 ob=bpy.context.object;ob.data.materials.append(mat(m))
 if b:
  mod=ob.modifiers.new('worn','BEVEL');mod.width=b;mod.segments=1
  bpy.ops.object.modifier_apply(modifier=mod.name)
 return ob
def cyl(p,r,h,m='bronze',axis=(0,0,1),r2=None,b=.012,n=32):
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2==None else r2,depth=h,location=p)
 ob=apply(m,b);ob.rotation_euler=Vector(axis).to_track_quat('Z','Y').to_euler()
def hoop(p,r,w,axis):
 bpy.ops.mesh.primitive_torus_add(location=p,major_radius=r,minor_radius=w,major_segments=48,minor_segments=8)
 ob=apply('bronze');ob.rotation_euler=Vector(axis).to_track_quat('Z','Y').to_euler()
def box(p,d,m,b):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p)
 bpy.context.object.dimensions=d
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 apply(m,b)
def braid(p,u,v,r,w,num=3,kind='bronze'):
 p,u,v=map(Vector,(p,u,v))
 for j in range(num):
  a=2*pi*j/num
  def coord(t):
   b=a+7*t
   return p+r*((cos(a)*.49+.47*(1-.91*t)*cos(b))*u+(sin(a)*.49+.47*(1-.91*t)*sin(b))*v)
  curve=bpy.data.curves.new('volute','CURVE');curve.dimensions='3D'
  curve.bevel_depth=w;curve.bevel_resolution=0
  poly=curve.splines.new('POLY');poly.points.add(36)
  for i,pt in enumerate(poly.points):pt.co=(*coord(i/36),1)
  o=bpy.data.objects.new('knot',curve);bpy.context.collection.objects.link(o)
  bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  bpy.ops.object.convert(target='MESH');apply(kind)
random.seed(42)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
def join(name,p):
 bpy.ops.object.select_all(action='DESELECT')
 for o in list(bpy.context.scene.objects):
  if o.name!='move_bell':o.select_set(True)
 bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
 bpy.ops.object.join()
 bpy.context.scene.cursor.location=p
 bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 bpy.context.object.name=name
def surface(name,verts,faces,m,b=0):
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(verts,[],faces)
 o=bpy.data.objects.new(name,mesh)
 bpy.context.collection.objects.link(o)
 bpy.context.view_layer.objects.active=o
 o.select_set(True)
 apply(m,b)
 return o
profile=[(.32,6.94),(.91,6.8),(1.04,6.64),(1.08,6.39),(1.13,5.88),(1.23,5.32),(1.36,4.91),(1.55,4.57),(1.84,4.32),(1.94,4.18),(1.9,4.06),(1.68,4.08),(1.45,4.27),(1.21,4.66),(1,5.21),(.86,6.38),(.31,6.69)]
v=[];f=[];n=len(profile)
for i in range(97):
 for j,(r,z) in enumerate(profile):
  a=i*pi/48+.34+[0,.02,0,.03,0,.08,-.04,.02,.07,.025,.03,.03,.07,.02,.08,.03,0][j]+(.018 if i==0 else -.018 if i==96 else 0)
  v.append((r*sin(a),-r*cos(a),z))
  k=len(v)-1
  if i and j:f.append((k-n-1,k-n,k,k-1))
f.extend([tuple(range(n)),tuple(reversed(range(96*n,97*n)))])
surface('casting',v,f,'patina')
for z,r,w in [(4.14,1.93,.04),(4.34,1.83,.04),(4.84,1.41,.035),(4.94,1.36,.027),(6.36,1.09,.04),(6.59,1.06,.042),(6.8,.91,.04)]:
 hoop((0,0,z),r,w,(0,0,1))
for i in range(12):
 a=i*pi/6
 u=Vector((cos(a),sin(a),0))
 d=Vector((sin(a),-cos(a),0))
 braid(d*1.195+Vector((0,0,5.68)),u,(0,0,1),.303,.022)
 for z,r in [(6.48,1.09),(4.47,1.69)]:cyl(d*r+Vector((0,0,z)),.053,.07,'bronze',d,n=10)
cyl((0,0,5.25),.094,3.25)
cyl((0,0,3.78),.22,.42,b=.06)
for x in [-.37,0,.37]:hoop((x,0,7.05),.31,.093,(1,0,0))
join('move_bell',(0,0,7.28))
box((0,0,7.28),(5.3,.39,.38),'rough_wood',.036)
for side in [-1,1]:
 for j in range(9):
  box((side*3.17,0,.25+j*.51),(1.47+random.random()*.16,1.65,.505),'rock',.04)
 for z in [.26,4.43]:box((3.17*side,0,z),(2.16,2.08,.46),'rock',.05)
 for j in range(6):
  box((side*1.81,-2.5+j,.06-j*.5),(.61,.995,.65),'rock',.032)
for i in range(21):
 a=i*pi/21+.002;b=(i+1)*pi/21-.002
 h=4.43 if i==10 else random.uniform(3.86,4.14)
 pts=[(r*cos(t),y,4.56+r*sin(t)) for y in [-.91,.91] for r,t in [(2.43,a),(h,a),(h,b),(2.43,b)]]
 surface('arch',pts,[(0,1,2,3),(7,6,5,4),(4,5,1,0),(5,6,2,1),(6,7,3,2),(7,4,0,3)],'rock',.032)
for j in range(18):box((0,-2.833+j/3,-.26-j/6),(3,.334,.19),'rock',.015)
# Each link is a closed, elongated ring. Stagger the planes to interlock.
def link(x,y,z,turn):
 pts=[];faces=[]
 for i in range(16):
  a=i*pi/8
  for j in range(6):
   t=j*pi/3
   dx=(.098+.026*cos(t))*cos(a)
   dy=.026*sin(t)
   pts.append((x+cos(turn)*dx-sin(turn)*dy,y+sin(turn)*dx+cos(turn)*dy,z+(.165+.026*cos(t))*sin(a)))
   k=i*6+j;h=i*6+(j+1)%6
   faces.append((k,h,(h+6)%96,(k+6)%96))
 surface('link',pts,faces,'iron')

# Dark passage with an inset vault. Godot places the light plane at y=4.22.
for side in [-1,1]:
 for j in range(7):
  box((side*1.75,.74,-.25-j*.49),(.49,7.55,.48),'blocks',.024)
 box((side*1.3,3.93,-1.53),(.56,.42,3.05),'blocks',.04)
 for x in [2.85,3.49]:
  for j in range(15):
   link(side*x,-1.136,4.28-j*.267,(j%2)*pi/2+.23)
 for z in [1.1,3.71]:
  box((3.17*side,-.865,z),(1.48,.12,.13),'iron',.014)
  for offset in [-.51,0,.51]:
   cyl((3.17*side+offset,-.951,z),.048,.08,'bronze',(0,1,0),n=10)
 cyl((3.17*side,-.922,2.61),.61,.15,'patina',(0,1,0),b=.035)
 hoop((3.17*side,-1.02,2.61),.54,.042,(0,1,0))
 braid((3.17*side,-1.05,2.61),(1,0,0),(0,0,1),.48,.031)
 # A low votive basket beside the first tread.
 x=side*1.88
 cyl((x,-2.13,.6),.245,.63,'patina',r2=.15,n=12)
 cyl((x,-2.13,1.05),.15,.34,'iron',r2=.414,n=12)
 for z,r in [(1.19,.406),(.85,.2),(.39,.25)]:hoop((x,-2.13,z),r,.032,(0,0,1))
 for i in range(11):
  a=i*2.4;r=.28*math.sqrt(i/11)
  u=x+r*cos(a);v=-2.13+r*sin(a)
  high=random.uniform(.13,.43)
  cyl((u,v,1.18+high/2),.06,high,'linen',b=.003,n=9)
  cyl((u,v,1.22+high),.039,.114,'Ember',r2=.002,b=0,n=7)
 # Thin bronze edging and weathered moss along the arch, never across the opening.
 for i in range(10):
  a=(i+.5)*pi/21
  cyl((side*2.64*cos(a),-.947,4.56+2.64*sin(a)),.053,.388,'bronze',(-side*sin(a),0,cos(a)),b=.004,n=8)
  if i%3==0:continue
  for j in range(6):
   angle=a+random.uniform(-.065,.065)
   u=side*3.95*cos(angle);h=4.56+3.95*sin(angle)
   bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=(u,-.895,h))
   apply('mossy_stone').scale=(.215,.152,.23)
   drop=random.uniform(.22,.94)
   cyl((u,-.992,h-drop/2),.008,drop,'mossy_stone',r2=.072,b=0,n=5)
for i in range(13):
 a=i*pi/13+.006;b=(i+1)*pi/13-.006
 pts=[(r*cos(t),y,-1.47+r*sin(t)) for y in [3.72,4.18] for r,t in [(1.05,a),(1.46,a),(1.46,b),(1.05,b)]]
 surface('vault',pts,[(0,1,2,3),(7,6,5,4),(4,5,1,0),(5,6,2,1),(6,7,3,2),(7,4,0,3)],'blocks',.014)
box((0,4.45,-1.4),(3.6,.22,3.6),'Pitch',0)
box((0,3.66,-3.12),(3.06,1.4,.235),'rock',.01)
box((0,3.42,.055),(3.94,1.61,.37),'blocks',.026)
for side in [-1,1]:
 box((side*1.795,.03,-.12),(.57,5.46,.44),'rock',.036)
 for j in range(11):
  box((side*1.8,-2.47+j*.492,.14),(.62,.48,.116),'flagstones',.016)
# Spiral boss on the keystone.
cyl((0,-.98,8.08),.438,.16,'patina',(0,1,0))
braid((0,-1.084,8.08),(1,0,0),(0,0,1),.39,.026)
join('TideArch',(0,0,0))
for o in bpy.context.scene.objects:
 bpy.ops.object.select_all(action='DESELECT')
 o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.editmode_toggle()
 bpy.ops.mesh.select_all(action='SELECT')
 bpy.ops.mesh.normals_make_consistent(inside=False)
 bpy.ops.uv.cube_project(cube_size=2.9,scale_to_bounds=False)
 bpy.ops.object.editmode_toggle()
for key,point in [('west',(-1.88,-2.13,1.69)),('east',(1.88,-2.13,1.69)),('below',(0,2.28,-1.2))]:
 bpy.ops.object.empty_add(type='PLAIN_AXES',location=point)
 bpy.context.object.name='light_'+key
save('','gate_saltgrave')

# The Mark files are additive. Their centre stays clear for the path and swinging lip.
def empty():
 bpy.ops.object.select_all(action='SELECT')
 bpy.ops.object.delete()

def export_mark(i):
 join('TideMark'+str(i),(0,0,0))
 bpy.ops.object.editmode_toggle()
 bpy.ops.mesh.select_all(action='SELECT')
 bpy.ops.mesh.normals_make_consistent(inside=False)
 bpy.ops.uv.cube_project(cube_size=2.4,scale_to_bounds=False)
 bpy.ops.object.editmode_toggle()
 save('','gate_saltgrave_mark'+str(i))

def spine(path,thick):
 for i in range(len(path)-1):
  a,b=Vector(path[i]),Vector(path[i+1])
  r=thick*(1-i/(len(path)-1))
  end=thick*(1-(i+1)/(len(path)-1))
  cyl((a+b)/2,r,(a-b).length*1.08,'iron',b-a,max(end,.005),0,9)

empty()
for side in [-1,1]:
 # Tidal iron and red coals rise from the two pier shoulders.
 x=side*3.72
 for k in range(3):
  a=x+side*(k-1)*.31
  z=5.22+.43*(k%2)
  cyl((a,-.92,(4.61+z)/2),.135,z-4.61,'iron',r2=.18,n=8)
  cyl((a,-.92,z+.21),.136,.46,'Cinder',r2=.004,b=0,n=7)
  for d in [-1,1]:
   spine([(a+d*.16,-.93,z-.1),(a+d*.19,-.93,z+.21),(a+d*.09,-.93,z+.55)],.05)
 for k in range(3):
  cyl((side*3.17,-1.165,2.61+(k-1)*.25),.067,.05,'Cinder',(0,1,0),b=0,n=10)
export_mark(1)
empty()
for side in [-1,1]:
 for j in range(3):
  a=side*(3.6+.26*j)
  spine([(a,-.32,.23),(a+side*.22,-.47,1.38),(a+side*.66,-.6,2.78),(a+side*(1.01+j*.26),-.77,3.82+j*.57),(a+side*(.85+j*.32),-.64,5.1+j*.76)],.214)
  for k in range(3):
   x=a+side*(.38+k*.25)
   spine([(x,-.55,1.9+k*.57),(x+side*.42,-.65,2.1+k*.57),(x+side*.68,-.75,2.52+k*.57)],.109)
 for j in range(9):
  x=side*(4.22+.077*j)
  link(x,-.93,3.7-.258*j,j%2*pi/2)
 cyl((side*4.84,-.93,1.37),.18,.52,'Cinder',r2=.06,b=0,n=8)
export_mark(2)
empty()
for i in range(-6,7):
 a=i*.156
 v=Vector((sin(a),0,cos(a)))
 u=Vector((cos(a),0,-sin(a)))
 p=Vector((0,-.48,4.56))+v*3.8
 h=1.46+.39*(i%2)+(.99 if i==0 else 0)
 spine([p,p+v*.56,p+v*h*.68+u*.18,p+v*h-u*.09],.31)
 cyl(p+v*.67+Vector((0,-.245,0)),.124,.68,'Cinder',v,.012,0,8)
for i in range(-5,6):
 a=i*.219
 cyl((2.84*sin(a),-1.025,4.56+2.84*cos(a)),.058,.37,'Cinder',(cos(a),0,-sin(a)),b=0,n=7)
export_mark(3)

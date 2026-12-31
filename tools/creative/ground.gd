extends RunewickScenery
## Isolated replacement for the town floor. Preserve the harbour, water and stairs.
var meadow:=false
var grass:={}

func build_field(host:Node3D) -> void:
	meadow=true
	root=Node3D.new()
	host.add_child(root)
	Scenery.stage(root,Scenery.mood("runewick"))
	original=MeshInstance3D.new()
	root.add_child(original)
	prepare_grid(Rect2())
	var edge:=Sculpt.new(901)
	edge.floor_dark=0
	edge.ground(Rect2(-125,-118,250,218),1,func(_x:float,_z:float):return -.08,
		func(_x:float,_z:float):return GRASS.darkened(.2),TOWN)
	Scenery.mountains(edge,Vector3.ZERO,101,34,34,Color("504c46"),Color("b5bab7"))
	edge.commit(root,0,1.8,false)
	update_ground({},true)

func local_base(x:float,z:float) -> float:
	return 0.0 if meadow else town_height(x,z)

func street(x:float,z:float) -> float:
	return INF if meadow else near_street(x,z)
var flowers: MeshInstance3D
var flower_mesh: Mesh
var original: Node3D
var surface := MeshInstance3D.new()
var cells := {}
var base := PackedColorArray()
var verts := PackedVector3Array()
var indices := PackedInt32Array()
const WIDTH := 91
const START := Vector2i(-45,-38)

func _land() -> void:
	var first := root.get_child_count()
	super._land()
	original=root.get_child(first)
	for i in range(first,root.get_child_count()):
		var patch:=root.get_child(i)
		if patch is MultiMeshInstance3D:
			for n in patch.multimesh.instance_count:
				var t:Transform3D=patch.multimesh.get_instance_transform(n)
				var p:Vector3=patch.position+t.origin
				var k:=Vector2i(floori(p.x),floori(p.z))
				if not grass.has(k): grass[k]=[]
				grass[k].append([patch.multimesh,n,t,p])
	flowers=root.get_child(root.get_child_count()-1) as MeshInstance3D
	if flowers and flowers.get_child_count()>0:
		flowers=flowers.get_child(0) as MeshInstance3D
	if flowers: flower_mesh=flowers.mesh
	var stairs := GateSizes.of(&"salt_court").way_in
	stairs.position+=Vector2(BELL.x,BELL.z)
	prepare_grid(stairs)

func prepare_grid(stairs:Rect2) -> void:
	root.add_child(surface)
	for z in range(-38,21):
		for x in range(-45,46):
			var a := verts.size()
			verts.append(Vector3(x,local_base(x,z),z))
			base.append(Color(GRASS.lerp(DIRT,Scenery.blotch(x,z,6)*.7) if meadow else _ground_color(x,z),0))
			if x==45 or z==20 or stairs.has_point(Vector2(x+.5,z+.5)): continue
			indices.append_array(PackedInt32Array([a,a+WIDTH+1,a+WIDTH,a,a+1,a+WIDTH+1]))

func update_ground(next:Dictionary,force:=false) -> void:
	if not force and is_same(cells,next): return
	var regions:={}
	for land:Dictionary in [cells,next]:
		for k:Vector2i in land:
			for off:Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,-Vector2i.ONE]:
				regions[k+off]=true
	cells=next.duplicate()
	for k:Vector2i in regions:
		for entry:Array in grass.get(k,[]):
			var t:Transform3D=entry[2]
			var p:Vector3=entry[3]
			if not cells.is_empty():
				t.origin.y=height(p.x,p.z)
				var faded:=path_at(p.x,p.z)
				t.basis=t.basis.scaled(Vector3.ONE*maxf(.001,1-faded*1.5))
			entry[0].set_instance_transform(entry[1],t)
	move_flowers()
	original.visible=cells.is_empty() and not meadow
	surface.visible=not original.visible
	if original.visible: return
	var points:=verts.duplicate()
	var colors:=base.duplicate()
	var normals:=PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	for k:Vector2i in cells:
		var index:=(k.y-START.y)*WIDTH+k.x-START.x
		if k.y>=20 or k.y<=-38 or abs(k.x)>=45: continue
		var v:Vector2=cells[k]
		points[index].y+=v.x
		colors[index]=colors[index].lerp(Color(DIRT.lightened(.13),0),v.y)
	for i in range(WIDTH+1,points.size()-WIDTH-1):
		normals[i]=Vector3(points[i-1].y-points[i+1].y,2,points[i-WIDTH].y-points[i+WIDTH].y).normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.mesh=m
	surface.material_override=Sculpt.solid_material(Sculpt.Stuff.LAND,0)

func path_at(x:float,z:float) -> float:
	var k:=Vector2i(floori(x),floori(z))
	var u:=x-k.x
	var v:=z-k.y
	return lerpf(lerpf(cells.get(k,Vector2.ZERO).y,cells.get(k+Vector2i.RIGHT,Vector2.ZERO).y,u),
		lerpf(cells.get(k+Vector2i.DOWN,Vector2.ZERO).y,cells.get(k+Vector2i.ONE,Vector2.ZERO).y,u),v)

func move_flowers() -> void:
	if not flower_mesh: return
	if cells.is_empty():
		flowers.mesh=flower_mesh
		return
	var rebuilt:=ArrayMesh.new()
	for i in flower_mesh.get_surface_count():
		var data:=flower_mesh.surface_get_arrays(i)
		var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		for j in pts.size():
			var p:=pts[j]
			p.y+=height(p.x,p.z)-path_at(p.x,p.z)*.7
			pts[j]=p
		data[Mesh.ARRAY_VERTEX]=pts
		rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		rebuilt.surface_set_material(i,flower_mesh.surface_get_material(i))
	flowers.mesh=rebuilt

func elevation(k:Vector2i) -> float:
	return local_base(k.x,k.y)+float(cells.get(k,Vector2.ZERO).x)

func height(x:float,z:float) -> float:
	var k:=Vector2i(floori(x),floori(z))
	var u:=x-k.x
	var v:=z-k.y
	var mid:=elevation(k+Vector2i.RIGHT if u>v else k+Vector2i.DOWN)
	return elevation(k)*(1-maxf(u,v))+mid*absf(u-v)+elevation(k+Vector2i.ONE)*minf(u,v)

func trace(origin:Vector3,dir:Vector3) -> Variant:
	if cells.is_empty():
		return Plane(Vector3.UP,0).intersects_ray(origin,dir)
	var t:=0.0
	while t<160:
		var p:=origin+t*dir
		if p.y<=height(p.x,p.z):
			var lo:=maxf(0,t-.25)
			for j in 10:
				var mid:=(lo+t)*.5
				p=origin+dir*mid
				if p.y>height(p.x,p.z): lo=mid
				else: t=mid
			return origin+dir*t
		t+=.25
	return null

func dab(doc:RefCounted, dst:Dictionary, at:Vector3, radius:float, power:float, mode:String) -> bool:
	var changed:=false
	var before:=dst.duplicate()
	for z in range(ceili(at.z-radius),floori(at.z+radius)+1):
		for x in range(ceili(at.x-radius),floori(at.x+radius)+1):
			var k:=Vector2i(x,z)
			var weight:=smoothstep(radius,0,Vector2(x-at.x,z-at.z).length())*power
			if weight<=0 or z>=19 or street(x,z)<1.1: continue
			if doc.conflict(AABB(Vector3(x-1,0,z-1),Vector3(2,1,2)))!="": continue
			var v:Vector2=before.get(k,Vector2.ZERO)
			match mode:
				"Raise": v.x=minf(18,v.x+weight)
				"Lower": v.x=maxf(-6,v.x-weight)
				"Smooth":
					var h:=0.0
					for off:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
						h+=float(before.get(k+off,Vector2.ZERO).x)
					v.x=lerpf(v.x,h*.25,weight)
				"Path": v.y=minf(1,v.y+weight)
				"Restore": v=v.move_toward(Vector2.ZERO,weight)
			if v==before.get(k,Vector2.ZERO): continue
			if v==Vector2.ZERO: dst.erase(k)
			else: dst[k]=v
			changed=true
	return changed

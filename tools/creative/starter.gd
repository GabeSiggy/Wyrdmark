extends RefCounted
## Seed templates are draft rows, never baked into the world.
var w
var rows:=[]
var boxes:={}
var rng:=RandomNumberGenerator.new()
func put(key:String,x:float,z:float,yaw:=0.0,scale_factor:=1.0,offset:=0.0) -> void:
	if not boxes.has(key):
		var obj:MeshInstance3D=w.make(key)
		boxes[key]=w.footprint(obj)
		obj.free()
	var rot:=Basis(Vector3.UP,deg_to_rad(yaw)).scaled(Vector3.ONE*scale_factor)
	var b:AABB=Transform3D(rot,Vector3.ZERO)*boxes[key]
	var pos:=Vector3(x-b.get_center().x,w.ground.height(x,z)+offset-b.position.y,z-b.get_center().z)
	var t:=Transform3D(rot,pos)
	if w.layout.conflict(t*boxes[key]).is_empty(): rows.append([key,t])

func seed(host:Node,room:bool) -> void:
	w=host
	rng.seed=793
	var land:={}
	for x in range(-43,44):
		for z in range(-36,19):
			var bend:=0.0 if room else sin(z*.21)*3
			var side:=absf(x-bend)
			var edge:=smoothstep(15 if room else 13,30,side)
			var far:=smoothstep(22,36,-z)
			var fade:=smoothstep(44,38,absf(x))*smoothstep(-37,-33,z)*smoothstep(19,15,z)
			var h:=maxf(edge,far)*(4+2*cos(z*.31+x*.17)+2*sin(x*.42))*fade
			var path:=smoothstep(3.3,1.2,side)*fade
			if h>.001 or path>.001: land[Vector2i(x,z)]=Vector2(h,path)
	w.layout.land=land
	w.ground.update_ground(land,true)
	if room:
		for ix in range(-2,3):
			for iz in range(-4,1): put("Floor / Stone",ix*4,iz*4)
		for side in [-1,1]:
			for z in [-16,-8,0]:
				put("Crown pier",side*8.0,z,0,1.4,.24)
				put("Votive bowl",side*6.1,z+1,0,1,.24)
			for z in [-16,-12,-4,0]: put("Wall / Stone",side*10.0,z,90)
			for x in [5,9]: put("Wall / Stone",side*x,-18)
			put("Still leaves",side*4,-7,0,1.4,.45)
			put("Low mist",side*5,-14,0,1.6,.32)
		put("Thorn arch",0,-18,0,1.1,.24)
		put("Thorn arch",0,2,0,1.15,.24)
		put("Oath tree",0,-25,180,1.2)
		put("Steps / Stone",0,-15,0,1,.24)
		# Leave the centre clear for construction. Two side courts frame the sightline.
		for flank in [-1, 1]:
			for z in [-10, -6]:
				put("Floor / Stone", flank*12, z)
				put("Column / Bronze", flank*13, z, 0, 0.85, 0.24)
			put("Low wall / Stone", flank*14, -8, 90)
			put("Votive bowl", flank*12, -8, 0, 1, 0.24)
	else:
		put("Thorn arch",0,-15,0,1.3)
		put("Crown pier",-5,-3)
		put("Low wall / Stone",5,-4,76)
		put("Votive bowl",4,4)
		put("Low mist",0,-13,0,2)
		put("Still leaves",-2,-10)
	for i in 86:
		var z:=rng.randf_range(-30,13)
		var side:=1 if i%2 else -1
		var x:=side*rng.randf_range(16 if room else 6,33)
		if not room: x+=sin(z*.21)*3
		put(["Copper birch","Gold birch","Autumn oak","Bare tree","Tall pine"][i%5],x,z,rng.randf_range(0,360),rng.randf_range(.84,1.72))
	for i in 34:
		var z:=rng.randf_range(3 if room else -18,12)
		var x:=(1 if i%2 else -1)*rng.randf_range(1.6,6)
		if not room: x+=sin(z*.21)*3
		put(["Leaf drift","Heather","Dry grass"][i%3],x,z,i*27.0)
	w.layout.items=rows

extends RefCounted
## Local-space wearable sculpture. Share immutable meshes across the party, never the bones.
const IRON := Color(0.15,0.24,0.26,2 + Sculpt.Stuff.IRON)
const BRASS := Color(0.72,0.45,0.21,2 + Sculpt.Stuff.BRONZE)
const GOLD := Color(0.96,0.68,0.28,2 + Sculpt.Stuff.GOLD)
const SHELL := Color(0.78,0.72,0.55,2 + Sculpt.Stuff.BONE)
const SHADE := Color(0.032,0.021,0.049,2 + Sculpt.Stuff.CLOTH)
const WINE := Color(0.39,0.065,0.15,2 + Sculpt.Stuff.CLOTH)
const HEX := Color(0.94,0.42,1.0)
static var cache: Dictionary[String, ArrayMesh] = {}
var s: Sculpt

func dress(rig: Skeleton3D, captain: bool, look: Dictionary) -> void:
	if look.get("head", &"class") == &"class":
		var hat := _fit(rig, "head", "SaltTricorn" if captain else "OracleMask", _captain if captain else _mask)
		if captain:
			hat.position = Vector3(0,.052,-.031)
			# Offset part of the head enlargement so the brim still clears the eyes.
			hat.scale = Vector3(.75,.76,.79)
			var feather := MeshInstance3D.new()
			feather.name = "ScarletPlume"
			if not cache.has("ScarletPlume"):
				s = Sculpt.new(79)
				s.floor_dark = 0.
				s.worn_edges = false
				_plume()
				cache["ScarletPlume"] = s.mesh(.32,1.5)
			feather.mesh = cache["ScarletPlume"]
			hat.add_child(feather)
			_full_beard(rig)
		else:
			var halo := _fit(rig, "chest", "CardHalo", _cards)
			halo.position = Vector3(0,0.53,0.14)
	if look.get("outfit", &"class") == &"class":
		if captain:
			_fit(rig, "pauldron_l", "ReefGuard", _guard.bind(-1.0))
			_fit(rig, "pauldron_r", "ChainGuard", _guard.bind(1.0))
		else:
			_fit(rig, "chest", "MourningMantle", _mantle)

func _full_beard(rig: Skeleton3D) -> void:
	# Widen the hanging locks below the cheeks, keeping the moustache on
	# the lip. Duplicate only the binding so the shared Knight stays intact.
	var beard := rig.find_child("beard_2",true,false) as MeshInstance3D
	if not beard or not beard.skin: return
	var skin := beard.skin.duplicate() as Skin
	for i in skin.get_bind_count():
		var joint := skin.get_bind_name(i)
		if joint==&"" and skin.get_bind_bone(i)>=0:
			joint = rig.get_bone_name(skin.get_bind_bone(i))
		if joint==&"beard":
			var root := Vector3(0,1.80,-.14)
			var stretch := Basis.from_scale(Vector3(1.46,1.18,1.13))
			var fit := Transform3D(stretch,root-stretch*root+Vector3.FORWARD*.054)
			skin.set_bind_pose(i,skin.get_bind_pose(i)*fit)
	beard.skin = skin
	for j in beard.mesh.get_surface_count():
		var hair := beard.get_active_material(j) as ShaderMaterial
		if hair:
			var salted := hair.duplicate() as ShaderMaterial
			salted.set_shader_parameter("silver",.33)
			beard.set_surface_override_material(j,salted)
	_fit(rig,"beard","BeardRings",_rings)

func _rings() -> void:
	for side: float in [-1,1]:
		var at := Vector3(.038*side,.113+side*.015,.079)
		var lock := Color(.146,.087,.053,2+Sculpt.Stuff.CLOTH)
		s.tube([Vector3(.05*side,.037,.042),at,at+Vector3.UP*.021],.018,.012,lock,9)
		for j in 7:
			var tip := at+Vector3((j-3)*.003,.041+sin(j*4.)*.011,.006*cos(j))
			s.tube([at+Vector3.UP*.011,tip],.007,.001,lock,5)
		for i in 3:
			var r := .014 if i==1 else .016
			s.cyl(r,r,.005,at+Vector3.UP*.005*i,BRASS if i==1 else GOLD,10)
		s.ball(Vector3(.004,.006,.004),at+Vector3(0,.007,.017),WINE)

func _fit(rig: Skeleton3D, bone: String, id: String, draw: Callable) -> MeshInstance3D:
	var socket := BoneAttachment3D.new()
	socket.name = id + "Socket"
	rig.add_child(socket)
	socket.bone_name = bone
	if not cache.has(id):
		s = Sculpt.new(41)
		s.floor_dark = 0.0
		s.worn_edges = false
		draw.call()
		cache[id] = s.mesh(0.32, 1.5)
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = cache[id]
	socket.add_child(mi)
	return mi

func _ring(center: Vector3, radius: float, wire: float, tint: Color, axis: Vector3 = Vector3.BACK) -> void:
	var points := []
	for j in 25:
		points.append(center + Vector3.UP.rotated(axis, TAU * j / 24) * radius)
	s.tube(points, wire, wire, tint, 5)

func _eye(center: Vector3, tint: Color) -> void:
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.025,0.007,0.009), center, tint, 0, 0)
	s.layer = Sculpt.Layer.SOLID

func _shell(at: Vector3, normal: Vector3, r: float) -> void:
	var old := s.pen
	s.pen = old * Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized())), at)
	s.cyl(r, r*0.61, r*1.37, Vector3.ZERO, SHELL, 7)
	s.cyl(r*0.43, r*0.35, r*0.07, Vector3.UP*r*1.37, SHADE, 7)
	s.pen = old

const FELT := Color(.082,.078,.092,2+Sculpt.Stuff.CLOTH)
const BINDING := Color(.145,.114,.098,2+Sculpt.Stuff.CLOTH)

func _captain() -> void:
	# Retain the old socket name for existing outfits and party previews.
	s.lathe([Vector2(.154,.072),Vector2(.148,.122),Vector2(.142,.169),
		Vector2(.137,.19),Vector2(.129,.202),Vector2(.112,.206),
		Vector2(.083,.2),Vector2(.044,.192)],Vector3.ZERO,FELT,28)
	s.cyl(.155,.151,.042,Vector3.UP*.083,SHADE,48)
	for h: float in [.086,.122]:
		_ring(Vector3.UP*h,.164-.11*h,.0024,BINDING,Vector3.UP)
	var edge := []
	var previous := []
	for i in 65:
		var a := TAU*i/64.
		var ray := Vector3(sin(a),0,-cos(a))
		var curl := pow(maxf(0.,-sin(a-.22)),3.)
		var row := []
		for j in 9:
			var t := j/8.
			var r := .115+.17*t-.086*curl*pow(t,4.)
			var rise := .084-.032*t+.014*sin(a+PI)*t+.124*curl*t*t*t
			var point := Vector3(ray.x*r,rise,ray.z*r*.9)
			row.append(point)
			if i>0 and j>0:
				s.quad(previous[j-1],previous[j],point,row[j-1],FELT)
				s.quad(row[j-1],point,previous[j],previous[j-1],FELT)
		edge.append(row.back())
		previous = row
	s.tube(edge,.004,.004,BINDING,6)
	for i in 64:
		var stitch: Vector3 = edge[i]*Vector3(.966,1,.966)+Vector3.UP*.002
		s.tube([stitch,stitch+(edge[i+1]-edge[i])*.43],.0012,.0012,BRASS,4)
	# A brass death's head over crossed blades, pinned through the ribbon.
	var pin := Vector3(0,.132,-.154)
	for side: float in [-1,1]:
		s.tube([pin+Vector3(-.033*side,-.029,.003),pin,pin+Vector3(.026*side,.022,0),pin+Vector3(.03*side,.034,.001)],.0035,.0006,GOLD,6)
		s.tube([pin+Vector3(-.028*side,-.012,0),pin+Vector3(-.016*side,-.026,0)],.002,.002,BRASS)
	s.ball(Vector3(.019,.018,.009),pin,GOLD)
	s.cyl(.011,.013,.013,pin+Vector3(0,-.021,-.001),BRASS,9)
	for side: float in [-1,1]:
		s.ball(Vector3(.0055,.005,.002),pin+Vector3(side*.008,-.002,-.008),SHADE)
	s.ball(Vector3(.0025,.003,.002),pin+Vector3(0,-.009,-.008),SHADE)


func _quill(t: float) -> Vector3:
	return Vector3(-.139-.087*t+.102*t*t*t,.089+.299*t,-.071+.126*t*t)

func _plume() -> void:
	var shaft := []
	for i in 25:
		shaft.append(_quill(i/24.))
	s.tube(shaft,.0035,.0008,WINE)
	# Overlap curved barbs and break their outline in small, irregular groups.
	for side: float in [-1,1]:
		for i in 65:
			var t := .035+i*.0145
			var width := pow(sin(PI*t),.74)*(.056+.01*side)
			width *= s.rng.randf_range(.88,1.08) if i%13!=3 else .62
			var sweep := minf(.99-t,.115+.065*cos(PI*t))
			var tint := Color(s.rng.randf_range(.43,.79),.017,.049,2+Sculpt.Stuff.CLOTH)
			var last := Vector3.ZERO
			var lower := Vector3.ZERO
			for j in 4:
				var u := j/3.
				var p := _quill(t+sweep*u)+Vector3(side*width*u,.022*u*u,.044*u*u+side*.015*u-.012*sin(PI*u))
				var q := p+Vector3(0,.013*(1.-u)+.0016,0)
				if j>0:
					s.quad(last,p,q,lower,tint)
					s.quad(lower,q,p,last,tint)
				last = p
				lower = q
	# A second, swept layer keeps the vane legible edge-on.
	for i in 36:
		var t := .09+i*.021
		var tip := _quill(t+.123)+Vector3(-.018,.015,.059)*sin(t*PI)
		var base := _quill(t)
		var middle := base.lerp(tip,.5)+Vector3(-.007,.01,0)
		var width := Vector3(0,.008,-.004)
		s.quad(base,middle,tip,middle+width,WINE)
		s.quad(middle+width,tip,middle,base,WINE)
	s.ball(Vector3(.01,.015,.012),_quill(.046),BRASS)

func _guard(side: float) -> void:
	# Overlapping spaulders. The rim rolls back under the plate instead of
	# leaving a paper edge. A shorter inner lip clears the neck.
	for tier in (3 if side<0 else 1):
		var ring := []
		var previous := []
		for row: Vector3 in [Vector3(.84,-.012,0),Vector3(1,0,0),Vector3(1.015,.009,0),Vector3(.99,.019,0),Vector3(.89,.074,0),Vector3(.68,.113,0),Vector3(.06,.135,0)]:
			ring = []
			for j in 33:
				var a := TAU*j/32
				var outer := side*sin(a)
				var x := side*(.072+.029*tier)+(.178-.018*tier)*sin(a)*row.x
				var y := -.039-.072*tier+row.y-.048*outer*row.x-.022*absf(cos(a))
				var z := -(.213-.019*tier)*cos(a)*row.x
				ring.append(Vector3(x,y,z))
				if j>0 and not previous.is_empty():
					s.quad(previous[j-1],ring[j-1],ring[j],previous[j],BRASS if row.y==.009 else IRON)
			if row.y==.019:
				for j in range(0,32,4):
					s.ball(Vector3.ONE*.008,ring[j],BRASS)
			previous = ring
		s.ball(Vector3(.033,.013,.036),Vector3(side*(.072+.029*tier),.083-.072*tier,0),IRON)
	if side<0:
		for i in 6:
			var dir := Vector3(-.5+.18*i,.8,-.34)
			_shell(Vector3(-.132+.018*i,.054+.005*i,-.082),dir,.014+.004*(i%3))
	else:
		for i in 19:
			var a := -.9+i*.139
			var base := Vector3(.072+.164*sin(a),-.04-.048*sin(a),-.202*cos(a))
			s.tube([base,base+Vector3(.011,-.049,-.012),base+Vector3(.016,-.129+.024*cos(4*a),-.024*cos(a))],.01,.005,BRASS if i%3 else WINE,7)
		for i in 7:
			var a := i*.31
			_ring(Vector3(.025+.031*i,-.046-.047*sin(a),-.211+.079*pow(i/6.0,2)),.019,.004,BRASS if i%2==0 else IRON,Vector3.BACK if i%2==0 else Vector3(.6,0,.8))

func _mask() -> void:
	# Dark veil beneath a tapered, hammered funeral mask.
	s.ball(Vector3(0.148,0.195,0.154), Vector3(0,0.009,0), SHADE)
	var rows := [[-0.143,0.024,0.135],[-0.084,0.085,0.16],[0.014,0.119,0.174],[0.093,0.113,0.152],[0.145,0.057,0.112]]
	var prev: Array[Vector3] = []
	for row in rows:
		var band: Array[Vector3] = []
		for j in 13:
			var a := (j - 6) * PI/14.0
			var p := Vector3(row[1]*sin(a),row[0],-row[2]*cos(a)-0.019)
			if j > 0 and not prev.is_empty():
				s.quad(prev[j-1],band[j-1],p,prev[j],GOLD)
			band.append(p)
		prev = band
	for side: float in [-1,1]:
		s.ball(Vector3(0.05,0.019,0.015),Vector3(side*0.046,0.014,-0.182),SHADE,0,1,Vector3(0,-side*24,side*11))
		_eye(Vector3(side*0.043,0.014,-0.196),HEX)
		s.tube([Vector3(side*0.048,-0.01,-0.187),Vector3(side*0.041,-0.095,-0.164)],0.005,0.001,SHADE)
		s.tube([Vector3(side*0.117,0.053,-0.046),Vector3(side*0.159,-0.135,-0.055),Vector3(side*0.224,-0.41,0.095)],0.051,0.024,WINE)
		_ring(Vector3(side*0.128,-0.062,-0.112),0.043,0.006,GOLD)
	s.tube([Vector3(0,0.067,-0.17),Vector3(0,-0.042,-0.212)],0.009,0.019,GOLD)
	s.box(Vector3(0.039,0.039,0.015),Vector3(0,0.085,-0.181),WINE,Vector3(0,0,45))

func _cards() -> void:
	_ring(Vector3.ZERO,0.34,0.009,GOLD)
	_ring(Vector3.ZERO,0.305,0.004,BRASS)
	for i in range(-3,4):
		s.pen = Transform3D(Basis(Vector3.BACK,i*0.51),Vector3.ZERO)
		var center := Vector3.UP * (0.443 if i % 2 == 0 else 0.41)
		s.box(Vector3(0.145,0.222,0.014),center,GOLD)
		s.box(Vector3(0.125,0.201,0.017),center,WINE if i % 2 == 0 else SHADE)
		s.box(Vector3(0.068,0.068,0.02),center,GOLD,Vector3(0,0,45))
		s.layer = Sculpt.Layer.GLOW
		s.box(Vector3(0.035,0.035,0.024),center,HEX,Vector3(0,0,45))
		for sign_y: float in [-1,1]:
			s.ball(Vector3.ONE*0.012,center+Vector3.UP*sign_y*0.075,HEX,0,0)
		s.layer = Sculpt.Layer.SOLID

func _mantle() -> void:
	for side: float in [-1,1]:
		for i in 4:
			var p := Vector3(side*(0.145+i*0.047),0.28-0.03*i,-0.008)
			s.ball(Vector3(0.13,0.064,0.196-i*0.012),p,WINE,0.018,1,Vector3(0,0,side*(18+7*i)))
			s.tube([Vector3(0,0.16-i*0.043,-0.238),p+Vector3(0,0,-0.192),p+Vector3(side*0.09,0.064,0)],0.009,0.004,GOLD)
		s.tube([Vector3(side*0.11,0.26,-0.17),Vector3(side*0.17,0.04,-0.19),Vector3(side*0.08,-0.24,-0.213)],0.047,0.023,WINE)
	_ring(Vector3(0,0.118,-0.253),0.065,0.009,GOLD)
	s.layer = Sculpt.Layer.GLOW
	s.box(Vector3(0.055,0.055,0.027), Vector3(0,0.118,-0.25), HEX, Vector3(0,0,45))

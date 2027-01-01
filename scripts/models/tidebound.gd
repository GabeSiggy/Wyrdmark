extends RefCounted
## Local-space wearable sculpture. Share immutable meshes across the party, never the bones.
const IRON := Color(0.15,0.24,0.26,2 + Sculpt.Stuff.IRON)
const BRASS := Color(0.72,0.45,0.21,2 + Sculpt.Stuff.BRONZE)
const GOLD := Color(0.96,0.68,0.28,2 + Sculpt.Stuff.GOLD)
const SHELL := Color(0.78,0.72,0.55,2 + Sculpt.Stuff.BONE)
const SHADE := Color(0.032,0.021,0.049,2 + Sculpt.Stuff.CLOTH)
const WINE := Color(0.39,0.065,0.15,2 + Sculpt.Stuff.CLOTH)
const SEA := Color(0.15,0.98,0.84)
const HEX := Color(0.94,0.42,1.0)
static var cache: Dictionary[String, ArrayMesh] = {}
var s: Sculpt

func dress(rig: Skeleton3D, captain: bool, look: Dictionary, weapon: WeaponFx) -> void:
	if look.get("head", &"class") == &"class":
		_fit(rig, "head", "SaltTricorn" if captain else "OracleMask", _captain if captain else _mask)
		if not captain:
			var halo := _fit(rig, "chest", "CardHalo", _cards)
			halo.position = Vector3(0,0.53,0.14)
	if look.get("outfit", &"class") == &"class":
		if captain:
			_fit(rig, "pauldron_l", "ReefGuard", _guard.bind(-1.0))
			_fit(rig, "pauldron_r", "ChainGuard", _guard.bind(1.0))
		else:
			_fit(rig, "chest", "MourningMantle", _mantle)
	if captain and look.get("weapon", &"class") == &"class":
		var anchor := _fit(rig, "weapon", "DredgeAnchor", _anchor)
		for i in 3:
			var jewel := MeshInstance3D.new()
			jewel.mesh = CharacterModel.box(Vector3(0.126,0.075,0.075))
			jewel.position.y = 0.62 + 0.17*i
			jewel.rotation.x = PI/4
			var mat := StandardMaterial3D.new()
			mat.resource_name = "Slate%d" % (i+1)
			weapon.take(mat)
			jewel.material_override = mat
			anchor.add_child(jewel)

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

func _captain() -> void:
	# Fold the brim into three raised points around a weathered crown.
	s.ball(Vector3(0.164,0.132,0.179), Vector3(0,0.139,0), IRON)
	var edge := []
	var last := Vector3.ZERO
	var inner := Vector3.ZERO
	for i in 49:
		var a := TAU * i / 48
		var ray := Vector3(sin(a),0,-cos(a))
		var tip := 0.5 + 0.5*cos(3*a)
		var brim := ray * (0.21 + 0.148*tip) + Vector3.UP*(0.244 - 0.116*tip)
		var base := ray * 0.105 + Vector3.UP*0.072
		if i > 0:
			s.quad(inner,last,brim,base,IRON)
			s.quad(base,brim,last,inner,IRON)
		edge.append(brim)
		last = brim
		inner = base
	s.tube(edge,.008,.008,BRASS,8)
	for i in 3:
		s.cyl(.159,.162,.018,Vector3.UP*(.119+.016*i),WINE,28)
	for i in 11:
		var a := i*.17
		s.tube([Vector3(-.12,.156,.03),Vector3(-.198,.22+.024*sin(a),.084),Vector3(-.234-.054*cos(a),.277+.059*sin(a),.155+.011*i)],.009,.001,WINE if i%3 else BRASS,6)
	s.ball(Vector3(0.123,0.157,0.138),Vector3(0,-0.019,0),IRON)
	for side: float in [-1,1]:
		# A broken brass brow and cheek plates frame the drowned face.
		s.tube([Vector3(0,.021,-.152),Vector3(.064*side,.047,-.131),Vector3(.119*side,.026,-.070)],.013,.006,BRASS,9)
		s.tube([Vector3(.013*side,-.031,-.145),Vector3(.075*side,-.013,-.122),Vector3(.115*side,-.051,-.057)],.010,.018,IRON,8)
		var eye := Vector3(.049*side,.009,-.132)
		_eye(eye,SEA)
		# Recessed pupil and a salt-polished rim under the tricorn.
		s.ball(Vector3(.005,.006,.003),eye+Vector3.FORWARD*.009,SHADE)
		s.tube([Vector3(.023*side,.005,-.141),Vector3(.053*side,-.003,-.136),Vector3(.081*side,.011,-.114)],.003,.001,GOLD,7)
		s.tube([Vector3(.011*side,.024,-.152),Vector3(.017*side,-.022,-.148),Vector3(.036*side,-.046,-.137)],.004,.002,BRASS,7)
		for i in 4:
			var start := Vector3(side*(0.019+0.022*i),-0.054,-0.123+0.009*i)
			var bend := start+Vector3(.014*side,-.095,-.044)
			s.tube([start,bend,start+Vector3(-.027*side,-.208+.024*i,-.026),start+Vector3(.012*side,-.255+.034*i,.011)],.023,.003,IRON,10)
			if i%2==0:
				s.cyl(.021,.019,.014,bend,BRASS,10)
	s.tube([Vector3(0,.044,-.132),Vector3(0,-.026,-.164),Vector3(0,-.049,-.155)],.016,.022,IRON,7)
	for i in 9:
		var x := -.142+.018*i
		_shell(Vector3(x,.15+.009*sin(i*2.4),-.168+.046*absf(x/.15)),Vector3(.16*sin(i),.29,-1),s.rng.randf_range(.007,.017))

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

func _anchor() -> void:
	s.cyl(0.043,0.07,1.69,Vector3(0,-0.32,0),IRON,9)
	_ring(Vector3(0,-0.42,0),0.106,0.026,BRASS,Vector3.RIGHT)
	s.box(Vector3(0.096,0.1,0.74), Vector3(0,0.39,0),BRASS)
	for i in 9:
		s.cyl(0.054,0.054,0.032,Vector3(0,-0.235 + i*0.051,0),BRASS,8)
	for side: float in [-1,1]:
		var tip := Vector3(0,0.92,side*0.46)
		s.tube([Vector3(0,1.33,0),Vector3(0,1.29,side*0.19),Vector3(0,1.16,side*0.36),tip],0.081,0.04,IRON,6)
		s.cyl(0.132,0.003,0.29,tip+Vector3.UP*0.12,BRASS,6,Vector3(180+side*23,0,0))
		s.ball(Vector3.ONE*0.076,Vector3(0,0.39,side*0.37),IRON)
		_ring(Vector3(side*0.083,1.28,0),0.096,0.018,BRASS,Vector3.RIGHT)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.1,0.067,0.067),Vector3(0,1.28,0),SEA)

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

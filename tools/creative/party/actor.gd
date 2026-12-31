extends "../widow/spider.gd"

signal broken
var kind := 0
var enabled := true

func enable(on: bool) -> void:
	if is_dead: return
	enabled = on
	visible = on
	collision_layer = 2 if on else 0
	if on and not is_in_group("enemies"):
		add_to_group("enemies")
		health = max_health
	elif not on and is_in_group("enemies"):
		remove_from_group("enemies")
		set_targeted(false)
		dots.clear()
		auras.clear()

func take_hit(hit: HitInfo) -> void:
	if enabled: super.take_hit(hit)

func _die() -> void:
	if knot:
		health = max_health
		enable(false)
		broken.emit()
	else:
		super._die()

func _physics_process(dt: float) -> void:
	if not is_puppet() or is_dead: return
	global_position = global_position.lerp(net_target_pos,minf(1.,12.*dt))
	rotation.y = lerp_angle(rotation.y,net_target_yaw,minf(1.,12.*dt))

func _build_body() -> void:
	if kind == 0:
		super._build_body()
		return
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = body_height
	shape.shape = capsule
	shape.position.y = body_height*.5
	add_child(shape)
	add_child(shell)
	_build_name_label()
	var s := Sculpt.new(107+kind)
	var bark := Color("57332a")
	var ivory := Color("dcc698")
	var gold := Color("b76e32")
	s.stuff = Sculpt.Stuff.BARK
	if knot:
		var glow := Color("ffac49")
		if kind == 2:
			s.tube([Vector3.ZERO,Vector3.UP*1.9],.085,.04,gold,8)
			# A single gilded feather with a split tail, readable from either side.
			var root := Vector3.UP*1.7
			s.tube([root-Vector3.RIGHT*.84,root,root+Vector3(1,.24,0)],.058,.018,gold,8)
			for i in 9:
				var t := i/9.
				var shaft := root+Vector3(t,.24*t,0)
				for side in [-1.,1.]:
					s.tube([shaft,shaft+Vector3(-.21,side*.28*(1.-t)+.04,0)],.063,.015,ivory,7)
			for side in [-1.,1.]:
				s.tube([root-Vector3.RIGHT*.5,root+Vector3(-.91,side*.24,0)],.09,.022,gold,7)
		elif kind == 3:
			for j in 8:
				var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/8)
				s.tube([v*.66,v*.42+Vector3.UP*1.3],.23,.13,bark,7)
			glow = Color("ff511e")
		else:
			for j in 7:
				var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)
				s.tube([v*.52,v*.24+Vector3.UP*.84,v*.79+Vector3.UP*(1.35+.4*sin(j))],.16,.012,bark if kind == 1 else ivory,7)
				s.tube([v*.24+Vector3.UP*.84,v*.18+Vector3.UP*1.8],.07,.01,gold,5)
		Scenery.halo(shell,Vector3.UP*1.25,glow,.71,.84)
	elif kind == 1:
		s.ball(Vector3(.86,.94,1.78),Vector3(0,2,0),bark,.06,3)
		s.tube([Vector3(0,2,-1),Vector3(0,3.4,-1.75)],.83,.45,bark,12)
		s.ball(Vector3(.5,.48,.86),Vector3(0,3.4,-2.1),ivory,.07,2)
		for side in [-1.,1.]:
			CourtProps.antler(s,Vector3(side*.28,3.7,-1.85),side,1.8)
			for z in [-1.,1.]:
				s.tube([Vector3(side*.54,2,z),Vector3(side*.64,.89,z+.26),Vector3(side*.65,0,z)],.36,.12,bark,9)
	elif kind == 3:
		for i in 17:
			var v := Vector3(cos(i*TAU/17),0,sin(i*TAU/17))
			s.tube([v*2.7,v*1.4+Vector3.UP,v+Vector3.UP*3,v*1.8+Vector3.UP*s.rng.randf_range(4.,6.)],.49,.1,bark,9)
			s.tube([v+Vector3.UP*3,v*2.6+Vector3.UP*4,v*3+Vector3.UP*5],.32,.02,gold,7)
		for i in 7:
			Scenery.halo(shell,Vector3(0,1+i*.48,-1.18),Color("ff641a"),.91,.92)
	else:
		var robe := Color("295257") if kind == 2 else Color("732f21")
		s.stuff = Sculpt.Stuff.CLOTH
		s.tube([Vector3.ZERO,Vector3.UP*1.45,Vector3.UP*2.07],.87,.33,robe,16)
		s.ball(Vector3(.43,.53,.44),Vector3.UP*2.4,robe,.05,3)
		s.ball(Vector3(.31,.36,.26),Vector3(0,2.38,-.26),Color("20171b"))
		for side in [-1.,1.]:
			s.tube([Vector3(0,1.88,0),Vector3(side*.65,1.63,0),Vector3(side,1.36,-.54)],.34,.15,robe,10)
			Scenery.halo(shell,Vector3(side*.12,2.42,-.52),Color("ffd577"),.18,1.6)
			for j in 9:
				var v := Vector3(side*(1.25+j*.18),2.2+j*.22,.56)
				s.tube([Vector3(0,1.7,.28),v-Vector3.UP*.7,v],.18,.01,ivory if kind == 2 else bark,7)
		s.tube([Vector3(1,0,-.54),Vector3(1,3.3,-.54),Vector3(.48,3.68,-.54),Vector3(-.4,3.41,-.54)],.09,.02,gold,8)
	s.commit(shell)

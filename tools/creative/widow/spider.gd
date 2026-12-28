extends EnemyBase
## The shell is the hit volume. Legs can sweep across the floor without blocking movement.
var knot := false
var hanging := false
var moving := false
var gait := 0.0
var shell := Node3D.new()
var limbs: Array[Node3D] = []

func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var hitbox := CapsuleShape3D.new()
	hitbox.radius = body_radius
	hitbox.height = body_height
	shape.shape = hitbox
	shape.position.y = body_height*.5
	add_child(shape)
	add_child(shell)
	_build_name_label()
	var s := Sculpt.new(74)
	var pale := Color("cfb894")
	var ash := Color("443438")
	var amber := Color("ca7034")
	if knot:
		s.stuff = Sculpt.Stuff.ROPE
		for i in 18:
			var a := i*TAU/18
			var v := Vector3(cos(a),0,sin(a))
			s.tube([v*.48,Vector3.UP*.6+v*.18,Vector3.UP+v*.53,Vector3.UP*1.5+v*.04],.073,.035,pale,6)
		s.commit(shell)
		Scenery.halo(shell,Vector3.UP,Color("ffaf43"),1.1,1.)
		return
	s.stuff = Sculpt.Stuff.BARK
	s.ball(Vector3(.9,.88,1.24),Vector3(0,1.48,.94),ash,.05,3)
	s.ball(Vector3(.82,.64,.88),Vector3(0,1.25,-.56),Color("332730"),.035,3)
	s.stuff = Sculpt.Stuff.BONE
	for side in [-1.,1.]:
		for i in 8:
			var z := -.05+i*.26
			var y := 1.52+.8*sqrt(maxf(0,1.-pow((z-.92)/1.3,2)))
			s.tube([Vector3(0,y,z),Vector3(.44*side,y-.09,z+.12),Vector3(.8*side,y-.48,z+.18)],.13,.03,s.vary(pale,.13),7)
		s.tube([Vector3(.35*side,1.2,-1.),Vector3(.42*side,.81,-1.53),Vector3(.18*side,.52,-1.68)],.19,.015,pale,9)
		for j in 4:
			var eye := Vector3(side*(.12+j*.13),1.35+.16*sin(j),-1.44+j*.055)
			s.ball(Vector3.ONE*.11,eye,amber,0,1)
			Scenery.halo(shell,eye,Color("ff7d21"),.24,1.6)
		for i in 4:
			var limb := Node3D.new()
			shell.add_child(limb)
			limbs.append(limb)
			limb.position = Vector3(.48*side,1.24,-.87+i*.48)
			var leg := Sculpt.new(i+19)
			var bend := Vector3(side*(1.15+.33*sin(i)),1.25+.32*cos(i),.48*(i-1.5))
			var tip := Vector3(side*(1.83+.79*sin(i)), -1.23,(i-1.5)*1.32)
			leg.stuff = Sculpt.Stuff.BARK
			leg.tube([Vector3.ZERO,bend],.21,.12,ash,9)
			leg.ball(Vector3.ONE*.19,bend,amber,.1,1)
			var shin := bend.lerp(tip,.62)+Vector3(.21*side,0,0)
			leg.stuff = Sculpt.Stuff.BONE
			leg.tube([bend,shin],.14,.075,pale,8)
			leg.tube([shin,tip],.094,.01,ash,8)
			for j in 5:
				var point := bend.lerp(shin,j/5.)
				leg.tube([point,point+Vector3(side*.23,.17,.08)],.068,.008,ash,5)
			leg.commit(limb)
	s.commit(shell)

func _physics_process(_dt: float) -> void:
	pass # The trial directs charges and suspension explicitly.

func take_hit(hit: HitInfo) -> void:
	if not hanging: super.take_hit(hit)

func _process(dt: float) -> void:
	if is_dead: return
	if not hanging: super._process(dt)
	if knot: return
	gait += dt*(10. if moving else 1.7)
	shell.position.y = (2.4 if shell.rotation.z > 3. else 0.) + sin(gait)*.054
	for i in limbs.size():
		var phase := gait+PI*(i%2)+.38*i
		limbs[i].rotation.x = sin(phase)*(.25 if moving else .025)
		limbs[i].rotation.z = (-1. if i<4 else 1.)*(.61 if hanging else maxf(0,sin(phase))*(.35 if moving else .03))

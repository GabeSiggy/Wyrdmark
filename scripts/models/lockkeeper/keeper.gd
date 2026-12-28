extends CharacterModel

const Carve = preload("carve.gd")
const ARM := 2.34
const BIT := Vector3(0,-1.31,-6.565)
const REST := Vector3(.43,4.24,-2.78)
var trunk := Node3D.new()
var skirt := Node3D.new()
var head := Node3D.new()
var key := Node3D.new()
var legs:Array[Node3D]=[]
var upper:Array[Node3D]=[]
var lower:Array[Node3D]=[]
var hands:Array[Node3D]=[]
var recovery := 0.0
var progress := 0.0
var destination := Vector3(0,2.6,-10)
var gallery := false
var lateral := false
var handle_height := 0.0
var half_arc := 0.0
var extension := 0.0
const DRAW := .75
const COLLAR_RADIUS := .32
var edge_sign := -1.0 if "--reverse-edge" in OS.get_cmdline_user_args() else 1.0
var held := false
var fall := 0.0
var bend := 0.0
var swipe := 0.0

func build() -> CharacterModel:
	var kit := Carve.new()
	body_material = mat(Color("66736f"))
	top = 9
	add_child(trunk)
	add_child(skirt)
	kit.torso(trunk,skirt)
	trunk.add_child(head)
	kit.face(head)
	add_child(key)
	kit.key(key)
	for side in [1,-1]:
		for group in [legs,upper,lower,hands]:
			var node := Node3D.new()
			group.append(node)
			add_child(node)
		kit.leg(legs.back(),side)
		kit.arm(upper.back(),false)
		kit.arm(lower.back(),true)
		kit.hand(hands.back(),side)
	pose_at(0)
	return self

# Keep the ring and all three teeth in a single rigid transform. The leading
# lower corner of the outer tooth is the same point the contact test uses.
func path(t:float) -> Transform3D:
	var grip := REST
	var yaw := 1.35
	var pitch := -.29
	var roll := 0.0
	if lateral:
		# Roll about the local shaft. The front of the key travels along +X.
		# Lift before extending. Rotate the whole reach about the planted foot.
		var up:=smoothstep(.12,.49,t)
		var out:=smoothstep(.44,.7,t)
		var across:=smoothstep(DRAW,1,t)
		var arc:=lerpf(half_arc,-half_arc,across)
		var lever:=Basis(Vector3.UP,arc)
		pitch=lerpf(pitch,0.0,up)
		roll=edge_sign*PI*.5*smoothstep(.23,.58,t)
		yaw=lerpf(yaw,arc,out)
		grip.y=lerpf(grip.y,handle_height+1.28,up)
		grip=grip.lerp(lever*Vector3(0,handle_height,-extension),out)
	elif gallery:
		var plant := smoothstep(0,.26,t)
		var lift := smoothstep(.24,.73,t)
		var strike := smoothstep(.75,1,t)
		grip += Vector3(.25,-.57,0)*plant
		grip = grip.lerp(Vector3(1.32,9.26,-3.21),lift)
		yaw = lerpf(yaw,.35,lift)
		pitch = lerpf(pitch,.91,lift)
		var final := Basis(Vector3.UP,.31)*Basis(Vector3.RIGHT,-.48)
		grip = grip.lerp(destination-final*BIT,strike)
		pitch = lerpf(pitch,-.48,strike)
		yaw = lerpf(yaw,.31,strike)
	else:
		var coil := smoothstep(0,.7,t)
		var swing := smoothstep(.76,1,t)
		grip += Vector3(.52,.57,-.18)*coil
		grip = grip.lerp(Vector3(.14,3.8,-3.57),swing)
		yaw += .31*coil-2.61*swing
		pitch = lerpf(pitch,-.22,swing)
	return Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),grip)

func pose_at(t:float) -> void:
	progress=t
	var plant := smoothstep(0,.26,t)
	var lift := smoothstep(.24,.73,t)
	var hit := smoothstep(.75,1,t)
	var lean := (.41*plant-.49*lift+.54*hit) if gallery else .23*plant
	var turn := (.37*plant-.46*lift) if gallery else (.61*plant-1.31*hit)
	if lateral:
		turn=half_arc*(smoothstep(.18,.68,t)-2*smoothstep(DRAW,1,t))
		lean=.18*smoothstep(.21,.67,t)
	trunk.position = Vector3(0,4.22+.05*sin(_time*2)-.28*plant+.26*lift-.7*bend,0)
	trunk.rotation = Vector3(-.16-lean-bend*.65,turn-.36*swipe,.025)
	skirt.position = trunk.position
	skirt.rotation = trunk.rotation * .18
	head.position=Vector3(.04,3.69,-1.04)
	head.rotation=Vector3(.15+lean*.46,-turn*.65,.045*sin(_time))
	key.transform = path(t)
	key.position += Vector3(0,-.67*bend,-.65*swipe)
	solve_arms()

func solve_arms() -> void:
	var plant:=smoothstep(0,.26,progress)
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var step := sin(_walk)*side
		legs[i].position=Vector3(side,4.22+maxf(step,0)*.32,-.255*side*plant)
		legs[i].rotation=Vector3(.24*step,-.15*side,.054*side)
		var shoulder := trunk.transform*Vector3(1.91*side,2.83,0)
		var palm := key.transform*(Vector3.BACK*(.52 if i==0 else -.85))
		hands[i].transform=Transform3D(key.basis,palm)
		var axis := palm-shoulder
		var pole := Vector3(side,-.7,.63).slide(axis.normalized()).normalized()
		var elbow := shoulder.lerp(palm,.5)+pole*sqrt(maxf(.012,ARM*ARM-axis.length_squared()*.25))
		_segment(upper[i],shoulder,elbow)
		_segment(lower[i],elbow,palm)

func _segment(limb_node:Node3D,a:Vector3,b:Vector3) -> void:
	var axis := b-a
	limb_node.transform = Transform3D(Basis(Quaternion(Vector3.DOWN,axis.normalized())).scaled_local(Vector3(1,axis.length()/ARM,1)),a)

func _process(delta:float) -> void:
	_time+=delta
	if fall>0:
		fall=minf(1,fall+delta*.75)
		rotation.x=-1.46*smoothstep(0,1,fall)
		return
	var moving := host is CharacterBody3D and (host as CharacterBody3D).velocity.length()>.4
	if moving and not held:
		_walk+=delta*3.1
	else:
		_walk=lerp_angle(_walk,0,minf(1,delta*7))
	bend=move_toward(bend,1.0 if current_pose in [&"plug",&"dragged"] else 0.0,delta*2)
	swipe=move_toward(swipe,0,delta*3)
	if held: return
	if recovery>0:
		recovery=maxf(0,recovery-delta)
		if lateral and progress>=.999:
			# Retract high and close, so the backswing cannot be mistaken for a hit.
			var end_pose:=path(1)
			var tuck:=Transform3D(Basis(Vector3.RIGHT,.43),Vector3(.5,7.6,-3.15))
			var r:=1.0-recovery/.96
			pose_at(1.0-smoothstep(.0,.95,r))
			key.transform=end_pose.interpolate_with(tuck,smoothstep(.0,.49,r)).interpolate_with(path(0),smoothstep(.5,1.0,r))
			solve_arms()
			progress=1
		else:
			pose_at(minf(progress,smoothstep(0,.82,recovery)))
	else:
		pose_at(0)

func play_tell(id:StringName,info:Dictionary={}) -> bool:
	match id:
		&"windup_key":
			held=true
			current_pose=id
			_sound("boss_windup")
		&"sweep_key":
			held=false
			recovery=.96
			current_pose=&"rest"
			_sound("slam")
		&"plug":
			current_pose=id if info.has("seconds") else &"rest"
		&"dragged":
			cancel_tells()
			current_pose=id
			get_tree().create_timer(info.get("seconds",1.0)).timeout.connect(_stand)
		&"melee_swing":
			swipe=1
		_:
			return super.play_tell(id,info)
	return true

func _stand() -> void:
	if current_pose==&"dragged": current_pose=&"rest"

func cancel_tells() -> void:
	held=false
	current_pose=&"rest"
	recovery=.5

func fall_down() -> float:
	cancel_tells()
	fall=.001
	return 3.0

func get_up() -> void:
	fall=0
	rotation=Vector3.ZERO
	cancel_tells()

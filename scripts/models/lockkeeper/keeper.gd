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
var clean_return := false
var progress := 0.0
var destination := Vector3(0,2.6,-10)
var gallery := false
var lateral := false
var handle_height := 0.0
var half_arc := 0.0
var extension := 0.0
const DRAW := .75
const RETURN_TIME := .96
const COLLAR_RADIUS := .32
var edge_sign := -1.0 if "--reverse-edge" in OS.get_cmdline_user_args() else 1.0
var held := false
var guest_elapsed := -1.0
var guest_cast := 0.0
var guest_travel := 0.0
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

func key_phase(seconds: float, cast: float, travel: float) -> float:
	var t := minf(1.0, seconds / cast)
	if lateral:
		var swing := clampf((seconds - cast) / travel, 0, 1)
		t = t * DRAW + swing * (1 - DRAW)
	return t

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
	_pose_body(lean,turn,.28*plant-.26*lift)
	key.transform = path(t)
	key.position += Vector3(0,-.67*bend,-.65*swipe)
	solve_arms()

func _pose_body(lean:float, turn:float, drop:float) -> void:
	trunk.position = Vector3(0,4.22+.05*sin(_time*2)-drop-.7*bend,0)
	trunk.rotation = Vector3(-.16-lean-bend*.65,turn-.36*swipe,.025)
	skirt.position = trunk.position
	skirt.rotation = trunk.rotation * .18
	head.position=Vector3(.04,3.69,-1.04)
	head.rotation=Vector3(.15+lean*.46,-turn*.65,.045*sin(_time))

func solve_arms(stance:=1.0) -> void:
	var plant:=smoothstep(0,.26,progress)*stance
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
	if held and guest_elapsed >= 0:
		guest_elapsed += delta
		pose_at(key_phase(guest_elapsed, guest_cast, guest_travel))
	if held: return
	if recovery>0:
		recovery=maxf(0,recovery-delta)
		if clean_return:
			_recover_gallery(1.0-recovery/RETURN_TIME)
		else:
			pose_at(minf(progress,smoothstep(0,.82,recovery)))
	else:
		pose_at(0)

# Unload the shoulders before the heavy bit settles. Never replay the tell.
func _recover_gallery(r:float) -> void:
	var settle:=smoothstep(.04,.94,r)
	var weight:=1.0-settle
	var lean:=(.18 if lateral else .46)*weight
	var turn:=(-half_arc if lateral else -.09)*weight
	_pose_body(lean,turn,.02*weight)

	# First lift off the deck, then turn inboard. Keep the slice flat until raised.
	var start:=path(1.0).origin
	var u:=smoothstep(0,1,r)
	var grip:=start.bezier_interpolate(start+Vector3.UP*1.95,Vector3(.65,6.55,-2.35),REST,u)
	var yaw:=lerpf(-half_arc if lateral else .31,1.35,smoothstep(.15,.96,r))
	var pitch:=lerpf(0.0 if lateral else -.48,.19,smoothstep(0,.48,r))
	pitch=lerpf(pitch,-.29,smoothstep(.48,1,r))
	var roll:=edge_sign*PI*.5*(1-smoothstep(.24,.83,r)) if lateral else 0.0
	key.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),grip)
	solve_arms(weight)

func play_tell(id:StringName,info:Dictionary={}) -> bool:
	match id:
		&"windup_key":
			if Net.is_client() and info.has("travel"):
				gallery = info.gallery
				lateral = info.lateral
				destination = info.destination
				handle_height = info.height
				half_arc = info.arc
				extension = info.extension
				edge_sign = info.edge
				guest_cast = maxf(0.001, info.seconds)
				guest_travel = maxf(0.001, info.travel)
				guest_elapsed = 0.0
				pose_at(0)
			held=true
			current_pose=id
			_sound("boss_windup")
		&"sweep_key":
			if guest_elapsed >= 0:
				# A rail can stop the host before the end of the arc.
				pose_at(info.get("end_phase", progress))
				guest_elapsed = -1.0
			held=false
			clean_return=gallery and progress>=1.0
			recovery=RETURN_TIME
			current_pose=&"rest"
			_sound("slam")
		&"cancel_key":
			cancel_tells()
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
	clean_return=false
	recovery=.5
	guest_elapsed = -1.0

func fall_down() -> float:
	cancel_tells()
	fall=.001
	return 3.0

func get_up() -> void:
	fall=0
	rotation=Vector3.ZERO
	cancel_tells()

extends CharacterModel

const Wake:=preload("undertow.gd")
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
var channel:=false
var shins:Array[Node3D]=[]
var boots:Array[Node3D]=[]
const KNEE:=Vector3(0,-2,-.2)
const ANKLE:=Vector3(0,-3.87,0)
var down_time:=0.0
var down_left:=0.0
var kneel:=0.0
var landed:=false
var raised_guard:=0.0
var north_space:=INF
var north_angle:=0.0
var rail_weight := 0.0
var contact_pitch := -.48
var contact_yaw := .31
var reach := 0.0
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
		if channel:
			var shin:=Node3D.new()
			var boot:=Node3D.new()
			legs.back().add_child(shin)
			shin.add_child(boot)
			shins.append(shin)
			boots.append(boot)
			kit.folding_leg(legs.back(),shin,boot,side)
		else:
			kit.leg(legs.back(),side)
		kit.arm(upper.back(),false)
		kit.arm(lower.back(),true)
		kit.hand(hands.back(),side)
	pose_at(0)
	return self

# Keep the ring and all three teeth in a single rigid transform. The leading
# lower corner of the outer tooth is the same point the contact test uses.
func path(t:float) -> Transform3D:
	var grip := REST.lerp(Vector3(.43,5.47,-2.0),raised_guard)
	var yaw := 1.35
	var pitch := lerpf(-.29,-.025,raised_guard)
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
		roll=edge_sign*PI*.5*smoothstep(.02 if channel else .23,.58,t)
		if channel: grip.x-=.86*smoothstep(0,.24,t)
		yaw=lerpf(yaw,arc,out)
		grip.y=lerpf(grip.y,handle_height+1.28,up)
		# Draw the grip in as the tip approaches the north wall. The
		# reach returns as the blade crosses the open part of the deck.
		var length:=extension
		if channel:
			var toward:=sin(arc+north_angle)
			if toward>.01: length=clampf(north_space/toward-7.12,0.0,extension)
		grip=grip.lerp(lever*Vector3(0,handle_height,-length),out)
	elif gallery:
		var plant := smoothstep(0,.26,t)
		var lift := smoothstep(.24,.73,t)
		var strike := smoothstep(.75,1,t)
		grip += Vector3(.25,.94 if channel else -.57,0)*plant
		grip = grip.lerp(Vector3(1.32,9.26,-3.21),lift)
		yaw = lerpf(yaw,.35,lift)
		pitch = lerpf(pitch,.91,lift)
		var final := Basis(Vector3.UP,contact_yaw)*Basis(Vector3.RIGHT,contact_pitch)
		grip = grip.lerp(destination-final*BIT,strike)
		pitch = lerpf(pitch,contact_pitch,strike)
		yaw = lerpf(yaw,contact_yaw,strike)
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
	if gallery and channel:
		lean=-.08*plant+.54*hit
		turn=-.09*plant
	if lateral:
		turn=half_arc*(smoothstep(.0 if channel else .18,.68,t)-2*smoothstep(DRAW,1,t))
		lean=.18*smoothstep(.21,.67,t)
	reach=rail_weight*hit if gallery and not lateral else 0.0
	var drop:=.28*plant-.26*lift
	if channel and gallery and not lateral: drop=.02*plant
	_pose_body(lean,turn,drop)
	key.transform = path(t)
	key.position += Vector3(0,-.67*bend,-.65*swipe)
	solve_arms()

func _pose_body(lean:float, turn:float, drop:float) -> void:
	trunk.position = Vector3(0,4.22+.05*sin(_time*2)-drop-.7*bend,-1.22*reach)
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
		legs[i].position=Vector3(side,4.22+maxf(step,0)*.32,-.255*side*plant-1.22*reach)
		legs[i].rotation=Vector3(.24*step-.32*reach,-.15*side,.054*side)
		var shoulder := trunk.transform*Vector3(1.91*side,2.83,-.45*reach)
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

# Rotate the calf and foot about their actual joints. Compute the pelvis
# height from the ankle so the toe stays above the floor throughout the fold.
func _fold(amount:float) -> void:
	var thigh:=.46*amount
	var shin:=-1.72*amount
	var foot:=-.46*amount
	var knee_offset:=KNEE.rotated(Vector3.RIGHT,thigh)
	var ankle_offset:=(ANKLE-KNEE).rotated(Vector3.RIGHT,shin)
	var sole:=maxf(.36,.35-1.24*sin(foot))
	var hip:=maxf(.56-knee_offset.y,sole-knee_offset.y-ankle_offset.y)
	var shift:=.36*amount
	var settle:=sin(_time*3.1)*.024*amount
	trunk.position=trunk.position.lerp(Vector3(0,hip,shift),minf(1,amount*4))
	trunk.rotation.x=lerpf(trunk.rotation.x,-.92+settle,amount)
	head.rotation.x=lerpf(head.rotation.x,.57+settle,amount)
	skirt.position=trunk.position
	skirt.rotation.x=lerpf(skirt.rotation.x,.045,amount)
	# Brace the tooth tips on the stone, away from the folded legs.
	var brace:=Transform3D(Basis(Vector3.UP,1.54),Vector3(.35,1.34,-2.81))
	key.transform=key.transform.interpolate_with(brace,amount)
	solve_arms()
	for i in 2:
		var side:=1.0 if i==0 else -1.0
		legs[i].position=Vector3(side,hip,shift)
		legs[i].rotation=Vector3(thigh,-.15*side,.054*side*(1-amount))
		var a:=Basis(Vector3.RIGHT,shin-thigh)
		var f:=Basis(Vector3.RIGHT,foot-shin)
		shins[i].transform=Transform3D(a,KNEE-a*KNEE)
		boots[i].transform=Transform3D(f,ANKLE-f*ANKLE)

func _clear_fold() -> void:
	kneel=0
	down_left=0
	landed=false
	for node in shins: node.transform=Transform3D.IDENTITY
	for node in boots: node.transform=Transform3D.IDENTITY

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
	if down_left>0:
		down_left=maxf(0,down_left-delta)
		var elapsed:=down_time-down_left
		var u:=elapsed/down_time
		kneel=smoothstep(.025,.24,u)*smoothstep(0,.16,1-u)
		_walk=0
		bend=1-smoothstep(.62,.98,u)
		pose_at(0)
		_fold(kneel)
		if u>=.24 and not landed:
			landed=true
			for leg in legs:
				Wake.spray(self,leg.to_global(KNEE)-Vector3.UP*.25,true)
		if down_left<=0:
			_clear_fold()
			current_pose=&"rest"
			pose_at(0)
		return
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
	reach=rail_weight*(1-smoothstep(.27,.76,r)) if not lateral else 0.0
	_pose_body(lean,turn,.02*weight)

	# First lift off the deck, then turn inboard. Keep the slice flat until raised.
	var start:=path(1.0).origin
	var u:=smoothstep(0,1,r)
	var unload:=start+Vector3.UP*1.95
	if not lateral: unload+=Vector3(0,-3,3)*rail_weight
	var grip:=start.bezier_interpolate(unload,Vector3(.65,6.55,-2.35),path(0).origin,u)
	var yaw:=lerpf(-half_arc if lateral else contact_yaw,1.35,smoothstep(.15,.96,r))
	var pitch:=lerpf(0.0 if lateral else contact_pitch,.19,smoothstep(0,.48,r))
	pitch=lerpf(pitch,lerpf(-.29,-.025,raised_guard),smoothstep(.48,1,r))
	var roll:=edge_sign*PI*.5*(1-smoothstep(.24,.83,r)) if lateral else 0.0
	key.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),grip)
	solve_arms(weight)

func play_tell(id:StringName,info:Dictionary={}) -> bool:
	match id:
		&"undertow":
			if channel: carry(Net.registry.get_obj(int(info["add"])) as Enemy,info["sink"],info["duration"])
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
				if channel and gallery and info.has("guard"):
					raised_guard=info.guard
					if lateral:
						north_angle=info.north_angle
						north_space=info.north_space
					else:
						contact_pitch=info.pitch
						contact_yaw=info.yaw
						rail_weight=info.weight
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
			if channel:
				down_time=maxf(.01,float(info.get("seconds",1.0)))
				down_left=down_time
				recovery=0
			else:
				get_tree().create_timer(info.get("seconds",1.0)).timeout.connect(_stand)
		&"melee_swing":
			swipe=1
		_:
			return super.play_tell(id,info)
	return true

func _stand() -> void:
	if current_pose==&"dragged": current_pose=&"rest"

func cancel_tells() -> void:
	if channel:
		_clear_fold()
		for raft in carriers: raft.queue_free()
		carriers.clear()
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

# World aligned because Senan travels and turns during the reversal.
var carriers:Array[Node3D]=[]

func carry(e:Enemy,sink:Vector3,duration:float) -> void:
	if not is_instance_valid(e) or not is_instance_valid(e.model): return
	var at:=e.global_position
	var raft:=Node3D.new()
	raft.top_level=true
	add_child(raft)
	raft.global_position=at
	carriers.append(raft)
	var body:=e.model
	body.reparent(raft,true)
	body.host=null
	body.fall_down()
	e.model=null
	e.hide()
	var wake:=Wake.new()
	raft.add_child(wake)
	var bend:Curve3D
	if channel and "--keeper-nav" in OS.get_cmdline_user_args():
		var room:=host.get_parent_node_3d()
		var local:=room.to_local(at)
		# Spiral back through the open channel north of the solid east deck.
		if local.x>14.5 and local.z>-15.85:
			bend=Curve3D.new()
			bend.add_point(at)
			var edge:=maxf(local.x,15.75)
			bend.add_point(room.to_global(Vector3(edge,0,-16.5)),Vector3(0,0,.5),Vector3(-.5,0,0))
			bend.add_point(room.to_global(Vector3(5.75,0,-16.5)),Vector3(.5,0,0),Vector3(-.5,0,0))
			bend.add_point(sink)
	wake.begin(at,sink)
	var tw:=raft.create_tween()
	tw.tween_method(_wash_frame.bind(raft,at,sink,wake,bend),0.0,1.0,duration)
	tw.tween_callback(func() -> void:
		carriers.erase(raft)
		raft.queue_free())

func _wash_frame(t:float,raft:Node3D,at:Vector3,sink:Vector3,wake:Wake,bend:Curve3D) -> void:
	var lift:=sin(PI*t)
	var u:=smoothstep(0,.94,t)
	var pos:=at.lerp(sink,u)
	if bend:
		var distance:=u*bend.get_baked_length()
		pos=bend.sample_baked(distance)
		wake.turn(bend.sample_baked(distance+.35)-pos,distance)
	var water:=wake.advance(t,pos,sink.y)
	pos.y=lerpf(at.y,water-.16,smoothstep(0,.21,t))+lift*.25-2.35*smoothstep(.78,1,t)
	raft.global_position=pos
	raft.rotation=Vector3(.13*lift,t*1.2,signf(sink.x-at.x)*lift*.42)

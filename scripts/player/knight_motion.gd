extends RefCounted
## Contact at the centre key. Normalized progress across a single basic attack.
const MOVES := [&"swing_a",&"swing_b",&"swing_c"]
const REST := Vector3(0.29,-0.42,-0.45)
const GUARD := Vector3(0.21,0.87,-0.45)
# Start each cut at the last actual guard, including taps and combo resets.
const LOAD := [Vector3(0.61,0.09,-0.36),Vector3(-0.52,-0.23,-0.41),Vector3(0.21,0.48,-0.32)]
const DRAW := [Vector3(0.85,0.52,0.02),Vector3(-0.94,-0.21,-0.23),Vector3(0.08,0.97,0.15)]
const CONTACT := [Vector3(0.39,-0.24,-0.83),Vector3(-0.37,-0.25,-0.81),Vector3(0.09,-0.45,-0.87)]
const END := [Vector3(-0.52,-0.37,-0.43),Vector3(0.58,0.03,-0.39),Vector3(-0.09,-0.57,-0.55)]
const TRAIL := [Vector3(-0.89,-0.42,-0.16),Vector3(0.91,0.34,-0.19),Vector3(-0.17,-0.83,-0.53)]
var pending := 0.0
var recoil := 0.0
var drive := 0.0
var guard_axis := GUARD.normalized()
var start := REST
var angle := guard_axis
var last := 99.0
var move := 0
var resisted := false
var shaft := guard_axis
var bank := 0.0
var inertia := 0.0
var last_base := REST
var wide := "--wide-cuts" in OS.get_cmdline_user_args()
const Armory := preload("res://scripts/player/armory.gd")
var hammer := false
var greatsword := false
var prior_basis := Basis.IDENTITY
const CUTS := {&"barrow_cleave":0,&"marrow_rend":1,&"leeching_strike":1,&"cairn_slam":2,&"headsmans_due":2,&"bonewhirl":0}


func ability_cut(grip: Node3D, spell: StringName, age: float) -> bool:
	if not hammer or not wide or not CUTS.has(spell) or age>=0.85:
		return false
	# Layer over the live grip. Keep both hand sockets and the existing cap roll.
	var index: int = CUTS[spell]
	var time := age/(0.85 if index==2 else 0.73)
	var offset := (time-0.38)*0.93
	var weight := smoothstep(0,0.22,time)*(1.0-smoothstep(0.64,1.0,time))
	var cut := hammer_pose(offset,index)
	cut.origin += _carry(offset,index)
	grip.transform = grip.transform.interpolate_with(cut,weight)
	return true


func sweep_angle(offset: float, index: int) -> float:
	var direction := -1.0 if index == 1 else 1.0
	var width := 0.255+0.036*inertia
	return direction*1.47*(1.0-2.0*smoothstep(-width,width,offset))


func tilt(index: int) -> float:
	return [0.065,-0.045,PI*0.5][index]


func hammer_pose(offset: float, index: int) -> Transform3D:
	# Local X runs between the steel caps. Keep it tangent to the swing
	# instead of letting the shortest wrist rotation dictate the striking edge.
	var plane := Basis(Vector3.BACK,tilt(index))
	var face := Armory.hammer_face(index)
	var lead := sweep_angle(offset+0.113,index)
	# Shorter hand radius overhead lets the lower plate turn down before impact.
	var radius := 0.32 if index==2 else 0.54
	var lateral := radius*sin(lead)
	var low := -0.115 if index==2 else -0.235
	var origin := plane*Vector3(lateral,low,-0.55-0.026*cos(lead))
	if index!=2:
		origin.y -= 0.23*smoothstep(0.075,0.25,absf(offset))
	else:
		# Carry the entire grip below the lens after the lower cap connects.
		origin.y -= 0.69*smoothstep(0.0,0.245,offset)
	# Delay the head by the face's angular offset, without steering
	# toward a target. At mid-swing the cap passes the axis ahead of the haft.
	var span := sqrt(face.y*face.y-low*low)
	var center := radius*sin(sweep_angle(0.113,index))
	var delay := -asin(center/sqrt(span*span+face.x*face.x))-atan2(face.x,span)
	var theta := sweep_angle(offset,index)+delay*(1.0-smoothstep(0.04,0.29,absf(offset)))
	if index==2 and theta < -0.45:
		# Brake rotation as the arms descend so the butt cannot pivot back up.
		theta = -0.45 - 0.21*tanh((-theta-0.45)/0.21)
	var across := plane*Vector3(cos(theta),0,sin(theta))
	var handle := plane*Vector3(span*sin(theta),-low,-span*cos(theta))/face.y
	return Transform3D(Basis(across,handle,across.cross(handle)),origin)


func _carry(offset: float, index: int) -> Vector3:
	# Presentation only. Keep the hit sweep independent of the shoulder tuck.
	if index==2:
		return Vector3(0.63,-0.245,0)*smoothstep(0.045,0.24,-offset)
	return Vector3.DOWN*(0.355*smoothstep(0.04,0.195,absf(offset))-0.23*smoothstep(0.075,0.25,absf(offset)))


func _sweep(grip: Node3D, beat: float, hit: float, scale_xy: Vector3, kick: float) -> void:
	# Pull across the chest at almost constant depth. The shaft trails the hands
	# through the middle, then turns past them as the hands brake.
	var offset := beat-hit
	var load := smoothstep(0,hit*0.46,beat)
	var recover := smoothstep(hit+0.32,1.62 if move==2 else 1.47,beat)
	if hammer:
		var pose_now := hammer_pose(offset,move)
		pose_now.origin += _carry(offset,move)
		var rest_basis := Basis(Quaternion(Vector3.UP,guard_axis))
		grip.basis = prior_basis.slerp(pose_now.basis,load).slerp(rest_basis,recover)
		grip.position = start.lerp(pose_now.origin,load).lerp(REST*scale_xy,recover)
		grip.position.y -= 0.17*sin(PI*recover)
		if move==2:
			grip.position.x += 0.42*sin(PI*recover)
		grip.position -= grip.basis.x*signf(Armory.hammer_face(move).x)*0.026*kick
		shaft = grip.basis.y
		last_base = grip.position
		bank = (0.94*sin(sweep_angle(offset,move))+0.22*kick)*load*(1.0-recover)
		return
	var pull := 0.062+0.051*inertia
	var lead := sweep_angle(offset+pull,move)
	var radius := 0.32 if greatsword and move==2 else 0.54
	var lateral := radius*sin(lead)
	var lag := asin(radius*sin(sweep_angle(pull,move))/0.94)
	var theta := sweep_angle(offset,move)-lag*(1.0-smoothstep(0.03,0.24,absf(offset)))
	var plane := Basis(Vector3.BACK,tilt(move))
	var low := -0.115 if move==2 else -0.235
	var path := plane*Vector3(lateral,low,-0.55-0.026*cos(lead))
	# Let the wrists drop at the edges so the cross-body sleeve clears the view.
	if move!=2:
		path.y -= 0.23*smoothstep(0.075,0.25,absf(offset))
	elif greatsword:
		# Tuck the rear elbow as the sword rolls down from the shoulder.
		path.y -= 0.055
		path.y -= 0.69*smoothstep(0.0,0.245,offset)
		if theta < -0.45:
			theta = -0.45 - 0.21*tanh((-theta-0.45)/0.21)
	else:
		path.y -= 0.11*smoothstep(0.09,0.25,offset)
	if greatsword:
		path += _carry(offset,move)
	var aim := plane*Vector3(sin(theta),-low/0.94,-cos(theta)).normalized()
	var idle := REST*scale_xy
	var at := start.lerp(path,load).lerp(idle,recover)
	at.y -= 0.17*sin(PI*recover)
	if greatsword and move==2:
		at.x += 0.42*sin(PI*recover)
	at -= plane.x*signf(sweep_angle(-0.1,move))*0.026*kick
	shaft = angle.slerp(aim,load).slerp(guard_axis,recover)
	last_base = at
	grip.position = at
	grip.basis = Basis(Quaternion(Vector3.UP,shaft))
	grip.rotate_object_local(Vector3.UP,tilt(move)*load*(1.0-recover))
	bank = (0.94*sin(theta)+0.22*kick)*load*(1.0-recover)


func _path(t: float, hit: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	var wind := hit*(0.35+0.075*inertia)
	if t < wind:
		return a.lerp(b,smoothstep(0,wind,t))
	if t < hit:
		var u := (t-wind)/(hit-wind)
		return b.lerp(c,u*u*(2.0-u))
	var follow := t-hit
	if resisted:
		# Briefly bind on a confirmed hit. A miss carries its original momentum.
		follow -= minf((0.095 if move == 2 else 0.067)+0.045*inertia,follow*0.94)
	var u := clampf(follow/(0.39+0.06*inertia),0,1)
	return c.lerp(d,1.0-pow(1.0-u,1.85))


func pose(grip: Node3D, model: ClassModel, field: float, delta: float) -> void:
	var actor := model.host as Player
	var age := model.weapon.since_swing
	var scale_xy := Vector3(field,field,1)
	var index := MOVES.find(model.current_pose)
	if age < last or (index != move and age < 0.06):
		prior_basis = grip.basis.orthonormalized()
		move = maxi(0,index)
		if last < 1.05:
			# The final grip already includes the two-hand offset and spell accents.
			start = last_base
			angle = shaft
		else:
			start = REST*scale_xy
			angle = guard_axis
		resisted = false
	last = age
	var interval := float(actor.basic.CONFIG.get_meta(&"barrow_knight").interval)
	var beat := age/interval
	var hit: float = actor.basic.contact_fractions[move]
	if pending > 0 and (wide or beat >= hit):
		pending = 0
		if index >= 0 and beat < hit+0.16:
			resisted = true
			recoil = 1.0
	pending = maxf(0,pending-delta)
	var kick := sin((1.0-recoil)*PI)*recoil
	recoil = maxf(0.0,recoil-delta/(0.21+0.08*inertia))
	var rest := smoothstep(0.88,1.83 if move == 2 else 1.63,beat)
	drive = smoothstep(0.04,hit,beat)*(1.0-smoothstep(hit,1.05,beat))
	if wide and actor.basic._can_rehearse(actor):
		_sweep(grip,beat,hit,scale_xy,kick)
		return
	var strike: Vector3 = CONTACT[move]
	strike.x *= clampf(field,0.85,1.25)
	strike.y *= clampf(field,0.85,1.25)
	var at := _path(beat,hit,start,LOAD[move]*scale_xy,strike,END[move]*scale_xy)
	# The hand starts accelerating before the blade catches up.
	var lag := (0.035+0.022*inertia)*sin(PI*clampf(beat/hit,0,1))
	# Place the working end on the sightline at one authored key only.
	var edge := Vector3(-strike.x,-strike.y,0)
	edge.z = -sqrt(0.94*0.94-edge.length_squared())
	var axis := _path(beat-lag,hit,angle,DRAW[move],edge.normalized(),TRAIL[move]).normalized()
	# Gather under the shoulder on recovery instead of reversing the last cut.
	var settle := sin(PI*rest)
	shaft = (axis.slerp(guard_axis,rest)+Vector3(0.18,0,-0.24)*settle).normalized()
	at += Vector3(0.08,-0.15,0.10)*settle
	at = at.lerp(REST*scale_xy,rest) + Vector3(0,0.012,0.045)*kick
	last_base = at
	grip.position = at
	grip.basis = Basis(Quaternion(Vector3.UP,shaft))
	grip.rotate_object_local(Vector3.UP,0.19*shaft.x)
	var load_turn := sin(PI*clampf(beat/hit,0,1))
	var carry := sin(PI*smoothstep(hit,1.07,beat))
	var direction := -1.0 if move == 1 else 1.0
	bank = direction*(0.68*load_turn-0.86*carry) if move != 2 else -0.3*carry

extends RefCounted
## Contact at the centre key. Normalized progress across a single basic attack.
const MOVES := [&"swing_a",&"swing_b",&"swing_c"]
const REST := Vector3(0.365,-0.246,-0.515)
const GUARD := Vector3(-43,-11,-4)
# Start each cut at the last actual guard, including taps and combo resets.
const LOAD := [Vector3(0.49,0.012,-0.43), Vector3(-0.26,-0.24,-0.54), Vector3(0.31,0.19,-0.44)]
const DRAW := [Vector3(-20,-14,-41),Vector3(-98,21,46),Vector3(12,-4,-14)]
const CONTACT := [Vector3(0.26,-0.17,-0.66),Vector3(-0.21,-0.175,-0.68),Vector3(0.066,-0.26,-0.69)]
const EDGE := [Vector3(-64,0,34),Vector3(-63,0,-27),Vector3(-54,0,8)]
const END := [Vector3(-0.20,-0.17,-0.62),Vector3(0.43,0.025,-0.53),Vector3(0.135,-0.36,-0.62)]
const TRAIL := [Vector3(-106,21,38),Vector3(-40,-19,-49),Vector3(-115,7,4)]
var pending := 0.0
var recoil := 0.0
var drive := 0.0
var start := REST
var angle := GUARD
var last := 99.0
var move := 0
var resisted := false
var degrees := GUARD
var bank := 0.0
var inertia := 0.0
var last_base := REST


func _path(t: float, hit: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	var wind := hit*(0.48+0.095*inertia)
	if t < wind:
		return a.lerp(b,smoothstep(0,wind,t))
	if t < hit:
		var u := (t-wind)/(hit-wind)
		return b.lerp(c,u*u*(1.45-0.45*u))
	var follow := t-hit
	if resisted:
		# Briefly bind on a confirmed hit. A miss carries its original momentum.
		follow -= minf((0.095 if move == 2 else 0.067)+0.045*inertia,follow*0.94)
	var u := clampf(follow/(0.35+0.09*inertia),0,1)
	return c.lerp(d,1.0-pow(1.0-u,1.85))


func pose(grip: Node3D, model: ClassModel, field: float, delta: float) -> void:
	var actor := model.host as Player
	var age := model.weapon.since_swing
	var scale_xy := Vector3(field,field,1)
	var index := MOVES.find(model.current_pose)
	if age < last or (index != move and age < 0.06):
		move = maxi(0,index)
		if last < 1.05:
			# The final grip already includes the two-hand offset and spell accents.
			start = last_base if inertia > 0 else grip.position/scale_xy
			angle = degrees
		else:
			start = REST
			angle = GUARD
		resisted = false
	last = age
	var interval := float(actor.basic.CONFIG.get_meta(&"barrow_knight").interval)
	var beat := age/interval
	var hit: float = actor.basic.contact_fractions[move]
	if pending > 0 and beat >= hit:
		pending = 0
		if index >= 0 and beat < hit+0.16:
			resisted = true
			recoil = 1.0
	pending = maxf(0,pending-delta)
	var kick := sin((1.0-recoil)*PI)*recoil
	recoil = maxf(0.0,recoil-delta/(0.21+0.08*inertia))
	var rest := smoothstep(0.94,1.67 if move == 2 else 1.5,beat)
	drive = smoothstep(0.04,hit,beat)*(1.0-smoothstep(hit,1.05,beat))
	var at := _path(beat,hit,start,LOAD[move],CONTACT[move],END[move])
	# The hand starts accelerating before the blade catches up.
	var lag := (0.035+0.022*inertia)*sin(PI*clampf(beat/hit,0,1))
	degrees = _path(beat-lag,hit,angle,DRAW[move],EDGE[move],TRAIL[move])
	degrees = degrees.lerp(GUARD,rest) + Vector3(3,0,-2)*kick
	at = at.lerp(REST,rest) + Vector3(0,0.009,0.032)*kick
	last_base = at
	grip.position = at*scale_xy
	grip.rotation_degrees = degrees
	# Keep the working edge across the sightline at contact for different FOVs.
	var through := Vector3(-grip.position.x,-grip.position.y,-0.35).normalized()
	var align := 1.0-smoothstep(0.02,0.14,absf(beat-hit))
	if align > 0:
		var correction := Quaternion(grip.basis.y,through)
		grip.basis = Basis(Quaternion.IDENTITY.slerp(correction,align))*grip.basis
	var load_turn := sin(PI*clampf(beat/hit,0,1))
	var carry := sin(PI*smoothstep(hit,1.07,beat))
	var direction := -1.0 if move == 1 else 1.0
	bank = direction*(0.68*load_turn-0.86*carry) if move != 2 else -0.3*carry

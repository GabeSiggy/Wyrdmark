extends RefCounted
## Contact at the centre key. Normalized progress across a single basic attack.
const MOVES := [&"swing_a",&"swing_b",&"swing_c"]
const REST := Vector3(0.30,-0.206,-0.51)
const GUARD := Vector3(-50,-10,3)
# Start each cut at the last actual guard, including taps and combo resets.
const LOAD := [Vector3(0.405,-0.075,-0.47), Vector3(-0.20,-0.19,-0.55), Vector3(0.24,0.125,-0.45)]
const DRAW := [Vector3(-31,-15,-30),Vector3(-83,23,42),Vector3(-16,-7,-12)]
const CONTACT := [Vector3(0.09,-0.085,-0.72),Vector3(-0.045,-0.09,-0.73),Vector3(0.055,-0.072,-0.77)]
const EDGE := [Vector3(-76,6,9),Vector3(-78,-4,-4),Vector3(-82,4,0)]
const END := [Vector3(-0.185,-0.176,-0.63),Vector3(0.36,-0.08,-0.57),Vector3(0.09,-0.30,-0.68)]
const TRAIL := [Vector3(-106,21,38),Vector3(-60,-20,-36),Vector3(-111,7,4)]
var stride := 0.0
var weight := 0.0
var pending := 0.0
var recoil := 0.0
var drive := 0.0
var start := REST
var angle := GUARD
var last := 99.0
var move := 0
var resisted := false
var degrees := GUARD


func _path(t: float, hit: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	var wind := hit*0.44
	if t < wind:
		return a.lerp(b,smoothstep(0,wind,t))
	if t < hit:
		var u := (t-wind)/(hit-wind)
		return b.lerp(c,u*u*(2.0-u))
	var follow := t-hit
	if resisted:
		follow -= minf(0.055,follow*0.78)
	var u := clampf(follow/0.31,0,1)
	return c.lerp(d,1.0-pow(1.0-u,2.2))


func pose(grip: Node3D, model: ClassModel, field: float, delta: float) -> void:
	var actor := model.host as Player
	var age := model.weapon.since_swing
	var scale_xy := Vector3(field,field,1)
	var index := MOVES.find(model.current_pose)
	if age < last or (index != move and age < 0.06):
		move = maxi(0,index)
		if last < 1.05:
			start = grip.position/scale_xy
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
	recoil = maxf(0.0,recoil-delta/0.21)
	var rest := smoothstep(0.91,1.57,beat)
	drive = smoothstep(0.04,hit,beat)*(1.0-smoothstep(hit,1.05,beat))
	var at := _path(beat,hit,start,LOAD[move],CONTACT[move],END[move])
	# The hand starts accelerating before the blade catches up.
	var lag := 0.045*sin(PI*clampf(beat/hit,0,1))
	degrees = _path(beat-lag,hit,angle,DRAW[move],EDGE[move],TRAIL[move])
	degrees = degrees.lerp(GUARD,rest) + Vector3(3,0,-2)*kick
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length() if actor.is_on_floor() else 0.0
	weight = move_toward(weight,minf(speed/Player.SPEED,1.0),delta*5.0)
	stride = fmod(stride+delta*speed*1.74,TAU)
	at = at.lerp(REST,rest) + Vector3(0,0.009,0.032)*kick
	at += Vector3(sin(stride)*0.014,cos(stride*2)*0.01,0.0)*weight*rest
	grip.position = at*scale_xy
	grip.rotation_degrees = degrees

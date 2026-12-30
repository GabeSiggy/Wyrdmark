extends RefCounted
## Contact at the centre key. Normalized progress across a single basic attack.
const MOVES := [&"swing_a",&"swing_b",&"swing_c"]
const REST := Vector3(0.30,-0.206,-0.51)
const GUARD := Vector3(-50,-10,3)
# Cock, contact and follow-through for descending, returning and overhead blows.
const PATHS := [
	[Vector3(0.39,-0.10,-0.48),Vector3(0.12,-0.105,-0.72),Vector3(-0.19,-0.19,-0.6)],
	[Vector3(-0.18,-0.22,-0.53),Vector3(-0.07,-0.09,-0.735),Vector3(0.35,-0.08,-0.54)],
	[Vector3(0.18,0.25,-0.44),Vector3(0.06,-0.075,-0.79),Vector3(0.11,-0.31,-0.68)]
]
const ANGLES := [
	[Vector3(-34,-25,-36),Vector3(-76,6,10),Vector3(-111,43,50)],
	[Vector3(-69,40,64),Vector3(-78,-5,-4),Vector3(-61,-32,-57)],
	[Vector3(4,0,14),Vector3(-82,4,0),Vector3(-119,8,6)]
]
var stride := 0.0
var weight := 0.0
var pending := 0.0
var recoil := 0.0


func _curve(t: float, hit: float, rest: Vector3, path: Array) -> Vector3:
	var wind := hit * 0.63
	var finish := hit + 0.19
	if t < wind:
		return rest.lerp(path[0], smoothstep(0.0,wind,t))
	if t < hit:
		var u := (t - wind) / (hit - wind)
		return (path[0] as Vector3).lerp(path[1],u*u)
	if t < finish:
		var u := (t - hit) / (finish - hit)
		return (path[1] as Vector3).lerp(path[2],u*(2.0-u))
	return (path[2] as Vector3).lerp(rest,smoothstep(finish,1.0,t))


func pose(grip: Node3D, cuff: Node3D, model: ClassModel, field: float, delta: float) -> void:
	var actor := model.host as Player
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length() if actor.is_on_floor() else 0.0
	weight = move_toward(weight, minf(speed/Player.SPEED,1.0),delta * 5.0)
	stride = fmod(stride + delta * speed * 1.74,TAU)
	var move := MOVES.find(model.current_pose)
	var beat := clampf(model.weapon.since_swing / float(actor.basic.CONFIG.get_meta(&"barrow_knight").interval),0.0,1.0)
	if move == -1:
		move = 0
		beat = clampf(model.weapon.since_swing / 0.54,0,1)
	var hit: float = actor.basic.contact_fractions[move]
	# Ordinary play reports damage at the start. Show resistance only at the blade crossing.
	if pending > 0 and beat >= hit:
		pending = 0
		if model.current_pose in MOVES and beat < hit + 0.16:
			recoil = 1.0
	pending = maxf(0,pending-delta)
	var kick := sin((1.0-recoil)*TAU) * recoil * recoil
	recoil = maxf(0.0,recoil-delta/0.21)
	var at := _curve(beat,hit,REST,PATHS[move])
	at += Vector3(0,0.017,0.062) * kick
	at += Vector3(sin(stride)*0.014,cos(stride*2)*0.01,0.0) * weight * smoothstep(0.7,1.0,beat)
	grip.position = at * Vector3(field,field,1)
	var roll := -1.0 if move == 1 else 1.0
	var flex := sin(PI*smoothstep(hit,0.95,beat))
	grip.rotation_degrees = _curve(beat,hit,GUARD,ANGLES[move]) + Vector3(8*kick-4*flex,0,roll*(6*flex-5*kick))
	# Keep the forearm tied to the wrist with its elbow outside the lower right frame.
	var axis := (Vector3(0.48*field,-0.47*field,-0.12) - grip.transform * cuff.position).normalized()
	var right := axis.cross(Vector3.BACK).normalized()
	cuff.basis = grip.basis.inverse() * Basis(right,axis,right.cross(axis))

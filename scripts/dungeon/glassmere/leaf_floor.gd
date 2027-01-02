class_name LeafFloor
extends Node3D
## The floor of Ember Court (specs/glassmere/kiln.md HK2): six drifts of deep leaves on bare stone. Fire
## runs through a drift and stops at the stone. Burnt ground stays bare and never burns again.
## Numbers: the Kiln's .tres, handed over by setup().

enum { LEAVES, CATCHING, BURNING, BURNT, EMBER }
const DRIFTS := 6
static var _made: Dictionary[StringName, ArrayMesh] = {}

## One spot of leaves: at, drift, state, left, shown, flame.
var spots: Array[Dictionary] = []
var spot_radius: float = 1.5
var burn_seconds: float = 7.0
var catch_seconds: float = 0.9
var ember_seconds: float = 3.0
## Called once a second for everyone who stands in fire: func(who: Player).
var on_burn: Callable
var _ground: Callable
var _hurt_in: Dictionary = {}
var _light: OmniLight3D
var _crackle: float = 0.0


static func make(parent: Node, middle: Vector3, ground: Callable, ring: float, size: float, p_spot: float) -> LeafFloor:
	var l := LeafFloor.new()
	l._ground = ground
	l.spot_radius = p_spot
	parent.add_child(l)
	l.global_position = middle
	for d in DRIFTS:
		var a := TAU * (d + 0.5) / DRIFTS
		l._pile(d, middle + Vector3(cos(a), 0, sin(a)) * ring, size)
	l._light = OmniLight3D.new()
	l._light.light_color = Color(1.0, 0.55, 0.22)
	l._light.omni_range = 13.0
	l._light.light_energy = 0.0
	l.add_child(l._light)
	return l


func _pile(drift: int, middle: Vector3, size: float) -> void:
	var step := spot_radius * 1.45
	for row in range(-6, 7):
		for k in range(-6, 7):
			var at := Vector3((k + (0.5 if row % 2 != 0 else 0.0)) * step, 0, row * step * 0.87)
			# A ragged edge, the same every time.
			if at.length() > size - spot_radius * 0.5 + 0.5 * sin(k * 2.3 + row * 1.7 + drift):
				continue
			at += middle
			at.y = _ground.call(at.x, at.z)
			var shown := MeshInstance3D.new()
			shown.mesh = _heap((k + row * 3 + drift) % 3)
			shown.rotation.y = k * 1.9 + row
			add_child(shown)
			shown.global_position = at
			spots.append({"at": at, "drift": drift, "state": LEAVES, "left": 0.0, "shown": shown, "flame": null})


static func _heap(which: int) -> ArrayMesh:
	var id := StringName("heap%d" % posmod(which, 3))
	if not _made.has(id):
		var s := Sculpt.new(300 + which)
		s.stuff = Sculpt.Stuff.CLOTH
		s.floor_dark = 0.3
		s.ball(Vector3(1.55, 0.3, 1.5), Vector3.ZERO, Color("6d2f12"), 0.25, 2)
		for k in 95:
			var out := sqrt(s.rng.randf()) * 1.6
			var a := s.rng.randf() * TAU
			var up := 0.31 * sqrt(maxf(0.0, 1.0 - out * out / 2.6)) + s.rng.randf_range(0.0, 0.08)
			var tone: Color = [Color("d9692a"), Color("e39a38"), Color("b53c1a"), Color("c9852f")][k % 4]
			s.ball(Vector3(0.19, 0.012, 0.11), Vector3(cos(a) * out, up, sin(a) * out), s.vary(tone, 0.2), 0.0, 0, Vector3(s.rng.randf_range(-35, 35), k * 57.0, s.rng.randf_range(-35, 35)))
		_made[id] = s.mesh()
	return _made[id]


## Flames over one spot. They turn to you by themselves, so they are a node and not a mesh.
static func flames(parent: Node, small: bool) -> Node3D:
	var s := Sculpt.new(77)
	for k in (1 if small else 2):
		var a := k * 2.4
		s.fire(Vector3(cos(a), -0.02, sin(a)) * 0.55 * sqrt(k), (0.9 if small else 1.5) + 0.5 * absf(sin(k * 3.0)), Color(0.8, 0.27, 0.05))
	return s.commit(parent, 0.0, 1.8, false)


static func _ash() -> ArrayMesh:
	if not _made.has(&"ash"):
		var s := Sculpt.new(78)
		s.stuff = Sculpt.Stuff.PEAT
		s.floor_dark = 0.0
		s.ball(Vector3(1.6, 0.06, 1.6), Vector3.ZERO, Color("0c0a09"), 0.15, 2)
		for k in 7:
			s.ball(Vector3(0.2, 0.03, 0.14), Vector3(cos(k * 2.4) * 0.5 * sqrt(k), 0.045, sin(k * 2.4) * 0.5 * sqrt(k)), Color("2b2725"), 0.3, 1)
		_made[&"ash"] = s.mesh()
	return _made[&"ash"]


# ------------------------------------------------------------ asking and lighting

func left() -> int:
	return spots.filter(func(s: Dictionary) -> bool: return s.state in [LEAVES, CATCHING]).size()


func share_left() -> float:
	return float(left()) / maxf(1.0, spots.filter(func(s: Dictionary) -> bool: return s.drift >= 0).size())


func _near(s: Dictionary, at: Vector3, far: float) -> bool:
	return Vector2(s.at.x - at.x, s.at.z - at.z).length() < far


func is_burning_at(at: Vector3, room: float = 0.0) -> bool:
	return spots.any(func(s: Dictionary) -> bool: return s.state in [BURNING, EMBER] and _near(s, at, spot_radius * (1.0 if s.state == BURNING else 0.75) + room))


func is_burnt_at(at: Vector3) -> bool:
	return spots.any(func(s: Dictionary) -> bool: return s.state in [BURNT, BURNING] and _near(s, at, spot_radius))


func has_leaves_at(at: Vector3, room: float = 0.0) -> bool:
	return spots.any(func(s: Dictionary) -> bool: return s.state == LEAVES and _near(s, at, spot_radius + room))


## Sets the leaves round a point alight. Returns how many spots caught.
func light(at: Vector3, far: float) -> int:
	return light_where(func(p: Vector3) -> bool: return Vector2(p.x - at.x, p.z - at.z).length() < far + spot_radius * 0.5)


func light_where(inside: Callable) -> int:
	var caught := 0
	for s in spots:
		if s.state == LEAVES and inside.call(s.at):
			_catch(s, 0.35)
			caught += 1
	return caught


func _catch(s: Dictionary, after: float) -> void:
	s.state = CATCHING
	s.left = after


## A short fire on bare stone. Burnt ground doesn't take it.
func ember(at: Vector3) -> void:
	if is_burnt_at(at) or has_leaves_at(at) or spots.any(func(s: Dictionary) -> bool: return s.state == EMBER and _near(s, at, spot_radius * 0.8)):
		return
	at.y = _ground.call(at.x, at.z)
	var s := {"at": at, "drift": -1, "state": EMBER, "left": ember_seconds, "shown": null, "flame": null}
	_set_alight(s, true)
	spots.append(s)


func _set_alight(s: Dictionary, small: bool) -> void:
	var m := flames(self, small)
	m.global_position = s.at
	s.flame = m


func reset() -> void:
	for s in spots.duplicate():
		if is_instance_valid(s.flame):
			(s.flame as Node).queue_free()
		s.flame = null
		if s.drift < 0:
			spots.erase(s)
			continue
		s.state = LEAVES
		(s.shown as MeshInstance3D).mesh = _heap(spots.find(s))
	_hurt_in.clear()


func _physics_process(delta: float) -> void:
	var fires := 0
	var middle := Vector3.ZERO
	for s in spots.duplicate():
		if s.state in [LEAVES, BURNT]:
			continue
		s.left -= delta
		if s.state != CATCHING:
			fires += 1
			middle += s.at
		if s.left > 0.0:
			continue
		match s.state:
			CATCHING:
				s.state = BURNING
				s.left = burn_seconds
				s.fresh = true
				(s.shown as MeshInstance3D).mesh = _ash()
				_set_alight(s, false)
				for other in spots:
					if other.state == LEAVES and other.drift == s.drift and _near(other, s.at, spot_radius * 1.7):
						_catch(other, catch_seconds)
			BURNING:
				s.state = BURNT
				(s.flame as Node).queue_free()
				s.flame = null
			EMBER:
				(s.flame as Node).queue_free()
				spots.erase(s)
	_light.light_energy = move_toward(_light.light_energy, minf(5.0, fires * 0.6), delta * 6.0)
	if fires > 0:
		_light.global_position = _light.global_position.lerp(middle / fires + Vector3.UP * 2.0, minf(1.0, delta * 3.0))
		_crackle -= delta
		if _crackle <= 0.0:
			_crackle = 1.6
			Fx.sound(self, "kiln_crackle", middle / fires, minf(2.0, -8.0 + fires))
	if not on_burn.is_valid():
		return
	for p in Party.alive(get_tree()):
		_hurt_in[p] = float(_hurt_in.get(p, 0.0)) - delta
		if _hurt_in[p] <= 0.0 and fires > 0 and absf(p.global_position.y - global_position.y) < 3.0 and is_burning_at(p.global_position):
			_hurt_in[p] = 1.0
			on_burn.call(p)

class_name SilkThread
extends OrchardTarget
## One of the Widow's threads, from wall to wall at knee height (specs/glassmere/widow.md WU3, WU4). You aim
## at the knot in its middle. While it is taut she is about to race along it.

const HIGH := 0.9
static var _knot: ArrayMesh
var a: Vector3
var b: Vector3
var fire_times: float = 3.0
var taut: bool = true
var _ropes: Array[Node3D] = []
var _sizzle: float = 0.0


static func spin(widow: BossBase, from: Vector3, to: Vector3, hardness: float, p_fire: float) -> SilkThread:
	var t := SilkThread.new()
	t.a = from
	t.b = to
	t.fire_times = p_fire
	t.sound = "widow_snap"
	t.chips = Color("d8ccb2")
	t.fill(widow, "Thread", hardness, (from + to) * 0.5, Node3D.new())
	return t


func _ready() -> void:
	super._ready()
	var along := b - a
	for k in 3:
		# One thick thread and two thin ones, that hang a little.
		var s := Sculpt.new(20 + k)
		s.stuff = Sculpt.Stuff.ROPE
		s.floor_dark = 0.0
		var line: Array = []
		for i in 9:
			var t := i / 8.0
			line.append(along * (t - 0.5) + Vector3(0, HIGH + 0.25 * k - 0.3 * sin(PI * t) * (0.3 + 0.5 * k), 0))
		s.tube(line, 0.035 - 0.01 * k, 0.035 - 0.01 * k, Color("f2ead6"), 5)
		_ropes.append(s.commit(self, 0.0, 1.8, false))
	if _knot == null:
		var s := Sculpt.new(23)
		s.stuff = Sculpt.Stuff.ROPE
		s.floor_dark = 0.0
		for k in 9:
			var w := TAU * k / 9.0
			s.tube([Vector3(cos(w) * 0.06, 0.5, sin(w) * 0.06), Vector3(cos(w + 0.6) * 0.3, 0.95, sin(w + 0.6) * 0.3), Vector3(cos(w + 1.2) * 0.05, 1.45, sin(w + 1.2) * 0.05)], 0.06, 0.04, s.vary(Color("d8ccb2"), 0.12), 5)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3.ONE * 0.13, Vector3(0, 0.95, 0), Color(2.0, 1.2, 0.5), 0.0, 2)
		_knot = s.mesh()
	var m := MeshInstance3D.new()
	m.mesh = _knot
	_shown.add_child(m)
	_name_label.visible = false


func center() -> Vector3:
	return global_position + Vector3.UP * 1.0


## How far a point is from the thread, seen from above.
func distance_to(at: Vector3) -> float:
	var p := Vector2(at.x, at.z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z)))


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (fire_times if hit.school == &"fire" else 1.0)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_sizzle += delta
	for k in _ropes.size():
		# Taut, it hums so fast that you see it double.
		_ropes[k].position.y = (0.07 * sin(_sizzle * 70.0 + k * 2.0) if taut else 0.012 * sin(_sizzle * 1.7 + k))
	if taut and int(_sizzle * 12.0) != int((_sizzle - delta) * 12.0):
		Fx.spray(get_parent(), a.lerp(b, randf()) + Vector3.UP * HIGH, Color("b9ad96"), 5, 1.2, false, 0.6)

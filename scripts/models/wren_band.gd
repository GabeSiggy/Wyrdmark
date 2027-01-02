class_name WrenBand
extends Node3D
## The masked wren band of Stephen's Day, walking a circle round him (specs/stephens-reiver SR8),
## and the moth wings of his boots (SR5). Rough stand-ins, for looks only.

const MARCHERS := 7
const CLOAKS: Array[Color] = [Color(0.16, 0.2, 0.3), Color(0.2, 0.26, 0.2), Color(0.28, 0.2, 0.24)]
const STRAW := Color(0.72, 0.62, 0.38)

static var _bodies: Array[ArrayMesh] = []

var _left: float
var _radius: float
var _walkers: Array[MeshInstance3D] = []


func setup(seconds: float, radius: float) -> WrenBand:
	_left = seconds
	_radius = radius
	if _bodies.is_empty():
		for c in CLOAKS:
			_bodies.append(_walker(c))
	for i in MARCHERS:
		var m := MeshInstance3D.new()
		m.mesh = _bodies[i % _bodies.size()]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_walkers.append(m)
	top_level = true
	return self


## A cloak, a tall straw mask and a lantern on a stick.
static func _walker(cloak: Color) -> ArrayMesh:
	var s := Sculpt.new(26)
	s.floor_dark = 0.0
	s.cyl(0.34, 0.13, 1.35, Vector3.ZERO, cloak, 9)
	s.cyl(0.16, 0.19, 0.3, Vector3(0, 1.3, 0), STRAW, 9)
	s.cyl(0.19, 0.01, 0.55, Vector3(0, 1.6, 0), STRAW, 9)
	s.tube([Vector3(0.3, 0.6, -0.1), Vector3(0.34, 2.1, -0.16)], 0.02, 0.015, Color(0.2, 0.13, 0.08), 5)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.09, 0.12, 0.09), Vector3(0.34, 2.15, -0.16), Color(0.4, 0.66, 1.0))
	for side: float in [-1, 1]:
		s.ball(Vector3(0.025, 0.035, 0.02), Vector3(side * 0.07, 1.47, -0.17), Color(0.4, 0.66, 1.0))
	return s.mesh(0.0, 1.6)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var host := get_parent() as Node3D
	global_position = host.global_position
	var size := clampf(_left / 0.4, 0.0, 1.0)
	for i in _walkers.size():
		var a := Game.time * 0.9 + TAU * i / _walkers.size()
		var beat := absf(sin(Game.time * TAU * 152.0 / 120.0 * 0.5 + i))
		_walkers[i].position = Vector3(cos(a) * _radius, beat * 0.22, sin(a) * _radius)
		_walkers[i].rotation = Vector3(0, -a - PI, sin(Game.time * 4.0 + i) * 0.12)
		_walkers[i].scale = Vector3.ONE * maxf(size, 0.01)


## Turn and hop on the spot.
static func dance(foe: EnemyBase, seconds: float) -> void:
	if foe.model == null:
		return
	var m := foe.model
	var turn := m.rotation.y
	var tw := m.create_tween()
	tw.tween_method(func(t: float) -> void:
		m.rotation.y = turn + t * 5.0
		m.position.y = absf(sin(t * TAU * 1.27)) * 0.25, 0.0, seconds, seconds)
	tw.tween_callback(func() -> void:
		m.rotation.y = turn
		m.position.y = 0.0)


## Two dusty wings at his heels while he falls slowly.
static func wings(seconds: float) -> Node3D:
	var root := Node3D.new()
	var s := Sculpt.new(5)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1, 1]:
		for face: float in [1, -1]:
			var a := Vector3(side * 0.12, 0.12, 0.15)
			var b := Vector3(side * 0.75, 0.55, 0.4)
			var c := Vector3(side * 0.85, 0.1, 0.55)
			if face > 0:
				s.tri(a, b, c, Color(0.5, 0.52, 0.5))
			else:
				s.tri(a, c, b, Color(0.5, 0.52, 0.5))
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(0.0, 0.6)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, 0.15).from(Vector3.ONE * 0.1)
	tw.tween_interval(maxf(seconds - 0.4, 0.1))
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(root.queue_free)
	return root

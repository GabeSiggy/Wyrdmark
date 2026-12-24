class_name DevourVortex
extends Node3D
## Morrigh's Devour tell (models spec V9): streaks of light and runes are dragged in from
## across the room, spiralling into her mouth, while rings on the floor shrink toward her.
## Purely visual: it does not move players. Built from a few dozen thin boxes so it stays cheap.

const COLOR := Color(0.8, 0.35, 1.0)

var radius: float = 20.0
var duration: float = 3.0
## The node the streaks fly into (Morrigh), and an optional mouth marker to aim at.
var eater: Node3D
var mouth: Node3D

var _elapsed: float = 0.0
var _spawn_timer: float = 0.0
var _streaks: Array[Dictionary] = []
var _rings: Array[MeshInstance3D] = []
var _streak_mat: StandardMaterial3D
var _rune_mat: StandardMaterial3D
var _streak_mesh: BoxMesh
var _rune_mesh: BoxMesh


static func start(parent: Node, p_eater: Node3D, p_mouth: Node3D, p_radius: float, seconds: float) -> DevourVortex:
	var v := DevourVortex.new()
	v.eater = p_eater
	v.mouth = p_mouth
	v.radius = p_radius
	v.duration = seconds
	parent.add_child(v)
	v.global_position = Vector3(p_eater.global_position.x, p_eater.global_position.y + 0.05, p_eater.global_position.z)
	return v


func _ready() -> void:
	_streak_mat = Fx._material(COLOR, true, 0.75)
	_rune_mat = Fx._material(Color(1.0, 0.85, 1.0), true, 0.95)
	_streak_mesh = BoxMesh.new()
	_streak_mesh.size = Vector3(0.07, 0.07, 1.6)
	_rune_mesh = BoxMesh.new()
	_rune_mesh.size = Vector3(0.28, 0.42, 0.05)
	var ring_mat := Fx._material(COLOR, true, 0.35)
	for i in 3:
		var r := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.94
		t.outer_radius = 1.0
		t.rings = 48
		t.ring_segments = 4
		r.mesh = t
		r.material_override = ring_mat
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		_rings.append(r)


func _target() -> Vector3:
	if mouth != null and is_instance_valid(mouth):
		return mouth.global_position
	if eater != null and is_instance_valid(eater):
		return eater.global_position + Vector3(0, 2.5, 0)
	return global_position


func _spawn_streak() -> void:
	var a := randf() * TAU
	var r := randf_range(radius * 0.45, radius)
	var is_rune := randf() < 0.25
	var mi := MeshInstance3D.new()
	mi.mesh = _rune_mesh if is_rune else _streak_mesh
	mi.material_override = _rune_mat if is_rune else _streak_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_streaks.append({"node": mi, "angle": a, "r": r, "r0": r, "h": randf_range(0.2, 3.0), "rune": is_rune, "spin": randf_range(-6.0, 6.0)})


func _process(delta: float) -> void:
	_elapsed += delta
	var center := global_position
	if eater != null and is_instance_valid(eater):
		center = Vector3(eater.global_position.x, global_position.y, eater.global_position.z)
		global_position = center
	var ramp := clampf(_elapsed / maxf(duration, 0.1), 0.0, 1.0)
	# More streaks the closer the cast is to finishing.
	if _elapsed < duration:
		_spawn_timer -= delta
		while _spawn_timer <= 0.0:
			_spawn_timer += lerpf(0.05, 0.015, ramp)
			_spawn_streak()
	var mouth_local := _target() - global_position
	var keep: Array[Dictionary] = []
	for s in _streaks:
		var node: MeshInstance3D = s["node"]
		var speed := lerpf(8.0, 22.0, ramp) * (1.4 - float(s["r"]) / maxf(float(s["r0"]), 0.1) * 0.6)
		s["r"] = float(s["r"]) - speed * delta
		s["angle"] = float(s["angle"]) + delta * (2.5 + 14.0 / maxf(float(s["r"]), 1.0))
		var r := float(s["r"])
		if r <= 0.6:
			node.queue_free()
			continue
		var close := 1.0 - clampf(r / float(s["r0"]), 0.0, 1.0)
		var pos := Vector3(cos(float(s["angle"])) * r, lerpf(float(s["h"]), mouth_local.y, close * close), sin(float(s["angle"])) * r)
		var inward := (Vector3(0, mouth_local.y, 0) - pos)
		node.position = pos
		if inward.length() > 0.01:
			node.basis = Basis.looking_at(inward.normalized(), Vector3.UP if absf(inward.normalized().y) < 0.95 else Vector3.FORWARD)
		if bool(s["rune"]):
			node.rotate_object_local(Vector3.FORWARD, _elapsed * float(s["spin"]))
		var sc := lerpf(1.0, 0.35, close)
		node.scale = Vector3(sc, sc, sc * (1.0 + close))
		keep.append(s)
	_streaks = keep
	# Floor rings shrink in from the edge of the room, one after another.
	for i in _rings.size():
		var t := fposmod(_elapsed * 0.9 + i / 3.0, 1.0)
		var rr := lerpf(radius, 0.8, t * t)
		var ring := _rings[i]
		ring.scale = Vector3(rr, 1.0, rr)
		ring.visible = _elapsed < duration
	if _elapsed >= duration and _streaks.is_empty():
		queue_free()


## Stop at once (cast cancelled, boss reset).
func stop() -> void:
	queue_free()

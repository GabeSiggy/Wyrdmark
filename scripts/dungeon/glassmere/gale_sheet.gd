class_name GaleSheet
extends Node3D
## The razor gale: a sheet of leaves as wide as the hill that rolls with the wind (nessa.md NG6).

static var _leaves: Dictionary[Vector2i, ArrayMesh] = {}

var way: Vector3
## Metres past the middle of the hill. It starts below zero.
var gone: float = 0.0
var met: Array[Player] = []
var _middle: Vector3
var _rows: Array[MeshInstance3D] = []


static func make(radius: float, rows: int = 3) -> GaleSheet:
	var g := GaleSheet.new()
	g.gone = -radius - 3.0
	for k in rows:
		var m := MeshInstance3D.new()
		m.mesh = _make_leaves(k, radius)
		m.position.z = k * 0.9
		g.add_child(m)
		g._rows.append(m)
	# Dust behind the leaves, so it reads as a wall from far away.
	var dust := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, 4.6)
	dust.mesh = quad
	dust.position = Vector3(0, 2.1, 1.0)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_texture = _fade()
	look.albedo_color = Color(0.5, 0.2, 0.08, 0.8)
	dust.material_override = look
	g.add_child(dust)
	return g


## Thick at the ground, gone at the top.
static func _fade() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95)])
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	return t


static func _make_leaves(which: int, radius: float) -> ArrayMesh:
	var id := Vector2i(which, roundi(radius))
	if not _leaves.has(id):
		var s := Sculpt.new(90 + which)
		s.stuff = Sculpt.Stuff.CLOTH
		s.floor_dark = 0.0
		for k in roundi(radius * 60.0):
			var high := 4.4 * pow(s.rng.randf(), 1.25)
			var at := Vector3(s.rng.randf_range(-radius, radius), high, s.rng.randf_range(-0.5, 0.5) - 0.25 * high * 0.4)
			var along := Vector3(s.rng.randf_range(-1, 1), s.rng.randf_range(-0.7, 0.7), s.rng.randf_range(-1, 1)).normalized()
			var face := along.cross(Vector3(0.2, 1, 0.1)).normalized()
			NessaModel._leaf(s, at, face, along, s.rng.randf_range(0.28, 0.6), s.vary(GaleAir.LEAVES[k % 3], 0.3))
		_leaves[id] = s.mesh()
	return _leaves[id]


func start(middle: Vector3, p_way: Vector3) -> void:
	_middle = middle
	way = p_way
	global_basis = Basis.looking_at(way)
	roll(0.0)


func roll(step: float) -> void:
	gone += step
	global_position = _middle + way * gone
	for k in _rows.size():
		_rows[k].position.x = sin(Game.time * (5.0 + k) + k * 2.0) * 0.7
		_rows[k].position.y = absf(sin(Game.time * (7.0 + k) + k)) * 0.35 - 0.1


func end() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.0, 0.02, 1.0), 0.4)
	tw.tween_callback(queue_free)

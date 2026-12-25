class_name Runestone
extends Interactable
## Hrafnkel's defaced runestone. In phase 3, carry a Name Rune here and press E to carve it (2s).

signal carved

const CARVE_SECONDS := 2.0

var active: bool = false
var grooves: int = 3
var carved_count: int = 0
var _channel: float = -1.0
var _groove_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	host_only = true
	use_radius = 4.0
	touch_radius = 0.0
	var stone := StaticBody3D.new()
	stone.collision_layer = EnemyBase.LAYER_WORLD
	add_child(stone)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 4.5, 0.8)
	shape.shape = bs
	shape.position.y = 2.25
	stone.add_child(shape)
	var s := Sculpt.new(90)
	var grey := Color(0.46, 0.48, 0.53)
	s.box(Vector3(3.4, 0.3, 1.8), Vector3(0, 0.15, 0), grey.darkened(0.2), Vector3.ZERO, Vector2(0.94, 0.9))
	s.box(Vector3(2.4, 3.7, 0.8), Vector3(0, 1.85, 0), grey, Vector3.ZERO, Vector2(0.94, 1.0))
	s.box(Vector3(2.25, 0.85, 0.8), Vector3(0, 4.1, 0), grey, Vector3.ZERO, Vector2(0.55, 1.0))
	# A serpent border, and the name someone scratched out.
	s.layer = Sculpt.Layer.GLOW
	var gold := Color(0.95, 0.72, 0.32)
	for side: float in [-1.0, 1.0]:
		var last := Vector3(side * 0.95, 0.4, 0.42)
		for i in range(1, 19):
			var t := i / 18.0
			var p := Vector3(side * (0.95 - t * 0.12 + sin(t * 20.0) * 0.06 - smoothstep(0.86, 1.0, t) * 0.5), 0.4 + t * 3.9, 0.42)
			s.quad(last + Vector3(-0.035, 0, 0), last + Vector3(0.035, 0, 0), p + Vector3(0.035, 0, 0), p + Vector3(-0.035, 0, 0), gold)
			last = p
	RuneShapes.row(s, 1, 4, Vector3(0, 0.75, 0.42), 0.4, 0.36, gold)
	s.layer = Sculpt.Layer.SOLID
	for i in 7:
		s.box(Vector3(1.3, 0.05, 0.03), Vector3(s.rng.randf_range(-0.1, 0.1), 0.72 + i * 0.08, 0.425), Color(0.12, 0.12, 0.14), Vector3(0, 0, s.rng.randf_range(-24, 24)))
	s.commit(stone, 0.0, 1.0)
	Greybox.label(self, "Hrafnkel's Runestone", Vector3(0, 5.2, 0), 40)
	set_grooves(3)


func set_grooves(n: int) -> void:
	grooves = n
	for g in _groove_meshes:
		g.queue_free()
	_groove_meshes.clear()
	for i in n:
		var g := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.35, minf(0.6, 2.7 / n), 0.1)
		g.mesh = m
		g.material_override = Greybox.material(Color(0.15, 0.15, 0.15))
		g.position = Vector3(0, 3.8 - i * minf(0.75, 3.4 / n), 0.45)
		add_child(g)
		_groove_meshes.append(g)
	carved_count = 0


func reset_carving() -> void:
	carved_count = 0
	for g in _groove_meshes:
		g.material_override = Greybox.material(Color(0.15, 0.15, 0.15))


func current_prompt(p: Player) -> String:
	if not active:
		return ""
	if _channel >= 0.0:
		return "Carving... %.1fs" % (CARVE_SECONDS - _channel)
	if p.carrying == &"name_rune":
		return "Carve the Name Rune (stand still 2s)"
	return ""


func interact(p: Player) -> void:
	if active and p.carrying == &"name_rune" and _channel < 0.0:
		_channel = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if _channel < 0.0:
		return
	var p := get_player()
	if p == null or p.is_dead or p.carrying != &"name_rune" or p.is_moving or flat_distance(p.global_position) > use_radius:
		_channel = -1.0
		return
	# Solo: damage never interrupts the carve (dungeon spec D14).
	_channel += delta
	if _channel >= CARVE_SECONDS:
		_channel = -1.0
		p.carrying = &""
		if carved_count < _groove_meshes.size():
			_groove_meshes[carved_count].material_override = Greybox.material(Color(1.0, 0.85, 0.3), 3.0)
		carved_count += 1
		Fx.burst(get_parent(), global_position + Vector3(0, 3, 0), Color(1.0, 0.85, 0.3), 2.0)
		carved.emit()

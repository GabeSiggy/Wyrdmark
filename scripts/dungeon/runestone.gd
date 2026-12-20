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
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 4.5, 0.8)
	mi.mesh = bm
	mi.material_override = Greybox.material(Color(0.38, 0.38, 0.42))
	mi.position.y = 2.25
	stone.add_child(mi)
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
		m.size = Vector3(0.35, 0.6, 0.1)
		g.mesh = m
		g.material_override = Greybox.material(Color(0.15, 0.15, 0.15))
		g.position = Vector3(0, 3.8 - i * 0.75, 0.45)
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

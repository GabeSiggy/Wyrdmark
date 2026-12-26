class_name Runestone
extends Interactable
## Hrafnkel's defaced runestone. In phase 3, carry a Name Rune here and use it to carve (2s).
## Several party members can carve at once. In parties of 3 or more the last two runes must be carved
## together, one on each face of the stone (dungeon spec D55).

signal carved

const CARVE_SECONDS := 2.0

var active: bool = false
var grooves: int = 3
var carved_count: int = 0
## True when the last two runes need two carvers. Hrafnkel sets it, and drops it if only one player stands.
var pair_finish: bool = false
## Who is carving: network id -> seconds so far.
var _channels: Dictionary = {}
var _groove_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	host_only = true
	Net.things.register(self, &"runestone")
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
	Greybox.label(self, "Corran's Oathstone", Vector3(0, 5.2, 0), 40)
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
	_channels.clear()
	_show_carved(0)


## The last two runes are left and they need two carvers.
func needs_pair() -> bool:
	return pair_finish and grooves - carved_count == 2


## 1 on the front face, -1 behind the stone.
func _face_of(at: Vector3) -> int:
	return 1 if to_local(at).z >= 0.0 else -1


func current_prompt(p: Player) -> String:
	if not active:
		return ""
	if _channels.has(p.peer_id):
		var left: float = CARVE_SECONDS - _channels[p.peer_id]
		return "Swearing... %.1fs" % left if left > 0.0 else "Hold! A friend must swear at the other face"
	if p.carrying == &"name_rune":
		return "Swear the Broken Vow (stand still 2s)" + (". The last two go together, one on each face" if needs_pair() else "")
	return ""


func interact(p: Player) -> void:
	if active and p.carrying == &"name_rune" and not _channels.has(p.peer_id):
		_channels[p.peer_id] = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if not Net.is_authority():
		return
	var ready: Array[Player] = []
	for peer: int in _channels.keys():
		var p := Net.member(peer)
		if not active or p == null or p.is_dead or p.carrying != &"name_rune" or p.is_moving or flat_distance(p.global_position) > use_radius:
			_channels.erase(peer)
			continue
		# Damage never interrupts the carve (dungeon spec D14).
		_channels[peer] = minf(_channels[peer] + delta, CARVE_SECONDS)
		if _channels[peer] >= CARVE_SECONDS:
			ready.append(p)
	if needs_pair():
		for a in ready:
			for b in ready:
				if _face_of(a.global_position) > _face_of(b.global_position):
					_carve(a)
					_carve(b)
					return
		return
	for p in ready:
		_carve(p)
		if needs_pair():
			return


func _carve(p: Player) -> void:
	_channels.erase(p.peer_id)
	p.carry(&"")
	_show_carved(carved_count + 1)
	Fx.burst(get_parent(), global_position + Vector3(0, 3, 0), Color(1.0, 0.85, 0.3), 2.0)
	carved.emit()


func _show_carved(n: int) -> void:
	carved_count = n
	for i in _groove_meshes.size():
		_groove_meshes[i].material_override = Greybox.material(Color(1.0, 0.85, 0.3), 3.0) if i < n else Greybox.material(Color(0.15, 0.15, 0.15))


func net_info() -> Dictionary:
	var seconds: Dictionary = {}
	for peer: int in _channels:
		seconds[peer] = snappedf(_channels[peer], 0.1)
	return {"active": active, "grooves": grooves, "carved": carved_count, "pair": pair_finish, "channels": seconds}


func apply_net_info(info: Dictionary) -> void:
	active = info["active"]
	pair_finish = info["pair"]
	_channels = info["channels"]
	if grooves != info["grooves"]:
		set_grooves(info["grooves"])
	if carved_count != info["carved"]:
		_show_carved(info["carved"])

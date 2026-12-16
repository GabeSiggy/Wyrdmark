class_name Pack
extends Node3D
## A trash pack: a fixed core plus extra members for each player beyond the first
## (dungeon spec "Pack sizes"). Pulling one member pulls the whole pack.

signal cleared(pack: Pack)

@export var pack_name: String = "Pack"
@export var core: Array[StringName] = []
## Added one at a time for each extra player.
@export var extras: Array[StringName] = []

var _members: Array[EnemyBase] = []
var is_cleared: bool = false


func _ready() -> void:
	var ids := core.duplicate()
	for i in clampi(Game.party_size - 1, 0, extras.size()):
		ids.append(extras[i])
	var n := ids.size()
	for i in n:
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		assert(d != null, "Missing enemy " + str(ids[i]))
		var e := Enemy.from_data(d)
		e.pack = self
		var offset := Vector3((i - (n - 1) * 0.5) * 3.0, 0, (i % 2) * 2.0)
		add_child(e)
		e.global_position = global_position + offset
		e.spawn_position = e.global_position
		e.face_toward(global_position + Vector3(0, 0, 10))
		e.aggroed.connect(_on_member_aggro)
		e.died.connect(_on_member_died)
		_members.append(e)


func members() -> Array[EnemyBase]:
	return _members


func _on_member_aggro() -> void:
	for m in _members:
		if not m.is_dead:
			(m as Enemy).engage()


func _on_member_died(_e: EnemyBase) -> void:
	for m in _members:
		if not m.is_dead:
			return
	if not is_cleared:
		is_cleared = true
		cleared.emit(self)


func reset_pack() -> void:
	for m in _members:
		m.reset_enemy()


## Developer skip: remove the pack without a fight.
func skip() -> void:
	for m in _members:
		if not m.is_dead:
			m.is_dead = true
			m.visible = false
			m.collision_layer = 0
			m.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_cleared:
		is_cleared = true
		cleared.emit(self)

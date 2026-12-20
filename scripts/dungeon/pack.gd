class_name Pack
extends Node3D
## A trash pack: a fixed core plus extra members for each player beyond the first
## (dungeon spec "Pack sizes"). Pulling one member pulls the whole pack. An idle pack also joins
## when it sees a fight close by in front of it (social aggro), so where you fight matters.

signal cleared(pack: Pack)

@export var pack_name: String = "Pack"
@export var core: Array[StringName] = []
## Added one at a time for each extra player.
@export var extras: Array[StringName] = []

var _members: Array[EnemyBase] = []
var is_cleared: bool = false
var _look_timer: float = 0.0
var _radius: float = 12.0
var _cone_cos: float = 0.7071


func _ready() -> void:
	add_to_group(&"packs")
	var dd := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	if dd != null:
		_radius = dd.social_aggro_radius
		_cone_cos = cos(deg_to_rad(dd.social_aggro_cone_degrees * 0.5))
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


func _process(delta: float) -> void:
	_look_timer -= delta
	# Social aggro is world logic: only the host (or solo) runs it.
	if not Net.is_authority() or _look_timer > 0.0 or is_cleared or is_engaged():
		return
	_look_timer = 0.25
	if sees_a_fight():
		Game.log_text("%s sees the fight and joins in!" % pack_name)
		print("social aggro: %s joins at t=%.1f" % [pack_name, Game.time])
		_on_member_aggro()


func is_engaged() -> bool:
	for m in _members:
		if not m.is_dead and m.in_combat:
			return true
	return false


## True when an enemy from another pack is fighting within range and in front of any idle member.
func sees_a_fight() -> bool:
	for other in get_tree().get_nodes_in_group(&"packs"):
		if other == self:
			continue
		for e: EnemyBase in (other as Pack).members():
			if e.is_dead or not e.in_combat:
				continue
			for m in _members:
				if m.is_dead:
					continue
				if SocialAggro.can_see(m.global_position, m.forward(), e.global_position, _radius, _cone_cos):
					return true
	return false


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

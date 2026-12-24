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

## Patrol (dungeon spec D37): a loop of points the pack walks while idle. Empty = it stands still.
@export var patrol_points: Array[Vector3] = []
@export var patrol_speed: float = 2.0

var _members: Array[EnemyBase] = []
var _patrol_index: int = 0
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
	# Same seed on every machine in a party, so friends see the same members as the host.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.level_seed, get_tree().get_nodes_in_group(&"packs").size()])
	var base: Array[StringName] = core.duplicate()
	for i in clampi(Game.party_size - 1, 0, extras.size()):
		base.append(extras[i])
	# D34: members may swap for another enemy of their family, so pulls differ run to run.
	var ids := base
	var jitter := 0.0
	var turn := 0.0
	if dd != null:
		var rolls: Array[float] = []
		for i in base.size() * 2:
			rolls.append(rng.randf())
		ids = PackRoll.roll_members(base, dd.member_swaps, dd.member_swap_chance, rolls)
		jitter = dd.spawn_jitter_metres
		turn = dd.spawn_jitter_degrees
	var n := ids.size()
	for i in n:
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		assert(d != null, "Missing enemy " + str(ids[i]))
		var e := Enemy.from_data(d, true)
		e.pack = self
		var offset := Vector3((i - (n - 1) * 0.5) * 3.0, 0, (i % 2) * 2.0)
		# D35: a small random nudge and turn.
		offset += Vector3(rng.randf_range(-jitter, jitter), 0, rng.randf_range(-jitter, jitter))
		add_child(e)
		e.global_position = global_position + offset
		e.spawn_position = e.global_position
		e.face_toward(e.global_position + Vector3(0, 0, 10).rotated(Vector3.UP, deg_to_rad(rng.randf_range(-turn, turn))))
		e.aggroed.connect(_on_member_aggro)
		e.died.connect(_on_member_died)
		_members.append(e)


func _process(delta: float) -> void:
	_patrol(delta)
	_look_timer -= delta
	# Social aggro is world logic: only the host (or solo) runs it.
	if not Net.is_authority() or _look_timer > 0.0 or is_cleared or is_engaged():
		return
	_look_timer = 0.25
	if sees_a_fight():
		Game.log_text("%s sees the fight and joins in!" % pack_name)
		print("social aggro: %s joins at t=%.1f" % [pack_name, Game.time])
		_on_member_aggro()


## D37: walk the loop while idle. Members ride along (they are children of the pack), and their
## reset point moves with them so a reset puts them back on the path.
func _patrol(delta: float) -> void:
	if patrol_points.size() < 2 or is_cleared or is_engaged():
		return
	var goal := patrol_points[_patrol_index]
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.3:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		return
	var step := to.normalized() * minf(patrol_speed * delta, to.length())
	global_position += step
	for m in _members:
		if not m.is_dead:
			m.spawn_position += step
			m.face_toward(m.global_position + step * 10.0)


## D37: start somewhere random on the loop, so the patrol's timing differs every run.
func start_patrol_at_random_point() -> void:
	if patrol_points.size() < 2:
		return
	var i := randi() % patrol_points.size()
	var j := (i + 1) % patrol_points.size()
	var start := patrol_points[i].lerp(patrol_points[j], randf())
	var shift := Vector3(start.x, global_position.y, start.z) - global_position
	global_position += shift
	for m in _members:
		m.spawn_position += shift
	_patrol_index = j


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

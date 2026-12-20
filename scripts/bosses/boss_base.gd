class_name BossBase
extends EnemyBase
## Shared boss behaviour: engage when the player walks into the arena, ability timers,
## chasing and auto attacks, cleanup and reset on a wipe (dungeon spec EncounterDirector).
## Once engaged, a rune wall locks the arena until the boss dies or the party wipes.

signal engaged
signal defeated(boss: BossBase)
signal event(name: StringName, info: Dictionary)

var data: BossData
var arena_center: Vector3
var arena_radius: float = 20.0
var is_engaged: bool = false
var phase: int = 1
var move_speed: float = 3.5
var reach: float = 4.0
var timers: Dictionary = {}
var _spawned: Array[Node] = []
var _attack_timer: float = 2.0
var _engage_time: float = 0.0
var _wall: MeshInstance3D = null


func setup(d: BossData) -> void:
	data = d
	display_name = d.display_name
	max_health = d.max_health * Game.enemy_health_scale()
	body_color = d.body_color
	body_height = d.body_height
	body_radius = d.body_radius
	is_boss = true


func v(key: String) -> Variant:
	return data.v(key, Game.party_size)


func f(key: String) -> float:
	return float(v(key))


func dmg(amount: float) -> float:
	return amount * Game.enemy_damage_scale()


## The player boss mechanics aim at: you while you live (the host in a party), else a living
## friend. Mechanics for every party member are online co-op task N-T8.
func player() -> Player:
	var local := get_tree().get_first_node_in_group(&"player") as Player
	if local != null and not local.is_dead:
		return local
	var t := attack_target()
	return t if t != null else local


func fight_time() -> float:
	return Game.time - _engage_time


## Remember something this fight created so a reset can remove it.
func track(n: Node) -> Node:
	_spawned.append(n)
	return n


func engage() -> void:
	if is_engaged or is_dead:
		return
	is_engaged = true
	in_combat = true
	_engage_time = Game.time
	timers.clear()
	_start_timers()
	Game.announce("%s engages! The arena is sealed." % display_name, Color(1.0, 0.6, 0.3))
	_raise_wall()
	engaged.emit()


## A see-through rune wall around the arena (simple shape, cheap on a laptop).
func _raise_wall() -> void:
	if _wall != null:
		return
	_wall = MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = arena_radius
	m.bottom_radius = arena_radius
	m.height = 5.0
	m.cap_top = false
	m.cap_bottom = false
	m.radial_segments = 48
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.85, 1.0, 0.18)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = mat
	_wall.mesh = m
	get_parent().add_child(_wall)
	_wall.global_position = Vector3(arena_center.x, global_position.y + 2.0, arena_center.z)


func _lower_wall() -> void:
	if _wall != null and is_instance_valid(_wall):
		_wall.queue_free()
	_wall = null


## Keep the player inside the sealed arena.
func _hold_in_arena(p: Player) -> void:
	var to := Vector3(p.global_position.x - arena_center.x, 0.0, p.global_position.z - arena_center.z)
	var limit := arena_radius - 0.6
	if to.length() > limit:
		var inside := arena_center + to.normalized() * limit
		p.global_position = Vector3(inside.x, p.global_position.y, inside.z)
		p.external_velocity.x = 0.0
		p.external_velocity.z = 0.0


func _on_damaged(_hit: HitInfo) -> void:
	engage()


## Subclasses set their first timers here.
func _start_timers() -> void:
	pass


## True once per interval: counts down timers[id] and refills it.
func every(id: StringName, interval: float) -> bool:
	if not timers.has(id):
		timers[id] = interval
	if timers[id] <= 0.0:
		timers[id] = interval
		return true
	return false


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	if is_puppet():
		# A friend's copy: the host runs the fight, but the arena wall holds you in (spec N18).
		var me := get_tree().get_first_node_in_group(&"player") as Player
		if is_engaged and me != null and not me.is_dead:
			_hold_in_arena(me)
		return
	var p := player()
	if p == null:
		return
	if not is_engaged:
		for m in Party.alive(get_tree()):
			if _flat(m.global_position, arena_center) <= arena_radius * 0.75:
				engage()
				break
		return
	if p.is_dead:
		return
	_hold_in_arena(p)
	for k in timers.keys():
		timers[k] -= delta
	_boss_tick(delta, p)


func _boss_tick(_delta: float, _p: Player) -> void:
	pass


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walk toward the player and swing when close.
func melee(delta: float, _p: Player, damage: float, interval: float = 2.0) -> void:
	var p := attack_target()
	if p == null:
		return
	if not is_casting():
		face_toward(p.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0 and _flat(global_position, p.global_position) <= reach + 0.8 and not is_casting():
		_attack_timer = interval
		p.take_damage(dmg(damage), &"physical", display_name)


func desired_velocity() -> Vector3:
	if not is_engaged or is_dead or is_casting() or not _wants_to_move():
		return Vector3.ZERO
	var p := attack_target()
	if p == null or p.is_dead:
		return Vector3.ZERO
	var to := p.global_position - global_position
	to.y = 0.0
	if to.length() > reach * 0.9:
		return to.normalized() * move_speed
	return Vector3.ZERO


func _wants_to_move() -> bool:
	return true


## Next few abilities for the boss frame.
func status_text() -> String:
	var parts: Array[String] = []
	if phase > 1 or has_method(&"phase_name"):
		parts.append(call(&"phase_name") if has_method(&"phase_name") else "Phase %d" % phase)
	if is_casting():
		parts.append("Casting " + cast_name)
	return "   ".join(parts)


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			if n is EnemyBase:
				(n as EnemyBase).died.emit(n)
			n.queue_free()
	_spawned.clear()


func reset_boss() -> void:
	_cleanup()
	_lower_wall()
	is_engaged = false
	phase = 1
	timers.clear()
	_attack_timer = 2.0
	reset_enemy()
	_on_reset()


func _on_reset() -> void:
	pass


func _die() -> void:
	_cleanup()
	_lower_wall()
	super._die()
	Game.announce("%s is defeated!" % display_name, Color(0.6, 1.0, 0.6))
	defeated.emit(self)

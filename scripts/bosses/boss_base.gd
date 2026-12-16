class_name BossBase
extends EnemyBase
## Shared boss behaviour: engage when the player walks into the arena, ability timers,
## chasing and auto attacks, cleanup and reset on a wipe (dungeon spec EncounterDirector).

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


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func fight_time() -> float:
	return Time.get_ticks_msec() / 1000.0 - _engage_time


## Remember something this fight created so a reset can remove it.
func track(n: Node) -> Node:
	_spawned.append(n)
	return n


func engage() -> void:
	if is_engaged or is_dead:
		return
	is_engaged = true
	in_combat = true
	_engage_time = Time.get_ticks_msec() / 1000.0
	timers.clear()
	_start_timers()
	Game.announce("%s engages!" % display_name, Color(1.0, 0.6, 0.3))
	engaged.emit()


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
	var p := player()
	if p == null:
		return
	if not is_engaged:
		if not p.is_dead and _flat(p.global_position, arena_center) <= arena_radius * 0.75:
			engage()
		return
	if p.is_dead:
		return
	if _flat(p.global_position, arena_center) > arena_radius + 30.0:
		Game.announce("%s resets." % display_name, Color(0.8, 0.8, 0.8))
		reset_boss()
		return
	for k in timers.keys():
		timers[k] -= delta
	_boss_tick(delta, p)


func _boss_tick(_delta: float, _p: Player) -> void:
	pass


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walk toward the player and swing when close.
func melee(delta: float, p: Player, damage: float, interval: float = 2.0) -> void:
	if not is_casting():
		face_toward(p.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0 and _flat(global_position, p.global_position) <= reach + 0.8 and not is_casting():
		_attack_timer = interval
		p.take_damage(dmg(damage), &"physical", display_name)


func desired_velocity() -> Vector3:
	if not is_engaged or is_dead or is_casting() or not _wants_to_move():
		return Vector3.ZERO
	var p := player()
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
	super._die()
	Game.announce("%s is defeated!" % display_name, Color(0.6, 1.0, 0.6))
	defeated.emit(self)

class_name BossBase
extends EnemyBase
## Shared boss behaviour: engage when the player walks into the arena, ability timers,
## chasing and auto attacks, cleanup and reset on a wipe (dungeon spec EncounterDirector).
## Once engaged, rune walls seal the arena's doorways until the boss dies or the party wipes.

signal engaged
signal defeated(boss: BossBase)
signal event(name: StringName, info: Dictionary)

var data: BossData
## Metres up or down that still count as the same room.
## Further out of the room than this and you are fetched to its door, not pushed back in a straight line.
const LEFT_BEHIND := 10.0
const SAME_FLOOR := 5.0

var arena_center: Vector3
var arena_radius: float = 20.0
## Doorways sealed by rune walls when the fight starts: centre of each gap and its width.
var door_centers: Array[Vector3] = []
var door_widths: Array[float] = []
## How far each doorway is turned, in degrees. Empty: every doorway runs along x.
var door_turns: Array[float] = []
## Above 0: a round arena without doorways. The fight raises a round wall this far from the middle.
var ring_seal: float = 0.0
## The room's extent along the route (z of entrance and back), used to keep the player inside.
var arena_z_range: Vector2 = Vector2.ZERO
var is_engaged: bool = false
var phase: int = 1
var move_speed: float = 3.5
var reach: float = 4.0
var timers: Dictionary = {}
var _spawned: Array[Node] = []
var _attack_timer: float = 2.0
var _engage_time: float = 0.0
var _walls: Array[StaticBody3D] = []
## The host's status line, on a friend's machine.
var _host_status: String = ""


func _ready() -> void:
	super._ready()
	Net.things.register(self, &"boss")


## What friends' boss frames show. Subclasses add to it.
func net_info() -> Dictionary:
	return {"status": call(&"phase_name") if has_method(&"phase_name") else ""}


func apply_net_info(info: Dictionary) -> void:
	_host_status = info["status"]


func setup(d: BossData) -> void:
	data = d
	display_name = d.display_name
	max_health = d.max_health * Game.enemy_health_scale() * Game.affix_scale(&"boss_health")
	body_color = d.body_color
	body_height = d.body_height
	body_radius = d.body_radius
	reach = f("reach")
	move_speed = f("move_speed")
	is_boss = true


func v(key: String) -> Variant:
	return data.v(key, Game.party_size)


func f(key: String) -> float:
	return float(v(key))


## A number that may be different every time, such as the gap until the next cast (NB2).
func roll(key: String) -> float:
	return data.roll(key, Game.party_size)


func dmg(amount: float) -> float:
	return amount * Game.enemy_damage_scale() * Game.affix_scale(&"boss_damage") * outgoing_damage_multiplier()


## Whether the fight can go on, and someone to look at: you while you live (the host in a party),
## else a living friend. Mechanics pick from party() instead, so they reach everyone (N14, N15).
func player() -> Player:
	var local := get_tree().get_first_node_in_group(&"player") as Player
	if local != null and not local.is_dead:
		return local
	var t := attack_target() as Player
	return t if t != null else local


## Every living party member, on every machine.
func party() -> Array[Player]:
	return Party.alive(get_tree())


## A random living member, or one of `prefer` when that list has anyone.
func random_member(prefer: Array[Player] = []) -> Player:
	var from := prefer if not prefer.is_empty() else party()
	return from.pick_random() if not from.is_empty() else null


## Who he is fighting: the threat target if it is a player, else `p`.
func aim_target(p: Player) -> Player:
	var t := attack_target() as Player
	return t if t != null else p


## Hurts every member standing in the warning. Returns who was hit.
func hit_all_in(t: Telegraph, amount: float, school: StringName, source: String) -> Array[Player]:
	var hit := Party.in_telegraph(get_tree(), t)
	for m in hit:
		m.take_damage(amount, school, source)
	return hit


## A boss call that every party member sees.
func call_out(text: String, color: Color) -> void:
	Net.announce_all(text, color)


## An enemy that belongs to this fight and goes away with it.
func spawn_add(d: EnemyData, at: Vector3) -> Enemy:
	var e := Enemy.from_data(d)
	e.position = at
	get_parent().add_child(e)
	e.global_position = at
	e.spawn_position = at
	e.engage()
	track(e)
	return e


## Morrigh listens to this: healing done by any party member.
func on_party_healed(_healed: float) -> void:
	pass


func fight_time() -> float:
	return Game.time - _engage_time


## Remember something this fight created so a reset can remove it.
func track(n: Node) -> Node:
	_spawned.append(n)
	return n


# A client has no authoritative timers. Losing the connection during
# teardown must not promote its ongoing fight to a local simulation.
var _remote_fight := false


func is_puppet() -> bool:
	return (is_engaged and _remote_fight) or super.is_puppet()


func engage() -> void:
	if is_engaged or is_dead:
		return
	_remote_fight = super.is_puppet()
	is_engaged = true
	in_combat = true
	_engage_time = Game.time
	timers.clear()
	if not is_puppet():
		_start_timers()
	Game.announce("%s engages! The arena is sealed." % display_name, Color(1.0, 0.6, 0.3))
	_raise_wall()
	engaged.emit()


## See-through rune walls across the arena's doorways (entrance and exit), not a ring
## around the boss (dungeon spec D27). Each wall is a simple box with collision.
func _raise_wall() -> void:
	if not _walls.is_empty():
		return
	for i in door_centers.size():
		var width: float = door_widths[i] if i < door_widths.size() else 10.0
		_wall_piece(door_centers[i], width + 1.0, deg_to_rad(door_turns[i]) if i < door_turns.size() else 0.0)
	if ring_seal > 0.0:
		const PIECES := 24
		for i in PIECES:
			var a := TAU * i / PIECES
			_wall_piece(arena_center + Vector3(sin(a), 0, cos(a)) * ring_seal, 2.0 * ring_seal * tan(PI / PIECES) + 0.4, a)


func _wall_piece(at: Vector3, width: float, turn: float) -> void:
	var size := Vector3(width, 5.0, 0.6)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.85, 1.0, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	body.add_child(mesh)
	get_parent().add_child(body)
	body.global_position = Vector3(at.x, global_position.y + 2.5, at.z)
	body.global_rotation.y = turn
	_walls.append(body)


func _lower_wall() -> void:
	for w in _walls:
		if is_instance_valid(w):
			w.queue_free()
	_walls.clear()


## Keep the player inside the sealed room. The doorway walls block walking out; this catches
## a player who was outside the room when the fight began, or who dashed through a wall.
func _hold_in_arena(p: Player) -> void:
	if p.flying:
		return
	if ring_seal > 0.0 and absf(p.global_position.y - arena_center.y) < SAME_FLOOR * 2.0 and _flat(p.global_position, arena_center) > ring_seal - 0.8:
		var in_ring := (p.global_position - arena_center).slide(Vector3.UP).normalized() * (ring_seal - 1.0)
		p.global_position.x = arena_center.x + in_ring.x
		p.global_position.z = arena_center.z + in_ring.z
	if arena_z_range == Vector2.ZERO:
		return
	var lo := minf(arena_z_range.x, arena_z_range.y) + 1.0
	var hi := maxf(arena_z_range.x, arena_z_range.y) - 1.0
	if not door_centers.is_empty() and (p.global_position.z < lo - LEFT_BEHIND or p.global_position.z > hi + LEFT_BEHIND):
		# Still at the start, or in another room: the walls and heights there are different (N37).
		p.velocity = Vector3.ZERO
		p.external_velocity = Vector3.ZERO
		p.global_position = door_centers[0].move_toward(arena_center, 3.0) + Vector3(randf_range(-1.0, 1.0), 0.3, 0)
		Game.announce("The fight has begun. You are brought in.", Color(0.8, 0.9, 1.0))
		return
	if p.global_position.z < lo or p.global_position.z > hi:
		p.global_position.z = clampf(p.global_position.z, lo, hi)
		p.external_velocity.x = 0.0
		p.external_velocity.z = 0.0


## Developer skip (F11): take the boss out of the run without a kill or loot, and stop
## anything it was doing to the player (pulls, walls, adds).
func skip_boss() -> void:
	if is_dead:
		return
	_cleanup()
	_lower_wall()
	is_engaged = false
	in_combat = false
	timers.clear()
	is_dead = true
	visible = false
	collision_layer = 0
	process_mode = Node.PROCESS_MODE_DISABLED
	for m in Party.members(get_tree()):
		m.cancel_pull()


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
			# Not someone on a floor above or below (the Salt Court has five).
			if not m.flying and absf(m.global_position.y - arena_center.y) < SAME_FLOOR and _flat(m.global_position, arena_center) <= arena_radius * 0.75:
				engage()
				break
		return
	if p.is_dead:
		return
	for m in party():
		if not (m is RemotePlayer):
			_hold_in_arena(m)
	for k in timers.keys():
		timers[k] -= delta
	_boss_tick(delta, p)


func _boss_tick(_delta: float, _p: Player) -> void:
	pass


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walk toward the threat target and swing when close (group roles spec G3). Solo the target is
## the player; p is the fallback when nobody is on the threat table.
func melee(delta: float, p: Player, damage: float, interval: float = 2.0) -> void:
	var t := attack_target()
	if t != null:
		_melee_at(delta, t, damage, interval)
	elif p != null and not is_hidden(p):
		_melee_at(delta, p, damage, interval)


func _melee_at(delta: float, p: Node3D, damage: float, interval: float) -> void:
	if not is_casting():
		face_toward(p.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0 and _flat(global_position, p.global_position) <= reach + 0.8 and not is_casting():
		_attack_timer = interval
		pose_tell(&"melee_swing")
		p.call(&"take_damage", dmg(damage), &"physical", display_name)


func desired_velocity() -> Vector3:
	if not is_engaged or is_dead or is_casting() or not _wants_to_move():
		return Vector3.ZERO
	var p := attack_target()
	if p == null:
		return Vector3.ZERO
	if _gap_to(p.global_position) > reach * 0.9:
		var to := way_to(p.global_position) - global_position
		to.y = 0.0
		return to.normalized() * move_speed
	return Vector3.ZERO


func _wants_to_move() -> bool:
	return true


## Next few abilities for the boss frame.
func status_text() -> String:
	var parts: Array[String] = []
	if is_puppet():
		parts.append(_host_status)
	elif phase > 1 or has_method(&"phase_name"):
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
	if model != null:
		model.cancel_tells()
	_cleanup()
	_lower_wall()
	is_engaged = false
	phase = 1
	timers.clear()
	_attack_timer = 2.0
	reset_enemy()
	# The host decides runes, water and graves; friends get them through Net.things.
	if not is_puppet():
		_on_reset()


func _on_reset() -> void:
	pass


## Also brings back a boss that was beaten or skipped (admin panel, AP5).
func rise_again() -> void:
	super.rise_again()
	reset_boss()


func _die() -> void:
	if model != null:
		model.cancel_tells()
	_cleanup()
	_lower_wall()
	super._die()
	Game.announce("%s is defeated!" % display_name, Color(0.6, 1.0, 0.6))
	defeated.emit(self)

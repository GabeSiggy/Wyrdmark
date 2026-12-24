class_name EventSite
extends Node3D
## One place in an open zone where dynamic events happen (zone spec Z9 to Z17). The level builds
## the scenery and fills in `spawn_points`, `rings` and `structure`; the ZoneDirector starts
## events here. The site spawns the event's enemies and feeds ZoneEventLogic what happens.

signal event_ended(site: EventSite, logic: ZoneEventLogic)

@export var site_name: StringName
## Where waves, holders and the champion appear.
var spawn_points: Array[Vector3] = []
## Capture rings (cairn centres).
var rings: Array[Vector3] = []
var ring_radius: float = 6.0
## Defend target, if this site has one.
var structure: EventStructure = null
var zone: ZoneData

var logic: ZoneEventLogic = null
## The champion of a champion event, for its health bar on the banner.
var champion: Enemy = null
var enemies: Array[EventEnemy] = []
var _ring_markers: Array[MeshInstance3D] = []


func is_busy() -> bool:
	return logic != null and logic.is_running()


func start(d: ZoneEventData) -> void:
	_clear_enemies()
	logic = ZoneEventLogic.new(d)
	if d.kind == &"defend" and structure != null:
		structure.reset_health(d.structure_health)
	if d.kind == &"capture":
		_show_rings(true)
	if d.champion != &"":
		var c := _spawn(d.champion, _spawn_point(0))
		champion = c
		c.died.connect(func(_e: EnemyBase) -> void: logic.champion_dead = true)
		logic.alive_enemies += 1
	Game.announce("Event: %s. %s" % [d.title, d.objective], Color(1.0, 0.8, 0.35))


## Players taking part: every party member inside the radius (co-op uses the "party" group;
## offline it is just you).
func participants() -> Array[Player]:
	var out: Array[Player] = []
	if logic == null:
		return out
	for p in ZoneDirector.party_members(get_tree()):
		if not p.is_dead and _flat(p.global_position, global_position) <= logic.data.radius:
			out.append(p)
	return out


func _process(delta: float) -> void:
	if logic == null or not logic.is_running() or not ZoneDirector.is_authority(self):
		return
	var d := logic.data
	var people := participants()
	for p in people:
		logic.join(ZoneDirector.member_id(p))
	# Objective points: defending inside the hut's ring.
	if d.kind == &"defend" and structure != null:
		logic.damage_structure(maxf(logic.structure_health - structure.health, 0.0))
		for p in people:
			if _flat(p.global_position, structure.global_position) <= structure.ring_radius:
				logic.add_score(ZoneDirector.member_id(p), zone.objective_points_per_second * delta)
	# Capture: carve each ring with whoever stands in it; an enemy inside pauses it.
	if d.kind == &"capture":
		for i in rings.size():
			if i >= logic.carve.size() or logic.carve[i] >= 1.0:
				continue
			var inside: Array[Player] = []
			for p in people:
				if _flat(p.global_position, rings[i]) <= ring_radius:
					inside.append(p)
			var foes := 0
			for e in enemies:
				if is_instance_valid(e) and not e.is_dead and _flat(e.global_position, rings[i]) <= ring_radius:
					foes += 1
			var before := logic.carve[i]
			logic.carve_ring(i, inside.size(), foes, delta)
			if logic.carve[i] > before:
				for p in inside:
					logic.add_score(ZoneDirector.member_id(p), zone.objective_points_per_second * delta)
			if logic.carve[i] >= 1.0 and before < 1.0:
				_mark_ring_done(i)
				Game.announce("Waystone %d of %d carved." % [logic.rings_done(), rings.size()], Color(0.5, 0.9, 1.0))
	# Waves (Z15: one extra enemy per extra participant).
	while logic.wants_wave():
		_spawn_wave(maxi(people.size(), 1))
	logic.tick(delta)
	if not logic.is_running():
		_finish()


func _spawn_wave(count_players: int) -> void:
	var d := logic.data
	var ids := ZoneRules.wave_members(d.wave_enemies, d.extras, count_players)
	var base := _spawn_point(logic.waves_spawned)
	if d.kind == &"capture" and rings.size() > 0:
		# Wights claw up out of a cairn that isn't carved yet.
		var open: Array[Vector3] = []
		for i in rings.size():
			if logic.carve[i] < 1.0:
				open.append(rings[i])
		base = open[logic.waves_spawned % open.size()] if open.size() > 0 else rings[0]
	var n := ids.size()
	for i in n:
		var offset := Vector3((i - (n - 1) * 0.5) * 2.5, 0, (i % 2) * 2.0)
		_spawn(ids[i], base + offset)
	logic.on_wave_spawned(n)
	if d.waves > 1:
		Game.log_text("%s: wave %d of %d." % [d.title, logic.waves_spawned, d.waves])


func _spawn(id: StringName, at: Vector3) -> EventEnemy:
	var ed := load("res://data/enemies/%s.tres" % id) as EnemyData
	assert(ed != null, "Missing enemy " + str(id))
	var e := EventEnemy.make(ed)
	if logic.data.kind == &"defend":
		e.objective = structure
	get_parent().add_child(e)
	e.global_position = at
	e.spawn_position = at
	e.face_toward(global_position)
	e.died.connect(_on_enemy_died)
	e.damaged.connect(_on_enemy_damaged)
	enemies.append(e)
	# Kill and capture enemies come at you; defend raiders head for the hut first.
	if logic.data.kind == &"capture":
		e.engage()
	return e


func _on_enemy_died(_e: EnemyBase) -> void:
	if logic != null:
		logic.on_enemy_died()


func _on_enemy_damaged(_e: EnemyBase, hit: HitInfo) -> void:
	if logic != null and logic.is_running() and hit.source is Player:
		logic.add_score(ZoneDirector.member_id(hit.source as Player), hit.amount)


# ---------------------------------------------------------------- co-op (zone spec "Co-op readiness")

## Host: this event as plain data, with the champion's id so friends can show its health.
func net_state() -> Dictionary:
	var s := logic.to_dict()
	s["champion"] = champion.net_id if champion != null and is_instance_valid(champion) else 0
	s["max_structure"] = structure.max_health if structure != null else 0.0
	return s


## A friend's copy: show the host's event. The enemies arrive as normal enemy copies.
func apply_net_state(d: ZoneEventData, s: Dictionary) -> void:
	if logic == null or logic.data != d or not logic.is_running():
		logic = ZoneEventLogic.new(d)
		champion = null
		if d.kind == &"defend" and structure != null:
			structure.reset_health(d.structure_health)
		if d.kind == &"capture":
			_show_rings(true)
		Game.announce("Event: %s. %s" % [d.title, d.objective], Color(1.0, 0.8, 0.35))
	var before := logic.carve.duplicate()
	logic.from_dict(s)
	for i in logic.carve.size():
		if logic.carve[i] >= 1.0 and before[i] < 1.0:
			_mark_ring_done(i)
	if d.kind == &"defend" and structure != null:
		structure.set_health(logic.structure_health)
	if champion == null or not is_instance_valid(champion):
		champion = Net.registry.get_obj(int(s.get("champion", 0))) as Enemy


func finish_copy() -> void:
	_show_rings(false)


func _finish() -> void:
	_show_rings(false)
	# Enemies still standing when an event ends leave the field (the champion wanders off,
	# the wights sink back into their cairns).
	_clear_enemies()
	event_ended.emit(self, logic)


func _clear_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead:
			e._fade()
	enemies.clear()


## Every living event enemy forgets the player (used when the player dies, so raiders go back
## to the hut instead of camping the respawn).
func drop_combat() -> void:
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead:
			e.in_combat = false
			e.threat.clear()
			e.cancel_cast()


func _spawn_point(i: int) -> Vector3:
	if spawn_points.is_empty():
		return global_position
	return spawn_points[i % spawn_points.size()]


func _show_rings(on: bool) -> void:
	if on and _ring_markers.is_empty():
		for r in rings:
			var mi := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = ring_radius - 0.15
			torus.outer_radius = ring_radius
			mi.mesh = torus
			mi.scale = Vector3(1, 0.15, 1)
			mi.material_override = Greybox.material(Color(1.0, 0.8, 0.3), 2.0)
			get_parent().add_child(mi)
			mi.global_position = r + Vector3(0, 0.1, 0)
			_ring_markers.append(mi)
	elif not on:
		for m in _ring_markers:
			m.queue_free()
		_ring_markers.clear()


func _mark_ring_done(i: int) -> void:
	if i < _ring_markers.size():
		_ring_markers[i].material_override = Greybox.material(Color(0.4, 0.9, 1.0), 3.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

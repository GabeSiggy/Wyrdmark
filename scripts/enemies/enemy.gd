class_name Enemy
extends EnemyBase
## A trash enemy driven by an EnemyData file: walks to the player, auto-attacks,
## and uses one special ability on a timer.

signal aggroed

var data: EnemyData
var pack: Node = null
var _attack_timer: float = 1.0
var _special_timer: float = 4.0
## Part of a trash pack (not a boss add): trash health, Death Throes on Hard.
var is_trash: bool = false
var _silence_timer: float = 0.0
var _life_left: float = 0.0
var _glyph: MeshInstance3D = null
var _ward_cooldown: float = 0.0
var _active_telegraph: Telegraph = null
var _look_timer: float = randf() * 0.2
## Whether it saw its target at the last look. Without that it doesn't attack, it walks closer (D60).
var _in_sight: bool = true
## Above 0: the chase is over and it walks home, unhurt and unseeing (D61).
var _home_left: float = 0.0


## `is_trash` = part of a trash pack, so the dungeon's trash health multiplier applies.
## Boss adds pass false.
static func from_data(d: EnemyData, is_trash: bool = false) -> Enemy:
	var e := _for_brain(d.brain)
	e.data = d
	e.display_name = d.display_name
	e.max_health = d.max_health * (Game.trash_health_scale() if is_trash else Game.enemy_health_scale()) * Game.affix_scale(&"trash_health")
	e.is_trash = is_trash
	e.body_color = d.body_color
	e.body_height = d.body_height
	e.body_radius = d.body_radius
	return e


static func _for_brain(brain: StringName) -> Enemy:
	match brain:
		&"street_specialist":
			return load("res://prototypes/street_watch/specialist.gd").new()
		&"bog":
			return BogEnemy.new()
		&"changeling":
			return Changeling.new()
		&"townsfolk":
			return Townsfolk.new()
		&"collector":
			return Collector.new()
	return Enemy.new()


func _ready() -> void:
	super._ready()
	_special_timer = randf_range(3.0, 6.0)
	_silence_timer = data.silence_interval * randf_range(0.4, 0.7)
	_life_left = data.lifetime


func _make_model() -> CharacterModel:
	if data.inert:
		return BarrowPropModel.new().build(data)
	if data.rigged_model != null:
		return (RealTrashModel.new() if data.weapon_tip > 0.0 else RiggedTrashModel.new()).build(data)
	return TrashModel.new().build(data)


func _tells() -> TrashModel:
	return model as TrashModel


func dmg(amount: float) -> float:
	var m := Game.enemy_damage_scale() * Game.affix_scale(&"trash_damage") * outgoing_damage_multiplier()
	# D36: trash hits can crit.
	if randf() < _tuning().enemy_crit_chance:
		m *= _tuning().enemy_crit_multiplier
	if is_frenzied():
		m *= 1.0 + _tuning().frenzy_damage_bonus
	if Game.mark >= 1 and Game.dungeon_data() != null:
		var dd: DungeonData = Game.dungeon_data()
		m *= ThreatMath.pack_fury_multiplier(enemies_fighting_player(), dd.pack_fury_free_enemies, dd.pack_fury_per_enemy, dd.pack_fury_cap)
	return amount * m


## D29: below its Frenzy threshold.
func is_frenzied() -> bool:
	return not is_dead and ThreatMath.is_frenzied(health, max_health, data.frenzy_below)


## D32: how many enemies are in combat right now (Pack Fury counts them).
func enemies_fighting_player() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var eb := e as EnemyBase
		if eb != null and not eb.is_dead and eb.in_combat:
			n += 1
	return n


## Arcs never pull an idle pack (classes spec C8).
func can_take_arcs() -> bool:
	return in_combat or data.inert


func engage() -> void:
	if in_combat or is_dead or data.inert or is_going_home():
		return
	in_combat = true
	_in_sight = false
	_look_timer = 0.0
	aggroed.emit()


## D59: close enough, on this floor, in sight, and somewhere it can walk to.
func notices(who: Node3D) -> bool:
	if who.get(&"flying") == true or not Closeness.is_close(global_position, who.global_position, data.aggro_radius, _tuning().notice_height) or not sees(who):
		return false
	var map := WalkMap.of(self)
	return map == null or map.can_walk(global_position, who.global_position, data.aggro_radius * _tuning().notice_walk)


## D61: stop fighting and walk back to where it stood. Its pack decides when.
func go_home() -> void:
	var at := global_position
	reset_enemy()
	global_position = at
	_home_left = _tuning().go_home_seconds


func is_going_home() -> bool:
	return _home_left > 0.0


## The shield-bearer's shield: aimed abilities from in front do nothing (dungeon spec D56).
func incoming_damage_multiplier(hit: HitInfo) -> float:
	if is_going_home():
		return 0.0
	var from := hit.source as Node3D
	if data.blocks_aimed_front and hit.is_aimed and from != null and ShieldMath.is_in_front(forward(), from.global_position - global_position):
		if from is Player and not (from is RemotePlayer):
			Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "Blocked! Hit him from behind", Color(0.8, 0.85, 1.0))
		return 0.0
	return super.incoming_damage_multiplier(hit)


func knockback(from: Vector3, strength: float) -> void:
	if not data.inert:
		super.knockback(from, strength)


func pull_toward(point: Vector3, seconds: float) -> void:
	if not data.inert:
		super.pull_toward(point, seconds)


func _on_damaged(hit: HitInfo) -> void:
	engage()
	if pack is Pack:
		(pack as Pack).was_hit()
	# Aimed damage abilities break a Runeward Sentinel's Ward Glyph. Every v1 class has one
	# (Tidal Surge, Barrow Cleave, Pebble Shot); a later class without one would need CC or interrupts here.
	if hit.breaks_ward() and _glyph != null:
		_break_glyph()


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_puppet():
		return
	if data.lifetime > 0.0:
		_life_left -= delta
		if _life_left <= 0.0:
			_fade()
			return
	if data.inert:
		return
	if is_going_home():
		_home_left -= delta
		if _home_left <= 0.0 or Closeness.is_close(global_position, spawn_position, 0.8, _tuning().notice_height):
			reset_enemy()
		else:
			face_toward(global_position + velocity)
		return
	_look_timer -= delta
	if not in_combat:
		# Walking up to it pulls it (any party member, group roles spec G4).
		if _look_timer <= 0.0:
			_look_timer = _tuning().notice_seconds
			for m in party_members():
				if notices(m):
					engage()
					break
		return
	# Who to attack comes from the threat table (group roles spec G3); solo that is the player.
	var p := attack_target()
	if p == null:
		return
	if auras.has(&"stunned"):
		return
	if not is_casting():
		face_toward(p.global_position)
	if _look_timer <= 0.0:
		_look_timer = _tuning().notice_seconds
		_in_sight = sees(p)
	var dist := global_position.distance_to(p.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0 and _in_sight and dist <= data.attack_range + 0.8 and not is_casting():
		_attack_timer = data.attack_interval
		if is_frenzied():
			_attack_timer /= 1.0 + _tuning().frenzy_attack_speed_bonus
		_auto_attack(p)
	_special_timer -= delta
	_ward_cooldown -= delta
	if _special_timer <= 0.0 and _in_sight and not is_casting() and not auras.has(&"locked_out"):
		_special_timer = data.special_interval
		_do_special(p)
	# D30: Drowning Hush (interruptible silence).
	if data.silence_interval > 0.0:
		_silence_timer -= delta
		if _silence_timer <= 0.0 and _in_sight and not is_casting() and not auras.has(&"locked_out"):
			_silence_timer = data.silence_interval
			start_cast(data.silence_name, _slowed(data.silence_cast_time), true, _silence_done)
	# D29: show Frenzy on the target frame.
	if is_frenzied() and not auras.has(&"frenzy"):
		auras.apply(&"frenzy", INF)
		Game.log_text("%s frenzies!" % display_name)


func desired_velocity() -> Vector3:
	if is_going_home():
		return _straight_to(way_to(spawn_position)) * data.move_speed * _tuning().go_home_speed
	if not in_combat or is_dead or is_casting() or auras.has(&"stunned"):
		return Vector3.ZERO
	var p := attack_target()
	if p == null:
		return Vector3.ZERO
	var want := data.attack_range * 0.85
	if _gap_to(p.global_position) > want or not _in_sight:
		var goal := way_to(p.global_position)
		if pack != null and goal == p.global_position:
			goal = pack.way_to(global_position, goal)
		return _straight_to(goal) * data.move_speed
	return Vector3.ZERO


func _straight_to(goal: Vector3) -> Vector3:
	var to := goal - global_position
	to.y = 0.0
	return to.normalized()


## A spell that just finished: its target, or null when they got behind something (D60).
func _target_in_sight() -> Node3D:
	var p := attack_target()
	if p != null and not sees(p):
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "Out of sight", Color(0.8, 0.85, 1.0))
		return null
	return p


func _auto_attack(p: Node3D) -> void:
	pose_tell(&"melee_swing")
	if data.role in [&"ranged", &"caster"]:
		var color := Fx.LIGHTNING_COLOR if data.special == &"brine_bolt" else Color(0.7, 0.5, 1.0)
		Fx.lightning(get_parent(), center() + Vector3(0, 0.3, 0), p.call(&"center"), color, 0.05)
	p.call(&"take_damage", dmg(data.attack_damage), &"physical", display_name)
	if data.on_hit_threat != &"" and p.has_method(&"add_threat_stack"):
		p.call(&"add_threat_stack", data.on_hit_threat)
	if data.special == &"grave_chill":
		var pa: AuraSet = p.get(&"auras")
		if pa != null:
			var stacks := minf(pa.value(&"grave_chill") + 1.0, 5.0) if pa.has(&"grave_chill") else 1.0
			pa.apply(&"grave_chill", 6.0, stacks)


## Party members standing inside a telegraph when it lands (everyone, not just the target), unless
## something solid is between them and this enemy (D60).
func _party_in(t: Telegraph) -> Array[Node3D]:
	var list: Array[Node3D] = []
	for m in party_members():
		if t.contains(m.global_position) and sees(m):
			list.append(m)
	return list


func _do_special(p: Node3D) -> void:
	_special_body(p)
	if model != null and (is_casting() or data.special in [&"shell_up", &"ward_glyph"]):
		pose_tell(&"windup_special", {"seconds": cast_remaining})


func _special_body(p: Node3D) -> void:
	# Squall Hex (group roles spec G18) slows trash casts, telegraph and cast bar alike.
	var cast_time := _slowed(data.special_cast_time)
	var dist := global_position.distance_to(p.global_position)
	match data.special:
		&"cleave":
			if dist > data.special_radius:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.cone(get_parent(), global_position, forward(), data.special_radius, data.special_angle, cast_time, _cone_hit)
			start_cast(data.special_name, cast_time, false, Callable())
		&"spray":
			if dist > data.special_radius:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.cone(get_parent(), global_position, p.global_position - global_position, data.special_radius, data.special_angle, cast_time, _spray_hit)
			start_cast(data.special_name, cast_time, false, Callable())
		&"harpoon":
			if dist > data.special_radius:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.line(get_parent(), global_position, p.global_position - global_position, data.special_radius, 1.6, cast_time, _harpoon_hit)
			start_cast(data.special_name, cast_time, false, Callable())
		&"brine_bolt":
			start_cast(data.special_name, cast_time, true, _brine_bolt_done)
		&"keen":
			start_cast(data.special_name, cast_time, true, _keen_done)
		&"ward_glyph":
			if _glyph == null and _ward_cooldown <= 0.0:
				_make_glyph()
		&"shell_up":
			auras.apply(&"shelled", 4.0)
			Fx.burst(get_parent(), center(), Color(0.7, 0.7, 0.7), 1.2)
		&"strangle":
			if WaterZone.any_contains(get_tree(), p.global_position) and dist <= data.special_radius:
				start_cast(data.special_name, cast_time, false, _strangle_done)
			else:
				_special_timer = 1.5


# Ground warnings hit every party member standing in them (online co-op spec N14).
func _cone_hit(t: Telegraph) -> void:
	_release()
	for m in _party_in(t):
		m.call(&"take_damage", dmg(data.special_damage), &"physical", "%s's %s" % [display_name, data.special_name])


func _spray_hit(t: Telegraph) -> void:
	_release()
	for m in _party_in(t):
		m.call(&"take_damage", dmg(data.special_damage), &"water", "%s's %s" % [display_name, data.special_name])
		if m.has_method(&"apply_soaked"):
			m.call(&"apply_soaked", 15.0)


func _harpoon_hit(t: Telegraph) -> void:
	_release()
	if is_dead:
		return
	for m in _party_in(t):
		m.call(&"take_damage", dmg(data.special_damage), &"physical", "%s's %s" % [display_name, data.special_name])
		if m.has_method(&"pull_toward"):
			m.call(&"pull_toward", global_position + forward() * 2.5, 0.6)


func _brine_bolt_done() -> void:
	_release()
	var p := _target_in_sight()
	if p == null:
		return
	Fx.lightning(get_parent(), center() + Vector3(0, 0.5, 0), p.call(&"center"), Fx.LIGHTNING_COLOR, 0.12)
	p.call(&"take_damage", dmg(data.special_damage), &"lightning", "%s's %s" % [display_name, data.special_name])


func _keen_done() -> void:
	_release()
	Fx.burst(get_parent(), center(), Color(0.6, 0.3, 0.9), data.special_radius, 0.6)
	for m in party_members():
		if global_position.distance_to(m.global_position) <= data.special_radius and sees(m):
			_cc(m, &"stun", 2.0, "Feared")


func _strangle_done() -> void:
	_release()
	for m in party_members():
		if WaterZone.any_contains(get_tree(), m.global_position) and global_position.distance_to(m.global_position) <= data.special_radius and sees(m):
			if _cc(m, &"root", 3.0, "Strangled"):
				(m.get(&"auras") as AuraSet).apply(&"strangled", 3.0)
			m.call(&"take_damage", dmg(data.special_damage), &"physical", "%s's %s" % [display_name, data.special_name])


## A cast time after Squall Hex.
func _slowed(seconds: float) -> float:
	return seconds / maxf(slow_multiplier(), 0.1)


## Crowd control on one party member (dungeon spec D31). True if it landed.
func _cc(m: Node3D, kind: StringName, seconds: float, label: String) -> bool:
	return m.has_method(&"trash_cc") and m.call(&"trash_cc", kind, seconds, label) == true


func _release() -> void:
	if not is_dead:
		pose_tell(&"release_special")


func _make_glyph() -> void:
	_glyph = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.6, 0.9, 0.12)
	_glyph.mesh = mesh
	_glyph.material_override = Greybox.material(Color(0.8, 0.6, 1.0), 3.0)
	_glyph.position.y = body_height + 1.2
	add_child(_glyph)
	Game.log_text("%s raises a Ward Glyph. Hit it with an aimed ability (Tidal Surge)!" % display_name)
	for ally in _allies():
		ally.auras.apply(&"warded", INF)


func _break_glyph() -> void:
	if _glyph == null:
		return
	Fx.burst(get_parent(), _glyph.global_position, Color(0.8, 0.6, 1.0), 1.5)
	_glyph.queue_free()
	_glyph = null
	_ward_cooldown = 20.0
	Game.log_text("Ward Glyph broken!")
	for ally in _allies():
		ally.auras.remove(&"warded")


func _allies() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	if pack != null and pack.has_method(&"members"):
		for m: EnemyBase in pack.members():
			if m != self and not m.is_dead:
				list.append(m)
	return list


func _silence_done() -> void:
	var p := _target_in_sight()
	if p == null:
		return
	Fx.burst(get_parent(), p.call(&"center"), Fx.WATER_COLOR, 1.5, 0.5)
	_cc(p, &"silence", _tuning().trash_silence_seconds, data.silence_name)


func _die() -> void:
	# D33 (Hard): Death Throes hurt every player close by.
	if is_trash and not is_puppet() and Game.mark >= 1 and Game.dungeon_data() != null:
		var dd: DungeonData = Game.dungeon_data()
		for m in party_members():
			if m.global_position.distance_to(global_position) <= dd.death_throes_radius and m.has_method(&"add_death_throes"):
				m.call(&"add_death_throes", dd.death_throes_damage_per_second * Game.enemy_damage_scale(), dd.death_throes_seconds)
		Fx.burst(get_parent(), center(), Color(0.5, 0.2, 0.6), dd.death_throes_radius * 0.5, 0.4)
	if _glyph != null:
		_break_glyph()
	if _active_telegraph != null and is_instance_valid(_active_telegraph):
		_active_telegraph.cancel()
	if model != null:
		model.cancel_tells()
	super._die()


func interrupt() -> bool:
	var stopped := super.interrupt()
	if stopped and model != null:
		model.cancel_tells()
	return stopped


func _fade() -> void:
	is_dead = true
	collision_layer = 0
	set_targeted(false)
	died.emit(self)
	queue_free()


func reset_enemy() -> void:
	_home_left = 0.0
	if _glyph != null:
		_break_glyph()
	if _active_telegraph != null and is_instance_valid(_active_telegraph):
		_active_telegraph.cancel()
	super.reset_enemy()
	if model != null:
		model.cancel_tells()
	_attack_timer = 1.0
	_special_timer = randf_range(3.0, 6.0)
	_silence_timer = data.silence_interval * randf_range(0.4, 0.7)
	auras.remove(&"frenzy")
	if data.lifetime > 0.0:
		_fade()

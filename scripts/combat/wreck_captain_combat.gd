class_name WreckCaptainCombat
extends ClassCombat

const RULES := preload("res://data/tuning/wreck_captain.tres")
const TANK := preload("res://data/tuning/barrow_knight_tuning.tres")
const SEA := Color("51e6cd")
const VISUALS := preload("res://scripts/models/captain_fx.gd")
var shot := 0.0
var crew := 0
var armed := false
var _focus: EnemyBase
var _until := 0.0
var _next := 0.0
var _life := 0
var _hands: Array[Node3D] = []

func _init() -> void:
	class_id = &"wreck_captain"

func resource_value() -> float:
	return shot

func resource_name() -> String:
	return "Shot"

func resource_max() -> float:
	return float(RULES.get_meta("capacity"))

func resource_color() -> Color:
	return SEA

func _set_resource(v: float) -> void:
	shot = clampf(v, 0.0, resource_max())

func _pay(a: AbilityData) -> void:
	# Builders pay out on contact, never for firing into an immune target.
	_set_resource(shot - a.resource_cost)

func extra_resource_text() -> String:
	if crew == 0:
		return "NO CREW • Exposed"
	return "Crew %d%s" % [crew, " • Armed" if armed else ""]

func help_notes() -> String:
	return "Press Gang recruits. Powder Run loads Shot. All Hands reinforces your next bomb, guns or guard. Empty crew increases damage taken."

## Four-spells FS4: the third cut loads Shot, and calls a sailor when you have none.
func weapon_string_done(_target: EnemyBase) -> void:
	_set_resource(shot + FourSpells.tuning().captain_shot)
	if crew == 0:
		_change_crew(1)

func threat_multiplier() -> float:
	return TANK.threat_multiplier

func lone_path_damage_bonus() -> float:
	return Party.by_size(TANK.lone_path_damage_bonus, Game.party_size)

func lone_path_damage_reduction() -> float:
	return Party.by_size(TANK.lone_path_damage_reduction, Game.party_size)

func max_health_multiplier() -> float:
	return TANK.max_health_multiplier

func damage_taken_multiplier() -> float:
	var m := 1.0
	if crew == 0:
		m += float(RULES.get_meta("empty_penalty"))
	elif has_passive(&"sea_legs"):
		m -= crew * float(RULES.get_meta("guard_per_sailor"))
	for id: StringName in [&"hold_fast", &"batten_down"]:
		if player.auras.has(id):
			m *= 1.0 - player.auras.value(id)
	return m

func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	if crew == 0 and a.id in [&"hold_fast", &"keelbreaker", &"all_hands"]:
		return "Recruit with Press Gang first"
	return ""

func _change_crew(amount: int) -> void:
	crew = clampi(crew + amount, 0, int(RULES.get_meta("crew_limit")))
	if amount < 0:
		armed = false
	while _hands.size() > crew:
		var hand: Node3D = _hands.pop_back()
		hand.queue_free()
	while _hands.size() < crew:
		var hand := VISUALS.sailor()
		player.add_child(hand)
		_hands.append(hand)

func _clear_orders() -> void:
	_life += 1
	_change_crew(-crew)
	shot = 0.0
	armed = false
	_focus = null
	_next = 0.0

func on_player_died() -> void:
	super.on_player_died()
	_clear_orders()

func reset_for_respawn() -> void:
	super.reset_for_respawn()
	_clear_orders()

func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	if hit.ability_id != &"old_hands" and hit.amount > 0.0:
		_focus = target
		_until = now() + float(RULES.get_meta("crew_focus"))

func _class_process(_delta: float) -> void:
	for i in _hands.size():
		_hands[i].position = Vector3([-1.35,1.35,0.0][i], 0.12 * sin(now()*2.5+i), 1.8 if i == 2 else 0.55)
	if crew == 0 or player.is_dead or not has_passive(&"old_hands") or now() < _next or now() > _until:
		return
	if not is_instance_valid(_focus) or _focus.is_dead or not _focus.is_inside_tree():
		return
	if player.global_position.distance_to(_focus.global_position) > float(RULES.get_meta("crew_reach")):
		return
	_next = now() + float(RULES.get_meta("crew_period"))
	var order := ability(&"old_hands")
	for hand in _hands:
		Fx.streak(player.get_parent(), hand.global_position + Vector3.UP, _focus.center(), SEA, 0.045, 0.2)
	deal_damage(_focus, order.damage * crew, order.school, order)

func _pistol(a: AbilityData, target: EnemyBase, tint: Color, width: float, seconds: float) -> void:
	var eye := player.eye_weapon
	if player.first_person and eye!=null and eye.visible and eye.paired:
		Net.mirror_fx(&"streak",[player.center(),target.center(),tint,width,seconds])
		eye.tracer.trace_spell = a.id
		eye.tracer.link_palm(target.center(),tint)
		eye.tracer.link_left = minf(seconds,0.21)
	else:
		Fx.streak(player.get_parent(),player.center(),target.center(),tint,width,seconds)


func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	var world := player.get_parent()
	var reinforced := armed and crew > 0 and a.id in [&"black_broadside", &"dead_reckoning", &"batten_down"]
	if reinforced:
		_change_crew(-1)
	match a.id:
		&"powder_run", &"chain_shot":
			_pistol(a,target,Color("ffbc62"),0.065,0.18)
			if a.interrupts:
				interrupt_target(target)
			var hit := deal_damage(target, a.damage, a.school, a)
			if hit != null and hit.amount > 0.0:
				_set_resource(shot + a.resource_gain)
		&"press_gang", &"keelbreaker":
			var slam := a.id == &"keelbreaker"
			var landed := false
			Fx.cone(world, player.global_position, player.facing(), a.cone_angle_degrees, a.max_range, SEA, 0.32)
			for enemy in enemies_in_cone(a.max_range, a.cone_angle_degrees, a.max_targets):
				var hit := deal_damage(enemy, a.damage * (1 + crew if slam else 1), a.school, a)
				if hit != null and hit.amount > 0.0:
					landed = true
			if landed:
				_change_crew(-crew if slam else 1)
		&"all_hands":
			armed = not armed
		&"hold_fast", &"batten_down":
			if a.id == &"hold_fast":
				_change_crew(-1)
			var reduction := a.damage_reduction + (float(RULES.get_meta("reinforced_guard")) if reinforced else 0.0)
			player.auras.apply(a.id, a.buff_duration, reduction)
			Fx.burst(world, player.center(), SEA, 1.7, 0.5)
		&"salt_ration":
			heal_unit(player, player.max_health * a.heal, true, false)
		&"slip_the_line":
			player.dash(player.facing(), a.dash_distance, a.dash_seconds)
		&"weigh_anchor":
			if target.has_method(&"engage"):
				target.call(&"engage")
			target.auras.apply(&"taunted", a.buff_duration)
			target.taunt_by(player, a.buff_duration)
			Fx.streak(world, player.center(), target.center(), SEA, 0.14, 0.45)
			var offset := target.global_position - player.global_position
			var stop := float(RULES.get_meta("pull_stop")) + target.body_radius
			if not target.is_boss and offset.length() > stop:
				target.pull_toward(player.global_position + offset.normalized()*stop, float(RULES.get_meta("pull_seconds")))
		&"dead_reckoning":
			_bomb(a, target, reinforced, _life)
		&"black_broadside":
			_volley(a, cast_point, player.facing(), reinforced, _life)

func _blast(a: AbilityData, at: Vector3) -> void:
	Fx.burst(player.get_parent(), at + Vector3.UP, SEA, a.radius, 0.48)
	for enemy in enemies_within(at, a.radius):
		deal_damage(enemy, a.damage, a.school, a)

func _bomb(a: AbilityData, target: EnemyBase, follows: bool, life: int) -> void:
	var at := target.global_position
	var delay := float(RULES.get_meta("blast_delay"))
	_pistol(a,target,Color("ffb955"),0.18,0.3)
	await get_tree().create_timer(delay).timeout
	if life != _life or not is_inside_tree() or player.is_dead:
		return
	if follows and is_instance_valid(target) and target.is_inside_tree() and not target.is_dead:
		at = target.global_position
	_blast(a, at)

func _volley(a: AbilityData, at: Vector3, dir: Vector3, twice: bool, life: int) -> void:
	for side in ([1,-1] if twice else [1]):
		VISUALS.broadside(player.get_parent(), at, dir, side)
		await get_tree().create_timer(float(RULES.get_meta("salvo_gap"))).timeout
		if life != _life or not is_inside_tree() or player.is_dead:
			return
		_blast(a, at)

func mastery_heal_bonus(unit: Node3D) -> float:
	return player.gear.mastery() if unit == player else 0.0

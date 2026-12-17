class_name StormcallerCombat
extends Node
## The Stormcaller's whole kit: mana, GCD, cooldowns, casting, the Rune Slate and every ability.
## Numbers come from res://data/abilities/stormcaller/*.tres and res://data/tuning/combat_tuning.tres.

signal error(text: String)
signal ability_used(ability: AbilityData)
## Fired for every hit the player lands (damage meter, feats).
signal dealt_damage(hit: HitInfo, target: EnemyBase)

## Action bar order. Index = slot on the bar.
const ABILITY_FILES: Array[String] = [
	"drench", "lightning_bolt", "static_arc", "tidal_surge", "call_the_thunderhead", "maelstrom",
	"thunderclap", "riptide", "tide_barrier", "rain_ward",
]
const ACTIONS: Array[StringName] = [
	&"ability_1", &"ability_2", &"ability_3", &"ability_4", &"ability_5", &"ability_6",
	&"interrupt", &"dash", &"shield", &"defensive",
]

var tuning: CombatTuning
var abilities: Array[AbilityData] = []
var mana: float = 200.0
var slate := RuneSlate.new()
var cooldowns := CooldownTracker.new()
var player: Player

var casting: AbilityData = null
var cast_remaining: float = 0.0
var cast_total: float = 0.0
var cast_target: EnemyBase = null

var _last_attack_time: float = -100.0
## Bar slot waiting to fire when the current cast or GCD ends (-1 = none).
var queued_index: int = -1
var _rune_fade_timer: float = 0.0

# Damage meter
var meter_total: float = 0.0
var meter_start: float = -1.0
var meter_last: float = -1.0
var meter_chain_hits: int = 0
var meter_best_chain: int = 0


func _ready() -> void:
	player = get_parent() as Player
	tuning = load("res://data/tuning/combat_tuning.tres")
	mana = tuning.max_mana
	for file in ABILITY_FILES:
		var a := load("res://data/abilities/stormcaller/%s.tres" % file) as AbilityData
		assert(a != null, "Missing ability file " + file)
		abilities.append(a)


func ability(id: StringName) -> AbilityData:
	for a in abilities:
		if a.id == id:
			return a
	return null


func now() -> float:
	return Game.time


func recently_attacked() -> bool:
	return now() - _last_attack_time < tuning.out_of_combat_seconds


func gcd_length() -> float:
	return CooldownTracker.gcd_length(tuning.base_gcd, tuning.haste, tuning.gcd_floor)


func has_maelstrom() -> bool:
	return player.auras.has(&"maelstrom")


# ---------------------------------------------------------------- input and loop

func _unhandled_input(event: InputEvent) -> void:
	for i in ACTIONS.size():
		if event.is_action_pressed(ACTIONS[i]):
			try_use(i)
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	cooldowns.tick(delta)
	_try_queued()
	mana = minf(tuning.max_mana, mana + tuning.mana_regen_per_second * delta)
	# Runes fade 10s after leaving combat.
	if player.in_combat():
		_rune_fade_timer = 0.0
	else:
		_rune_fade_timer += delta
		if _rune_fade_timer >= tuning.rune_fade_seconds and not slate.is_empty():
			slate.clear()
	if casting != null:
		if player.is_moving and not casting.castable_while_moving:
			interrupt_own_cast("moved")
		elif not player.can_act() or player.auras.has(&"silenced"):
			interrupt_own_cast("stopped")
		else:
			cast_remaining -= delta
			if cast_remaining <= 0.0:
				var a := casting
				var t := cast_target
				casting = null
				cast_target = null
				if t != null and (not is_instance_valid(t) or t.is_dead):
					t = null
				if a.targeting == AbilityData.Targeting.TARGETED and t == null:
					error.emit("Your target is gone")
				else:
					_execute(a, t)


func _try_queued() -> void:
	if queued_index < 0 or casting != null:
		return
	var a := abilities[queued_index]
	if cooldowns.is_ready(a.id, a.on_gcd):
		var i := queued_index
		queued_index = -1
		try_use(i)


## True if pressing this ability now should queue it instead of failing (WoW-style spell queue).
func _should_queue(a: AbilityData) -> bool:
	var wait := cooldowns.remaining(a.id)
	if a.on_gcd:
		wait = maxf(wait, cooldowns.gcd_remaining)
	if casting != null:
		wait = maxf(wait, cast_remaining)
	return wait > 0.0 and wait <= tuning.spell_queue_window


func interrupt_own_cast(reason: String) -> void:
	queued_index = -1
	if casting == null:
		return
	casting = null
	cast_target = null
	error.emit("Cast stopped (%s)" % reason)


func on_player_died() -> void:
	casting = null
	slate.clear()


func reset_for_respawn() -> void:
	mana = tuning.max_mana
	cooldowns.reset_all()
	slate.clear()


# ---------------------------------------------------------------- using abilities

## Tries to use the ability in bar slot `index`. Returns true if it started or fired.
func try_use(index: int) -> bool:
	if index < 0 or index >= abilities.size():
		return false
	var a := abilities[index]
	if not player.can_act():
		error.emit("You can't do that right now")
		return false
	if player.auras.has(&"silenced") and a.id != &"riptide":
		error.emit("Silenced")
		return false
	# Off-GCD abilities (interrupt, dash, defensives) fire even mid-cast without stopping it.
	var instant_off_gcd := not a.on_gcd and a.cast_time <= 0.0 and cooldowns.remaining(a.id) <= 0.0
	if (casting != null and not instant_off_gcd) or not cooldowns.is_ready(a.id, a.on_gcd):
		if _should_queue(a):
			queued_index = index
			return false
		error.emit("Already casting" if casting != null else "Not ready yet")
		return false
	if mana < a.mana_cost:
		error.emit("Not enough mana")
		return false
	var target: EnemyBase = null
	if a.targeting == AbilityData.Targeting.SLATE_SPENDER:
		if slate.is_empty():
			error.emit("Your Rune Slate is empty")
			return false
		if player.carrying == &"name_rune":
			error.emit("You can't read the Slate while carrying a Name Rune")
			return false
	if a.targeting == AbilityData.Targeting.TARGETED or a.targeting == AbilityData.Targeting.SLATE_SPENDER:
		target = player.targeting.resolve_enemy()
		if target == null:
			error.emit("No target")
			return false
		if player.global_position.distance_to(target.global_position) > a.max_range:
			error.emit("Out of range")
			return false
		if player.targeting.current_target == null:
			player.targeting.set_target(target)
	if a.cast_time > 0.0:
		if player.is_moving and not a.castable_while_moving:
			error.emit("Can't cast while moving")
			return false
		casting = a
		cast_total = a.cast_time / (1.0 + tuning.haste)
		cast_remaining = cast_total
		cast_target = target
		if a.on_gcd:
			cooldowns.start_gcd(gcd_length())
		return true
	if a.on_gcd:
		cooldowns.start_gcd(gcd_length())
	_execute(a, target)
	return true


func _execute(a: AbilityData, target: EnemyBase) -> void:
	if mana < a.mana_cost:
		error.emit("Not enough mana")
		return
	mana = clampf(mana - a.mana_cost + a.mana_gain, 0.0, tuning.max_mana)
	cooldowns.start(a.id, a.cooldown)
	_last_attack_time = now()
	match a.id:
		&"drench":
			_hit(target, a.damage, &"water", a)
			target.apply_soaked(tuning.soaked_duration)
			Fx.lightning(player.get_parent(), player.hand_position(), target.center(), Fx.WATER_COLOR, 0.15)
			Fx.burst(player.get_parent(), target.center(), Fx.WATER_COLOR, 1.2)
		&"lightning_bolt", &"static_arc":
			lightning_hit(target, a.damage, a.chain_targets, a, player.hand_position())
		&"tidal_surge":
			_tidal_surge(a)
		&"call_the_thunderhead":
			_call_the_thunderhead(a, target)
		&"maelstrom":
			player.auras.apply(&"maelstrom", a.buff_duration)
			Fx.burst(player.get_parent(), player.center(), Fx.LIGHTNING_COLOR, 3.0, 0.6)
			Game.announce("Maelstrom! Every lightning hit chains to all Soaked enemies.", Fx.LIGHTNING_COLOR)
		&"thunderclap":
			_hit(target, a.damage, &"lightning", a)
			Fx.lightning(player.get_parent(), player.hand_position(), target.center())
			if not target.interrupt() and target.is_casting():
				error.emit("That cast can't be interrupted")
			if not target.is_boss:
				target.knockback(player.global_position, 6.0)
		&"riptide":
			_riptide(a)
		&"tide_barrier":
			var shield := player.max_health * a.absorb_fraction * (1.0 + player.lone_path_heal_bonus())
			player.auras.apply(&"tide_barrier", a.buff_duration, shield)
			Fx.burst(player.get_parent(), player.center(), Fx.WATER_COLOR, 1.4, 0.5)
		&"rain_ward":
			player.auras.apply(&"rain_ward", a.buff_duration)
			Fx.burst(player.get_parent(), player.center() + Vector3(0, 2, 0), Fx.WATER_COLOR, 2.0, 0.8)
	slate.carve(a.carves_rune)
	# Spec: each Drench while Tide Barrier holds restores 2% of max health to it.
	if a.id == &"drench" and player.auras.has(&"tide_barrier"):
		player.auras.set_value(&"tide_barrier", player.auras.value(&"tide_barrier") + player.max_health * 0.02)
	ability_used.emit(a)


# ---------------------------------------------------------------- damage

## Deals damage from the player to an enemy, adding Soaked bonus and crits.
func deal_damage(target: EnemyBase, base: float, school: StringName, a: AbilityData, ability_name: String = "", is_aimed: bool = false) -> HitInfo:
	if target == null or target.is_dead:
		return null
	var amount := base * Game.debug_damage_multiplier * player.gear_power()
	if school == &"lightning" and target.is_soaked():
		amount *= 1.0 + tuning.soaked_lightning_bonus
	var hit := HitInfo.new()
	hit.is_crit = randf() < tuning.crit_chance
	if hit.is_crit:
		amount *= tuning.crit_multiplier
	hit.amount = amount
	hit.school = school
	hit.source = player
	hit.is_aimed = is_aimed
	if a != null:
		hit.ability_id = a.id
		hit.ability_name = a.display_name if ability_name == "" else ability_name
		hit.is_small = a.is_builder_or_filler
	else:
		hit.ability_name = ability_name
		hit.is_small = true
	target.take_hit(hit)
	_record_meter(hit.amount)
	_last_attack_time = now()
	dealt_damage.emit(hit, target)
	return hit


func _hit(target: EnemyBase, base: float, school: StringName, a: AbilityData) -> HitInfo:
	return deal_damage(target, base, school, a)


## Lightning on one enemy, then arcs to nearby Soaked enemies (classes spec C8; rule in tuning).
func lightning_hit(primary: EnemyBase, base: float, max_jumps: int, a: AbilityData, from: Vector3, ability_name: String = "") -> int:
	var enemies := player.targeting.alive_enemies()
	var positions: Array[Vector3] = []
	var soaked: Array[bool] = []
	for e in enemies:
		positions.append(e.global_position)
		soaked.append(e.is_soaked())
	var idx := enemies.find(primary)
	if idx == -1:
		return 0
	var jumps := 99 if has_maelstrom() else max_jumps
	var order: Array[int]
	if tuning.chain_rule == 0:
		var rolls: Array[float] = []
		for i in enemies.size():
			rolls.append(randf())
		var chance := 1.0 if has_maelstrom() else tuning.arc_chance
		order = ChainLogic.pick_arcs(positions, soaked, idx, jumps, tuning.chain_radius, chance, rolls)
	else:
		order = ChainLogic.pick_chain(positions, soaked, idx, jumps, tuning.chain_radius)
	var arc_from := primary.center()
	var last := from
	for i in order:
		var e := enemies[i]
		Fx.lightning(player.get_parent(), last, e.center())
		deal_damage(e, base, &"lightning", a, ability_name)
		# Arc to Soaked: every arc starts at the first target. Chain rule: hop from the last one.
		last = arc_from if tuning.chain_rule == 0 else e.center()
	if order.size() > 1:
		meter_chain_hits += order.size() - 1
		meter_best_chain = maxi(meter_best_chain, order.size())
	return order.size()


func _tidal_surge(a: AbilityData) -> void:
	var origin := player.global_position
	var fwd := player.facing()
	Fx.cone(player.get_parent(), origin, fwd, a.cone_angle_degrees, a.max_range, Fx.WATER_COLOR, 0.5)
	for e in player.targeting.alive_enemies():
		var to := e.global_position - origin
		to.y = 0.0
		if to.length() > a.max_range + e.body_radius:
			continue
		if to.length() > 0.8 and rad_to_deg(fwd.angle_to(to.normalized())) > a.cone_angle_degrees * 0.5:
			continue
		deal_damage(e, a.damage, &"water", a, "", true)
		e.apply_soaked(tuning.soaked_duration)
		Fx.burst(player.get_parent(), e.center(), Fx.WATER_COLOR, 1.0)


func _riptide(a: AbilityData) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var dir := player.global_basis * Vector3(input.x, 0, input.y)
	if dir.length() < 0.1:
		dir = player.facing()
	dir = dir.normalized()
	var start := player.global_position
	player.external_velocity = dir * a.dash_distance * 4.0 + Vector3(0, 2.0, 0)
	var end := start + dir * a.dash_distance
	for i in 5:
		Fx.burst(player.get_parent(), start.lerp(end, i / 4.0) + Vector3(0, 0.3, 0), Fx.WATER_COLOR, 0.8, 0.6)
	# The water trail Soaks enemies it touches.
	for e in player.targeting.alive_enemies():
		var p := Geometry3D.get_closest_point_to_segment(e.global_position, start, end)
		if p.distance_to(e.global_position) < 3.0:
			e.apply_soaked(tuning.soaked_duration)


func _call_the_thunderhead(a: AbilityData, target: EnemyBase) -> void:
	var pattern := slate.pattern()
	var runes := slate.spend()
	var sky := target.center() + Vector3(0, 12, 0)
	for r in runes:
		if target.is_dead:
			break
		if r == &"spark":
			lightning_hit(target, tuning.spark_strike_damage, tuning.spark_strike_chains, a, sky, "Thunderhead strike")
		elif r == &"tide":
			Fx.burst(player.get_parent(), target.center(), Fx.WATER_COLOR, tuning.tide_spread_radius, 0.6)
			for e in player.targeting.alive_enemies():
				if e.global_position.distance_to(target.global_position) <= tuning.tide_spread_radius:
					e.apply_soaked(tuning.soaked_duration)
	match pattern:
		&"triad":
			if runes[0] == &"spark":
				_thunderstorm(a, target)
			else:
				_whirlpool(target)
		&"weave":
			_electrified_water(a, target.global_position)


## Triad of Spark: strike every Soaked enemy in range at once.
func _thunderstorm(a: AbilityData, target: EnemyBase) -> void:
	Game.log_text("Thunderstorm!")
	var hits := 0
	for e in player.targeting.alive_enemies():
		if e.is_soaked() and e.global_position.distance_to(target.global_position) <= tuning.thunderstorm_radius:
			Fx.lightning(player.get_parent(), e.center() + Vector3(0, 14, 0), e.center(), Color(0.8, 0.9, 1.0), 0.16)
			deal_damage(e, tuning.thunderstorm_damage, &"lightning", a, "Thunderstorm")
			hits += 1
	if hits == 0:
		Fx.floating_text(player.get_parent(), target.center() + Vector3(0, 2, 0), "No Soaked enemies", Color.GRAY)


## Triad of Tide: pull enemies near the target together.
func _whirlpool(target: EnemyBase) -> void:
	Game.log_text("Whirlpool!")
	Fx.disc(player.get_parent(), target.global_position, tuning.whirlpool_radius, Fx.WATER_COLOR, tuning.whirlpool_seconds)
	for e in player.targeting.alive_enemies():
		if e != target and e.global_position.distance_to(target.global_position) <= tuning.whirlpool_radius and not e.is_boss:
			e.pull_toward(target.global_position, tuning.whirlpool_seconds)
			e.apply_soaked(tuning.soaked_duration)


## Weave: a puddle that shocks enemies standing in it.
func _electrified_water(a: AbilityData, at: Vector3) -> void:
	Game.log_text("Electrified Water!")
	var puddle := ElectrifiedPuddle.new()
	puddle.combat = self
	puddle.ability = a
	puddle.radius = tuning.puddle_radius
	puddle.damage_per_tick = tuning.puddle_damage_per_tick
	puddle.tick_seconds = tuning.puddle_tick_seconds
	puddle.duration = tuning.puddle_duration
	player.get_parent().add_child(puddle)
	puddle.global_position = Vector3(at.x, at.y, at.z)


# ---------------------------------------------------------------- damage meter

func _record_meter(amount: float) -> void:
	var t := now()
	if meter_start < 0.0 or t - meter_last > tuning.out_of_combat_seconds:
		meter_start = t
		meter_total = 0.0
		meter_chain_hits = 0
		meter_best_chain = 0
	meter_total += amount
	meter_last = t


func meter_dps() -> float:
	if meter_start < 0.0:
		return 0.0
	var end := now() if now() - meter_last <= tuning.out_of_combat_seconds else meter_last
	return meter_total / maxf(end - meter_start, 1.0)

class_name OghamSeerCombat
extends ClassCombat
## The Ogham Seer (healer): aimed sling shots that heal allies and hurt enemies, and carved
## standing stones that pulse (classes spec T9). Slate runes are Ogham trees: Birch (healing),
## Rowan (protection), Hawthorn (thorns). Spender: Raise Ogham Stone.
## Resources: Sap (regenerates) and the Stone Pouch (Pebbles regrow, Grind makes Dust).
## Ability numbers: res://data/abilities/ogham_seer/*.tres. Class numbers: res://data/tuning/ogham_seer_tuning.tres.

const RUNE_COLORS := {
	&"birch": Color(0.92, 0.92, 0.85, 0.95),
	&"rowan": Color(0.95, 0.45, 0.2, 0.95),
	&"hawthorn": Color(0.45, 0.75, 0.3, 0.95),
}

var st: OghamSeerTuning
var sap: float = 100.0
var pebbles: int = 8
var dust: int = 3
var _regrow_timer: float = 0.0
## Ogham Stones standing now, oldest first.
var stones: Array[GroundZone] = []
var _grove: GroundZone = null
## Return from the Mound works once per encounter (reset when combat ends).
var resurrect_used: bool = false
## Willow Step: the next Pebble Shot costs no ammo.
var free_pebble: bool = false


func _init() -> void:
	class_id = &"ogham_seer"
	weave_needs_one_of_each = true


func _class_ready() -> void:
	st = load("res://data/tuning/ogham_seer_tuning.tres")
	sap = st.max_sap
	pebbles = st.max_pebbles
	dust = st.max_dust


# ---------------------------------------------------------------- resources

func resource_value() -> float:
	return sap


func resource_max() -> float:
	return st.max_sap


func resource_name() -> String:
	return "Sap"


func resource_color() -> Color:
	return Color(0.4, 0.8, 0.35)


func _set_resource(v: float) -> void:
	sap = v


func extra_resource_text() -> String:
	var t := "Pebbles %d/%d   Dust %d/%d" % [pebbles, st.max_pebbles, dust, st.max_dust]
	if free_pebble:
		t += "   (next Pebble free)"
	return t


func ammo_count(kind: StringName) -> int:
	return pebbles if kind == &"pebble" else dust


func can_afford(a: AbilityData) -> bool:
	if sap < a.resource_cost:
		return false
	if a.ammo_cost > 0 and not (a.id == &"pebble_shot" and free_pebble):
		return ammo_count(a.ammo) >= a.ammo_cost
	return true


func _pay(a: AbilityData) -> void:
	super._pay(a)
	if a.ammo_cost <= 0:
		return
	if a.id == &"pebble_shot" and free_pebble:
		free_pebble = false
		return
	if a.ammo == &"pebble":
		pebbles -= a.ammo_cost
	else:
		dust -= a.ammo_cost


func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	match a.id:
		&"grind":
			if pebbles < st.grind_pebbles:
				return "Not enough Pebbles to grind"
			if dust >= st.max_dust:
				return "Your Dust pouch is full"
		&"return_from_the_mound":
			if resurrect_used:
				return "Already used this encounter"
			if _fallen_ally() == null:
				return "No fallen ally nearby"
	return ""


func _class_process(delta: float) -> void:
	sap = minf(st.max_sap, sap + st.sap_regen_per_second * delta)
	if pebbles < st.max_pebbles:
		_regrow_timer += delta
		if _regrow_timer >= st.pebble_regrow_seconds:
			_regrow_timer -= st.pebble_regrow_seconds
			pebbles += 1
	else:
		_regrow_timer = 0.0
	if not player.in_combat():
		resurrect_used = false
	# Forget stones that have crumbled.
	for i in range(stones.size() - 1, -1, -1):
		if not is_instance_valid(stones[i]) or stones[i].is_queued_for_deletion():
			stones.remove_at(i)


func rest_tick(delta: float) -> void:
	sap = minf(st.max_sap, sap + st.max_sap * st.rest_sap_per_second * delta)


func resource_rested() -> bool:
	return sap >= st.max_sap


func reset_for_respawn() -> void:
	super.reset_for_respawn()
	sap = st.max_sap
	pebbles = st.max_pebbles
	dust = st.max_dust
	free_pebble = false
	resurrect_used = false
	for z in stones:
		if is_instance_valid(z):
			z.end()
	stones.clear()


# ---------------------------------------------------------------- Lone Path and defences

## Living Stone share for the current party size (smaller solo).
func living_stone_fraction() -> float:
	return st.living_stone_fraction_by_party_size[clampi(Game.party_size, 1, 3) - 1]


func lone_path_damage_bonus() -> float:
	return st.lone_path_damage_bonus[clampi(Game.party_size, 1, 3) - 1]


func damage_taken_multiplier() -> float:
	var m := 1.0
	if player.auras.has(&"barkskin_ward"):
		m *= 1.0 - ability(&"barkskin_ward").damage_reduction
	# Rowan runes in a stone you stand next to: 5% each.
	for z in stones:
		if is_instance_valid(z) and z.contains(player.global_position):
			m *= 1.0 - st.rowan_damage_reduction * z.runes.count(&"rowan")
	return m


## A Triad of Rowan stone stops knockbacks (Saltgrave's waves, Tidal Crown) for anyone inside.
func ignores_knockback() -> bool:
	for z in stones:
		if is_instance_valid(z) and z.runes.count(&"rowan") == RuneSlate.SIZE and z.contains(player.global_position):
			return true
	return false


## Living Stone: 30% of damage you deal heals the lowest-health ally (you, when solo).
func _on_dealt_damage(hit: HitInfo, _target: EnemyBase) -> void:
	if hit.amount <= 0.0:
		return
	heal_unit(lowest_health_friend(), hit.amount * living_stone_fraction(), false, false)


# ---------------------------------------------------------------- HUD

func rune_letter(r: StringName) -> String:
	match r:
		&"birch":
			return "Bi"
		&"rowan":
			return "R"
		&"hawthorn":
			return "H"
	return "?"


func rune_color(r: StringName) -> Color:
	return RUNE_COLORS.get(r, Color.GRAY)


func pattern_hint() -> String:
	match pattern():
		&"triad":
			match slate.runes[0]:
				&"birch":
					return "Triad of Birch: stone cleanses"
				&"rowan":
					return "Triad of Rowan: stone stops knockbacks"
				&"hawthorn":
					return "Triad of Hawthorn: stone roots enemies"
		&"weave":
			return "Weave: stone lasts %ds" % int(st.weave_stone_seconds)
	return "Rune Slate" if slate.is_empty() else ""


func meter_lines() -> Array[String]:
	return ["Healing: %d   HPS: %d" % [int(meter_heal_total), int(meter_hps())],
		"Stones up: %d" % stones.size()]


func help_text() -> String:
	return """1 Pebble Shot (aimed: heals the first ally
  it hits, or hurts the first enemy and heals you)
2 Dust Scatter (aimed cone, heals and hurts)
3 Grind (2 Pebbles -> 1 Dust)
4 Grove Circle (big heal ring)
5 Raise Ogham Stone (spends the Slate, placed
  at the reticle)
6 Return from the Mound (revive an ally)
R Stone's Silence (aimed interrupt)
Shift Willow Step   T Rowan Ward (shield)
F Barkskin Ward
Passive: Living Stone, 30% of your damage
heals the lowest-health ally (you, solo)

Pebble on an ally = Birch, on an enemy =
Hawthorn. Dust = Rowan. Stone pulses: Birch
heals, Rowan shields, Hawthorn hurts"""


func slot_highlighted(a: AbilityData) -> bool:
	return (a.id == &"barkskin_ward" and player.auras.has(&"barkskin_ward")) or (a.id == &"willow_step" and free_pebble)


# ---------------------------------------------------------------- abilities

func _execute_ability(a: AbilityData, _target: EnemyBase) -> void:
	var parent := player.get_parent()
	match a.id:
		&"pebble_shot":
			_pebble_shot(a)
		&"dust_scatter":
			_dust_scatter(a)
		&"grind":
			pebbles -= st.grind_pebbles
			dust += 1
			Fx.burst(parent, player.hand_position(), Fx.STONE_COLOR, 0.5)
		&"grove_circle":
			_grove_circle(a)
		&"raise_ogham_stone":
			_raise_stone(a)
		&"return_from_the_mound":
			var ally := _fallen_ally()
			if ally != null:
				resurrect_used = true
				ally.call(&"revive", st.resurrect_health_fraction)
				Fx.burst(parent, unit_center(ally), Fx.NATURE_COLOR, 2.0, 0.8)
				Game.log_text("You call %s back from the mound." % ally.get(&"display_name"))
		&"stones_silence":
			var hit := player.targeting.first_on_line(a.max_range, st.shot_width, false, true) as EnemyBase
			var end := _line_end(a.max_range, hit)
			Fx.streak(parent, player.hand_position(), end, Fx.STONE_COLOR, 0.1)
			if hit != null:
				deal_damage(hit, a.damage, a.school, a)
				if not hit.interrupt() and hit.is_casting():
					error.emit("That cast can't be interrupted")
		&"willow_step":
			_willow_step(a)
		&"rowan_ward":
			var ally := player.targeting.first_on_line(a.max_range, st.shot_width, true, false)
			var who: Node3D = ally if ally != null else player
			_shield(who, unit_max_health(who) * a.absorb_fraction, a.buff_duration)
			Fx.burst(parent, unit_center(who), RUNE_COLORS[&"rowan"], 1.3, 0.5)
		&"barkskin_ward":
			player.auras.apply(&"barkskin_ward", a.buff_duration)
			Fx.burst(parent, player.center(), Color(0.55, 0.4, 0.25), 1.6, 0.6)


static func unit_max_health(u: Node3D) -> float:
	return u.get(&"max_health")


func _shield(who: Node3D, amount: float, seconds: float) -> void:
	var auras: AuraSet = who.get(&"auras")
	if auras == null:
		return
	var current := auras.value(&"rowan_ward") if auras.has(&"rowan_ward") else 0.0
	auras.apply(&"rowan_ward", seconds, maxf(current, amount))


func _line_end(range_m: float, hit: Node3D) -> Vector3:
	if hit != null:
		return unit_center(hit)
	return player.hand_position() + player.facing() * range_m


## Pebble Shot: the first ally on the line is healed (Birch), the first enemy is hurt (Hawthorn).
func _pebble_shot(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, true, true)
	Fx.streak(player.get_parent(), player.hand_position(), _line_end(a.max_range, hit), Fx.STONE_COLOR, 0.1)
	if hit == null:
		return
	if hit is EnemyBase:
		deal_damage(hit as EnemyBase, a.damage, a.school, a)
		# The stone's sap flows back to the Seer: an enemy hit heals you too.
		heal_unit(player, a.heal * st.pebble_self_heal_fraction, false)
		slate.carve(&"hawthorn")
	else:
		heal_unit(hit, a.heal)
		slate.carve(&"birch")


## Dust Scatter: a cone that heals every ally and hurts every enemy inside. Carves Rowan.
func _dust_scatter(a: AbilityData) -> void:
	Fx.cone(player.get_parent(), player.global_position, player.facing(), a.cone_angle_degrees, a.max_range, Color(0.85, 0.8, 0.6), 0.4)
	for e in enemies_in_cone(a.max_range, a.cone_angle_degrees):
		deal_damage(e, a.damage, a.school, a)
	var origin := player.global_position
	var fwd := player.facing()
	for u in friendly_units():
		if u == player or unit_is_dead(u):
			continue
		var to := u.global_position - origin
		to.y = 0.0
		if to.length() <= a.max_range and (to.length() < 0.8 or rad_to_deg(fwd.angle_to(to.normalized())) <= a.cone_angle_degrees * 0.5):
			heal_unit(u, a.heal)


func _raise_stone(a: AbilityData) -> void:
	var pat := pattern()
	var runes := slate.spend()
	while stones.size() >= st.max_stones:
		var old: GroundZone = stones.pop_front()
		if is_instance_valid(old):
			old.end()
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = st.weave_stone_seconds if pat == &"weave" else a.buff_duration
	zone.pulse_seconds = st.stone_pulse_seconds
	zone.color = Color(0.6, 0.9, 0.5)
	zone.runes = runes
	zone.has_stone = true
	var triad_birch := pat == &"triad" and runes[0] == &"birch"
	zone.on_pulse = func(z: GroundZone) -> void: _stone_pulse(z, triad_birch)
	player.get_parent().add_child(zone)
	zone.global_position = cast_point
	stones.append(zone)
	if pat == &"triad":
		Game.log_text("Triad of %s!" % rune_display_name(runes[0]))
		if runes[0] == &"hawthorn":
			for e in enemies_within(cast_point, a.radius):
				if not e.is_boss:
					e.auras.apply(&"rooted", st.triad_hawthorn_root_seconds)
			Fx.disc(player.get_parent(), cast_point, a.radius, RUNE_COLORS[&"hawthorn"], 0.8)
	elif pat == &"weave":
		Game.log_text("Weave: the stone stands longer.")


func _stone_pulse(z: GroundZone, cleanses: bool) -> void:
	var birch := z.runes.count(&"birch")
	var hawthorn := z.runes.count(&"hawthorn")
	if birch > 0 or cleanses:
		for u in friendly_units():
			if unit_is_dead(u) or not z.contains(u.global_position):
				continue
			if birch > 0:
				heal_unit(u, st.birch_heal_per_pulse * birch, false)
			if cleanses:
				_cleanse_one(u)
	if hawthorn > 0:
		for e in enemies_within(z.global_position, z.radius):
			deal_damage(e, st.hawthorn_damage_per_pulse * hawthorn, &"nature", ability(&"raise_ogham_stone"), "Ogham Stone")
	Fx.disc(player.get_parent(), z.global_position, z.radius, Color(0.6, 0.95, 0.5), 0.35)


func _cleanse_one(u: Node3D) -> void:
	var auras: AuraSet = u.get(&"auras")
	if auras == null:
		return
	for id in st.cleansable_auras:
		if auras.has(id):
			auras.remove(id)
			if u == player:
				Game.log_text("The Birch stone cleanses your %s." % String(id).capitalize())
			return


func _grove_circle(a: AbilityData) -> void:
	if _grove != null and is_instance_valid(_grove):
		_grove.end()
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = 1.0
	zone.color = Color(0.4, 1.0, 0.5)
	zone.on_pulse = func(z: GroundZone) -> void:
		for u in friendly_units():
			if not unit_is_dead(u) and z.contains(u.global_position):
				heal_unit(u, unit_max_health(u) * a.heal_per_second_fraction, true, false)
	player.get_parent().add_child(zone)
	zone.global_position = player.global_position
	_grove = zone
	Fx.burst(player.get_parent(), player.center(), Fx.NATURE_COLOR, a.radius * 0.5, 0.8)


func _willow_step(a: AbilityData) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var dir := player.global_basis * Vector3(input.x, 0, input.y)
	if dir.length() < 0.1:
		dir = player.facing()
	dir = dir.normalized()
	player.external_velocity = dir * a.dash_distance * 4.0 + Vector3(0, 2.0, 0)
	free_pebble = true
	for i in 4:
		Fx.burst(player.get_parent(), player.global_position + dir * a.dash_distance * i / 3.0 + Vector3(0, 0.3, 0), Fx.NATURE_COLOR, 0.6, 0.5)


func _fallen_ally() -> Node3D:
	for n in get_tree().get_nodes_in_group(&"allies"):
		var u := n as Node3D
		if u != null and u != player and unit_is_dead(u) and u.global_position.distance_to(player.global_position) <= st.resurrect_range:
			return u
	return null

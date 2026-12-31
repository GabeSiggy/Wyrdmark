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
## Seed Pebbles waiting to bloom: {"unit": Node3D, "left": seconds}.
var seeds: Array[Dictionary] = []
## Gravel Storm channel: seconds left and time to the next pebble.
var gravel_left: float = 0.0
var _gravel_timer: float = 0.0
var _ley_timer: float = 0.0
var _ley_mesh: MeshInstance3D = null
## Root Sweep's Birch heals over time: {"unit", "left", "per_second"}.
var hots: Array[Dictionary] = []
## Hawthorn Hedges standing now (Thicket combo reads them).
var hedges: Array[HawthornHedge] = []
## Amber Dust ground during Sacred Grove: each Dust Scatter with one also cleanses.
var amber_dust: int = 0


func _init() -> void:
	class_id = &"ogham_seer"
	weave_needs_one_of_each = true


func _class_ready() -> void:
	st = load("res://data/tuning/ogham_seer_tuning.tres")
	sap = st.max_sap
	pebbles = pebble_cap()
	dust = dust_cap()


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
	var t := "Pebbles %d/%d   Dust %d/%d" % [pebbles, pebble_cap(), dust, dust_cap()]
	if amber_dust > 0:
		t += " (%d Amber)" % amber_dust
	if free_pebble:
		t += "   (next Pebble free)"
	return t


## Stone Pouch size (Deep Pouch makes it bigger).
func pebble_cap() -> int:
	return lt.deep_pouch_pebbles if has_passive(&"deep_pouch") else st.max_pebbles


func dust_cap() -> int:
	return lt.deep_pouch_dust if has_passive(&"deep_pouch") else st.max_dust


func _on_loadout_applied() -> void:
	if st == null:
		return
	pebbles = mini(pebbles, pebble_cap())
	dust = mini(dust, dust_cap())


func ammo_count(kind: StringName) -> int:
	return pebbles if kind == &"pebble" else dust


## Sacred Grove: Pebbles cost nothing while it lasts.
func in_grove_form() -> bool:
	return player.auras.has(&"sacred_grove")


func can_afford(a: AbilityData) -> bool:
	if sap < a.resource_cost:
		return false
	if a.ammo == &"pebble" and in_grove_form():
		return true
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
	if a.ammo == &"pebble" and in_grove_form():
		return
	if a.ammo == &"pebble":
		pebbles -= a.ammo_cost
	else:
		dust -= a.ammo_cost


## The Seer's shots share one width, and the hedge has its own size.
func zone_of(a: AbilityData) -> AbilityZone:
	if a.targeting == AbilityData.Targeting.AIMED_LINE:
		return AbilityZone.line(a.max_range, st.shot_width)
	if a.id == &"hawthorn_hedge":
		return AbilityZone.wall(lt.hedge_length, lt.hedge_width + 1.0)
	return super(a)


func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	match a.id:
		&"grind":
			if pebbles < st.grind_pebbles and not in_grove_form():
				return "Not enough Pebbles to grind"
			if dust >= dust_cap():
				return "Your Dust pouch is full"
		&"wayfinder_stone", &"cairn_burst":
			if _newest_stone() == null:
				return "You have no Ogham Stone standing"
		&"return_from_the_mound":
			if resurrect_used:
				return "Already used this encounter"
			if _fallen_ally() == null:
				return "No fallen ally nearby"
		&"menhir_shot":
			# A miss would waste the whole Slate, so the stone waits for something to hit (SP5).
			if _menhir_target(a) == null:
				return "Nobody in front of you"
	return ""


func _class_process(delta: float) -> void:
	sap = minf(st.max_sap, sap + st.sap_regen_per_second * player.party_buff("mana_regen") * delta)
	if pebbles < pebble_cap():
		_regrow_timer += delta
		var regrow := st.pebble_regrow_seconds / (1.0 + (lt.swift_sling_speedup if has_passive(&"swift_sling") else 0.0))
		if _regrow_timer >= regrow:
			_regrow_timer -= regrow
			pebbles += 1
	else:
		_regrow_timer = 0.0
	if not player.in_combat():
		resurrect_used = false
	_process_seeds(delta)
	_process_hots(delta)
	_process_gravel(delta)
	_process_ley_line(delta)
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
	pebbles = pebble_cap()
	dust = dust_cap()
	free_pebble = false
	amber_dust = 0
	seeds.clear()
	hots.clear()
	gravel_left = 0.0
	resurrect_used = false
	for z in stones:
		if is_instance_valid(z):
			z.end()
	stones.clear()


# ---------------------------------------------------------------- Lone Path and defences

## Living Stone share for the current party size (smaller solo).
func living_stone_fraction() -> float:
	return Party.by_size(st.living_stone_fraction_by_party_size, Game.party_size)


func lone_path_damage_bonus() -> float:
	return Party.by_size(st.lone_path_damage_bonus, Game.party_size)


## Mastery: the more hurt a friend is, the stronger your heals on them.
func mastery_heal_bonus(unit: Node3D) -> float:
	return player.gear.mastery() * (1.0 - clampf(unit_health_fraction(unit), 0.0, 1.0))


func damage_taken_multiplier() -> float:
	var m := 1.0
	if player.auras.has(&"barkskin_ward"):
		m *= 1.0 - ability(&"barkskin_ward").damage_reduction
	# Rowan runes in a stone you stand next to: 5% each.
	for z in stones:
		if is_instance_valid(z) and z.contains(player.global_position):
			m *= 1.0 - st.rowan_damage_reduction * z.runes.count(&"rowan")
	var grove := follow_zone(&"walking_grove")
	if grove != null:
		m *= 1.0 - sp.grove_reduction_per_rowan * grove.runes.count(&"rowan")
	# Stonehide: close to an enemy, the Seer's bark hardens. [Guess] applies to all damage.
	if stonehide_active():
		m *= 1.0 - lt.stonehide_reduction
	return m


func stonehide_active() -> bool:
	if not has_passive(&"stonehide"):
		return false
	return not enemies_within(player.global_position, lt.stonehide_range).is_empty()


## A Triad of Rowan stone stops knockbacks (Saltgrave's waves, Tidal Crown) for anyone inside.
func ignores_knockback() -> bool:
	var grove := follow_zone(&"walking_grove")
	if grove != null and RuneSlate.is_triad_of(grove.runes, &"rowan"):
		return true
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


func meter_lines() -> Array[String]:
	return ["Healing: %d   HPS: %d" % [int(meter_heal_total), int(meter_hps())],
		"Stones up: %d" % stones.size()]


func help_notes() -> String:
	return """Pebbles heal the first ally hit, or hurt an enemy
Grind turns 2 Pebbles into 1 Dust
30% of your damage heals the most hurt ally"""


func slot_highlighted(a: AbilityData) -> bool:
	return (a.id == &"barkskin_ward" and player.auras.has(&"barkskin_ward")) or (a.id == &"willow_step" and free_pebble) \
		or (a.id == &"sacred_grove" and in_grove_form())


# ---------------------------------------------------------------- abilities

func _execute_ability(a: AbilityData, _target: EnemyBase) -> void:
	var parent := player.get_parent()
	if a.id != &"gravel_storm":
		gravel_left = 0.0
	match a.id:
		&"seed_pebble":
			_seed_pebble(a)
		&"blackthorn_staff":
			_blackthorn_staff(a, _target)
		&"root_sweep":
			_root_sweep(a)
		&"wayfinder_stone":
			var z := _newest_stone()
			if z != null:
				Fx.burst(parent, player.center(), Fx.NATURE_COLOR, 1.2, 0.4)
				player.global_position = z.global_position + Vector3(1.2, 0.3, 0)
				Fx.burst(parent, player.center(), Fx.NATURE_COLOR, 1.2, 0.4)
		&"gravel_storm":
			gravel_left = lt.gravel_duration
			_gravel_timer = lt.gravel_interval
			_gravel_shot(a)
		&"pebble_shot":
			_pebble_shot(a)
		&"dust_scatter":
			_dust_scatter(a)
		&"grind":
			# Sacred Grove: grinding is free and makes Amber Dust.
			if in_grove_form():
				amber_dust = mini(amber_dust + 1, dust_cap())
			else:
				pebbles -= st.grind_pebbles
			dust += 1
			Fx.burst(parent, player.hand_position(), Fx.STONE_COLOR, 0.5)
		&"grove_circle":
			_grove_circle(a)
		&"raise_ogham_stone":
			_raise_stone(a)
		&"thornquake":
			_thornquake(a)
		&"menhir_shot":
			_menhir_shot(a)
		&"walking_grove":
			_walking_grove(a)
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
			_shot_trace(a, end, Fx.STONE_COLOR, 0.1)
			if hit != null:
				deal_damage(hit, a.damage, a.school, a)
				if not interrupt_target(hit) and hit.is_casting():
					error.emit("That cast can't be interrupted")
		&"willow_step":
			_willow_step(a)
		&"rowan_ward":
			var ally := player.targeting.first_on_line(a.max_range, st.shot_width, true, false)
			var who: Node3D = ally if ally != null else player
			var size := unit_max_health(who) * a.absorb_fraction
			# Rowan's Shelter: bigger on an ally in danger.
			if has_passive(&"rowans_shelter") and unit_health_fraction(who) < lt.rowan_shelter_threshold:
				size *= lt.rowan_shelter_multiplier
			_shield(who, size, a.buff_duration)
			Fx.burst(parent, unit_center(who), RUNE_COLORS[&"rowan"], 1.3, 0.5)
		&"barkskin_ward":
			player.auras.apply(&"barkskin_ward", a.buff_duration)
			Fx.burst(parent, player.center(), Color(0.55, 0.4, 0.25), 1.6, 0.6)
		&"thorn_sling":
			_thorn_sling(a)
		&"cairn_burst":
			_cairn_burst()
		&"rootbind":
			_rootbind(a)
		&"hawthorn_hedge":
			_hawthorn_hedge(a)
		&"sacred_grove":
			player.auras.apply(&"sacred_grove", a.buff_duration)
			Fx.burst(parent, player.center() + Vector3(0, 1.0, 0), Fx.NATURE_COLOR, 3.0, 0.8)
			Game.announce("Sacred Grove! Pebbles are free, shots plant seeds, Grind makes Amber Dust.", Fx.NATURE_COLOR)


static func unit_max_health(u: Node3D) -> float:
	return u.get(&"max_health")


func _shield(who: Node3D, amount: float, seconds: float) -> void:
	var auras: AuraSet = who.get(&"auras")
	if auras == null:
		return
	var current := auras.value(&"rowan_ward") if auras.has(&"rowan_ward") else 0.0
	auras.apply(&"rowan_ward", seconds, maxf(current, amount))
	break_seal(who)


func _line_end(range_m: float, hit: Node3D) -> Vector3:
	if hit != null:
		return unit_center(hit)
	return player.hand_position() + player.facing() * range_m


## Pebble Shot: the first ally on the line is healed (Birch), the first enemy is hurt (Hawthorn).
func _shot_trace(a: AbilityData, at: Vector3, tint: Color, width: float, seconds := 0.25) -> void:
	var eye := player.eye_weapon
	if player.first_person and eye!=null and eye.visible and eye.tracer:
		Net.mirror_fx(&"streak",[player.hand_position(),at,tint,width,seconds])
		eye.tracer.trace_spell = a.id
		eye.tracer.link_palm(at,tint)
	else:
		Fx.streak(player.get_parent(),player.hand_position(),at,tint,width,seconds)


func _pebble_shot(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, true, true)
	_shot_trace(a, _line_end(a.max_range, hit), Fx.STONE_COLOR, 0.1)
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
	# Sacred Grove: every Pebble Shot is also a Seed Pebble.
	if in_grove_form() and ability(&"seed_pebble") != null:
		seeds.append({"unit": hit, "left": lt.seed_bloom_seconds, "ability": ability(&"seed_pebble")})


## Dust Scatter: a cone that heals every ally and hurts every enemy inside. Carves Rowan.
func _dust_scatter(a: AbilityData) -> void:
	Fx.cone(player.get_parent(), player.global_position, player.facing(), a.cone_angle_degrees, a.max_range, Color(0.85, 0.8, 0.6), 0.4)
	for e in enemies_in_cone(a.max_range, a.cone_angle_degrees):
		deal_damage(e, a.damage, a.school, a)
	var origin := player.global_position
	var fwd := player.facing()
	var amber := amber_dust > 0
	if amber:
		amber_dust -= 1
		_cleanse_one(player)
	for u in friendly_units():
		if u == player or unit_is_dead(u):
			continue
		var to := u.global_position - origin
		to.y = 0.0
		if to.length() <= a.max_range and (to.length() < 0.8 or rad_to_deg(fwd.angle_to(to.normalized())) <= a.cone_angle_degrees * 0.5):
			heal_unit(u, a.heal)
			# Amber Dust: also removes one harmful effect.
			if amber:
				_cleanse_one(u)
			# Burst of bloom: a seed in this ally blooms now, for more.
			for i in range(seeds.size() - 1, -1, -1):
				if seeds[i]["unit"] == u:
					var sd: Dictionary = seeds[i]
					seeds.remove_at(i)
					Game.log_text("Burst of bloom!")
					bloom(sd, lt.burst_of_bloom_multiplier)


func _raise_stone(a: AbilityData) -> void:
	var pat := pattern()
	var runes := slate.spend()
	while stones.size() >= max_stones():
		var old: GroundZone = stones.pop_front()
		if is_instance_valid(old):
			old.end()
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = (st.weave_stone_seconds if pat == &"weave" else a.buff_duration) - (lt.elder_grove_seconds_less if has_passive(&"elder_grove") else 0.0)
	# Wispmire W4: a stone planted on peat takes root and lasts longer.
	zone.duration += BogController.root_bonus(player.get_tree(), cast_point, &"ogham_stone")
	zone.pulse_seconds = st.stone_pulse_seconds
	zone.color = Color(0.6, 0.9, 0.5)
	zone.runes = runes
	zone.has_stone = true
	var triad_birch := pat == &"triad" and runes[0] == &"birch"
	zone.on_pulse = func(z: GroundZone) -> void: _stone_pulse(z, triad_birch)
	place_zone(zone, a, cast_point)
	stones.append(zone)
	Fx.ring(player.get_parent(), cast_point, zone.color, a.radius, 0.5)
	Fx.spray(player.get_parent(), cast_point, Fx.STONE_COLOR.darkened(0.3), 24, 7.0, true)
	Fx.sound(player.get_parent(), "boulder", cast_point)
	if pat == &"triad":
		Game.log_text("Triad of %s!" % rune_display_name(runes[0]))
		if runes[0] == &"hawthorn":
			for e in enemies_within(cast_point, a.radius):
				if not e.is_boss:
					e.auras.apply(&"rooted", st.triad_hawthorn_root_seconds)
			Fx.disc(player.get_parent(), cast_point, a.radius, RUNE_COLORS[&"hawthorn"], 0.8)
	elif pat == &"weave":
		Game.log_text("Weave: the stone stands longer.")
	# Thicket: a Hawthorn Triad stone next to a hedge keeps the hedge up until the stone ends.
	if pat == &"triad" and runes[0] == &"hawthorn":
		for h in hedges:
			if is_instance_valid(h) and not h.is_queued_for_deletion() and h.global_position.distance_to(cast_point) <= lt.thicket_reach:
				h.time_left = maxf(h.time_left, zone.duration)
				Game.log_text("Thicket! The hedge stands with the stone.")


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
	place_zone(zone, a, player.global_position)
	_grove = zone
	Fx.burst(player.get_parent(), player.center(), Fx.NATURE_COLOR, a.radius * 0.5, 0.8)


func _willow_step(a: AbilityData) -> void:
	var input := player.move_input()
	var dir := player.global_basis * Vector3(input.x, 0, input.y)
	if dir.length() < 0.1:
		dir = player.facing()
	dir = dir.normalized()
	# Walk the line: stepping along your Ley Line goes farther and heals allies you pass.
	var dist := a.dash_distance
	var pair := ley_pair()
	var on_line := not pair.is_empty() and _near_segment(player.global_position, pair[0].global_position, pair[1].global_position)
	if on_line:
		dist *= lt.walk_the_line_multiplier
		Game.log_text("Walk the line!")
		var start := player.global_position
		var end := start + dir * dist
		for u in friendly_units():
			if u != player and not unit_is_dead(u):
				var c := Geometry3D.get_closest_point_to_segment(u.global_position, start, end)
				if c.distance_to(u.global_position) <= lt.ley_width + 1.0:
					heal_unit(u, lt.walk_the_line_heal)
	player.dash(dir, dist, a.dash_seconds)
	free_pebble = true
	for i in 4:
		Fx.burst(player.get_parent(), player.global_position + dir * dist * i / 3.0 + Vector3(0, 0.3, 0), Fx.NATURE_COLOR, 0.6, 0.5)


func _fallen_ally() -> Node3D:
	for n in get_tree().get_nodes_in_group(&"allies"):
		var u := n as Node3D
		if u != null and u != player and unit_is_dead(u) and u.global_position.distance_to(player.global_position) <= st.resurrect_range:
			return u
	return null


# ---------------------------------------------------------------- loadout pool abilities (BT8)

## Seed Pebble: the first ally on the line (or you) gets a seed that blooms into a big heal.
## An enemy hit gets a seed that blooms for damage.
func _seed_pebble(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, true, true)
	_shot_trace(a, _line_end(a.max_range, hit), Color(0.75, 0.95, 0.6), 0.1)
	var who: Node3D = hit if hit != null else player
	seeds.append({"unit": who, "left": lt.seed_bloom_seconds, "ability": a})
	Fx.burst(player.get_parent(), unit_center(who), Color(0.75, 0.95, 0.6), 0.5, 0.4)


func _process_seeds(delta: float) -> void:
	for i in range(seeds.size() - 1, -1, -1):
		var s: Dictionary = seeds[i]
		s["left"] = float(s["left"]) - delta
		if not is_instance_valid(s["unit"]):
			seeds.remove_at(i)
			continue
		var u: Node3D = s["unit"]
		if float(s["left"]) <= 0.0:
			seeds.remove_at(i)
			bloom(s)


## A seed blooms: heal an ally, or hurt an enemy.
func bloom(s: Dictionary, power: float = 1.0) -> void:
	if not is_instance_valid(s["unit"]):
		return
	var u: Node3D = s["unit"]
	var a: AbilityData = s["ability"]
	Fx.burst(player.get_parent(), unit_center(u), Color(0.75, 1.0, 0.55), 1.4, 0.5)
	if u is EnemyBase:
		deal_damage(u as EnemyBase, a.damage * power, a.school, a, "Seed bloom")
	elif not unit_is_dead(u):
		heal_unit(u, a.heal * power)


func _process_gravel(delta: float) -> void:
	if gravel_left <= 0.0:
		return
	if not player.can_act() or casting != null:
		gravel_left = 0.0
		return
	gravel_left -= delta
	_gravel_timer -= delta
	if _gravel_timer <= 0.0:
		_gravel_timer += lt.gravel_interval
		if pebbles <= 0:
			gravel_left = 0.0
			return
		pebbles -= 1
		_gravel_shot(ability(&"gravel_storm"))


## One Gravel Storm pebble: half a Pebble Shot to the first ally or enemy where you face.
func _gravel_shot(a: AbilityData) -> void:
	var shot := ability(&"pebble_shot")
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, true, true)
	_shot_trace(a, _line_end(a.max_range, hit), Fx.STONE_COLOR, 0.06)
	if hit == null:
		return
	# Stone storm: fired from inside your own stone, each pebble splits into three.
	var split := lt.stone_storm_split if in_own_stone() else 1
	for i in split:
		if hit is EnemyBase:
			deal_damage(hit as EnemyBase, shot.damage * lt.gravel_power, a.school, a, "Stone storm" if split > 1 else "Gravel Storm", true)
			heal_unit(player, shot.heal * st.pebble_self_heal_fraction * lt.gravel_power, false)
		elif not unit_is_dead(hit):
			heal_unit(hit, shot.heal * lt.gravel_power)


## Ley Line: two stones close enough are joined by a line that heals allies and hurts enemies on it.
func _process_ley_line(delta: float) -> void:
	var pair := ley_pair()
	if pair.is_empty():
		if _ley_mesh != null and is_instance_valid(_ley_mesh):
			_ley_mesh.queue_free()
		_ley_mesh = null
		return
	var a: Vector3 = pair[0].global_position
	var b: Vector3 = pair[1].global_position
	_draw_ley(a, b)
	_ley_timer -= delta
	if _ley_timer > 0.0:
		return
	_ley_timer = 1.0
	for u in friendly_units():
		if not unit_is_dead(u) and _near_segment(u.global_position, a, b):
			heal_unit(u, lt.ley_heal_per_second, false)
	for e in player.targeting.alive_enemies():
		if _near_segment(e.global_position, a, b):
			deal_damage(e, lt.ley_damage_per_second, &"nature", ability(&"raise_ogham_stone"), "Ley Line")


## The two stones a Ley Line joins, or [] when there is no line.
func ley_pair() -> Array[GroundZone]:
	var out: Array[GroundZone] = []
	if not has_passive(&"ley_line") or stones.size() < 2:
		return out
	var s1 := stones[stones.size() - 2]
	var s2 := stones[stones.size() - 1]
	if not is_instance_valid(s1) or not is_instance_valid(s2):
		return out
	if s1.global_position.distance_to(s2.global_position) > lt.ley_max_distance:
		return out
	out.append(s1)
	out.append(s2)
	return out


func _near_segment(p: Vector3, a: Vector3, b: Vector3) -> bool:
	var c := Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, Vector3(b.x, a.y, b.z))
	return Vector2(c.x - p.x, c.z - p.z).length() <= lt.ley_width


func _draw_ley(a: Vector3, b: Vector3) -> void:
	if _ley_mesh == null or not is_instance_valid(_ley_mesh):
		_ley_mesh = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.25, 0.08, 1.0)
		_ley_mesh.mesh = box
		_ley_mesh.material_override = Greybox.material(Color(0.6, 1.0, 0.7), 2.5)
		player.get_parent().add_child(_ley_mesh)
	var mid := (a + b) * 0.5 + Vector3(0, 0.15, 0)
	_ley_mesh.global_position = mid
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	if flat.length() > 0.01:
		_ley_mesh.look_at(mid + flat, Vector3.UP)
	_ley_mesh.scale = Vector3(1, 1, flat.length())


# ---------------------------------------------------------------- playstyle abilities (BT9)

func max_stones() -> int:
	return lt.elder_grove_stones if has_passive(&"elder_grove") else st.max_stones


## Blackthorn Staff: a melee strike that heals the most hurt allies for the damage dealt.
func _blackthorn_staff(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	_shot_trace(a, target.center(), Color(0.45, 0.6, 0.3), 0.08, 0.3)
	var hit := deal_damage(target, a.damage, a.school, a)
	if hit == null:
		return
	var hurt: Array[Node3D] = []
	for u in friendly_units():
		if not unit_is_dead(u) and u.global_position.distance_to(player.global_position) <= lt.staff_heal_range:
			hurt.append(u)
	hurt.sort_custom(func(x: Node3D, y: Node3D) -> bool: return unit_health_fraction(x) < unit_health_fraction(y))
	for i in mini(lt.staff_heal_targets, hurt.size()):
		heal_unit(hurt[i], hit.amount, false, false)
	# Stonehide: each staff hit regrows a Pebble.
	if stonehide_active() and pebbles < pebble_cap():
		pebbles += 1
	# Combo with Seed Pebble: every seed you planted blooms sooner.
	if is_slotted(&"seed_pebble"):
		for sd in seeds:
			sd["left"] = float(sd["left"]) - lt.staff_seed_speedup


## Root Sweep: hurts enemies around you and puts a Birch heal over time on nearby allies.
func _root_sweep(a: AbilityData) -> void:
	var parent := player.get_parent()
	Fx.disc(parent, player.global_position, a.radius, RUNE_COLORS[&"birch"], 0.5)
	for e in enemies_within(player.global_position, a.radius):
		deal_damage(e, a.damage, a.school, a)
	for u in friendly_units():
		if not unit_is_dead(u) and u.global_position.distance_to(player.global_position) <= lt.root_sweep_ally_range:
			hots.append({"unit": u, "left": lt.root_sweep_hot_seconds, "per_second": lt.root_sweep_hot_per_second})
	# Combo with Raise Ogham Stone: a stone you sweep next to pulses once more.
	if is_slotted(&"raise_ogham_stone"):
		for z in stones:
			if is_instance_valid(z) and z.contains(player.global_position) and z.on_pulse.is_valid():
				z.on_pulse.call(z)


func _process_hots(delta: float) -> void:
	for i in range(hots.size() - 1, -1, -1):
		var h: Dictionary = hots[i]
		var u: Node3D = h["unit"]
		h["left"] = float(h["left"]) - delta
		if not is_instance_valid(u) or unit_is_dead(u) or float(h["left"]) <= 0.0:
			hots.remove_at(i)
			continue
		heal_unit(u, float(h["per_second"]) * delta, false)


func _newest_stone() -> GroundZone:
	for i in range(stones.size() - 1, -1, -1):
		if is_instance_valid(stones[i]) and not stones[i].is_queued_for_deletion():
			return stones[i]
	return null



# ---------------------------------------------------------------- more abilities (BT10)

## True while you stand inside one of your Ogham Stones (Stone storm).
func in_own_stone() -> bool:
	for z in stones:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.contains(player.global_position):
			return true
	return false


## Thorn Sling: the first enemy where you face takes a hit and bleeds.
func _thorn_sling(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, false, true) as EnemyBase
	_shot_trace(a, _line_end(a.max_range, hit), RUNE_COLORS[&"hawthorn"], 0.1)
	if hit == null:
		return
	deal_damage(hit, a.damage, a.school, a, "", true)
	hit.apply_dot(&"thorn_sling", self, a, a.tick_damage, a.tick_seconds, a.buff_duration, a.school)
	if hit.has_method(&"engage"):
		hit.call(&"engage")


## Cairn Burst: the newest stone fires every pulse it had left, then crumbles.
func _cairn_burst() -> void:
	var z := _newest_stone()
	if z == null:
		return
	var left := maxi(1, floori(z.time_left / z.pulse_seconds))
	Fx.burst(player.get_parent(), z.global_position + Vector3(0, 1.2, 0), Fx.STONE_COLOR, z.radius * 0.6, 0.5)
	for i in left:
		if z.on_pulse.is_valid():
			z.on_pulse.call(z)
	Game.log_text("Cairn Burst: %d pulses at once." % left)
	z.end()


## Rootbind: root the first enemy where you face.
func _rootbind(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, st.shot_width, false, true) as EnemyBase
	_shot_trace(a, _line_end(a.max_range, hit), Color(0.5, 0.4, 0.25), 0.12)
	if hit == null:
		return
	if hit.is_boss:
		Fx.floating_text(player.get_parent(), hit.center() + Vector3(0, 1.4, 0), "Too strong", Color.GRAY)
		return
	hit.auras.apply(&"rooted", a.buff_duration)
	if hit.has_method(&"engage"):
		hit.call(&"engage")


## Hawthorn Hedge: a wall of thorns at the reticle, across the way you face.
func _hawthorn_hedge(a: AbilityData) -> void:
	var hedge := HawthornHedge.new()
	hedge.combat = self
	hedge.ability = a
	hedge.length = lt.hedge_length
	hedge.width = lt.hedge_width
	hedge.damage_per_second = lt.hedge_damage_per_second
	hedge.push = lt.hedge_push
	hedge.time_left = a.buff_duration
	player.get_parent().add_child(hedge)
	hedge.global_position = cast_point
	var fwd := player.facing()
	fwd.y = 0.0
	if fwd.length() > 0.01:
		hedge.global_basis = Basis.looking_at(fwd.normalized(), Vector3.UP)
	for i in range(hedges.size() - 1, -1, -1):
		if not is_instance_valid(hedges[i]) or hedges[i].is_queued_for_deletion():
			hedges.remove_at(i)
	hedges.append(hedge)


# ---------------------------------------------------------------- spenders (specs/spenders/spec.md)

func _living_friends_within(at: Vector3, radius_m: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for u in friendly_units():
		if not unit_is_dead(u) and u.global_position.distance_to(at) <= radius_m:
			out.append(u)
	return out


## Thornquake (SP30): the melee Seer's spender. Hurts what is close, helps everyone near.
func _thornquake(a: AbilityData) -> void:
	var parent := player.get_parent()
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var hawthorn := runes.count(&"hawthorn")
	var birch := runes.count(&"birch")
	var rowan := runes.count(&"rowan")
	var ground := player.global_position
	var tint: Color = RUNE_COLORS.get(spent["triad"], a.color)
	Fx.spikes(parent, ground, tint, a.radius, 18, 2.0)
	Fx.ring(parent, ground, tint, a.radius, 0.4)
	Fx.spray(parent, ground, Color(0.42, 0.33, 0.22), 26, 8.0, true)
	Fx.spray(parent, ground, tint, 24, 6.0)
	Fx.sound(parent, "roots", ground)
	if birch > 0 or rowan > 0:
		Fx.ring(parent, ground, Color(0.85, 1.0, 0.8), sp.quake_ally_range, 0.8)
	if hawthorn > 0:
		for e in enemies_within(player.global_position, a.radius):
			deal_damage(e, a.damage * hawthorn, a.school, a)
			if spent["triad"] == &"hawthorn":
				e.apply_dot(&"brambles", self, a, sp.brambles_damage_per_second, 1.0, sp.brambles_seconds, a.school)
	for u in _living_friends_within(player.global_position, sp.quake_ally_range):
		if birch > 0:
			heal_unit(u, a.heal * birch)
		if spent["triad"] == &"birch":
			hots.append({"unit": u, "left": sp.overgrowth_seconds, "per_second": sp.overgrowth_heal_per_second})
		add_shield(u, sp.quake_shield_per_rowan * rowan * (sp.canopy_multiplier if spent["triad"] == &"rowan" else 1.0))
	if spent["pattern"] == &"weave":
		pebbles = mini(pebble_cap(), pebbles + sp.deep_roots_pebbles)
		dust = mini(dust_cap(), dust + sp.deep_roots_dust)
		Game.log_text("Deep Roots: your pouch refills.")


func _menhir_target(a: AbilityData) -> Node3D:
	return player.targeting.first_on_line(clear_length(player.global_position, player.facing(), a.max_range), st.shot_width, true, true)


## Menhir Shot (SP31): the whole Slate in one stone, for one target.
func _menhir_shot(a: AbilityData) -> void:
	var hit := _menhir_target(a)
	var spent := read_slate()
	if hit == null:
		return
	_menhir_land(a, hit, spent, player.hand_position())
	if spent["pattern"] == &"weave":
		var next := _skip_target(hit)
		if next != null:
			Game.log_text("Skipping Stone!")
			_menhir_land(a, next, spent, unit_center(hit))


## Skipping Stone: the nearest other enemy after an enemy, the most hurt other ally after an ally.
func _skip_target(first: Node3D) -> Node3D:
	var best: Node3D = null
	if first is EnemyBase:
		for e in enemies_within(first.global_position, sp.skipping_range):
			if e != first and e.can_take_arcs() and (best == null or e.global_position.distance_to(first.global_position) < best.global_position.distance_to(first.global_position)):
				best = e
		return best
	for u in _living_friends_within(first.global_position, sp.skipping_range):
		if u != first and (best == null or unit_health_fraction(u) < unit_health_fraction(best)):
			best = u
	return best


func _menhir_land(a: AbilityData, who: Node3D, spent: Dictionary, from: Vector3) -> void:
	var parent := player.get_parent()
	var runes: Array[StringName] = spent["runes"]
	var triad: StringName = spent["triad"]
	var hawthorn := runes.count(&"hawthorn")
	var birch := runes.count(&"birch")
	var rowan := runes.count(&"rowan") * (sp.stoneskin_multiplier if triad == &"rowan" else 1.0)
	var at := who.global_position
	var tint: Color = RUNE_COLORS.get(triad, a.color)
	Fx.hurl(parent, &"stone", from, unit_center(who), tint, 0.2, 1.3)
	Fx.ring(parent, at, tint, 3.0, 0.45)
	Fx.spray(parent, unit_center(who), Fx.STONE_COLOR, 20, 8.0, true)
	Fx.spray(parent, unit_center(who), tint, 22, 6.0)
	Fx.sound(parent, "boulder", at)
	if who is EnemyBase:
		var e := who as EnemyBase
		if hawthorn > 0:
			deal_damage(e, a.damage * hawthorn, a.school, a)
		if birch > 0:
			heal_unit(player, sp.menhir_self_heal * birch)
		if rowan > 0.0:
			weaken(e, sp.weakened_per_rune * rowan, sp.weakened_seconds)
		if e.has_method(&"engage"):
			e.call(&"engage")
	else:
		if birch > 0:
			heal_unit(who, a.heal * birch)
		add_shield(who, sp.menhir_shield_per_rowan * rowan)
		if hawthorn > 0:
			for e in enemies_within(at, a.radius):
				deal_damage(e, sp.menhir_thorn_damage * hawthorn, a.school, a)
	if triad == &"hawthorn":
		Fx.spikes(parent, at, RUNE_COLORS[&"hawthorn"], a.radius, 12)
		for e in enemies_within(at, a.radius):
			if e != who:
				deal_damage(e, a.damage * hawthorn * sp.shatterstone_share, a.school, a, "Shatterstone")
	elif triad == &"birch":
		seeds.append({"unit": who, "left": lt.seed_bloom_seconds, "ability": ability(&"seed_pebble")})


## Walking Grove (SP32): an Ogham Stone's pulse that goes where you go.
func _walking_grove(a: AbilityData) -> void:
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var triad: StringName = spent["triad"]
	var birch := runes.count(&"birch")
	var hawthorn := runes.count(&"hawthorn")
	var pulse := func(z: GroundZone) -> void:
		Fx.ring(player.get_parent(), z.global_position, a.color, z.radius, 0.6)
		if birch > 0:
			for u in _living_friends_within(z.global_position, z.radius):
				heal_unit(u, a.heal * birch, false)
		if hawthorn > 0:
			for e in enemies_within(z.global_position, z.radius):
				deal_damage(e, a.tick_damage * hawthorn, a.school, a)
				if triad == &"hawthorn":
					e.auras.apply(&"slowed", a.tick_seconds + 0.5, sp.briar_cloak_slow)
	var zone := start_follow_zone(a, player, a.radius, a.buff_duration, pulse, &"grove")
	zone.runes = runes
	Fx.sound(player.get_parent(), "roots", player.global_position, -4.0)
	if triad == &"birch":
		zone.ended.connect(func(z: GroundZone) -> void:
			Game.log_text("Last Bloom!")
			Fx.ring(player.get_parent(), player.global_position, Fx.NATURE_COLOR, z.radius, 0.7)
			Fx.spray(player.get_parent(), player.center(), Color(1.0, 0.75, 0.85), 44, 9.0)
			Fx.sound(player.get_parent(), "roots", player.global_position)
			for u in _living_friends_within(z.global_position, z.radius):
				heal_unit(u, sp.last_bloom_heal))
	elif triad == &"rowan":
		add_shield(player, sp.unbending_shield)
	elif spent["pattern"] == &"weave":
		player.auras.apply(&"wildwood_stride", a.buff_duration, sp.wildwood_stride_speed)

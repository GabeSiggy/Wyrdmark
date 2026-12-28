class_name BarrowKnightCombat
extends ClassCombat
## The Barrow Knight (tank): damage taken becomes Grit, Grit becomes healing (classes spec T8).
## Slate runes: Grave (damage), Bone (absorb), Blood (healing). Spender: Barrow Verdict.
## Ability numbers: res://data/abilities/barrow_knight/*.tres. Class numbers: res://data/tuning/barrow_knight_tuning.tres.

const RUNE_COLORS := {
	&"grave": Color(0.35, 0.8, 0.5, 0.95),
	&"bone": Color(0.85, 0.82, 0.7, 0.95),
	&"blood": Color(0.8, 0.15, 0.2, 0.95),
}

## Metres either side of the Grave Javelin's line.
const JAVELIN_WIDTH := 1.2

var kt: BarrowKnightTuning
var grit: float = 0.0
## Recent damage taken: [time, amount] pairs, for Death's Toll.
var _damage_log: Array = []
var _shade: bool = false
var meter_grit_gained: float = 0.0
var _chill_timer: float = 0.0
## Grave Javelin hits: enemy instance id -> time, for the Barrow Chains combo.
var _javelin_marks: Dictionary = {}
var _lanterns: Array[GroundZone] = []
## Rot Fields standing now (Grave pit, Feast in the rot).
var _rot_fields: Array[GroundZone] = []
## Raise Thrall's bot while it stands.
var thrall: PartyBot = null
var _crown_was_on: bool = false


func _init() -> void:
	class_id = &"barrow_knight"
	weave_needs_one_of_each = true


func _class_ready() -> void:
	kt = load("res://data/tuning/barrow_knight_tuning.tres")
	grit = 0.0


# ---------------------------------------------------------------- resource: Grit

func resource_value() -> float:
	return grit


func resource_max() -> float:
	return lt.gravebound_max_grit if has_passive(&"gravebound") else kt.max_grit


func resource_name() -> String:
	return "Grit"


func resource_color() -> Color:
	return Color(0.75, 0.2, 0.2)


func _set_resource(v: float) -> void:
	grit = clampf(v, 0.0, resource_max())


func gain_grit(amount: float) -> void:
	var before := grit
	_set_resource(grit + amount)
	meter_grit_gained += grit - before


func extra_resource_text() -> String:
	if _shade:
		return "SHADE: heal above %d%% or die!" % int(kt.unquiet_rest_survive_fraction * 100)
	var bits: Array[String] = []
	if is_slotted(&"unquiet_rest"):
		var left := cooldowns.remaining(&"unquiet_rest")
		bits.append("Unquiet Rest: " + ("ready" if left <= 0.0 else "%d:%02d" % [int(left) / 60, int(left) % 60]))
	if has_passive(&"bone_armor") and bone_armor_stacks() > 0:
		bits.append("Bone Armor %d" % bone_armor_stacks())
	if player.auras.has(&"barrow_crown"):
		bits.append("CROWNED")
	return "   ".join(bits)


func bone_armor_stacks() -> int:
	return int(player.auras.value(&"bone_armor")) if player.auras.has(&"bone_armor") else 0


## Spec C6: 1 Grit per 1% of max health lost. Also remembers the hit for Death's Toll.
func on_damage_taken(amount: float) -> void:
	gain_grit(amount / player.max_health * 100.0 * _grit_per_percent_lost())
	_damage_log.append([now(), amount])
	# Bone Armor: a big hit breaks one stack.
	if bone_armor_stacks() > 0 and amount > player.max_health * lt.bone_armor_break_fraction:
		var left := bone_armor_stacks() - 1
		if left <= 0:
			player.auras.remove(&"bone_armor")
		else:
			player.auras.set_value(&"bone_armor", left)


func damage_taken_recently() -> float:
	var total := 0.0
	for entry in _damage_log:
		if now() - (entry[0] as float) <= kt.deaths_toll_window:
			total += entry[1]
	return total


func _class_process(delta: float) -> void:
	while not _damage_log.is_empty() and now() - (_damage_log[0][0] as float) > kt.deaths_toll_window:
		_damage_log.pop_front()
	if not player.in_combat() and grit > 0.0:
		grit = maxf(0.0, grit - _grit_decay() * delta * (lt.gravebound_decay_multiplier if has_passive(&"gravebound") else 1.0))
	# Triad of Blood: heal over time.
	if player.auras.has(&"blood_mend") and not player.is_dead:
		player.receive_heal(player.auras.value(&"blood_mend") * delta, false)
	# Crown of the Barrow King: max health goes up while it lasts.
	var crown_on := player.auras.has(&"barrow_crown")
	if crown_on != _crown_was_on:
		_crown_was_on = crown_on
		player.call(&"_apply_gear")
	# Chill of the Mound: nearby enemies move slower.
	if has_passive(&"chill_of_the_mound"):
		_chill_timer -= delta
		if _chill_timer <= 0.0:
			_chill_timer = 0.25
			for e in enemies_within(player.global_position, lt.chill_radius):
				e.auras.apply(&"slowed", 0.5, lt.chill_slow)
	# Unquiet Rest ends: back above 30% or die.
	if _shade and not player.auras.has(&"unquiet_rest"):
		_shade = false
		if player.health < player.max_health * kt.unquiet_rest_survive_fraction:
			player.die("Unquiet Rest")
		else:
			Game.announce("You claw your way back from the barrow!", Fx.GRAVE_COLOR)


## Grit for each 1% of max health lost.
func _grit_per_percent_lost() -> float:
	return kt.grit_per_percent_lost


## Grit lost per second out of a fight.
func _grit_decay() -> float:
	return kt.grit_decay_per_second


func reset_for_respawn() -> void:
	super.reset_for_respawn()
	grit = 0.0
	_shade = false
	_damage_log.clear()


func on_player_died() -> void:
	super.on_player_died()
	_shade = false


# ---------------------------------------------------------------- defences and Lone Path

## The tank makes far more threat than anyone else (group roles spec G1). [Guess] 5x.
func threat_multiplier() -> float:
	return kt.threat_multiplier


func lone_path_damage_bonus() -> float:
	return Party.by_size(kt.lone_path_damage_bonus, Game.party_size)


func lone_path_damage_reduction() -> float:
	return Party.by_size(kt.lone_path_damage_reduction, Game.party_size)


func max_health_multiplier() -> float:
	var m := kt.max_health_multiplier
	if player != null and player.auras.has(&"barrow_crown"):
		m *= 1.0 + lt.crown_health_bonus
	return m


## Cairn Slam's Grave Mark: marked enemies take more damage from you.
func _class_damage_multiplier(target: EnemyBase, _school: StringName) -> float:
	return 1.0 + lt.grave_mark_bonus if target.auras.has(&"grave_mark") else 1.0


## Mastery: the Knight heals himself for more (classes spec, "Values").
func mastery_heal_bonus(unit: Node3D) -> float:
	return player.gear.mastery() if unit == player else 0.0


func _blood_multiplier() -> float:
	var m := lt.bloodsworn_blood_multiplier if has_passive(&"bloodsworn") else 1.0
	# Hungering Blade: Blood runes heal double while it lasts.
	if player.auras.has(&"hungering_blade"):
		m *= lt.hungering_blood_multiplier
	return m


## Shroud of the Barrow: soaks magic (not physical) damage; what it soaks becomes Grit.
func absorb_school_damage(amount: float, school: StringName) -> float:
	if school == &"physical" or amount <= 0.0 or not player.auras.has(&"barrow_shroud"):
		return amount
	var shield := player.auras.value(&"barrow_shroud")
	var absorbed := minf(shield, amount)
	if shield - absorbed <= 0.0:
		player.auras.remove(&"barrow_shroud")
	else:
		player.auras.set_value(&"barrow_shroud", shield - absorbed)
	gain_grit(absorbed * lt.shroud_grit_per_damage)
	return amount - absorbed


func ability_range(a: AbilityData) -> float:
	if a.id == &"barrow_chains" and has_passive(&"long_shackle"):
		return a.max_range + lt.long_shackle_range
	return a.max_range


func rune_carved_by(a: AbilityData) -> StringName:
	if a.id == &"barrow_chains" and has_passive(&"long_shackle"):
		return &"grave"
	return a.carves_rune


## Would spending the Slate now give this Triad? Counts the Crown, like spend_slate().
func _would_be_triad(rune: StringName) -> bool:
	if player.auras.has(&"barrow_crown") and not slate.is_empty():
		return pattern() == &"weave" or slate.most_common() == rune
	return RuneSlate.is_triad_of(slate.runes, rune)


## What the spenders cover depends on the vows on the Slate, so the mark never promises more (CL2).
func zone_of(a: AbilityData) -> AbilityZone:
	match a.id:
		&"grave_javelin":
			return AbilityZone.line(a.max_range, JAVELIN_WIDTH)
		&"barrow_verdict":
			return AbilityZone.cone(kt.triad_grave_range, kt.triad_grave_angle) if _would_be_triad(&"grave") else null
		&"bonewhirl":
			return AbilityZone.circle(sp.wide_swing_radius if _would_be_triad(&"grave") else a.radius, AbilityZone.Anchor.SELF)
		&"grave_volley":
			return super(a) if _would_be_triad(&"grave") or _would_be_triad(&"blood") or pattern() == &"weave" else null
	return super(a)


func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	if a.id == &"unquiet_rest":
		return "Unquiet Rest works by itself when you would die"
	return ""


func damage_taken_multiplier() -> float:
	var m := 1.0
	if player.auras.has(&"bone_wall"):
		m *= 1.0 - ability(&"bone_wall").damage_reduction
	if player.auras.has(&"bone_ward"):
		m *= 1.0 - kt.triad_bone_damage_reduction
	m *= 1.0 - lt.bone_armor_per_stack * bone_armor_stacks()
	var whirl := follow_zone(&"bonewhirl")
	if whirl != null:
		m *= 1.0 - sp.whirl_reduction_per_bone * whirl.runes.count(&"bone")
	return m


func healing_taken_multiplier() -> float:
	return kt.unquiet_rest_healing_multiplier if _shade else 1.0


## Unquiet Rest: when killed, become a shade for 6s instead. While a shade you can't die.
func prevent_death() -> bool:
	if _shade:
		return true
	if not is_slotted(&"unquiet_rest") or cooldowns.remaining(&"unquiet_rest") > 0.0:
		return false
	_shade = true
	cooldowns.start(&"unquiet_rest", kt.unquiet_rest_cooldown)
	player.auras.apply(&"unquiet_rest", kt.unquiet_rest_seconds)
	Game.announce("Unquiet Rest! You are a shade: get healed above %d%% in %ds." % [int(kt.unquiet_rest_survive_fraction * 100), int(kt.unquiet_rest_seconds)], Fx.GRAVE_COLOR)
	Fx.burst(player.get_parent(), player.center(), Fx.GRAVE_COLOR, 2.5, 0.8)
	return true


func is_shade() -> bool:
	return _shade


# ---------------------------------------------------------------- HUD

func rune_letter(r: StringName) -> String:
	match r:
		&"grave":
			return "G"
		&"bone":
			return "Bo"
		&"blood":
			return "Bl"
	return "?"


func rune_color(r: StringName) -> Color:
	return RUNE_COLORS.get(r, Color.GRAY)


func meter_lines() -> Array[String]:
	return ["Healing: %d   HPS: %d" % [int(meter_heal_total), int(meter_hps())],
		"Grit gained: %d" % int(meter_grit_gained)]


func _on_meter_reset() -> void:
	meter_grit_gained = 0.0


func help_notes() -> String:
	return """Getting hit builds Grit
Death's Toll spends 40 Grit to heal
Unquiet Rest cheats death (3 min)"""


func slot_highlighted(a: AbilityData) -> bool:
	return (a.id == &"bone_wall" and player.auras.has(&"bone_wall")) \
		or (a.id == &"hungering_blade" and player.auras.has(&"hungering_blade")) \
		or (a.id == &"shroud_of_the_barrow" and player.auras.has(&"barrow_shroud"))


# ---------------------------------------------------------------- abilities

func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	match a.id:
		&"barrow_cleave":
			Fx.cone(parent, player.global_position, player.facing(), a.cone_angle_degrees, a.max_range, Fx.GRAVE_COLOR, 0.3)
			for e in enemies_in_cone(a.max_range, a.cone_angle_degrees, a.max_targets):
				deal_damage(e, a.damage, a.school, a)
		&"marrow_rend":
			deal_damage(target, a.damage, a.school, a)
			target.apply_dot(&"marrow_rend", self, a, a.tick_damage, a.tick_seconds, a.buff_duration, a.school)
			target.auras.apply(&"rended", a.buff_duration, kt.rend_vulnerability)
			impact(target.center(), Fx.BLOOD_COLOR, 0.8)
		&"leeching_strike":
			var hit := deal_damage(target, a.damage, a.school, a)
			Fx.streak(parent, target.center(), player.center(), Fx.BLOOD_COLOR, 0.1, 0.35)
			if hit != null:
				heal_unit(player, hit.amount * kt.leech_fraction, true, false)
			# Hungering Blade: no cooldown while it lasts.
			if player.auras.has(&"hungering_blade"):
				cooldowns.clear(a.id)
		&"rot_field":
			_rot_field(a)
		&"barrow_verdict":
			_barrow_verdict(a, target)
		&"grave_volley":
			_grave_volley(a, target)
		&"bonewhirl":
			_bonewhirl(a)
		&"headsmans_due":
			_headsmans_due(a, target)
		&"deaths_toll":
			var amount := maxf(damage_taken_recently() * kt.deaths_toll_fraction, player.max_health * kt.deaths_toll_min_fraction)
			# Feast in the rot: inside your Rot Field, heal more for each enemy in it.
			var field := rot_field_at(player.global_position)
			if field != null:
				var feast := enemies_within(field.global_position, field.radius).size()
				if feast > 0:
					amount += player.max_health * lt.feast_heal_per_enemy * feast
					Game.log_text("Feast in the rot! (%d)" % feast)
			heal_unit(player, amount, true, false)
			Fx.burst(parent, player.center(), Fx.BLOOD_COLOR, 1.6, 0.5)
		&"hollow_bash":
			deal_damage(target, a.damage, a.school, a)
			var was_casting := target.is_casting()
			if interrupt_target(target):
				# Cold Iron: a real interrupt gives Grit and carves Bone.
				if was_casting and has_passive(&"cold_iron"):
					gain_grit(lt.cold_iron_grit)
					slate.carve(&"bone")
			elif target.is_casting():
				error.emit("That cast can't be interrupted")
			impact(target.center(), Fx.STONE_COLOR, 0.8)
		&"barrow_chains":
			_barrow_chains(a, target)
			# Combo with Grave Javelin: Chains on a target the Javelin hit in the last 4s refunds once.
			if is_slotted(&"grave_javelin") and _javelin_marks.has(target.get_instance_id()):
				if now() - float(_javelin_marks[target.get_instance_id()]) <= lt.javelin_chains_window:
					cooldowns.clear(a.id)
					Fx.floating_text(parent, player.center() + Vector3(0, 1.6, 0), "Chains refunded", Fx.GRAVE_COLOR)
				_javelin_marks.erase(target.get_instance_id())
		&"grave_javelin":
			_grave_javelin(a)
		&"barrow_lantern":
			_barrow_lantern(a)
		&"deathless_charge":
			_barrow_chains(a, target, true)
			target.auras.apply(&"rooted", lt.charge_root_seconds)
			gain_grit(lt.charge_grit)
		&"grave_call":
			target.auras.apply(&"taunted", kt.taunt_seconds)
			if target.has_method(&"engage"):
				target.call(&"engage")
			# Group roles spec G6: top of the threat table and forced onto the Knight for a while.
			target.taunt_by(player, kt.taunt_seconds)
			Fx.streak(parent, player.center(), target.center(), Fx.GRAVE_COLOR, 0.06, 0.4)
			Fx.floating_text(parent, target.center() + Vector3(0, 1.4, 0), "Taunted", Fx.GRAVE_COLOR)
		&"bone_wall":
			player.auras.apply(&"bone_wall", a.buff_duration)
			Fx.burst(parent, player.center(), Fx.STONE_COLOR, 1.6, 0.6)
		&"cairn_slam":
			Fx.disc(parent, player.global_position, a.radius, Fx.GRAVE_COLOR, 0.5)
			for e in enemies_within(player.global_position, a.radius):
				deal_damage(e, a.damage, a.school, a)
				e.auras.apply(&"grave_mark", lt.grave_mark_seconds)
		&"wights_grasp":
			_wights_grasp(a)
		&"grave_bargain":
			_grave_bargain()
		&"hungering_blade":
			player.auras.apply(&"hungering_blade", a.buff_duration)
			cooldowns.clear(&"leeching_strike")
			Fx.burst(parent, player.center(), Fx.BLOOD_COLOR, 1.4, 0.5)
		&"shroud_of_the_barrow":
			player.auras.apply(&"barrow_shroud", a.buff_duration, player.max_health * a.absorb_fraction)
			Fx.burst(parent, player.center(), Color(0.4, 0.55, 0.5), 1.8, 0.6)
		&"raise_thrall":
			_raise_thrall()
		&"crown_of_the_barrow_king":
			player.auras.apply(&"barrow_crown", a.buff_duration)
			Fx.burst(parent, player.center() + Vector3(0, 1.2, 0), Color(0.9, 0.85, 0.4), 2.2, 0.8)
			Game.announce("Crown of the Barrow King! Every spender is a Triad.", Color(0.9, 0.85, 0.4))


func _rot_field(a: AbilityData) -> void:
	var zone := GroundZone.new()
	zone.radius = a.radius
	# Wispmire W4: a Rot Field on peat lingers longer.
	zone.duration = a.buff_duration + BogController.root_bonus(player.get_tree(), cast_point, &"rot_field")
	zone.pulse_seconds = a.tick_seconds
	zone.color = Color(0.35, 0.7, 0.3)
	zone.on_pulse = func(z: GroundZone) -> void:
		for e in enemies_within(z.global_position, z.radius):
			deal_damage(e, a.tick_damage, a.school, a)
			# Combo with Barrow Lantern: an enemy in both gives double Grit.
			gain_grit(kt.rot_field_grit_per_enemy * (2.0 if _in_lantern(e) else 1.0))
	place_zone(zone, a, cast_point)
	for i in range(_rot_fields.size() - 1, -1, -1):
		if not is_instance_valid(_rot_fields[i]) or _rot_fields[i].is_queued_for_deletion():
			_rot_fields.remove_at(i)
	_rot_fields.append(zone)


## Your Rot Field over a point, if any.
func rot_field_at(p: Vector3) -> GroundZone:
	for z in _rot_fields:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.contains(p):
			return z
	return null


## Spends the Slate for any Knight spender (SP7). Returns {"runes", "pattern", "triads"}: `triads`
## lists every Triad bonus to give (one normally, all three for King's verdict).
func spend_slate() -> Dictionary:
	var pat := pattern()
	var most := slate.most_common()
	var runes := slate.spend()
	# Crown of the Barrow King: the spender counts as a full Triad of your most common rune.
	# King's verdict: a Weave during Crown keeps its runes and gets all three Triad bonuses.
	var triads: Array[StringName] = []
	if player.auras.has(&"barrow_crown") and not runes.is_empty():
		if pat == &"weave":
			triads = [&"grave", &"bone", &"blood"]
			Game.log_text("King's verdict!")
		else:
			runes.resize(RuneSlate.SIZE)
			runes.fill(most)
			pat = &"triad"
	if pat == &"triad":
		triads = [runes[0]]
	# Bone Armor: each Bone rune spent adds a stack.
	var bones := runes.count(&"bone")
	if has_passive(&"bone_armor") and bones > 0:
		player.auras.apply(&"bone_armor", lt.bone_armor_seconds, mini(lt.bone_armor_max_stacks, bone_armor_stacks() + bones))
	return {"runes": runes, "pattern": pat, "triads": triads}


func _barrow_verdict(a: AbilityData, target: EnemyBase) -> void:
	var spent := spend_slate()
	var runes: Array[StringName] = spent["runes"]
	var pat: StringName = spent["pattern"]
	var triads: Array[StringName] = spent["triads"]
	var parent := player.get_parent()
	var targets: Array[EnemyBase] = [target]
	if &"grave" in triads:
		targets = enemies_in_cone(kt.triad_grave_range, kt.triad_grave_angle)
		if not (target in targets):
			targets.append(target)
		Fx.cone(parent, player.global_position, player.facing(), kt.triad_grave_angle, kt.triad_grave_range, Fx.GRAVE_COLOR, 0.5)
	Fx.hurl(parent, &"axe", target.global_position + Vector3(0, 5, 0), target.global_position + Vector3(0, 0.6, 0), Fx.GRAVE_COLOR, 0.14, 1.1)
	Fx.ring(parent, target.global_position, Fx.GRAVE_COLOR, 3.0, 0.35)
	Fx.flash(parent, target.center(), Fx.GRAVE_COLOR, 5.0)
	Fx.sound(parent, "axe", target.global_position, -3.0)
	for r in runes:
		match r:
			&"grave":
				for e in targets:
					deal_damage(e, a.damage, a.school, a, "Barrow Verdict")
				# Open the wound: a Grave rune tears Marrow Rend's bleed open, all at once.
				if target.has_dot(&"marrow_rend") and not target.is_dead:
					var rest := target.dot_remaining_damage(&"marrow_rend")
					var rend: AbilityData = target.dots[&"marrow_rend"]["ability"]
					target.remove_dot(&"marrow_rend")
					deal_damage(target, rest, rend.school if rend != null else a.school, rend, "Open the wound")
				Fx.spray(parent, target.center(), Fx.GRAVE_COLOR, 12, 7.0)
			&"bone":
				var shield := player.auras.value(&"bone_shield") if player.auras.has(&"bone_shield") else 0.0
				player.auras.apply(&"bone_shield", kt.bone_absorb_seconds, shield + player.max_health * kt.bone_absorb_fraction)
				Fx.spray(parent, player.center(), Fx.STONE_COLOR, 12, 5.0, true)
			&"blood":
				heal_unit(player, player.max_health * kt.blood_heal_fraction * _blood_multiplier(), true, false)
				Fx.spray(parent, player.center(), Fx.BLOOD_COLOR, 14, 5.0)
	if pat == &"triad":
		Game.log_text("Triad of %s!" % rune_display_name(runes[0]))
	if &"bone" in triads:
		player.auras.apply(&"bone_ward", kt.triad_bone_seconds)
	if &"blood" in triads:
		player.auras.apply(&"blood_mend", kt.triad_blood_seconds, player.max_health * kt.triad_blood_heal_fraction * _blood_multiplier() * (1.0 + mastery_heal_bonus(player)) / kt.triad_blood_seconds)
	if pat == &"weave":
		Game.log_text("Weave: Grit refunded.")
		gain_grit(kt.weave_grit_refund)


## Pull trash to you; bosses are too heavy, so you leap to them instead.
func _barrow_chains(_a: AbilityData, target: EnemyBase, leap: bool = false) -> void:
	var parent := player.get_parent()
	Fx.streak(parent, player.center(), target.center(), Color(0.6, 0.6, 0.55), 0.08, 0.5)
	var to := target.global_position - player.global_position
	to.y = 0.0
	if to.length() < 3.0:
		return
	if target.is_boss or leap:
		# The player is pulled at 14 m/s (Player._physics_process).
		player.pull_toward(target.global_position - to.normalized() * (target.body_radius + 1.5), to.length() / 14.0 + 0.1)
	else:
		target.pull_toward(player.global_position + to.normalized() * 1.8, kt.chains_pull_seconds)
		if target.has_method(&"engage"):
			target.call(&"engage")


## Grave Javelin: a spear at the first enemy where you face.
func _grave_javelin(a: AbilityData) -> void:
	var hit := player.targeting.first_on_line(a.max_range, JAVELIN_WIDTH, false, true) as EnemyBase
	var end := hit.center() if hit != null else player.hand_position() + player.facing() * a.max_range
	Fx.streak(player.get_parent(), player.hand_position(), end, Fx.GRAVE_COLOR, 0.08, 0.4)
	if hit == null:
		return
	deal_damage(hit, a.damage, a.school, a)
	_javelin_marks[hit.get_instance_id()] = now()
	if hit.has_method(&"engage"):
		hit.call(&"engage")


## Barrow Lantern: drains enemies near it and heals you for what it takes.
func _barrow_lantern(a: AbilityData) -> void:
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = a.tick_seconds
	zone.color = Color(0.6, 0.9, 0.5)
	zone.has_stone = false
	zone.on_pulse = func(z: GroundZone) -> void:
		for e in enemies_within(z.global_position, z.radius):
			var hit := deal_damage(e, a.tick_damage, a.school, a, "Barrow Lantern")
			if hit != null:
				heal_unit(player, hit.amount, false, false)
	place_zone(zone, a, cast_point)
	var flame := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.35
	sphere.height = 0.7
	flame.mesh = sphere
	flame.position.y = 1.4
	flame.material_override = Greybox.material(Color(0.6, 1.0, 0.5), 3.0)
	zone.add_child(flame)
	_lanterns.append(zone)


func _in_lantern(e: EnemyBase) -> bool:
	for z in _lanterns:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.contains(e.global_position):
			return true
	return false


# ---------------------------------------------------------------- more abilities (BT10)

## Wight's Grasp: root enemies near you, Grit for each; Grave pit carves a free Grave rune.
func _wights_grasp(a: AbilityData) -> void:
	Fx.disc(player.get_parent(), player.global_position, a.radius, Color(0.5, 0.75, 0.55), 0.6)
	var rooted := 0
	var pit := false
	for e in enemies_within(player.global_position, a.radius):
		if e.is_boss:
			continue
		e.auras.apply(&"rooted", a.buff_duration)
		if e.has_method(&"engage"):
			e.call(&"engage")
		rooted += 1
		if rot_field_at(e.global_position) != null:
			pit = true
	gain_grit(lt.grasp_grit_per_enemy * rooted)
	if pit:
		slate.carve(&"grave")
		Game.log_text("Grave pit: a free Grave vow.")


## Grave Bargain: pay health for Grit. Blood price: the payment counts for Death's Toll.
func _grave_bargain() -> void:
	var paid := player.health * lt.bargain_health_fraction
	player.health = maxf(1.0, player.health - paid)
	_damage_log.append([now(), paid])
	gain_grit(lt.bargain_grit)
	Fx.floating_text(player.get_parent(), player.center() + Vector3(0, 1.4, 0), "-%d" % int(paid), Fx.BLOOD_COLOR)
	Fx.burst(player.get_parent(), player.center(), Fx.BLOOD_COLOR, 1.0, 0.4)


## Raise Thrall: a temporary tank bot (data/party/barrow_thrall.tres) that taunts adds off you.
func _raise_thrall() -> void:
	if thrall != null and is_instance_valid(thrall):
		thrall.queue_free()
	var d := load(lt.thrall_data_path) as PartyBotData
	if d == null:
		return
	thrall = PartyBot.from_data(d)
	player.get_parent().add_child(thrall)
	thrall.global_position = player.global_position + player.facing() * 2.0
	Fx.burst(player.get_parent(), thrall.global_position + Vector3(0, 0.5, 0), Fx.GRAVE_COLOR, 1.6, 0.6)
	var bot := thrall
	get_tree().create_timer(lt.thrall_seconds).timeout.connect(func() -> void:
		if is_instance_valid(bot):
			bot.queue_free())
	bot.died_bot.connect(func(b: PartyBot) -> void:
		if is_instance_valid(b):
			b.queue_free())


# ---------------------------------------------------------------- spenders (specs/spenders/spec.md)

func _heal_share(share: float) -> void:
	heal_unit(player, player.max_health * share * _blood_multiplier(), true, false)


## Grave Volley (SP20): the Slate thrown from range, so the Knight can hold what it can't reach.
func _grave_volley(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	var spent := spend_slate()
	var runes: Array[StringName] = spent["runes"]
	var triads: Array[StringName] = spent["triads"]
	var group := enemies_within(target.global_position, a.radius)
	for i in runes.size():
		var r := runes[i]
		var from := player.center() + Vector3(0, 1.6, 0) + player.global_basis.x * (i - (runes.size() - 1) * 0.5)
		Fx.hurl(parent, &"spear", from, target.center(), RUNE_COLORS.get(r, a.color), 0.18 + i * 0.05)
		Fx.spray(parent, target.center(), RUNE_COLORS.get(r, a.color), 12, 6.0)
		match r:
			&"grave":
				for e: EnemyBase in (group if &"grave" in triads else [target]):
					if e.is_dead:
						continue
					if e != target:
						Fx.hurl(parent, &"spear", e.global_position + Vector3(0, 9, 0), e.global_position, Fx.GRAVE_COLOR, 0.2 + i * 0.06)
					deal_damage(e, a.damage, a.school, a)
			&"bone":
				if not target.is_dead:
					deal_damage(target, sp.volley_light_damage, &"physical", a)
			&"blood":
				if not target.is_dead:
					deal_damage(target, sp.volley_light_damage, a.school, a)
				_heal_share(sp.volley_heal_per_blood)
	var bones := runes.count(&"bone")
	if bones > 0 and not target.is_dead:
		target.auras.apply(&"slowed", sp.volley_slow_seconds, sp.volley_slow_per_bone * bones)
	if &"grave" in triads:
		Fx.ring(parent, target.global_position, Fx.GRAVE_COLOR, a.radius, 0.5)
	Fx.sound(parent, "bones" if bones > 0 else "axe", target.global_position, -4.0)
	if &"bone" in triads and not target.is_boss and not target.is_dead:
		Fx.spikes(parent, target.global_position, Color(0.93, 0.9, 0.78), 1.4, 9, 1.6, 1.4)
		target.auras.apply(&"rooted", sp.pinned_seconds)
	if &"blood" in triads:
		Game.log_text("Red Tether!")
		for e in group:
			if e.is_boss or e.is_dead:
				continue
			Fx.lightning(parent, player.center(), e.center(), Fx.BLOOD_COLOR, 0.08)
			Fx.streak(parent, player.center(), e.center(), Fx.BLOOD_COLOR, 0.09, 0.8)
			var to := e.global_position - player.global_position
			to.y = 0.0
			e.pull_toward(player.global_position + to.normalized() * 2.0, maxf(sp.red_tether_seconds, to.length() / 8.0))
	if spent["pattern"] == &"weave":
		Game.log_text("Challenge!")
		for e in group:
			if e.is_dead:
				continue
			e.auras.apply(&"taunted", kt.taunt_seconds)
			e.taunt_by(player, kt.taunt_seconds)
			Fx.floating_text(parent, e.center() + Vector3(0, 1.4, 0), "Taunted", Fx.GRAVE_COLOR)
	for e in group:
		if not e.is_dead and (e == target or not triads.is_empty() or spent["pattern"] == &"weave") and e.has_method(&"engage"):
			e.call(&"engage")


## Bonewhirl (SP21): the Slate spins around you while you keep fighting.
func _bonewhirl(a: AbilityData) -> void:
	var spent := spend_slate()
	var runes: Array[StringName] = spent["runes"]
	var triads: Array[StringName] = spent["triads"]
	var graves := runes.count(&"grave")
	var bloods := runes.count(&"blood")
	var radius_m := sp.wide_swing_radius if &"grave" in triads else a.radius
	var weave: bool = spent["pattern"] == &"weave"
	var pulse := func(z: GroundZone) -> void:
		var hit := enemies_within(z.global_position, z.radius)
		Fx.ring(player.get_parent(), z.global_position, a.color, z.radius, 0.35)
		Fx.sound(player.get_parent(), "bones", z.global_position, -3.0)
		for e in hit:
			Fx.spray(player.get_parent(), e.center(), Fx.GRAVE_COLOR if graves > 0 else Fx.BLOOD_COLOR, 8, 5.0)
			if graves > 0:
				deal_damage(e, a.tick_damage * graves, a.school, a)
			if &"blood" in triads:
				weaken(e, sp.blood_mist_weaken, sp.blood_mist_seconds)
		if bloods > 0 and not hit.is_empty():
			_heal_share(sp.whirl_heal_per_blood * bloods * mini(hit.size(), sp.whirl_heal_max_enemies))
		if weave:
			gain_grit(sp.battle_rhythm_grit)
	var zone := start_follow_zone(a, player, radius_m, a.buff_duration, pulse, &"whirl")
	zone.runes = runes
	if &"bone" in triads:
		zone.ended.connect(func(z: GroundZone) -> void:
			Game.log_text("Shrapnel!")
			Fx.ring(player.get_parent(), player.global_position, Fx.STONE_COLOR, z.radius, 0.4)
			Fx.spray(player.get_parent(), player.center(), Color(0.93, 0.9, 0.78), 40, 12.0, true)
			Fx.sound(player.get_parent(), "boulder", player.global_position)
			for e in enemies_within(z.global_position, z.radius):
				deal_damage(e, sp.shrapnel_damage, a.school, a, "Shrapnel"))


## Headsman's Due (SP22): a finisher. All of it is stronger on a target that is nearly dead.
func _headsmans_due(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	var spent := spend_slate()
	var runes: Array[StringName] = spent["runes"]
	var triads: Array[StringName] = spent["triads"]
	var power := 1.0
	if target.health < target.max_health * sp.headsman_threshold:
		power += sp.headsman_bonus
	var executing := power > 1.0
	var tint: Color = Fx.BLOOD_COLOR if executing else Fx.GRAVE_COLOR
	Fx.hurl(parent, &"axe", target.global_position + Vector3(0, 6.5, 0), target.global_position + Vector3(0, 0.6, 0), tint, 0.16, 1.7 if executing else 1.2)
	Fx.ring(parent, target.global_position, tint, 4.5 if executing else 3.0, 0.4)
	Fx.spray(parent, target.center(), tint, 34 if executing else 20, 9.0)
	Fx.flash(parent, target.center(), tint, 7.0 if executing else 4.0)
	Fx.sound(parent, "axe", target.global_position)
	# Dread Sentence and Broken Guard come first, so the chops that follow benefit from the mark.
	if &"bone" in triads:
		target.auras.apply(&"grave_mark", sp.broken_guard_seconds)
	if spent["pattern"] == &"weave":
		interrupt_target(target)
		gain_grit(sp.dread_sentence_grit)
	for r in runes:
		if r == &"grave" and not target.is_dead:
			deal_damage(target, a.damage * power, a.school, a)
	if runes.count(&"bone") > 0:
		weaken(target, sp.weakened_per_rune * power * runes.count(&"bone"), sp.weakened_seconds)
	if runes.count(&"blood") > 0:
		_heal_share(sp.headsman_heal_per_blood * power * runes.count(&"blood"))
	if &"blood" in triads:
		_heal_share(sp.last_breath_heal * power)
	if &"grave" in triads:
		if target.is_dead:
			_clean_cut(target)
		elif Net.is_client():
			# The host decides when enemies die, so a friend hears about the kill a moment later.
			target.died.connect(_clean_cut, CONNECT_ONE_SHOT)
			get_tree().create_timer(sp.clean_cut_window).timeout.connect(func() -> void:
				if is_instance_valid(target) and target.died.is_connected(_clean_cut):
					target.died.disconnect(_clean_cut))


func _clean_cut(_killed: EnemyBase) -> void:
	Game.log_text("Clean Cut: the grave gives back.")
	for i in sp.clean_cut_runes:
		slate.carve(&"grave")

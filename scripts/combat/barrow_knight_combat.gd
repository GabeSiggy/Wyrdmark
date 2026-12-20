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

var kt: BarrowKnightTuning
var grit: float = 0.0
## Recent damage taken: [time, amount] pairs, for Death's Toll.
var _damage_log: Array = []
var _shade: bool = false
var meter_grit_gained: float = 0.0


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
	return kt.max_grit


func resource_name() -> String:
	return "Grit"


func resource_color() -> Color:
	return Color(0.75, 0.2, 0.2)


func _set_resource(v: float) -> void:
	grit = clampf(v, 0.0, kt.max_grit)


func gain_grit(amount: float) -> void:
	var before := grit
	_set_resource(grit + amount)
	meter_grit_gained += grit - before


func extra_resource_text() -> String:
	var left := cooldowns.remaining(&"unquiet_rest")
	if _shade:
		return "SHADE: heal above %d%% or die!" % int(kt.unquiet_rest_survive_fraction * 100)
	return "Unquiet Rest: " + ("ready" if left <= 0.0 else "%d:%02d" % [int(left) / 60, int(left) % 60])


## Spec C6: 1 Grit per 1% of max health lost. Also remembers the hit for Death's Toll.
func on_damage_taken(amount: float) -> void:
	gain_grit(amount / player.max_health * 100.0 * kt.grit_per_percent_lost)
	_damage_log.append([now(), amount])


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
		grit = maxf(0.0, grit - kt.grit_decay_per_second * delta)
	# Triad of Blood: heal over time.
	if player.auras.has(&"blood_mend") and not player.is_dead:
		player.receive_heal(player.auras.value(&"blood_mend") * delta, false)
	# Unquiet Rest ends: back above 30% or die.
	if _shade and not player.auras.has(&"unquiet_rest"):
		_shade = false
		if player.health < player.max_health * kt.unquiet_rest_survive_fraction:
			player.die("Unquiet Rest")
		else:
			Game.announce("You claw your way back from the barrow!", Fx.GRAVE_COLOR)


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
	return kt.lone_path_damage_bonus[clampi(Game.party_size, 1, 3) - 1]


func lone_path_damage_reduction() -> float:
	return kt.lone_path_damage_reduction[clampi(Game.party_size, 1, 3) - 1]


func max_health_multiplier() -> float:
	return kt.max_health_multiplier


func damage_taken_multiplier() -> float:
	var m := 1.0
	if player.auras.has(&"bone_wall"):
		m *= 1.0 - ability(&"bone_wall").damage_reduction
	if player.auras.has(&"bone_ward"):
		m *= 1.0 - kt.triad_bone_damage_reduction
	return m


func healing_taken_multiplier() -> float:
	return kt.unquiet_rest_healing_multiplier if _shade else 1.0


## Unquiet Rest: when killed, become a shade for 6s instead. While a shade you can't die.
func prevent_death() -> bool:
	if _shade:
		return true
	if cooldowns.remaining(&"unquiet_rest") > 0.0:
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


func pattern_hint() -> String:
	match pattern():
		&"triad":
			match slate.runes[0]:
				&"grave":
					return "Triad of Grave: Verdict hits all in front"
				&"bone":
					return "Triad of Bone: +20% damage reduction"
				&"blood":
					return "Triad of Blood: extra heal over time"
		&"weave":
			return "Weave: refunds %d Grit" % int(kt.weave_grit_refund)
	return "Rune Slate" if slate.is_empty() else ""


func meter_lines() -> Array[String]:
	return ["Healing: %d   HPS: %d" % [int(meter_heal_total), int(meter_hps())],
		"Grit gained: %d" % int(meter_grit_gained)]


func _on_meter_reset() -> void:
	meter_grit_gained = 0.0


func help_text() -> String:
	return """1 Barrow Cleave (3 in front, +10 Grit, Grave)
2 Marrow Rend (bleed, Bone)
3 Leeching Strike (heals you, Blood)
4 Rot Field (cursed ground at the reticle)
5 Barrow Verdict (spends the Slate)
6 Death's Toll (40 Grit: heal from damage taken)
R Hollow Bash (interrupt)  Shift Barrow Chains
T Grave Call (taunt)   F Bone Wall
Passive: Unquiet Rest cheats death (3 min)
Getting hit builds Grit.

Slate (Verdict): Grave = big hit, Bone = shield,
Blood = heal. 3 Grave hits all in front,
3 Bone = less damage, 3 Blood = more healing,
one of each refunds Grit"""


func slot_highlighted(a: AbilityData) -> bool:
	return a.id == &"bone_wall" and player.auras.has(&"bone_wall")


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
			Fx.burst(parent, target.center(), Fx.BLOOD_COLOR, 0.8)
		&"leeching_strike":
			var hit := deal_damage(target, a.damage, a.school, a)
			Fx.streak(parent, target.center(), player.center(), Fx.BLOOD_COLOR, 0.1, 0.35)
			if hit != null:
				heal_unit(player, hit.amount * kt.leech_fraction, true, false)
		&"rot_field":
			_rot_field(a)
		&"barrow_verdict":
			_barrow_verdict(a, target)
		&"deaths_toll":
			var amount := maxf(damage_taken_recently() * kt.deaths_toll_fraction, player.max_health * kt.deaths_toll_min_fraction)
			heal_unit(player, amount, true, false)
			Fx.burst(parent, player.center(), Fx.BLOOD_COLOR, 1.6, 0.5)
		&"hollow_bash":
			deal_damage(target, a.damage, a.school, a)
			if not target.interrupt() and target.is_casting():
				error.emit("That cast can't be interrupted")
			Fx.burst(parent, target.center(), Fx.STONE_COLOR, 0.8)
		&"barrow_chains":
			_barrow_chains(a, target)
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


func _rot_field(a: AbilityData) -> void:
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = a.tick_seconds
	zone.color = Color(0.35, 0.7, 0.3)
	zone.on_pulse = func(z: GroundZone) -> void:
		for e in enemies_within(z.global_position, z.radius):
			deal_damage(e, a.tick_damage, a.school, a)
			gain_grit(kt.rot_field_grit_per_enemy)
	player.get_parent().add_child(zone)
	zone.global_position = cast_point


func _barrow_verdict(a: AbilityData, target: EnemyBase) -> void:
	var pat := pattern()
	var runes := slate.spend()
	var parent := player.get_parent()
	var targets: Array[EnemyBase] = [target]
	if pat == &"triad" and runes[0] == &"grave":
		targets = enemies_in_cone(kt.triad_grave_range, kt.triad_grave_angle)
		if not (target in targets):
			targets.append(target)
		Fx.cone(parent, player.global_position, player.facing(), kt.triad_grave_angle, kt.triad_grave_range, Fx.GRAVE_COLOR, 0.5)
	for r in runes:
		match r:
			&"grave":
				for e in targets:
					deal_damage(e, a.damage, a.school, a, "Barrow Verdict")
				Fx.burst(parent, target.center(), Fx.GRAVE_COLOR, 1.2)
			&"bone":
				var shield := player.auras.value(&"bone_shield") if player.auras.has(&"bone_shield") else 0.0
				player.auras.apply(&"bone_shield", kt.bone_absorb_seconds, shield + player.max_health * kt.bone_absorb_fraction)
				Fx.burst(parent, player.center(), Fx.STONE_COLOR, 1.0)
			&"blood":
				heal_unit(player, player.max_health * kt.blood_heal_fraction, true, false)
				Fx.burst(parent, player.center(), Fx.BLOOD_COLOR, 1.0)
	match pat:
		&"triad":
			Game.log_text("Triad of %s!" % rune_display_name(runes[0]))
			if runes[0] == &"bone":
				player.auras.apply(&"bone_ward", kt.triad_bone_seconds)
			elif runes[0] == &"blood":
				player.auras.apply(&"blood_mend", kt.triad_blood_seconds, player.max_health * kt.triad_blood_heal_fraction / kt.triad_blood_seconds)
		&"weave":
			Game.log_text("Weave: Grit refunded.")
			gain_grit(kt.weave_grit_refund)


## Pull trash to you; bosses are too heavy, so you leap to them instead.
func _barrow_chains(_a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	Fx.streak(parent, player.center(), target.center(), Color(0.6, 0.6, 0.55), 0.08, 0.5)
	var to := target.global_position - player.global_position
	to.y = 0.0
	if to.length() < 3.0:
		return
	if target.is_boss:
		# The player is pulled at 14 m/s (Player._physics_process).
		player.pull_toward(target.global_position - to.normalized() * (target.body_radius + 1.5), to.length() / 14.0 + 0.1)
	else:
		target.pull_toward(player.global_position + to.normalized() * 1.8, kt.chains_pull_seconds)
		if target.has_method(&"engage"):
			target.call(&"engage")

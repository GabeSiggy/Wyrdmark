class_name StormcallerCombat
extends ClassCombat
## The Stormcaller's kit: mana, Soaked, lightning arcs and the Tide/Spark Slate.
## Shared rules (GCD, casting, queue, Slate, meter) live in ClassCombat.
## Numbers come from res://data/abilities/stormcaller/*.tres and res://data/tuning/combat_tuning.tres.

signal slam_landed

const StormGear := preload("res://scripts/combat/storm_gear.gd")
var kit: StormGear
var trial_spark: Array = []
var mana: float = 200.0
var meter_chain_hits: int = 0
var meter_best_chain: int = 0
## Static passive: arcs build it; at full, the next Lightning Bolt is instant and Overloads.
var static_stacks: int = 0
## Downpour circles standing now (combos read them).
var downpours: Array[GroundZone] = []
## Electrified Water puddles standing now (Grounded combo reads them).
var puddles: Array[ElectrifiedPuddle] = []
## The last Riptide trail, for Live wire: start, end and when it was made.
var riptide_trail: Dictionary = {}
## Eye of the storm: set while an Overloaded Bolt under Maelstrom resolves; every chain hits twice.
var _eye_of_storm: bool = false


func _init() -> void:
	class_id = &"stormcaller"


func enable_street_trial(profile: Resource) -> void:
	# Keep edits local to this player, including the text seen on the bar.
	trial_spark = profile.get_meta("spark_damage")
	tuning = tuning.duplicate()
	tuning.base_gcd = profile.get_meta("global_seconds")
	lt = lt.duplicate()
	lt.static_max_stacks = profile.get_meta("static_limit")
	lt.gale_runner_cast_multiplier = 1.0
	for key in ["lightning_bolt", "static", "drench", "gale_runner"]:
		pool[key] = pool[key].duplicate()
	pool["lightning_bolt"].cast_time = profile.get_meta("bolt_seconds")
	pool["lightning_bolt"].tooltip = "Cast in %.2fs. Arcs to nearby Soaked foes in combat. Swears Spark." % pool["lightning_bolt"].cast_time
	pool["static"].tooltip = "Arcs and third Spark hits build Static. At %d your next Bolt is instant and strikes twice." % lt.static_max_stacks
	pool["drench"].tooltip = "Soak the target and nearby fighting enemies in sight. Grants Tide and mana."
	pool["gale_runner"].tooltip = "Cast Lightning Bolt at full speed while moving."
	apply_loadout(loadout)


func _spread_water(primary: EnemyBase) -> void:
	for foe in player.targeting.alive_enemies():
		if foe == primary or not foe.can_take_arcs() or primary.global_position.distance_to(foe.global_position) > tuning.chain_radius:
			continue
		if not primary.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(primary.center(), foe.center(), EnemyBase.LAYER_WORLD)).is_empty():
			continue
		foe.apply_soaked(tuning.soaked_duration)
		impact(foe.center(), Fx.WATER_COLOR, 0.7)


func finish_spark(foe: EnemyBase) -> void:
	if kit != null:
		kit.finish(player, foe)
	if has_passive(&"static"):
		static_stacks = mini(lt.static_max_stacks, static_stacks + 1 + _extra_static())
	if not foe.is_dead:
		foe.apply_soaked(tuning.soaked_duration)
		impact(foe.center(), Fx.WATER_COLOR, 0.7)


func enable_gear_trial() -> void:
	if kit != null or trial_spark.is_empty() or not SaveFile.is_test_run() or Net.is_online() or Game.group_size() != 1:
		return
	kit = StormGear.new()
	kit.stock()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--equip="):
			var slot := kit._index("Weapon", arg.trim_prefix("--equip="))
			if slot >= 0:
				Game.equipment.equip_from_bag(Game.bag, slot)
	Game.gear_changed.connect(_refresh_kit)
	Game.gear_changed.emit()


func _refresh_kit() -> void:
	var old := kit.weapon_id
	kit.refresh(player)
	if old != kit.weapon_id:
		static_stacks = 0
	trial_spark = kit.weapon.get("spark", preload("res://data/tuning/street_tempo.tres").get_meta("spark_damage"))


func cooldown_for(a: AbilityData) -> float:
	return a.cooldown * (1.0 - kit.recovery) if kit != null else a.cooldown


func _class_ready() -> void:
	mana = tuning.max_mana


func _class_process(delta: float) -> void:
	mana = minf(tuning.max_mana, mana + tuning.mana_regen_per_second * player.party_buff("mana_regen") * delta)
	# Gale Runner: a Lightning Bolt cast on the move takes longer.
	if casting != null and casting.id == &"lightning_bolt" and player.is_moving and has_passive(&"gale_runner"):
		cast_remaining += delta * (1.0 - 1.0 / lt.gale_runner_cast_multiplier)
	# Rain Ward heals 1% max health per second while standing still.
	if player.auras.has(&"rain_ward") and not player.is_moving and not player.is_dead:
		player.receive_heal(player.max_health * 0.01 * delta * (1.0 + lone_path_heal_bonus()), false)


func resource_value() -> float:
	return mana


func resource_max() -> float:
	return tuning.max_mana


func resource_name() -> String:
	return "mana"


func _set_resource(v: float) -> void:
	mana = v


func _extra_static() -> int:
	return int(kit.weapon.get("extra_static", 0)) if kit != null else 0


func static_full() -> bool:
	return has_passive(&"static") and static_stacks >= lt.static_max_stacks


## How close an Overload is, 0 to 1. The model shows it (models spec V32).
func charge() -> float:
	return float(static_stacks) / lt.static_max_stacks if has_passive(&"static") else 0.0


func cast_time_for(a: AbilityData) -> float:
	if a.id == &"lightning_bolt" and (static_full() or (kit and kit.style.ready(kit, "wand"))):
		return 0.0
	return a.cast_time


func castable_while_moving(a: AbilityData) -> bool:
	if a.id == &"lightning_bolt" and has_passive(&"gale_runner"):
		return true
	# Thunderbird Form: every spell can be cast on the move.
	if player.auras.has(&"thunderbird_form"):
		return true
	return a.castable_while_moving


func extra_resource_text() -> String:
	if not has_passive(&"static"):
		return ""
	return "Static %d/%d%s" % [static_stacks, lt.static_max_stacks, "  OVERLOAD ready" if static_full() else ""]


func _on_loadout_applied() -> void:
	if not has_passive(&"static"):
		static_stacks = 0


func has_maelstrom() -> bool:
	return player.auras.has(&"maelstrom")


func slot_highlighted(a: AbilityData) -> bool:
	if kit and ((a.id == &"lightning_bolt" and kit.style.ready(kit, "wand")) or (a.id == &"static_arc" and kit.style.ready(kit, "blades"))):
		return true
	return (a.id == &"maelstrom" and has_maelstrom()) or (a.id == &"lightning_bolt" and static_full()) \
		or (a.id == &"thunderbird_form" and player.auras.has(&"thunderbird_form"))


## What the spenders cover depends on the vows on the Slate, so the mark never promises more (CL2).
func zone_of(a: AbilityData) -> AbilityZone:
	var on_target := AbilityZone.Anchor.TARGET
	match a.id:
		&"hammerfall":
			return AbilityZone.circle(a.radius, on_target) if RuneSlate.is_triad_of(slate.runes, &"spark") else null
		&"hanging_storm":
			return AbilityZone.circle(a.radius, on_target) if RuneSlate.is_triad_of(slate.runes, &"tide") else null
		&"call_the_thunderhead":
			if RuneSlate.is_triad_of(slate.runes, &"spark"):
				return AbilityZone.circle(tuning.thunderstorm_radius, on_target)
			if RuneSlate.is_triad_of(slate.runes, &"tide"):
				return AbilityZone.circle(tuning.whirlpool_radius, on_target)
			return AbilityZone.circle(tuning.tide_spread_radius, on_target) if slate.runes.has(&"tide") else null
	return super(a)


func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	# A miss would waste the whole Slate, so the spear waits for something to hit (SP5).
	if a.id == &"skyspear" and enemies_on_line(player.global_position, player.facing(), a.max_range, a.radius).is_empty():
		return "Nothing on the line"
	return ""


## High Tide: a mantle of three Tides can't be knocked back.
func ignores_knockback() -> bool:
	var mantle := follow_zone(&"storm_mantle")
	return mantle != null and RuneSlate.is_triad_of(mantle.runes, &"tide")


## Waterspout: lightning on a lifted enemy always crits.
func _forces_crit(target: EnemyBase, school: StringName) -> bool:
	return school == &"lightning" and target.auras.has(&"lifted")


## The Downpour circle standing over a point, if any (Storm cell, Riptide reset).
func downpour_at(p: Vector3) -> GroundZone:
	for z in downpours:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.contains(p):
			return z
	return null


## The Electrified Water puddle an enemy stands in, if any (Grounded).
func puddle_under(e: EnemyBase) -> ElectrifiedPuddle:
	for pd in puddles:
		if is_instance_valid(pd) and not pd.is_queued_for_deletion() and pd.contains(e.global_position):
			return pd
	return null


func reset_for_respawn() -> void:
	super.reset_for_respawn()
	mana = tuning.max_mana


func rest_tick(delta: float) -> void:
	mana = minf(tuning.max_mana, mana + tuning.max_mana * tuning.rest_mana_per_second * delta)


func resource_rested() -> bool:
	return mana >= tuning.max_mana


func lone_path_damage_reduction() -> float:
	return Party.by_size(tuning.lone_path_damage_reduction, Game.party_size)


func lone_path_heal_bonus() -> float:
	return Party.by_size(tuning.lone_path_heal_bonus, Game.party_size)


func damage_taken_multiplier() -> float:
	var m := 1.0 - 0.3 if player.auras.has(&"rain_ward") else 1.0
	if skin_active():
		m *= 1.0 - lt.skin_damage_reduction
	if kit != null:
		m *= 1.0 - kit.guard
	return m


## Stormcharged Skin: on and within reach of your target.
func skin_active() -> bool:
	if not has_passive(&"stormcharged_skin"):
		return false
	var t := player.targeting.resolve_enemy()
	return t != null and is_instance_valid(t) and not t.is_dead and player.global_position.distance_to(t.global_position) <= lt.skin_range + t.body_radius


func _is_water_builder(a: AbilityData) -> bool:
	return a.carves_rune == &"tide" and a.school == &"water"


func resource_cost_of(a: AbilityData) -> float:
	if kit and kit.style.ready(kit, "wand") and a.id == &"lightning_bolt":
		return 0.0
	if has_passive(&"tidecaller") and _is_water_builder(a):
		return 0.0
	if (a.id == &"thunder_fist" or a.id == &"static_arc") and skin_active():
		return a.resource_cost * (1.0 - lt.skin_mana_discount)
	return a.resource_cost


func resource_gain_of(a: AbilityData) -> float:
	if has_passive(&"tidecaller") and _is_water_builder(a):
		return a.resource_gain * lt.tidecaller_gain_multiplier
	return a.resource_gain


## Stormborn: lightning crits shorten your Ultimate's cooldown.
func _on_dealt_damage(hit: HitInfo, _target: EnemyBase) -> void:
	if hit.is_crit and hit.school == &"lightning" and has_passive(&"stormborn"):
		var ult := slot_of_kind(&"ultimate")
		if ult >= 0:
			cooldowns.reduce(abilities[ult].id, lt.stormborn_seconds)


func _class_damage_multiplier(target: EnemyBase, school: StringName) -> float:
	if school == &"lightning" and target.is_soaked():
		return 1.0 + tuning.soaked_lightning_bonus + player.gear.mastery()
	return 1.0


func _on_meter_reset() -> void:
	meter_chain_hits = 0
	meter_best_chain = 0


func rune_letter(r: StringName) -> String:
	return "S" if r == &"spark" else "T"


func rune_color(r: StringName) -> Color:
	return Color(0.85, 0.75, 0.2, 0.95) if r == &"spark" else Color(0.2, 0.45, 0.9, 0.95)


func meter_lines() -> Array[String]:
	var lines: Array[String] = ["Chain jumps: %d   Longest chain: %d" % [meter_chain_hits, meter_best_chain]]
	if kit != null:
		lines.append(kit.status())
		lines.append("Guard %.1f%%   Cooldowns -%.1f%%" % [kit.guard * 100, kit.recovery * 100])
		if kit.active_mark():
			lines.append("Ash mark • %s  %.1fs" % [kit.marked.display_name, kit.expires - Game.time])
	return lines


func help_notes() -> String:
	return """Drench Soaks enemies
Lightning arcs to Soaked enemies near your target"""


func _eye_cast() -> bool:
	return player.first_person and player.eye_weapon!=null and player.eye_weapon.visible and player.eye_weapon.storm!=null


func _cast_ray(at: Vector3, tint: Color, width: float) -> void:
	# Keep the full-size hand socket effect for world cameras and peers.
	if _eye_cast():
		Net.mirror_fx(&"lightning",[player.hand_position(),at,tint,width])
		player.eye_weapon.arcs.link_palm(at,tint)
	else:
		Fx.lightning(player.get_parent(),player.hand_position(),at,tint,width)


func _self_burst(at: Vector3, tint: Color, size: float, seconds: float) -> void:
	# The local palm already signals this buff. Avoid expanding through the lens.
	if _eye_cast():
		Net.mirror_fx(&"burst",[at,tint,size,seconds])
	else:
		Fx.burst(player.get_parent(),at,tint,size,seconds)


func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	match a.id:
		&"drench":
			if kit != null and kit.weapon_id == "autumn":
				cooldowns.reduce(&"tidal_surge", kit.weapon.refund)
			_hit(target, a.damage, &"water", a)
			target.apply_soaked(tuning.soaked_duration)
			if not trial_spark.is_empty():
				_spread_water(target)
			_cast_ray(target.center(),Fx.WATER_COLOR,0.15)
			impact(target.center(), Fx.WATER_COLOR, 1.2)
		&"lightning_bolt":
			var hits := 1
			if static_full():
				static_stacks = 0
				hits = lt.overload_hits
				impact(target.center(), Fx.LIGHTNING_COLOR, 1.8)
				Game.log_text("Overload!")
				# Eye of the storm: under Maelstrom an Overloaded Bolt makes every chain hit twice.
				if has_maelstrom():
					_eye_of_storm = true
					Game.log_text("Eye of the storm!")
			if kit and kit.style.ready(kit, "wand"):
				kit.style.charges = 0
				hits += 1
				Game.log_text("Codex echo")
			var pd := puddle_under(target)
			for i in hits:
				if not target.is_dead:
					lightning_hit(target, a.damage, a.chain_targets, a, player.hand_position(), "Overloaded Bolt" if hits > 1 else "")
			_eye_of_storm = false
			if pd != null:
				_grounded(a, target, pd)
		&"static_arc":
			var arc_damage := a.damage
			if kit and kit.style.ready(kit, "blades"):
				kit.style.charges = 0
				arc_damage *= kit.weapon.arc
				Game.log_text("Forked Skies discharge")
			lightning_hit(target, arc_damage, a.chain_targets, a, player.hand_position())
			_live_wire(target)
		&"ball_lightning":
			_ball_lightning(a, target)
		&"brine_lance":
			_brine_lance(a, target)
		&"undertow":
			_undertow(a, target)
		&"waterspout":
			_waterspout(a, target)
		&"fog_bank":
			player.auras.apply(&"fog_bank", a.buff_duration, lt.fog_bank_speed)
			_self_burst(player.center(),Color(0.8,0.85,0.9),3.0,1.0)
			Game.log_text("Fog Bank: enemies lose track of you.")
		&"thunderbird_form":
			player.auras.apply(&"thunderbird_form", a.buff_duration)
			_self_burst(player.center()+Vector3(0,1.5,0),Fx.LIGHTNING_COLOR,3.5,0.7)
			Game.announce("Thunderbird Form! Cast on the move; lightning swears free Sparks.", Fx.LIGHTNING_COLOR)
		&"downpour":
			_downpour(a)
		&"thunder_fist":
			impact(target.center(), Fx.LIGHTNING_COLOR, 0.8, 0.25)
			lightning_hit(target, a.damage, a.chain_targets, a, player.hand_position())
		&"breaker":
			_breaker(a)
		&"squall_step":
			_squall_step(a, target)
		&"tidal_surge":
			_tidal_surge(a)
		&"call_the_thunderhead":
			_call_the_thunderhead(a, target)
		&"hammerfall":
			_hammerfall(a, target)
		&"skyspear":
			_skyspear(a)
		&"storm_mantle":
			_storm_mantle(a)
		&"hanging_storm":
			_hanging_storm(a, target)
		&"maelstrom":
			player.auras.apply(&"maelstrom", a.buff_duration)
			_self_burst(player.center(),Fx.LIGHTNING_COLOR,3.0,0.6)
			Game.announce("Maelstrom! Lightning arcs to every Soaked enemy next to your target.", Fx.LIGHTNING_COLOR)
		&"thunderclap":
			_hit(target, a.damage, &"lightning", a)
			_cast_ray(target.center(),Fx.LIGHTNING_COLOR,0.09)
			if not interrupt_target(target) and target.is_casting():
				error.emit("That cast can't be interrupted")
			if not target.is_boss:
				target.knockback(player.global_position, 6.0)
		&"riptide":
			_riptide(a)
		&"tide_barrier":
			var shield := player.max_health * a.absorb_fraction * (1.0 + player.lone_path_heal_bonus())
			player.auras.apply(&"tide_barrier", a.buff_duration, shield)
			_self_burst(player.center(),Fx.WATER_COLOR,1.4,0.5)
		&"rain_ward":
			player.auras.apply(&"rain_ward", a.buff_duration)
			_self_burst(player.center()+Vector3(0,2,0),Fx.WATER_COLOR,2.0,0.8)
	# Thunderbird Form: each lightning ability also carves a free Spark.
	if a.school == &"lightning" and not a.is_spender() and player.auras.has(&"thunderbird_form"):
		slate.carve(&"spark")
	# Spec: each Drench while Tide Barrier holds restores 2% of max health to it.
	if a.id == &"drench" and player.auras.has(&"tide_barrier"):
		player.auras.set_value(&"tide_barrier", player.auras.value(&"tide_barrier") + player.max_health * 0.02)


# ---------------------------------------------------------------- damage

func _hit(target: EnemyBase, base: float, school: StringName, a: AbilityData) -> HitInfo:
	return deal_damage(target, base, school, a)


## Lightning on one enemy, then arcs to nearby Soaked enemies (classes spec C8; rule in tuning).
func lightning_hit(primary: EnemyBase, base: float, max_jumps: int, a: AbilityData, from: Vector3, ability_name: String = "") -> int:
	var enemies := player.targeting.alive_enemies()
	var positions: Array[Vector3] = []
	var soaked: Array[bool] = []
	# Wispmire W3: enemies on peat are Grounded. Outside the bog this stays empty.
	var grounded: Array[bool] = []
	var bog := BogController.active(player.get_tree())
	for e in enemies:
		positions.append(e.global_position)
		# Only Soaked enemies that are already fighting can take an arc; idle packs stay asleep.
		soaked.append(ChainLogic.can_arc_to(e.is_soaked(), e == primary, e.can_take_arcs()))
		if bog != null:
			grounded.append(bog.is_grounded(e.global_position))
	var idx := enemies.find(primary)
	if idx == -1:
		return 0
	var jumps := maxi(max_jumps, tuning.maelstrom_max_arcs) if has_maelstrom() else max_jumps
	var order: Array[int]
	if tuning.chain_rule == 0:
		var rolls: Array[float] = []
		for i in enemies.size():
			rolls.append(randf())
		var chance := 1.0 if has_maelstrom() else tuning.arc_chance + (lt.conductor_arc_bonus if has_passive(&"conductor") else 0.0)
		if not trial_spark.is_empty() and a.id == &"lightning_bolt":
			chance = 1.0
		order = ChainLogic.pick_arcs(positions, soaked, idx, jumps, tuning.chain_radius, chance, rolls, grounded)
	else:
		order = ChainLogic.pick_chain(positions, soaked, idx, jumps, tuning.chain_radius, grounded)
	var arc_from := primary.center()
	var last := from
	for i in order:
		var e := enemies[i]
		if last==from and a.id in [&"static_arc",&"thunder_fist"]:
			_cast_ray(e.center(),Fx.LIGHTNING_COLOR,0.09)
		elif last == from and a.id == &"lightning_bolt" and _eye_cast():
			# Keep the world socket on peers. Only the local eye sees the close arc.
			Net.mirror_fx(&"lightning", [last, e.center(), Fx.LIGHTNING_COLOR, 0.09])
			player.eye_weapon.discharge(e.center())
		else:
			Fx.lightning(player.get_parent(), last, e.center())
		var direct := kit.strike(e, base) if kit != null and e == primary and a.id == &"lightning_bolt" else base
		deal_damage(e, direct, &"lightning", a, ability_name)
		if _eye_of_storm and not e.is_dead:
			deal_damage(e, base, &"lightning", a, "Eye of the storm")
		# Arc to Soaked: every arc starts at the first target. Chain rule: hop from the last one.
		last = arc_from if tuning.chain_rule == 0 else e.center()
	if order.size() > 1 and has_passive(&"static"):
		static_stacks = mini(lt.static_max_stacks, static_stacks + order.size() - 1 + _extra_static())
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
		var surge := a.damage
		if kit != null and kit.weapon_id == "autumn" and e.is_soaked():
			surge *= kit.weapon.surge
		deal_damage(e, surge, &"water", a, "", true)
		e.apply_soaked(tuning.soaked_duration)
		impact(e.center(), Fx.WATER_COLOR, 1.0)


func _riptide(a: AbilityData) -> void:
	var input := player.move_input()
	var dir := player.global_basis * Vector3(input.x, 0, input.y)
	if dir.length() < 0.1:
		dir = player.facing()
	dir = dir.normalized()
	var start := player.global_position
	player.dash(dir, a.dash_distance, a.dash_seconds)
	var end := start + dir * a.dash_distance
	for i in 5:
		Fx.burst(player.get_parent(), start.lerp(end, i / 4.0) + Vector3(0, 0.3, 0), Fx.WATER_COLOR, 0.8, 0.6)
	# The water trail Soaks enemies it touches.
	for e in player.targeting.alive_enemies():
		var p := Geometry3D.get_closest_point_to_segment(e.global_position, start, end)
		if p.distance_to(e.global_position) < 3.0:
			e.apply_soaked(tuning.soaked_duration)
	# Live wire: remember the trail so a Static Arc can electrify it.
	riptide_trail = {"start": start, "end": end, "time": now()}


func _call_the_thunderhead(a: AbilityData, target: EnemyBase) -> void:
	var pattern := slate.pattern()
	var runes := slate.spend()
	var sky := target.center() + Vector3(0, 12, 0)
	Fx.flash(player.get_parent(), target.center() + Vector3(0, 2, 0), Fx.LIGHTNING_COLOR, 6.0, 12.0)
	Fx.ring(player.get_parent(), target.global_position, Fx.LIGHTNING_COLOR, 3.0, 0.35)
	Fx.spray(player.get_parent(), target.center(), Fx.LIGHTNING_COLOR, 24, 8.0)
	Fx.sound(player.get_parent(), "thunder", target.global_position)
	for r in runes:
		if target.is_dead:
			break
		if r == &"spark":
			lightning_hit(target, tuning.spark_strike_damage, tuning.spark_strike_chains, a, sky, "Thunderhead strike")
		elif r == &"tide":
			impact(target.center(), Fx.WATER_COLOR, tuning.tide_spread_radius, 0.6)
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
		if ChainLogic.can_arc_to(e.is_soaked(), e == target, e.can_take_arcs()) and e.global_position.distance_to(target.global_position) <= tuning.thunderstorm_radius:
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
	puddles.append(puddle)


## Downpour: rain at the reticle that keeps every enemy inside Soaked.
func _downpour(a: AbilityData) -> void:
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = a.tick_seconds
	zone.color = Fx.WATER_COLOR
	zone.look = &"rain"
	zone.on_pulse = func(z: GroundZone) -> void:
		for e in enemies_within(z.global_position, z.radius):
			e.apply_soaked(tuning.soaked_duration)
		for i in 3:
			var off := Vector2.from_angle(randf() * TAU) * z.radius * sqrt(randf())
			Fx.spray(player.get_parent(), z.global_position + Vector3(off.x, 0.1, off.y), Fx.WATER_COLOR, 8, 3.0, false, 0.4)
	place_zone(zone, a, cast_point)
	for i in range(downpours.size() - 1, -1, -1):
		if not is_instance_valid(downpours[i]) or downpours[i].is_queued_for_deletion():
			downpours.remove_at(i)
	downpours.append(zone)


## Breaker: a wave around you Soaks, hits and shoves trash back.
func _breaker(a: AbilityData) -> void:
	Fx.disc(player.get_parent(), player.global_position, a.radius, Fx.WATER_COLOR, 0.5)
	for e in enemies_within(player.global_position, a.radius):
		deal_damage(e, a.damage, &"water", a)
		# Undertow + Breaker: enemies Undertow dragged in stay Soaked twice as long.
		var soak := tuning.soaked_duration * (lt.undertow_breaker_soak_multiplier if e.auras.has(&"undertow_pulled") else 1.0)
		e.apply_soaked(soak)
		if not e.is_boss:
			e.knockback(player.global_position, lt.breaker_knockback)


## Squall Step: blink next to the target and shock enemies where you land.
func _squall_step(a: AbilityData, target: EnemyBase) -> void:
	var from := player.global_position
	var to := target.global_position - from
	to.y = 0.0
	var land := target.global_position - to.normalized() * (target.body_radius + 1.2) if to.length() > 0.5 else from
	land.y = maxf(from.y, target.global_position.y)
	Fx.lightning(player.get_parent(), player.center(), land + Vector3(0, 1.0, 0), Fx.LIGHTNING_COLOR, 0.2)
	player.global_position = land
	player.camera_yaw = atan2(-to.x, -to.z)
	impact(land + Vector3(0, 0.5, 0), Fx.LIGHTNING_COLOR, lt.squall_radius)
	ZoneMark.stamp(player.get_parent(), AbilityZone.circle(lt.squall_radius, AbilityZone.Anchor.SELF), &"lightning", zone_color(a), a.id, land, player.facing(), ZoneMark.tuning().cast_mark_seconds)
	for e in enemies_within(land, lt.squall_radius):
		deal_damage(e, a.damage, &"lightning", a)


# ---------------------------------------------------------------- more abilities (BT10)

## Ball Lightning: a drifting orb that zaps Soaked enemies near it (Storm cell inside Downpour).
func _ball_lightning(a: AbilityData, target: EnemyBase) -> void:
	var orb := BallLightning.new()
	orb.combat = self
	orb.ability = a
	orb.target = target
	orb.speed = lt.ball_lightning_speed
	orb.radius = a.radius
	orb.damage_per_tick = a.tick_damage
	orb.tick_seconds = a.tick_seconds
	orb.duration = a.buff_duration
	player.get_parent().add_child(orb)
	orb.global_position = player.hand_position() + player.facing() * 1.5
	orb.floor_y = player.global_position.y
	_zone_drawn = true


## Brine Lance: hit, strip one buff from a data list, Soak.
func _brine_lance(a: AbilityData, target: EnemyBase) -> void:
	_cast_ray(target.center(),Fx.WATER_COLOR,0.2)
	_hit(target, a.damage, &"water", a)
	for id in lt.brine_strip_auras:
		if target.auras.has(id):
			target.auras.remove(id)
			Fx.floating_text(player.get_parent(), target.center() + Vector3(0, 1.6, 0), "Stripped", Fx.WATER_COLOR)
			break
	target.apply_soaked(tuning.soaked_duration)


## Undertow: drag Soaked enemies near the target toward it and slow them.
## Riptide reset: each one dragged into Downpour takes time off Downpour's cooldown.
func _undertow(a: AbilityData, target: EnemyBase) -> void:
	Fx.disc(player.get_parent(), target.global_position, a.radius, Fx.WATER_COLOR, 0.6)
	var rain := downpour_at(target.global_position)
	var dragged := 0
	for e in enemies_within(target.global_position, a.radius):
		if not e.is_soaked():
			continue
		if e != target and not e.is_boss:
			e.pull_toward(target.global_position, lt.undertow_pull_seconds)
		e.auras.apply(&"slowed", a.buff_duration, a.damage_reduction)
		e.auras.apply(&"undertow_pulled", a.buff_duration)
		if rain != null and e != target:
			dragged += 1
	if dragged > 0 and is_slotted(&"downpour"):
		cooldowns.reduce(&"downpour", lt.riptide_reset_seconds * dragged)
		Game.log_text("Riptide reset: Downpour %ds sooner." % int(lt.riptide_reset_seconds * dragged))


## Waterspout: lift the target (bosses are too heavy) so lightning on it always crits.
func _waterspout(a: AbilityData, target: EnemyBase) -> void:
	Fx.burst(player.get_parent(), target.global_position + Vector3(0, 1.5, 0), Fx.WATER_COLOR, 1.5, a.buff_duration)
	target.auras.apply(&"lifted", a.buff_duration)
	if not target.is_boss:
		target.auras.apply(&"stunned", a.buff_duration)
		interrupt_target(target)
		target.external_velocity = Vector3(0, 6.0, 0)


## Grounded: Lightning Bolt on an enemy in Electrified Water hits every enemy in the puddle.
func _grounded(a: AbilityData, target: EnemyBase, pd: ElectrifiedPuddle) -> void:
	var hit_any := false
	for e in player.targeting.alive_enemies():
		if e != target and pd.contains(e.global_position):
			Fx.lightning(player.get_parent(), target.center(), e.center())
			deal_damage(e, a.damage, &"lightning", a, "Grounded")
			hit_any = true
	if hit_any:
		Game.log_text("Grounded!")


## Live wire: Static Arc on an enemy standing on your fresh Riptide trail electrifies the trail.
func _live_wire(target: EnemyBase) -> void:
	if riptide_trail.is_empty() or now() - float(riptide_trail["time"]) > lt.live_wire_trail_seconds:
		return
	var start: Vector3 = riptide_trail["start"]
	var end: Vector3 = riptide_trail["end"]
	var p := Geometry3D.get_closest_point_to_segment(target.global_position, start, end)
	if p.distance_to(target.global_position) > lt.live_wire_reach:
		return
	riptide_trail = {}
	Game.log_text("Live wire!")
	var steps := maxi(1, ceili(start.distance_to(end) / (lt.live_wire_puddle_radius * 1.5)))
	for i in steps + 1:
		_shock_puddle(start.lerp(end, float(i) / steps), lt.live_wire_puddle_radius, tuning.puddle_damage_per_tick, lt.live_wire_seconds)


# ---------------------------------------------------------------- spenders (specs/spenders/spec.md)

func _soak(e: EnemyBase) -> void:
	e.apply_soaked(tuning.soaked_duration)


## Hammerfall (SP10): a melee blow. Spark hits, Tide shields.
func _hammerfall(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var ground := target.global_position
	var tint: Color = Fx.WATER_COLOR if RuneSlate.is_triad_of(runes, &"tide") else Fx.LIGHTNING_COLOR
	Fx.lightning(parent, ground + Vector3(0, 13, 0), ground, tint, 0.3)
	Fx.flash(parent, ground + Vector3(0, 1.5, 0), tint, 8.0, 12.0)
	Fx.ring(parent, ground, tint, 3.0, 0.35)
	Fx.spray(parent, ground + Vector3(0, 0.3, 0), tint, 32, 9.0)
	Fx.spray(parent, ground, Fx.STONE_COLOR.darkened(0.3), 12, 6.0, true)
	Fx.sound(parent, "thunder", ground)
	for r in runes:
		if r == &"spark" and not target.is_dead:
			lightning_hit(target, a.damage, a.chain_targets, a, target.center() + Vector3(0, 6, 0))
	var tides := runes.count(&"tide")
	if tides > 0:
		add_shield(player, sp.hammerfall_shield_per_tide * tides)
		Fx.burst(parent, player.center(), Fx.WATER_COLOR, 1.4, 0.4)
	if spent["triad"] == &"spark":
		Game.log_text("Shockfront!")
		Fx.ring(parent, ground, Fx.LIGHTNING_COLOR, a.radius, 0.5)
		for e in enemies_within(ground, a.radius):
			Fx.lightning(parent, ground + Vector3(0, 0.6, 0), e.center(), Fx.LIGHTNING_COLOR, 0.1)
			deal_damage(e, sp.shockfront_damage, &"lightning", a, "Shockfront")
	elif spent["triad"] == &"tide":
		Game.log_text("Breakwater!")
		Fx.ring(parent, player.global_position, Fx.WATER_COLOR, sp.breakwater_radius, 0.55)
		Fx.ring(parent, player.global_position, Color(0.8, 0.95, 1.0), sp.breakwater_radius * 0.7, 0.7)
		Fx.spray(parent, player.global_position, Fx.WATER_COLOR, 40, 11.0)
		Fx.sound(parent, "wave", player.global_position)
		for e in enemies_within(player.global_position, sp.breakwater_radius):
			_soak(e)
			if not e.is_boss:
				e.knockback(player.global_position, sp.breakwater_knockback)
	elif spent["pattern"] == &"weave":
		Game.log_text("Slipstream!")
		for m in abilities:
			if m != null and m.slot_kind == "movement":
				cooldowns.reduce(m.id, sp.slipstream_seconds)


## Skyspear (SP11): every enemy on a line, Soaked or not.
func _skyspear(a: AbilityData) -> void:
	var from := player.global_position
	var dir := player.facing()
	var reach := clear_length(from, dir, a.max_range)
	var end := from + dir * reach
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var hit := enemies_on_line(from, dir, reach, a.radius)
	var parent := player.get_parent()
	var wet := RuneSlate.is_triad_of(runes, &"tide")
	if wet:
		Fx.wave(parent, from, dir, minf(reach, a.max_range * 0.6), a.radius + 0.6, sp.tidal_bore_seconds)
		Fx.sound(parent, "wave", from)
	else:
		var tip := end+Vector3(0,1.2,0)
		if _eye_cast():
			Net.mirror_fx(&"hurl",[&"spear",player.hand_position(),tip,Fx.LIGHTNING_COLOR,0.22,1.6])
		else:
			Fx.hurl(parent,&"spear",player.hand_position(),tip,Fx.LIGHTNING_COLOR,0.22,1.6)
		_cast_ray(tip,Fx.LIGHTNING_COLOR,0.2)
		Fx.flash(parent, player.center() + dir * 2.0, Fx.LIGHTNING_COLOR, 6.0, 10.0)
		Fx.sound(parent, "thunder", from, -4.0)
	for e in hit:
		Fx.spray(parent, e.center(), Fx.WATER_COLOR if wet else Fx.LIGHTNING_COLOR, 14, 6.0)
	for r in runes:
		for e in hit:
			if e.is_dead:
				continue
			if r == &"tide":
				deal_damage(e, sp.skyspear_tide_damage, &"water", a)
				_soak(e)
			else:
				deal_damage(e, a.damage, &"lightning", a)
	if spent["triad"] == &"spark":
		get_tree().create_timer(sp.returning_bolt_delay, false).timeout.connect(_returning_bolt.bind(a, from, dir, reach))
	elif spent["triad"] == &"tide":
		Game.log_text("Tidal Bore!")
		for e in hit:
			if not e.is_boss and not e.is_dead:
				e.pull_toward(end - dir, sp.tidal_bore_seconds)
	elif spent["pattern"] == &"weave":
		Game.log_text("Live Line!")
		var steps := maxi(1, roundi(minf(reach, sp.live_line_length) / (sp.live_line_radius * 2.0)))
		for i in steps:
			var at := from + dir * (sp.live_line_radius * (2.0 * i + 1.0))
			_shock_puddle(at, sp.live_line_radius, sp.live_line_damage_per_tick, sp.live_line_seconds)


func _returning_bolt(a: AbilityData, from: Vector3, dir: Vector3, reach: float) -> void:
	if player.is_dead:
		return
	Game.log_text("Returning Bolt!")
	Fx.lightning(player.get_parent(), from + dir * reach + Vector3(0, 1.2, 0), from + Vector3(0, 1.2, 0), Fx.LIGHTNING_COLOR, 0.25)
	Fx.hurl(player.get_parent(), &"spear", from + dir * reach + Vector3(0, 1.2, 0), from + Vector3(0, 1.2, 0), Fx.LIGHTNING_COLOR, 0.22, 1.6)
	for e in enemies_on_line(from, dir, reach, a.radius):
		Fx.spray(player.get_parent(), e.center(), Fx.LIGHTNING_COLOR, 12, 6.0)
		deal_damage(e, sp.returning_bolt_damage, &"lightning", a, "Returning Bolt")


func _shock_puddle(at: Vector3, radius_m: float, damage: float, seconds: float) -> void:
	var puddle := ElectrifiedPuddle.new()
	puddle.combat = self
	puddle.radius = radius_m
	puddle.damage_per_tick = damage
	puddle.tick_seconds = tuning.puddle_tick_seconds
	puddle.duration = seconds
	player.get_parent().add_child(puddle)
	puddle.global_position = at
	puddles.append(puddle)


## Storm Mantle (SP12): the Slate worn as a coat. Spark zaps what is close, Tide shields.
func _storm_mantle(a: AbilityData) -> void:
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var weave: bool = spent["pattern"] == &"weave"
	var sparks := runes.count(&"spark")
	var tides := runes.count(&"tide")
	add_shield(player, sp.mantle_shield_per_tide * tides)
	if spent["triad"] == &"tide":
		Game.log_text("High Tide!")
		heal_unit(player, player.max_health * sp.high_tide_heal, true, false)
	var hits_all: bool = spent["triad"] == &"spark"
	var pulse := func(z: GroundZone) -> void:
		var near := enemies_within(z.global_position, z.radius)
		near = near.filter(func(e: EnemyBase) -> bool: return e.can_take_arcs())
		if near.is_empty() or sparks == 0:
			return
		near.sort_custom(func(x: EnemyBase, y: EnemyBase) -> bool:
			return x.global_position.distance_squared_to(z.global_position) < y.global_position.distance_squared_to(z.global_position))
		if not hits_all:
			near.resize(1)
		for e in near:
			Fx.lightning(player.get_parent(), player.center(), e.center(), a.color, 0.07)
			deal_damage(e, a.tick_damage * sparks, &"lightning", a)
			if weave:
				_soak(e)
	var zone := start_follow_zone(a, player, a.radius, a.buff_duration + (sp.seacoat_extra_seconds if weave else 0.0), pulse, &"mantle")
	zone.runes = runes
	Fx.ring(player.get_parent(), player.global_position, a.color, a.radius, 0.5)
	Fx.spray(player.get_parent(), player.global_position, Fx.WATER_COLOR, 24, 7.0)
	Fx.sound(player.get_parent(), "wave" if tides > sparks else "thunder", player.global_position, -5.0)


## Hanging Storm (SP13): a cloud over the target that keeps striking while you do other things.
func _hanging_storm(a: AbilityData, target: EnemyBase) -> void:
	var spent := read_slate()
	var runes: Array[StringName] = spent["runes"]
	var sparks := runes.count(&"spark")
	var tides := runes.count(&"tide")
	var pulse := func(z: GroundZone) -> void:
		var on := z.follow as EnemyBase
		var wet: Array[EnemyBase] = [on]
		if spent["triad"] == &"tide":
			wet = enemies_within(z.global_position, z.radius)
		if tides > 0:
			for e in wet:
				_soak(e)
				e.auras.apply(&"slowed", a.tick_seconds + 0.5, sp.hanging_slow_per_tide * tides)
		if sparks == 0:
			return
		var struck: Array[EnemyBase] = [on]
		if spent["triad"] == &"spark":
			var other := _nearest_fighting(on.global_position, sp.forked_radius, on)
			if other != null:
				struck.append(other)
		for e in struck:
			Fx.lightning(player.get_parent(), z.global_position + Vector3(0, 4.6, 0), e.center(), Fx.LIGHTNING_COLOR, 0.16)
			Fx.spray(player.get_parent(), e.center(), Fx.LIGHTNING_COLOR, 10, 5.0)
			Fx.flash(player.get_parent(), e.center(), Fx.LIGHTNING_COLOR, 4.0, 7.0, 0.2)
			deal_damage(e, a.tick_damage * sparks, &"lightning", a)
	var on_lost := Callable()
	if spent["pattern"] == &"weave":
		on_lost = func() -> Node3D: return _roam_to_next(a)
	# Only a Triad of Tide rains on everyone around the target.
	start_follow_zone(a, target, a.radius, a.buff_duration, pulse, &"cloud", on_lost, spent["triad"] == &"tide")
	Fx.sound(player.get_parent(), "thunder", target.global_position, -6.0)


func _nearest_fighting(at: Vector3, radius_m: float, skip: EnemyBase = null) -> EnemyBase:
	var best: EnemyBase = null
	for e in enemies_within(at, radius_m):
		if e != skip and e.can_take_arcs() and (best == null or e.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at)):
			best = e
	return best


## Roaming Storm: the cloud's target died, so it drifts to the nearest enemy still fighting.
func _roam_to_next(a: AbilityData) -> Node3D:
	var z := follow_zone(a.id)
	var next := _nearest_fighting(z.global_position, sp.roaming_radius) if z != null else null
	if next != null:
		Game.log_text("Roaming Storm: the cloud finds %s." % next.display_name)
	return next

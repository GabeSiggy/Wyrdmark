extends Node
## Checks every rune, Triad and Weave of the new Slate spenders (specs/spenders, SP10 to SP32)
## in the Training Yard. Run once per class:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=spenders --class=stormcaller
##   (then --class=barrow_knight and --class=ogham_seer)
## Add --compare to print what each spender deals to one enemy and to a pack instead (SP8).

var failures: int = 0
var hits: Array[HitInfo] = []
var hit_targets: Array[EnemyBase] = []
var p: Player
var c: ClassCombat
var d0: EnemyBase


func _ready() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)


func run() -> void:
	await wait(0.6)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.dealt_damage.connect(func(h: HitInfo, t: EnemyBase) -> void:
		hits.append(h)
		hit_targets.append(t))
	# No lucky crits, so amounts can be compared.
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	print("class ", c.class_id)
	await reset()
	if "--compare" in OS.get_cmdline_user_args():
		await _compare()
	else:
		_common()
		match c.class_id:
			&"stormcaller":
				await _stormcaller()
			&"barrow_knight":
				await _knight()
			&"ogham_seer":
				await _seer()
	print("SPENDERS DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- helpers

## Everyone back in place with clean health and no effects.
func reset() -> void:
	for id: StringName in c._follow_zones.keys():
		c.end_follow_zone(id)
	for e in p.targeting.alive_enemies():
		e.auras.clear()
		e.dots.clear()
		e.health = e.max_health
		e.external_velocity = Vector3.ZERO
		e._pull_remaining = 0.0
		e.global_position = e.spawn_position
		e.cancel_cast()
	p.auras.clear()
	p.health = p.max_health
	p.global_position = Vector3(0, 0.3, -2.5)
	p.camera_yaw = 0.0
	p.rotation.y = 0.0
	c.cooldowns.reset_all()
	c.casting = null
	await wait(0.1)
	d0 = null
	for e in p.targeting.alive_enemies():
		if d0 == null or e.global_position.distance_to(Vector3(0, 0, -6)) < d0.global_position.distance_to(Vector3(0, 0, -6)):
			d0 = e
	p.targeting.set_target(d0)
	hits.clear()
	hit_targets.clear()


## Fills the Slate with `runes`, then uses the spender at once. Returns false when it was refused.
func spend(id: StringName, runes: Array[StringName]) -> bool:
	hits.clear()
	hit_targets.clear()
	c.cooldowns.reset_all()
	c._set_resource(c.resource_max() if c.class_id != &"barrow_knight" else 0.0)
	c.slate.clear()
	for r in runes:
		c.slate.carve(r)
	var a := c.ability(id)
	if c._check_use(a, d0) != "":
		return false
	c._execute(a, d0)
	return true


## Training dummies refill instead of dying, so this puts a real 1-health enemy in front of you.
func mortal() -> void:
	d0 = EnemyBase.new()
	get_tree().current_scene.add_child(d0)
	d0.global_position = Vector3(0, 0, -5)
	d0.health = 1.0
	p.targeting.set_target(d0)


func total(on: EnemyBase = null) -> float:
	var sum := 0.0
	for i in hits.size():
		if on == null or hit_targets[i] == on:
			sum += hits[i].amount
	return sum


func enemies_hit() -> int:
	var seen := {}
	for t in hit_targets:
		seen[t] = true
	return seen.size()


func shield() -> float:
	return p.auras.value(&"rune_shield") / p.max_health


## SP1 to SP3: enough spenders, one that breaks the class's style, and full pattern names.
func _common() -> void:
	var n := 0
	var styles := {}
	for f: String in c.pool:
		var a := c.pool[f] as AbilityData
		if a.slot_kind != "spender":
			continue
		n += 1
		styles[a.range_style] = true
		var keys: Array[StringName] = c.rune_types.duplicate()
		keys.append(&"weave")
		for k in keys:
			check(a.pattern_names.has(k) and a.tooltip.contains(a.pattern_names[k]), "SP3 %s names its %s pattern in its tooltip" % [a.display_name, k])
	check(n >= 3 and n <= 5, "SP1 %d spenders" % n)
	check(styles.has("melee") and (styles.has("ranged") or styles.has("any")), "SP2 both a melee and a ranged way to spend")
	var l := c.loadout.copy()
	for f: String in c.pool:
		if (c.pool[f] as AbilityData).slot_kind == "spender" and not l.slots.has(f):
			l.place(2, f, c.pool_kinds())
			break
	c.apply_loadout(l)
	c.slate.clear()
	for i in 3:
		c.slate.carve(c.rune_types[0])
	var names := 0
	var slotted := 0
	for a in c.abilities:
		if a != null and a.slot_kind == "spender":
			slotted += 1
			names += int(c.pattern_hint().contains(a.pattern_names[c.rune_types[0]]))
	check(slotted == 3 and names == slotted, "SP3 the Slate shows what all slotted spenders would do: " + c.pattern_hint())


# ---------------------------------------------------------------- Stormcaller

func _stormcaller() -> void:
	var s := c as StormcallerCombat
	# SP10 Hammerfall
	spend(&"hammerfall", [&"spark"])
	var one := total(d0)
	check(one > 0.0 and enemies_hit() == 1, "SP10 Spark is one blow on the target")
	spend(&"hammerfall", [&"spark", &"spark", &"spark"])
	check(enemies_hit() > 1 and total(d0) > one * 3.0, "SP10 Shockfront hits around the target")
	await reset()
	spend(&"hammerfall", [&"tide", &"tide", &"tide"])
	check(shield() > 0.1 and hits.is_empty(), "SP10 Tides are a shield (%d%%)" % roundi(shield() * 100))
	check(d0.is_soaked() and d0.external_velocity.length() > 1.0, "SP10 Breakwater Soaks and throws back")
	await reset()
	c.cooldowns.start(&"riptide", 15.0)
	c.slate.clear()
	for r: StringName in [&"tide", &"spark", &"spark"]:
		c.slate.carve(r)
	c._execute(c.ability(&"hammerfall"), d0)
	check(c.cooldowns.remaining(&"riptide") < 10.1, "SP10 Slipstream takes 5s off the movement ability")
	# SP11 Skyspear
	await reset()
	spend(&"skyspear", [&"tide", &"spark"])
	check(enemies_hit() >= 1 and d0.is_soaked(), "SP11 the line hits and Soaks (%d enemies)" % enemies_hit())
	await reset()
	spend(&"skyspear", [&"spark", &"spark", &"spark"])
	var before := total(d0)
	await wait(0.6)
	check(is_equal_approx(total(d0), before + s.sp.returning_bolt_damage * p.gear_power()), "SP11 Returning Bolt hits again")
	await reset()
	var z0 := d0.global_position.z
	spend(&"skyspear", [&"tide", &"tide", &"tide"])
	await wait(1.0)
	check(d0.global_position.z < z0 - 3.0, "SP11 Tidal Bore carries trash away")
	await reset()
	s.puddles.clear()
	spend(&"skyspear", [&"tide", &"spark", &"spark"])
	check(s.puddles.size() > 3, "SP11 Live Line leaves shocking ground")
	p.camera_yaw = PI
	p.rotation.y = PI
	p.global_position = Vector3(40, 0.3, 40)
	check(not spend(&"skyspear", [&"spark"]) and c.slate.runes.size() == 1, "SP5 Skyspear keeps the Slate when nothing is on the line")
	await reset()
	var wall := Greybox.box(get_tree().current_scene, Vector3(12, 4, 0.4), Vector3(0, 2, -4.2), Color.GRAY)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(not spend(&"skyspear", [&"spark"]), "SP5 Skyspear doesn't go through walls")
	wall.queue_free()
	await get_tree().physics_frame
	# SP12 Storm Mantle
	await reset()
	await wait(4.5)
	await reset()
	spend(&"storm_mantle", [&"spark"])
	await wait(2.2)
	check(hits.size() == 2 and enemies_hit() == 1, "SP12 the mantle zaps the nearest enemy each second")
	await reset()
	spend(&"storm_mantle", [&"spark", &"spark", &"spark"])
	await wait(1.2)
	check(enemies_hit() > 1, "SP12 Thundercoat zaps everyone near (%d)" % enemies_hit())
	await wait(7.4)
	check(c.follow_zone(&"storm_mantle") == null, "SP12 the mantle ends")
	check(hits.size() % 8 == 0, "SP12 it zapped 8 times (%d hits on %d enemies)" % [hits.size(), enemies_hit()])
	await reset()
	p.health = p.max_health * 0.5
	spend(&"storm_mantle", [&"tide"])
	check(not c.ignores_knockback(), "SP12 one Tide does not stop knockbacks")
	spend(&"storm_mantle", [&"tide", &"tide", &"tide"])
	check(p.health > p.max_health * 0.55 and c.ignores_knockback() and shield() > 0.14, "SP12 High Tide heals, shields and holds you still")
	check(shield() <= 0.201, "SP6 shields stop at the cap")
	await reset()
	spend(&"storm_mantle", [&"spark", &"tide", &"spark"])
	await wait(1.2)
	check(d0.is_soaked() or hit_targets.any(func(e: EnemyBase) -> bool: return e.is_soaked()), "SP12 Seacoat Soaks what it zaps")
	# SP13 Hanging Storm
	await reset()
	spend(&"hanging_storm", [&"spark", &"spark", &"spark"])
	await wait(2.2)
	check(enemies_hit() == 2, "SP13 Forked Storm strikes a second enemy")
	await reset()
	spend(&"hanging_storm", [&"tide", &"tide", &"tide"])
	await wait(2.2)
	var wet := p.targeting.alive_enemies().filter(func(e: EnemyBase) -> bool: return e.auras.has(&"slowed"))
	check(wet.size() > 1 and hits.is_empty(), "SP13 Deluge Soaks and slows the group (%d)" % wet.size())
	await reset()
	mortal()
	spend(&"hanging_storm", [&"spark", &"spark"])
	await wait(2.3)
	check(c.follow_zone(&"hanging_storm") == null, "SP13 without a Weave the cloud ends with its target")
	await reset()
	mortal()
	var first := d0
	spend(&"hanging_storm", [&"spark", &"tide", &"spark"])
	await wait(2.3)
	var z := c.follow_zone(&"hanging_storm")
	check(z != null and z.follow != first, "SP13 Roaming Storm moves to the next enemy")
	c.on_player_died()
	check(c.follow_zone(&"hanging_storm") == null, "SP6 dying ends your zones")


# ---------------------------------------------------------------- Barrow Knight

func _knight() -> void:
	var k := c as BarrowKnightCombat
	# SP20 Grave Volley
	p.global_position = Vector3(0, 0.3, 8)
	spend(&"grave_volley", [&"grave", &"bone"])
	check(hits.size() == 2 and enemies_hit() == 1 and d0.auras.has(&"slowed"), "SP20 a spear and a slowing shard")
	spend(&"grave_volley", [&"grave", &"grave", &"grave"])
	check(enemies_hit() > 1, "SP20 Spear Rain hits the group (%d)" % enemies_hit())
	spend(&"grave_volley", [&"bone", &"bone", &"bone"])
	check(d0.auras.has(&"rooted"), "SP20 Pinned roots")
	await reset()
	p.global_position = Vector3(0, 0.3, 8)
	p.health = p.max_health * 0.5
	spend(&"grave_volley", [&"blood", &"blood", &"blood"])
	check(p.health > p.max_health * 0.55, "SP20 Blood heals")
	await wait(2.0)
	check(d0.global_position.distance_to(p.global_position) < 5.0, "SP20 Red Tether drags the group in")
	await reset()
	spend(&"grave_volley", [&"grave", &"bone", &"blood"])
	var taunted := p.targeting.alive_enemies().filter(func(e: EnemyBase) -> bool: return e.auras.has(&"taunted"))
	check(taunted.size() > 1, "SP20 Challenge taunts the group (%d)" % taunted.size())
	# SP21 Bonewhirl
	await reset()
	spend(&"bonewhirl", [&"grave", &"bone"])
	check(is_equal_approx(k.damage_taken_multiplier(), 1.0 - k.sp.whirl_reduction_per_bone) or k.bone_armor_stacks() > 0, "SP21 Bone cuts damage taken")
	await wait(4.3)
	check(hits.size() == enemies_hit() * 4 and hits.size() > 0, "SP21 four spins (%d hits on %d enemies)" % [hits.size(), enemies_hit()])
	await reset()
	spend(&"bonewhirl", [&"grave", &"grave", &"grave"])
	check(c.follow_zone(&"bonewhirl").radius > c.ability(&"bonewhirl").radius, "SP21 Wide Swing reaches further")
	await reset()
	spend(&"bonewhirl", [&"bone", &"bone", &"bone"])
	await wait(4.3)
	check(hits.any(func(h: HitInfo) -> bool: return h.ability_name == "Shrapnel"), "SP21 Shrapnel bursts at the end")
	await reset()
	p.health = p.max_health * 0.5
	spend(&"bonewhirl", [&"blood", &"blood", &"blood"])
	await wait(1.2)
	check(p.health > p.max_health * 0.51 and d0.outgoing_damage_multiplier() < 0.95, "SP21 Blood Mist heals and weakens")
	await reset()
	spend(&"bonewhirl", [&"grave", &"bone", &"blood"])
	var grit := k.grit
	await wait(2.2)
	check(k.grit >= grit + 9.0, "SP21 Battle Rhythm builds Grit")
	# SP22 Headsman's Due
	await reset()
	spend(&"headsmans_due", [&"grave"])
	var high := total(d0)
	d0.health = d0.max_health * 0.3
	spend(&"headsmans_due", [&"grave"])
	check(is_equal_approx(total(d0), high * (1.0 + k.sp.headsman_bonus)), "SP22 stronger below the health line")
	await reset()
	spend(&"headsmans_due", [&"bone", &"bone", &"bone"])
	check(d0.auras.has(&"grave_mark") and d0.outgoing_damage_multiplier() < 0.9, "SP22 Broken Guard marks and weakens")
	await wait(0.5)
	var left := d0.auras.remaining(&"weakened")
	c.weaken(d0, 0.01, 8.0)
	check(d0.auras.remaining(&"weakened") <= left, "SP22 a weaker hit doesn't renew a stronger weakening")
	p.health = p.max_health * 0.5
	spend(&"headsmans_due", [&"blood", &"blood", &"blood"])
	check(p.health > p.max_health * 0.65, "SP22 Last Breath heals")
	await reset()
	d0.start_cast("Test cast", 5.0, true, Callable())
	spend(&"headsmans_due", [&"grave", &"bone", &"blood"])
	check(not d0.is_casting() and k.grit >= k.sp.dread_sentence_grit, "SP22 Dread Sentence interrupts and gives Grit")
	# SP7 the Crown works with every spender
	await reset()
	p.auras.apply(&"barrow_crown", 15.0)
	p.global_position = Vector3(0, 0.3, 8)
	spend(&"grave_volley", [&"grave"])
	check(enemies_hit() > 1 and hits.size() >= 6, "SP7 under the Crown one Grave counts as Spear Rain")
	await reset()
	mortal()
	spend(&"headsmans_due", [&"grave", &"grave", &"grave"])
	check(c.slate.count(&"grave") == 2, "SP22 Clean Cut gives back 2 Graves")


# ---------------------------------------------------------------- Ogham Seer

func _seer() -> void:
	var s := c as OghamSeerCombat
	var ally: Node3D = null
	for u in s.friendly_units():
		if u != p:
			ally = u
	check(ally != null, "the yard has a sparring partner")
	# SP30 Thornquake
	spend(&"thornquake", [&"hawthorn", &"hawthorn", &"hawthorn"])
	check(enemies_hit() >= 1 and d0.has_dot(&"brambles"), "SP30 Brambles bleed")
	await reset()
	p.health = p.max_health * 0.4
	spend(&"thornquake", [&"birch", &"birch", &"birch"])
	check(p.health > p.max_health * 0.6 and s.hots.size() >= 1, "SP30 Overgrowth heals now and later")
	spend(&"thornquake", [&"rowan"])
	var one := shield()
	await reset()
	spend(&"thornquake", [&"rowan", &"rowan", &"rowan"])
	check(one > 0.03 and shield() > one * 4.0, "SP30 Canopy shields are bigger (%d%%)" % roundi(shield() * 100))
	s.pebbles = 0
	s.dust = 0
	spend(&"thornquake", [&"birch", &"rowan", &"hawthorn"])
	check(s.pebbles >= 3 and s.dust >= 1, "SP30 Deep Roots refills the pouch")
	# SP31 Menhir Shot at an enemy
	await reset()
	p.health = p.max_health * 0.5
	spend(&"menhir_shot", [&"hawthorn", &"birch"])
	check(enemies_hit() == 1 and p.health > p.max_health * 0.52, "SP31 on an enemy: hurts it, heals you")
	await reset()
	spend(&"menhir_shot", [&"hawthorn", &"hawthorn", &"hawthorn"])
	check(enemies_hit() > 1, "SP31 Shatterstone hits around it")
	spend(&"menhir_shot", [&"rowan", &"rowan", &"rowan"])
	check(d0.outgoing_damage_multiplier() < 0.85, "SP31 Stoneskin weakens more")
	s.seeds.clear()
	spend(&"menhir_shot", [&"birch", &"birch", &"birch"])
	check(s.seeds.size() == 1, "SP31 Lifestone leaves a seed")
	await reset()
	spend(&"menhir_shot", [&"birch", &"rowan", &"hawthorn"])
	check(enemies_hit() == 2, "SP31 Skipping Stone bounces to one more")
	# ... at an ally
	await reset()
	p.global_position = ally.global_position + Vector3(0, 0, 5)
	ally.set(&"health", (ally.get(&"max_health") as float) * 0.2)
	await wait(0.1)
	var before: float = ally.get(&"health")
	spend(&"menhir_shot", [&"birch", &"birch", &"rowan"])
	check(ally.get(&"health") > before + 1000.0 and (ally.get(&"auras") as AuraSet).has(&"rune_shield"), "SP31 on an ally: heals and shields")
	p.global_position = Vector3(40, 0.3, 40)
	p.camera_yaw = PI
	p.rotation.y = PI
	check(not spend(&"menhir_shot", [&"birch"]) and c.slate.runes.size() == 1, "SP5 Menhir Shot keeps the Slate when nobody is there")
	# SP32 Walking Grove
	await reset()
	p.health = p.max_health * 0.3
	spend(&"walking_grove", [&"hawthorn", &"birch"])
	p.global_position += Vector3(2, 0, 0)
	await wait(0.2)
	check(c.follow_zone(&"walking_grove").global_position.distance_to(p.global_position) < 0.5, "SP32 the grove walks with you")
	await wait(2.0)
	check(enemies_hit() >= 1 and p.health > p.max_health * 0.31, "SP32 it hurts enemies and heals")
	await reset()
	p.health = p.max_health * 0.1
	spend(&"walking_grove", [&"birch", &"birch", &"birch"])
	await wait(9.9)
	var late := p.health
	await wait(0.4)
	check(p.health > late + 1000.0 * p.gear_power(), "SP32 Last Bloom heals at the end")
	await reset()
	spend(&"walking_grove", [&"rowan", &"rowan", &"rowan"])
	check(s.damage_taken_multiplier() < 0.9 and s.ignores_knockback() and shield() > 0.05, "SP32 Unbending")
	await reset()
	spend(&"walking_grove", [&"hawthorn", &"hawthorn", &"hawthorn"])
	await wait(2.2)
	check(d0.auras.has(&"slowed"), "SP32 Briar Cloak slows")
	await reset()
	spend(&"walking_grove", [&"birch", &"rowan", &"hawthorn"])
	check(p.slow_multiplier() > 1.15, "SP32 Wildwood Stride is faster")


# ---------------------------------------------------------------- comparison (SP8)

func _compare() -> void:
	var fills := {&"stormcaller": [&"spark", &"spark", &"spark"], &"barrow_knight": [&"grave", &"grave", &"grave"], &"ogham_seer": [&"hawthorn", &"hawthorn", &"hawthorn"]}
	for f: String in c.pool:
		var a := c.pool[f] as AbilityData
		if a.slot_kind != "spender":
			continue
		for runes: Array in [fills[c.class_id], [c.rune_types[0], c.rune_types[1], c.rune_types[-1]]]:
			for soaked: bool in ([true, false] if c.class_id == &"stormcaller" else [false]):
				var main := 0.0
				var all := 0.0
				for i in 6:
					await reset()
					if soaked:
						for e in p.targeting.alive_enemies():
							e.apply_soaked(60.0)
					c.cast_point = d0.global_position
					var typed: Array[StringName] = []
					typed.assign(runes)
					spend(a.id, typed)
					for t in 13:
						for e in p.targeting.alive_enemies():
							e.health = e.max_health
						await wait(1.0)
					main += total(d0) / 6.0
					all += total() / 6.0
				print("COMPARE %-20s %-32s %-7s target %5d  everyone %6d" % [a.display_name, " ".join(runes), "Soaked" if soaked else "", main, all])

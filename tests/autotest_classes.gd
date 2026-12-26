extends Node
## Plays the Barrow Knight or Ogham Seer in the Training Yard and checks their kit works
## (classes spec C3, C5, C6, C7, C9, C11). Prints "ok" or "FAIL" per check and exits 1 on a failure.
## Run with:
##   godot --headless --path . -- --autotest=classes --class=barrow_knight
##   godot --headless --path . -- --autotest=classes --class=ogham_seer
## With no --class it checks the Stormcaller still works through the shared frame.

const ClassBot = preload("res://tests/class_bot.gd")

var failures: int = 0


func _ready() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Saves a picture to user://screenshots when the game runs with a window.
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://screenshots/%s.png" % name)
	print("screenshot ", name)


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func dummy_named(label: String) -> TrainingDummy:
	for e in player().targeting.alive_enemies():
		if e is TrainingDummy and e.display_name == label:
			return e as TrainingDummy
	return null


func face(p: Player, at: Vector3) -> void:
	var to := at - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	p.rotation.y = p.camera_yaw


## Waits until the GCD is free, then uses the ability.
func use_now(id: StringName) -> bool:
	var c := player().combat
	var a := c.ability(id)
	var t := 0.0
	while not c.cooldowns.is_ready(id, a.on_gcd) and t < 20.0:
		await wait(0.1)
		t += 0.1
	return c.try_use(c.slot_of(id))


func run() -> void:
	await wait(0.6)
	var p := player()
	print("class ", p.combat.class_id)
	check(p.combat.abilities.size() == 12, "B1 the bar has 12 slots from the loadout")
	match p.combat.class_id:
		&"barrow_knight":
			await knight(p, p.combat as BarrowKnightCombat)
		&"ogham_seer":
			await seer(p, p.combat as OghamSeerCombat)
		_:
			await stormcaller(p)
	await dps_check(p)
	print("CLASSES DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func stormcaller(p: Player) -> void:
	var d := dummy_named("Training Dummy")
	p.global_position = d.global_position + Vector3(0, 0.5, 8)
	face(p, d.global_position)
	p.targeting.set_target(d)
	await use_now(&"drench")
	check(d.is_soaked(), "Drench still Soaks through the shared frame")


func knight(p: Player, c: BarrowKnightCombat) -> void:
	check(is_equal_approx(p.max_health, p.tuning.max_health * c.kt.max_health_multiplier), "the Knight has more health (%d)" % int(p.max_health))
	# C6: lose 10% of max health, gain 10 Grit.
	var g0 := c.grit
	var hp0 := p.health
	p.take_damage(p.max_health * 0.10, &"physical", "test")
	var lost_pct := (hp0 - p.health) / p.max_health * 100.0
	check(absf(c.grit - g0 - lost_pct) < 0.5, "C6 losing %.0f%% health gives that much Grit (got %.1f)" % [lost_pct, c.grit - g0])
	# C7: Death's Toll heals the larger of 25% of recent damage or 8% max health.
	c.grit = 40.0
	p.health = p.max_health * 0.9
	p.take_damage(p.max_health * 0.4, &"physical", "test")
	var grit_before := c.grit
	var before := p.health
	var expected := maxf(c.damage_taken_recently() * c.kt.deaths_toll_fraction, p.max_health * c.kt.deaths_toll_min_fraction)
	await use_now(&"deaths_toll")
	var healed := p.health - before
	check(healed >= expected * 0.99 and healed > p.max_health * 0.079, "C7 Death's Toll heals the larger of 25%% of the last 5s of damage or 8%% (healed %d)" % int(healed))
	check(absf(grit_before - c.grit - 40.0) < 0.5, "C7 Death's Toll spends 40 Grit")
	# Barrow Cleave builds Grave, Grit and hits up to 3 enemies in front.
	var pack := dummy_named("Training Dummy")
	p.health = p.max_health
	p.global_position = Vector3(0, 0.5, -3.0)
	face(p, Vector3(0, 0, -9))
	var hits: Array[EnemyBase] = []
	var on_hit := func(_h: HitInfo, t: EnemyBase) -> void:
		if not (t in hits):
			hits.append(t)
	c.dealt_damage.connect(on_hit)
	c.grit = 0.0
	await use_now(&"barrow_cleave")
	check(hits.size() >= 1 and hits.size() <= 3, "Barrow Cleave hits 1 to 3 enemies in front (%d)" % hits.size())
	check(c.grit >= 10.0, "Barrow Cleave gives 10 Grit")
	check(c.slate.runes == [&"grave"], "Barrow Cleave carves Grave")
	# Triad of Grave Verdict hits every enemy in front.
	await use_now(&"barrow_cleave")
	await use_now(&"barrow_cleave")
	hits.clear()
	p.targeting.set_target(pack)
	face(p, pack.global_position)
	await use_now(&"barrow_verdict")
	await wait(0.05)
	await shot("knight_triad_of_grave")
	check(c.slate.is_empty(), "C5 Barrow Verdict empties the Slate")
	check(hits.size() >= 2, "Triad of Grave hits several enemies (%d)" % hits.size())
	c.dealt_damage.disconnect(on_hit)
	# Bone and Blood: Marrow Rend bleeds and carves Bone; Leeching Strike heals and carves Blood.
	await use_now(&"marrow_rend")
	check(pack.has_dot(&"marrow_rend"), "Marrow Rend makes the target bleed")
	check(pack.auras.has(&"rended") and pack.incoming_damage_multiplier(HitInfo.new()) > 1.0, "a bleeding target takes more damage from everyone")
	p.health = p.max_health * 0.5
	var h0 := p.health
	await use_now(&"leeching_strike")
	check(p.health > h0, "Leeching Strike heals you")
	await use_now(&"barrow_cleave")
	check(c.pattern() == &"weave", "Bone, Blood, Grave is a Weave")
	c.grit = 0.0
	await use_now(&"barrow_verdict")
	check(c.grit >= 19.0, "a Weave Verdict refunds 20 Grit")
	check(p.shield_total() > 0.0, "a Bone rune gives a shield")
	# Rot Field on the pack.
	p.targeting.ground_override = pack.global_position
	await use_now(&"rot_field")
	p.targeting.ground_override = null
	var g1 := c.grit
	await wait(2.2)
	await shot("knight_rot_field")
	check(c.grit > g1, "Rot Field gives Grit for enemies inside")
	# Unquiet Rest is an Ultimate pick (classes spec loadouts): with the Crown slotted it never fires.
	check(not c.is_slotted(&"unquiet_rest"), "the default Knight loadout has the Crown, not Unquiet Rest")
	var safety := c.loadout.copy()
	safety.place(6, "unquiet_rest", c.pool_kinds())
	c.apply_loadout(safety)
	check(c.is_slotted(&"unquiet_rest"), "B2 Unquiet Rest is on the bar after a swap")
	# C11: Unquiet Rest stops a death, then you live if healed above 30%.
	p.health = p.max_health * 0.2
	p.take_damage(p.max_health * 2.0, &"physical", "test")
	check(not p.is_dead and c.is_shade(), "C11 Unquiet Rest turns a death into a shade")
	p.take_damage(p.max_health * 2.0, &"physical", "test")
	check(not p.is_dead, "a shade can't die")
	p.receive_heal(p.max_health * 0.25)
	check(p.health >= p.max_health * 0.49, "healing on a shade is doubled")
	await wait(6.5)
	check(not p.is_dead and not c.is_shade(), "healed above 30%: the Knight survives Unquiet Rest")
	p.take_damage(p.max_health * 3.0, &"physical", "test")
	check(p.is_dead, "on cooldown, Unquiet Rest doesn't save you again")
	p.respawn()
	c.reset_for_respawn()
	# Sparring dummies hit back.
	var spar := dummy_named("Sparring Dummy")
	p.global_position = spar.global_position + Vector3(0, 0.5, 2.5)
	face(p, spar.global_position)
	p.targeting.set_target(spar)
	var hp := p.health
	for i in 20:
		ClassBot.step(p, spar)
		await wait(0.2)
	check(p.health < hp or c.grit > 0.0, "a sparring dummy hits back and builds Grit")


func seer(p: Player, c: OghamSeerCombat) -> void:
	var d := dummy_named("Lone Dummy")
	var ally := get_tree().get_first_node_in_group(&"allies") as TrainingAlly
	check(ally != null, "the Training Yard has a sparring partner")
	ally.hit_fraction = 0.0
	# C3: a Pebble at an enemy hurts it and carves Hawthorn.
	p.global_position = d.global_position + Vector3(0, 0.5, 8)
	face(p, d.global_position)
	var hp := d.health
	var peb := c.pebbles
	await use_now(&"pebble_shot")
	check(d.health < hp, "C3 a Pebble hurts the first enemy it meets")
	check(c.slate.runes == [&"hawthorn"], "C3 hitting an enemy carves Hawthorn")
	check(c.pebbles == peb - 1, "Pebble Shot uses 1 Pebble")
	# Living Stone: damage dealt heals you.
	p.health = p.max_health * 0.5
	var h0 := p.health
	await use_now(&"pebble_shot")
	check(p.health - h0 >= c.ability(&"pebble_shot").heal * c.st.pebble_self_heal_fraction * p.gear_power() * 0.99, "a Pebble that hits an enemy heals you (plus Living Stone)")
	# C3: a Pebble at an ally heals it and carves Birch.
	ally.health = ally.max_health * 0.3
	p.global_position = ally.global_position + Vector3(0, 0.5, 8)
	face(p, ally.global_position)
	var a0 := ally.health
	await use_now(&"pebble_shot")
	check(ally.health > a0, "C3 a Pebble heals the first ally it meets")
	check(c.slate.runes.back() == &"birch", "C3 hitting an ally carves Birch")
	# C9: Grind.
	c.dust = 1
	c.pebbles = 4
	await use_now(&"grind")
	check(c.dust == 2 and c.pebbles == 2, "C9 Grind turns 2 Pebbles into 1 Dust")
	c.pebbles = 1
	check(not c.try_use(c.slot_of(&"grind")), "C9 Grind needs 2 Pebbles")
	# Rowan Ward on the ally in front.
	await use_now(&"rowan_ward")
	check(ally.auras.has(&"rowan_ward"), "Rowan Ward shields the ally in front")
	# Raise Ogham Stone: reads the Slate and pulses.
	var runes := c.slate.runes.duplicate()
	p.targeting.ground_override = ally.global_position
	ally.health = ally.max_health * 0.3
	await use_now(&"raise_ogham_stone")
	p.targeting.ground_override = null
	check(c.slate.is_empty() and c.stones.size() == 1, "C5 the Ogham Stone takes the Slate's runes (%s)" % str(runes))
	var a1 := ally.health
	p.camera_pitch = -0.35
	await wait(2.3)
	await shot("seer_ogham_stone")
	check(ally.health > a1 or not (&"birch" in runes), "a Birch stone heals allies near it")
	# A Triad of Rowan stone stops knockbacks.
	c.slate.clear()
	for i in 3:
		c.slate.carve(&"rowan")
	p.targeting.ground_override = p.global_position
	c.sap = c.st.max_sap
	await use_now(&"raise_ogham_stone")
	p.targeting.ground_override = null
	check(c.ignores_knockback(), "a Triad of Rowan stone stops knockbacks for you")
	check(c.stones.size() == 2, "two stones can stand at once")
	# Return from the Mound.
	ally.take_damage(ally.max_health * 5.0)
	check(ally.is_dead, "the sparring partner can fall")
	p.global_position = ally.global_position + Vector3(0, 0.5, 4)
	await use_now(&"return_from_the_mound")
	check(not ally.is_dead and ally.health >= ally.max_health * 0.49, "Return from the Mound brings an ally back at 50%")
	# Willow Step: next Pebble is free.
	await use_now(&"willow_step")
	var peb2 := c.pebbles
	face(p, d.global_position)
	await use_now(&"pebble_shot")
	check(c.pebbles >= peb2, "after Willow Step the next Pebble is free")


## Plays the rotation on one dummy for 30s, solo and then as if in a trio (no Lone Path),
## and prints damage and healing per second.
func dps_check(p: Player) -> void:
	await dps_run(p, 1)
	await dps_run(p, 3)
	Game.party_size = 1


func dps_run(p: Player, party: int) -> void:
	Game.party_size = party
	p.combat.reset_for_respawn()
	p.health = p.max_health
	var target := dummy_named("Lone Dummy")
	p.global_position = target.global_position + Vector3(0, 0.5, ClassBot.preferred_range(p))
	await wait(0.5)
	var dmg0 := p.combat.meter_total
	var heal0 := p.combat.meter_heal_total
	var t := 0.0
	while t < 30.0:
		ClassBot.step(p, target)
		await wait(0.1)
		t += 0.1
	print("party of %d, single target 30s: dps" % party, " ", "%d" % int((p.combat.meter_total - dmg0) / 30.0))
	print("  detail: dps %d, hps %d, resource %d" % [int((p.combat.meter_total - dmg0) / 30.0), int((p.combat.meter_heal_total - heal0) / 30.0), int(p.combat.resource_value())])

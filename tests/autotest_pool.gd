extends Node
## Uses every ability in the class pool once against a training dummy, and turns on every passive,
## so a broken pool ability shows up as a FAIL or a script error (build-discovery BT8, BT9, B21).
## Run once per class:
##   godot --headless --path . -- --autotest=pool --class=stormcaller
##   godot --headless --path . -- --autotest=pool --class=barrow_knight
##   godot --headless --path . -- --autotest=pool --class=ogham_seer

var failures: int = 0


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
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var c := p.combat
	Game.debug_god_mode = true
	print("class ", c.class_id)
	# B21: real choices
	var counts := {}
	for f: String in c.class_data.pool:
		var k := StringName((c.pool[f] as AbilityData).slot_kind)
		counts[k] = int(counts.get(k, 0)) + 1
	check(int(counts.get(&"core", 0)) > 2, "B21 more Core abilities than Core slots")
	check(int(counts.get(&"core", 0)) + int(counts.get(&"flex", 0)) > 5, "B21 more Core and Flex abilities than slots")
	check(int(counts.get(&"movement", 0)) > 1, "B21 more than one Movement ability")
	check(int(counts.get(&"passive", 0)) >= 4, "B21 at least 4 passives to pick 2 from")
	# Stand among the dummy pack.
	p.global_position = Vector3(0, 0.3, -3)
	await wait(0.3)
	var kinds := c.pool_kinds()
	for f: String in c.class_data.pool:
		var a := c.pool[f] as AbilityData
		var l := Loadout.from_list(c.class_data.default_loadout)
		# Any key would do (U1); take one that holds the same kind so the rest of the build stays normal.
		var slot := Loadout.SLOT_COUNT if a.slot_kind == "passive" else 4
		for i in Loadout.SLOT_COUNT:
			if kinds.get(l.slots[i], &"") == kinds[f]:
				slot = i
				break
		if not l.slots.has(f):
			l.place(slot, f, kinds)
		check(l.is_valid(kinds), "%s can be slotted in a valid loadout" % a.display_name)
		c.apply_loadout(l)
		check(c.is_slotted(a.id), "%s is on the bar or active" % a.display_name)
		if a.slot_kind == "passive" or a.id == &"unquiet_rest":
			# Passives: run a short rotation with it on.
			await _rotation(p, c)
			continue
		c.cooldowns.reset_all()
		c.casting = null
		_refill(c)
		if a.id == &"grind":
			(c as OghamSeerCombat).dust = 0
		var target := _nearest(p)
		p.targeting.set_target(target)
		var to := target.global_position - p.global_position
		p.camera_yaw = atan2(-to.x, -to.z)
		p.rotation.y = p.camera_yaw
		if a.range_style == "melee" or a.max_range <= 6.0:
			p.global_position = target.global_position - to.normalized() * 2.5
			p.global_position.y = 0.3
			await wait(0.1)
		var used := [false]
		var on_used := func(x: AbilityData) -> void:
			if x.id == a.id:
				used[0] = true
		c.ability_used.connect(on_used)
		if a.id == &"return_from_the_mound":
			c.ability_used.disconnect(on_used)
			check(c.try_use(c.slot_of(a.id)) == false, "%s refuses with nobody to revive" % a.display_name)
			continue
		c.try_use(c.slot_of(a.id))
		await wait(maxf(a.cast_time * 1.2, 0.2) + 0.3)
		c.ability_used.disconnect(on_used)
		check(used[0], "%s fires" % a.display_name)
		await wait(0.4)
		p.global_position = Vector3(0, 0.3, -3)
	Game.debug_god_mode = false
	print("POOL DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _nearest(p: Player) -> EnemyBase:
	var best: EnemyBase = null
	for e in p.targeting.alive_enemies():
		if best == null or p.global_position.distance_to(e.global_position) < p.global_position.distance_to(best.global_position):
			best = e
	return best


func _refill(c: ClassCombat) -> void:
	c._set_resource(c.resource_max() if c.class_id != &"barrow_knight" else 100.0)
	if c is OghamSeerCombat:
		var s := c as OghamSeerCombat
		s.pebbles = s.pebble_cap()
		s.dust = s.dust_cap()
	c.slate.clear()
	c.slate.carve(c.rune_types[0])


## A few presses of everything on the bar, so passives get exercised.
func _rotation(p: Player, c: ClassCombat) -> void:
	c.cooldowns.reset_all()
	_refill(c)
	var target := _nearest(p)
	p.targeting.set_target(target)
	for i in Loadout.SLOT_COUNT:
		if c.abilities[i] == null or c.abilities[i].id == &"return_from_the_mound":
			continue
		c.casting = null
		c.cooldowns.gcd_remaining = 0.0
		# The bar holds two spenders, so the second one needs a rune of its own.
		if c.abilities[i].is_spender() and c.slate.runes.is_empty():
			c.slate.carve(c.rune_types[0])
		c.try_use(i)
		await wait(0.05)
	await wait(0.3)
	c.casting = null

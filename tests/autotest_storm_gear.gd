extends "res://tests/autotest_action.gd"

func run() -> void:
	await wait(0.8)
	p = Net.local_player()
	p.global_position = Vector3(-22, 0.1, 0)
	p.camera_yaw = 0
	p.camera_pitch = -0.15
	var c := p.combat as StormcallerCombat
	c.enable_street_trial(preload("res://data/tuning/street_tempo.tres"))
	c.enable_gear_trial()
	var k := c.kit
	await wait(1.2)
	var dummy := p.targeting.aimed_enemy()
	check(dummy != null and p.gear_power() == 0.75, "Real equipped Blue gear")
	check(Game.bag.used() >= 20 and k.weapon_id == "gale", "Spare equipment in bag")
	check(is_equal_approx(k.recovery, 0.175), "Mistweave recovery")
	var surge: AbilityData = c.pool["tidal_surge"]
	check(is_equal_approx(c.cooldown_for(surge), 9.9), "Shorter Surge cooldown")
	hold(true)
	await wait(1.01)
	hold(false)
	check(p.basic.beats == 3 and c.static_stacks == 2, "Fast Gale finisher")
	check(not Game.equip_from_bag(k._index("Weapon", "ash")), "Combat blocks bag swap")
	k.cycle(true)
	check(k.weapon_id == "autumn" and c.static_stacks == 0, "Autumn clears stored Static")
	c.cooldowns.start(surge.id, 10)
	c._execute_ability(c.pool["drench"], dummy)
	check(c.cooldowns.remaining(surge.id) == 7, "Drench shortens Surge")
	k.cycle(true)
	c.finish_spark(dummy)
	check(k.active_mark() and k.strike(dummy, 10) == 20 and k.strike(dummy, 10) == 10, "Ash mark only pays once")
	c.finish_spark(dummy)
	k.cycle(true)
	check(not k.active_mark() and k.weapon_id == "light", "No mark carried between weapons")
	p.health = p.max_health * 0.5
	c.cooldowns.start(&"tide_barrier", 10)
	c.finish_spark(dummy)
	check(is_equal_approx(p.health / p.max_health, 0.54) and c.cooldowns.remaining(&"tide_barrier") == 8, "Last Light heals and refunds Barrier")
	var crit := p.gear.crit_chance()
	k.cycle(false)
	check(p.gear.crit_chance() > crit and is_equal_approx(k.guard, 0.098), "Thornhide changes crit and armor")
	var hp := p.max_health
	k.cycle(false)
	check(p.max_health > hp and is_equal_approx(k.guard, 0.196), "Breakwater health and protection")
	check(is_equal_approx(p.health / p.max_health, 0.54) and c.cooldowns.remaining(&"tide_barrier") == 8, "Preserves health fraction and cooldowns")
	Game.equipment.equip_from_bag(Game.bag, k._index("Head", "silk"))
	Game.gear_changed.emit()
	check(is_equal_approx(k.guard, 0.172) and is_equal_approx(k.recovery, 0.025), "Mix armor one piece at a time")
	check(k.mesh_cache.size() == 4 and p.eye_weapon.storm_tool.mesh.resource_name == "The Last Light", "Four first-person models")
	k.cycle(true)
	var bolt: AbilityData = c.pool["lightning_bolt"]
	check(k.weapon_id == "wand" and p.eye_weapon.family == "wand", "Codex in both hands")
	k.style.charges = 3
	check(c.cast_time_for(bolt) == 0 and c.resource_cost_of(bolt) == 0, "Codex readies a free instant Bolt")
	c._execute_ability(bolt, dummy)
	check(k.style.charges == 0, "Bolt consumes the Codex charge")
	k.style.charges = 2
	k.cycle(true)
	check(k.weapon_id == "hammer" and k.style.charges == 0, "Hammer clears Codex progress")
	k.style.contact = Game.time + 0.58
	k.cycle(true)
	check(k.weapon_id == "blades" and k.style.contact < 0, "Swap cancels pending slam")
	k.style.charges = 4
	k.style.expires = Game.time + 1.65
	check(c.slot_highlighted(c.pool["static_arc"]), "Full cuts light up Arc")
	k.style.expires = Game.time
	check(not k.style.ready(k, "blades"), "Expired cuts cannot empower Arc")
	k.cycle(true)
	check(k.weapon_id == "gale" and p.eye_weapon.family == "" and k.mesh_cache.size() == 7, "Restore staff pose")
	for i in 21:
		k.cycle(true)
		if i % 7 == 0:
			k.cycle(false)
		check(is_equal_approx(Game.gear_score(), 105.0) and Game.bag.used() == 20, "Stable inventory across swaps")
	print("STORM GEAR failures ", failed)
	get_tree().quit(1 if failed else 0)

extends Node
## Checks that worn stats, enchants and vows change real fights (gearing spec R18 to R22, R14).
##   godot --headless --path . res://scenes/training_yard.tscn -- --autotest=gear --class=stormcaller

var failures: int = 0
var p: Player
var c: ClassCombat
var dummy: EnemyBase


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	go.call_deferred()


## Wears one piece with these stats and extras, and plain starter gear everywhere else.
func wear(rolls: Dictionary, extra: Dictionary = {}) -> void:
	Game.equipment.slots.clear()
	Game.equipment.fill_starter()
	var d := {"kind": "gear", "name": "Test Piece", "rarity": "White", "slot": "Head", "item_level": 95, "rolls": rolls}
	d.merge(extra)
	Game.equipment.wear(d)
	Game.gear_changed.emit()


func hit(school: StringName = &"lightning") -> float:
	return c.deal_damage(dummy, 1000.0, school, null, "test").amount


func bargain(tier: String) -> Dictionary:
	return {"fused": {"a": "Fire", "b": "Haste", "family": "Phoenix", "tier": tier, "tier_name": tier, "values": [2.0, 50.0]}}


func go() -> void:
	await wait(0.6)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.tuning.crit_chance = 0.0
	dummy = p.targeting.alive_enemies()[0]
	Game.gear_tier = Game.WORN_GEAR
	var t := GearTuning.get_default()
	wear({})
	await wait(0.1)
	var plain := hit()
	var plain_gcd := c.gcd_length()
	var plain_health := p.max_health
	check(plain > 0.0 and p.gear.summary().is_empty(), "starter gear adds nothing")

	# R18: each stat
	wear({"Might": 200.0})
	check(is_equal_approx(hit(), plain * (1.0 + 2.0 * t.might_per_100)), "R18.3 Might raises damage")
	wear({"Haste": 500.0})
	check(is_equal_approx(c.gcd_length(), plain_gcd / (1.0 + 5.0 * t.haste_per_100)), "R18.3 Haste shortens the global cooldown")
	wear({"Stamina": 400.0})
	check(is_equal_approx(p.max_health, plain_health * (1.0 + 4.0 * t.stamina_per_100)), "R18.3 Stamina raises health")
	wear({"Crit": 100.0 / t.crit_per_100})
	check(is_equal_approx(hit(), plain * c.tuning.crit_multiplier), "R18.3 Crit makes hits critical")
	p.health = 1.0
	var healed := c.heal_unit(p, 100.0)
	wear({})
	p.health = 1.0
	check(is_equal_approx(healed, c.heal_unit(p, 100.0) * c.tuning.crit_multiplier), "R18.4 and heals too")
	p.health = p.max_health
	var full_blow := p.take_damage(100.0, &"physical", "test")
	wear({"Versatility": 1000.0})
	check(is_equal_approx(p.take_damage(100.0, &"physical", "test"), full_blow * (1.0 - p.gear.damage_reduction())) and p.gear.damage_reduction() > 0.0, "R18.3 Versatility softens blows")
	_check_mastery()

	# R19, R20: vows and enchants
	wear({}, {"runes": [{"rune": "Storm", "value": 2.0}]})
	check(is_equal_approx(hit(), plain * 1.02), "R19.1 a Storm vow strengthens lightning")
	wear({}, {"enchant": "Enchant Head: Stormbrand Crown"})
	check(c.gcd_length() < plain_gcd and p.gear.crit_chance() > 0.0, "R20.1 an enchant counts")
	Game.gear_tier = 4
	Game.gear_changed.emit()
	check(p.gear.summary().is_empty(), "R18.5 the F7 test tiers add no worn stats")
	Game.gear_tier = Game.WORN_GEAR

	await _check_phoenix()
	await _check_windows()
	print("GEAR DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check_mastery() -> void:
	match c.class_id:
		&"stormcaller":
			wear({})
			dummy.apply_soaked(20.0)
			var before := hit()
			wear({"Mastery": 500.0})
			check(hit() > before * 1.05, "R18.3 Stormcaller Mastery: lightning on Soaked enemies")
			dummy.auras.remove(&"soaked")
		_:
			wear({})
			p.health = p.max_health * 0.1
			var before := c.heal_unit(p, 100.0, false, false)
			wear({"Mastery": 500.0})
			p.health = p.max_health * 0.1
			check(c.heal_unit(p, 100.0, false, false) > before * 1.05, "R18.3 %s Mastery: stronger heals" % c.class_title)
	p.health = p.max_health


func _check_phoenix() -> void:
	var a := AbilityData.new()
	a.on_gcd = true
	p.auras.remove(&"soaked")
	wear({}, bargain("twisted"))
	p.health = p.max_health
	for n in 6:
		c.ability_used.emit(a)
	check(is_equal_approx(p.auras.value(VowEffects.BURNING), 6.0), "R21.1 every cast adds a stack of Burning")
	var before := p.health
	await wait(1.0)
	check(p.health < before and p.auras.value(VowEffects.BURNING) < 6.0, "R21.1 Burning hurts and fades")
	p.apply_soaked(5.0)
	c.ability_used.emit(a)
	check(not p.auras.has(VowEffects.BURNING), "R21.1 D25 water puts it out, and it can't start again while Soaked")
	p.auras.remove(&"soaked")

	wear({"Crit": 100000.0}, bargain("blessed"))
	hit()
	var first := p.auras.value(VowEffects.EMBER)
	for n in 20:
		hit()
	check(first > 0.0 and is_equal_approx(p.auras.value(VowEffects.EMBER), p.gear.tuning.ember_max), "R21.2 crits stoke the ember up to its cap")

	# Rebirth: no window, no rescue. Then window and Burning together.
	wear({}, bargain("mythic"))
	VowEffects.rebirth_ready_at = 0.0
	var opened := false
	for n in 2000:
		c.ability_used.emit(a)
		if p.auras.has(VowEffects.WINDOW):
			opened = true
			break
	check(opened and p.auras.has(VowEffects.BURNING), "R21.3 a cast opens the window and sets you Burning")
	var deaths := [0]
	p.died.connect(func() -> void: deaths[0] += 1)
	if c.is_slotted(&"unquiet_rest"):
		c.cooldowns.start(&"unquiet_rest", 100.0)
	p.take_damage(1000000.0, &"physical", "test")
	check(not p.is_dead and deaths[0] == 0 and p.health == p.max_health and p.auras.has(VowEffects.REBORN), "R14.1 R21.3 Rebirth: full health, and nobody saw a death")
	check(VowEffects.rebirth_ready_at > Game.time + 800.0 and not p.auras.has(VowEffects.WINDOW), "R21.3 once every 15 minutes")
	p.auras.apply(VowEffects.BURNING, INF, 3.0)
	p.take_damage(1000000.0, &"physical", "test")
	check(p.is_dead, "R21.3 without the window you die")
	p.respawn()


func _check_windows() -> void:
	var hud: Hud = get_tree().current_scene.hud
	var haste := {"runes": [{"rune": "Haste", "value": 80.0}], "enchant": "Enchant Head: Stormbrand Crown"}
	wear({"Crit": 41.0, "Mastery": 47.0}, haste)
	Game.bag.items.clear()
	Game.bag.add(GearItem.create("Drowned Jarl's Helm", "Head", "Purple", 110, {"Crit": 1, "Haste": 1}, RandomNumberGenerator.new()))
	Game.bag.add({"kind": "material", "name": "Rune stone: Fire", "count": 1})
	hud._bag.visible = true
	hud._refresh_bag()
	check(hud._bag_text.text.contains("+47 Mastery: +") and hud._bag_text.text.contains("-47 Mastery"), "R22 the bag shows stats and what a swap changes")
	await wait(0.2)
	await shot("gear_bag")
	hud._bag.visible = false
	hud.open_carving_bench()
	await wait(0.2)
	hud.carving_panel._pick_worn("Head")
	hud.carving_panel._pick_rune("Fire")
	hud.carving_panel._carve()
	check(RuneFusion.is_maxed(Game.equipment.item_in("Head")) and p.gear.element("Fire") > 0.0, "R22.3 a vow sworn on worn gear counts at once")
	await shot("gear_carving")
	hud.carving_panel.close()


## Saves a picture when there is a screen (--out=folder).
func shot(pic: String) -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, pic])

extends Node
## The four-spell trial (specs/four-spells) in the Training Yard:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=four_spells --class=stormcaller --four-spells
## Add --compare to print damage per second of this bar. Run it again without --four-spells to
## get the twelve-key bar, played by the same bot, to hold it against.
## Add --out=/tmp/four to save a picture of the bar and the ability screen (needs a window).

var failures := 0
var p: Player
var c: ClassCombat
var d: EnemyBase


func _ready() -> void:
	# Nothing is drawn while waiting for the pictures; that needs --fixed-fps to keep the clock steady.
	if "--out=" in " ".join(OS.get_cmdline_user_args()):
		RenderingServer.render_loop_enabled = false
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(cond: bool, what: String) -> void:
	print("  ok   " if cond else "  FAIL ", what)
	if not cond:
		failures += 1


func run() -> void:
	await wait(0.8)
	_find()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			await _pictures(arg.trim_prefix("--out="))
			get_tree().quit()
			return
	if "--compare" in OS.get_cmdline_user_args():
		await _compare()
	else:
		await _rules()
	print("FOUR SPELLS DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _find() -> void:
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	d = null
	for e in p.targeting.alive_enemies():
		if e.spawn_position.distance_to(Vector3(-22, 0, -10)) < 1.0:
			d = e


func _stand(gap: float) -> void:
	p.global_position = d.global_position + Vector3(0, 0.1, gap)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.15
	p.rotation.y = 0.0
	await wait(0.6)


func _hold(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * 0.5
	event.global_position = event.position
	Input.parse_input_event(event)


func _rules() -> void:
	check(FourSpells.on, "the trial is on")
	var filled: Array[int] = []
	for i in Loadout.SLOT_COUNT:
		if c.abilities[i] != null:
			filled.append(i)
	check(filled == FourSpells.OPEN, "FS2 %s starts with four spells and a movement ability" % c.class_title)
	check(c.abilities[FourSpells.MOVE_SLOT].slot_kind == "movement", "FS2 Shift moves you")
	var hud := get_tree().current_scene.find_children("*", "Hud", true, false)[0] as Hud
	var shown := 0
	for s in hud._slots:
		shown += 1 if (s["panel"] as Control).visible else 0
	check(shown == 5, "FS2 the bar shows five keys")
	var spell := hud._slots[0]["panel"] as Control
	var move := hud._slots[FourSpells.MOVE_SLOT]["panel"] as Control
	check(is_equal_approx(move.position.y + move.size.y, spell.position.y + spell.size.y), "FS2 the movement key stands beside the spells")

	# FS4: three weapon hits build something, with no spell used.
	await _stand(2.4 if c.class_id in [&"barrow_knight", &"wreck_captain"] else 6.0)
	check(p.targeting.aimed_enemy() == d, "the reticle is on the dummy")
	_hold(true)
	await wait(2.6)
	_hold(false)
	check(p.basic.beats >= 3, "three weapon hits landed")
	match c.class_id:
		&"wreck_captain":
			check(c.resource_value() >= 1.0 and (c as WreckCaptainCombat).crew == 1, "FS4 the third cut loads Shot and calls a sailor")
		&"grief_binder":
			check(d.auras.has((c as GriefBinderCombat).malice), "FS4 the third thread curses")
		&"stormcaller":
			check(_charges().lightning >= 1 and c.slate.is_empty(), "FS4 the third spark leaves a lightning charge")
		&"ogham_seer":
			var list := (c as SaplingsSeerCombat).grove.list
			check(list.size() == 4 and not list[3].own and list[3].host == d and c.slate.is_empty(), "FS15 the third hit grows a sapling on what it hits")
		_:
			check(c.slate.runes.size() == 1, "FS4 the third hit swears a vow")

	await _hard_hit()
	if c is StormChargesCombat:
		await _storm()
	elif c is SaplingsSeerCombat:
		await _saplings()

	# FS5: what you press comes back sooner.
	var a := c.abilities[FourSpells.MOVE_SLOT]
	if a.id != &"deathless_charge":
		c.cooldowns.reset_all()
		check(c.try_use(FourSpells.MOVE_SLOT), "the movement ability works")
		check(is_equal_approx(c.cooldowns.total(a.id), a.cooldown * FourSpells.tuning().cooldown_scale), "FS5 shorter cooldown")
	await wait(1.0)

	# FS1: the stone goes back to the normal bar, with nothing lost, and into the trial again.
	var stone := get_tree().current_scene.get_node("FourSpellsStone") as FourSpellsStone
	stone.interact(p)
	await wait(1.2)
	_find()
	check(not FourSpells.on and c.loadout.slots == c.class_data.default_loadout, "FS1 the stone brings the normal bar back")
	(get_tree().current_scene.get_node("FourSpellsStone") as FourSpellsStone).interact(p)
	await wait(1.2)
	_find()
	check(FourSpells.on and c.loadout.slots == FourSpells.starter(c.class_id).slots, "FS1 and back into the trial")


func _right_click() -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.position = get_viewport().get_visible_rect().size * 0.5
		event.global_position = event.position
		Input.parse_input_event(event)
	await wait(0.1)


## FS13: right click stops a cast, for every class.
func _hard_hit() -> void:
	var id := FourSpells.tuning().hard_hit.id
	var health := d.health
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await _right_click()
	check(not d.is_casting() and d.health < health, "FS13 right click hurts and stops the cast")
	check(c.cooldowns.remaining(id) > 1.0 and not p.mouselook, "FS13 it needs time to come back, and doesn't grab the camera")
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await _right_click()
	check(d.is_casting(), "FS13 not twice in a row")
	c.cooldowns.reset_all()
	d.start_cast("Test", 5.0, false, func() -> void: pass)
	await _right_click()
	check(d.is_casting(), "FS13 some casts can't be stopped")
	d.cancel_cast()
	c.cooldowns.reset_all()
	p.camera_pitch = 1.2
	await wait(0.3)
	await _right_click()
	check(c.cooldowns.remaining(id) <= 0.0, "FS13 a miss costs nothing")
	p.camera_pitch = -0.15
	await wait(0.3)


func _charges() -> StormCharges:
	return (c as StormChargesCombat).charges_on(d)


## Casts any spell of the pool on the dummy, with everything ready.
func _cast(id: StringName, seconds: float = 0.2) -> void:
	c.cooldowns.reset_all()
	c._set_resource(c.resource_max())
	c._execute(c.ability(id), d)
	await wait(seconds)


## FS7 to FS12: the Stormcaller's charges.
func _storm() -> void:
	var s := c as StormChargesCombat
	var near := c.enemies_within(d.global_position, 20.0).filter(func(e: EnemyBase) -> bool: return e != d)
	var friend := near[0] as EnemyBase
	# Dummies walk back to their post, so move the post.
	var home := friend.spawn_position
	friend.spawn_position = d.global_position + Vector3(3, 0, 0)
	friend.global_position = friend.spawn_position
	var dealt := [0.0]
	var count := func(h: HitInfo, t: EnemyBase) -> void: dealt[0] += h.amount if t == d else 0.0
	c.dealt_damage.connect(count)
	s._forget(d)
	d.auras.clear()
	await _cast(&"lightning_bolt")
	check(_charges().lightning == 2 and not d.is_soaked(), "FS7 a Bolt puts on 2 lightning")
	await _cast(&"drench")
	check(_charges().water == 2 and d.is_soaked(), "FS7 Drench adds 2 water to an enemy with lightning, and it is Soaked")
	var ring := d.find_children("*", "ChargeRing", true, false)[0] as ChargeRing
	check(ring.shown() == Vector2i(2, 2), "FS7 the charges circle it")
	dealt[0] = 0.0
	await _cast(&"call_the_thunderhead")
	var at_two: float = dealt[0]
	check(_charges().total() == 0 and not d.is_soaked(), "FS8 Thunderhead uses them all, and it is dry")
	check(is_equal_approx(p.auras.value(&"storm_rush"), 2 * s.ct.speed_per_water) and p.slow_multiplier() > 1.05, "FS9 water made you faster")
	dealt[0] = 0.0
	await _cast(&"call_the_thunderhead")
	check(dealt[0] > 0.0 and dealt[0] < at_two, "FS8 it works with no charges too, for less")
	# A full enemy.
	s.static_stacks = 0
	for i in 4:
		s.static_stacks = 0
		await _cast(&"lightning_bolt")
	check(_charges().lightning == 6 and s.static_stacks >= 2, "FS7 six is the most, and the rest fills Static")
	check(s.slot_highlighted(c.ability(&"call_the_thunderhead")), "FS8 the spender lights up")
	var before := friend.health
	dealt[0] = 0.0
	await _cast(&"call_the_thunderhead")
	check(dealt[0] > at_two * 1.8 and friend.health < before, "FS8 six hit much harder, and everyone near is struck")
	# A water spear.
	for i in 3:
		await _cast(&"brine_lance")
	await _cast(&"skyspear", 0.6)
	check(_charges().total() == 0 and d.global_position.distance_to(d.spawn_position) > 2.0, "FS8 Skyspear uses water, and six carry it along")
	d._pull_remaining = 0.0
	d.global_position = d.spawn_position
	_drain_to(4, 1)
	await _cast(&"skyspear", 0.6)
	check(is_equal_approx(p.auras.value(&"storm_haste"), s.ct.haste_per_lightning) and c.haste() > c.tuning.haste, "FS9 lightning in a water spender makes you cast faster")
	# Hammerfall and Hanging Storm spread half.
	s._forget(friend)
	s.build(d, StormCharges.LIGHTNING, 6)
	await _cast(&"hammerfall")
	check(s.charges_on(friend).lightning == 3 and friend.auras.has(&"stunned"), "FS11 Hammerfall leaves half on its neighbour, and six stun it")
	s._forget(friend)
	s.build(d, StormCharges.LIGHTNING, 4)
	await _cast(&"hanging_storm", 8.5)
	check(s.charges_on(friend).total() == 2 and _charges().total() == 2, "FS11 the cloud drips half onto its neighbour")
	# Storm Mantle.
	s._forget(friend)
	s._forget(d)
	p.auras.remove(&"rune_shield")
	s.build(d, StormCharges.WATER, 2)
	s.build(d, StormCharges.LIGHTNING, 4)
	await _cast(&"storm_mantle")
	check(s.mantle_answers == 4 and p.shield_total() > 0.0 and s.ignores_knockback() and _charges().total() == 0, "FS12 the mantle takes them in: a shield, four answers, and no knockback")
	dealt[0] = 0.0
	p.global_position = d.global_position + Vector3(0, 0.1, 4)
	await wait(0.1)
	p.take_damage(50.0, &"physical", "Test")
	await wait(0.1)
	check(s.mantle_answers == 3 and dealt[0] > 0.0, "FS12 a hit on you is answered with lightning")
	# Water spells for a pack, and the trail.
	s._forget(d)
	p.auras.remove(&"storm_mantle")
	await _stand(6.0)
	await _cast(&"tidal_surge")
	check(_charges().water == 1 and s.charges_on(friend).water == 1, "FS7 Tidal Surge wets everyone it hits")
	s.cast_point = d.global_position
	s._forget(d)
	await _cast(&"downpour", 4.6)
	check(_charges().water == 2, "FS7 rain adds one every three seconds")
	for z in s.downpours:
		z.queue_free()
	await wait(0.1)
	# A cast that is stopped gives a charge.
	s._forget(d)
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await _cast(&"thunderclap")
	check(_charges().lightning == 1 and not d.is_casting(), "FS7 a cast that Thunderclap stops leaves a charge")
	# After a kill.
	s._forget(friend)
	s.orbit.take()
	s.build(friend, StormCharges.LIGHTNING, 4)
	s.build(friend, StormCharges.WATER, 2)
	friend.died.emit(friend)
	check(s.orbit.total() == 3 and s.charges_on(friend).total() == 0, "FS10 three come back after a kill")
	s._forget(d)
	await _cast(&"drench")
	check(s.orbit.total() == 2 and _charges().total() == 2, "FS10 your next spell puts one of them on what it hits")
	# They fade.
	s.orbit.take()
	_drain_to(1, 1)
	(s._on_enemies[d] as StormCharges).left = 0.05
	await wait(0.2)
	check(_charges().total() == 0 and not d.is_soaked(), "FS7 they fade in time")
	c.dealt_damage.disconnect(count)
	friend.spawn_position = home
	friend.global_position = home
	d.cancel_cast()
	c.cooldowns.reset_all()
	await _stand(6.0)


func _drain_to(water: int, lightning: int) -> void:
	var s := c as StormChargesCombat
	s._forget(d)
	s.build(d, StormCharges.WATER, water)
	s.build(d, StormCharges.LIGHTNING, lightning)


func _only(kinds: Array[StringName], host: Node3D = null) -> void:
	var s := c as SaplingsSeerCombat
	s.grove.list.clear()
	s.grove._next = 0.0
	for k in kinds:
		s.grove.grow(k, host)


func _aim(at: Vector3) -> void:
	p.targeting.ground_override = at
	c.cast_point = at


## FS14 to FS20: the Seer's saplings.
func _saplings() -> void:
	var s := c as SaplingsSeerCombat
	var g := s.grove
	var dealt := [0.0]
	var count := func(h: HitInfo, t: EnemyBase) -> void: dealt[0] += h.amount if t == d else 0.0
	c.dealt_damage.connect(count)
	# The sparring partner is always hurt, and would get every heal.
	var partner := get_tree().get_first_node_in_group(&"allies")
	partner.remove_from_group(&"allies")
	await wait(0.3)
	check(s._walkers.size() == g.list.size(), "FS14 every sapling can be seen")
	# They heal, shield, hurt and stop a cast.
	_only([Saplings.BIRCH, Saplings.ROWAN, Saplings.HAWTHORN, Saplings.WILLOW])
	p.health = p.max_health * 0.3
	var hurt := p.health
	d.auras.clear()
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	dealt[0] = 0.0
	await _cast(&"menhir_shot")
	check(g.list.size() == 2 and g.list[0].kind == Saplings.HAWTHORN and p.health > hurt and p.auras.has(&"rune_shield"), "FS18 the two oldest ride the stone: a Birch heals, a Rowan shields")
	check(d.is_casting(), "FS18 the Willow is still with you")
	await _cast(&"menhir_shot")
	check(g.list.is_empty() and not d.is_casting() and d.auras.has(&"weakened"), "FS16 the Willow stops the cast and weakens")
	# A circle heals, and Shatter sets off what is inside.
	_only([Saplings.BIRCH])
	_aim(p.global_position + Vector3(0, 0, -2))
	hurt = p.health
	await _cast(&"seed_pebble", 1.3)
	check(s.raised.size() == 1 and g.count(Saplings.BIRCH) == 2 and p.health > hurt, "FS17 the circle heals and grows a Birch")
	check(s.slot_highlighted(c.ability(&"cairn_burst")), "FS17 Shatter lights up")
	hurt = p.health
	await _cast(&"cairn_burst")
	check(s.raised.is_empty() and g.list.is_empty() and p.health > hurt + s.gt.break_heal, "FS17 Shatter breaks it, and every sapling near acts")
	c.cooldowns.reset_all()
	check(c._check_use(c.ability(&"cairn_burst"), d) != "", "FS17 with nothing raised it says so")
	# At most three, and a fourth replaces the oldest.
	for i in 4:
		_aim(p.global_position + Vector3(i * 2.0 - 3.0, 0, 3))
		await _cast(&"raise_ogham_stone" if i % 2 == 1 else &"seed_pebble", 0.1)
	check(s.raised.size() == 3 and s.raised[0].what == SaplingsSeerCombat.PILLAR, "FS17 three stand at most, the oldest goes")
	s._clear_world()
	await wait(0.1)
	# Thorns on an enemy.
	_only([])
	await _stand(6.0)
	dealt[0] = 0.0
	await _cast(&"thorn_sling")
	check(g.list.size() == 1 and g.list[0].host == d and dealt[0] > 0.0, "FS15 Thorn Cone leaves a Hawthorn on the enemy")
	dealt[0] = 0.0
	await wait(1.6)
	check(dealt[0] > 0.0, "FS16 it scratches")
	await _cast(&"rootbind")
	check(d.auras.has(&"rooted") and not g.list.is_empty(), "FS16 Rootbind holds it, and the Hawthorn stays")
	# The Willow is planned ahead.
	_only([Saplings.WILLOW], d)
	d.auras.clear()
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await _cast(&"stones_silence")
	check(not d.is_casting() and g.list.is_empty() and d.auras.has(&"stunned"), "FS16 Stone's Silence uses the Willow on that enemy")
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await _cast(&"stones_silence")
	check(not d.is_casting(), "FS16 and it stops a cast without one too")
	# Hooves.
	_only([Saplings.HAWTHORN, Saplings.HAWTHORN, Saplings.BIRCH, Saplings.BIRCH])
	p.targeting.ground_override = null
	await _stand(3.0)
	dealt[0] = 0.0
	await _cast(&"thornquake")
	check(g.list.size() == 1 and dealt[0] > 0.0, "FS19 a stomp sets off three")
	_only([])
	await _cast(&"root_sweep")
	check(g.count(Saplings.WILLOW) == 1 and d.auras.has(&"slowed"), "FS19 Spring Stomp slows and grows a Willow")
	# Antlers into a pillar.
	await _stand(8.0)
	d.auras.clear()
	_only([Saplings.WILLOW], d)
	_aim(d.global_position + p.facing() * 3.5)
	await _cast(&"raise_ogham_stone", 0.1)
	dealt[0] = 0.0
	await _cast(&"blackthorn_staff", 0.9)
	check(d.auras.has(&"stunned") and dealt[0] > 0.0 and g.count(Saplings.HAWTHORN) == 1 and d.auras.has(&"weakened"), "FS19 a rush into a pillar stuns, and the sapling acts")
	check(p.global_position.distance_to(d.global_position) < 6.0, "FS19 you went with it")
	s._clear_world()
	p.targeting.ground_override = null
	d._pull_remaining = 0.0
	d.global_position = d.spawn_position
	# The Oathtree.
	_only([Saplings.BIRCH, Saplings.BIRCH])
	c.cooldowns.reset_all()
	check(c._check_use(c.ability(&"walking_grove"), d) != "", "FS18 two saplings are not a treant")
	_only([Saplings.BIRCH, Saplings.BIRCH, Saplings.ROWAN, Saplings.ROWAN, Saplings.WILLOW])
	await _stand(6.0)
	p.health = p.max_health * 0.4
	hurt = p.health
	d.health = d.max_health * 0.9
	await _cast(&"walking_grove")
	check(g.list.is_empty() and is_instance_valid(s.treant), "FS18 five become an Oathtree")
	dealt[0] = 0.0
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	await wait(2.5)
	check(not d.is_casting() and s.treant.interrupts == 1 and dealt[0] > 0.0, "FS18 it stops a cast and hurts")
	check(p.health > hurt, "FS18 it heals who is hurt the most")
	s.treant.left = 0.1
	await wait(1.0)
	check(not is_instance_valid(s.treant), "FS18 it goes in time")
	# Your own three come back.
	_only([])
	await wait(s.gt.return_seconds * 3 + 0.5)
	check(g.list.size() == 3 and g.list.all(func(x: Saplings.Sapling) -> bool: return x.own), "FS14 your own three grow back")
	# Everything else in her pool runs.
	for f in c.class_data.pool:
		var a := c.ability(StringName(f))
		if a.slot_kind != "passive":
			_only([Saplings.BIRCH, Saplings.HAWTHORN])
			_aim(d.global_position)
			await _cast(a.id, 0.05)
	p.targeting.ground_override = null
	check(c.slate.is_empty(), "FS14 no spell of hers leaves a vow")
	partner.add_to_group(&"allies")
	c.dealt_damage.disconnect(count)
	s._clear_world()
	c.cooldowns.reset_all()
	await wait(1.0)
	d.cancel_cast()
	d._pull_remaining = 0.0
	d.global_position = d.spawn_position
	await _stand(6.0)


## The same bot for both bars: hold the weapon down and press whatever hurts and is ready,
## spenders only with a full Tally. Nobody hits back, so this measures damage only.
func _compare() -> void:
	var total := [0.0]
	c.dealt_damage.connect(func(h: HitInfo, _t: EnemyBase) -> void: total[0] += h.amount)
	await _stand(2.4 if c.class_id in [&"barrow_knight", &"wreck_captain"] else 6.0)
	_hold(true)
	var presses := 0
	var seconds := 40.0
	var until := Game.time + seconds
	while Game.time < until:
		for i in Loadout.SLOT_COUNT:
			var a := c.abilities[i]
			if a == null or a.slot_kind in ["movement", "guard", "interrupt", "role"]:
				continue
			if a.is_spender() and c.slate.runes.size() < RuneSlate.SIZE and not c is StormChargesCombat and not c is SaplingsSeerCombat and not c.rune_types.is_empty():
				continue
			if a.is_spender() and c is StormChargesCombat and not _charges().is_full():
				continue
			# Saves up for the Oathtree, and breaks things while that is away.
			if a.is_spender() and c is SaplingsSeerCombat and (not c.slot_highlighted(a) or (a.id == &"cairn_burst" and c.cooldowns.remaining(&"walking_grove") < 6.0)):
				continue
			if c.casting != null or not c.cooldowns.is_ready(a.id, a.on_gcd) or not c.can_afford(a):
				continue
			if c.try_use(i):
				presses += 1
				break
		await wait(0.1)
	_hold(false)
	print("COMPARE %s %s: %d damage a second, %d presses in %d s, resource left %d" % [c.class_id,
		"four" if FourSpells.on else "twelve", int(total[0] / seconds), presses, int(seconds), int(c.resource_value())])


func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await _stand(6.0)
	if c is StormChargesCombat:
		_drain_to(2, 4)
		(c as StormChargesCombat).orbit.add(StormCharges.LIGHTNING, 2, 30.0)
		d.start_cast("Test", 30.0, true, func() -> void: pass)
		await wait(0.2)
	if c is SaplingsSeerCombat:
		var s := c as SaplingsSeerCombat
		for k in Saplings.KINDS:
			s.grove.grow(k)
		s.grove.list[0].host = d
		s.grove.list[1].host = null
		_aim(d.global_position + Vector3(-2.5, 0, 1.0))
		await _cast(&"seed_pebble", 0.1)
		_aim(d.global_position + Vector3(3, 0, 0))
		await _cast(&"raise_ogham_stone", 0.1)
		p.targeting.ground_override = null
		var kept := s.grove.list.duplicate()
		s._oathtree(c.ability(&"walking_grove"))
		s.grove.list.assign(kept)
		for x in s.grove.list:
			x.host = null
		s.grove.list[0].host = d
		await wait(2.2)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/bar.png")
	var hud := get_tree().current_scene.find_children("*", "Hud", true, false)[0] as Hud
	hud.loadout_screen.toggle()
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/screen.png")
	hud.loadout_screen.toggle()

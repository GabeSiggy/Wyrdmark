extends Node
## Checks the last batch of pool abilities and their combos (build-discovery BT10, B22 to B39)
## in the Training Yard, plus a screenshot of the stacked action bars when run with a window.
## Run once per class:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=bt10 --class=stormcaller
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=bt10 --class=barrow_knight
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=bt10 --class=ogham_seer

var failures: int = 0
var hits: Array[HitInfo] = []
var p: Player
var c: ClassCombat


func _ready() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Saves a picture of the HUD (two stacked action bars) when run with a window.
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	get_viewport().get_texture().get_image().save_png("user://screenshots/%s.png" % name)
	print("screenshot ", name)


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
	print("class ", c.class_id)
	c.dealt_damage.connect(func(h: HitInfo, _t: EnemyBase) -> void: hits.append(h))
	p.global_position = Vector3(0, 0.3, -2)
	_face(Vector3(0, 0, -6))
	await wait(0.3)
	await shot("action_bars_%s" % c.class_id)
	_check_bars()
	match c.class_id:
		&"stormcaller":
			await _stormcaller()
		&"barrow_knight":
			await _knight()
		&"ogham_seer":
			await _seer()
	Game.debug_god_mode = false
	print("BT10 DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- helpers

## B50: two stacked rows, movement as a small icon left of the bottom row.
func _check_bars() -> void:
	var hud: Hud = get_tree().current_scene.hud
	var one := hud._slots[0]["panel"] as Control
	var six := hud._slots[5]["panel"] as Control
	var q := hud._slots[6]["panel"] as Control
	var move := hud._slots[Hud.MOVEMENT_SLOT]["panel"] as Control
	check(is_equal_approx(one.position.y, six.position.y) and q.position.y < one.position.y, "B50 keys 1-6 are the bottom row, Q starts the row above")
	check(move.size.x < one.size.x and move.position.x < one.position.x, "B50 movement is a small icon left of the bar")

func _face(at: Vector3) -> void:
	var to := at - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	p.rotation.y = p.camera_yaw


func _dummy_at(at: Vector3) -> EnemyBase:
	var best: EnemyBase = null
	for e in p.targeting.alive_enemies():
		if best == null or e.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = e
	return best


func _pack() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for e in p.targeting.alive_enemies():
		if e.global_position.distance_to(Vector3(0, 0, -8)) < 6.0:
			list.append(e)
	return list


func _use(id: StringName, target: EnemyBase = null) -> void:
	c.cooldowns.reset_all()
	c.casting = null
	c._set_resource(c.resource_max())
	c._execute(c.ability(id), target)


func _named(name: String) -> int:
	var n := 0
	for h in hits:
		if h.ability_name == name:
			n += 1
	return n


# ---------------------------------------------------------------- Stormcaller

func _stormcaller() -> void:
	var s := c as StormcallerCombat
	var d0 := _dummy_at(Vector3(0, 0, -6))
	var lone := _dummy_at(Vector3(-22, 0, -10))
	for e in _pack():
		e.apply_soaked(30.0)
	# B22 Waterspout: lifted, held, and lightning on it always crits.
	_use(&"waterspout", d0)
	check(d0.auras.has(&"lifted") and d0.auras.has(&"stunned"), "B22 Waterspout lifts and holds trash")
	hits.clear()
	for i in 5:
		s.lightning_hit(d0, 100.0, 0, s.ability(&"lightning_bolt"), p.hand_position())
	var all_crit := true
	for h in hits:
		all_crit = all_crit and h.is_crit
	check(hits.size() == 5 and all_crit, "B22 lightning on a lifted enemy always crits")
	await wait(3.2)
	# B23 Brine Lance strips one listed buff and Soaks.
	d0.auras.apply(&"warded", 20.0)
	d0.auras.remove(&"soaked")
	_use(&"brine_lance", d0)
	check(not d0.auras.has(&"warded"), "B23 Brine Lance strips Warded")
	check(d0.is_soaked(), "B23 Brine Lance Soaks")
	# B24, B25 Undertow, Riptide reset, Undertow + Breaker.
	for e in _pack():
		e.apply_soaked(30.0)
	s.cast_point = d0.global_position
	_use(&"downpour")
	s.cooldowns.start(&"downpour", 20.0)
	c._set_resource(c.resource_max())
	c._execute(c.ability(&"undertow"), d0)
	var slowed := 0
	for e in _pack():
		if e.auras.has(&"slowed") and e.auras.has(&"undertow_pulled"):
			slowed += 1
	check(slowed >= 3, "B24 Undertow slows the Soaked enemies near the target (%d)" % slowed)
	check(s.cooldowns.remaining(&"downpour") <= 20.0 - s.lt.riptide_reset_seconds, "B25 Riptide reset: Downpour comes back sooner")
	await wait(0.8)
	p.global_position = d0.global_position + Vector3(0, 0.3, 3)
	_use(&"breaker")
	var pulled := d0
	check(pulled.auras.remaining(&"soaked") > s.tuning.soaked_duration * 1.5, "B26 Breaker Soaks Undertow's enemies twice as long")
	# B27 Fog Bank: enemies lose track of you, you move faster.
	p.global_position = Vector3(0, 0.3, -2)
	await wait(0.3)
	d0.threat.add(p, 1000.0)
	d0.in_combat = true
	check(d0.attack_target() == p, "B27 before Fog Bank the dummy targets you")
	_use(&"fog_bank")
	check(d0.attack_target() != p, "B27 inside Fog Bank enemies lose track of you")
	check(is_equal_approx(p.slow_multiplier(), s.lt.fog_bank_speed), "B27 Fog Bank moves you 30% faster")
	p.auras.remove(&"fog_bank")
	check(d0.attack_target() == p, "B27 after the fog the dummy finds you again")
	# B28 Thunderbird Form.
	_use(&"thunderbird_form")
	check(s.castable_while_moving(s.ability(&"call_the_thunderhead")), "B28 Thunderbird Form: any spell can be cast on the move")
	s.slate.clear()
	_use(&"static_arc", d0)
	check(s.slate.count(&"spark") == 2, "B28 a lightning ability carves a free extra Spark")
	p.auras.remove(&"thunderbird_form")
	# B29 Eye of the storm: Maelstrom + Overloaded Bolt.
	for e in _pack():
		e.apply_soaked(30.0)
	hits.clear()
	p.auras.apply(&"maelstrom", 10.0)
	s.static_stacks = s.lt.static_max_stacks
	_use(&"lightning_bolt", d0)
	check(_named("Eye of the storm") > 0, "B29 Eye of the storm: chains hit twice (%d)" % _named("Eye of the storm"))
	p.auras.remove(&"maelstrom")
	# B30 Grounded: Bolt on an enemy in Electrified Water hits everyone in the puddle.
	await wait(0.5)
	s._electrified_water(s.ability(&"call_the_thunderhead"), Vector3(0, 0, -8))
	hits.clear()
	_use(&"lightning_bolt", d0)
	check(_named("Grounded") >= 2, "B30 Grounded: the Bolt hits every enemy in the puddle (%d)" % _named("Grounded"))
	# B31 Live wire: Static Arc on a fresh Riptide trail electrifies it.
	var before := s.puddles.size()
	s.riptide_trail = {"start": Vector3(0, 0, -3), "end": Vector3(0, 0, -9), "time": s.now()}
	_use(&"static_arc", d0)
	check(s.puddles.size() > before + 1, "B31 Live wire: the Riptide trail becomes Electrified Water")
	s.riptide_trail = {"start": Vector3(0, 0, -3), "end": Vector3(0, 0, -9), "time": s.now() - 60.0}
	before = s.puddles.size()
	_use(&"static_arc", d0)
	check(s.puddles.size() == before, "B31 an old trail does nothing")
	# B32 Ball Lightning: zaps Soaked only, but everyone inside Downpour (Storm cell).
	await wait(8.5)
	lone.auras.remove(&"soaked")
	hits.clear()
	p.global_position = Vector3(-20, 0.3, -4)
	await wait(0.2)
	_use(&"ball_lightning", lone)
	await wait(2.3)
	check(_named("Ball Lightning") == 0, "B32 Ball Lightning leaves a dry enemy alone")
	lone.apply_soaked(30.0)
	await wait(1.2)
	check(_named("Ball Lightning") > 0, "B32 Ball Lightning zaps a Soaked enemy near it")
	lone.auras.remove(&"soaked")
	s.cast_point = lone.global_position
	_use(&"downpour")
	lone.auras.remove(&"soaked")
	hits.clear()
	var orb := BallLightning.new()
	orb.combat = s
	orb.ability = s.ability(&"ball_lightning")
	orb.target = lone
	add_child(orb)
	orb.global_position = lone.center()
	check(orb.zap_targets().has(lone), "B32 Storm cell: inside Downpour the orb zaps every enemy in the rain")
	orb.queue_free()
	p.global_position = Vector3(0, 0.3, -2)


# ---------------------------------------------------------------- Barrow Knight

func _knight() -> void:
	var k := c as BarrowKnightCombat
	var d0 := _dummy_at(Vector3(0, 0, -6))
	# B33 Grave Bargain + Blood price.
	p.health = p.max_health
	k.grit = 0.0
	var toll_before := k.damage_taken_recently()
	_use(&"grave_bargain")
	check(is_equal_approx(p.health, p.max_health * (1.0 - k.lt.bargain_health_fraction)), "B33 Grave Bargain pays 20% of current health")
	check(k.grit >= k.lt.bargain_grit - 0.01, "B33 Grave Bargain gives 30 Grit")
	check(k.damage_taken_recently() >= toll_before + p.max_health * k.lt.bargain_health_fraction - 1.0, "B33 Blood price: the payment counts for Death's Toll")
	# B34 Shroud of the Barrow: magic only, absorbed damage becomes Grit.
	p.health = p.max_health
	k.grit = 0.0
	_use(&"shroud_of_the_barrow")
	p.take_damage(500.0, &"shadow", "Test")
	check(is_equal_approx(p.health, p.max_health), "B34 Shroud soaks magic damage")
	check(k.grit > 0.0, "B34 absorbed damage becomes Grit")
	p.take_damage(500.0, &"physical", "Test")
	check(p.health < p.max_health, "B34 Shroud does not soak physical damage")
	p.auras.remove(&"barrow_shroud")
	p.health = p.max_health
	# B35 Hungering Blade.
	p.global_position = d0.global_position + Vector3(0, 0.3, 2.0)
	_face(d0.global_position)
	await wait(0.2)
	_use(&"hungering_blade")
	c._execute(c.ability(&"leeching_strike"), d0)
	check(k.cooldowns.remaining(&"leeching_strike") <= 0.0, "B35 Hungering Blade: Leeching Strike has no cooldown")
	check(k._blood_multiplier() >= k.lt.hungering_blood_multiplier, "B35 Hungering Blade doubles Blood healing")
	p.auras.remove(&"hungering_blade")
	# B36 Wight's Grasp + Grave pit.
	k.cast_point = d0.global_position
	_use(&"rot_field")
	k.slate.clear()
	k.grit = 0.0
	_use(&"wights_grasp")
	check(d0.auras.has(&"rooted"), "B36 Wight's Grasp roots enemies near you")
	check(k.grit >= k.lt.grasp_grit_per_enemy, "B36 Wight's Grasp gives Grit per enemy")
	check(k.slate.count(&"grave") == 1, "B36 Grave pit: a free Grave rune")
	# B37 Raise Thrall.
	_use(&"raise_thrall")
	check(k.thrall != null and is_instance_valid(k.thrall) and k.thrall.is_in_group(&"party"), "B37 Raise Thrall brings a thrall into the party")
	check(k.thrall.data.role == &"tank", "B37 the thrall is a taunting tank")
	# B38 Open the wound.
	_use(&"marrow_rend", d0)
	check(d0.has_dot(&"marrow_rend"), "B38 Marrow Rend bleeds")
	k.slate.clear()
	k.slate.carve(&"grave")
	k.slate.carve(&"bone")
	k.slate.carve(&"bone")
	hits.clear()
	_use(&"barrow_verdict", d0)
	check(not d0.has_dot(&"marrow_rend") and _named("Open the wound") == 1, "B38 Open the wound: the bleed lands at once")
	# B39 King's verdict.
	p.auras.apply(&"barrow_crown", 10.0)
	k.slate.clear()
	k.slate.carve(&"grave")
	k.slate.carve(&"bone")
	k.slate.carve(&"blood")
	_use(&"barrow_verdict", d0)
	check(p.auras.has(&"bone_ward") and p.auras.has(&"blood_mend"), "B39 King's verdict: a Weave under the Crown gets every Triad bonus")
	p.auras.remove(&"barrow_crown")
	# B40 Feast in the rot.
	p.health = p.max_health * 0.2
	var h0 := p.health
	k.cast_point = Vector3(-30, 0, 20)
	k._rot_fields.clear()
	_use(&"deaths_toll")
	var plain := p.health - h0
	p.health = p.max_health * 0.2
	k.cast_point = p.global_position
	_use(&"rot_field")
	_use(&"deaths_toll")
	check(p.health - p.max_health * 0.2 > plain + 1.0, "B40 Feast in the rot: Death's Toll heals more in Rot Field")
	p.health = p.max_health


# ---------------------------------------------------------------- Ogham Seer

func _seer() -> void:
	var o := c as OghamSeerCombat
	var d0 := _dummy_at(Vector3(0, 0, -6))
	_face(d0.center())
	# B41 Thorn Sling bleeds.
	_use(&"thorn_sling")
	check(d0.has_dot(&"thorn_sling"), "B41 Thorn Sling bleeds the first enemy hit")
	# B42 Rootbind.
	_use(&"rootbind")
	check(d0.auras.has(&"rooted"), "B42 Rootbind roots the first enemy hit")
	# B43 Hawthorn Hedge + Thicket.
	o.cast_point = Vector3(0, 0, -4)
	_use(&"hawthorn_hedge")
	check(o.hedges.size() == 1, "B43 Hawthorn Hedge stands")
	o.slate.clear()
	for i in 3:
		o.slate.carve(&"hawthorn")
	o.cast_point = Vector3(2, 0, -4)
	_use(&"raise_ogham_stone")
	check(o.hedges[0].time_left > o.ability(&"hawthorn_hedge").buff_duration + 1.0, "B43 Thicket: the hedge stands as long as the stone")
	# B44 Cairn Burst.
	var stone := o._newest_stone()
	_use(&"cairn_burst")
	check(stone.is_queued_for_deletion(), "B44 Cairn Burst shatters the newest stone")
	# B45 Sacred Grove: free Pebbles, Pebble Shot plants a seed, Grind makes Amber Dust.
	_use(&"sacred_grove")
	o.pebbles = 0
	check(o.can_afford(o.ability(&"pebble_shot")), "B45 Sacred Grove: Pebbles cost nothing")
	var seeds_before := o.seeds.size()
	o._execute(o.ability(&"pebble_shot"), null)
	check(o.seeds.size() == seeds_before + 1, "B45 Sacred Grove: Pebble Shot also plants a seed")
	o.dust = 0
	_use(&"grind")
	check(o.amber_dust == 1, "B45 Sacred Grove: Grind makes Amber Dust")
	p.auras.apply(&"grave_chill", 10.0, 1.0)
	_use(&"dust_scatter")
	check(not p.auras.has(&"grave_chill") and o.amber_dust == 0, "B46 Amber Dust removes a harmful effect")
	p.auras.remove(&"sacred_grove")
	# B47 Burst of bloom: an ally in front with a seed blooms at once.
	var ally := PartyBot.from_data(load("res://data/party/mender.tres") as PartyBotData)
	add_child(ally)
	ally.global_position = p.global_position + p.facing() * 3.0
	ally.health = ally.max_health * 0.3
	o.seeds.append({"unit": ally, "left": 4.0, "ability": o.ability(&"seed_pebble")})
	o.dust = o.dust_cap()
	_use(&"dust_scatter")
	var still := false
	for sd in o.seeds:
		still = still or sd["unit"] == ally
	check(not still, "B47 Burst of bloom: Dust Scatter blooms the seed now")
	ally.queue_free()
	await wait(0.1)
	# B48 Stone storm: Gravel Storm from inside your stone.
	o.cast_point = p.global_position
	o.slate.clear()
	o.slate.carve(&"birch")
	_use(&"raise_ogham_stone")
	_face(d0.center())
	hits.clear()
	o._gravel_shot(o.ability(&"gravel_storm"))
	check(_named("Stone storm") == o.lt.stone_storm_split, "B48 Stone storm: each pebble splits in three")
	# B49 Walk the line: needs the Ley Line passive and two stones.
	var l := Loadout.from_list(o.class_data.default_loadout)
	l.slots[Loadout.SLOT_COUNT] = "ley_line"
	o.apply_loadout(l)
	o.slate.clear()
	o.slate.carve(&"birch")
	o.cast_point = Vector3(-10, 0, 4)
	_use(&"raise_ogham_stone")
	o.slate.clear()
	o.slate.carve(&"birch")
	o.cast_point = Vector3(10, 0, 4)
	_use(&"raise_ogham_stone")
	p.global_position = Vector3(-6, 0.3, 4)
	_face(Vector3(10, 0.3, 4))
	await wait(0.2)
	check(not o.ley_pair().is_empty(), "B49 a Ley Line joins the two stones")
	var start := p.global_position
	_use(&"willow_step")
	await wait(0.8)
	var moved := Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length()
	check(moved > o.ability(&"willow_step").dash_distance * 1.5, "B49 Walk the line: Willow Step goes twice as far (%.1fm)" % moved)

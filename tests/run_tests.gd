extends SceneTree
## Unit tests for the pure combat and loot logic. Each test is named after the spec requirement it checks.
## Run from the project folder:
##   godot --headless --path . -s tests/run_tests.gd
## Exit code 0 means every test passed.

var _failures: int = 0
var _count: int = 0


func _initialize() -> void:
	test_c4_carving_fills_slots_and_pushes_out_oldest()
	test_c5_spending_reads_runes_in_order_and_clears()
	test_slate_patterns()
	test_c1_gcd_length_and_floor()
	test_cooldowns_tick()
	test_c8_chain_hits_three_soaked_enemies()
	test_chain_needs_soaked_primary()
	test_chain_respects_radius_and_jump_limit()
	test_auras_expire()
	test_d19_favored_runes_are_more_likely()
	test_loot_recipe_luck()
	test_ability_files_load()
	test_key_bindings()
	test_drop_counts()
	test_social_aggro_view()
	test_aimed_flag()
	test_wave_shelter()
	test_ward_needs_aimed_damage()
	test_arc_to_soaked()
	test_water_douses_fire()
	test_bag()
	test_class_files()
	test_weave_rules()
	test_knight_and_seer_data()
	test_debug_damage_cycle()
	test_z5_weather_cycle()
	test_z7_shelter()
	test_z11_defend()
	test_z12_capture()
	test_z13_z14_champion_and_kill()
	test_z10_chains_and_z17_no_death_fail()
	test_z15_wave_scaling()
	test_z16_tiers_and_rewards()
	test_zone_files()
	print("\n%d checks, %d failed" % [_count, _failures])
	quit(1 if _failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	_count += 1
	if cond:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)


func test_c4_carving_fills_slots_and_pushes_out_oldest() -> void:
	var s := RuneSlate.new()
	s.carve(&"tide")
	s.carve(&"spark")
	check(s.runes == [&"tide", &"spark"], "C4 builders fill the next empty slot")
	s.carve(&"spark")
	s.carve(&"spark")
	check(s.runes == [&"spark", &"spark", &"spark"], "C4 a full Slate pushes out the oldest rune")


func test_c5_spending_reads_runes_in_order_and_clears() -> void:
	var s := RuneSlate.new()
	s.carve(&"tide")
	s.carve(&"spark")
	var spent := s.spend()
	check(spent == [&"tide", &"spark"], "C5 spender reads runes in carve order")
	check(s.is_empty(), "C5 the Slate empties after spending")


func test_slate_patterns() -> void:
	var s := RuneSlate.new()
	for i in 3:
		s.carve(&"spark")
	check(s.pattern() == &"triad", "3 Sparks is a Triad")
	s.carve(&"tide")
	check(s.pattern() == &"weave", "a full mixed Slate is a Weave")
	var s2 := RuneSlate.new()
	s2.carve(&"tide")
	check(s2.pattern() == &"none", "a part-filled Slate has no pattern")


func test_c1_gcd_length_and_floor() -> void:
	check(is_equal_approx(CooldownTracker.gcd_length(1.5, 0.0, 0.75), 1.5), "C1 base GCD is 1.5s")
	check(is_equal_approx(CooldownTracker.gcd_length(1.5, 0.5, 0.75), 1.0), "C1 50% Haste makes it 1.0s")
	check(is_equal_approx(CooldownTracker.gcd_length(1.5, 5.0, 0.75), 0.75), "C1 GCD never drops below 0.75s")


func test_cooldowns_tick() -> void:
	var c := CooldownTracker.new()
	c.start_gcd(1.5)
	c.start(&"surge", 12.0)
	check(not c.is_ready(&"bolt", true), "an on-GCD ability waits for the GCD")
	check(c.is_ready(&"clap", false), "an off-GCD ability ignores the GCD")
	c.tick(1.6)
	check(c.is_ready(&"bolt", true), "GCD ends")
	check(not c.is_ready(&"surge", true), "a 12s cooldown is still running")
	c.tick(11.0)
	check(c.is_ready(&"surge", true), "the 12s cooldown ends")


func test_c8_chain_hits_three_soaked_enemies() -> void:
	var pos: Array[Vector3] = [Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(8, 0, 0)]
	var soaked: Array[bool] = [true, true, true]
	var order := ChainLogic.pick_chain(pos, soaked, 0, 2, 10.0)
	check(order == [0, 1, 2], "C8 lightning on 1 of 3 Soaked enemies chains to the other 2")


func test_chain_needs_soaked_primary() -> void:
	var pos: Array[Vector3] = [Vector3(0, 0, 0), Vector3(4, 0, 0)]
	var soaked: Array[bool] = [false, true]
	check(ChainLogic.pick_chain(pos, soaked, 0, 2, 10.0) == [0], "no chain when the first target is dry")


func test_chain_respects_radius_and_jump_limit() -> void:
	var pos: Array[Vector3] = [Vector3(0, 0, 0), Vector3(15, 0, 0), Vector3(3, 0, 0), Vector3(6, 0, 0), Vector3(9, 0, 0)]
	var soaked: Array[bool] = [true, true, true, true, true]
	var order := ChainLogic.pick_chain(pos, soaked, 0, 2, 10.0)
	check(order == [0, 2, 3], "chain jumps to the nearest Soaked enemy, up to the jump limit")
	var all := ChainLogic.pick_chain(pos, soaked, 0, 99, 10.0)
	check(all.size() == 5, "Maelstrom-style unlimited jumps reach everyone hop by hop")
	var far := ChainLogic.pick_chain([Vector3.ZERO, Vector3(11, 0, 0)] as Array[Vector3], [true, true] as Array[bool], 0, 2, 10.0)
	check(far.size() == 1, "no jump past 10m")


func test_auras_expire() -> void:
	var a := AuraSet.new()
	a.apply(&"soaked", 15.0)
	a.apply(&"seal", INF)
	a.tick(10.0)
	check(a.has(&"soaked") and is_equal_approx(a.remaining(&"soaked"), 5.0), "Soaked counts down")
	var gone := a.tick(6.0)
	check(&"soaked" in gone and not a.has(&"soaked"), "Soaked expires after 15s")
	check(a.has(&"seal"), "endless auras stay")


func test_d19_favored_runes_are_more_likely() -> void:
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := {}
	for i in 6000:
		var r := LootRoller.pick_rune(table, ["Storm", "Frost"], rng)
		counts[r] = counts.get(r, 0) + 1
	check(counts.get("Storm", 0) > counts.get("Earth", 0) * 2, "D19 a boss's favoured rune types drop more often")


func test_loot_recipe_luck() -> void:
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var res := LootRoller.roll(table, "hrafnkel", false, 8, 100, [], rng)
	var text := "\n".join(res["lines"])
	check(text.contains("20.00%"), "100 clears and 8 feats give a 20% recipe chance (dungeon spec example)")
	var owned := LootRoller.roll(table, "hrafnkel", false, 8, 100, ["Enchant Head: Stormbrand Crown"], rng)
	check("\n".join(owned["lines"]).contains("5.00%"), "an owned recipe drops back to the 5% base")


func test_social_aggro_view() -> void:
	var cone := cos(deg_to_rad(45.0))
	var look := Vector3(0, 0, 1)
	check(SocialAggro.can_see(Vector3.ZERO, look, Vector3(0, 0, 15), 18.0, cone), "a pack sees a fight 15m in front of it")
	check(not SocialAggro.can_see(Vector3.ZERO, look, Vector3(0, 0, -10), 18.0, cone), "a pack doesn't see a fight behind it")
	check(not SocialAggro.can_see(Vector3.ZERO, look, Vector3(0, 0, 25), 18.0, cone), "a pack doesn't see a fight 25m away")
	check(not SocialAggro.can_see(Vector3.ZERO, look, Vector3(15, 0, 5), 18.0, cone), "a pack doesn't see a fight off to its side")


func test_water_douses_fire() -> void:
	var a := AuraSet.new()
	a.apply(&"burning", 10.0, 5.0)
	a.apply(&"grave_chill", 10.0)
	var fire: Array[StringName] = [&"burning"]
	check(a.douse(fire) == 1 and not a.has(&"burning") and a.has(&"grave_chill"), "D25 being Soaked removes Burning stacks and nothing else")


func test_arc_to_soaked() -> void:
	var pos: Array[Vector3] = [Vector3.ZERO, Vector3(3, 0, 0), Vector3(6, 0, 0), Vector3(0, 0, 4), Vector3(20, 0, 0)]
	var soaked: Array[bool] = [false, true, true, false, true]
	var hit_all: Array[float] = [0.0, 0.0, 0.0]
	check(ChainLogic.pick_arcs(pos, soaked, 0, 2, 10.0, 0.5, hit_all) == [0, 1, 2], "C8 lightning on a dry target arcs to nearby Soaked enemies, nearest first")
	check(ChainLogic.pick_arcs(pos, soaked, 0, 1, 10.0, 0.5, hit_all) == [0, 1], "C8 arcs stop at the spell's arc count")
	var miss_first: Array[float] = [0.9, 0.1]
	check(ChainLogic.pick_arcs(pos, soaked, 0, 2, 10.0, 0.5, miss_first) == [0, 2], "C8 each arc rolls its own chance")
	check(not 4 in ChainLogic.pick_arcs(pos, soaked, 0, 9, 10.0, 1.0, hit_all), "C8 no arc to a Soaked enemy out of range")
	check(not 3 in ChainLogic.pick_arcs(pos, soaked, 0, 9, 10.0, 1.0, hit_all), "C8 no arc to a dry enemy")


func test_ward_needs_aimed_damage() -> void:
	var aimed := HitInfo.make(500.0, &"water")
	aimed.is_aimed = true
	var targeted := HitInfo.make(500.0, &"lightning")
	var aimed_zero := HitInfo.make(0.0, &"nature")
	aimed_zero.is_aimed = true
	check(aimed.breaks_ward() and not targeted.breaks_ward() and not aimed_zero.breaks_ward(), "only aimed damage breaks a Ward Glyph")


func test_wave_shelter() -> void:
	var boxes: Array[AABB] = [AABB(Vector3(-1.5, 0.4, -0.7), Vector3(3.0, 0.6, 1.4))]
	check(ShelterCheck.stands_on(boxes, Vector3(0, 1.0, 0)), "standing on driftwood shelters you from a wave")
	check(not ShelterCheck.stands_on(boxes, Vector3(0, 0.4, 3)), "standing on the path beside it doesn't")
	check(not ShelterCheck.stands_on(boxes, Vector3(0, 0.4, 0)), "walking into its side doesn't count")


func test_aimed_flag() -> void:
	var surge := load("res://data/abilities/stormcaller/tidal_surge.tres") as AbilityData
	var bolt := load("res://data/abilities/stormcaller/lightning_bolt.tres") as AbilityData
	check(surge.is_aimed() and not bolt.is_aimed(), "Tidal Surge is aimed (forces the action camera); Lightning Bolt is not")


func test_drop_counts() -> void:
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tally := {}
	for size in [1, 2, 3]:
		var counts := {}
		for i in 2000:
			var n := LootRoller.drop_count(table, size, rng)
			counts[n] = counts.get(n, 0) + 1
		tally[size] = counts
	check(tally[1].keys().all(func(k: int) -> bool: return k == 1 or k == 2) and tally[1].get(1, 0) > 1600, "solo: always 1 drop, sometimes 2")
	check(tally[2].keys().all(func(k: int) -> bool: return k == 1 or k == 2) and tally[2].get(2, 0) > 0, "duo: always 1 drop, sometimes 2")
	check(tally[3].keys().all(func(k: int) -> bool: return k == 2 or k == 3) and tally[3].get(3, 0) > 0, "trio: always 2 drops, sometimes 3")


func test_bag() -> void:
	var b := Bag.new()
	b.slots = 3
	check(b.add({"kind": "gear", "name": "Hawser Belt"}), "gear goes in the bag")
	check(b.add({"kind": "material", "name": "Rune Dust", "count": 3}), "materials go in the bag")
	b.add({"kind": "material", "name": "Rune Dust", "count": 2})
	check(b.count_of("Rune Dust") == 5 and b.used() == 2, "materials stack in one slot")
	check(b.add({"kind": "recipe", "name": "Recipe: X"}), "the last slot fills")
	check(not b.add({"kind": "gear", "name": "Wreckwalker Boots"}) and b.used() == 3, "a full bag refuses new items")
	check(b.add({"kind": "material", "name": "Rune Dust", "count": 1}), "a full bag still stacks materials it already holds")
	var copy := Bag.new()
	copy.load_from(b.to_save())
	check(copy.used() == 3 and copy.count_of("Rune Dust") == 6, "the bag saves and loads")
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var res := LootRoller.roll(table, "brannoc", false, 0, 0, [], rng)
	check((res["items"] as Array).size() >= 1, "a boss kill gives at least one item for the bag")
	var found_salt := false
	for i in 50:
		for it: Dictionary in LootRoller.roll(table, "brannoc", false, 0, 0, [], rng)["items"]:
			if it.get("name") == "Drowned Salt":
				found_salt = true
	check(found_salt, "Saltgrave bosses drop the dungeon's own material, Drowned Salt")


func test_key_bindings() -> void:
	InputSetup.register()
	var key_of := func(action: StringName) -> int:
		return (InputMap.action_get_events(action)[0] as InputEventKey).physical_keycode
	check(key_of.call(&"dash") == KEY_SHIFT, "Shift dashes")
	check(key_of.call(&"interrupt") == KEY_R, "R interrupts")
	check(key_of.call(&"shield") == KEY_T, "T shields")
	check(key_of.call(&"defensive") == KEY_F, "F is the defensive")
	check(key_of.call(&"interact") == KEY_E, "E interacts")
	check(key_of.call(&"toggle_target_mode") != KEY_T, "the targeting toggle no longer uses T")


func test_ability_files_load() -> void:
	var dir := DirAccess.open("res://data/abilities/stormcaller")
	var n := 0
	for f in dir.get_files():
		if f.ends_with(".tres"):
			var a := load("res://data/abilities/stormcaller/" + f) as AbilityData
			check(a != null and a.id != &"", "C15 ability data loads: " + f)
			n += 1
	check(n == 10, "all 10 Stormcaller abilities exist")


func test_class_files() -> void:
	for c in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var cd := load("res://data/classes/%s.tres" % c) as ClassData
		check(cd != null and cd.bar.size() == 10, "class file %s has a 10-slot bar" % c)
		var all_load := true
		for f in cd.bar:
			if load("res://data/abilities/%s/%s.tres" % [cd.ability_dir, f]) == null:
				all_load = false
		check(all_load, "C15 every %s bar ability loads from data" % c)
		check(cd.rune_types.size() >= 2, "%s carves at least 2 rune types" % c)


func test_weave_rules() -> void:
	var s := RuneSlate.new()
	s.carve(&"grave")
	s.carve(&"grave")
	s.carve(&"bone")
	check(s.pattern() == &"weave", "Stormcaller rule: any full mix is a Weave")
	check(s.pattern(true) == &"none", "Knight and Seer rule: two of one rune is no pattern")
	check(s.most_common() == &"grave", "most_common finds the rune carved most")
	s.carve(&"blood")
	check(s.pattern(true) == &"weave", "Knight and Seer rule: one of each is a Weave")


func test_knight_and_seer_data() -> void:
	var cleave := load("res://data/abilities/barrow_knight/barrow_cleave.tres") as AbilityData
	check(cleave.is_aimed() and cleave.damage > 0.0, "Barrow Cleave is aimed damage, so it breaks Ward Glyphs")
	check(not cleave.snaps_action_camera, "Barrow Cleave keeps the normal camera")
	var toll := load("res://data/abilities/barrow_knight/deaths_toll.tres") as AbilityData
	check(is_equal_approx(toll.resource_cost, 40.0), "C7 Death's Toll costs 40 Grit")
	var verdict := load("res://data/abilities/barrow_knight/barrow_verdict.tres") as AbilityData
	check(verdict.is_spender(), "Barrow Verdict spends the Slate")
	var pebble := load("res://data/abilities/ogham_seer/pebble_shot.tres") as AbilityData
	check(pebble.is_aimed() and pebble.ammo == &"pebble" and pebble.ammo_cost == 1, "C3 Pebble Shot is an aimed shot costing 1 Pebble")
	var stone := load("res://data/abilities/ogham_seer/raise_ogham_stone.tres") as AbilityData
	check(stone.is_spender() and stone.targeting == AbilityData.Targeting.GROUND, "the Ogham Stone spends the Slate and is placed on the ground")
	var st := load("res://data/tuning/ogham_seer_tuning.tres") as OghamSeerTuning
	check(st.grind_pebbles == 2, "C9 Grind uses 2 Pebbles")
	var kt := load("res://data/tuning/barrow_knight_tuning.tres") as BarrowKnightTuning
	check(is_equal_approx(kt.grit_per_percent_lost, 1.0), "C6 1 Grit per 1% of health lost")
	check(kt.lone_path_damage_bonus[0] > kt.lone_path_damage_bonus[1] and is_zero_approx(kt.lone_path_damage_bonus[2]), "C10 Knight Lone Path: biggest solo, none in a trio")
	check(st.lone_path_damage_bonus[0] > st.lone_path_damage_bonus[1] and is_zero_approx(st.lone_path_damage_bonus[2]), "C10 Seer Lone Path: biggest solo, none in a trio")


## A80: F10 cycles normal damage, x5, then one-shot, then back to normal.
func test_debug_damage_cycle() -> void:
	var g: Node = (load("res://scripts/core/game.gd") as GDScript).new()
	check(g.debug_damage_multiplier == 1.0 and not g.debug_one_shot, "A80 damage starts normal")
	g.cycle_debug_damage()
	check(g.debug_damage_multiplier == 5.0 and not g.debug_one_shot, "A80 first F10 press is damage x5")
	g.cycle_debug_damage()
	check(g.debug_damage_multiplier == 1.0 and g.debug_one_shot, "A80 second F10 press is one-shot")
	g.cycle_debug_damage()
	check(g.debug_damage_multiplier == 1.0 and not g.debug_one_shot, "A80 third F10 press goes back to normal")
	g.free()


# ---------------------------------------------------------------- open zone (specs/cairnmoor)

func _event(kind: StringName) -> ZoneEventData:
	var d := ZoneEventData.new()
	d.id = &"test"
	d.kind = kind
	d.waves = 2
	d.wave_interval = 10.0
	d.time_limit = 60.0 if kind != &"defend" else 0.0
	d.structure_health = 1000.0
	d.rings = 2
	d.carve_seconds = 10.0
	d.carve_bonus_per_player = 0.5
	d.success_next = &"won"
	d.fail_next = &"lost"
	d.full_score = 1000.0
	return d


func test_z5_weather_cycle() -> void:
	var w := ZoneWeather.new()
	w.setup(90.0, 30.0)
	check(not w.is_squall(), "Z5 weather starts clear")
	w.tick(89.0)
	check(not w.is_squall(), "Z5 still clear before 90s")
	w.tick(2.0)
	check(w.is_squall(), "Z5 a squall starts after the clear spell")
	w.tick(30.0)
	check(not w.is_squall(), "Z5 the squall ends after 30s")


func test_z7_shelter() -> void:
	var shelters: Array[Vector3] = [Vector3(0, 0, 0), Vector3(20, 0, 0)]
	check(ZoneRules.is_sheltered(Vector3(3, 1, 4), shelters, 6.0), "Z7 inside a cairn ring is sheltered (height ignored)")
	check(not ZoneRules.is_sheltered(Vector3(10, 0, 0), shelters, 6.0), "Z7 between cairns is open to the squall")
	check(ZoneRules.is_sheltered(Vector3(24, 0, 0), shelters, 6.0), "Z7 any cairn counts")


func test_z11_defend() -> void:
	var lg := ZoneEventLogic.new(_event(&"defend"))
	check(lg.wants_wave(), "Z11 the first wave comes at once")
	lg.on_wave_spawned(3)
	check(not lg.wants_wave(), "Z11 no second wave while the first lives and the timer runs")
	lg.tick(10.5)
	check(lg.wants_wave(), "Z11 the next wave comes after the interval even if enemies live")
	lg.on_wave_spawned(3)
	for i in 6:
		lg.on_enemy_died()
	lg.tick(0.1)
	check(lg.succeeded(), "Z11 beating every wave with the hut standing succeeds")
	var lg2 := ZoneEventLogic.new(_event(&"defend"))
	lg2.on_wave_spawned(3)
	lg2.damage_structure(1000.0)
	lg2.tick(0.1)
	check(lg2.state == ZoneEventLogic.State.FAILED, "Z11 the hut reaching 0 health fails")


func test_z12_capture() -> void:
	check(is_equal_approx(ZoneRules.carve_rate(1, 0, 10.0, 0.5), 0.1), "Z12 one player carves a ring in carve_seconds")
	check(is_equal_approx(ZoneRules.carve_rate(3, 0, 10.0, 0.5), 0.2), "Z12 each extra player carves faster")
	check(ZoneRules.carve_rate(2, 1, 10.0, 0.5) == 0.0, "Z12 an enemy in the ring pauses carving")
	var lg := ZoneEventLogic.new(_event(&"capture"))
	lg.carve_ring(0, 1, 0, 10.0)
	lg.tick(0.1)
	check(lg.is_running() and lg.rings_done() == 1, "Z12 one of two rings carved keeps it running")
	lg.carve_ring(1, 2, 0, 10.0)
	lg.tick(0.1)
	check(lg.succeeded(), "Z12 all rings carved succeeds")
	var lg2 := ZoneEventLogic.new(_event(&"capture"))
	lg2.tick(61.0)
	check(lg2.state == ZoneEventLogic.State.FAILED, "Z12 the timer running out fails")


func test_z13_z14_champion_and_kill() -> void:
	var c := ZoneEventLogic.new(_event(&"champion"))
	c.tick(5.0)
	check(c.is_running(), "Z13 the champion fight runs while it lives")
	c.champion_dead = true
	c.tick(0.1)
	check(c.succeeded(), "Z13 killing the champion succeeds")
	var c2 := ZoneEventLogic.new(_event(&"champion"))
	c2.tick(61.0)
	check(c2.state == ZoneEventLogic.State.FAILED, "Z13 the champion leaving at the timer fails")
	var d := _event(&"kill")
	d.waves = 1
	var k := ZoneEventLogic.new(d)
	k.on_wave_spawned(2)
	k.on_enemy_died()
	k.tick(0.1)
	check(k.is_running(), "Z14 a kill event runs while enemies live")
	k.on_enemy_died()
	k.tick(0.1)
	check(k.succeeded(), "Z14 killing every event enemy succeeds")


func test_z10_chains_and_z17_no_death_fail() -> void:
	var won := ZoneEventLogic.new(_event(&"champion"))
	won.champion_dead = true
	won.tick(0.1)
	check(won.next_event() == &"won", "Z10 success starts the success follow-up")
	var lost := ZoneEventLogic.new(_event(&"champion"))
	lost.tick(61.0)
	check(lost.next_event() == &"lost", "Z10 failure starts the failure follow-up")
	# Z17: the logic has no idea players can die. Only its own rules end it.
	var lg := ZoneEventLogic.new(_event(&"champion"))
	lg.join(1)
	lg.tick(30.0)
	check(lg.is_running(), "Z17 an event never fails because of a death, only by its rules")


func test_z15_wave_scaling() -> void:
	var base: Array[StringName] = [&"a", &"b"]
	var extras: Array[StringName] = [&"x", &"y"]
	check(ZoneRules.wave_members(base, extras, 1) == [&"a", &"b"], "Z15 solo waves are the base list")
	check(ZoneRules.wave_members(base, extras, 3) == [&"a", &"b", &"x", &"y"], "Z15 each extra player adds one extra")
	check(ZoneRules.wave_members(base, extras, 5).size() == 4, "Z15 extras stop when the list runs out")


func test_z16_tiers_and_rewards() -> void:
	check(ZoneRules.tier_for(700.0, 1000.0, 0.6, 0.3, true) == ZoneRules.TIER_GOLD, "Z16 60% of the reference is Gold")
	check(ZoneRules.tier_for(400.0, 1000.0, 0.6, 0.3, true) == ZoneRules.TIER_SILVER, "Z16 30% is Silver")
	check(ZoneRules.tier_for(50.0, 1000.0, 0.6, 0.3, true) == ZoneRules.TIER_BRONZE, "Z16 any help is Bronze")
	check(ZoneRules.tier_for(0.0, 1000.0, 0.6, 0.3, true) == ZoneRules.TIER_NONE, "Z16 no help, no reward")
	check(ZoneRules.tier_for(700.0, 1000.0, 0.6, 0.3, false) == ZoneRules.TIER_SILVER, "Z16 failure drops one tier")
	check(ZoneRules.tier_for(50.0, 1000.0, 0.6, 0.3, false) == ZoneRules.TIER_NONE, "Z16 Bronze on a failure gets nothing")
	var lg := ZoneEventLogic.new(_event(&"champion"))
	lg.add_score(1, 300.0)
	lg.add_score(2, 2000.0)
	lg.champion_dead = true
	lg.tick(0.1)
	check(lg.tier_of(1, 0.6, 0.3) == ZoneRules.TIER_BRONZE and lg.tier_of(2, 0.6, 0.3) == ZoneRules.TIER_GOLD, "Z16 shares are measured against the top score in a group")
	var solo := ZoneEventLogic.new(_event(&"champion"))
	solo.add_score(1, 400.0)
	solo.champion_dead = true
	solo.tick(0.1)
	check(solo.tier_of(1, 0.6, 0.3) == ZoneRules.TIER_SILVER, "Z16 solo is measured against the event's full score")
	var dust: Array[int] = [2, 4, 6]
	var shards: Array[int] = [0, 0, 1]
	var gold := ZoneRules.rewards_for(ZoneRules.TIER_GOLD, dust, shards)
	check(gold.size() == 2 and gold[0]["name"] == "Rune Dust" and gold[0]["count"] == 6 and gold[1]["name"] == "Sigil Shards", "Z16 Gold gives 6 Rune Dust and a Sigil Shard")
	check(ZoneRules.rewards_for(ZoneRules.TIER_BRONZE, dust, shards).size() == 1, "Z16 Bronze gives Rune Dust only")
	var copy := ZoneEventLogic.new(_event(&"capture"))
	copy.from_dict(lg.to_dict())
	check(copy.state == ZoneEventLogic.State.SUCCEEDED and float(copy.scores[2]) == 2000.0, "event state survives to_dict / from_dict (co-op sync)")


func test_zone_files() -> void:
	var z := load("res://data/zones/cairnmoor/zone.tres") as ZoneData
	check(z != null and z.health_by_party_size.size() == 3 and z.tier_rune_dust.size() == 3, "Z4 zone.tres loads with a 3-size scaling table")
	var ids: Array[StringName] = []
	for f in DirAccess.get_files_at("res://data/zones/cairnmoor/events"):
		if f.ends_with(".tres"):
			var d := load("res://data/zones/cairnmoor/events/" + f) as ZoneEventData
			check(d != null and d.id != &"", "event file %s loads" % f)
			if d == null:
				continue
			ids.append(d.id)
			for e in d.wave_enemies + d.extras + ([d.champion] if d.champion != &"" else []):
				check(load("res://data/enemies/%s.tres" % e) is EnemyData, "%s: enemy %s exists" % [d.id, e])
	for f in DirAccess.get_files_at("res://data/zones/cairnmoor/events"):
		if f.ends_with(".tres"):
			var d := load("res://data/zones/cairnmoor/events/" + f) as ZoneEventData
			for n in [d.success_next, d.fail_next]:
				if n != &"":
					check(n in ids, "Z10 %s follow-up %s exists" % [d.id, n])

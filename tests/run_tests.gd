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
	test_wg1_wg3_gear_score_and_power()
	test_wg2_equip_from_bag()
	test_wg5_weekly_reset()
	test_wg6_wg7_goals()
	test_wg8_wyrd_cache()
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


# ---------------------------------------------------------------- weekly goals and gear progression

func _prog() -> ProgressionTuning:
	return load("res://data/progression/progression.tres") as ProgressionTuning


func _gear(slot: String, ilvl: int, gear_name: String = "Test Piece") -> Dictionary:
	return {"kind": "gear", "name": gear_name, "rarity": "Blue", "slot": slot, "item_level": ilvl, "stats": ""}


func test_wg1_wg3_gear_score_and_power() -> void:
	var t := _prog()
	var eq := Equipment.new(t)
	eq.fill_starter()
	check(eq.slots.size() == 8 and eq.item_level_in("Feet") == 95, "WG1.1 a new save wears the 95 starter set in all 8 slots")
	check(is_equal_approx(eq.gear_score(), 95.0), "WG3.1 gear score is the average item level")
	check(is_equal_approx(eq.power(), 0.5), "WG3.2 score 95 gives 50% power")
	for s in t.slots:
		eq.wear(_gear(s, 100))
	check(is_equal_approx(eq.power(), 0.6), "WG3.2 score 100 gives 60% power")
	check(is_equal_approx(Equipment.power_for_score(t, 107.5), 0.825), "WG3.2 power is a straight line between points")
	check(is_equal_approx(Equipment.power_for_score(t, 130.0), 1.0), "WG3.2 power is flat past the top")
	eq.wear(_gear("Chest", 110))
	check(is_equal_approx(eq.gear_score(), 101.25), "WG3.1 one 110 chest raises the score to 101.25")
	check(eq.lowest_slot() == "Head", "Wyrd's pick finds the lowest slot (first in order on a tie)")
	var saved := eq.to_save()
	var eq2 := Equipment.new(t)
	eq2.load_from(saved)
	check(eq2.item_level_in("Chest") == 110, "WG2.4 worn gear survives save and load")


func test_wg2_equip_from_bag() -> void:
	var t := _prog()
	var eq := Equipment.new(t)
	eq.fill_starter()
	var bag := Bag.new()
	bag.add({"kind": "material", "name": "Rune Dust", "count": 3})
	bag.add(_gear("Hands", 100, "Barnacle-Grip Gauntlets"))
	check(eq.upgrade_amount(bag.items[1]) == 5, "WG2.3 a 100 piece over a 95 one is a +5 upgrade")
	check(not eq.equip_from_bag(bag, 0), "WG2.1 materials can't be worn")
	check(eq.equip_from_bag(bag, 1), "WG2.1 clicking gear wears it")
	check(eq.item_in("Hands")["name"] == "Barnacle-Grip Gauntlets", "WG2.1 the piece is now worn")
	check(bag.used() == 1, "WG2.2 swapped-out starter gear is thrown away")
	bag.add(_gear("Hands", 105, "Better Gauntlets"))
	eq.equip_from_bag(bag, 1)
	check(bag.items[1]["name"] == "Barnacle-Grip Gauntlets", "WG2.1 the old piece takes the new one's bag slot")
	check(eq.upgrade_amount(bag.items[1]) < 0, "WG2.3 a worse piece is not marked as an upgrade")


## Tuesday 2026-12-29 00:00 UTC.
const TUE := 1798502400


func test_wg5_weekly_reset() -> void:
	var w := WeeklyGoals.new(_prog())
	check(w.week_id(TUE) == w.week_id(TUE - 1) + 1, "WG5.1 the week changes at Tuesday 00:00 UTC")
	check(w.week_id(TUE + 604799) == w.week_id(TUE), "WG5.1 a week lasts 7 days")
	w.clock_override = TUE - 3600
	check(w.seconds_until_reset() == 3600, "WG9.1 time until reset")
	w.refresh()
	w.record_boss()
	w.clock_override = TUE + 10
	check(w.refresh(), "WG5.1 passing the reset starts a new week")
	check(int(w.counts.get("bosses", 0)) == 0, "WG5.1 progress is zero in the new week")
	w.debug_week_offset = 1
	check(w.refresh() and w.week == w.week_id(TUE) + 1, "WG5.2 F8 pretends a week has passed")


func test_wg6_wg7_goals() -> void:
	var w := WeeklyGoals.new(_prog())
	w.clock_override = TUE
	w.refresh()
	w.bag = Bag.new()
	var a := w.goal_defs(100)
	check(a.size() == 3, "WG6.1 3 goals a week")
	check(a == w.goal_defs(100), "WG6.1 the same week always gets the same goals")
	var ids := {}
	for g in a:
		ids[g["id"]] = true
	check(ids.size() == 3, "WG6.1 no goal twice in one week")
	var differs := false
	for k in range(101, 110):
		if w.goal_defs(k) != a:
			differs = true
	check(differs, "WG6.1 goals change from week to week")
	# Make every goal this week reachable with a few hard, clean, feat-heavy clears.
	var paid := 0
	for i in 4:
		for b in 3:
			paid += w.record_boss().size()
		paid += w.record_run({"tier": 1, "feats": 3, "deaths": 0}).size()
	check(paid == 3, "WG6.3 every goal pays out exactly once")
	check(w.goals().all(func(g: Dictionary) -> bool: return g["done"] and g["progress"] == g["target"]), "WG6.2 goals show full progress and done")
	check(is_equal_approx(w.wyrd_points, 0.75), "WG7.1 each goal adds +0.25 Wyrd points")
	check(is_equal_approx(w.wyrd_bonus_chance(), 0.0075), "WG7.1 Wyrd points become recipe chance")
	check(w.bag.used() > 0, "WG6.3 goal materials go into the bag")
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var r := LootRoller.roll(table, "brannoc", false, 0, 0, [], rng, 1, 0.0075)
	check(str(r["lines"][-1]).contains("5.75%"), "WG7.1 goal luck adds to the super rare recipe roll")


func test_wg8_wyrd_cache() -> void:
	var t := _prog()
	var w := WeeklyGoals.new(t)
	var eq := Equipment.new(t)
	eq.fill_starter()
	for s in t.slots:
		eq.wear(_gear(s, 105))
	eq.wear(_gear("Feet", 100))
	w.equipment = eq
	w.bag = Bag.new()
	w.loot_table = load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	w.clock_override = TUE
	w.refresh()
	check(w.unlocked_choices(0) == 0 and w.unlocked_choices(1) == 1 and w.unlocked_choices(3) == 2 and w.unlocked_choices(6) == 3, "WG8.1 1 / 3 / 6 clears unlock 1 / 2 / 3 choices")
	w.record_run({"tier": 0})
	w.record_run({"tier": 1})
	w.record_run({"tier": 0})
	check(not w.cache_ready(), "WG8.2 the cache waits for the reset")
	w.clock_override = TUE + 604800
	var opts := w.vault_options()
	check(w.cache_ready() and opts.size() == 3, "WG8.2 after the reset the cache is ready")
	check(opts[0]["unlocked"] and opts[1]["unlocked"] and not opts[2]["unlocked"], "WG8.1 3 clears unlock 2 choices")
	check(opts[0]["item"]["slot"] == "Feet" and opts[0]["item"].get("wyrd_pick", false), "WG8.3 choice 1 is Wyrd's pick for the lowest slot")
	check(opts[1]["item"]["slot"] != "Feet", "WG8.3 choice 2 is another slot")
	check(int(opts[0]["item"]["item_level"]) == 110 and opts[0]["item"]["rarity"] == "Purple", "WG8.4 the best clear (Hard) gives 110 Purple")
	check(int(opts[1]["item"]["item_level"]) == 105, "WG8.4 the 2nd best clear (Normal) gives 105")
	check(w.vault_options()[1]["item"] == opts[1]["item"], "WG8.5 choices don't reroll")
	var saved := w.to_save()
	var w2 := WeeklyGoals.new(t)
	w2.load_from(saved)
	w2.clock_override = w.clock_override
	w2.equipment = eq
	check(w2.vault_options()[0]["item"] == opts[0]["item"], "WG8.5 choices survive save and load")
	var full := Bag.new()
	full.slots = 0
	w.bag = full
	check(w.claim_vault(0).is_empty() and w.cache_ready(), "WG8.7 a full bag spends nothing")
	w.bag = Bag.new()
	check(w.claim_vault(2).is_empty(), "WG8.2 a locked choice can't be taken")
	var got := w.claim_vault(1)
	check(got.get("item_level") == 105 and w.bag.used() == 1, "WG8.2 picking a choice puts it in the bag")
	check(not w.cache_ready() and w.claim_vault(0).is_empty(), "WG8.2 only one choice per cache")
	# WG8.6: a week with no clears keeps an old unopened cache; a week with clears replaces it.
	var w3 := WeeklyGoals.new(t)
	w3.equipment = eq
	w3.clock_override = TUE
	w3.refresh()
	w3.record_run({"tier": 0})
	w3.clock_override = TUE + 604800 * 2
	check(w3.cache_ready() and int(w3.cache["from_week"]) == w3.week_id(TUE), "WG8.6 an unopened cache waits through an empty week")
	w3.record_run({"tier": 1})
	w3.clock_override = TUE + 604800 * 3
	check(w3.cache_ready() and w3.cache["tiers"] == [1], "WG8.6 a newer cache replaces an unopened one")

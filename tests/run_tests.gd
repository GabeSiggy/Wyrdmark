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
	test_d26_trash_health_multiplier()
	test_solo_living_stone_is_lower()
	test_d27_d28_threat_stacks()
	test_d29_frenzy()
	test_d32_pack_fury()
	test_pull_pressure_data()
	test_d34_rolled_packs()
	test_debug_damage_cycle()
	test_arcs_stay_close_and_awake()
	test_dash_has_no_slide()
	test_g1_air_motion()
	test_g2_g3_feel()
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


func test_arcs_stay_close_and_awake() -> void:
	var t := load("res://data/tuning/combat_tuning.tres") as CombatTuning
	check(t.chain_radius <= 6.0, "C8 arcs only reach enemies next to the target (6m or less)")
	check(t.maelstrom_max_arcs > 0 and t.maelstrom_max_arcs <= 6, "C8 Maelstrom arcs are capped, never the whole room")
	# A Soaked target with no Soaked neighbours: the lightning stays on the target.
	var pos: Array[Vector3] = [Vector3.ZERO, Vector3(3, 0, 0)]
	var only_target: Array[bool] = [true, false]
	var hit_all: Array[float] = [0.0, 0.0]
	check(ChainLogic.pick_arcs(pos, only_target, 0, 2, 6.0, 1.0, hit_all) == [0], "C8 Drench on the target alone makes no arcs")
	# An arc can't hop onward: a Soaked enemy 5m past the first Soaked neighbour (8m from the target) is never hit.
	var line: Array[Vector3] = [Vector3.ZERO, Vector3(3, 0, 0), Vector3(8, 0, 0)]
	var all_soaked: Array[bool] = [true, true, true]
	check(ChainLogic.pick_arcs(line, all_soaked, 0, 9, 6.0, 1.0, [0.0, 0.0, 0.0] as Array[float]) == [0, 1], "C8 arcs never jump onward from a Soaked enemy")
	check(not ChainLogic.can_arc_to(true, false, false), "C8 an idle Soaked enemy can't take an arc (no pulling packs)")
	check(ChainLogic.can_arc_to(true, false, true), "C8 a Soaked enemy already fighting can take an arc")
	check(ChainLogic.can_arc_to(true, true, false), "C8 the main target is always hit")


func test_dash_has_no_slide() -> void:
	for path in ["res://data/abilities/stormcaller/riptide.tres", "res://data/abilities/ogham_seer/willow_step.tres"]:
		var a := load(path) as AbilityData
		var v := AbilityData.dash_velocity(Vector3(0, 0, -1), a.dash_distance, a.dash_seconds)
		check(is_equal_approx(v.length() * a.dash_seconds, a.dash_distance) and a.dash_seconds <= 0.5, "C25 %s covers exactly its dash distance, quickly" % a.id)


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


func test_d26_trash_health_multiplier() -> void:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	check(d != null and is_equal_approx(d.trash_health_multiplier, 1.4), "D26 trash packs get +40% health")


func test_solo_living_stone_is_lower() -> void:
	var t := load("res://data/tuning/ogham_seer_tuning.tres") as OghamSeerTuning
	check(t != null and is_equal_approx(t.living_stone_fraction_by_party_size[0], 0.1) and is_equal_approx(t.living_stone_fraction_by_party_size[2], 0.3), "Living Stone heals 10% solo, 30% in a group")


func test_d27_d28_threat_stacks() -> void:
	var t := CombatTuning.new()
	var stacks := 0.0
	for i in 15:
		stacks = ThreatMath.add_stack(stacks, t.bleed_max_stacks)
	check(is_equal_approx(stacks, 8.0), "D27 Bleed stacks stop at the cap (8)")
	check(is_equal_approx(ThreatMath.bleed_per_second(4.0, 20.0), 80.0), "D28 4 Bleed stacks at 20 deal 80 per second")
	check(is_equal_approx(ThreatMath.rot_heal_multiplier(6.0, 0.04), 0.76), "D28 6 Rot stacks at 4% cut healing by 24%")
	check(is_equal_approx(ThreatMath.sunder_damage_multiplier(5.0, 0.04), 1.2), "D28 5 Sunder stacks at 4% add 20% damage taken")


func test_d29_frenzy() -> void:
	check(ThreatMath.is_frenzied(2900.0, 10000.0, 0.3), "D29 an enemy at 29% health frenzies")
	check(not ThreatMath.is_frenzied(3100.0, 10000.0, 0.3), "D29 an enemy at 31% health does not")
	check(not ThreatMath.is_frenzied(100.0, 10000.0, 0.0), "D29 enemies without Frenzy never frenzy")


func test_d32_pack_fury() -> void:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	check(is_equal_approx(ThreatMath.pack_fury_multiplier(3, d.pack_fury_free_enemies, d.pack_fury_per_enemy, d.pack_fury_cap), 1.0), "D32 3 enemies: no Pack Fury")
	check(is_equal_approx(ThreatMath.pack_fury_multiplier(5, d.pack_fury_free_enemies, d.pack_fury_per_enemy, d.pack_fury_cap), 1.12), "D32 5 enemies: +12%")
	check(is_equal_approx(ThreatMath.pack_fury_multiplier(20, d.pack_fury_free_enemies, d.pack_fury_per_enemy, d.pack_fury_cap), 1.36), "D32 Pack Fury caps at +36%")


func test_pull_pressure_data() -> void:
	var raider := load("res://data/enemies/ebbwalker_raider.tres") as EnemyData
	var wight := load("res://data/enemies/barrow_wight.tres") as EnemyData
	var sentinel := load("res://data/enemies/runeward_sentinel.tres") as EnemyData
	var crab := load("res://data/enemies/skerry_crab.tres") as EnemyData
	var tidecaller := load("res://data/enemies/ebbwalker_tidecaller.tres") as EnemyData
	check(raider.on_hit_threat == &"bleed" and wight.on_hit_threat == &"rot" and sentinel.on_hit_threat == &"sunder", "D27 each family has its threat")
	check(is_equal_approx(crab.frenzy_below, 0.3), "D29 tide beasts frenzy at 30%")
	check(tidecaller.silence_interval > 0.0, "D30 Tidecallers cast Drowning Hush")


func test_d34_rolled_packs() -> void:
	var swaps := {"ebbwalker_raider": ["ebbwalker_harpooner"]}
	var ids: Array[StringName] = [&"ebbwalker_raider", &"ebbwalker_tidecaller"]
	var kept := PackRoll.roll_members(ids, swaps, 0.35, [0.9, 0.0, 0.0, 0.0] as Array[float])
	check(kept == ids, "D34 a high roll keeps the pack as written")
	var swapped := PackRoll.roll_members(ids, swaps, 0.35, [0.1, 0.0, 0.1, 0.0] as Array[float])
	check(swapped[0] == &"ebbwalker_harpooner" and swapped[1] == &"ebbwalker_tidecaller", "D34 a low roll swaps a Raider for a Harpooner; Tidecallers never swap")
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	check(d.member_swaps.has("barrow_wight") and is_equal_approx(d.member_swap_chance, 0.35), "D34 Saltgrave has its swap list")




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


func test_g1_air_motion() -> void:
	var fwd := Vector3(0, 0, -6.5)
	var back := Vector3(0, 0, 6.5)
	check(AirMotion.horizontal(fwd, back, 0.0) == fwd, "G1 no air control: pressing back mid-jump keeps your forward speed")
	check(AirMotion.horizontal(fwd, Vector3.ZERO, 0.0) == fwd, "G1 letting go of the keys mid-jump keeps your speed")
	check(AirMotion.horizontal(Vector3.ZERO, fwd, 0.0) == Vector3.ZERO, "G1 a standing jump can't be steered forward")
	check(AirMotion.horizontal(fwd, back, 1.0) == back, "G1 full air control steers like the ground")
	var tuning := load("res://data/tuning/combat_tuning.tres") as CombatTuning
	check(is_zero_approx(tuning.air_control), "G1 the game ships with WoW-style jumps (air_control 0)")


func test_g2_g3_feel() -> void:
	var t := load("res://data/tuning/feel_tuning.tres") as FeelTuning
	check(t != null, "G2 feel_tuning.tres loads")
	check(is_equal_approx(t.hurt_shake(0.1), t.hurt_shake_per_10_percent), "G2 losing 10% health shakes by the per-10% amount")
	check(is_equal_approx(t.hurt_shake(5.0), t.max_shake), "G2 shake never goes past max_shake")
	check(Sfx.hit_id(&"lightning") == "hit_lightning" and Sfx.hit_id(&"none") == "hit_physical", "G3 each damage school has a hit sound")
	var all_load := true
	for id in ["hit_physical", "hit_stone", "hit_shadow", "hit_lightning", "hit_water", "hit_nature", "crit", "player_hurt",
			"cast_start", "release_storm", "release_knight", "release_seer", "boss_windup", "devour_inhale", "slam", "harpoon_throw"]:
		if Sfx.stream(id) == null:
			all_load = false
			print("    missing sound ", id)
	check(all_load, "G3 all 16 sounds load")

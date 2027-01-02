extends RefCounted
## Unit tests for the pure combat and loot logic. Each test is named after the spec requirement it checks.
## To add one, write a function whose name starts with test_. To run them, from the project folder:
##   godot --headless --path . -s tests/run_tests.gd

var _failures: int = 0
var _count: int = 0


## Runs every function here whose name starts with test_, and returns how many checks failed.
func run() -> int:
	for m in get_method_list():
		if String(m["name"]).begins_with("test_"):
			call(m["name"])
	print("\n%d checks, %d failed" % [_count, _failures])
	return _failures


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


func test_bk2_balance_scale() -> void:
	var s := BalanceScale.new()
	s.carve(&"grave")
	check(s.position == -2 and s.side() == &"level", "BK2 one Grave vow leans but isn't a side yet")
	s.carve(&"bone")
	check(s.side() == &"grave" and s.grave_steps() == 4 and s.blood_steps() == 0, "BK2 a Bone vow counts as Grave, and BK1 four steps count as a side")
	s.carve(&"blood")
	check(s.position == 0, "BK2 a vow against the lean moves it further")
	for i in 9:
		s.carve(&"blood")
	check(s.position == s.reach and s.runes == ([&"blood", &"blood", &"blood"] as Array[StringName]), "BK1 it stops at the end, and the sword shows three marks")
	s.spend()
	check(s.position == s.reach, "BK4 reading it doesn't move it")
	s.flip()
	check(s.position == -s.reach and s.runes[0] == &"grave", "BK6 a turn mirrors it")
	s.clear()
	check(s.position == 0 and s.runes.is_empty() and not s.is_empty(), "BK5 cleared is level, and can still be read")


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
	var res := LootRoller.roll(table, "hrafnkel", 0, 8, 100, [], rng)
	var text := "\n".join(res["lines"])
	check(text.contains("20.00%"), "100 clears and 8 feats give a 20% recipe chance (dungeon spec example)")
	var owned := LootRoller.roll(table, "hrafnkel", 0, 8, 100, ["Enchant Head: Stormbrand Crown"], rng)
	check("\n".join(owned["lines"]).contains("5.00%"), "an owned recipe drops back to the 5% base")


func test_closeness() -> void:
	check(Closeness.is_close(Vector3.ZERO, Vector3(0, 0, 9), 10.0, 4.0), "D58 a pack joins a fight 9m in front of it")
	check(Closeness.is_close(Vector3.ZERO, Vector3(-9, 0, 0), 10.0, 4.0), "D58 and one 9m to its side or behind it")
	check(not Closeness.is_close(Vector3.ZERO, Vector3(0, 0, 11), 10.0, 4.0), "D58 but not one 11m away")
	check(not Closeness.is_close(Vector3.ZERO, Vector3(0, -9.5, 5), 10.0, 4.0), "D58 a pack ignores a fight on the floor below")
	check(Closeness.is_close(Vector3.ZERO, Vector3(0, 3, 5), 10.0, 4.0), "D58 but not one up a few steps")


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
	var res := LootRoller.roll(table, "brannoc", 0, 0, 0, [], rng)
	check((res["items"] as Array).size() >= 1, "a boss kill gives at least one item for the bag")
	var found_salt := false
	for i in 50:
		for it: Dictionary in LootRoller.roll(table, "brannoc", 0, 0, 0, [], rng)["items"]:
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
	check(not InputMap.has_action(&"toggle_target_mode") and not InputMap.has_action(&"tab_target"), "AX1 no target cycling or lock toggle")


func test_ability_files_load() -> void:
	var dir := DirAccess.open("res://data/abilities/stormcaller")
	var n := 0
	for f in dir.get_files():
		if f.ends_with(".tres"):
			var a := load("res://data/abilities/stormcaller/" + f) as AbilityData
			check(a != null and a.id != &"", "C15 ability data loads: " + f)
			n += 1
	check(n >= 10, "at least the 10 base Stormcaller abilities exist")


func test_class_files() -> void:
	for c in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var cd := load("res://data/classes/%s.tres" % c) as ClassData
		check(cd != null and cd.default_loadout.size() == Loadout.SLOT_COUNT + Loadout.PASSIVE_COUNT, "class file %s has a 12+2 default loadout" % c)
		var all_load := true
		for f in cd.pool:
			if load("res://data/abilities/%s/%s.tres" % [cd.ability_dir, f]) == null:
				all_load = false
		check(all_load, "C15 every %s pool ability loads from data" % c)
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


## Every enemy that names a Blender model gets one the game can drive (models spec V15 to V17).
func test_rigged_enemy_models() -> void:
	var found := 0
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + file.trim_suffix(".remap")) as EnemyData
		if d == null or d.rigged_model == null:
			continue
		found += 1
		var scene := d.rigged_model.instantiate()
		var meshes := scene.find_children("*", "MeshInstance3D")
		check(meshes.size() == 1, "V16 %s is one mesh" % d.id)
		var mesh := (meshes[0] as MeshInstance3D).mesh as ArrayMesh
		var triangles := 0
		var materials: Array[String] = []
		for i: int in mesh.get_surface_count():
			triangles += mesh.surface_get_array_index_len(i) / 3
			materials.append(mesh.surface_get_material(i).resource_name)
		if d.weapon_tip > 0.0:
			check(triangles <= 400000, "V45 %s has %d triangles, at most 400000" % [d.id, triangles])
			for id: String in materials:
				check(id in RealTrashModel.KEPT or RealSurfaces.WEARS.has(id), "V44 %s: %s is a real surface, or keeps its own look" % [d.id, id])
			var bones := scene.find_children("*", "Skeleton3D")[0] as Skeleton3D
			check(bones.find_bone("weapon") >= 0 or bones.find_bone("hips") >= 0, "V44 %s has a bone for its warning light" % d.id)
		else:
			check(triangles <= 15000, "V16 %s has %d triangles, at most 15000" % [d.id, triangles])
			check(materials.size() <= 4 and "Body" in materials and "Weapon" in materials, "V16 %s has the materials the game colours: %s" % [d.id, materials])
		var moves := scene.find_child("AnimationPlayer") as AnimationPlayer
		for id: String in ["idle", "run", "windup", "release", "swing", "death"]:
			check(moves != null and moves.has_animation(id), "V17 %s has the animation %s" % [d.id, id])
		scene.free()
	check(found > 0, "V15 at least one enemy uses a Blender model")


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




# ---------------------------------------------------------------- Wispmire Hollow bog (WT1)

func _bog() -> BogTuning:
	return load("res://data/dungeons/wispmire/bog.tres") as BogTuning


func test_w1_w2_fog_sight() -> void:
	var t := _bog()
	check(t != null, "W1 bog.tres loads")
	check(BogRules.sight_range(BogRules.Fog.LIGHT, t, false) == 25.0, "W1 Light fog: 25m sight")
	check(BogRules.sight_range(BogRules.Fog.HEAVY, t, false) == 15.0, "W1 Heavy fog: 15m sight")
	check(BogRules.sight_range(BogRules.Fog.GLAMOUR, t, false) == 15.0, "W1 Glamour fog: 15m sight")
	check(is_inf(BogRules.sight_range(BogRules.Fog.NONE, t, false)), "W1 no fog: unlimited sight")
	check(BogRules.sight_range(BogRules.Fog.LIGHT, t, true) == 15.0 and BogRules.sight_range(BogRules.Fog.HEAVY, t, true) == 10.0,
		"W1 Hard mode: fog one step thicker (Light 15m, Heavy 10m)")
	check(BogRules.can_lock(14.0, 15.0, false) and not BogRules.can_lock(16.0, 15.0, false), "W1 lock only inside sight range")
	check(BogRules.can_lock(40.0, 15.0, true), "W2 a clear patch lifts the fog limit")


func test_w3_grounded_lightning() -> void:
	# Five Soaked enemies in a row, 3m apart. Arcs always land (chance 1).
	var pos: Array[Vector3] = [Vector3(0, 0, 0), Vector3(3, 0, 0), Vector3(6, 0, 0), Vector3(9, 0, 0), Vector3(-3, 0, 0)]
	var soaked: Array[bool] = [true, true, true, true, true]
	var rolls: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var none: Array[bool] = []
	check(ChainLogic.pick_arcs(pos, soaked, 0, 4, 10.0, 1.0, rolls, none).size() == 5, "W3 nothing Grounded: arcs as in Saltgrave")
	var primary_on_peat: Array[bool] = [true, false, false, false, false]
	check(ChainLogic.pick_arcs(pos, soaked, 0, 4, 10.0, 1.0, rolls, primary_on_peat) == [0], "W3 no arc starts from a Grounded target")
	var two_on_peat: Array[bool] = [false, true, false, true, false]
	var order := ChainLogic.pick_arcs(pos, soaked, 0, 4, 10.0, 1.0, rolls, two_on_peat)
	check(order.size() == 3 and not (1 in order) and not (3 in order), "W3 no arc jumps to a Grounded enemy")
	check(ChainLogic.pick_chain(pos, soaked, 0, 4, 10.0, primary_on_peat) == [0], "W3 old chain rule: Grounded primary doesn't chain")
	var chain := ChainLogic.pick_chain(pos, soaked, 0, 4, 10.0, two_on_peat)
	check(not (1 in chain) and not (3 in chain), "W3 old chain rule: skips Grounded enemies")
	var g: Array[int] = [BogRules.Ground.PEAT, BogRules.Ground.STONE]
	check(BogRules.resolve_ground(g, BogRules.Ground.PEAT) == BogRules.Ground.STONE, "W3 a stone causeway over peat counts as stone")
	var empty: Array[int] = []
	check(BogRules.resolve_ground(empty, BogRules.Ground.PEAT) == BogRules.Ground.PEAT, "W3 untagged bog floor is peat")
	check(BogRules.is_grounded(BogRules.Ground.PEAT) and BogRules.is_grounded(BogRules.Ground.POOL) and not BogRules.is_grounded(BogRules.Ground.STONE),
		"W3 peat and bog pools ground lightning, stone doesn't")


func test_w4_taking_root() -> void:
	var t := _bog()
	check(BogRules.peat_bonus(BogRules.Ground.PEAT, t.ogham_stone_peat_bonus) == 4.0, "W4 Ogham Stone on peat: +4s")
	check(BogRules.peat_bonus(BogRules.Ground.PEAT, t.rot_field_peat_bonus) == 3.0, "W4 Rot Field on peat: +3s")
	check(BogRules.peat_bonus(BogRules.Ground.STONE, t.ogham_stone_peat_bonus) == 0.0, "W4 no bonus on stone")


func test_w5_mire_grip() -> void:
	var t := _bog()
	var m := MireGrip.new()
	for i in 39:
		m.update(0.1, true, 0.0, t)
	check(not m.gripped, "W5 not gripped before 4s still on peat")
	m.update(0.1, true, 0.0, t)
	m.update(0.1, true, 0.0, t)
	check(m.gripped, "W5 gripped after 4s still on peat")
	m.update(0.1, true, 2.0, t)
	check(m.gripped, "W5 still slowed after moving 2m")
	m.update(0.1, true, 1.5, t)
	check(not m.gripped, "W5 freed after moving 3m")
	var s := MireGrip.new()
	for i in 60:
		s.update(0.1, false, 0.0, t)
	check(not s.gripped, "W5 standing still on stone never grips")
	var shuffle := MireGrip.new()
	for i in 60:
		shuffle.update(0.1, true, 0.3 if i % 10 == 0 else 0.0, t)
	check(not shuffle.gripped, "W5 shuffling every second keeps you free")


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


# ---------------------------------------------------------------- build discovery (specs/build-discovery)

func _kinds(c: StringName) -> Dictionary:
	var cd := load("res://data/classes/%s.tres" % c) as ClassData
	return Loadout.kinds_of(cd.load_pool())


## Four-spells FS2, FS3, FS5: the trial's slot rules, and that the normal bar doesn't notice them.
func test_fs_four_spells() -> void:
	for c in ClassData.IDS:
		var kinds := _kinds(c)
		var normal := _default(c)
		FourSpells.on = true
		var l := FourSpells.starter(c)
		check(l.invalid_slots(kinds).is_empty() and l.why_invalid(kinds) == "", "FS2 %s's first four-spell build is allowed" % c)
		check(l.slots.filter(func(f: String) -> bool: return f != "").size() == 7, "FS2 %s has four spells, a movement ability and two passives" % c)
		check(not "No interrupt ability" in l.warnings(kinds), "FS13 %s can always stop a cast" % c)
		check(not normal.invalid_slots(kinds).is_empty(), "FS2 a twelve-key build doesn't fit the trial")
		FourSpells.on = false
		check(normal.is_valid(kinds), "FS1 %s's normal build is untouched" % c)
	var storm := _kinds(&"stormcaller")
	FourSpells.on = true
	var l := FourSpells.starter(&"stormcaller")
	check(l.place(0, "riptide", storm) != "", "FS2 a movement ability is refused on key 1")
	check(l.place(8, "drench", storm) != "", "FS2 a spell is refused on the movement key")
	check(l.place(5, "drench", storm) != "", "FS2 key 6 is closed")
	check(l.place(8, "squall_step", storm) == "" and l.slots[8] == "squall_step", "FS2 another movement ability fits")
	l.place(0, "maelstrom", storm)
	l.place(1, "thunderbird_form", storm)
	check(l.slots[1] == "thunderbird_form" and not l.slots.has("maelstrom"), "FS2 still one Ultimate")
	check(is_equal_approx(FourSpells.cooldown(10.0), 10.0 * FourSpells.tuning().cooldown_scale), "FS5 cooldowns are shorter")
	FourSpells.on = false
	check(FourSpells.cooldown(10.0) == 10.0 and FourSpells.power(&"barrow_knight") == 1.0, "FS1 off means no change")


## Stephen's Reiver (specs/stephens-reiver): the row, the Crown and what a shot hits.
func test_sr_shot_row() -> void:
	var t := load("res://data/tuning/reiver.tres") as ReiverTuning
	var row := ShotRow.new(t)
	check(not row.hit(false) and is_equal_approx(row.fury, t.fury_per_hit), "SR3 the first hit")
	var first := row.fury
	row.hit(false)
	check(row.fury - first > first, "SR3 the second in a row gives more")
	row.miss()
	check(row.hits == 0 and row.fury > first and is_equal_approx(row.gain(false), t.fury_per_hit), "SR3 a miss keeps the Fury, not the row")
	check(row.gain(true) > row.gain(false), "SR3 a weak spot gives extra")
	var crowns := 0
	for i in 10:
		crowns += 1 if row.hit(false) else 0
	check(crowns == 2 and row.to_crown() == 0 and row.fury <= t.fury_max, "SR4 every fifth hit crowns")
	row.fury = 50.0
	row.tick(t.quiet_seconds - 0.1)
	check(row.fury == 50.0, "SR3 Fury waits")
	row.tick(1.1)
	check(row.fury < 50.0, "SR3 and then drains")
	check(row.heartseeker(0.0, 5.0, false, false) > 0.0, "SR6 no minimum")
	check(row.heartseeker(100.0, 40.0, false, false) > row.heartseeker(100.0, 5.0, false, false), "SR6 further is harder")
	check(row.heartseeker(50.0, 5.0, false, true) > row.heartseeker(50.0, 5.0, false, false) * 1.3, "SR6 the Crown")


func test_sr_shot_trace() -> void:
	var feet := PackedVector3Array([Vector3(0, 0, -20), Vector3(0, 0, -10), Vector3(3, 0, -5)])
	var tall := PackedFloat32Array([2.0, 2.0, 2.0])
	var wide := PackedFloat32Array([0.5, 0.5, 0.5])
	var eye := Vector3(0, 1, 0)
	var hits := ShotTrace.all(eye, Vector3.FORWARD, 70.0, feet, tall, wide, 0.1, 0.76)
	check(hits.size() == 2 and hits[0].index == 1 and hits[1].index == 0 and not hits[0].weak, "SR1 everyone on the line, nearest first")
	check(ShotTrace.all(eye, Vector3.FORWARD, 12.0, feet, tall, wide, 0.1, 0.76).size() == 1, "SR1 no further than it reaches")
	check(ShotTrace.all(eye, Vector3.BACK, 70.0, feet, tall, wide, 0.1, 0.76).is_empty(), "SR1 nothing behind you")
	check(ShotTrace.all(Vector3(0, 1.8, 0), Vector3.FORWARD, 70.0, feet, tall, wide, 0.1, 0.76)[0].weak, "SR1 the head is a weak spot")
	check(ShotTrace.all(Vector3(0, 3.0, 0), Vector3.FORWARD, 70.0, feet, tall, wide, 0.1, 0.76).is_empty(), "SR1 over its head is a miss")


func test_sr_class_files() -> void:
	check(not &"stephens_reiver" in ClassData.IDS, "SR13 in no menu and no save")
	var cd := ClassData.of(&"stephens_reiver")
	var kinds := Loadout.kinds_of(cd.load_pool())
	check(cd.id == &"stephens_reiver" and kinds.size() == cd.pool.size(), "SR13 every ability has its file")
	check(Loadout.from_list(cd.default_loadout).invalid_slots(kinds).is_empty(), "SR13 the twelve-key bar holds only what fits")
	FourSpells.on = true
	for way: StringName in [&"", &"fury"]:
		FourSpells.variant = way
		var l := FourSpells.starter(&"stephens_reiver")
		check(l.why_invalid(kinds) == "" and (l.slots[0] == "heartseeker") == (way == &""), "SR9 the first bar is valid, way '%s'" % way)
	FourSpells.variant = &""
	FourSpells.on = false


## Four-spells FS14 to FS16: how the Seer's saplings are counted.
func test_fs_saplings() -> void:
	var g := Saplings.new(5, 15.0, 4.0)
	g.refill()
	check(g.list.size() == 3 and g.missing().is_empty() and g.count(&"willow") == 0, "FS14 one Birch, Rowan and Hawthorn are always yours")
	g.tick(60.0)
	check(g.list.size() == 3, "FS14 your own don't run out")
	g.grow(&"willow")
	g.grow(&"birch")
	g.grow(&"rowan")
	check(g.list.size() == 5 and g.count(&"willow") == 0 and g.missing().is_empty(), "FS14 a sixth pushes out the oldest that isn't your own")
	g.tick(15.1)
	check(g.list.size() == 3, "FS14 the others last 15 seconds")
	var used := g.take(2)
	check(used.size() == 2 and used[0].kind == &"birch" and used[1].kind == &"rowan" and g.list.size() == 1, "FS16 the oldest act first")
	g.tick(3.9)
	check(g.list.size() == 1, "FS14 not back yet")
	g.tick(0.2)
	check(g.list.size() == 2, "FS14 they come back one at a time")
	g.tick(4.1)
	check(g.list.size() == 3 and g.missing().is_empty(), "FS14 until all three are there")
	var s := g.graft()
	check(g.list.size() == 2 and g.list[0] == s and is_equal_approx(s.power, 2.0), "FS20 Graft makes one of two")
	check(g.take(5, func(x: Saplings.Sapling) -> bool: return x.power > 1.0).size() == 1, "FS16 only those that fit")
	for i in 9:
		g.grow(&"willow")
	check(g.list.size() == 5, "FS14 never more than five")
	var gt := load("res://data/tuning/saplings.tres") as SaplingsTuning
	var pool := (load("res://data/classes/ogham_seer.tres") as ClassData).pool
	check(gt.changes.keys().all(func(f: String) -> bool: return f in pool) and gt.grows.keys().all(func(f: StringName) -> bool: return String(f) in pool), "FS14 every change belongs to an ability of hers")
	check(gt.grows.values().all(func(k: StringName) -> bool: return k in Saplings.KINDS), "FS14 and every sapling is a known kind")
	var blank := AbilityData.new()
	for f: String in gt.changes:
		for property: String in gt.changes[f]:
			check(property in blank, "FS14 %s has a %s" % [f, property])


## Four-spells FS7, FS8, FS10: how the Stormcaller's charges are counted.
func test_fs_storm_charges() -> void:
	var c := StormCharges.new(6)
	check(c.add(&"water", 2, 15.0) == 0 and c.add(&"lightning", 3, 15.0) == 0 and c.total() == 5 and not c.is_full(), "FS7 both kinds count together")
	check(c.add(&"lightning", 2, 15.0) == 1 and c.is_full() and c.lightning == 4, "FS7 six is the most, and the rest is given back")
	var half := c.take(true)
	check(half.total() == 6 and c.water == 1 and c.lightning == 2, "FS8 Maelstrom leaves half behind, and you still spend all")
	var all := c.take()
	check(all.total() == 3 and c.total() == 0 and c.take().total() == 0 and c.take_one() == &"", "FS8 spending empties it, and empty is allowed")
	c.add(&"water", 2, 15.0)
	c.add(&"lightning", 4, 15.0)
	c.trim(3)
	check(c.total() == 3 and c.water > 0 and c.lightning > 0, "FS10 three come back, of both kinds")
	check(not c.tick(14.0) and c.tick(1.5) and c.total() == 0 and not c.tick(1.0), "FS7 they fade once")
	var ct := load("res://data/tuning/storm_charges.tres") as StormChargesTuning
	var storm := ClassData.of(&"stormcaller").load_pool()
	check(ct.tooltips.keys().all(func(f: String) -> bool: return storm.has(f)), "FS7 every trial text belongs to an ability")
	check(ct.builds.keys().all(func(f: StringName) -> bool: return storm.has(String(f)) and (storm[String(f)] as AbilityData).carves_rune != &""), "FS7 everything that builds has a kind")


func test_u1_u3_u5_placing() -> void:
	var kinds := _kinds(&"stormcaller")
	var fits_all := true
	for f: String in kinds:
		for i in Loadout.SLOT_COUNT + Loadout.PASSIVE_COUNT:
			if (Loadout.new().place(i, f, kinds) == "") != ((kinds[f] == &"passive") == (i >= Loadout.SLOT_COUNT)):
				fits_all = false
	check(fits_all, "U1 every ability fits every key, and passives fit only passive slots")
	check(Loadout.new().place(0, "barrow_cleave", kinds) != "", "U1 another class's ability is refused")
	var l := _default(&"stormcaller")
	l.place(5, "drench", kinds)
	check(l.slots[5] == "drench" and l.slots[0] == "call_the_thunderhead", "U5 placing a slotted ability swaps the two keys")
	l.place(0, "thunderbird_form", kinds)
	check(l.slots[0] == "thunderbird_form" and l.slots[6] == "call_the_thunderhead" and not l.slots.has("maelstrom"), "U3 a second Ultimate replaces the first, and the key's old ability moves over")
	check(l.is_valid(kinds), "U3 the build still works after that")
	l.slots[1] = "maelstrom"
	check(l.invalid_slots(kinds) == [1], "U3 a save or code with two Ultimates is caught")


func test_u2_u4_u6_what_a_build_needs() -> void:
	var kinds := _kinds(&"stormcaller")
	var l := _default(&"stormcaller")
	check(l.is_valid(kinds) and l.warnings(kinds).is_empty(), "U2 the default Stormcaller build is fine, with no warnings")
	l.clear_slot(4)
	check(l.is_valid(kinds), "U2 one of the two starting spenders is enough")
	l.clear_slot(5)
	check(l.why_invalid(kinds).contains("spender"), "U2 a build with no spender is refused and says so")
	l = _default(&"stormcaller")
	l.slots = _without(l.slots, &"builder", kinds)
	check(l.why_invalid(kinds).contains("builder"), "U2 a build with no builder is refused and says so")
	l = _default(&"stormcaller")
	for i in [7, 8, 9, 10]:
		l.clear_slot(i)
	check(l.is_valid(kinds) and l.warnings(kinds).size() == 3, "U6 no interrupt, movement or guard is only a warning")
	# A pretend second spender: any number may be slotted.
	var two := kinds.duplicate()
	two["tidal_surge"] = &"spender"
	check(_default(&"stormcaller").is_valid(two), "U4 a build can hold two spenders")


func test_u23_ability_pictures() -> void:
	var art := AbilityArt.shared().duplicate() as AbilityArt
	art.show_pictures = true
	var known := {}
	for c: StringName in ClassData.IDS:
		var pool := ClassData.of(c).load_pool()
		for f: String in pool:
			known[String((pool[f] as AbilityData).id)] = true
	var strays: Array[String] = []
	var poor: Array[String] = []
	for f in ResourceLoader.list_directory(art.picture_folder):
		var id := f.get_basename()
		if not known.has(id) or f.get_extension() not in ["png", "jpg"]:
			strays.append(f)
			continue
		var pic := art.picture(id)
		if pic == null or pic.get_width() < 256 or pic.get_width() != pic.get_height() or not pic.get_image().has_mipmaps():
			poor.append(f)
	check(strays.is_empty(), "U23 every picture is a png or jpg named after an ability's id %s" % [strays])
	check(poor.is_empty(), "U23 every picture is square, at least 256 wide, and has smaller copies %s" % [poor])
	var missing := known.keys().filter(func(id: String) -> bool: return art.picture(id) == null)
	check(missing.is_empty(), "U23 every ability has a picture %s" % [missing])
	check(art.picture(&"not_an_ability") == null, "U23 an ability without a picture falls back to its drawing")
	art.show_pictures = false
	check(art.picture(&"lightning_bolt") == null, "U24 with pictures switched off, every ability shows its drawing")


func test_u19_ability_art() -> void:
	var art := AbilityArt.shared()
	for c: StringName in ClassData.IDS:
		var pool := ClassData.of(c).load_pool()
		var looks := {}
		var missing: Array[String] = []
		var same: Array[String] = []
		for f: String in pool:
			var a := pool[f] as AbilityData
			var line: Dictionary = art.abilities.get(String(a.id), {})
			if not art.glyphs.has(line.get("glyph", "")) or not art.schools.has(line.get("tint", "")):
				missing.append(f)
				continue
			var look := "%s %s %s" % [line["glyph"], line["tint"], Loadout.job_of(a)]
			if looks.has(look):
				same.append(f)
			looks[look] = true
		check(missing.is_empty(), "U19 every %s ability has a picture %s" % [c, missing])
		check(same.is_empty(), "U19 no two %s icons look the same %s" % [c, same])
	check(Loadout.KINDS.all(func(k: StringName) -> bool: return art.frames.has(String(k)) and art.glyph_scale.has(String(k))), "U19 every kind of ability has its own outline")


func _default(c: StringName) -> Loadout:
	return Loadout.from_list(ClassData.of(c).default_loadout)


func _without(slots: Array[String], kind: StringName, kinds: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for f in slots:
		out.append("" if kinds.get(f, &"") == kind else f)
	return out


func test_c23_default_loadouts_are_valid() -> void:
	for c: StringName in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var cd := load("res://data/classes/%s.tres" % c) as ClassData
		var l := Loadout.from_list(cd.default_loadout)
		check(l.is_valid(_kinds(c)), "C23 %s default loadout follows the slot rules" % c)
		var full := true
		for i in Loadout.SLOT_COUNT + Loadout.PASSIVE_COUNT:
			if l.slots[i] == "":
				full = false
		check(full, "B20 %s default loadout fills every slot" % c)
		var spenders := l.slots.filter(func(f: String) -> bool: return _kinds(c).get(f, &"") == &"spender")
		check(spenders.size() == 2 and l.slots[4] in spenders, "SP42 %s starts with two spenders, the new one on key 5" % c)


func test_b11_pool_is_append_only() -> void:
	# The first 10 pool entries are the original bar and must never move (build codes use positions).
	var first := {
		&"stormcaller": ["drench", "lightning_bolt", "static_arc", "tidal_surge", "call_the_thunderhead", "maelstrom", "thunderclap", "riptide", "tide_barrier", "rain_ward"],
		&"barrow_knight": ["barrow_cleave", "marrow_rend", "leeching_strike", "rot_field", "barrow_verdict", "deaths_toll", "hollow_bash", "barrow_chains", "grave_call", "bone_wall"],
		&"ogham_seer": ["pebble_shot", "dust_scatter", "grind", "grove_circle", "raise_ogham_stone", "return_from_the_mound", "stones_silence", "willow_step", "rowan_ward", "barkskin_ward"],
	}
	for c: StringName in first:
		var cd := load("res://data/classes/%s.tres" % c) as ClassData
		check(cd.pool.slice(0, 10) == first[c], "B11 %s pool starts with the original 10 in order" % c)
		check(cd.pool.size() <= Loadout.CODE_DIGITS.length() - 1, "B7 %s pool fits in one code character per slot" % c)


func test_b7_b8_build_code_round_trip() -> void:
	for c: StringName in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var cd := load("res://data/classes/%s.tres" % c) as ClassData
		var l := Loadout.from_list(cd.default_loadout)
		var code := l.to_code(c, cd.pool)
		check(code.begins_with("WM1-" + ClassData.of(c).code + "-"), "B7 %s code starts with the version and class: %s" % [c, code])
		var back := Loadout.from_code(code, c, cd.pool, _kinds(c))
		check(back.has("loadout") and (back["loadout"] as Loadout).slots == l.slots, "B8 %s code loads back the same build" % c)
		var lower := Loadout.from_code(" " + code.to_lower() + " ", c, cd.pool, _kinds(c))
		check(lower.has("loadout"), "B7 codes ignore case and spaces")


func test_b9_b10_bad_codes() -> void:
	var cd := load("res://data/classes/stormcaller.tres") as ClassData
	var kinds := _kinds(&"stormcaller")
	var code := Loadout.from_list(cd.default_loadout).to_code(&"stormcaller", cd.pool)
	var typo := code.substr(0, 8) + ("2" if code[8] != "2" else "3") + code.substr(9)
	check(Loadout.from_code(typo, &"stormcaller", cd.pool, kinds).has("error"), "B9 a typo is caught by the check letter")
	check(Loadout.from_code("hello", &"stormcaller", cd.pool, kinds).has("error"), "B9 random text is refused")
	var r := Loadout.from_code(code, &"barrow_knight", cd.pool, kinds, {&"stormcaller": "Stormcaller"})
	check(r.get("error", "") == "This build is for the Stormcaller.", "B10 a code for another class says which class it is for")
	# A build with no spender, made by hand with a valid check letter.
	var l := Loadout.from_list(cd.default_loadout)
	l.slots[4] = ""
	l.slots[5] = ""
	check(Loadout.from_code(l.to_code(&"stormcaller", cd.pool), &"stormcaller", cd.pool, kinds).has("error"), "B9 a code with no spender is refused")
	l = Loadout.from_list(cd.default_loadout)
	l.slots[0] = "static"  # a passive on a key
	check(Loadout.from_code(l.to_code(&"stormcaller", cd.pool), &"stormcaller", cd.pool, kinds).has("error"), "B9 a code with a passive on a key is refused")


func test_c22_loadout_book_save() -> void:
	var cd := load("res://data/classes/stormcaller.tres") as ClassData
	var kinds := _kinds(&"stormcaller")
	var book := LoadoutBook.with_default(Loadout.from_list(cd.default_loadout))
	check(book.loadouts.size() == 3, "C22 three saved loadouts")
	book.loadouts[1].place(4, "tidal_surge", kinds)
	book.active = 1
	var back := LoadoutBook.from_dict(book.to_dict(), Loadout.from_list(cd.default_loadout), kinds)
	check(back.active == 1 and back.current().slots == book.loadouts[1].slots, "C22 saved loadouts and the active one survive a save and load")
	var broken := book.to_dict()
	(broken["loadouts"][2]["slots"] as Array)[0] = "no_such_ability"
	back = LoadoutBook.from_dict(broken, Loadout.from_list(cd.default_loadout), kinds)
	check(back.loadouts[2].slots == cd.default_loadout, "an invalid saved loadout falls back to the default")


func test_fusion_table_is_complete() -> void:
	var f := RuneFusion.new()
	var names: Array[String] = []
	for r in f.table.runes:
		names.append(String(r["name"]))
	check(names.size() == 10, "10 runes in v1")
	var all := true
	for a in names:
		for b in names:
			if not f.table.families.has(RuneFusion.pair_key(a, b)):
				all = false
	check(all and f.table.families.size() == 55, "gearing T1 every one of the 55 rune pairs has a fusion family")
	var sum := 0.0
	for t in f.table.tiers:
		sum += float(t["chance"])
	check(absf(sum - 1.0) < 0.0001, "gearing T1 tier template chances sum to 100%")
	sum = 0.0
	for t in f.table.pure_tiers:
		sum += float(t["chance"])
	check(absf(sum - 1.0) < 0.0001, "gearing T1 Pure tier chances sum to 100%")
	check(f.family("Haste", "Fire") == "Phoenix", "Fire + Haste is Phoenix, in either order")
	var loot := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var drops_known := true
	for r in loot.rune_types:
		if f.rune_info(r).is_empty():
			drops_known = false
	check(drops_known, "every rune stone the dungeon drops is in the rune table")


func _gear() -> Dictionary:
	return {"kind": "gear", "name": "Test Bracers", "rarity": "Green", "slot": "Wrists", "item_level": 100, "rolls": {}}


func test_b13_single_carve() -> void:
	var f := RuneFusion.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var g := _gear()
	var r := f.carve(g, "Haste", RecipeBook.new(), rng)
	var v := float((g["runes"] as Array)[0]["value"])
	check(r["ok"] and v >= 50.0 and v <= 100.0, "B13 one rune rolls inside its range")
	check(not RuneFusion.is_maxed(g), "B13 one rune does not max the piece")


func test_b14_preview_hides_undiscovered() -> void:
	var f := RuneFusion.new()
	var book := RecipeBook.new()
	var g := _gear()
	g["runes"] = [{"rune": "Fire", "value": 3.0}]
	var p := f.preview(g, "Haste", book, &"stormcaller")
	check(p["kind"] == "fusion" and String(p["title"]).ends_with("???"), "R9.1 an undiscovered pair shows ???")
	check((p["lines"] as Array).all(func(l: String) -> bool: return l == "???"), "R9.1 every tier is ??? before discovery")
	book.record("Fire+Haste", "twisted")
	p = f.preview(g, "Haste", book, &"stormcaller")
	check(String(p["title"]).ends_with("Phoenix"), "R9.2 a discovered pair shows its family name")
	check(p["found"] == 1 and p["total"] == 5, "R9.2 the counter shows 1 of 5 found")
	check((p["lines"] as Array)[0] == "???" and String((p["lines"] as Array)[1]).begins_with("Twisted  30%"), "R9.2 found tiers show with chance, unfound stay ???")
	p = f.preview(g, "Haste", book, &"barrow_knight")
	check(p["found"] == 1, "B16 discoveries are shared by every class on the account")


func test_b15_fuse_records_discovery() -> void:
	var f := RuneFusion.new()
	var book := RecipeBook.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var g := _gear()
	f.carve(g, "Fire", book, rng)
	var r := f.carve(g, "Haste", book, rng)
	check(r["ok"] and RuneFusion.is_maxed(g), "R9.3 the second rune fuses and maxes the piece")
	check((g["runes"] as Array).is_empty() and g["fused"]["family"] == "Phoenix", "R9.3 the two runes become one fused rune")
	check(r["new_tier"] and book.has_pair("Fire+Haste"), "R10.1 a first-time tier enters the recipe book")
	var again := f.carve(g, "Crit", book, rng)
	check(not again["ok"], "R9.4 a maxed piece can't be carved")
	var g2 := _gear()
	f.carve(g2, "Frost", book, rng)
	f.carve(g2, "Frost", book, rng)
	check(String(g2["fused"]["family"]) == "Pure Frost" and String(g2["fused"]["tier"]).begins_with("pure"), "same rune twice makes a Pure fusion")


func test_b18_polish() -> void:
	var f := RuneFusion.new()
	var rng := RandomNumberGenerator.new()
	var g := _gear()
	g["enchant"] = "Test Enchant"
	f.carve(g, "Fire", RecipeBook.new(), rng)
	f.carve(g, "Earth", RecipeBook.new(), rng)
	RuneFusion.polish(g)
	check(not RuneFusion.has_runes(g) and g["enchant"] == "Test Enchant", "R11.1 polishing removes every rune and keeps the enchant")
	var bag := Bag.new()
	bag.add({"kind": "material", "name": "Polishing Grit", "count": 1})
	check(RuneFusion.use_material(bag, "Polishing Grit") and bag.count_of("Polishing Grit") == 0, "B18 polishing uses up one Polishing Grit")
	check(not RuneFusion.use_material(bag, "Polishing Grit"), "B18 no Polishing Grit, no polish")
	var saved := bag.to_save()
	var b2 := Bag.new()
	b2.add(g)
	f.carve(b2.items[0], "Storm", RecipeBook.new(), rng)
	var reloaded := Bag.new()
	reloaded.load_from(b2.to_save())
	check(f.describe(reloaded.items[0]) == f.describe(b2.items[0]), "B19 runes survive a save and load")
	check(saved.is_empty(), "the bag is empty after using its only Grit")


func test_b17_book_lists_only_found() -> void:
	var f := RuneFusion.new()
	var book := RecipeBook.new()
	var empty := RecipeBook.page_text(f, book, &"stormcaller")
	check(empty.contains("0 of 55 bargains found") and not empty.contains("Phoenix"), "R10.2 an empty book names nothing")
	book.record("Fire+Haste", "plain")
	var one := RecipeBook.page_text(f, book, &"stormcaller")
	check(one.contains("Phoenix") and one.contains("Plain") and not one.contains("Mythic") and not one.contains("Magma"), "R10.2 the book lists only found pairs and tiers")
	book.record("Fire+Haste", "blessed", &"barrow_knight")
	check(not RecipeBook.page_text(f, book, &"stormcaller").contains("Blessed"), "class-specific discoveries stay with their class")
	var back := RecipeBook.new()
	back.load_from(book.to_save())
	check(back.tier_count() == 2, "the recipe book survives a save and load")


func test_tier_roll_distribution() -> void:
	var f := RuneFusion.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var counts := {}
	for i in 20000:
		var t := RuneFusion.roll_tier(f.table.tiers, rng)
		counts[t["id"]] = int(counts.get(t["id"], 0)) + 1
	check(absf(counts.get("plain", 0) / 20000.0 - 0.60) < 0.02, "tier rolls: Plain about 60%")
	check(absf(counts.get("twisted", 0) / 20000.0 - 0.30) < 0.02, "tier rolls: Twisted about 30%")
	check(absf(counts.get("mythic", 0) / 20000.0 - 0.01) < 0.005, "tier rolls: Mythic about 1%")


## Group roles spec G1, G3, G5: the threat table picks the top, sticks unless beaten by 10%, drops the dead.
func test_threat_table() -> void:
	var a := RefCounted.new()
	var b := RefCounted.new()
	var t := ThreatTable.new()
	t.switch_margin = 0.1
	check(t.pick() == null, "G3 an empty table has no target")
	t.add(a, 1000.0)
	check(t.pick() == a, "G1 damage puts you on the table and makes you the target")
	t.add(b, 1050.0)
	check(t.pick() == a, "G3 5% more threat doesn't take the target over")
	t.add(b, 100.0)
	check(t.pick() == b, "G3 more than 10% more threat takes the target over")
	var knight := RefCounted.new()
	var dps := RefCounted.new()
	var t2 := ThreatTable.new()
	for i in 10:
		t2.add(knight, 1000.0 * 5.0)
		t2.add(dps, 1000.0)
	check(t2.pick() == knight, "G7 equal damage: the 5x tank holds the enemy")
	var dead := {b: true}
	check(t.pick(func(w: Object) -> bool: return not dead.has(w)) == a, "G5 a dead member drops off and the next highest is attacked")
	check(not t.has(b), "G5 the dead member is removed from the table")
	t.clear()
	check(t.is_empty() and t.pick() == null, "G5 a reset empties the table")


## Group roles spec G6: taunt goes 10% above the top and forces the target for its duration.
## A friend who leaves the party mid-fight must not break the enemies they were fighting.
func test_threat_forgets_who_left() -> void:
	var t := ThreatTable.new()
	var stays := Node.new()
	var leaves := Node.new()
	t.add(stays, 10.0)
	t.add(leaves, 100.0)
	t.taunt(leaves, 3.0)
	leaves.free()
	check(t.pick() == stays, "G3 an enemy turns to whoever is left when its target leaves the game")
	check(t.size() == 1 and t.top_threat() == 10.0 and not t.is_forced(), "G3 the one who left is off the threat table")
	stays.free()


func test_taunt() -> void:
	var tank := RefCounted.new()
	var dps := RefCounted.new()
	var t := ThreatTable.new()
	t.add(dps, 10000.0)
	t.add(tank, 2000.0)
	check(t.pick() == dps, "before the taunt the DPS has the enemy")
	t.taunt(tank, 3.0, 0.1)
	check(is_equal_approx(t.threat_of(tank), 11000.0), "G6 taunt puts the tank 10% above the top threat")
	check(t.pick() == tank, "G6 the taunted enemy attacks the tank")
	t.add(dps, 50000.0)
	check(t.pick() == tank, "G6 the taunt holds even if the DPS pulls far ahead")
	t.tick(3.1)
	check(t.pick() == dps, "G6 after the taunt, threat decides again")
	check(is_equal_approx(t.share(tank), 11000.0 / 60000.0), "G11 share of the top threat")


## Group roles spec G9, G15 to G19: party buffs are slotted passives, apply to their owner solo
## too, never stack within a family, and classes are not symmetric.
func test_group_buffs() -> void:
	var solo := GroupBuffs.active([&"grave_warcry"])
	check(solo.size() == 1, "G9 solo: your own party buff applies to you")
	var trio := GroupBuffs.active([&"grave_warcry", &"sap_blessing", &"squall_hex"])
	check(trio.size() == 2 and not (&"squall_hex" in trio), "G18 a curse is not a party buff")
	var two := GroupBuffs.active([&"sap_blessing", &"sap_blessing"])
	check(two.size() == 1, "G9 the same buff never stacks")
	var m := GroupBuffs.multipliers(trio)
	check(is_equal_approx(m["physical_damage"], 1.05) and is_equal_approx(m["mana_regen"], 1.15) and is_zero_approx(m["regen_per_second"]), "G17 Grave Warcry +5% physical, Sap Blessing +15% Mana and Sap regen")
	var none := GroupBuffs.multipliers([] as Array[StringName])
	check(is_equal_approx(none["physical_damage"], 1.0) and is_equal_approx(none["mana_regen"], 1.0), "G8 no buffs, no change")
	var counts := {}
	for c: StringName in ClassData.IDS:
		var opts: Array = GroupBuffs.options(c)
		counts[opts.size()] = true
		for id: StringName in opts:
			var d := GroupBuffs.data(id)
			check(d != null and d.class_id == c and d.description != "" and d.family != &"", "G15 %s loads, belongs to %s and names its family" % [id, c])
	check(counts.size() > 1, "G19 classes don't all get the same number of options")
	check(GroupBuffs.active([&"squall_hex"]).is_empty(), "G19 the Stormcaller brings a curse, no party buff")
	for f in ["shieldbearer", "mender", "striker"]:
		var d := load("res://data/party/%s.tres" % f) as PartyBotData
		check(d != null and d.max_health > 0.0, "G14 party bot %s loads" % f)
	var tank := load("res://data/party/shieldbearer.tres") as PartyBotData
	check(tank.role == &"tank" and is_equal_approx(tank.threat_multiplier, 5.0) and tank.taunt_cooldown > 0.0, "G12 the Shieldbearer is a 5x threat tank that taunts")


# ---------------------------------------------------------------- online co-op (specs/online-coop)

func test_n11_registry_ids_follow_build_order() -> void:
	var host := NetRegistry.new()
	var friend := NetRegistry.new()
	var a := RefCounted.new()
	var b := RefCounted.new()
	check(host.add(a) == 1 and host.add(b) == 2, "N11 ids are handed out in build order")
	check(friend.add(RefCounted.new()) == 1, "N11 another machine building the same level gets the same ids")
	var add := RefCounted.new()
	var id := host.add(add, true)
	check(host.dynamic_ids == [id], "N11 enemies made after loading are remembered as dynamic")
	var copy := RefCounted.new()
	friend.add_with_id(copy, id)
	check(friend.get_obj(id) == copy, "N11 a client copy is stored under the host's id")
	check(friend.add(RefCounted.new()) == id + 1, "N11 later ids never reuse a copied id")
	host.remove(id)
	check(host.get_obj(id) == null and host.dynamic_ids.is_empty(), "N11 a removed enemy is forgotten")
	host.reset()
	check(host.size() == 0 and host.add(a) == 1, "N11 a new level starts again from id 1")


func test_n33_steam_friends_list() -> void:
	var steam := FakeSteam.new()
	steam.people = {
		11: {"name": "Zed", "state": 1, "game": {"id": 480, "lobby": 900}},
		12: {"name": "Abe", "state": 1, "game": {}},
		13: {"name": "Gone", "state": 0, "game": {}},
		14: {"name": "Bea", "state": 3, "game": {"id": 570, "lobby": 901}},
		15: {"name": "Cal", "state": 1, "game": {"id": 480, "lobby": "No valid lobby"}}}
	var party := SteamParty.new()
	check(party.friends().is_empty() and not party.is_ready(), "N31 without Steam the list is empty and nothing breaks")
	party.use(steam)
	var rows := party.friends()
	check(rows.map(func(r: Dictionary) -> String: return r["name"]) == ["Zed", "Abe", "Bea", "Cal"], "N33 friends in a party come first, then by name, and nobody offline")
	check(rows[0]["lobby"] == 900 and rows[2]["lobby"] == 0 and rows[3]["lobby"] == 0, "N33 only a party in this game can be joined")
	check(not party.invite(12), "N33 no invites before you host")
	party.lobby_id = 77
	check(party.invite(12) and steam.asked == [["invite", 77, 12]], "N33 an invite goes to that friend for our lobby")
	party.free()
	steam.free()


func test_n32_steam_answers_we_no_longer_want() -> void:
	var steam := FakeSteam.new()
	var party := SteamParty.new()
	party.use(steam)
	steam.lobby_created.emit(1, 50)
	steam.lobby_joined.emit(51, 0, false, 1)
	check(steam.asked == [["leave", 50], ["leave", 51]] and party.lobby_id == 0, "N32 a late lobby is left again")
	steam.asked.clear()
	party.join(60)
	steam.lobby_data = {"game": "someone else"}
	steam.lobby_joined.emit(60, 0, false, 1)
	check(steam.asked == [["join", 60], ["leave", 60]] and party.lobby_id == 0, "N32 another game's lobby is left again")
	steam.asked.clear()
	party.join(61)
	steam.lobby_joined.emit(61, 0, false, 4)
	check(party.lobby_id == 0 and Net.status_text.contains("full"), "N32 a full lobby says so")
	party.free()
	steam.free()


func test_n34_joining_from_steam_waits_for_a_character() -> void:
	var steam := FakeSteam.new()
	var party := SteamParty.new()
	party.use(steam)
	steam.join_requested.emit(70, 11)
	check(steam.asked.is_empty(), "N34 no join while no character is in the world")
	party.join_pending()
	party.join_pending()
	check(steam.asked == [["join", 70]], "N34 it joins once when the level is ready")
	check(SteamParty.lobby_from_args(["+connect_lobby", "109775"]) == 109775, "N34 Steam's start-up number is read")
	check(SteamParty.lobby_from_args(["+connect_lobby"]) == 0 and SteamParty.lobby_from_args([]) == 0, "N34 no number means no lobby")
	party.free()
	steam.free()


func test_net_codec_round_trip() -> void:
	var p := {"pos": Vector3(1, 2, 3), "yaw": 0.5, "health": 7500.0, "max_health": 10000.0, "dead": false,
		"moving": true, "class_id": &"ogham_seer", "cast_name": "Rowan Ward", "cast_progress": 0.4,
		"carrying": &"hunt_rune", "auras": [["soaked", 12.0, 0.0]]}
	var back := NetCodec.decode_player(NetCodec.encode_player(p))
	check(back["pos"] == Vector3(1, 2, 3) and back["moving"] and not back["dead"], "N9 player position and flags survive packing")
	check(back["class_id"] == &"ogham_seer" and back["carrying"] == &"hunt_rune", "N9 class and carried rune survive packing")
	var e := {"id": 7, "pos": Vector3(4, 0, -9), "health": 1200.0, "max_health": 9000.0, "in_combat": true,
		"engaged": true, "interruptible": true, "phase": 2, "cast_name": "Brine Bolt", "cast_total": 2.0, "cast_remaining": 0.5}
	var eb := NetCodec.decode_enemy(NetCodec.encode_enemy(e))
	check(eb["id"] == 7 and eb["in_combat"] and eb["engaged"] and eb["interruptible"] and not eb["dead"], "N11 enemy flags survive packing")
	check(eb["phase"] == 2 and eb["cast_name"] == "Brine Bolt" and is_equal_approx(eb["cast_remaining"], 0.5), "N11 boss phase and casts survive packing")
	check(NetCodec.party_index([3, 1, 2], 1) == 0 and NetCodec.party_index([3, 1, 2], 3) == 2, "N8 the host spawns first, friends in join order")


func test_n4_n5_n6_join_refusals() -> void:
	check(NetCodec.refuse_reason("v1", "v1", 1, 5, false) == "", "N2 a friend may join a party of 1 in town")
	check(NetCodec.refuse_reason("v1", "v1", 5, 5, false).contains("full (5"), "N4 a 6th player is refused")
	check(NetCodec.refuse_reason("v1", "v1", 2, 5, true).contains("dungeon"), "N5 no joining while the host is in a dungeon")
	check(NetCodec.refuse_reason("v1", "v2", 1, 5, false).contains("v2"), "N6 a different version is refused and named")


func test_net_aura_snapshot_keeps_pending() -> void:
	var sent: Array = []
	var a := NetAuraSet.new(func(kind: StringName, args: Array) -> void: sent.append([kind, args]))
	a.apply(&"taunted", 3.0)
	check(sent.size() == 1 and sent[0][0] == &"apply", "N13 an aura put on a copy is sent to its owner")
	a.load_snapshot([["soaked", 10.0, 0.0]])
	check(a.has(&"soaked") and a.has(&"taunted"), "N13 a snapshot in flight doesn't wipe an aura just applied")
	a.tick(20.0)
	check(sent.size() == 1, "N13 auras running out on a copy are not sent")
	check(NetAuraSet.to_snapshot(a).is_empty(), "auras expire on the copy too")


# ---------------------------------------------------------------- stats in fights (gearing spec R17 to R23)

func _statted(slot: String, rolls: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var d := {"kind": "gear", "name": "Test Piece", "rarity": "Blue", "slot": slot, "item_level": 105, "rolls": rolls}
	d.merge(extra)
	return d


func test_r17_r18_new_gear() -> void:
	var t := GearTuning.get_default()
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	check(t.level_of("Green") < t.level_of("Blue") and t.level_of("Blue") < t.level_of("Purple"), "R17.1 a rarer piece has a higher item level")
	for rarity in table.rarity_order:
		check(t.rarity_item_level.has(rarity) and t.rolled_stats.has(rarity), "R17.1 %s has an item level and a number of stats" % rarity)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var in_range := true
	var middle := t.middle_roll(110)
	for n in 300:
		var g := GearItem.create("X", "Head", "Purple", 110, table.stat_weights, rng)
		in_range = in_range and (g["rolls"] as Dictionary).size() == 2
		for v: float in (g["rolls"] as Dictionary).values():
			in_range = in_range and v >= floorf(middle * t.roll_low) and v <= ceilf(middle * t.roll_high)
	check(in_range, "R18.1 two different stats, each 80% to 120% of the middle roll")
	check((GearItem.create("X", "Head", "White", 95, table.stat_weights, rng)["rolls"] as Dictionary).size() == 1, "R18.1 White rolls one stat")
	check(t.middle_roll(110) > t.middle_roll(100), "R18.1 higher item levels roll more points")
	check(GearItem.rolls_text(_statted("Head", {"Crit": t.middle_roll(105) * 1.15})).contains(GearItem.WELL_ROLLED_COLOR) \
		and not GearItem.rolls_text(_statted("Head", {"Crit": t.middle_roll(105)})).contains(GearItem.WELL_ROLLED_COLOR), "R18.2 only a good roll is gold")


func test_r18_stats_add_up() -> void:
	var t := GearTuning.get_default()
	var none := GearStats.new()
	check(none.power_bonus() == 0.0 and none.crit_chance() == 0.0 and none.haste() == 0.0 and none.element_bonus(&"lightning", true, false) == 0.0 and none.summary().is_empty(), "R18.5 no gear stats change nothing")
	var g := GearStats.of([_statted("Head", {"Crit": 60.0}), _statted("Feet", {"Crit": 40.0, "Mastery": 50.0}),
		_statted("Hands", {}, {"enchant": "Enchant Hands: Tidebound", "runes": [{"rune": "Crit", "value": 60.0}]})], &"stormcaller")
	check(is_equal_approx(g.stat("Crit"), 200.0) and is_equal_approx(g.crit_chance(), 2.0 * t.crit_per_100), "R13.1 random stats, an enchant and a vow on the same stat add up")
	check(is_equal_approx(g.mastery(), 0.5 * t.mastery_per_100[&"stormcaller"]), "R18.3 Mastery uses the class's own number")
	for c in ClassData.IDS:
		check(t.mastery_per_100.has(c) and t.mastery_text.has(c), "R18.3 Mastery does something for %s" % c)
	var tough := GearStats.of([_statted("Head", {"Versatility": 1000000.0})])
	check(is_equal_approx(tough.damage_reduction(), t.max_damage_reduction), "R18.3 Versatility's damage reduction has a cap")


func test_r19_element_vows() -> void:
	var t := GearTuning.get_default()
	var storm := GearStats.of([_statted("Head", {}, {"runes": [{"rune": "Storm", "value": 2.0}]})])
	var on_own := storm.element_bonus(&"lightning", false, false)
	check(is_equal_approx(on_own, 0.02), "R19.1 a 2% Storm vow adds 2% to lightning")
	check(is_equal_approx(storm.element_bonus(&"physical", false, false), 0.02 * t.off_school_share), "R19.1 and half of that to any other hit")
	check(storm.element_bonus(&"lightning", true, false) > on_own, "R19.2 Storm is stronger on Soaked enemies")
	var fire := GearStats.of([_statted("Head", {}, {"runes": [{"rune": "Fire", "value": 2.0}]})])
	check(fire.element_bonus(&"physical", true, false) < fire.element_bonus(&"physical", false, false), "R19.2 water weakens Fire")
	check(fire.element_bonus(&"physical", false, false, 3.0) > fire.element_bonus(&"physical", false, false), "R21.2 the ember adds Fire")
	for r in RuneFusion.new().table.runes:
		check((r["kind"] == "element") == t.element_schools.has(r["name"]) and (r["kind"] == "element" or r["name"] in GearStats.STATS), "every vow does something: %s" % r["name"])


func test_r20_enchants_and_sets() -> void:
	var hub := load("res://data/hub/runewick.tres") as HubData
	var worn: Array = []
	for slot in ["Hands", "Feet", "Chest", "Legs"]:
		worn.append(_statted(slot, {}, {"enchant": "Enchant %s: Tidebound" % slot}))
		var g := GearStats.of(worn)
		check((g.effect("soaked_power") > 0.0) == (worn.size() >= 2) and (g.effect("water_heal") > 0.0) == (worn.size() >= 4), "R7.1 Tidebound with %d pieces" % worn.size())
	for recipe: String in hub.enchant_recipes:
		var r: Dictionary = hub.enchant_recipes[recipe]
		check(_known_bonus(r) and (r.has("stats") or r.has("effects")), "R20.1 %s gives something real" % recipe)
		check(not Workshop.recipe_effect(hub, recipe).contains("not designed"), "R20.2 %s says what it gives" % recipe)
		check(not r.has("set") or hub.enchant_sets.has(r["set"]), "R7.1 the set of %s exists" % recipe)
	for set_name: String in hub.enchant_sets:
		for n: int in hub.enchant_sets[set_name]:
			check(_known_bonus(hub.enchant_sets[set_name][n]) and hub.enchant_sets[set_name][n].has("text"), "R7.1 %s %d pieces is a real bonus with a text" % [set_name, n])


## True when every stat and effect named here is one the game knows.
func _known_bonus(b: Dictionary) -> bool:
	return b.get("stats", {}).keys().all(func(k: String) -> bool: return k in GearStats.STATS) \
		and b.get("effects", {}).keys().all(func(k: String) -> bool: return k in GearStats.EFFECTS)


func test_r21_bargains() -> void:
	var f := RuneFusion.new()
	var phoenix := func(tier: String) -> GearStats:
		return GearStats.of([_statted("Head", {}, {"fused": {"a": "Fire", "b": "Haste", "tier": tier, "values": [2.0, 80.0]}})])
	var plain: GearStats = phoenix.call("plain")
	check(is_equal_approx(plain.element("Fire"), 2.0) and is_equal_approx(plain.stat("Haste"), 80.0) and plain.twists.is_empty(), "R21 a Plain bargain gives both vows")
	check((phoenix.call("twisted") as GearStats).twist(&"burning") == 1 and (phoenix.call("blessed") as GearStats).twist(&"ember") == 1 and (phoenix.call("mythic") as GearStats).twist(&"rebirth") == 1, "R21 each Phoenix tier has its twist")
	var wave := GearStats.of([_statted("Head", {}, {"fused": {"a": "Crit", "b": "Crit", "tier": "pure_fluctuating", "values": [150.0]}})])
	check(is_equal_approx(wave.wave_points(0.0), 10.0) and is_equal_approx(wave.wave_points(20.0), 30.0) and is_equal_approx(wave.wave_points(35.0), 15.0), "R21.4 +10 to +30 and back, 1 a second")
	check(wave.stat("Crit") >= 160.0, "R21.4 a fluctuating Pure vow adds its wave")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var found := false
	for n in 60:
		var g := _gear()
		f.carve(g, "Crit", RecipeBook.new(), rng)
		f.carve(g, "Crit", RecipeBook.new(), rng)
		if g["fused"]["tier"] != "pure_drained":
			continue
		found = true
		var stat: String = g["fused"]["drains"]
		check(stat != "Crit" and stat in GearStats.SECONDARIES, "R21.4 a drain never hits its own stat")
		var with_other := GearStats.of([g, _statted("Feet", {stat: 100.0})])
		check(is_equal_approx(with_other.stat(stat), 100.0 * (1.0 - f.table.pure_drain_fraction)), "R21.4 a drained Pure vow takes 5% of the other stat")
		break
	check(found, "R21.4 found a drained Pure vow to test")


func test_r22_comparing() -> void:
	var a := _statted("Head", {"Crit": 41.0})
	var b := _statted("Head", {"Haste": 39.0}, {"runes": [{"rune": "Storm", "value": 1.5}]})
	var text := GearStats.difference_text(a, b)
	check(text.contains("+41 Crit") and text.contains("-39 Haste") and text.contains("-1.5% Storm"), "R22.2 swapping shows what you win and lose, vows too: " + text)
	check(GearStats.difference_text(a, a) == "", "R22.2 the same piece changes nothing")


func test_r23_old_gear() -> void:
	var bag := Bag.new()
	bag.load_from([{"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100, "stats": "+40 Crit, +36 Haste", "runes": [{"rune": "Storm", "value": 4.0}]},
		{"kind": "gear", "name": "Old Mark Belt", "rarity": "Purple", "slot": "Waist", "item_level": 123, "stats": ""}])
	var g := bag.items[0]
	check(int(g["item_level"]) == 105 and g["rolls"].keys() == ["Crit", "Haste"] and float(g["rolls"]["Crit"]) == 44.0, "R23.1 an old piece keeps its stats, at its rarity's item level %s" % g)
	check(is_equal_approx(float(g["runes"][0]["value"]), 2.4), "R23.1 an old element vow comes down to today's range")
	check(int(bag.items[1]["item_level"]) == 123, "R23.1 no item level ever goes down")
	var again := Bag.new()
	again.load_from(bag.to_save())
	check(again.items[0] == g, "R23.1 loading twice changes nothing more")
	var eq := Equipment.new(_prog())
	eq.fill_starter()
	eq.item_in("Head")["enchant"] = "Enchant Head: Stormbrand Crown"
	var b2 := Bag.new()
	b2.add(_statted("Head", {}))
	eq.equip_from_bag(b2, 0)
	check(b2.used() == 1, "WG2.2 starter gear with an enchant isn't thrown away")


# ---------------------------------------------------------------- weekly goals and gear progression

func _prog() -> ProgressionTuning:
	return load("res://data/progression/progression.tres") as ProgressionTuning


func _worn_piece(slot: String, ilvl: int, gear_name: String = "Test Piece") -> Dictionary:
	return {"kind": "gear", "name": gear_name, "rarity": "Blue", "slot": slot, "item_level": ilvl, "rolls": {}}


func test_wg1_wg3_gear_score_and_power() -> void:
	var t := _prog()
	var eq := Equipment.new(t)
	eq.fill_starter()
	check(eq.slots.size() == 8 and eq.item_level_in("Feet") == 95, "WG1.1 a new save wears the 95 starter set in all 8 slots")
	check(is_equal_approx(eq.gear_score(), 95.0), "WG3.1 gear score is the average item level")
	check(is_equal_approx(eq.power(), 0.5), "WG3.2 score 95 gives 50% power")
	for s in t.slots:
		eq.wear(_worn_piece(s, 100))
	check(is_equal_approx(eq.power(), 0.6), "WG3.2 score 100 gives 60% power")
	check(is_equal_approx(Equipment.power_for_score(t, 107.5), 0.825), "WG3.2 power is a straight line between points")
	check(is_equal_approx(Equipment.power_for_score(t, 115.0), 1.0) and is_equal_approx(Equipment.power_for_score(t, 200.0), Equipment.power_for_score(t, 130.0)), "WG3.2 score 115 gives 100% power, and power is flat past the top")
	eq.wear(_worn_piece("Chest", 110))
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
	bag.add(_worn_piece("Hands", 100, "Barnacle-Grip Gauntlets"))
	check(eq.upgrade_amount(bag.items[1]) == 5, "WG2.3 a 100 piece over a 95 one is a +5 upgrade")
	check(not eq.equip_from_bag(bag, 0), "WG2.1 materials can't be worn")
	check(eq.equip_from_bag(bag, 1), "WG2.1 clicking gear wears it")
	check(eq.item_in("Hands")["name"] == "Barnacle-Grip Gauntlets", "WG2.1 the piece is now worn")
	check(bag.used() == 1, "WG2.2 swapped-out starter gear is thrown away")
	bag.add(_worn_piece("Hands", 105, "Better Gauntlets"))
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
		eq.wear(_worn_piece(s, 105))
	eq.wear(_worn_piece("Feet", 100))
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


## Mark ladder spec (specs/mark-ladder/spec.md).
func test_mark_ladder() -> void:
	var l := MarkLadder.load_default()
	check(l != null and l.max_mark == 10, "L3 marks.tres loads with 10 Marks")
	check(is_equal_approx(l.health_scale(0), 1.0) and is_equal_approx(l.damage_scale(0), 1.0), "L3 Normal has no Mark scaling")
	check(is_equal_approx(l.health_scale(1), 1.4) and is_equal_approx(l.damage_scale(1), 1.25), "L3 Mark 1 matches old Hard (+40% health, +25% damage)")
	check(is_equal_approx(l.health_scale(5), 1.4 * pow(1.1, 4)), "L3 health grows 10% per Mark, compounding")
	check(l.health_scale(12) == l.health_scale(10), "L3 Marks above the cap scale like the cap")
	var par := l.par_for(&"saltgrave")
	check(is_equal_approx(par, 1500.0), "L6 Saltgrave par is 25:00")
	check(l.upgrade_for(par * 0.5, par) == 3, "L6 under 60% of par gives +3")
	check(l.upgrade_for(par * 0.7, par) == 2, "L6 under 80% of par gives +2")
	check(l.upgrade_for(par * 0.95, par) == 1, "L6 under par gives +1")
	check(l.upgrade_for(par + 1.0, par) == 0, "L6 over par gives +0")
	# 2026-12-22 is a Tuesday. One second before midnight UTC is still the old week.
	var tue := 1797897600.0
	check(MarkLadder.week_index(tue) == MarkLadder.week_index(tue - 1.0) + 1, "L8 the week changes at Tuesday 00:00 UTC")
	check(MarkLadder.week_index(tue + 6.9 * 86400.0) == MarkLadder.week_index(tue), "L8 the week lasts until next Tuesday")
	check(l.schedule_row(0) == l.schedule_row(l.schedule.size()), "L8 the schedule loops")
	check(l.affixes_for(1, 0).is_empty(), "L9 Mark 1 has no affixes")
	check(l.affixes_for(2, 0) == [&"hardened"], "L9 Mark 2 has the week's focus affix")
	check(l.affixes_for(4, 0) == [&"hardened", &"rallying"], "L9 Mark 4 adds the first rotating affix")
	check(l.affixes_for(7, 0) == [&"hardened", &"rallying", &"wyrdfall"], "L9 Mark 7 adds the second rotating affix")
	var hardened: Array[StringName] = [&"hardened"]
	var crowned: Array[StringName] = [&"crowned"]
	check(is_equal_approx(l.affix_scale(hardened, &"trash_health"), 1.2) and is_equal_approx(l.affix_scale(hardened, &"boss_health"), 1.0), "L10 Hardened toughens trash, not bosses")
	check(is_equal_approx(l.affix_scale(crowned, &"boss_health"), 1.3) and is_equal_approx(l.affix_scale(crowned, &"trash_damage"), 1.0), "L10 Crowned toughens bosses, not trash")
	for id in [&"hardened", &"crowned", &"rallying", &"runeburst", &"wyrdfall", &"downpour"]:
		check(l.affix_name(id) != "" and l.affix_text(id) != "", "L9 affix %s has a name and text" % id)
	check(l.item_level_bonus(0) == 0 and l.item_level_bonus(1) == 0 and l.item_level_bonus(10) == 18, "L15 +2 item levels per Mark above Mark 1")
	var table := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var levels_right := true
	for n in 40:
		for it: Dictionary in LootRoller.roll(table, "brannoc", 4, 0, 0, [], rng)["items"]:
			if it["kind"] == "gear":
				levels_right = levels_right and it["rarity"] in ["Blue", "Purple"] and int(it["item_level"]) == GearTuning.get_default().level_of(it["rarity"], 6)
	check(levels_right, "L15 Mark 4 gear is one rarity up, at that rarity's item level + 6")
	check(MarkLadder.next_mark(1, 3) == 2 and MarkLadder.next_mark(3, 3) == 1 and MarkLadder.next_mark(1, 1) == 1, "L1 the Mark Stone steps up and wraps to Mark 1")
	check(MarkLadder.next_mark(0, 2, true) == 1 and MarkLadder.next_mark(1, 2, true) == 2 and MarkLadder.next_mark(2, 2, true) == 0, "H27 the stone at the bell goes from Normal up to the highest Mark and back to Normal")
	var looks: Array[int] = []
	for m in MarkLadder.load_default().max_mark + 1:
		looks.append(MarkLadder.load_default().gate_look(m))
	check(looks == ([0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3] as Array[int]), "H28 the entrance has four looks: Normal, Mark 1 to 3, 4 to 6, 7 to 10")


# ---------------------------------------------------------------- cosmetics spec


func test_k2_name_rules() -> void:
	check(CharacterLook.name_problem("Sigrun") == "", "K2 a plain name is fine")
	check(CharacterLook.name_problem("Ó Briain") == "", "K2 accented letters and one space are fine")
	check(CharacterLook.name_problem("Ka") != "", "K2 too short")
	check(CharacterLook.name_problem("Abcdefghijklmnopq") != "", "K2 too long (17)")
	check(CharacterLook.name_problem("Thor2") != "", "K2 no digits")
	check(CharacterLook.name_problem("-Bran") != "" and CharacterLook.name_problem("Bran'") != "", "K2 no leading or trailing join")
	check(CharacterLook.name_problem("Mac an-Rí") != "", "K2 only one space, ' or -")
	check(CharacterLook.name_problem("Bjo_rn") != "", "K2 no symbols")


func test_k4_random_keeps_name_and_class() -> void:
	var opts := load(CreationOptions.PATH) as CreationOptions
	var l := CharacterLook.new()
	l.char_name = "Aife"
	l.set_slot(&"ogham_seer", "outfit", &"outfit_traveller")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := {}
	for i in 40:
		l.randomize_body(opts, rng)
		seen[l.hair_style] = true
		var counts := opts.counts()
		for f in CharacterLook.BODY_FIELDS:
			if int(l.get(f)) < 0 or int(l.get(f)) >= int(counts[f]):
				check(false, "K4 %s stays inside its list" % f)
				return
	check(seen.size() > 3, "K4 random rolls different hair styles")
	check(l.char_name == "Aife" and l.get_slot(&"ogham_seer", "outfit") == &"outfit_traveller", "K4 random keeps the name and wardrobe")
	var back := CharacterLook.from_save(l.to_save())
	check(back.to_save() == l.to_save(), "K5 a look saves and loads unchanged")


func test_k9_k11_wardrobe_per_class() -> void:
	var cat := load(CosmeticCatalog.PATH) as CosmeticCatalog
	var opts := load(CreationOptions.PATH) as CreationOptions
	var staffs := cat.looks_for(&"weapon", &"ogham_seer").map(func(it): return it.id)
	var swords := cat.looks_for(&"weapon", &"barrow_knight").map(func(it): return it.id)
	check(&"weapon_witchbone" in staffs and not (&"weapon_witchbone" in swords), "K9 staffs are not listed for the Barrow Knight")
	var l := CharacterLook.new()
	l.set_slot(&"stormcaller", "outfit", &"outfit_traveller")
	l.set_slot(&"barrow_knight", "outfit", &"outfit_hauberk")
	check(l.get_slot(&"stormcaller", "outfit") == &"outfit_traveller" and l.get_slot(&"barrow_knight", "outfit") == &"outfit_hauberk", "K11 each class keeps its own outfit")
	check(l.get_slot(&"ogham_seer", "head") == &"head_class", "K11 a class with no choice wears its class look")
	l.set_slot(&"barrow_knight", "weapon", &"weapon_witchbone")
	var m := l.model_look(&"barrow_knight", {"body": Color.RED, "trim": Color.BLUE}, opts, cat)
	check(m["weapon"] == &"class", "K9 a look the class can't wear falls back to the class look")
	l.set_slot(&"barrow_knight", "dye_main", &"dye_woad")
	m = l.model_look(&"barrow_knight", {"body": Color.RED, "trim": Color.BLUE}, opts, cat)
	check(m["body"] == cat.find(&"dye_woad").color and m["trim"] == Color.BLUE, "K10 the main dye paints the body, trim keeps class colours")


func test_k14_every_cosmetic_has_a_source() -> void:
	var cat := load(CosmeticCatalog.PATH) as CosmeticCatalog
	var loot := load("res://data/dungeons/saltgrave/loot.tres") as LootTable
	var names: Array = []
	for b in loot.bosses.values():
		names.append_array(b.get("items", []))
		for k in ["orange", "cyan"]:
			if b.has(k):
				names.append(b[k])
	var problems := cat.problems(names, SaltgraveFeats.FEATS.keys())
	for p in problems:
		print("       ", p)
	check(problems.is_empty(), "K14 every cosmetic has a real in-game source (%d cosmetics)" % cat.items.size())
	var feat_titles := 0
	for it in cat.of_kind(CosmeticItem.Kind.TITLE):
		if it.source == CosmeticItem.Source.FEAT:
			feat_titles += 1
	check(feat_titles == SaltgraveFeats.FEATS.size(), "K12 every Saltgrave feat has a title")
	for slot in CosmeticCatalog.SLOTS:
		for c in ClassData.IDS:
			var starters := cat.looks_for(slot, c).filter(func(it): return it.source == CosmeticItem.Source.STARTER)
			if starters.is_empty():
				check(false, "K7 %s has a starter %s look" % [c, slot])


func test_k15_cosmetics_carry_no_stats() -> void:
	var allowed := ["id", "kind", "slot", "classes", "display_name", "color", "model_key", "source", "source_id", "source_count"]
	var extra: Array = []
	for p in CosmeticItem.new().get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not (p["name"] in allowed):
			extra.append(p["name"])
	check(extra.is_empty(), "K15 cosmetic data has no stat fields %s" % [extra])


func test_k12_k16_unlocks() -> void:
	var cat := load(CosmeticCatalog.PATH) as CosmeticCatalog
	var c := CosmeticCollection.new()
	var fresh := c.refresh(cat, 0, 0)
	check(c.is_unlocked(&"outfit_traveller") and not c.is_unlocked(&"title_shipshape"), "K14 starters unlock at once, earned ones don't")
	check(fresh.size() == c.unlocked.size(), "K16 refresh reports each new unlock")
	c.feats_done["shipshape"] = true
	fresh = c.refresh(cat, 0, 0)
	check(fresh.size() == 1 and fresh[0].id == &"title_shipshape", "K12 a feat unlocks its title")
	c.looted["Drowned Jarl's Helm"] = true
	c.bosses_killed["brannoc"] = true
	c.refresh(cat, 0, 0)
	check(c.is_unlocked(&"head_jarl") and c.is_unlocked(&"dye_drowned_teal") and c.is_unlocked(&"weapon_cleaver"), "K14 loot and boss kills unlock looks and dyes")
	c.refresh(cat, 9, 1)
	check(c.is_unlocked(&"title_clear_10") and c.is_unlocked(&"title_hard_1") and not c.is_unlocked(&"title_clear_50"), "K14 clear counts include Hard clears")
	var back := CosmeticCollection.from_save(c.to_save())
	check(back.unlocked.size() == c.unlocked.size() and back.refresh(cat, 0, 0).is_empty(), "K16 unlocks survive a save and are never taken away")


func _hub_data() -> HubData:
	return load("res://data/hub/runewick.tres") as HubData


func test_h9_h10_shop() -> void:
	var data := _hub_data()
	var bag := Bag.new()
	var dust: Dictionary = data.vendors["materials"]["items"][0]
	var r := Shop.buy(bag, 10, dust)
	check(not r["ok"] and r["gold"] == 10 and bag.used() == 0, "H10 can't buy without enough gold")
	r = Shop.buy(bag, 100, dust)
	check(r["ok"] and r["gold"] == 100 - int(dust["price"]) and bag.count_of("Rune Dust") == int(dust["count"]), "H10 buying spends gold and fills the bag")
	bag.slots = 1
	r = Shop.buy(bag, 500, data.vendors["recipes"]["items"][0])
	check(not r["ok"] and r["gold"] == 500, "H10 a full bag refuses the purchase and keeps the gold")
	bag.slots = 30
	bag.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100, "rolls": {}})
	r = Shop.sell(data, bag, 0, 0)
	check(not r["ok"], "H9 vendors don't buy materials")
	r = Shop.sell(data, bag, 0, 1)
	check(r["ok"] and r["gold"] == int(data.sell_price_by_rarity["Blue"]) and bag.used() == 1, "H9 selling gear pays gold by rarity")
	bag.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100, "enchant": "Enchant Waist: Undertow Coil"})
	r = Shop.sell(data, bag, 0, 1)
	check(not r["ok"] and r.get("confirm", false) and bag.used() == 2, "H9 enchanted gear asks to confirm before selling")
	r = Shop.sell(data, bag, 0, 1, true)
	check(r["ok"] and bag.used() == 1, "H9 confirmed sale goes through")


func test_h13_salvage() -> void:
	var data := _hub_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bag := Bag.new()
	bag.add({"kind": "gear", "name": "Wreckwalker Boots", "rarity": "Blue", "slot": "Feet", "item_level": 100})
	var r := Workshop.salvage(data, bag, 0, rng)
	var dust := bag.count_of("Rune Dust")
	var shards := bag.count_of("Sigil Shards")
	check(r["ok"] and dust >= 4 and dust <= 6 and shards >= 1 and shards <= 2, "H13 Blue salvage gives 4-6 Rune Dust and 1-2 Sigil Shards (R5.1)")
	check(bag.count_of("Wreckwalker Boots") == 0, "H13 the salvaged piece is gone")
	bag.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Green", "slot": "Waist", "item_level": 100, "runes": ["Fire"]})
	var idx := bag.items.size() - 1
	r = Workshop.salvage(data, bag, idx, rng)
	check(not r["ok"] and r.get("confirm", false), "H13 runed gear needs a second confirm (R5.2)")
	r = Workshop.salvage(data, bag, idx, rng, true)
	check(r["ok"], "H13 confirmed salvage of runed gear works")
	r = Workshop.salvage(data, bag, 0, rng)
	check(not r["ok"], "H13 materials can't be salvaged")
	# A full bag: the piece frees one slot, and Blue gear gives two kinds of material.
	var full := Bag.new()
	while full.free_slots() > 0:
		full.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100})
	r = Workshop.salvage(data, full, 0, rng)
	check(not r["ok"] and full.count_of("Hawser Belt") == full.slots, "H13 salvage never throws materials away when the bag is full")
	full.remove_at(0)
	r = Workshop.salvage(data, full, 0, rng)
	check(r["ok"] and full.count_of("Rune Dust") > 0 and full.count_of("Sigil Shards") > 0, "H13 with room for both materials, salvage works")


func test_h14_h15_learn_and_enchant() -> void:
	var data := _hub_data()
	var bag := Bag.new()
	var known: Array = []
	bag.add({"kind": "recipe", "name": "Recipe: Enchant Chest: Tidebound"})
	var r := Workshop.learn(bag, known, 0)
	check(r["ok"] and known == ["Enchant Chest: Tidebound"] and bag.used() == 0, "H14 learning moves the recipe into the book")
	bag.add({"kind": "recipe", "name": "Recipe: Enchant Chest: Tidebound"})
	r = Workshop.learn(bag, known, 0)
	check(not r["ok"] and bag.used() == 1, "H14 a known recipe stays in the bag")
	bag.remove_at(0)
	bag.add({"kind": "gear", "name": "Barrow King's Hauberk", "rarity": "Purple", "slot": "Chest", "item_level": 100})
	bag.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100})
	r = Workshop.enchant(data, bag, known, 0, "Enchant Chest: Tidebound")
	check(not r["ok"] and not bag.items[0].has("enchant"), "H15 no materials, no enchant")
	bag.add({"kind": "material", "name": "Rune Dust", "count": 12})
	r = Workshop.enchant(data, bag, known, 1, "Enchant Chest: Tidebound")
	check(not r["ok"], "H15 a recipe only fits its own slot")
	r = Workshop.enchant(data, bag, known, 0, "Enchant Chest: Tidebound")
	check(r["ok"] and bag.items[0]["enchant"] == "Enchant Chest: Tidebound" and bag.count_of("Rune Dust") == 7, "H15 enchanting spends 5 Rune Dust and marks the gear")
	r = Workshop.enchant(data, bag, known, 0, "Enchant Head: Stormbrand Crown")
	check(not r["ok"], "H15 unknown recipes can't be used")
	check(Workshop.recipe_slot(data, "Enchant Shoulders: Runeproof") == "Shoulders", "H16 slot is read from the name for recipes not in the data")
	bag.add({"kind": "material", "name": "Rune Dust", "count": 3})
	bag.add({"kind": "material", "name": "Sigil Shards", "count": 2})
	known.append("Enchant Chest: Other")
	r = Workshop.enchant(data, bag, known, 0, "Enchant Chest: Other")
	check(not r["ok"] and r.get("confirm", false), "H15 replacing an enchant asks first (R6.3)")
	r = Workshop.enchant(data, bag, known, 0, "Enchant Chest: Other", true)
	check(r["ok"] and bag.items[0]["enchant"] == "Enchant Chest: Other" and bag.count_of("Rune Dust") == 0 and bag.count_of("Sigil Shards") == 0, "H15 confirmed replace spends the default cost")


func test_h18_h20_meter_board() -> void:
	var b := MeterBoard.new()
	b.out_of_combat_seconds = 5.0
	b.trial_seconds = 60.0
	b.class_title = "Stormcaller"
	b.gear_name = "BiS"
	b.record(0.0, 1000.0)
	b.record(10.0, 1000.0, 500.0)
	check(is_equal_approx(b.dps(10.0), 200.0) and is_equal_approx(b.hps(10.0), 50.0), "H18 live DPS and HPS over the fight")
	b.tick(14.0)
	check(b.in_fight(), "H19 the fight keeps going inside the out-of-combat time")
	b.tick(16.0)
	check(not b.in_fight() and b.recent.size() == 1 and is_equal_approx(b.recent[0]["dps"], 200.0), "H19 a finished fight is listed")
	var results: Array = []
	b.trial_finished.connect(func(r: Dictionary) -> void: results.append(r))
	b.arm_trial()
	b.record(100.0, 6000.0)
	check(b.trial_running, "H20 the first hit after arming starts the trial")
	b.record(130.0, 6000.0)
	b.tick(159.0)
	check(results.is_empty(), "H20 the trial runs its full length")
	b.tick(160.0)
	check(results.size() == 1 and is_equal_approx(results[0]["dps"], 200.0) and results[0]["new_best"], "H20 trial DPS = damage / trial length, first one is a best")
	check(is_equal_approx(b.best_for("Stormcaller", "BiS"), 200.0), "H20 best trial is kept per class and gear level")


func test_hub_data_loads() -> void:
	var data := _hub_data()
	check(data != null and data.vendors.has("materials") and data.vendors.has("recipes"), "H11 H12 both vendors are in runewick.tres")
	var ok := true
	for entry: Dictionary in data.vendors["recipes"]["items"]:
		var r := String(entry["name"]).trim_prefix("Recipe: ")
		ok = ok and data.enchant_recipes.has(r)
	check(ok, "H12 every recipe the seller stocks has a slot, effect and cost")
	check(data.salvage_yields.has("White") and data.salvage_yields.has("Orange"), "H13 salvage yields cover every rarity")


# ---------------------------------------------------------------- settings and onboarding spec

func test_s4_s5_s6_rebinding() -> void:
	var b := InputSetup.defaults()
	var r := InputSetup.bind_key(b, &"jump", KEY_SHIFT)
	check(r["ok"] and b[&"jump"]["keys"] == [KEY_SHIFT], "S4 jump can be rebound to Shift")
	check(r["swapped_with"] == &"dash" and b[&"dash"]["keys"] == [KEY_SPACE], "S5 dash took jump's old key (swap, nothing left unbound)")
	check(String(r["message"]).contains("Bar slot 9"), "S5 the message names the swapped action")
	check(not InputSetup.bind_key(b, &"jump", KEY_ESCAPE)["ok"], "S6 Esc can't be bound")
	check(not InputSetup.bind_key(b, &"jump", KEY_F10)["ok"], "S6 testing keys can't be bound")
	check(not InputSetup.bind_key(b, &"debug_gear", KEY_N)["ok"], "S6 testing actions aren't rebindable")
	r = InputSetup.bind_key(b, &"ability_1", KEY_N)
	check(r["ok"] and r["swapped_with"] == &"" and b[&"ability_1"]["keys"] == [KEY_N], "S4 a free key binds with no swap")
	var p := InputSetup.bind_pad(b, &"ability_1", {"button": JOY_BUTTON_A})
	check(p["ok"] and p["swapped_with"] == &"jump" and InputSetup.pad_equal(b[&"jump"]["pad"], {"button": JOY_BUTTON_X}), "S5 controller buttons swap too")
	check(InputSetup.pad_name({"axis": JOY_AXIS_TRIGGER_RIGHT, "dir": 1.0}) == "RT", "S9 RT is named RT")
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_LEFT_X
	ev.axis_value = 0.3
	check(InputSetup.pad_from_event(ev).is_empty(), "S10 a small stick push is not a binding")
	InputSetup.apply(b)
	check(InputSetup.label(&"jump") == "Shift" and InputSetup.label(&"jump", true) == "X", "S4 labels read the live bindings")
	InputSetup.register()
	check(InputSetup.label(&"jump") == "Space", "S7 register() puts the defaults back")
	var all_ok := true
	# Same list as ClassCombat.SLOT_ACTIONS (ClassCombat needs the Game autoload, so it isn't loaded here).
	for action: StringName in [&"ability_1", &"ability_2", &"ability_3", &"ability_4", &"ability_5", &"ability_6", &"ultimate", &"interrupt", &"dash", &"shield", &"defensive"]:
		if InputSetup.PAD.get(action, {}).is_empty():
			all_ok = false
	check(all_ok, "S9 every bar slot except Role has a controller button")


func test_s7_saved_bindings() -> void:
	var b := InputSetup.defaults()
	InputSetup.bind_key(b, &"interact", KEY_N)
	var saved := InputSetup.to_save(b)
	check(not saved.has("debug_gear") and not saved.has("clear_target"), "S6 testing keys and Esc are not saved")
	var back := InputSetup.from_save(saved)
	check(back[&"interact"]["keys"] == [KEY_N], "S2 a rebound key survives save and load")
	var junk := {"jump": {"keys": [KEY_ESCAPE, "x"], "pad": 5}, "nonsense": {"keys": [KEY_J]}}
	var cleaned := InputSetup.from_save(junk)
	check(cleaned[&"jump"]["keys"].is_empty() and InputSetup.pad_equal(cleaned[&"jump"]["pad"], {"button": JOY_BUTTON_A}), "S6 a saved reserved key or bad entry is ignored")
	check(not cleaned.has(&"nonsense"), "S2 unknown actions in the file are ignored")


func test_s2_s3_settings_saved_and_clamped() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var s := SettingsData.from_defaults(t)
	check(is_equal_approx(s.ui_scale, 1.0) and s.tooltip_size == 1, "S20 defaults come from settings_tuning.tres")
	s.ui_scale = 1.25
	s.mouse_sensitivity = 1.7
	s.invert_pad_y = true
	s.telegraph_palette = 1
	s.extra_scenery = false
	s.show_fps = true
	s.show_compass = false
	s.tutorial_state = &"skipped"
	InputSetup.bind_key(s.bindings, &"rest", KEY_Z)
	var cfg := ConfigFile.new()
	s.write_to(cfg)
	var path := "user://test_settings.cfg"
	cfg.save(path)
	var cfg2 := ConfigFile.new()
	cfg2.load(path)
	var s2 := SettingsData.from_defaults(t)
	s2.read_from(cfg2, t)
	check(is_equal_approx(s2.ui_scale, 1.25) and is_equal_approx(s2.mouse_sensitivity, 1.7) and s2.invert_pad_y, "S2 settings survive save and load")
	check(s2.telegraph_palette == 1 and s2.tutorial_state == &"skipped" and s2.bindings[&"rest"]["keys"] == [KEY_Z], "S2 palette, tutorial and keys survive save and load")
	check(s.extra_scenery != SettingsData.from_defaults(t).extra_scenery and s2.extra_scenery == false, "E6 the Extra scenery switch survives save and load")
	check(not s2.show_compass and SettingsData.from_defaults(t).show_compass, "TC7 the compass switch survives save and load, and starts on")
	check(s2.show_fps, "S29 the frame rate switch survives save and load")
	var frames: Array[Vector2] = [Vector2(0.01, 0), Vector2(0.01, 0), Vector2(0.02, 0)]
	check(FrameRateLabel.summary(frames) == "75 FPS, slowest 50", "S29 the frame rate is the average, with the slowest frame beside it")
	cfg2.set_value("display", "ui_scale", 9.0)
	cfg2.set_value("controller", "deadzone", -1.0)
	cfg2.set_value("accessibility", "telegraph_palette", 42)
	s2.read_from(cfg2, t)
	check(is_equal_approx(s2.ui_scale, t.ui_scale_max) and is_equal_approx(s2.deadzone, t.deadzone_min) and s2.telegraph_palette == t.palette_names.size() - 1, "S3 out-of-range values are clamped")
	check(t.ui_scale_min <= 0.75 and t.ui_scale_max >= 1.3, "S8 UI scale covers 75% to 130%")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_s13_telegraph_kinds() -> void:
	check(Telegraph.kind_from_color(Color(1.0, 0.2, 0.1)) == Telegraph.Kind.DANGER, "S13 the old red is Danger")
	check(Telegraph.kind_from_color(Color(1.0, 0.9, 0.3)) == Telegraph.Kind.SPREAD, "S13 the old yellow (Stormbrand) is Spread")
	check(Telegraph.kind_from_color(Color(0.9, 0.9, 1.0)) == Telegraph.Kind.MARK, "S13 the old white (Judgment) is Mark")
	check(Telegraph.kind_from_color(Color(0.3, 0.6, 1.0)) == Telegraph.Kind.HAZARD, "S13 the old blue (waves) is Hazard")
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var ok := true
	for i in t.palette_names.size():
		ok = ok and t.palette(i).size() == Telegraph.Kind.size()
	check(ok and t.kind_symbols.size() == Telegraph.Kind.size(), "S13 every palette has a colour and a symbol for every kind")
	var tg := Telegraph.new()
	tg.radius = 3.0
	var mesh := Telegraph.edge_mesh(tg.outline_points(), 0.2)
	check(mesh.get_surface_count() == 1 and tg.outline_points().size() == 48, "S13 a circle telegraph gets an edge band")
	tg.free()


## Simulates colour blindness (Machado 2009, full strength) and checks every pair of telegraph
## colours stays clearly apart (CIE Lab distance of at least 20).
func test_s14_colour_blind_palette() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var sims := {
		"protanopia": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
		"deuteranopia": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
		"tritanopia": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
	}
	var pal := t.palette(1)
	for name: String in sims:
		var m: Array = sims[name]
		var worst := INF
		for i in pal.size():
			for j in range(i + 1, pal.size()):
				worst = minf(worst, _lab(_simulate(pal[i], m)).distance_to(_lab(_simulate(pal[j], m))))
		check(worst >= 20.0, "S14 colour-blind palette stays apart under %s (closest pair %.0f)" % [name, worst])


func _simulate(c: Color, m: Array) -> Color:
	var l := c.srgb_to_linear()
	var v := Vector3(l.r, l.g, l.b)
	var o := Color(clampf((m[0] as Vector3).dot(v), 0, 1), clampf((m[1] as Vector3).dot(v), 0, 1), clampf((m[2] as Vector3).dot(v), 0, 1))
	return o.linear_to_srgb()


func _lab(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	var x := (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z := (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	var f := func(v: float) -> float: return pow(v, 1.0 / 3.0) if v > 0.008856 else 7.787 * v + 16.0 / 116.0
	return Vector3(116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z)))


func test_s16_s17_tutorial_tracker() -> void:
	var steps: Array[Dictionary] = [{"goal": "jump", "text": "Press {key:jump}"}, {"goal": "read", "seconds": 2.0, "text": "Read"}, {"goal": "slot:0", "text": "Use {slot:0}"}]
	var tr := TutorialTracker.new(steps)
	var done := [false]
	tr.finished.connect(func() -> void: done[0] = true)
	check(not tr.active and tr.current().is_empty(), "S16 nothing shows before start")
	tr.start()
	check(tr.index == 0 and tr.progress_text() == "Step 1 of 3", "S16 starts at step 1")
	check(not tr.notify("slot:0") and tr.index == 0, "S17 the wrong action doesn't move on")
	check(tr.notify("jump") and tr.index == 1, "S17 doing what the step asks moves on")
	tr.tick(1.0)
	check(tr.index == 1, "S17 a read step waits for its time")
	tr.tick(1.5)
	check(tr.index == 2, "S17 a read step moves on by itself")
	tr.notify("slot:0")
	check(done[0] and tr.is_finished() and not tr.active, "S17 the last step finishes the tutorial")
	tr.start()
	check(tr.index == 0 and tr.active, "S16 restart goes back to step 1")
	tr.stop()
	check(not tr.notify("jump"), "S16 a skipped tutorial ignores actions")
	var filled := TutorialTracker.fill("Press {key:jump} for {slot:0} {odd}", func(tok: String) -> String:
		return {"key:jump": "Space", "slot:0": "Drench"}.get(tok, ""))
	check(filled == "Press Space for Drench {odd}", "S17 step text fills in keys and ability names")


func test_s17_tutorial_data() -> void:
	var d := load("res://data/ui/tutorial.tres") as TutorialData
	var known := ["reach", "look", "jump", "target", "tooltip", "spender", "dodge", "interrupt", "rest", "menu", "read"]
	var ok := true
	var reach_ok := true
	for st: Dictionary in d.steps:
		var g := String(st.get("goal", ""))
		if not (g in known or g.begins_with("slot:") or g.begins_with("kind:")):
			ok = false
		if g == "reach" and not (st.get("marker") is Vector3):
			reach_ok = false
	check(d.steps.size() >= 12 and ok, "S17 every tutorial step has a goal the game knows")
	check(reach_ok, "S17 every walk-to step has a beacon spot")
	check(d.steps[0]["goal"] == "reach" and d.steps[d.steps.size() - 1]["goal"] == "reach", "S17 starts by walking and ends at the portal")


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
	check(z != null and z.health_by_party_size.size() == 5 and z.tier_rune_dust.size() == 3, "Z4 zone.tres loads with a 5-size scaling table")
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


# ---------------------------------------------------------------- save files (specs/save-files)

const SAVE_TEST_PATH := "user://unit_test_save.cfg"


func _clear_test_saves() -> void:
	for ending in ["", SaveFile.BACKUP, SaveFile.BROKEN, SaveFile.PARTIAL]:
		DirAccess.remove_absolute(SAVE_TEST_PATH + ending)


func _write_gold(gold: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "gold", gold)
	return SaveFile.write(cfg, SAVE_TEST_PATH)


func _read_gold() -> int:
	return SaveFile.value(SaveFile.read(SAVE_TEST_PATH), "progress", "gold", 0)


func _damage_save(text: String) -> void:
	var f := FileAccess.open(SAVE_TEST_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_sf1_a_damaged_save_falls_back_to_the_last_good_one() -> void:
	for damage in ["", "[progress]\ngold=", "\u0001not a save"]:
		_clear_test_saves()
		_write_gold(100)
		_write_gold(250)
		_damage_save(damage)
		check(_read_gold() == 100, "SF1 a damaged save (%d letters left) loads the backup" % damage.length())
		check(FileAccess.file_exists(SAVE_TEST_PATH + SaveFile.BROKEN), "SF2 the damaged file is kept aside")
		check(_write_gold(300) and _read_gold() == 300, "SF1 saving works again after that")
	_clear_test_saves()


func test_sf3_a_crash_while_saving_keeps_the_old_save() -> void:
	_clear_test_saves()
	check(_read_gold() == 0, "SF3 no save yet reads as a new player")
	_write_gold(100)
	# Crash while writing the new file: the half-written one is never read.
	var half := FileAccess.open(SAVE_TEST_PATH + SaveFile.PARTIAL, FileAccess.WRITE)
	half.store_string("[progress]\ngo")
	half.close()
	check(_read_gold() == 100, "SF3 a crash while writing keeps the old save")
	# Crash between the two renames: only the backup and the finished new file exist.
	DirAccess.rename_absolute(SAVE_TEST_PATH, SAVE_TEST_PATH + SaveFile.BACKUP)
	check(_read_gold() == 100, "SF3 a crash halfway through the swap keeps the old save")
	_clear_test_saves()


func test_sf4_a_wrong_kind_of_value_is_ignored() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "gold", "lots")
	cfg.set_value("progress", "picked_mark", 4.0)
	check(SaveFile.value(cfg, "progress", "gold", 5) == 5, "SF4 text where a number belongs gives the default")
	check(SaveFile.value(cfg, "progress", "picked_mark", 1) == 4, "SF4 a whole number saved as 4.0 still loads")


# ---------------------------------------------------------------- characters (specs/character-select)

const STORE_TEST_FOLDER := "user://unit_test_characters/"


func _clear_test_store() -> void:
	DirAccess.make_dir_recursive_absolute(STORE_TEST_FOLDER + CharacterStore.FOLDER)
	for dir: String in [STORE_TEST_FOLDER + CharacterStore.FOLDER, STORE_TEST_FOLDER]:
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + file)


func _character_file(gold: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "gold", gold)
	return cfg


func _gold_of(store: CharacterStore, id: int) -> int:
	return SaveFile.value(store.read(id), "progress", "gold", 0)


func test_ch2_characters_are_kept_apart() -> void:
	_clear_test_store()
	var store := CharacterStore.new(STORE_TEST_FOLDER)
	check(store.ids().is_empty() and store.last_played() == 0, "CH4 a new player has no characters")
	store.write(1, _character_file(10))
	store.write(2, _character_file(20))
	store.write(10, _character_file(100))
	check(store.ids() == [1, 2, 10] and store.next_id() == 11, "CH1 lists characters oldest first")
	check(_gold_of(store, 1) == 10 and _gold_of(store, 2) == 20, "CH2 each keeps its own values")
	store.account.set_value("account", "last_played", 2)
	store.save_account()
	check(CharacterStore.new(STORE_TEST_FOLDER).last_played() == 2, "CH1 remembers who was played last")
	# Crash halfway through a save: only the backup is left.
	DirAccess.rename_absolute(store.path(2), store.path(2) + SaveFile.BACKUP)
	check(store.ids() == [1, 2, 10] and _gold_of(store, 2) == 20, "SF1 a character with only a backup is still listed")
	_clear_test_store()


func test_ch7_deleting_only_puts_the_file_aside() -> void:
	_clear_test_store()
	var store := CharacterStore.new(STORE_TEST_FOLDER)
	for gold in [10, 20]:
		store.write(1, _character_file(gold))
		store.write(2, _character_file(gold))
	check(store.remove(2) and store.ids() == [1], "CH7 a deleted character leaves the list, backup included")
	check(FileAccess.file_exists(store.path(2) + CharacterStore.DELETED), "CH7 its file is still there")
	check(store.next_id() == 3, "CH7 its number isn't used again")
	_clear_test_store()


func test_ch5_an_old_save_becomes_the_first_character_once() -> void:
	_clear_test_store()
	var old := _character_file(500)
	old.set_value("progress", "player_class", "ogham_seer")
	old.set_value("account", "fusions", {"Fire+Haste": ["plain"]})
	old.save(STORE_TEST_FOLDER + CharacterStore.OLD_PROGRESS)
	var looks := ConfigFile.new()
	looks.set_value("character", "look", {"name": "Gabe"})
	looks.set_value("character", "collection", {"feats": ["shipshape"]})
	looks.save(STORE_TEST_FOLDER + CharacterStore.OLD_LOOK)
	var store := CharacterStore.new(STORE_TEST_FOLDER)
	check(store.ids() == [1] and _gold_of(store, 1) == 500, "CH5 the old progress is character 1")
	check(store.read(1).get_value("character", "look")["name"] == "Gabe", "CH5 with its name")
	check(store.account.get_value("account", "fusions").has("Fire+Haste"), "CH5 rune discoveries become shared")
	check(store.account.get_value("account", "collection")["feats"] == ["shipshape"], "CH5 unlocked looks become shared")
	check(FileAccess.file_exists(STORE_TEST_FOLDER + CharacterStore.OLD_PROGRESS), "CH5 the old file stays")
	store.remove(1)
	check(CharacterStore.new(STORE_TEST_FOLDER).ids().is_empty(), "CH5 it is only brought over once")
	# A save from before character creation has no name.
	_clear_test_store()
	old.save(STORE_TEST_FOLDER + CharacterStore.OLD_PROGRESS)
	store = CharacterStore.new(STORE_TEST_FOLDER)
	check(store.read(1).get_value("character", "look")["name"] == "Ogham Seer", "CH5 a nameless save is named after its class")
	_clear_test_store()


# ---------------------------------------------------------------- Wispmire Hollow's fights (WT3 to WT8)

func test_w10_threefold_death_by_party_size() -> void:
	var count := func(lists: Array[Array], curse: StringName) -> int:
		return lists.filter(func(l: Array) -> bool: return curse in l).size()
	var one := Threefold.assign(0, false, [0] as Array[int])
	check(one[0] == [Threefold.CORD, Threefold.DROWNING], "W10 alone: Cord and Drowning only")
	check(Threefold.BLOW in Threefold.assign(0, true, [0] as Array[int])[0], "W10 alone on a Mark: Blow too")
	var both := Threefold.assign(0, false, [1, 0] as Array[int])
	check(both[1].size() == 3 and both[0].is_empty(), "W10 two players: all three on one")
	var split := Threefold.assign(1, false, [1, 0] as Array[int])
	check(split[0].size() + split[1].size() == 3 and not split[0].is_empty() and not split[1].is_empty(), "W10 two players: every other cast is shared")
	check(count.call(Threefold.assign(0, false, [2, 0, 1] as Array[int]), Threefold.CORD) == 1, "W10 three players: one member is marked")
	check(count.call(Threefold.assign(0, false, [2, 0, 1, 3] as Array[int]), Threefold.CORD) == 2, "W10 four players: a second Cord")
	check(count.call(Threefold.assign(0, false, [2, 0, 1, 3, 4] as Array[int]), Threefold.BLOW) == 2, "W10 five players: two members are marked")
	check(Threefold.dash_breaks_cord(2) and not Threefold.dash_breaks_cord(3), "W10 from three players on, friends have to cut the Cord")


func test_w12_w15_bargain_locks() -> void:
	for id: StringName in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var cd := ClassData.of(id)
		var bar: Array[AbilityData] = []
		for file in cd.default_loadout.slice(0, Loadout.SLOT_COUNT):
			bar.append(cd.load_pool().get(file))
		var solo := HollowSpells.lockable(bar, true)
		check(solo.all(func(i: int) -> bool: return bar[i].slot_kind != "movement"), "W15 %s keeps their way to move when alone" % id)
		check(HollowSpells.lockable(bar, false).size() == bar.filter(func(a: AbilityData) -> bool: return a != null).size(), "W12 %s can lose any slotted ability in a group" % id)
	var on := AuraSet.new()
	check(not HollowSpells.is_locked(on, 0), "W12 nothing is locked without a bargain")
	on.apply(&"bargain_lock_b", 5.0, 3)
	check(HollowSpells.is_locked(on, 3) and not HollowSpells.is_locked(on, 0), "W12 a bargain locks one slot")


func test_w13_changelings_copy_every_ability() -> void:
	var kinds := {}
	for id: StringName in [&"stormcaller", &"barrow_knight", &"ogham_seer"]:
		var bar: Array[AbilityData] = []
		for a: AbilityData in ClassData.of(id).load_pool().values():
			if a.slot_kind == "passive":
				continue
			bar.append(a)
			kinds[MirrorMove.of(a)] = true
			check(MirrorMove.find(id, a.id) == a, "W13 a Changeling finds %s" % a.id)
		var picked := MirrorMove.pick(bar, 4)
		check(picked.size() == 4 and picked.map(MirrorMove.of).all(func(k: int) -> bool: return picked.map(MirrorMove.of).count(k) == 1), "W13 a copy of a %s uses four different kinds of ability" % id)
	check(kinds.size() == MirrorMove.Kind.size(), "W13 every kind of copied move comes from a real ability (%d of %d)" % [kinds.size(), MirrorMove.Kind.size()])


func test_wispmire_run_data() -> void:
	var d := load("res://data/dungeons/wispmire/dungeon.tres") as DungeonData
	for size in range(1, 6):
		check(not StartPicker.pick(d.starts, size, 1).is_empty(), "a party of %d has a way into Wispmire" % size)
	var table := load("res://data/dungeons/wispmire/loot.tres") as LootTable
	for id: String in ["lanthorn", "fiachra", "siofra"]:
		var b: Dictionary = table.bosses[id]
		check(b["items"].size() == b["slots"].size(), "W18 %s has a slot for each item" % id)
	check(table.dungeon_material == "Wisp-Amber", "W18 Wispmire drops Wisp-Amber")
	check(MarkLadder.load_default().par_for(&"wispmire") > 0.0, "Wispmire has a par time")
	var t := load("res://data/dungeons/wispmire/bog.tres") as BogTuning
	for list: Array[int] in [t.wake_true_wisps, t.wake_false_wisps, t.wake_bog_dead, t.wake_bearers]:
		check(list.size() == 5, "W16 the Lost Wake has numbers for 1 to 5 players")


## CLAUDE.md rule 3: a boss's numbers live in its data file. Every value a script asks for
## must exist, and every value in the file must be used, so neither side can go stale.
func test_boss_numbers_match_their_data() -> void:
	var asks := RegEx.create_from_string("(?:\\bf|\\bv|_percent)\\(\"(\\w+)\"\\)")
	var shared := FileAccess.get_file_as_string("res://scripts/bosses/boss_base.gd")
	var bog_boss := FileAccess.get_file_as_string("res://scripts/bosses/bog_boss.gd")
	# The bargain's numbers are used on the player's side.
	var bargain := RegEx.create_from_string("_value\\(\"(\\w+)\"\\)")
	for id: String in ["brannoc", "morrigh", "hrafnkel", "lanthorn", "fiachra", "siofra"]:
		var in_bog := id in ["lanthorn", "fiachra", "siofra"]
		var data := load("res://data/dungeons/%s/bosses/%s.tres" % ["wispmire" if in_bog else "saltgrave", id]) as BossData
		var used := {}
		if id == "siofra":
			for m in bargain.search_all(FileAccess.get_file_as_string("res://scripts/dungeon/wispmire/hollow_spells.gd")):
				used[m.get_string(1)] = true
		for m in asks.search_all(shared + (bog_boss if in_bog else "") + FileAccess.get_file_as_string("res://scripts/bosses/%s.gd" % id)):
			used[m.get_string(1)] = true
		for key: String in used:
			check(data.values.has(key), "%s.tres has the value '%s' its script asks for" % [id, key])
		for key: String in data.values:
			check(used.has(key), "%s.gd uses '%s' from its data file" % [id, key])
		for size: int in data.variants:
			for key: String in data.variants[size]:
				check(data.values.has(key), "%s's %d-player value '%s' overrides a real value" % [id, size, key])


## Every line of text in the game's scripts, data and scenes. Code words ("name_rune"), file paths and
## saved item names are left out: players never read those.
func _shown_texts(folder: String) -> Array[String]:
	var out: Array[String] = []
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_shown_texts(folder.path_join(sub)))
	var literal := RegEx.create_from_string("(?s)\"((?:[^\"\\\\]|\\\\.)*)\"")
	var code_word := RegEx.create_from_string("^[a-z0-9_./:&%]*$")
	var saved := ShownNames.list()
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if not file.get_extension() in ["gd", "tres", "tscn"] or path == ShownNames.PATH:
			continue
		var text := ""
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if file.get_extension() != "gd" or not line.strip_edges().begins_with("#"):
				text += line + "\n"
		for found in literal.search_all(text):
			var words := found.get_string(1)
			if code_word.search(words) != null or words.begins_with("res://") or saved.names.has(words) or saved.starts.has(words):
				continue
			out.append("%s: %s" % [path, words])
	return out


func test_hc1_no_old_words_on_screen() -> void:
	# Node names and script class names in data and scene files are not shown.
	var internal := ["RuneTable", "Runewick", "RuneSlate", "Hrafnkel"]
	var old := RegEx.create_from_string("(?i)rune|norse|viking|jarl|huscarl|raid(er|\\b)|hrafnkel|unwritten|longship")
	var texts: Array[String] = []
	for folder: String in ["res://scripts", "res://data", "res://scenes"]:
		texts.append_array(_shown_texts(folder))
	check(texts.size() > 1000, "HC1 the game's text was read (%d pieces)" % texts.size())
	for t in texts:
		var words := t.substr(t.find(": ") + 2)
		if old.search(words) != null and not words in internal:
			check(false, "HC1 no old word in %s" % t)


func test_hc3_old_saves_keep_their_items() -> void:
	# A bag exactly as the game saved it before the rename.
	var bag := Bag.new()
	bag.load_from([
		{"kind": "gear", "name": "Drowned Jarl's Helm", "rarity": "Purple", "slot": "Head", "item_level": 105, "stats": "+40 Crit", "runes": [{"rune": "Fire", "value": 3.1}]},
		{"kind": "gear", "name": "Unwritten Staff", "rarity": "Blue", "slot": "Weapon", "item_level": 100, "stats": "", "runes": [], "enchant": "Enchant Weapon: Rune-Eater's Hunger",
			"fused": {"pair": "Fire+Haste", "family": "Phoenix", "tier": "twisted", "tier_name": "Phoenix", "a": "Fire", "b": "Haste", "values": [3.0, 80.0]}},
		{"kind": "material", "name": "Rune Dust", "count": 9},
		{"kind": "material", "name": "Rune stone: Fire", "count": 2},
		{"kind": "material", "name": "Polishing Grit", "count": 1},
		{"kind": "recipe", "name": "Recipe: Enchant Weapon: Rune-Eater's Hunger"}])
	var shown: Array[String] = []
	for it in bag.items:
		shown.append(ShownNames.of_item(it))
	check(shown == ["Drowned Lord's Helm", "Unsworn Staff", "Vow Dust", "Vow stone: Fire", "Oathbreaker's Salt", "Recipe: Enchant Weapon: Vow-Eater's Hunger"], "HC3 old items show their new names %s" % [shown])
	var fusion := RuneFusion.new()
	check(fusion.stones_in(bag).get("Fire", 0) == 2, "HC3 old vow stones can still be sworn")
	check(fusion.describe(bag.items[0]).begins_with("Fire") and RuneFusion.is_maxed(bag.items[1]), "HC3 old vows and bargains stay on their gear")
	var data := load("res://data/hub/runewick.tres") as HubData
	check(int(Workshop.recipe_cost(data, Workshop.recipe_name(bag.items[5])).get("Rune Dust", 0)) == 15, "HC3 an old recipe still finds its cost")
	check(Bag.new().add(bag.items[2]) and bag.add({"kind": "material", "name": LootTable.new().common_material, "count": 1}) and bag.count_of("Rune Dust") == 10, "HC4 new dust stacks with old dust")
	check(ShownNames.of("Wreckwalker Boots") == "Wreckwalker Boots", "HC2 a name that isn't listed stays the same")


func test_hc8_no_viking_shapes() -> void:
	var files: Array[String] = ["res://scripts/scenery/runewick_scenery.gd", "res://scripts/scenery/yard_scenery.gd", "res://scripts/scenery/court_props.gd", "res://scripts/scenery/hawthorn_gate.gd", "res://scripts/scenery/gate_props.gd",
		"res://scripts/levels/runewick.gd", "res://scripts/levels/training_yard.gd", "res://scripts/levels/mirror.gd", "res://scripts/levels/class_stone.gd", "res://scripts/levels/group_drill.gd",
		"res://scripts/scenery/saltgrave_scenery.gd", "res://scripts/dungeon/wreckage.gd", "res://scripts/scenery/wispmire_scenery.gd", "res://scripts/scenery/cairnmoor_scenery.gd", "res://scripts/levels/cairnmoor.gd"]
	for file in DirAccess.get_files_at("res://scripts/hub"):
		if file.ends_with(".gd"):
			files.append("res://scripts/hub/" + file)
	for path in files:
		var code := FileAccess.get_file_as_string(path)
		var found := ["longship(", "longhouse(", "dragon_head(", "Props.shield(", "banner_pole("].filter(func(w: String) -> bool: return w in code)
		check(code != "" and found.is_empty(), "HC8 no Viking shapes in %s %s" % [path.get_file(), found])


func test_hc7_vow_marks_come_from_the_data_file() -> void:
	var table := load("res://data/runes/rune_table.tres") as RuneTable
	var marks: Array = ((load(VowMarks.PATH) as JSON).data as Dictionary)["marks"]
	var named := marks.map(func(m: Dictionary) -> String: return m["vow"])
	for r in table.runes:
		check(r["name"] in named, "HC7 the %s vow has its own mark" % r["name"])
	check(VowMarks.all.size() == marks.size(), "HC7 every mark can be drawn (%d)" % VowMarks.all.size())
	var seen := {}
	var inside := true
	for strokes: Array in VowMarks.all:
		seen[str(strokes)] = true
		for st: Array in strokes:
			inside = inside and (absf(st[0]) <= 0.5 and absf(st[2]) <= 0.5 and st[1] >= -0.2 and st[1] <= 1.1 and st[3] >= -0.2 and st[3] <= 1.1)
	check(inside, "HC7 every stroke stays in its box")
	check(seen.size() == marks.size(), "HC7 no two marks are the same")


func test_hc4_renamed_items_still_exist() -> void:
	var text := ""
	for path: String in ["res://data/dungeons/saltgrave/loot.tres", "res://data/hub/runewick.tres"]:
		text += FileAccess.get_file_as_string(path)
	for saved: String in ShownNames.list().names:
		if saved != "Hrafnkel":
			check(text.contains('"%s"' % saved), "HC4 '%s' is still the saved name in the data" % saved)


## CLAUDE.md rule 4: Gabriel answers assumptions by number, so a number means one thing.
func test_assumption_numbers_are_unique() -> void:
	var seen := {}
	for line: String in FileAccess.get_file_as_string("res://docs/ASSUMPTIONS.md").split("\n"):
		if line.begins_with("| A") and line.substr(3, 1).is_valid_int():
			var id := line.get_slice("|", 1).strip_edges()
			check(not seen.has(id), "assumption %s is listed once" % id)
			seen[id] = true
	check(seen.size() > 100, "the assumptions list was read (%d)" % seen.size())


func test_mouse_run_input() -> void:
	check(Player.combine_move(Vector2.ZERO, false) == Vector2.ZERO, "S21 no keys and no mouse run stands still")
	check(Player.combine_move(Vector2.ZERO, true) == Vector2(0, -1), "S21 both mouse buttons run forward")
	check(Player.combine_move(Vector2(0, -1), true) == Vector2(0, -1), "S21 W plus both buttons is no faster than W")
	check(Player.combine_move(Vector2(0, 1), true) == Vector2.ZERO, "S21 move back cancels the mouse run")
	var side := Player.combine_move(Vector2(1, 0), true)
	check(side.x > 0.0 and side.y < 0.0 and is_equal_approx(side.length(), 1.0), "S21 step right plus the mouse run goes diagonally at normal speed")


func test_sound_volume_setting() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var s := SettingsData.from_defaults(t)
	check(s.sound_volume == 1.0, "S27 sound starts at full volume")
	s.sound_volume = 0.35
	var cfg := ConfigFile.new()
	s.write_to(cfg)
	var back := SettingsData.from_defaults(t)
	back.read_from(cfg, t)
	check(is_equal_approx(back.sound_volume, 0.35), "S27 the volume is saved and loaded")
	back.sound_volume = 4.0
	back.clamp_all(t)
	check(back.sound_volume == 1.0, "S27 the volume can't go over 100%")
	var feel := Sfx.tuning()
	check(feel.cast_volume_db < feel.hit_volume_db, "G3 cast sounds are quieter than hits")


## A yard tip names abilities as {ability_id}, shown as the key it is on.
func test_yard_hints_name_real_abilities() -> void:
	var token := RegEx.create_from_string("\\{(\\w+)\\}")
	for id in ClassData.IDS:
		var cd := ClassData.of(id)
		var ids: Array = cd.load_pool().values().map(func(a: AbilityData) -> StringName: return a.id)
		for m in token.search_all(cd.yard_hint):
			check(StringName(m.get_string(1)) in ids, "%s's yard tip names a real ability (%s)" % [id, m.get_string(1)])


## V46, V48: every class has its own long idle and at least two gestures to choose from.
func test_idle_stances() -> void:
	for id in ClassData.IDS:
		var library := load(ClassModel.IDLES % id) as AnimationLibrary
		check(library != null, "V46 %s has its own way to stand" % id)
		if library == null:
			continue
		var idles := 0
		var gestures := 0
		for clip in library.get_animation_list():
			if "_fidget_" in clip:
				gestures += 1
			elif clip.ends_with("_idle"):
				idles += 1
				check(library.get_animation(clip).length >= 14.0, "V46 %s's idle is long enough not to look like a loop" % id)
		check(idles == 1, "V46 %s has one idle" % id)
		check(gestures >= 2, "V48 %s has %d gestures, at least 2" % [id, gestures])


## W1, W3, W6: every weapon has its own trail, hit and sounds.
func test_every_weapon_has_its_own_look() -> void:
	var keys: Array[StringName] = []
	keys.assign(ClassData.IDS)
	for item in (load("res://data/cosmetics/catalog.tres") as CosmeticCatalog).items:
		if item.slot == &"weapon" and item.model_key not in [&"", &"class"]:
			keys.append(item.model_key)
	var seen := {}
	for key in keys:
		var look := load(WeaponLook.FOLDER % key) as WeaponLook
		check(look != null, "W1 %s has a look file" % key)
		if look == null:
			continue
		check(not seen.has(look.style), "W1 %s has its own trail and hit" % key)
		seen[look.style] = true
		check(look.trail_to > look.trail_from, "W3 %s has a stretch that draws the trail" % key)
		for sound: String in [look.swing_sound, look.hit_sound]:
			check(ResourceLoader.exists("res://assets/sounds/%s.wav" % sound), "W6 %s has the sound %s" % [key, sound])


# ---------------------------------------------------------------- running smoothly

func test_e26_still_shaders_stay_still() -> void:
	# Godot redraws a lamp's shadows in every frame while a shader near it may change a shape by itself.
	for file in DirAccess.get_files_at("res://assets/scenery"):
		if not file.ends_with(".gdshader") or file in ["leaf.gdshader", "sway.gdshader"]:
			continue
		var code := (load("res://assets/scenery/" + file) as Shader).code
		var casts := not ("shadows_disabled" in code or "ALPHA =" in code)
		check(not (casts and "discard" in code and "TIME" in code), "E26 %s doesn't use TIME beside a discard" % file)


func test_e29_plain_twins_stand_in_the_same_places() -> void:
	var parent := Node3D.new()
	var places: Array[Transform3D] = [Transform3D(Basis(), Vector3(3, 0, 4)), Transform3D(Basis().scaled(Vector3.ONE * 2.0), Vector3(9, 1, 7))]
	Scenery.scatter(parent, BoxMesh.new(), places, [Color.RED, Color.BLUE], 24.0, 60.0, false, false, BoxMesh.new())
	var both := parent.find_children("*", "MultiMeshInstance3D", true, false)
	check(both.size() == 2, "E29 a patch has a full and a plain version")
	for one: MultiMeshInstance3D in both:
		check(one.multimesh.instance_count == 2, "E29 both hold every pebble")
		# Without a window Godot forgets the places, so only a run with one can compare them.
		if DisplayServer.get_name() != "headless":
			check(one.multimesh.get_instance_transform(0).origin.is_equal_approx(Vector3(-9, 0, -8)), "E29 a pebble lies where it was put")
	parent.free()


func test_e27_big_scenery_is_cut_into_blocks() -> void:
	var parent := Node3D.new()
	var s := Sculpt.new(1)
	var boxes := 0
	while s.triangle_count() <= Sculpt.BLOCK_TRIANGLES:
		s.box(Vector3.ONE, Vector3((boxes % 10) * Sculpt.BLOCK_SIZE + 3.0, 0.5, 5.0), Color.WHITE)
		boxes += 1
	var whole := s.triangle_count()
	s.commit(parent)
	var pieces := 0
	var triangles := 0
	for m: MeshInstance3D in parent.find_children("*", "MeshInstance3D", true, false):
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			pieces += 1
			triangles += m.mesh.get_faces().size() / 3
	check(pieces > 1 and triangles == whole, "E27 %d blocks hold every one of the %d triangles" % [pieces, whole])
	parent.free()


## A trial part with a mesh on it. `parts`: name -> [place, name of its parent or ""].
func _save_gate_file(path: String, parts: Dictionary) -> void:
	var root := Node3D.new()
	for part: String in parts:
		var n: Node3D = Node3D.new() if part.begins_with("light_") else MeshInstance3D.new()
		if n is MeshInstance3D:
			(n as MeshInstance3D).mesh = BoxMesh.new()
		n.name = part
		var under: String = parts[part][1]
		(root if under == "" else root.find_child(under, true, false)).add_child(n)
		n.owner = root
		n.position = parts[part][0]
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, path)
	root.free()


func test_h31_finished_entrances() -> void:
	var before := GateArt.home
	GateArt.home = "user://no_gates_here/"
	check(GateArt.open(&"salt_court", 3) == null, "H31 without a file the stand-in stays")
	GateArt.home = "user://trial_gates/"
	DirAccess.make_dir_recursive_absolute(GateArt.home)
	_save_gate_file(GateArt.home + "gate_saltgrave.tscn", {"tower": [Vector3.ZERO, ""], "move_bell": [Vector3(0, 7, 0), "tower"],
		"sway_weed": [Vector3(2, 4, 0), "tower"], "light_stairs": [Vector3(0, -1, -2), ""]})
	_save_gate_file(GateArt.home + "gate_saltgrave_mark1.tscn", {"skulls": [Vector3.ZERO, ""], "on_bell_chain": [Vector3(0, 5, 0), "skulls"]})
	var art := GateArt.open(&"salt_court", 3)
	var bell := art.find_child("move_bell", true, false) as MeshInstance3D
	var chain := art.find_child("on_bell_chain", true, false) as Node3D
	var skulls := art.find_child("skulls", true, false).get_parent() as Node3D
	check(art.light_spots.size() == 1 and art.light_spots[0].name == &"light_stairs", "H31 every light_ empty gets a lamp")
	check(chain.get_parent() == bell and chain.position.is_equal_approx(Vector3(0, -2, 0)), "H31 on_bell_ parts hang on the bell, where they were made")
	check(bell.layers == Sculpt.MOVING, "H31 the moving bell costs no lamp shadows")
	art.show_look(0)
	check(not skulls.visible and not chain.visible, "H31 the calm look shows no extras")
	art.show_look(3)
	check(skulls.visible and chain.visible, "H31 harder looks add up, and a file that is missing is skipped")
	art.move(Vector3(10, 0, 0), 0.0, 1.0)
	check(bell.position.is_equal_approx(Vector3(0, 7, 0)) and not bell.basis.is_equal_approx(Basis.IDENTITY), "H31 the bell swings around its own origin")
	var weed := art.find_child("sway_weed", true, false) as Node3D
	check(weed.position.is_equal_approx(Vector3(2, 4, 0)) and not weed.basis.is_equal_approx(Basis.IDENTITY), "H31 sway_ parts sway where they hang")
	art.free()
	GateArt.home = before
	# The real files, once they are in the project, need the names the game looks for.
	for id: StringName in GateArt.FILES:
		var real := GateArt.open(id, 3)
		if real != null:
			check(real.find_child("move_" + GateArt.MOVES[id] + "*", true, false) != null, "H31 %s has its moving part" % GateArt.FILES[id])
			real.free()


func test_v50_characters_have_shadow_copies() -> void:
	for folder: String in ["folk", "heroes", "npcs", "wispmire"]:
		for file in ResourceLoader.list_directory("res://assets/models/" + folder):
			if not file.ends_with(".glb"):
				continue
			var body := (load("res://assets/models/%s/%s" % [folder, file]) as PackedScene).instantiate()
			var missing := 0
			var most := 0
			for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				if not m.mesh.has_meta(ShadowTwin.META):
					# A part that is only light or smoke has no shadow.
					missing += 1 if m.mesh.get_faces().size() / 3 > 3000 else 0
					continue
				most = maxi(most, (m.mesh.get_meta(ShadowTwin.META) as Mesh).get_faces().size() / 3)
			check(missing == 0 and most > 0 and most < 25000, "V50 %s has shadow copies, at most %d triangles" % [file, most])
			body.free()


func test_s32_graphics_quality() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var s := SettingsData.from_defaults(t)
	s.graphics = 1
	var cfg := ConfigFile.new()
	s.write_to(cfg)
	var s2 := SettingsData.from_defaults(t)
	s2.read_from(cfg, t)
	check(s2.graphics == 1, "S32 the graphics quality survives save and load")
	s2.graphics = 99
	s2.clamp_all(t)
	check(s2.graphics == Graphics.HIGH, "S32 a wrong quality is put right")
	check(Graphics.titles() == (["Low", "Medium", "High"] as Array[String]), "S32 there are three levels")
	var high := Graphics.level(Graphics.HIGH)
	check(high.render_scale == 1.0 and high.bounced_light and high.mirrors and high.thick_air, "S32 High gives nothing up")
	check(Graphics.level(0).render_scale < Graphics.level(1).render_scale, "S32 lower levels draw less")


# ---------------------------------------------------------------- environment art spec

func test_e2_sculpt_makes_one_mesh() -> void:
	var parent := Node3D.new()
	var s := Sculpt.new(1)
	for i in 50:
		s.box(Vector3.ONE, Vector3(i * 2.0, 0.5, 0), Color.WHITE)
	var closed := Node3D.new()
	s.commit(closed)
	closed.free()  # a level that closes before its copies are ready must not stop the others
	s.commit(parent)
	ShadowTwin.finish()
	var meshes := parent.find_children("*", "MeshInstance3D", true, false)
	var seen := meshes.filter(func(m: MeshInstance3D) -> bool: return m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	check(seen.size() == 1, "E2 fifty boxes become one mesh, not fifty")
	check(meshes.size() == 2 and (seen[0] as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "E30 one copy casts their shadow")
	parent.free()


func test_e3_every_mood_loads() -> void:
	for id: String in ["runewick", "training_yard", "saltgrave_cove", "saltgrave_stair", "saltgrave_hall", "saltgrave_morrigh", "saltgrave_causeway", "saltgrave_tomb", "wispmire", "wispmire_ring", "wispmire_pool", "wispmire_court"]:
		check(Scenery.mood(id) is SceneryMood, "E3 mood %s loads" % id)


func test_e5_moods_blend() -> void:
	var a := Scenery.mood("saltgrave_cove")
	var b := Scenery.mood("saltgrave_morrigh")
	var half := SceneryMood.blend(a, b, 0.5)
	check(half.sky_horizon.is_equal_approx(a.sky_horizon.lerp(b.sky_horizon, 0.5)), "E5 the sky blends between two moods")
	check(is_equal_approx(half.sun_energy, (a.sun_energy + b.sun_energy) * 0.5), "E5 the light blends between two moods")


func test_d40_starting_spots() -> void:
	var starts := (load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData).starts
	check(starts.size() == 6, "D40 there are six ways in")
	for n in range(1, 6):
		check(StartPicker.options(starts, n).size() == 2, "D40 a party of %d has two" % n)
		var seen := {}
		for i in 40:
			seen[StartPicker.pick(starts, n, i * 7919)["id"]] = true
		check(seen.size() == 2, "D40 both come up for a party of %d" % n)
		check(StartPicker.pick(starts, n, 1234)["id"] == StartPicker.pick(starts, n, 1234)["id"], "D40 the same seed gives the same start")
	var id: StringName = starts[0]["id"]
	var visited := {}
	for i in 6:
		visited[id] = true
		id = StartPicker.next_id(starts, id)
	check(visited.size() == 6 and id == StringName(starts[0]["id"]), "D48 F5 visits all six and comes back round")
	check(StartPicker.by_id(starts, &"").is_empty(), "D40 no forced start means a roll")


func test_d46_lists_by_party_size() -> void:
	check(Party.by_size([1, 2, 3], 1) == 1 and Party.by_size([1, 2, 3], 3) == 3, "D46 a list is read by party size")
	check(Party.by_size([1, 2, 3], 5) == 3 and Party.by_size([1, 2, 3], 0) == 1, "D46 sizes past the end use the nearest entry")
	var dd := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	check(dd.health_by_party_size.size() == Net.MAX_PLAYERS and dd.damage_by_party_size.size() == Net.MAX_PLAYERS and dd.seals_by_party_size.size() == Net.MAX_PLAYERS, "D46 the dungeon has numbers for every party size")
	for boss: String in ["brannoc", "morrigh", "hrafnkel"]:
		var b := load("res://data/dungeons/saltgrave/bosses/%s.tres" % boss) as BossData
		for n in [4, 5]:
			check(b.variants.has(n), "D46 %s has a version for %d players" % [boss, n])


func test_n27_registry_forgets_freed_objects() -> void:
	var reg := NetRegistry.new()
	var thing := Node.new()
	var id := reg.add(thing)
	check(reg.get_obj(id) == thing, "N27 an object is found by its id")
	thing.free()
	check(reg.get_obj(id) == null, "N27 a freed object is simply gone")


func test_d49_notices_a_pinned_enemy() -> void:
	var u := Unstick.new(0.5)
	var want := Vector3(0, 0, -4)
	var at := Vector3.ZERO
	var pinned := 0
	for i in 120:
		at += want / 60.0
		pinned += int(u.is_pinned(at, want, 1.0 / 60.0))
	check(pinned == 0, "D49 a free walker is left alone")
	for i in 100:
		pinned += int(u.is_pinned(at, Vector3.ZERO, 1.0 / 60.0))
	check(pinned == 0, "D49 so is one that stands still on purpose")
	for i in 70:
		pinned += int(u.is_pinned(at, want, 1.0 / 60.0))
	check(pinned == 2, "D49 a pinned one is noticed every half second (%d)" % pinned)


func test_d57_walk_path_turns_at_corners() -> void:
	var w := WalkPath.new(0.4, 1.5)
	var goal := Vector3(10, 0, 0)
	check(w.is_stale(goal, 0.0), "D57 a new path is asked for at once")
	check(w.aim(Vector3.ZERO, goal) == goal, "D57 with no way known it walks straight there")
	w.set_way(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 5), goal]), goal)
	check(w.aim(Vector3.ZERO, goal) == Vector3(0, 0, 5), "D57 it heads for the first corner")
	check(w.aim(Vector3(0, 4, 5), goal) == Vector3(0, 0, 5), "D57 right above the corner isn't there yet")
	check(w.aim(Vector3(0.1, 0, 5), goal) == goal, "D57 past the corner it goes on to the goal")
	check(not w.is_stale(goal, 0.1), "D57 a fresh path is kept")
	check(w.is_stale(goal + Vector3(2, 0, 0), 0.0), "D57 a target that moved needs a new one")
	check(w.is_stale(goal, 0.4), "D57 and so does an old path")


func test_d56_shield_covers_the_front() -> void:
	check(ShieldMath.is_in_front(Vector3.FORWARD, Vector3(1, 0, -3)), "D56 the front is covered")
	check(not ShieldMath.is_in_front(Vector3.FORWARD, Vector3(0, 0, 3)), "D56 the back is open")
	check(ShieldMath.is_in_front(Vector3.FORWARD, Vector3(0, 9, -1)), "D56 height doesn't matter")
	check(not ShieldMath.is_in_front(Vector3.FORWARD, Vector3.RIGHT), "D56 straight from the side is open")


func test_camera_framing() -> void:
	var t := load("res://data/tuning/camera_tuning.tres") as CameraTuning
	var f := CameraFraming.new(t)
	check(f.fov(70.0) == 70.0 and f.shoulder() == t.shoulder_offset and f.tilt() == 0.0, "AC1 the normal view is untouched until V")
	for i in 300:
		f.update(1.0 / 60.0, true)
	check(f.blend == 1.0 and f.fov(70.0) == t.cine_fov and f.shoulder() == t.cine_shoulder_offset, "AC1 the blend ends exactly on the cinematic framing")
	f.zoom_by(-50.0)
	check(f.cine_zoom == t.cine_distance_min, "AC3 the cinematic zoom stops at its limit")
	var near := f.follow(Vector3.ZERO, Vector3(1, 0, 0), 1.0 / 60.0)
	check(near.x == 1.0, "AC4 camera follows horizontal movement immediately")
	for fps in [30.,60.,144.]:
		var step := f.follow(Vector3.ZERO, Vector3(1,.10,-1), 1./fps)
		var jump := f.follow(Vector3.ZERO, Vector3(1,.10,-1), 1./fps, true)
		check(step.z == -1 and step.y > 0 and step.y < jump.y and jump.y <= .10, "AC4 soften steps and track jumps")
		var landing := f.follow(Vector3.UP, Vector3.ZERO, 1./fps)
		check(landing.y <= t.max_vertical_lag + .0001, "AC4 landing error is bounded")
	check(f.follow(Vector3.ZERO, Vector3(50, 0, 0), 1.0 / 60.0).x == 50.0, "AC4 a teleport jumps")


func test_camera_recenter() -> void:
	var one := CameraFraming.recenter(PI, 60.0, 3.0, 0.1)
	check(is_equal_approx(PI - one, deg_to_rad(6.0)), "S30 the drift never beats its speed setting")
	var angle := -2.0
	for i in 600:
		angle = CameraFraming.recenter(angle, 60.0, 3.0, 1.0 / 60.0)
	check(absf(angle) < 0.001, "S30 the drift ends behind the character")


func test_camera_settings_saved() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var s := SettingsData.from_defaults(t)
	check(s.recenter_camera and s.cinematic_action_camera, "S31 drift and the cinematic view start on")
	s.recenter_camera = false
	s.cinematic_action_camera = false
	s.recenter_speed = 9999.0
	var cfg := ConfigFile.new()
	s.write_to(cfg)
	var back := SettingsData.from_defaults(t)
	back.read_from(cfg, t)
	check(not back.recenter_camera and not back.cinematic_action_camera and back.recenter_speed == t.recenter_speed_max, "S31 camera choices are saved, and the speed stays in range")


## V29, K20: every class has its own body, skin colours for every choice, and a start look that exists.
func test_each_class_has_its_own_body() -> void:
	var options := load("res://data/cosmetics/creation.tres") as CreationOptions
	var counts := options.counts()
	var models := {}
	for id in ClassData.IDS:
		var cd := ClassData.of(id)
		check(ResourceLoader.exists(cd.model), "V29 %s's model file exists" % id)
		models[cd.model] = true
		var look := CharacterLook.new()
		check(look.skin_tones(id, options).size() == options.skin_tones.size(), "V29 %s has a colour for every skin choice" % id)
		for f in cd.start_look:
			check(f in CharacterLook.BODY_FIELDS and cd.start_look[f] < int(counts[f]), "K20 %s's starting %s exists" % [id, f])
		look.start_as(id)
		for f in cd.start_look:
			check(int(look.get(f)) == cd.start_look[f], "K20 a new %s starts with its %s" % [id, f])
	check(models.size() == ClassData.IDS.size(), "V29 no two classes share a model")


# ---------------------------------------------------------------- combat look spec

func test_cl1_zones_match_the_data() -> void:
	var circle := AbilityZone.circle(4.0, AbilityZone.Anchor.POINT)
	check(circle.contains(Vector3(0, 9, 3.9)) and not circle.contains(Vector3(3, 0, 3)), "CL1 a circle ends at its radius, height doesn't count")
	var cone := AbilityZone.cone(6.0, 90.0)
	check(cone.contains(Vector3(2, 0, -2.1)) and not cone.contains(Vector3(2.2, 0, -2)) and not cone.contains(Vector3(0, 0, 2)), "CL1 a cone covers half its angle each side")
	var line := AbilityZone.line(10.0, 1.0)
	check(line.contains(Vector3(0.9, 0, -9)) and not line.contains(Vector3(1.1, 0, -9)) and not line.contains(Vector3(0, 0, 1)), "CL1 a line starts at you")
	var wall := AbilityZone.wall(8.0, 1.0)
	check(wall.contains(Vector3(-3.9, 0, 0.4)) and not wall.contains(Vector3(0, 0, 0.6)), "CL1 a wall lies across the way you face")


func test_cl5_quick_abilities_never_wait() -> void:
	var a := AbilityData.new()
	a.targeting = AbilityData.Targeting.AIMED_CONE
	a.cooldown = 0.0
	check(not AbilityZone.can_aim(a), "CL5 a filler fires at the press")
	a.cooldown = 8.0
	check(AbilityZone.can_aim(a), "CL4 a cooldown can be aimed")
	a.slot_kind = "interrupt"
	check(not AbilityZone.can_aim(a), "CL5 an interrupt never waits")


func test_cl12_hidden_attacks_have_a_cast() -> void:
	var folder := "res://data/dungeons/saltgrave/bosses/"
	var hidden := 0
	for file in DirAccess.get_files_at(folder):
		var b := load(folder + file.trim_suffix(".remap")) as BossData
		if b == null:
			continue
		for attack in b.hidden_warnings:
			hidden += 1
			check(float(b.values.get("%s_cast" % attack, 0.0)) >= 1.0, "CL12 %s: %s has a cast you can react to" % [b.display_name, attack])
	check(hidden == 2, "CL10 two Saltgrave attacks have no red shape (%d)" % hidden)


func test_cl20_look_settings_saved() -> void:
	var t := load("res://data/ui/settings_tuning.tres") as SettingsTuning
	var s := SettingsData.from_defaults(t)
	check(s.hold_to_aim and s.hit_look == 0, "CL4, CL20 aiming is on and hits look like today at first")
	s.hold_to_aim = false
	s.hit_look = 2
	var cfg := ConfigFile.new()
	s.write_to(cfg)
	var back := SettingsData.from_defaults(t)
	back.read_from(cfg, t)
	check(not back.hold_to_aim and back.hit_look == 2, "CL20 both are remembered")
	cfg.set_value("combat", "hit_look", 99)
	back.read_from(cfg, t)
	check(back.hit_look < SettingsData.HIT_LOOK_NAMES.size(), "CL20 a look that no longer exists can't break the game")


## Attacks without a shape on the ground must leave you time to see them coming (Wispmire spec, "Boss warnings").
func test_wispmire_hidden_attacks_have_a_cast() -> void:
	var hidden: Array[StringName] = []
	for id: String in ["lanthorn", "fiachra", "siofra"]:
		var b := load("res://data/dungeons/wispmire/bosses/%s.tres" % id) as BossData
		for attack in b.hidden_warnings:
			hidden.append(attack)
			check(float(b.values.get("%s_cast" % attack, 0.0)) >= 1.0, "%s: %s has a cast you can react to" % [b.display_name, attack])
	check(hidden == [&"crook_sweep", &"name_burst"], "Crook Sweep and Name Burst have no red shape (%s)" % [hidden])


# ---------------------------------------------------------------- results screen (specs/results-screen)

func _run_stats(numbers: Dictionary) -> RunStats:
	var s := RunStats.new()
	for key: StringName in numbers:
		s.values[key] = float(numbers[key])
	return s


func _award_ids(list: Array) -> Array:
	return list.map(func(a: Dictionary) -> StringName: return a["id"])


func test_rs4_awards_go_to_the_best_number() -> void:
	var a := _run_stats({&"best_hit": 5000, &"damage": 90000, &"taken": 8000, &"jumps": 3})
	var b := _run_stats({&"best_hit": 2000, &"damage": 40000, &"taken": 500, &"jumps": 41})
	var given := PartyAwards.shared().give([a, b])
	check(_award_ids(given[0]) == [&"best_hit", &"damage", &"most_taken"], "RS4 the hard hitter's awards %s" % [_award_ids(given[0])])
	check(_award_ids(given[1]) == [&"least_taken", &"jumps"], "RS4 the jumper's awards %s" % [_award_ids(given[1])])
	check(String(given[1][1]["text"]).begins_with("41 jumps"), "RS4 an award shows its number")
	var few := PartyAwards.shared().give([_run_stats({&"jumps": 3}), _run_stats({&"jumps": 1})])
	check(not &"jumps" in _award_ids(few[0]), "RS4 three jumps are below the award's minimum")
	var tie: Dictionary = {"stat": &"jumps", "best": "most", "at_least": 1.0}
	check(PartyAwards.winners(tie, [_run_stats({&"jumps": 9}), _run_stats({&"jumps": 9}), _run_stats({&"jumps": 1})]) == [0, 1], "RS4 a tie shares the award")
	check(PartyAwards.winners(tie, [_run_stats({&"jumps": 9}), _run_stats({&"jumps": 9})]).is_empty(), "RS4 nobody wins when all are equal")
	for award in PartyAwards.shared().awards:
		check(award["stat"] in RunStats.KEYS and award["best"] in ["most", "least"], "RS4 the award %s reads a number that is counted" % award["id"])
		check(UiIconSet.shared().has(award["id"]), "RS4 the award %s has a picture" % award["id"])
	check(UiIconSet.shared().has(&"so_close"), "RS5 So Close has a picture")


func test_rs5_nobody_leaves_empty_handed() -> void:
	var a := _run_stats({&"best_hit": 5000, &"damage": 90000, &"taken": 100, &"jumps": 40})
	var b := _run_stats({&"best_hit": 100, &"damage": 1000, &"taken": 9000, &"jumps": 36})
	var c := _run_stats({&"best_hit": 90, &"damage": 900, &"taken": 5000, &"jumps": 38})
	var given := PartyAwards.shared().give([a, b, c])
	check(_award_ids(given[2]) == [&"so_close"] and String(given[2][0]["text"]).contains("38 jumps"), "RS5 the third player nearly won with jumps %s" % [given[2]])
	var idle := PartyAwards.shared().give([_run_stats({&"best_hit": 5000}), _run_stats({&"taken": 0})])
	check(idle[1].size() == 1 and idle[1][0]["text"] == PartyAwards.shared().nothing_text, "RS5 even an idle player gets a line")
	check(PartyAwards.shared().give([a])[0].is_empty(), "RS6 no awards alone")


func test_rs7_counting() -> void:
	var s := RunStats.new()
	s.hit(100.0, "Bolt")
	s.hit(900.0, "Tidal Lance")
	s.hit(300.0, "Bolt")
	s.took(999999.0, 10000.0)
	check(s.of(&"damage") == 1300.0 and s.of(&"best_hit") == 900.0 and s.best_hit_name == "Tidal Lance", "RS7 damage adds up and the biggest hit keeps its name")
	check(s.of(&"taken") == 10000.0, "RS7 a silly killing blow counts as full health")
	check(PartyAwards.number(&"damage", 1234567.0) == "1,234,567" and PartyAwards.number(&"jumps", 12.0) == "12", "RS3 long numbers have commas")
	check(PartyAwards.number(&"metres", 2340.0) == "2.3 km" and PartyAwards.number(&"wet_seconds", 65.0) == "1:05", "RS3 distances and times read well")


func test_rs8_numbers_from_friends() -> void:
	var s := RunStats.new()
	s.hit(900.0, "Tidal Lance")
	s.add(&"jumps", 7)
	var back := RunStats.from_net(s.to_net())
	check(back.values == s.values and back.best_hit_name == "Tidal Lance", "RS8 the numbers survive the trip")
	var bad := RunStats.from_net({"damage": INF, "jumps": -5, "deaths": "many", "taken": NAN, "hack": 1, "best_hit_name": "x".repeat(500)})
	check(bad.of(&"damage") == 0.0 and bad.of(&"jumps") == 0.0 and bad.of(&"deaths") == 0.0 and bad.of(&"taken") == 0.0, "RS8 broken numbers become 0")
	check(not bad.values.has(&"hack") and bad.best_hit_name.length() == RunStats.NAME_LIMIT, "RS8 unknown numbers and endless names are cut")
	RunResults.last = null
	RunResults.receive(7, 42, s)
	RunResults.receive(9, 41, s)
	var r := RunResults.new()
	r.run_seed = 42
	r.add_player(1, "Host", &"stormcaller", _run_stats({&"jumps": 1}))
	r.add_player(7, "Friend", &"ogham_seer")
	r.add_player(9, "Late", &"barrow_knight")
	r.publish()
	check(r.players[1]["stats"] == s, "RS8 numbers that came early are kept for the right run")
	check(r.players[2]["stats"] == null and r.waiting() and r.awards()[0].is_empty(), "RS8 numbers from another run are ignored, and awards wait")
	r.keep_only([1, 7])
	check(r.players.size() == 2 and not r.waiting() and not r.awards()[1].is_empty(), "RS8 someone who left no longer holds up the awards")
	RunResults.last = null


# ---------------------------------------------------------------- town compass (specs/town-compass)

func test_tc1_directions() -> void:
	check(is_equal_approx(CompassMath.heading(Vector3(0, 0, -1)), 0.0) and is_equal_approx(CompassMath.heading(Vector3(1, 0, 0)), 90.0), "TC1 north is -Z and east is +X")
	check(is_equal_approx(CompassMath.offset(0.0, Vector3.ZERO, Vector3(5, 0, 0)), 90.0), "TC2 facing north, east is to the right")
	check(is_equal_approx(CompassMath.offset(170.0, Vector3.ZERO, Vector3(-0.0, 0, 5)), 10.0) and is_equal_approx(CompassMath.turn(-170.0, 170.0), -20.0), "TC1 it wraps past south")
	check(CompassMath.alpha(0.0, 75.0, 0.25) == 1.0 and CompassMath.alpha(75.0, 75.0, 0.25) == 0.0 and CompassMath.alpha(-70.0, 75.0, 0.25) < 0.5, "TC2 icons fade at the ends")


func test_tc4_not_too_much() -> void:
	check(CompassMath.in_range(30.0, 20.0, 0.0) and not CompassMath.in_range(10.0, 20.0, 0.0), "TC4 the shared icon shows from afar")
	check(CompassMath.in_range(10.0, 0.0, 20.0) and not CompassMath.in_range(20.0, 0.0, 20.0), "TC4 its places show close by")
	check(CompassMath.covered([100.0, 110.0, 130.0], 24.0) == [false, true, false], "TC4 a nearer icon covers a farther one, and a covered one covers nothing")


# ---------------------------------------------------------------- Glassmere (specs/glassmere/living-forest.md)

func test_lf27_any_three_open_the_lake() -> void:
	var d := LakeDoor.new(3)
	check(not d.fell(&"widow") and not d.fell(&"widow") and d.left() == 2, "LF27 the same boss counts once")
	check(not d.fell(&"a_hound") and d.left() == 2, "LF27 only bosses count")
	check(not d.fell(&"kiln") and d.fell(&"hart") and d.is_open(), "LF27 the third boss opens the lake, the Widow included")
	check(not d.fell(&"nessa") and d.is_open(), "LF27 it opens only once")
	var plain := LakeDoor.new(3)
	plain.fell(&"hart")
	plain.fell(&"nessa")
	check(plain.fell(&"orchard"), "LF27 it opens without the Widow too")


func test_lf14_turns_go_round() -> void:
	for clock in 7:
		var now := 0
		for i in 4:
			now += 1 if ForestEnemy.is_turn(i, 4, 1, clock) else 0
		check(now == 1, "LF14 one of four has its turn at %d" % clock)
	check(ForestEnemy.is_turn(1, 2, 2, 5), "LF14 nobody waits when there are few enough")
	check(not ForestEnemy.is_turn(-1, 1, 1, 0), "LF14 the dead have no turn")


func test_lf16_in_view() -> void:
	var eyes := Vector3(0, 1.6, 0)
	check(ForestEnemy.in_view(eyes, Vector3.FORWARD, Vector3(2, 1, -10), 46.0, 45.0), "LF16 in front is watched")
	check(not ForestEnemy.in_view(eyes, Vector3.FORWARD, Vector3(0, 1, 10), 46.0, 45.0), "LF16 behind your back is not")
	check(not ForestEnemy.in_view(eyes, Vector3.FORWARD, Vector3(0, 1, -10), 46.0, 7.0), "LF16 in the dark you only see close by")


func test_lf18_fire_keeps_to_leaves() -> void:
	var all := LeafFire.next_spots(Vector3.ZERO, [Vector3.ZERO], 2.0, func(_at: Vector3) -> bool: return true)
	check(all.size() == 6, "LF18 fire can run to six sides")
	var half := LeafFire.next_spots(Vector3.ZERO, [Vector3.ZERO], 2.0, func(at: Vector3) -> bool: return at.x > 0.0)
	check(half.size() > 0 and half.size() < 6, "LF18 it stops where there are no leaves")
	check(LeafFire.next_spots(Vector3.ZERO, all + ([Vector3.ZERO] as Array[Vector3]), 2.0, func(_at: Vector3) -> bool: return true).is_empty(), "LF18 it never burns the same spot twice")


func test_lf20_reflections_wait() -> void:
	check(not SkyDrop.is_due(24.0, false, 25.0) and SkyDrop.is_due(25.0, false, 25.0), "LF20 one lets go after the whole time")
	check(not SkyDrop.is_due(90.0, true, 25.0), "LF20 never in a fight")

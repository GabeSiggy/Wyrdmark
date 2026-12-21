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
	test_s4_s5_s6_rebinding()
	test_s7_saved_bindings()
	test_s2_s3_settings_saved_and_clamped()
	test_s13_telegraph_kinds()
	test_s14_colour_blind_palette()
	test_s16_s17_tutorial_tracker()
	test_s17_tutorial_data()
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


# ---------------------------------------------------------------- settings and onboarding spec

func test_s4_s5_s6_rebinding() -> void:
	var b := InputSetup.defaults()
	var r := InputSetup.bind_key(b, &"jump", KEY_SHIFT)
	check(r["ok"] and b[&"jump"]["keys"] == [KEY_SHIFT], "S4 jump can be rebound to Shift")
	check(r["swapped_with"] == &"dash" and b[&"dash"]["keys"] == [KEY_SPACE], "S5 dash took jump's old key (swap, nothing left unbound)")
	check(String(r["message"]).contains("(dash)"), "S5 the message names the swapped action")
	check(not InputSetup.bind_key(b, &"jump", KEY_ESCAPE)["ok"], "S6 Esc can't be bound")
	check(not InputSetup.bind_key(b, &"jump", KEY_F10)["ok"], "S6 testing keys can't be bound")
	check(not InputSetup.bind_key(b, &"debug_gear", KEY_G)["ok"], "S6 testing actions aren't rebindable")
	r = InputSetup.bind_key(b, &"ability_1", KEY_Q)
	check(r["ok"] and r["swapped_with"] == &"" and b[&"ability_1"]["keys"] == [KEY_Q], "S4 a free key binds with no swap")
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
	for action: StringName in [&"ability_1", &"ability_2", &"ability_3", &"ability_4", &"ability_5", &"ability_6", &"interrupt", &"dash", &"shield", &"defensive"]:
		if InputSetup.PAD.get(action, {}).is_empty():
			all_ok = false
	check(all_ok, "S9 all 10 bar slots have a controller button")


func test_s7_saved_bindings() -> void:
	var b := InputSetup.defaults()
	InputSetup.bind_key(b, &"interact", KEY_G)
	var saved := InputSetup.to_save(b)
	check(not saved.has("debug_gear") and not saved.has("clear_target"), "S6 testing keys and Esc are not saved")
	var back := InputSetup.from_save(saved)
	check(back[&"interact"]["keys"] == [KEY_G], "S2 a rebound key survives save and load")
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
		if not (g in known or g.begins_with("slot:")):
			ok = false
		if g == "reach" and not (st.get("marker") is Vector3):
			reach_ok = false
	check(d.steps.size() >= 12 and ok, "S17 every tutorial step has a goal the game knows")
	check(reach_ok, "S17 every walk-to step has a beacon spot")
	check(d.steps[0]["goal"] == "reach" and d.steps[d.steps.size() - 1]["goal"] == "reach", "S17 starts by walking and ends at the portal")

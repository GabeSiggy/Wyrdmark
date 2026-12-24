extends Node
## Build discovery in the real game (specs/build-discovery): the loadout screen, swapping and
## build codes on a live character, the carving bench and the recipe book.
## Prints "ok" or "FAIL" per check and exits 1 on a failure. Run with:
##   godot --headless --path . -- --autotest=builds
## For screenshots (saved to user://screenshots), run with a window:
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -- --autotest=builds

var failures: int = 0


func _ready() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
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
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	var c := p.combat
	# Keep the bag clean for this run (autotests never save loadouts or discoveries).
	var saved_bag := Game.bag.to_save()
	Game.bag.load_from([])
	check(c.abilities.size() == 12, "B1 the bar has 12 slots")
	check(c.slot_of(&"maelstrom") == 6, "B1 the Ultimate sits on Q (slot 7)")
	check(c.has_passive(&"static") and c.has_passive(&"gale_runner"), "B2 the default passives are active")
	# Loadout screen
	hud.loadout_screen.open()
	await wait(0.3)
	await shot("loadout_screen")
	check(hud.loadout_screen.visible, "B3 P opens the loadout screen")
	hud.loadout_screen._select_slot(4)
	hud.loadout_screen._place("static_arc")
	await wait(0.2)
	check(c.slot_of(&"static_arc") == 4 and c.abilities[2] == null, "C17 moving Static Arc to Flex 5 empties Flex 3 and the bar follows")
	var cd_before := 0.0
	c.cooldowns.start(&"downpour", 20.0)
	cd_before = c.cooldowns.remaining(&"downpour")
	hud.loadout_screen._select_slot(2)
	hud.loadout_screen._place("downpour")
	check(c.slot_of(&"downpour") == 2 and c.cooldowns.remaining(&"downpour") > cd_before - 1.0, "C20 a swapped ability keeps its cooldown")
	await shot("loadout_screen_changed")
	# Build code round trip on the live character
	hud.loadout_screen._copy_code()
	var code: String = hud.loadout_screen._code_edit.text
	check(code.begins_with("WM1-SC-"), "B7 Copy build code makes a code: " + code)
	hud.loadout_screen._switch_saved(1)
	check(Game.loadout_book(c.class_id).active == 1 and c.slot_of(&"downpour") == 4, "C22 switching to Loadout 2 changes the whole bar")
	hud.loadout_screen._code_edit.text = code
	hud.loadout_screen._load_code()
	check(c.slot_of(&"downpour") == 2, "B8 loading the code puts that build on Loadout 2")
	hud.loadout_screen._code_edit.text = "WM1-BK-123456789ABC-DE-Q"
	hud.loadout_screen._load_code()
	check(String(hud.loadout_screen._status.text).contains("isn't") or String(hud.loadout_screen._status.text).contains("typo") or String(hud.loadout_screen._status.text).contains("for the"), "B9 a bad code is refused: " + hud.loadout_screen._status.text)
	hud.loadout_screen.close()
	# C19: no swaps in combat
	var dummy := p.targeting.alive_enemies()[0]
	p.targeting.set_target(dummy)
	c.deal_damage(dummy, 10.0, &"lightning", null, "test")
	check(c.switch_saved_loadout(0) != "", "C19 switching loadouts in combat is refused")
	await wait(c.tuning.out_of_combat_seconds + 1.0)
	check(c.switch_saved_loadout(0) == "", "C19 out of combat it works")
	# Carving bench and recipe book
	Game.give_test_rune_kit()
	Game.bag.add({"kind": "material", "name": "Rune stone: Fire", "count": 1})
	Game.bag.add({"kind": "material", "name": "Rune stone: Haste", "count": 1})
	hud.open_carving_bench()
	await wait(0.3)
	var bench := hud.carving_panel
	check(bench.visible and bench.selected_gear >= 0, "B12 the carving bench opens with your gear")
	bench._pick_rune("Fire")
	bench._carve()
	var gear: Dictionary = Game.bag.items[bench.selected_gear]
	check(RuneFusion.runes_on(gear).size() == 1, "B13 the first rune is carved")
	bench._pick_rune("Haste")
	await wait(0.1)
	await shot("carving_preview")
	var known_before := Game.recipe_book.has_pair("Fire+Haste")
	check(known_before or String(bench._preview.text).contains("???"), "B14 an undiscovered pair previews as ???")
	bench._carve()
	gear = Game.bag.items[bench.selected_gear]
	check(RuneFusion.is_maxed(gear) and gear["fused"]["family"] == "Phoenix", "B15 Fire and Haste fuse into Phoenix")
	check(Game.recipe_book.has_pair("Fire+Haste"), "B15 the discovery is in the recipe book")
	await wait(0.2)
	await shot("carving_fused")
	bench._polish()
	gear = Game.bag.items[bench.selected_gear]
	check(not RuneFusion.has_runes(gear), "B18 polishing wipes the runes")
	bench.close()
	hud.toggle_recipe_book()
	await wait(0.3)
	await shot("recipe_book")
	check(String(hud.recipe_book_panel._text.text).contains("Phoenix"), "B17 the recipe book lists the found fusion")
	hud.toggle_recipe_book()
	Game.bag.load_from(saved_bag)
	Game.save_progress()
	print("BUILDS DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)

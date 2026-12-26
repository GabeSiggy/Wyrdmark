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


## Real mouse and key events, the way a player does it (specs/ability-screen).
func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		get_viewport().push_input(ev, true)
	await wait(0.1)


func _move(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	get_viewport().push_input(ev, true)
	await wait(0.1)


func _drag(from: Vector2, to: Vector2) -> void:
	await _move(from)
	for step in 6:
		var ev: InputEventMouse
		if step == 0 or step == 5:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = step == 0
			ev = b
		else:
			var m := InputEventMouseMotion.new()
			m.relative = (to - from) / 4.0
			ev = m
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if step < 5 else 0
		ev.position = from.lerp(to, minf(step / 4.0, 1.0))
		ev.global_position = ev.position
		get_viewport().push_input(ev, true)
		await wait(0.05)


func _press(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		get_viewport().push_input(ev, true)
	await wait(0.1)


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = down
		ev.pressure = 1.0 if down else 0.0
		get_viewport().push_input(ev, true)
	await wait(0.1)


func _card(screen: LoadoutScreen, file: String) -> AbilityTile:
	for n in screen._pool_box.find_children("*", "AbilityTile", true, false):
		if (n as AbilityTile).file == file:
			return n as AbilityTile
	return null


func _middle(t: Control) -> Vector2:
	return t.get_global_rect().get_center()


func _check_ability_screen(p: Player, hud: Hud, c: ClassCombat) -> void:
	var screen := hud.loadout_screen
	screen.working = Loadout.from_list(c.class_data.default_loadout)
	screen._commit()
	await _click(_middle(screen._tiles[7]))
	check(screen.selected_slot == 7, "U8 clicking the R key selects it")
	await _click(_middle(_card(screen, "waterspout")))
	check(c.slot_of(&"waterspout") == 7 and c.slot_of(&"thunderclap") < 0, "U1 U9 a skill goes on the old interrupt key with one click")
	check(String(screen._status.text).contains("interrupt"), "U6 the screen warns there is no interrupt: " + screen._status.text)
	await _press(KEY_4)
	check(screen.selected_slot == 3 and c.casting == null and c.cooldowns.is_ready(&"tidal_surge", true), "U8 U18 pressing 4 selects key 4 and casts nothing")
	await _move(_middle(_card(screen, "thunderclap")))
	await _press(KEY_G)
	check(c.slot_of(&"thunderclap") == 11, "U13 pressing G over a card puts it on G")
	await _click(_middle(screen._tiles[11]), MOUSE_BUTTON_RIGHT)
	check(c.abilities[11] == null and screen.selected_slot == 11, "U14 right-click empties a key and selects it")
	await _click(_middle(screen._tiles[4]), MOUSE_BUTTON_RIGHT)
	await _click(_middle(screen._tiles[5]), MOUSE_BUTTON_RIGHT)
	check(c.slot_of(&"call_the_thunderhead") == 5 and String(screen._status.text).contains("spender"), "U2 without a spender the bar stays as it was: " + screen._status.text)
	await shot("ability_screen_needs_spender")
	await _click(_middle(_card(screen, "call_the_thunderhead")))
	await _drag(_middle(screen._tiles[0]), _middle(screen._tiles[2]))
	check(c.slot_of(&"drench") == 2 and c.slot_of(&"static_arc") == 0, "U13 dragging key 1 onto key 3 swaps them")
	check(screen._tiles[2]._can_drop_data(Vector2.ZERO, {"other": 1}) == false, "U13 only abilities can be dropped on a key")
	await _drag(_middle(_card(screen, "breaker")), _middle(screen._tiles[0]))
	check(c.slot_of(&"breaker") == 0 and screen.selected_slot == 0, "U13 dragging a card onto key 1 puts it there")
	await _drag(_middle(_card(screen, "static_arc")), _middle(screen._tiles[0]))
	await _click(_middle(screen._tiles[12]))
	check(_card(screen, "drench") == null and _card(screen, "conductor") != null, "U10 a passive slot shows only passives")
	await _click(_middle(screen._tiles[0]))
	screen._search.text = "drags"
	screen._refresh()
	check(_card(screen, "undertow") != null and _card(screen, "drench") == null, "U11 search looks in descriptions")
	screen._search.text = ""
	screen._search.grab_focus()
	Input.action_press(&"move_forward")
	check(p.move_input() == Vector2.ZERO, "U11 typing in the search box doesn't walk you around")
	screen._search.release_focus()
	check(p.move_input() != Vector2.ZERO, "U11 walking works again after typing")
	Input.action_release(&"move_forward")
	screen.close()
	await _click(_middle(hud._slots[3]["panel"]), MOUSE_BUTTON_RIGHT)
	check(screen.visible and screen.selected_slot == 3, "U15 right-clicking key 4 on the real bar opens the screen on key 4")
	# The same with a controller, holding only what a controller has.
	var scroll := screen._pool_box.get_parent() as ScrollContainer
	check(screen._pool_box.size.y <= scroll.size.y, "U10 every ability shows without scrolling (%d of %d high)" % [screen._pool_box.size.y, scroll.size.y])
	await _pad(JOY_BUTTON_DPAD_LEFT)
	check(screen._tiles.has(get_viewport().gui_get_focus_owner()), "U21 a controller lands on a key of the bar")
	screen._tiles[3].grab_focus()
	var was_ready := c.cooldowns.is_ready(&"thunderclap", true)
	await _pad(JOY_BUTTON_A)
	check(get_viewport().gui_get_focus_owner() is AbilityTile and not screen._tiles.has(get_viewport().gui_get_focus_owner()), "U21 A on a key moves to the abilities")
	var first := (get_viewport().gui_get_focus_owner() as AbilityTile).file
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	var next := get_viewport().gui_get_focus_owner() as AbilityTile
	check(next != null and next.file != first, "U21 the D-pad moves to another ability")
	var picked := next.file
	await _pad(JOY_BUTTON_A)
	check(screen.working.slots[3] == picked and get_viewport().gui_get_focus_owner() == screen._tiles[3], "U21 A puts it on the key and goes back to the bar")
	await _pad(JOY_BUTTON_X)
	check(screen.working.slots[3] == "", "U21 X empties the key")
	await _pad(JOY_BUTTON_DPAD_UP)
	check(c.casting == null and c.cooldowns.is_ready(&"thunderclap", true) == was_ready and p.is_on_floor(), "U18 controller buttons cast nothing and don't jump while the screen is open")
	screen._tiles[Loadout.SLOT_COUNT].grab_focus()
	await _pad(JOY_BUTTON_A)
	check(get_viewport().gui_get_focus_owner() is AbilityTile and not screen._tiles.has(get_viewport().gui_get_focus_owner()), "U21 the passive list is reachable too, and the focus isn't lost when the list changes")
	await _pad(JOY_BUTTON_B)
	check(screen.visible and screen._tiles.has(get_viewport().gui_get_focus_owner()), "U21 B goes back to the bar first")
	screen._tiles[3].grab_focus()
	await _pad(JOY_BUTTON_B)
	check(not screen.visible, "U21 B closes the screen")
	Settings.open_menu()
	await wait(0.2)
	(get_tree().root.find_children("*", "SettingsMenu", true, false)[0] as SettingsMenu)._abilities_button.grab_focus()
	await _pad(JOY_BUTTON_A)
	check(screen.visible and not Settings.is_menu_open() and screen._tiles.has(get_viewport().gui_get_focus_owner()), "U21 Abilities in the Esc menu opens the screen, ready for the controller")
	screen.close()
	await _press(KEY_H)
	screen.open()
	check(screen._tiles[0].focus_mode == Control.FOCUS_NONE, "U21 with a mouse nothing holds the focus, so Space only jumps")


func run() -> void:
	await wait(0.6)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	var c := p.combat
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
	check(c.slot_of(&"static_arc") == 4 and c.slot_of(&"hammerfall") == 2, "U5 moving Static Arc to key 5 swaps it with Hammerfall and the bar follows")
	var cd_before := 0.0
	c.cooldowns.start(&"downpour", 20.0)
	cd_before = c.cooldowns.remaining(&"downpour")
	hud.loadout_screen._select_slot(0)
	hud.loadout_screen._place("downpour")
	check(c.slot_of(&"downpour") == 0 and c.cooldowns.remaining(&"downpour") > cd_before - 1.0, "C20 a swapped ability keeps its cooldown")
	await shot("loadout_screen_changed")
	# Build code round trip on the live character
	hud.loadout_screen._copy_code()
	var code: String = hud.loadout_screen._code_edit.text
	check(code.begins_with("WM1-SC-"), "B7 Copy build code makes a code: " + code)
	hud.loadout_screen._switch_saved(1)
	check(Game.loadout_book(c.class_id).active == 1 and c.slot_of(&"downpour") == 11, "C22 switching to Loadout 2 changes the whole bar")
	hud.loadout_screen._code_edit.text = code
	hud.loadout_screen._load_code()
	check(c.slot_of(&"downpour") == 0, "B8 loading the code puts that build on Loadout 2")
	hud.loadout_screen._code_edit.text = "WM1-BK-123456789ABC-DE-Q"
	hud.loadout_screen._load_code()
	check(String(hud.loadout_screen._status.text).contains("isn't") or String(hud.loadout_screen._status.text).contains("typo") or String(hud.loadout_screen._status.text).contains("for the"), "B9 a bad code is refused: " + hud.loadout_screen._status.text)
	await _check_ability_screen(p, hud, c)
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
	print("BUILDS DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)

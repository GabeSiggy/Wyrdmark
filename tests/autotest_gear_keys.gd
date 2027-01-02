extends "res://tests/autotest_street_watch.gd"

func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func begin() -> void:
	await super.begin()
	var crowd := "--storm-crowd" in OS.get_cmdline_user_args()
	var heavy := crowd and "--storm-heavies" in OS.get_cmdline_user_args()
	var found := false
	for group: Pack in get_tree().get_nodes_in_group("packs"):
		if group.pack_name == "The Streets 8":
			found = group.members().size() == (12 if heavy else (10 if crowd else 2))
			if heavy:
				var elites := 0
				for enemy in group.members():
					if enemy.is_heavy():
						elites += 1
						check(enemy.shows_health() and enemy.is_in_group("enemies"), "Live heavy plate")
					else:
						check(not enemy.shows_health(), "No ordinary plate")
				check(elites == 2, "Two heavies")
	check(found, "Launcher encounter size")
	var hero := Net.local_player()
	var caster := hero.combat as StormcallerCombat
	var kit := caster.kit
	check(kit != null and kit.weapon_id == "gale", "Gear launcher starts with Gale")
	for id in ["autumn", "ash", "light", "wand", "hammer", "blades", "gale"]:
		await press(KEY_BRACKETLEFT)
		check(kit.weapon_id == id, "Selected " + id)
	for id in ["hide", "mail", "silk"]:
		await press(KEY_BRACKETRIGHT)
		check(Game.equipment.item_in("Chest").storm_id == id, "Selected " + id)
	check(Game.equip_from_bag(kit._index("Feet", "mail")), "Single piece equipped outside combat")
	check(is_equal_approx(kit.guard,0.052), "Mixed armor totals")
	await press(KEY_B)
	await press(KEY_V)
	check(not hero.action_camera, "Free cursor for inventory")
	await press(KEY_V)
	await press(KEY_B)
	check(hero.action_camera, "Return to aiming")
	print("GEAR KEYS failures ", bad)
	get_tree().quit(1 if bad else 0)

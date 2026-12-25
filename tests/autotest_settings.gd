extends Node
## Checks the settings menu, rebinding, UI scale, tooltips and telegraph palettes in the Training Yard
## (settings spec S1, S4, S8, S12 to S15) and saves screenshots to user://screenshots:
##   godot --path . --rendering-driver opengl3 -- --autotest=settings

var shots_dir := "user://screenshots"
var p: Player
var fails: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, name])
	print("screenshot ", name)


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails += 1


func run() -> void:
	await wait(1.0)
	p = get_tree().get_first_node_in_group(&"player") as Player
	var hud: Hud = get_tree().current_scene.hud
	# S1: Esc with no target opens the menu and pauses solo play.
	p.targeting.set_target(null)
	var esc := InputEventAction.new()
	esc.action = &"clear_target"
	esc.pressed = true
	Input.parse_input_event(esc)
	await wait(0.3)
	expect(Settings.is_menu_open() and get_tree().paused, "S1 Esc with no target opens the menu and pauses solo")
	var tabs: TabContainer = Settings.menu._tabs
	for i in tabs.get_tab_count():
		tabs.current_tab = i
		await wait(0.2)
		await shot("settings_tab_%d_%s" % [i, tabs.get_tab_title(i).to_lower()])
	Settings.close_menu()
	await wait(0.2)
	expect(not Settings.is_menu_open() and not get_tree().paused, "S1 closing the menu unpauses")
	# S4/S5: rebinding shows on the bar.
	var r := Settings.bind_key(&"ability_1", KEY_N)
	await wait(0.2)
	expect(r["ok"] and (hud._slots[0]["key"] as Label).text == "N", "S4 the bar shows a rebound key")
	var r2 := Settings.bind_key(&"toggle_bag", KEY_K)
	await wait(0.2)
	expect(r2["ok"] and hud.help_bbcode().contains("K[/color]") and hud._help_text.text.contains("K[/color]"), "S4 the controls panel shows a rebound key")
	expect(player_combat_hint().contains("(N)"), "S4 key hints read the bindings")
	Settings.reset_controls()
	await wait(0.1)
	expect((hud._slots[0]["key"] as Label).text == "1", "S7 reset puts the bar back to 1")
	# S12: tooltip panel at Large.
	Settings.data.tooltip_size = 2
	Settings.apply()
	hud._show_tooltip(1)
	await wait(0.3)
	expect(hud._tooltip.visible and hud._tooltip.position.y > 0.0, "S12 the tooltip shows on screen")
	await shot("settings_tooltip_large")
	hud._tooltip.visible = false
	# S8: UI scale.
	for scale: float in [0.75, 1.3]:
		Settings.data.ui_scale = scale
		Settings.apply()
		await wait(0.4)
		await shot("settings_ui_scale_%d" % int(scale * 100))
		var vp := hud.get_viewport().get_visible_rect().size
		var bar: Control = (hud._slots[11]["panel"] as Control)
		expect(bar.global_position.x + 64 <= vp.x and bar.global_position.y + 64 <= vp.y, "S8 the action bar stays on screen at %d%%" % int(scale * 100))
	Settings.data.ui_scale = 1.0
	Settings.apply()
	# S27: sound volume.
	Settings.data.sound_volume = 0.5
	Settings.apply()
	expect(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.5), "S27 50% volume halves the signal")
	Settings.data.sound_volume = 0.0
	Settings.apply()
	expect(AudioServer.is_bus_mute(0), "S27 0% is silent")
	Settings.data.sound_volume = 1.0
	Settings.apply()
	expect(not AudioServer.is_bus_mute(0), "S27 sound comes back")
	# S13 to S15: one telegraph of each kind, in each palette.
	p.global_position = Vector3(0, 0.3, 10)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.75
	p.zoom = 14.0
	await wait(0.8)
	for pal in Settings.tuning.palette_names.size():
		Settings.data.telegraph_palette = pal
		Settings.apply()
		var made: Array[Telegraph] = []
		var spots := [Vector3(-6, 0, 2), Vector3(-2, 0, 2), Vector3(2, 0, 2), Vector3(6, 0, 2)]
		for k in 4:
			var t := Telegraph.circle(get_tree().current_scene, spots[k], 1.8, 30.0, Callable())
			t.set_kind(k as Telegraph.Kind)
			made.append(t)
		await wait(1.2)
		expect(made[0].color == Settings.telegraph_color(0), "S13 Danger uses the %s palette" % Settings.tuning.palette_names[pal])
		await shot("settings_telegraphs_%d" % pal)
		for t in made:
			t.cancel()
	print("settings autotest: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func player_combat_hint() -> String:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p.combat.key_hint(p.combat.abilities[0].id)

extends Node
## Plays the weekly loop in the Training Yard: fakes 3 clears, reads the Weekly Board, skips a week (F8),
## opens the Wyrd Cache, wears the reward and checks the gear score and health went up.
## Restores your saved progress at the end. Run with:
##   godot --path . -- --autotest=weekly
## Exit code 0 means every check passed. Spec: specs/weekly-progression.

var shots_dir := "user://screenshots"
var _failures := 0
var _backup := {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_failures += 1


func shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, shot_name])
	print("screenshot ", shot_name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func run() -> void:
	_backup = {"bag": Game.bag.to_save(), "equipment": Game.equipment.to_save(), "weekly": Game.weekly.to_save()}
	# Start clean: starter gear, empty bag, a fresh week.
	Game.bag.load_from([])
	Game.equipment.load_from({})
	Game.weekly.load_from({})
	Game.weekly.refresh()
	Game.gear_tier = Game.WORN_GEAR
	Game.gear_changed.emit()
	await wait(1.0)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var board := get_tree().current_scene.get_node("WeeklyBoard") as WeeklyBoard
	check(board != null, "WG9.2 the Weekly Board stands in the Training Yard")
	var hp_before := p.max_health
	check(is_equal_approx(Game.gear_score(), 95.0), "WG1.1 starter gear score 95")
	# Three clears this week: one Hard, two Normal.
	for tier in [1, 0, 0]:
		for b in 3:
			Game.record_weekly_boss()
		Game.record_weekly_run({"tier": tier, "feats": 2, "deaths": 0})
	check(Game.weekly.clears_this_week() == 3, "WG8.1 3 clears counted this week")
	p.global_position = board.global_position + Vector3(0, 0.2, -2.5)
	p.camera_yaw = PI
	await wait(0.4)
	board.interact(p)
	await wait(0.3)
	check(board.panel.is_open(), "WG9.1 E opens the board")
	await shot("weekly_board_this_week")
	# F8: next week.
	Game.debug_next_week()
	await wait(0.3)
	check(Game.weekly.cache_ready(), "WG8.2 the cache is ready after the reset")
	var opts := Game.weekly.vault_options()
	check(opts[0]["unlocked"] and opts[1]["unlocked"] and not opts[2]["unlocked"], "WG8.1 2 of 3 choices unlocked")
	check(int(opts[0]["item"]["item_level"]) == 110, "WG8.4 the Hard clear makes a 110 choice")
	board.panel.refresh()
	await shot("weekly_board_cache")
	board.panel._on_clicked("claim:0")
	var gear_index := -1
	for i in Game.bag.items.size():
		if Game.bag.items[i].get("kind") == "gear":
			gear_index = i
	check(not Game.weekly.cache_ready() and gear_index >= 0, "WG8.2 picking a choice puts it in the bag")
	board.panel.close()
	check(Game.equip_from_bag(gear_index), "WG2.1 the reward can be worn")
	await wait(0.2)
	check(is_equal_approx(Game.gear_score(), 96.875), "WG3.1 one 110 piece raises the score to 96.9")
	check(p.max_health > hp_before, "WG3.2 more gear score means more health right away")
	get_tree().current_scene.hud._bag.visible = true
	get_tree().current_scene.hud._refresh_bag()
	await shot("weekly_bag_worn_gear")
	# Put your own progress back.
	Game.bag.load_from(_backup["bag"])
	Game.equipment.load_from(_backup["equipment"])
	Game.weekly.load_from(_backup["weekly"])
	Game.save_progress()
	print("weekly autotest: %d failed" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

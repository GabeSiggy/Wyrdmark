extends Node
## Plays the whole Training Yard tutorial by itself (settings spec S16 to S19) and prints how long
## each step took. Works for every class:
##   godot --path . -- --autotest=tutorial [--class=barrow_knight|ogham_seer]
## Add --fixed-fps 60 to run faster than real time. Screenshots go to user://screenshots
## when there is a window (not with --headless).

var shots_dir := "user://screenshots"
var p: Player
var c: ClassCombat
var tut: TrainingTutorial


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


func face(point: Vector3) -> void:
	var d := point - p.global_position
	p.camera_yaw = atan2(-d.x, -d.z)


func run() -> void:
	await wait(1.0)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.error.connect(func(t: String) -> void: print("  (combat says: ", t, ")"))
	tut = get_tree().current_scene.get_node(^"Tutorial") as TrainingTutorial
	if not tut.tracker.active:
		print("FAIL tutorial did not start")
		get_tree().quit(1)
		return
	var start := Game.time
	await shot("tutorial_%s_start" % Game.player_class)
	var guard := 0
	while tut.tracker.active and guard < 400:
		guard += 1
		var idx := tut.tracker.index
		var step_start := Game.time
		var goal := tut.tracker.goal()
		await do_step(goal)
		# Wait for the step to change (most steps finish at once).
		var t := 0.0
		while tut.tracker.active and tut.tracker.index == idx and t < 6.0:
			await wait(0.1)
			t += 0.1
		print("step %d %-10s %.1fs %s" % [idx + 1, goal, Game.time - step_start, "ok" if tut.tracker.index != idx else "(retry)"])
	var total := Game.time - start
	print("tutorial finished: ", tut.tracker.is_finished(), "  bot time %.0fs  saved state: %s" % [total, Settings.data.tutorial_state])
	await shot("tutorial_%s_done" % Game.player_class)
	get_tree().quit(0 if tut.tracker.is_finished() else 1)


func do_step(goal: String) -> void:
	match goal:
		"reach":
			var m: Vector3 = tut.current_marker()
			p.global_position = m + Vector3(0, 0.3, 0.5)
			await wait(0.3)
		"look":
			for i in 30:
				p.camera_yaw += 0.07
				await wait(0.03)
			p.camera_yaw = 0.0
		"jump":
			Input.action_press(&"jump")
			await wait(0.1)
			Input.action_release(&"jump")
			await wait(0.4)
		"target":
			p.camera_yaw = 0.0
			p.global_position = Vector3(0, 0.3, -2.5)
			await wait(0.6)
			p.targeting.tab_target()
			await wait(0.2)
		"tooltip":
			get_tree().current_scene.hud._show_tooltip(0)
			await wait(0.3)
			await shot("tutorial_%s_tooltip" % Game.player_class)
			get_tree().current_scene.hud._tooltip.visible = false
		"spender":
			var s := tut.spender_slot()
			if s != 5:
				print("FAIL SP42 the tutorial teaches the everyday spender on key 6, not slot %d" % s)
				get_tree().quit(1)
				return
			for i in 3:
				c.try_use(0)
				await wait(1.7)
			c.try_use(s)
			await wait(1.0)
		"dodge":
			while tut._practice == null and tut.tracker.goal() == "dodge":
				await wait(0.1)
			await wait(0.4)
			await shot("tutorial_%s_dodge" % Game.player_class)
			p.global_position += Vector3(5, 0, 0)
			await wait(2.0)
		"interrupt":
			var d := tut._casting_dummy
			p.global_position = tut.current_marker() + Vector3(0, 0.3, 0)
			face(d.global_position)
			await wait(0.6)
			p.targeting.set_target(d)
			while not d.is_casting():
				await wait(0.1)
			await wait(0.5)
			await shot("tutorial_%s_interrupt" % Game.player_class)
			c.try_use(c.slot_of_kind(&"interrupt"))
			await wait(0.5)
		"rest":
			while p.in_combat():
				await wait(0.5)
			var ev := InputEventAction.new()
			ev.action = &"rest"
			ev.pressed = true
			Input.parse_input_event(ev)
			await wait(0.5)
		"menu":
			Settings.open_menu()
			await wait(0.5)
			await shot("tutorial_%s_menu" % Game.player_class)
			Settings.close_menu()
			await wait(0.2)
		"read":
			await wait(0.5)
		_:
			if goal.begins_with("kind:"):
				c.try_use(c.slot_of_kind(StringName(goal.trim_prefix("kind:"))))
				await wait(1.0)
			elif goal.begins_with("slot:"):
				if p.global_position.distance_to(Vector3(0, 0, -2.5)) > 1.5:
					p.global_position = Vector3(0, 0.3, -2.5)
					await wait(0.6)  # land first: casting in the air counts as moving
				p.camera_yaw = 0.0
				if p.targeting.current_target == null:
					p.targeting.tab_target()
				c.try_use(int(goal.trim_prefix("slot:")))
				await wait(2.2)

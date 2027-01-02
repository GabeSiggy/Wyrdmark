extends Node
## Shared by the tests of the Salt Court's boss rooms: puts one room far away in the training yard.
## With --fight a test player fights the boss for real, and the log says how long it took.
## With --shots=DIR it saves pictures (needs a window, not --headless).

const AT := Vector3(300, 0, 300)
const SmartBot = preload("res://tests/smart_bot.gd")

var failures: int = 0
var room: BossRoom
var boss: BossBase
var player: Player


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	go.call_deferred()


func make_room() -> BossRoom:
	return null


func go() -> void:
	pass


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func put(at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.15, 0)
	player.velocity = Vector3.ZERO


func has_arg(a: String) -> bool:
	return a in OS.get_cmdline_user_args()


func open_room() -> void:
	await wait(0.6)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	room = make_room()
	room.position = AT
	room.rotation_degrees.y = 90.0
	get_tree().current_scene.add_child(room)
	room.build()
	boss = room.boss
	player.rescue_below = -80.0
	player.respawn_point = room.to_global(room.entry) + Vector3(0, 0.3, 0)
	put(room.to_global(room.entry))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _shots(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func start_fight() -> void:
	boss.engage()
	await wait(0.2)


## Keeps his own timers from firing while the test tries one thing at a time.
func quiet() -> void:
	for k: StringName in boss.timers:
		boss.timers[k] = 9999.0


func finish_fight() -> void:
	boss.engage()
	await wait(0.3)
	boss.take_hit(HitInfo.make(boss.health * 20.0, &"physical", &"", "Test", player))
	await wait(0.5)
	check(boss.is_dead and boss._walls.is_empty(), "%s can be beaten" % boss.display_name)
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Whom the test player should hit now.
func pick() -> EnemyBase:
	var best: EnemyBase = boss
	for n in boss._spawned:
		if is_instance_valid(n) and n is EnemyBase and not (n as EnemyBase).is_dead:
			best = n
	return best


## What a careful player does besides hitting. Returns true when it used the turn.
func think() -> bool:
	return false


func _fight() -> void:
	var tries := 0
	var t := 0.0
	var low := 1.0
	var hurt: Dictionary = {}
	Game.log_line.connect(func(line: String) -> void:
		if " hits you for " in line:
			var bits := line.split(" hits you for ")
			hurt[bits[0]] = int(hurt.get(bits[0], 0)) + int(bits[1]))
	boss.engage()
	while t < 600.0 and not boss.is_dead:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		low = minf(low, player.health / player.max_health)
		if player.is_dead:
			tries += 1
			print("died after %ds with %s at %d%%, hurt by: %s" % [boss.fight_time(), boss.display_name, 100.0 * boss.health / boss.max_health, hurt])
			if tries >= 3:
				break
			boss.reset_boss()
			player.respawn()
			t = 0.0
			boss.engage()
			continue
		if think():
			continue
		var target := pick()
		if target != null and not target.is_dead:
			player.targeting.set_target(target)
			var to := target.global_position - player.global_position
			player.camera_yaw = atan2(-to.x, -to.z)
			var want := (2.5 if player.combat.class_id == &"barrow_knight" else 14.0) + target.body_radius
			if to.length() > want + 1.0:
				player.global_position += to.slide(Vector3.UP).normalized() * Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time()
			SmartBot.step(player, target)
	print("hurt by: ", hurt)
	print("FIGHT %s %s: %s in %ds, deaths %d, lowest health %d%%" % [player.combat.class_id, boss.display_name, "won" if boss.is_dead else "lost", t, tries, low * 100.0])
	# quit() waits for the end of the frame, so nothing after the fight may run.
	get_tree().quit()
	await get_tree().create_timer(60.0).timeout


## Moments worth a picture: name -> what to do first. Rooms add their own.
func moments() -> Dictionary:
	return {}


## Pictures from the player's own camera and one from above, mid-fight.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	print("SHOTS begin ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = false
	Game.debug_god_mode = true
	await start_fight()
	var above := Camera3D.new()
	add_child(above)
	above.position = room.to_global(Vector3(room.size.x * 0.42, 14.0, room.size.y * 0.44))
	above.look_at(room.to_global(Vector3(0, 1.5, -2)))
	above.fov = 75
	var list := moments()
	list["fight"] = func() -> void: pass
	# Frames nobody looks at are not drawn, so this needs --fixed-fps 60. Take the switch out if the
	# game ever uses GPU particles.
	# --moments=a,b takes only those, so slow computers can split the work.
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--moments="):
			only = a.trim_prefix("--moments=").split(",")
	for id: String in list:
		if not only.is_empty() and not only.has(id):
			continue
		RenderingServer.render_loop_enabled = false
		await (list[id] as Callable).call()
		RenderingServer.render_loop_enabled = true
		var to := boss.global_position - player.global_position
		player.camera_yaw = atan2(-to.x, -to.z)
		for view: String in ["own", "above"]:
			if view == "above":
				above.make_current()
			else:
				player.camera.make_current()
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s-%s.jpg" % [dir, id, view], 0.9)
	print("SHOTS done ", Time.get_ticks_msec())
	get_tree().quit()

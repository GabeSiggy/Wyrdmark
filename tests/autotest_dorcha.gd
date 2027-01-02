extends "res://tests/boss_room_test.gd"
## Dorcha, the Black Mare (specs/wispmire-hollow/dorcha.md DM1 to DM12), in an empty room.
##   godot --headless --fixed-fps 60 --path . res://tests/boss_room.tscn -- --autotest=dorcha [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

var b: Dorcha


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Scenery.block(get_tree().current_scene, Vector3(80, 1, 80), AT - Vector3(0, 0.5, 0))
	b = Dorcha.place(get_tree().current_scene, AT)
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(0, 0.3, 23)
	put(AT + Vector3(0, 0, 23))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func hush() -> void:
	quiet()
	b._hooves_in = 9999.0


func set_mare(at: Vector3, to: Vector3) -> void:
	b.cancel_cast()
	b._set_hidden(false)
	b.doing = Dorcha.Doing.FIGHT
	b.left = 9999.0
	b.global_position = AT + at
	b.face_toward(AT + to)
	hush()


func heal_up() -> void:
	player.health = player.max_health
	player.auras.clear()
	player.external_velocity = Vector3.ZERO


func until(what: Callable, most: float) -> bool:
	var end := Game.time + most
	while Game.time < end:
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func lost() -> float:
	return 1.0 - player.health / player.max_health


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.standing().size() == 8, "DM1 she waits in a ring of eight stones")
	put(AT + Vector3(0, 0, 9))
	await wait(0.3)
	check(b.is_engaged, "DM1 she notices you")
	hush()
	await wait(1.2)
	# DM2: hooves and kick.
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	put(AT + Vector3(0, 0, 3.5))
	heal_up()
	b._hooves_in = 0.0
	await wait(0.9)
	check(lost() > 0.0, "DM2 her hooves hit in front")
	hush()
	heal_up()
	b.face_toward(AT + Vector3(0, 0, -5))
	b._behind = 99.0
	await wait(1.1)
	check(lost() > 0.0 and player.global_position.distance_to(b.global_position) > 4.5, "DM2 whoever stays behind her gets kicked away")
	# DM3: a run you step out of, and one you don't.
	for dodge: bool in [true, false]:
		set_mare(Vector3(0, 0, -12), Vector3(0, 0, 9))
		put(AT + Vector3(0, 0, 6))
		heal_up()
		b.timers[&"run"] = 0.0
		await until(func() -> bool: return b.is_casting() and b._locked and b.cast_remaining < 0.3, 4.0)
		if dodge:
			put(AT + Vector3(3.5, 0, 6))
		await until(func() -> bool: return b.doing == Dorcha.Doing.REST, 5.0)
		check((lost() == 0.0) == dodge and not player.is_dead, "DM3 %s (%d%%)" % ["a late step aside is enough" if dodge else "standing in her way hurts a lot", lost() * 100])
	# DM4: behind a stone.
	heal_up()
	var s := b.standing()[0]
	var out := (s.global_position - AT).normalized()
	set_mare(Vector3.ZERO, s.global_position - AT)
	put(s.global_position + out * 2.0)
	await wait(0.2)
	b._start_run(out, b.f("run_speed"))
	await until(func() -> bool: return b.doing == Dorcha.Doing.REST, 4.0)
	check(lost() == 0.0 and s.standing, "DM4 she shies at a stone, and it stays")
	# DM5, DM6: the mane, and into a stone.
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	put(AT + Vector3(0, 0, 12))
	b.timers[&"mane"] = 0.0
	await wait(2.2)
	check(b.rider == null, "DM5 out of reach the mane misses")
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	put(AT + Vector3(0, 0, 5))
	b.timers[&"mane"] = 0.0
	await until(func() -> bool: return b.rider != null, 4.0)
	check(b.rider == player and b.doing == Dorcha.Doing.RIDE, "DM5 in reach it puts you on her back")
	var before := b.health
	var hit := HitInfo.make(500.0, &"physical", &"", "Test", player)
	b.take_hit(hit)
	check(b.health < before, "DM5 you can hit her while you ride")
	await _steer_to_stone()
	check(b.doing == Dorcha.Doing.DAZED and b.standing().size() == 7 and lost() == 0.0, "DM6 she runs where you look, and a stone stuns her")
	check(b.rider == null and player.is_physics_processing(), "DM6 you are off her back and can walk")
	hit = HitInfo.make(1000.0, &"physical", &"", "Test", player)
	b.take_hit(hit)
	check(is_equal_approx(hit.amount, 1300.0), "DM6 and she takes 30% more")
	# DM7: reins, DM8: the dive.
	await until(func() -> bool: return b.doing == Dorcha.Doing.FIGHT, 7.0)
	heal_up()
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	b.mount(player)
	b.pulls_back = true
	await until(func() -> bool: return b.rider == null, 4.0)
	b.pulls_back = false
	check(absf(lost() - 0.1) < 0.03 and player.is_physics_processing(), "DM7 pulling back gets you off for a tenth of your health (%d%%)" % (lost() * 100))
	heal_up()
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	b.mount(player)
	player.camera_yaw = PI
	await until(func() -> bool: return b.rider == null, 9.0)
	check(b.dives == 1 and absf(lost() - 0.35) < 0.04, "DM8 at the edge she dives with you (%d%%)" % (lost() * 100))
	# A death on her back must not hold you there.
	heal_up()
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	b.mount(player)
	await wait(0.2)
	player.die("Test")
	await wait(0.1)
	check(b.rider == null and player.is_physics_processing(), "DM5 a death on her back lets you go")
	player.respawn()
	await wait(0.2)
	b.reset_boss()
	check(b.standing().size() == 8, "DM12 after a defeat all stones stand again")
	put(AT + Vector3(0, 0, 6))
	b.engage()
	await wait(0.1)
	# DM9: fog, hidden, two runs.
	heal_up()
	set_mare(Vector3(0, 0, 3), Vector3.ZERO)
	b.health = b.max_health * 0.6
	await until(func() -> bool: return b.doing == Dorcha.Doing.HIDDEN, 2.0)
	check(b.phase == 2 and not b.visible, "DM9 she vanishes in the fog")
	var runs: Array[int] = [0]
	var was: Array[int] = [b.doing]
	Game.debug_god_mode = true
	await until(func() -> bool:
		if b.doing == Dorcha.Doing.RUN and was[0] != Dorcha.Doing.RUN:
			runs[0] += 1
		was[0] = b.doing
		return b.doing == Dorcha.Doing.FIGHT, 30.0)
	Game.debug_god_mode = false
	check(runs[0] == 2 and b.visible, "DM9 she comes through twice, then fights again")
	# DM10: the deep.
	heal_up()
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	b.health = b.max_health * 0.28
	await until(func() -> bool: return b.phase == 3, 2.0)
	hush()
	put(AT + Vector3(0, 0, 19))
	await wait(1.8)
	check(b.phase == 3 and player.global_position.distance_to(AT) < 15.0 and absf(lost() - 0.08) < 0.03, "DM10 the outer water is too deep to stand in")
	set_mare(Vector3.ZERO, Vector3(0, 0, 5))
	put(AT + Vector3(0, 0, -13))
	b.timers[&"mane"] = 0.0
	await until(func() -> bool: return b.rider != null, 4.0)
	check(b.rider == player, "DM10 now the mane always finds you")
	await _steer_to_stone()
	await wait(1.0)
	check(b.doing == Dorcha.Doing.DAZED and b.global_position.distance_to(AT) < 15.0 and player.global_position.distance_to(AT) < 15.0, "DM10 after a stone you both land where you can stand")
	await until(func() -> bool: return b.doing == Dorcha.Doing.FIGHT, 7.0)
	hush()
	await finish_fight()


## Looks at the nearest stone in front until she hits it.
func _steer_to_stone() -> void:
	await until(func() -> bool:
		_look_at_stone()
		return b.rider == null, 9.0)


func _look_at_stone() -> bool:
	var best := Vector3.INF
	var least := INF
	for s in b.standing():
		var cost := b._flat(b.global_position, s.global_position) + b._off(s.global_position) * 0.12
		if cost < least:
			least = cost
			best = s.global_position
	if best == Vector3.INF:
		return false
	var to := best - b.global_position
	player.camera_yaw = atan2(-to.x, -to.z)
	return true


# ------------------------------------------------------------ a careful player

func _walk_to(at: Vector3) -> void:
	var to := (at - player.global_position).slide(Vector3.UP)
	player.global_position += to.limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())


func _side_step(dir: Vector3) -> void:
	var on := Geometry3D.get_closest_point_to_segment(player.global_position, b.global_position, b.global_position + dir * 50.0)
	if b._flat(on, player.global_position) < 2.6:
		var side := dir.cross(Vector3.UP).normalized()
		var way := 1.0 if (player.global_position - b.global_position).dot(side) >= 0.0 else -1.0
		if (player.global_position + side * way * 3.0).distance_to(AT) > (b.f("deep_from") if b.phase == 3 else b.ring_seal) - 1.5:
			way = -way
		_walk_to(player.global_position + side * way * 3.0)


func think() -> bool:
	if b.doing == Dorcha.Doing.RIDE:
		b.pulls_back = not _look_at_stone()
		return true
	b.pulls_back = false
	if b.is_casting() and b.cast_name == "Run Down" and b.cast_remaining < 0.9:
		_side_step(b._aim)
		return true
	if b.doing == Dorcha.Doing.RUN:
		_side_step((b._run_to - b._run_from).normalized())
		return true
	if b.doing == Dorcha.Doing.COMING:
		_side_step(b._aim)
		return true
	if b.doing == Dorcha.Doing.HIDDEN:
		_walk_to(AT)
		return true
	if b.phase == 3 and player.global_position.distance_to(AT) > 13.0:
		_walk_to(AT)
		return true
	return false


func pick() -> EnemyBase:
	return boss


# ------------------------------------------------------------ pictures

func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.debug_god_mode = true
	var cam := Camera3D.new()
	cam.fov = 60.0
	get_tree().current_scene.add_child(cam)
	# Frames nobody looks at are not drawn, so this needs --fixed-fps 60. Take it out if the game ever
	# uses GPU particles.
	RenderingServer.render_loop_enabled = false
	var snap := func(id: String, from: Vector3, to: Vector3) -> void:
		cam.global_position = from
		cam.look_at(to)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)
		RenderingServer.render_loop_enabled = false
	put(AT + Vector3(0, 0, 23))
	await wait(0.5)
	await snap.call("1-stand", AT + Vector3(5, 2.0, -3.5), AT + Vector3(0, 1.9, 0))
	put(AT + Vector3(0, 0, 9))
	await wait(0.4)
	set_mare(Vector3.ZERO, Vector3(0, 0, 9))
	b.timers[&"run"] = 0.0
	await wait(0.9)
	await snap.call("2-paw", AT + Vector3(4, 1.7, 5), AT + Vector3(0, 1.8, 0))
	await until(func() -> bool: return b.doing == Dorcha.Doing.RUN and b.global_position.z > AT.z + 6.0, 4.0)
	await snap.call("3-run", b.global_position + Vector3(6, 1.7, 3), b.global_position + Vector3(0, 1.7, 0))
	set_mare(Vector3.ZERO, Vector3(0, 0, 9))
	b.mount(player)
	await wait(0.5)
	RenderingServer.render_loop_enabled = true
	player.camera.make_current()
	player.camera_pitch = -0.12
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/4-ride.jpg" % out, 0.9)
	get_tree().quit()
	await wait(60.0)

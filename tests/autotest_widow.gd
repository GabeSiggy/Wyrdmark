extends "res://tests/boss_room_test.gd"
## The Widow Under the Loom (specs/glassmere/widow.md WU1 to WU11), in her cellar.
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=widow [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

const Grove := preload("res://tools/creative/widow/grove.gd")
var b: WidowUnderTheLoom


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var cellar := Node3D.new()
	get_tree().current_scene.add_child(cellar)
	cellar.global_position = AT
	Grove.cellar(cellar)
	b = WidowUnderTheLoom.place(get_tree().current_scene, AT, cellar)
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(-6, 0.3, 9.5)
	put(AT + Vector3(-6, 0, 9.5))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func hush() -> void:
	for id: StringName in [&"race", &"drop", &"lanes", &"stitch", &"lings", &"candle"]:
		b.timers[id] = 9999.0
	b._bite_in = 9999.0


func heal_up() -> void:
	player.health = player.max_health
	player.auras.clear()
	player.external_velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO
	b.poison.clear()


func until(what: Callable, most: float) -> bool:
	var end := Game.time + most
	while Game.time < end:
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func hit(what: EnemyBase, much: float, school: StringName = &"physical") -> void:
	what.take_hit(HitInfo.make(much, school, &"", "Test", player))


func set_widow(at: Vector3) -> void:
	b.cancel_cast()
	b.doing = WidowUnderTheLoom.Doing.FIGHT
	b.global_position = AT + at
	hush()


func calm() -> bool:
	return b.doing == WidowUnderTheLoom.Doing.FIGHT


func lost() -> int:
	return int(player.max_health - player.health)


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.candles.size() == 8, "WU1 she weaves under her loom, by eight candles")
	put(AT + Vector3(0, 0, 5))
	await wait(0.3)
	check(b.is_engaged, "WU1 she notices you")
	hush()
	# WU2: the bite.
	set_widow(Vector3.ZERO)
	put(AT + Vector3(0, 0, 3.4))
	await wait(0.5)
	heal_up()
	b._bite()
	await wait(0.7)
	check(lost() > 300 and b.poison.size() == 1, "WU2 her bite hurts and poisons (%d)" % lost())
	var after := lost()
	await wait(2.0)
	check(lost() > after, "WU2 the poison goes on")
	await wait(4.0)
	check(b.poison.is_empty(), "WU2 until you stay away from her")
	# WU3: the trip line, dodged.
	set_widow(Vector3(0, 0, -6))
	put(AT + Vector3(0, 0, 3))
	heal_up()
	b._pull_taut(player)
	check(b.threads.size() == 1 and b.threads[0].distance_to(player.global_position) < 0.3, "WU3 a thread tightens through where you stand")
	put(AT + Vector3(4, 0, 3))
	await until(calm, 5.0)
	hush()
	check(lost() == 0 and b.global_position.z > AT.z + 7.0, "WU3 she races along it, past you if you step aside")
	check(b.threads.size() == 1 and not b.threads[0].taut, "WU4 the thread stays")
	# Not dodged.
	set_widow(Vector3(-7, 0, 0))
	put(AT + Vector3(4, 0, 0.5))
	b._pull_taut(player)
	await until(calm, 5.0)
	hush()
	check(lost() > 1500, "WU3 or through you (%d)" % lost())
	heal_up()
	b.timers[&"race"] = 9999.0
	put(AT + Vector3(0, 0, 6))
	await wait(0.2)
	check(player.auras.has(&"silk") and player.slow_multiplier() < 0.8 and b.timers[&"race"] < 5.0, "WU4 touching a thread slows you and calls her")
	hush()
	put(AT + Vector3(6, 0, 8))
	heal_up()
	# WU5: cut it while it is taut.
	set_widow(Vector3(-7, 0, 4))
	b._pull_taut(player)
	await wait(0.3)
	var line := b._race
	var out := Vector3(4.0, 0, 5.0)
	put(line.global_position + out)
	aim_at(line)
	await wait(0.15)
	check(player.targeting.aimed_enemy() == line, "WU5 the crosshair finds its knot")
	hit(line, 90000.0)
	await wait(0.1)
	check(b.doing == WidowUnderTheLoom.Doing.REST and not b.is_casting() and lost() == 0, "WU5 cut it, and she stumbles")
	await until(calm, 5.0)
	hush()
	var before := b.threads[0].health
	hit(b.threads[0], 100.0, &"fire")
	check(absf(before - b.threads[0].health - 300.0) < 2.0, "WU4 fire clears threads three times as fast")
	# WU6, WU7: the Last Stitch.
	put(AT + Vector3(0, 0, 9))
	b.health = b.max_health * 0.64
	await until(func() -> bool: return b.doing == WidowUnderTheLoom.Doing.HANG, 4.0)
	hush()
	check(b.phase == 2 and b.open_knots() == 2, "WU6 at 65% she hangs from two silk knots")
	before = b.health
	hit(b, 5000.0)
	check(b.health == before, "WU6 nothing reaches her up there")
	heal_up()
	b.timers[&"stitch"] = 0.0
	b.timers[&"lings"] = 0.0
	await wait(1.4)
	check(lost() > 500 and player.auras.has(&"rooted"), "WU6 she stitches you to the floor if you stay")
	check(b._spawned.any(func(x: Variant) -> bool: return is_instance_valid(x) and x is Spiderling), "WU7 spiderlings come down")
	hush()
	for k: OrchardTarget in b.knots.duplicate():
		hit(k, 90000.0)
	await wait(0.3)
	check(b.doing == WidowUnderTheLoom.Doing.OPEN, "WU6 both knots broken, she falls")
	before = b.health
	hit(b, 1000.0)
	check(before - b.health > 1200.0, "WU6 and takes more damage (%d)" % int(before - b.health))
	await until(calm, 8.0)
	hush()
	# WU8: the drop.
	for x: Variant in b._spawned.duplicate():
		if is_instance_valid(x) and x is Spiderling:
			(x as Spiderling).kill()
	heal_up()
	b.timers[&"drop"] = 0.0
	await until(func() -> bool: return b.doing == WidowUnderTheLoom.Doing.LURK, 3.0)
	hush()
	check(b.collision_layer == 0 and not b.can_tab_to(), "WU8 she is up in the rafters")
	await until(func() -> bool: return b._has_drop, 4.0)
	put(b._shadow + (AT - b._shadow).slide(Vector3.UP).normalized() * 5.5)
	player.auras.clear()
	await until(calm, 5.0)
	hush()
	check(lost() == 0 and b.collision_layer != 0, "WU8 she drops where her dust fell")
	# WU9: borrowed seconds.
	b.health = b.max_health * 0.29
	await wait(0.2)
	hush()
	check(b.phase == 3, "WU9 at 30% the loom weaves time")
	var always := true
	for k in 300:
		b._lanes = b.plan_lanes(AT + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)))
		var found := false
		for x in range(-9, 10):
			for z in range(-9, 10):
				found = found or not b.in_lane(AT + Vector3(x, 0, z), 0.5)
		always = always and found and b._lanes.size() == 4
	check(always, "WU9 four lanes, and there is always a safe spot")
	b._lanes.clear()
	heal_up()
	b._borrow_seconds(player)
	await wait(0.5)
	check(b._gray != null and b.in_lane(player.global_position), "WU9 one lane goes through you")
	await until(func() -> bool: return b.doing == WidowUnderTheLoom.Doing.REST, 5.0)
	check(lost() > 2000, "WU9 the lanes snap shut (%d)" % lost())
	await until(calm, 3.0)
	hush()
	# WU10: the candles.
	heal_up()
	b.health = b.max_health * 0.09
	await wait(0.2)
	check(b.unravelling, "WU10 at 10% she pulls the cloak apart")
	b.timers[&"candle"] = 0.0
	await wait(0.2)
	check(b.lit == 7, "WU10 the candles go out one by one")
	b.lit = 1
	b.timers[&"candle"] = 0.0
	await wait(0.2)
	check(player.is_dead, "WU10 after the last one you die")
	b.reset_boss()
	player.respawn()
	heal_up()
	await wait(0.5)
	check(not b.is_engaged and b.phase == 1 and b.threads.is_empty() and b.lit == 8 and b._stitched == 0 and b.global_position.distance_to(b.home) < 0.5, "WU11 after a defeat she weaves again")
	put(AT + Vector3(0, 0, 5))
	await finish_fight()


func aim_at(at: EnemyBase) -> void:
	var to := at.center() - (player.global_position + Vector3.UP * 1.7)
	player.camera_yaw = atan2(-to.x, -to.z)
	player.camera_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	player.rotation.y = player.camera_yaw


# ------------------------------------------------------------ a careful player

func _walk_to(at: Vector3) -> void:
	player.global_position += (at - player.global_position).slide(Vector3.UP).limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())


func _bad(at: Vector3) -> float:
	var cost := 0.0
	for n in get_tree().current_scene.get_children():
		if n is Telegraph and (n as Telegraph).duration > 0.8 and (n as Telegraph).contains(at):
			cost += 60.0
	if b.in_lane(at, 0.3):
		cost += 60.0
	for t in b.threads:
		if t.taut and t.distance_to(at) < 2.6:
			cost += 60.0
		elif t.distance_to(at) < 0.7:
			cost += 8.0
	return cost


func _safe() -> Vector3:
	var best := player.global_position
	var least := INF
	for ring in 8:
		for k in (1 if ring == 0 else 12):
			var at := player.global_position + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * ring * 1.3
			if absf(at.x - AT.x) > 10.0 or absf(at.z - AT.z) > 10.0:
				continue
			var cost := ring * 1.3 + _bad(at)
			if cost < least:
				least = cost
				best = at
	return best


func think() -> bool:
	if player.auras.has(&"rooted"):
		return false
	var bad := _bad(player.global_position)
	if bad >= 60.0:
		_walk_to(_safe())
		return true
	if b.doing == WidowUnderTheLoom.Doing.LURK or b.doing == WidowUnderTheLoom.Doing.CLIMB:
		return b.threads.is_empty()
	return false


func pick() -> EnemyBase:
	var near: EnemyBase = null
	for n in b._spawned:
		if is_instance_valid(n) and n is EnemyBase and not (n as EnemyBase).is_dead and (not n is SilkThread or b.threads.size() > 2 or b.is_up()):
			if near == null or b._flat(n.global_position, player.global_position) < b._flat(near.global_position, player.global_position):
				near = n
	if b.doing == WidowUnderTheLoom.Doing.OPEN or b.unravelling:
		return boss
	return near if near != null else boss


# ------------------------------------------------------------ pictures

func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.debug_god_mode = true
	player.health = player.max_health
	var cam := Camera3D.new()
	cam.fov = 65.0
	get_tree().current_scene.add_child(cam)
	RenderingServer.render_loop_enabled = false
	var snap := func(id: String, from: Vector3, to: Vector3) -> void:
		cam.global_position = AT + from
		cam.look_at(AT + to)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)
		RenderingServer.render_loop_enabled = false
	await wait(1.0)
	await snap.call("1-weaving", Vector3(2.5, 2.4, 4.5), Vector3(0, 1.9, -4))
	put(AT + Vector3(2, 0, 5))
	await wait(0.3)
	hush()
	for at: Array in [[Vector3(-7, 0, -3), Vector3(3, 0, 2)], [Vector3(6, 0, -6), Vector3(-2, 0, 4)]]:
		var ends := b._across(AT + at[0], AT + at[1])
		b._spin(ends[0], ends[1]).taut = false
	set_widow(Vector3(0, 0, -5))
	b._pull_taut(player)
	await wait(0.8)
	await snap.call("2-thread", Vector3(6, 2.6, 9.5), Vector3(0, 1.2, -1))
	b.cancel_cast()
	set_widow(Vector3(0, 0, -5))
	b.health = b.max_health * 0.64
	await until(func() -> bool: return b.doing == WidowUnderTheLoom.Doing.HANG, 4.0)
	hush()
	b.timers[&"lings"] = 0.0
	await wait(1.6)
	await snap.call("3-hanging", Vector3(5, 1.7, 9.5), Vector3(0, 4.0, 0))
	for k: OrchardTarget in b.knots.duplicate():
		hit(k, 90000.0)
	await wait(0.3)
	b.doing = WidowUnderTheLoom.Doing.FIGHT
	b.health = b.max_health * 0.29
	await wait(0.2)
	hush()
	b._borrow_seconds(player)
	await wait(2.0)
	await snap.call("4-borrowed", Vector3(7, 4.5, 10), Vector3(-1, 0.5, -1))
	get_tree().quit()
	await wait(60.0)

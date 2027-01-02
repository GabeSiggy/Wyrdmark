extends "res://tests/boss_room_test.gd"
## The Briar Hart (specs/glassmere/briar-hart.md BH1 to BH12), in an empty arena.
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=briar_hart [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

var b: BriarHart


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Scenery.block(get_tree().current_scene, Vector3(70, 1, 70), AT - Vector3(0, 0.5, 0))
	b = BriarHart.place(get_tree().current_scene, AT)
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(0, 0.3, 18)
	put(AT + Vector3(0, 0, 18))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func hush() -> void:
	quiet()
	b.timers[&"roar"] = 9999.0
	b._swing_in = 9999.0


## Puts the Hart somewhere, looking at a point, doing nothing.
func set_hart(at: Vector3, to: Vector3) -> void:
	b.cancel_cast()
	b.doing = BriarHart.Doing.FIGHT
	b._set_hidden(false)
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


func clear_walls() -> void:
	for w in b.standing().duplicate():
		w.break_up()
	await wait(0.4)


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.look().grazing > 0.5, "BH1 it grazes until you come near")
	put(AT + Vector3(0, 0, 9))
	await wait(0.3)
	check(b.is_engaged and b._walls.size() == 24, "BH1 it notices you, and a ring of thorns grows round you")
	hush()
	await wait(2.0)
	# BH2: a charge you step away from.
	set_hart(Vector3(0, 0, -14), Vector3(0, 0, 9))
	put(AT + Vector3(0, 0, 4))
	heal_up()
	b._wind_up_charge()
	await until(func() -> bool: return b._locked, 3.0)
	check(b.look().current_pose == &"paw", "BH2 it lowers its head first")
	put(AT + Vector3(3.5, 0, 4))
	await until(func() -> bool: return b.doing == BriarHart.Doing.REST, 4.0)
	check(player.health == player.max_health, "BH2 a late step to the side is enough")
	check(b.global_position.distance_to(AT + Vector3(0, 0, -14)) > 25.0 and b.trails() == 1 and b.standing().size() >= 4, "BH2 a wall of %d pieces grew where it ran" % b.standing().size())
	# BH3: the wall blocks you and your sight, and breaks.
	await wait(1.5)
	hush()
	set_hart(Vector3(-8, 0, 0), Vector3(0, 0, 0))
	var wall := b.standing()[1]
	put(wall.global_position + Vector3(2.5, 0, 0))
	await wait(0.2)
	check(not b.sees(player) and wall.sees(player), "BH3 you can't see past a wall, but you can aim at it")
	player.camera_yaw = PI * 0.5
	player.camera_pitch = 0.0
	player.rotation.y = player.camera_yaw
	await wait(0.3)
	check(player.targeting.aimed_enemy() is BriarWall, "BH3 the crosshair finds it")
	wall.take_hit(HitInfo.make(1000.0, &"fire", &"", "Test", player))
	check(absf(wall.health - 1000.0) < 1.0, "BH3 fire burns it three times as fast")
	wall.take_hit(HitInfo.make(1500.0, &"physical", &"", "Test", player))
	await wait(0.4)
	check(b.sees(player), "BH3 a gap opens")
	heal_up()
	wall = b.standing()[0]
	put(wall.global_position + wall.global_basis.z * 0.95)
	await wait(1.2)
	check(player.health == player.max_health, "BH4 hiding against a wall is safe")
	player.knockback(player.global_position + wall.global_basis.z, 9.0)
	await wait(0.3)
	check(player.health < player.max_health, "BH4 being thrown into it is not")
	heal_up()
	await clear_walls()
	# BH2: and one you don't step away from.
	set_hart(Vector3(0, 0, -14), Vector3(0, 0, 9))
	put(AT + Vector3(0, 0, 4))
	b._wind_up_charge()
	await until(func() -> bool: return b.doing == BriarHart.Doing.REST, 5.0)
	check(player.health < player.max_health * 0.85 and not player.is_dead, "BH2 standing in its way hurts a lot (%d)" % int(player.max_health - player.health))
	check(b.standing().all(func(w: BriarWall) -> bool: return w.distance_to(player.global_position) > -0.1), "BH2 and the wall never closes on you")
	await wait(1.4)
	await clear_walls()
	# BH5, BH6: sweep and kick.
	set_hart(Vector3.ZERO, Vector3(0, 0, 5))
	put(AT + Vector3(0, 0, 3.5))
	heal_up()
	b._swing_in = 0.0
	await wait(0.9)
	check(player.health < player.max_health, "BH5 the sweep hits in front")
	b._swing_in = 9999.0
	heal_up()
	b.set_process(false)
	b.face_toward(AT + Vector3(0, 0, -5))
	b.set_process(true)
	b._behind = 99.0
	await wait(1.1)
	check(player.health < player.max_health and player.global_position.distance_to(b.global_position) > 4.5, "BH6 whoever stays behind it gets kicked away")
	# Too many runs: the oldest withers.
	heal_up()
	put(AT + Vector3(0, 0, 17))
	b._grow_maze(6)
	b._trail += 1
	b._grow(AT + Vector3(-4, 0, 0), AT, b._trail)
	b._grow(AT, AT + Vector3(4, 0, 0), b._trail)
	b._thin_out()
	check(b.trails() == 6, "BH3 never more than six walls")
	await clear_walls()
	# BH7, BH8: hidden, and the ambush.
	set_hart(Vector3(0, 0, 5), Vector3.ZERO)
	b.health = b.max_health * 0.6
	await until(func() -> bool: return b.doing == BriarHart.Doing.HIDDEN, 2.0)
	check(b.phase == 2 and not b.visible and not b in player.targeting.alive_enemies() and b.trails() >= 4, "BH7 it vanishes into the thorns, among at least four walls")
	await clear_walls()
	put(AT)
	heal_up()
	await until(func() -> bool: return b.doing == BriarHart.Doing.COMING and b._locked, 12.0)
	var coming := (b.global_position - AT).normalized()
	check(b.doing == BriarHart.Doing.COMING, "BH8 it stops and gets ready")
	b._trail += 1
	var cross := coming.cross(Vector3.UP)
	for i: float in [-1.0, 0.0]:
		b._grow(AT + coming * 5.0 + cross * 4.0 * i, AT + coming * 5.0 + cross * 4.0 * (i + 1.0), b._trail)
	await until(func() -> bool: return b.doing in [BriarHart.Doing.DAZED, BriarHart.Doing.REST], 3.0)
	check(b.doing == BriarHart.Doing.DAZED and player.health == player.max_health, "BH8 a wall in its way stuns it")
	var hit := HitInfo.make(1000.0, &"physical", &"", "Test", player)
	b.take_hit(hit)
	check(is_equal_approx(hit.amount, 1300.0), "BH8 and it takes 30% more")
	await until(func() -> bool: return b.doing == BriarHart.Doing.FIGHT, 6.0)
	hush()
	await until(func() -> bool: return b.doing == BriarHart.Doing.HIDDEN, 12.0)
	check(b.doing == BriarHart.Doing.HIDDEN, "BH7 after a while it hides again")
	await clear_walls()
	heal_up()
	put(AT)
	await until(func() -> bool: return b.doing == BriarHart.Doing.REST, 14.0)
	check(player.health < player.max_health * 0.85, "BH8 without a wall it reaches you")
	# BH9: the ring.
	heal_up()
	put(AT + Vector3(0, 0, 16))
	b.health = b.max_health * 0.44
	await wait(7.0)
	check(b.ring_seal < 16.0 and player.global_position.distance_to(AT) < 15.0, "BH9 the thorns close in and take you with them")
	# BH10 to BH12.
	heal_up()
	b.health = b.max_health * 0.28
	await until(func() -> bool: return b.phase == 3, 15.0)
	check(b.phase == 3 and b.visible and b.standing().all(func(w: BriarWall) -> bool: return w.dry), "BH10 the last part: it is back, and every wall is in bloom")
	await clear_walls()
	set_hart(Vector3(0, 0, -6), Vector3(0, 0, 6))
	put(AT + Vector3(0, 0, 6))
	b._trail += 1
	for i in 3:
		b._grow(AT + Vector3(-6.0 + i * 4.0, 0, 3), AT + Vector3(-2.0 + i * 4.0, 0, 3), b._trail)
	heal_up()
	b._roar()
	await until(func() -> bool: return not b.is_casting(), 5.0)
	await wait(0.4)
	check(player.health == player.max_health and b.trails() == 0, "BH11 a wall saves you from the roar, and is spent")
	hush()
	b._roar()
	await until(func() -> bool: return not b.is_casting(), 5.0)
	check(player.health < player.max_health * 0.7 and not player.is_dead, "BH11 in the open it hurts more than anything")
	heal_up()
	set_hart(Vector3(0, 0, -12), Vector3(0, 0, 6))
	put(AT + Vector3(0, 0, 6))
	b._wind_up_charge()
	await until(func() -> bool: return b._locked, 3.0)
	put(AT + Vector3(4, 0, 6))
	await until(func() -> bool: return b.doing == BriarHart.Doing.REST, 4.0)
	var far := b.global_position.distance_to(AT + Vector3(0, 0, -12))
	put(AT + Vector3(0, 0, 0))
	await until(func() -> bool: return b.doing == BriarHart.Doing.FIGHT, 5.0)
	check(far > 15.0 and b.global_position.distance_to(AT + Vector3(0, 0, -12)) < 3.0 and player.health < player.max_health, "BH12 it turns and comes back along the same line")
	check(b.trails() == 0, "BH12 and nothing grows any more")
	# A wipe puts everything back.
	heal_up()
	put(AT + Vector3(0, 0, 30))
	b.reset_boss()
	await wait(0.5)
	check(not b.is_engaged and b.phase == 1 and b.health == b.max_health and b.visible and b._walls.is_empty() and is_equal_approx(b.ring_seal, b.f("arena")), "BH1 after a defeat it grazes again, and the thorns are gone")
	await finish_fight()


# ------------------------------------------------------------ a careful player

var _hurry: Vector3 = Vector3.INF


func _walk_to(at: Vector3) -> void:
	var to := (at - player.global_position).slide(Vector3.UP)
	player.global_position += to.limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())


## The far side of the nearest wall, seen from the Hart.
func _behind_a_wall() -> Vector3:
	var best := Vector3.INF
	for w in b.standing():
		var at := w.global_position + (w.global_position - b.global_position).slide(Vector3.UP).normalized() * 2.4
		if at.distance_to(AT) < b.ring_seal - 1.5 and (best == Vector3.INF or at.distance_to(player.global_position) < best.distance_to(player.global_position)):
			best = at
	return best


func _side_step(dir: Vector3) -> void:
	var on := Geometry3D.get_closest_point_to_segment(player.global_position, b.global_position, b.global_position + dir * 40.0)
	if b._flat(on, player.global_position) < 2.4:
		var side := dir.cross(Vector3.UP).normalized()
		var way := 1.0 if (player.global_position - b.global_position).dot(side) >= 0.0 else -1.0
		if (player.global_position + side * way * 3.0).distance_to(AT) > b.ring_seal - 1.5:
			way = -way
		_walk_to(player.global_position + side * way * 3.0)


func think() -> bool:
	if b.is_casting() and b.cast_name == "The Stags' Roar":
		var at := _behind_a_wall()
		if at != Vector3.INF:
			_walk_to(at)
			return true
	if b.is_casting() and b.cast_name == "Charge" and b.cast_remaining < 0.9:
		_side_step(b._aim)
		return true
	if b.doing == BriarHart.Doing.RUN or (b.doing == BriarHart.Doing.REST and b._second):
		_side_step((b._run_to - b._run_from).normalized())
		return true
	if b.doing == BriarHart.Doing.COMING or b.doing == BriarHart.Doing.HIDDEN:
		var at := _behind_a_wall()
		if at != Vector3.INF:
			_walk_to(at)
		elif b.doing == BriarHart.Doing.COMING:
			_side_step(b._aim)
		return true
	# Those who fight from afar keep away from the antlers.
	var away := (player.global_position - b.global_position).slide(Vector3.UP)
	if b.is_casting() and b.cast_name == "Antler Sweep" and not player.combat.class_id in [&"barrow_knight", &"wreck_captain"]:
		if (player.global_position + away.normalized() * 2.0).distance_to(AT) > b.ring_seal - 1.5:
			away = away.rotated(Vector3.UP, 1.4)
		_walk_to(player.global_position + away.normalized() * 3.0)
		return true
	if not b.sees(player):
		_walk_to(b.global_position)
		return true
	return false


func pick() -> EnemyBase:
	return boss


# ------------------------------------------------------------ pictures

func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.debug_god_mode = true
	player.health = player.max_health
	var cam := Camera3D.new()
	cam.fov = 60.0
	get_tree().current_scene.add_child(cam)
	cam.make_current()
	RenderingServer.render_loop_enabled = false
	var snap := func(id: String, from: Vector3, to: Vector3) -> void:
		cam.global_position = AT + from
		cam.look_at(AT + to)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
		RenderingServer.render_loop_enabled = false
	put(AT + Vector3(0, 0, 30))
	await wait(1.5)
	await snap.call("1-grazing", Vector3(6, 2.2, 5), Vector3(0, 1.8, 0))
	put(AT + Vector3(0, 0, 10))
	await wait(0.4)
	hush()
	set_hart(Vector3(0, 0, -6), Vector3(0, 0, 9))
	await wait(1.5)
	b._roar()
	await wait(1.9)
	await snap.call("2-roar", Vector3(5, 1.7, 3), Vector3(0, 3.0, -6))
	set_hart(Vector3(0, 0, -6), Vector3(0, 0, 9))
	b._wind_up_charge()
	await wait(1.2)
	await snap.call("3-paw", Vector3(4, 1.7, 2), Vector3(0, 2.0, -6))
	await until(func() -> bool: return b.doing == BriarHart.Doing.RUN and b.global_position.z > AT.z + 6.0, 4.0)
	await snap.call("4-run", Vector3(9, 3.5, 11), Vector3(0, 1.5, 2))
	await until(func() -> bool: return b.doing == BriarHart.Doing.DAZED or b.doing == BriarHart.Doing.REST, 4.0)
	b._trail += 1
	b.doing = BriarHart.Doing.DAZED
	b.left = 9.0
	b.pose_tell(&"dazed")
	await wait(1.0)
	await snap.call("5-dazed", b.global_position - AT + Vector3(5, 1.8, -4), b.global_position - AT + Vector3(0, 1.5, 0))
	get_tree().quit()
	await wait(60.0)

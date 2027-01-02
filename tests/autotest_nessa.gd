extends "res://tests/boss_room_test.gd"
## Nessa of the Gale (specs/glassmere/nessa.md NG1 to NG12), on a flat hill.
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=nessa [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

var b: NessaOfTheGale


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Scenery.block(get_tree().current_scene, Vector3(90, 1, 90), AT - Vector3(0, 0.5, 0))
	b = NessaOfTheGale.place(get_tree().current_scene, AT)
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
	for id: StringName in [&"wind", &"gale", &"falcon", &"draft", &"pair"]:
		b.timers[id] = 9999.0
	b._dart_in = 9999.0
	b._swing_in = 9999.0


func heal_up() -> void:
	player.health = player.max_health
	player.auras.clear()
	player.external_velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO


func until(what: Callable, most: float) -> bool:
	var end := Game.time + most
	while Game.time < end:
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func blow_to(dir: Vector3) -> void:
	b.wind = dir
	b._swing_left = 0.0
	b.feather.point(dir, 0.0)


func hit_feather() -> void:
	player.targeting.set_target(b.feather)
	b.feather.take_hit(HitInfo.make(100.0, &"physical", &"", "Test", player))


func lee(of: int, far: float = 3.5) -> Vector3:
	return b.shelters[of] + b.wind * far


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.shelters.size() == 3, "NG1 she waits on the hill, between three stones")
	put(AT + Vector3(0, 0, 13))
	await wait(0.3)
	check(b.is_engaged, "NG1 she notices you")
	hush()
	# NG1: the edge.
	heal_up()
	put(AT + Vector3(0, 0, 21.5))
	await wait(0.2)
	check(absf(player.health / player.max_health - 0.7) < 0.03 and b._flat(player.global_position, AT) < 15.0, "NG1 over the edge costs 30%, and you are back on top")
	# NG2, NG4: wind and lee.
	heal_up()
	blow_to(Vector3.RIGHT)
	put(AT + Vector3(0, 0, 3))
	await wait(1.0)
	var pushed := player.global_position.x - AT.x
	check(pushed > 0.6 and pushed < 2.0, "NG2 the wind pushes you (%.1f m in a second)" % pushed)
	put(lee(0))
	var was := player.global_position
	await wait(1.0)
	check(was.distance_to(player.global_position) < 0.35, "NG4 behind a stone it is calm")
	# NG3: the feather.
	put(AT + Vector3(5, 0, 5))
	var to := b.feather.global_position + Vector3.UP * 2.6 - (player.global_position + Vector3.UP * 1.7)
	player.camera_yaw = atan2(-to.x, -to.z)
	player.camera_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	player.rotation.y = player.camera_yaw
	await wait(0.3)
	check(player.targeting.aimed_enemy() == b.feather, "NG3 the crosshair finds the feather")
	hit_feather()
	check(b._swing_left > 0.0 and not b.feather_ready(), "NG3 a hit turns the feather")
	await wait(0.6)
	check(b.wind.distance_to(Vector3.BACK) < 0.05, "NG3 and the wind turns a quarter with it")
	hit_feather()
	await wait(0.6)
	check(b.wind.distance_to(Vector3.BACK) < 0.05 and b.feather.health == b.feather.max_health, "NG3 not again so soon, and nothing breaks it")
	b.timers[&"wind"] = 0.0
	await wait(0.5)
	check(b._swing_left > 1.0 and b.wind.distance_to(Vector3.BACK) < 0.05, "NG2 by itself the feather swings 2 seconds before the wind")
	await wait(2.0)
	check(absf(b.wind.dot(Vector3.BACK)) < 0.05, "NG2 then the wind follows")
	hush()
	# NG5: darts.
	blow_to(Vector3.FORWARD)
	heal_up()
	put(b.global_position + Vector3(-6, 0, 0))
	b._dart_in = 0.0
	await until(func() -> bool: return player.health < player.max_health, 2.0)
	check(player.health < player.max_health, "NG5 a talon dart hits if you stand still")
	# NG6: the gale.
	for safe: bool in [true, false]:
		heal_up()
		blow_to(Vector3.RIGHT)
		hush()
		put(lee(1) if safe else AT + Vector3(2, 0, 0))
		b._wind_up_gale()
		b._dart_in = 9999.0
		await until(func() -> bool: return b.gale != null, 4.0)
		await until(func() -> bool: return b.gale == null, 5.0)
		if safe:
			check(player.health == player.max_health, "NG6 behind a stone the razor gale can't reach you")
		else:
			check(player.health < player.max_health * 0.85 and not player.is_dead, "NG6 in the open it does (%d)" % int(player.max_health - player.health))
	# NG7: the falcon.
	hush()
	await wait(1.5)
	heal_up()
	blow_to(Vector3.RIGHT)
	put(AT + Vector3(3, 0, 1))
	b._send_falcon(player)
	b.birds[0].dives = 1
	await until(func() -> bool: return not b.birds.is_empty() and b.birds[0].doing == NessaFalcon.Doing.GONE, 8.0)
	check(player.health < player.max_health * 0.9, "NG7 the falcon dives at you, with the wind")
	heal_up()
	put(lee(2))
	b.timers[&"falcon"] = 9999.0
	b._send_birds_home()
	b._send_falcon(player)
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.GRIEF, 9.0)
	check(b.doing == NessaOfTheGale.Doing.GRIEF and player.health == player.max_health, "NG7 a stone in its way stuns it, and she stops for it")
	var hit := HitInfo.make(1000.0, &"physical", &"", "Test", player)
	b.take_hit(hit)
	check(is_equal_approx(hit.amount, 1200.0), "NG7 and takes 20% more")
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.FIGHT, 6.0)
	# Slash.
	hush()
	heal_up()
	put(b.global_position + b.forward() * 2.6)
	b._swing_in = 0.0
	await wait(0.9)
	check(player.health < player.max_health, "NG5 up close she uses her claws instead")
	# NG8: riding.
	hush()
	heal_up()
	put(AT + Vector3(0, 0, 5))
	b.health = b.max_health * 0.68
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.RIDE, 3.0)
	hush()
	check(b.phase == 2 and b.doing == NessaOfTheGale.Doing.RIDE, "NG8 her cloak opens and she rides the wind")
	await wait(1.0)
	check(b.global_position.y > AT.y + 4.0, "NG8 out of reach of a sword")
	b.timers[&"feather"] = 0.0
	await until(func() -> bool: return not b.would_fall(), 12.0)
	hit_feather()
	await wait(0.6)
	check(b.doing == NessaOfTheGale.Doing.RIDE, "NG8 at the wrong moment the feather only turns the wind")
	b.timers[&"feather"] = 0.0
	await until(func() -> bool: return b.would_fall(), 14.0)
	hit_feather()
	await wait(0.9)
	check(b.doing == NessaOfTheGale.Doing.FALLEN and b.global_position.y < AT.y + 0.5 and b.falls == 1, "NG8 at the right one she falls")
	hit = HitInfo.make(1000.0, &"physical", &"", "Test", player)
	b.take_hit(hit)
	check(is_equal_approx(hit.amount, 1300.0), "NG8 and takes 30% more")
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.RIDE, 9.0)
	check(b.doing == NessaOfTheGale.Doing.RIDE, "NG8 then she takes off again")
	# NG9: the downdraft.
	hush()
	heal_up()
	put(AT + Vector3(0, 0, 6))
	b._wind_up_draft(player)
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.DOWN, 4.0)
	check(player.health < player.max_health * 0.9, "NG9 she drops on the spot you stand on")
	check(b.global_position.y < AT.y + 0.5, "NG9 and stays down for a while, so a sword gets its turn")
	# NG10, NG11.
	heal_up()
	b.health = b.max_health * 0.3
	await until(func() -> bool: return b.phase == 3, 10.0)
	hush()
	check(b.phase == 3 and b.global_position.y < AT.y + 0.5, "NG10 the eye: she is down for good")
	put(b.eye + Vector3(1, 0, 1))
	blow_to(Vector3.RIGHT)
	await wait(b.f("eye_grace"))
	heal_up()
	var start := b.eye
	put(b.eye)
	await wait(2.0)
	check(player.health == player.max_health and (b.eye - start).x > 1.5, "NG10 inside it is calm, and it goes with the wind")
	put(b.eye - Vector3(9, 0, 0))
	await wait(1.1)
	check(player.health < player.max_health * 0.98, "NG10 outside the storm takes your health")
	heal_up()
	put(b.eye)
	b._send_pair(player)
	await until(func() -> bool: return b.birds.size() >= 2, 7.0)
	check(b.birds.size() >= 2, "NG11 two falcons, one after the other")
	# A wipe puts everything back.
	heal_up()
	put(AT + Vector3(0, 0, 30))
	b.reset_boss()
	await wait(0.5)
	check(not b.is_engaged and b.phase == 1 and b.health == b.max_health and b.birds.is_empty() and b._air._eye == null, "NG12 after a defeat she waits again, and the storm is gone")
	put(AT + Vector3(0, 0, 9))
	await finish_fight()


# ------------------------------------------------------------ a careful player

func _walk_to(at: Vector3) -> void:
	var to := (at - player.global_position).slide(Vector3.UP)
	var step := to.limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())
	# Round the stones, not through them.
	for s in b.shelters:
		var off := (player.global_position + step - s).slide(Vector3.UP)
		if off.length() < 2.0:
			step = off.cross(Vector3.UP).normalized() * step.length() * (1.0 if off.cross(Vector3.UP).dot(to) >= 0.0 else -1.0) + off.normalized() * 0.03
	player.global_position += step


func _best_lee() -> Vector3:
	var best := Vector3.INF
	for k in 3:
		if best == Vector3.INF or lee(k, 2.6).distance_to(player.global_position) < best.distance_to(player.global_position):
			best = lee(k, 2.6)
	return best


func _close() -> bool:
	return player.combat.class_id in [&"barrow_knight", &"wreck_captain"]


func think() -> bool:
	if b.phase == 3:
		var bird := b.birds.filter(func(x: NessaFalcon) -> bool: return is_instance_valid(x) and x.doing == NessaFalcon.Doing.DIVE)
		if not bird.is_empty():
			var way: Vector3 = (bird[0]._to - bird[0]._from).slide(Vector3.UP).normalized()
			_walk_to(player.global_position + way.cross(Vector3.UP) * 4.0)
			return true
		if b._flat(player.global_position, b.eye) > b.f("eye_radius") - 1.5:
			_walk_to(b.eye)
			return true
		return false
	if b.gale != null or (b.is_casting() and b.cast_name == "Razor Gale") or b.birds.any(func(x: NessaFalcon) -> bool: return is_instance_valid(x) and not x.doing in [NessaFalcon.Doing.GONE, NessaFalcon.Doing.STUNNED]):
		var at := _best_lee()
		if b._flat(at, player.global_position) > 0.5:
			_walk_to(at)
			return b._flat(at, player.global_position) > 1.0
		return not b.sees(player) or _close()
	if b.is_casting() and b.cast_name == "Downdraft" and b._flat(player.global_position, b._draft_at) < b.f("draft_range") + 0.7:
		var out := (player.global_position - b._draft_at).slide(Vector3.UP)
		if out.length() < 0.2 or (b._draft_at - AT).length() > 11.0:
			out = (AT - b._draft_at).slide(Vector3.UP) + Vector3(0.1, 0, 0)
		_walk_to(player.global_position + out.normalized() * 4.0)
		return true
	if b.doing == NessaOfTheGale.Doing.RIDE and b.timers[&"feather"] < 3.0:
		# Wait by the feather for the moment it shines.
		if b._flat(player.global_position, AT) > 3.0:
			_walk_to(AT)
		if b.would_fall() and b.feather_ready() and b._flat(player.global_position, AT) < (4.0 if _close() else 20.0):
			hit_feather()
		return _close()
	if b._flat(player.global_position, AT) > 15.0:
		_walk_to(AT)
		return true
	if not b.sees(player):
		_walk_to(b.global_position)
		return true
	return _close() and b.global_position.y > AT.y + 2.0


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
		cam.global_position = from
		cam.look_at(to)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)
		RenderingServer.render_loop_enabled = false
	put(AT + Vector3(0, 0, 30))
	await wait(2.0)
	await snap.call("1-waiting", b.global_position + Vector3(1.8, 1.7, -3.2), b.global_position + Vector3(0, 1.35, 0))
	await snap.call("2-hill", AT + Vector3(9, 4, 15), AT + Vector3(0, 1.5, 0))
	put(AT + Vector3(0, 0, 9))
	await wait(0.5)
	hush()
	b._wind_up_gale()
	await wait(3.6)
	await snap.call("3-gale", AT + Vector3(6, 2.5, -13), AT + Vector3(0, 2, 6))
	await wait(3.0)
	b._send_falcon(player)
	await until(func() -> bool: return not b.birds.is_empty() and b.birds[0].doing == NessaFalcon.Doing.HANG and b.birds[0].left < 0.2, 6.0)
	await snap.call("4-falcon", b.birds[0].global_position + Vector3(2.5, 0.6, -3.5), b.birds[0].global_position)
	b.health = b.max_health * 0.6
	await until(func() -> bool: return b.doing == NessaOfTheGale.Doing.RIDE, 9.0)
	hush()
	await wait(1.5)
	await snap.call("5-ride", b.global_position + b._ride_way() * 5.0 + Vector3(0, -2.0, 0), b.global_position + Vector3(0, 1.0, 0))
	b.health = b.max_health * 0.3
	await until(func() -> bool: return b.phase == 3, 5.0)
	await wait(1.5)
	await snap.call("6-eye", b.eye + Vector3(5, 3.2, 11), b.eye + Vector3(0, 1.2, 0))
	get_tree().quit()
	await wait(60.0)

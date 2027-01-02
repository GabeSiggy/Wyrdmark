extends "res://tests/boss_room_test.gd"
## The Hollow Kiln (specs/glassmere/kiln.md HK1 to HK11), in an empty arena.
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=hollow_kiln [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

var b: HollowKiln


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Scenery.block(get_tree().current_scene, Vector3(90, 1, 90), AT - Vector3(0, 0.5, 0))
	b = HollowKiln.place(get_tree().current_scene, AT)
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(0, 0.3, 17)
	put(AT + Vector3(0, 0, 17))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func hush() -> void:
	for id: StringName in [&"breath", &"bough", &"vents", &"run"]:
		b.timers[id] = 9999.0
	b._stomp_in = 9999.0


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


func hit(what: EnemyBase, much: float, school: StringName = &"physical") -> void:
	what.take_hit(HitInfo.make(much, school, &"", "Test", player))


## The middle of one drift of leaves.
func drift(k: int) -> Vector3:
	var a := TAU * (k + 0.5) / LeafFloor.DRIFTS
	return AT + Vector3(cos(a), 0, sin(a)) * b.f("drift_ring")


func set_kiln(at: Vector3) -> void:
	b.cancel_cast()
	b.doing = HollowKiln.Doing.FIGHT
	b.global_position = at
	hush()


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.leaves.left() > 60, "HK1 it stands among six drifts of leaves (%d spots)" % b.leaves.left())
	put(AT + Vector3(0, 0, 9))
	await wait(0.3)
	check(b.is_engaged, "HK1 it notices you")
	hush()
	# HK3: the bark.
	set_kiln(AT)
	var before := b.health
	hit(b, 1000.0)
	check(absf(before - b.health - 500.0) < 5.0, "HK3 the bark halves what hits it (%d)" % int(before - b.health))
	# HK4: the breath lights leaves.
	set_kiln(drift(1) + (AT - drift(1)).normalized() * 4.0)
	put(drift(1) + (drift(1) - AT).normalized() * 5.0)
	heal_up()
	b._breath(player)
	await until(func() -> bool: return not b.is_casting(), 3.0)
	await wait(0.1)
	hush()
	check(player.health < player.max_health * 0.85, "HK4 the breath hurts in front (%d)" % int(player.max_health - player.health))
	heal_up()
	put(AT - (drift(1) - AT).normalized() * 12.0)
	b.global_position = drift(1)
	b.move_speed = 0.0
	await until(func() -> bool: return b.bark == 3, 8.0)
	check(b.bark == 3, "HK3 fire under it burns off a plate")
	await until(func() -> bool: return not b.leaves.spots.any(func(s: Dictionary) -> bool: return s.state in [LeafFloor.BURNING, LeafFloor.CATCHING]), 25.0)
	var drifts: Dictionary = {}
	for s in b.leaves.spots:
		if s.state == LeafFloor.BURNT:
			drifts[s.drift] = true
	check(drifts.size() == 1 and not b.leaves.has_leaves_at(drift(1)), "HK2 the fire takes the whole drift and stops at the stone")
	check(b.bark >= 2, "HK3 one drift is not enough for all its bark (%d left)" % b.bark)
	# HK2: burning leaves hurt, burnt ground doesn't.
	set_kiln(AT)
	b.move_speed = b.f("move_speed")
	heal_up()
	put(drift(1))
	await wait(1.2)
	check(player.health == player.max_health, "HK2 burnt ground is safe")
	put(drift(3))
	b.leaves.light(drift(3), 1.0)
	await wait(2.0)
	check(player.health < player.max_health, "HK2 burning leaves hurt you")
	hit(b, 10.0, &"fire")
	# HK5: a bough.
	set_kiln(AT)
	put(AT + Vector3(0, 0, 6))
	heal_up()
	b._throw_bough()
	put(AT + Vector3(6, 0, 1))
	await wait(2.0)
	check(b.boughs.size() == 1 and player.health == player.max_health, "HK5 a bough falls where you stood")
	var bough := b.boughs[0]
	check(not bough.covers(bough.global_position), "HK5 first it burns")
	bough.burning = 0.05
	# HK6: the vents.
	b.health = b.max_health * 0.64
	await until(func() -> bool: return b.timers.get(&"vents", 9999.0) < 100.0, 6.0)
	hush()
	check(b.phase == 2 and b._flat(b.global_position, AT) < 0.8, "HK6 at 65% it takes root in the middle")
	put(AT + Vector3(0, 0, 14))
	b._open_vents()
	await wait(0.2)
	check(b.open_vents() == 2, "HK6 two vents open")
	var vent := b.vents[0]
	set_aim(vent)
	await wait(0.2)
	check(player.targeting.aimed_enemy() == vent, "HK6 the crosshair finds a vent")
	hit(vent, 90000.0)
	await wait(0.1)
	check(b.open_vents() == 1, "HK6 you can break it")
	put(AT + Vector3(0, 0, 14))
	heal_up()
	await until(func() -> bool: return b.doing == HollowKiln.Doing.INHALE, 11.0)
	var burnt := player.max_health - player.health
	check(burnt > 1500.0 and burnt < 3200.0, "HK6 one left open does half (%d)" % int(burnt))
	# HK7: inhale.
	heal_up()
	put(AT + Vector3(8, 0, 8))
	await wait(1.0)
	check(b._flat(player.global_position, AT) < 9.0, "HK7 it pulls you in (%.1f m from it)" % b._flat(player.global_position, AT))
	put(bough.global_position)
	await wait(1.0)
	check(b._flat(player.global_position, bough.global_position) < 0.8 and bough.wanted, "HK7 not if you hold on to a burnt bough")
	await until(func() -> bool: return b.doing == HollowKiln.Doing.FIGHT, 5.0)
	await wait(0.8)
	check(b.boughs.is_empty(), "HK7 then the bough is used up")
	# HK8: cinder folk.
	var folk := b._spawned.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is CinderCrawler)
	check(folk.size() == 2, "HK8 two cinder folk crawl to the fire")
	var was := b.health
	hit(folk[0], 90000.0)
	(folk[1] as Node3D).global_position = AT + Vector3(3.4, 0.1, 0)
	await wait(0.6)
	check(b.health > was + b.max_health * 0.015, "HK8 it eats the one you let through, and heals")
	# HK9: run wild.
	hush()
	b.health = b.max_health * 0.29
	await until(func() -> bool: return b.phase == 3, 3.0)
	hush()
	check(b.look()._split_to == 1.0, "HK9 at 30% the trunk splits")
	set_kiln(AT + (AT - drift(5)).normalized() * 6.0)
	put(drift(5) + (drift(5) - AT).normalized() * 5.0)
	heal_up()
	var full := b.leaves.left()
	b._wind_up_run()
	await until(func() -> bool: return b.doing == HollowKiln.Doing.REST, 5.0)
	hush()
	check(player.health < player.max_health * 0.9, "HK9 it runs over you (%d)" % int(player.max_health - player.health))
	await wait(1.0)
	check(b.leaves.left() < full, "HK9 and lights every leaf it crosses")
	# HK10: the last log.
	heal_up()
	Game.debug_god_mode = true
	b.health = b.max_health * 0.095
	await until(func() -> bool: return b.doing == HollowKiln.Doing.LAST_LOG, 6.0)
	check(b.log_left > 0.0, "HK10 at 10% the last log burns")
	hit(b, b.log_left * 2.5)
	check(b.doing == HollowKiln.Doing.REST and not b.is_casting() and not b.is_dead, "HK10 enough damage puts it out")
	b.health = b.max_health * 0.095
	b.log_left = 0.0
	b.doing = HollowKiln.Doing.FIGHT
	Game.debug_god_mode = false
	await until(func() -> bool: return b.doing == HollowKiln.Doing.LAST_LOG, 3.0)
	heal_up()
	await until(func() -> bool: return player.is_dead, 14.0)
	check(player.is_dead, "HK10 if it finishes, you burn")
	# HK11: a wipe puts everything back.
	b.reset_boss()
	player.respawn()
	heal_up()
	put(AT + Vector3(0, 0, 30))
	await wait(0.5)
	check(not b.is_engaged and b.phase == 1 and b.bark == 4 and b.leaves.share_left() == 1.0 and b.look()._split_to == 0.0, "HK11 after a defeat the leaves and the bark are back")
	put(AT + Vector3(0, 0, 9))
	await finish_fight()


func set_aim(at: EnemyBase) -> void:
	# From a few steps outside it, as a player would.
	var out := (at.global_position - AT).slide(Vector3.UP).normalized()
	put(at.global_position + out * 5.0)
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
		if n is Telegraph and (n as Telegraph).kind == Telegraph.Kind.DANGER and (n as Telegraph).duration > 0.8 and (n as Telegraph).contains(at):
			cost += 60.0
	if b.leaves.is_burning_at(at, 0.4):
		cost += 30.0
	elif b.phase != 2 and b.leaves.spots.any(func(s: Dictionary) -> bool: return s.state == LeafFloor.CATCHING and b.leaves._near(s, at, 2.0)):
		cost += 20.0
	elif b.phase == 3 and b.leaves.has_leaves_at(at):
		cost += 15.0
	if b.boughs.any(func(x: BurntBough) -> bool: return x.burns(at, 3.0)):
		cost += 30.0
	return cost


## The nearest good spot, and not too far from where it wants to be.
func _safe(want: Vector3) -> Vector3:
	var best := player.global_position
	var least := INF
	for ring in 8:
		for k in (1 if ring == 0 else 12):
			var at := player.global_position + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * ring * 1.5
			if b._flat(at, AT) > b.arena_radius - 1.2:
				continue
			var cost := ring * 1.5 + _bad(at) + 0.3 * b._flat(at, want)
			if cost < least:
				least = cost
				best = at
	return best


func think() -> bool:
	if b.doing == HollowKiln.Doing.INHALE:
		var near: BurntBough = null
		for x in b.boughs:
			if x.burning <= 0.0 and b._flat(x.global_position, player.global_position) < 12.0:
				near = x
		_walk_to(near.global_position if near != null else AT + (player.global_position - AT).slide(Vector3.UP).normalized() * 17.0)
		return near == null
	var bad := _bad(player.global_position)
	if bad > 0.0:
		_walk_to(_safe(player.global_position))
		return bad >= 60.0
	var far := player.combat.class_id not in [&"barrow_knight", &"wreck_captain"]
	if b.phase == 1 and b.bark > 0 and not b.leaves.is_burning_at(b.global_position, 1.0):
		# Stand behind a drift, so that it walks into the leaves.
		var goal := Vector3.INF
		for k in LeafFloor.DRIFTS:
			if b.leaves.has_leaves_at(drift(k), 1.0) and (goal == Vector3.INF or b._flat(drift(k), b.global_position) < b._flat(goal, b.global_position)):
				goal = drift(k)
		if goal != Vector3.INF:
			var behind := goal + (goal - b.global_position).slide(Vector3.UP).normalized() * (6.0 if far else 2.5)
			behind = AT + (behind - AT).limit_length(17.0)
			if b._flat(behind, player.global_position) > 2.0 and b._flat(goal, b.global_position) > 1.5:
				_walk_to(_safe(behind) if _bad(behind) > 0.0 else behind)
				return not far
	return false


func pick() -> EnemyBase:
	var best: EnemyBase = boss
	for n in b._spawned:
		if is_instance_valid(n) and n is EnemyBase and not (n as EnemyBase).is_dead and (best == boss or b._flat(n.global_position, player.global_position) < b._flat(best.global_position, player.global_position)):
			best = n
	return best


# ------------------------------------------------------------ pictures

func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.debug_god_mode = true
	player.health = player.max_health
	var cam := Camera3D.new()
	cam.fov = 60.0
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
	await wait(5.5)
	await snap.call("1-waiting", Vector3(1.5, 2.2, 12.5), Vector3(0, 3.8, 0))
	put(AT + Vector3(2, 0, 9))
	await wait(0.4)
	hush()
	set_kiln(drift(1))
	b.move_speed = 0.0
	b.leaves.light(drift(1), 1.5)
	await until(func() -> bool: return b.bark < 4, 6.0)
	await wait(0.4)
	await snap.call("2-fire", drift(1) - AT + Vector3(9, 4, 11), drift(1) - AT + Vector3(0, 3, 0))
	b.health = b.max_health * 0.64
	await until(func() -> bool: return b.timers.get(&"vents", 9999.0) < 100.0, 8.0)
	hush()
	b._open_vents()
	await wait(0.6)
	var side := (b.vents[0].global_position - AT).slide(Vector3.UP).normalized()
	await snap.call("3-vents", side * 7.0 + Vector3(2, 2.0, -3), Vector3(0, 2.6, 0))
	b.health = b.max_health * 0.29
	b.cancel_cast()
	b.doing = HollowKiln.Doing.FIGHT
	await until(func() -> bool: return b.phase == 3, 3.0)
	hush()
	b._wind_up_run()
	await until(func() -> bool: return b.doing == HollowKiln.Doing.REST, 5.0)
	hush()
	await wait(0.8)
	var at := b.global_position - AT
	await snap.call("4-run", at + Vector3(-9, 5, -9), at * 0.6 + Vector3(0, 2.5, 0))
	get_tree().quit()
	await wait(60.0)

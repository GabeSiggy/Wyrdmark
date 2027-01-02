extends "res://tests/boss_room_test.gd"
## Queen Aerona (specs/glassmere/queen.md QA1 to QA15), on a bare floor. The flip itself is tested in the
## forest (prototypes/glassmere/life_check.gd).
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=queen [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

const S = StillQueen.Doing
var b: StillQueen


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	_floor()
	b = StillQueen.place(get_tree().current_scene, AT)
	b.dead_bosses = [&"hart", &"nessa", &"orchard"]
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(0, 0.3, 27)
	put(AT + Vector3(0, 0, 27))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		player.targeting.set_target(b)
		b.engage()
		await wait(3.6)
		await _fight()


func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	var slab := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(160, 2, 160)
	slab.shape = box
	body.add_child(slab)
	var shown := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	mesh.material = CharacterModel.mat(Color("6a5f50"))
	shown.mesh = mesh
	body.add_child(shown)
	get_tree().current_scene.add_child(body)
	body.global_position = AT + Vector3.DOWN


func hush() -> void:
	for id: StringName in [&"step", &"robe", &"still", &"palm", &"leaves", &"back", &"other", &"borrow", &"forest", &"storm"]:
		b.timers[id] = 9999.0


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


func hit(what: EnemyBase, much: float) -> void:
	what.take_hit(HitInfo.make(much, &"physical", &"", "Test", player))


func lost() -> int:
	return int(player.max_health - player.health)


func calm() -> bool:
	return b.doing == S.FIGHT


func rest() -> void:
	await until(calm, 9.0)
	hush()
	heal_up()


func go() -> void:
	await open_room()
	check(not b.is_engaged and not b.look().whole.visible and b.collision_layer == 0, "QA1 the lake is empty")
	put(AT + Vector3(0, 0, 18))
	await wait(0.3)
	check(b.is_engaged and b.doing == S.RISING, "QA1 step onto it and she rises")
	hush()
	await until(calm, 5.0)
	check(b.look().whole.visible and b.collision_layer != 0 and b.hours.size() == 3, "QA1 20 m tall, and you hold an Hour for each boss you beat")
	# QA2: the step, and the robe.
	put(b.foot())
	heal_up()
	b.timers[&"step"] = 0.0
	await wait(1.1)
	check(lost() > 200, "QA2 her foot comes down on you (%d)" % lost())
	await rest()
	put(b.global_position - b.forward() * 7.0)
	b.timers[&"robe"] = 0.0
	await until(func() -> bool: return b.doing == S.BUSY, 1.0)
	hush()
	await wait(b.f("robe_cast") + 0.2)
	check(lost() > 800, "QA2 behind her the robe drags over you (%d)" % lost())
	await rest()
	# QA7: the open hand.
	put(b.global_position + b.forward() * 14.0)
	b.timers[&"palm"] = 0.0
	await wait(0.2)
	hush()
	var was := player.global_position
	put(was + Vector3(8, 0, 0))
	await until(func() -> bool: return b.doing == S.LYING, 3.0)
	check(lost() == 0 and is_instance_valid(b.hand), "QA7 step out of the way of her palm, and it lies there")
	check(b.hand.global_position.distance_to(was) < 1.5, "QA7 where you stood")
	var before := b.health
	hit(b.hand, 1000.0)
	check(before - b.health > 1200.0, "QA7 hit it: she takes more there (%d)" % int(before - b.health))
	var arm := b.look().arm
	var tip := arm.global_transform * Vector3(0, 0, -QueenModel.ARM_LONG)
	check(tip.distance_to(b.hand.global_position) < 2.5, "QA7 her real arm reaches that far (%.1f m off)" % tip.distance_to(b.hand.global_position))
	await rest()
	# QA8: leaf fall.
	put(AT + Vector3(0, 0, 14))
	b.timers[&"leaves"] = 0.0
	await wait(3.6)
	hush()
	await wait(1.0)
	check(lost() > 400, "QA8 leaves cut you on your half of the lake (%d)" % lost())
	put(AT + Vector3(10, 0, -4))
	heal_up()
	await wait(1.0)
	check(lost() == 0, "QA8 but not on the other half")
	await until(func() -> bool: return b._leaf_left <= 0.0, 8.0)
	await rest()
	# QA3, QA4: Stillness without an Hour.
	put(AT + Vector3(0, 0, 14))
	b.timers[&"still"] = 0.0
	await wait(2.4)
	hush()
	hit(b, 1000.0)
	await until(func() -> bool: return b.doing == S.STOPPED, 2.0)
	var held := player.global_position
	before = b.health
	hit(b, 1000.0)
	check(b.health == before and b._gray != null, "QA3 time stops, and your hits wait with it")
	check(not player.can_move(), "QA3 you can't move")
	await wait(2.9)
	check(b.blows.size() == 3 and b.blows.all(func(x: Dictionary) -> bool: return x.node != null), "QA3 three blows hang in the air")
	check(b.blows.any(func(x: Dictionary) -> bool: return b._flat(x.at, player.global_position) < 0.5), "QA3 one of them over you")
	check(player.global_position.distance_to(held) < 0.1, "QA3 you stood still all the time")
	await until(func() -> bool: return b.doing == S.BUSY, 1.0)
	check(player.can_move() and before - b.health > 1400.0, "QA4 time goes on, and your held hits land together with half as much again (%d)" % int(before - b.health))
	heal_up()
	var order: Array = []
	for k in 3:
		order.append(b.blows[k].node)
	await until(func() -> bool: return not is_instance_valid(order[0]), 3.0)
	check(is_instance_valid(order[1]) and is_instance_valid(order[2]), "QA4 they land in the order she hung them")
	await until(calm, 4.0)
	check(lost() > 2000, "QA4 stay, and yours hits you (%d)" % lost())
	await rest()
	# Walked away.
	b.timers[&"still"] = 0.0
	await until(func() -> bool: return b.doing == S.STOPPED, 4.0)
	hush()
	await until(func() -> bool: return b.doing == S.BUSY, 4.0)
	put(AT + Vector3(0, 0, -24))
	await until(calm, 5.0)
	check(lost() == 0, "QA4 walk, and they hit the lake")
	await rest()
	# QA5: with an Hour.
	put(AT + Vector3(0, 0, 14))
	b.timers[&"still"] = 0.0
	await wait(1.0)
	hush()
	check(player.nearby_interactable is HourOffer, "QA5 while her hand is up, the use key offers an Hour")
	if player.nearby_interactable != null:
		player.nearby_interactable.use(player)
	check(b.hours.size() == 2 and player in b.moving, "QA5 spend it")
	await until(func() -> bool: return b.doing == S.STOPPED, 3.0)
	check(player.can_move(), "QA5 and you walk while time stands still")
	before = b.health
	hit(b, 1000.0)
	check(before - b.health > 1900.0, "QA5 nobody ever hit her in there: double damage (%d)" % int(before - b.health))
	await wait(2.8)
	for x in b.blows:
		if x.node != null:
			hit(x.node, 5.0)
	await until(calm, 5.0)
	check(lost() == 0, "QA5 one hit breaks a hanging blow")
	await rest()
	# QA9 to QA11: yesterday.
	hit(b, 1.0e7)
	check(b.health >= b.max_health * 0.29, "QA12 no hit takes her past the turn of the world")
	b.health = b.max_health * 0.6
	await wait(0.2)
	hush()
	check(b.phase == 2, "QA9 at 65% the lake remembers")
	put(AT + Vector3(-12, 0, 10))
	await wait(6.3)
	var old := player.global_position
	put(AT + Vector3(12, 0, 10))
	b.timers[&"back"] = 0.0
	await wait(0.2)
	hush()
	check(b.ghosts.has(player) and b.ghosts[player].distance_to(old) < 1.0, "QA9 a pale copy stands where you stood six seconds ago")
	await wait(2.6)
	check(player.global_position.distance_to(old) < 1.5, "QA9 and you are back there")
	put(AT + Vector3(-2, 0, 14))
	await wait(b.f("back_after") + 0.2)
	check(lost() == 0, "QA9 step aside again before the hand lands")
	await rest()
	b.timers[&"other"] = 0.0
	await wait(0.2)
	hush()
	await wait(b.f("other_cast") + 0.1)
	check(lost() > 1500, "QA10 the other hand falls from the sky (%d)" % lost())
	await rest()
	for id: StringName in StillQueen.HOURS:
		put(AT + Vector3(0, 0, 14))
		heal_up()
		b.borrow_from(id, player)
		await wait(2.0)
		check(lost() > 500, "QA11 borrowed from %s (%d)" % [id, lost()])
		await wait(0.8)
		await rest()
	# QA12: the last stand.
	b.health = b.max_health * 0.3
	await wait(0.2)
	check(b.doing == S.TURNING, "QA12 at 30% she turns the world over")
	before = b.health
	hit(b, 500.0)
	check(b.health == before, "QA12 nothing reaches her while you fall")
	await until(func() -> bool: return b.stood, 4.0)
	hush()
	check(b.phase == 3 and b.doing == S.FIGHT, "QA12 then the last stand begins")
	put(AT + Vector3(0, 0, 14))
	heal_up()
	b.timers[&"forest"] = 0.0
	await wait(0.2)
	hush()
	put(AT + Vector3(-22, 0, 20))
	await wait(b.f("forest_cast") + 1.2)
	check(lost() == 0 and b.trees.size() == 3, "QA13 three trees fall where you stood, and stay")
	b.timers[&"storm"] = 0.0
	await wait(0.2)
	hush()
	await until(func() -> bool: return b._leaf_left > 0.0, 5.0)
	await wait(1.0)
	check(lost() > 400, "QA13 leaves over the whole lake (%d)" % lost())
	put(b.trees[0].global_position + Vector3(2, 0, 0))
	heal_up()
	await wait(1.0)
	check(lost() == 0, "QA13 but not behind a fallen tree")
	await until(func() -> bool: return b._leaf_left <= 0.0, 5.0)
	await wait(0.2)
	check(b.trees.is_empty(), "QA13 then the trunks sink")
	await rest()
	put(AT + Vector3(0, 0, 14))
	b.timers[&"still"] = 0.0
	await until(func() -> bool: return b.doing == S.STOPPED, 4.0)
	hush()
	check(not player.can_move() and b.blows.is_empty(), "QA13 a broken Stillness: trees hang over you instead")
	await until(calm, 4.0)
	await wait(1.7)
	check(lost() > 1000, "QA13 then they all fall at once (%d)" % lost())
	heal_up()
	check(b.haste > 1.05, "QA13 she gets faster (x%.2f)" % b.haste)
	# QA14: the last minute.
	b.health = b.max_health * 0.08
	await wait(0.3)
	check(b.doing == S.MERCY and not player.can_move(), "QA14 at 8% everything stops")
	await wait(3.1)
	check(b._bells == 1 and player.can_move(), "QA14 the first bell frees you")
	await wait(4.0)
	check(b._bells == 3 and lost() == 0, "QA14 a bell for every boss, and she does nothing")
	# QA15: after a defeat.
	player.take_damage(1.0e7, &"physical", "Test")
	b.reset_boss()
	player.respawn()
	heal_up()
	await wait(0.5)
	check(b.phase == 3 and absf(b.health / b.max_health - 0.3) < 0.01 and b.hours.size() == 3, "QA15 you start the last stand again, with your Hours back")
	b.stood = false
	b.reset_boss()
	await wait(0.2)
	put(AT + Vector3(0, 0, 18))
	await until(calm, 6.0)
	b.stood = true
	b.final_stand(b.home, AT, null, 31.0)
	hush()
	b.health = b.max_health * 0.05
	await wait(3.6)
	hush()
	check(b.phase == 3, "QA15 or from the lake, before the world has turned")
	await finish_fight()


# ------------------------------------------------------------ a careful player

func _walk_to(at: Vector3) -> void:
	if player.can_move():
		player.global_position += (at - player.global_position).slide(Vector3.UP).limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())


func _bad(at: Vector3) -> float:
	var cost := 0.0
	for n in get_tree().current_scene.get_children():
		if n is Telegraph and (n as Telegraph).duration > 0.5 and (n as Telegraph).contains(at) and (n as Telegraph).on_done.is_valid():
			cost += 60.0
	if (b._leaf_left > 0.0 or b.cast_name == "Leaf Storm") and b.in_leaves(at):
		cost += 30.0
	# It remembers the order: the next one to land is the worst.
	for k in b.blows.size():
		if b._alive(b.blows[k].node) and b._flat(b.blows[k].at, at) < b.f("blow_radius") + 0.4:
			cost += 50.0 - k * 8.0
	if b._flat(at, b.arena_center) > b.arena_radius - 2.0:
		cost += 500.0
	if b.phase < 3 and b._flat(at, b.global_position) < 4.6:
		cost += 20.0
	return cost


func _safe() -> Vector3:
	var best := player.global_position
	var least := INF
	for ring in 16:
		for k in (1 if ring == 0 else 14):
			var at := player.global_position + Vector3(cos(k * TAU / 14.0), 0, sin(k * TAU / 14.0)) * ring * 2.3
			var cost := ring * 2.3 + _bad(at)
			if cost < least:
				least = cost
				best = at
	return best


func think() -> bool:
	if b.can_spend(player) and b.cast_remaining < 1.5:
		b.spend_hour(player)
	if not player.can_move():
		return true
	if _bad(player.global_position) >= 20.0:
		_walk_to(_safe())
		return true
	return false


func pick() -> EnemyBase:
	if b.doing == S.STOPPED:
		for x in b.blows:
			if b._alive(x.node):
				return x.node
	if is_instance_valid(b.hand) and not b.hand.is_dead:
		return b.hand
	return b


# ------------------------------------------------------------ pictures

func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.debug_god_mode = true
	player.health = player.max_health
	var cam := Camera3D.new()
	cam.fov = 70.0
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
	put(AT + Vector3(0, 0, 14))
	b.engage()
	hush()
	await until(calm, 6.0)
	await wait(1.0)
	await snap.call("1-stands", Vector3(9, 2.5, 20), Vector3(0, 8, -6))
	b.timers[&"palm"] = 0.0
	await until(func() -> bool: return b.doing == S.LYING, 4.0)
	hush()
	await wait(0.4)
	await snap.call("2-palm", Vector3(13, 4, 18), Vector3(0, 5, 0))
	await rest()
	b.timers[&"still"] = 0.0
	await until(func() -> bool: return b.doing == S.STOPPED, 5.0)
	hush()
	await wait(2.7)
	await snap.call("3-stillness", Vector3(4, 3.0, 27), Vector3(0, 5.5, 5))
	await rest()
	b.health = b.max_health * 0.6
	await wait(0.2)
	b.timers[&"other"] = 0.0
	await wait(0.2)
	hush()
	await wait(2.1)
	await snap.call("4-other-hand", Vector3(12, 3, 26), Vector3(0, 8, 8))
	get_tree().quit()
	await wait(60.0)

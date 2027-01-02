extends "res://tests/boss_room_test.gd"
## The Last Orchardist (specs/glassmere/orchardist.md LO1 to LO10), in an empty arena.
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=orchardist [--fight --class=ogham_seer]
## --fight plays the whole fight. --shots=DIR saves pictures (needs a window).

var b: LastOrchardist


func open_room() -> void:
	await wait(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Scenery.block(get_tree().current_scene, Vector3(90, 1, 90), AT - Vector3(0, 0.5, 0))
	b = LastOrchardist.place(get_tree().current_scene, AT)
	boss = b
	player.rescue_below = -80.0
	player.respawn_point = AT + Vector3(0, 0.3, 19)
	put(AT + Vector3(0, 0, 19))
	await wait(0.3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _pictures(a.trim_prefix("--shots="))
	if has_arg("--fight"):
		await _fight()


func hush() -> void:
	for id: StringName in [&"cut", &"chime", &"graft", &"stolen"]:
		b.timers[id] = 9999.0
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


func set_keeper(at: Vector3) -> void:
	b.cancel_cast()
	b.doing = LastOrchardist.Doing.FIGHT
	b.global_position = AT + at
	hush()


func cut_through(wide: bool) -> void:
	b._wide = not wide
	b._wind_up_cut()
	await until(func() -> bool: return b.doing == LastOrchardist.Doing.FIGHT, 3.0)
	hush()


func chime() -> void:
	b._chime()
	await until(func() -> bool: return b.doing == LastOrchardist.Doing.FIGHT, 5.0)
	hush()


func go() -> void:
	await open_room()
	check(not b.is_engaged and b.trees.size() == 8, "LO1 they stand still among eight trees")
	put(AT + Vector3(0, 0, 12))
	await wait(0.3)
	check(b.is_engaged, "LO1 they notice you")
	hush()
	# LO2: cuts hang.
	set_keeper(Vector3(0, 0, -6))
	put(AT + Vector3(0, 0, 4))
	heal_up()
	await cut_through(false)
	check(b.cuts.size() == 1 and player.health == player.max_health and b.cuts[0].contains(player.global_position), "LO2 a cut goes through where you stand, and doesn't hurt")
	await cut_through(true)
	check(b.cuts.size() == 2 and b.cuts[1].points.size() == 13 and b.cuts[1].contains(player.global_position), "LO2 every second one is a wide arc")
	await wait(4.0)
	check(b.cuts[0]._seen == 1.0, "LO2 in the first part the lines stay")
	# LO3: the Chime.
	await chime()
	check(b.cuts.is_empty() and player.health < player.max_health * 0.7 and not player.is_dead, "LO3 at the Chime they land (%d)" % int(player.max_health - player.health))
	heal_up()
	set_keeper(Vector3(0, 0, -6))
	put(AT + Vector3(0, 0, 4))
	await cut_through(false)
	put(AT + Vector3(3, 0, 4))
	await chime()
	check(player.health == player.max_health, "LO3 a step to the side is enough, and no apples fall yet")
	# Shears.
	set_keeper(Vector3.ZERO)
	put(AT + Vector3(0, 0, 3.5))
	await wait(1.2)
	b._swing_in = 0.0
	await wait(0.9)
	check(player.health < player.max_health, "LO1 the shears hit in front")
	# LO4, LO5: windfall and the branch.
	hush()
	heal_up()
	b.health = b.max_health * 0.68
	await until(func() -> bool: return b.trees.any(func(t: AppleTree) -> bool: return t.branch != null), 3.0)
	hush()
	check(b.phase == 2 and b.trees.filter(func(t: AppleTree) -> bool: return t.branch != null).size() == 2, "LO5 two branches are marked")
	put(AT + Vector3(0, 0, 6))
	await cut_through(false)
	await wait(3.8)
	check(b.cuts[0]._seen == 0.0, "LO2 from the second part on the lines fade")
	put(AT + Vector3(3.5, 0, 6))
	heal_up()
	await chime()
	var apples := player.max_health - player.health
	check(apples > 800.0 and apples < 2200.0, "LO4 the apples hit whoever has no roof (%d)" % int(apples))
	await until(func() -> bool: return b.trees.any(func(t: AppleTree) -> bool: return t.branch != null), 4.0)
	var tree: AppleTree = b.trees.filter(func(t: AppleTree) -> bool: return t.branch != null)[0]
	# The crosshair, as a player would.
	set_keeper((AT - tree.global_position).slide(Vector3.UP).normalized() * 15.0)
	put(tree.roof + (tree.roof - tree.global_position).slide(Vector3.UP).normalized() * 3.0)
	await get_tree().physics_frame
	var to := tree.branch.center() - (player.global_position + Vector3.UP * 1.7)
	player.camera_yaw = atan2(-to.x, -to.z)
	player.camera_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	player.rotation.y = player.camera_yaw
	await wait(0.2)
	check(player.targeting.aimed_enemy() == tree.branch, "LO5 the crosshair finds the branch")
	tree.branch.take_hit(HitInfo.make(90000.0, &"physical", &"", "Test", player))
	check(tree.covers, "LO5 cut, it hangs as a roof")
	put(tree.roof)
	heal_up()
	await chime()
	check(player.health == player.max_health and not tree.covers, "LO5 under it no apple hits you, and then it is used up")
	# LO6: grafting.
	set_keeper(Vector3(0, 0, -6))
	put(AT + Vector3(4, 0, 4))
	b._tie(player)
	await wait(0.2)
	check(b.grafted_to != null and is_instance_valid(b.vine), "LO6 a vine ties you to the nearest tree")
	put(AT + Vector3(-12, 0, 10))
	await wait(0.2)
	check(b._flat(player.global_position, b.grafted_to.global_position) < b.f("graft_length") + 0.3, "LO6 you can't get away from it")
	b.vine.take_hit(HitInfo.make(90000.0, &"physical", &"", "Test", player))
	await wait(0.1)
	check(b.grafted_to == null, "LO6 until you cut it")
	# LO7: a Picker.
	b.health = b.max_health * 0.58
	await wait(0.3)
	var pickers := b._spawned.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is Enemy)
	check(pickers.size() == 1, "LO7 a Picker climbs over the wall")
	for x: Enemy in pickers:
		x.kill()
	b._pickers_sent = 2
	# LO8: stolen seconds.
	b.health = b.max_health * 0.34
	await until(func() -> bool: return b.phase == 3, 3.0)
	hush()
	put(AT + Vector3(0, 0, 5))
	heal_up()
	b.timers[&"chime"] = 30.0
	b._steal_time()
	await wait(1.0)
	check(b._gray != null, "LO8 the clock stands still")
	await until(func() -> bool: return b.doing == LastOrchardist.Doing.FIGHT, 6.0)
	check(b.cuts.size() == 3 and b._gray == null and player.health == player.max_health, "LO8 three more cuts hang in the air")
	# LO9: twelve strokes.
	hush()
	b.health = b.max_health * 0.14
	await until(func() -> bool: return b.doing == LastOrchardist.Doing.STROKES, 3.0)
	check(b.cuts.is_empty(), "LO9 first the air is empty")
	await until(func() -> bool: return b.cuts.size() == 12, 11.0)
	check(b.cuts.size() == 12, "LO9 then twelve cuts")
	await until(func() -> bool: return b.cuts.size() == 11, 3.0)
	await wait(0.02)
	heal_up()
	var first := Game.time
	Game.debug_god_mode = true
	await until(func() -> bool: return b.cuts.is_empty(), 9.0)
	Game.debug_god_mode = false
	check(Game.time - first > 4.5 and Game.time - first < 6.5, "LO9 that land one by one (%.1f s)" % (Game.time - first))
	# A wipe puts everything back.
	heal_up()
	put(AT + Vector3(0, 0, 30))
	b.reset_boss()
	await wait(0.5)
	check(not b.is_engaged and b.phase == 1 and b.cuts.is_empty() and not b._strokes_done and b.trees.all(func(t: AppleTree) -> bool: return t.branch == null and not t.covers), "LO10 after a defeat the orchard is as it was")
	put(AT + Vector3(0, 0, 9))
	await finish_fight()


# ------------------------------------------------------------ a careful player

func _walk_to(at: Vector3) -> void:
	player.global_position += (at - player.global_position).slide(Vector3.UP).limit_length(Player.SPEED * player.slow_multiplier() * get_physics_process_delta_time())


## The nearest spot no cut runs through, under a roof if there is one.
func _safe(soon: int) -> Vector3:
	var best := Vector3.INF
	var least := INF
	var roof := b.trees.any(func(t: AppleTree) -> bool: return t.covers)
	for ring in 9:
		for k in 16:
			var at := player.global_position + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * ring * 1.4
			if b._flat(at, AT) > b.arena_radius - 1.5:
				continue
			var cost := ring * 1.4
			for i in mini(soon, b.cuts.size()):
				cost += maxf(0.0, 0.5 - b.cuts[i].distance_to(at)) * (60.0 if b.cuts[i].distance_to(at) < 0.0 else 2.0) + (100.0 if b.cuts[i].distance_to(at) < 0.0 else 0.0)
			if roof and not b.roof_over(at):
				cost += 40.0
			if cost < least:
				least = cost
				best = at
	return best


func think() -> bool:
	if b.doing == LastOrchardist.Doing.STROKES:
		if b.is_casting():
			# Walk round them, so the lines fan out.
			var out := (player.global_position - b.global_position).slide(Vector3.UP)
			if out.length() < 0.5:
				out = Vector3(0, 0, 1)
			_walk_to(b.global_position + out.rotated(Vector3.UP, 0.4).normalized() * 9.0)
		else:
			_walk_to(_safe(3))
		return true
	if b.doing == LastOrchardist.Doing.CHIME or (b.phase > 1 and b.timers[&"chime"] < 1.5 and not b.cuts.is_empty()):
		_walk_to(_safe(99))
		return b.cuts.any(func(c: HangingCut) -> bool: return c.contains(player.global_position))
	var who := pick()
	if who != boss and b._flat(who.global_position, player.global_position) > (3.0 if player.combat.class_id in [&"barrow_knight", &"wreck_captain"] else 15.0):
		_walk_to(who.global_position)
		return true
	return false


func pick() -> EnemyBase:
	if is_instance_valid(b.vine) and not b.vine.is_dead:
		return b.vine
	if b.phase > 1 and not b.trees.any(func(t: AppleTree) -> bool: return t.covers) and b.timers.get(&"chime", 99.0) < 15.0:
		var near: OrchardTarget = null
		for t in b.trees:
			if t.branch != null and (near == null or b._flat(t.global_position, player.global_position) < b._flat(near.global_position, player.global_position)):
				near = t.branch
		if near != null:
			return near
	for n in b._spawned:
		if is_instance_valid(n) and n is Enemy and not (n as Enemy).is_dead:
			return n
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
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)
		RenderingServer.render_loop_enabled = false
	await wait(1.0)
	await snap.call("1-waiting", Vector3(1.6, 2.2, -5.0), Vector3(0, 2.0, 0))
	put(AT + Vector3(2, 0, 9))
	await wait(0.4)
	hush()
	set_keeper(Vector3(0, 0, -4))
	await cut_through(false)
	put(AT + Vector3(-4, 0, 7))
	await cut_through(true)
	await wait(0.7)
	await snap.call("2-cuts", Vector3(9, 5, 14), Vector3(-1, 1, 1))
	b.health = b.max_health * 0.68
	await wait(0.5)
	hush()
	var tree: AppleTree = b.trees.filter(func(t: AppleTree) -> bool: return t.branch != null)[0]
	var side := tree.roof - AT + (AT - tree.roof).normalized() * 7.0
	await snap.call("3-branch", side + Vector3(0, 2.0, 2), tree.roof - AT + Vector3(0, 1.8, 0))
	tree.branch.take_hit(HitInfo.make(90000.0, &"physical", &"", "Test", player))
	await wait(0.8)
	await snap.call("4-roof", side + Vector3(0, 2.0, 2), tree.roof - AT + Vector3(0, 1.8, 0))
	b.health = b.max_health * 0.34
	b._pickers_sent = 2
	await until(func() -> bool: return b.phase == 3, 3.0)
	hush()
	b.timers[&"chime"] = 30.0
	b._steal_time()
	await wait(3.6)
	await snap.call("5-stolen", Vector3(8, 4, 14), Vector3(0, 1, 2))
	get_tree().quit()
	await wait(60.0)

extends "res://tests/boss_room_test.gd"
## Brannoc's beach (specs/salt-court/brannoc.md, BR1 to BR10).
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=strand [--party=3]


func make_room() -> BossRoom:
	return BrannocRoom.new()


func him() -> HarbourBrannoc:
	return boss as HarbourBrannoc


## A place on the sand, seen from the room.
func on_beach(x: float, z: float) -> Vector3:
	return room.to_global(BrannocRoom.on_ground(Vector3(x, 0, z)))


func _step_to(goal: Vector3) -> bool:
	var to := (goal - player.global_position).slide(Vector3.UP)
	if to.length() < 0.5:
		return false
	player.global_position += to.normalized() * minf(Player.SPEED * player.slow_multiplier() / 60.0, to.length())
	return true


## The nearest place behind a wreck, or INF.
func _behind_a_wreck() -> Vector3:
	var b := him()
	var best := Vector3.INF
	for id in b.wrecks:
		var at := on_beach(b.wrecks[id].x, b.wrecks[id].z)
		var spot := at + (at - b.global_position).slide(Vector3.UP).normalized() * 3.4
		if spot.distance_to(player.global_position) < best.distance_to(player.global_position):
			best = spot
	return best


## Out of a ship's way, behind a wreck for the harpoons and the chain, and up the sand from the tide.
func think() -> bool:
	var b := him()
	for h in b.hauls:
		var me := room.to_local(player.global_position)
		var on_line := Geometry2D.get_closest_point_to_segment(Vector2(me.x, me.z), Vector2(h.from.x, h.from.z), Vector2(h.to.x, h.to.z))
		if on_line.distance_to(Vector2(me.x, me.z)) < 4.5:
			var side := h.way().cross(Vector3.UP)
			if side.dot(me - Vector3(on_line.x, 0, on_line.y)) < 0.0:
				side = -side
			return _step_to(player.global_position + room.global_basis * side * 5.0)
	if b.cast_name == "Harpoon Volley" and b.is_casting() or player.auras.has(HarbourBrannoc.HOOKED):
		var spot := _behind_a_wreck()
		if spot != Vector3.INF:
			# Stay there until it is over.
			if b.cover_of(player) == 0:
				_step_to(spot)
			return true
	if b.tide != HarbourBrannoc.Tide.OUT and room.to_local(player.global_position).z < 9.0 and player.combat.class_id != &"barrow_knight":
		return _step_to(on_beach(room.to_local(player.global_position).x, 13.0))
	return false


func go() -> void:
	await open_room()
	var b := him()
	var r := room as BrannocRoom
	check(b.wrecks.size() == 2 and not b.is_engaged, "BR9 two wrecks lie on the sand, and he waits")
	put(on_beach(0, -10))
	await wait(0.6)
	check(player.is_on_floor() and absf(r.to_local(player.global_position).y - r.sand(-10.0)) < 0.2, "you can walk on the slope")
	if not b.is_engaged:
		await start_fight()
	check(b._walls.size() == 1, "the top of the beach is sealed")
	quiet()
	put(room.to_global(Vector3(0, 0, 40)))
	await wait(0.3)
	check(r.holds(player.global_position), "someone outside is brought in")

	# BR1: where you stand is where it stops, and it smashes what is in its way.
	var old := b.wrecks.keys()[0] as int
	var w := b.wrecks[old]
	put(on_beach(w.x, w.z + 3.0))
	player.health = player.max_health
	b._haul_home()
	check(b.hauls.size() == mini(int(b.f("haul_ships")), b.party().size()), "BR1 a ship is on its way")
	var to := b.hauls[0].to
	await wait(0.3)
	check(r._marks.size() == b.hauls.size() and r._haul_chains.size() == b.hauls.size(), "BR1 its line and its chain show")
	await wait(b.f("haul_cast") + b.f("haul_slide") + 0.3)
	check(player.health < player.max_health - 500.0, "BR1 it hits whoever is in the way (%d)" % (player.max_health - player.health))
	check(not b.wrecks.has(old), "BR1 it smashes the wreck in its way")
	check(b.hauls.is_empty() and b.wrecks.values().any(func(v: Vector3) -> bool: return is_equal_approx(v.x, to.x)), "BR1 it stays where you stood")
	await wait(1.0)
	put(on_beach(-17, 14))
	b._haul_home()
	put(on_beach(17, 14))
	player.health = player.max_health
	await wait(b.f("haul_cast") + b.f("haul_slide") + 0.3)
	check(player.health > player.max_health - 100.0, "BR1 stepping aside is safe")

	# BR2: cover, with and without.
	b.wrecks.clear()
	b.global_position = on_beach(0, -8) + Vector3(0, 0.1, 0)
	var id := b.add_wreck(0, 2, PI * 0.5)
	put(on_beach(0, 5))
	await wait(0.2)
	check(b.cover_of(player) == id, "BR2 a wreck between you is cover")
	b.wrecks.clear()
	b.add_wreck(0, 2, 0.0)
	put(on_beach(0, 7))
	await wait(0.2)
	check(b.cover_of(player) != 0, "BR2 also one that points at him")
	put(on_beach(5, 2))
	await wait(0.2)
	check(b.cover_of(player) == 0, "BR2 not when you stand beside it")
	b.wrecks.clear()
	id = b.add_wreck(0, 2, PI * 0.5)
	put(on_beach(0, 5))
	await wait(0.2)
	player.health = player.max_health
	b._wave()
	await wait(0.4)
	check(player.health == player.max_health and not b.wrecks.has(id), "BR2 it takes the volley and breaks")
	b._wave()
	await wait(0.2)
	check(player.health < player.max_health - 1000.0, "BR2 without one it hurts (%d)" % (player.max_health - player.health))

	# BR3: the anchor breaks wrecks too.
	id = b.add_wreck(0, -2, PI * 0.5)
	put(on_beach(0, 12))
	player.health = player.max_health
	b._hullsmash(player)
	await wait(b.f("hullsmash_cast") + 0.3)
	check(not b.wrecks.has(id), "BR3 Hullsmash breaks a wreck in front of him")

	# BR4: the hook, the wreck that catches the chain, and what happens without one.
	Game.debug_god_mode = true
	put(on_beach(3, 5))
	b._hook([player] as Array[Player])
	var close := b._flat(player.global_position, b.global_position)
	await wait(b.f("hook_fling_seconds") + 0.2)
	var far := b._flat(player.global_position, b.global_position)
	check(far > close + 3.0, "BR4 he swings you out first (%.1f m)" % (far - close))
	await wait(1.5)
	check(b._flat(player.global_position, b.global_position) < far - 2.0, "BR4 the chain reels you in")
	check(r._hook_chains.size() == 1, "BR4 everyone sees the chain")
	check(b._links.size() == (1 if Game.party_size >= 3 and b.party().size() >= 3 else 0), "BR4 friends can cut it in a party")
	var way := (player.global_position + b.global_position) * 0.5
	id = b.add_wreck(r.to_local(way).x, r.to_local(way).z, PI * 0.5)
	await wait(0.2)
	check(b._hooked.is_empty() and not player.auras.has(HarbourBrannoc.HOOKED), "BR4 it snaps on a wreck between you")
	b.lose_wreck(id, HarbourBrannoc.Gone.SMASHED)
	Game.debug_god_mode = false
	player.health = player.max_health
	b._hook([player] as Array[Player])
	await wait(b.f("hook_seconds") - 0.5)
	check(player.health < player.max_health - 1500.0 and b._hooked.is_empty(), "BR4 his catch is hit hard (%d)" % (player.max_health - player.health))
	await wait(2.5)

	# BR5: the tide takes what lies low and leaves what lies high.
	Game.debug_god_mode = true
	b.wrecks.clear()
	var low := b.add_wreck(-12, -12, 0.0)
	var high := b.add_wreck(12, 8, 0.0)
	b.timers[&"tide"] = 0.0
	await wait(0.3)
	check(b.tide == HarbourBrannoc.Tide.TURNING, "BR5 a horn first")
	await wait(b.f("tide_warning") + b.f("tide_rise") + 0.5)
	check(b.tide == HarbourBrannoc.Tide.IN and not b.wrecks.has(low) and b.wrecks.has(high), "BR5 the sea takes the low wreck and leaves the high one")
	check(b.taken_by_sea == 1, "BR5 Shipshape is lost")
	put(on_beach(-15, -4))
	var z := r.to_local(player.global_position).z
	await wait(2.3)
	check(player.auras.has(&"soaked"), "BR5 the water Soaks you")
	check(r.to_local(player.global_position).z < z - 1.5, "BR5 and drags you out (%.1f m)" % (z - r.to_local(player.global_position).z))
	put(on_beach(-15, 12))
	z = r.to_local(player.global_position).z
	await wait(1.0)
	check(absf(r.to_local(player.global_position).z - z) < 0.3, "BR5 high on the sand is safe")
	await wait(b.f("tide_stays"))
	check(b.tide == HarbourBrannoc.Tide.OUT, "BR5 it goes out again")

	# BR6 and BR9.
	b.health = b.max_health * 0.25
	await wait(0.3)
	check(b.tide == HarbourBrannoc.Tide.STORM and b.timers[&"haul"] <= 5.0, "BR6 the storm tide at 30%")
	Game.debug_god_mode = true
	await wait(b.f("tide_rise") + 1.0)
	check(is_equal_approx(r.water.level, b.f("tide_storm")), "BR6 it stays in")
	put(room.to_global(Vector3(0, 0, 60)))
	b.reset_boss()
	await wait(1.4)
	check(b.tide == HarbourBrannoc.Tide.OUT and b.wrecks.size() == 2 and b.hauls.is_empty() and is_equal_approx(r.water.level, b.f("tide_low")), "BR9 a wipe puts the beach back")
	Game.debug_god_mode = false
	await finish_fight()


func moments() -> Dictionary:
	var b := him()
	return {
		"look": func() -> void:
			quiet()
			b.global_position = on_beach(0, -9)
			put(on_beach(2, 16)),
		"haul": func() -> void:
			put(on_beach(5, 9))
			b._haul_home()
			await wait(2.2),
		"land": func() -> void:
			await wait(1.35),
		"volley": func() -> void:
			await wait(1.5)
			put(on_beach(6, 13))
			b._volley(player)
			await wait(2.0),
		"tide": func() -> void:
			await wait(3.0)
			b.timers[&"tide"] = 0.0
			await wait(b.f("tide_warning") + b.f("tide_rise") + 1.0)
			put(on_beach(-4, 12)),
	}

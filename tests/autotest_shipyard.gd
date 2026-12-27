extends "res://tests/boss_room_test.gd"
## Brannoc's shipyard (specs/salt-court/brannoc.md, BR1 to BR15).
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=shipyard [--party=3]


func make_room() -> BossRoom:
	return BrannocRoom.new()


func him() -> HarbourBrannoc:
	return boss as HarbourBrannoc


## A place in the yard, seen from the room.
func in_yard(x: float, z: float) -> Vector3:
	return room.to_global(Vector3(x, 0, z))


func _step_to(goal: Vector3) -> bool:
	var to := (goal - player.global_position).slide(Vector3.UP)
	if to.length() < 0.5:
		return false
	player.global_position += to.normalized() * minf(Player.SPEED * player.slow_multiplier() / 60.0, to.length())
	return true


## The nearest place behind a whole ship, or INF.
func _behind_a_ship() -> Vector3:
	var b := him()
	var best := Vector3.INF
	for id in b.ships:
		var at := in_yard(b.ships[id].x, b.ships[id].z)
		var spot := at + (at - b.global_position).slide(Vector3.UP).normalized() * 4.6
		var here := room.to_local(spot)
		if b.harpooned.has(id) or absf(here.x) > BrannocRoom.EDGE or here.z > 19.0 or here.z < -20.0:
			continue
		if spot.distance_to(player.global_position) < best.distance_to(player.global_position):
			best = spot
	return best


## Out of the way of ships and falling pieces, behind a ship for the harpoons and the hook.
func think() -> bool:
	var b := him()
	var me := room.to_local(player.global_position)
	for p in b.pieces:
		var off := (me - p.lands()).slide(Vector3.UP)
		if off.length() < b.f("piece_radius") + 0.7:
			return _step_to(player.global_position + room.global_basis * (off.normalized() if off.length() > 0.1 else Vector3.RIGHT) * 4.0)
	for h in b.hauls:
		var on_line := Geometry2D.get_closest_point_to_segment(Vector2(me.x, me.z), Vector2(h.from.x, h.from.z), Vector2(h.to.x, h.to.z))
		if on_line.distance_to(Vector2(me.x, me.z)) < 4.5:
			var side := h.way().cross(Vector3.UP)
			if side.dot(me - Vector3(on_line.x, 0, on_line.y)) < 0.0:
				side = -side
			return _step_to(player.global_position + room.global_basis * side * 5.0)
	if b.cast_name == "Harpoon Volley" and b.is_casting() or player.auras.has(HarbourBrannoc.HOOKED):
		var spot := _behind_a_ship()
		if spot != Vector3.INF:
			# Stay there until it is over.
			if b.cover_of(player) == 0:
				_step_to(spot)
			return true
	return false


func go() -> void:
	await open_room()
	var b := him()
	var r := room as BrannocRoom
	check(b.ships.size() == 8 and not b.is_engaged, "BR14 six ships on berths and two in the yard, and he waits")
	put(in_yard(0, 15))
	await wait(0.4)
	if not b.is_engaged:
		await start_fight()
	check(b._walls.size() == 3, "the yard is sealed on three sides, the dock is the fourth")
	quiet()
	put(room.to_global(Vector3(0, 0, 40)))
	await wait(0.3)
	check(r.holds(player.global_position), "someone outside is brought in")

	# BR1 and BR10: from a berth to where you stand, through whatever lies there.
	b.global_position = in_yard(0, -14) + Vector3(0, 0.1, 0)
	put(in_yard(0, 8))
	player.health = player.max_health
	b._haul_home()
	check(b.hauls.size() == mini(int(b.f("haul_ships")), b.party().size()) and b.ships.size() == 8 - b.hauls.size(), "BR1 a ship leaves its berth")
	var to := b.hauls[0].to
	await wait(0.3)
	check(r._marks.size() == b.hauls.size() and r._ship_chains.size() == b.hauls.size(), "BR1 its line and its chain show")
	await wait(b.f("haul_cast") + b.f("haul_slide") + 0.2)
	check(player.health < player.max_health - 500.0, "BR1 it hits whoever is in the way (%d)" % (player.max_health - player.health))
	check(b.ships.values().any(func(v: Vector3) -> bool: return is_equal_approx(v.x, to.x) and is_equal_approx(v.z, to.z)), "BR1 it stays where you stood, whole")
	await wait(1.0)
	var lying := b.add_ship(4.0, 8.0, 0.0)
	b.pieces.clear()
	b.hauls.append(b._make_haul(b.add_ship(-20, 8, 0.0), Vector3(-20, 0, 8), Vector3(8, 0, 8), 0.0))
	b.ships.erase(b.hauls[0].id)
	b.hauls[0].t = 0.0
	put(in_yard(0, 17))
	var seen := 0
	for i in 80:
		await get_tree().physics_frame
		seen = maxi(seen, b.pieces.size())
	check(not b.ships.has(lying) and seen >= int(b.f("crash_pieces")), "BR10 it smashes a ship in its way, and pieces fly on (%d)" % seen)
	await wait(3.0)

	# BR2 and BR3: cover, then a bomb.
	b.ships.clear()
	b.global_position = in_yard(0, -4) + Vector3(0, 0.1, 0)
	var id := b.add_ship(0, 6, PI * 0.5)
	put(in_yard(0, 10))
	await wait(0.2)
	check(b.cover_of(player) == id, "BR2 a ship between you is cover")
	b.ships[id] = Vector3(0, 0, 6)
	put(in_yard(0, 12))
	await wait(0.2)
	check(b.cover_of(player) == id, "BR2 also one that points at him")
	put(in_yard(6, 6))
	await wait(0.2)
	check(b.cover_of(player) == 0, "BR2 not when you stand beside it")
	b.ships[id] = Vector3(0, PI * 0.5, 6)
	put(in_yard(0, 10))
	await wait(0.2)
	player.health = player.max_health
	b._wave()
	await wait(0.3)
	check(player.health == player.max_health and b.harpooned.has(id) and b.ships.has(id), "BR3 the harpoons stick in the ship, and it is still there")
	check(b.cover_of(player) == 0 and r._ship_chains.has(id), "BR3 it is no cover any more, and the chain shows")
	await wait(b.f("pull_after"))
	check(not b.ships.has(id) and b.pieces.size() == int(b.f("rip_pieces")), "BR3 he tears it apart: %d pieces" % b.pieces.size())
	var over := b.pieces.filter(func(p: HarbourBrannoc.Piece) -> bool: return p.lands().z < -4.0)
	check(over.size() >= b.pieces.size() / 2, "BR3 most fly over him and land in front of him (%d)" % over.size())
	var flying: HarbourBrannoc.Piece = over[0]
	var top := flying.speed.y * flying.speed.y / (2.0 * flying.gravity) + flying.from.y
	check(top > boss.body_height + 1.0, "BR3 clear of his head (%.1f m)" % top)
	# BR8: what you see is where it lands.
	var node := r._pieces.get(flying.id) as Node3D
	check(node != null, "BR8 the piece is in the air")
	player.health = player.max_health
	put(room.to_global(flying.lands()))
	while flying.t < flying.flight() - 0.05:
		await get_tree().process_frame
	check(b._flat(node.global_position, room.to_global(flying.lands())) < 1.2 and node.global_position.y - room.global_position.y < 2.0, "BR8 it comes down in its circle")
	await wait(0.2)
	check(player.health < player.max_health - 500.0 and b.pieces_hit >= 1, "BR3 and hurts whoever stays there (%d)" % (player.max_health - player.health))
	check(is_instance_valid(node) and node.get_parent() is RigidBody3D, "BR9 then it is a loose thing")
	await wait(1.0)
	var hits := b.pieces_hit
	await wait(2.5)
	check(b.pieces_hit == hits, "BR9 that hurts nobody")
	player.health = player.max_health
	b._wave()
	await wait(0.2)
	check(player.health < player.max_health - 1000.0, "BR2 without a ship the volley hurts (%d)" % (player.max_health - player.health))

	# BR4.
	player.health = player.max_health
	b.global_position = in_yard(0, -4) + Vector3(0, 0.1, 0)
	id = b.add_ship(0, 2, PI * 0.5)
	put(in_yard(0, 16))
	b._hullsmash(player)
	await wait(b.f("hullsmash_cast") + 0.3)
	check(not b.ships.has(id), "BR4 Hullsmash breaks a ship in front of him")
	await wait(3.0)

	# BR5.
	Game.debug_god_mode = true
	b.global_position = in_yard(0, -8) + Vector3(0, 0.1, 0)
	put(in_yard(3, 1))
	b._hook([player] as Array[Player])
	var close := b._flat(player.global_position, b.global_position)
	await wait(b.f("hook_fling_seconds") + 0.2)
	var far := b._flat(player.global_position, b.global_position)
	check(far > close + 3.0, "BR5 he swings you out first (%.1f m)" % (far - close))
	await wait(1.5)
	check(b._flat(player.global_position, b.global_position) < far - 2.0, "BR5 the chain reels you in")
	check(r._hook_chains.size() == 1, "BR5 everyone sees the chain")
	var way := room.to_local((player.global_position + b.global_position) * 0.5)
	id = b.add_ship(way.x, way.z, PI * 0.5)
	await wait(0.2)
	check(b._hooked.is_empty() and not player.auras.has(HarbourBrannoc.HOOKED) and b.harpooned.has(id), "BR5 the hook catches in a ship between you")
	await wait(b.f("pull_after") + 0.2)
	check(not b.ships.has(id) and not b.pieces.is_empty(), "BR5 and that ship is torn apart")
	await wait(3.0)
	Game.debug_god_mode = false
	player.health = player.max_health
	b._hook([player] as Array[Player])
	await wait(b.f("hook_seconds") - 0.5)
	check(player.health < player.max_health - 1500.0 and b._hooked.is_empty(), "BR5 his catch is hit hard (%d)" % (player.max_health - player.health))
	await wait(2.5)

	# BR6: the ship behind him, over his back, down in front of him.
	Game.debug_god_mode = true
	b.ships.clear()
	var behind := b.add_ship(0, -15, PI * 0.5)
	var front := b.add_ship(-15, 14, 0.0)
	put(in_yard(0, 12))
	b._over_the_shoulder(player)
	check(b.harpooned.has(behind) and not b.harpooned.has(front), "BR6 he picks the ship behind him")
	await wait(b.f("shoulder_cast") + 0.2)
	check(b.pieces.size() == int(b.f("shoulder_pieces")), "BR6 it comes apart: %d pieces" % b.pieces.size())
	var his := room.to_local(b.global_position).z
	check(b.pieces.filter(func(p: HarbourBrannoc.Piece) -> bool: return p.lands().z > his).size() >= b.pieces.size() / 2, "BR6 most land on your side of him")
	await wait(3.2)

	# BR12, BR7 and BR14.
	await wait(b.f("berth_refill"))
	check(b._ships_on_berths().size() == BrannocRoom.BERTHS.size(), "BR12 the cranes fill the berths again")
	b.health = b.max_health * 0.25
	await wait(0.5)
	check(b.breaking_yard and b.harpooned.has(HarbourBrannoc.GREAT_SHIP), "BR7 at 30% he goes for the great ship")
	await wait(b.f("yard_cast") + 0.1)
	check(b.pieces.size() == int(b.f("yard_pieces")), "BR7 and it rains: %d pieces" % b.pieces.size())
	put(room.to_global(Vector3(0, 0, 60)))
	b.reset_boss()
	await wait(0.6)
	check(b.ships.size() == 8 and b.hauls.is_empty() and b.pieces.is_empty() and not b.breaking_yard and r._ships.size() == 8 and r._pieces.is_empty(), "BR14 a wipe puts the yard back")
	Game.debug_god_mode = false
	await finish_fight()


func moments() -> Dictionary:
	var b := him()
	return {
		"look": func() -> void:
			quiet()
			put(in_yard(2, 16)),
		"haul": func() -> void:
			put(in_yard(3, 8))
			b._haul_home()
			await wait(2.2),
		"land": func() -> void:
			await wait(1.3),
		"stuck": func() -> void:
			await wait(1.2)
			b.global_position = in_yard(0, -9) + Vector3(0, 0.1, 0)
			b.ships.clear()
			b.add_ship(1, 2, 1.3)
			b.add_ship(-14, -13, 0.4)
			put(in_yard(2, 8))
			await wait(0.4)
			b._wave()
			await wait(0.6),
		"torn": func() -> void:
			await wait(1.3),
		"shoulder": func() -> void:
			await wait(4.0)
			put(in_yard(4, 12))
			b._over_the_shoulder(player)
			await wait(3.2),
		"yard": func() -> void:
			await wait(4.0)
			put(in_yard(-2, 14))
			b._break_the_yard()
			await wait(3.6),
	}

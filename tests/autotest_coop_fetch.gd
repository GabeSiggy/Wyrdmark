extends "res://tests/autotest_coop.gd"
## Nobody is left behind (N37). Run with: bash tests/coop_test.sh fetch
## In Saltgrave and in Wispmire the leader goes to every boss while the friend stands at the start. The
## friend must end up in the room, with the boss and its attacks on their own screen.

const PLACES: Array[String] = [Game.SALTGRAVE, Game.WISPMIRE]


func go() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		print("  FAIL [%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	_role = "host" if Net.is_host() else "friend"
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return Net.roster.size() == 2, 20.0), "N2 the party is together")
	await wait(1.0)
	for place in PLACES:
		if Net.is_host():
			Game.change_level(place, 0)
		check(await wait_until(func() -> bool: return Net.current_scene_path() == place and Net.local_player() != null, 60.0), "N8 in %s" % place.get_file())
		var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
		var start := run.player.global_position
		if Net.is_host():
			await wait_until(func() -> bool: return _friend() != null, 40.0)
			await wait(1.0)
		await _skip_ahead(run, start)
		for b in run.bosses:
			if b.data.id == &"changeling_twin":
				continue
			if Net.is_host():
				await _lead(run, b)
			else:
				await _follow(b, run, start)
	await finish()


func _friend() -> RemotePlayer:
	for m in Party.members(get_tree()):
		if m is RemotePlayer and (m as RemotePlayer)._has_state:
			return m
	return null


## The skip takes the whole party along, not just the leader.
func _skip_ahead(run: DungeonRun, start: Vector3) -> void:
	if Net.is_host():
		run.skip_section()
		var there := run.player.global_position
		check(await wait_until(func() -> bool: return _friend().global_position.distance_to(there) < 6.0, 6.0), "N37 the friend came along with the skip")
		await wait(2.0)
	else:
		check(await wait_until(func() -> bool: return run.player.global_position.distance_to(start) > 15.0, 60.0), "N37 the skip took me along")
		await wait(2.0)  # Long enough for the leader to see it.


func _lead(run: DungeonRun, b: BossBase) -> void:
	await wait(2.0)
	run.player.global_position = b.arena_center + Vector3(0, 0.5, 4)
	b.engage()
	check(await wait_until(func() -> bool: return _in_room(b, _friend().global_position), 6.0), "N37 %s: the friend is in the room (%s)" % [b.display_name, _friend().global_position.snapped(Vector3.ONE)])
	await wait(7.0)
	run.player.global_position = run.sections[0]["entry"]
	b.reset_boss()
	await wait(2.0)


## Stands far off, to the side of the start too, where a room would have walls, until the leader's fight starts.
func _follow(b: BossBase, run: DungeonRun, start: Vector3) -> void:
	var who := b.display_name
	var until := Time.get_ticks_msec() + 25000
	while not b.is_engaged and Time.get_ticks_msec() < until:
		run.player.global_position = start + Vector3(45, 0, 0)
		await wait(0.1)
	check(b.is_engaged, "N37 %s: the fight starts here too" % who)
	await wait(0.5)
	check(_in_room(b, run.player.global_position), "N37 %s: I'm brought in (%s)" % [who, run.player.global_position.snapped(Vector3.ONE)])
	await wait(3.0)
	check(_in_room(b, run.player.global_position), "N37 %s: and I stay there, on solid ground (%s)" % [who, run.player.global_position.snapped(Vector3.ONE)])
	check(b.is_visible_in_tree() and not b.find_children("*", "MeshInstance3D", true, false).is_empty(), "N37 %s: I see the boss" % who)
	until = Time.get_ticks_msec() + 15000
	while b.is_engaged and Time.get_ticks_msec() < until:
		await wait(0.1)


func _in_room(b: BossBase, at: Vector3) -> bool:
	var lo := minf(b.arena_z_range.x, b.arena_z_range.y)
	var hi := maxf(b.arena_z_range.x, b.arena_z_range.y)
	return at.z > lo and at.z < hi and absf(at.x - b.arena_center.x) < 20.0 and absf(at.y - b.arena_center.y) < 6.0

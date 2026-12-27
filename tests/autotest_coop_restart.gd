extends "res://tests/autotest_coop.gd"
## The leader starts the dungeon again from inside it (N38). Run with: bash tests/coop_test.sh restart
## The friend must get the real bosses and enemies, not the plain bodies that stand in for them.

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
		var old := 0
		for time in 3:
			if Net.is_host():
				await wait(3.0)
				Game.change_level(place, 0)
			var last := old
			check(await wait_until(func() -> bool: return Net.current_scene_path() == place and get_tree().current_scene.get_instance_id() != last and Net.local_player() != null, 60.0), "N8 in %s, time %d" % [place.get_file(), time + 1])
			old = get_tree().current_scene.get_instance_id()
			if not Net.is_host():
				await wait(2.0)
				_look(place, time + 1)
	if Net.is_host():
		await wait(3.0)
	await finish()


func _look(place: String, time: int) -> void:
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	var bosses := 0
	for b: Variant in run.bosses:
		if is_instance_valid(b) and (b as BossBase).model != null and (b as BossBase).is_inside_tree():
			bosses += 1
	var plain: Array[String] = []
	for e: EnemyBase in get_tree().get_nodes_in_group(&"enemies"):
		if e.model == null:
			plain.append(e.display_name)
	check(bosses == run.bosses.size(), "N38 %s, time %d: every boss is the real one (%d of %d)" % [place.get_file(), time, bosses, run.bosses.size()])
	check(plain.is_empty(), "N38 %s, time %d: no plain bodies %s" % [place.get_file(), time, plain])

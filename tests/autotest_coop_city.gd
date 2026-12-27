extends "res://tests/autotest_coop.gd"
## A party of five in the Salt Court (SC13, SC14, AP5, AP6, AP8): the leader picks a start, everyone is
## brought into every fight and sees the same thing, a beaten boss comes back on every screen, and the
## sea comes and goes for everyone. Run with: bash tests/coop_test.sh salt
## The host leads. Friends follow what they see, and each checks their own screen.

const SIZE := 5
## With --part=1/2 or 2/2 only some of them.
const VISITS: Array[StringName] = [&"senan", &"nine", &"morrigh", &"oran", &"brannoc", &"dahan", &"hrafnkel"]
## How long each fight goes on, in seconds.
const FIGHT := 8.0


func _ready() -> void:
	go.call_deferred()


func go() -> void:
	get_tree().create_timer(400.0).timeout.connect(func() -> void:
		print("  FAIL [%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	_role = "host" if Net.is_host() else Net.player_name
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return Net.roster.size() == SIZE, 60.0), "N2 everyone is in the party")
	if Net.is_host():
		await wait(2.0)
		var w := StartWindow.show_in(get_tree())
		check(w._size_picked == SIZE, "the window knows you are five")
		w.go(&"ship")
	else:
		check(StartWindow.show_in(get_tree()) == null, "only the leader picks the start")
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALT_COURT and Net.local_player() != null, 90.0), "N8 in the Salt Court")
	check(await wait_until(func() -> bool: return Party.members(get_tree()).size() == SIZE, 90.0), "N9 sees all five")
	print("start: ", _run().start["id"])
	print_packs()
	check(_near(_run().player.global_position, Vector3(0, 3, 302 + 42), 8.0), "arrived on the ship")
	if Net.is_host():
		check(await wait_until(_all_here, 60.0), "N29 everyone has loaded")
		await wait(3.0)
	var visits := VISITS.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg == "--part=1/2":
			visits = visits.slice(0, 3)
		elif arg == "--part=2/2":
			visits = visits.slice(3)
	for id in visits:
		if Net.is_host():
			await _lead(id)
		else:
			await _follow(id)
	if Net.is_host():
		await wait(4.0)
	elif visits.back() == &"hrafnkel":
		check(_run().end_time > 0.0, "N23 the run counts as cleared")
	await finish()


## The Nine take a while to start singing.
func _fight(id: StringName) -> float:
	return FIGHT * 3.0 if id == &"nine" else FIGHT


func _run() -> SaltCourtRun:
	return get_tree().get_first_node_in_group(&"dungeon_run") as SaltCourtRun


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return a.distance_to(b) < reach


func _friends() -> Array:
	return Party.members(get_tree()).filter(func(m: Player) -> bool: return m is RemotePlayer)


func _all_here() -> bool:
	return _friends().size() == SIZE - 1 and _friends().all(func(m: RemotePlayer) -> bool: return m._has_state)


# ---------------------------------------------------------------- the leader

func _lead(id: StringName) -> void:
	var run := _run()
	var b := run.by_id[id]
	run.go_to_boss(b)
	check(await wait_until(func() -> bool: return _friends().all(func(m: Player) -> bool: return _near(m.global_position, run.entries[id], 6.0)), 8.0), "%s: the whole party stands at the door %s" % [id, _friends().map(func(m: Player) -> Vector3: return (m.global_position - run.entries[id]).snapped(Vector3.ONE))])
	# The host walks in. The friends have run off, so the fight has to fetch them.
	await wait(6.0)
	run.player.global_position = b.arena_center.lerp(run.entries[id], 0.5) + Vector3(0, 0.3, 0)
	b.engage()
	var began := Time.get_ticks_msec()
	await wait(_fight(id))
	print("  %s: %.0f s of fight took %.1f s, %d enemies awake" % [id, _fight(id), (Time.get_ticks_msec() - began) / 1000.0, get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e.get(&"in_combat") == true).size()])
	check(b.is_engaged, "%s: still fighting" % id)
	check(_friends().all(func(m: Player) -> bool: return run.area_of.call(m.global_position) == run.area_of.call(run.player.global_position) or id == &"dahan"), "%s: everyone is in the room" % id)
	check(b.health < b.max_health, "%s: the friends' hits count (%d%%)" % [id, int(100.0 * b.health / b.max_health)])
	run.kill_boss(b)
	await wait(5.0)
	run.reset_boss(b)
	await wait(5.0)
	run.kill_boss(b)
	await wait(4.0)


# ---------------------------------------------------------------- a friend

func _follow(id: StringName) -> void:
	var run := _run()
	var b := run.by_id[id]
	var me := run.player
	check(await wait_until(func() -> bool: return _near(me.global_position, run.entries[id], 3.0), 40.0), "%s: brought to the door" % id)
	check(await wait_until(func() -> bool: return run.flooded == (id == &"dahan" or id == &"hrafnkel"), 3.0), "%s: the sea is %s" % [id, "in" if run.flooded else "out"])
	# Run off, as somebody always does.
	await wait(3.5)
	if _role == "Friend1":
		me.global_position = Vector3(0, 0.3, 150 + 42)
	check(await wait_until(func() -> bool: return b.is_engaged, 20.0), "%s: the fight starts here too" % id)
	var until := Time.get_ticks_msec() + int((_fight(id) - 3.0) * 1000.0)
	var seen: Dictionary = {}
	while Time.get_ticks_msec() < until and b.is_engaged:
		_hit_something(b, me)
		_look(id, b, seen)
		await wait(0.2)
	if not b.is_engaged:
		print("  %s: the fight stopped %.1f s early here, dead %s, party %s" % [id, (until - Time.get_ticks_msec()) / 1000.0, b.is_dead, Party.members(get_tree()).map(func(m: Player) -> int: return int(m.health))])
	check(run.area_of.call(me.global_position) == _room_of(b) or id == &"dahan", "%s: in the room (%s)" % [id, run.area_of.call(me.global_position)])
	if id == &"dahan":
		check(b.visible and run.sea_height.call() > -12.5, "dahan: the sea is up (%.1f)" % float(run.sea_height.call()))
	if id == &"senan":
		check(seen.has("wet") and seen.has("dry"), "senan: one half is wet and one is dry %s" % [seen.keys()])
		check(seen.has("turned"), "senan: two friends turn a wheel together, and everyone sees it")
	if id == &"nine":
		check(seen.has("song"), "nine: hears a song")
		check(seen.has("sung to"), "nine: and the song works on them")
	var since := Time.get_ticks_msec()
	check(await wait_until(func() -> bool: return b.is_dead, 20.0), "%s: sees it beaten" % id)
	print("  %s: after %.1f s" % [id, (Time.get_ticks_msec() - since) / 1000.0])
	check(await wait_until(func() -> bool: return not b.is_dead and b.visible and b.can_process() and b.health > b.max_health * 0.5, 15.0), "%s: and back again" % id)
	if id == &"nine":
		await wait(1.0)
		check((b as TheNine).alive().size() == (b as TheNine).singers.size(), "nine: every singer stands again")
	check(await wait_until(func() -> bool: return b.is_dead, 20.0), "%s: and beaten once more" % id)


func _room_of(b: BossBase) -> String:
	for s in _run().sections:
		if s["boss"] == b:
			return s["name"]
	return ""


func _hit_something(b: BossBase, me: Player) -> void:
	var target: EnemyBase = b
	if b is TheNine:
		var up := (b as TheNine).alive()
		target = up[randi() % up.size()] if not up.is_empty() else null
	if target != null:
		me.combat.deal_damage(target, 50.0, &"physical", null, "Coop test hit")


func _look(id: StringName, b: BossBase, seen: Dictionary) -> void:
	if id == &"senan":
		for h in (b as Senan).halves:
			seen["wet" if h.is_wet else "dry"] = true
			if h.turned > 0.3:
				seen["turned"] = true
		var half: SluiceHalf = (b as Senan).halves[0]
		if _role == "Friend2":
			_run().player.global_position = half.plate_place() + Vector3(0, 0.2, 0)
		elif _role == "Friend3":
			_run().player.global_position = half.wheel_place() + Vector3(0, 0.2, 0)
	elif id == &"nine":
		if not (b as TheNine).singing().is_empty():
			seen["song"] = true
		var auras := _run().player.auras
		if auras.has(&"sleepy") or auras.has(&"charmed") or auras.has(&"shriek") or auras.has(&"stunned"):
			seen["sung to"] = true

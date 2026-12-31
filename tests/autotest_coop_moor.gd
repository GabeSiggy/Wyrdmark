extends Node
## Co-op check for Cairnmoor (zone spec Z9, Z16): a friend sees the host's event and gets a reward.
## Run both at once with:  bash tests/coop_test.sh moor
## Each copy checks its side and exits 0 if every check passed.

var _failures: int = 0
var _role: String = ""


func check(cond: bool, what: String) -> void:
	print("  %s [%s] %s" % ["ok  " if cond else "FAIL", _role, what])
	if not cond:
		_failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Waits until cond.call() is true or `seconds` pass. Returns whether it came true.
func wait_until(cond: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if cond.call():
			return true
		await get_tree().process_frame
		left -= get_process_delta_time()
	return cond.call()


func _ready() -> void:
	go.call_deferred()


func finish() -> void:
	print("[%s] %d failed" % [_role, _failures])
	await wait(0.5)
	await Net.leave_party(false)
	get_tree().quit(1 if _failures > 0 else 0)


func go() -> void:
	# Safety net: never hang a test run.
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("[%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	if Net.is_host():
		_role = "host"
		await run_host()
	else:
		_role = "friend"
		await run_friend()
	await finish()


func zone() -> ZoneDirector:
	return get_tree().get_first_node_in_group(&"zone_director") as ZoneDirector


func in_moor() -> bool:
	return Net.current_scene_path() == Game.CAIRNMOOR and Net.local_player() != null and zone() != null


func run_host() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() >= 2, 20.0), "N2 a friend joined")
	await wait(1.0)
	Game.go_to_zone()
	check(await wait_until(in_moor, 10.0), "Z1 the host loaded Cairnmoor")
	await wait(3.0)
	var site: EventSite = zone().sites[&"shieling"]
	Net.local_player().global_position = Vector3(4, 0.3, 6)
	zone().start_event(&"shieling_raid")
	check(await wait_until(func() -> bool: return site.participants().size() == 2, 10.0), "Z9 both players take part")
	await wait(4.0)
	zone().weather.skip()
	var guard := 0.0
	while site.is_busy() and guard < 40.0:
		for e in site.enemies:
			if is_instance_valid(e) and not e.is_dead:
				e.take_hit(HitInfo.make(999999.0, &"physical", &"autotest", "Autotest", Net.local_player()))
		await wait(0.25)
		guard += 0.25
	check(site.logic.succeeded(), "Z11 the raid was beaten")
	check(site.logic.scores.size() == 2, "Z16 both players have a score")
	await wait_until(func() -> bool: return Net.roster.size() < 2, 20.0)


func run_friend() -> void:
	check(await wait_until(in_moor, 30.0), "Z1 the friend followed the host to Cairnmoor")
	if zone() == null:
		return
	var p := Net.local_player()
	var ended: Array[ZoneEventLogic] = []
	zone().event_finished.connect(func(l: ZoneEventLogic) -> void: ended.append(l))
	# Counted before the event starts: the host can finish it while we wait for the weather below.
	var dust := Game.bag.count_of("Rune Dust")
	p.global_position = Vector3(-5, 0.3, 0)
	var site: EventSite = zone().sites[&"shieling"]
	check(await wait_until(site.is_busy, 15.0), "Z9 the friend sees the host's event")
	check(await wait_until(func() -> bool: return get_tree().get_nodes_in_group(&"enemies").any(func(e: Node) -> bool: return e is EnemyBase and (e as EnemyBase).is_puppet() and (e as EnemyBase).display_name.contains("Ebbwalker")), 10.0), "Z11 the friend sees the raiders")
	check(await wait_until(func() -> bool: return zone().weather.is_squall(), 12.0), "Z5 the friend gets the host's weather")
	check(await wait_until(func() -> bool: return not ended.is_empty(), 45.0), "Z9 the friend sees the event end")
	if not ended.is_empty():
		check(ended[0].succeeded() and ended[0].scores.has(Net.local_peer_id()), "Z16 the friend's score counted")
	check(Game.bag.count_of("Rune Dust") > dust, "Z16 the friend got their own reward")
	check(await wait_until((zone().sites[&"wreck_point"] as EventSite).is_busy, 5.0), "Z10 the friend sees the follow-up event")

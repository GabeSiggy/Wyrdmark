extends Node
## Online co-op check for a full party (spec N3, N4, N8 and dungeon spec D40, D43): a host, four
## friends and a sixth player who must be refused. Run with tests/coop_test.sh full.

var _failures: int = 0
var _role: String = ""


func check(cond: bool, what: String) -> void:
	print("  %s [%s] %s" % ["ok  " if cond else "FAIL", _role, what])
	if not cond:
		_failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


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


func go() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("[%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	var sixth := "--sixth" in OS.get_cmdline_user_args()
	if Net.is_host():
		_role = "host"
		check(await wait_until(func() -> bool: return Net.roster.size() >= 5, 20.0), "N2 four friends joined")
		check(Game.party_size == 5, "N3 party size is 5")
		await wait(6.0)
		check(Net.roster.size() == 5, "N4 a sixth player was turned away")
		Game.go_to_dungeon(0)
		await wait(4.0)
		print("[host] enemies in the dungeon: ", Net.registry.size())
		_check_start()
		# Open the first gate and let the friends hear about it.
		await wait(3.0)
		for id: String in _run().gates:
			for sw in (_run().gates[id] as RouteGate).switches:
				for g in sw.guards:
					g.skip()
				sw.finish()
		await wait_until(func() -> bool: return Net.roster.size() < 2, 20.0)
	elif sixth:
		_role = "sixth"
		check(await wait_until(func() -> bool: return Net.status_text.contains("full"), 15.0), "N4 told the party is full")
	else:
		_role = "friend"
		check(await wait_until(func() -> bool: return Net.roster.size() >= 5, 20.0), "N2 in a party of 5")
		check(Game.party_size == 5, "N3 party size is 5")
		check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 20.0), "N8 followed the host into the dungeon")
		await wait(1.0)
		print("[%s] enemies in the dungeon: %d" % [_role, Net.registry.size()])
		check(Party.members(get_tree()).size() == 5, "N9 sees all five party members")
		_check_start()
		check(await wait_until(func() -> bool: return _run().gates.values().all(func(g: RouteGate) -> bool: return g.is_open), 15.0), "D43 the gates the host opened are open here too")
	print("[%s] %d failed" % [_role, _failures])
	await wait(0.5)
	await Net.leave_party(false)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> DungeonRun:
	return get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun


## Everyone must land in the same start, one made for five, each on their own spot.
func _check_start() -> void:
	var start := _run().start
	print("start: %s" % start["id"])
	check(int(start["min_party"]) == 5, "D40 a party of 5 starts at %s" % start["name"])
	var crowded := false
	var all := Party.members(get_tree())
	for a in all:
		for b in all:
			crowded = crowded or (a != b and a.global_position.distance_to(b.global_position) < 1.0)
	for m in all:
		check(m.global_position.distance_to(_run().player.global_position) < 15.0, "N8 %s stands at the start" % m.name)
	check(not crowded, "N8 nobody stands inside anybody else")

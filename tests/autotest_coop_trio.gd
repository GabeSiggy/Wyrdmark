extends Node
## Online co-op check for a full party (spec N3, N4, N8): a host, two friends and a fourth
## player who must be refused. Run with tests/coop_test.sh trio.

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
	var fourth := "--fourth" in OS.get_cmdline_user_args()
	if Net.is_host():
		_role = "host"
		check(await wait_until(func() -> bool: return Net.roster.size() >= 3, 20.0), "N2 two friends joined")
		check(Game.party_size == 3, "N3 party size is 3")
		await wait(6.0)
		check(Net.roster.size() == 3, "N4 a fourth player was turned away")
		Game.go_to_dungeon(&"normal")
		await wait(4.0)
		print("[host] enemies in the dungeon: ", Net.registry.size())
		await wait_until(func() -> bool: return Net.roster.size() < 2, 20.0)
	elif fourth:
		_role = "fourth"
		check(await wait_until(func() -> bool: return Net.status_text.contains("full"), 15.0), "N4 told the party is full")
	else:
		_role = "friend"
		check(await wait_until(func() -> bool: return Net.roster.size() >= 3, 20.0), "N2 in a party of 3")
		check(Game.party_size == 3, "N3 party size is 3")
		check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 20.0), "N8 followed the host into the dungeon")
		await wait(1.0)
		print("[%s] enemies in the dungeon: %d" % [_role, Net.registry.size()])
		check(Party.members(get_tree()).size() == 3, "N9 sees all three party members")
	print("[%s] %d failed" % [_role, _failures])
	await wait(0.5)
	Net.leave(false)
	get_tree().quit(1 if _failures > 0 else 0)

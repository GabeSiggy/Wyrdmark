extends "res://tests/autotest_coop.gd"
## Slow loading screens (N30). Run with: bash tests/coop_test.sh slow
## The friend freezes for 35 seconds while Saltgrave loads, as on a slow disk, and may not be dropped
## for being silent. The host doesn't freeze: that would make its network more patient and hide the bug.

const FREEZE_MS := 35000


func _load_slowly(node: Node) -> void:
	if node.scene_file_path == Game.SALTGRAVE:
		get_tree().node_added.disconnect(_load_slowly)
		OS.delay_msec(FREEZE_MS)


func go() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		print("[%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	_role = "host" if Net.is_host() else "friend"
	if Net.is_host():
		if get_tree().node_added.is_connected(_load_slowly):
			get_tree().node_added.disconnect(_load_slowly)
	check(await wait_until(func() -> bool: return Net.roster.size() == 2, 20.0), "N2 the party is together")
	# The network measures how fast the other side answers, and is least patient on a quick line.
	await wait(6.0)
	if Net.is_host():
		Game.go_to_dungeon(0)
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 60.0), "N8 in the dungeon")
	await wait_until(func() -> bool: return Net.roster.size() < 2 or _sees_the_other(), 60.0)
	check(Net.roster.size() == 2 and _sees_the_other(), "N30 still together after slow loading screens")
	await wait(3.0)
	await finish()


func _sees_the_other() -> bool:
	for id: int in Net.roster:
		if id != Net.local_peer_id():
			var rp := Net.remote_player(id)
			return rp != null and rp._has_state
	return false

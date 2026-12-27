extends "res://tests/autotest_coop.gd"
## "Exit to hub" in a party (settings spec S26). Run with: bash tests/coop_test.sh exit
## First the friend exits from the dungeon and only they leave. Then they join again and the leader
## exits, which brings both to Runewick. Last, the leader quits the game in the dungeon (N7).


func in_scene(path: String) -> bool:
	return Net.current_scene_path() == path and Net.local_player() != null


## The difficulty in the name of the old barrow's portal (hub-town H29).
func portal_says(text: String) -> bool:
	var stone := get_tree().get_first_node_in_group(&"mark_stones") as MarkStone
	return stone != null and stone.with_normal and stone.portal.title.contains(text)


## Opens the menu and clicks Exit to hub twice, checking that the first click only warned.
func click_exit() -> void:
	var before := Net.current_scene_path()
	Settings.open_menu()
	Settings.menu._hub_button.pressed.emit()
	await wait(0.3)
	check(Net.current_scene_path() == before and Settings.menu._hub_confirming, "S25 the first click only warns")
	Settings.menu._hub_button.pressed.emit()


func go() -> void:
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("[%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	if Net.is_host():
		_role = "host"
		await go_host()
	else:
		_role = "friend"
		await go_friend()
	await finish()


func go_host() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() == 2, 20.0), "the friend joined")
	await wait(1.0)
	Game.go_to_dungeon(0)
	check(await wait_until(func() -> bool: return Net.roster.size() == 1, 20.0), "S26 the friend left the party")
	check(in_scene(Game.SALTGRAVE) and Net.is_host(), "S26 the leader stays in the dungeon and still hosts")
	Game.go_to_training_yard()
	check(await wait_until(func() -> bool: return Net.roster.size() == 2, 20.0), "the friend joined again")
	await wait(2.0)
	Game.unlocked_marks[&"saltgrave"] = 7
	Game.pick_difficulty(6)
	await click_exit()
	check(await wait_until(func() -> bool: return in_scene(Game.RUNEWICK), 10.0), "S26 the leader is in Runewick")
	await wait(3.0)
	(get_tree().get_first_node_in_group(&"mark_stones") as MarkStone).interact(Net.local_player())
	check(Game.picked_mark == 7, "H27 the leader picks Mark 7")
	await wait(2.0)
	check(Net.roster.size() == 2, "S26 the party is still together")
	Game.go_to_dungeon(0)
	check(await wait_until(func() -> bool: return in_scene(Game.SALTGRAVE), 20.0), "the leader is in the dungeon again")
	await wait(6.0)
	check(Net.roster.size() == 2, "the friend came along")


func go_friend() -> void:
	check(await wait_until(func() -> bool: return in_scene(Game.SALTGRAVE), 30.0), "in the dungeon with the leader")
	await wait(1.0)
	await click_exit()
	check(await wait_until(func() -> bool: return in_scene(Game.RUNEWICK), 10.0), "S26 the friend is in Runewick")
	check(not Net.is_online() and Game.party_size == 1, "S26 the friend is on their own")
	await wait(2.0)
	Net.join("127.0.0.1")
	check(await wait_until(func() -> bool: return in_scene(Game.TRAINING_YARD), 20.0), "back in the party in the yard")
	check(await wait_until(func() -> bool: return in_scene(Game.RUNEWICK), 20.0), "S26 the leader's exit brought the friend to Runewick")
	check(Net.is_client(), "S26 the friend is still in the party")
	check(await wait_until(func() -> bool: return portal_says("Mark 6"), 3.0), "H29 a friend who arrives sees the leader's Mark 6 on the portal")
	check(await wait_until(func() -> bool: return portal_says("Mark 7"), 6.0), "H29 the portal changes for the friend too when the leader picks Mark 7")
	var own := Game.picked_mark
	(get_tree().get_first_node_in_group(&"mark_stones") as MarkStone).interact(Net.local_player())
	check(Game.picked_mark == own and portal_says("Mark 7"), "H29 a friend can't change the difficulty")
	check(await wait_until(func() -> bool: return in_scene(Game.SALTGRAVE), 30.0), "in the dungeon with the leader again")
	check(await wait_until(func() -> bool: return not Net.is_online(), 30.0), "N7 the leader quit the game")
	check(await wait_until(func() -> bool: return in_scene(Game.RUNEWICK), 10.0), "N7 the friend is back in town, not stuck in the dungeon")
	check(Game.party_size == 1, "N7 the friend is on their own")

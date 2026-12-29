extends "res://tests/autotest_dungeon.gd"
## A whole Saltgrave run with a full party: a host and four friends on one machine, each a copy of
## the game with its own class, all fighting. At the end the host quits inside the dungeon (N7).
## Takes several minutes, so it isn't part of check.sh. Run with: bash tests/coop_test.sh run
## Everyone has god mode on: this checks that the run works for all five, not that it is balanced.

const FRIENDS := 4

var _role: String = ""


func _ready() -> void:
	Game.debug_god_mode = true
	go.call_deferred()


func check(ok: bool, what: String) -> void:
	super.check(ok, "[%s] %s" % [_role, what])


func wait_until(cond: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func in_scene(path: String) -> bool:
	return Net.current_scene_path() == path and Net.local_player() != null


func go() -> void:
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		print("  FAIL [%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	_role = "host" if Net.is_host() else Net.player_name
	check(await wait_until(func() -> bool: return Net.roster.size() == FRIENDS + 1, 40.0), "N2 everyone is in the party")
	if Net.is_host():
		await wait(2.0)
		Game.go_to_dungeon(0)
	check(await wait_until(func() -> bool: return in_scene(Game.SALTGRAVE), 90.0), "N8 in the dungeon")
	# These bots never pick up Morrigh's glyphs, so she heals a lot: hit hard enough to win anyway.
	Game.debug_damage_multiplier = 12.0
	if Net.is_host():
		check(await wait_until(func() -> bool: return Party.members(get_tree()).size() == FRIENDS + 1, 60.0), "N9 sees everyone")
		await wait(8.0)
		await run()
	else:
		await follow()


## A party of five starts in its own cove, so go to wherever this run's first packs stand.
func clear_cove() -> void:
	for pack: Pack in dungeon().sections[0]["packs"]:
		if not pack.is_cleared:
			player().global_position = pack.global_position + Vector3(0, 0.5, 8)
			await wait(0.5)
			await clear_enemies_near(pack.global_position, 35.0, 60.0)


## The host has walked through the whole dungeon and quits without a word.
func finish_run() -> void:
	await check_real_party()
	await wait(8.0)
	print("[host] %d failed" % failures)
	await Net.leave_party(false)
	get_tree().quit(1 if failures > 0 else 0)


## RS1, RS5, RS8: the results screen lists the five real players, each with their own numbers.
func check_real_party() -> void:
	var r := RunResults.last
	check(dungeon().hud.results_screen.visible, "RS1 the results screen opens")
	check(r != null and r.players.size() == FRIENDS + 1, "RS8 all five players are listed")
	check(await wait_until(func() -> bool: return not r.waiting(), 20.0), "RS8 everyone's numbers arrived")
	check(r.awards().all(func(a: Array) -> bool: return not a.is_empty()), "RS5 everyone has an award")


## A friend: stay near the host and hit whatever is there, until the host is gone.
func follow() -> void:
	var d := dungeon()
	var dead: Array[bool] = [false, false, false]
	var loot := 0
	var cleared := false
	while Net.is_online():
		var p := Net.local_player()
		var host := Net.remote_player(1)
		if p != null and host != null and is_instance_valid(d) and d.is_inside_tree():
			for i in 3:
				dead[i] = dead[i] or d.bosses[i].is_dead
			loot = maxi(loot, d.run_loot.size())
			cleared = cleared or d.end_time > 0.0
			if p.global_position.distance_to(host.global_position) > 12.0:
				p.global_position = host.global_position + Vector3(randf_range(-2, 2), 0.5, randf_range(1, 3))
			var target := choose_target(alive_enemies().filter(func(e: EnemyBase) -> bool:
				return e.global_position.distance_to(p.global_position) < 25.0))
			if target != null:
				fight_step(target)
		await wait(0.1)
	check(dead == [true, true, true], "N22 saw all three bosses die %s" % [dead])
	check(loot > 0, "N22 got their own loot (%d)" % loot)
	check(cleared, "N23 the run counts as cleared for them too")
	check(await wait_until(func() -> bool: return in_scene(Game.RUNEWICK), 60.0), "N7 back in town after the host quit")
	print("[%s] %d failed" % [_role, failures])
	get_tree().quit(1 if failures > 0 else 0)

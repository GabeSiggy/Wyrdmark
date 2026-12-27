extends "res://tests/autotest_coop_boss.gd"
## Wispmire Hollow between two real copies of the game: the dark, the pools, the wisps, the curses,
## the bargains and the copies the host makes must be right on the friend's own screen, and what the
## friend does must count on the host (Wispmire spec W7 to W16). Run with tests/coop_test.sh bog.


func friend_here() -> RemotePlayer:
	for m in Party.members(get_tree()):
		if m is RemotePlayer and (m as RemotePlayer)._has_state:
			return m
	return null


func changelings() -> Array[Changeling]:
	var out: Array[Changeling] = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if n is Changeling and not (n as Changeling).is_dead and (n as Changeling).data.id == &"changeling_twin":
			out.append(n)
	return out


func run_host() -> void:
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return Net.roster.size() >= 2, 20.0), "N2 a friend joined")
	await wait(0.5)
	Game.change_level(Game.WISPMIRE, 0)
	await wait_until(func() -> bool: return Net.current_scene_path() == Game.WISPMIRE and Net.local_player() != null, 10.0)
	print_packs()
	check(await wait_until(func() -> bool: return friend_here() != null, 15.0), "N9 the friend is here")
	var pal := friend_here()
	await wait(1.0)
	check(Net.bar_of(pal).size() > 4 and Net._bars.has(pal.peer_id), "W13 the host knows the friend's bar")
	for s in _run().sections:
		for pk: Pack in s["packs"]:
			pk.skip()
	# Old Lanthorn hides; the friend finds a false light.
	var l := _run().bosses[0] as Lanthorn
	await stage(l, Vector3(3, 0.3, 14))
	l.timers[&"snuff"] = 0.0
	check(await wait_until(func() -> bool: return l.mode == Lanthorn.Mode.HIDING, 9.0), "W8 he hides")
	check(await wait_until(func() -> bool: return l._falses.size() < 2, 6.0), "W8 the friend popped a false light")
	check(await wait_until(func() -> bool: return pal.auras.has(&"dazzled"), 2.0), "W8 and is Dazzled")
	await wait(1.0)
	l._leash_left = 0.01
	await wait(1.0)
	l.health = l.max_health * 0.2
	hold(l)
	await wait(3.0)
	l.skip_boss()
	# The Lost Wake: the friend starts it.
	var wake := get_tree().current_scene.find_children("*", "LostWake", true, false)[0] as LostWake
	check(await wait_until(func() -> bool: return wake.state == LostWake.State.RUNNING, 8.0), "W16 the friend started the wake")
	wake.followed = 29.0
	for i in wake._true.size():
		wake._tuning.wake_follow_radius = 40.0
	Net.local_player().global_position = wake.global_position + Vector3(0, 0.3, 3)
	check(await wait_until(func() -> bool: return wake.state == LostWake.State.WON, 5.0), "W16 and we finished it")
	await wait(1.0)
	# Fiachra's three curses, all on the friend.
	var k := _run().bosses[1] as Fiachra
	await stage(k, Vector3(-3, 0.3, 14))
	k.set_physics_process(false)
	await wait(1.0)
	for id in Threefold.ALL:
		k._curse(pal, id)
	check(await wait_until(func() -> bool: return pal.auras.has(Threefold.DROWNING), 2.0), "W10 the friend is marked")
	check(await wait_until(func() -> bool: return not pal.auras.has(Threefold.DROWNING), 4.0), "W10 the friend left the pool")
	check(await wait_until(func() -> bool: return not pal.auras.has(Threefold.BLOW), 4.0), "W10 the friend's shield took the Blow")
	hit_cord(k)
	check(await wait_until(func() -> bool: return not pal.auras.has(Threefold.CORD), 3.0), "W10 I cut the friend's Cord")
	await wait(1.0)
	k.skip_boss()
	# Síofra
	var q := _run().bosses[2] as Siofra
	await stage(q, Vector3(0, 0.3, 12))
	await wait(1.0)
	q.timers[&"bargain"] = 0.0
	check(await wait_until(func() -> bool: return pal.auras.has(&"fair_bargain"), 5.0), "W12 the friend took the bargain")
	q.timers[&"glamour_step"] = 0.0
	await wait(2.0)
	q.health = q.max_health * 0.6
	await wait(0.3)
	hold(q)
	q._spawn_twins()
	check(changelings().size() == 2, "W13 two Changelings")
	check(await wait_until(func() -> bool: return pal.auras.has(&"wisp_lantern"), 6.0), "W2 the friend carries a lantern")
	await wait(1.5)
	for c in changelings():
		c.queue_free()
	q.health = q.max_health * 0.2
	await wait(0.3)
	hold(q)
	q._bursts_left = 1
	q._cast_burst()
	check(await wait_until(func() -> bool: return not q.is_casting(), 2.8) and q.auras.has(&"locked_out"), "the friend interrupted Name Burst")
	await wait(1.0)
	q.health = 1.0
	Net.local_player().combat.deal_damage(q, 5000.0, &"lightning", null, "Coop test finisher")
	check(q.is_dead, "Síofra dies")
	await wait_until(func() -> bool: return Net.roster.size() < 2, 20.0)


func hit_cord(k: Fiachra) -> void:
	for cord: EnemyBase in k._cords.keys():
		cord.take_hit(HitInfo.make(100.0, &"physical", &"", "Test", Net.local_player()))


func run_friend() -> void:
	check(await wait_until(func() -> bool: return Net.is_client() and Net.roster.size() >= 2, 20.0), "N2 joined the host")
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.WISPMIRE and Net.local_player() != null, 20.0), "N8 followed the host into Wispmire")
	print_packs()
	Game.debug_god_mode = true
	var p := Net.local_player()
	var bog := BogController.active(get_tree())
	# Old Lanthorn
	var l := _run().bosses[0] as Lanthorn
	await wait(2.0)
	p.global_position = l.arena_center + Vector3(-4, 0.3, 14)
	check(await wait_until(func() -> bool: return l.auras.has(&"snuffed") and not l.model.visible, 12.0), "W8 he vanishes on my screen too")
	check(await wait_until(func() -> bool: return is_equal_approx(bog.sight_cap, 5.0), 2.0), "W8 and my sight drops")
	var lights := func() -> Array:
		return get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return e is BogEnemy and (e as BogEnemy).data.id == &"false_lantern" and not (e as BogEnemy).is_dead)
	check(await wait_until(func() -> bool: return lights.call().size() == 2, 9.0), "W8 I see two false lights")
	await wait(0.4)
	var fake := lights.call()[0] as BogEnemy
	check(fake.display_name == l.display_name and is_equal_approx(fake.max_health, l.max_health) and l.model.visible, "W8 with his name and health")
	p.global_position = fake.global_position + Vector3(0, 0.3, 2)
	await wait(0.4)
	p.combat.deal_damage(fake, 100.0, &"lightning", null, "Coop test bolt")
	check(await wait_until(func() -> bool: return p.auras.has(&"dazzled"), 2.0), "W8 hitting it Dazzles me")
	check(await wait_until(func() -> bool: return not l.lamps[0].active and bog.ground_at(Vector3(9, 0, -70)) == BogRules.Ground.PEAT, 8.0), "N27 a stone sinks here too")
	check(await wait_until(func() -> bool: return not l.visible or l.is_dead, 8.0), "Old Lanthorn is gone here too")
	check(await wait_until(func() -> bool: return bog.sight_cap == INF and l.lamps[0].active, 3.0), "and the ring is light again")
	# The Lost Wake
	var wake := get_tree().current_scene.find_children("*", "LostWake", true, false)[0] as LostWake
	p.global_position = wake.global_position + Vector3(0, 0.3, 3)
	await wait(0.8)
	wake.use(p)
	check(await wait_until(func() -> bool: return wake.state == LostWake.State.RUNNING and wake._true[0].visible, 4.0), "W16 the wisps rise on my screen")
	check(await wait_until(func() -> bool: return p.auras.has(&"lanternlight"), 8.0), "W16 I get Lanternlight")
	# Fiachra
	var k := _run().bosses[1] as Fiachra
	p.global_position = k.arena_center + Vector3(-10, 0.3, 14)
	check(await wait_until(func() -> bool: return p.auras.has(Threefold.DROWNING) and bog.ground_at(p.global_position) == BogRules.Ground.POOL, 8.0), "W10 a pool opens under me")
	await wait(0.6)
	p.global_position += Vector3(0, 0, 6)
	check(await wait_until(func() -> bool: return not p.auras.has(Threefold.DROWNING), 1.0), "W10 I'm out of it")
	p.auras.apply(&"rune_shield", 5.0, 500.0)
	check(await wait_until(func() -> bool: return not p.auras.has(Threefold.BLOW), 1.0), "W10 my shield takes the Blow")
	check(await wait_until(func() -> bool: return not p.auras.has(Threefold.CORD), 4.0), "W10 a friend cuts my Cord")
	# Síofra
	var q := _run().bosses[2] as Siofra
	check(await wait_until(func() -> bool: return not k.visible, 5.0), "Fiachra is gone here too")
	p.global_position = q.arena_center + Vector3(4, 0.3, 12)
	check(await wait_until(func() -> bool: return p.auras.has(HollowSpells.OFFER), 8.0), "W12 she offers me a bargain")
	(p.get_node("HollowSpells") as HollowSpells).accept()
	check(p.auras.has(&"fair_bargain") and p.auras.has(&"bargain_lock_a"), "W12 I take it")
	check(await wait_until(func() -> bool: return is_equal_approx(bog.sight_cap, 8.0), 8.0), "phase 2 is dark here too")
	check(await wait_until(func() -> bool: return changelings().size() == 2, 3.0), "W13 I see two Changelings")
	check(await wait_until(func() -> bool:
		var worn := changelings().map(func(c: Changeling) -> Player: return c._disguise.worn())
		return p in worn and worn.any(func(w: Player) -> bool: return w is RemotePlayer), 3.0), "W13 one wears my shape, one my friend's")
	var lanterns := func() -> Array[Node]: return get_tree().current_scene.find_children("*", "WispLantern", true, false)
	check(await wait_until(func() -> bool: return not lanterns.call().is_empty(), 3.0), "N27 I see the wisp lantern")
	p.global_position = (lanterns.call()[0] as Node3D).global_position + Vector3(0, 0.3, 0)
	check(await wait_until(func() -> bool: return p.auras.has(&"wisp_lantern") and bog.sight_of(p) == INF, 3.0), "W2 it lights my way")
	check(await wait_until(func() -> bool: return bog.fog_lifted and bog.all_stone, 6.0), "W14 the fog lifts here too")
	check(await wait_until(func() -> bool: return q.cast_name == Siofra.NAME_BURST, 3.0), "I see Name Burst")
	check(q.interrupt(), "and I can interrupt it")
	check(await wait_until(func() -> bool: return q.is_dead, 8.0), "Síofra dies on my screen")
	check(await wait_until(func() -> bool: return _run().end_time > 0.0, 3.0), "and the run is over")

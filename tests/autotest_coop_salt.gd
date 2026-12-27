extends "res://tests/autotest_coop.gd"
## Oran's and Dahan's fights between two real copies of the game (salt-court, new-bosses.md): what the
## host's boss does must reach the friend's own character, and what the friend does must count on the host.
## Run with tests/coop_test.sh oran (or dahan).

const TRIAL := "res://scenes/salt_court_trial.tscn"


func _oran_is_on() -> bool:
	return "--room=oran" in OS.get_cmdline_user_args()


func _boss() -> BossBase:
	return (get_tree().current_scene.get(&"room") as BossRoom).boss


func _room() -> BossRoom:
	return get_tree().current_scene.get(&"room")


func _hold(b: BossBase) -> void:
	for k: StringName in b.timers.keys():
		b.timers[k] = 9999.0


func _arrive() -> bool:
	return await wait_until(func() -> bool: return Net.current_scene_path() == TRIAL and Net.local_player() != null and _room() != null and _boss() != null, 20.0)


func run_host() -> void:
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return Net.roster.size() >= 2, 20.0), "N2 a friend joined")
	await wait(0.5)
	Game.change_level(TRIAL)
	await _arrive()
	check(await wait_until(func() -> bool:
		return Party.members(get_tree()).any(func(m: Player) -> bool: return m is RemotePlayer and (m as RemotePlayer)._has_state), 15.0), "N9 the friend is here")
	var pal: RemotePlayer = null
	for m in Party.members(get_tree()):
		if m is RemotePlayer:
			pal = m
	await wait(1.0)
	_boss().engage()
	await wait(0.3)
	_hold(_boss())
	if _oran_is_on():
		await _host_oran(_boss() as Oran, pal)
	else:
		await _host_dahan(_boss() as Dahan, pal)
	await wait_until(func() -> bool: return Net.roster.size() < 2, 25.0)


func run_friend() -> void:
	check(await wait_until(func() -> bool: return Net.is_client() and Net.roster.size() >= 2, 20.0), "N2 joined the host")
	check(await _arrive(), "N8 followed the host into the room")
	var p := Net.local_player()
	# What you see on screen, in order.
	var lines: Array[String] = []
	Game.announced.connect(func(text: String, _c: Color) -> void: lines.append(text))
	Game.log_line.connect(func(text: String) -> void: lines.append(text))
	var said := func(what: String) -> bool: return lines.any(func(l: String) -> bool: return l.contains(what))
	if _oran_is_on():
		await _friend_oran(_boss() as Oran, p, said)
	else:
		await _friend_dahan(_boss() as Dahan, p, said)


# ---------------------------------------------------------------- Oran

func _host_oran(o: Oran, pal: RemotePlayer) -> void:
	o._ring_bell()
	check(await wait_until(func() -> bool: return o.weights >= 1, 10.0), "the friend's hit on a townsperson puts a weight on the scales")
	o._debtor = pal
	o.toll_left = o.f("toll_seconds")
	check(await wait_until(func() -> bool: return o._debtor == null, 10.0), "the friend's toll ends")
	check(not get_tree().get_nodes_in_group(&"enemies").any(func(e: EnemyBase) -> bool: return e is Enemy and (e as Enemy).data == Oran.BAILIFF), "because they paid, so no bailiff comes")
	o._send_collector()
	await wait(3.0)


func _friend_oran(o: Oran, p: Player, said: Callable) -> void:
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return o.folk.any(func(t: Townsfolk) -> bool: return t.is_turned()), 10.0), "the friend sees who turned")
	check(said.call("All debts due"), "and reads the warning")
	p.combat.deal_damage(o.folk.filter(func(t: Townsfolk) -> bool: return not t.is_turned())[0], 100.0, &"physical", null, "Coop test hit")
	check(await wait_until(func() -> bool: return o.weights >= 1, 5.0), "the scales tip on the friend's screen")
	Game.debug_god_mode = false
	p.health = p.max_health
	check(await wait_until(func() -> bool: return o.toll_left > 0.0, 5.0), "the plate glows on the friend's screen")
	p.global_position = _room().to_global((_room() as OranRoom).plate + Vector3(0, 0.2, 0))
	check(await wait_until(func() -> bool: return said.call("The toll costs you"), 6.0), "the friend pays with their own health")
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return not o.walks.is_empty(), 6.0), "the collector's path lights up for the friend")


# ---------------------------------------------------------------- Dahan

func _host_dahan(d: Dahan, pal: RemotePlayer) -> void:
	check(d.ropes == int(d.f("ropes")), "the Raftman has %d ropes" % d.ropes)
	Net.local_player().global_position = _room().to_global(DahanRoom.DECKS[0] + Vector3(-5, 0.2, -4))
	await wait_until(func() -> bool: return pal.global_position.distance_to(_room().to_global(DahanRoom.DECKS[0] + Vector3(6, 0.2, 3))) < 1.5, 10.0)
	d.swell_way = Vector3.RIGHT
	d.swell_left = d.f("swell_warning")
	var had := d.ropes
	check(await wait_until(func() -> bool: return pal.is_dead, 25.0), "the friend drowns")
	check(await wait_until(func() -> bool: return d.ropes == had - 1, 5.0), "the Raftman spends a rope")
	check(d.is_engaged, "the fight goes on")
	check(await wait_until(func() -> bool: return not pal.is_dead, 6.0), "the friend is pulled out")
	await wait(1.0)
	d._leap()
	await wait(4.0)


func _friend_dahan(d: Dahan, p: Player, said: Callable) -> void:
	p.health = p.max_health
	p.global_position = _room().to_global(DahanRoom.DECKS[0] + Vector3(6, 0.2, 3))
	check(await wait_until(func() -> bool: return d.swell_left > 0.0, 10.0), "the friend sees the wave coming")
	check(await wait_until(func() -> bool: return said.call("The sea costs you"), 8.0), "the wave pushes the friend into the sea")
	check(not p.is_dead and p.health < p.max_health * 0.7, "that costs 35%% (%d of %d left)" % [int(p.health), int(p.max_health)])
	await wait(1.5)
	p.health = p.max_health * 0.3
	p.global_position = _room().to_global(Vector3(0, -4.5, 0))
	check(await wait_until(func() -> bool: return p.is_dead, 3.0), "below 35% the sea kills")
	check(await wait_until(func() -> bool: return said.call("The Raftman"), 5.0), "the friend hears the Raftman")
	check(await wait_until(func() -> bool: return not p.is_dead, 8.0), "and stands again, on Dahan's roof")
	check((_room() as DahanRoom).deck_at(p.global_position) == d.deck, "on the right roof")
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return d.deck == 1 and not is_inf(d.sinks_in[0]), 8.0), "the friend sees him leap and the roof start to sink")

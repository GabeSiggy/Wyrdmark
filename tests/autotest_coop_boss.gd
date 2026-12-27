extends "res://tests/autotest_coop.gd"
## The bosses' group moves between two real copies of the game (online co-op spec N27, N28 and dungeon
## spec D9, D11, D20, D21, D23): what the host's bosses do must reach the friend's own screen, and what
## the friend touches or uses must count on the host. Run with tests/coop_test.sh boss.


func _run() -> DungeonRun:
	return get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun


func stage(b: BossBase, at: Vector3) -> void:
	Net.local_player().global_position = b.arena_center + at
	await wait(1.0)
	b.engage()
	await wait(0.3)
	hold(b)


func hold(b: BossBase) -> void:
	for k: StringName in b.timers.keys():
		b.timers[k] = 999.0


func run_host() -> void:
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return Net.roster.size() >= 2, 20.0), "N2 a friend joined")
	await wait(0.5)
	Game.go_to_dungeon(0)
	await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 10.0)
	print_packs()
	var ready := func() -> bool:
		return Party.members(get_tree()).any(func(m: Player) -> bool: return m is RemotePlayer and (m as RemotePlayer)._has_state)
	check(await wait_until(ready, 15.0), "N9 the friend is here")
	var pal: RemotePlayer = null
	for m in Party.members(get_tree()):
		if m is RemotePlayer:
			pal = m
	for s in _run().sections:
		for pk: Pack in s["packs"]:
			pk.skip()
	# Brannoc's chain: the friend runs until it snaps.
	var b := _run().bosses[0] as Brannoc
	await stage(b, Vector3(-9, 0.3, 14))
	await wait(1.0)
	b.timers[&"chain"] = 0.0
	check(await wait_until(func() -> bool: return pal.auras.has(&"chained"), 2.0), "D9 the friend is chained to the host")
	check(await wait_until(func() -> bool: return b._chained.is_empty(), 5.5), "D9 the friend ran and the chain snapped")
	hold(b)
	b._wreck_toss_hit(track_circle(b))
	b.sinking = true
	await wait(1.5)
	b.skip_boss()
	# Morrigh's Feast and glyphs.
	var m := _run().bosses[1] as Morrigh
	# Glyphs land up to 11m from the middle, so both of us start outside that.
	await stage(m, Vector3(0, 0.3, 13.5))
	m._spawn_glyphs()
	check(await wait_until(func() -> bool: return m._glyphs.any(func(g: Variant) -> bool: return not is_instance_valid(g)), 5.0), "N27 the friend took a Hungry Glyph")
	m.timers[&"feast"] = 0.0
	await wait(4.0)
	check(m._feast_damage >= 1000.0, "D11 the friend's hit was eaten (%d)" % int(m._feast_damage))
	check(m._feast_healing >= 100.0, "D11 the friend's heal was eaten (%d)" % int(m._feast_healing))
	await wait(3.5)
	m.skip_boss()
	# Hrafnkel: the friend carries, dies, comes back and carves.
	var h := _run().bosses[2] as Hrafnkel
	Net.local_player().health = Net.local_player().max_health
	await stage(h, Vector3(0, 0.3, 16))
	check(await wait_until(func() -> bool: return pal.carrying == &"hunt_rune", 6.0), "D20 the friend carries the Hunt Rune")
	for g in h.graves:
		if g.hands_out():
			g.hands.take_hit(HitInfo.make(1e6, &"physical", &"", "Test", Net.local_player()))
	check(await wait_until(func() -> bool: return h.graves.any(func(g: Grave) -> bool: return g.holds_rune), 8.0), "D21 the friend set it down in a hand grave")
	await wait(1.0)
	h.health = h.max_health * 0.6
	await wait(4.0)
	hold(h)
	pal.take_damage(1e6, &"physical", "Coop test doom")
	check(await wait_until(func() -> bool: return h._urns.get(pal.peer_id) != null, 5.0), "D23 the friend's urn appears")
	await wait(1.5)
	var fell_at := pal.global_position
	if h._urns.get(pal.peer_id) == null:
		return
	(h._urns[pal.peer_id] as Enemy).take_hit(HitInfo.make(1e6, &"physical", &"", "Test", Net.local_player()))
	check(await wait_until(func() -> bool: return not pal.is_dead, 3.0), "D23 smashing the urn revives the friend")
	check(pal.global_position.distance_to(fell_at) < 4.0, "D23 where they fell, not at the checkpoint")
	h.health = h.max_health * 0.3
	await wait(0.3)
	hold(h)
	check(await wait_until(func() -> bool: return h.names_carved >= 1, 12.0), "D12 the friend carved a Name Rune (now: carrying '%s', moving %s, %.1fm from the stone, dead %s)" % [pal.carrying, pal.is_moving, h.runestone.flat_distance(pal.global_position), pal.is_dead])
	await wait(1.5)
	h.health = 1.0
	Net.local_player().combat.deal_damage(h, 5000.0, &"lightning", null, "Coop test finisher")
	check(h.is_dead, "Hrafnkel dies")
	await check_results()
	await wait_until(func() -> bool: return Net.roster.size() < 2, 20.0)


## RS1, RS8: both screens open and end up with the same numbers and awards.
func check_results() -> void:
	check(await wait_until(func() -> bool: return RunResults.last != null, 5.0), "RS1 the run has results")
	if RunResults.last == null:
		return
	check(_run().hud.results_screen.visible, "RS1 the results screen opens")
	check(await wait_until(func() -> bool: return RunResults.last.players.size() == 2 and not RunResults.last.waiting(), 5.0), "RS8 the other player's numbers arrived")
	var lines: Array[String] = []
	for p in RunResults.last.players:
		lines.append("%s %d %d" % [p["name"], roundi(p["stats"].of(&"damage")), roundi(p["stats"].of(&"deaths"))])
	lines.sort()
	print("results: ", ", ".join(lines))


func track_circle(b: BossBase) -> Telegraph:
	var t := Telegraph.circle(get_tree().current_scene, b.arena_center + Vector3(4, 0, 4), 1.0, 0.5, Callable())
	return t


func run_friend() -> void:
	check(await wait_until(func() -> bool: return Net.is_client() and Net.roster.size() >= 2, 20.0), "N2 joined the host")
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 20.0), "N8 followed the host into the dungeon")
	print_packs()
	Game.debug_god_mode = true
	var p := Net.local_player()
	var lines: Array[String] = []
	Game.announced.connect(func(text: String, _c: Color) -> void: lines.append(text))
	var said := func(what: String) -> bool:
		return lines.any(func(l: String) -> bool: return l.contains(what))
	# Brannoc
	var b := _run().bosses[0] as Brannoc
	await wait(1.0)
	p.global_position = b.arena_center + Vector3(-6, 0.3, 14)
	var piles := get_tree().get_nodes_in_group(&"wreckage").size()
	check(await wait_until(func() -> bool: return p.auras.has(&"chained"), 12.0), "D9 chained on my own screen")
	await wait(1.2)
	check(HarpoonChain.pair(get_tree()).size() == 2, "D9 the chain is drawn between us")
	check(b.model.current_pose == &"harpoon_throw" or said.call("CHAINED"), "N28 I see the throw and the warning")
	p.global_position = b.arena_center + Vector3(14, 0.3, 14)
	check(await wait_until(func() -> bool: return get_tree().get_nodes_in_group(&"wreckage").size() == piles + 1, 5.0), "N27 a tossed wreck is cover on my screen too")
	check(await wait_until(func() -> bool: return b.status_text().contains("Sinking"), 3.0), "N28 the boss frame shows the host's phase")
	# Morrigh
	var m := _run().bosses[1] as Morrigh
	check(await wait_until(func() -> bool: return b.is_dead or not b.visible, 5.0), "Brannoc is gone here too")
	p.global_position = m.arena_center + Vector3(3, 0.3, 13.5)
	var glyphs := func() -> Array[Node]: return get_tree().current_scene.find_children("*", "HungryGlyph", true, false)
	check(await wait_until(func() -> bool: return glyphs.call().size() == 3, 8.0), "N27 I see all three Hungry Glyphs")
	p.combat.slate.clear()
	p.global_position = (glyphs.call()[0] as Node3D).global_position + Vector3(0, 0.3, 0)
	check(await wait_until(func() -> bool: return not p.combat.slate.runes.is_empty(), 3.0), "N27 the glyph gave me a rune")
	check(await wait_until(func() -> bool: return m.cast_name == "Feast", 5.0), "D11 I see the Feast cast")
	await wait(1.5)
	p.combat.deal_damage(m, 1000.0, &"lightning", null, "Coop test bolt")
	Game.debug_god_mode = false
	p.health = p.max_health * 0.5
	p.combat.heal_unit(p, 500.0, true, false)
	var hits: Array[float] = []
	p.damaged.connect(func(a: float) -> void: hits.append(a))
	check(await wait_until(func() -> bool: return hits.any(func(a: float) -> bool: return a >= 800.0), 6.0), "D11 what she ate hits me")
	Game.debug_god_mode = true
	p.health = p.max_health
	# Hrafnkel
	var h := _run().bosses[2] as Hrafnkel
	await wait_until(func() -> bool: return not m.visible, 5.0)
	p.global_position = h.arena_center + Vector3(6, 0.3, 17)
	var floor_runes := func() -> Array[Node]: return get_tree().current_scene.find_children("*", "RunePickup", true, false)
	check(await wait_until(func() -> bool: return floor_runes.call().size() == 1, 10.0), "N27 I see one Hunt Rune")
	p.global_position = (floor_runes.call()[0] as Node3D).global_position + Vector3(0, 0.3, 0)
	check(await wait_until(func() -> bool: return p.carrying == &"hunt_rune", 3.0), "D20 I picked it up")
	check(await wait_until(func() -> bool: return floor_runes.call().is_empty(), 2.0), "N27 and it left the floor")
	var hand: Grave = null
	for g in h.graves:
		if g.is_hand_grave:
			hand = g
	check(hand.group_hands, "D21 my hand graves use the real hands")
	await wait(2.0)
	p.global_position = hand.global_position + Vector3(0, 0.3, 0)
	check(await wait_until(func() -> bool: return hand.holds_rune and p.carrying == &"", 4.0), "D21 the grave took it, on my screen too")
	check(await wait_until(func() -> bool: return h.water.level > 0.3, 6.0), "N27 the flood rises here too")
	Game.debug_god_mode = false
	check(await wait_until(func() -> bool: return p.is_dead, 5.0), "D23 I died")
	check(await wait_until(func() -> bool: return not p.is_dead, 8.0), "D23 I'm back up")
	check(p.health <= p.max_health * 0.4, "D23 at 30% health")
	Game.debug_god_mode = true
	check(await wait_until(func() -> bool: return h.runestone.active and floor_runes.call().size() >= 3, 5.0), "D12 the Name Runes are out")
	p.global_position = (floor_runes.call()[0] as Node3D).global_position + Vector3(0, 0.3, 0)
	check(await wait_until(func() -> bool: return p.carrying == &"name_rune", 3.0), "D12 I carry one")
	p.global_position = h.runestone.global_position + Vector3(0, 0.3, 2.5)
	await wait(0.8)
	check(h.runestone.current_prompt(p) != "", "N27 the runestone offers me the carve")
	h.runestone.use(p)
	check(await wait_until(func() -> bool: return h.runestone.carved_count == 1, 5.0), "D12 my carving shows on the stone")
	check(await wait_until(func() -> bool: return h.is_dead, 8.0), "Hrafnkel dies on my screen")
	await check_results()

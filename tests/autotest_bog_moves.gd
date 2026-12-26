extends "res://tests/autotest_group_moves.gd"
## Wispmire's mechanics one by one (Wispmire spec W2, W7 to W16), alone and with two pretend friends:
##   ... res://scenes/wispmire_hollow.tscn -- --autotest=bog_moves
##   ... res://scenes/wispmire_hollow.tscn -- --autotest=bog_moves --party=3

const WispmireLevel = preload("res://scripts/levels/wispmire_hollow.gd")

var level: WispmireLevel
var bog: BogController
var spells: HollowSpells


func group() -> bool:
	return Game.party_size > 1


func go() -> void:
	await wait(0.5)
	me = get_tree().get_first_node_in_group(&"player") as Player
	level = get_tree().current_scene as WispmireLevel
	bog = level.bog
	spells = me.get_node("HollowSpells")
	if group():
		ann = friend(2, &"ogham_seer")
		bo = friend(3, &"barrow_knight")
	await wisps()
	await trash()
	var run := level.run
	await lanthorn(run.bosses[0] as Lanthorn)
	run.bosses[0].skip_boss()
	await wake()
	await fiachra(run.bosses[1] as Fiachra)
	run.bosses[1].skip_boss()
	await siofra(run.bosses[2] as Siofra)
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func stage(b: BossBase, z: float) -> void:
	if group():
		await super.stage(b, z)
		return
	me.global_position = b.arena_center + Vector3(0, 0.3, z)
	b.engage()
	await wait(0.2)
	hold(b)


func put_me(at: Vector3) -> void:
	me.global_position = Vector3(at.x, 0.3, at.z)
	me.external_velocity = Vector3.ZERO
	me.cancel_pull()


func spawn(id: String, at: Vector3) -> Enemy:
	var e := Enemy.from_data(load("res://data/enemies/%s.tres" % id))
	level.add_child(e)
	e.global_position = at
	e.engage()
	# Its own clock never fires: the test starts every special.
	e._attack_timer = 999.0
	e._special_timer = 999.0
	return e


func special(e: Enemy) -> void:
	e.face_toward(me.global_position)
	e._do_special(me)


func wisps() -> void:
	var lure: BogWisp = null
	for n in get_tree().get_nodes_in_group(&"bog_wisps"):
		if not (n as BogWisp).is_true:
			lure = n
			break
	put_me(lure.global_position)
	await wait(0.6)
	check(lure._dark > 0.0, "W7 touching a false wisp puts it out")
	check(bog.ground_at(me.global_position) == BogRules.Ground.POOL, "W7 and drags you into the nearest pool")
	var lead: BogWisp = null
	for n in get_tree().get_nodes_in_group(&"bog_wisps"):
		if (n as BogWisp).is_true:
			lead = n
			break
	put_me(lead.global_position)
	check(bog.in_clear_patch(me.global_position), "W2 the true wisp's light is a clear patch")
	await wait(2.5)
	check(lead.global_position.z < -12.0, "the true wisp leads on when you reach it")


## The trash specials, in the empty fairy ring clearing.
func trash() -> void:
	for pk in get_tree().get_nodes_in_group(&"packs"):
		(pk as Pack).skip()
	var at := Vector3(0, 0.3, -190)
	put_me(at)
	if group():
		ann.go_to(at + Vector3(10, 0, 0))
		bo.go_to(at + Vector3(12, 0, 0))
	var thrall := spawn("peat_thrall", at + Vector3(0, 0, -4))
	special(thrall)
	await wait(1.3)
	check(me.auras.has(&"dragged_under") and me.auras.has(&"rooted"), "Peat Thrall drags you under")
	if group():
		hit(thrall, 10.0, ann)
		check(not me.auras.has(&"rooted"), "a friend's hit on the thrall frees you")
	thrall.queue_free()
	me.auras.clear()

	var cutter := spawn("turf_cutter", at + Vector3(0, 0, -4))
	special(cutter)
	await wait(1.8)
	check(bog.ground_at(at) == BogRules.Ground.POOL, "Slean Swing leaves a bog pool")
	check(WaterZone.any_contains(get_tree(), Vector3(at.x, 0.0, at.z)), "and the pool is water")
	cutter.queue_free()
	put_me(at)

	var keener := spawn("bog_keener", at + Vector3(0, 0, -6))
	put_me(at + Vector3(4, 0, 0))
	special(keener)
	check(keener.is_casting() and keener.cast_interruptible, "Drowning Wail can be interrupted")
	var before := bog.nearest_pool(me.global_position).distance_to(me.global_position)
	await wait(3.2)
	check(bog.nearest_pool(me.global_position).distance_to(me.global_position) < before - 0.5 or bog.ground_at(me.global_position) == BogRules.Ground.POOL, "Drowning Wail pulls you to the pool")
	keener.queue_free()
	for n in get_tree().get_nodes_in_group(&"bog_patches"):
		n.queue_free()
	put_me(at)
	await wait(0.3)

	var swarm := spawn("wisp_swarm", at + Vector3(0, 0, -5))
	me.camera_yaw = 0.0
	special(swarm)
	await wait(1.7)
	check(me.auras.has(&"dazzled") and is_equal_approx(bog.sight_of(me), 5.0), "Dazzle blinds you when you look at the swarm")
	me.auras.clear()
	me.camera_yaw = PI
	await wait(0.1)
	special(swarm)
	await wait(1.7)
	check(not me.auras.has(&"dazzled"), "Dazzle does nothing when you look away")
	me.camera_yaw = 0.0
	swarm.queue_free()

	var knight := spawn("thornknight", at + Vector3(0, 0, -12))
	special(knight)
	var hurt := [0]
	me.damaged.connect(func(_a: float) -> void: hurt[0] += 1)
	hit(knight, 1000.0, me)
	check(hurt[0] == 1, "Briar Ward throws a far hit back")
	put_me(at + Vector3(0, 0, -9))
	hit(knight, 1000.0, me)
	check(hurt[0] == 1, "Briar Ward does nothing up close")
	knight.queue_free()
	put_me(at)

	var copycat := spawn("changeling", at + Vector3(0, 0, -5)) as Changeling
	var bolt := me.combat.abilities[0]
	var h := HitInfo.make(10.0, bolt.school, bolt.id, bolt.display_name, me)
	copycat.take_hit(h)
	await wait(0.1)
	check(copycat.moves == [bolt] and copycat._disguise.worn() == me, "W13 a Changeling takes your shape and your last ability")
	await wait(1.7)
	check(not copycat.model.visible, "W13 and hides its own")
	special(copycat)
	check(copycat.cast_name == bolt.display_name, "W13 and uses that ability on you")
	await wait(2.2)
	var hidden := spawn("bog_keener", at + Vector3(4, 0, -5))
	hidden.auras.apply(Disguise.GLAMOURED, 6.0, 0)
	check(not me.targeting.can_see(hidden), "a glamoured enemy can't be targeted")
	hit(hidden, 10.0, me)
	check(me.targeting.can_see(hidden), "until it is hit and flickers")
	copycat.queue_free()
	hidden.queue_free()

	var herded := spawn("herd_wisp", at + Vector3(-4, 0, 0)) as BogEnemy
	herded.course = Vector3.RIGHT
	await wait(1.6)
	check(not is_instance_valid(herded) or herded.is_dead, "a herded wisp goes out when it touches you")
	me.auras.clear()


func lanthorn(b: Lanthorn) -> void:
	await stage(b, 8.0)
	b.timers[&"snuff"] = 0.0
	await wait(1.9)
	check(b.auras.has(&"snuffed") and not b.model.visible, "W8 Snuff hides Old Lanthorn")
	put_me(Vector3(-2, 0, -84))
	check(is_equal_approx(bog.sight_from(me.global_position), 5.0), "W8 the ring goes dark (%.1fm)" % bog.sight_from(me.global_position))
	if not group():
		put_me(b.lamps[0].global_position + Vector3(1, 0, 0))
		check(bog.sight_of(me) == INF, "W2 a standing stone still holds the dark back")
	await wait(6.0)
	var falses := b._falses.duplicate()
	check(b.mode == Lanthorn.Mode.HIDING and falses.size() == int(b.f("false_lights")) - 1, "W8 he hides among %d lights" % int(b.f("false_lights")))
	check(falses.all(func(e: EnemyBase) -> bool: return e.display_name == b.display_name and is_equal_approx(e.health, b.health)), "W8 false ones have his name and health")
	if group():
		check(b._bearer != null and b._bearer.auras.has(&"lantern_leash"), "W9 one member carries the light")
		check(b.lamps.all(func(c: ClearPatch) -> bool: return not c.active), "W9 every stone is dark meanwhile")
		var away: Player = ann if b._bearer != ann else bo
		var near: Player = bo if b._bearer != bo and away != bo else me
		(away as FakeFriend).go_to(b._bearer.global_position + Vector3(10, 0, 0))
		if near is FakeFriend:
			(near as FakeFriend).go_to(b._bearer.global_position + Vector3(2, 0, 0))
		else:
			put_me(b._bearer.global_position + Vector3(2, 0, 0))
		# Pop one light far from everybody first, so its Dazzle isn't mistaken for the leash's.
		await wait(2.3)
		check(away.auras.has(&"dazzled"), "W9 too far from the light: Dazzled")
		check(not near.auras.has(&"dazzled"), "W9 close to the light: fine")
		away.auras.clear()
	if is_instance_valid(falses[0]):
		put_me(falses[0].global_position + Vector3(0, 0, 2))
		me.auras.clear()
		hit(falses[0], 10.0, me, true, false)
		await wait(0.2)
		check(me.auras.has(&"dazzled"), "W8 a false light bursts and Dazzles")
		me.auras.clear()
	if group():
		hit(falses[1], 10.0, me, true, true)
		await wait(0.2)
		check(falses[1].is_dead and not me.auras.has(&"dazzled"), "W8 an aimed hit pops a false light safely")
		var hits: int = bo.took("False Light") + ann.took("False Light")
		ann.go_to(falses[2].global_position)
		await wait(4.5)
		check(bo.took("False Light") + ann.took("False Light") > hits, "W8 a light left standing bursts")
	else:
		hit(b, 10.0, me)
	await wait(0.2)
	check(b.mode == Lanthorn.Mode.FIGHT and b._falses.is_empty(), "W8 the fight goes on")
	await wait(2.0)
	b.health = b.max_health * 0.25
	hold(b)
	await wait(0.3)
	check(b.sunk == 1 and not b.lamps[0].active, "Mire Ring sinks the first stone")
	check(bog.ground_at(Vector3(9, 0, -70)) == BogRules.Ground.PEAT and bog.ground_at(Vector3(9, 0, -98)) == BogRules.Ground.STONE, "and its strip of stone turns to peat")
	b.reset_boss()
	await wait(0.2)
	check(b.sunk == 0 and b.lamps.all(func(c: ClearPatch) -> bool: return c.active), "a wipe raises the stones again")
	check(bog.ground_at(Vector3(9, 0, -70)) == BogRules.Ground.STONE and bog.sight_cap == INF, "and clears the bog")


func wake() -> void:
	var w := level.wake
	put_me(w.global_position + Vector3(0, 0, 3))
	w.interact(me)
	await wait(0.1)
	check((w.bearer != null) == group(), "W16 three players and more escort a lantern-bearer")
	put_me(w.global_position + w.false_at(0))
	await wait(0.2)
	check(w.mistakes == 1 and w.state == LostWake.State.RUNNING, "W16 one mistake is forgiven")
	w.interact(me)
	put_me(w.global_position + w.false_at(1))
	await wait(0.2)
	check(w.state == LostWake.State.LOST, "W16 the second ends it")
	check(w.current_prompt(me) == "", "W16 and it can't be tried again")
	await wait(1.0)


## Sets a curse as the boss would, on your own character.
func fiachra(b: Fiachra) -> void:
	await stage(b, 10.0)
	b.set_physics_process(false)
	b._curse(me, Threefold.DROWNING)
	await wait(0.2)
	check(me.auras.has(Threefold.DROWNING) and bog.ground_at(me.global_position) == BogRules.Ground.POOL, "W10 a pool opens under the marked player")
	put_me(me.global_position + Vector3(6, 0, 0))
	await wait(0.2)
	check(not me.auras.has(Threefold.DROWNING), "W10 leaving it clears Drowning")
	b._curse(me, Threefold.BLOW)
	me.auras.apply(&"rune_shield", 5.0, 500.0)
	await wait(0.2)
	check(not me.auras.has(Threefold.BLOW), "W10 a shield clears Blow")
	b._curse(me, Threefold.CORD)
	await wait(0.2)
	if group():
		check(b._cords.size() == 1, "W10 the Cord can be hit")
		hit(b._cords.keys()[0], 100.0, ann)
		await wait(0.2)
		check(not me.auras.has(Threefold.CORD), "W10 a friend's hit cuts it")
	else:
		var dash := me.combat.slot_of_kind("movement")
		check(dash >= 0 and me.combat.try_use(dash), "you can dash")
		await wait(0.1)
		check(not me.auras.has(Threefold.CORD), "W10 a dash snaps the Cord")
	me.auras.clear()
	await wait(0.2)
	var took: Array[float] = [0.0]
	Game.debug_god_mode = false
	me.health = me.max_health
	me.damaged.connect(func(a: float) -> void: took[0] += a)
	me.auras.apply(Threefold.BLOW, 1.0, 100.0)
	await wait(1.3)
	Game.debug_god_mode = true
	check(took[0] > 50.0, "W10 a curse left on you hurts (%d)" % took[0])

	b.global_position = Vector3(16, 0.2, -221)
	check(b.on_stair() and not bog.is_grounded(b.global_position), "W11 on the stone stair he isn't Grounded")
	var hard := b.slam_damage()
	var h := HitInfo.make(100.0, &"physical", &"x", "x", me)
	check(is_equal_approx(b.incoming_damage_multiplier(h), 1.15), "W11 and takes 15% more damage")
	b.global_position = Vector3(-15, 0.2, -230)
	check(is_equal_approx(hard, b.slam_damage() * 1.25), "W11 but slams 25% harder")
	b.set_physics_process(true)
	b.health = b.max_health * 0.69
	await wait(0.3)
	var adds := func() -> int: return b._spawned.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Enemy and not (n as Enemy).data.inert).size()
	check(adds.call() == (3 if group() else 2), "Bog Rise brings %d of the bog dead" % adds.call())
	b.health = b.max_health * 0.2
	await wait(0.3)
	var pools := get_tree().get_nodes_in_group(&"bog_patches").size()
	check(pools >= 4 and bog.ground_at(Vector3(16, 0, -221)) == BogRules.Ground.STONE, "Burial Pool spreads (%d), the stair stays dry" % pools)
	b.reset_boss()
	await wait(0.2)


func siofra(b: Siofra) -> void:
	await stage(b, 10.0)
	b.timers[&"bargain"] = 0.0
	await wait(0.2)
	check(me.auras.has(HollowSpells.OFFER) and spells._panel.visible, "W12 she offers a bargain")
	spells.refuse()
	await wait(0.1)
	check(not me.auras.has(&"fair_bargain") and not spells._panel.visible, "W12 refusing changes nothing")
	b.timers[&"bargain"] = 0.0
	await wait(0.2)
	spells.accept()
	check(is_equal_approx(me.auras.value(&"fair_bargain"), 0.3), "W12 accepting gives +30% damage")
	var slot := int(me.auras.value(&"bargain_lock_a"))
	check(HollowSpells.is_locked(me.auras, slot) and not me.combat.try_use(slot), "W12 and locks one ability")
	me.auras.clear()

	b.timers[&"glamour_step"] = 0.0
	var old := b.global_position
	await wait(0.3)
	var copies := b._spawned.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is BogEnemy)
	check(copies.size() == 1 and (copies[0] as BogEnemy).global_position.distance_to(old) < 1.0 and b.global_position.distance_to(old) > 1.0, "Glamour Step leaves a copy behind")
	me.auras.apply(&"lanternlight", INF)
	await wait(0.2)
	check((copies[0] as BogEnemy)._name_label.text.contains("glamour"), "W16 Lanternlight shows which one is a copy")
	me.auras.clear()
	if group():
		b.timers[&"name_thief"] = 0.0
		await wait(0.3)
		var nameless := Party.members(get_tree()).filter(func(m: Player) -> bool: return m.auras.has(&"name_stolen"))
		check(nameless.size() == 1, "Name Thief steals one name")
		for m: Player in Party.members(get_tree()):
			m.auras.clear()
		ann.health = 1.0
		ann.auras.apply(&"name_stolen", 5.0)
		check(me.combat.lowest_health_friend() != ann, "targeted heals can't find someone without a name")
		ann.auras.clear()
		check(me.combat.lowest_health_friend() == ann, "and can again afterwards")

	b.health = b.max_health * 0.84
	await wait(0.2)
	check(b._thorn_court, "Thorn Court joins at 85%")
	b.health = b.max_health * 0.6
	await wait(0.3)
	check(b.phase == 2 and is_equal_approx(bog.sight_from(me.global_position), 8.0), "phase 2: the court goes dark")
	check(b._lanterns.size() == 1, "a wisp lantern appears")
	for i in 200:
		var spot := b._lantern_spot()
		if Party.members(get_tree()).any(func(m: Player) -> bool: return Vector2(m.global_position.x - spot.x, m.global_position.z - spot.z).length() < 4.0):
			check(false, "a lantern never appears on top of a player")
			break
	put_me(b._lanterns[0].global_position)
	await wait(0.3)
	check(me.auras.has(&"wisp_lantern") and bog.sight_of(me) == INF, "W2 carrying it lights the way")
	me.auras.remove(&"wisp_lantern")
	await wait(0.2)
	check(bog.ground_at(me.global_position) == BogRules.Ground.PEAT, "it burns out into peat")
	b.timers[&"twins"] = 0.0
	await wait(0.4)
	var twins := b._spawned.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Changeling)
	check(twins.size() == Party.alive(get_tree()).size(), "W13 one Changeling for each player")
	var worn := {}
	for t: Changeling in twins:
		worn[t._disguise.worn()] = true
		check(t.moves.size() == 4, "W13 with four abilities off that player's bar")
	check(worn.size() == twins.size(), "W13 each wears a different player's shape")
	b.timers[&"twins"] = 0.0
	hold(b)
	b._spawn_twins()
	twins = b._spawned.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Changeling)
	check(twins.size() == Party.alive(get_tree()).size() * 2 + (1 if group() else 0), "W13 a group's second wave has a second copy of the tank (%d)" % twins.size())
	for t: Changeling in twins:
		t.queue_free()

	b.health = b.max_health * 0.25
	await wait(0.3)
	check(b.phase == 3 and bog.fog_lifted and bog.ground_at(Vector3(5, 0, -320)) == BogRules.Ground.STONE and not bog.is_grounded(me.global_position), "W14 the fog lifts and every floor is stone")
	b.cancel_cast()
	b.timers[&"burst"] = 0.0
	await wait(0.2)
	check(b.cast_name == Siofra.NAME_BURST and b.cast_interruptible, "Name Burst can be interrupted")
	if group():
		check(b.interrupt() and b._bursts_left == 1, "a group has to stop it twice")
		await wait(1.3)
		check(b.cast_name == Siofra.NAME_BURST, "the second one follows at once")
		ann.revive(1.0)
		var before := ann.took(Siofra.NAME_BURST)
		await wait(3.2)
		check(ann.took(Siofra.NAME_BURST) == before + 1, "and hurts everyone if nobody does")
	else:
		var circle := b._spawned.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Telegraph)
		check(circle.size() == 1, "W15 alone it is a circle you can walk out of")
		check(b.interrupt() and b._bursts_left == 0, "or interrupt")
	hold(b)
	b._phase_three_time = Game.time - 100.0
	await wait(0.3)
	var locks := HollowSpells.LOCKS.filter(func(id: StringName) -> bool: return me.auras.has(id))
	check(b._bargain_broken and me.auras.has(&"fair_bargain") and locks.size() == 2, "Broken Bargain: forced, and it costs two abilities")
	b.reset_boss()
	await wait(0.2)
	check(not bog.fog_lifted and not bog.all_stone and b.lamps[0].active and not me.auras.has(&"fair_bargain"), "a wipe puts the court back")
	b.engage()
	hit(b, b.max_health * 2.0, me)
	await wait(0.2)
	check(b.is_dead and bog.fog_lifted and level.run.end_time > 0.0, "her death ends the run and the fog")

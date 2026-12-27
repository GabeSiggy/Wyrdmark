extends Node
## Plays the Salt Court's Oran and Dahan (specs/salt-court/new-bosses.md): each rule by itself, then the
## whole fight with a careful bot.
##   godot --headless --fixed-fps 60 --path . res://scenes/salt_court_trial.tscn -- --autotest=salt_boss --room=oran --class=barrow_knight
## --rules or --fight does only that half. --careful plays as someone whose hits never touch townsfolk. --party=3 sets the party's size.

const SmartBot = preload("res://tests/smart_bot.gd")
const LIMIT := 420.0

var _failures: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--party="):
			Game.party_size = int(a.trim_prefix("--party="))
	_run.call_deferred()


func _run() -> void:
	await wait(0.5)
	var args := OS.get_cmdline_user_args()
	if not args.has("--fight"):
		if room() is OranRoom:
			await _oran_rules()
		else:
			await _dahan_rules()
	if not args.has("--rules"):
		await _fight()
	print("SALT BOSS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func room() -> BossRoom:
	return get_tree().current_scene.get(&"room")


func me() -> Player:
	return get_tree().get_first_node_in_group(&"player")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func hit(e: EnemyBase, amount: float) -> void:
	e.take_hit(HitInfo.make(amount, &"physical", &"test", "Test", me()))


## Nothing starts by itself, so one rule at a time can be looked at.
func quiet(b: BossBase) -> void:
	for id: StringName in b.timers:
		b.timers[id] = 9999.0


func stand(at: Vector3) -> void:
	me().global_position = room().to_global(at)
	me().velocity = Vector3.ZERO
	me().health = me().max_health


func reset() -> void:
	stand(room().entry * 1.02)
	room().boss.reset_boss()
	await wait(0.2)


# ---------------------------------------------------------------- Oran

func _oran_rules() -> void:
	var o := room().boss as Oran
	var p := me()
	check(o.folk.size() == int(o.f("townsfolk")), "the yard has %d townsfolk" % o.folk.size())
	stand(Vector3(0, 0.2, 16))
	hit(o, 1.0)
	check(o.is_engaged, "Oran fights once he is hit")
	quiet(o)
	Game.debug_god_mode = true
	p.camera_yaw = 0.0
	await wait(0.2)
	for i in 8:
		p.targeting.tab_target()
		check(p.targeting.current_target == null or p.targeting.current_target == o, "Tab skips calm townsfolk") if i == 7 else null
	check(not o.folk[0].in_combat, "townsfolk start calm")
	o._ring_bell()
	var rung := Game.time
	var turned := o.folk.filter(func(t: Townsfolk) -> bool: return t.is_turned())
	check(turned.size() == int(o.f("turned_least")), "the first bell turns %d although nobody was hurt" % turned.size())
	check(o.weights == 0, "the bell itself adds no weight")
	(turned[0] as Townsfolk).auras.apply(&"rooted", 3.0)
	hit(turned[0], 0.0)
	check(o.weights == 0, "crowd control without damage adds no weight")
	# They may start from the far side of the yard, so give them time to walk.
	var comer := turned[1] as Townsfolk
	for i in 14:
		if comer.global_position.distance_to(p.global_position) >= 4.0:
			await wait(1.0)
	check(comer.global_position.distance_to(p.global_position) < 4.0, "a turned one comes for you")
	hit(turned[1], 100.0)
	hit(turned[1], 100.0)
	check(o.weights == 1, "hurting one adds one weight, once")
	hit(o.folk.filter(func(t: Townsfolk) -> bool: return not t.is_turned())[0], 100.0)
	check(o.weights == 2, "hurting a calm one adds a weight too")
	check(is_equal_approx(o.dmg(100.0) / (100.0 * Game.enemy_damage_scale() * Game.affix_scale(&"boss_damage")), 1.0 + 2 * o.f("weight_damage")), "each weight makes him hit harder")
	await wait(rung + o.f("turned_seconds") + 1.0 - Game.time)
	check(not o.folk.any(func(t: Townsfolk) -> bool: return t.is_turned() or t.in_combat), "after 20 s they calm down")
	o._ring_bell()
	turned = o.folk.filter(func(t: Townsfolk) -> bool: return t.is_turned())
	check(turned.size() == mini(int(o.f("turned_least")) + 2, o.folk.size() / 2), "the next bell turns two more (%d)" % turned.size())
	check(o.how_many_turn(50) == o.folk.size() / 2, "never more than half the yard")
	var w := o.weights
	hit(turned[0], 99999.0)
	await wait(0.1)
	check((turned[0] as Townsfolk).is_down() and not (turned[0] as Townsfolk).is_dead and o.weights == w + 2, "beaten to their knees, not dead, and it counts twice")
	await wait(21.0)
	check(not (turned[0] as Townsfolk).is_down(), "they get up again")
	await reset()
	check(o.weights == 0 and not o.is_engaged, "a wipe empties the scales")

	hit(o, 1.0)
	quiet(o)
	o._send_collector()
	check(o.walks.size() == 1, "a path lights up")
	await wait(20.0)
	check(o.weights == 1 and o.walks.is_empty(), "a collector who arrives adds a weight")
	o._send_collector()
	await wait(0.5)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Collector and not (e as Collector).is_dead:
			hit(e, 99999.0)
	await wait(20.0)
	check(o.weights == 1 and o.walks.is_empty(), "a dead one doesn't")

	Game.debug_god_mode = false
	o.global_position = room().to_global(Vector3(0, 0.1, -16))
	o._ask_toll()
	stand((room() as OranRoom).plate + Vector3(0, 0.2, 0))
	o.auras.apply(Oran.GUARDED, 3.0)
	await wait(1.4)
	check(absf(p.health - p.max_health * 0.75) < p.max_health * 0.02, "paying costs a quarter of your health (%d left)" % int(p.health))
	stand(Vector3(0, 0.2, 18))
	o._ask_toll()
	Game.debug_god_mode = true
	await wait(8.5)
	var bailiffs := get_tree().get_nodes_in_group(&"enemies").filter(func(e: EnemyBase) -> bool: return e is Enemy and (e as Enemy).data == Oran.BAILIFF)
	check(bailiffs.size() == 1, "not paying sends a bailiff")
	await reset()

	hit(o, 1.0)
	quiet(o)
	stand(Vector3(0, 0.2, 4))
	await wait(1.0)
	o._call_guards()
	await wait(7.0)
	var front := HitInfo.make(100.0, &"physical", &"t", "t", p)
	check(is_equal_approx(o.incoming_damage_multiplier(front), 0.5), "townsfolk in front halve what he takes")
	p.global_position = o.global_position - o.forward() * 3.0
	check(is_equal_approx(o.incoming_damage_multiplier(front), 1.0), "behind him it is all of it")
	await wait(6.0)
	check(not o.is_guarded() and o.folk[0].post == Vector3.INF, "they leave again")
	Game.debug_god_mode = false
	await reset()


# ---------------------------------------------------------------- Dahan

func _dahan_rules() -> void:
	var d := room().boss as Dahan
	var r := room() as DahanRoom
	var p := me()
	stand(DahanRoom.DECKS[0] + Vector3(0, 0.2, 5))
	hit(d, 1.0)
	quiet(d)
	check(d.ropes == int(d.f("ropes")), "the Raftman has %d rope(s)" % d.ropes)
	Game.debug_god_mode = true

	# Swell, all four ways.
	d.deck = 1
	d.global_position = r.to_global(DahanRoom.DECKS[1])
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		stand(DahanRoom.DECKS[1] - way * 5.0 + way.cross(Vector3.UP) * 4.0 + Vector3(0, 0.1, 0))
		d.swell_way = way
		d.swell_left = 0.2
		var from := p.global_position
		await wait(1.5)
		var moved := (p.global_position - from).dot(way)
		check(moved > 7.0 and moved < 9.0 and p.global_position.y > -0.5, "the swell pushes %.1f m, and the side it comes from is safe" % moved)
	Game.debug_god_mode = false
	stand(DahanRoom.DECKS[1] + Vector3(5, 0.1, 0))
	var sea := [0]
	var count_sea := func(text: String) -> void:
		if text.begins_with("The sea costs you "):
			sea[0] += int(text.get_slice("costs you ", 1))
	Game.log_line.connect(count_sea)
	d.swell_way = Vector3.RIGHT
	d.swell_left = 0.2
	await wait(4.0)
	Game.log_line.disconnect(count_sea)
	var lost: int = sea[0]
	check(absf(lost - p.max_health * 0.35) <= 1.0, "the wrong side sends you into the sea for 35%% (%d)" % lost)
	check(r.to_local(p.global_position).y > -0.5, "and you climb back up")
	quiet(d)

	# Drowning, the rope, and running out.
	d.auras.apply(Dahan.OPEN, 60.0)
	p.auras.apply(&"tide_barrier", 60.0, 99999.0)
	p.health = p.max_health * 0.34
	p.global_position = r.to_global(Vector3(0, -5.2, 0))
	await wait(0.2)
	check(p.is_dead and p.auras.has(Party.ROPE_COMING), "at 35% or less you drown, shield or not")
	check(d.ropes == int(d.f("ropes")) - 1, "that takes a rope")
	await wait(2.5)
	check(not p.is_dead and p.health > p.max_health * 0.45 and p.health < p.max_health * 0.6, "the Raftman brings you back at half health")
	check(d.is_engaged, "and the fight goes on")
	d.ropes = 0
	p.health = p.max_health * 0.3
	p.global_position = r.to_global(Vector3(0, -5.2, 0))
	await wait(1.0)
	check(p.is_dead and d.is_engaged, "without a rope you stay dead")
	await wait(3.0)
	check(not p.is_dead and not d.is_engaged, "alone, that is a wipe")

	# Leap and sinking.
	stand(DahanRoom.DECKS[0] + Vector3(0, 0.2, 5))
	hit(d, 1.0)
	quiet(d)
	Game.debug_god_mode = true
	d._leap()
	await wait(1.5)
	quiet(d)
	check(d.deck == 1 and r.deck_at(d.global_position) == 1, "he leaps to the next roof")
	await wait(d.f("sink_seconds") + 2.0)
	check(r._decks[0].position.y < DahanRoom.SEA and r.deck_at(p.global_position) == 1 and p.global_position.y > -1.0, "the old roof goes under, and you end up on the next one")

	# The hook, across the gap.
	d.timers[&"hook"] = 9999.0
	stand(DahanRoom.DECKS[2] + Vector3(6, 0.2, 0))
	d.global_position = r.to_global(DahanRoom.DECKS[1])
	d._gate_hook()
	await wait(d.f("hook_cast") * 0.9)
	var lowest := 0.0
	for i in 150:
		await get_tree().physics_frame
		lowest = minf(lowest, r.to_local(p.global_position).y)
	check(r.deck_at(p.global_position) == 1 and lowest > -1.0, "the hook carries you over the gap (lowest %.1f)" % lowest)

	# Cut the Plank.
	d._cut_the_plank()
	var plank := d.chopping
	await wait(1.0)
	check(d.interrupt() and d.cut_planks.is_empty(), "an interrupt saves the plank")
	d._cut_the_plank()
	plank = d.chopping
	await wait(d.f("cut_cast") + 0.3)
	check(d.cut_planks == [plank] and r._planks[plank].collision_layer == 0, "otherwise it falls")
	check(r._planks[Vector2i(plank.x, 1 - plank.y)].collision_layer != 0, "and the other one stays")

	# Chain Sweep.
	Game.debug_god_mode = false
	for reach: float in [3.0, 7.0, 12.0]:
		d.global_position = r.to_global(DahanRoom.DECKS[1] + Vector3(-8, 0, 0))
		stand(DahanRoom.DECKS[1] + Vector3(-8 + reach, 0.1, 0))
		var was := p.health
		d._chain_sweep()
		check((p.health < was) == (reach == 7.0), "the chain %s at %d m" % ["hits" if reach == 7.0 else "misses", int(reach)])

	# Shut It.
	Game.debug_god_mode = true
	quiet(d)
	d.deck = 3
	d.global_position = r.to_global(DahanRoom.DECKS[3])
	stand(DahanRoom.DECKS[3] + Vector3(6, 0.1, 0))
	d._shut_it()
	await wait(0.3)
	var probe := HitInfo.make(100.0, &"physical", &"t", "t", p)
	check(is_equal_approx(d.incoming_damage_multiplier(probe), 0.1), "behind the water he is nearly safe")
	hit(d._wall, 999999.0)
	await wait(0.1)
	check(is_equal_approx(d.incoming_damage_multiplier(probe), 2.0) and not d.is_casting(), "with the wall broken he takes double")
	await wait(6.5)
	Game.debug_god_mode = false
	p.health = p.max_health
	d._shut_it()
	await wait(d.f("shut_cast") + 0.3)
	check(p.health < p.max_health * 0.8, "if he finishes it hurts")
	await reset()


# ---------------------------------------------------------------- the whole fight

func _fight() -> void:
	var b := room().boss
	var p := me()
	seed(4)
	stand(room().entry)
	await wait(1.0)
	var deaths := [0]
	var falls := [0]
	var hurts: Dictionary = {}
	Game.log_line.connect(func(text: String) -> void:
		if text.contains(" hits you for ") or text.contains(" costs you "):
			var who := text.split(" hits you for ")[0].split(" costs you ")[0]
			hurts[who] = int(hurts.get(who, 0)) + int(text.get_slice(" for ", 1)) + int(text.get_slice("costs you ", 1)))
	p.died.connect(func() -> void:
		deaths[0] += 1
		print("  died after %.0f s, boss at %d%%, hurt by %s" % [b.fight_time(), int(100 * b.health / b.max_health), hurts])
		hurts.clear())
	var t := 0.0
	var lowest := 1.0
	var tries := 0
	if OS.get_cmdline_user_args().has("--careful"):
		for one in (b as Oran).folk:
			one.hurt.disconnect((b as Oran)._on_folk_hurt)
			one.went_down.disconnect((b as Oran)._on_folk_down)
	hit(b, 1.0)
	while not b.is_dead and t < LIMIT:
		await wait(0.1)
		t += 0.1
		if p.is_dead:
			continue
		if not b.is_engaged:
			tries += 1
			hit(b, 1.0)
			t = 0.0
			if tries > 1:
				break
		lowest = minf(lowest, p.health / p.max_health)
		if room().to_local(p.global_position).y < -2.0:
			falls[0] += 1
			continue
		_play(p, b)
	print("FIGHT  %s, %s, party of %d: dead %s after %.0f s, %d deaths, %d lost tries, lowest health %d%%, gear %.2f, %s" % [b.data.id, Game.player_class, Game.party_size, b.is_dead, t, deaths[0], tries, int(lowest * 100), p.gear_power(), b.call(&"phase_name")])
	check(b.is_dead, "%s can be beaten" % b.display_name)


func _play(p: Player, b: BossBase) -> void:
	var target: EnemyBase = b
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and not (e is Townsfolk) and e.visible:
			target = e
	var d := b as Dahan
	if d != null:
		# Stay on his roof, in close, and upstream of the wave.
		if d.is_leaping():
			return
		if (room() as DahanRoom).deck_at(p.global_position) != d.deck:
			p.global_position = d.global_position + Vector3(0, 0.3, 0) - d.forward() * 2.5
		if d.swell_left > 0.0:
			p.global_position = room().to_global(DahanRoom.DECKS[d.deck] - d.swell_way * 5.0 + Vector3(0, 0.2, 0))
	SmartBot.step(p, target)
	if d != null:
		p.global_position = (room() as DahanRoom).keep_on(d.deck, p.global_position, 1.0)

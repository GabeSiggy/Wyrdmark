extends Node
## Who enemies notice, when packs join a fight, and when they give up (dungeon spec D58 to D61).
##   godot --headless --fixed-fps 60 --path . -- --autotest=notice

const AT := Vector3(300, 0, 300)

var failures: int = 0
var room: Node3D
var me: Player


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	go.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func put(at: Vector3) -> void:
	me.global_position = AT + at
	me.velocity = Vector3.ZERO


## True as soon as `what` is true, false if that takes longer than `limit`.
func until(what: Callable, limit: float) -> bool:
	var end := Game.time + limit
	while Game.time < end:
		if what.call():
			return true
		await get_tree().physics_frame
	return false


func pack_at(title: String, at: Vector3, crew: Array[StringName]) -> Pack:
	var p := Pack.place(room, title, at, crew, [], Vector3.RIGHT, 1.5)
	# Packs stand a little differently every time, so put each one exactly where the test wants it.
	for i in p.members().size():
		var m := p.members()[i]
		m.global_position = AT + at + Vector3(i * 1.5, 0, 0)
		m.spawn_position = m.global_position
	await get_tree().physics_frame
	return p


func remove(packs: Array) -> void:
	for p: Pack in packs:
		p.queue_free()
	await get_tree().physics_frame


## A long floor. A wall across it with a way round on one side, a floor overhead, a stone, a tree trunk and a crate.
func _build() -> void:
	room = Node3D.new()
	get_tree().current_scene.add_child(room)
	room.position = AT
	Scenery.block(room, Vector3(50, 1, 160), Vector3(0, -0.5, 40))
	Scenery.block(room, Vector3(20, 5, 1), Vector3(-15, 2.5, 0))
	Scenery.block(room, Vector3(16, 0.5, 16), Vector3(16, 4.75, -28))
	Scenery.block_round(room, 1.6, 4.0, Vector3(-18, 0, -20))
	Scenery.block_round(room, 0.7, 6.0, Vector3(-8, 0, -20))
	Scenery.block(room, Vector3(2, 0.9, 2), Vector3(0, 0.45, -20))


func go() -> void:
	await wait(0.5)
	me = get_tree().get_first_node_in_group(&"player") as Player
	Game.debug_god_mode = false
	_build()
	await get_tree().physics_frame
	WalkMap.make(room)
	await wait(0.5)
	await _noticing()
	await _casting()
	await _joining()
	await _giving_up()
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _noticing() -> void:
	var crew: Array[StringName] = [&"ebbwalker_tidecaller"]
	put(Vector3(-18, 0.2, 4))
	var p := await pack_at("Behind the wall", Vector3(-18, 0.2, -4), crew)
	var health := me.health
	await wait(3.0)
	check(not p.is_engaged() and me.health == health, "D59 an enemy 8 m away behind a wall doesn't notice you or cast at you")
	put(Vector3(-2, 0.2, -4))
	check(await until(p.is_engaged, 1.0) == false, "D59 nor from beyond its range")
	put(Vector3(-10, 0.2, -4))
	check(await until(p.is_engaged, 1.0), "D59 it does once you step into view")
	await remove([p])
	put(Vector3(16, 0.2, -28))
	p = await pack_at("Upstairs", Vector3(16, 5.2, -28), crew)
	health = me.health
	await wait(3.0)
	check(not p.is_engaged() and me.health >= health, "D59 an enemy on the floor above doesn't notice you")
	await remove([p])
	for hide: Array in [["stone", -18.0, true], ["tree", -8.0, true], ["low crate", 0.0, false]]:
		put(Vector3(hide[1], 0.2, -16))
		p = await pack_at("Behind a " + hide[0], Vector3(hide[1], 0.2, -24), crew)
		var saw := p.members()[0].sees(me)
		check(saw != bool(hide[2]), "D59 a %s %s you" % [hide[0], "hides" if hide[2] else "doesn't hide"])
		await remove([p])


func _casting() -> void:
	var crew: Array[StringName] = [&"ebbwalker_tidecaller"]
	put(Vector3(-10, 0.2, -4))
	var p := await pack_at("Caster", Vector3(-18, 0.2, -6), crew)
	var e := p.members()[0] as Enemy
	await until(p.is_engaged, 1.0)
	e._special_timer = 0.0
	check(await until(e.is_casting, 2.0), "a caster that sees you casts")
	put(Vector3(-18, 0.2, 5))
	var health := me.health
	await until(func() -> bool: return not e.is_casting(), 4.0)
	check(me.health >= health, "D60 a spell that ends while a wall is between you does nothing")
	var walked := e.global_position
	check(await until(func() -> bool: return e.sees(me), 9.0) and e.global_position.distance_to(walked) > 2.0, "D60 it comes round the wall to find you")
	await remove([p])


func _joining() -> void:
	var crew: Array[StringName] = [&"drowned_huscarl"]
	put(Vector3(20, 0.2, 60))
	var fight := await pack_at("Fighting", Vector3(0, 0.2, 60), crew)
	var near := await pack_at("Near", Vector3(0, 0.2, 52), crew)
	var far := await pack_at("Far", Vector3(0, 0.2, 40), crew)
	near.members()[0].face_toward(near.global_position + Vector3(0, 0, -10))
	fight.members()[0].auras.apply(&"stunned", 60.0)
	(fight.members()[0] as Enemy).engage()
	check(await until(near.is_engaged, 1.0), "D58 a pack 8 m from a fight joins, even with its back turned")
	near.members()[0].auras.apply(&"stunned", 60.0)
	await wait(1.0)
	check(not far.is_engaged(), "D58 a pack far from the fight stays out of it, though it can see it")
	await remove([near, far])
	var walkers := Pack.place_patrol(room, "Patrol", [Vector3(-20, 0.2, 60), Vector3(-6, 0.2, 60)], crew)
	walkers.global_position = AT + Vector3(-18, 0.2, 60)
	walkers.members()[0].global_position = walkers.global_position
	walkers._patrol_index = 1
	walkers.patrol_speed = 6.0
	check(not walkers.is_engaged() and await until(walkers.is_engaged, 4.0), "D58 a patrol that walks close to a fight joins it")
	await remove([walkers, fight])
	put(Vector3(20, 0.2, 100))
	fight = await pack_at("Fighting", Vector3(-15, 0.2, -4), crew)
	near = await pack_at("Behind the wall", Vector3(-15, 0.2, 4), crew)
	fight.members()[0].auras.apply(&"stunned", 60.0)
	(fight.members()[0] as Enemy).engage()
	await wait(1.5)
	check(fight.is_engaged() and not near.is_engaged(), "D58 a wall keeps a pack out of a fight")
	await remove([fight, near])


func _giving_up() -> void:
	var crew: Array[StringName] = [&"drowned_huscarl", &"drowned_huscarl"]
	Game.debug_god_mode = true
	put(Vector3(0, 0.2, -6))
	var p := await pack_at("Chasers", Vector3(0, 0.2, -12), crew)
	await until(p.is_engaged, 1.0)
	var e := p.members()[0] as Enemy
	e.health = e.max_health * 0.5
	# Keep just ahead of them.
	var limit := Game.time + 40.0
	while p.is_engaged() and Game.time < limit:
		put(e.global_position - AT + Vector3(0, 0, 7))
		await get_tree().physics_frame
	var run := e.global_position.distance_to(e.spawn_position)
	check(not p.is_engaged() and run > 40.0 and run < 60.0, "D61 a pack stops chasing after about 50 m (%d m)" % roundi(run))
	check(p.is_going_home() and e.health == e.max_health and not p.is_engaged(), "D61 it walks home healed, and nothing pulls it on the way")
	check(await until(func() -> bool: return not p.is_going_home(), 21.0) and e.global_position.distance_to(e.spawn_position) < 1.0, "D61 it is back where it stood")
	put(Vector3(0, 0.2, -6))
	check(await until(p.is_engaged, 2.0), "D61 and it notices you again")
	# Out of sight: over the upper floor, where they can't come.
	put(Vector3(16, 5.2, -28))
	var began := Game.time
	check(await until(func() -> bool: put(Vector3(16, 5.2, -28)); return not p.is_engaged(), 16.0) and Game.time - began > 9.0, "D61 a pack that can't see you for 10 s gives up")
	await remove([p])

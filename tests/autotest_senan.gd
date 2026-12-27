extends "res://tests/boss_room_test.gd"
## Senan's hall (salt-court NB10 to NB19).
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=senan [--party=3]


func make_room() -> BossRoom:
	return SenanRoom.new()


## Walks out of old air and out of the water when he pulls the plug, and behind him for the key.
func think() -> bool:
	var b := boss as Senan
	var here := b.half_at(player.global_position)
	var other: SluiceHalf = b.halves[0] if here == b.halves[1] else b.halves[1]
	var leave := here != null and ((here.air > b.f("air_safe_seconds") and here.locked > 3.0) or (here.is_wet and b.cast_name == "Pull the Plug"))
	# The grate itself is hit too, so a player in the middle steps into the dry half.
	if here == null and b.cast_name == "Pull the Plug":
		leave = true
		other = b.halves[1] if b.halves[0].is_wet else b.halves[0]
	if leave:
		player.global_position += (other.global_position - player.global_position).slide(Vector3.UP).normalized() * Player.SPEED * player.slow_multiplier() / 60.0
		return true
	# Turn the water before the air goes bad: the plate first, then the wheel.
	var dry: SluiceHalf = b.halves[0] if not b.halves[0].is_wet else b.halves[1]
	if not dry.is_wet and dry.air > b.f("air_safe_seconds") - 9.0 and dry.locked <= 0.0 and not b.is_casting():
		_go_wheel = _go_wheel or dry.plate_down > 0.5
		if dry.plate_down <= 0.0 and dry.turned <= 0.0:
			_go_wheel = false
		var goal := dry.wheel_place() if _go_wheel else dry.plate_place()
		var to := (goal - player.global_position).slide(Vector3.UP)
		if to.length() > 0.6:
			player.global_position += to.normalized() * Player.SPEED * player.slow_multiplier() / 60.0
		if Engine.get_physics_frames() % 60 == 0 and has_arg("--talk"):
			print("%d wheel=%s at %s dry air %.0f turned %.2f plate %.1f he %s" % [b.fight_time(), _go_wheel, room.to_local(player.global_position), dry.air, dry.turned, dry.plate_down, room.to_local(b.global_position)])
		return true
	return false


var _go_wheel: bool = false


func go() -> void:
	await open_room()
	var b := boss as Senan
	var wet: int = 0 if b.halves[0].is_wet else 1
	check(b.halves[0].is_wet != b.halves[1].is_wet, "one half is flooded and the other is dry")
	b._start_wet = wet
	await start_fight()
	check(b._walls.size() == 1, "the door is sealed")
	quiet()
	# The wheel without its plate, then with it.
	put(b.halves[wet].wheel_place())
	await wait(3.0)
	check(b.halves[wet].is_wet and b.halves[wet].turned == 0.0, "a wheel without its plate slips back")
	put(b.halves[wet].plate_place())
	await wait(0.3)
	check(b.halves[wet].plate_down > 0.0, "standing on the plate holds it down")
	put(b.halves[wet].wheel_place())
	await wait(2.4)
	if Game.party_size == 1:
		check(not b.halves[wet].is_wet and b.halves[1 - wet].is_wet, "alone, the plate stays down long enough to turn the wheel")
	else:
		check(b.halves[wet].is_wet, "in a party the plate comes up as you step off")
		b.global_position = b.halves[wet].plate_place() + Vector3(0, 0.1, 0)
		await wait(2.6)
		check(not b.halves[wet].is_wet, "but Senan himself can hold it")
	wet = 1 - wet
	await wait(5.5)
	# Pull the Plug takes you from the water.
	put(b.halves[wet].global_position)
	await wait(0.5)
	check(player.auras.has(&"wading"), "the water slows you")
	b.global_position = b.halves[1 - wet].global_position
	player.health = player.max_health
	b._pull_the_plug()
	await wait(b.f("plug_cast") + b.f("plug_pull_seconds") + 0.3)
	check(absf(b.get_parent().to_local(player.global_position).x) < 4.0, "the drain drags you to the grate")
	check(player.health < player.max_health - 2000.0, "and hurts a lot (%d)" % (player.max_health - player.health))
	check(b.party().size() > 0 and get_tree().get_nodes_in_group(&"enemies").filter(func(e: EnemyBase) -> bool: return e is Enemy and b._spawned.has(e)).size() == int(b.f("dwellers")), "%d drain-dwellers climb out" % int(b.f("dwellers")))
	b._cleanup()
	await wait(9.0)
	check(b.halves[wet].is_wet and b.halves[wet].water.level > 0.5, "the half fills again")
	# His own medicine.
	b.global_position = b.halves[wet].global_position
	put(b.halves[1 - wet].plate_place())
	await wait(0.2)
	b.halves[0].locked = 0.0
	b.halves[1].locked = 0.0
	b._pull_the_plug()
	b._wheel_turned(1 - wet)
	check(b.stunned_left > 4.0 and b.own_medicine == 1, "changing the water during the cast stuns him")
	await wait(6.0)
	check(b.stunned_left <= 0.0, "he gets up again")
	# Foul air.
	var dry: SluiceHalf = b.halves[wet]
	check(not dry.is_wet, "that half is dry now")
	dry.air = b.f("air_safe_seconds") + 3.0
	put(dry.global_position + Vector3(0, 0, 8))
	player.health = player.max_health
	await wait(2.2)
	check(player.health < player.max_health, "old air hurts (%d in 2s)" % (player.max_health - player.health))
	b.global_position = dry.global_position
	b._on_damaged(HitInfo.make(10, &"lightning"))
	check(dry.air < 1.0, "lightning burns the air clean")
	# Both gates.
	b.health = b.max_health * 0.3
	await wait(0.5)
	check(b.both_gates, "both gates open at 35%")
	put(room.to_global(Vector3(0, 0, 60)))
	b.reset_boss()
	await wait(0.5)
	check(not b.both_gates and b.halves[0].is_wet != b.halves[1].is_wet and b._walls.is_empty(), "a wipe puts the hall back")
	await finish_fight()


func moments() -> Dictionary:
	var b := boss as Senan
	return {
		"key": func() -> void:
			quiet()
			put(room.to_global(Vector3(6, 0, 4)))
			b.halves[0].air = 34.0
			b.halves[1].air = 34.0
			await wait(3.0)
			b._sluice_key(player)
			await wait(1.7),
		"plug": func() -> void:
			await wait(2.0)
			put(b.half_at(player.global_position).plate_place() if b.half_at(player.global_position) != null else room.to_global(Vector3(8, 0, 6)))
			b._pull_the_plug()
			await wait(1.5),
	}

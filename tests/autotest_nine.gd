extends "res://tests/boss_room_test.gd"
## The choir (salt-court NB30 to NB39).
##   godot --headless --path . res://tests/boss_room.tscn -- --autotest=nine [--party=5]


func make_room() -> BossRoom:
	return NineRoom.new()


func one(voice: StringName) -> Singer:
	return (boss as TheNine).alive(voice)[0]


## Turns the camera so the singer is in the middle of the screen, or straight behind.
func look(s: Singer, away: bool = false) -> void:
	var to := s.global_position - player.global_position
	player.camera_yaw = atan2(-to.x, -to.z) + (PI if away else 0.0)
	player.camera_pitch = -0.1


func still_singers() -> void:
	for s in (boss as TheNine).singers:
		s.set_physics_process(false)
		s._strike_in = 9999.0


func go() -> void:
	await open_room()
	var b := boss as TheNine
	var least: int = [6, 6, 7, 8, 9][Game.party_size - 1]
	check(b.singers.size() >= least and b.singers.size() <= mini(least + 1, 9), "%d singers fight in a party of %d" % [b.singers.size(), Game.party_size])
	for voice in TheNine.VOICES:
		check(b.alive(voice).size() >= 2, "at least two %s voices" % voice)
	one(&"low").take_hit(HitInfo.make(10, &"physical", &"", "Test", player))
	await wait(0.2)
	check(b.is_engaged, "hitting one singer starts the fight with all of them")
	quiet()
	still_singers()
	put(room.to_global(Vector3(2, 0, 2)))
	# Lullaby: stand still and sleep.
	one(&"low").sing()
	await wait(3.0)
	check(player.auras.value(&"sleepy") > 0.2, "standing still makes you slow (%d%%)" % (player.auras.value(&"sleepy") * 100.0))
	await wait(7.4)
	check(player.auras.has(&"stunned"), "and at the end you fall asleep")
	player.auras.remove(&"stunned")
	one(&"low").sing()
	# Lullaby totals stationary time each frame. Exercise actual strafing
	# instead of teleporting once every seven frames and standing between.
	player.camera_yaw = room.rotation.y
	var start := player.global_position
	var farthest := 0.0
	for i in 20:
		var action := &"move_left" if i % 2 == 0 else &"move_right"
		Input.action_press(action)
		await wait(0.5)
		Input.action_release(action)
		farthest = maxf(farthest, player.global_position.distance_to(start))
	check(farthest > 1.0 and b.singing(&"low").is_empty(), "the player strafed through the full cast")
	check(not player.auras.has(&"stunned"), "moving keeps you awake")
	# Serenade: everyone walks.
	var siren := one(&"middle")
	for s in b.singers:
		s.global_position = room.to_global(Vector3(randf_range(-9, 9), 0.1, 15))
	siren.global_position = room.to_global(Vector3(0, 0.1, -9))
	put(room.to_global(Vector3(0, 0, 0)))
	player.health = player.max_health
	siren.sing()
	await wait(1.0)
	check(siren.interrupt() and not siren.is_casting(), "her song can be interrupted")
	siren.auras.remove(&"locked_out")
	siren.sing()
	await wait(6.4)
	check(player.auras.has(&"charmed") and not player.can_act(), "sung to the end, you walk to her")
	await wait(3.4)
	check(player.health < player.max_health - 2000.0, "and reaching her hurts (%d)" % (player.max_health - player.health))
	check(b.serenades == 1, "it counts against Perfect Pitch")
	# Shriek: look or don't.
	var high := one(&"high")
	high.global_position = room.to_global(Vector3(0, 0.1, -10))
	put(room.to_global(Vector3(0, 0, 4)))
	player.auras.remove(&"stunned")
	look(high, true)
	high.sing()
	await wait(2.5)
	check(not player.auras.has(&"shriek"), "looking away, you hear nothing")
	look(high)
	await wait(1.5)
	check(player.auras.value(&"shriek") > 0.3, "looking at her fills your head (%d%%)" % (player.auras.value(&"shriek") * 100.0))
	await wait(1.8)
	check(player.auras.has(&"stunned"), "after three seconds you can't move")
	await wait(3.0)
	# Songs at once.
	player.auras.remove(&"stunned")
	for voice in TheNine.VOICES:
		b.timers[voice] = 0.0
	await wait(0.4)
	check(b.singing().size() == int(b.f("songs_at_once")), "%d songs at once at most" % int(b.f("songs_at_once")))
	for s in b.singers:
		s.interrupt()
	# A voice that is gone stays silent.
	quiet()
	for s in b.alive(&"middle"):
		s.take_hit(HitInfo.make(s.health * 20.0, &"physical", &"", "Test", player))
	b.timers[&"middle"] = 0.0
	await wait(1.0)
	check(b.singing(&"middle").is_empty() and "Middle silent" in b.phase_name(), "with her last singer a voice is gone")
	put(room.to_global(Vector3(0, 0, 60)))
	b.reset_boss()
	await wait(0.4)
	check(b.alive().size() == b.singers.size() and b._walls.is_empty() and not b.is_engaged, "after a wipe they all stand again")
	put(room.to_global(Vector3(0, 0, 4)))
	await wait(0.3)
	check(b.is_engaged, "walking in starts it again")
	for s in b.singers:
		s.take_hit(HitInfo.make(s.health * 20.0, &"physical", &"", "Test", player))
	await wait(0.5)
	check(b.is_dead and b._walls.is_empty(), "the choir falls with its last singer")
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func pick() -> EnemyBase:
	var b := boss as TheNine
	for voice: StringName in [&"middle", &"low", &"high"]:
		var list := b.alive(voice)
		if not list.is_empty():
			list.sort_custom(func(x: Singer, y: Singer) -> bool: return x.health < y.health)
			return list[0]
	return null


## A step now and then while a lullaby plays, and no looking at a shriek.
func think() -> bool:
	var b := boss as TheNine
	if player.auras.has(&"charmed") or player.auras.has(&"stunned"):
		return true
	if not b.singing(&"high").is_empty():
		look(b.singing(&"high")[0], true)
		return true
	if not b.singing(&"low").is_empty() and int(b.fight_time()) % 3 == 0:
		var a := b.fight_time()
		player.global_position += Vector3(sin(a), 0, cos(a)) * Player.SPEED * player.slow_multiplier() / 60.0
		return true
	return false


func moments() -> Dictionary:
	return {
		"songs": func() -> void:
			quiet()
			still_singers()
			put(room.to_global(Vector3(0, 0, 3)))
			one(&"low").global_position = room.to_global(Vector3(-3, 0.1, -3))
			one(&"middle").global_position = room.to_global(Vector3(3, 0.1, -5))
			one(&"high").global_position = room.to_global(Vector3(0, 0.1, -7))
			boss.global_position = one(&"high").global_position
			for v in TheNine.VOICES:
				one(v).face_toward(player.global_position)
				one(v).sing()
			look(one(&"high"))
			await wait(2.4),
	}

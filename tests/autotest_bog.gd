extends Node
## Checks Wispmire Hollow's bog rules in the Bog Yard test room (spec task WT1, W1 to W5).
## Prints "ok" or "FAIL" per check and exits 1 on a failure. Run once per class:
##   godot --headless --path . -- --autotest=bog [--class=ogham_seer|barrow_knight] --fixed-fps 60

var failures: int = 0


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)


## Saves a picture to user://screenshots when the game runs with a window.
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://screenshots/%s.png" % name)
	print("screenshot ", name)


func look_at_point(p: Player, at: Vector3) -> void:
	p.camera_yaw = atan2(-(at.x - p.global_position.x), -(at.z - p.global_position.z))
	p.rotation.y = p.camera_yaw
	p.camera_pitch = -0.2


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func dummies(label: String) -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for e in player().targeting.alive_enemies():
		if e.display_name == label:
			list.append(e)
	return list


func place(p: Player, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	await wait(0.2)


func run() -> void:
	await wait(0.5)
	Game.go_to_bog_yard()
	await wait(1.0)
	var p := player()
	var bog := BogController.active(get_tree())
	check(bog != null and p != null, "Bog Yard loads with a BogController and a player")
	if bog == null or p == null:
		get_tree().quit(1)
		return
	var peat := dummies("Peat Dummy")
	var stone := dummies("Stone Dummy")
	var fogged := dummies("Fog Dummy")

	look_at_point(p, Vector3(0, 0, -10))
	await wait(1.0)
	await shot("bog_arrival")
	# W3 Grounded
	check(bog.is_grounded(peat[0].global_position), "W3 a dummy in the bog pool is Grounded")
	check(not bog.is_grounded(stone[0].global_position), "W3 a dummy on the stone platform is not Grounded")
	if p.combat is StormcallerCombat:
		var sc := p.combat as StormcallerCombat
		var bolt := sc.ability(&"lightning_bolt")
		await place(p, Vector3(0, 0.3, 4))
		p.auras.apply(&"maelstrom", 30.0)  # every arc lands, so the result doesn't depend on luck
		look_at_point(p, Vector3(0, 0, -6))
		check(sc.lightning_hit(stone[0], bolt.damage, bolt.chain_targets, bolt, p.hand_position()) == 3,
			"W3 on stone, lightning arcs through all 3 Soaked dummies")
		check(sc.lightning_hit(peat[0], bolt.damage, bolt.chain_targets, bolt, p.hand_position()) == 1,
			"W3 on peat, lightning hits its target and doesn't arc")
		await wait(0.05)
		await shot("bog_lightning_stone_vs_peat")
		p.auras.remove(&"maelstrom")

	# W1 and W2 fog sight
	await place(p, Vector3(0, 0.3, 18))
	check(is_equal_approx(bog.sight_from(p.global_position), 25.0), "W1 the arrival pad is in Light fog (25m)")
	check(not p.targeting.can_see(fogged[0]), "W1 can't lock a dummy 66m away in fog")
	await place(p, Vector3(0, 0.3, -36))
	check(is_equal_approx(bog.sight_from(p.global_position), 15.0), "W1 the north area is Heavy fog (15m)")
	var near := fogged[0] if fogged[0].global_position.z > fogged[1].global_position.z else fogged[1]
	var far := fogged[1] if near == fogged[0] else fogged[0]
	check(p.targeting.can_see(near), "W1 can lock a dummy 12m away in Heavy fog")
	check(not p.targeting.can_see(far), "W1 can't lock a dummy 23m away in Heavy fog")
	p.camera_yaw = atan2(-(near.global_position.x - p.global_position.x), -(near.global_position.z - p.global_position.z))
	p.rotation.y = p.camera_yaw
	p.targeting.clear_target()
	p.targeting.tab_target()
	check(p.targeting.current_target == near, "W1 Tab picks the dummy inside sight range")
	await wait(1.5)
	await shot("bog_heavy_fog")
	await place(p, Vector3(14, 0.3, -42))
	check(bog.in_clear_patch(p.global_position) and p.targeting.can_see(far), "W2 at the standing stone, fog doesn't limit sight")
	look_at_point(p, far.global_position)
	await wait(2.5)
	await shot("bog_clear_patch")
	Game.difficulty = &"hard"
	await place(p, Vector3(0, 0.3, -36))
	check(is_equal_approx(bog.sight_from(p.global_position), 10.0), "W1 Hard mode: Heavy fog drops to 10m")
	Game.difficulty = &"normal"

	# W5 Mire Grip
	await place(p, Vector3(-14, 0.3, 10))
	await wait(3.0)
	check(not p.auras.has(&"mire_grip"), "W5 not gripped after 3s still on peat")
	await wait(1.5)
	check(p.auras.has(&"mire_grip") and p.slow_multiplier() < 1.0, "W5 gripped and slowed after 4s still on peat")
	await shot("bog_mire_grip")
	await place(p, Vector3(-14, 0.3, 14))
	await wait(0.1)
	check(not p.auras.has(&"mire_grip"), "W5 moving 4m frees you")
	await place(p, Vector3(0, 0.3, 20))
	await wait(4.5)
	check(not p.auras.has(&"mire_grip"), "W5 standing still on stone never grips")

	# W4 Taking root (the class's own ground effect)
	if p.combat is OghamSeerCombat:
		var seer := p.combat as OghamSeerCombat
		var a := seer.ability(&"raise_ogham_stone")
		seer.cast_point = Vector3(-14, 0, 10)
		seer._raise_stone(a)
		var on_peat: GroundZone = seer.stones.back()
		seer.cast_point = Vector3(12, 0, -6)
		seer._raise_stone(a)
		var on_stone: GroundZone = seer.stones.back()
		check(is_equal_approx(on_peat.duration, a.buff_duration + 4.0), "W4 an Ogham Stone on peat lasts 4s longer")
		check(is_equal_approx(on_stone.duration, a.buff_duration), "W4 an Ogham Stone on stone lasts its normal time")
	if p.combat is BarrowKnightCombat:
		var knight := p.combat as BarrowKnightCombat
		var a := knight.ability(&"rot_field")
		knight.cast_point = Vector3(-14, 0, 10)
		knight._rot_field(a)
		var on_peat := _newest_zone()
		knight.cast_point = Vector3(12, 0, -6)
		knight._rot_field(a)
		var on_stone := _newest_zone()
		check(on_peat != null and is_equal_approx(on_peat.duration, a.buff_duration + 3.0), "W4 a Rot Field on peat lasts 3s longer")
		check(on_stone != null and is_equal_approx(on_stone.duration, a.buff_duration), "W4 a Rot Field on stone lasts its normal time")

	print("BOG DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _newest_zone() -> GroundZone:
	var found: GroundZone = null
	for c in get_tree().current_scene.get_children():
		if c is GroundZone and not c.is_queued_for_deletion():
			found = c
	return found

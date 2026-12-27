extends Node
## Plays Saltgrave Barrow by itself with god mode on, to check that every section, boss and
## mechanic runs without script errors. Saves screenshots to user://screenshots.
## Run with:  godot --path . res://scenes/saltgrave_barrow.tscn -- --autotest=dungeon
## Add --class=barrow_knight or --class=ogham_seer to play another class.
## Add --one-shot to test the F10 one-shot mode (every hit kills; A80).

const ClassBot = preload("res://tests/class_bot.gd")

var shots_dir := "user://screenshots"
var failures: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	# One bot fights for the whole party (`--party=5`).
	Game.debug_damage_multiplier = 4.0 * Game.dungeon_data().health_by_party_size[Game.party_size - 1]
	if OS.get_cmdline_user_args().has("--one-shot"):
		Game.debug_damage_multiplier = 1.0
		Game.debug_one_shot = true
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, name])
	print("screenshot ", name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func dungeon() -> DungeonRun:
	return get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun


func alive_enemies() -> Array[EnemyBase]:
	return player().targeting.alive_enemies()


## Each class's simple rotation lives in tests/class_bot.gd. Pick a class with -- --class=NAME.
func fight_step(target: EnemyBase) -> void:
	ClassBot.step(player(), target, false)


## Which enemy to fight next. Default: the nearest. Smarter tests override it.
func choose_target(candidates: Array[EnemyBase]) -> EnemyBase:
	var best: EnemyBase = null
	for e in candidates:
		if best == null or e.global_position.distance_to(player().global_position) < best.global_position.distance_to(player().global_position):
			best = e
	return best


func clear_enemies_near(center: Vector3, radius: float, max_seconds: float) -> void:
	var t := 0.0
	while t < max_seconds:
		var candidates: Array[EnemyBase] = []
		for e in alive_enemies():
			if e is TrainingDummy:
				continue
			if e.global_position.distance_to(center) > radius:
				continue
			candidates.append(e)
		var best := choose_target(candidates)
		if best == null:
			return
		var p := player()
		if p.global_position.distance_to(best.global_position) > 20.0:
			p.global_position = best.global_position + Vector3(0, 0.5, 10)
		fight_step(best)
		await wait(0.1)
		t += 0.1


func run() -> void:
	await wait(1.0)
	var p := player()
	var d := dungeon()
	await shot("dungeon_start")
	# Cove trash
	await clear_cove()
	check(d.sections[0]["packs"].all(func(pk: Pack) -> bool: return pk.is_cleared), "every pack in the cove is cleared")
	await shot("cove_after")
	# Brannoc
	await boss_fight(d.bosses[0], Vector3(0, 0.5, -62), "brannoc")
	# Stair
	await clear_enemies_near(Vector3(0, 0, -125), 30.0, 80.0)
	print("stair water level ", (d as SaltgraveRun).stair_water.level)
	await shot("stair_after")
	# Hall + stone circle
	p.global_position = Vector3(-10, 0.5, -170)
	await wait(6.0)
	var circle := get_tree().get_first_node_in_group(&"player").get_parent().find_children("*", "StoneCircle", true, false)
	if not circle.is_empty():
		var sc := circle[0] as StoneCircle
		print("stone circle state ", sc.state, " order ", sc.order)
		for i in sc.order:
			p.global_position = sc.stones[i].global_position + Vector3(0, 0.5, 0.8)
			await wait(0.4)
			p.global_position = sc.global_position + Vector3(0, 0.5, 5)
			await wait(0.3)
		print("stone circle state after ", sc.state, " blessing ", p.auras.has(&"seers_blessing"))
	await clear_enemies_near(Vector3(0, 0, -175), 30.0, 80.0)
	await shot("hall_after")
	# Morrigh
	await boss_fight(d.bosses[1], Vector3(0, 0.5, -212), "morrigh")
	# Causeway
	p.global_position = Vector3(0, 1.0, -248)
	await wait(1.0)
	await clear_enemies_near(Vector3(0, 0, -270), 30.0, 80.0)
	await shot("causeway_after")
	# Hrafnkel
	await boss_fight(d.bosses[2], Vector3(0, 0.5, -312), "hrafnkel")
	await wait(1.0)
	print("feats ", d.feats)
	print("time ", d.elapsed())
	check(d.end_time > 0.0, "the run counts as cleared")
	check(d.hud.summary_visible(), "the end-of-run summary shows")
	print(d.summary_text())
	await shot("cleared")
	await finish_run()


func clear_cove() -> void:
	player().global_position = Vector3(0, 0.5, -8)
	await wait(0.5)
	await clear_enemies_near(Vector3(0, 0, -30), 30.0, 60.0)


## What happens when the run is over. The co-op run (autotest_coop_run.gd) ends in its own way.
func finish_run() -> void:
	print("AUTOTEST DONE: %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func boss_fight(boss: BossBase, stand: Vector3, label: String) -> void:
	var p := player()
	p.global_position = stand
	await wait(1.0)
	check(boss.is_engaged, label + " engages when you walk in")
	var t := 0.0
	var shot_taken := false
	while not boss.is_dead and t < 240.0:
		# Kill adds first (ghosts, huscarls).
		var add: EnemyBase = null
		for e in alive_enemies():
			if e != boss and e.global_position.distance_to(boss.arena_center) < 30.0:
				add = e
		fight_step(add if add != null else boss)
		if not shot_taken and t > 6.0:
			shot_taken = true
			await shot(label + "_fight")
		if boss is Hrafnkel:
			await hrafnkel_mechanics(boss as Hrafnkel)
		if boss is Morrigh and boss.is_casting():
			p.combat.casting = null
		await wait(0.1)
		t += 0.1
	check(boss.is_dead, "%s dies (%.0fs, phase %d)" % [label, t, boss.phase])


func hrafnkel_mechanics(h: Hrafnkel) -> void:
	var p := player()
	if p.carrying == &"" :
		for n in get_tree().get_nodes_in_group(&"interactables"):
			if n is RunePickup and is_instance_valid(n):
				p.global_position = (n as RunePickup).global_position + Vector3(0, 0.5, 0)
				await wait(0.3)
				print("picked ", p.carrying, " phase ", h.phase)
				break
	if p.carrying == &"name_rune" and h.runestone.active:
		p.global_position = h.runestone.global_position + Vector3(0, 0.1, 3)
		await wait(0.6)
		h.runestone.interact(p)
		await wait(2.4)
		print("carved ", h.names_carved, " named ", h.named)
	if p.auras.has(&"bindrune_seal"):
		p.global_position = h.graves[3].global_position + Vector3(0, 0.5, 0)
		await wait(0.3)
		print("seal broken ", not p.auras.has(&"bindrune_seal"))

extends Node
const ClassBot = preload("res://tests/class_bot.gd")
## Plays Cairnmoor by itself (zone spec Z1 to Z18): every event and both branches of the raid
## chain, a squall with shelter, the cairn stone bonus and rewards. Prints a summary and exits
## with code 1 if anything failed. Run with:
##   godot --headless --path . res://scenes/cairnmoor.tscn -- --autotest=moor --fixed-fps 60
## Without --headless it also saves screenshots to user://screenshots.

var shots_dir := "user://screenshots"
var failures: int = 0
var checks: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
	print("  %s %s" % ["ok  " if cond else "FAIL", what])


func shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, shot_name])
	print("screenshot ", shot_name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func level() -> Node:
	return get_tree().current_scene


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func director() -> ZoneDirector:
	return level().get_node(^"ZoneDirector") as ZoneDirector


func site(n: StringName) -> EventSite:
	return director().sites[n]


func move_to(at: Vector3, yaw: float = 0.0) -> void:
	var p := player()
	p.global_position = at + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	p.camera_yaw = yaw
	await wait(0.2)


## Hits every living event enemy at the site as the player, a few times a second, until the event
## ends or the time runs out. Damage counts toward the player's contribution like real hits.
func fight(s: EventSite, seconds: float, damage: float = 4000.0) -> void:
	var t := 0.0
	while t < seconds and s.is_busy():
		for e in s.enemies:
			if is_instance_valid(e) and not e.is_dead:
				e.take_hit(HitInfo.make(damage, &"physical", &"autotest", "Autotest", player()))
				break
		await wait(0.25)
		t += 0.25


func dust() -> int:
	return Game.bag.count_of("Rune Dust")


func run() -> void:
	await wait(1.0)
	var d := director()
	check(d != null and d.sites.size() == 4, "Z1 Cairnmoor loads with 4 event sites")
	check(is_equal_approx(Game.enemy_health_scale(), d.zone.health_by_party_size[0]), "Z4 enemies use the zone's own scaling table")
	await move_to(Vector3(0, 0, 50))
	await shot("moor_arrival")

	# ---- Event 1, success branch: defend the Shieling, then Drive Them to the Sea.
	var before := dust()
	await move_to(Vector3(4, 0, 6), 0.6)
	check(d.start_event(&"shieling_raid"), "Z9 Raiders at the Shieling starts")
	await wait(3.0)
	await shot("moor_shieling_raid")
	var shieling := site(&"shieling")
	check(shieling.participants().size() == 1, "Z9 standing near the hut makes you a participant")
	await fight(shieling, 120.0)
	check(shieling.logic.succeeded(), "Z11 beating every wave with the hut standing succeeds")
	check(dust() > before, "Z16 a reward lands in the bag (%d Rune Dust now)" % dust())
	await wait(0.5)
	var wreck := site(&"wreck_point")
	check(wreck.is_busy() and wreck.logic.data.id == &"drive_to_sea", "Z10 success starts Drive Them to the Sea")
	await move_to(Vector3(36, 0, -6), 1.2)
	await shot("moor_wreck_point")
	await fight(wreck, 60.0, 8000.0)
	check(wreck.logic.succeeded(), "Z14 killing the captain's crew succeeds")

	# ---- Event 1, failure branch: the hut burns, then Retake the Shieling.
	await move_to(Vector3(0, 0, 50))
	check(d.start_event(&"shieling_raid"), "Z10 the raid can start again")
	await wait(1.0)
	shieling.structure.health = 50.0
	await wait(12.0)
	check(not shieling.logic.is_running() or shieling.logic.data.id == &"retake_shieling", "Z11 the hut reaching 0 health ends the raid")
	await wait(0.5)
	check(shieling.is_busy() and shieling.logic.data.id == &"retake_shieling", "Z10 failure starts Retake the Shieling")
	await move_to(Vector3(4, 0, 8), 0.3)
	await shot("moor_retake")
	await fight(shieling, 60.0)
	check(shieling.logic.succeeded(), "Z14 retaking the hut succeeds")

	# ---- Event 2: Carve the Waystones.
	var ridge := site(&"waystone_ridge")
	check(d.start_event(&"carve_waystones"), "Z9 Carve the Waystones starts")
	for i in ridge.rings.size():
		await move_to(ridge.rings[i] + Vector3(2, 0, 2), -1.2)
		var guard := 0.0
		while ridge.is_busy() and ridge.logic.carve[i] < 1.0 and guard < 30.0:
			for e in ridge.enemies:
				if is_instance_valid(e) and not e.is_dead:
					e.take_hit(HitInfo.make(20000.0, &"physical", &"autotest", "Autotest", player()))
			await wait(0.25)
			guard += 0.25
		if i == 0:
			await shot("moor_waystones")
	await wait(0.3)
	check(ridge.logic.succeeded(), "Z12 carving all three waystones succeeds")
	check(player().auras.has(&"waystone_stride"), "Z18 Waystone Stride is granted")

	# ---- Squall, shelter and the Storm Aurochs.
	await move_to(Vector3(0, 0, -30))
	player().auras.remove(&"soaked")
	d._ready_at[&"storm_aurochs"] = 0.0
	d.weather.skip()
	await wait(1.0)
	check(d.weather.is_squall(), "Z5 the weather turns to a squall")
	check(player().is_soaked(), "Z6 the squall Soaks you in the open")
	var heath := site(&"open_heath")
	check(heath.is_busy() and heath.logic.data.id == &"storm_aurochs", "Z13 the Storm Aurochs arrives with the squall")
	var calf: EventEnemy = null
	for e in heath.enemies:
		if e.data.id == &"aurochs_calf":
			calf = e
	check(calf != null and calf.is_soaked(), "Z6 enemies in the open are Soaked too")
	await shot("moor_storm_aurochs")
	await move_to(Vector3(16, 0, -34))
	player().auras.remove(&"soaked")
	await wait(1.0)
	check(not player().is_soaked(), "Z7 a cairn ring keeps the squall off")
	# Z8: a ground effect raised inside a cairn ring lasts longer.
	var gz := GroundZone.new()
	gz.duration = 10.0
	level().add_child(gz)
	gz.global_position = Vector3(16, 0, -36)
	await wait(0.2)
	check(gz.duration > 14.9, "Z8 a ground effect in a cairn ring lasts 50%% longer (%.1fs)" % gz.duration)
	await move_to(Vector3(0, 0, -36), 0.0)
	await fight(heath, 60.0, 20000.0)
	check(heath.logic.succeeded(), "Z13 killing the Storm Aurochs succeeds")

	# ---- Death keeps events running (Z3, Z17).
	check(d.start_event(&"shieling_raid"), "the raid starts once more")
	await move_to(Vector3(4, 0, 6))
	Game.debug_god_mode = false
	player().die("Autotest")
	await wait(0.5)
	check(shieling.is_busy(), "Z17 dying does not fail the event")
	await wait(d.zone.respawn_seconds + 0.5)
	check(not player().is_dead and player().global_position.distance_to(Vector3(0, 0.3, 50)) < 3.0, "Z3 you respawn at the Hubward Road")
	Game.debug_god_mode = true

	# ---- Real combat: the class bot plays Drive Them to the Sea with its own rotation (god mode on),
	# to check real hits count toward contribution and to time the fight.
	await wait(1.0)
	var wreck2 := site(&"wreck_point")
	check(d.start_event(&"drive_to_sea"), "Drive Them to the Sea starts for the bot")
	await move_to(Vector3(36, 0, -12), 1.2)
	var start := Game.time
	while wreck2.is_busy() and Game.time - start < 150.0:
		var target: EnemyBase = null
		for e in wreck2.enemies:
			if is_instance_valid(e) and not e.is_dead:
				target = e
				break
		if target != null:
			ClassBot.step(player(), target, true)
		await wait(0.1)
	var me := ZoneDirector.member_id(player())
	print("bot (%s) Drive Them to the Sea: %s in %.0fs, score %.0f, tier %s" % [Game.class_title(Game.player_class),
		"success" if wreck2.logic.succeeded() else "failed", Game.time - start, float(wreck2.logic.scores.get(me, 0.0)),
		ZoneRules.TIER_NAMES[wreck2.logic.tier_of(me, d.zone.gold_fraction, d.zone.silver_fraction)]])
	check(wreck2.logic.succeeded(), "a class bot clears a kill event with its real rotation")
	check(float(wreck2.logic.scores.get(me, 0.0)) > 0.0, "Z16 real ability hits count toward contribution")

	print("\nmoor autotest: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

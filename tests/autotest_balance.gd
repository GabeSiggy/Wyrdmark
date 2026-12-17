extends "res://tests/autotest_dungeon.gd"
## Like the dungeon autotest but with no god mode and normal damage, to see whether a simple
## rotation (no dodging) survives the trash. Prints health after each pack.


func _ready() -> void:
	Game.debug_god_mode = false
	Game.debug_damage_multiplier = 1.0
	run_balance.call_deferred()


func fight_step(target: EnemyBase) -> void:
	var p := player()
	if p.health < p.max_health * 0.7:
		p.combat.try_use(8)
	if p.health < p.max_health * 0.4:
		p.combat.try_use(9)
	if target.is_casting() and target.cast_interruptible:
		p.combat.try_use(6)
	super.fight_step(target)


func run_balance() -> void:
	await wait(1.0)
	var p := player()
	var d := dungeon()
	var spots := [Vector3(0, 0.5, -8), Vector3(0, 0.5, -26), Vector3(0, 0.5, -100), Vector3(0, 0.5, -116), Vector3(0, 0.5, -132), Vector3(5, 0.5, -152), Vector3(-6, 0.5, -184), Vector3(0, 1.0, -248), Vector3(0, 1.0, -270)]
	var centers := [Vector3(-4, 0, -20), Vector3(5, 0, -38), Vector3(0, 0, -110), Vector3(0, 0, -126), Vector3(0, 0, -142), Vector3(9, 0, -160), Vector3(-6, 0, -192), Vector3(0, 0, -258), Vector3(0, 0, -282)]
	var only := int(OS.get_environment("BALANCE_PACKS")) if OS.get_environment("BALANCE_PACKS") != "" else spots.size()
	for i in mini(only, spots.size()):
		if p.is_dead:
			await wait(3.5)
		p.global_position = spots[i]
		await wait(0.5)
		var t0 := Time.get_ticks_msec() / 1000.0
		await clear_enemies_near(centers[i], 12.0, 90.0)
		print("pack %d (%s) player at %s" % [i, str(centers[i]), str(p.global_position)])
		print("pack %d done in %.0fs, health %d, deaths %d" % [i, Time.get_ticks_msec() / 1000.0 - t0, int(p.health), d.deaths])
		# Rest to full like a player would.
		await wait(6.0)
	print("BALANCE DONE deaths ", d.deaths)
	get_tree().quit()

extends "res://tests/autotest_balance.gd"
## Chain-pull test: the bot pulls every pack in an area together (as a player would on a
## timed run or a feat) and fights them all at once, with no dodging. Prints the time, the
## lowest health reached and deaths per area. Run with:
##   godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=chainpull --class=ogham_seer

var lowest_health: float = 0.0


func _ready() -> void:
	Game.debug_god_mode = false
	Game.debug_damage_multiplier = 1.0
	run_chain.call_deferred()


func fight_step(target: EnemyBase) -> void:
	var p := player()
	if not p.is_dead:
		lowest_health = minf(lowest_health, p.health)
	super.fight_step(target)


func run_chain() -> void:
	await wait(1.0)
	var p := player()
	p.damaged.connect(func(a: float) -> void: damage_taken += a)
	var d := dungeon()
	# Each area: the spot to fight from, then every pack centre in it, pulled in order.
	var areas := [
		{"name": "Cove (2 packs)", "stand": Vector3(0, 0.5, -8), "packs": [Vector3(-4, 0, -20), Vector3(5, 0, -38)]},
		{"name": "Stair (3 packs)", "stand": Vector3(0, 0.5, -100), "packs": [Vector3(0, 0, -110), Vector3(0, 0, -126), Vector3(0, 0, -142)]},
		{"name": "Hall (2 packs)", "stand": Vector3(5, 0.5, -152), "packs": [Vector3(9, 0, -160), Vector3(-6, 0, -192)]},
		{"name": "Causeway (2 packs)", "stand": Vector3(0, 1.0, -248), "packs": [Vector3(0, 0, -258), Vector3(0, 0, -282)]},
	]
	for area: Dictionary in areas:
		if p.is_dead:
			await wait(3.5)
		var deaths_before := d.deaths
		var taken_before := damage_taken
		lowest_health = p.max_health
		var t0 := Game.time
		# Pull: run past each pack so it aggroes, then back to the fighting spot.
		for c: Vector3 in area["packs"]:
			p.global_position = c + Vector3(0, 0.5, 8)
			await wait(0.6)
		p.global_position = area["stand"]
		await wait(0.3)
		var pulled := 0
		for e in alive_enemies():
			if e is Enemy and e.in_combat:
				pulled += 1
		var mid: Vector3 = area["stand"]
		await clear_enemies_near(mid, 70.0, 240.0)
		print("CHAIN %s: %d enemies pulled, done in %.0fs, lowest health %d of %d, deaths %d, damage taken %d" % [
			area["name"], pulled, Game.time - t0, int(lowest_health), int(p.max_health),
			d.deaths - deaths_before, int(damage_taken - taken_before)])
		await wait(6.0)
	print("CHAIN DONE deaths ", d.deaths)
	get_tree().quit()

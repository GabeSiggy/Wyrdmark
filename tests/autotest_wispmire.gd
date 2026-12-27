extends "res://tests/autotest_dungeon.gd"
## Plays Wispmire Hollow from the ferry landing to the queen, to check that every pack, the Lost Wake
## and all three bosses run without script errors:
##   godot --headless --fixed-fps 60 --path . res://scenes/wispmire_hollow.tscn -- --autotest=wispmire
## Add --class=barrow_knight or --class=ogham_seer, or --party=5.
## Add --fair to play it for real: no god mode, normal damage, a bot that dodges and interrupts. It prints
## how long each fight took and how often the bot died. That run is for tuning, not for tests/check.sh.

const SmartBot = preload("res://tests/smart_bot.gd")
const WispmireLevel = preload("res://scripts/levels/wispmire_hollow.gd")

var fair: bool = "--fair" in OS.get_cmdline_user_args()
var taken: float = 0.0

var bargains: int = 0


func run() -> void:
	await wait(1.0)
	var p := player()
	if fair:
		Game.debug_god_mode = false
		Game.debug_damage_multiplier = 1.0
		p.damaged.connect(func(a: float) -> void: taken += a)
	var d := dungeon()
	check(d is WispmireRun and d.sections.size() == 7, "the run has its seven areas")
	check(Game.dungeon_data().display_name == "Wispmire Hollow", "Wispmire's own scaling is in use")
	await shot("wisp_start")
	for i in d.sections.size():
		var s := d.sections[i]
		var middle := Vector3(0, 0.5, (float(s["z_start"]) + float(s["z_end"])) * 0.5)
		if s["name"] == "The Fairy Ring":
			await follow_the_wake((get_tree().current_scene as WispmireLevel).wake)
			check(p.auras.has(&"lanternlight"), "W16 following the true wisp gives Lanternlight")
		elif s["boss"] != null:
			await boss_fight(s["boss"], middle + Vector3(0, 0, 6), String((s["boss"] as BossBase).data.id))
			await wait(0.5)
		else:
			for pk: Pack in s["packs"]:
				p.global_position = pk.global_position + Vector3(0, 0.5, 9)
				await wait(0.3)
				var from := Game.time
				var deaths := d.deaths
				await clear_enemies_near(pk.global_position, 26.0, 60.0)
				if fair:
					print("FAIR %s: %.0fs, deaths %d, damage taken %d, health %d" % [pk.pack_name, Game.time - from, d.deaths - deaths, int(taken), int(p.health)])
					taken = 0.0
					await wait(10.0)
				check(pk.is_cleared, "%s is cleared" % pk.pack_name)
	check(d.checkpoint.z < -240.0, "Fiachra's death saved a checkpoint")
	check(d.end_time > 0.0, "the run counts as cleared")
	check(d.hud.results_screen.visible and RunResults.last.dungeon == "Wispmire Hollow", "RS1 the results screen shows this dungeon")
	check(bargains > 0, "W12 Síofra offered %d bargains" % bargains)
	await shot("wisp_cleared")
	print("AUTOTEST DONE: %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func follow_the_wake(w: LostWake) -> void:
	var p := player()
	p.global_position = w.global_position + Vector3(0, 0.3, 3.5)
	w.interact(p)
	var t := 0.0
	while w.state == LostWake.State.RUNNING and t < 90.0:
		# One bot can only follow one light: it stands between them and dodges the pale ones.
		p.global_position = w.global_position + w.true_at(0) - Vector3(0, 0.9, 0)
		for i in w._false.size():
			if (w.global_position + w.false_at(i)).distance_to(p.global_position) < 4.0:
				p.global_position += (p.global_position - w.global_position - w.false_at(i)).normalized() * 3.0
		if w._true.size() > 1:
			w.followed += 0.1
		if is_instance_valid(w.bearer):
			w.bearer.hits_left = 3
		await wait(0.1)
		t += 0.1
	check(w.state == LostWake.State.WON, "W16 the Lost Wake ends well (%.0fs, %d mistakes)" % [t, w.mistakes])


func fight_step(target: EnemyBase) -> void:
	var spells := player().get_node("HollowSpells") as HollowSpells
	if player().auras.has(HollowSpells.OFFER):
		bargains += 1
		if bargains % 2 == 0:
			spells.refuse()
		else:
			spells.accept()
	if fair:
		SmartBot.step(player(), target)
	else:
		super.fight_step(target)


## Copies of the boss don't have to die, and the boss can't be fought while nobody can see him.
func choose_add(boss: BossBase) -> EnemyBase:
	for e in alive_enemies():
		# Herded wisps drift past by themselves.
		if e is Enemy and not (e as Enemy).data.inert and (e as Enemy).data.special != &"herd" and e.global_position.distance_to(boss.arena_center) < 30.0:
			return e
	return null


func boss_fight(boss: BossBase, stand: Vector3, label: String) -> void:
	var p := player()
	p.global_position = stand
	await wait(1.0)
	check(boss.is_engaged, label + " engages when you walk in")
	var t := 0.0
	var shot_taken := false
	while not boss.is_dead and t < 300.0:
		if boss.auras.has(&"snuffed"):
			p.combat.casting = null
		else:
			var add := choose_add(boss)
			fight_step(add if add != null else boss)
		if fair and p.is_dead:
			print("FAIR the bot died to %s at %.0fs, boss at %d%%, phase %d" % [label, t, int(100.0 * boss.health / boss.max_health), boss.phase])
			await wait(4.0)
			Game.debug_god_mode = true
			p.global_position = stand
			Game.debug_damage_multiplier = 6.0
		if not shot_taken and t > 6.0:
			shot_taken = true
			await shot(label + "_fight")
		await wait(0.1)
		t += 0.1
	if fair:
		print("FAIR %s: %.0fs, damage taken %d" % [label, t, int(taken)])
		taken = 0.0
		Game.debug_god_mode = false
		Game.debug_damage_multiplier = 1.0
		await wait(10.0)
	check(boss.is_dead, "%s dies (%.0fs, phase %d)" % [label, t, boss.phase])

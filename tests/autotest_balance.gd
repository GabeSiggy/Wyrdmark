extends "res://tests/autotest_dungeon.gd"
## Like the dungeon autotest but with no god mode and normal damage, to see whether a simple
## rotation (no dodging) survives the trash. Prints health after each pack.


func _ready() -> void:
	Game.debug_god_mode = false
	Game.debug_damage_multiplier = 1.0
	run_balance.call_deferred()


const SmartBot = preload("res://tests/smart_bot.gd")

## `-- --smart` plays the better bot: dodges, interrupts anything, kill order, earlier cooldowns.
var smart: bool = "--smart" in OS.get_cmdline_user_args()


func fight_step(target: EnemyBase) -> void:
	if smart:
		SmartBot.step(player(), target)
	else:
		ClassBot.step(player(), target, true)


func choose_target(candidates: Array[EnemyBase]) -> EnemyBase:
	if smart and player() != null:
		return SmartBot.pick_target(candidates, player())
	return super.choose_target(candidates)


var damage_taken: float = 0.0


func run_balance() -> void:
	await wait(1.0)
	var p := player()
	ClassBot.apply_spender_flag(p.combat)
	print("spender ", ClassBot.spender(p.combat).id)
	p.damaged.connect(func(a: float) -> void: damage_taken += a)
	var d := dungeon()
	var spots := [Vector3(0, 0.5, -8), Vector3(0, 0.5, -26), Vector3(0, 0.5, -100), Vector3(0, 0.5, -116), Vector3(0, 0.5, -132), Vector3(5, 0.5, -152), Vector3(-6, 0.5, -184), Vector3(0, 1.0, -248), Vector3(0, 1.0, -270)]
	var centers := [Vector3(-4, 0, -20), Vector3(5, 0, -38), Vector3(0, 0, -110), Vector3(0, 0, -126), Vector3(0, 0, -142), Vector3(9, 0, -160), Vector3(-6, 0, -192), Vector3(0, 0, -258), Vector3(0, 0, -282)]
	var only := int(OS.get_environment("BALANCE_PACKS")) if OS.get_environment("BALANCE_PACKS") != "" else spots.size()
	for i in mini(only, spots.size()):
		if p.is_dead:
			await wait(3.5)
		p.global_position = spots[i]
		# A careful player waits for a patrol to walk past before pulling.
		if smart:
			var waited := 0.0
			while waited < 25.0 and SmartBot.patrol_near(get_tree(), centers[i], 22.0):
				await wait(0.5)
				waited += 0.5
		await wait(0.5)
		var t0 := Game.time
		await clear_enemies_near(centers[i], 12.0, 90.0)
		print("pack %d (%s) player at %s" % [i, str(centers[i]), str(p.global_position)])
		print("pack %d done in %.0fs, health %d, deaths %d, damage taken so far %d" % [i, Game.time - t0, int(p.health), d.deaths, int(damage_taken)])
		# Rest to full like a player would.
		await wait(6.0)
	print("BALANCE DONE deaths ", d.deaths)
	get_tree().quit()

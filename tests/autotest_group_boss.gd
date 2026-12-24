extends "res://tests/autotest_dungeon.gd"
## Group roles spec G13: does healing matter? A Barrow Knight tanks Brannoc in a party of 3 with
## a Striker bot, with and without a Mender bot healing. Normal damage, no god mode.
## Run with:  godot --headless --fixed-fps 60 --path . res://scenes/saltgrave_barrow.tscn -- --autotest=group_boss
## Add --no-healer for the run without the Mender. Prints the Knight's deaths and lowest health.

var no_healer: bool = false
var knight_deaths: int = 0
var lowest: float = 1.0


func _ready() -> void:
	no_healer = OS.get_cmdline_user_args().has("--no-healer")
	Game.player_class = &"barrow_knight"
	Game.party_size = 3
	Game.debug_god_mode = false
	Game.debug_damage_multiplier = 1.0
	run_group.call_deferred()


func fight_step(target: EnemyBase) -> void:
	ClassBot.step(player(), target, true)


func run_group() -> void:
	await wait(1.0)
	var p := player()
	p.died.connect(func() -> void: knight_deaths += 1)
	var files := ["res://data/party/striker.tres"]
	if not no_healer:
		files.append("res://data/party/mender.tres")
	var bots: Array[PartyBot] = []
	for f in files:
		var b := PartyBot.from_data(load(f) as PartyBotData)
		p.get_parent().add_child(b)
		b.global_position = Vector3(0, 0.2, -56) + Vector3(randf_range(-3, 3), 0, 0)
		bots.append(b)
	var boss: BossBase = dungeon().bosses[0]
	p.global_position = Vector3(0, 0.5, -62)
	await wait(1.0)
	var t := 0.0
	var taken0 := 0.0
	var taken := [0.0]
	p.damaged.connect(func(a: float) -> void: taken[0] += a)
	while not boss.is_dead and t < 300.0:
		if p.is_dead:
			await wait(3.5)
			t += 3.5
			if not boss.is_engaged:
				p.global_position = Vector3(0, 0.5, -62)
			continue
		lowest = minf(lowest, p.health / p.max_health)
		var add: EnemyBase = null
		for e in alive_enemies():
			if e != boss and e.global_position.distance_to(boss.arena_center) < 30.0:
				add = e
		fight_step(add if add != null else boss)
		await wait(0.1)
		t += 0.1
	var healed := 0.0
	var bot_deaths := 0
	for b in bots:
		healed += b.healing_done
		if b.is_dead:
			bot_deaths += 1
	print("GROUP BOSS (%s): Brannoc dead %s after %.0fs, Knight deaths %d, lowest health %d%%, Knight damage taken %d (%.0f/s), Mender healing %d, bots dead at end %d" % [
		"no healer" if no_healer else "with Mender", boss.is_dead, t, knight_deaths, int(lowest * 100.0), int(taken[0] - taken0), (taken[0] - taken0) / maxf(t, 1.0), int(healed), bot_deaths])
	get_tree().quit()

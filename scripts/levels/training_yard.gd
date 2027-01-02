extends Node3D
## The Training Yard: a practice ground with Drenched training dummies, a tide pool,
## sparring dummies that hit back, a sparring partner to heal,
## and the portals into Saltgrave Barrow.

var player: Player
var hud: Hud


func _ready() -> void:
	YardScenery.new().build(self)
	_build_ground()
	_spawn_dummies()
	_build_portals()
	_build_sparring_corner()
	var bench := CarvingBench.new()
	add_child(bench)
	bench.position = Vector3(12, 0, 14)
	bench.rotation.y = -PI / 2.0
	_build_weekly_board()
	_build_balance_stone()
	var four := FourSpellsStone.new()
	four.name = "FourSpellsStone"
	add_child(four)
	four.position = Vector3(6, 0, 8.5)
	four.rotation_degrees.y = -35.0
	if Game.player_class == &"stephens_reiver" and FourSpells.on:
		_build_range()
	# Compare the hit looks (combat look spec CL23).
	var trial := HitTrial.new()
	trial.name = "HitTrial"
	add_child(trial)
	trial.position = Vector3(23.5, 0, 2)
	trial.rotation.y = -PI * 0.5
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.2, 14)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.2, 14), Vector3(-2.5, 0.2, 14), Vector3(2.5, 0.2, 14), Vector3(-1.3, 0.2, 12), Vector3(1.3, 0.2, 12)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	# The party export includes the practice rooms. Earlier exports may omit them.
	var practice_menu := "res://tools/creative/party/menu.gd"
	if ResourceLoader.exists(practice_menu):
		add_child(load(practice_menu).new())
		Game.announce("Glassmere practice    •    Host presses F6 for five fights and the Great Sluice.", Color(0.77,0.95,0.89))
	player.died.connect(_on_player_died)
	# First-time tutorial (settings spec S16); it hides itself once done or skipped.
	var tutorial := TrainingTutorial.new()
	tutorial.name = "Tutorial"
	tutorial.setup(player, hud)
	add_child(tutorial)
	# It teaches the twelve-key bar.
	if FourSpells.on:
		tutorial.queue_free()
	# {ability_id} in a hint shows that ability's key, so rebinding changes the tip too.
	var cd := ClassData.of(Game.player_class)
	var on_trial := Game.class_trial and cd.trial_script != null
	var hint := cd.trial_hint if on_trial else cd.yard_hint
	if FourSpells.on:
		hint = "Four spells: hold left click, every third hit builds. Right click stops a cast. %s to %s are your spells, %s moves you. Press %s to choose others." % [
			Settings.key_for(&"ability_1"), Settings.key_for(&"ability_4"), Settings.key_for(&"dash"), Settings.key_for(&"toggle_loadout")]
		if player.combat is StephensReiverCombat:
			hint = (player.combat as StephensReiverCombat).yard_hint()
	for a: AbilityData in player.combat.pool.values():
		hint = hint.replace(" {%s}" % a.id, player.combat.key_hint(a.id))
	Game.announce("Training Yard (%s). %s" % [cd.trial_title if on_trial else cd.title, hint], Color(0.7, 0.9, 1.0))


func _build_ground() -> void:
	Scenery.block(self, Vector3(80, 1, 80), Vector3(0, -0.5, 0))
	# The palisade around the yard. What it looks like is in scripts/scenery/yard_scenery.gd.
	for i in 40:
		var a := TAU * (i + 0.5) / 40.0
		Scenery.block(self, Vector3(5.7, 6.0, 0.8), Vector3(cos(a) * YardScenery.RING, 3.0, sin(a) * YardScenery.RING), 90.0 - rad_to_deg(a))
	for p in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-18, 0, 6), Vector3(18, 0, 6)]:
		Scenery.block_round(self, 0.8, 3.5, p)
	Greybox.label(self, "TRAINING YARD", Vector3(0, 5, -16), 96)
	Greybox.label(self, "Lone dummy: chains need Soaked\nenemies within 10m of each other", Vector3(-22, 4.4, -13), 32).visibility_range_begin = 13.0
	# A tide pool: standing in it Soaks you (and dummies pulled into it).
	var pool := WaterZone.new()
	pool.foam = 0.3
	pool.ripple = 0.5
	pool.size = Vector3(10, 0, 8)
	pool.level = 0.3
	add_child(pool)
	pool.position = Vector3(16, 0, -2)
	Greybox.label(self, "Tide pool: stand in water 2s\nto become Soaked", Vector3(16, 2.5, -2), 40)


func _spawn_dummies() -> void:
	# A pack of 5 close together, so lightning can chain between them.
	var pack: Array[Vector3] = [Vector3(0, 0, -6), Vector3(-3.5, 0, -8), Vector3(3.5, 0, -8), Vector3(-2, 0, -11), Vector3(2, 0, -11)]
	for p in pack:
		_dummy(p, "Training Dummy")
	# A lone dummy out of chain range.
	_dummy(Vector3(-22, 0, -10), "Lone Dummy")
	# Two dummies standing in the tide pool are always Soaked.
	var d1 := _dummy(Vector3(14, 0, -3), "Drenched Dummy")
	var d2 := _dummy(Vector3(18, 0, -1), "Drenched Dummy")
	d1.permanently_soaked = true
	d2.permanently_soaked = true


## Far and moving targets, one that mumbles a spell to stop, and the rack with his other guns
## (specs/stephens-reiver SR13).
func _build_range() -> void:
	for i in 3:
		var d := _dummy(Vector3(-9 + i * 9, 0, -22 - (i % 2) * 5), "Wandering Dummy")
		d.patrol = Vector3(6.0, 0, 0) if i % 2 == 0 else Vector3(-9.0, 0, 0)
	_dummy(Vector3(-12, 0, -16), "Mumbling Dummy").mumbles = true
	var weak := _dummy(Vector3(10, 0, -14), "Frail Dummy")
	weak.max_health = 9000.0
	weak.health = weak.max_health
	var rack := GunRack.new()
	rack.name = "GunRack"
	add_child(rack)
	rack.position = Vector3(-3.6, 0, 11.5)
	rack.rotation_degrees.y = 25.0


func _dummy(at: Vector3, label: String) -> TrainingDummy:
	var d := TrainingDummy.new()
	d.display_name = label
	add_child(d)
	d.global_position = at
	d.spawn_position = at
	d.face_toward(Vector3(0, 0, 14))
	return d


func _build_portals() -> void:
	var normal := Portal.new()
	normal.destination = &"saltgrave_normal"
	normal.title = Portal.OLD_BARROW
	add_child(normal)
	normal.position = Vector3(-22, 0, 18)
	var marked := Portal.new()
	marked.destination = &"saltgrave_mark"
	marked.title = Portal.OLD_BARROW + " (Mark %d)" % Game.portal_mark()
	marked.color = Color(0.9, 0.35, 0.3)
	add_child(marked)
	marked.position = Vector3(8, 0, 24)
	# The Mark Stone picks which Mark the red portal opens (mark ladder spec L1).
	var stone := MarkStone.new()
	stone.portal = marked
	add_child(stone)
	stone.position = Vector3(12.5, 0, 22)
	# Test room for dungeon 2's bog rules (Wispmire spec WT1).
	if ResourceLoader.exists(Game.BOG_YARD):
		var bog := Portal.new()
		bog.destination = &"bog_yard"
		bog.title = "Bog Yard (Wispmire test)"
		bog.color = Color(0.55, 0.8, 0.45)
		add_child(bog)
		bog.position = Vector3(22, 0, 18)
	var court := Portal.new()
	court.destination = &"salt_court"
	court.title = Portal.CITY
	court.color = Portal.CITY_COLOR
	add_child(court)
	court.position = Vector3(-8, 0, 24)
	var home := Portal.new()
	home.destination = &"runewick"
	home.title = "Return to Hawmoor"
	home.color = Color(1.0, 0.8, 0.45)
	add_child(home)
	home.position = Vector3(0, 0, 30)


## In sight of where you arrive: try the trial version of your class (balance-knight spec BK10).
func _build_balance_stone() -> void:
	var stone := BalanceStone.new()
	stone.name = "BalanceStone"
	add_child(stone)
	stone.position = Vector3(-6, 0, 8.5)
	stone.rotation_degrees.y = 35.0


## West side: the Mirror, two sparring dummies that hit back and a sparring partner
## who keeps taking damage, for tank and healer practice.
func _build_sparring_corner() -> void:
	# The Mirror: change your look (cosmetics spec K6).
	var mirror := Mirror.new()
	add_child(mirror)
	mirror.position = Vector3(-30, 0, 20)
	mirror.rotation_degrees.y = 60.0
	for p: Vector3 in [Vector3(-24, 0, 4), Vector3(-27, 0, 7)]:
		var d := _dummy(p, "Sparring Dummy")
		d.hit_back_damage = 450.0
		d.body_color = Color(0.6, 0.35, 0.3)
	var ally := TrainingAlly.new()
	add_child(ally)
	ally.position = Vector3(-20, 0, 12)
	Greybox.label(self, "Sparring dummies hit back (tanks)\nThe partner needs healing (healers)", Vector3(-24, 3.6, 9), 36)
	# East side: the Group Drill stone (group roles spec G12).
	var drill := GroupDrill.new()
	drill.name = "GroupDrill"
	add_child(drill)
	drill.position = Vector3(22, 0, 20)


## WG9.2: the Weekly Board, beside the path to the portals (the hub town takes it over later).
func _build_weekly_board() -> void:
	var board := WeeklyBoard.new()
	board.name = "WeeklyBoard"
	add_child(board)
	board.position = Vector3(6, 0, 18)
	board.rotation_degrees.y = 180.0


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	player.respawn()
	player.combat.reset_for_respawn()

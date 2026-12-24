extends Node3D
## The Training Yard: a practice ground with Drenched training dummies, a tide pool,
## class stones to switch class, sparring dummies that hit back, a sparring partner to heal,
## and the portals into Saltgrave Barrow.

var player: Player
var hud: Hud


func _ready() -> void:
	Greybox.environment(self, Color(0.25, 0.32, 0.45), Color(0.6, 0.65, 0.7), 0.004, 1.1)
	_build_ground()
	_spawn_dummies()
	_build_portals()
	_build_class_corner()
	var bench := CarvingBench.new()
	add_child(bench)
	bench.position = Vector3(12, 0, 14)
	bench.rotation.y = -PI / 2.0
	_build_weekly_board()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.2, 14)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.2, 14), Vector3(-2.5, 0.2, 14), Vector3(2.5, 0.2, 14)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	player.died.connect(_on_player_died)
	# First-time tutorial (settings spec S16); it hides itself once done or skipped.
	var tutorial := TrainingTutorial.new()
	tutorial.name = "Tutorial"
	tutorial.setup(player, hud)
	add_child(tutorial)
	# Keys come from the player's bindings and loadout, so rebinding changes the tip too.
	var c := player.combat
	var hint := "Drench the dummies%s, then chain Lightning Bolt%s through them." % [c.key_hint(&"drench"), c.key_hint(&"lightning_bolt")]
	match Game.player_class:
		&"barrow_knight":
			hint = "Let the sparring dummies hit you to build Grit, then spend it on Death's Toll%s." % c.key_hint(&"deaths_toll")
		&"ogham_seer":
			hint = "Aim Pebble Shot%s at the sparring partner to heal, or at dummies to hurt them." % c.key_hint(&"pebble_shot")
	Game.announce("Training Yard (%s). %s" % [Game.class_title(Game.player_class), hint], Color(0.7, 0.9, 1.0))


func _build_ground() -> void:
	Greybox.box(self, Vector3(80, 1, 80), Vector3(0, -0.5, 0), Color(0.36, 0.42, 0.3))
	# Shingle path
	Greybox.box(self, Vector3(6, 0.05, 40), Vector3(0, 0.02, 8), Color(0.42, 0.4, 0.36))
	# Fence posts around the yard
	for i in 24:
		var a := TAU * i / 24.0
		Greybox.pillar(self, 0.25, 1.6, Vector3(cos(a) * 34, 0, sin(a) * 34), Color(0.4, 0.3, 0.2))
	# Standing stones with glowing carved runes
	for p in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-18, 0, 6), Vector3(18, 0, 6)]:
		Greybox.pillar(self, 0.8, 3.5, p, Color(0.45, 0.47, 0.5))
		Greybox.prop(self, _rune_mesh(), p + Vector3(0, 2.2, 0.75), Color(0.4, 0.9, 1.0), 3.0)
	Greybox.label(self, "TRAINING YARD", Vector3(0, 5, -16), 96)
	Greybox.label(self, "Lone dummy: chains need Soaked\nenemies within 10m of each other", Vector3(-22, 3.6, -6), 40)
	# A tide pool: standing in it Soaks you (and dummies pulled into it).
	var pool := WaterZone.new()
	pool.size = Vector3(10, 0, 8)
	pool.level = 0.3
	add_child(pool)
	pool.position = Vector3(16, 0, -2)
	Greybox.label(self, "Tide pool: stand in water 2s\nto become Soaked", Vector3(16, 2.5, -2), 40)


func _rune_mesh() -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.12, 0.8, 0.05)
	return m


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
	normal.title = "Saltgrave Barrow (Normal)"
	add_child(normal)
	normal.position = Vector3(-8, 0, 24)
	var marked := Portal.new()
	marked.destination = &"saltgrave_mark"
	marked.title = "Saltgrave Barrow (Mark %d)" % Game.picked_mark
	marked.color = Color(0.9, 0.35, 0.3)
	add_child(marked)
	marked.position = Vector3(8, 0, 24)
	# The Mark Stone picks which Mark the red portal opens (mark ladder spec L1).
	var stone := MarkStone.new()
	stone.portal = marked
	add_child(stone)
	stone.position = Vector3(12.5, 0, 22)
	# Test room for dungeon 2's bog rules (Wispmire spec WT1).
	var bog := Portal.new()
	bog.destination = &"bog_yard"
	bog.title = "Bog Yard (Wispmire test)"
	bog.color = Color(0.55, 0.8, 0.45)
	add_child(bog)
	bog.position = Vector3(22, 0, 18)
	var home := Portal.new()
	home.destination = &"runewick"
	home.title = "Return to Runewick"
	home.color = Color(1.0, 0.8, 0.45)
	add_child(home)
	home.position = Vector3(0, 0, 30)


## West side: the three class stones, two sparring dummies that hit back and a sparring partner
## who keeps taking damage, for tank and healer practice.
func _build_class_corner() -> void:
	var looks := {&"stormcaller": Color(0.5, 0.75, 1.0), &"barrow_knight": Color(0.5, 1.0, 0.65), &"ogham_seer": Color(0.75, 1.0, 0.5)}
	var x := -12.0
	for c: StringName in Game.CLASSES:
		var stone := ClassStone.new()
		stone.class_id = c
		stone.color = looks[c]
		add_child(stone)
		stone.position = Vector3(x, 0, 20)
		x -= 6.0
	Greybox.label(self, "CLASS STONES (%s to switch)" % Settings.key_for(&"interact"), Vector3(-18, 5.2, 20), 36)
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

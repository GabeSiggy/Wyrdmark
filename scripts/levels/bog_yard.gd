extends Node3D
## The Bog Yard: a test room for Wispmire Hollow's bog rules (spec task WT1, W1 to W5).
## Peat everywhere, a stone causeway, a bog pool, a Heavy fog area and a standing stone that
## clears the fog. Drenched dummies stand on peat (lightning won't arc) and on stone (it will).
## Reached from the portal in the Training Yard. No enemies fight back here.

var player: Player
var hud: Hud
var bog: BogController


func _ready() -> void:
	# What it looks like is in scripts/scenery/wispmire_scenery.gd (specs/environment-art).
	var we := WispmireScenery.new().build_yard(self)
	bog = BogController.new()
	bog.name = "Bog"
	bog.default_ground = BogRules.Ground.PEAT
	bog.default_fog = BogRules.Fog.LIGHT
	bog.world_environment = we
	add_child(bog)
	_build_ground()
	_spawn_dummies()
	var back := Portal.new()
	back.destination = &"training_yard"
	back.title = "Training Yard"
	add_child(back)
	back.position = Vector3(0, 0, 26)
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.3, 18)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.3, 18), Vector3(-2.5, 0.3, 18), Vector3(2.5, 0.3, 18), Vector3(-1.3, 0.3, 16), Vector3(1.3, 0.3, 16)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	player.died.connect(_on_player_died)
	Game.announce("Bog Yard. Peat grounds lightning, fog limits targeting, and standing still on peat sinks you.", Color(0.75, 0.9, 0.7))


func _build_ground() -> void:
	# The floor everywhere is peat (the bog's default ground).
	Scenery.block(self, Vector3(90, 1, 110), Vector3(0, -0.5, -15))
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(1, 6, 110), Vector3(side * 34.5, 3, -15))
		Scenery.block(self, Vector3(90, 6, 1), Vector3(0, 3, -15 + side * 54.5))
	# Stone pad where you arrive, so you don't start sinking.
	_tag(BogRules.Ground.STONE, Vector3(10, 0, 12), Vector3(0, 0, 20))
	# A stone causeway running north, and a stone platform on the right for lightning.
	_tag(BogRules.Ground.STONE, Vector3(4, 0, 30), Vector3(0, 0, 0))
	_tag(BogRules.Ground.STONE, Vector3(12, 0, 10), Vector3(12, 0, -6))
	Greybox.label(self, "STONE: lightning arcs here", Vector3(12, 3.6, -6), 40)
	# A bog pool on the left: Soaks you, but it sits in peat, so it still grounds lightning.
	_tag(BogRules.Ground.POOL, Vector3(10, 0, 8), Vector3(-12, 0, -6))
	var pool := WaterZone.new()
	pool.size = Vector3(10, 0, 8)
	pool.level = 0.3
	pool.deep_color = WispmireScenery.POOL_DEEP
	pool.shallow_color = WispmireScenery.POOL_SHALLOW
	pool.foam = 0.12
	pool.ripple = 0.35
	add_child(pool)
	pool.position = Vector3(-12, 0, -6)
	Greybox.label(self, "BOG POOL ON PEAT: Soaked, but Grounded\n(lightning hits, never arcs)", Vector3(-12, 3.6, -6), 40)
	Greybox.label(self, "Stand still on peat 4s: Mire Grip", Vector3(-14, 3.0, 10), 36)
	# The Heavy fog area to the north, with a standing stone that clears it.
	var fog := FogArea.new()
	fog.level = BogRules.Fog.HEAVY
	fog.size = Vector3(90, 0, 50)
	add_child(fog)
	fog.position = Vector3(0, 0, -50)
	Greybox.label(self, "HEAVY FOG AHEAD (15m sight)", Vector3(0, 4, -22), 56)
	Scenery.block_round(self, 0.8, 3.5, Vector3(14, 0, -42))
	var patch := ClearPatch.new()
	add_child(patch)
	patch.position = Vector3(14, 0, -42)
	_tag(BogRules.Ground.STONE, Vector3(6, 0, 6), Vector3(14, 0, -42))
	Greybox.label(self, "Standing stone: clear air", Vector3(14, 4.6, -42), 36)


func _tag(kind: BogRules.Ground, size: Vector3, at: Vector3) -> GroundTag:
	var g := GroundTag.new()
	g.kind = kind
	g.size = size
	g.draw = false
	add_child(g)
	g.position = at
	return g


func _spawn_dummies() -> void:
	for p: Vector3 in [Vector3(-12, 0, -4), Vector3(-14, 0, -7), Vector3(-10, 0, -8)]:
		_dummy(p, "Peat Dummy").permanently_soaked = true
	for p: Vector3 in [Vector3(12, 0, -4), Vector3(10, 0, -8), Vector3(14, 0, -8)]:
		_dummy(p, "Stone Dummy").permanently_soaked = true
	# Deep in the fog: only lockable from close by, or from the standing stone.
	_dummy(Vector3(0, 0, -48), "Fog Dummy")
	_dummy(Vector3(-8, 0, -58), "Fog Dummy")


func _dummy(at: Vector3, label: String) -> TrainingDummy:
	var d := TrainingDummy.new()
	d.display_name = label
	add_child(d)
	d.global_position = at
	d.spawn_position = at
	d.face_toward(Vector3(0, 0, 18))
	return d


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	player.respawn()
	player.combat.reset_for_respawn()

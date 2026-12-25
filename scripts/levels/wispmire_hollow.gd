extends Node3D
## Wispmire Hollow, to walk through: the whole route of the second dungeon as scenery, with the
## bog's ground and fog rules working but no enemies, bosses or loot (environment-art spec E15).
## The route follows specs/wispmire-hollow/spec.md. Sizes are a first try and may change when the
## fights are built. The route runs from z = 0 toward -Z, like Saltgrave.

var player: Player
var hud: Hud
var bog: BogController


func _ready() -> void:
	var look := WispmireScenery.new()
	var we := look.build_hollow(self)
	bog = BogController.new()
	bog.name = "Bog"
	bog.default_ground = BogRules.Ground.PEAT
	bog.default_fog = BogRules.Fog.LIGHT
	bog.world_environment = we
	add_child(bog)
	_build_floor()
	_mirefoot()
	_lanthorns_ring()
	_trench()
	_fairy_ring()
	_burial_pool()
	_halls()
	_court()
	_portal(Vector3(0, 0, 4.5))
	_portal(Vector3(-13, 0, -340))
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.3, -1)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.3, -1), Vector3(-2, 0.3, -1), Vector3(2, 0.3, -1), Vector3(-1, 0.3, -3), Vector3(1, 0.3, -3)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	player.died.connect(_on_player_died)
	Game.announce("Wispmire Hollow. A first look: walk the whole route. No enemies live here yet.", Color(0.75, 0.95, 0.7))


func _build_floor() -> void:
	Scenery.block(self, Vector3(70, 1, 370), Vector3(0, -0.5, -170))


## Walls on both sides of a stretch of the route.
func _sides(z0: float, z1: float, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(1, 9, z0 - z1), Vector3(side * (width * 0.5 + 0.5), 4.5, (z0 + z1) * 0.5))


## A wall across the route with a gap in the middle.
func _gate(z: float, width: float, gap: float) -> void:
	var side := (width - gap) * 0.5
	for k: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(side, 9, 1), Vector3(k * (gap + side) * 0.5, 4.5, z))


func _tag(kind: BogRules.Ground, at: Vector3, size: Vector2) -> void:
	var g := GroundTag.new()
	g.kind = kind
	g.size = Vector3(size.x, 0, size.y)
	g.draw = false
	add_child(g)
	g.position = at


func _pool(at: Vector3, size: Vector2) -> void:
	_tag(BogRules.Ground.POOL, at, size)
	var w := WaterZone.new()
	w.size = Vector3(size.x, 0, size.y)
	w.level = 0.22
	w.deep_color = WispmireScenery.POOL_DEEP
	w.shallow_color = WispmireScenery.POOL_SHALLOW
	w.foam = 0.12
	w.ripple = 0.35
	add_child(w)
	w.position = at


func _heavy_fog(z0: float, z1: float) -> void:
	var fog := FogArea.new()
	fog.level = BogRules.Fog.HEAVY
	fog.size = Vector3(70, 0, z0 - z1)
	add_child(fog)
	fog.position = Vector3(0, 0, (z0 + z1) * 0.5)


func _clear(at: Vector3, radius: float = 0.0, ring: bool = true) -> void:
	var c := ClearPatch.new()
	c.radius = radius
	c.draw_ring = ring
	add_child(c)
	c.position = at


func _portal(at: Vector3) -> void:
	var p := Portal.new()
	p.destination = &"runewick"
	p.title = "Return to Runewick"
	p.color = Color(1.0, 0.8, 0.45)
	add_child(p)
	p.position = at


func _mirefoot() -> void:
	Greybox.label(self, "THE MIREFOOT", Vector3(0, 5, -8), 72)
	_sides(7, -62, 48)
	Scenery.block(self, Vector3(48, 9, 1), Vector3(0, 4.5, 7.5))
	for r in WispmireScenery.CAUSEWAY:
		_tag(BogRules.Ground.STONE, Vector3(r.get_center().x, 0, r.get_center().y), r.size)
	for r in WispmireScenery.MIRE_POOLS:
		_pool(Vector3(r.get_center().x, 0, r.get_center().y), r.size)
	_gate(-62, 48, 10)


func _lanthorns_ring() -> void:
	Greybox.label(self, "OLD LANTHORN'S RING", Vector3(0, 6, -66), 64)
	_sides(-62, -106, 48)
	# Half the ring is stone, half is peat (spec, boss 1).
	_tag(BogRules.Ground.STONE, Vector3(9, 0, -84), Vector2(18, 34))
	for p in WispmireScenery.ring_stones():
		Scenery.block_round(self, 0.9, 4.0, p)
	for i: int in [0, 2, 4, 6]:
		_clear(WispmireScenery.ring_stones()[i])
	_gate(-106, 48, 8)


func _trench() -> void:
	Greybox.label(self, "THE TURF-CUTTERS' TRENCH", Vector3(0, 5, -109), 56)
	_sides(-106, -160, 14)
	_heavy_fog(-106, -160)
	for z: float in [-120.0, -136.0, -152.0]:
		_clear(Vector3(-5.4, 0, z))
	_gate(-160, 48, 8)


func _fairy_ring() -> void:
	Greybox.label(self, "THE FAIRY RING", Vector3(0, 6, -163), 64)
	_sides(-160, -198, 44)
	_clear(Vector3(0, 0, -179), 17.0, false)
	Scenery.block_round(self, 0.9, 5.0, Vector3(0, 0, -179))
	_gate(-198, 44, 9)


func _burial_pool() -> void:
	Greybox.label(self, "THE PEAT KING'S POOL", Vector3(0, 6, -201), 64)
	_sides(-198, -244, 44)
	_pool(Vector3(-3, 0, -219), Vector2(24, 20))
	# The stone stair's landing, where the king isn't Grounded (W11).
	_tag(BogRules.Ground.STONE, Vector3(16, 0, -221), Vector2(12, 30))
	_tag(BogRules.Ground.STONE, Vector3(0, 0, -239), Vector2(20, 10))
	for z: float in [-207.0, -235.0]:
		_clear(Vector3(18, 0, z))
	_gate(-244, 44, 7)


func _halls() -> void:
	Greybox.label(self, "THE GLAMOURED HALLS", Vector3(0, 4.6, -247), 56)
	_sides(-244, -294, 13)
	_tag(BogRules.Ground.STONE, Vector3(0, 0, -269), Vector2(13, 50))
	_heavy_fog(-244, -290)
	_gate(-294, 52, 7)


func _court() -> void:
	Greybox.label(self, "THE COURT UNDER THE HILL", Vector3(0, 7, -297), 64)
	_sides(-294, -348, 52)
	Scenery.block(self, Vector3(52, 9, 1), Vector3(0, 4.5, -348.5))
	_tag(BogRules.Ground.STONE, Vector3(0, 0, -321), Vector2(52, 54))
	_clear(Vector3(0, 0, -321), 30.0, false)
	Scenery.block(self, Vector3(5, 2, 4), Vector3(0, 1, -343.5))


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	player.respawn()
	player.combat.reset_for_respawn()

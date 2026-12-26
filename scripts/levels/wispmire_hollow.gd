extends Node3D
## Wispmire Hollow, the second dungeon: from the Mirefoot to the Court Under the Hill
## (specs/wispmire-hollow/spec.md). This script owns the layout, the bog's ground and fog, the enemies
## and the bosses. What it looks like is in scripts/scenery/wispmire_scenery.gd.
## The route runs from z = 0 toward -Z, like Saltgrave.

const BOSS_DATA := "res://data/dungeons/wispmire/bosses/%s.tres"

var player: Player
var hud: Hud
var bog: BogController
var run: WispmireRun
var wake: LostWake
## Old Lanthorn's four lit stones, and the light over the queen's court.
var ring_lamps: Array[ClearPatch] = []
var court_lamp: ClearPatch


func _ready() -> void:
	Game.use_scaling(load("res://data/dungeons/wispmire/dungeon.tres"))
	run = WispmireRun.new()
	run.name = "DungeonRun"
	add_child(run)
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
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.3, -1)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.3, -1), Vector3(-2, 0.3, -1), Vector3(2, 0.3, -1), Vector3(-1, 0.3, -3), Vector3(1, 0.3, -3)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player, false)
	run.bind(player, hud)
	HollowSpells.attach(player)
	_place_wisps()
	Game.announce("%s. %s (H shows controls)" % [run.title, run.start["line"]], Color(0.75, 0.95, 0.7))


func _exit_tree() -> void:
	Game.reset_scaling()


## A boss at `at`, with its arena from z0 to z1 and the two doorways that close behind you.
func _boss(b: BogBoss, id: String, at: Vector3, center: Vector3, radius: float, z0: float, z1: float, gaps: Vector2) -> BogBoss:
	b.setup(load(BOSS_DATA % id))
	add_child(b)
	b.global_position = at
	b.spawn_position = at
	b.arena_center = center
	b.arena_radius = radius
	b.arena_z_range = Vector2(z0, z1)
	b.door_centers = [Vector3(0, 0, z0)] as Array[Vector3]
	b.door_widths = [gaps.x] as Array[float]
	if gaps.y > 0.0:
		b.door_centers.append(Vector3(0, 0, z1))
		b.door_widths.append(gaps.y)
	b.face_toward(Vector3(at.x, 0, z0))
	return b


## The lights along the way: one warm true wisp per area, and pale false ones over the pools (W7).
func _place_wisps() -> void:
	BogWisp.lead(self, [Vector3(0, 0, -10), Vector3(-4, 0, -18.5), Vector3(-7.5, 0, -30), Vector3(0, 0, -42.5), Vector3(6.5, 0, -52), Vector3(0, 0, -60)])
	BogWisp.lead(self, [Vector3(0, 0, -110), Vector3(0, 0, -122), Vector3(0, 0, -140), Vector3(0, 0, -157)])
	BogWisp.lead(self, [Vector3(0, 0, -248), Vector3(0, 0, -264), Vector3(0, 0, -280), Vector3(0, 0, -291)])
	for i in WispmireScenery.MIRE_POOLS.size():
		var r: Rect2 = WispmireScenery.MIRE_POOLS[i]
		# On the pool's shore, on the side of the causeway.
		BogWisp.lure(self, Vector3(clampf(0.0, r.position.x - 1.0, r.end.x + 1.0), 0, r.get_center().y))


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


func _clear(at: Vector3, radius: float = 0.0, ring: bool = true) -> ClearPatch:
	var c := ClearPatch.new()
	c.radius = radius
	c.draw_ring = ring
	add_child(c)
	c.position = at
	return c


func _portal(at: Vector3) -> void:
	var p := Portal.new()
	p.destination = &"runewick"
	p.title = "Return to Hawmoor"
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
	var a := Pack.place(self, "Mirefoot pack 1", Vector3(-7.5, 0.2, -30), [&"peat_thrall", &"drowned_rower"], [&"wisp_swarm", &"peat_thrall", &"drowned_rower", &"will_o_wisp"], Vector3.RIGHT, 2.4)
	var b := Pack.place(self, "Mirefoot pack 2", Vector3(3, 0.2, -47), [&"wisp_swarm", &"will_o_wisp", &"peat_thrall"], [&"drowned_rower", &"peat_thrall", &"wisp_swarm", &"drowned_rower"], Vector3.RIGHT, 2.4)
	run.add_section("The Mirefoot", 8.0, -62.0, [a, b])


func _lanthorns_ring() -> void:
	Greybox.label(self, "OLD LANTHORN'S RING", Vector3(0, 6, -66), 64)
	_sides(-62, -106, 48)
	# Half the ring is stone, half is peat (spec, boss 1).
	_tag(BogRules.Ground.STONE, Vector3(9, 0, -84), Vector2(18, 34))
	for p in WispmireScenery.ring_stones():
		Scenery.block_round(self, 0.9, 4.0, p)
	for i: int in [0, 2, 4, 6]:
		ring_lamps.append(_clear(WispmireScenery.ring_stones()[i]))
	# A black pool in the peat half, for the wisps to drag you to.
	_pool(Vector3(-15, 0, -84), Vector2(9, 14))
	_gate(-106, 48, 8)
	var b := _boss(Lanthorn.new(), "lanthorn", Vector3(0, 0.2, -88), Vector3(0, 0, -84), 22.0, -62, -106, Vector2(10, 8)) as Lanthorn
	b.lamps = ring_lamps
	b.stone_half = Rect2(0, -101, 18, 34)
	run.add_section("Old Lanthorn's Ring", -62.0, -106.0, [], b)


func _trench() -> void:
	Greybox.label(self, "THE TURF-CUTTERS' TRENCH", Vector3(0, 5, -109), 56)
	_sides(-106, -160, 14)
	_heavy_fog(-106, -160)
	for z: float in [-120.0, -136.0, -152.0]:
		_clear(Vector3(-5.4, 0, z))
	_gate(-160, 48, 8)
	var a := Pack.place(self, "Trench pack 1", Vector3(0, 0.2, -118), [&"peat_thrall", &"bog_keener"], [&"peat_thrall", &"turf_cutter", &"peat_thrall", &"bog_keener"], Vector3.RIGHT, 2.2)
	var b := Pack.place(self, "Trench pack 2", Vector3(0, 0.2, -134), [&"turf_cutter", &"peat_thrall"], [&"bog_keener", &"peat_thrall", &"thornknight", &"peat_thrall"], Vector3.RIGHT, 2.2)
	var c := Pack.place(self, "Trench pack 3", Vector3(0, 0.2, -150), [&"thornknight", &"bog_keener"], [&"peat_thrall", &"turf_cutter", &"peat_thrall", &"peat_thrall"], Vector3.RIGHT, 2.2)
	run.add_section("The Turf-Cutters' Trench", -106.0, -160.0, [a, b, c])


func _fairy_ring() -> void:
	Greybox.label(self, "THE FAIRY RING", Vector3(0, 6, -163), 64)
	_sides(-160, -198, 44)
	_clear(Vector3(0, 0, -179), 17.0, false)
	Scenery.block_round(self, 0.9, 5.0, Vector3(0, 0, -179))
	_gate(-198, 44, 9)
	wake = LostWake.new()
	add_child(wake)
	wake.position = Vector3(0, 0, -179)
	wake.finished.connect(run.on_wake_finished)
	run.add_section("The Fairy Ring", -160.0, -198.0, [])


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
	var b := _boss(Fiachra.new(), "fiachra", Vector3(-3, 0.2, -224), Vector3(0, 0, -221), 21.0, -198, -244, Vector2(9, 7)) as Fiachra
	b.stair = Rect2(10, -236, 12, 30)
	b.pool_center = Vector3(-3, 0, -219)
	run.add_section("The Peat King's Pool", -198.0, -244.0, [], b)


func _halls() -> void:
	Greybox.label(self, "THE GLAMOURED HALLS", Vector3(0, 4.6, -247), 56)
	_sides(-244, -294, 13)
	_tag(BogRules.Ground.STONE, Vector3(0, 0, -269), Vector2(13, 50))
	_heavy_fog(-244, -290)
	_gate(-294, 52, 7)
	var a := Pack.place(self, "Halls pack 1", Vector3(0, 0.2, -258), [&"hollow_courtier", &"changeling"], [&"will_o_wisp", &"thornknight", &"changeling", &"hollow_courtier"], Vector3.RIGHT, 2.2)
	var b := Pack.place(self, "Halls pack 2", Vector3(0, 0.2, -279), [&"thornknight", &"hollow_courtier"], [&"changeling", &"will_o_wisp", &"hollow_courtier", &"thornknight"], Vector3.RIGHT, 2.2)
	run.add_section("The Glamoured Halls", -244.0, -294.0, [a, b])


func _court() -> void:
	Greybox.label(self, "THE COURT UNDER THE HILL", Vector3(0, 7, -297), 64)
	_sides(-294, -348, 52)
	Scenery.block(self, Vector3(52, 9, 1), Vector3(0, 4.5, -348.5))
	_tag(BogRules.Ground.STONE, Vector3(0, 0, -321), Vector2(52, 54))
	court_lamp = _clear(Vector3(0, 0, -321), 30.0, false)
	Scenery.block(self, Vector3(5, 2, 4), Vector3(0, 1, -343.5))
	var b := _boss(Siofra.new(), "siofra", Vector3(0, 0.2, -330), Vector3(0, 0, -321), 24.0, -294, -348, Vector2(7, 0))
	b.lamps = [court_lamp]
	run.add_section("The Court Under the Hill", -294.0, -349.0, [], b)

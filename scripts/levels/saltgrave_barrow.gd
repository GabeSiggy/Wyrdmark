extends Node3D
## Saltgrave Barrow, greybox version: the whole v1 route from Wreckers' Cove to Hrafnkel's tomb.
## Everything is built from simple shapes in code so it is easy to read and change.
## The route runs from z = 0 toward -Z.

var player: Player
var hud: Hud
var run: DungeonRun

const SAND := Color(0.55, 0.5, 0.4)
const ROCK := Color(0.32, 0.33, 0.35)
const DARK_ROCK := Color(0.22, 0.23, 0.26)
const STONE := Color(0.4, 0.41, 0.44)
const WOOD := Color(0.4, 0.28, 0.18)


func _ready() -> void:
	Greybox.environment(self, Color(0.12, 0.16, 0.24), Color(0.3, 0.35, 0.42), 0.006, 0.9)
	run = DungeonRun.new()
	run.name = "DungeonRun"
	add_child(run)
	_build_cove()
	_build_brannoc()
	_build_stair()
	_build_hall()
	_build_morrigh()
	_build_causeway()
	_build_tomb()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 0.3, -2)
	player.respawn_point = player.global_position
	Net.setup_level(self, player, [Vector3(0, 0.3, -2), Vector3(-2.5, 0.3, -2), Vector3(2.5, 0.3, -2)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player, false)
	run.bind(player, hud)
	if Game.mark >= 1:
		var affixes := run.affix_names()
		Game.announce("Saltgrave Barrow, %s: enemies %d%% health, %d%% damage. Par %s.%s" % [Game.mark_title(),
			roundi(Game.ladder.health_scale(Game.mark) * 100.0), roundi(Game.ladder.damage_scale(Game.mark) * 100.0),
			run._clock(run.par_seconds), (" Affixes: " + affixes) if affixes != "" else ""], Color(1.0, 0.5, 0.4))
		for a in Game.active_affixes:
			Game.log_text("%s: %s" % [Game.ladder.affix_name(a), Game.ladder.affix_text(a)])
	else:
		Game.announce("Saltgrave Barrow. Fight down through the cove to the drowned king. (H shows controls)", Color(0.8, 0.9, 1.0))


# ---------------------------------------------------------------- helpers

func _floor(z_start: float, z_end: float, width: float, color: Color, x: float = 0.0) -> void:
	var length := z_start - z_end
	Greybox.box(self, Vector3(width, 1.0, length), Vector3(x, -0.5, (z_start + z_end) * 0.5), color)


func _walls(z_start: float, z_end: float, width: float, height: float = 5.0, color: Color = ROCK) -> void:
	var length := z_start - z_end
	var cz := (z_start + z_end) * 0.5
	Greybox.box(self, Vector3(1.0, height, length), Vector3(-width * 0.5 - 0.5, height * 0.5, cz), color)
	Greybox.box(self, Vector3(1.0, height, length), Vector3(width * 0.5 + 0.5, height * 0.5, cz), color)


## A wall across the route with a gap in the middle.
func _gate(z: float, width: float, gap: float, color: Color = ROCK) -> void:
	var side := (width - gap) * 0.5
	Greybox.box(self, Vector3(side, 5.0, 1.0), Vector3(-gap * 0.5 - side * 0.5, 2.5, z), color)
	Greybox.box(self, Vector3(side, 5.0, 1.0), Vector3(gap * 0.5 + side * 0.5, 2.5, z), color)


func _water(center: Vector3, size: Vector3, level: float) -> WaterZone:
	var w := WaterZone.new()
	w.size = size
	w.level = level
	add_child(w)
	w.position = center
	return w


func _pack(pack_name: String, at: Vector3, core: Array[StringName], extras: Array[StringName] = []) -> Pack:
	var p := Pack.new()
	p.pack_name = pack_name
	p.core = core
	p.extras = extras
	add_child(p)
	p.global_position = at
	return p


## D37: a patrolling pack that walks a loop and starts at a random point on it. Patrols aren't
## part of an area's clear (gates don't wait for them).
func _patrol_pack(pack_name: String, points: Array[Vector3], members: Array[StringName]) -> Pack:
	var p := _pack(pack_name, points[0], members)
	p.patrol_points = points
	p.start_patrol_at_random_point()
	return p


func _torch(at: Vector3, color: Color = Color(1.0, 0.7, 0.4)) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 12.0
	add_child(light)
	light.position = at
	Greybox.prop(self, _sphere(0.18), at, color, 4.0)


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


func _longship(at: Vector3, yaw: float) -> void:
	var hull := Greybox.box(self, Vector3(3.0, 1.2, 9.0), at + Vector3(0, 0.4, 0), WOOD.darkened(0.2), yaw)
	hull.rotation_degrees.z = 18.0
	var mast := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.18
	cyl.height = 6.0
	mast.mesh = cyl
	mast.material_override = Greybox.material(WOOD)
	hull.add_child(mast)
	mast.position = Vector3(0, 3.0, 0)
	mast.rotation_degrees.x = 25.0


# ---------------------------------------------------------------- 1. Wreckers' Cove

func _build_cove() -> void:
	_floor(4, -50, 40, SAND)
	_walls(4, -50, 40, 6.0)
	Greybox.box(self, Vector3(40, 6, 1), Vector3(0, 3, 4.5), ROCK)
	# Shallow sea along the left of the beach: Low tide.
	_water(Vector3(-13, 0, -24), Vector3(14, 0, 48), 0.3)
	_longship(Vector3(-14, 0, -10), 20)
	_longship(Vector3(-12, 0, -40), -15)
	_longship(Vector3(14, 0, -28), 70)
	Greybox.label(self, "WRECKERS' COVE", Vector3(0, 5, -8), 80)
	Greybox.label(self, "Tip: pull enemies into the water.\nSoaked enemies chain your lightning.", Vector3(-8, 3, -14), 36, Color(0.7, 0.9, 1.0))
	var p1 := _pack("Cove pack 1", Vector3(-4, 0.2, -20), [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_raider", &"ebbwalker_harpooner"])
	var p2 := _pack("Cove pack 2", Vector3(5, 0.2, -38), [&"ebbwalker_raider", &"ebbwalker_harpooner"], [&"ebbwalker_tidecaller", &"ebbwalker_raider"])
	run.add_section("Wreckers' Cove", 10.0, -50.0, [p1, p2])
	_patrol_pack("Cove patrol", [Vector3(-8, 0.2, -29), Vector3(10, 0.2, -29)] as Array[Vector3], [&"ebbwalker_raider", &"ebbwalker_harpooner"])
	_gate(-50, 40, 12)


# ---------------------------------------------------------------- 2. Brannoc

func _build_brannoc() -> void:
	_floor(-50, -96, 44, SAND.darkened(0.1))
	_walls(-50, -96, 44, 7.0)
	# Permanent waterline at the back of the cove.
	_water(Vector3(0, 0, -91), Vector3(44, 0, 10), 0.3)
	# Ring of wreckage decoration
	for i in 10:
		var a := TAU * i / 10.0
		Greybox.box(self, Vector3(1.0, 2.5, 3.0), Vector3(cos(a) * 19, 1.25, -73 + sin(a) * 19), WOOD.darkened(0.3), rad_to_deg(-a))
	var flood := _water(Vector3(0, 0, -73), Vector3(44, 0, 44), -0.6)
	var b := Brannoc.new()
	b.setup(load("res://data/dungeons/saltgrave/bosses/brannoc.tres"))
	add_child(b)
	b.global_position = Vector3(0, 0.2, -80)
	b.spawn_position = b.global_position
	b.arena_center = Vector3(0, 0, -74)
	b.arena_radius = 20.0
	b.door_centers = [Vector3(0, 0, -50), Vector3(0, 0, -96)] as Array[Vector3]
	b.door_widths = [12.0, 10.0] as Array[float]
	b.arena_z_range = Vector2(-50, -96)
	b.water = flood
	b.face_toward(Vector3(0, 0, -50))
	b.place_start_piles([Vector3(-7, 0, -66), Vector3(7, 0, -66)] as Array[Vector3])
	run.add_section("Brannoc's Cove Mouth", -50.0, -96.0, [], b)
	_torch(Vector3(-18, 3, -55))
	_torch(Vector3(18, 3, -55))
	_gate(-96, 44, 10)


# ---------------------------------------------------------------- 3. The Drowning Stair

func _build_stair() -> void:
	_floor(-96, -150, 22, DARK_ROCK)
	_walls(-96, -150, 22, 8.0)
	# Dry ledges along both walls.
	Greybox.box(self, Vector3(4, 0.6, 50), Vector3(-9, 0.3, -123), STONE)
	Greybox.box(self, Vector3(4, 0.6, 50), Vector3(9, 0.3, -123), STONE)
	# Steps down the stair (visual)
	for i in 6:
		Greybox.box(self, Vector3(14, 0.05, 0.4), Vector3(0, 0.03, -100 - i * 9), STONE.darkened(0.2))
	run.stair_water = _water(Vector3(0, 0, -123), Vector3(14, 0, 54), 0.12)
	Greybox.label(self, "THE DROWNING STAIR\nThe tide rises as each pack falls.\nThe side ledges stay dry.", Vector3(0, 4.5, -100), 48)
	var p1 := _pack("Stair pack 1", Vector3(0, 0.2, -110), [&"barrow_wight", &"ebbwalker_raider"], [&"ebbwalker_tidecaller", &"barrow_wight"])
	var p2 := _pack("Stair pack 2", Vector3(0, 0.2, -126), [&"runeward_sentinel", &"ebbwalker_tidecaller"], [&"ebbwalker_harpooner", &"barrow_wight"])
	_patrol_pack("Stair patrol", [Vector3(5, 0.2, -104), Vector3(5, 0.2, -146)] as Array[Vector3], [&"barrow_skeleton", &"barrow_wight"])
	var p3 := _pack("Stair pack 3", Vector3(0, 0.2, -142), [&"barrow_wight", &"ebbwalker_harpooner", &"ebbwalker_raider"], [&"ebbwalker_tidecaller", &"barrow_wight"])
	for pk in [p1, p2, p3]:
		pk.cleared.connect(_on_stair_pack_cleared)
	run.add_section("The Drowning Stair", -96.0, -150.0, [p1, p2, p3])
	_torch(Vector3(-10.5, 3, -110), Color(0.6, 0.8, 1.0))
	_torch(Vector3(10.5, 3, -135), Color(0.6, 0.8, 1.0))


func _on_stair_pack_cleared(_pk: Pack) -> void:
	# Rising tide (dungeon spec D7).
	run.stair_water.set_level(run.stair_water.level + 0.12, 2.5)
	Game.log_text("The tide rises on the stair.")


# ---------------------------------------------------------------- 4. Hall of Standing Stones

func _build_hall() -> void:
	_floor(-150, -200, 36, STONE.darkened(0.25))
	_walls(-150, -200, 36, 9.0)
	_water(Vector3(0, 0, -175), Vector3(10, 0, 50), 0.25)
	for i in 8:
		var z := -154.0 - i * 6.0
		Greybox.pillar(self, 0.8, 4.5, Vector3(-16, 0, z), STONE)
		Greybox.pillar(self, 0.8, 4.5, Vector3(16, 0, z), STONE)
	Greybox.label(self, "HALL OF STANDING STONES", Vector3(0, 6, -152), 64)
	var p1 := _pack("Hall pack 1", Vector3(9, 0.2, -160), [&"wight_keener", &"barrow_wight"], [&"wight_keener", &"runeward_sentinel"])
	_patrol_pack("Hall patrol", [Vector3(-10, 0.2, -168), Vector3(10, 0.2, -184)] as Array[Vector3], [&"barrow_skeleton", &"wight_keener"])
	var p2 := _pack("Hall pack 2", Vector3(-6, 0.2, -192), [&"runeward_sentinel", &"ebbwalker_tidecaller"], [&"wight_keener", &"barrow_wight"])
	var circle := StoneCircle.new()
	add_child(circle)
	circle.position = Vector3(-10, 0, -176)
	circle.completed.connect(run.on_stone_circle)
	circle.wrong_stone.connect(func() -> void: run.fail_feat(&"seers_path"))
	run.add_section("Hall of Standing Stones", -150.0, -200.0, [p1, p2])
	_torch(Vector3(-16, 5, -165), Color(0.5, 1.0, 0.6))
	_torch(Vector3(16, 5, -185), Color(0.5, 1.0, 0.6))
	_gate(-200, 36, 10)


# ---------------------------------------------------------------- 5. Morrigh

func _build_morrigh() -> void:
	_floor(-200, -242, 34, Color(0.25, 0.2, 0.24))
	_walls(-200, -242, 34, 8.0)
	# Walls covered in half-eaten runes
	for i in 12:
		var z := -204.0 - i * 3.2
		Greybox.prop(self, _rune_box(), Vector3(-16.9, 2.0 + (i % 3) * 0.9, z), Color(0.7, 0.4, 0.9), 2.0)
		Greybox.prop(self, _rune_box(), Vector3(16.9, 2.5 + (i % 2) * 0.9, z), Color(0.7, 0.4, 0.9), 2.0)
	var m := Morrigh.new()
	m.setup(load("res://data/dungeons/saltgrave/bosses/morrigh.tres"))
	add_child(m)
	m.global_position = Vector3(0, 0.2, -228)
	m.spawn_position = m.global_position
	m.arena_center = Vector3(0, 0, -221)
	m.arena_radius = 16.0
	m.door_centers = [Vector3(0, 0, -200), Vector3(0, 0, -242)] as Array[Vector3]
	m.door_widths = [10.0, 8.0] as Array[float]
	m.arena_z_range = Vector2(-200, -242)
	m.face_toward(Vector3(0, 0, -200))
	run.add_section("Morrigh's Carving Room", -200.0, -242.0, [], m)
	_torch(Vector3(-15, 4, -210), Color(0.8, 0.4, 1.0))
	_torch(Vector3(15, 4, -232), Color(0.8, 0.4, 1.0))
	_gate(-242, 34, 8)


func _rune_box() -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 0.6, 0.3)
	return b


# ---------------------------------------------------------------- 6. The Unwritten Causeway

func _build_causeway() -> void:
	_floor(-242, -300, 28, Color(0.15, 0.17, 0.2))
	_walls(-242, -300, 28, 7.0)
	# Raised stone path over drowned graves
	Greybox.box(self, Vector3(8, 0.4, 58), Vector3(0, 0.2, -271), STONE)
	_water(Vector3(-9, 0, -271), Vector3(10, 0, 58), 0.35)
	_water(Vector3(9, 0, -271), Vector3(10, 0, 58), 0.35)
	for i in 10:
		Greybox.box(self, Vector3(1.0, 0.4, 2.0), Vector3(-9 if i % 2 == 0 else 9, 0.1, -248 - i * 5.5), DARK_ROCK)
	Greybox.label(self, "THE UNWRITTEN CAUSEWAY\nWaves wash over the path every 12s.\nJump onto driftwood and the wave washes under you.", Vector3(0, 5, -246), 48)
	# Driftwood logs on the path: stand on one and a wave can't knock you off or Soak you,
	# but you fight from a small perch.
	var logs := [Vector3(-2.2, 0, -252), Vector3(2.2, 0, -264), Vector3(-2.2, 0, -276), Vector3(2.2, 0, -288)]
	for at: Vector3 in logs:
		var size := Vector3(3.0, 0.6, 1.4)
		var center := at + Vector3(0, 0.4 + size.y * 0.5, 0)
		Greybox.box(self, size, center, WOOD.darkened(0.1))
		run.wave_shelters.append(AABB(center - size * 0.5, size))
	var p1 := _pack("Causeway pack 1", Vector3(0, 0.6, -258), [&"skerry_crab", &"skerry_crab", &"kelp_strangler"], [&"skerry_crab", &"barrow_wight"])
	_patrol_pack("Causeway patrol", [Vector3(3, 0.6, -252), Vector3(3, 0.6, -288)] as Array[Vector3], [&"skerry_crab", &"skerry_crab"])
	var p2 := _pack("Causeway pack 2", Vector3(0, 0.6, -282), [&"saltwyrm_hatchling", &"barrow_wight"], [&"skerry_crab", &"kelp_strangler"])
	run.add_section("The Unwritten Causeway", -242.0, -300.0, [p1, p2])
	_torch(Vector3(-13, 3, -260), Color(0.6, 0.8, 1.0))
	_torch(Vector3(13, 3, -285), Color(0.6, 0.8, 1.0))


# ---------------------------------------------------------------- 7. Hrafnkel's tomb

func _build_tomb() -> void:
	var center := Vector3(0, 0, -326)
	_floor(-300, -354, 50, Color(0.2, 0.21, 0.24))
	_walls(-300, -354, 50, 10.0)
	Greybox.box(self, Vector3(50, 10, 1), Vector3(0, 5, -354.5), ROCK)
	_gate(-300, 50, 10)
	var h := Hrafnkel.new()
	h.setup(load("res://data/dungeons/saltgrave/bosses/hrafnkel.tres"))
	add_child(h)
	h.global_position = center + Vector3(0, 0.2, -6)
	h.spawn_position = h.global_position
	h.arena_center = center
	h.arena_radius = 22.0
	# The tomb has one way in; the back wall is solid.
	h.door_centers = [Vector3(0, 0, -300)] as Array[Vector3]
	h.door_widths = [10.0] as Array[float]
	h.arena_z_range = Vector2(-300, -354)
	h.face_toward(Vector3(0, 0, -300))
	h.water = _water(center, Vector3(50, 0, 54), -0.6)
	# Three raised stones that stay dry in phase 2.
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var pos := center + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0)
		var stone := Greybox.box(self, Vector3(5, 0.6, 5), pos + Vector3(0, 0.3, 0), STONE.lightened(0.1))
		h.stones.append(stone)
		var g := Grave.new()
		g.boss = h
		add_child(g)
		g.position = pos + Vector3(0, 0.6, 0)
		h.graves.append(g)
	# Inner ring of graves; two have skeletal hands (solo: they snatch the Hunt Rune).
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var g := Grave.new()
		g.boss = h
		g.is_hand_grave = i == 1 or i == 4
		add_child(g)
		g.position = center + Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
		g.rotation.y = -a
		h.graves.append(g)
	var stone := Runestone.new()
	add_child(stone)
	stone.position = center + Vector3(0, 0, -22)
	stone.carved.connect(h.on_name_carved)
	h.runestone = stone
	run.add_section("Tomb of the Unwritten King", -300.0, -360.0, [], h)
	for i in 6:
		var a := TAU * i / 6.0
		_torch(center + Vector3(cos(a) * 23.0, 4.0, sin(a) * 23.0), Color(0.6, 0.9, 1.0))
	Greybox.label(self, "TOMB OF THE UNWRITTEN KING", Vector3(0, 7, -303), 64)

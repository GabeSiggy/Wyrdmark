extends Node3D
## Saltgrave Barrow: the whole v1 route from Wreckers' Cove to Hrafnkel's tomb. This script owns
## the layout, collision, enemies and bosses. What it looks like is in
## scripts/scenery/saltgrave_scenery.gd (specs/environment-art).
## The route runs from z = 0 toward -Z.

var player: Player
var hud: Hud
var run: SaltgraveRun
## The way in that this run picked (dungeon spec D40).
var starts: SaltgraveStarts

const STONE := Color(0.4, 0.41, 0.44)
## The side rooms' doors run from x to y along the route, and the rooms are centred here.
const SIDE_DOOR := Vector2(-185.0, -189.0)
const SIDE_ROOM_Z := -187.0


func _ready() -> void:
	run = SaltgraveRun.new()
	run.name = "DungeonRun"
	add_child(run)
	starts = SaltgraveStarts.new(self, run)
	SaltgraveScenery.new().build(self, starts.id)
	starts.build()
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
	Net.setup_level(self, player, starts.spawn_points())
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
		Game.announce("%s. %s (H shows controls)\nThis is the old, straight barrow. The way to the drowned city is under the great bell, at the end of Hawmoor's street." % [run.start["name"], run.start["line"]], Color(0.8, 0.9, 1.0))


# ---------------------------------------------------------------- helpers

func _floor(z_start: float, z_end: float, width: float) -> void:
	Scenery.block(self, Vector3(width, 1.0, z_start - z_end), Vector3(0, -0.5, (z_start + z_end) * 0.5))


func _walls(z_start: float, z_end: float, width: float, height: float = 5.0) -> void:
	var length := z_start - z_end
	var cz := (z_start + z_end) * 0.5
	Scenery.block(self, Vector3(1.0, height, length), Vector3(-width * 0.5 - 0.5, height * 0.5, cz))
	Scenery.block(self, Vector3(1.0, height, length), Vector3(width * 0.5 + 0.5, height * 0.5, cz))


## A wall across the route with a gap in the middle.
func _gate(z: float, width: float, gap: float) -> void:
	var side := (width - gap) * 0.5
	Scenery.block(self, Vector3(side, 5.0, 1.0), Vector3(-gap * 0.5 - side * 0.5, 2.5, z))
	Scenery.block(self, Vector3(side, 5.0, 1.0), Vector3(gap * 0.5 + side * 0.5, 2.5, z))


func _wreck(at: Vector3, yaw: float) -> void:
	var hull := Scenery.block(self, Vector3(3.0, 1.2, 9.0), at + Vector3(0, 0.4, 0), yaw)
	hull.rotation_degrees.z = 18.0


# ---------------------------------------------------------------- 1. Wreckers' Cove

func _build_cove() -> void:
	_floor(4, -50, 40)
	Scenery.block(self, Vector3(1, 6, 54), Vector3(-20.5, 3, -23))
	if starts.id == &"cave":
		var mouth := SaltgraveStarts.CAVE_MOUTH_Z
		Scenery.block(self, Vector3(1, 6, 4.0 - mouth.x), Vector3(20.5, 3, (4.0 + mouth.x) * 0.5))
		Scenery.block(self, Vector3(1, 6, mouth.y + 50.0), Vector3(20.5, 3, (mouth.y - 50.0) * 0.5))
	else:
		Scenery.block(self, Vector3(1, 6, 54), Vector3(20.5, 3, -23))
	if SaltgraveStarts.from_the_south(starts.id):
		_gate(4.5, 40, SaltgraveStarts.SOUTH_GAP)
	else:
		Scenery.block(self, Vector3(40, 6, 1), Vector3(0, 3, 4.5))
	# Shallow sea along the left of the beach: Low tide.
	WaterZone.place(self, Vector3(-13, 0, -24), Vector3(14, 0, 48), 0.3)
	_wreck(Vector3(-14, 0, -10), 20)
	_wreck(Vector3(-12, 0, -40), -15)
	_wreck(Vector3(14, 0, -28), 70)
	# The fallen bell, the cove's landmark (hollow-courts HC9).
	Scenery.block_round(self, 3.0, 5.0, SaltgraveScenery.BELL)
	Greybox.label(self, "WRECKERS' COVE", Vector3(0, 5, -8), 80)
	Greybox.label(self, "Tip: pull enemies into the water.\nSoaked enemies chain your lightning.", Vector3(-8, 3, -14), 36, Color(0.7, 0.9, 1.0))
	var p1 := Pack.place(self, "Cove pack 1", Vector3(-4, 0.2, -20), [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_raider", &"ebbwalker_harpooner", &"ebbwalker_raider", &"ebbwalker_tidecaller"])
	var p2 := Pack.place(self, "Cove pack 2", Vector3(5, 0.2, -38), [&"ebbwalker_raider", &"ebbwalker_harpooner"], [&"ebbwalker_tidecaller", &"ebbwalker_raider", &"ebbwalker_harpooner", &"ebbwalker_raider"])
	var section := run.add_section("Wreckers' Cove", 10.0, -50.0, [p1, p2])
	if SaltgraveStarts.from_the_south(starts.id):
		section["entry"] = Vector3(0, 1.0, -1)
		section["checkpoint"] = Vector3(0, 0.3, -2)
	elif starts.id == &"cave":
		section["entry"] = Vector3(17, 1.0, -35)
	Pack.place_patrol(self, "Cove patrol", [Vector3(-8, 0.2, -29), Vector3(10, 0.2, -29)] as Array[Vector3], [&"ebbwalker_raider", &"ebbwalker_harpooner"])
	_gate(-50, 40, 12)


# ---------------------------------------------------------------- 2. Brannoc

func _build_brannoc() -> void:
	_floor(-50, -96, 44)
	_walls(-50, -96, 44, 7.0)
	# Permanent waterline at the back of the cove.
	WaterZone.place(self, Vector3(0, 0, -91), Vector3(44, 0, 10), 0.3)
	# Ring of wreckage
	for i in 10:
		var a := TAU * i / 10.0
		Scenery.block(self, Vector3(1.0, 2.5, 3.0), Vector3(cos(a) * 19, 1.25, -73 + sin(a) * 19), rad_to_deg(-a))
	var flood := WaterZone.place(self, Vector3(0, 0, -73), Vector3(44, 0, 44), -0.6)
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
	_gate(-96, 44, 10)


# ---------------------------------------------------------------- 3. The Drowning Stair

func _build_stair() -> void:
	_floor(-96, -150, 22)
	_walls(-96, -150, 22, 8.0)
	# Dry ledges along both walls.
	Scenery.block(self, Vector3(4, 0.6, 50), Vector3(-9, 0.3, -123))
	Scenery.block(self, Vector3(4, 0.6, 50), Vector3(9, 0.3, -123))
	run.stair_water = WaterZone.place(self, Vector3(0, 0, -123), Vector3(14, 0, 54), 0.12)
	Greybox.label(self, "THE DROWNING STAIR\nThe tide rises as each pack falls.\nThe side ledges stay dry.", Vector3(0, 4.5, -100), 48)
	var p1 := Pack.place(self, "Stair pack 1", Vector3(0, 0.2, -110), [&"barrow_wight", &"ebbwalker_raider"], [&"ebbwalker_tidecaller", &"barrow_wight", &"ebbwalker_raider", &"barrow_wight"])
	var p2 := Pack.place(self, "Stair pack 2", Vector3(0, 0.2, -126), [&"runeward_sentinel", &"ebbwalker_tidecaller"], [&"ebbwalker_harpooner", &"barrow_wight", &"ebbwalker_raider", &"barrow_wight"])
	Pack.place_patrol(self, "Stair patrol", [Vector3(5, 0.2, -104), Vector3(5, 0.2, -146)] as Array[Vector3], [&"barrow_skeleton", &"barrow_wight"])
	var p3 := Pack.place(self, "Stair pack 3", Vector3(0, 0.2, -142), [&"barrow_wight", &"ebbwalker_harpooner", &"ebbwalker_raider"], [&"ebbwalker_tidecaller", &"barrow_wight", &"ebbwalker_raider", &"ebbwalker_harpooner"])
	for pk in [p1, p2, p3]:
		pk.cleared.connect(_on_stair_pack_cleared)
	run.add_section("The Drowning Stair", -96.0, -150.0, [p1, p2, p3])


func _on_stair_pack_cleared(_pk: Pack) -> void:
	# Rising tide (dungeon spec D7).
	run.stair_water.set_level(run.stair_water.level + 0.12, 2.5)
	Game.log_text("The tide rises on the stair.")


# ---------------------------------------------------------------- 4. Hall of Standing Stones

func _build_hall() -> void:
	_floor(-150, -200, 36)
	# Doorways to the two side rooms, between the standing stones.
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(1.0, 9.0, -150.0 - SIDE_DOOR.x), Vector3(side * 18.5, 4.5, (SIDE_DOOR.x - 150.0) * 0.5))
		Scenery.block(self, Vector3(1.0, 9.0, SIDE_DOOR.y + 200.0), Vector3(side * 18.5, 4.5, (SIDE_DOOR.y - 200.0) * 0.5))
	WaterZone.place(self, Vector3(0, 0, -175), Vector3(10, 0, 50), 0.25)
	for i in 8:
		var z := -154.0 - i * 6.0
		Scenery.block_round(self, 0.8, 4.5, Vector3(-16, 0, z))
		Scenery.block_round(self, 0.8, 4.5, Vector3(16, 0, z))
	Greybox.label(self, "HALL OF STANDING STONES", Vector3(0, 6, -152), 64)
	var p1 := Pack.place(self, "Hall pack 1", Vector3(9, 0.2, -160), [&"wight_keener", &"barrow_wight"], [&"wight_keener", &"runeward_sentinel", &"barrow_wight", &"barrow_skeleton"])
	Pack.place_patrol(self, "Hall patrol", [Vector3(-10, 0.2, -168), Vector3(10, 0.2, -184)] as Array[Vector3], [&"barrow_skeleton", &"wight_keener"])
	var p2 := Pack.place(self, "Hall pack 2", Vector3(-6, 0.2, -192), [&"runeward_sentinel", &"ebbwalker_tidecaller"], [&"wight_keener", &"barrow_wight", &"barrow_skeleton", &"ebbwalker_tidecaller"])
	var circle := StoneCircle.new()
	add_child(circle)
	circle.position = Vector3(-10, 0, -176)
	circle.completed.connect(run.on_stone_circle)
	circle.wrong_stone.connect(func() -> void: run.fail_feat(&"seers_path"))
	var section := run.add_section("Hall of Standing Stones", -150.0, -200.0, [p1, p2])
	_build_side_rooms(section)
	_gate(-200, 36, 10)


## The Bone Crypt (west, dry) and the Drowned Chapel (east, flooded). Each guards one seal on
## Morrigh's door; how many you must break depends on the party (dungeon spec D43, D44).
func _build_side_rooms(section: Dictionary) -> void:
	var d := Game.dungeon_data()
	var gate := RouteGate.new()
	gate.gate_id = &"sealed_gate"
	gate.needed = Party.by_size(d.seals_by_party_size, Game.party_size)
	gate.count_text = "%d of %d seals broken."
	gate.open_text = "The seals are broken. Morrigh's door is open."
	gate.position = Vector3(0, 0, -200)
	add_child(gate)
	gate.block_with(Vector3(10, 6, 0.8), Vector3(0, 3, 0))
	gate.door = SaltgraveScenery.sealed_door(gate)
	gate.slide = Vector3(0, -6.5, 0)
	run.add_gate(gate, section)
	Greybox.label(gate.door, "Sealed. Break %s." % ("a seal in either side room" if gate.needed == 1 else "both seals in the side rooms"), Vector3(0, 6.6, 0.6), 44, Color(0.86, 0.66, 1.0))
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(side * 29.0, 0, SIDE_ROOM_Z)
		Scenery.block(self, Vector3(22, 1, 18), mid + Vector3(0, -0.5, 0))
		Scenery.block(self, Vector3(1, 8, 20), mid + Vector3(side * 10.5, 4, 0))
		for f: float in [-1.0, 1.0]:
			Scenery.block(self, Vector3(21, 8, 1), mid + Vector3(0, 4, f * 9.5))
		var guard: Pack
		if side < 0.0:
			guard = Pack.place(self, "Crypt guard", mid + Vector3(side * 2.0, 0.2, 0), [&"barrow_wight", &"barrow_skeleton"], [&"wight_keener", &"barrow_skeleton", &"barrow_wight", &"runeward_sentinel"], Vector3.BACK)
		else:
			WaterZone.place(self, mid, Vector3(20, 0, 18), 0.3)
			guard = Pack.place(self, "Chapel guard", mid + Vector3(side * 2.0, 0.2, 0), [&"ebbwalker_tidecaller", &"kelp_strangler"], [&"ebbwalker_raider", &"ebbwalker_tidecaller", &"kelp_strangler", &"ebbwalker_raider"], Vector3.BACK)
		guard.live_in(Rect2(18.0 if side > 0.0 else -40.0, SIDE_ROOM_Z - 10.0, 22, 20), [Vector3(side * 13.4, 0, SIDE_ROOM_Z)] as Array[Vector3])
		section["packs"].append(guard)
		var seal := SaltgraveStarts.add_switch(self, "Break the seal", mid + Vector3(side * 7.4, 0, 0), [guard] as Array[Pack], gate, d)
		SaltgraveScenery.seal_stone(seal, -side)


# ---------------------------------------------------------------- 5. Morrigh

func _build_morrigh() -> void:
	_floor(-200, -242, 34)
	_walls(-200, -242, 34, 8.0)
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
	run.add_section("Morrigh's Vow Larder", -200.0, -242.0, [], m)
	_gate(-242, 34, 8)


# ---------------------------------------------------------------- 6. The Unwritten Causeway

func _build_causeway() -> void:
	_floor(-242, -300, 28)
	_walls(-242, -300, 28, 7.0)
	# Raised stone path over drowned graves
	Scenery.block(self, Vector3(8, 0.4, 58), Vector3(0, 0.2, -271))
	WaterZone.place(self, Vector3(-9, 0, -271), Vector3(10, 0, 58), 0.35)
	WaterZone.place(self, Vector3(9, 0, -271), Vector3(10, 0, 58), 0.35)
	Greybox.label(self, "THE UNSWORN CAUSEWAY\nWaves wash over the path every 12s.\nJump onto driftwood and the wave washes under you.", Vector3(0, 5, -246), 48)
	# Driftwood logs on the path: stand on one and a wave can't knock you off or Soak you,
	# but you fight from a small perch.
	var logs := [Vector3(-2.2, 0, -252), Vector3(2.2, 0, -264), Vector3(-2.2, 0, -276), Vector3(2.2, 0, -288)]
	for at: Vector3 in logs:
		var size := Vector3(3.0, 0.6, 1.4)
		var center := at + Vector3(0, 0.4 + size.y * 0.5, 0)
		Scenery.block(self, size, center)
		run.wave_shelters.append(AABB(center - size * 0.5, size))
	var p1 := Pack.place(self, "Causeway pack 1", Vector3(0, 0.6, -258), [&"skerry_crab", &"skerry_crab", &"kelp_strangler"], [&"skerry_crab", &"barrow_wight", &"skerry_crab", &"wight_keener"])
	Pack.place_patrol(self, "Causeway patrol", [Vector3(3, 0.6, -252), Vector3(3, 0.6, -288)] as Array[Vector3], [&"skerry_crab", &"skerry_crab"])
	var p2 := Pack.place(self, "Causeway pack 2", Vector3(0, 0.6, -282), [&"saltwyrm_hatchling", &"barrow_wight"], [&"skerry_crab", &"kelp_strangler", &"barrow_wight", &"skerry_crab"])
	run.add_section("The Unsworn Causeway", -242.0, -300.0, [p1, p2])


# ---------------------------------------------------------------- 7. Hrafnkel's tomb

func _build_tomb() -> void:
	var center := Vector3(0, 0, -326)
	_floor(-300, -354, 50)
	_walls(-300, -354, 50, 10.0)
	Scenery.block(self, Vector3(50, 10, 1), Vector3(0, 5, -354.5))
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
	h.water = WaterZone.place(self, center, Vector3(50, 0, 54), -0.6)
	# Three raised stones that stay dry in phase 2.
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var pos := center + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0)
		var stone := Scenery.block(self, Vector3(5, 0.6, 5), pos + Vector3(0, 0.3, 0))
		# Dressed blocks with a glowing edge, so the dry stones are easy to find in the flood.
		var s := Sculpt.new(70 + i)
		s.floor_y = -0.3
		for bx in 3:
			for bz in 3:
				s.box(Vector3(1.64, 0.6, 1.64), Vector3((bx - 1) * 1.67, 0, (bz - 1) * 1.67), s.vary(STONE.lightened(0.14), 0.08), Vector3.ZERO, Vector2(0.97, 0.97))
		s.layer = Sculpt.Layer.GLOW
		for side in 4:
			s.begin(Vector3.ZERO, side * 90.0)
			s.box(Vector3(4.9, 0.05, 0.04), Vector3(0, 0.12, 2.52), Color(0.4, 0.8, 1.0))
			s.end()
		s.commit(stone)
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
	run.add_section("Tomb of the Unsworn King", -300.0, -360.0, [], h)
	Greybox.label(self, "TOMB OF THE UNSWORN KING", Vector3(0, 7, -303), 64)

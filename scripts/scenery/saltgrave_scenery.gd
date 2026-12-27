class_name SaltgraveScenery
extends RefCounted
## What Saltgrave Barrow looks like, area by area, from the stormy cove down to the king's tomb.
## saltgrave_barrow.gd owns the layout, collision, enemies and bosses (environment-art spec E13).
## Fighting floors stay plain and flat: nothing here is taller than 5 cm where bosses are fought
## and nothing on those floors is red or orange, so ground warnings stand out (E4).

const SAND := Color(0.5, 0.46, 0.38)
const WET_SAND := Color(0.38, 0.35, 0.3)
const CLIFF := Color(0.33, 0.35, 0.39)
const HEATH := Color(0.31, 0.35, 0.22)
const BLOCKS := Color(0.36, 0.38, 0.42)
const FLOOR := Color(0.34, 0.36, 0.4)
const KELP := Color(0.24, 0.32, 0.16)
const SAIL := Color(0.45, 0.2, 0.17)
const TIDE := Color(0.4, 0.8, 1.0)
const SEER := Color(0.45, 1.0, 0.62)
const DARK := Color(0, 0, 0, 0)
const HAG := Color(0.76, 0.42, 1.0)
const COLD_CORE := Color(0.8, 0.95, 1.0)

## ChatGPT's two landmarks (art/saltgrave-sleeper): the cracked bell and the island that breathes.
const LANDMARKS := preload("res://assets/sleeper/landmarks.tscn")
## The fallen bell: where its middle lies (saltgrave_barrow.gd collides with it) and how big it is.
const BELL := Vector3(14.6, 0, -19.5)
const BELL_SIZE := 1.4
## The middle of the breathing island, in the sea west of the cove. It is about 250 metres long.
const ISLAND := Vector3(-165, 0, 18)

var root: Node3D
var s: Sculpt
## The way in this run picked (dungeon spec D40): decides what lies south and east of the cove.
var start: StringName = &"shingle"


func build(level: Node3D, start_id: StringName = &"shingle") -> void:
	start = start_id
	root = Node3D.new()
	root.name = "Scenery"
	level.add_child(root)
	var we := Scenery.stage(root, Scenery.mood("saltgrave_cove"))
	var path := MoodPath.new()
	path.name = "MoodPath"
	path.environment = we.environment
	path.sun = root.get_node("Sun")
	match start:
		&"cave":
			path.rooms = [[Rect2(21, -50, 44, 52), Scenery.mood("saltgrave_cave")]]
		&"reef", &"headland":
			path.stops = [[90.0, Scenery.mood("saltgrave_" + String(start))]]
		&"ship":
			path.stops = [[150.0, Scenery.mood("saltgrave_ship")], [82.0, Scenery.mood("saltgrave_reef")]]
		&"camp":
			path.stops = [[150.0, Scenery.mood("saltgrave_camp")], [78.0, Scenery.mood("saltgrave_headland")]]
	path.stops += [[4.0, Scenery.mood("saltgrave_cove")], [-96.0, Scenery.mood("saltgrave_stair")], [-150.0, Scenery.mood("saltgrave_hall")],
		[-200.0, Scenery.mood("saltgrave_morrigh")], [-242.0, Scenery.mood("saltgrave_causeway")], [-300.0, Scenery.mood("saltgrave_tomb")]]
	root.add_child(path)
	_outer_land()
	SaltgraveStartsScenery.new().build(root, start)
	_cove()
	_brannoc()
	_barrow_mouth()
	_stair()
	_hall()
	_morrigh()
	_causeway()
	_tomb()


# ------------------------------------------------------------ shared pieces

## Walls of cut stone up to `height`, with raw rock above leaning away, on both sides of the route.
## `thin` is for walls with a room behind them: no hillside there, only the back of the rock.
func _barrow_walls(z0: float, z1: float, width: float, height: float, color: Color, thin: bool = false) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 + 0.1)
		var inward := Vector3(-side, 0, 0)
		s.quad(Vector3(x + side * 0.12, 0, z0 if side < 0 else z1), Vector3(x + side * 0.12, 0, z1 if side < 0 else z0), Vector3(x + side * 0.12, height, z1 if side < 0 else z0), Vector3(x + side * 0.12, height, z0 if side < 0 else z1), color.darkened(0.45))
		Props.block_wall(s, Vector3(x, 0, z0), Vector3(x, 0, z1), height, inward, color, 0.5)
		s.begin(Vector3(0, height - 0.5, 0))
		Props.cliff(s, Vector3(x + side * 0.4, 0, z0 + 0.5), Vector3(x + side * 0.4, 0, z1 - 0.5), 4.6 if not thin else 1.6, inward, CLIFF, HEATH, 2.0 if not thin else 0.5, 5.5 if not thin else 1.0)
		s.end()
		if thin:
			continue
		# Hillside behind the wall, so nothing is hollow when you zoom out.
		var in_x := width * 0.5 + 2.6
		s.ground(Rect2(in_x if side > 0 else -30.0, z1, 30.0 - in_x, z0 - z1), 6.0, func(px: float, pz: float) -> float: return height + 3.0 + 0.8 * sin(px * 0.5 + pz * 0.3), func(px: float, pz: float) -> Color: return HEATH.lerp(CLIFF, Scenery.blotch(px, pz, 9.0) * 0.8))


## Cross walls beside a doorway.
func _cross_wall(z: float, width: float, gap: float, height: float, color: Color) -> void:
	var side := (width - gap) * 0.5
	for k: float in [-1.0, 1.0]:
		var x0 := k * gap * 0.5
		var x1 := k * (gap * 0.5 + side)
		for f: float in [-1.0, 1.0]:
			Props.block_wall(s, Vector3(minf(x0, x1), 0, z + f * 0.45), Vector3(maxf(x0, x1), 0, z + f * 0.45), height, Vector3(0, 0, f), color, 0.4)
		s.box(Vector3(side, height, 0.8), Vector3((x0 + x1) * 0.5, height * 0.5, z), color.darkened(0.5))
		s.box(Vector3(side, 0.5, 1.5), Vector3((x0 + x1) * 0.5, height + 0.1, z), color.darkened(0.1))


## Stone ribs over the route, like the inside of a ship. Never over a boss floor.
func _ribs(zs: Array, width: float, height: float, color: Color) -> void:
	for z: float in zs:
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(0.9, height, 1.0), Vector3(side * (width * 0.5 - 0.15), height * 0.5, z), color, Vector3.ZERO, Vector2(0.85, 0.85))
		var last := Vector3(-width * 0.5 + 0.1, height - 0.4, z)
		for i in range(1, 8):
			var t := i / 7.0
			var p := Vector3(lerpf(-width * 0.5 + 0.1, width * 0.5 - 0.1, t), height - 0.4 + sin(t * PI) * 2.6, z)
			var d := p - last
			s.box(Vector3(d.length() + 0.12, 0.75, 0.85), (p + last) * 0.5, s.vary(color, 0.08), Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))
			last = p


func _torch(at: Vector3, turn: float, color: Color) -> void:
	Props.wall_torch(s, at, turn, color, color.lerp(Color.WHITE, 0.6))


## The land you glimpse over the walls, and the open sea west of the cove.
func _outer_land() -> void:
	Scenery.sea(root, Vector3(-140, 0.12, 30), Vector2(240, 380), Color(0.05, 0.1, 0.15), Color(0.22, 0.32, 0.36), not SaltgraveStarts.uses_reef(start))
	if SaltgraveStarts.uses_reef(start):
		Scenery.sea(root, Vector3(70, 0.12, 149), Vector2(180, 142), Color(0.05, 0.1, 0.15), Color(0.22, 0.32, 0.36), false)
	var o := Sculpt.new(51)
	o.floor_dark = 0.0
	var tint := func(x: float, z: float) -> Color: return HEATH.lerp(CLIFF, Scenery.blotch(x, z, 9.0) * 0.8)
	var rise := func(x: float, z: float) -> float:
		return 9.5 + 3.0 * sin(x * 0.06 + z * 0.04) + 2.0 * sin(z * 0.09) + maxf(absf(x) - 40.0, 0.0) * 0.12
	# Holes are left where a room beside the route is open to the sky.
	o.ground(Rect2(25.5, -375, 130, 264), 8.0, rise, tint, Rect2(25.5, -202, 20, 30))
	o.ground(Rect2(25.5, -111, 130, 136), 8.0, rise, tint, Rect2(25.5, -51, 38, 52) if start == &"cave" else Rect2())
	o.ground(Rect2(-150, -375, 124.5, 268), 8.0, func(x: float, z: float) -> float: return rise.call(x, z) * smoothstep(-106.0, -122.0, z) - 2.0 * (1.0 - smoothstep(-106.0, -122.0, z)), tint, Rect2(-45.5, -202, 20, 30))
	o.ground(Rect2(-26, -400, 52, 44), 8.0, func(x: float, z: float) -> float: return rise.call(x, z) + 2.0, tint)
	if SaltgraveStarts.uses_reef(start):
		# Cliffs east of the reef, falling away to open sea in the south.
		o.ground(Rect2(25.5, 25, 130, 80), 8.0, func(x: float, z: float) -> float: return rise.call(x, z) * smoothstep(100.0, 78.0, z) - 1.0, tint)
	elif SaltgraveStarts.uses_headland(start):
		# Rolling heath round the clifftop.
		var far := 134.0 if start == &"camp" else 78.0
		var moor := func(x: float, z: float) -> float: return 6.5 + 4.0 * smoothstep(22.0, 60.0, x) + 5.0 * smoothstep(far, far + 24.0, z) * smoothstep(-60.0, -20.0, x) + 1.5 * sin(x * 0.07 + z * 0.05)
		o.ground(Rect2(25.5, 6, 130, 190), 8.0, moor, tint)
		if start == &"headland":
			o.ground(Rect2(21.0, 26, 4.6, 54), 4.6, func(_x: float, _z: float) -> float: return 6.2, tint)
		o.ground(Rect2(-60, far + 3.0, 86, 80), 8.0, func(x: float, z: float) -> float: return moor.call(x, z) * smoothstep(-44.0, -26.0, x) - 1.0, tint)
	else:
		o.ground(Rect2(-60, 6, 220, 40), 8.0, func(x: float, z: float) -> float: return rise.call(x, z) * smoothstep(-34.0, -20.0, x), tint)
	# The range stands back far enough to leave room for the starts in the south.
	var rock := Color(0.2, 0.24, 0.31)
	var snow := Color(0.5, 0.55, 0.62)
	if SaltgraveStarts.from_the_south(start):
		Scenery.mountains(o, Vector3(0, 0, -160), 320.0, 85.0, 12, rock, snow, -75.0, 32.0)
		Scenery.mountains(o, Vector3(20, 0, 60), 300.0, 95.0, 11, rock, snow, 0.0, 150.0)
	else:
		Scenery.mountains(o, Vector3(0, 0, -160), 320.0, 85.0, 22, rock, snow, -75.0, 160.0)
	# Sea-stacks standing off the beach.
	for p: Array in [[Vector3(-58, -1, 24), 10.0, 6.0], [Vector3(-88, -1, -80), 26.0, 13.0], [Vector3(-75, -1, -95), 20.0, 12.0]]:
		Props.standing_stone(o, p[0], p[1], p[2], CLIFF)
	# The Salt Court, as far as the sea has left it standing. A few windows still burn.
	# Its towers keep to the north-west, so the breathing island has open water in front of it.
	for q: Array in [[Vector3(-36, -2, -55), 21.0, 2.7, Vector2(2, 5), false, TIDE], [Vector3(-51, -3, -66), 30.0, 3.4, Vector2(-3, -4), false, DARK], [Vector3(-33, -2, -72), 11.0, 2.6, Vector2(5, 9), true, DARK],
			[Vector3(-68, -4, -56), 26.0, 3.4, Vector2(3, -6), true, DARK], [Vector3(-62, -4, -92), 34.0, 3.8, Vector2(-2, 4), false, TIDE], [Vector3(-38, -2, -100), 14.0, 2.8, Vector2(-6, -5), true, DARK]]:
		CourtProps.round_tower(o, q[0], q[1], q[2], q[5], q[3], q[4])
	o.commit(root, 0.3, 1.8, false)
	Scenery.birds(root, Vector3(-34, 15, -28), 14.0, 7, Color(0.8, 0.82, 0.85), 22.0)


## Only the way in, for the Salt Court: the start itself and the land round it, down to the edge of the
## beach (z = 4). `p_root` stands where the cove's own middle line would be.
func build_way_in(p_root: Node3D, start_id: StringName, has_tunnel: bool = false) -> void:
	root = p_root
	start = start_id
	var ways := SaltgraveStartsScenery.new()
	ways.has_tunnel = has_tunnel
	ways.build(root, start)
	var o := Sculpt.new(51)
	o.floor_dark = 0.0
	var tint := func(x: float, z: float) -> Color: return HEATH.lerp(CLIFF, Scenery.blotch(x, z, 9.0) * 0.8)
	var rise := func(x: float, z: float) -> float: return 9.5 + 3.0 * sin(x * 0.06 + z * 0.04) + 2.0 * sin(z * 0.09)
	s = Sculpt.new(53)
	match start:
		&"cave":
			var mouth := SaltgraveStarts.CAVE_MOUTH_Z
			Props.cliff(s, Vector3(20.2, 0, 4.5), Vector3(20.2, 0, mouth.x + 0.4), 11.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0, 4.5)
			Props.cliff(s, Vector3(20.2, 0, mouth.y - 0.4), Vector3(20.2, 0, -46.0), 11.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0, 4.5)
			o.ground(Rect2(25.5, -46, 90, 76), 6.0, func(x: float, z: float) -> float: return rise.call(x, z) * smoothstep(115.0, 85.0, x) * smoothstep(30.0, 14.0, z) - 1.5, tint, Rect2(25.5, -51, 38, 52))
		&"reef", &"ship":
			o.ground(Rect2(25.5, 4, 90, 100), 7.0, func(x: float, z: float) -> float: return rise.call(x, z) * smoothstep(100.0, 78.0, z) * smoothstep(115.0, 85.0, x) * smoothstep(4.0, 12.0, z) - 1.5, tint)
		&"headland", &"camp":
			var far := 134.0 if start == &"camp" else 78.0
			var moor := func(x: float, z: float) -> float: return (6.5 + 4.0 * smoothstep(22.0, 60.0, x) + 5.0 * smoothstep(far, far + 24.0, z)) * smoothstep(115.0, 85.0, x) * smoothstep(far + 80.0, far + 50.0, z) - 0.5
			o.ground(Rect2(25.5, 6, 90, far + 74.0), 8.0, moor, tint)
			o.ground(Rect2(-60, far + 3.0, 86, 74), 8.0, func(x: float, z: float) -> float: return moor.call(x, z) * smoothstep(-44.0, -26.0, x) - 1.0, tint)
			# From the clifftop's edge to the heath, all the way down to the beach.
			o.ground(Rect2(20.5, 6, 6.0, far - 4.0), 3.0, func(_x: float, z: float) -> float: return lerpf(5.4, 5.9, smoothstep(6.0, 26.0, z)), tint)
			for side: float in [-1.0, 1.0]:
				Props.cliff(s, Vector3(minf(side * 6.8, side * 21), 0, 4.2), Vector3(maxf(side * 6.8, side * 21), 0, 4.2), 9.6, Vector3(0, 0, -1), CLIFF, HEATH, 2.0, 2.4)
	s.commit(root, 0.35)
	o.commit(root, 0.3, 1.8, false)


# ------------------------------------------------------------ 1. Wreckers' Cove

func _sand(area: Rect2, waterline: float) -> void:
	s = Sculpt.new(int(absf(area.position.y)) + 52)
	s.floor_dark = 0.0
	s.ground(area, 1.0, func(_x: float, _z: float) -> float: return 0.0, func(x: float, z: float) -> Color:
		var c := SAND.lerp(SAND.darkened(0.14), Scenery.blotch(x, z, 3.5))
		return c.lerp(WET_SAND, smoothstep(waterline + 7.0, waterline + 0.5, x)), Rect2(), Sculpt.Stuff.SAND)
	s.commit(root, 0.45, 1.8, false)
	# Shingle lies in drifts: thick along the tideline and under the cliff.
	Scenery.litter(root, area, int(area.get_area() * 5.0), func(x: float, z: float) -> float:
		var tide := 1.0 - clampf(absf(x - waterline - 1.2) / 2.2, 0.0, 1.0)
		var foot := smoothstep(15.0, 20.0, x)
		return clampf((tide + foot) * Scenery.blotch(x, z, 2.2) * 1.3 + 0.03, 0.0, 1.0), CLIFF.lightened(0.12))


## Low rocks along the west side: the cove is open to the sea there.
func _sea_rocks(z0: float, z1: float, x: float) -> void:
	var z := z0
	while z > z1:
		Props.rocks(s, Vector3(x - s.rng.randf_range(0.2, 1.4), -0.2, z), s.rng.randf_range(0.9, 1.9), 3, CLIFF.darkened(0.1))
		z -= s.rng.randf_range(1.8, 2.8)


## The bell lies on its side, crown against the cliff, with its crack toward the way in. The breathing island is far
## out in the west, behind the drowned towers. Neither has any collision of its own.
func _landmarks() -> void:
	var both := LANDMARKS.instantiate() as Node3D
	var bell := both.get_node("Bell") as Node3D
	bell.rotation = Vector3(-1.72, -1.75, 0)
	bell.scale = Vector3.ONE * BELL_SIZE
	# The model stands on its rim, so step back half its height to put the middle on the spot.
	bell.position = BELL + Vector3(0, 2.2, 0) - bell.basis.y * 1.9
	(both.get_node("Whale") as Node3D).position = ISLAND
	root.add_child(both)
	for piece: MeshInstance3D in bell.find_children("*", "MeshInstance3D", true, false):
		ShadowTwin.simplify(piece, piece.mesh.get_faces())
	# The island is further out than the sun's shadows reach.
	for piece: MeshInstance3D in both.get_node("Whale").find_children("*", "MeshInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cove() -> void:
	_sand(Rect2(-20, -50, 40, 54.5), -6.0)
	s = Sculpt.new(53)
	if start == &"cave":
		# The cliff opens where the smugglers' cave comes out, under an arch of rock.
		var mouth := SaltgraveStarts.CAVE_MOUTH_Z
		Props.cliff(s, Vector3(20.2, 0, 4.5), Vector3(20.2, 0, mouth.x + 0.4), 11.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0, 4.5)
		Props.cliff(s, Vector3(20.2, 0, mouth.y - 0.4), Vector3(20.2, 0, -50.5), 11.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0, 4.5)
	else:
		Props.cliff(s, Vector3(20.2, 0, 4.5), Vector3(20.2, 0, -50.5), 11.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0)
	if SaltgraveStarts.uses_headland(start):
		for side: float in [-1.0, 1.0]:
			Props.cliff(s, Vector3(minf(side * 6.8, side * 21), 0, 4.2), Vector3(maxf(side * 6.8, side * 21), 0, 4.2), 9.6, Vector3(0, 0, -1), CLIFF, HEATH, 2.0, 2.4)
	elif not SaltgraveStarts.uses_reef(start):
		Props.cliff(s, Vector3(-21, 0, 4.2), Vector3(21, 0, 4.2), 10.0, Vector3(0, 0, -1), CLIFF, HEATH, 2.5)
	_sea_rocks(3.0, -50.0, -20.5)
	# A fallen tower, a wrecked boat and another tower lie where the collision boxes are.
	CourtProps.fallen_tower(s, Vector3(-14, 0, -10), 20)
	CourtProps.fallen_tower(s, Vector3(-12, 0, -40), -15)
	CourtProps.round_boat(s, Vector3(14, 0.1, -28), 70, 9.5, SAIL, true, Vector2(4, 16))
	# The landmark: the bell of the Salt Court, under the stump of the tower it fell from.
	CourtProps.round_tower(s, Vector3(24.5, 10.0, -23), 11.0, 3.2, DARK, Vector2(3, 4), true)
	_landmarks()
	for i in 9:
		var a := TAU * i / 9.0
		Props.rocks(s, BELL + Vector3(cos(a), 0, sin(a)) * 3.3, s.rng.randf_range(0.4, 0.8), 2, CLIFF)
		CourtProps.coral(s, BELL + Vector3(cos(a + 0.3), 0, sin(a + 0.3)) * 3.5, s.rng.randf_range(0.6, 1.2), CourtProps.CORALS[i % 4])
	Props.rubble(s, Vector3(18.0, 0, -24.0), 1.2, 10, BLOCKS)
	# What is left of the court's arcade, out in the surf.
	for i in 5:
		CourtProps.court_arch(s, Vector3(-25.5 - (i % 2) * 1.2, -0.8, -4 - i * 10.5), 84, 7.5 + (i % 3), i % 2 == 0)
	# Coral has taken the shallows and the foot of the cliff.
	for i in 22:
		CourtProps.coral(s, Vector3(s.rng.randf_range(-19.4, -16.8), 0, s.rng.randf_range(-48, 2)), s.rng.randf_range(0.6, 1.5), CourtProps.CORALS[s.rng.randi_range(0, 3)])
	for i in 12:
		CourtProps.coral(s, Vector3(s.rng.randf_range(18.0, 19.4), 0, s.rng.randf_range(-48, -20)), s.rng.randf_range(0.5, 1.1), CourtProps.CORALS[s.rng.randi_range(0, 3)])
	# The wreckers' camp by the south cliff.
	Props.campfire(s, Vector3(13.4, 0, -4.4))
	for p: Array in [[Vector3(17.6, 0, -4.2), 1.0], [Vector3(16.4, 0, -3.6), 0.9], [Vector3(17.3, 1.0, -4.0), 0.8], [Vector3(18.4, 0, -9.0), 1.0]]:
		Props.crate(s, p[0], p[1], s.rng.randf() * 40.0)
	for p: Vector3 in [Vector3(15.0, 0, -2.4), Vector3(17.8, 0, -10.4), Vector3(10.4, 0, -29.6)]:
		Props.barrel(s, p)
	Props.barrel(s, Vector3(9.4, 0, -25.8), 1.0, 40)
	Props.whale_ribs(s, Vector3(-14.5, 0, -25), 12, 7, 1.25)
	if start != &"cave":
		Props.anchor(s, Vector3(17.6, 0, -36), 30, 1.5, Vector2(-24, 10))
	Props.rowboat(s, Vector3(16.6, 0, -43), 35)
	Props.fish_rack(s, Vector3(17.6, 0, -13.0), 90)
	# Driftwood and kelp along the tideline.
	for i in 16:
		var p := Vector3(-5.4 + s.rng.randf_range(-0.8, 0.8), 0, 2 - i * 3.2)
		if i % 3 == 0:
			Props.deadwood(s, &"driftwood", p, s.rng.randf() * 360.0, s.rng.randf_range(0.6, 1.0))
		else:
			for k in 3:
				s.ball(Vector3(0.35, 0.05, 0.22), p + Vector3(s.rng.randf_range(-0.5, 0.5), 0.02, s.rng.randf_range(-0.5, 0.5)), KELP, 0.3, 0)
	# Wreckers' lanterns: false lights that lure ships onto the rocks.
	for p: Vector3 in [Vector3(-17.6, 0.3, -2), Vector3(-18.2, 0.3, -31), Vector3(18.4, 0, -46.5)]:
		Props.lantern_post(s, p, 90 if p.x < 0 else -90, Color(1.0, 0.62, 0.25))
	# The way on: a whale's jaw standing between two crags.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			Props.rock(s, Vector3(side * (8.4 + i * 2.2), -0.4, -50 + s.rng.randf_range(-0.5, 0.5)), 2.3 - i * 0.05, CLIFF, 1.25 + s.rng.randf() * 0.4)
		s.tube([Vector3(side * 6.4, -0.3, -49.6), Vector3(side * 6.9, 3.0, -49.8), Vector3(side * 5.0, 6.4, -50), Vector3(side * 0.5, 8.4, -50.2)], 0.55, 0.16, Props.BONE, 7)
		for k in 7:
			CourtProps.coral(s, Vector3(side * (6.6 + k * 0.12), k * 0.45, -49.0), 0.8, CourtProps.CORALS[k % 4])
		Props.skull(s, Vector3(side * 6.2, 0, -48.4), side * -20.0, 1.6)
	s.commit(root, 0.35)
	Scenery.smoke(root, Vector3(13.4, 1.4, -4.4), Color(0.3, 0.31, 0.33, 0.35))
	Scenery.fire_light(root, Vector3(13.4, 1.2, -4.4), 3.6)
	Scenery.mist(root, Vector3(-26, 0.8, -30), Vector3(24, 1.0, 70), 14, Color(0.62, 0.68, 0.72, 0.16), Vector2(6, 11))


# ------------------------------------------------------------ 2. Brannoc's Cove Mouth

func _brannoc() -> void:
	_sand(Rect2(-22, -96, 44, 46), -20.0)
	s = Sculpt.new(54)
	Props.cliff(s, Vector3(22.2, 0, -49.5), Vector3(22.2, 0, -97), 12.0, Vector3(-1, 0, 0), CLIFF, HEATH, 3.0)
	_sea_rocks(-52.0, -96.0, -22.6)
	# The wreck ring: pieces of hull stand where the ten collision blocks are.
	for i in 10:
		var a := TAU * i / 10.0
		s.begin(Vector3(cos(a) * 19, 0, -73 + sin(a) * 19), rad_to_deg(-a))
		for k in 4:
			var z := -1.35 + k * 0.9
			s.tube([Vector3(0.5, -0.1, z), Vector3(0.1, 1.1, z), Vector3(0.35, 2.3 + s.rng.randf() * 0.8, z)], 0.13, 0.07, Props.DARK_WOOD, 5)
		for k in 5:
			s.box(Vector3(0.1, 0.36, 3.1 * s.rng.randf_range(0.65, 1.0)), Vector3(0.18 + absf(k - 2.0) * 0.09, 0.3 + k * 0.42, s.rng.randf_range(-0.2, 0.2)), s.vary(Props.WOOD.darkened(0.2), 0.16), Vector3(s.rng.randf_range(-3, 3), 0, 0))
		if i % 3 == 0:
			CourtProps.barnacles(s, Vector3(0.05, 1.1, 0), 1.0, 26, Vector3(-1, 0, 0))
		for k in 3:
			s.ball(Vector3(0.3, 0.14, 0.3), Vector3(s.rng.randf_range(-0.3, 0.6), 0.08, s.rng.randf_range(-1.6, 1.6)), KELP, 0.3, 0)
		s.end()
	# Two signal fires either side of the way in, where the old torches were.
	for x: float in [-18.0, 18.0]:
		s.cyl(1.0, 0.8, 1.5, Vector3(x, 0, -55), CLIFF, 7)
		s.begin(Vector3(x, 1.5, -55))
		Props.brazier(s, Vector3.ZERO, 0.9)
		s.end()
	# A great round-bellied ship broken on the rocks, out in the surf: Brannoc's last catch.
	CourtProps.round_boat(s, Vector3(-34, -0.4, -66), 24, 24.0, SAIL, true, Vector2(7, 24))
	for p: Vector3 in [Vector3(20.6, 0, -62), Vector3(20.8, 0, -84)]:
		Props.anchor(s, p, -80, 1.5, Vector2(-18, 0))
	Props.whale_ribs(s, Vector3(19.4, 0, -90.5), 40, 5, 0.9)
	s.commit(root, 0.35)
	for x: float in [-18.0, 18.0]:
		Scenery.fire_light(root, Vector3(x, 3.2, -55), 4.0)
	Scenery.mist(root, Vector3(-32, 0.8, -74), Vector3(18, 1.0, 40), 9, Color(0.62, 0.68, 0.72, 0.16), Vector2(6, 11))


## The barrow's front: a grass mound with a carved doorway, seen from the beach.
func _barrow_mouth() -> void:
	s = Sculpt.new(55)
	_cross_wall(-96, 44, 10, 5.0, BLOCKS)
	s.begin(Vector3(0, 0, -96))
	Props.gateway(s, Vector3.ZERO, 9.4, 5.6, BLOCKS.lightened(0.08), TIDE, 2.0)
	# The mound rises behind the wall.
	for side: float in [-1.0, 1.0]:
		s.begin(Vector3(0, 4.6, -0.8))
		# Thin over the doorway, so it doesn't hang into the stair; a deep hill further out.
		for span: Vector3 in [Vector3(5.5, 10.5, 1.0), Vector3(10.0, 23.0, 5.5)]:
			Props.cliff(s, Vector3(minf(side * span.x, side * span.y), 0, 0), Vector3(maxf(side * span.x, side * span.y), 0, 0), 5.0, Vector3(0, 0, 1), HEATH.darkened(0.1), HEATH, 1.0 if span.z < 2.0 else 3.5, span.z)
		s.end()
		Props.standing_stone(s, Vector3(side * 9.2, 0, 3.6), 6.2, 2.0, BLOCKS.lightened(0.05), "vows", TIDE, -side * 14.0, Vector2(3, side * 2))
		Props.standing_stone(s, Vector3(side * 14.4, 0, 3.0), 4.4, 1.6, BLOCKS, "ogham", TIDE, -side * 18.0, Vector2(-2, side * -4))
		Props.skull(s, Vector3(side * 7.4, 0, 2.6), side * -15.0, 1.4)
		Props.candles(s, Vector3(side * 7.9, 0, 3.4), 5)
	s.end()
	s.commit(root, 0.3)
	Scenery.lamp(root, Vector3(0, 4.0, -93), TIDE, 1.6, 11.0, 0.0)


# ------------------------------------------------------------ 3. The Drowning Stair

func _stair() -> void:
	s = Sculpt.new(56)
	s.floor_dark = 0.0
	s.box(Vector3(22, 0.3, 54), Vector3(0, -0.16, -123), FLOOR.darkened(0.55))
	Props.flagstones(s, Rect2(-7, -150, 14, 54), 0.045, FLOOR)
	s.commit(root, 0.8, 1.8, false)
	s = Sculpt.new(57)
	_barrow_walls(-96.8, -150, 22, 7.6, BLOCKS)
	# The dry ledges: big worn blocks.
	for side: float in [-1.0, 1.0]:
		var z := -98.0
		while z > -148.0:
			var l := minf(s.rng.randf_range(1.7, 2.7), z + 148.0)
			s.box(Vector3(3.96, 0.6, l - 0.05), Vector3(side * 9.0, 0.3 - s.rng.randf() * 0.015, z - l * 0.5), s.vary(BLOCKS.lightened(0.1), 0.1), Vector3.ZERO, Vector2(0.985, 0.97))
			z -= maxf(l, 0.1)
	# Worn thresholds show where the stair steps down.
	for i in 6:
		s.box(Vector3(13.9, 0.1, 0.5), Vector3(0, 0.0, -100 - i * 9), BLOCKS.lightened(0.12))
	_ribs([-102.0, -111.0, -120.0, -129.0, -138.0, -147.0], 22.0, 7.4, BLOCKS.lightened(0.06))
	# Between the ribs: burial niches with bones, urns and candles, and torches.
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var z := -106.5 - i * 9.0
			s.begin(Vector3(side * 10.95, 0, z), -90.0 * side)
			for y: float in [1.5, 3.3]:
				s.box(Vector3(3.2, 1.25, 0.1), Vector3(0, y + 0.62, 0.06), Color(0.07, 0.08, 0.1))
				s.box(Vector3(3.6, 0.2, 0.55), Vector3(0, y, 0.2), BLOCKS.lightened(0.1))
				s.box(Vector3(3.6, 0.24, 0.45), Vector3(0, y + 1.36, 0.15), BLOCKS.lightened(0.05))
				for k in 3:
					var at := Vector3(-1.1 + k * 1.1 + s.rng.randf_range(-0.2, 0.2), y + 0.1, 0.24)
					match s.rng.randi_range(0, 3):
						0, 1:
							Props.skull(s, at, s.rng.randf_range(-30, 30), 1.3)
						2:
							Props.urn(s, at, 0.9, Color(0.36, 0.33, 0.33))
						3:
							Props.candles(s, at, 3)
			s.end()
	for z: float in [-102.0, -120.0, -138.0]:
		_torch(Vector3(-10.35, 3.2, z), 90, Props.FIRE)
		_torch(Vector3(10.35, 3.2, z), -90, Props.FIRE)
	# Kelp hangs where high tides left it.
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		s.begin(Vector3(side * 10.7, s.rng.randf_range(4.8, 7.4), s.rng.randf_range(-148, -98)), 90)
		Props.hanging(s, Vector3.ZERO, s.rng.randf_range(1.2, 2.6), 6, 0.7, KELP.lightened(0.06))
		s.end()
	s.commit(root, 0.7)
	for z: float in [-102.0, -120.0, -138.0]:
		for side: float in [-1.0, 1.0]:
			Scenery.fire_light(root, Vector3(side * 9.7, 4.0, z), 2.6, 11.0)
	# Moonlight falls between the arches.
	for z: float in [-106.0, -122.0, -139.0]:
		Scenery.shaft(root, Vector3(6, 13, z - 3), Vector3(-1.5, 0.3, z), Color(0.62, 0.82, 1.0), 0.24, 2.4)
	Scenery.drips(root, Vector3(0, 8.0, -123), Vector3(16, 0.5, 50), 46)
	Scenery.mist(root, Vector3(0, 0.7, -124), Vector3(16, 0.5, 48), 10, Color(0.4, 0.6, 0.72, 0.09), Vector2(4, 7))


# ------------------------------------------------------------ 4. Hall of Standing Stones

func _hall() -> void:
	s = Sculpt.new(58)
	s.floor_dark = 0.0
	s.box(Vector3(36, 0.3, 50), Vector3(0, -0.16, -175), FLOOR.darkened(0.55))
	Props.flagstones(s, Rect2(-18, -200, 36, 50), 0.045, FLOOR.lerp(Color(0.32, 0.4, 0.34), 0.45))
	s.commit(root, 0.55, 1.8, false)
	s = Sculpt.new(59)
	_cross_wall(-150, 36, 21.4, 7.0, BLOCKS)
	var hall := BLOCKS.lerp(Color(0.32, 0.42, 0.36), 0.35)
	_barrow_walls(-150.5, -176, 36, 8.6, hall)
	_barrow_walls(-176, -185, 36, 8.6, hall, true)
	_barrow_walls(-189, -200, 36, 8.6, hall, true)
	_side_rooms(hall)
	# The standing stones, eight a side, all carved with Ogham.
	for i in 8:
		var z := -154.0 - i * 6.0
		for side: float in [-1.0, 1.0]:
			Props.standing_stone(s, Vector3(side * 16, 0, z), 5.6 + s.rng.randf_range(-0.5, 0.9), 1.7, Props.STONE.lerp(Props.MOSS, 0.16), "ogham", SEER, -90.0 * side, Vector2(s.rng.randf_range(-3, 3), s.rng.randf_range(-3, 3)))
			if i % 2 == 0:
				for k in 3:
					Props.mushroom(s, Vector3(side * (15.0 - k * 0.3), 0, z + 1.2 + k * 0.3), s.rng.randf_range(0.6, 1.2), Color(0.36, 0.42, 0.36), SEER)
			if i % 3 == 1:
				# Offerings: warm light against the green.
				Props.candles(s, Vector3(side * 14.6, 0, z + 0.5), 7)
				Scenery.lamp(root, Vector3(side * 14.3, 0.9, z + 0.5), Props.FIRE, 1.4, 5.0)
	# A kerb along the flooded channel, broken so you can step in anywhere.
	for side: float in [-1.0, 1.0]:
		var z := -151.0
		while z > -199.0:
			if s.rng.randf() < 0.72:
				s.box(Vector3(0.45, 0.09, 1.3), Vector3(side * 5.0, 0.02, z), BLOCKS.lightened(0.12), Vector3(0, s.rng.randf_range(-3, 3), 0))
			z -= 1.45
	# Roots break through from the hill above.
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -153.0 - i * 3.3
		var x := side * 17.8
		s.tube([Vector3(x + side * 1.2, 10.5, z), Vector3(x - side * 0.6, 8.2, z + 0.5), Vector3(x, 5.2, z - 0.4), Vector3(x - side * 0.3, 2.6 + s.rng.randf() * 2.0, z + 0.7)], 0.32, 0.05, Props.DARK_WOOD.lightened(0.06), 5)
		s.begin(Vector3(side * 17.6, 8.0, z + 1.4), 90)
		Props.hanging(s, Vector3.ZERO, 2.6, 7, 0.9, Color(0.3, 0.42, 0.22))
		s.end()
	# The event circle's floor: two carved rings round the five Ogham stones.
	var c := Vector3(-10, 0, -176)
	for r: float in [3.4, 7.2]:
		for i in 40:
			var a := TAU * i / 40.0
			s.box(Vector3(0.5 if r < 5.0 else 1.05, 0.05, 0.16), c + Vector3(cos(a) * r, 0.022, sin(a) * r), SEER.darkened(0.72), Vector3(0, 90.0 - rad_to_deg(a), 0))
	_torch(Vector3(-17.8, 4.2, -163), 90, SEER)
	_torch(Vector3(17.8, 4.2, -187), -90, SEER)
	_cross_wall(-200, 36, 10, 6.4, BLOCKS)
	Props.gateway(s, Vector3(0, 0, -200), 9.4, 5.6, BLOCKS.lightened(0.05), HAG, 1.8)
	s.commit(root, 0.5)
	Scenery.lamp(root, Vector3(-15, 5, -165), SEER, 2.4, 14.0, 0.0)
	Scenery.lamp(root, Vector3(15, 5, -185), SEER, 2.4, 14.0, 0.0)
	for z: float in [-162.0, -186.0]:
		Scenery.shaft(root, Vector3(-9, 14, z - 4), Vector3(-15, 0.3, z), SEER, 0.2, 2.6)
	Scenery.fireflies(root, Vector3(0, 1.6, -175), Vector3(32, 3, 46), 60, SEER)
	Scenery.mist(root, Vector3(0, 0.6, -175), Vector3(30, 0.5, 44), 9, Color(0.4, 0.62, 0.5, 0.07), Vector2(4, 8))


## The Bone Crypt (west) and the Drowned Chapel (east), each behind a doorway in the hall's side wall.
func _side_rooms(hall: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var glow := COLD_CORE if side < 0.0 else TIDE
		var fire := Props.FIRE if side < 0.0 else TIDE
		var stone := hall.lerp(Color(0.42, 0.38, 0.34), 0.5) if side < 0.0 else BLOCKS.lerp(Color(0.2, 0.4, 0.46), 0.4)
		# The lintel over the door, and a carved frame on the hall's side.
		s.box(Vector3(0.9, 4.6, 4.2), Vector3(side * 18.5, 6.3, -187), hall)
		s.begin(Vector3(side * 18.1, 0, -187), 90)
		Props.gateway(s, Vector3.ZERO, 3.6, 4.0, hall.lightened(0.1), glow, 1.2)
		s.end()
		var near := side * 18.9
		var far := side * 39.0
		s.box(Vector3(20.6, 0.3, 18.4), Vector3(side * 29.0, -0.16, -187), stone.darkened(0.6))
		Props.flagstones(s, Rect2(minf(near, far), -196, 20.1, 18), 0.045, stone.lightened(0.05))
		for wall: Array in [[Vector3(near, 0, -178), Vector3(far, 0, -178), Vector3(0, 0, -1)], [Vector3(near, 0, -196), Vector3(far, 0, -196), Vector3(0, 0, 1)], [Vector3(far, 0, -196), Vector3(far, 0, -178), Vector3(-side, 0, 0)]]:
			var a: Vector3 = wall[0]
			var b: Vector3 = wall[1]
			if a.x > b.x:
				var swap := a
				a = b
				b = swap
			var toward: Vector3 = wall[2]
			var behind := (a + b) * 0.5 - toward * 0.35 + Vector3(0, 3.4, 0)
			s.box(Vector3(maxf(absf(b.x - a.x), 0.5), 6.8, maxf(absf(b.z - a.z), 0.5)), behind, stone.darkened(0.5))
			Props.block_wall(s, a, b, 6.8, toward, stone, 0.5)
			s.begin(Vector3(0, 6.2, 0))
			Props.cliff(s, a - toward * 0.4, b - toward * 0.4, 4.0, toward, CLIFF, HEATH, 1.6, 5.0)
			s.end()
		if side < 0.0:
			# Shelves of skulls and open coffins.
			for f: float in [-1.0, 1.0]:
				for i in 4:
					var x := -22.4 - i * 4.4
					s.begin(Vector3(x, 0, -187 + f * 8.9), 0.0 if f < 0.0 else 180.0)
					for y: float in [1.3, 2.7, 4.1]:
						s.box(Vector3(3.4, 0.16, 0.7), Vector3(0, y, 0.3), stone.lightened(0.12))
						for k in 5:
							if s.rng.randf() < 0.8:
								Props.skull(s, Vector3(-1.3 + k * 0.64, y + 0.08, 0.36), s.rng.randf_range(-20, 20), 1.2)
					Props.candles(s, Vector3(1.4, 0, 0.9), 4)
					s.end()
			for z: float in [-181.4, -192.6]:
				Props.sarcophagus(s, Vector3(-34.6, 0, z), 90, stone.lightened(0.1), COLD_CORE, true)
			Props.bones(s, Vector3(-23.4, 0, -181.6), 12, 1.8)
			Props.urn(s, Vector3(-20.4, 0, -194.4), 1.3)
			Props.urn(s, Vector3(-21.6, 0, -194.8), 0.9)
		else:
			# Broken pillars, drowned statues' plinths and weed on everything.
			for p: Array in [[Vector3(23.0, 0, -181.0), false], [Vector3(23.0, 0, -193.0), true], [Vector3(34.4, 0, -181.0), true], [Vector3(34.4, 0, -193.0), false]]:
				Props.pillar(s, p[0], 6.4, 0.6, stone.lightened(0.1), TIDE, p[1])
			for z: float in [-179.6, -194.4]:
				Props.statue(s, Vector3(37.6, 0, z), -90.0, 3.2, stone.lightened(0.15))
			for i in 16:
				var f := -1.0 if i % 2 == 0 else 1.0
				s.begin(Vector3(20.4 + i * 1.15, s.rng.randf_range(4.4, 6.6), -187 + f * 8.6))
				Props.hanging(s, Vector3.ZERO, s.rng.randf_range(1.2, 2.8), 6, 0.7, KELP.lightened(0.08))
				s.end()
			for i in 12:
				Props.mushroom(s, Vector3(s.rng.randf_range(20, 38), 0, -187 + (8.3 if i % 2 == 0 else -8.3)), s.rng.randf_range(0.7, 1.5), Color(0.3, 0.42, 0.46), TIDE)
		_torch(Vector3(far - side * 0.2, 3.4, -181.4), -90.0 * side, fire)
		_torch(Vector3(far - side * 0.2, 3.4, -192.6), -90.0 * side, fire)
		if side < 0.0:
			for z: float in [-181.4, -192.6]:
				Scenery.fire_light(root, Vector3(-37.6, 3.9, z), 2.6, 12.0)
		else:
			Scenery.lamp(root, Vector3(side * 34.0, 3.6, -187), glow, 2.6, 14.0, 0.0)
		Scenery.shaft(root, Vector3(side * 27.0, 14, -190), Vector3(side * 28.0, 0.2, -186), glow, 0.2, 2.6)


## The glowing seals across Morrigh's door. They sink into the floor when they break.
static func sealed_door(gate: Node3D) -> Node3D:
	var door := Node3D.new()
	gate.add_child(door)
	var b := Sculpt.new(66)
	b.floor_dark = 0.0
	b.layer = Sculpt.Layer.GLOW
	for f: float in [-1.0, 1.0]:
		for x in 5:
			for y in 3:
				b.begin(Vector3(-3.4 + x * 1.7, 0.9 + y * 1.5, 0.08 * f), 0.0 if f > 0.0 else 180.0)
				for st: Array in VowMarks.all[(x * 3 + y) % 12]:
					VowMarks._stroke(b, Vector3.ZERO, Vector2(st[0], st[1]), Vector2(st[2], st[3]), 0.09, HAG)
				b.end()
	for i in 10:
		b.box(Vector3(0.05, 5.0, 0.05), Vector3(-4.3 + i * 0.955, 2.5, 0), HAG.darkened(0.35))
	b.commit(door, 0.0, 1.8, false)
	var pane := MeshInstance3D.new()
	var quad := BoxMesh.new()
	quad.size = Vector3(9.2, 5.2, 0.04)
	pane.mesh = quad
	pane.position.y = 2.6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.32, 0.12, 0.5, 0.42)
	pane.material_override = mat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(pane)
	return door


## One seal: a violet stone in a clawed stand. It goes dark and cracks apart when broken.
static func seal_stone(sw: RouteSwitch, facing: float) -> void:
	var b := Sculpt.new(67)
	b.cyl(1.3, 1.0, 0.5, Vector3.ZERO, BLOCKS, 8)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		b.tube([d * 0.9 + Vector3(0, 0.3, 0), d * 1.25 + Vector3(0, 1.3, 0), d * 0.7 + Vector3(0, 2.4, 0)], 0.14, 0.04, Color(0.2, 0.18, 0.24), 5)
	b.commit(sw, 0.3)
	var gem := Node3D.new()
	gem.position.y = 1.6
	gem.rotation.y = facing
	sw.add_child(gem)
	b = Sculpt.new(68)
	b.floor_dark = 0.0
	b.layer = Sculpt.Layer.GLOW
	b.lathe([Vector2(0, -0.85), Vector2(0.55, -0.1), Vector2(0.5, 0.35), Vector2(0, 0.95)], Vector3.ZERO, HAG, 6)
	b.commit(gem, 0.0, 1.7, false)
	Scenery.lamp(sw, Vector3(0, 1.8, 0), HAG, 1.8, 8.0)
	sw.finished.connect(func() -> void:
		Fx.burst(sw, sw.global_position + Vector3(0, 1.6, 0), HAG, 2.2, 0.6)
		for l in sw.find_children("*", "OmniLight3D", true, false):
			(l as Node3D).visible = false
		var tw := gem.create_tween()
		tw.tween_property(gem, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(gem.hide))


# ------------------------------------------------------------ 5. Morrigh's Carving Room

func _morrigh() -> void:
	s = Sculpt.new(60)
	var stone := Color(0.33, 0.3, 0.38)
	s.floor_dark = 0.0
	s.box(Vector3(34, 0.3, 42), Vector3(0, -0.16, -221), stone.darkened(0.55))
	_ring_floor(Vector3(0, 0, -221), 15.6, stone, Rect2(-17, -242, 34, 42))
	s.commit(root, 0.35, 1.8, false)
	s = Sculpt.new(61)
	_barrow_walls(-200.6, -242, 34, 7.6, stone.lightened(0.02))
	# Half-eaten vow marks: whole near the door, torn to scraps near her nest.
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		for i in 13:
			for row in 3:
				var z := -203.4 - i * 2.95
				s.begin(Vector3(side * 16.72, 1.2 + row * 1.75 + s.rng.randf_range(-0.2, 0.2), z), -90.0 * side)
				var strokes: Array = VowMarks.all[s.rng.randi_range(0, 11)]
				var glow := HAG.darkened(s.rng.randf() * 0.45)
				var bitten := false
				for n in strokes.size():
					# She bites off a few strokes at a time, so gaps read as bites and not as dots.
					if n % 3 == 0:
						bitten = s.rng.randf() < 0.12 + i * 0.045
					var st: Array = strokes[n]
					if not bitten:
						VowMarks._stroke(s, Vector3.ZERO, Vector2(st[0], st[1]) * 1.15, Vector2(st[2], st[3]) * 1.15, 0.11, glow)
				s.end()
	s.layer = Sculpt.Layer.SOLID
	# Claw marks across the walls.
	for i in 10:
		var side := -1.0 if i % 2 == 0 else 1.0
		s.begin(Vector3(side * 16.66, s.rng.randf_range(1.0, 4.0), -206 - i * 3.4), -90.0 * side)
		for k in 4:
			s.box(Vector3(0.07, 1.6, 0.05), Vector3(k * 0.2, 0.8, 0), Color(0.08, 0.07, 0.1), Vector3(0, 0, 28))
		s.end()
	# Gnawed tablets and scraps of marks piled against the walls, off the fighting floor.
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var p := Vector3(side * s.rng.randf_range(15.3, 16.3), 0, -204.5 - i * 5.6)
			Props.rubble(s, p, 0.8, 4, stone)
			s.box(Vector3(1.0, 1.5, 0.22), p + Vector3(0, 0.62, 0.5), stone.lightened(0.14), Vector3(-16, -70.0 * side, s.rng.randf_range(-14, 14)), Vector2(0.75, 1.0))
			Props.candles(s, p + Vector3(-side * 0.8, 0, -1.0), 4, HAG.lightened(0.35))
			if i % 2 == 0:
				Props.bones(s, p + Vector3(-side * 0.3, 0, 1.6), 5, 0.5)
	# Her nest of torn sailcloth and stolen stones by the far door.
	for side: float in [-1.0, 1.0]:
		Props.standing_stone(s, Vector3(side * 8.0, 0, -240.6), 5.0, 1.8, stone, "vows", HAG, -side * 10.0, Vector2(0, side * 7))
		s.begin(Vector3(side * 12.0, 6.6, -241.2))
		Props.hanging(s, Vector3.ZERO, 5.0, 12, 2.6, Color(0.28, 0.2, 0.32))
		s.end()
	_torch(Vector3(-16.8, 4.0, -210), 90, HAG)
	_torch(Vector3(16.8, 4.0, -232), -90, HAG)
	_cross_wall(-242, 34, 8, 6.4, stone)
	Props.gateway(s, Vector3(0, 0, -242), 7.4, 5.2, BLOCKS, TIDE, 1.8)
	s.commit(root, 0.2, 1.5)
	Scenery.lamp(root, Vector3(-14.5, 4.4, -210), HAG, 2.8, 15.0, 0.0)
	Scenery.lamp(root, Vector3(14.5, 4.4, -232), HAG, 2.8, 15.0, 0.0)
	Scenery.shaft(root, Vector3(4, 18, -228), Vector3(0, 0, -223), Color(0.86, 0.66, 1.0), 0.1, 5.0)
	Scenery.motes(root, Vector3(0, 2.5, -221), Vector3(30, 4, 38), 40, {"color": HAG, "bright": 1.5, "travel": Vector3(0, 1.6, 0), "wander": 0.6, "life": 7.0, "size": Vector2(0.04, 0.09), "hard": 0.4})


## A round floor of ringed slabs, like a shield laid flat. Every piece stays under 5 cm.
func _ring_floor(c: Vector3, radius: float, color: Color, area: Rect2) -> void:
	Props.flagstones(s, area, 0.03, color.darkened(0.12), func(x: float, z: float) -> bool: return Vector2(x - c.x, z - c.z).length() > radius + 0.4)
	var r := 1.6
	var ring := 0
	s.cyl(1.5, 1.45, 0.045, c, color.lightened(0.1), 12)
	while r < radius:
		var d := minf(2.0, radius - r + 0.01)
		var n := maxi(8, roundi(r * TAU / 2.3))
		var band := color.lightened(0.09) if ring % 3 == 2 else color
		for i in n:
			var a0 := TAU * (i + 0.5 * (ring % 2)) / n + 0.03 / r
			var a1 := TAU * (i + 1 + 0.5 * (ring % 2)) / n - 0.03 / r
			var col := s.vary(band, 0.09)
			var y := s.rng.randf_range(0.03, 0.045)
			var p0 := c + Vector3(cos(a0) * (r + 0.04), y, sin(a0) * (r + 0.04))
			var p1 := c + Vector3(cos(a1) * (r + 0.04), y, sin(a1) * (r + 0.04))
			var p2 := c + Vector3(cos(a1) * (r + d - 0.04), y, sin(a1) * (r + d - 0.04))
			var p3 := c + Vector3(cos(a0) * (r + d - 0.04), y, sin(a0) * (r + d - 0.04))
			s.quad(p3, p0, p1, p2, col)
		r += d
		ring += 1


# ------------------------------------------------------------ 6. The Unwritten Causeway

func _causeway() -> void:
	s = Sculpt.new(62)
	s.floor_dark = 0.0
	s.box(Vector3(28, 0.3, 58), Vector3(0, -0.15, -271), Color(0.12, 0.14, 0.16))
	# The raised path: heavy blocks with a paved top.
	s.box(Vector3(7.7, 0.4, 58), Vector3(0, 0.2, -271), BLOCKS.darkened(0.45))
	s.begin(Vector3(0, 0.4, 0))
	Props.flagstones(s, Rect2(-3.95, -300, 7.9, 58), 0.04, BLOCKS.lightened(0.03))
	s.end()
	for side: float in [-1.0, 1.0]:
		var z := -242.0
		while z > -299.0:
			s.box(Vector3(0.5, 0.44, 1.7), Vector3(side * 3.95, 0.21, z - 0.9), s.vary(BLOCKS.lightened(0.05), 0.12), Vector3(0, s.rng.randf_range(-2, 2), 0))
			z -= 1.8
	s.commit(root, 0.8, 1.8, false)
	s = Sculpt.new(63)
	_barrow_walls(-242.6, -300, 28, 5.6, BLOCKS.darkened(0.1))
	# Drowned graves, tilted headstones and broken pillars out in the water.
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * s.rng.randf_range(7.4, 11.0), 0, -246 - i * 3.8)
		s.box(Vector3(1.3, 0.3, 2.2), p + Vector3(0, 0.14, 0), BLOCKS, Vector3(s.rng.randf_range(-6, 6), s.rng.randf_range(-14, 14), s.rng.randf_range(-8, 8)))
		Props.standing_stone(s, p + Vector3(0, -0.2, -1.5), s.rng.randf_range(1.5, 2.2), 1.0, BLOCKS.lightened(0.06), "vows" if i % 3 == 0 else "", TIDE.darkened(0.2), 0, Vector2(s.rng.randf_range(-12, 10), s.rng.randf_range(-12, 12)))
		if i % 4 == 1:
			Props.candles(s, p + Vector3(0.2, 0.3, 0.3), 4)
	for i in 6:
		for side: float in [-1.0, 1.0]:
			var broken := (i + int(side > 0)) % 3 != 0
			Props.pillar(s, Vector3(side * 12.6, -0.2, -247.5 - i * 9.4), 6.6, 0.62, BLOCKS.lightened(0.04), TIDE if not broken else Color(0, 0, 0, 0), broken)
	# Driftwood logs: the same boxes that shelter you from waves.
	for at: Vector3 in [Vector3(-2.2, 0, -252), Vector3(2.2, 0, -264), Vector3(-2.2, 0, -276), Vector3(2.2, 0, -288)]:
		for k in 3:
			var z := at.z - 0.46 + k * 0.46
			var y := 0.68 if k != 1 else 0.7
			s.cyl(0.3, 0.27, 3.1, Vector3(at.x - 1.55, y, z), s.vary(Props.PALE_WOOD.darkened(0.15), 0.1), 7, Vector3(0, 0, -90))
		for x: float in [-0.9, 0.9]:
			s.box(Vector3(0.14, 0.1, 1.5), Vector3(at.x + x, 1.0, at.z), Props.ROPE)
		s.tube([Vector3(at.x + 1.2, 0.9, at.z), Vector3(at.x + 1.7, 1.25, at.z + 0.3)], 0.1, 0.04, Props.PALE_WOOD, 5)
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		s.begin(Vector3(side * 13.7, s.rng.randf_range(3.4, 5.4), -245 - i * 4.6), 90)
		Props.hanging(s, Vector3.ZERO, 2.2, 7, 0.8, KELP)
		s.end()
	_torch(Vector3(-13.8, 3.2, -260), 90, Props.FIRE)
	_torch(Vector3(13.8, 3.2, -285), -90, Props.FIRE)
	s.commit(root, 0.6)
	Scenery.fire_light(root, Vector3(-13.2, 3.9, -260), 3.4)
	Scenery.fire_light(root, Vector3(13.2, 3.9, -285), 3.4)
	Scenery.mist(root, Vector3(0, 0.7, -271), Vector3(24, 0.4, 54), 15, Color(0.5, 0.66, 0.74, 0.12), Vector2(4, 8))
	Scenery.fireflies(root, Vector3(0, 1.0, -271), Vector3(24, 1.4, 54), 26, TIDE)


# ------------------------------------------------------------ 7. Tomb of the Unwritten King

func _tomb() -> void:
	var c := Vector3(0, 0, -326)
	s = Sculpt.new(64)
	var stone := Color(0.33, 0.36, 0.41)
	s.floor_dark = 0.0
	s.box(Vector3(50, 0.3, 54), Vector3(0, -0.16, -327), stone.darkened(0.55))
	_ring_floor(c, 21.4, stone, Rect2(-25, -354, 50, 54))
	s.commit(root, 0.5, 1.8, false)
	s = Sculpt.new(65)
	_cross_wall(-300, 50, 10, 6.4, BLOCKS)
	Props.gateway(s, Vector3(0, 0, -300), 9.4, 5.6, BLOCKS.lightened(0.08), Props.LANTERN, 2.0)
	_barrow_walls(-300.6, -354, 50, 9.4, BLOCKS.darkened(0.04))
	Props.block_wall(s, Vector3(-25, 0, -354), Vector3(25, 0, -354), 9.4, Vector3(0, 0, 1), BLOCKS.darkened(0.04), 0.5)
	s.begin(Vector3(0, 8.9, 0))
	Props.cliff(s, Vector3(-26, 0, -354.4), Vector3(26, 0, -354.4), 5.0, Vector3(0, 0, 1), CLIFF, HEATH, 2.0)
	s.end()
	# Great pillars along the walls.
	for i in 5:
		for side: float in [-1.0, 1.0]:
			Props.pillar(s, Vector3(side * 24.0, 0, -305 - i * 11.0), 10.0, 0.9, BLOCKS.lightened(0.1), TIDE, i == 3 and side > 0)
	# The king's burial ship, set across the back of the hall behind his rune-stone.
	s.box(Vector3(19, 0.5, 4.4), Vector3(0, 0.25, -352.0), BLOCKS.lightened(0.05), Vector3.ZERO, Vector2(0.97, 0.92))
	CourtProps.round_boat(s, Vector3(0, 1.05, -352.2), 90, 15.0, Color(0.2, 0.3, 0.4))
	Scenery.shaft(root, Vector3(-7, 19, -352.6), Vector3(0, 1.0, -352.6), Color(1.0, 0.86, 0.6), 0.32, 4.0)
	for side: float in [-1.0, 1.0]:
		Scenery.shaft(root, Vector3(side * 12, 18, -330), Vector3(side * 17, 0, -326), Color(0.62, 0.82, 1.0), 0.18, 3.4)
	# Behind the arena, so it can block without changing the fight.
	Scenery.block(root, Vector3(15.0, 3.0, 3.0), Vector3(0, 1.5, -352.2))
	for side: float in [-1.0, 1.0]:
		Props.banner(s, Vector3(side * 13.0, 7.8, -353.2), 0, 2.0, 5.2, Color(0.16, 0.26, 0.34), Color(0.72, 0.6, 0.32), 3)
		Props.banner(s, Vector3(side * 19.0, 7.8, -353.2), 0, 2.0, 4.4, Color(0.3, 0.14, 0.16), Color(0.72, 0.6, 0.32), 6)
		# Grave goods: gold, weapons, urns.
		for k in 2:
			var p := Vector3(side * (13.4 + k * 5.2), 0, -351.6)
			Props.hoard(s, p, Vector3(1.6, 0.62, 1.15))
			Props.sword(s, p + Vector3(0.4, 0.5, 0.2), 1.7, Vector3(12, 0, -20))
			Props.spear(s, p + Vector3(-0.6, 0.3, 0), 2.6, Vector3(8, 0, 16))
			Props.urn(s, p + Vector3(-0.2, 0, 0.95), 0.9)
			Props.urn(s, p + Vector3(1.9, 0, 0.8), 1.3)
			if k == 0:
				Props.chest(s, p + Vector3(side * -2.1, 0, 0.2), side * 14.0, 1.35, true)
	# His sworn men lie along the side walls.
	for side: float in [-1.0, 1.0]:
		for i in 4:
			Scenery.block(root, Vector3(1.4, 1.2, 2.8), Vector3(side * 23.2, 0.6, -310.5 - i * 11.0))
			Props.sarcophagus(s, Vector3(side * 23.2, 0, -310.5 - i * 11.0), 0, BLOCKS.lightened(0.1), TIDE, (i + int(side > 0)) % 2 == 0)
	for i in 6:
		var a := TAU * i / 6.0
		var p := c + Vector3(cos(a) * 23.0, 0, sin(a) * 23.0)
		Props.brazier(s, p, 1.7)
	s.commit(root, 0.4)
	for i in 6:
		var a := TAU * i / 6.0
		var p := c + Vector3(cos(a) * 23.0, 2.6, sin(a) * 23.0)
		Scenery.fire_light(root, p)
	Scenery.motes(root, c + Vector3(0, 3, 0), Vector3(44, 5, 44), 50, {"color": Color(0.6, 0.85, 1.0), "bright": 1.2, "travel": Vector3(0, 1.0, 0), "wander": 0.8, "life": 9.0, "size": Vector2(0.03, 0.08), "hard": 0.4})

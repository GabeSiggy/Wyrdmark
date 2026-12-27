class_name SaltgraveStarts
extends RefCounted
## The six ways into Saltgrave Barrow (dungeon spec "Starting spots", D40 to D45): floors, walls,
## packs, locks and checkpoints. Only the start this run picked is built. All of them end at the
## south or east edge of Wreckers' Cove. How they look is in saltgrave_starts_scenery.gd.
##
## South of the cove (z above 4.5) the ground is either the reef (height 0) or the headland
## (height 6, with a ramp down to the beach). The five-player starts sit behind those:
## longship -> reef -> cove, and war camp -> headland -> cove.

const HEADLAND := 6.0
const DECK := 3.0
## Where the ramp from the headland starts (top) and ends (beach).
const RAMP_TOP_Z := 28.0
const RAMP_FOOT_Z := 7.0
## The gap in the cove's south wall, for starts that come from there.
const SOUTH_GAP := 14.0
## The cave's mouth in the cove's east cliff.
const CAVE_MOUTH_Z := Vector2(-32.0, -38.0)
const CAGES: Array[Vector3] = [Vector3(-17, HEADLAND, 116), Vector3(17, HEADLAND, 113), Vector3(-17, HEADLAND, 91), Vector3(17, HEADLAND, 89)]
const HOLES: Array[Vector3] = [Vector3(-6, 0, 61), Vector3(7, 0, 51), Vector3(-4, 0, 41), Vector3(6, 0, 30), Vector3(-5, 0, 17)]
## Rocks that stand on the reef and the headland: x, z and width.
const STACKS: Array[Vector3] = [Vector3(-12, 49, 2.4), Vector3(13, 41, 2.8), Vector3(-13, 29, 2.6), Vector3(12, 19, 2.4), Vector3(12, 63, 2.2)]
const BOULDERS: Array[Vector3] = [Vector3(-11, 61, 2.0), Vector3(10, 44, 2.2), Vector3(-12, 39, 1.8)]

var level: Node3D
var run: DungeonRun
var id: StringName
## Where players arrive, and which way "forward" is.
var arrival: Vector3 = Vector3(0, 0.3, -2)
## In the Salt Court the cave has a tunnel at its back, this wide (salt-court SC14).
const TUNNEL_X := Vector2(38.5, 43.5)
var has_tunnel: bool = false


func _init(p_level: Node3D, p_run: DungeonRun) -> void:
	level = p_level
	run = p_run
	id = StringName(run.start["id"])
	has_tunnel = id == &"cave" and run is SaltCourtRun


static func uses_reef(start_id: StringName) -> bool:
	return start_id in [&"reef", &"ship"]


static func uses_headland(start_id: StringName) -> bool:
	return start_id in [&"headland", &"camp"]


static func from_the_south(start_id: StringName) -> bool:
	return uses_reef(start_id) or uses_headland(start_id)


## Five places to stand around the arrival point.
func spawn_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for off: Vector3 in [Vector3.ZERO, Vector3(-2.5, 0, 0), Vector3(2.5, 0, 0), Vector3(-1.3, 0, -2), Vector3(1.3, 0, -2)]:
		out.append(arrival + off)
	return out


## Builds the areas before the cove. Call it before the cove adds its own section.
func build() -> void:
	match id:
		&"cave":
			_cave()
		&"reef":
			arrival = Vector3(0, 0.3, 72)
			_reef(true)
		&"headland":
			arrival = Vector3(0, HEADLAND + 0.3, 72)
			_headland(true)
		&"ship":
			arrival = Vector3(0, DECK + 0.3, 134)
			_ship()
			_reef(false)
		&"camp":
			arrival = Vector3(0, HEADLAND + 0.3, 128)
			_camp()
			_headland(false)


func _slab(area: Rect2, height: float) -> void:
	Scenery.block(level, Vector3(area.size.x, 1.0, area.size.y), Vector3(area.get_center().x, height - 0.5, area.get_center().y))


## An unseen wall from a to b (x and z), standing on `floor_height`.
func _wall(a: Vector2, b: Vector2, floor_height: float = 0.0) -> void:
	var size := Vector3(absf(b.x - a.x) + 1.0, 8.0, absf(b.y - a.y) + 1.0)
	Scenery.block(level, size, Vector3((a.x + b.x) * 0.5, floor_height + 4.0, (a.y + b.y) * 0.5))


func _switch(title: String, at: Vector3, guards: Array[Pack], gate: RouteGate) -> RouteSwitch:
	var d := Game.dungeon_data()
	return add_switch(level, title, at, guards, gate, d)


static func add_switch(parent: Node3D, title: String, at: Vector3, guards: Array[Pack], gate: RouteGate, d: DungeonData) -> RouteSwitch:
	var s := RouteSwitch.new()
	s.title = title
	s.guards = guards
	s.seconds = d.lock_seconds
	s.radius = d.lock_radius
	s.position = at
	parent.add_child(s)
	gate.add_switch(s)
	return s


# ------------------------------------------------------------ Smugglers' Cave (1 or 2 players)

func _cave() -> void:
	arrival = Vector3(50, 0.3, -9)
	_slab(Rect2(19, -46, 41, 42), 0.0)
	# The store room, where you land.
	_wall(Vector2(42, -4.5), Vector2(58, -4.5))
	_wall(Vector2(41.5, -4), Vector2(41.5, -20))
	_wall(Vector2(58.5, -4), Vector2(58.5, -46))
	# The great cave, with a gap to the store.
	_wall(Vector2(30, -20), Vector2(45.5, -20))
	_wall(Vector2(54.5, -20), Vector2(58, -20))
	if has_tunnel:
		_wall(Vector2(30, -45.5), Vector2(TUNNEL_X.x - 0.5, -45.5))
		_wall(Vector2(TUNNEL_X.y + 0.5, -45.5), Vector2(58, -45.5))
	else:
		_wall(Vector2(30, -45.5), Vector2(58, -45.5))
	# The way out to the beach.
	_wall(Vector2(29.5, -20), Vector2(29.5, CAVE_MOUTH_Z.x + 0.5))
	_wall(Vector2(29.5, CAVE_MOUTH_Z.y - 0.5), Vector2(29.5, -45))
	_wall(Vector2(21, CAVE_MOUTH_Z.x + 0.5), Vector2(29, CAVE_MOUTH_Z.x + 0.5))
	_wall(Vector2(21, CAVE_MOUTH_Z.y - 0.5), Vector2(29, CAVE_MOUTH_Z.y - 0.5))
	WaterZone.place(level, Vector3(49, 0, -36), Vector3(16, 0, 16), 0.28)
	_blowhole(Vector3(47, 0, -34))
	var nest := Pack.place(level, "Crab nest", Vector3(39, 0.2, -33), [&"skerry_crab", &"skerry_crab", &"kelp_strangler"], [&"skerry_crab", &"saltwyrm_hatchling"], Vector3.BACK)
	nest.live_in(Rect2(20, -46, 38.5, 26), [Vector3(50, 0, -18.0), Vector3(18.0, 0, -35)] as Array[Vector3])
	var s := run.add_section("Smugglers' Cave", -3.0, -47.0, [nest])
	s["x_from"] = 21.0
	Greybox.label(level, "SMUGGLERS' CAVE", Vector3(50, 5, -19), 64)


# ------------------------------------------------------------ Breaker Reef (3 or 4 players)

func _reef(first: bool) -> void:
	_slab(Rect2(-20, 4, 40, 74), 0.0)
	_wall(Vector2(-20.5, 4), Vector2(-20.5, 78))
	_wall(Vector2(20.5, 4), Vector2(20.5, 78))
	if first:
		_wall(Vector2(-20, 76.5), Vector2(20, 76.5))
	for r in STACKS:
		Scenery.block_round(level, r.z * 0.8, 6.0, Vector3(r.x, 0, r.y))
	for h in HOLES:
		_blowhole(h)
	# Tide pools: Low tide, but there is a lot of it.
	WaterZone.place(level, Vector3(-11, 0, 58), Vector3(16, 0, 18), 0.26)
	WaterZone.place(level, Vector3(11, 0, 33), Vector3(16, 0, 22), 0.26)
	WaterZone.place(level, Vector3(-13, 0, 18), Vector3(12, 0, 18), 0.26)
	Greybox.label(level, "BREAKER REEF\nWhen the rock glows blue, the sea is about to burst out.", Vector3(0, 5, 64), 48)
	var p1 := Pack.place(level, "Reef pack 1", Vector3(3, 0.2, 49), [&"skerry_crab", &"skerry_crab", &"saltwyrm_hatchling"], [&"kelp_strangler", &"skerry_crab", &"skerry_crab", &"kelp_strangler"])
	var p2 := Pack.place(level, "Reef pack 2", Vector3(-1, 0.2, 23), [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_harpooner", &"skerry_crab", &"ebbwalker_raider", &"ebbwalker_tidecaller"])
	Pack.place_patrol(level, "Reef patrol", [Vector3(-9, 0.2, 36), Vector3(9, 0.2, 36)] as Array[Vector3], [&"skerry_crab", &"kelp_strangler"])
	var s := run.add_section("Breaker Reef", 78.0, 10.0, [p1, p2])
	s["entry"] = Vector3(0, 1.0, 72)
	if not first:
		s["checkpoint"] = Vector3(0, 0.3, 72)


func _blowhole(at: Vector3) -> void:
	var b := Blowhole.new()
	b.position = at
	level.add_child(b)


# ------------------------------------------------------------ Watcher's Headland (3 or 4 players)

func _headland(first: bool) -> void:
	_slab(Rect2(-20, RAMP_TOP_Z, 40, 78 - RAMP_TOP_Z), HEADLAND)
	_slab(Rect2(-8, 4, 16, RAMP_FOOT_Z - 3), 0.0)
	# The ramp: a tilted slab, its top edge level with the clifftop and the beach.
	var run_length := RAMP_TOP_Z - RAMP_FOOT_Z
	var slope := atan2(HEADLAND, run_length)
	var ramp := Scenery.block(level, Vector3(16, 1.0, Vector2(run_length, HEADLAND).length()), Vector3(0, HEADLAND * 0.5 - 0.5 / cos(slope), (RAMP_TOP_Z + RAMP_FOOT_Z) * 0.5))
	ramp.rotation.x = -slope
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * 20.5, RAMP_TOP_Z), Vector2(side * 20.5, 78), HEADLAND)
		_wall(Vector2(side * 7.5, RAMP_TOP_Z - 0.5), Vector2(side * 20, RAMP_TOP_Z - 0.5), HEADLAND)
		Scenery.block(level, Vector3(1.0, 16.0, RAMP_TOP_Z - 4.0), Vector3(side * 7.5, 6.0, (RAMP_TOP_Z + 4.0) * 0.5))
	if first:
		_wall(Vector2(-20, 76.5), Vector2(20, 76.5), HEADLAND)
	for r in BOULDERS:
		Scenery.block_round(level, r.z * 0.85, 4.0, Vector3(r.x, HEADLAND, r.y))
	# The watchtower and the beacon.
	Scenery.block(level, Vector3(4, 8, 4), Vector3(13, HEADLAND + 4, 33))
	Scenery.block_round(level, 1.6, 2.5, Vector3(-15, HEADLAND, 48))
	Greybox.label(level, "WATCHER'S HEADLAND", Vector3(0, HEADLAND + 5, 64), 64)
	var p1 := Pack.place(level, "Lookouts", Vector3(-2, HEADLAND + 0.2, 53), [&"ebbwalker_raider", &"ebbwalker_harpooner"], [&"ebbwalker_harpooner", &"ebbwalker_raider", &"ebbwalker_tidecaller", &"ebbwalker_raider"])
	var p2 := Pack.place(level, "Watchtower guard", Vector3(3, HEADLAND + 0.2, 35), [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_raider", &"ebbwalker_harpooner", &"ebbwalker_raider", &"ebbwalker_tidecaller"])
	Pack.place_patrol(level, "Headland patrol", [Vector3(-12, HEADLAND + 0.2, 45), Vector3(12, HEADLAND + 0.2, 45)] as Array[Vector3], [&"ebbwalker_raider", &"ebbwalker_harpooner"])
	var s := run.add_section("Watcher's Headland", 78.0, 10.0, [p1, p2])
	s["entry"] = Vector3(0, HEADLAND + 1.0, 72)
	if not first:
		s["checkpoint"] = Vector3(0, HEADLAND + 0.3, 72)


# ------------------------------------------------------------ The Drowned Longship (5 players)

func _ship() -> void:
	_slab(Rect2(-14, 90, 28, 50), DECK)
	_wall(Vector2(-14.5, 90), Vector2(-14.5, 140), DECK)
	_wall(Vector2(14.5, 90), Vector2(14.5, 140), DECK)
	_wall(Vector2(-14, 140.5), Vector2(14, 140.5), DECK)
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * 4.0, 89.5), Vector2(side * 14, 89.5), DECK)
	# Cargo and the fallen mast split the deck into two lanes.
	Scenery.block(level, Vector3(6, 4, 25), Vector3(0, DECK + 2, 113.5))
	# The gangplank: 7 m wide, from the broken bow down to the reef.
	var run_length := 14.0
	var slope := atan2(DECK, run_length)
	var plank := Scenery.block(level, Vector3(7, 0.6, Vector2(run_length, DECK).length()), Vector3(0, DECK * 0.5 - 0.3 / cos(slope), 83))
	plank.rotation.x = -slope
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * 4.0, 78.5), Vector2(side * 4.0, 89))
		_wall(Vector2(side * 4.0, 78.5), Vector2(side * 20, 78.5))
	Greybox.label(level, "THE DROWNED SHIP\nClear one side of the deck, then ring the bell.", Vector3(0, DECK + 6, 128), 48)
	var port := Pack.place(level, "Port crew", Vector3(-9, DECK + 0.2, 112), [&"barrow_wight", &"barrow_wight"], [&"wight_keener", &"barrow_skeleton", &"barrow_skeleton"], Vector3.BACK)
	var starboard := Pack.place(level, "Starboard crew", Vector3(9, DECK + 0.2, 112), [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_harpooner", &"ebbwalker_raider", &"ebbwalker_tidecaller"], Vector3.BACK)
	port.live_in(Rect2(-14.5, 100.5, 11.5, 26), [Vector3(0, DECK, 98.6), Vector3(0, DECK, 128.4)] as Array[Vector3])
	starboard.live_in(Rect2(3, 100.5, 11.5, 26), [Vector3(0, DECK, 98.6), Vector3(0, DECK, 128.4)] as Array[Vector3])
	var s := run.add_section("The Drowned Ship", 145.0, 78.0, [port, starboard])
	s["entry"] = arrival
	var gate := RouteGate.new()
	gate.gate_id = &"gangplank"
	gate.open_text = "The bell tolls. The gangplank crashes down!"
	gate.position = Vector3(0, DECK, 90)
	level.add_child(gate)
	gate.block_with(Vector3(8, 8, 1), Vector3(0, 4, -0.5))
	gate.door = SaltgraveStartsScenery.gangplank(gate, Vector2(run_length, DECK).length())
	gate.swing = Vector3(-90.0 - rad_to_deg(slope), 0, 0)
	run.add_gate(gate, s)
	var bell := _switch("Ring the ship's bell", Vector3(0, DECK, 95.5), [port, starboard] as Array[Pack], gate)
	bell.any_guard = true
	SaltgraveStartsScenery.bell(bell)


# ------------------------------------------------------------ Raiders' War Camp (5 players)

func _camp() -> void:
	_slab(Rect2(-24, 78, 48, 54), HEADLAND)
	_wall(Vector2(-24.5, 78), Vector2(-24.5, 132), HEADLAND)
	_wall(Vector2(24.5, 78), Vector2(24.5, 132), HEADLAND)
	_wall(Vector2(-24, 132.5), Vector2(24, 132.5), HEADLAND)
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * 5.5, 78), Vector2(side * 24, 78), HEADLAND)
	# The chieftain's tent stands in the middle.
	Scenery.block_round(level, 4.2, 5.0, Vector3(0, HEADLAND, 102))
	Greybox.label(level, "WRECKERS' CAMP\nFree three captives, in any order.", Vector3(0, HEADLAND + 6, 122), 48)
	var guard_core: Array = [[&"ebbwalker_raider", &"ebbwalker_harpooner"], [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"ebbwalker_harpooner", &"ebbwalker_tidecaller"], [&"ebbwalker_raider", &"ebbwalker_raider"]]
	var packs: Array[Pack] = []
	var gate := RouteGate.new()
	gate.gate_id = &"camp_gate"
	gate.needed = Game.dungeon_data().captives_needed
	gate.count_text = "%d of %d captives freed."
	gate.open_text = "The captives haul the gate open!"
	gate.position = Vector3(0, HEADLAND, 78)
	level.add_child(gate)
	gate.block_with(Vector3(11, 8, 1), Vector3(0, 4, 0))
	gate.door = SaltgraveStartsScenery.camp_gate(gate)
	gate.slide = Vector3(0, -5.4, 0)
	for i in CAGES.size():
		var core: Array[StringName] = []
		core.assign(guard_core[i])
		var at := CAGES[i]
		var inward := Vector3(-signf(at.x) * 5.0, 0.2, 0)
		var guard := Pack.place(level, "Cage guard %d" % (i + 1), at + inward, core, [&"ebbwalker_raider", &"ebbwalker_harpooner"], Vector3.BACK)
		packs.append(guard)
		# A cage is solid, so you stand in front of it.
		Scenery.block(level, Vector3(2.6, 3, 2.6), at + Vector3(signf(at.x) * 1.4, 1.5, 0))
		var cage := _switch("Free the captive", at + Vector3(-signf(at.x) * 0.6, 0, 0), [guard] as Array[Pack], gate)
		SaltgraveStartsScenery.cage(cage, i, signf(at.x), gate.position)
	var s := run.add_section("Wreckers' Camp", 134.0, 78.0, packs)
	s["entry"] = arrival
	run.add_gate(gate, s)

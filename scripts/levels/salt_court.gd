extends "res://prototypes/saltgrave_layouts/layout.gd"
## The Salt Court (specs/salt-court/spec.md): the drowned city as one dungeon with seven bosses, first
## playable version. The shape comes from the layout prototype; this script puts in the boss rooms,
## enemies, checkpoints and the flood. Everything is stand-in art except what ArtSlot finds.
##   godot --path . res://scenes/salt_court.tscn             add -- --walk to test every route

const FLOOD_SECONDS := 40.0
const U := LayoutMixes.UPPER
const LOW := LayoutMixes.LOWER
## Where the four new rooms stand, and how they are turned.
const SLUICE := Vector3(141.4, LayoutMixes.UPPER, -21)
const CHOIR_HALL := Vector3(78, CHOIR, 0)
const HARBOUR := Vector3(-76, STREET, 0)
const LARDER := Vector3(-80.5, LayoutMixes.LOWER, -24.5)
const BELL_YARD := Vector3(0, BELLS + 0.02, -80)
const TOLL_TURN := 135.0
## Two enemies always, and one more for each extra player.
const CREWS := {
	"The Drains": [[&"barrow_wight", &"kelp_strangler"], [&"barrow_skeleton", &"wight_keener"], [&"skerry_crab", &"skerry_crab"]],
	"The Lower Drains": [[&"barrow_wight", &"wight_keener"], [&"runeward_sentinel", &"barrow_skeleton"]],
	"The King's Well": [[&"runeward_sentinel", &"barrow_wight"], [&"wight_keener", &"barrow_skeleton"]],
	"": [[&"ebbwalker_raider", &"ebbwalker_harpooner"], [&"ebbwalker_raider", &"ebbwalker_tidecaller"], [&"runeward_sentinel", &"ebbwalker_harpooner"]],
}
const MORE: Array[StringName] = [&"ebbwalker_raider", &"barrow_skeleton", &"ebbwalker_tidecaller"]

var run: SaltCourtRun
var hud: Hud
var rooms: Dictionary[StringName, BossRoom] = {}
var _pack_spots: Array[Vector3] = []


func _init() -> void:
	id = "mega"
	playable = true


func _pack(at: Vector3, _count: int = 3) -> void:
	packs += 1
	_pack_spots.append(at)


func _start_play() -> void:
	run = SaltCourtRun.new()
	run.name = "DungeonRun"
	add_child(run)
	run.area_of = area_at
	run.sea_height = func() -> float: return _sea.position.y
	run.raise_sea = _raise_sea
	run.high_ground = Vector3(-44, -8.8, 14)
	_rooms()
	WalkMap.make(self)
	_old_bosses()
	_packs()
	player = Player.new()
	player.name = "Player"
	player.rescue_below = -80.0
	add_child(player)
	var arrive: Array[Vector3] = []
	for x: float in [0.0, 2.0, -2.0, 4.0, -4.0]:
		arrive.append(Vector3(x, 0.3, 166))
	Net.setup_level(self, player, arrive)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player, false)
	run.bind(player, hud)
	Game.announce("The Salt Court, test version. F11 takes you to the next boss. (H shows controls)", Color(0.8, 0.9, 1.0))


# ---------------------------------------------------------------- bosses

func _rooms() -> void:
	Game.set_meta(&"raftman_saved", true)
	_room(&"senan", SenanRoom.new(), SLUICE, -90.0, "The Great Sluice")
	_room(&"oran", OranRoom.new(), LayoutMixes.TOLL_YARD + Vector3(0, 0.02, 0), TOLL_TURN, "The Toll Yard")
	_room(&"nine", NineRoom.new(), CHOIR_HALL, -90.0, "The Choir")
	_room(&"dahan", DahanRoom.new(), LayoutMixes.HALL_ROOF, 0.0, "The Four Roofs")
	(rooms[&"dahan"] as DahanRoom).sea_is_in = false
	# The long drain is a little narrower than the door of the sluice.
	var x := SLUICE.x - 18.9
	kit.wall(Vector3(x, U + LayoutMixes.HALL - 0.2, -25.4), Vector3(x, U + LayoutMixes.HALL - 0.2, -16.6), 3.0)
	for z: float in [-25.0, -17.0]:
		kit.wall(Vector3(x, U, z - 0.6), Vector3(x, U, z + 0.6), LayoutMixes.HALL + 0.2)
	kit.commit()


func _room(boss_id: StringName, room: BossRoom, at: Vector3, turn: float, title: String) -> void:
	room.position = at
	room.rotation_degrees.y = turn
	add_child(room)
	room.build()
	rooms[boss_id] = room
	run.add_fight(room.boss, title, room.to_global(room.entry) + Vector3(0, 0.2, 0))


func _old_bosses() -> void:
	var m := Morrigh.new()
	_boss(m, "morrigh", LARDER, Vector3(-6, 0.2, 0), 14.0, LARDER + Vector3(12, 0.2, 3.5), "Morrigh's Vow Larder")
	m.door_centers = [LARDER + Vector3(14, 0, 3.5)] as Array[Vector3]
	m.door_widths = [7.0] as Array[float]
	m.door_turns = [90.0] as Array[float]
	var b := Brannoc.new()
	WaterZone.place(self, HARBOUR + Vector3(-4, 0, 0), Vector3(24, 0, 38), 0.3)
	b.water = WaterZone.place(self, HARBOUR, Vector3(40, 0, 40), -0.6)
	_boss(b, "brannoc", HARBOUR, Vector3(-7, 0.2, 0), 19.0, HARBOUR + Vector3(18, 0.2, 0), "The Drowned Harbour")
	b.ring_seal = 20.0
	b.place_start_piles([HARBOUR + Vector3(7, 0, -7), HARBOUR + Vector3(7, 0, 7)] as Array[Vector3])
	_corran()


func _boss(b: BossBase, boss_id: String, middle: Vector3, stands: Vector3, radius: float, way_in: Vector3, title: String) -> void:
	b.setup(load("res://data/dungeons/saltgrave/bosses/%s.tres" % boss_id))
	add_child(b)
	b.global_position = middle + stands
	b.spawn_position = b.global_position
	b.arena_center = middle
	b.arena_radius = radius
	b.face_toward(way_in)
	run.add_fight(b, title, way_in)


## Corran among the bells: his graves, dry stones and vow stone from the barrow, a little closer in.
func _corran() -> void:
	var h := Hrafnkel.new()
	_boss(h, "hrafnkel", BELL_YARD, Vector3(0, 0.2, -5), 20.0, BELL_YARD + Vector3(0, 0.2, 18), "The Bells")
	h.ring_seal = 19.6
	h.water = WaterZone.place(self, BELL_YARD, Vector3(38, 0, 38), -0.6)
	for i in 3:
		var at := BELL_YARD + LayoutKit.on_ring(O, 13.0, 120.0 * i + 90.0, 0)
		var stone := Scenery.block(self, Vector3(5, 0.6, 5), at + Vector3(0, 0.3, 0))
		var s := Sculpt.new(70 + i)
		s.box(Vector3(5, 0.6, 5), Vector3.ZERO, LayoutKit.STONE.lightened(0.14), Vector3.ZERO, Vector2(0.98, 0.98))
		s.layer = Sculpt.Layer.GLOW
		for side in 4:
			s.begin(Vector3.ZERO, side * 90.0)
			s.box(Vector3(4.9, 0.05, 0.04), Vector3(0, 0.12, 2.52), LayoutKit.LAMP)
			s.end()
		s.commit(stone)
		h.stones.append(stone)
		_grave(h, at + Vector3(0, 0.6, 0), false)
	for i in 6:
		_grave(h, BELL_YARD + LayoutKit.on_ring(O, 7.5, 60.0 * i + 17.0, 0), i == 1 or i == 4)
	var vow := Runestone.new()
	add_child(vow)
	vow.position = BELL_YARD + Vector3(0, 0, -17.5)
	vow.carved.connect(h.on_name_carved)
	h.runestone = vow


func _grave(h: Hrafnkel, at: Vector3, hands: bool) -> void:
	var g := Grave.new()
	g.boss = h
	g.is_hand_grave = hands
	add_child(g)
	g.position = at
	h.graves.append(g)


# ---------------------------------------------------------------- enemies and areas

func _packs() -> void:
	var by_area: Dictionary[String, Array] = {}
	for i in _pack_spots.size():
		var at := _pack_spots[i]
		var area := area_at(at)
		var in_room := false
		for b in run.bosses:
			in_room = in_room or (absf(at.y - b.arena_center.y) < 5.0 and Vector2(at.x - b.arena_center.x, at.z - b.arena_center.z).length() < b.arena_radius + 5.0)
		if in_room:
			continue
		var crews: Array = CREWS.get(area, CREWS[""])
		var crew: Array[StringName] = []
		crew.assign(crews[i % crews.size()])
		var axis := Vector3.RIGHT if at.y > -20.0 or absf(at.x) < absf(at.z) else Vector3.BACK
		var pack := Pack.place(self, "%s %d" % [area, i + 1], at + Vector3(0, 0.2, 0), crew, MORE, axis, 1.6)
		if not by_area.has(area):
			by_area[area] = []
		by_area[area].append(pack)
	var saves: Dictionary[String, Vector3] = {
		"The Drains": LayoutMixes.spot(Vector2i(1, 15), U), "The Lower Drains": LayoutMixes.spot(Vector2i(-7, 5), LOW),
		"The King's Well": Vector3.INF, "The Streets": Vector3(0, STREET, 44), "The Sea Wall": Vector3(0, WALL, 117)}
	for area: String in ["Wreckers' Cove", "The Sea Wall", "The Drains", "The Lower Drains", "The King's Well", "The Streets", "The Rooftops", "The King's Island"]:
		run.add_area(area, by_area.get(area, []), saves.get(area, Vector3.INF) + Vector3(0, 0.3, 0))


## The name of the part of the dungeon this place is in.
func area_at(at: Vector3) -> String:
	for boss_id in rooms:
		if rooms[boss_id].holds(at) and (boss_id != &"dahan" or at.y > -9.0):
			return _room_name(boss_id)
	for b: Array in [[&"morrigh", 14.0], [&"brannoc", 20.0], [&"hrafnkel", 19.0]]:
		if run.by_id.has(b[0]):
			var c := run.by_id[b[0]].arena_center
			if absf(at.y - c.y) < 6.0 and Vector2(at.x - c.x, at.z - c.z).length() < b[1]:
				return _room_name(b[0])
	var r := Vector2(at.x, at.z).length()
	if r < 27.0:
		return "The King's Island" if at.y > ISLAND - 1.0 else "The King's Well"
	if at.y < LOW + 5.0:
		return "The Lower Drains"
	if at.y < -16.0 or (at.z > 114.0 and at.y < -1.5):
		return "The Drains"
	if at.z > 124.0:
		return "Wreckers' Cove"
	if at.y > -1.0:
		return "The Sea Wall"
	return "The Rooftops" if at.y > -10.5 else "The Streets"


func _room_name(boss_id: StringName) -> String:
	for s in run.sections:
		if s["boss"] == run.by_id[boss_id]:
			return s["name"]
	return ""


# ---------------------------------------------------------------- the flood

func _raise_sea(at_once: bool) -> void:
	flooding = true
	var seconds := 1.0 if at_once else FLOOD_SECONDS
	var rise := create_tween()
	rise.tween_property(_sea, "position:y", LayoutMixes.HIGH_WATER, seconds)
	rise.tween_callback(func() -> void: (rooms[&"dahan"] as DahanRoom).sea_is_in = true)
	for a: float in [200.0, 70.0]:
		kit.waterfall(LayoutKit.on_ring(O, RIM, a, WALL + 1.0), 24.0, 14.0, -LayoutKit.on_ring(O, 1.0, a, 0))


# ---------------------------------------------------------------- walking test

func _walk_all() -> void:
	run.flooded = true  # All bosses gone would break the dam.
	for b in run.bosses:
		b.skip_boss()
	for n in get_tree().get_nodes_in_group(&"enemies"):
		(n as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(n as EnemyBase).collision_layer = 0
	await super._walk_all()

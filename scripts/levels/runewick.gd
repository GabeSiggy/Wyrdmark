extends Node3D
## Hawmoor, the harbour hub town (specs/hub-town; "runewick" in file names and saves). Every session starts here and every run
## ends here. This script owns the layout, the collision and everything you can use. What the
## town looks like is in scripts/scenery/runewick_scenery.gd (specs/environment-art).
## Layout: the quay and harbour to the south (+Z), Oathtree Green in the middle, the Crossings
## to the north (-Z), Market Row east (+X), the Enchanter's Workshop west (-X), and the
## Dummy Yard north-west.

## Where friends arrive on the quay (H4). The co-op code places remote players here too.
var spawn_points: Array[Vector3] = [Vector3(0, 0.2, 21), Vector3(-3, 0.2, 21), Vector3(3, 0.2, 21), Vector3(-1.5, 0.2, 19), Vector3(1.5, 0.2, 19)]

var player: Player
var hud: Hud
var window: HubWindow
var ground := RunewickScenery.new()

## Round houses: where, and which way the door faces.
const HOUSES: Array = [
	[Vector3(-12, 0, 12), 0.0], [Vector3(12, 0, 12), 0.0],
	[Vector3(-30, 0, 12), 0.0], [Vector3(30, 0, 12), 0.0],
	[Vector3(30, 0, -14), 90.0], [Vector3(-36, 0, -33), 0.0],
	[Vector3(22, 0, -28), 0.0],
]

## From this many metres the portals are one icon on the compass, closer each has its own.
const PORTALS_SPLIT_AT := 20.0
const PORTAL_ICONS := {&"saltgrave": &"saltgrave", &"wispmire": &"wispmire",
	&"salt_court": &"salt_court", &"cairnmoor": &"cairnmoor", &"training_yard": &"training_yard"}

## Where the old, straight Saltgrave stands: off the street, so nobody walks in by mistake (H30).
const OLD_BARROW_AT := Vector3(18.5, 0, -20.5)


func _ready() -> void:
	ground.build(self, HOUSES)
	_build_ground()
	_build_harbour()
	_build_square()
	_build_houses()
	_build_crossings()
	_build_market()
	_build_workshop()
	_build_dummy_yard()
	_build_class_stones()
	_build_compass()
	window = HubWindow.new()
	window.name = "HubWindow"
	window.add_to_group(&"hub_window")
	add_child(window)
	_spawn_local_player()
	var visits := preload("res://scripts/levels/party_visits.gd").new()
	visits.name = "ArrivalPreviews"
	add_child(visits)
	Game.announce("Hawmoor. Dungeons north, market east, Enchanter's Workshop west, dummies north-west, class stones north-east, Weekly Board by the Oathtree.", Color(1.0, 0.85, 0.5))
	if Settings.tutorial_active() and not Net.is_online():
		Game.announce("New here? Take the Training Yard portal for a short tutorial.", Color(0.5, 0.95, 1.0))


## The one place the local player is made (H1, H4).
func _spawn_local_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = spawn_points[0]
	player.respawn_point = player.global_position
	player.camera_yaw = 0.0
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	player.died.connect(_on_player_died)
	Net.setup_level(self, player, spawn_points)


## The big floating name of a whole area. It hides while the compass is on (town-compass spec TC8).
func _area_name(text: String, at: Vector3, font_size: int) -> void:
	Greybox.label(self, text, at, font_size).add_to_group(&"area_names")


## What the town compass shows (town-compass spec TC2). Only the northern portals share one icon from afar (TC4).
func _build_compass() -> void:
	var circle := Vector3(0, 0, -27)
	CompassMarker.add(self, &"portals", "The Crossings", PORTALS_SPLIT_AT, 0.0, circle)
	for n in get_children():
		if n is HubPortal:
			var p := n as HubPortal
			var near := PORTALS_SPLIT_AT if p.destination in [&"saltgrave", &"cairnmoor"] else 0.0
			CompassMarker.add(p, PORTAL_ICONS[p.destination], "", 0.0, near)
		elif n is MarkStone:
			CompassMarker.add(n, &"mark_stone", "Mark Stone", 0.0, PORTALS_SPLIT_AT)
		elif n is VendorStall:
			CompassMarker.add(n, &"market" if (n as VendorStall).vendor_id == "materials" else &"recipes")
		elif n is WorkshopBench:
			CompassMarker.add(n, &"workshop", "Enchanter's Workshop")
		elif n is CarvingBench:
			CompassMarker.add(n, &"vow_bench", "Oath Bench")
		elif n is HubWeeklyBoard:
			CompassMarker.add(n, &"weekly_board", "Weekly Board")
		elif n is MeterBoardSign:
			CompassMarker.add(n, &"dummies", "Dummy Yard")
		elif n is Mirror:
			CompassMarker.add(n, &"mirror", "Mirror")
	CompassMarker.add(self, &"class_stones", "Class Stones", 0.0, 0.0, Vector3(13, 0, -13))


func _build_ground() -> void:
	Scenery.block(self, Vector3(90, 1, 60), Vector3(0, -0.5, -8))
	# Low stone walls around the town edge (north, east, west).
	Scenery.block(self, Vector3(90, 4.0, 1), Vector3(0, 2.0, -38))
	Scenery.block(self, Vector3(1, 4.0, 60), Vector3(45, 2.0, -8))
	Scenery.block(self, Vector3(1, 4.0, 34), Vector3(-45, 2.0, -21))
	Scenery.block(self, Vector3(1, 4.0, 18), Vector3(-45, 2.0, 13))


func _build_harbour() -> void:
	# Stone quay along the shore, then the sea.
	Scenery.block(self, Vector3(90, 1.0, 6), Vector3(0, -0.5, 23))
	# An invisible rail stops players walking off the quay.
	var x := RunewickScenery.FERRY.x
	var half := GateSizes.of(&"wispmire").boards.x * .5
	var west := x - half
	var east := x + half
	Scenery.block(self, Vector3(west+45, 3, .5), Vector3((west-45)*.5, 1.5, 26.2))
	Scenery.block(self, Vector3(45-east, 3, .5), Vector3((east+45)*.5, 1.5, 26.2))
	Scenery.block(self, Vector3(half*2, 1, 7), Vector3(x, -.5, 29.5))
	_area_name("THE QUAY", Vector3(-8, 2.4, 25.6), 40)


func _build_square() -> void:
	# The Oathtree in the middle of the green.
	Scenery.block_round(self, CourtProps.TRUNK, 7.0, Vector3.ZERO)
	_area_name("OATHTREE GREEN", Vector3(0, 6.6, 3.0), 64)
	# A signpost naming every place, facing the quay.
	Scenery.block_round(self, 0.12, 3.2, Vector3(4, 0, 7))
	Greybox.label(self, "North: The Crossings\nSouth: Wispmire Ferry at the Quay\nEast: Market Row\nWest: Salt Court Pass and Enchanter's Workshop\nNorth-west: Dummy Yard\nNorth-east: Class Stones", Vector3(4, 3.9, 7.2), 30)
	# Benches to rest on (C works anywhere; these just look the part).
	for p: Vector3 in [Vector3(-6, 0, 6), Vector3(6, 0, -6), Vector3(-6, 0, -6)]:
		Scenery.block(self, Vector3(2.4, 0.5, 0.7), p + Vector3(0, 0.25, 0))
	# The Weekly Board beside the Oathtree (H21).
	var weekly := HubWeeklyBoard.new()
	add_child(weekly)
	weekly.position = Vector3(-5, 0, 3)
	weekly.rotation_degrees.y = 20
	# Character creation's mirror, when that feature is in the build.
	if ResourceLoader.exists("res://scripts/levels/mirror.gd"):
		var mirror: Node3D = (load("res://scripts/levels/mirror.gd") as GDScript).new()
		add_child(mirror)
		mirror.position = Vector3(6, 0, 5)


func _build_houses() -> void:
	for h: Array in HOUSES:
		for room: Array in CourtProps.ROOMS:
			Scenery.block_round(self, room[1], room[2], (h[0] as Vector3) + (room[0] as Vector3).rotated(Vector3.UP, deg_to_rad(h[1])))


## One entrance for each dungeon (H5, H26): the Salt Court's bell ends the west pass (H32), Wispmire's ferry
## leaves from the south quay, and the way to Cairnmoor is on the left.
func _build_crossings() -> void:
	_area_name("THE CROSSINGS", Vector3(-6.2, 5.4, -21.5), 48)
	for p: Vector3 in RunewickScenery.MOOR_STONES:
		Scenery.block_round(self, 0.6, 3.2, p)
	# Neither dungeon has Marks yet, so both entrances stay calm (H28).
	_gate(&"salt_court", Portal.CITY, RunewickScenery.BELL, false)
	_gate(&"wispmire", "Wispmire Hollow (Normal)", RunewickScenery.FERRY, false).rotation.y = PI
	# The old, straight Saltgrave stands off to the side. Its stone picks the difficulty (H27, mark ladder L1).
	var old := _portal(&"saltgrave", Portal.OLD_BARROW, Color(0.4, 0.8, 1.0), OLD_BARROW_AT)
	var stone := MarkStone.new()
	stone.portal = old
	stone.with_normal = true
	add_child(stone)
	stone.position = OLD_BARROW_AT + Vector3(3.2, 0, 4.4)
	_portal(&"cairnmoor", "Cairnmoor", Color(0.75, 0.7, 0.45), RunewickScenery.MOOR, "res://scenes/cairnmoor.tscn", "not open yet")
	_portal(&"training_yard", "Training Yard", Color(0.85, 0.85, 0.6), Vector3(-14, 0, -12))


func _gate(id: StringName, place: String, at: Vector3, has_marks: bool) -> DungeonGate:
	var g := DungeonGate.new()
	g.dungeon_id = id
	g.destination = id
	g.place = place
	g.has_marks = has_marks
	g.title = place
	add_child(g)
	g.position = at
	return g


func _portal(dest: StringName, title: String, color: Color, at: Vector3, needs_scene: String = "", closed: String = "not open yet") -> HubPortal:
	var p := HubPortal.new()
	p.destination = dest
	p.title = title
	p.color = color
	p.needs_scene = needs_scene
	p.closed_text = closed
	add_child(p)
	p.position = at
	return p


func _build_market() -> void:
	_area_name("MARKET ROW", Vector3(18, 5.0, -3.5), 56)
	var mats := VendorStall.new()
	mats.vendor_id = "materials"
	mats.awning_color = CourtProps.MOSS_GREEN
	add_child(mats)
	mats.position = Vector3(15, 0, -4.5)
	var recipes := VendorStall.new()
	recipes.vendor_id = "recipes"
	recipes.awning_color = CourtProps.MADDER
	add_child(recipes)
	recipes.position = Vector3(21, 0, -4.5)
	# Crates and barrels.
	for p: Vector3 in [Vector3(24.5, 0, -5), Vector3(12, 0, -5.5), Vector3(25, 0, 4)]:
		Scenery.block(self, Vector3(1, 1, 1), p + Vector3(0, 0.5, 0))
	for p: Vector3 in [Vector3(11, 0, 4), Vector3(12.2, 0, 4.4)]:
		Scenery.block_round(self, 0.45, 1.1, p)


func _build_workshop() -> void:
	# An open-fronted shed with the carving bench inside.
	var c := Vector3(-18, 0, -5)
	Scenery.block(self, Vector3(8, 4, 0.4), c + Vector3(0, 2, -1.8))
	Scenery.block(self, Vector3(0.4, 4, 4), c + Vector3(-3.8, 2, 0))
	Scenery.block(self, Vector3(0.4, 4, 4), c + Vector3(3.8, 2, 0))
	var bench := WorkshopBench.new()
	add_child(bench)
	bench.position = c + Vector3(0, 0, 0.2)
	# The rune carving bench stands next to the shed (build-discovery B12).
	var carving := CarvingBench.new()
	add_child(carving)
	carving.position = c + Vector3(-6.5, 0, 0.5)


## The class stones, just past the square's north-east corner (character-select CH9).
func _build_class_stones() -> void:
	var c := Vector3(13, 0, -13)
	var x := -6.0
	for id: StringName in ClassData.IDS:
		var stone := ClassStone.new()
		stone.class_id = id
		stone.color = ClassData.of(id).stone_color
		add_child(stone)
		stone.position = c + Vector3(x, 0, 0)
		x += 6.0
	_area_name("CLASS STONES (%s to switch)" % Settings.key_for(&"interact"), c + Vector3(0, 5.6, 0), 48)


func _build_dummy_yard() -> void:
	# H17: a lone dummy and a pack of three close together. They never die or hit back.
	var c := Vector3(-26, 0, -18)
	for i in 12:
		var a := TAU * i / 12.0
		Scenery.block_round(self, 0.15, 1.2, c + Vector3(cos(a) * 9.5, 0, sin(a) * 7.5))
	_dummy(c + Vector3(-5, 0, -2), "Lone Dummy")
	for off: Vector3 in [Vector3(3, 0, -3), Vector3(5.5, 0, -1.5), Vector3(3.5, 0, 0.5)]:
		_dummy(c + off, "Pack Dummy")
	var board := MeterBoardSign.new()
	add_child(board)
	board.position = c + Vector3(0, 0, -6.5)


func _dummy(at: Vector3, label: String) -> TrainingDummy:
	var d := TrainingDummy.new()
	d.display_name = label
	add_child(d)
	d.global_position = at
	d.spawn_position = at
	d.face_toward(at + Vector3(0, 0, 10))
	return d


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	player.respawn()
	player.combat.reset_for_respawn()

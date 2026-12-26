extends Node3D
## Runewick, the harbour hub town (specs/hub-town). Every session starts here and every run
## ends here. Built from simple shapes in code, like the other levels.
## Layout: the quay and harbour to the south (+Z), Rune Square in the middle, the Portal
## Circle to the north (-Z), Market Row east (+X), the Carver's Workshop west (-X), and the
## Dummy Yard north-west.

## Where friends arrive on the quay (H4). The co-op code places remote players here too.
var spawn_points: Array[Vector3] = [Vector3(0, 0.2, 21), Vector3(-3, 0.2, 21), Vector3(3, 0.2, 21)]

var player: Player
var hud: Hud
var window: HubWindow

const COBBLE := Color(0.42, 0.41, 0.38)
const GRASS := Color(0.33, 0.4, 0.28)
const WOOD := Color(0.4, 0.28, 0.18)
const DARK_WOOD := Color(0.28, 0.2, 0.13)
const STONE := Color(0.45, 0.46, 0.48)
const TURF := Color(0.3, 0.38, 0.22)
const SEA := Color(0.12, 0.25, 0.35)


func _ready() -> void:
	# Dusk over the harbour; the sun is the only real light (weak laptop rule).
	Greybox.environment(self, Color(0.16, 0.2, 0.38), Color(0.62, 0.5, 0.48), 0.002, 1.0)
	_build_ground()
	_build_harbour()
	_build_square()
	_build_houses()
	_build_portal_circle()
	_build_market()
	_build_workshop()
	_build_dummy_yard()
	_build_class_stones()
	window = HubWindow.new()
	window.name = "HubWindow"
	window.add_to_group(&"hub_window")
	add_child(window)
	_spawn_local_player()
	Game.announce("Runewick. Portals north, market east, Carver's Workshop west, dummies north-west, class stones north-east, Weekly Board by the rune-stone.", Color(1.0, 0.85, 0.5))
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


func _build_ground() -> void:
	Greybox.box(self, Vector3(90, 1, 60), Vector3(0, -0.5, -8), GRASS)
	# Cobbled streets: square, the north road to the portals, east and west lanes, the quay road.
	Greybox.box(self, Vector3(22, 0.06, 22), Vector3(0, 0.03, 0), COBBLE)
	Greybox.box(self, Vector3(6, 0.06, 18), Vector3(0, 0.03, -19), COBBLE)
	Greybox.box(self, Vector3(16, 0.06, 5), Vector3(17, 0.03, 0), COBBLE)
	Greybox.box(self, Vector3(16, 0.06, 5), Vector3(-17, 0.03, 0), COBBLE)
	Greybox.box(self, Vector3(6, 0.06, 10), Vector3(0, 0.03, 15), COBBLE)
	# Low stone walls around the town edge (north, east, west).
	Greybox.box(self, Vector3(90, 1.4, 1), Vector3(0, 0.7, -38), STONE)
	Greybox.box(self, Vector3(1, 1.4, 60), Vector3(45, 0.7, -8), STONE)
	Greybox.box(self, Vector3(1, 1.4, 60), Vector3(-45, 0.7, -8), STONE)


func _build_harbour() -> void:
	# Stone quay along the shore, then the sea.
	Greybox.box(self, Vector3(90, 1.0, 6), Vector3(0, -0.5, 23), Color(0.38, 0.38, 0.4))
	var sea := BoxMesh.new()
	sea.size = Vector3(160, 0.2, 60)
	var water := Greybox.prop(self, sea, Vector3(0, -0.9, 56), SEA, 0.15)
	var mat := water.material_override as StandardMaterial3D
	mat.metallic = 0.3
	mat.roughness = 0.15
	# An invisible rail stops players walking off the quay.
	var rail := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(90, 3, 0.5)
	shape.shape = box
	rail.add_child(shape)
	rail.position = Vector3(0, 1.5, 26.2)
	add_child(rail)
	# Bollards along the edge so the rail reads as an edge.
	for i in 15:
		Greybox.pillar(self, 0.2, 0.7, Vector3(-42 + i * 6, 0, 25.6), DARK_WOOD)
	# Two wooden jetties with moored longships.
	for x in [-14.0, 14.0]:
		Greybox.box(self, Vector3(3, 0.3, 14), Vector3(x, -0.15, 33), WOOD)
		_longship(Vector3(x + (4.5 if x > 0 else -4.5), -0.6, 35))
	Greybox.label(self, "THE QUAY", Vector3(-8, 2.4, 25.6), 40)


func _longship(at: Vector3) -> void:
	# Hull, a mast and a striped sail.
	var hull := Greybox.box(self, Vector3(3.2, 1.2, 14), at + Vector3(0, 0.3, 0), DARK_WOOD)
	hull.collision_layer = 0
	for dz in [-7.5, 7.5]:
		var prow := BoxMesh.new()
		prow.size = Vector3(0.5, 2.6, 0.6)
		Greybox.prop(self, prow, at + Vector3(0, 1.6, dz), DARK_WOOD)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.12
	mast.bottom_radius = 0.15
	mast.height = 7.0
	Greybox.prop(self, mast, at + Vector3(0, 4.2, 0), WOOD)
	var sail := BoxMesh.new()
	sail.size = Vector3(4.5, 3.4, 0.08)
	var s := Greybox.prop(self, sail, at + Vector3(0, 5.0, 0.2), Color(0.75, 0.25, 0.2))
	s.rotation_degrees.y = 90


func _build_square() -> void:
	# The great carved rune-stone in the middle of the square, with glowing runes.
	Greybox.pillar(self, 1.2, 5.5, Vector3(0, 0, 0), STONE)
	var rune := BoxMesh.new()
	rune.size = Vector3(0.14, 1.1, 0.06)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		var p := Greybox.prop(self, rune, Vector3(cos(a) * 1.22, 3.4, sin(a) * 1.22), Color(0.4, 0.9, 1.0), 3.0)
		p.rotation.y = -a + PI / 2.0
	Greybox.label(self, "RUNE SQUARE", Vector3(0, 7.0, 0), 64)
	# A signpost naming every place, facing the quay.
	Greybox.pillar(self, 0.12, 3.2, Vector3(4, 0, 7), WOOD)
	Greybox.label(self, "North: Portal Circle\nEast: Market Row\nWest: Carver's Workshop\nNorth-west: Dummy Yard\nNorth-east: Class Stones", Vector3(4, 3.4, 7.2), 30)
	# Benches to rest on (C works anywhere; these just look the part).
	for p: Vector3 in [Vector3(-6, 0, 6), Vector3(6, 0, -6), Vector3(-6, 0, -6)]:
		Greybox.box(self, Vector3(2.4, 0.5, 0.7), p + Vector3(0, 0.25, 0), WOOD)
	# The Weekly Board beside the rune-stone (H21).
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
	# Turf-roofed longhouses around the square: walls, a sloped roof, a glowing doorway.
	var spots: Array = [
		[Vector3(-12, 0, 12), 0.0], [Vector3(12, 0, 12), 0.0],
		[Vector3(-30, 0, 12), 0.0], [Vector3(30, 0, 12), 0.0],
		[Vector3(30, 0, -14), 90.0], [Vector3(-36, 0, -33), 0.0],
		[Vector3(22, 0, -28), 0.0],
	]
	for s: Array in spots:
		_longhouse(s[0], s[1])


func _longhouse(at: Vector3, yaw: float) -> void:
	var size := Vector3(9, 3, 5)
	Greybox.box(self, size, at + Vector3(0, size.y / 2.0, 0), WOOD, yaw)
	for side in [-1.0, 1.0]:
		var roof := BoxMesh.new()
		roof.size = Vector3(size.x + 0.6, 0.3, size.z * 0.62)
		var r := Greybox.prop(self, roof, Vector3.ZERO, TURF)
		r.rotation_degrees = Vector3(side * -35.0, yaw, 0)
		r.position = at + (Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, size.y + 0.8, side * size.z * 0.25))
	var door := BoxMesh.new()
	door.size = Vector3(1.2, 2.0, 0.05)
	Greybox.prop(self, door, at + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 1.0, size.z / 2.0 + 0.03), Color(1.0, 0.65, 0.3), 1.5)


func _build_portal_circle() -> void:
	var c := Vector3(0, 0, -27)
	Greybox.box(self, Vector3(24, 0.08, 14), c + Vector3(0, 0.04, 0), Color(0.36, 0.38, 0.34))
	# Standing stones in an arc behind the portals.
	for i in 9:
		var a := PI + PI * i / 8.0
		Greybox.pillar(self, 0.6, 3.2 + (i % 2) * 0.8, c + Vector3(cos(a) * 12, 0, sin(a) * 6 - 1), STONE)
	Greybox.label(self, "PORTAL CIRCLE", c + Vector3(0, 7.5, -4), 64)
	# H5: the open portals. H6: Wispmire Hollow stays dark until it's built.
	_portal(&"saltgrave_normal", "Saltgrave Barrow (Normal)", Color(0.4, 0.8, 1.0), c + Vector3(-9, 0, 0))
	var marked := _portal(&"saltgrave_mark", "Saltgrave Barrow (Mark %d)" % Game.picked_mark, Color(0.9, 0.35, 0.3), c + Vector3(-3, 0, -2))
	# The Mark Stone picks which Mark the red portal opens (mark ladder spec L1).
	var stone := MarkStone.new()
	stone.portal = marked
	add_child(stone)
	stone.position = c + Vector3(-6, 0, 3.5)
	_portal(&"wispmire", "Wispmire Hollow", Color(0.6, 0.9, 0.5), c + Vector3(3, 0, -2), "res://scenes/wispmire_hollow.tscn", "not open yet: it's still being built")
	_portal(&"cairnmoor", "Cairnmoor", Color(0.75, 0.7, 0.45), c + Vector3(9, 0, 0), "res://scenes/cairnmoor.tscn", "not open yet")
	_portal(&"training_yard", "Training Yard", Color(0.85, 0.85, 0.6), Vector3(-14, 0, -12))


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
	Greybox.label(self, "MARKET ROW", Vector3(18, 5.0, -3.5), 56)
	var mats := VendorStall.new()
	mats.vendor_id = "materials"
	mats.awning_color = Color(0.25, 0.4, 0.6)
	add_child(mats)
	mats.position = Vector3(15, 0, -4.5)
	var recipes := VendorStall.new()
	recipes.vendor_id = "recipes"
	recipes.awning_color = Color(0.65, 0.3, 0.2)
	add_child(recipes)
	recipes.position = Vector3(21, 0, -4.5)
	# Crates and barrels.
	for p: Vector3 in [Vector3(24.5, 0, -5), Vector3(12, 0, -5.5), Vector3(25, 0, 4)]:
		Greybox.box(self, Vector3(1, 1, 1), p + Vector3(0, 0.5, 0), WOOD)
	for p: Vector3 in [Vector3(11, 0, 4), Vector3(12.2, 0, 4.4)]:
		Greybox.pillar(self, 0.45, 1.1, p, DARK_WOOD)


func _build_workshop() -> void:
	# An open-fronted shed with the carving bench inside.
	var c := Vector3(-18, 0, -5)
	Greybox.box(self, Vector3(8, 4, 0.4), c + Vector3(0, 2, -1.8), WOOD)
	Greybox.box(self, Vector3(0.4, 4, 4), c + Vector3(-3.8, 2, 0), WOOD)
	Greybox.box(self, Vector3(0.4, 4, 4), c + Vector3(3.8, 2, 0), WOOD)
	var roof := BoxMesh.new()
	roof.size = Vector3(8.6, 0.3, 4.8)
	Greybox.prop(self, roof, c + Vector3(0, 4.2, 0.1), TURF)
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
	Greybox.box(self, Vector3(18, 0.06, 6), c + Vector3(0, 0.03, 0), COBBLE)
	var x := -6.0
	for id: StringName in ClassData.IDS:
		var stone := ClassStone.new()
		stone.class_id = id
		stone.color = ClassData.of(id).stone_color
		add_child(stone)
		stone.position = c + Vector3(x, 0, 0)
		x += 6.0
	Greybox.label(self, "CLASS STONES (%s to switch)" % Settings.key_for(&"interact"), c + Vector3(0, 5.6, 0), 48)


func _build_dummy_yard() -> void:
	# H17: a lone dummy and a pack of three close together. They never die or hit back.
	var c := Vector3(-26, 0, -18)
	Greybox.box(self, Vector3(18, 0.06, 14), c + Vector3(0, 0.03, 0), Color(0.45, 0.4, 0.3))
	for i in 12:
		var a := TAU * i / 12.0
		Greybox.pillar(self, 0.15, 1.2, c + Vector3(cos(a) * 9.5, 0, sin(a) * 7.5), WOOD)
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

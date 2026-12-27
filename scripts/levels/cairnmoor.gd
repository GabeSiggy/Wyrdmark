extends Node3D
## Cairnmoor, the open zone between the hub and the dungeons (specs/cairnmoor/spec.md).
## A windswept heath on the sea cliffs with old waystones, a shepherd's hut and three dynamic events.
## This file owns the layout, collision and events; CairnmoorScenery draws it. North is -Z, the sea
## is east (+X).

var player: Player
var hud: Hud
var director: ZoneDirector
var tracker: EventTracker
var zone: ZoneData
var packs: Array[Pack] = []
var scenery := CairnmoorScenery.new()

const ARRIVAL := Vector3(0, 0.3, 50)
const SHIELING := Vector3(0, 0, 0)
const WRECK_POINT := Vector3(44, 0, -12)
const RIDGE_CAIRNS: Array[Vector3] = [Vector3(-38, 0, -14), Vector3(-45, 0, 2), Vector3(-37, 0, 16)]
const HEATH_CAIRN := Vector3(16, 0, -36)
const TARN_CAIRN := Vector3(-14, 0, 22)
const OPEN_HEATH := Vector3(0, 0, -42)


func _ready() -> void:
	zone = load("res://data/zones/cairnmoor/zone.tres") as ZoneData
	Game.use_scaling(zone)
	var cairns: Array[Vector3] = [HEATH_CAIRN, TARN_CAIRN]
	for c in RIDGE_CAIRNS:
		cairns.append(c + Vector3(0, CairnmoorScenery.RIDGE_TOP, 0))
	scenery.build(self, cairns)
	director = ZoneDirector.new()
	director.name = "ZoneDirector"
	add_child(director)
	director.setup(zone, "res://data/zones/cairnmoor/events")
	director.weather_changed.connect(scenery.set_squall)
	_build_ground()
	_build_road()
	_build_shieling()
	_build_wreck_point()
	_build_ridge()
	_build_open_heath()
	_build_wolves()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = ARRIVAL
	player.respawn_point = ARRIVAL
	player.camera_yaw = 0.0
	Net.setup_level(self, player, [ARRIVAL, ARRIVAL + Vector3(-2, 0, 0), ARRIVAL + Vector3(2, 0, 0), ARRIVAL + Vector3(-1, 0, 2), ARRIVAL + Vector3(1, 0, 2)])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	tracker = EventTracker.new()
	tracker.director = director
	add_child(tracker)
	player.died.connect(_on_player_died)
	Game.announce("Cairnmoor. Events start on their own: just walk up and help. Squalls Soak anyone in the open.", Color(0.75, 0.95, 0.7))


func _exit_tree() -> void:
	Game.reset_scaling()


# ---------------------------------------------------------------- building

func _build_ground() -> void:
	Scenery.block(self, Vector3(130, 1, 130), Vector3(0, -0.5, 0))
	# The foot of the hills: west, north and south. The two short ones close the northern corners.
	for h: Array in [[Vector3(10, 6, 130), Vector3(-62, 3, 0)], [Vector3(70, 6, 10), Vector3(0, 3, -62)], [Vector3(70, 6, 10), Vector3(-30, 3, 62)], [Vector3(70, 6, 10), Vector3(30, 3, 62)],
			[Vector3(30, 6, 10), Vector3(-50, 3, -62)], [Vector3(30, 6, 10), Vector3(50, 3, -62)]]:
		Scenery.block(self, h[0], h[1])
	# The sea cliff to the east: the land stops, and the sea lies far below.
	Scenery.block(self, Vector3(4, 3.0, 130), Vector3(57, 1.5, 0))
	# A small tarn (mountain pond): the only water on the moor in clear weather.
	var tarn := WaterZone.new()
	tarn.size = Vector3(12, 0, 10)
	tarn.level = 0.35
	add_child(tarn)
	tarn.position = Vector3(-22, 0, 30)
	Greybox.label(self, "Tarn", Vector3(-22, 2.2, 30), 40)


func _build_road() -> void:
	var back := Portal.new()
	back.destination = &"runewick"
	back.title = "Return to Hawmoor"
	back.color = Color(0.9, 0.85, 0.6)
	add_child(back)
	back.position = Vector3(0, 0, 58)
	Greybox.label(self, "HUBWARD ROAD", Vector3(0, 4.5, 44), 60)


func _cairn(at: Vector3, label: String = "") -> void:
	# A faint light on the ground shows how far the shelter reaches.
	Scenery.block_round(self, 1.3, 1.2, at)
	Scenery.block_round(self, 0.9, 1.0, at + Vector3(0, 1.2, 0))
	Scenery.block_round(self, 0.5, 0.8, at + Vector3(0, 2.2, 0))
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = zone.shelter_radius - 0.08
	torus.outer_radius = zone.shelter_radius
	ring.mesh = torus
	ring.scale = Vector3(1, 0.1, 1)
	var mat := Greybox.material(Color(0.5, 0.8, 1.0), 0.6)
	mat.albedo_color = Color(0.5, 0.8, 1.0, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	add_child(ring)
	ring.position = at + Vector3(0, 0.05, 0)
	var s := ZoneShelter.new()
	s.is_cairn = true
	add_child(s)
	s.position = at
	if label != "":
		Greybox.label(self, label, at + Vector3(0, 4.0, 0), 36)


func _site(site_name: StringName, at: Vector3) -> EventSite:
	var site := EventSite.new()
	site.name = "Site_" + String(site_name)
	site.site_name = site_name
	add_child(site)
	site.position = at
	director.add_site(site)
	return site


func _build_shieling() -> void:
	# A shepherd's summer hut: stone walls, a turf roof, a little pen.
	var c := SHIELING
	Scenery.block(self, Vector3(6, 2.4, 0.6), c + Vector3(0, 1.2, -2.5))
	Scenery.block(self, Vector3(0.6, 2.4, 5), c + Vector3(-3, 1.2, 0))
	Scenery.block(self, Vector3(0.6, 2.4, 5), c + Vector3(3, 1.2, 0))
	Scenery.block(self, Vector3(2, 2.4, 0.6), c + Vector3(-2, 1.2, 2.5))
	Scenery.block(self, Vector3(2, 2.4, 0.6), c + Vector3(2, 1.2, 2.5))
	Scenery.block(self, Vector3(7, 0.6, 6.2), c + Vector3(0, 2.7, 0))
	for i in 8:
		var a := TAU * i / 8.0
		Scenery.block_round(self, 0.15, 1.1, c + Vector3(cos(a) * 9, 0, 6 + sin(a) * 4))
	var hut := EventStructure.new()
	hut.display_name = "The Shieling"
	add_child(hut)
	hut.position = c
	var roofs := scenery.shieling(c)
	hut.set_roofs(roofs[0], roofs[1])
	var roof_shelter := ZoneShelter.new()
	roof_shelter.is_cairn = false
	add_child(roof_shelter)
	roof_shelter.position = c
	Greybox.label(self, "THE SHIELING", c + Vector3(0, 6.2, 0), 56)
	var site := _site(&"shieling", c)
	site.structure = hut
	site.spawn_points = [c + Vector3(28, 0, -6), c + Vector3(27, 0, 6), c + Vector3(26, 0, -14)]


func _build_wreck_point() -> void:
	var c := WRECK_POINT
	# The wreckers' beached boat and its mast.
	Scenery.block(self, Vector3(3, 1.2, 12), c + Vector3(4, 0.6, 0), 8.0)
	Scenery.block(self, Vector3(0.3, 1.8, 12), c + Vector3(2.4, 1.3, 0), 8.0)
	Scenery.block(self, Vector3(0.3, 1.8, 12), c + Vector3(5.6, 1.3, 0), 8.0)
	Scenery.block_round(self, 0.2, 6.0, c + Vector3(4, 0, 0))
	Greybox.label(self, "WRECK POINT", c + Vector3(0, 7.5, 0), 56)
	var site := _site(&"wreck_point", c)
	site.spawn_points = [c + Vector3(-2, 0, 0)]
	# The way down to the drowned city, and to the old barrow.
	var normal := Portal.new()
	normal.destination = &"salt_court"
	normal.title = Portal.CITY
	normal.color = Portal.CITY_COLOR
	add_child(normal)
	normal.position = Vector3(48, 0, 14)
	var marked := Portal.new()
	marked.destination = &"saltgrave_mark"
	marked.title = Portal.OLD_BARROW + " (Mark %d)" % Game.portal_mark()
	marked.color = Color(0.9, 0.35, 0.3)
	add_child(marked)
	marked.position = Vector3(48, 0, 24)
	# The Mark Stone picks which Mark the red portal opens (mark ladder spec L1).
	var stone := MarkStone.new()
	stone.portal = marked
	add_child(stone)
	stone.position = Vector3(45, 0, 19)


func _build_ridge() -> void:
	Scenery.block(self, Vector3(20, 0.8, 46), Vector3(-41, 0.4, 2))
	var names := ["Waystone of the Road", "Waystone of the Hill", "Waystone of the Shore"]
	for i in RIDGE_CAIRNS.size():
		_cairn(RIDGE_CAIRNS[i] + Vector3(0, 0.8, 0), names[i])
	Greybox.label(self, "WAYSTONE RIDGE", Vector3(-41, 7, 2), 56)
	var site := _site(&"waystone_ridge", Vector3(-41, 0.8, 2))
	for p in RIDGE_CAIRNS:
		site.rings.append(p + Vector3(0, 0.8, 0))


func _build_open_heath() -> void:
	_cairn(HEATH_CAIRN, "Heath cairn")
	_cairn(TARN_CAIRN)
	Greybox.label(self, "THE OPEN HEATH", OPEN_HEATH + Vector3(0, 6, 0), 56)
	var site := _site(&"open_heath", OPEN_HEATH)
	site.spawn_points = [OPEN_HEATH + Vector3(0, 0, -4)]


func _build_wolves() -> void:
	for at in [Vector3(-20, 0, -26), Vector3(24, 0, 34)]:
		var p := Pack.place(self, "Moor wolves", at, [&"moor_wolf", &"moor_wolf"], [&"moor_wolf", &"moor_wolf", &"moor_wolf"])
		packs.append(p)


# ---------------------------------------------------------------- death (Z3)

func _on_player_died() -> void:
	# In a party the enemies go on fighting whoever is still up.
	var alone := not Net.is_online()
	if alone:
		for s: EventSite in director.sites.values():
			s.drop_combat()
	await get_tree().create_timer(zone.respawn_seconds).timeout
	if alone:
		for p in packs:
			if not p.is_cleared:
				p.reset_pack()
	player.respawn()
	player.combat.reset_for_respawn()

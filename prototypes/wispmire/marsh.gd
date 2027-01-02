class_name Marsh
extends Node3D
## A rough, open Wispmire to walk through before it is built for real (specs/wispmire-hollow/layout.md).
## Everything comes from layout/wispmire.json, so a changed map is a changed marsh.
##
##   godot --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --four-spells --first-person
##
## Extra: --at=ring starts at a place (--at=hill: as if three bosses were dead), --check (with
## --headless) walks every way and tries every rule (marsh_check.gd), --out=DIR saves pictures.

const MAP := "res://specs/wispmire-hollow/layout/wispmire.json"
const BOSS_DATA := "res://data/dungeons/wispmire/bosses/%s.tres"
const STEP := 1.5
const SIDE := 301
const HALF := STEP * (SIDE - 1) * 0.5
const CENTER := Vector2(0, 48)
const WATER := -0.35
const COURT_FLOOR := -2.6
## How many great lights raise the hill (OM8). Any of them.
const NUMBERS: MarshNumbers = preload("res://prototypes/wispmire/marsh_numbers.tres")
## How high the bog stands beside each kind of way. Below the water: you sink there.
const BESIDE := {"causeway": -2.9, "togher": -2.9, "bank": -2.7, "shallow": -3.4, "rim": -3.2, "cut": 3.2, "under": 3.2, "hall": -6.0}
const KINDS: Array[String] = ["causeway", "togher", "bank", "shallow", "rim", "cut", "under", "hall"]
## Places whose floor isn't peat.
const FLOORS := {"ford": "shallow", "gallop": "shallow", "landing": "togher", "crannog": "togher", "names": "bank", "court": "hall", "oaks": "under", "long": "cut", "deep": "cut", "king": "cut", "weir": "shallow"}
## Off the path the bog takes hold. After this long it has you, and you crawl out where you went in.
const SINK_EDGE := 1.3
const PACKS := {
	"reeds": [&"will_o_wisp", &"peat_thrall"], "hags": [&"peat_thrall", &"peat_thrall"], "lines": [&"bog_keener", &"peat_thrall"],
	"fold": [&"wisp_swarm", &"will_o_wisp", &"wisp_swarm"], "long": [&"turf_cutter", &"peat_thrall"], "deep": [&"turf_cutter", &"bog_keener"],
	"oaks": [&"thornknight", &"bog_keener"], "offer": [&"peat_thrall", &"peat_thrall", &"bog_keener"], "names": [&"hollow_courtier", &"changeling"],
	"far": [&"drowned_rower", &"drowned_rower"], "elk": [&"thornknight", &"hollow_courtier"], "hoof": [&"drowned_rower", &"will_o_wisp"], "weir": [&"drowned_rower", &"peat_thrall"],
}
const EXTRAS: Array[StringName] = [&"peat_thrall", &"wisp_swarm", &"peat_thrall", &"bog_keener"]

var places: Dictionary = {}
var ways: Array = []
var heights := PackedFloat32Array()
## How far each grid point is from the edge of the nearest way or place. Below 0 you stand on it.
var edge := PackedFloat32Array()
## How high the bog beside it stands, and what kind of way is nearest.
var beside := PackedFloat32Array()
var nearest := PackedByteArray()
var rng := RandomNumberGenerator.new()
var bog: OpenBog
var dorcha: Dorcha
var _down: float = 0.0
var hill: HollowHill
var player: Player
var lamps: Dictionary[String, MarshLamp] = {}
var bosses: Dictionary[String, BogBoss] = {}
var queen: Siofra
var wake: LostWake
var packs: Array[Pack] = []
var false_lights: Dictionary[String, Array] = {}
var great_lights: int = 0
var _sinking: float = 0.0
var _firm := Vector3.ZERO


func _ready() -> void:
	rng.seed = 2207
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	places = map.places
	ways = map.ways
	for d: Array in [["south", 0, 1], ["north", 0, -1], ["east", 1, 0], ["west", -1, 0]]:
		var out := Vector2(d[1], d[2])
		ways.append({"from": d[0], "to": "court", "kind": "hall", "width": 6.0, "length": 40, "points": [[out.x * 63, out.y * 63, 0.0], [out.x * 60, out.y * 60, 0.0], [out.x * 49, out.y * 49, COURT_FLOOR], [out.x * 22, out.y * 22, COURT_FLOOR]]})
	places["court"] = {"name": "The Court Under the Hill", "x": 0, "z": 0, "y": COURT_FLOOR, "radius": float(map.court), "kind": "court", "quarter": ""}
	Game.use_scaling(load("res://data/dungeons/wispmire/dungeon.tres"))
	_shape_ground()
	_build_ground()
	var full := not "--check" in OS.get_cmdline_user_args()
	var world := Scenery.stage(self, Scenery.mood("wispmire_open"))
	bog = OpenBog.new()
	bog.name = "Bog"
	bog.marsh = self
	bog.default_fog = BogRules.Fog.LIGHT
	add_child(bog)
	hill = HollowHill.new()
	hill.water = _black_water()
	add_child(hill)
	MarshDressing.new(self).dress(full)
	_place_lamps()
	_place_soaking()
	_place_bosses()
	WalkMap.make(self)
	hill.shut()
	_place_packs()
	if _arg("out") != "":
		await MarshPictures.new(self, world).run(_arg("out"))
		return
	_add_player()
	bog.world_environment = world
	_place_false_lights()
	if "--check" in OS.get_cmdline_user_args():
		await MarshCheck.new(self).run()


func _exit_tree() -> void:
	Game.reset_scaling()


func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return ""


func spot(id: String) -> Vector3:
	return Vector3(places[id].x, places[id].y, places[id].z)


## Somewhere to stand in a place: its middle, or beside what stands in the middle.
func stand(id: String) -> Vector3:
	var at := spot(id) + (Vector3(0, 0, 9) if id == "tower" else (Vector3(0, 0, 3) if id in ["fairy", "elk"] else Vector3.ZERO))
	return Vector3(at.x, ground_at(at.x, at.z), at.z)


# ------------------------------------------------------------ ground

func _shape_ground() -> void:
	var count := SIDE * SIDE
	heights.resize(count)
	edge.resize(count)
	edge.fill(60.0)
	beside.resize(count)
	nearest.resize(count)
	nearest.fill(KINDS.find("bank"))
	var sum := PackedFloat32Array()
	var weight := PackedFloat32Array()
	var side_sum := PackedFloat32Array()
	var side_weight := PackedFloat32Array()
	for list: PackedFloat32Array in [sum, weight, side_sum, side_weight]:
		list.resize(count)
	for w: Dictionary in ways:
		var pts: Array = w.points
		var low := 0.75 if w.kind == "shallow" else 0.0
		for i in pts.size() - 1:
			# Shallows dip below the water between their two ends.
			var ya: float = pts[i][2] - (low if i > 1 and i < pts.size() - 2 and pts[i][2] > -0.4 else 0.0)
			var yb: float = pts[i + 1][2] - (low if i + 1 > 1 and i + 1 < pts.size() - 2 and pts[i + 1][2] > -0.4 else 0.0)
			_press(Vector3(pts[i][0], ya, pts[i][1]), Vector3(pts[i + 1][0], yb, pts[i + 1][1]), float(w.width) * 0.5, w.kind, sum, weight, side_sum, side_weight)
	for id: String in places:
		_press(spot(id), spot(id), places[id].radius, FLOORS.get(id, "bank"), sum, weight, side_sum, side_weight)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.05
	for i in count:
		var at := _cell(i)
		var level := sum[i] / weight[i] if weight[i] > 0.0 else 0.0
		beside[i] = side_sum[i] / side_weight[i] if side_weight[i] > 0.0 else -2.9
		# Either water or a wall of peat, nothing you could stroll up.
		beside[i] = 3.2 if beside[i] > 0.0 else minf(beside[i], -2.4)
		var rise := smoothstep(0.0, 1.7, edge[i])
		heights[i] = lerpf(level, beside[i] + noise.get_noise_2d(at.x, at.y) * 0.7, rise)


func _cell(i: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2((i % SIDE) * STEP - HALF, (i / SIDE) * STEP - HALF) + CENTER


## Presses one stretch of a way, or a round place, into the ground.
func _press(a: Vector3, b: Vector3, half: float, kind: String, sum: PackedFloat32Array, weight: PackedFloat32Array, side_sum: PackedFloat32Array, side_weight: PackedFloat32Array) -> void:
	const REACH := 15.0
	var fa := Vector2(a.x, a.z)
	var fb := Vector2(b.x, b.z)
	var run := fb - fa
	var long := maxf(run.length_squared(), 0.0001)
	var id := KINDS.find(kind)
	var low := fa.min(fb) - Vector2.ONE * (half + REACH) - CENTER + Vector2.ONE * HALF
	var high := fa.max(fb) + Vector2.ONE * (half + REACH) - CENTER + Vector2.ONE * HALF
	for iz in range(maxi(0, floori(low.y / STEP)), mini(SIDE - 1, ceili(high.y / STEP)) + 1):
		for ix in range(maxi(0, floori(low.x / STEP)), mini(SIDE - 1, ceili(high.x / STEP)) + 1):
			var p := Vector2(ix * STEP - HALF, iz * STEP - HALF) + CENTER
			var t := clampf((p - fa).dot(run) / long, 0.0, 1.0)
			var d := p.distance_to(fa + run * t) - half
			if d > REACH:
				continue
			var i := iz * SIDE + ix
			var near := 1.0 / pow(maxf(d, 0.0) + 0.35, 4.0)
			sum[i] += lerpf(a.y, b.y, t) * near
			weight[i] += near
			var wide := 1.0 / pow(maxf(d, 0.0) + 1.0, 3.0)
			side_sum[i] += float(BESIDE[kind]) * wide
			side_weight[i] += wide
			if d < edge[i]:
				edge[i] = d
				nearest[i] = id


func _read(list: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - CENTER.x + HALF) / STEP, 0.0, SIDE - 1.001)
	var fz := clampf((z - CENTER.y + HALF) / STEP, 0.0, SIDE - 1.001)
	var i := int(fz) * SIDE + int(fx)
	var tx := fx - int(fx)
	return lerpf(lerpf(list[i], list[i + 1], tx), lerpf(list[i + SIDE], list[i + SIDE + 1], tx), fz - int(fz))


func ground_at(x: float, z: float) -> float:
	return _read(heights, x, z)


func edge_at(x: float, z: float) -> float:
	return _read(edge, x, z)


## Black water, where you sink. Peat walls beside the cuttings aren't.
func is_deep(x: float, z: float) -> bool:
	return edge_at(x, z) > SINK_EDGE and _read(beside, x, z) < 0.0


## What you walk on here: the kind of the nearest way, or a place's own floor.
func way_kind(p: Vector3) -> String:
	var ix := clampi(roundi((p.x - CENTER.x + HALF) / STEP), 0, SIDE - 1)
	var iz := clampi(roundi((p.z - CENTER.y + HALF) / STEP), 0, SIDE - 1)
	return KINDS[nearest[iz * SIDE + ix]]


func nearest_deep(p: Vector3, reach: float) -> Vector3:
	var d := 1.0
	while d < reach:
		for i in 12:
			var at := p + Vector3(d, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)
			if is_deep(at.x, at.z):
				return at
		d += 1.0
	return Vector3.INF


func _build_ground() -> void:
	var s := Sculpt.new(3)
	s.floor_dark = 0.0
	s.ground(Rect2(CENTER.x - HALF, CENTER.y - HALF, HALF * 2, HALF * 2), 2.0, func(x: float, z: float) -> float: return ground_at(x, z), _ground_color)
	s.commit(self, 0.55, 1.8, false)
	var shape := HeightMapShape3D.new()
	shape.map_width = SIDE
	shape.map_depth = SIDE
	shape.map_data = heights
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.scale = Vector3(STEP, 1, STEP)
	body.add_child(solid)
	add_child(body)
	body.position = Vector3(CENTER.x, 0, CENTER.y)
	_build_water()


func _ground_color(x: float, z: float) -> Color:
	var b := Scenery.blotch(x, z, 4.0)
	var off := edge_at(x, z)
	var c := WispmireScenery.PEAT.lerp(WispmireScenery.PEAT_WET, b)
	if off > 1.0:
		return WispmireScenery.PEAT_WET.darkened(0.25) if _read(beside, x, z) < 0.0 else c.lerp(WispmireScenery.MOSS, 0.45)
	# Trodden and wet in the middle, moss at the sides.
	return c.lerp(WispmireScenery.MOSS.darkened(0.2), smoothstep(-2.4, 0.0, off) * (0.35 + 0.4 * Scenery.blotch(z, x, 5.5)))


## One sheet of still water, only where the ground lies under it: a cutting stays dry.
func _build_water() -> void:
	const TILE := 3.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(HALF * 2 / TILE)
	for iz in n:
		for ix in n:
			var x := CENTER.x - HALF + ix * TILE
			var z := CENTER.y - HALF + iz * TILE
			if Vector2(x + 1.5, z + 1.5).length() < 57.0:
				continue
			var wet := false
			var dry := false
			for c: Vector2 in [Vector2(0, 0), Vector2(TILE, 0), Vector2(0, TILE), Vector2(TILE, TILE), Vector2(1.5, 1.5)]:
				wet = wet or ground_at(x + c.x, z + c.y) < WATER
				dry = dry or way_kind(Vector3(x + c.x, 0, z + c.y)) in ["cut", "under"]
			if not wet or dry:
				continue
			for c: Vector2 in [Vector2(0, 0), Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, 0), Vector2(TILE, TILE), Vector2(0, TILE)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x + c.x, 0, z + c.y))
	_water_sheet(st.commit(), HALF)


func _water_sheet(mesh: Mesh, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := Scenery.water_material(Vector2.ONE * size * 4.0, WispmireScenery.POOL_DEEP, WispmireScenery.POOL_SHALLOW, 0.0, 0.9, 0.3)
	m.set_shader_parameter("shoreline", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position.y = WATER
	return mi


## The round lake over the sunken hill. It drains when the hill stands up.
func _black_water() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		for k in 4:
			var a0 := TAU * i / 48
			var a1 := TAU * (i + 1) / 48
			var r0 := 59.5 * k / 4.0
			var r1 := 59.5 * (k + 1) / 4.0
			for c: Vector2 in [Vector2(a0, r0), Vector2(a0, r1), Vector2(a1, r1), Vector2(a0, r0), Vector2(a1, r1), Vector2(a1, r0)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(c.x) * c.y, 0, sin(c.x) * c.y))
	return _water_sheet(st.commit(), 60.0)


# ------------------------------------------------------------ what stands here

func _place_lamps() -> void:
	for id: String in places:
		var p: Dictionary = places[id]
		if p.kind == "court":
			continue
		var great: bool = p.kind == "boss"
		# Beside the middle, off the line people walk; a great lamp on the rim of its room.
		var away := spot(id).normalized() if spot(id).length() > 1.0 else Vector3.BACK
		away.y = 0.0
		var far: float = float(p.radius) - (1.2 if great else 2.2)
		var at := spot(id) + away.normalized().rotated(Vector3.UP, 0.5) * far
		at.y = ground_at(at.x, at.z)
		var lamp := MarshLamp.put(self, id, p.name, at, great)
		lamps[id] = lamp
		lamp.lit.connect(_on_lit)


func _on_lit(lamp: MarshLamp) -> void:
	if player != null:
		var back := lamp.global_position + (spot(lamp.id) - lamp.global_position).normalized() * 2.5
		player.respawn_point = Vector3(back.x, ground_at(back.x, back.z) + 0.3, back.z)
		Sfx.play(self, "ui_slot", lamp.global_position, 0.0)
	if not lamp.great:
		Game.announce("%s: the lamp burns." % lamp.place_name, MarshLamp.WARM)
		return
	great_lights += 1
	# With its master gone, that quarter's false lights go out.
	for w: Node in false_lights.get(places[lamp.id].quarter, []):
		w.queue_free()
	false_lights.erase(places[lamp.id].quarter)
	hill.lift(great_lights)
	var left := NUMBERS.lights_needed - great_lights
	Game.announce("The hill rises out of the black water. Its doors stand open." if left <= 0 else "A great light burns. Something moves under the black water. %d more." % left, WispmireScenery.FAE)


func _place_soaking() -> void:
	for id: String in ["ford", "gallop", "weir"]:
		var r := float(places[id].radius) * 1.5
		WaterZone.place(self, Vector3(places[id].x, WATER, places[id].z), Vector3(r, 0, r), 0.0).depth = 1.2
	for w: Dictionary in ways:
		if w.kind == "shallow":
			for i in range(1, w.points.size() - 1):
				WaterZone.place(self, Vector3(w.points[i][0], WATER, w.points[i][1]), Vector3(7, 0, 7), 0.0).depth = 1.2


func _boss(b: BogBoss, data_id: String, id: String, at: Vector3) -> void:
	b.setup(load(BOSS_DATA % data_id))
	add_child(b)
	b.global_position = at + Vector3.UP * 0.2
	b.spawn_position = b.global_position
	b.arena_center = spot(id)
	b.arena_radius = float(places[id].radius) - 4.0
	b.ring_seal = float(places[id].radius) - 0.6
	b.defeated.connect(func(_b: BossBase) -> void:
		if lamps.has(id):
			lamps[id].burn())


func _tag(kind: BogRules.Ground, at: Vector3, size: Vector2) -> void:
	var g := GroundTag.new()
	g.kind = kind
	g.size = Vector3(size.x, 0, size.y)
	g.draw = false
	add_child(g)
	g.position = at


func _clear(at: Vector3, radius: float = 0.0) -> ClearPatch:
	var c := ClearPatch.new()
	c.radius = radius
	add_child(c)
	c.position = at
	return c


static func ring_stone(i: int) -> Vector3:
	var a := TAU * i / 7.0 + 0.4
	return Vector3(cos(a) * 13.5, 0, sin(a) * 13.5)


## The three finished fights, unchanged, in their new rooms, and Dorcha. The Washer is only a design yet:
## a stolen light stands in for her.
func _place_bosses() -> void:
	var ring := spot("ring")
	_tag(BogRules.Ground.STONE, ring + Vector3(9, 0, 0), Vector2(18, 34))
	_tag(BogRules.Ground.POOL, ring + Vector3(-15, 0, 0), Vector2(8, 13))
	var lanthorn := Lanthorn.new()
	for i: int in [0, 2, 4, 6]:
		lanthorn.lamps.append(_clear(ring + ring_stone(i)))
	lanthorn.stone_half = Rect2(ring.x, ring.z - 17, 18, 34)
	_boss(lanthorn, "lanthorn", "ring", ring)
	bosses["ring"] = lanthorn

	var king := spot("king")
	_tag(BogRules.Ground.POOL, king + Vector3(-3, 0, 2), Vector2(24, 20))
	_tag(BogRules.Ground.STONE, king + Vector3(16, 0, 0), Vector2(11, 30))
	_clear(king + Vector3(18, 0, -10))
	_clear(king + Vector3(18, 0, 10))
	var fiachra := Fiachra.new()
	fiachra.stair = Rect2(king.x + 10.5, king.z - 15, 11, 30)
	fiachra.pool_center = king + Vector3(-3, 0, 2)
	_boss(fiachra, "fiachra", "king", king + Vector3(-3, 0, -3))
	bosses["king"] = fiachra

	queen = Siofra.new()
	queen.lamps = [_clear(spot("court"), 30.0)]
	_boss(queen, "siofra", "court", spot("court") + Vector3(0, 0, -6))
	queen.defeated.connect(func(_b: BossBase) -> void: Game.announce("The fog drains away. Every stone in the marsh has its name back.", WispmireScenery.TRUE_WISP))

	dorcha = Dorcha.place(self, spot("gallop") + Vector3.UP * 0.1, ground_at)
	dorcha.spawn_position = dorcha.global_position
	dorcha.defeated.connect(func(_b: BossBase) -> void: lamps["gallop"].burn())
	bosses["gallop"] = dorcha
	var light := StolenLight.new()
	light.lamp = lamps["ford"]
	light.position = spot("ford")
	add_child(light)
	wake = LostWake.new()
	add_child(wake)
	wake.position = spot("fairy")
	wake.finished.connect(func(won: bool, _perfect: bool) -> void:
		if won:
			player.auras.apply(&"lanternlight", 3600.0))


func _place_packs() -> void:
	for id: String in PACKS:
		var core: Array[StringName] = []
		core.assign(PACKS[id])
		packs.append(Pack.place(self, places[id].name, spot(id) + Vector3(0, 0.3, 0), core, EXTRAS, Vector3.RIGHT, 2.6))
	# One patrol walks the shore of the black water.
	var round_trip: Array[Vector3] = []
	for i in 24:
		var a := TAU * i / 24
		round_trip.append(Vector3(cos(a) * 65.0, 0.3, sin(a) * 65.0))
	packs.append(Pack.place_patrol(self, "The Queen's Watch", round_trip, [&"thornknight", &"will_o_wisp"]))


## Pale lights over the black water. From far away they look like lamps, but they drift.
func _place_false_lights() -> void:
	for w: Dictionary in ways:
		if w.kind in ["cut", "under", "hall", "rim"]:
			continue
		var quarter: String = places[w.from].quarter if places[w.from].quarter != "" else places[w.to].quarter
		var mid: Array = w.points[w.points.size() / 2]
		for side: float in [-1.0, 1.0]:
			var along: Array = w.points[w.points.size() / 2 + 1]
			var across := Vector2(mid[1] - along[1], along[0] - mid[0]).normalized() * side * 7.5
			var at := Vector3(mid[0] + across.x, 0, mid[1] + across.y)
			if not is_deep(at.x, at.z) or Vector2(at.x, at.z).length() < 74.0:
				continue
			var wisp := BogWisp.lure(self, at)
			MarshLamp.glow(wisp, Vector3(0, 1.6, 0), WispmireScenery.WISP, 5.0)
			if not false_lights.has(quarter):
				false_lights[quarter] = []
			false_lights[quarter].append(wisp)
			break


# ------------------------------------------------------------ the player, and sinking

func _add_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.rescue_below = -30.0
	var start := _arg("at")
	if start in ["hill", "court"]:
		for id: String in ["ring", "king", "gallop"]:
			lamps[id].burn()
		hill.open_now()
		start = "south"
	if not places.has(start):
		start = "landing"
	var at := stand(start)
	if places[start].kind == "boss":
		# On the last steps of the shortest way in.
		for w: Dictionary in ways:
			if start in [w.from, w.to]:
				var q: Array = w.points[w.points.size() / 2]
				at = Vector3(q[0], q[2], q[1])
				break
	player.global_position = Vector3(at.x, ground_at(at.x, at.z) + 0.4, at.z)
	var to := (spot(start) if places[start].kind == "boss" else Vector3.ZERO) - player.global_position
	player.camera_yaw = atan2(-to.x, -to.z)
	player.respawn_point = player.global_position
	_firm = player.global_position
	lamps["landing"].burn()
	player.respawn_point = player.global_position
	HollowSpells.attach(player)
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)


## After a death you wake at the last lamp you lit, and whoever you fought waits again (OM6).
func _wake_up(delta: float) -> void:
	_down += delta
	if _down < NUMBERS.wake_seconds:
		return
	_down = 0.0
	for b: BossBase in bosses.values() + [queen]:
		if b.is_engaged and not b.is_dead:
			b.reset_boss()
	player.respawn()
	player.combat.reset_for_respawn()
	_firm = player.global_position


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if player.is_dead:
		_wake_up(delta)
		return
	hill.set_broken(bog.fog_lifted)
	var at := player.global_position
	if at.y > 0.4 or not is_deep(at.x, at.z) or (hill.risen and Vector2(at.x, at.z).length() < 58.0):
		_sinking = 0.0
		if edge_at(at.x, at.z) < -0.8 and player.is_on_floor():
			_firm = at
		return
	if _sinking == 0.0:
		player.tell("The bog has you!", Color(1.0, 0.8, 0.6))
	_sinking += delta
	if _sinking >= NUMBERS.sink_seconds:
		_sinking = 0.0
		player.velocity = Vector3.ZERO
		player.external_velocity = Vector3.ZERO
		player.global_position = _firm + Vector3.UP * 0.2
		player.take_damage(player.max_health * NUMBERS.sink_damage, &"nature", "The black water")

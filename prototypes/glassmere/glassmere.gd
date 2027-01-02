extends Node3D
## A rough Glassmere to walk through before it is built for real (specs/glassmere/layout.md).
## Everything comes from layout/glassmere.json, so a changed map is a changed forest.
##
##   godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere
##
## Extra: --at=hush starts at a place, --check (with --headless) asks the game's own path finder for
## a way from the Arch to every place, --out=DIR saves the pictures used in the spec, --film=DIR
## films the walk past every place (walk_film.gd).

const MAP := "res://specs/glassmere/layout/glassmere.json"
const TREES := preload("res://assets/hawmoor_trees/wood.res")
const Leaves := preload("res://tools/creative/autumn.gd")
const STEP := 1.5
const SIDE := 316
const HALF := STEP * (SIDE - 1) * 0.5
const QUEEN_BODY := preload("res://assets/models/glassmere/queen_body.res")
const QUEEN_HEAD := preload("res://assets/models/glassmere/queen_head.res")
## Creeks end at the edge of these places.
const DRY: Array[String] = ["house", "boss", "village", "fork", "shore"]
## The lake floor, and where it starts.
const LAKE_FLOOR := -9.0
const LAKE_FLAT := 34.0
## The ground of the forest above, and how much bigger everything up there is.
const SKY := 150.0
const SKY_SCALE := 1.8
## How high the banks beside each kind of way stand.
const BANKS := {"path": 4.5, "sunken": 8.0, "thorn": 5.0, "ridge": 2.6, "creek": 5.0, "cave": 9.5, "shore": 4.0, "jetty": 3.5}
## The light from below reaches only what carries this layer: the forest above.
const ABOVE := 1 << 5
## How far it is down from the Vane.
const DROP := -7.0
const LEAF_TINTS: Array[Color] = [Color("a63d16"), Color("c96a1c"), Color("d99a2e"), Color("8c2c17")]
const ROCK := Color("4a4640")
const STONE := Color("77716a")
const WOOD := Color("4b372a")
const ROBE := Color("5c1f22")
const VIEWS := {
	"1-arch": [Vector3(-155, 1.8, 153), Vector3(-149, 7.5, 143)],
	"2-lane": ["drift", "stones", 2.0, 5.0],
	"3-look-up": [Vector3(20, -7.2, 24), Vector3(-34, 42, -50)],
	"4-hush": [Vector3(20, 1.0, 134), Vector3(3, 1.5, 156)],
	"5-creek": ["burnt", "s6", 1.8, 3.0],
	"6-cave": ["under", "ash", 2.0, 3.0],
	"7-queen": [Vector3(-9, -7.3, 15), Vector3(0, 6.5, -12)],
	"8-above": [Vector3(-60, 60, 196), Vector3(0, 62, 0)],
}

var places: Dictionary = {}
var ways: Array = []
var heights := PackedFloat32Array()
## How far each grid point is from the edge of the nearest way or place. Below 0 you stand on it.
var edge := PackedFloat32Array()
## Round things nobody can walk through: x, z, radius.
var solids: Array[Vector3] = []
## Where the trees stand, in cells of 8 m.
var trunks: Dictionary[Vector2i, PackedVector2Array] = {}
var rng := RandomNumberGenerator.new()
var clusters: GlassmereClusters
var people: GlassmerePopulation
var wildlife: GlassmereWildlife
## Players stand on this, so they stay upright when the forest turns over (LF30).
var stage: Node3D
var awakening: GlassmereAwakening
var fights: GlassmereFights
var flip: GlassmereFlip
var drop_watch: SkyDrop
## The leaves that fall round the player.
var falling: Leaves
## The queen on the lake bed, the one in the sky, and that one's neck.
var queen_below: Node3D
var queen_above: Node3D
var queen_neck: Node3D
## The lantern over each boss, in the forest above.
var lanterns: Dictionary[String, Array] = {}
var sun: DirectionalLight3D
var bounce: DirectionalLight3D
## Where a film camera stands, so the queen looks into it. INF: she looks at the player.
var camera_eye := Vector3.INF


func _ready() -> void:
	rng.seed = 1031
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	places = map.places
	ways = map.ways
	for id: String in places:
		if places[id].kind == "jetty":
			var far := Vector2(places[id].x, places[id].z)
			var foot := far.normalized() * (LAKE_FLAT - 3.0)
			ways.append({"from": id, "to": id, "kind": "jetty", "width": 7.0, "points": [[far.x, far.y, places[id].y], [foot.x, foot.y, LAKE_FLOOR]]})
	_shape_ground()
	_build_ground()
	_build_caves()
	_build_houses()
	_build_figures()
	var full := not "--check" in OS.get_cmdline_user_args()
	var dressing := GlassmereDressing.new(self)
	dressing.dress(full)
	clusters = GlassmereClusters.new(self, dressing)
	if full:
		clusters.strew()
	people = GlassmerePopulation.new(self)
	people.plan()
	var out := _arg("out")
	if full:
		_build_trees()
		_build_sky_forest()
		_air()
	add_to_group(LeafFire.GROUND)
	stage = Node3D.new()
	stage.top_level = true
	add_child(stage)
	if "--check" in OS.get_cmdline_user_args():
		await _check()
	elif _arg("film") != "":
		await GlassmereWalkFilm.new(self).run(_arg("film"))
	elif "--life" in OS.get_cmdline_user_args():
		await GlassmereLifeCheck.new(self).run()
	elif _arg("clip") != "":
		await GlassmereLifeFilm.new(self).run(_arg("clip"), out)
	elif _arg("shots") != "":
		await _snap(_arg("shots"))
	elif out != "":
		await _take_pictures(out)
	else:
		_add_player()


func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return ""


func spot(id: String) -> Vector3:
	return Vector3(places[id].x, places[id].y, places[id].z)


# ------------------------------------------------------------ ground

func _shape_ground() -> void:
	var count := SIDE * SIDE
	heights.resize(count)
	edge.resize(count)
	edge.fill(60.0)
	var sum := PackedFloat32Array()
	var weight := PackedFloat32Array()
	var bank := PackedFloat32Array()
	sum.resize(count)
	weight.resize(count)
	bank.resize(count)
	bank.fill(8.0)
	for w: Dictionary in ways:
		var pts: Array = w.points
		for i in pts.size() - 1:
			var a := Vector3(pts[i][0], pts[i][2], pts[i][1])
			var b := Vector3(pts[i + 1][0], pts[i + 1][2], pts[i + 1][1])
			_press(a, b, float(w.width) * 0.5, BANKS[w.kind], sum, weight, bank)
	for id: String in places:
		var p: Dictionary = places[id]
		# The Vane is a hill: past its edge the ground drops away (nessa.md NG13).
		var tall: float = 9.5 if p.kind == "cave" else (DROP if id == "nessa" else (3.0 if id == "tree" else 5.5))
		_press(spot(id), spot(id), p.radius, tall, sum, weight, bank)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.03
	for i in count:
		@warning_ignore("integer_division")
		var z := (i / SIDE) * STEP - HALF
		var x := (i % SIDE) * STEP - HALF
		var level := sum[i] / weight[i] if weight[i] > 0.0 else 2.0
		var rise := clampf(edge[i] / 3.2, 0.0, 1.0)
		var h := level + bank[i] * rise * rise * (3.0 - 2.0 * rise) + clampf((edge[i] - 3.0) * 0.25, 0.0, 6.0)
		# The land round the Vane falls away, so the hill and its ridges stand free (nessa.md NG13).
		var out := Vector2(x - places["nessa"].x, z - places["nessa"].z).length() - float(places["nessa"].radius)
		var sink := (1.0 - smoothstep(40.0, 66.0, out)) * smoothstep(0.0, 5.0, edge[i]) * smoothstep(5.0, 8.0, level)
		h = lerpf(h, float(places["nessa"].y) + DROP, sink)
		h += noise.get_noise_2d(x, z) * (3.0 * rise)
		var middle := Vector2(x, z).length()
		if middle < LAKE_FLAT:
			h = LAKE_FLOOR
			edge[i] = -5.0
		elif middle < 46.0 and edge[i] > 0.0:
			h = lerpf(LAKE_FLOOR, h, smoothstep(LAKE_FLAT, 42.0, middle))
		heights[i] = h


## Presses one stretch of a way, or a round place, into the ground.
func _press(a: Vector3, b: Vector3, half: float, tall: float, sum: PackedFloat32Array, weight: PackedFloat32Array, bank: PackedFloat32Array) -> void:
	var reach := half + 15.0
	var fa := Vector2(a.x, a.z)
	var fb := Vector2(b.x, b.z)
	var run := fb - fa
	var long := maxf(run.length_squared(), 0.0001)
	var x0 := maxi(0, floori((minf(a.x, b.x) - reach + HALF) / STEP))
	var x1 := mini(SIDE - 1, ceili((maxf(a.x, b.x) + reach + HALF) / STEP))
	var z0 := maxi(0, floori((minf(a.z, b.z) - reach + HALF) / STEP))
	var z1 := mini(SIDE - 1, ceili((maxf(a.z, b.z) + reach + HALF) / STEP))
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var p := Vector2(ix * STEP - HALF, iz * STEP - HALF)
			var t := clampf((p - fa).dot(run) / long, 0.0, 1.0)
			var d := p.distance_to(fa + run * t) - half
			if d > 15.0:
				continue
			var i := iz * SIDE + ix
			var near := 1.0 / pow(maxf(d, 0.0) + 0.35, 4.0)
			sum[i] += lerpf(a.y, b.y, t) * near
			weight[i] += near
			if d < edge[i]:
				edge[i] = d
				bank[i] = tall


func ground_at(x: float, z: float) -> float:
	return _read(heights, x, z)


func edge_at(x: float, z: float) -> float:
	return _read(edge, x, z)


func _read(list: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + HALF) / STEP, 0.0, SIDE - 1.001)
	var fz := clampf((z + HALF) / STEP, 0.0, SIDE - 1.001)
	var i := int(fz) * SIDE + int(fx)
	var tx := fx - int(fx)
	return lerpf(lerpf(list[i], list[i + 1], tx), lerpf(list[i + SIDE], list[i + SIDE + 1], tx), fz - int(fz))


func _build_ground() -> void:
	# Creeks are drawn as still, shallow water a little above their beds.
	var s := Sculpt.new(3)
	s.ground(Rect2(-HALF, -HALF, HALF * 2, HALF * 2), 2.0, func(x: float, z: float) -> float: return ground_at(x, z), _ground_color)
	s.commit(self)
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
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Dictionary in ways:
		if w.kind == "creek":
			_ribbon(water, _creek(w), func(side: float) -> Vector2: return Vector2(side * 4.0, 0.35))
	water.generate_normals()
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.05, 0.11, 0.1, 0.78)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.04
	look.metallic = 0.55
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_show_mesh(water.commit(), look)


## A creek seeps away at the edge of a house, a fork or a boss room, so nobody lives or fights in a strip of water.
func _creek(way: Dictionary) -> Dictionary:
	var pts: Array = way.points.duplicate(true)
	for id: String in [way.from, way.to]:
		var p: Dictionary = places[id]
		if not p.kind in DRY:
			continue
		pts = pts.filter(func(q: Array) -> bool: return Vector2(q[0] - p.x, q[1] - p.z).length() > float(p.radius) - 1.0)
		var last := 0 if id == way.from else pts.size() - 1
		pts[last][2] = float(pts[last][2]) - 1.2
	return {"points": pts}


func _ground_color(x: float, z: float) -> Color:
	var away := edge_at(x, z)
	var middle := Vector2(x, z).length()
	if middle < 45.0:
		return Color("6e6a5c").lerp(Color("4d4a42"), smoothstep(20.0, 45.0, middle))
	# LF2: where feet and water went. Trodden soil in the middle, leaves blown to the sides, moss in
	# the damp, and bare earth further up. Steep places turn to rock by themselves.
	var drift := Scenery.blotch(x, z, 7.0)
	var patch := Scenery.blotch(x + 40.0, z - 17.0, 2.6)
	var leaf := LEAF_TINTS[0].lerp(LEAF_TINTS[2], drift).lerp(Color("4a3a2a"), 0.55).darkened(0.25)
	var soil := Color("3d2f22").lerp(Color("54402c"), patch)
	var moss := Color("3c4a22").lerp(Color("525c2b"), patch)
	var damp := clampf((1.5 - ground_at(x, z)) / 7.0, 0.0, 1.0)
	var worn := smoothstep(-1.1, -2.3, away) * smoothstep(0.25, 0.6, patch + 0.25)
	var c := leaf.lerp(soil, worn * 0.85)
	c = c.lerp(Color("3a3327"), smoothstep(0.5, 3.0, away) * 0.75)
	return c.lerp(moss, smoothstep(0.52, 0.72, drift * 0.55 + patch * 0.2 + damp * 0.45) * smoothstep(-1.4, 0.4, away) * 0.9)


## A strip along a way. `across` turns -1..1 into how far sideways and how high a point is.
func _ribbon(st: SurfaceTool, w: Dictionary, across: Callable, cuts: int = 1) -> void:
	var pts: Array = w.points
	var rows: Array[PackedVector3Array] = []
	for i in pts.size():
		var p := Vector3(pts[i][0], pts[i][2], pts[i][1])
		var before: Array = pts[maxi(0, i - 1)]
		var after: Array = pts[mini(pts.size() - 1, i + 1)]
		var along := Vector3(after[0] - before[0], 0, after[1] - before[1]).normalized()
		var side := along.cross(Vector3.UP)
		var row := PackedVector3Array()
		for c in cuts + 1:
			var q: Vector2 = across.call(c * 2.0 / cuts - 1.0)
			row.append(p + side * q.x + Vector3.UP * q.y)
		rows.append(row)
	for i in rows.size() - 1:
		for c in cuts:
			for corner: Vector3 in [rows[i][c], rows[i][c + 1], rows[i + 1][c], rows[i][c + 1], rows[i + 1][c + 1], rows[i + 1][c]]:
				st.add_vertex(corner)


func _show_mesh(mesh: Mesh, look: Material) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = look
	add_child(shown)
	return shown


# ------------------------------------------------------------ caves and houses

func _build_caves() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for whole: Dictionary in ways:
		if whole.kind != "cave":
			continue
		var w := _between_rooms(whole)
		_ribbon(st, w, func(side: float) -> Vector2: return Vector2(side * 5.4, 2.0 + 4.6 * sqrt(maxf(0.0, 1.0 - side * side))), 10)
		_ribbon(st, w, func(side: float) -> Vector2: return Vector2(side * 7.5, 10.5 - 2.0 * side * side), 4)
		var pts: Array = w.points
		for i in range(2, pts.size() - 1, 5):
			Scenery.lamp(self, Vector3(pts[i][0], pts[i][2] + 2.4, pts[i][1]), Color("ffae5c"), 4.5, 15.0, 0.5)
	for id: String in places:
		if places[id].kind != "cave":
			continue
		var p := spot(id)
		var r: float = places[id].radius
		for ring in 4:
			for k in 28:
				var corners: Array[Vector3] = []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var wide := (r + 3.5) * (1.0 - (ring + c.y) / 4.0)
					var turn := TAU * (k + c.x) / 28.0
					corners.append(p + Vector3(cos(turn) * wide, 7.0 + 6.0 * (1.0 - pow(wide / (r + 3.5), 2.0)), sin(turn) * wide))
				for corner in corners:
					st.add_vertex(corner)
		Scenery.lamp(self, p + Vector3.UP * 4.0, Color("7fd6c6"), 3.0, r * 2.2, 0.8)
	# Push the shell in and out so it reads as rock. The same point always moves the same way: no cracks.
	var shell := st.commit_to_arrays()
	var points: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.16
	for i in points.size():
		var q := points[i]
		points[i] = q + Vector3(noise.get_noise_3dv(q), noise.get_noise_3dv(q + Vector3.ONE * 90.0) * 1.3, noise.get_noise_3dv(q - Vector3.ONE * 90.0)) * 1.5
	var bumpy := SurfaceTool.new()
	bumpy.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in points:
		bumpy.add_vertex(q)
	bumpy.index()
	bumpy.generate_normals()
	var look := StandardMaterial3D.new()
	look.albedo_color = ROCK.lightened(0.25)
	look.albedo_texture = load("res://assets/scans/rock/color.jpg")
	look.normal_enabled = true
	look.normal_texture = load("res://assets/scans/rock/normal.jpg")
	look.uv1_triplanar = true
	look.uv1_scale = Vector3.ONE * 0.3
	look.roughness = 0.95
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_show_mesh(bumpy.commit(), look)


## The stretch of a way outside the two places it joins, so a cave's roof stops at the village's edge.
func _between_rooms(w: Dictionary) -> Dictionary:
	var kept := (w.points as Array).filter(func(p: Array) -> bool:
		for id: String in [w.from, w.to]:
			if Vector2(p[0] - places[id].x, p[1] - places[id].z).length() < float(places[id].radius) - 1.0:
				return false
		return true)
	var part := w.duplicate()
	part.points = kept
	return part


func _build_houses() -> void:
	var s := Sculpt.new(11)
	var homes: Array[Vector3] = []
	for id: String in places:
		if places[id].kind == "house":
			homes.append(spot(id) + Vector3(0, 0, -4.5))
		elif places[id].kind == "village":
			for at: Vector2 in [Vector2(-10, -6), Vector2(8, -9), Vector2(11, 6), Vector2(-3, 10), Vector2(-13, 7)]:
				homes.append(spot(id) + Vector3(at.x, 0, at.y))
	for i in homes.size():
		_house(s, homes[i], i)
	# The Arch: two thorn trunks that lean together.
	var gate := spot("gate")
	s.stuff = Sculpt.Stuff.BARK
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, -0.57)
		s.tube([gate + turn * Vector3(side * 6, -1, 0), gate + turn * Vector3(side * 6.5, 6, 0), gate + turn * Vector3(side * 3.5, 11, 0), gate + turn * Vector3(0, 12.5, 0)], 1.1, 0.5, WOOD, 9)
	# The Listening Tree: a trunk 11 m thick that reaches the forest above.
	var tree := spot("tree") + Vector3(0, -2, -10)
	s.tube([tree, tree + Vector3(1, 30, 0), tree + Vector3(-2, 90, 2), tree + Vector3(0, SKY + 4, 0)], 6.5, 4.0, WOOD, 14)
	Scenery.block_round(self, 6.0, 40.0, tree)
	s.commit(self)


func _house(s: Sculpt, at: Vector3, index: int) -> void:
	var turn := Basis(Vector3.UP, index * 1.3)
	solids.append(Vector3(at.x, at.z, 4.6))
	s.begin(at, rad_to_deg(index * 1.3))
	s.stuff = Sculpt.Stuff.STONE
	for wall: Array in [[Vector3(0, 1.5, -3), Vector3(7, 3.4, 0.6)], [Vector3(-3.3, 1.3, 0), Vector3(0.6, 3.0, 6)], [Vector3(3.3, 1.3, 0), Vector3(0.6, 3.0, 6)], [Vector3(-2.3, 1.5, 3), Vector3(2.4, 3.4, 0.6)], [Vector3(2.3, 1.5, 3), Vector3(2.4, 3.4, 0.6)]]:
		s.box(wall[1], wall[0], s.vary(STONE, 0.15))
		Scenery.block(self, wall[1], at + turn * (wall[0] as Vector3), index * 1.3)
	s.stuff = Sculpt.Stuff.SHINGLES
	for side: float in [-1.0, 1.0]:
		for row in 6:
			if (row + index) % 4 == 0 and side > 0.0:
				continue
			s.box(Vector3(4.6, 0.2, 1.15), Vector3(side * 1.9, 4.1, row * 1.1 - 2.8), s.vary(WOOD, 0.25), Vector3(0, 0, -side * 30))
	# Gables, a chimney, a door that stands open, and one lit window.
	s.stuff = Sculpt.Stuff.PLANKS
	for end: float in [-3.1, 3.1]:
		for flip: bool in [false, true]:
			var c: Array[Vector3] = [Vector3(-3.5, 3.1, end), Vector3(3.5, 3.1, end), Vector3(0, 5.0, end)]
			if flip:
				c.reverse()
			s.tri(c[0], c[1], c[2], WOOD)
	s.stuff = Sculpt.Stuff.STONE
	s.box(Vector3(1.1, 6.4, 1.1), Vector3(2.2, 3.0, -2.9), s.vary(STONE, 0.1))
	s.stuff = Sculpt.Stuff.WOOD
	s.box(Vector3(1.0, 2.2, 0.1), Vector3(-1.45, 1.1, 3.8), WOOD, Vector3(0, 74, 0))
	s.box(Vector3(2.3, 0.28, 0.75), Vector3(0, 2.4, 3.0), WOOD)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.1, 1.15, 0.12), Vector3(3.64, 1.7, side * 0.5), WOOD)
	s.box(Vector3(0.12, 0.12, 1.2), Vector3(3.64, 2.25, 0), WOOD)
	s.box(Vector3(0.12, 0.12, 1.2), Vector3(3.64, 1.15, 0), WOOD)
	_window(at + turn * Vector3(3.64, 1.7, 0), index * 1.3)
	s.end()
	Scenery.lamp(self, at + turn * Vector3(0, 2.0, 0.5), Color("ffb35a"), 2.5, 9.0, 0.4)


func _window(at: Vector3, turn: float) -> void:
	var pane := BoxMesh.new()
	pane.size = Vector3(0.05, 1.0, 0.95)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.9, 1.05, 0.38)
	var shown := _show_mesh(pane, glow)
	shown.position = at
	shown.rotation.y = turn


# ------------------------------------------------------------ stand-in figures

func _build_figures() -> void:
	queen_below = _queen(Transform3D(Basis.from_scale(Vector3.ONE * 20.0 / 15.3), Vector3(0, LAKE_FLOOR, -14)))
	# Her reflection, asleep: she hangs over the lake from the forest above, three times as big.
	queen_above = _queen(Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3.ONE * 3.0 * 20.0 / 15.3), Vector3(0, SKY - 12.0, -42)))
	queen_neck = queen_above.get_node("Neck")
	queen_neck.rotation.x = 0.5
	for part: GeometryInstance3D in queen_above.find_children("*", "GeometryInstance3D", true, false):
		part.layers |= ABOVE
	# A player-sized mark beside her foot: 1.8 m.
	var you := Sculpt.new(5)
	you.cyl(0.34, 0.2, 1.5, Vector3(-5, LAKE_FLOOR, 4), Color("2a2521"), 10)
	you.ball(Vector3.ONE * 0.2, Vector3(-5, LAKE_FLOOR + 1.6, 4), Color("2a2521"), 0.0, 2)
	you.commit(self)


## The queen, 15.3 m tall before scaling: robe, one bare foot, one raised hand, a face with nothing on it.
## Her head turns by itself, so it hangs on "Neck".
func _queen(at: Transform3D) -> Node3D:
	var whole := Node3D.new()
	add_child(whole)
	whole.transform = at
	_hang(QUEEN_BODY, whole)
	var neck := Node3D.new()
	neck.name = "Neck"
	neck.position = Vector3(0, 13.2, 0)
	whole.add_child(neck)
	_hang(QUEEN_HEAD, neck)
	# Bark that grew over her like armour: shoulders and waist.
	var s := Sculpt.new(21)
	s.stuff = Sculpt.Stuff.BARK
	for k in 30:
		var side := 1.0 if k % 2 == 0 else -1.0
		var i := k / 2
		var down := i / 15.0
		s.ball(Vector3(0.3 - down * 0.1, 0.07, 0.42 - down * 0.14), Vector3(side * (0.85 + down * 0.95), 12.5 - down * 1.1 + 0.06 * (i % 3), 0.34 * sin(i * 2.1)), s.vary(Color("33261d"), 0.25), 0.35, 2, Vector3(i * 31.0 - 40.0, i * 47.0, side * (-24.0 - down * 48.0)))
	for k in 26:
		var a := TAU * k / 26.0
		var out := Vector3(cos(a), 0, sin(a) * 0.82)
		var high := s.rng.randf_range(0.5, 1.5)
		s.tube([out * 0.84 + Vector3.UP * 8.7, out * 0.8 + Vector3.UP * (9.1 + high * 0.3), out * (0.86 + high * 0.1) + Vector3.UP * (9.2 + high)], 0.11, 0.015, s.vary(Color("33261d"), 0.25), 6)
	s.commit(whole)
	# The crown: thorn boughs that grow out of the back of her head and reach up.
	s = Sculpt.new(22)
	s.stuff = Sculpt.Stuff.BARK
	for thorn in 17:
		var turn := PI * (thorn / 16.0)
		var out := Vector3(cos(turn), 0, -0.35 - 0.3 * sin(turn))
		var high := 1.3 + 1.7 * sin(turn) + s.rng.randf_range(-0.35, 0.35)
		var root := Vector3(out.x * 0.62, 1.45 + 0.3 * sin(turn), out.z * 0.7)
		var bend := root + Vector3(out.x * 0.75, high * 0.42, out.z * 0.5)
		var tip := root + Vector3(out.x * (0.75 + high * 0.28), high, out.z * 0.35)
		s.tube([root, root.lerp(bend, 0.55) + Vector3(out.x * 0.16, 0, 0), bend, bend.lerp(tip, 0.55) + Vector3(out.x * 0.1, 0, 0), tip], 0.085, 0.01, s.vary(Color("2c211a"), 0.2), 7)
		for i in 5:
			var from := bend.lerp(tip, i / 5.0)
			var way := Vector3(s.rng.randf_range(-1, 1), s.rng.randf_range(0.1, 1), s.rng.randf_range(-0.7, 0.7)).normalized()
			s.tube([from, from + way * 0.2, from + way * s.rng.randf_range(0.3, 0.55) + Vector3.UP * 0.12], 0.032, 0.004, Color("2c211a"), 5)
	# Hair like wet roots, down over her back.
	for k in 46:
		var a := PI + PI * (k + 0.5) / 46.0
		var out := Vector3(cos(a), 0, sin(a) * 1.05)
		var long := s.rng.randf_range(3.2, 6.6)
		var sway := s.rng.randf_range(-0.25, 0.25)
		s.tube([Vector3(out.x * 0.35, 1.9, out.z * 0.3), Vector3(out.x * 0.74, 1.4, out.z * 0.76), Vector3(out.x * 0.78, 0.5, out.z * 0.84), Vector3(out.x * 1.0 + sway, -1.1, out.z * 1.25), Vector3(out.x * 1.05 + sway, 0.4 - long, out.z * 1.35 - 0.2)], 0.13, 0.02, s.vary(Color("15100e"), 0.3), 5)
	s.commit(neck)
	return whole


func _hang(mesh: Mesh, parent: Node3D) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	parent.add_child(shown)


# ------------------------------------------------------------ trees, below and above

## A few trees, each drawn many times.
func _tree_kinds() -> Array[ArrayMesh]:
	var kinds: Array[ArrayMesh] = []
	for tint in LEAF_TINTS:
		var s := Sculpt.new(50 + kinds.size())
		s.crown_contrast = true
		s.tree(TREES, Vector3.ZERO, 1.0, WOOD, tint, 1.15)
		kinds.append(s.mesh())
	return kinds


func _plant(kinds: Array[ArrayMesh], spots: Array[Transform3D], far: bool) -> void:
	for k in kinds.size():
		var mine: Array[Transform3D] = []
		for i in range(k, spots.size(), kinds.size()):
			mine.append(spots[i])
		var before := get_child_count()
		Scenery.scatter(self, kinds[k], mine, [], 150.0 if far else 48.0, 0.0 if far else 190.0)
		if far:
			for i in range(before, get_child_count()):
				(get_child(i) as GeometryInstance3D).layers |= ABOVE


## Every fork and room is open to the sky, or nobody could read the forest above (GM7).
func _in_clearing(x: float, z: float) -> bool:
	for id: String in places:
		var p: Dictionary = places[id]
		if p.kind != "cave" and Vector2(x - p.x, z - p.z).length() < p.radius + 15.0:
			return true
	return false


func _build_trees() -> void:
	var spots: Array[Transform3D] = []
	var tries := 0
	while spots.size() < 2300 and tries < 30000:
		tries += 1
		var x := rng.randf_range(-HALF + 4, HALF - 4)
		var z := rng.randf_range(-HALF + 4, HALF - 4)
		var away := edge_at(x, z)
		if away < 4.0 or _in_clearing(x, z) or Vector2(x, z).length() < 50.0 or Vector2(x, z).length() > 232.0:
			continue
		var tall := rng.randf_range(26.0, 44.0)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall * 0.8, tall, tall * 0.8)), Vector3(x, ground_at(x, z) - 0.6, z)))
		var cell := Vector2i(floori(x / 8.0), floori(z / 8.0))
		if not trunks.has(cell):
			trunks[cell] = PackedVector2Array()
		trunks[cell].append(Vector2(x, z))
	_plant(_tree_kinds(), spots, false)


## The forest above hangs over the same spots: the same hills, turned over, with bigger trees.
func _build_sky_forest() -> void:
	var s := Sculpt.new(9)
	var over := func(x: float, z: float) -> float: return SKY - ground_at(x * 0.5, z * 0.5) * 1.6 + 12.0 * sin(x * 0.03) * cos(z * 0.027)
	s.pen = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	s.ground(Rect2(-620, -620, 1240, 1240), 14.0, func(x: float, z: float) -> float: return -float(over.call(x, -z)), func(_x: float, _z: float) -> Color: return Color("3c3026"))
	s.pen = Transform3D.IDENTITY
	s.commit(self, 0.0, 1.8, false).layers |= ABOVE
	var spots: Array[Transform3D] = []
	while spots.size() < 1500:
		var x := rng.randf_range(-600, 600)
		var z := rng.randf_range(-600, 600)
		var middle := Vector2(x, z).length()
		if middle < 62.0 or middle > 600.0 or (middle < 225.0 and edge_at(x, z) < 1.0):
			continue
		var tall := rng.randf_range(26.0, 44.0) * SKY_SCALE
		var turn := Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, rng.randf() * TAU)
		spots.append(Transform3D(turn.scaled_local(Vector3(tall * 0.75, tall, tall * 0.75)), Vector3(x, float(over.call(x, z)) + 2.0, z)))
	_plant(_tree_kinds(), spots, true)
	# One lantern over every boss. It goes out when the boss dies.
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(4.0, 2.1, 0.7)
	for id: String in ["hart", "nessa", "orchard", "kiln"]:
		var ball := SphereMesh.new()
		ball.radius = 3.2
		ball.height = 9.0
		var lit := _show_mesh(ball, glow)
		lit.position = Vector3(places[id].x, SKY - 58.0, places[id].z)
		Scenery.halo(self, lit.position, Color("ffb04a"), 26.0, 0.9)
		lanterns[id] = [lit, get_child(-1)]


func _air() -> void:
	var world := Scenery.stage(self, Scenery.mood("runewick"))
	var air := world.environment
	air.volumetric_fog_enabled = false
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color("5b8580")
	air.fog_density = 0.0027
	air.fog_sky_affect = 1.0
	air.fog_aerial_perspective = 0.0
	air.fog_height_density = 0.0
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("5b8580")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("a9b8a4")
	air.ambient_light_energy = 0.85
	for light in find_children("*", "DirectionalLight3D", true, false):
		light.queue_free()
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffbf78")
	sun.light_energy = 2.3
	sun.light_specular = 0.15
	sun.rotation_degrees = Vector3(-24, -62, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	# Light from below, so the forest above isn't a black lid.
	bounce = DirectionalLight3D.new()
	bounce.light_color = Color("d98a4a")
	bounce.light_energy = 0.9
	bounce.light_specular = 0.0
	bounce.light_cull_mask = ABOVE
	bounce.rotation_degrees = Vector3(58, 30, 0)
	add_child(bounce)


# ------------------------------------------------------------ what lives here

## Fire runs over leaves: not in creeks or caves, and not up a bank (LF18).
func is_leafy(at: Vector3) -> bool:
	return edge_at(at.x, at.z) < 0.3 and not way_kind(at) in ["creek", "cave"] and not _in_water(at)


## Creeks run on through the places they cross.
func _in_water(at: Vector3) -> bool:
	for way: Dictionary in ways:
		if way.kind != "creek":
			continue
		for q: Array in _creek(way).points:
			if Vector2(at.x - q[0], at.z - q[1]).length() < 4.6:
				return true
	return false


## The kind of the place or way someone stands in.
func way_kind(at: Vector3) -> String:
	for id: String in places:
		if Vector2(at.x - places[id].x, at.z - places[id].z).length() < float(places[id].radius):
			return places[id].kind
	var best := 1e9
	var found := ""
	for w: Dictionary in ways:
		for q: Array in w.points:
			var far := Vector2(at.x - q[0], at.z - q[1]).length()
			if far < best:
				best = far
				found = w.kind
	return found


## The clearing someone stands in, or "" under a roof, with a boss, or at a quiet place (LF12, LF20).
func clearing_at(at: Vector3) -> String:
	for id: String in places:
		if Vector2(at.x - places[id].x, at.z - places[id].z).length() < float(places[id].radius):
			return "" if places[id].kind in ["cave", "boss", "start"] or StringName(id) in people.life.quiet_places else id
	return ""


func _bring_to_life() -> void:
	people.fill()
	wildlife = GlassmereWildlife.new(self)
	add_child(wildlife)
	wildlife.settle(people.posts)
	drop_watch = SkyDrop.new()
	drop_watch.life = people.life
	drop_watch.clearing_at = clearing_at
	add_child(drop_watch)
	awakening = GlassmereAwakening.new(self)
	add_child(awakening)
	fights = GlassmereFights.new(self)
	add_child(fights)


## The reflection on the lake bed gets up: from now on she is only in the sky.
func queen_wakes() -> void:
	var tw := create_tween()
	tw.tween_property(queen_below, "position:y", LAKE_FLOOR - 24.0, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queen_below.hide)
	var heart := GlassmereSpot.make(self, Vector3(4, LAKE_FLOOR, 2), "Look up (trial: the world turns over)", Color("cfe6e2"), func(p: Player) -> void: turn_over(p))
	heart.is_ready = func() -> bool: return awakening.looking <= 0.0 and flip == null


func turn_over(p: Player) -> void:
	if flip == null:
		flip = GlassmereFlip.new(self, p)
		stage.add_child(flip)


# ------------------------------------------------------------ walking, checking, pictures

func _add_player() -> void:
	WalkMap.make(self)
	_bring_to_life()
	var start := _arg("at") if places.has(_arg("at")) else "gate"
	var player := Player.new()
	player.name = "Player"
	stage.add_child(player)
	player.rescue_below = -90.0
	player.position = spot(start) + Vector3(3, 0.4, 3)
	if fights.bosses.has(start):
		player.position = fights.door(start)
		var to := spot(start) - player.position
		player.camera_yaw = atan2(-to.x, -to.z)
	player.respawn_point = player.position
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player)
	hud.run = fights
	falling = Leaves.new()
	falling.mode = 2
	player.add_child(falling)


func _check() -> void:
	var began := Time.get_ticks_msec()
	WalkMap.make(self)
	# The map is read in the background. Until then every answer is empty.
	while WalkMap.of(self).path(spot("gate"), spot("stones")).is_empty() and Time.get_ticks_msec() - began < 90000:
		await get_tree().physics_frame
	print("walk map in %.0f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	var failed := 0
	var goals: Dictionary[String, Vector3] = {"the Mere": Vector3(6, LAKE_FLOOR, 12)}
	for id: String in places:
		goals[places[id].name] = spot(id) + Vector3(2, 0, 2)
	for goal in goals:
		var way := WalkMap.of(self).path(spot("gate") + Vector3(2, 0, 2), goals[goal])
		var metres := 0.0
		for i in range(1, way.size()):
			metres += way[i].distance_to(way[i - 1])
		var there := not way.is_empty() and way[-1].distance_to(goals[goal]) < 2.5
		print("%s %s: %.0f m" % ["ok  " if there else "FAIL", goal, metres])
		failed += 0 if there else 1
	# Every single way must be walkable, and no longer than drawn: a shortcut over a bank would show here.
	for w: Dictionary in ways:
		if w.kind == "jetty":
			continue
		var pts: Array = w.points
		var middle: Array = pts[pts.size() / 2]
		var half_way := Vector3(middle[0], middle[2], middle[1])
		for end: String in [w.from, w.to]:
			var way := WalkMap.of(self).path(spot(end) + Vector3(2, 0, 2), half_way)
			var metres := 0.0
			for i in range(1, way.size()):
				metres += way[i].distance_to(way[i - 1])
			if way.is_empty() or way[-1].distance_to(half_way) > 2.5 or metres > float(w.length) * 0.5 + 12.0 or metres < float(w.length) * 0.5 - 22.0:
				print("FAIL %s to the middle of %s-%s: %.0f m, drawn %.0f" % [end, w.from, w.to, metres, float(w.length) * 0.5])
				failed += 1
	print("glassmere: %s" % ("ALL GOOD" if failed == 0 else "%d FAILED" % failed))
	get_tree().quit(mini(failed, 1))


## --shots=FILE: pictures of the living forest from a list of {name, at, look, wait, player} (--out is the
## folder). `player` puts a player there, so you see how enemies and animals take it.
## `moment` is a moment of a boss fight (fights.gd).
func _snap(file: String) -> void:
	WalkMap.make(self)
	_bring_to_life()
	if file == "where":
		for h in wildlife.herds:
			print("%s x%d %.0f %.0f%s" % [h.species, h.beasts.size(), h.home.x, h.home.z, " caught" if h.caught else ""])
		for p in people.packs:
			print("PACK %s x%d %.0f %.0f" % [p.pack_name, p.members().size(), p.global_position.x, p.global_position.z])
		for c in clusters.made:
			print("CLUSTER %s %.0f %.0f" % [c.kind, c.at.x, c.at.z])
		get_tree().quit()
		return
	var someone := _stand_in()
	var camera := Camera3D.new()
	camera.fov = 70.0
	camera.far = 1500.0
	add_child(camera)
	camera.make_current()
	for shot: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(file)):
		var at := Vector3(shot.at[0], shot.at[1], shot.at[2])
		var look := Vector3(shot.look[0], shot.look[1], shot.look[2])
		if shot.get("ground", true):
			at.y += ground_at(at.x, at.z)
			look.y += ground_at(look.x, look.z)
		camera.position = at
		camera.look_at(look)
		if shot.has("player"):
			someone.position = Vector3(shot.player[0], ground_at(shot.player[0], shot.player[1]) + 0.1, shot.player[1])
			someone.camera_yaw = atan2(-(look.x - at.x), -(look.z - at.z))
		if shot.has("moment"):
			fights.pose_for_picture(shot.moment)
		# Nothing is drawn while it waits, which is much faster. Needs --fixed-fps 60.
		RenderingServer.render_loop_enabled = false
		for i in int(shot.get("wait", 10)):
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_arg("out").path_join(shot.name + ".jpg"), 0.9)
		print("saved ", shot.name)
	get_tree().quit()


## Someone for the forest to react to: a real player nobody sees or steers, who can't die.
func _stand_in() -> Player:
	Game.debug_god_mode = true
	var someone := Player.new()
	someone.name = "Player"
	stage.add_child(someone)
	someone.rescue_below = -90.0
	someone.position = Vector3(0, 300, 0)
	someone.model.visible = false
	return someone


func _take_pictures(out: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 72.0
	camera.far = 1500.0
	add_child(camera)
	camera.make_current()
	var only := _arg("view")
	for shot: String in VIEWS:
		if only != "" and not shot.begins_with(only):
			continue
		var v: Array = VIEWS[shot]
		if v[0] is Vector3:
			camera.position = v[0]
			camera.look_at(v[1])
		else:
			for w: Dictionary in ways:
				if [w.from, w.to] in [[v[0], v[1]], [v[1], v[0]]]:
					var pts: Array = w.points
					var k := int(pts.size() * 0.42)
					camera.position = Vector3(pts[k][0], pts[k][2] + v[2], pts[k][1])
					var ahead: Array = pts[k + 4]
					camera.look_at(Vector3(ahead[0], ahead[2] + v[3], ahead[1]))
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join(shot + ".jpg"), 0.9)
		print("saved ", shot)
	get_tree().quit()

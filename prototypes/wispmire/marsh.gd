class_name Marsh
extends Node3D
## Wispmire as one foggy swamp you wade through: a rough version to walk in before it is built for real
## (specs/wispmire-hollow/layout.md). Everything comes from layout/wispmire.json, so a changed map is a changed swamp.
##
##   godot --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --four-spells --first-person
##
## Extra: --at=ring starts at a place (--at=hill: at the queen's door), --check (with --headless)
## tries every rule (marsh_check.gd), --out=DIR saves pictures.

const MAP := "res://specs/wispmire-hollow/layout/wispmire.json"
const BOSS_DATA := "res://data/dungeons/wispmire/bosses/%s.tres"
const STEP := 1.5
const SIDE := 301
const HALF := STEP * (SIDE - 1) * 0.5
## The middle of the map. It has to agree with LEFT and TOP in tools/wispmire_map.py.
const CENTER := Vector2(-120, 110)
const WATER := -0.35
## The bottom of the swamp: the water comes to your knees.
const BED := -0.78
const SWAMP_DEEP := Color(0.07, 0.08, 0.055)
const SWAMP_SHALLOW := Color(0.2, 0.21, 0.13)
const COURT_FLOOR := -2.6
const NUMBERS: MarshNumbers = preload("res://prototypes/wispmire/marsh_numbers.tres")
const PACKS := {
	"reeds": [&"will_o_wisp", &"bog_riser"], "hags": [&"bog_riser", &"bog_riser", &"bog_riser"], "lines": [&"bog_keener", &"peat_thrall"],
	"offer": [&"peat_thrall", &"peat_thrall", &"bog_keener"], "names": [&"hollow_courtier", &"changeling"],
	"elk": [&"thornknight", &"hollow_courtier"], "weir": [&"drowned_rower", &"blackpike"],
}
const EXTRAS: Array[StringName] = [&"peat_thrall", &"wisp_swarm", &"peat_thrall", &"bog_keener"]
## Water inside a boss's room: [room, middle, size]. The boss's rules and the ground both follow it.
const POOLS: Array[Array] = [["ring", Vector2(-15, 0), Vector2(9, 15)], ["king", Vector2(-3, 2), Vector2(25, 21)]]
## Every third thing that hides has a pale light over it, to draw you in.
const LURE_EVERY := 3

var places: Dictionary = {}
## Tangles of roots you can't pass: [x, z, radius].
var tangles: Array = []
## Where something hides: [what, x, z].
var lurkers: Array = []
## Enemies you can see: groups that stand about, and bands that wade from place to place (OM9).
var groups: Array = []
var patrols: Array = []
var heights := PackedFloat32Array()
## How far each grid point is outside the swamp. Below 0 you can wade there.
var edge := PackedFloat32Array()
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
## The pack that hides at each of `lurkers`, and the pale light over it, if it has one.
var hidden: Array[Pack] = []
var false_lights: Dictionary[Pack, BogWisp] = {}
## Vows that still hold: one for each living boss. Each makes the queen stronger.
var vows: int = 4
var _queen_health: float = 0.0


func _ready() -> void:
	rng.seed = 2207
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	places = map.places
	tangles = map.tangles
	lurkers = map.lurkers
	groups = map.groups
	patrols = map.patrols
	places["court"] = {"name": "The Court Under the Hill", "x": 0, "z": 0, "y": COURT_FLOOR, "radius": float(map.court), "kind": "court"}
	Game.use_scaling(load("res://data/dungeons/wispmire/dungeon.tres"))
	_shape_ground(map.shore)
	_build_ground()
	var full := not "--check" in OS.get_cmdline_user_args()
	var world := Scenery.stage(self, Scenery.mood("wispmire_open"))
	bog = OpenBog.new()
	bog.name = "Bog"
	bog.marsh = self
	bog.default_fog = BogRules.Fog.LIGHT
	add_child(bog)
	hill = HollowHill.new()
	add_child(hill)
	MarshDressing.new(self).dress(full)
	_place_lamps()
	_place_soaking()
	_place_bosses()
	WalkMap.make(self)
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

func _shape_ground(shore: Array) -> void:
	var count := SIDE * SIDE
	heights.resize(count)
	edge.resize(count)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.05
	for i in count:
		var at := _cell(i)
		edge[i] = float(shore[i]) * 0.1
		# A bed of mud with soft holes in it, then a steep bank nobody climbs.
		var mud := BED + noise.get_noise_2d(at.x, at.y) * 0.16
		heights[i] = mud + smoothstep(-1.5, 1.5, edge[i]) * 1.1 + smoothstep(1.0, 4.5, edge[i]) * 5.5
	for id: String in places:
		if places[id].kind in ["door", "court"]:
			continue
		var r := float(places[id].radius)
		for i in count:
			var d := _cell(i).distance_to(Vector2(places[id].x, places[id].z)) - r
			# The village's piles stand in the water, so its edge drops off sooner.
			var slope := 2.4 if id == "crannog" else 5.0
			if d < slope:
				heights[i] = lerpf(float(places[id].y), heights[i], smoothstep(0.0, slope, d))
	for pool in POOLS:
		var middle := Vector2(spot(pool[0]).x, spot(pool[0]).z) + Vector2(pool[1].x, pool[1].y)
		for i in count:
			# Round at the corners, so it reads as a pool and not as a bath.
			var q := (_cell(i) - middle) / Vector2(pool[2].x, pool[2].y) * 2.0
			var far := pow(pow(absf(q.x), 3.0) + pow(absf(q.y), 3.0), 1.0 / 3.0)
			if far < 1.25:
				heights[i] = lerpf(BED, heights[i], smoothstep(0.8, 1.15, far))
	for i in count:
		var at := _cell(i)
		if at.length() < 66.0:
			heights[i] = _hill_ground(at, heights[i])


## The foot of the hill is dry land. Four cuts lead through it, over a sill, down to the court.
func _hill_ground(at: Vector2, out: float) -> float:
	var r := at.length()
	var foot := 1.1 if r > 43.0 else COURT_FLOOR
	var land := lerpf(foot, out, smoothstep(56.0, 64.0, r))
	var off := minf(absf(at.x), absf(at.y))
	var sill := -0.1
	var way := lerpf(COURT_FLOOR, sill, clampf((r - 47.0) / 10.0, 0.0, 1.0)) if r < 58.0 else lerpf(sill, out, clampf((r - 58.0) / 5.0, 0.0, 1.0))
	return lerpf(way, land, smoothstep(3.2, 5.0, off)) if r > 27.0 else COURT_FLOOR


func _cell(i: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2((i % SIDE) * STEP - HALF, (i / SIDE) * STEP - HALF) + CENTER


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


func is_wet(x: float, z: float) -> bool:
	return ground_at(x, z) < WATER - 0.08 and Vector2(x, z).length() > 57.0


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
	if off > 0.5:
		return c.lerp(WispmireScenery.MOSS.darkened(0.3), 0.5)
	# Black mud under the water, moss where it is dry.
	return WispmireScenery.PEAT_WET.darkened(0.15).lerp(c.lerp(WispmireScenery.MOSS, 0.25 + 0.5 * Scenery.blotch(z, x, 5.5)).darkened(0.42), smoothstep(WATER - 0.15, WATER + 0.3, ground_at(x, z)))


## One sheet of still water, only where the ground lies under it.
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
			for c: Vector2 in [Vector2(0, 0), Vector2(TILE, 0), Vector2(0, TILE), Vector2(TILE, TILE), Vector2(1.5, 1.5)]:
				wet = wet or ground_at(x + c.x, z + c.y) < WATER
			if not wet:
				continue
			for c: Vector2 in [Vector2(0, 0), Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, 0), Vector2(TILE, TILE), Vector2(0, TILE)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x + c.x, 0, z + c.y))
	_water_sheet(st.commit(), HALF)


func _water_sheet(mesh: Mesh, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := Scenery.water_material(Vector2.ONE * size * 4.0, SWAMP_DEEP, SWAMP_SHALLOW, 0.0, 0.8, 0.3)
	m.set_shader_parameter("shoreline", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position.y = WATER
	return mi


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
	vows -= 1
	_weigh_queen()
	Game.announce("Nothing holds the queen up now but herself." if vows == 0 else "A vow breaks. The queen under the hill weakens. %d still hold." % vows, WispmireScenery.FAE)


## Every boss still alive lends the queen health (OM8). She can be fought with all four standing.
func _weigh_queen() -> void:
	if queen == null or queen.is_engaged or queen.is_dead:
		return
	queen.max_health = _queen_health * (1.0 + NUMBERS.vow_health * vows)
	queen.health = queen.max_health


## The whole swamp is water to stand in. What lies dry is above its surface.
func _place_soaking() -> void:
	WaterZone.place(self, Vector3(CENTER.x, WATER, CENTER.y), Vector3(HALF * 2, 0, HALF * 2), 0.0).depth = 1.2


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
	for pool in POOLS:
		_tag(BogRules.Ground.POOL, spot(pool[0]) + Vector3(pool[1].x, 0, pool[1].y), pool[2] - Vector2.ONE)
	var lanthorn := Lanthorn.new()
	for i: int in [0, 2, 4, 6]:
		lanthorn.lamps.append(_clear(ring + ring_stone(i)))
	lanthorn.stone_half = Rect2(ring.x, ring.z - 17, 18, 34)
	_boss(lanthorn, "lanthorn", "ring", ring)
	bosses["ring"] = lanthorn

	var king := spot("king")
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
	_queen_health = queen.max_health
	_weigh_queen()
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
	for g: Dictionary in groups:
		var who: Array[StringName] = []
		who.assign(g.who)
		packs.append(Pack.place(self, "Wanderers", Vector3(g.x, ground_at(g.x, g.z) + 0.2, g.z), who, EXTRAS, Vector3.RIGHT, 2.4))
	for band: Dictionary in patrols:
		var who: Array[StringName] = []
		who.assign(band.who)
		var way: Array[Vector3] = []
		for p: Array in band.way:
			way.append(Vector3(p[0], BED + 0.25, p[1]))
		packs.append(Pack.place_patrol(self, band.name, way, who))
	for l: Array in lurkers:
		hidden.append(Pack.place(self, "Something under the water", Vector3(l[1], ground_at(l[1], l[2]) + 0.1, l[2]), [StringName(l[0])] as Array[StringName]))
	# One patrol wades round the hill.
	var round_trip: Array[Vector3] = []
	for i in 24:
		var a := TAU * i / 24
		round_trip.append(Vector3(cos(a) * 69.0, BED + 0.2, sin(a) * 69.0))
	packs.append(Pack.place_patrol(self, "The Queen's Watch", round_trip, [&"thornknight", &"will_o_wisp"]))


## Pale lights over some of the places where something hides. They go out when it is dead.
func _place_false_lights() -> void:
	for i in range(0, hidden.size(), LURE_EVERY):
		var wisp := BogWisp.lure(self, hidden[i].position)
		MarshLamp.glow(wisp, Vector3(0, 1.6, 0), WispmireScenery.WISP, 4.0)
		false_lights[hidden[i]] = wisp
		hidden[i].cleared.connect(func(pack: Pack) -> void: false_lights[pack].queue_free())


# ------------------------------------------------------------ the player

func _add_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.rescue_below = -30.0
	var start := _arg("at")
	if start in ["hill", "court"]:
		start = "south"
	if not places.has(start):
		start = "landing"
	var at := stand(start)
	if places[start].kind == "boss":
		at = _beside(start)
	player.global_position = Vector3(at.x, ground_at(at.x, at.z) + 0.4, at.z)
	var to := (spot(start) if places[start].kind == "boss" else Vector3.ZERO) - player.global_position
	player.camera_yaw = atan2(-to.x, -to.z)
	player.respawn_point = player.global_position
	lamps["landing"].burn()
	player.respawn_point = player.global_position
	HollowSpells.attach(player)
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)


## Just outside a boss's room, where it is open.
func _beside(id: String) -> Vector3:
	var best := spot(id)
	for i in 24:
		var at := spot(id) + Vector3(float(places[id].radius) + 4.0, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
		if edge_at(at.x, at.z) < edge_at(best.x, best.z) - 1.0 and tangles.all(func(t: Array) -> bool: return Vector2(t[0] - at.x, t[1] - at.z).length() > float(t[2]) + 1.5):
			best = at
	return best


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


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if player.is_dead:
		_wake_up(delta)
		return
	hill.set_broken(bog.fog_lifted)

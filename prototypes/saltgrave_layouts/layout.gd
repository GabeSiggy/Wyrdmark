extends Node3D
## Three rough shapes for a bigger Saltgrave, to walk and fly through before one is chosen.
##   godot --path . res://prototypes/saltgrave_layouts/layout.tscn -- --layout=well
## Layouts: `well` (The Long Fall), `city` (The Sunken City), `both` (Down Through the City), and
## three mixes of the last two (layout_mixes.gd): `under`, `crooked`, `tide` (add --tide=high).
## `mega` joins all three into one long dungeon (specs/salt-court); --flood lets the sea in.
## Extra: --marks shows the routes, --walk sends the player along every route and measures it,
## --chase lets a real enemy find its own way from the end of every route to the start.
## Enemies are grey figures that only show size and place. Prototype only, not part of the game.

const O := Vector3.ZERO
const GOLD := Color(1.0, 0.5, 0.08)
const CYAN := Color(0.1, 0.65, 1.0)
const BRANNOC := Color(1.0, 0.5, 0.25)
const MORRIGH := Color(0.8, 0.45, 1.0)
const CORRAN := Color(0.45, 0.8, 1.0)
## Every landing of a well is this much lower than the one before, a quarter turn further.
const DROP := 4.5
const LANDING := 28.0
## Heights in the city.
const WALL := 2.0
const STREET := -14.0
const MARKET := -6.0
const CHOIR := -8.0
const BELLS := -4.0
const ISLAND := -10.0
const RIM := 114.0
## The mega dungeon's city is this much wider all round (layout LY6), so its alleys have room to lose you.
const GROW := 42.0
## The gap in the sea wall behind Brannoc's harbour, in degrees round the ring.
const GAP := Vector2(174.0, 186.0)

var id: String = "both"
## The sea wall's inner edge, and how far it and everything outside it moved out.
var rim := RIM
var grown := 0.0
## The real dungeon (scripts/levels/salt_court.gd) builds on this shape and puts its own bosses and packs in.
var playable: bool = false
var kit: LayoutKit
var mixes: LayoutMixes
var high_tide: bool = false
var has_drains: bool = false
var has_alleys: bool = false
var has_roofs: bool = false
## The flood: the water's height and when it starts to rise (seconds).
var flooding: bool = false
var _sea: Node3D
var _clock: float = 0.0
var player: Player
## Ways through: {name, main, points}. The walker, the marks and the maps all read these.
var routes: Array[Dictionary] = []
## Places with a name: {name, at}.
var spots: Array[Dictionary] = []
var packs: int = 0
var _env: Environment
var _sun: DirectionalLight3D
var _moods: Array = []
var _last_mood: float = -9.0


func _ready() -> void:
	var marks := false
	var walk := false
	var chase := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--layout="):
			id = a.trim_prefix("--layout=")
		marks = marks or a == "--marks"
		walk = walk or a == "--walk"
		chase = chase or a == "--chase"
		high_tide = high_tide or a == "--tide=high"
		flooding = flooding or a == "--flood"
	has_drains = id in ["under", "mega"]
	has_alleys = id in ["crooked", "mega"]
	has_roofs = id in ["tide", "mega"]
	if id == "mega":
		grown = GROW
		rim = RIM + GROW
	kit = LayoutKit.new(self)
	kit.real = playable
	mixes = LayoutMixes.new(kit)
	mixes.grown = grown
	var we := Scenery.stage(kit.root, Scenery.mood("saltgrave_cove"))
	_env = we.environment
	_sun = kit.root.get_node("Sun")
	match id:
		"well":
			_long_fall()
		"city":
			_city(false)
		_:
			_city(true)
	for i in range(1, _moods.size()):
		var deep := (_moods[i][1] as SceneryMood).duplicate() as SceneryMood
		deep.ambient_energy *= 1.0 + 0.45 * i
		deep.exposure *= 1.0 + 0.12 * i
		deep.sun_energy *= 1.0 + 0.3 * i
		deep.fog_density *= 0.6
		_moods[i][1] = deep
	var high := Scenery.mood("saltgrave_cove").duplicate() as SceneryMood
	high.fog_density *= 0.22
	high.haze *= 0.3
	_moods.push_front([26.0, high])
	_far_land()
	kit.commit()
	_mark_routes(marks)
	if playable:
		_start_play()
		if walk:
			_walk_all()
		return
	player = Player.new()
	player.name = "Player"
	player.rescue_below = -80.0
	add_child(player)
	Net.setup_level(self, player, [routes[0]["points"][0] + Vector3(0, 0.3, 0)] as Array[Vector3])
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)
	if walk:
		_walk_all()
	if chase:
		_chase_all()


## Bosses, enemies and the player, in the real dungeon.
func _start_play() -> void:
	pass


func _process(delta: float) -> void:
	if _sea != null and flooding and not playable:
		_clock += delta
		_sea.position.y = lerpf(STREET - 0.6, LayoutMixes.HIGH_WATER, clampf((_clock - 1.0) / 6.0, 0.0, 1.0))
	var cam := get_viewport().get_camera_3d()
	if cam == null or _moods.is_empty():
		return
	# The light goes from sunset to deep blue on the way down.
	var y := cam.global_position.y
	var i := 0
	while i < _moods.size() - 2 and y < _moods[i + 1][0]:
		i += 1
	var t := clampf(inverse_lerp(_moods[i][0], _moods[i + 1][0], y), 0.0, 1.0)
	if absf(i + t - _last_mood) < 0.02:
		return
	_last_mood = i + t
	var m := SceneryMood.blend(_moods[i][1], _moods[i + 1][1], t)
	Scenery.apply_air(_env, m)
	Scenery.apply_sky(_env.sky.sky_material, m)
	_sun.light_color = m.sun_color
	_sun.light_energy = m.sun_energy


# ------------------------------------------------------------ notes for maps and tests

func _spot(title: String, at: Vector3) -> void:
	spots.append({"name": title, "at": at})


func _route(title: String, main: bool, points: Array[Vector3]) -> void:
	routes.append({"name": title, "main": main, "points": points})


func _pack(at: Vector3, count: int = 3) -> void:
	packs += 1
	kit.pack(at, count)


func _mark_routes(shown: bool) -> void:
	var s := Sculpt.new(5)
	s.layer = Sculpt.Layer.GLOW
	for r in routes:
		var pts: Array[Vector3] = r["points"]
		var left := 0.0
		for i in pts.size() - 1:
			var d := pts[i].distance_to(pts[i + 1])
			while left < d:
				s.ball(Vector3.ONE * (0.42 if r["main"] else 0.3), pts[i].lerp(pts[i + 1], left / d) + Vector3(0, 0.7, 0), GOLD if r["main"] else CYAN, 0.0, 1)
				left += 3.2
			left -= d
	var mi := s.commit(kit.root, 0.0, 0.9, false)
	mi.visible = shown
	mi.add_to_group(&"route_marks")


# ------------------------------------------------------------ the arrival beach (all three)

## The cove as it is today, facing the sea wall: towers in the west sea, the bell in the east.
func _beach(z0: float, z1: float) -> void:
	var s := kit.s
	if id == "mega":
		# Round the hole where the old drain comes up.
		for p: Array in [[-8.5, 149, 23, 46], [15.5, 149, 9, 46], [7, 136.5, 8, 21], [7, 166, 8, 12]]:
			kit.deck(Vector3(p[0], 0, p[1] + grown), Vector2(p[2], p[3]), 0.0, 3.0, LayoutKit.SAND)
	else:
		kit.deck(Vector3(0, 0.0, (z0 + z1) * 0.5), Vector2(40, z1 - z0), 0.0, 3.0, LayoutKit.SAND)
	for t: Array in [[-46, 6, 26, 3.4], [-60, -14, 34, 3.8], [-38, -24, 15, 3.2], [76, -4, 24, 3.4]]:
		CourtProps.round_tower(s, Vector3(t[0], -1, (z0 + z1) * 0.5 + t[1]), t[2], t[3], LayoutKit.LAMP, Vector2.ZERO, t[2] < 20)
	for i in 3:
		CourtProps.court_arch(s, Vector3(-26, -0.5, z1 - 10.0 - i * 14.0), 90, 6.5, i != 1)
	_bell(Vector3(14, 1.2, z1 - 18.0), Vector3(-1.72, -1.75, 0), 1.4)
	for i in 9:
		CourtProps.coral(s, Vector3(s.rng.randf_range(-20, -15), 0, s.rng.randf_range(z0 + 4, z1 - 4)), s.rng.randf_range(0.6, 1.3), Color(0.5, 0.16, 0.17) if i % 2 == 0 else Color(0.4, 0.26, 0.45))
	Props.rocks(s, Vector3(19, 0, z0 + 8), 1.6, 5)
	Props.rocks(s, Vector3(-18, 0, z0 + 6), 1.4, 5)
	_beach_edge(z0, z1)
	_spot("Wreckers' Cove", Vector3(0, 0, (z0 + z1) * 0.5))


## Unseen walls round the beach.
func _beach_edge(z0: float, z1: float) -> void:
	for side: float in [-1.0, 1.0]:
		Scenery.block(kit.root, Vector3(1, 4, z1 - z0), Vector3(side * 20.5, 2, (z0 + z1) * 0.5))
	Scenery.block(kit.root, Vector3(40, 4, 1), Vector3(0, 2, z1 + 0.5))


## ChatGPT's bronze bell, by its middle.
func _bell(at: Vector3, turn: Vector3, size: float) -> void:
	var both := SaltgraveScenery.LANDMARKS.instantiate() as Node3D
	var bell := both.get_node("Bell") as Node3D
	bell.owner = null
	both.remove_child(bell)
	both.free()
	bell.rotation = turn
	bell.scale = Vector3.ONE * size
	bell.position = at - bell.basis.y * 1.9
	kit.root.add_child(bell)


func _far_land() -> void:
	var o := Sculpt.new(51)
	o.floor_dark = 0.0
	Scenery.mountains(o, Vector3(0, 0, -60), 560.0, 120.0, 26, Color(0.2, 0.24, 0.31), Color(0.62, 0.68, 0.78), 150.0, 400.0, Color(0.27, 0.32, 0.3))
	o.commit(kit.root)


# ------------------------------------------------------------ the well

static func _turn(k: float) -> float:
	return 90.0 + 90.0 * k


## A stair winding down a great shaft: a landing every quarter turn. `missing` flights have fallen in.
func _well(r0: float, r1: float, top: float, count: int, missing: Array[int], doors: Array[int]) -> void:
	for k in count + 1:
		var y := top - DROP * k
		var mid := _turn(k)
		if k > 0:
			kit.ring(O, r0, r1, mid - LANDING, mid + LANDING, y, y, 1.2)
			_landing_props(r0, r1, mid, y, k)
			kit.ring_rail(O, r0 + 0.3, mid - LANDING, mid - 9.0, y, y)
			kit.ring_rail(O, r0 + 0.3, mid + 9.0, mid + LANDING, y, y)
		if k in missing:
			for i in 6:
				var a := mid + LANDING + 5.0 * i
				Props.boulder(kit.s, LayoutKit.on_ring(O, r1 - 1.0, a, y - i * 0.7), Vector3(1.6, 1.0, 1.4), i * 50.0)
			continue
		kit.ring(O, r0, r1, mid + LANDING, mid + 90.0 - LANDING, y, y - DROP, 1.2)
		kit.ring_rail(O, r0 + 0.3, mid + LANDING, mid + 90.0 - LANDING, y, y - DROP)
	var low := top - DROP * (count + 1)
	kit.disc(Vector3(0, low, 0), r1 + 0.5, 1.5)
	# The shaft wall, with doorways to the rooms behind it.
	for i in 30:
		var a0 := i * 12.0
		var rows := count + 1
		for k in rows:
			var bottom := low + k * DROP
			var open := false
			for d in doors:
				var dy := top - DROP * d
				if absf(wrapf(a0 + 6.0 - _turn(d), -180.0, 180.0)) < 7.0 and bottom > dy - 0.5 and bottom < dy + 0.5:
					open = true
			if not open:
				kit.ring_wall(O, r1, a0, a0 + 12.0, bottom, bottom + DROP, true, DROP)
	for d in doors:
		if not has_drains:
			_side_room(d, r1, top - DROP * d)


func _landing_props(r0: float, r1: float, mid: float, y: float, k: int) -> void:
	var s := kit.s
	kit.lamp(LayoutKit.on_ring(O, r1 - 1.0, mid - 20.0, y))
	kit.lamp(LayoutKit.on_ring(O, r0 + 1.4, mid + 25.0, y), LayoutKit.LAMP, 3.0, 15.0)
	# Vow marks glow on the wall behind.
	s.begin(LayoutKit.on_ring(O, r1 - 0.35, mid, y + 2.4), -90.0 - mid)
	s.layer = Sculpt.Layer.GLOW
	VowMarks.row(s, k * 3, 5, Vector3.ZERO, 1.1, 1.8, LayoutKit.LAMP if k % 2 == 0 else Color(0.7, 0.45, 1.0))
	s.layer = Sculpt.Layer.SOLID
	s.end()
	if k % 2 == 0:
		CourtProps.coral(s, LayoutKit.on_ring(O, r1 - 1.2, mid + 21.0, y), 1.1, Color(0.4, 0.26, 0.45))
	Props.urn(s, LayoutKit.on_ring(O, r1 - 1.0, mid + 15.0, y), 1.1)
	for i in 3:
		var a := mid - 24.0 + i * 24.0
		Props.hanging(s, LayoutKit.on_ring(O, r0 - 0.05, a, y - 0.4), 3.5, 7, 0.9, LayoutKit.WEED)
	# Ribs under the landing, so it looks carried.
	for i in 3:
		var a := mid - 20.0 + i * 20.0
		var p := LayoutKit.on_ring(O, r1 - 0.5, a, y - 4.4)
		var q := LayoutKit.on_ring(O, r0 + 1.0, a, y - 1.3)
		s.tube([p, p.lerp(q, 0.5) - Vector3(0, 0.9, 0), q], 0.7, 0.35, LayoutKit.STONE, 6)


## A crypt behind the shaft wall: a doorway, a room, something worth the detour.
func _side_room(k: int, r1: float, y: float) -> void:
	var a := _turn(k)
	var out := LayoutKit.on_ring(O, 1.0, a, 0.0)
	var side := out.cross(Vector3.UP)
	var mid := out * (r1 + 11.0) + Vector3(0, y, 0)
	kit.deck(mid, Vector2(16, 22), 90.0 - a, 1.0)
	var c := func(x: float, z: float) -> Vector3: return mid + side * x + out * z
	kit.wall(c.call(-8.0, -9.5), c.call(-8.0, 11.0), 6.0, 1.0)
	kit.wall(c.call(8.0, -9.5), c.call(8.0, 11.0), 6.0, 1.0)
	kit.wall(c.call(-8.0, 11.0), c.call(8.0, 11.0), 6.0, 1.0)
	kit.deck(mid + Vector3(0, 7.0, 0), Vector2(18, 23), 90.0 - a, 1.0)
	for x: float in [-6.0, 6.0]:
		Props.pillar(kit.s, c.call(x, -3.0), 6.0, 0.5)
		Props.pillar(kit.s, c.call(x, 5.0), 6.0, 0.5)
	Props.sarcophagus(kit.s, c.call(0.0, 7.0), 90.0 - a, LayoutKit.STONE, LayoutKit.LAMP)
	kit.lamp(c.call(-4.0, 8.5), Color(0.8, 0.5, 1.0))
	_pack(c.call(0.0, 1.0), 3)


## The middle of the walkway from landing k0 to k1.
func _spiral(r: float, top: float, k0: float, k1: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := _turn(k0)
	while a <= _turn(k1) + 0.1:
		var along := (a - 90.0) / 90.0
		var k := floorf(along + 0.0001)
		var part := (along - k) * 90.0
		var y := top - DROP * (k + clampf((part - LANDING) / (90.0 - 2.0 * LANDING), 0.0, 1.0))
		out.append(LayoutKit.on_ring(O, r, a, y))
		a += 7.5
	return out


# ------------------------------------------------------------ A: The Long Fall

func _long_fall() -> void:
	_moods = [[4.0, Scenery.mood("saltgrave_cove")], [-14.0, Scenery.mood("saltgrave_stair")], [-34.0, Scenery.mood("saltgrave_hall")], [-56.0, Scenery.mood("saltgrave_tomb")]]
	var s := kit.s
	kit.sea_round(Vector3(0, -0.9, 0), 47.0, 620.0)
	_beach(92.0, 146.0)
	_pack(Vector3(-5, 0, 126))
	_pack(Vector3(6, 0, 106))
	# Brannoc's yard, then the rim of the drowned tower.
	kit.disc(Vector3(0, 0, 66), 23.0, 3.0, LayoutKit.SAND)
	kit.deck(Vector3(0, 0.01, 90), Vector2(16, 8), 0, 3.0, LayoutKit.SAND)
	kit.boss(Vector3(0, 0, 64), 19.0, 5.5, BRANNOC)
	_spot("Brannoc", Vector3(0, 0, 64))
	kit.ring(O, 36.0, 47.0, 0, 360, 0, 0, 3.0)
	kit.ring_wall(O, 47.0, 0, 360, -4, 0, false, 4.0)
	kit.ring_rail(O, 36.5, 100, 440, 0, 0)
	kit.ring_rail(O, 46.4, 114, 426, 0, 0)
	for a: float in [150.0, 205.0, 250.0, 300.0, 345.0, 25.0]:
		CourtProps.round_tower(s, LayoutKit.on_ring(O, 56.0, a, -2), 16.0 + fmod(a, 7.0) * 2.2, 3.4, LayoutKit.LAMP, Vector2.ZERO, int(a) % 2 == 0)
	for a: float in [165.0, 195.0, 225.0, 270.0, 315.0, 350.0, 20.0]:
		kit.arch(LayoutKit.on_ring(O, 41.5, a, 0), -a, 5.0, 4.0)
	_pack(LayoutKit.on_ring(O, 41.5, 180, 0))
	_pack(LayoutKit.on_ring(O, 41.5, 330, 0))
	_spot("The Rim", LayoutKit.on_ring(O, 41.5, 235, 0))
	# Landing 0 sits level with the rim; the stair starts there.
	kit.ring(O, 24.0, 36.0, 62, 118, 0, 0, 1.2)
	kit.ring_rail(O, 24.3, 62, 118, 0, 0)
	_well(24.0, 36.0, 0.0, 12, [6] as Array[int], [3, 9] as Array[int])
	# Two fallen spans cut straight across the shaft.
	_span(24.6, 0.0, 1)
	_span(24.6, 0.0, 8)
	# Morrigh's larder hangs in the middle; the stair is broken there, so everyone meets her.
	var y := -DROP * 6.0
	kit.disc(Vector3(0, y, 0), 17.0, 2.6)
	kit.stairs(Vector3(0, y, -24.6), Vector3(0, y - 0.001, -16.0), 6.0)
	kit.stairs(Vector3(16.0, y, 0), Vector3(24.8, y - DROP, 0), 6.0)
	for a: float in [45.0, 135.0, 225.0, 315.0]:
		Props.chain(s, LayoutKit.on_ring(O, 16.0, a, y), LayoutKit.on_ring(O, 35.5, a, y + 17.0), 1.5)
	kit.boss(Vector3(0, y, 0), 15.5, 3.4, MORRIGH)
	for i in 8:
		Props.standing_stone(s, LayoutKit.on_ring(O, 16.0, 22.5 + i * 45.0, y), 3.0, 0.8, LayoutKit.STONE)
	_spot("Morrigh's Hanging Larder", Vector3(0, y, 0))
	for k: int in [1, 2, 4, 5, 8, 10, 11]:
		_pack(LayoutKit.on_ring(O, 30, _turn(k) + 4.0, -DROP * k))
	kit.foe(Vector3(-7, -DROP * 1.65, 0))
	kit.foe(Vector3(0, -DROP * 8.9, 1))
	# The bottom of the sea.
	var low := -DROP * 13.0
	kit.sea_round(Vector3(0, low + 0.25, 0), 0.0, 24.5, 0.6)
	kit.boss(Vector3(0, low + 0.3, 0), 23.0, 4.6, CORRAN)
	_throne(Vector3(0, low, -27.0))
	_spot("Corran, the bottom", Vector3(0, low, 0))
	_spot("Crypt", LayoutKit.on_ring(O, 47, _turn(3), -DROP * 3))
	_spot("Crypt", LayoutKit.on_ring(O, 47, _turn(9), -DROP * 9))
	for a: float in [30.0, 158.0, 262.0]:
		kit.waterfall(LayoutKit.on_ring(O, 36.0, a, 0.1), 7.0, 58.0, -LayoutKit.on_ring(O, 1.0, a, 0))
	var main: Array[Vector3] = [Vector3(0, 0, 140), Vector3(0, 0, 90), Vector3(6, 0, 66), Vector3(0, 0, 44), Vector3(0, 0, 30)]
	main.append_array(_spiral(30.0, 0.0, 0.0, 6.0))
	main.append_array([Vector3(0, y, -20), Vector3(0, y, -8), Vector3(8, y, -4), Vector3(16, y, 0), Vector3(25, y - DROP, 0)] as Array[Vector3])
	main.append_array(_spiral(30.0, 0.0, 7.0, 13.0))
	main.append(Vector3(0, low, 8))
	_route("Down the stair", true, main)
	_route("First fallen span", false, [Vector3(-30, -DROP, 0), Vector3(-24, -DROP, 0), Vector3(24, -DROP * 3, 0), Vector3(30, -DROP * 3, 0)] as Array[Vector3])
	_route("Second fallen span", false, [Vector3(0, -DROP * 8, 30), Vector3(0, -DROP * 8, 24), Vector3(0, -DROP * 10, -24), Vector3(0, -DROP * 10, -30)] as Array[Vector3])
	var rim: Array[Vector3] = [Vector3(0, 0, 41)]
	for i in 24:
		rim.append(LayoutKit.on_ring(O, 41.5, 90 + (i + 1) * 15.0, 0))
	_route("Round the rim", false, rim)
	_route("First crypt", false, [Vector3(30, -DROP * 3, 0), Vector3(48, -DROP * 3, 3)] as Array[Vector3])
	_route("Second crypt", false, [LayoutKit.on_ring(O, 30, _turn(9), -DROP * 9), LayoutKit.on_ring(O, 48, _turn(9), -DROP * 9) + Vector3(0, 0, 3)] as Array[Vector3])


## A fallen pillar across the shaft from landing k to landing k + 2: shorter, narrow, no rail.
func _span(r: float, top: float, k: int) -> void:
	var a := LayoutKit.on_ring(O, r, _turn(k), top - DROP * k)
	var b := LayoutKit.on_ring(O, r, _turn(k + 2), top - DROP * (k + 2))
	kit.stairs(a, b, 3.2, 1.4, LayoutKit.PAVE)
	Props.hanging(kit.s, a.lerp(b, 0.4) - Vector3(0, 1, 0), 4.0, 14, 1.6, LayoutKit.WEED)
	Props.hanging(kit.s, a.lerp(b, 0.7) - Vector3(0, 1, 0), 3.0, 14, 1.6, LayoutKit.WEED)


func _throne(at: Vector3) -> void:
	var s := kit.s
	s.begin(at)
	s.box(Vector3(7, 0.6, 4), Vector3(0, 0.3, 0), LayoutKit.STONE)
	s.box(Vector3(3.4, 6.5, 1.0), Vector3(0, 3.4, -1.2), LayoutKit.STONE.lightened(0.05), Vector3.ZERO, Vector2(0.55, 0.8))
	s.box(Vector3(3.0, 1.1, 2.0), Vector3(0, 1.1, 0), LayoutKit.STONE.lightened(0.08))
	s.end()
	kit.lamp(at + Vector3(-5, 0, 1), LayoutKit.LAMP, 4.0, 18.0)
	kit.lamp(at + Vector3(5, 0, 1), LayoutKit.LAMP, 4.0, 18.0)


# ------------------------------------------------------------ B and C: the sunken city

## A round city below sea level. The sea wall still holds, just. Quarters at four heights, joined in
## many places. `deep` puts the well under the king's island; otherwise he sits on it.
func _city(deep: bool) -> void:
	_moods = [[8.0, Scenery.mood("saltgrave_cove")], [-6.0, SceneryMood.blend(Scenery.mood("saltgrave_cove"), Scenery.mood("saltgrave_stair"), 0.55)]]
	if deep:
		_moods.append_array([[-20.0, Scenery.mood("saltgrave_hall")], [-38.0, Scenery.mood("saltgrave_tomb")]])
	_beach(126.0 + grown, 172.0 + grown)
	# No sea in the drain's mouth on the beach, nor where the smugglers' tunnel starts.
	kit.sea_round(Vector3(0, -0.5, 0), rim + 7.0, 660.0, 1.6, Rect2(3, 144 + grown, 8, 17) if id == "mega" else Rect2(), LayoutMixes.TUNNEL_MOUTH if mixes.tunnel else Rect2())
	if id == "mega":
		mixes.way_in_from_the_beach()
	kit.stairs(Vector3(0, 0, 132 + grown), Vector3(0, WALL, 120 + grown), 14.0, 3.0)
	_pack(Vector3(-6, 0, 146 + grown))
	if has_drains:
		mixes.plan_undercity(id == "mega")
	_sea_wall()
	_market()
	_streets()
	_harbour()
	_choir()
	_bell_quarter()
	_houses()
	if deep:
		_island_with_well()
	else:
		_island_with_king()
	if id == "mega":
		SaltCourtGiants.new().build(kit)
	_city_routes(deep)


func _sea_wall() -> void:
	var s := kit.s
	# The walk on top. One stretch has fallen in.
	kit.ring(O, rim, rim + 7.0, -46, 304, WALL, WALL, 1.4)
	if id == "mega":
		# The gap behind Brannoc's harbour. The great wreck is jammed in it (SaltCourtGiants).
		kit.ring_wall(O, rim, GAP.y, GAP.x + 360.0, -19.5, WALL - 0.1, true, 9.0)
		kit.ring_wall(O, rim, GAP.x, GAP.y, -19.5, WALL - 9.0, true, 9.0)
	else:
		kit.ring_wall(O, rim, 0, 360, -16.5, WALL - 0.1, true, 9.0)
	if id == "mega":
		kit.ring_wall(O, rim + 7.0, 98, GAP.x, -4, WALL + 1.1, false, 5.0)
		kit.ring_wall(O, rim + 7.0, GAP.y, 442, -4, WALL + 1.1, false, 5.0)
		kit.ring_rail(O, rim + 6.8, GAP.x, GAP.y, WALL, WALL)
		# The sea comes in over a ledge and falls into the inlet.
		kit.ring(O, rim, rim + 8.0, GAP.x, GAP.y, WALL - 9.0, WALL - 9.0, 1.0, LayoutKit.STONE)
		kit.waterfall(LayoutKit.on_ring(O, rim + 7.6, 180.0, -0.5), 33.0, 6.6, Vector3.RIGHT)
		kit.waterfall(LayoutKit.on_ring(O, rim - 0.8, 180.0, WALL - 8.8), 32.0, 9.4, Vector3.RIGHT)
	else:
		kit.ring_wall(O, rim + 7.0, 98, 442, -4, WALL + 1.1, false, 5.0)
	for gap: Array in [[98, 128], [168, 260], [280, 304], [-46, 12], [58, 82]]:
		kit.ring_rail(O, rim + 0.4, gap[0], gap[1], WALL, WALL)
	for a: float in [96.5, 83.5, 140.0, 200.0, 246.0, 30.0, -20.0]:
		CourtProps.round_tower(s, LayoutKit.on_ring(O, rim + 9.0, a, -2), 20.0 + absf(fmod(a, 9.0)) * 1.6, 3.6, LayoutKit.LAMP, Vector2.ZERO, int(a) % 3 == 0)
	kit.arch(Vector3(0, WALL, 119 + grown), 0, 9.0, 5.0, 2.0)
	for a: float in [148.0, 215.0, 308.0, 338.0, 48.0]:
		kit.waterfall(LayoutKit.on_ring(O, rim, a, WALL - 0.2), 9.0 if a != 308.0 else 16.0, 16.6, -LayoutKit.on_ring(O, 1.0, a, 0))
	# Balconies south and north.
	kit.ring(O, rim - 8.0, rim + 0.1, 80, 100, WALL, WALL, 1.4)
	kit.ring(O, rim - 8.0, rim + 0.1, 262, 278, WALL, WALL, 1.4)
	# Long stairs along the wall: to the harbour in the west, to the choir in the east.
	kit.ring(O, rim - 7.0, rim, 128, 164, WALL, STREET, 1.4)
	kit.ring_rail(O, rim - 6.8, 128, 164, WALL, STREET)
	kit.ring(O, rim - 7.0, rim, 58, 22, WALL, CHOIR, 1.4)
	kit.ring_rail(O, rim - 6.8, 22, 58, CHOIR, WALL)
	_pack(LayoutKit.on_ring(O, rim + 3.5, 120, WALL))
	_pack(LayoutKit.on_ring(O, rim + 3.5, -30, WALL))
	_pack(LayoutKit.on_ring(O, rim + 3.5, 225, WALL))
	_spot("Sea Wall", LayoutKit.on_ring(O, rim + 3, 205, WALL))
	_spot("Sea Wall", LayoutKit.on_ring(O, rim + 3, -15, WALL))


func _market() -> void:
	kit.stairs(Vector3(0, WALL, 107.0 + grown), Vector3(0, MARKET, 86 + grown), 11.0, 2.0)
	if grown > 0.0:
		_long_market()
	kit.deck(Vector3(0, MARKET, 77), Vector2(36, 18.4), 0, 9.0)
	kit.stairs(Vector3(0, MARKET, 68), Vector3(0, STREET, 47), 11.0, 2.0)
	kit.stairs(Vector3(-17.5, MARKET, 77), Vector3(-36, STREET, 70), 6.0, 2.0)
	for x: float in [-13.0, -8.5, 8.5, 13.0]:
		Props.table(kit.s, Vector3(x, MARKET, 72), 8.0 * x, Vector3(2.6, 0.9, 1.2))
		Props.basket(kit.s, Vector3(x + 1.8, MARKET, 73.5), Color(0.4, 0.3, 0.3))
	kit.arch(Vector3(-12, MARKET, 81), 0, 5.0, 3.6)
	kit.arch(Vector3(12, MARKET, 81), 0, 5.0, 3.6)
	kit.lamp(Vector3(-7, MARKET, 84.5))
	kit.lamp(Vector3(7, MARKET, 69.5))
	_pack(Vector3(-9, MARKET, 77))
	_spot("Fishmarket Steps", Vector3(0, MARKET, 77))


## The first sight of the city from the wall: a terrace 36 by 60 metres between rows of arches (LY6).
func _long_market() -> void:
	kit.deck(Vector3(0, MARKET, 86 + grown * 0.5), Vector2(36, grown + 0.4), 0, 9.0)
	for i in 5:
		var z := 90.0 + i * 9.0
		for side: float in [-1.0, 1.0]:
			kit.arch(Vector3(side * 15.6, MARKET, z), 90, 6.2, 9.0, 1.8)
			kit.rail(Vector3(side * 17.7, MARKET, z - 4.5), Vector3(side * 17.7, MARKET, z + 4.5))
			if i % 2 == 0:
				Props.table(kit.s, Vector3(side * 11.5, MARKET, z + 3.0), 90, Vector3(2.6, 0.9, 1.2))
				Props.basket(kit.s, Vector3(side * 11.5, MARKET, z + 5.0), Color(0.4, 0.3, 0.3))
			else:
				kit.lamp(Vector3(side * 12.5, MARKET, z))
	_pack(Vector3(5, MARKET, 96))
	_pack(Vector3(-5, MARKET, 116))
	_spot("The Long Market", Vector3(0, MARKET, 106))


func _streets() -> void:
	var s := kit.s
	# The canal bed: shallow water you can wade through anywhere.
	if has_drains:
		mixes.bed_with_holes(rim + 1.0, STREET - 0.03 if id == "mega" else LayoutMixes.BED, id != "mega")
		mixes.build_undercity()
	elif id == "crooked":
		kit.ring(O, 26.0, rim + 1.0, 0, 360, STREET - 0.03, STREET - 0.03, 1.0, LayoutKit.STREET)
	else:
		kit.ring(O, 26.0, rim + 1.0, 0, 360, STREET - 0.8, STREET - 0.8, 1.0, Color(0.27, 0.27, 0.26, 2.0 + Sculpt.Stuff.PEBBLES))
		if not high_tide:
			kit.sea_round(Vector3(0, STREET - 0.35, 0), 26.0, rim, 0.7)
	kit.ring(O, 36.0, 48.0, 0, 360, STREET, STREET, 0.9, LayoutKit.STREET)
	for a: float in [20.0, 65.0, 115.0, 160.0, 205.0, 250.0, 295.0, 340.0]:
		kit.lamp(LayoutKit.on_ring(O, 47.0, a, STREET))
	_pack(LayoutKit.on_ring(O, 42, 130, STREET))
	_pack(LayoutKit.on_ring(O, 42, 320, STREET))
	_pack(LayoutKit.on_ring(O, 42, 225, STREET))
	if has_alleys:
		_spot("Ring Street", LayoutKit.on_ring(O, 42, 310, STREET))
		return
	kit.lane([Vector3(-34, STREET, 71), Vector3(-54, STREET, 58), Vector3(-66, STREET, 34), Vector3(-73, STREET, 14)] as Array[Vector3], 7.0)
	kit.lane([Vector3(-54, STREET, 58), Vector3(-33, STREET, 33)] as Array[Vector3], 5.0)
	_pack(Vector3(-55, STREET, 57))
	for p: Vector3 in [Vector3(-60, STREET, 38), Vector3(-44, STREET, 60)]:
		CourtProps.fallen_tower(s, p + Vector3(9, -0.6, 5), 40.0)
	_spot("Ring Street", LayoutKit.on_ring(O, 42, 310, STREET))


func _harbour() -> void:
	var c := Vector3(-76, STREET, 0)
	kit.disc(c, 21.0, 0.9, LayoutKit.STREET)
	kit.deck(Vector3(-51, STREET, 0), Vector2(14, 11), 0, 0.9, LayoutKit.STREET)
	if id == "mega":
		_harbour_quay()
		return
	kit.ring(O, 93.0, rim, 163, 197, STREET, STREET, 0.9, LayoutKit.STREET)
	kit.pool(c + Vector3(-4, 0.22, 0), Vector2(24, 40))
	for t: Array in [[-94, 22, 30], [-92, -24, 150], [-70, -26, 80]]:
		CourtProps.round_boat(kit.s, Vector3(t[0], STREET - 0.4, t[1]), t[2], 8.0, Color(0, 0, 0, 0), true, Vector2(4, 14))
	kit.boss(c, 19.0, 5.5, BRANNOC)
	_pack(LayoutKit.on_ring(O, 104, 168, STREET))
	kit.lamp(Vector3(-57, STREET, -5))
	kit.lamp(Vector3(-57, STREET, 5))
	_spot("Drowned Harbour, Brannoc", c)


## In the mega dungeon the square is a quay, and Brannoc's beach (BrannocRoom) runs down from it to an
## inlet under the sea wall (specs/salt-court/brannoc.md). The beach itself is a hole here.
func _harbour_quay() -> void:
	for side: float in [-1.0, 1.0]:
		_pack(Vector3(-124, STREET, side * 31.0))
		kit.lamp(Vector3(-90, STREET, side * 14.0))
		kit.lamp(Vector3(-57, STREET, side * 5.0))
		CourtProps.round_boat(kit.s, Vector3(-83, STREET + 0.5, side * 16.0), 30.0 - side * 60.0, 8.0, Color(0, 0, 0, 0), true, Vector2(4, 24))
		Props.anchor(kit.s, Vector3(-97.5, STREET, side * 9.0), side * 50.0, 1.6)
	_spot("Drowned Harbour, Brannoc", Vector3(-88, STREET, 0))


func _choir() -> void:
	var c := Vector3(78, CHOIR, 0)
	# In the mega dungeon the hall itself is a boss room (NineRoom), 48 metres across.
	var big := id == "mega"
	if not big:
		kit.disc(c, 19.0, 7.5)
	kit.stairs(Vector3(43 if big else 47, STREET, 0), Vector3(54.2 if big else 60.0, CHOIR, 0), 9.0, 2.0)
	kit.ring(O, 94.0, 116.0 if big else rim, -21, 22.5, CHOIR - (0.02 if big else 0.0), CHOIR - (0.02 if big else 0.0), 7.5)
	if big:
		# The Singers' Bridge from the wall stair to the choir's back court, with alleys on both sides.
		kit.deck(Vector3(128, CHOIR - 0.03, 0), Vector2(32, 13), 0, 7.5)
		kit.ring(O, rim - 14.0, rim, -4, 22.5, CHOIR - 0.03, CHOIR - 0.03, 7.5)
		for i in 4:
			for side: float in [-1.0, 1.0]:
				kit.arch(Vector3(118 + i * 7.0, CHOIR, side * 6.2), 0, 4.4, 7.0, 1.4)
		_pack(Vector3(126, CHOIR, 0))
	for i in 0 if big else 14:
		var a := 24.0 + i * 24.0
		if i in [0, 6, 7, 13]:
			continue
		Props.pillar(kit.s, LayoutKit.on_ring(c, 17.8, a, CHOIR), 6.5 if i % 3 != 0 else 3.0, 0.6, LayoutKit.STONE, Color(0, 0, 0, 0), i % 3 == 0)
	if not big:
		kit.boss(c, 16.0, 3.4, MORRIGH)
		kit.lamp(c + Vector3(-15, 0, 9), Color(0.8, 0.5, 1.0))
		kit.lamp(c + Vector3(15, 0, -9), Color(0.8, 0.5, 1.0))
	_pack(LayoutKit.on_ring(O, 108, 14, CHOIR))
	# The rooftop way from the market.
	kit.house(Vector3(35, STREET - 0.8, 69), Vector2(15, 12), 20, MARKET)
	kit.house(Vector3(50, STREET - 0.8, 53), Vector2(13, 12), 35, MARKET - 1.0)
	kit.house(Vector3(65, STREET - 0.8, 35), Vector2(14, 12), 55, MARKET - 1.5)
	for p: Array in [[Vector3(17.5, MARKET, 75), Vector3(29, MARKET - 0.02, 71)], [Vector3(40, MARKET, 65), Vector3(46, MARKET - 1.0, 57)], [Vector3(54, MARKET - 1.0, 48), Vector3(61, MARKET - 1.5, 39)], [Vector3(68, MARKET - 1.5, 30), Vector3(68.8, CHOIR, 22.4) if big else Vector3(74, CHOIR, 17.5)]]:
		kit.stairs(p[0], p[1], 3.0, 0.3, LayoutKit.WOOD)
	_pack(Vector3(50, MARKET - 1.0, 53), 2)
	_spot("Rooftops", Vector3(50, MARKET - 1.0, 53))
	_spot("The Choir, Morrigh", c)


func _bell_quarter() -> void:
	var s := kit.s
	kit.stairs(Vector3(0, STREET, -47), Vector3(0, BELLS, -70), 10.0, 2.0)
	kit.deck(Vector3(0, BELLS, -80), Vector2(36, 20.4), 0, 11.0)
	kit.stairs(Vector3(0, BELLS, -90 - grown), Vector3(0, WALL, -107 - grown), 9.0, 2.0)
	if grown > 0.0:
		# The Bell Walk: where the court came in procession.
		kit.deck(Vector3(0, BELLS, -90 - grown * 0.5), Vector2(18, grown + 0.4), 0, 11.0)
		for i in 4:
			var z := -96.0 - i * 9.6
			for side: float in [-1.0, 1.0]:
				Props.pillar(s, Vector3(side * 7.6, BELLS, z), 13.0 if (i + int(side)) % 3 != 0 else 6.0, 0.9, LayoutKit.STONE)
				Scenery.block_round(kit.root, 0.9, 6.0, Vector3(side * 7.6, BELLS, z))
				kit.rail(Vector3(side * 8.8, BELLS, z - 4.8), Vector3(side * 8.8, BELLS, z + 4.8))
			kit.lamp(Vector3(-5.5, BELLS, z - 4.8))
		_pack(Vector3(0, BELLS, -112))
		_spot("The Bell Walk", Vector3(0, BELLS, -112))
	if id == "mega":
		kit.disc(Vector3(0, BELLS + 0.02, -80), 20.0, 1.0)
		kit.boss(Vector3(0, BELLS + 0.02, -80), 17.0, 4.6, CORRAN)
	else:
		_pack(Vector3(-7, BELLS, -80))
	kit.lamp(Vector3(-15, BELLS, -72))
	kit.lamp(Vector3(10, BELLS, -88))
	# The bell tower: climb it on the outside.
	var c := Vector3(38, 0, -80)
	CourtProps.round_tower(s, c + Vector3(0, STREET, 0), 22.5, 5.6, LayoutKit.LAMP, Vector2.ZERO, true)
	Scenery.block_round(kit.root, 5.0, 24.0, c + Vector3(0, STREET, 0))
	kit.deck(Vector3(23, BELLS, -80), Vector2(14, 6), 0, 1.0)
	kit.ring(c, 5.0, 9.0, 160, 215, BELLS, BELLS, 1.0)
	kit.ring(c, 5.0, 9.0, 215, 505, BELLS, BELLS + 13.0, 1.0)
	kit.ring_rail(c, 8.8, 215, 505, BELLS, BELLS + 13.0)
	kit.disc(c + Vector3(0, BELLS + 13.0, 0), 5.2, 1.0)
	kit.ring(c, 4.0, 9.0, 145, 178, BELLS + 13.0, BELLS + 13.0, 1.0)
	kit.arch(c + Vector3(0, BELLS + 13.0, 0), 45, 5.0, 4.6)
	_bell(c + Vector3(0, BELLS + 14.6, 0), Vector3.ZERO, 0.55)
	_spot("Bell Tower", c + Vector3(0, BELLS + 13.0, 0))
	_spot("Bell Quarter", Vector3(-4, BELLS, -80))
	# The drowned chapel: a side way up to the bell quarter.
	var y := STREET + 3.0
	kit.stairs(LayoutKit.on_ring(O, 47, 230, STREET), Vector3(-44, y, -52), 6.0, 1.6)
	kit.deck(Vector3(-52, y, -60), Vector2(22, 20), 0, 4.2)
	for i in 4:
		kit.arch(Vector3(-52, y, -52.5 - i * 5.0), 0, 9.0, 4.4)
	kit.stairs(Vector3(-41, y, -64), Vector3(-17.5, BELLS, -78), 5.0, 1.6)
	kit.lamp(Vector3(-52, y, -68.5), Color(0.8, 0.5, 1.0))
	_pack(Vector3(-52, y, -60))
	_spot("Drowned Chapel", Vector3(-52, y, -60))


func _houses() -> void:
	var foot := STREET - 0.8
	if has_alleys:
		mixes.build_alleys(id == "mega")
		return
	for h: Array in [
		[-24, 58, 11, 10, 10, -8.5], [22, 55, 10, 11, -15, -9.5], [-50, 82, 13, 11, 30, -7.0], [-78, 62, 12, 12, 45, -8.0], [-36, 90, 11, 10, 15, -9.0],
		[52, 82, 13, 12, -30, -8.0], [76, 62, 12, 11, -45, -9.0], [34, 92, 11, 10, -15, -8.0], [88, 40, 10, 11, -60, -9.5], [50, 22, 10, 12, -70, -9.0],
		[-74, -44, 13, 12, -40, -8.0], [-88, -52, 9, 10, -35, -5.0], [-70, -78, 12, 11, -50, -7.5], [-30, -100, 10, 9, -15, -7.0], [-24, -56, 11, 10, -10, -9.0],
		[52, -40, 12, 11, 45, -8.5], [68, -58, 13, 12, 50, -7.0], [84, -38, 11, 10, 65, -9.0], [58, -92, 12, 10, 30, -8.0], [21, -58, 10, 10, 12, -9.5], [26, -103, 9, 8, 12, -6.0],
		[-62, 94, 9, 9, 35, -9.0], [-88, 76, 9, 9, 50, -8.0], [70, 90, 10, 9, -40, -8.0], [-52, -92, 10, 9, -30, -8.0], [-98, -40, 8, 8, -65, -8.0], [80, -74, 10, 9, 45, -8.0], [96, -44, 8, 9, 65, -8.0], [-26, -84, 8, 8, 0, -8.0], [62, 60, 8, 8, -45, -10.0], [-84, 44, 9, 9, 60, -9.0]]:
		if id == "under" and Vector2i(h[0], h[1]) in [Vector2i(22, 55), Vector2i(-52, -92), Vector2i(-70, -78), Vector2i(-84, 44), Vector2i(-78, 62)]:
			continue
		if id == "tide" and Vector2i(h[0], h[1]) in [Vector2i(-24, 58), Vector2i(-50, 82), Vector2i(-36, 90), Vector2i(52, -40), Vector2i(68, -58), Vector2i(-78, 62)]:
			continue
		var tall := Vector2(h[0], h[1]).length() > 72.0
		var up := 3.0 + fmod(absf(h[0] * 7.0), 6.0) if tall else 0.0
		kit.house(Vector3(h[0], foot, h[1]), Vector2(h[2], h[3]), h[4], h[5] + up, true, 0.0 if int(absf(h[1])) % 5 == 0 else 3.4)
	for t: Array in [[-60, 74, 20], [64, 74, 24], [86, -58, 22], [-86, -72, 26], [-30, -74, 17]]:
		CourtProps.round_tower(kit.s, Vector3(t[0], foot, t[1]), t[2], 3.0, LayoutKit.LAMP, Vector2.ZERO, int(t[2]) % 4 == 0)


func _island_bridges() -> void:
	for a: float in [90.0, 180.0, 270.0, 0.0]:
		kit.stairs(LayoutKit.on_ring(O, 37, a, STREET), LayoutKit.on_ring(O, 25.5, a, ISLAND), 6.0, 1.4)
	for a: float in [45.0, 135.0, 225.0, 315.0]:
		kit.arch(LayoutKit.on_ring(O, 31.0, a, STREET - 0.8), 90.0 - a, 6.0, 8.0, 1.6)
	kit.ring_wall(O, 26.0, 0, 360, STREET - 1.0, ISLAND - 0.05, false, 5.0)


func _island_with_king() -> void:
	_island_bridges()
	kit.disc(Vector3(0, ISLAND, 0), 26.2, 3.0)
	kit.boss(Vector3(0, ISLAND, 0), 22.0, 4.6, CORRAN)
	for i in 12:
		if i % 3 == 0:
			continue
		Props.pillar(kit.s, LayoutKit.on_ring(O, 24.6, i * 30.0, ISLAND), 9.0 if i % 2 == 0 else 5.0, 0.8, LayoutKit.STONE, Color(0, 0, 0, 0), i % 2 == 1)
	for a: float in [40.0, 140.0, 220.0, 320.0]:
		kit.lamp(LayoutKit.on_ring(O, 23.6, a, ISLAND), LayoutKit.LAMP, 4.0, 16.0)
	_spot("King's Island, Corran", Vector3(0, ISLAND, 0))


func _island_with_well() -> void:
	_island_bridges()
	# The top ring, open where the stair goes down.
	kit.ring(O, 15.0, 26.2, 165, 478, ISLAND, ISLAND, 1.2)
	kit.ring_rail(O, 15.3, 165, 478, ISLAND, ISLAND)
	kit.ring_rail(O, 25.8, 118, 165, ISLAND, ISLAND)
	kit.rail(LayoutKit.on_ring(O, 15.3, 165, ISLAND), LayoutKit.on_ring(O, 25.6, 165, ISLAND))
	kit.arch(LayoutKit.on_ring(O, 20.5, 117, ISLAND), 63.0 + 90.0 - 27.0, 7.6, 4.4, 1.6)
	var doors: Array[int] = [4]
	if has_drains:
		doors = [3, 5]
	_well(15.0, 26.0, ISLAND, 6, [] as Array[int], doors)
	_span(15.6, ISLAND, 1)
	for k: int in [1, 2, 3, 5]:
		_pack(LayoutKit.on_ring(O, 21, _turn(k) + 4.0, ISLAND - DROP * k))
	kit.foe(Vector3(0, ISLAND - DROP * 2.0, 0.4))
	var low := ISLAND - DROP * 7.0
	kit.sea_round(Vector3(0, low + 0.25, 0), 0.0, 16.0, 0.6)
	if id != "mega":
		kit.boss(Vector3(0, low + 0.3, 0), 21.0, 4.6, CORRAN)
	_throne(Vector3(0, low, -22.5))
	for a: float in [58.0, 215.0, 300.0]:
		kit.waterfall(LayoutKit.on_ring(O, 26.0, a, ISLAND - 1.3), 5.0, 30.0, -LayoutKit.on_ring(O, 1.0, a, 0))
	_spot("The King's Well", LayoutKit.on_ring(O, 20, 300, ISLAND))
	_spot("Corran, under the city", Vector3(0, low, 0))


func _city_routes(deep: bool) -> void:
	var king: Array[Vector3] = [Vector3(0, STREET, 42), Vector3(0, STREET, 37), Vector3(0, ISLAND, 25)]
	if deep:
		king.append_array(_spiral(20.5, ISLAND, 0.0, 7.0))
		king.append(Vector3(0, ISLAND - DROP * 7.0, 6))
	else:
		king.append(Vector3(0, ISLAND, 6))
	var ring := func(from: float, to: float, r: float, y: float) -> Array[Vector3]:
		var out: Array[Vector3] = []
		var n := maxi(1, ceili(absf(to - from) / 10.0))
		for i in n + 1:
			out.append(LayoutKit.on_ring(O, r, lerpf(from, to, float(i) / n), y))
		return out
	var wall_stair := func(from: float, to: float, y1: float) -> Array[Vector3]:
		var out: Array[Vector3] = []
		for i in 9:
			out.append(LayoutKit.on_ring(O, 110.5, lerpf(from, to, i / 8.0), lerpf(WALL, y1, i / 8.0)))
		return out
	# The main line: beach, market, harbour, round to the choir, then the king.
	var main: Array[Vector3] = [Vector3(0, 0, 166), Vector3(0, 0, 133), Vector3(0, WALL, 119), Vector3(0, WALL, 108), Vector3(0, MARKET, 85), Vector3(0, MARKET, 69), Vector3(0, STREET, 46)]
	main.append_array(ring.call(90, 180, 42, STREET))
	main.append_array([Vector3(-70, STREET, 0), Vector3(-44, STREET, 0)] as Array[Vector3])
	main.append_array(ring.call(180, 360, 42, STREET))
	main.append_array([Vector3(42, STREET, 0), Vector3(61, CHOIR, 0), Vector3(72, CHOIR, 0), Vector3(60, CHOIR, 0), Vector3(46, STREET, 0)] as Array[Vector3])
	main.append_array(ring.call(0, 90, 42, STREET))
	main.append_array(king)
	_route("Streets first", true, main)
	var west: Array[Vector3] = [Vector3(0, WALL, 117)]
	west.append_array(ring.call(94, 126, rim + 3.5, WALL))
	west.append_array(wall_stair.call(129, 164, STREET))
	west.append_array([LayoutKit.on_ring(O, 104, 174, STREET), Vector3(-84, STREET, 0)] as Array[Vector3])
	_route("Wall stair to the harbour", false, west)
	var east: Array[Vector3] = [Vector3(0, WALL, 117)]
	east.append_array(ring.call(86, 60, rim + 3.5, WALL))
	east.append_array(wall_stair.call(57, 22, CHOIR))
	east.append_array([LayoutKit.on_ring(O, 104, 8, CHOIR), Vector3(84, CHOIR, 0)] as Array[Vector3])
	_route("Wall stair to the choir", false, east)
	_route("Rooftops", false, [Vector3(10, MARKET, 77), Vector3(17, MARKET, 75.2), Vector3(29, MARKET, 71), Vector3(35, MARKET, 69), Vector3(40, MARKET, 65), Vector3(46, MARKET - 1.0, 57), Vector3(50, MARKET - 1.0, 53), Vector3(54, MARKET - 1.0, 48), Vector3(61, MARKET - 1.5, 39), Vector3(65, MARKET - 1.5, 35), Vector3(68, MARKET - 1.5, 30), Vector3(68.8, CHOIR, 22) if id == "mega" else Vector3(74, CHOIR, 17.5), Vector3(74, CHOIR, 16)] as Array[Vector3])
	if not has_alleys:
		_route("Back lanes", false, [Vector3(-10, MARKET, 77), Vector3(-17, MARKET, 77.2), Vector3(-36, STREET, 70), Vector3(-54, STREET, 58), Vector3(-66, STREET, 34), Vector3(-73, STREET, 14), Vector3(-76, STREET, 4)] as Array[Vector3])
	_route("Up to the bells", false, [Vector3(0, STREET, -42), Vector3(0, STREET, -47), Vector3(0, BELLS, -71), Vector3(0, BELLS, -89), Vector3(0, WALL, -108), Vector3(0, WALL, -117)] as Array[Vector3])
	_route("Chapel way", false, [LayoutKit.on_ring(O, 42, 230, STREET), LayoutKit.on_ring(O, 47, 230, STREET), Vector3(-45, STREET + 3.0, -53), Vector3(-45.5, STREET + 3.0, -62), Vector3(-41, STREET + 3.0, -64), Vector3(-17, BELLS, -78.3), Vector3(-6, BELLS, -76)] as Array[Vector3])
	var tower: Array[Vector3] = [Vector3(8, BELLS, -80), Vector3(28, BELLS, -80), LayoutKit.on_ring(Vector3(38, 0, -80), 7.2, 200, BELLS)]
	for i in 15:
		tower.append(LayoutKit.on_ring(Vector3(38, 0, -80), 7.2, 215 + i * 290.0 / 14.0, BELLS + 13.0 * i / 14.0))
	tower.append(Vector3(38, BELLS + 13.0, -80) + Vector3(-3.8, 0, 2.7))
	_route("Climb the bell tower", false, tower)
	var round_wall: Array[Vector3] = [LayoutKit.on_ring(O, rim + 3.5, 126, WALL)]
	round_wall.append_array(ring.call(130, 270, rim + 3.5, WALL))
	_route("Along the sea wall", false, round_wall)
	match id:
		"under":
			_under_routes()
		"crooked":
			_crooked_routes()
		"tide":
			_tide_routes()
		"mega":
			_mega_routes()
	if deep:
		_route("Fallen span", false, [Vector3(-21, ISLAND - DROP, 0), Vector3(-15, ISLAND - DROP, 0), Vector3(15, ISLAND - DROP * 3, 0), Vector3(21, ISLAND - DROP * 3, 0)] as Array[Vector3])
		if not has_drains:
			_route("Crypt under the city", false, [Vector3(0, ISLAND - DROP * 4, 21), Vector3(3, ISLAND - DROP * 4, 38)] as Array[Vector3])


# ------------------------------------------------------------ routes in the mixes

func _under_routes() -> void:
	var c := func(cells: Array, y: float) -> Array[Vector3]:
		var out: Array[Vector3] = []
		for p: Array in cells:
			out.append(LayoutMixes.spot(Vector2i(p[0], p[1]), y))
		return out
	var u := LayoutMixes.UPPER
	var l := LayoutMixes.LOWER
	kit.lane([Vector3(10, STREET, 44), Vector3(26.3, STREET, 44), Vector3(26.3, STREET, 63), Vector3(21, STREET, 63)] as Array[Vector3], 3.2)
	kit.lane([Vector3(30, STREET, -36), Vector3(40, STREET, -52), Vector3(46, STREET, -70), Vector3(56, STREET, -71)] as Array[Vector3], 5.0)
	kit.stairs(Vector3(-62, STREET + 3.0, -62), Vector3(-72, STREET, -66), 5.0, 1.0)
	kit.lane([Vector3(-72, STREET, -66), Vector3(-66, STREET, -88), Vector3(-49, STREET, -91.5)] as Array[Vector3], 5.0)
	var market: Array[Vector3] = [Vector3(10, STREET, 44), Vector3(26.3, STREET, 44), Vector3(26.3, STREET, 63), Vector3(21, STREET, 63), Vector3(21, u, 38)]
	market.append_array(c.call([[3, 5], [8, 5], [8, 0], [5, 0]], u))
	market.append(Vector3(21, u, 0))
	_route("Market cellar to the well", false, market)
	var choir: Array[Vector3] = [Vector3(30, STREET, -36), Vector3(40, STREET, -52), Vector3(46, STREET, -70), Vector3(56, STREET, -70), Vector3(56, u, -45)]
	choir.append_array(c.call([[8, -6], [8, 0]], u))
	_route("Choir drain", false, choir)
	var chapel: Array[Vector3] = [Vector3(-50, STREET + 3.0, -62), Vector3(-62, STREET + 3.0, -62), Vector3(-72, STREET, -66), Vector3(-66, STREET, -88), Vector3(-49, STREET, -91.5), Vector3(-49, u, -66)]
	chapel.append_array(c.call([[-7, -9], [-8, -9]], u))
	chapel.append_array(c.call([[-8, -5], [-8, 0], [-5, 0]], l))
	chapel.append(Vector3(-21, l, 0))
	_route("Chapel crypt to the king's back door", false, chapel)
	var north: Array[Vector3] = c.call([[3, 5], [-3, 5]], u)
	north.append_array(c.call([[-7, 5], [-8, 5], [-8, 0]], l))
	_route("North drains", false, north)
	_route("South drains", false, c.call([[8, -6], [-2, -6], [-2, -9], [-7, -9]], u))
	_route("Harbour drain (a jump)", false, c.call([[-11, 5], [-8, 5]], l))
	_route("Cistern", false, c.call([[-1, 5], [-1, 9]], u))
	_route("Bone cellar", false, c.call([[8, -3], [10, -3]], u))
	_route("Dead end, south", false, c.call([[3, -6], [3, -9], [6, -9]], u))
	_route("Little loop", false, c.call([[8, 3], [5, 3], [5, 5]], u))
	_route("Dead end, west", false, c.call([[-8, -3], [-5, -3]], l))
	for p: Array in [[8, 4, u], [0, 5, u], [-1, 9, u], [11, -3, u], [2, -6, u], [-5, -9, u], [-8, 2, l], [-10, 5, l]]:
		_pack(LayoutMixes.spot(Vector2i(p[0], p[1]), p[2]))
	_spot("Undercity", LayoutMixes.spot(Vector2i(8, 5), u))


func _crooked_routes() -> void:
	var w := LayoutKit.on_ring(O, 46, 140, STREET)
	_route("Market to the harbour by alleys", false, mixes.way_through(Vector3(-37, STREET, 70), Vector3(-62, STREET, 14)))
	_route("Ring Street to the harbour", false, mixes.way_through(w, Vector3(-66, STREET, 18)))
	_route("Harbour to the chapel", false, mixes.way_through(Vector3(-66, STREET, -18), LayoutKit.on_ring(O, 46, 222, STREET)))
	_route("Ring Street, south-east alleys", false, mixes.way_through(LayoutKit.on_ring(O, 46, 335, STREET), LayoutKit.on_ring(O, 46, 300, STREET)))
	for p: Vector3 in [Vector3(-56, STREET, 42), Vector3(-70, STREET, -42), Vector3(56, STREET, -42), Vector3(70, STREET, -56), Vector3(-56, STREET, 70), Vector3(70, STREET, 56)]:
		_pack(LayoutMixes.spot(mixes._near(p), STREET), 2)


func _mega_routes() -> void:
	var c := func(cells: Array, y: float) -> Array[Vector3]:
		var out: Array[Vector3] = []
		for p: Array in cells:
			out.append(LayoutMixes.spot(Vector2i(p[0], p[1]), y))
		return out
	var up := func(k0: float, k1: float) -> Array[Vector3]:
		var out := _spiral(20.5, ISLAND, k1, k0)
		out.reverse()
		return out
	var u := LayoutMixes.UPPER
	var l := LayoutMixes.LOWER
	routes.clear()
	# Part 1.
	var one: Array[Vector3] = [Vector3(0, 0, 166 + grown), Vector3(7, 0, 163 + grown), Vector3(7, u, 117 + grown)]
	one.append_array(c.call([[1, 12], [-1, 12], [-1, 5], [8, 5], [8, -3], [23, -3]], u))
	one.append(Vector3(128 + grown, u, -21))
	_route("1 Beach to the Drainwarden", true, one)
	var larder: Array[Vector3] = c.call([[-1, 5], [-3, 5]], u)
	larder.append_array(c.call([[-7, 5], [-8, 5], [-8, -3], [-11, -3]], l))
	_route("1 Down to Morrigh's larder", true, larder)
	var south: Array[Vector3] = c.call([[11, -3], [8, -3], [8, -6], [-2, -6], [-2, -9], [-7, -9], [-8, -9]], u)
	south.append_array(c.call([[-8, -5], [-8, -3]], l))
	_route("1 South drains", false, south)
	_route("1 Cistern floor to the larder", false, [Vector3(-7, u, 84), Vector3(-30, l, 84), Vector3(-36, l, 82), Vector3(-36, l, 63), Vector3(-56, l, 63), Vector3(-56, l, -21)] as Array[Vector3])
	if mixes.tunnel:
		mixes.dig_tunnel()
		var dug: Array[Vector3] = [Vector3(41, 0, 168)]
		dug.append_array(LayoutMixes.TUNNEL)
		dug.append_array([Vector3(-2, l, 63), Vector3(-15, l, 64)] as Array[Vector3])
		_route("1 Smugglers' tunnel to the cistern", true, dug)
	var climb: Array[Vector3] = c.call([[-8, 0], [-5, 0]], l)
	climb.append(Vector3(-21, l, 0))
	climb.append_array(up.call(5.0, 0.0))
	climb.append_array([Vector3(0, ISLAND, 25), Vector3(0, STREET, 38)] as Array[Vector3])
	_route("1 Up the king's well to the city", true, climb)
	_route("1 East door to the well", false, [LayoutMixes.spot(Vector2i(8, 0), u), LayoutMixes.spot(Vector2i(5, 0), u), Vector3(21, u, 0)] as Array[Vector3])
	# Part 2.
	var toll := LayoutMixes.TOLL_YARD
	_route("2 Alleys to the toll yard", true, mixes.way_through(LayoutKit.on_ring(O, 48, 118, STREET), toll + Vector3(24, 0, 12)))
	_route("2 Toll yard to the harbour", true, mixes.way_through(toll + Vector3(-16, 0, -26), Vector3(-66, STREET, 18)))
	_route("2 Ring street, harbour to choir", true, [Vector3(-70, STREET, 0), Vector3(-44, STREET, 0), LayoutKit.on_ring(O, 42, 215, STREET), LayoutKit.on_ring(O, 42, 250, STREET), LayoutKit.on_ring(O, 42, 290, STREET), LayoutKit.on_ring(O, 42, 325, STREET), Vector3(42, STREET, 0), Vector3(60, CHOIR, 0), Vector3(65, CHOIR, 5)] as Array[Vector3])
	_route("2 Along the long market", true, [Vector3(0, WALL, 117 + grown), Vector3(0, WALL, 108 + grown), Vector3(0, MARKET, 85 + grown), Vector3(0, MARKET, 70), Vector3(0, STREET, 46)] as Array[Vector3])
	_route("2 Bell walk to the wall", false, [Vector3(6, BELLS, -90), Vector3(5, BELLS, -101), Vector3(0, BELLS, -89 - grown), Vector3(0, WALL, -108 - grown), Vector3(0, WALL, -117 - grown)] as Array[Vector3])
	_route("2 Round the harbour, south quay", false, [Vector3(-90, STREET, 0), Vector3(-97, STREET, 30), Vector3(-146, STREET, 31)] as Array[Vector3])
	_route("2 Round the harbour, north quay", false, [Vector3(-90, STREET, 0), Vector3(-97, STREET, -30), Vector3(-146, STREET, -31)] as Array[Vector3])
	_route("2 Wall street to the toll yard", false, mixes.way_through(Vector3(-108, STREET, 96), toll + Vector3(-26, 0, -12)))
	_route("2 Ring street to the bell alleys", false, mixes.way_through(LayoutKit.on_ring(O, 46, 335, STREET), Vector3(100, STREET, -104)))
	_route("2 Market alleys, east", false, mixes.way_through(Vector3(26, STREET, 92), Vector3(112, STREET, 92)))
	var stair: Array[Vector3] = []
	for i in 9:
		stair.append(LayoutKit.on_ring(O, rim - 3.5, lerpf(57, 22, i / 8.0), lerpf(WALL, CHOIR, i / 8.0)))
	stair.append_array([LayoutKit.on_ring(O, rim - 7.0, 8, CHOIR), Vector3(147, CHOIR, 0), Vector3(128, CHOIR, 0), Vector3(106, CHOIR, 0)] as Array[Vector3])
	_route("2 Wall stair to the choir", false, stair)
	var quay: Array[Vector3] = []
	for i in 9:
		quay.append(LayoutKit.on_ring(O, rim - 3.5, lerpf(129, 164, i / 8.0), lerpf(WALL, STREET, i / 8.0)))
	quay.append_array([Vector3(-144, STREET, 31), Vector3(-97, STREET, 30), Vector3(-90, STREET, 6)] as Array[Vector3])
	_route("2 Wall stair to the harbour", false, quay)
	_route("2 Harbour to the chapel", false, mixes.way_through(Vector3(-66, STREET, -18), LayoutKit.on_ring(O, 46, 222, STREET)))
	# Part 3: up from the streets, then roof to roof.
	kit.stairs(Vector3(-64, STREET, 11), Vector3(-49, -9, 14), 4.0, 0.4, LayoutKit.WOOD)
	_route("3 Harbour up to the roofs", true, [Vector3(-68, STREET, 10), Vector3(-64, STREET, 11), Vector3(-49, -9, 14), Vector3(-45, -9, 14)] as Array[Vector3])
	_route("3 Market steps up from the street", false, [Vector3(0, STREET, 44), Vector3(0, MARKET, 69), Vector3(-15, MARKET, 80)] as Array[Vector3])
	var names: Array[String] = ["3 West roofs to the island", "3 Choir to the hall roof and the bells", "3 Bridge, island to choir"]
	var ways := mixes.build_high_ways(true)
	for i in ways.size():
		_route(names[i], true, ways[i])
	if not playable:
		mixes.townsfolk()
	for p: Array in [[8, 3, u], [2, 5, u], [3, -6, u], [-5, -9, u], [-1, 9, u], [-8, 2, l], [-8, -5, l], [-4, 10, l]]:
		_pack(LayoutMixes.spot(Vector2i(p[0], p[1]), p[2]))
	for i in mixes.courts.size():
		# Every other court is empty: a place to breathe, and room for the townsfolk (SC5, SC7).
		if i % 2 == 0:
			_pack(mixes.courts[i])
		_spot("Court", mixes.courts[i])
	_spot("The Great Cistern", LayoutMixes.spot(Vector2i(-3, 10), l))
	_spot("Undercity", LayoutMixes.spot(Vector2i(8, 5), u))
	_sea = mixes.flood(not flooding and not high_tide)
	if flooding or high_tide:
		kit.waterfall(LayoutKit.on_ring(O, rim, 200, WALL + 1.0), 26.0, 14.0, -LayoutKit.on_ring(O, 1.0, 200, 0))
		kit.waterfall(LayoutKit.on_ring(O, rim, 70, WALL + 1.0), 22.0, 14.0, -LayoutKit.on_ring(O, 1.0, 70, 0))


func _tide_routes() -> void:
	var names: Array[String] = ["Roofs to the island (high tide)", "Roofs from the choir to the bells (high tide)", "Bridge to the island (high tide)"]
	var ways := mixes.build_high_ways()
	for i in ways.size():
		_route(names[i], false, ways[i])
	if high_tide:
		mixes.flood()


# ------------------------------------------------------------ walking test

## Walks every route with the real character and the real controls. Fails if one gets stuck.
func _walk_all() -> void:
	await get_tree().create_timer(0.5).timeout
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 64
	var bad := 0
	var total := 0.0
	# --part=2/4 walks a quarter of them, so four runs side by side finish sooner.
	var part := PackedStringArray(["1", "1"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=").split("/")
	for n in routes.size():
		if n % int(part[1]) != int(part[0]) - 1:
			continue
		var r := routes[n]
		var pts: Array[Vector3] = r["points"]
		player.global_position = pts[0] + Vector3(0, 0.4, 0)
		player.velocity = Vector3.ZERO
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		var stuck := ""
		for i in range(1, pts.size()):
			if not await _walk_to(pts[i]):
				stuck = "stuck before point %d %s at %s" % [i, pts[i], player.global_position]
				break
		Input.action_release(&"move_forward")
		total += length
		bad += 0 if stuck == "" else 1
		printerr("%s %-28s %4d m, %3d s on foot %s" % ["ok  " if stuck == "" else "FAIL", r["name"], length, length / Player.SPEED, stuck])
	print("%s: %d packs, %d m of paths, %d routes, %d failed" % [id, packs, total, routes.size(), bad])
	print("FLOORS " + JSON.stringify(kit.floors))
	print("BELOW " + JSON.stringify(mixes.below))
	print("SPOTS " + JSON.stringify(spots.map(func(p: Dictionary) -> Array: return [p["name"], p["at"].x, p["at"].y, p["at"].z])))
	print("ROUTES " + JSON.stringify(routes.map(func(p: Dictionary) -> Array: return [p["name"], p["main"], p["points"].map(func(v: Vector3) -> Array: return [v.x, v.y, v.z])])))
	get_tree().quit(1 if bad > 0 else 0)


## Can a real enemy find the player? (dungeon spec D57)
func _chase_all() -> void:
	Engine.max_physics_steps_per_frame = 64
	var began := Time.get_ticks_msec()
	WalkMap.make(kit.root)
	print("walk map made in %d ms, %d pieces" % [Time.get_ticks_msec() - began, WalkMap.of(self).navigation_mesh.get_polygon_count()])
	while NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) == 0:
		await get_tree().physics_frame
	var bad := 0
	for r in routes:
		var pts: Array[Vector3] = r["points"].duplicate()
		# The boss rooms are only in the game itself: the sluice's floor and Dahan's four roofs.
		if id == "mega" and r["name"] == "3 Choir to the hall roof and the bells":
			print("--   %-28s not tried, its roofs belong to Dahan's room" % r["name"])
			continue
		if id == "mega" and r["name"] == "1 Beach to the Drainwarden":
			pts.pop_back()
		var e := Enemy.from_data(load("res://data/enemies/ebbwalker_raider.tres") as EnemyData)
		add_child(e)
		e.global_position = pts[-1] + Vector3(0, 0.2, 0)
		e.spawn_position = e.global_position
		player.global_position = pts[0] + Vector3(0, 0.2, 0)
		await get_tree().physics_frame
		e.engage()
		var t := 0.0
		var there := false
		while t < 240.0 and not there:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			player.health = player.max_health
			player.velocity = Vector3.ZERO
			player.global_position = pts[0] + Vector3(0, 0.2, 0)
			there = e.global_position.distance_to(player.global_position) <= e.data.attack_range
		bad += 0 if there else 1
		print("%s %-28s %3d s %s" % ["ok  " if there else "FAIL", r["name"], t, "" if there else "at %s" % e.global_position])
		e.queue_free()
	print("chase %s: %d routes, %d failed" % [id, routes.size(), bad])
	get_tree().quit(1 if bad > 0 else 0)


func _walk_to(goal: Vector3) -> bool:
	var best := 1e9
	var since := 0.0
	while true:
		var to := goal - player.global_position
		if Vector2(to.x, to.z).length() < 0.8 and absf(to.y) < 1.6:
			return true
		player.camera_yaw = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
		since += get_physics_process_delta_time()
		if to.length() < best - 0.3:
			best = to.length()
			since = 0.0
		elif since > 2.5:
			return false
	return false

class_name VowLake
extends Node3D
## The world behind the title and the character screens (title-screen spec T1, T3 to T5): a black
## lake at night, a causeway of standing stones, the stone gate on its island where your hero waits,
## and far behind them the Great Hawthorn with the door of light in its roots.
##
## The island and the gate are HawthornGate's. The tree is made by tools/make_great_tree.py.

const MOOD := "vow_lake"
const WATER_Y := -0.9
## Where the tree stands, and how far to the moon's side the moon is from it.
const TREE_AT := Vector3(7, 2.0, -190)
const MOON_WAY := Vector3(-0.035, 0.25, -0.97)
const DOOR := Color(1.0, 0.58, 0.22)
const TREE := "res://assets/models/stage/great_hawthorn.glb"
const LIGHTS := "res://assets/models/stage/great_hawthorn.json"
const STAGE := "res://assets/stage/%s.gdshader"
const STONE := Color(0.34, 0.36, 0.38)
## The layer of the water itself, which its own mirror must not see.
const WATER_LAYER := 1 << 18
## How big the mirror picture is, as a share of the window.
const MIRROR_SHARE := 0.5
const FIRST_STONE := 12.0
const STONE_STEP := 9.0
const STONE_PAIRS := 6

var sky: ShaderMaterial
var lake: ShaderMaterial
var tree: ShaderMaterial
var air: Node3D
var moon: DirectionalLight3D
var mood: StageMood
## The bosses that pass by far off when nobody touches the title.
var guests: MountainGuests
## The glow of each pair of stones along the causeway, nearest to the gate first, and the gate's own.
var stone_marks: Array[ShaderMaterial] = []
var gate_marks: ShaderMaterial

var _environment: Environment
var _mirror: SubViewport
var _mirror_eye: Camera3D
var _bolt_in: float = 3.0
var _flash: float = 0.0
var _ring: float = -1.0
var _mood_tween: Tween


func _ready() -> void:
	name = "VowLake"
	var m := Scenery.mood(MOOD)
	var we := Scenery.stage(self, m)
	_environment = we.environment
	_night(_environment)
	moon = find_child("Sun", false, false) as DirectionalLight3D
	moon.look_at_from_position(MOON_WAY * 10.0, Vector3.ZERO)
	# The water shows the moon through its mirror, so its light needs no second glare there.
	moon.light_specular = 0.12
	moon.light_volumetric_fog_energy = 0.25
	_water()
	_causeway()
	_great_tree()
	_far_shore()
	guests = MountainGuests.new()
	add_child(guests)
	Settings.changed.connect(_follow_settings)
	_follow_settings()


static func shader(file: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(STAGE % file)
	for u: Dictionary in mat.shader.get_shader_uniform_list():
		if u["name"] == "grain":
			mat.set_shader_parameter("grain", load(Scenery.GRAIN))
	return mat


func _night(env: Environment) -> void:
	sky = shader("vow_sky")
	sky.set_shader_parameter("moon_way", MOON_WAY.normalized())
	env.sky.sky_material = sky
	env.glow_intensity = 1.0
	env.glow_bloom = 0.04
	env.fog_aerial_perspective = 0.2
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.0


# ------------------------------------------------------------ the lake

func _water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	var p := PlaneMesh.new()
	p.size = Vector2(1400, 1400)
	mi.mesh = p
	lake = shader("mirror_lake")
	mi.material_override = lake
	mi.layers = WATER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = Vector3(0, WATER_Y, -300)


## The mirror is drawn only when the Graphics quality setting has mirrors.
func _follow_settings() -> void:
	var on: bool = Settings.data.extra_scenery and Graphics.current().mirrors and DisplayServer.get_name() != "headless"
	if on and _mirror == null:
		_mirror = SubViewport.new()
		_mirror.use_hdr_2d = true
		_mirror.positional_shadow_atlas_size = 0
		_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_mirror)
		_mirror_eye = Camera3D.new()
		_mirror_eye.cull_mask = 0xFFFFF & ~WATER_LAYER
		_mirror_eye.environment = _plain_air()
		_mirror.add_child(_mirror_eye)
		_mirror_eye.current = true
		lake.set_shader_parameter("mirror", _mirror.get_texture())
	elif not on and _mirror != null:
		_mirror.queue_free()
		_mirror = null
		_mirror_eye = null
	lake.set_shader_parameter("has_mirror", on)


## The mirror sees the same sky, without the costly air and without changing the colours twice.
func _plain_air() -> Environment:
	var e := _environment.duplicate() as Environment
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.ssr_enabled = false
	e.glow_enabled = false
	e.volumetric_fog_enabled = false
	e.adjustment_enabled = false
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	return e


func _look_from_below() -> void:
	var eye := get_viewport().get_camera_3d()
	if _mirror == null or eye == null:
		return
	var size := Vector2i(Vector2(get_window().size) * MIRROR_SHARE)
	if _mirror.size != size and size.x > 8:
		_mirror.size = size
	var at := eye.global_position
	at.y = 2.0 * WATER_Y - at.y
	var ahead := -eye.global_basis.z
	ahead.y = -ahead.y
	# Seen this way the picture is upside down, which the water's shader turns back.
	_mirror_eye.look_at_from_position(at, at + ahead)
	_mirror_eye.fov = eye.fov
	_mirror_eye.far = eye.far


# ------------------------------------------------------------ stones

## Flat slabs from the gate out over the water, and a pair of standing stones every few steps.
func _causeway() -> void:
	var s := Sculpt.new(91)
	s.floor_dark = 0.0
	var z := 6.5
	while z < 88.0:
		var deep := s.rng.randf_range(1.5, 2.3)
		if s.rng.randf() > 0.07:
			s.box(Vector3(s.rng.randf_range(2.6, 3.3), 0.5, deep), Vector3(s.rng.randf_range(-0.2, 0.2), -0.92 + s.rng.randf_range(-0.05, 0.03), z + deep * 0.5), s.vary(STONE, 0.15), Vector3(s.rng.randf_range(-2, 2), s.rng.randf_range(-5, 5), s.rng.randf_range(-2, 2)), Vector2(0.95, 0.92))
		z += deep + s.rng.randf_range(0.10, 0.4)
	for i in STONE_PAIRS:
		var at := FIRST_STONE + i * STONE_STEP
		var mat := shader("vow_glow")
		stone_marks.append(mat)
		for side: float in [-1.0, 1.0]:
			_marked_stone(s, Vector3(side * (3.3 + s.rng.randf() * 0.5), -1.6, at + side * 0.8), s.rng.randf_range(3.6, 4.8), s.rng.randf_range(1.0, 1.35), side * -9.0, Vector2(s.rng.randf_range(-4, 4), side * s.rng.randf_range(-7, 3)), mat, i * 2 + int(side > 0.0))
			Props.rocks(s, Vector3(side * 4.6, -1.15, at + 0.6), 0.5, 4, STONE.darkened(0.2))
	s.commit(self, 0.5)


func _marked_stone(s: Sculpt, at: Vector3, height: float, width: float, turn: float, lean: Vector2, mat: ShaderMaterial, seed_value: int) -> void:
	Props.standing_stone(s, at, height, width, STONE, "", Color(0, 0, 0, 0), turn, lean)
	marks_on(self, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(lean.x)) * Basis(Vector3.BACK, deg_to_rad(lean.y)), at), height, width, mat, seed_value)


## A column of vow marks on a standing stone's face, in a material of its own so it can light up.
static func marks_on(parent: Node, place: Transform3D, height: float, width: float, mat: Material, first: int) -> void:
	var g := Sculpt.new(5 + first)
	g.layer = Sculpt.Layer.GLOW
	var h := height * 0.17
	for i in 3:
		VowMarks.mark(g, first + i * 5, Vector3(0, height * 0.36 + i * h, width * 0.31 + 0.05), h * 0.78, Color.WHITE, 0.075)
	var mi := MeshInstance3D.new()
	mi.mesh = g.mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.transform = place


# ------------------------------------------------------------ the tree

func _great_tree() -> void:
	var root := Node3D.new()
	root.name = "GreatHawthorn"
	add_child(root)
	root.position = TREE_AT
	tree = shader("great_tree")
	tree.set_shader_parameter("picture", load("res://assets/scans/bark/color.jpg"))
	var body := (load(TREE) as PackedScene).instantiate()
	root.add_child(body)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = tree if String(mi.name).begins_with("Wood") else shader("great_ribbon")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 6.0
	# The hill it grips.
	var s := Sculpt.new(97)
	s.floor_dark = 0.0
	s.ground(Rect2(TREE_AT.x - 110, TREE_AT.z - 60, 220, 130), 4.0, _hill_height,
		func(x: float, z: float) -> Color: return Color(0.10, 0.12, 0.09).lerp(Color(0.16, 0.15, 0.11), Scenery.blotch(x, z, 9.0)))
	s.commit(self, 0.2, 1.8, false)
	# The door: a bright arch in the hollow, a wide soft glow before it, and real light on the hill.
	_door(root, Vector3(0, 5.6, 7.4), Vector2(7.4, 13.0), 3.4, 0.22)
	_door(root, Vector3(0, 7.5, 10.5), Vector2(19.0, 22.0), 0.34, 1.0)
	var l := OmniLight3D.new()
	l.light_color = DOOR
	l.light_energy = 26.0
	l.omni_range = 75.0
	l.omni_attenuation = 1.1
	root.add_child(l)
	l.position = Vector3(0, 6, 17)
	_hang_lights(root)


static func _hill_height(x: float, z: float) -> float:
	var d := Vector2((x - TREE_AT.x) * 0.72, z - TREE_AT.z).length()
	var bumps := 0.7 * sin(x * 0.19) * sin(z * 0.23 + 1.0) + 0.35 * sin(x * 0.51 + z * 0.37)
	return TREE_AT.y - 1.2 + bumps - 7.0 * smoothstep(20.0, 62.0, d)


func _door(root: Node3D, at: Vector3, size: Vector2, energy: float, soft: float) -> void:
	var mat := shader("door_light")
	mat.set_shader_parameter("color", DOOR)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("soft", soft)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = at


func _hang_lights(root: Node3D) -> void:
	var places: Array = ((load(LIGHTS) as JSON).data as Dictionary)["lights"]
	root.add_child(far_lights(places, 0.5, Color(1.0, 0.62, 0.26), 2.4))


## Many small lights in one drawing: [x, y, z] places.
static func far_lights(places: Array, size: float, color: Color, energy: float) -> MultiMeshInstance3D:
	var mat := shader("vow_light")
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("energy", energy)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = places.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in places.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(places[i][0], places[i][1], places[i][2])))
		mm.set_instance_custom_data(i, Color(rng.randf(), pow(rng.randf(), 3.0), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	return mi


# ------------------------------------------------------------ far away

## Hawmoor's windows on the left shore, black hills all round, and mist lying on the water.
func _far_shore() -> void:
	var s := Sculpt.new(99)
	s.floor_dark = 0.0
	Scenery.mountains(s, Vector3(0, -6, 0), 430.0, 74.0, 9, Color(0.09, 0.11, 0.14), Color(0.30, 0.35, 0.42), 196.0, 344.0)
	s.ground(Rect2(-190, -150, 130, 90), 5.0, _town_height,
		func(_x: float, _z: float) -> Color: return Color(0.08, 0.10, 0.08))
	var windows: Array = []
	for i in 9:
		var x := -84.0 - i * 9.5 + s.rng.randf_range(-3, 3)
		var z := -104.0 + s.rng.randf_range(-16, 14)
		var y := _town_height(x, z) - 0.3
		CourtProps.round_house(s, Vector3(x, y, z), s.rng.randf_range(-40, 50))
		for k in 2:
			windows.append([x + s.rng.randf_range(-2, 2), y + s.rng.randf_range(1.4, 2.4), z + 4.2])
	CourtProps.round_tower(s, Vector3(-118, _town_height(-118, -118), -118), 21.0, 2.6, DOOR)
	s.commit(self, 0.2, 1.8, false)
	add_child(far_lights(windows, 0.5, Color(1.0, 0.64, 0.3), 2.0))
	var fog := Color(0.34, 0.46, 0.58, 0.085)
	for bank: Array in [[Vector3(0, 1.2, -62), Vector3(170, 2.0, 70), 34, Vector2(12, 24)], [Vector3(6, 2.5, -138), Vector3(190, 3.0, 40), 26, Vector2(16, 34)], [Vector3(-6, 0.2, 34), Vector3(70, 0.8, 60), 22, Vector2(6, 12)]]:
		Scenery.motes(self, bank[0], bank[1], bank[2], {"color": fog, "end": Color(fog, 0.05), "travel": Vector3(7, 0.2, 2), "wander": 1.2, "life": 30.0, "size": bank[3], "grow": 1.25, "far": 500.0})


static func _town_height(x: float, z: float) -> float:
	var d := Vector2((x + 125.0) / 62.0, (z + 108.0) / 40.0).length()
	return 2.2 - 6.0 * smoothstep(0.45, 1.0, d) + 0.5 * sin(x * 0.2) * sin(z * 0.17)


# ------------------------------------------------------------ moods

## Turns the light and the air to a class, over `seconds`.
func show_mood(m: StageMood, seconds: float = 1.2) -> void:
	var before := mood
	mood = m
	if _mood_tween != null:
		_mood_tween.kill()
	if before == null or seconds <= 0.0:
		_tint(m, m, 1.0)
	else:
		_mood_tween = create_tween()
		_mood_tween.tween_method(func(t: float) -> void: _tint(before, m, t), 0.0, 1.0, seconds)
	if air != null:
		air.queue_free()
	air = Node3D.new()
	add_child(air)
	_fill_air(m)


func _tint(a: StageMood, b: StageMood, t: float) -> void:
	sky.set_shader_parameter("aurora_low", a.aurora_low.lerp(b.aurora_low, t))
	sky.set_shader_parameter("aurora_high", a.aurora_high.lerp(b.aurora_high, t))
	sky.set_shader_parameter("aurora", lerpf(a.aurora, b.aurora, t))
	sky.set_shader_parameter("moon_color", a.moon.lerp(b.moon, t))
	var accent := a.accent.lerp(b.accent, t)
	tree.set_shader_parameter("accent", accent)
	lake.set_shader_parameter("ring_color", accent)
	gate_marks.set_shader_parameter("color", accent)


func _fill_air(m: StageMood) -> void:
	var c := m.accent
	match m.air:
		StageMood.Air.STORM:
			# Rain that slants in the wind, and sparks that jump off the stones.
			Scenery.motes(air, Vector3(0, 6, 1), Vector3(13, 1, 9), 200, {"color": Color(0.62, 0.74, 0.95, 0.5), "travel": Vector3(-1.4, -9, 0.3), "wander": 0.0, "life": 0.9, "size": Vector2(0.016, 0.03), "hard": 0.2})
			Scenery.motes(air, Vector3(0, 0.3, 0), Vector3(3.4, 0.4, 2.6), 26, {"color": c, "bright": 7.0, "travel": Vector3(0, 1.5, 0), "wander": 0.7, "life": 1.1, "size": Vector2(0.012, 0.03), "hard": 0.7})
		StageMood.Air.GRAVE:
			# Cold mist over the slabs and pale ash that rises out of it.
			Scenery.motes(air, Vector3(0, 0.1, -0.6), Vector3(8, 0.3, 5), 20, {"color": Color(c.r * 0.5, c.g * 0.6, c.b * 0.6, 0.09), "travel": Vector3(0.7, 0.25, 0.3), "wander": 0.5, "life": 9.0, "size": Vector2(1.0, 2.0), "grow": 1.5})
			Scenery.motes(air, Vector3(0, 0.0, 0), Vector3(7, 0.4, 5), 60, {"color": c, "bright": 3.5, "travel": Vector3(0.2, 2.4, 0), "wander": 0.35, "life": 6.0, "size": Vector2(0.015, 0.045), "hard": 0.3})
		StageMood.Air.GROVE:
			Scenery.fireflies(air, Vector3(0, 1.2, -0.5), Vector3(9, 2.4, 6), 46, c, Vector2(0.03, 0.08))
			Scenery.motes(air, Vector3(1.5, 4.2, -1), Vector3(9, 1, 6), 34, {"color": Color(0.85, 0.52, 0.2, 0.9), "end": Color(0.6, 0.2, 0.1, 0.0), "travel": Vector3(-2.4, -4.4, 0.8), "wander": 0.6, "life": 8.0, "size": Vector2(0.04, 0.085), "hard": 0.75})
		StageMood.Air.TIDE:
			# Water that forgot to fall: drops hang and climb, with sea mist behind.
			Scenery.motes(air, Vector3(0, -0.4, 0.2), Vector3(8, 0.4, 6), 90, {"color": Color(c, 0.85), "bright": 1.6, "travel": Vector3(0.3, 3.4, 0), "wander": 0.18, "life": 7.0, "size": Vector2(0.02, 0.06), "hard": 0.65})
			Scenery.motes(air, Vector3(0, 0.3, -2), Vector3(12, 0.6, 5), 20, {"color": Color(0.3, 0.55, 0.6, 0.085), "travel": Vector3(2.5, 0.2, 0.4), "wander": 0.5, "life": 12.0, "size": Vector2(1.4, 2.8), "grow": 1.4})
		StageMood.Air.GRIEF:
			# Petals of light that fall upward, slowly, round whoever carries them.
			Scenery.motes(air, Vector3(0, 0.6, 0), Vector3(4.5, 1.2, 3.5), 60, {"color": c, "bright": 3.0, "travel": Vector3(0, 2.2, 0), "wander": 0.9, "life": 7.0, "size": Vector2(0.02, 0.055), "hard": 0.5})
			Scenery.motes(air, Vector3(0, 0.1, -0.8), Vector3(9, 0.3, 5), 16, {"color": Color(0.35, 0.16, 0.4, 0.09), "travel": Vector3(-0.6, 0.3, 0.2), "wander": 0.6, "life": 10.0, "size": Vector2(1.2, 2.2), "grow": 1.4})
		_:
			Scenery.motes(air, Vector3(0, 0.2, 0), Vector3(6, 0.4, 5), 40, {"color": c, "bright": 4.0, "travel": Vector3(0.4, 2.2, 0.1), "wander": 0.4, "life": 5.0, "size": Vector2(0.012, 0.03), "hard": 0.5})


# ------------------------------------------------------------ things that happen

## Rings run out over the lake from the hero's feet.
func ripple() -> void:
	_ring = 0.0


## Lightning far off, over the lake. Only the Stormcaller brings it, or a caller who wants drama.
func strike() -> void:
	var x := randf_range(-130.0, 150.0)
	var foot := Vector3(x, WATER_Y, randf_range(-170.0, -120.0))
	var top := foot + Vector3(randf_range(-25, 25), 85, -10)
	var way := (foot + Vector3(0, 60, 0)).normalized()
	sky.set_shader_parameter("flash_way", way)
	_flash = 1.0
	Fx.lightning(self, top, foot, Color(0.6, 0.75, 1.0), 0.5)


## Light climbs the Great Hawthorn: 0 is asleep, 1 is lit to the tips.
func wake_tree(seconds: float) -> void:
	create_tween().tween_method(func(t: float) -> void: tree.set_shader_parameter("wake", t), 0.0, 1.0, seconds)


func _process(delta: float) -> void:
	_look_from_below()
	if _ring >= 0.0:
		_ring += delta * 11.0
		lake.set_shader_parameter("ring_far", _ring)
		lake.set_shader_parameter("ring_strength", maxf(0.0, 1.0 - _ring / 46.0))
		if _ring > 46.0:
			_ring = -1.0
	if mood != null and mood.air == StageMood.Air.STORM:
		_bolt_in -= delta
		if _bolt_in <= 0.0:
			_bolt_in = randf_range(3.5, 9.0)
			strike()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 2.2)
		# It flickers twice, as real lightning does.
		sky.set_shader_parameter("flash", _flash * (0.6 + 0.4 * sin(_flash * 21.0)) * 1.6)

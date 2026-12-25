class_name Scenery
extends RefCounted
## Sets a level's stage: sky, light, water, grass, smoke and glow, all from cheap pieces.
## Things that are only nice to have (grass, smoke, mist, birds) join the group "scenery_extra",
## which the "Extra scenery" setting can switch off for a slow laptop (environment-art spec E6).

const EXTRA := &"scenery_extra"
const GRAIN := "res://assets/scenery/grain.png"
const MOTES := preload("res://assets/scenery/motes.gdshader")
const WATER := preload("res://assets/scenery/water.gdshader")
const SKY := preload("res://assets/scenery/sky.gdshader")
const AURORA := preload("res://assets/scenery/aurora.gdshader")
const PORTAL := preload("res://assets/scenery/portal.gdshader")
const HALO := preload("res://assets/scenery/halo.gdshader")
const SHAFT := preload("res://assets/scenery/shaft.gdshader")


static func mood(id: String) -> SceneryMood:
	return load("res://data/scenery/%s.tres" % id) as SceneryMood


## Marks something as nice to have, and hides it right away if the setting is off.
static func extra(n: Node3D) -> Node3D:
	n.add_to_group(EXTRA)
	n.visible = Settings.data.extra_scenery
	return n


# ------------------------------------------------------------ light and air

## Sky, sun and fog from a mood file. Returns the WorldEnvironment.
static func stage(parent: Node, m: SceneryMood) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# Works the light out over several frames, so a changing sky never makes the game stutter.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	var mat := ShaderMaterial.new()
	mat.shader = SKY
	mat.set_shader_parameter("grain", load(GRAIN))
	apply_sky(mat, m)
	sky.sky_material = mat
	env.sky = sky
	# Half of the soft light comes from the sky itself: cool from above, warmer from the ground.
	# That keeps shadows coloured instead of grey, on characters too.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.5
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.15
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.25
	env.adjustment_enabled = true
	apply_air(env, m)
	RenderingServer.global_shader_parameter_set(&"scenery_clouds", m.cloud_shadows)
	var we := SceneryAir.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = m.sun_color
	sun.light_energy = m.sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.5
	sun.rotation_degrees = Vector3(m.sun_angle.x, m.sun_angle.y, 0)
	parent.add_child(sun)
	return we


## The sky's colours. Changing them makes Godot work out the sky's light again.
static func apply_sky(mat: ShaderMaterial, m: SceneryMood) -> void:
	mat.set_shader_parameter("top", m.sky_top)
	mat.set_shader_parameter("middle", m.sky_middle)
	mat.set_shader_parameter("horizon", m.sky_horizon)
	mat.set_shader_parameter("below", m.sky_below)
	mat.set_shader_parameter("cloud_light", m.cloud_light)
	mat.set_shader_parameter("cloud_dark", m.cloud_dark)
	mat.set_shader_parameter("cloud_cover", m.cloud_cover)
	mat.set_shader_parameter("stars", m.stars)
	mat.set_shader_parameter("sun_glow", m.sun_glow)


## Soft light, fog and picture settings (see MoodPath).
static func apply_air(env: Environment, m: SceneryMood) -> void:
	env.ambient_light_color = m.ambient_color
	env.ambient_light_energy = m.ambient_energy
	env.fog_light_color = m.fog_color
	env.fog_density = m.fog_density
	env.fog_sky_affect = m.fog_on_sky
	env.tonemap_exposure = m.exposure
	env.adjustment_saturation = m.saturation
	env.adjustment_contrast = m.contrast


## A small warm (or cold) light with no shadow. It fades out far away, so distant ones cost nothing.
static func lamp(parent: Node, at: Vector3, color: Color, energy: float = 2.0, reach: float = 10.0, glow: float = 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_specular = 0.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 12.0
	parent.add_child(l)
	l.position = at
	if glow > 0.0:
		halo(parent, at, color, reach * 0.17, 0.16 * glow)
	return l


## A soft glow in the air, for lamps and fires.
static func halo(parent: Node, at: Vector3, color: Color, size: float, strength: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = HALO
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("strength", strength)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -size, Vector3.ONE * size * 2.0)
	mi.visibility_range_end = 72.0
	parent.add_child(mi)
	mi.position = at
	extra(mi)


## The glow around the lantern on a Props.lantern_post with the same place and turn.
static func post_glow(parent: Node, at: Vector3, turn: float, color: Color) -> void:
	halo(parent, at + Vector3(0, 2.75, 0.72).rotated(Vector3.UP, deg_to_rad(turn)), color, 1.5, 0.32)


## A beam of light from `top` down to `foot`, widening on the way, with dust drifting in it.
static func shaft(parent: Node, top: Vector3, foot: Vector3, color: Color, strength: float = 0.2, wide: float = 2.0) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = wide * 0.45
	cone.bottom_radius = wide
	cone.height = top.distance_to(foot)
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT
	mat.set_shader_parameter("grain", load(GRAIN))
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("strength", strength)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	parent.add_child(mi)
	var up := (top - foot).normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), (top + foot) * 0.5)
	extra(mi)
	motes(parent, foot.lerp(top, 0.35), Vector3(wide, foot.distance_to(top) * 0.5, wide), 14, {"color": Color(color, 0.8), "travel": Vector3(0.2, -0.6, 0.1), "wander": 0.5, "life": 9.0, "size": Vector2(0.02, 0.05), "hard": 0.4, "far": 40.0})


# ------------------------------------------------------------ water

## The look for a sheet of water `size` metres across (x and z).
static func water_material(size: Vector2, deep: Color, shallow: Color, foam: float = 1.0, max_alpha: float = 0.62, ripple: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("grain", load(GRAIN))
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("foam_amount", foam)
	m.set_shader_parameter("max_alpha", max_alpha)
	m.set_shader_parameter("ripple", ripple)
	m.set_shader_parameter("half_size", size * 0.5)
	return m


static func water_mesh(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	p.subdivide_width = clampi(int(size.x / 0.9), 2, 70)
	p.subdivide_depth = clampi(int(size.y / 0.9), 2, 70)
	return p


## Open sea: only to look at. `shoreline` off joins it to another sheet without a line of foam.
static func sea(parent: Node, center: Vector3, size: Vector2, deep: Color, shallow: Color, shoreline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = water_mesh(size)
	mi.material_override = water_material(size, deep, shallow, 0.8, 0.93, 1.6)
	(mi.material_override as ShaderMaterial).set_shader_parameter("shoreline", 1.0 if shoreline else 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = center
	return mi


# ------------------------------------------------------------ many small things

## Copies of one mesh at many places, drawn in patches so patches behind you or far away are skipped.
static func scatter(parent: Node, mesh: Mesh, places: Array[Transform3D], tints: Array[Color] = [], patch: float = 24.0, view_distance: float = 60.0, shadows: bool = false, is_extra: bool = true) -> void:
	var patches: Dictionary = {}
	for i in places.size():
		var o := places[i].origin
		var key := Vector2i(floori(o.x / patch), floori(o.z / patch))
		if not patches.has(key):
			patches[key] = []
		(patches[key] as Array).append(i)
	for key: Vector2i in patches:
		var ids: Array = patches[key]
		var center := Vector3((key.x + 0.5) * patch, 0, (key.y + 0.5) * patch)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not tints.is_empty()
		mm.mesh = mesh
		mm.instance_count = ids.size()
		for k in ids.size():
			var t := places[ids[k]]
			t.origin -= center
			mm.set_instance_transform(k, t)
			if mm.use_colors:
				mm.set_instance_color(k, tints[ids[k]])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if view_distance > 0.0:
			mi.visibility_range_end = view_distance + patch * 0.7
		parent.add_child(mi)
		mi.position = center
		if is_extra:
			extra(mi)


## Grass over a rectangle. `where(x, z)` returns how thick it grows there, 0 (none) to 1,
## and `height(x, z)` how high the ground is.
static func grass(parent: Node, area: Rect2, per_square_metre: float, where: Callable, color: Color, seed_value: int = 5, tall: float = 0.42, height: Callable = Callable()) -> void:
	var s := Sculpt.new(seed_value)
	s.layer = Sculpt.Layer.SWAY
	for i in 4:
		Props.grass_tuft(s, Vector3(s.rng.randf_range(-0.22, 0.22), 0, s.rng.randf_range(-0.22, 0.22)), tall * s.rng.randf_range(0.7, 1.1), Color(1, 1, 1), 2)
	# Grass is lit as if it all faced up, so it blends with the ground.
	var buf := s._buffers[Sculpt.Layer.SWAY]
	for i in buf.normals.size():
		buf.normals[i] = Vector3.UP
	var mesh := s.mesh()
	mesh.surface_set_material(0, Sculpt.material(Sculpt.Layer.SWAY, 1.0))
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in int(area.get_area() * per_square_metre):
		var x := area.position.x + rng.randf() * area.size.x
		var z := area.position.y + rng.randf() * area.size.y
		var k: float = where.call(x, z)
		if rng.randf() >= k:
			continue
		var y: float = height.call(x, z) if height.is_valid() else 0.0
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.65, 1.25) * lerpf(0.7, 1.0, k)), Vector3(x, y, z)))
		var v := rng.randf_range(0.82, 1.18)
		tints.append(Color(color.r * v * rng.randf_range(0.92, 1.12), color.g * v, color.b * v))
	scatter(parent, mesh, places, tints, 20.0, 42.0)


# ------------------------------------------------------------ drifting dots

## Soft dots that drift from a box around `at`. See motes.gdshader. `look` can set: color, end,
## bright, travel, wander, life, grow, hard, size (min, max).
static func motes(parent: Node, at: Vector3, box: Vector3, count: int, look: Dictionary) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = _fog_proof_motes() if look.get("through_fog", false) else MOTES
	var color: Color = look.get("color", Color.WHITE)
	mat.set_shader_parameter("start_color", color)
	mat.set_shader_parameter("end_color", look.get("end", Color(color, 0.0)))
	mat.set_shader_parameter("brightness", look.get("bright", 1.0))
	var travel: Vector3 = look.get("travel", Vector3(0, 1, 0))
	mat.set_shader_parameter("travel", travel)
	mat.set_shader_parameter("wander", look.get("wander", 0.3))
	mat.set_shader_parameter("life", look.get("life", 4.0))
	mat.set_shader_parameter("grow", look.get("grow", 1.0))
	mat.set_shader_parameter("hardness", look.get("hard", 0.0))
	mat.set_shader_parameter("ground_fade", look.get("ground_fade", 0.0))
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	var size: Vector2 = look.get("size", Vector2(0.1, 0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at) + count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-0.5, 0.5) * box.x, rng.randf_range(-0.5, 0.5) * box.y, rng.randf_range(-0.5, 0.5) * box.z)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf_range(size.x, size.y), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(-box * 0.5, box).merge(AABB(-box * 0.5 + travel, box)).grow(size.y * maxf(look.get("grow", 1.0), 1.0) + 1.0)
	mi.visibility_range_end = look.get("far", 90.0)
	parent.add_child(mi)
	mi.position = at
	extra(mi)
	return mi


static var _fog_proof: Shader = null

## The same dots, but fog doesn't hide them: wisps and lanterns seen through a bog's murk.
static func _fog_proof_motes() -> Shader:
	if _fog_proof == null:
		_fog_proof = Shader.new()
		_fog_proof.code = MOTES.code.replace("render_mode unshaded", "render_mode fog_disabled, unshaded")
	return _fog_proof


static func embers(parent: Node, at: Vector3, color: Color = Color(1.0, 0.55, 0.2)) -> void:
	motes(parent, at, Vector3(0.6, 0.2, 0.6), 9, {"color": color, "bright": 2.2, "travel": Vector3(0.3, 2.6, 0.1), "wander": 0.25, "life": 2.6, "size": Vector2(0.04, 0.09), "hard": 0.4, "far": 45.0})


static func smoke(parent: Node, at: Vector3, color: Color = Color(0.45, 0.42, 0.45, 0.32), rise: float = 5.0) -> void:
	motes(parent, at, Vector3(0.3, 0.1, 0.3), 10, {"color": color, "travel": Vector3(1.6, rise, 0.7), "wander": 0.3, "life": 8.0, "size": Vector2(0.7, 1.1), "grow": 3.2})


## Slow banks of mist lying over the ground.
static func mist(parent: Node, at: Vector3, box: Vector3, count: int, color: Color, size: Vector2 = Vector2(5, 9)) -> void:
	motes(parent, at, box, count, {"color": color, "end": Color(color, color.a * 0.6), "travel": Vector3(3.0, 0.15, 1.0), "wander": 0.8, "life": 22.0, "size": size, "grow": 1.25, "far": 110.0, "ground_fade": 1.3})


static func fireflies(parent: Node, at: Vector3, box: Vector3, count: int, color: Color, size: Vector2 = Vector2(0.06, 0.12), through_fog: bool = false) -> void:
	motes(parent, at, box, count, {"color": color, "through_fog": through_fog, "bright": 2.4, "travel": Vector3(0, 0.5, 0), "wander": 0.9, "life": 6.0, "size": size, "hard": 0.35, "far": 70.0})


static func drips(parent: Node, at: Vector3, box: Vector3, count: int) -> void:
	motes(parent, at, box, count, {"color": Color(0.65, 0.8, 0.9, 0.7), "travel": Vector3(0, -at.y, 0), "wander": 0.0, "life": 1.5, "size": Vector2(0.05, 0.09), "hard": 0.5, "far": 40.0})


## Gulls (or crows) circling over a point. They have no brain: a slow turning pivot.
static func birds(parent: Node, at: Vector3, radius: float, count: int, color: Color, seconds_per_lap: float = 24.0) -> void:
	var s := Sculpt.new(3)
	s.layer = Sculpt.Layer.SWAY
	for side: float in [-1.0, 1.0]:
		s.sway(0.0)
		s.quad(Vector3(0, 0, -0.16), Vector3(0, 0, 0.16), Vector3(side * 0.5, 0.2, 0.1), Vector3(side * 0.5, 0.2, -0.12), color)
		s.tri(Vector3(side * 0.5, 0.2, 0.1), Vector3(side * 1.15, 0.08, -0.12), Vector3(side * 0.5, 0.2, -0.12), color.darkened(0.25))
	s.tri(Vector3(-0.08, 0, 0.35), Vector3(0.08, 0, 0.35), Vector3(0, 0, -0.42), color)
	var mesh := s.mesh()
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	for i in count:
		var b := MeshInstance3D.new()
		b.mesh = mesh
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / count + s.rng.randf() * 0.8
		b.position = Vector3(cos(a) * radius * s.rng.randf_range(0.6, 1.1), s.rng.randf_range(-2.5, 2.5), sin(a) * radius * s.rng.randf_range(0.6, 1.1))
		b.rotation = Vector3(0, -a, 0.35)
		pivot.add_child(b)
	extra(pivot)
	var tw := pivot.create_tween().set_loops()
	tw.tween_property(pivot, "rotation:y", -TAU, seconds_per_lap).from(0.0)


## Northern lights: a few tall curtains far away.
static func aurora(parent: Node, at: Vector3, strength: float = 0.5, low: Color = Color(0.2, 0.95, 0.6), high: Color = Color(0.35, 0.3, 0.9)) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = AURORA
	mat.set_shader_parameter("grain", load(GRAIN))
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("high", high)
	for band in 2:
		var pts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 41:
			var t := i / 40.0
			var x := (t - 0.5) * 420.0
			var z := sin(t * 7.0 + band * 2.0) * 22.0 - band * 40.0
			var y := sin(t * 5.0 + band) * 8.0 + band * 14.0
			pts.append_array([Vector3(x, y, z), Vector3(x, y + 75.0, z - 12.0)])
			uvs.append_array([Vector2(t + band * 0.37, 1.0), Vector2(t + band * 0.37, 0.0)])
			if i < 40:
				idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
		if band == 1:
			for i in uvs.size():
				uvs[i].x = clampf(uvs[i].x - 0.37, 0.0, 1.0)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		mi.position = at
		extra(mi)


# ------------------------------------------------------------ land

## Gentle hills: 0 inside `flat_area`, rising outside it. Used for the land around a level.
static func hill(x: float, z: float, flat_area: Rect2, rise: float, reach: float, bumps: float) -> float:
	var dx := maxf(maxf(flat_area.position.x - x, x - flat_area.end.x), 0.0)
	var dz := maxf(maxf(flat_area.position.y - z, z - flat_area.end.y), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d <= 0.0:
		return 0.0
	var t := smoothstep(0.0, reach, d)
	return t * rise * (0.75 + 0.25 * sin(x * 0.05 + 1.0) * cos(z * 0.045)) + minf(d * 0.2, 1.0) * bumps * (sin(x * 0.23 + z * 0.11) + sin(z * 0.31 - x * 0.17))


## Smooth 0 to 1 noise for colouring ground.
static func blotch(x: float, z: float, size: float = 6.0) -> float:
	var a := x / size
	var b := z / size
	return clampf(0.5 + 0.28 * sin(a * 1.7 + sin(b * 1.3) * 1.5) + 0.28 * sin(b * 1.9 + sin(a * 0.9 + 2.0) * 1.7), 0.0, 1.0)


## Faraway mountains around a level, from `from_deg` to `to_deg` around `center`. Each one is a main
## peak with lower shoulders, cut by ridges and gullies that run down from the tops.
## `foot` is the colour of the wooded slopes at the bottom; leave it out for bare rock.
static func mountains(s: Sculpt, center: Vector3, radius: float, height: float, count: int, rock: Color, snow: Color, from_deg: float = 0.0, to_deg: float = 360.0, foot: Color = Color(0, 0, 0, 0)) -> void:
	for i in count:
		var a := deg_to_rad(lerpf(from_deg, to_deg, (i + s.rng.randf_range(0.2, 0.8)) / count))
		var r := radius * s.rng.randf_range(0.9, 1.25)
		var h := height * s.rng.randf_range(0.5, 1.15)
		var at := center + Vector3(cos(a) * r, -3.0, sin(a) * r)
		_mountain(s, at, h, h * s.rng.randf_range(1.0, 1.5), a, rock, snow, foot)


const PEAK_SIDES := 34
const PEAK_RINGS := 13

## One mountain. `outward` is the direction away from the level: the back is never seen, so it is
## left out. Its triangles go into the front instead.
static func _mountain(s: Sculpt, at: Vector3, h: float, w: float, outward: float, rock: Color, snow: Color, foot: Color) -> void:
	# The main peak and its shoulders: x and z from the middle, height, width.
	var peaks: Array[Vector4] = [Vector4(0, 0, h, w)]
	for k in 3:
		var b := outward + PI + s.rng.randf_range(-1.7, 1.7)
		var far := w * s.rng.randf_range(0.28, 0.5)
		peaks.append(Vector4(cos(b) * far, sin(b) * far, h * s.rng.randf_range(0.5, 0.78), w * s.rng.randf_range(0.45, 0.62)))
	var noise := FastNoiseLite.new()
	noise.seed = s.rng.randi() % 100000
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	noise.frequency = 2.1 / w
	# The crest runs sideways as seen from the level, so the top is a jagged edge and not one point.
	var crest := Vector2.from_angle(outward + PI * 0.5 + s.rng.randf_range(-0.7, 0.7))
	var folds := s.rng.randi_range(5, 7)
	var turn := s.rng.randf() * TAU
	var lift := func(x: float, z: float) -> float:
		var top := 0.0
		for p in peaks:
			var off := Vector2(x - p.x, z - p.y)
			off -= crest * clampf(off.dot(crest), -p.w * 0.2, p.w * 0.12)
			var d := off.length() / p.w
			if d < 1.0:
				# Steep near the top, easing out at the foot.
				top = maxf(top, p.z * pow(1.0 - d, 1.25))
		var out := Vector2(x, z).length() / w
		var fold := absf(sin((atan2(z, x) + turn) * folds * 0.5 + out * 2.4))
		var rough := noise.get_noise_2d(x, z)
		var middle := sin(clampf(out, 0.0, 1.0) * PI)
		var teeth := rough * h * 0.11 * clampf(1.3 - out * 2.0, 0.0, 1.0)
		return maxf(top * (1.0 - middle * 0.34 * (1.0 - fold)) + rough * h * 0.15 * middle + teeth, 0.0)
	var rings: Array[PackedVector3Array] = []
	for iy in PEAK_RINGS + 1:
		var ring := PackedVector3Array()
		var out := pow(float(iy) / PEAK_RINGS, 1.15)
		for ix in PEAK_SIDES + 1:
			# From one side to the other, across the face that looks at the level.
			var b := outward + PI + lerpf(-2.0, 2.0, float(ix) / PEAK_SIDES)
			if iy > 0:
				b += s.rng.randf_range(-0.035, 0.035)
			var x := cos(b) * out * w
			var z := sin(b) * out * w
			ring.push_back(at + Vector3(x, lift.call(x, z), z))
		rings.append(ring)
	for iy in PEAK_RINGS:
		for ix in PEAK_SIDES:
			var p0 := rings[iy][ix]
			var p1 := rings[iy][ix + 1]
			var p2 := rings[iy + 1][ix + 1]
			var p3 := rings[iy + 1][ix]
			if iy > 0:
				_mountain_face(s, p0, p1, p2, at.y, h, rock, snow, foot, noise)
			_mountain_face(s, p0, p2, p3, at.y, h, rock, snow, foot, noise)


## Snow lies high up and on flatter ground, bare rock shows bands, and woods climb the lower slopes.
static func _mountain_face(s: Sculpt, a: Vector3, b: Vector3, c: Vector3, base: float, h: float, rock: Color, snow: Color, foot: Color, noise: FastNoiseLite) -> void:
	var n := (b - a).cross(c - a).normalized()
	var mid := (a + b + c) / 3.0
	var high := (mid.y - base) / h
	var patch := noise.get_noise_2d(mid.x * 1.9 + 400.0, mid.z * 1.9)
	var band := sin(mid.y * 0.55 + patch * 3.0)
	var color := rock.lightened(0.07) if band > 0.35 else rock.darkened(0.1) if band < -0.45 else rock
	# Steep faces are darker, clean rock.
	color = color.darkened(0.12 + 0.22 * clampf((0.62 - n.y) * 2.5, 0.0, 1.0))
	var cold := high * 1.15 + patch * 0.16 + (n.y - 0.6) * 0.5
	if cold > 0.52:
		color = snow if n.y > 0.4 else snow.lerp(rock, 0.38)
	elif cold > 0.47:
		color = color.lerp(snow, 0.35)
	elif foot.a > 0.0 and high + patch * 0.12 < 0.24:
		color = foot.lerp(rock, clampf(high * 2.6, 0.0, 0.6))
	s.tri(a, b, c, s.vary(color, 0.05))


## An unseen solid: a prop's shape for bumping into. Same layer as walls.
static func block(parent: Node, size: Vector3, center: Vector3, turn: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	parent.add_child(body)
	body.position = center
	body.rotation_degrees.y = turn
	return body


static func block_round(parent: Node, radius: float, height: float, base: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	shape.shape = c
	body.add_child(shape)
	parent.add_child(body)
	body.position = base + Vector3(0, height * 0.5, 0)
	return body

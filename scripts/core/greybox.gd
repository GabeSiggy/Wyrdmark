class_name Greybox
extends RefCounted
## Helpers for building placeholder levels out of boxes and cylinders.


static func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


## A solid box you can stand on or bump into.
static func box(parent: Node, size: Vector3, center: Vector3, color: Color, rotation_y_degrees: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	parent.add_child(body)
	body.position = center
	body.rotation_degrees.y = rotation_y_degrees
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material(color)
	body.add_child(mi)
	return body


## A solid upright cylinder (standing stones, posts, pillars).
static func pillar(parent: Node, radius: float, height: float, base: Vector3, color: Color, emission: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	parent.add_child(body)
	body.position = base + Vector3(0, height * 0.5, 0)
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.85
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = material(color, emission)
	body.add_child(mi)
	return body


## A decoration with no collision.
static func prop(parent: Node, mesh: Mesh, at: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(color, emission)
	parent.add_child(mi)
	mi.position = at
	return mi


static func label(parent: Node, text: String, at: Vector3, size: int = 64, color: Color = Color(1, 0.95, 0.8)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 10
	l.pixel_size = 0.01
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	l.position = at
	return l


## Sky, sun and fog for a stormy coast.
static func environment(parent: Node, sky_top: Color, horizon: Color, fog_density: float = 0.01, sun_energy: float = 1.0) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = sky_top
	mat.sky_horizon_color = horizon
	mat.ground_horizon_color = horizon.darkened(0.2)
	mat.ground_bottom_color = horizon.darkened(0.6)
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.fog_enabled = fog_density > 0.0
	env.fog_light_color = horizon
	env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50, -35, 0)
	parent.add_child(sun)

class_name WeaponBurst
extends Node3D
## What flies off when a weapon hits, and what drifts around it at rest (weapons spec W4, W5).
## Small and short, and never more than MOST at once, so a big pull stays readable and cheap.

const MOST := 8
const LIFE := 0.55
## style -> [pieces, box size (zero = a soft glow), speed, gravity, lifetime, solid colour or glow, spin]
const PIECES: Dictionary[int, Array] = {
	WeaponLook.Style.MARROW_REAPER: [13, Vector3(.014,.068,.021), 2.6, 2.4, .49, true, 320.0],
	WeaponLook.Style.EMBER_SENTENCE: [9, Vector3(.041,.10,.019), 4.7, -9.0, .44, true, 610.0],
	WeaponLook.Style.SUNSHARD: [12, Vector3(.011,.18,.013), 5.3, -.6, .32, true, 40.0],
	WeaponLook.Style.TIDEWING: [16, Vector3(.023,.082,.032), 3.4, -7.4, .46, true, 170.0],
	WeaponLook.Style.TWIN_REGENTS: [6, Vector3(.09,.012,.045), 3.2, -4.2, .52, true, 520.0],
	WeaponLook.Style.JADE_WAKE: [8, Vector3(.024,.05,.05), 3.9, .8, .36, true, 420.0],
	WeaponLook.Style.BLOOD_WAKE: [11, Vector3(.016,.106,.02), 4.6, -11.0, .41, true, 240.0],
	WeaponLook.Style.THE_KEELBREAKER: [9, Vector3.ZERO, 2.70, 1.5, 0.48, true, 120.0],
	WeaponLook.Style.WIDOWS_SOUND: [10, Vector3.ZERO, 2.83, 1.5, 0.48, true, 146.0],
	WeaponLook.Style.THE_DROWNED_CHOIR: [11, Vector3.ZERO, 2.96, 1.5, 0.48, true, 172.0],
	WeaponLook.Style.AMBERWAKE: [12, Vector3(0.065, 0.012, 0.11), 3.09, -3.1, 0.48, true, 198.0],
	WeaponLook.Style.ANTLER_CROWN: [13, Vector3(0.065, 0.012, 0.11), 3.22, -3.1, 0.48, true, 224.0],
	WeaponLook.Style.ORCHARD_OF_HOURS: [9, Vector3(0.065, 0.012, 0.11), 3.35, -3.1, 0.48, true, 250.0],
	WeaponLook.Style.THE_LAST_HARVEST: [10, Vector3(0.065, 0.012, 0.11), 3.48, -3.1, 0.48, true, 276.0],
	WeaponLook.Style.STILL_AUTUMN: [11, Vector3(0.065, 0.012, 0.11), 3.61, -3.1, 0.48, true, 302.0],
	WeaponLook.Style.GRAVETITHE: [12, Vector3(0.018, 0.13, 0.018), 3.74, 2.2, 0.48, true, 328.0],
	WeaponLook.Style.CINDER_MAW: [13, Vector3(0.018, 0.13, 0.018), 3.87, 2.2, 0.48, true, 354.0],
	WeaponLook.Style.THE_BLACK_BELFRY: [9, Vector3(0.018, 0.13, 0.018), 4.00, 2.2, 0.48, true, 380.0],
	WeaponLook.Style.PIKE_OF_THE_PYRE: [10, Vector3(0.018, 0.13, 0.018), 4.13, 2.2, 0.48, true, 406.0],
	WeaponLook.Style.SAINT_OF_ASH: [11, Vector3(0.018, 0.13, 0.018), 4.26, 2.2, 0.48, true, 432.0],
	WeaponLook.Style.BRIAR_CORSAIR: [12, Vector3(0.065, 0.012, 0.11), 4.39, -3.1, 0.48, true, 458.0],
	WeaponLook.Style.ASHEN_MUTINY: [13, Vector3(0.018, 0.13, 0.018), 4.52, 2.2, 0.48, true, 484.0],
	WeaponLook.Style.GLOAMING_BOUGH: [9, Vector3(0.065, 0.012, 0.11), 4.65, -3.1, 0.48, true, 510.0],
	WeaponLook.Style.WIDOW_LANTERN: [10, Vector3(0.018, 0.13, 0.018), 4.78, 2.2, 0.48, true, 536.0],
	WeaponLook.Style.GHOST: [12, Vector3.ZERO, 2.6, 1.8, 0.5, true, 0.0],
	WeaponLook.Style.THREAD: [11, Vector3(0.014, 0.19, 0.018), 3.1, 0.8, 0.4, true, 220.0],
	WeaponLook.Style.BRINE: [14, Vector3(0.028, 0.14, 0.028), 4.0, -6.0, 0.45, true, 300.0],
	WeaponLook.Style.SCRAP: [16, Vector3(0.014, 0.13, 0.014), 6.0, -14.0, 0.5, true, 700.0],
	WeaponLook.Style.WATER: [18, Vector3(0.03, 0.075, 0.03), 4.5, -12.0, 0.5, true, 200.0],
	WeaponLook.Style.LEAF: [12, Vector3(0.10, 0.008, 0.17), 3.4, -2.5, 0.55, false, 500.0],
	WeaponLook.Style.BONE: [12, Vector3(0.035, 0.12, 0.035), 4.2, -9.0, 0.5, false, 600.0],
	WeaponLook.Style.INK: [12, Vector3(0.025, 0.18, 0.025), 3.4, 0.8, 0.55, true, 160.0],
	WeaponLook.Style.STORM: [14, Vector3(0.018, 0.22, 0.018), 6.5, -3.0, 0.3, true, 900.0],
	WeaponLook.Style.LOCK: [9, Vector3(0.024, 0.13, 0.024), 4.8, -8.0, 0.35, true, 540.0],
	WeaponLook.Style.BALANCE: [8, Vector3(0.08, 0.014, 0.08), 2.4, 0.9, 0.5, true, 220.0],
	WeaponLook.Style.KNELL: [12, Vector3.ZERO, 3.5, 0.2, 0.55, true, 0.0],
	WeaponLook.Style.WISP: [9, Vector3.ZERO, 2.8, 3.6, 0.54, true, 0.0],
	WeaponLook.Style.GALE: [14, Vector3(0.016, 0.24, 0.016), 5.8, 1.8, 0.32, true, 600.0],
}
const BONE_WHITE := Color(0.86, 0.82, 0.7)

static var _alive: int = 0
var _age: float = 0.0
var _flash: MeshInstance3D
var _mat: StandardMaterial3D
var _size: float = 1.0


static func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


## A soft round dot that faces the camera.
static func _dot(color: Color, size: float) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := _glow_material(color)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	m.albedo_texture = t
	q.material = m
	return q


static func _leaf(tint: Color, size: float) -> Mesh:
	# Two folded halves taper into a single point. Keep the old particle bounds.
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1,1]:
		var mid := Vector3(0,.004,.012)
		var root := Vector3(0,0,-.085)
		var tip := Vector3(.009,0,.085)
		var wide := Vector3(side*.05,-.004,-.014)
		var upper := Vector3(side*.033,-.002,.047)
		var vertices := [root,mid,wide,wide,mid,upper,upper,mid,tip]
		if side<0:
			vertices.reverse()
		for p: Vector3 in vertices:
			leaf.set_color(tint.darkened(.12 if p==mid else .48))
			leaf.add_vertex(p*size)
	leaf.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = .12
	leaf.set_material(material)
	return leaf.commit()


static func _piece(look: WeaponLook, size: float) -> Mesh:
	var p: Array = PIECES[look.style]
	if look.style == WeaponLook.Style.LEAF:
		return _leaf(look.glow,size)
	if p[1] == Vector3.ZERO:
		return _dot(look.glow, 0.2 * size)
	var b := BoxMesh.new()
	b.size = p[1] * size
	if p[5]:
		b.material = _glow_material(Color(look.glow.lerp(look.edge, 0.3), 0.9))
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = BONE_WHITE if look.style == WeaponLook.Style.BONE else look.glow.darkened(0.25)
		# Bone chips stay readable in a dark room.
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.45
		b.material = m
	return b


static func _fade() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3))
	c.add_point(Vector2(0.2, 1))
	c.add_point(Vector2(1, 0))
	return c


## The few specks that drift off a weapon at rest.
static func motes(look: WeaponLook) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = look.motes
	c.lifetime = 1.6
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.16
	c.direction = Vector3.UP
	c.spread = 60.0
	c.initial_velocity_min = 0.05
	c.initial_velocity_max = 0.25
	c.gravity = Vector3(0, -1.6, 0) if look.style in [WeaponLook.Style.WATER, WeaponLook.Style.LEAF] else Vector3(0, 0.5, 0)
	c.scale_amount_curve = _fade()
	c.scale_amount_min = 0.4
	c.angular_velocity_max = 200.0
	c.mesh = _piece(look, 0.5) if look.style in [WeaponLook.Style.LEAF, WeaponLook.Style.INK, WeaponLook.Style.WATER] else _dot(look.glow, 0.055)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


## `way` is the direction the blow travelled.
static func spawn(parent: Node, look: WeaponLook, at: Vector3, way: Vector3, big: bool) -> void:
	if parent == null or _alive >= MOST:
		return
	var b := WeaponBurst.new()
	b._size = 1.35 if big else 0.9
	parent.add_child(b)
	b.global_position = at
	b._build(look, way, big)


func _enter_tree() -> void:
	_alive += 1


func _exit_tree() -> void:
	_alive -= 1


func _build(look: WeaponLook, way: Vector3, big: bool) -> void:
	var p: Array = PIECES[look.style]
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = int(p[0]) * (2 if big else 1)
	c.lifetime = p[4]
	c.direction = (way + Vector3.UP * 0.5).normalized()
	c.spread = 55.0
	c.initial_velocity_min = float(p[2]) * 0.4
	c.initial_velocity_max = float(p[2]) * _size
	c.gravity = Vector3(0, p[3], 0)
	c.angle_max = 360.0
	c.angular_velocity_max = p[6]
	# Sparks and drops point where they fly.
	c.particle_flag_align_y = look.style in [WeaponLook.Style.SCRAP, WeaponLook.Style.WATER, WeaponLook.Style.STORM, WeaponLook.Style.INK, WeaponLook.Style.BONE]
	c.scale_amount_curve = _fade()
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.3
	c.mesh = _piece(look, _size)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.emitting = true
	# A cut of light along the blow for blades, or a star for staffs.
	_mat = _glow_material(Color.WHITE)
	_flash = MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam := get_viewport().get_camera_3d()
	var view := (cam.global_position - global_position).normalized() if cam != null else Vector3.BACK
	var along := (way - view * way.dot(view)).normalized()
	if along.length() < 0.5:
		along = Vector3.UP.cross(view).normalized()
	var melee := look.style in [WeaponLook.Style.GHOST, WeaponLook.Style.SCRAP, WeaponLook.Style.WATER, WeaponLook.Style.LOCK, WeaponLook.Style.KNELL]
	var rays := [[0.0, 0.8, 0.10], [0.5, 0.4, 0.05]] if melee else [[0.0, 0.75, 0.10], [PI * 0.5, 0.75, 0.10], [PI * 0.25, 0.42, 0.07], [PI * 0.75, 0.42, 0.07]]
	var clear := Color(look.glow, 0.0)
	for r: Array in rays:
		var d := along.rotated(view, r[0]) * float(r[1]) * _size
		var s := d.normalized().cross(view) * float(r[2]) * _size
		# Bright in the middle and gone at the rim, so it reads as light and not as paper.
		for layer: Array in [[1.0, Color(look.glow, 0.9)], [0.45, Color(look.edge, 1.0)]]:
			for corner: Array in [[-d, s], [s, d], [d, -s], [-s, -d]]:
				for v: Array in [[Vector3.ZERO, layer[1]], [corner[0], clear], [corner[1], clear]]:
					mesh.surface_set_color(v[1])
					mesh.surface_add_vertex(Vector3(v[0]) * float(layer[0]) + view * 0.3)
	mesh.surface_end()
	_flash.mesh = mesh
	_flash.material_override = _mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)


func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / 0.16, 0.0, 1.0)
	_flash.visible = k < 1.0
	_flash.scale = Vector3.ONE * lerpf(0.65, 1.15, k)
	_mat.albedo_color.a = 1.0 - k * k
	if _age > LIFE + 0.1:
		queue_free()

class_name Fx
extends RefCounted
## Placeholder visual effects built from simple shapes. Swap for real art later.
## Online, every effect except floating text is also drawn on friends' screens (co-op spec N17).

const LIGHTNING_COLOR := Color(1.0, 0.95, 0.55)
const STORM_GLOW := Color(0.42, 0.36, 1.0)
const WATER_COLOR := Color(0.3, 0.65, 1.0)
const GRAVE_COLOR := Color(0.55, 1.0, 0.7)
const BLOOD_COLOR := Color(0.9, 0.2, 0.25)
const NATURE_COLOR := Color(0.6, 1.0, 0.45)
const STONE_COLOR := Color(0.8, 0.78, 0.7)


## Floating-text colour for a damage school.
static func school_color(school: StringName) -> Color:
	match school:
		&"lightning":
			return LIGHTNING_COLOR
		&"water":
			return WATER_COLOR
		&"shadow":
			return GRAVE_COLOR
		&"nature":
			return NATURE_COLOR
	return Color.WHITE


static func _material(color: Color, unshaded: bool = true, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = unshaded
	m.emission = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _fade_and_free(node: Node3D, mat: StandardMaterial3D, seconds: float) -> void:
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tw := node.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds)
	tw.tween_callback(node.queue_free)


## A jagged bolt of lightning between two points.
static func lightning(parent: Node, from: Vector3, to: Vector3, color: Color = LIGHTNING_COLOR, thickness: float = 0.09) -> void:
	Net.mirror_fx(&"lightning", [from, to, color, thickness])
	if parent == null or not parent.is_inside_tree():
		return
	if HitLook.style() != HitLook.Style.TODAY:
		HitLook.bolt(parent, from, to, color, thickness)
		return
	var root := Node3D.new()
	parent.add_child(root)
	var mat := _material(color.lightened(0.45))
	# A wide soft glow around a thin bright core, plus small side branches.
	# Yellow lightning glows violet, so it stands out against a pale sky as well as a dark cave.
	var glow := _material(STORM_GLOW if color.is_equal_approx(LIGHTNING_COLOR) else color, true, 0.45)
	var points: Array[Vector3] = [from]
	var segments := maxi(3, int(from.distance_to(to) / 1.5))
	for i in range(1, segments):
		var t := float(i) / segments
		var p := from.lerp(to, t)
		p += Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
		points.append(p)
	points.append(to)
	for i in points.size() - 1:
		_segment(root, points[i], points[i + 1], thickness, mat)
		_segment(root, points[i], points[i + 1], minf(thickness * 3.0, thickness + 0.3), glow)
		if i > 0 and i % 2 == 0:
			var branch := points[i] + (points[i + 1] - points[i]).rotated(Vector3(randf(), randf(), randf()).normalized(), randf_range(0.5, 1.0)) * 0.8
			_segment(root, points[i], branch, thickness * 0.6, mat)
	root.create_tween().tween_property(glow, "albedo_color:a", 0.0, 0.25)
	_fade_and_free(root, mat, 0.3)


static func _segment(parent: Node3D, a: Vector3, b: Vector3, thickness: float, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(thickness, thickness, length)
	mi.mesh = box
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mi.global_transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)


## A sphere that grows and fades: splashes, impacts, pickups.
static func burst(parent: Node, at: Vector3, color: Color, radius: float = 1.0, seconds: float = 0.4) -> void:
	Net.mirror_fx(&"burst", [at, color, radius, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	mi.mesh = sphere
	var mat := _material(color, true, 0.6)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 2.0, seconds)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds)
	tw.chain().tween_callback(mi.queue_free)


## A flat fan on the ground, used for cones (Tidal Surge, cleaves).
static func cone(parent: Node, origin: Vector3, forward: Vector3, angle_degrees: float, radius: float, color: Color, seconds: float = 0.4) -> void:
	Net.mirror_fx(&"cone", [origin, forward, angle_degrees, radius, color, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = cone_mesh(angle_degrees, radius)
	var mat := _material(color, true, 0.5)
	mi.material_override = mat
	parent.add_child(mi)
	var flat := Vector3(forward.x, 0.0, forward.z).normalized()
	mi.global_transform = Transform3D(Basis.looking_at(flat, Vector3.UP), origin + Vector3(0, 0.08, 0))
	_fade_and_free(mi, mat, seconds)


## Fan-shaped mesh lying flat, pointing down -Z.
static func cone_mesh(angle_degrees: float, radius: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var steps := 16
	var half := deg_to_rad(angle_degrees) * 0.5
	for i in steps:
		var a0 := -half + (2.0 * half) * float(i) / steps
		var a1 := -half + (2.0 * half) * float(i + 1) / steps
		verts.append(Vector3.ZERO)
		verts.append(Vector3(sin(a0), 0, -cos(a0)) * radius)
		verts.append(Vector3(sin(a1), 0, -cos(a1)) * radius)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A flat disc on the ground.
static func disc(parent: Node, at: Vector3, radius: float, color: Color, seconds: float = 0.4) -> void:
	Net.mirror_fx(&"disc", [at, radius, color, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.05
	mi.mesh = cyl
	var mat := _material(color, true, 0.3)
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = at + Vector3(0, 0.08, 0)
	_fade_and_free(mi, mat, seconds)


## Floating combat text that rises and fades.
static func floating_text(parent: Node, at: Vector3, text: String, color: Color, big: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 64 if big else 44
	label.outline_size = 12
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	parent.add_child(label)
	label.global_position = at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label, "global_position:y", at.y + 1.6, 0.9)
	tw.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(label.queue_free)


## A straight streak that fades: sling stones, chains.
static func streak(parent: Node, from: Vector3, to: Vector3, color: Color, thickness: float = 0.12, seconds: float = 0.25) -> void:
	Net.mirror_fx(&"streak", [from, to, color, thickness, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var root := Node3D.new()
	parent.add_child(root)
	var mat := _material(color, true, 0.9)
	_segment(root, from, to, thickness, mat)
	_fade_and_free(root, mat, seconds)


# ---------------------------------------------------------------- richer effects (spenders spec SP40)

static var _glow_dot: GradientTexture2D


## A soft round dot, used for sparks, droplets and light.
static func glow_dot() -> GradientTexture2D:
	if _glow_dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_glow_dot = GradientTexture2D.new()
		_glow_dot.gradient = g
		_glow_dot.fill = GradientTexture2D.FILL_RADIAL
		_glow_dot.fill_from = Vector2(0.5, 0.5)
		_glow_dot.fill_to = Vector2(0.5, 0.0)
		_glow_dot.width = 32
		_glow_dot.height = 32
	return _glow_dot


## A puff of smoke or cloud: a soft dot that always faces the camera.
static func puff(parent: Node3D, at: Vector3, size: float, color: Color) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := _material(color, true, color.a)
	m.emission_enabled = false
	m.albedo_texture = glow_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mi := _part(parent, quad, at, Vector3.ZERO, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Particles as soft dots (sparks, droplets, embers) or solid chips (stone, bone, leaves).
static func particles(color: Color, amount: int, seconds: float, chips: bool, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = seconds
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	if chips:
		var chip := PrismMesh.new()
		chip.size = Vector3(size, size * 1.4, size * 0.5)
		p.mesh = chip
		p.angle_max = 360.0
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
	else:
		var dot := QuadMesh.new()
		dot.size = Vector2(size, size)
		p.mesh = dot
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = glow_dot()
	p.material_override = m
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	fade.colors = PackedColorArray([color if chips else color.lightened(0.6), color, color, Color(color, 0.0)])
	p.color_ramp = fade
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = shrink
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	return p


## A one-time spray of sparks, droplets or chips thrown up and out.
static func spray(parent: Node, at: Vector3, color: Color, amount: int = 24, speed: float = 7.0, chips: bool = false, seconds: float = 0.7) -> void:
	Net.mirror_fx(&"spray", [at, color, amount, speed, chips, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var p := particles(color, amount, seconds, chips, 0.26 if chips else 0.32)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	# Placed before it enters the scene: the first burst uses the position it starts with.
	p.position = at
	p.emitting = true
	parent.add_child(p)
	p.create_tween().tween_callback(p.queue_free).set_delay(seconds + 0.3)


## A shockwave: a ring that races out over the ground.
static func ring(parent: Node, at: Vector3, color: Color, radius: float, seconds: float = 0.45) -> void:
	Net.mirror_fx(&"ring", [at, color, radius, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 6
	mi.mesh = torus
	var mat := _material(color, true, 0.85)
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at + Vector3(0, 0.12, 0)
	mi.scale = Vector3(0.3, 0.6, 0.3)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.5, radius), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, seconds)
	tw.chain().tween_callback(mi.queue_free)


## A short burst of real light, so a big hit lights up everything around it.
static func flash(parent: Node, at: Vector3, color: Color, strength: float = 5.0, radius: float = 9.0, seconds: float = 0.3) -> void:
	Net.mirror_fx(&"flash", [at, color, strength, radius, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	# Weak laptops: never more than a few of these at once.
	if parent.get_tree().get_node_count_in_group(&"fx_flash") >= 4:
		return
	var l := OmniLight3D.new()
	l.add_to_group(&"fx_flash")
	l.light_color = color
	l.light_energy = strength
	l.omni_range = radius
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, seconds)
	tw.tween_callback(l.queue_free)


## Thorns, bones or ice bursting out of the ground in a circle, then sinking back.
static func spikes(parent: Node, at: Vector3, color: Color, radius: float, count: int = 14, height: float = 1.8, seconds: float = 0.9) -> void:
	Net.mirror_fx(&"spikes", [at, color, radius, count, height, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var mat := Greybox.material(color.darkened(0.35), 0.5)
	for i in count:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.22
		cone.height = height * randf_range(0.6, 1.2)
		cone.radial_segments = 5
		cone.rings = 1
		spike.mesh = cone
		spike.material_override = mat
		var angle := TAU * i / count + randf_range(-0.15, 0.15)
		var out := Vector3(cos(angle), 0, sin(angle))
		var far := radius * (0.45 if i % 2 == 0 else 0.85)
		root.add_child(spike)
		# Leaning outwards, like a crown.
		spike.rotation = Vector3(out.z * 0.45, 0, -out.x * 0.45)
		spike.position = out * far + Vector3(0, -cone.height, 0)
		var tw := spike.create_tween()
		tw.tween_interval(far / radius * 0.12)
		tw.tween_property(spike, "position:y", cone.height * 0.4, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(seconds * 0.5)
		tw.tween_property(spike, "position:y", -cone.height, seconds * 0.4)
	root.create_tween().tween_callback(root.queue_free).set_delay(seconds + 0.4)


## Throws a shape from one point to another with a trail: &"spear", &"stone" or &"axe".
static func hurl(parent: Node, shape: StringName, from: Vector3, to: Vector3, color: Color, seconds: float = 0.16, size: float = 1.0) -> void:
	Net.mirror_fx(&"hurl", [shape, from, to, color, seconds, size])
	var length := from.distance_to(to)
	if parent == null or not parent.is_inside_tree() or length < 0.1:
		return
	var root := Node3D.new()
	parent.add_child(root)
	var dir := (to - from) / length
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	root.global_transform = Transform3D(Basis.looking_at(dir, up).scaled(Vector3.ONE * size), from)
	var solid := Greybox.material(color, 1.8)
	match shape:
		&"spear":
			_part(root, _cone(0.0, 0.16, 0.7), Vector3(0, 0, -0.9), Vector3(-90, 0, 0), solid)
			_part(root, _cone(0.05, 0.05, 1.8), Vector3(0, 0, 0.3), Vector3(-90, 0, 0), solid)
		&"stone":
			var rock := SphereMesh.new()
			rock.radius = 0.55
			rock.height = 1.4
			rock.radial_segments = 7
			rock.rings = 3
			_part(root, rock, Vector3.ZERO, Vector3(-90, 0, 0), Greybox.material(STONE_COLOR.darkened(0.25)))
			var band := TorusMesh.new()
			band.inner_radius = 0.46
			band.outer_radius = 0.6
			band.rings = 12
			band.ring_segments = 5
			_part(root, band, Vector3.ZERO, Vector3(-90, 0, 0), solid)
		&"axe":
			var blade := PrismMesh.new()
			blade.size = Vector3(2.2, 1.1, 0.12)
			_part(root, blade, Vector3(0, 0, -0.6), Vector3(90, 0, 0), solid)
			_part(root, _cone(0.06, 0.08, 2.6), Vector3(0, 0, 0.9), Vector3(-90, 0, 0), Greybox.material(color.darkened(0.6)))
	var trail_mat := _material(color, true, 0.4)
	var trail := _part(root, _cone(0.02, 0.2, minf(length * 0.5, 4.0)), Vector3(0, 0, minf(length * 0.25, 2.0)), Vector3(90, 0, 0), trail_mat)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", to, seconds)
	tw.tween_property(root, "scale", Vector3.ONE * 0.05, 0.15).set_delay(0.12)
	tw.tween_callback(root.queue_free)


static func _cone(top: float, bottom: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 6
	c.rings = 1
	return c


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, turn: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.rotation_degrees = turn
	return mi


## A wall of water that rolls along a line.
static func wave(parent: Node, from: Vector3, dir: Vector3, length: float, width: float, seconds: float = 0.8) -> void:
	Net.mirror_fx(&"wave", [from, dir, length, width, seconds])
	if parent == null or not parent.is_inside_tree():
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), from)
	var mat := _material(WATER_COLOR, true, 0.6)
	var crest := CylinderMesh.new()
	crest.top_radius = 1.0
	crest.bottom_radius = 1.0
	crest.height = width * 2.0
	crest.radial_segments = 12
	_part(root, crest, Vector3(0, 0.3, 0), Vector3(0, 0, 90), mat)
	var foam := particles(Color(0.75, 0.92, 1.0), 40, 0.5, false, 0.5)
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents = Vector3(width, 0.2, 0.3)
	foam.direction = Vector3(0, 1, 0)
	foam.spread = 40.0
	foam.initial_velocity_min = 2.0
	foam.initial_velocity_max = 5.0
	root.add_child(foam)
	foam.position.y = 1.0
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", from + dir.normalized() * length, seconds)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(foam.set_emitting.bind(false))
	tw.tween_interval(0.5)
	tw.tween_callback(root.queue_free)


## An ability's own sound, heard by the whole party.
static func sound(parent: Node, id: String, at: Vector3, volume_db: float = 0.0) -> void:
	Net.mirror_fx(&"sound", [id, at, volume_db])
	Sfx.play(parent, id, at, volume_db)

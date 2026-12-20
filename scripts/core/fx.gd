class_name Fx
extends RefCounted
## Placeholder visual effects built from simple shapes. Swap for real art later.
## Online, every effect except floating text is also drawn on friends' screens (co-op spec N17).

const LIGHTNING_COLOR := Color(1.0, 0.95, 0.55)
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
	var root := Node3D.new()
	parent.add_child(root)
	var mat := _material(color)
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
	var mat := _material(color, true, 0.5)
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

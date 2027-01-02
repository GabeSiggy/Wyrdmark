class_name Telegraph
extends Node3D
## A ground warning for an enemy attack. It fills up, then calls `on_done(self)`
## so the attacker can check who is still standing inside.
## Every telegraph has a kind (settings spec S13): the kind picks its colour from the palette chosen
## in Settings (Standard, Colour-blind safe, High contrast), and its symbol (S15). A solid edge
## shows the border on any floor. Callers that pass a colour still work: the colour picks the kind.
## A boss attack you should read from the boss itself passes shown = false (combat look spec CL10):
## nothing is drawn until it lands, then the ground cracks where it hit. Timing and hits don't change.

enum Shape { CIRCLE, CONE, LINE }
## Danger: get out. Spread: follows you, move away from others. Mark: it's on you, move or
## step on something. Hazard: the level itself (waves). Do not reorder: palettes use this order.
enum Kind { DANGER, SPREAD, MARK, HAZARD }

## The colours the old code passed, so they keep their meaning (A156).
const LEGACY_KIND_COLORS := {
	Kind.DANGER: Color(1.0, 0.2, 0.1),
	Kind.SPREAD: Color(1.0, 0.9, 0.3),
	Kind.MARK: Color(0.9, 0.9, 1.0),
	Kind.HAZARD: Color(0.3, 0.6, 1.0),
}

var shape: Shape = Shape.CIRCLE
var radius: float = 3.0
var angle_degrees: float = 90.0
var width: float = 2.0
var duration: float = 1.5
var on_done: Callable
var color: Color = Color(1.0, 0.2, 0.1)
var kind: Kind = Kind.DANGER
## True once a caller set `kind` itself; otherwise it comes from `color`.
var kind_set: bool = false
## False: not drawn, on no screen (CL10). Still times the attack and knows who is inside.
var shown: bool = true
## Optional node to follow (for example the boss turning with a cleave).
var follow: Node3D = null

var _elapsed: float = 0.0
var _fill: MeshInstance3D
var _outline: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _edge: MeshInstance3D
var _symbol: Label3D


## The kind whose old colour is closest to this one.
static func kind_from_color(c: Color) -> Kind:
	var best: Kind = Kind.DANGER
	var best_d := INF
	for k: Kind in LEGACY_KIND_COLORS:
		var o: Color = LEGACY_KIND_COLORS[k]
		var d := Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length()
		if d < best_d:
			best_d = d
			best = k
	return best


## Sets the kind; works before or after the telegraph is in the scene.
func set_kind(k: Kind) -> Telegraph:
	kind = k
	kind_set = true
	if is_node_ready() and shown:
		var st := _settings()
		if st != null:
			color = st.telegraph_color(kind)
		(_outline.material_override as StandardMaterial3D).albedo_color = Color(color, (_outline.material_override as StandardMaterial3D).albedo_color.a)
		_fill_mat.albedo_color = Color(color, _fill_mat.albedo_color.a)
		var emat := _edge.material_override as StandardMaterial3D
		emat.albedo_color = Color(color.lightened(0.15), emat.albedo_color.a)
		if _symbol != null:
			_symbol.text = "" if st == null else st.telegraph_symbol(kind)
			_symbol.modulate = Color(color.lightened(0.3), 0.95)
	return self


static func circle(parent: Node, at: Vector3, p_radius: float, seconds: float, done: Callable, p_color: Color = Color(1.0, 0.2, 0.1), p_shown: bool = true) -> Telegraph:
	var t := Telegraph.new()
	t.shown = p_shown
	t.shape = Shape.CIRCLE
	t.radius = p_radius
	t.duration = seconds
	t.on_done = done
	t.color = p_color
	parent.add_child(t)
	t.global_position = WaterZone.on_top(t.get_tree(), at)
	if t.shown:
		Net.mirror_telegraph(t)
	return t


static func cone(parent: Node, at: Vector3, forward: Vector3, p_radius: float, p_angle: float, seconds: float, done: Callable, p_shown: bool = true) -> Telegraph:
	var t := Telegraph.new()
	t.shown = p_shown
	t.shape = Shape.CONE
	t.radius = p_radius
	t.angle_degrees = p_angle
	t.duration = seconds
	t.on_done = done
	parent.add_child(t)
	t.global_position = WaterZone.on_top(t.get_tree(), at)
	t.face(forward)
	if t.shown:
		Net.mirror_telegraph(t)
	return t


static func line(parent: Node, at: Vector3, forward: Vector3, length: float, p_width: float, seconds: float, done: Callable, p_color: Color = Color(1.0, 0.2, 0.1), p_shown: bool = true) -> Telegraph:
	var t := Telegraph.new()
	t.shown = p_shown
	t.color = p_color
	t.shape = Shape.LINE
	t.radius = length
	t.width = p_width
	t.duration = seconds
	t.on_done = done
	parent.add_child(t)
	t.global_position = WaterZone.on_top(t.get_tree(), at)
	t.face(forward)
	if t.shown:
		Net.mirror_telegraph(t)
	return t


func face(forward: Vector3) -> void:
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() < 0.01:
		return
	global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func _ready() -> void:
	if not kind_set:
		kind = kind_from_color(color)
	var st := _settings()
	if st != null:
		color = st.telegraph_color(kind)
	if not shown:
		return
	var area_alpha: float = 0.18 if st == null else st.tuning.area_alpha
	var fill_alpha: float = 0.45 if st == null else st.tuning.fill_alpha
	_outline = MeshInstance3D.new()
	_outline.mesh = _make_mesh()
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.albedo_color = Color(color, area_alpha)
	omat.cull_mode = BaseMaterial3D.CULL_DISABLED
	omat.no_depth_test = false
	# Drawn after water, so a warning on a flooded floor is never tinted or hidden (environment-art E4).
	omat.render_priority = 2
	_outline.material_override = omat
	_outline.position.y = 0.06
	add_child(_outline)
	_fill = MeshInstance3D.new()
	_fill.mesh = _outline.mesh
	_fill_mat = omat.duplicate()
	_fill_mat.albedo_color = Color(color, fill_alpha)
	_fill.material_override = _fill_mat
	_fill.position.y = 0.08
	_fill.scale = Vector3(0.01, 1, 0.01)
	add_child(_fill)
	# Solid edge so the border reads on any floor and for any eyes (S13).
	var edge_width: float = 0.18 if st == null else st.tuning.edge_width
	_edge = MeshInstance3D.new()
	_edge.mesh = edge_mesh(outline_points(), edge_width)
	var emat := omat.duplicate() as StandardMaterial3D
	emat.albedo_color = Color(color.lightened(0.15), 0.95 if st == null else st.tuning.edge_alpha)
	_edge.material_override = emat
	_edge.position.y = 0.1
	add_child(_edge)
	# The kind's symbol in the middle (S15), unless turned off.
	var sym: String = "" if st == null else st.telegraph_symbol(kind)
	if sym != "":
		_symbol = Label3D.new()
		_symbol.text = sym
		_symbol.font_size = 160
		_symbol.pixel_size = 0.01
		_symbol.outline_size = 24
		_symbol.modulate = Color(color.lightened(0.3), 0.95)
		_symbol.outline_modulate = Color(0, 0, 0, 0.85)
		_symbol.rotation_degrees = Vector3(-90, 0, 0)
		_symbol.no_depth_test = false
		_symbol.render_priority = 4
		_symbol.outline_render_priority = 3
		_symbol.position = Vector3(0, 0.12, _symbol_z())
		add_child(_symbol)


func _settings() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null(^"Settings")


## Where the symbol sits along the shape: the middle of a cone or line, the centre of a circle.
func _symbol_z() -> float:
	match shape:
		Shape.CONE:
			return -radius * 0.55
		Shape.LINE:
			return -radius * 0.5
	return 0.0


## The shape's border as points on the ground (x, z), closed.
func outline_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		Shape.CONE:
			var half := deg_to_rad(angle_degrees) * 0.5
			pts.append(Vector2.ZERO)
			for i in 17:
				var a := -half + 2.0 * half * float(i) / 16.0
				pts.append(Vector2(sin(a), -cos(a)) * radius)
		Shape.LINE:
			var w := width * 0.5
			pts.append_array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, -radius), Vector2(-w, -radius)])
		_:
			for i in 48:
				var a := TAU * float(i) / 48.0
				pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


## A flat band along a closed outline, `thickness` wide, drawn just inside the border.
static func edge_mesh(pts: PackedVector2Array, thickness: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var n := pts.size()
	var centre := Vector2.ZERO
	for p in pts:
		centre += p
	centre /= maxf(n, 1)
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		# Move each end toward the middle of the shape to make the inner side of the band.
		var ai := a + (centre - a).normalized() * minf(thickness, (centre - a).length())
		var bi := b + (centre - b).normalized() * minf(thickness, (centre - b).length())
		var A := Vector3(a.x, 0, a.y)
		var B := Vector3(b.x, 0, b.y)
		var AI := Vector3(ai.x, 0, ai.y)
		var BI := Vector3(bi.x, 0, bi.y)
		verts.append_array([A, B, BI, A, BI, AI])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_mesh() -> Mesh:
	match shape:
		Shape.CONE:
			return Fx.cone_mesh(angle_degrees, radius)
		Shape.LINE:
			var box := BoxMesh.new()
			box.size = Vector3(width, 0.02, radius)
			# Shift so the line starts at the origin and runs down -Z.
			var arr := box.get_mesh_arrays()
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				verts[i].z -= radius * 0.5
			arr[Mesh.ARRAY_VERTEX] = verts
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			return mesh
		_:
			var cyl := CylinderMesh.new()
			cyl.top_radius = radius
			cyl.bottom_radius = radius
			cyl.height = 0.02
			return cyl


func _process(delta: float) -> void:
	_elapsed += delta
	if follow != null and is_instance_valid(follow):
		global_position = Vector3(follow.global_position.x, global_position.y, follow.global_position.z)
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	if not shown:
		pass
	elif shape == Shape.LINE:
		_fill.scale = Vector3(1, 1, maxf(t, 0.01))
	else:
		_fill.scale = Vector3(maxf(t, 0.01), 1, maxf(t, 0.01))
	if _elapsed >= duration:
		set_process(false)
		if not shown:
			_crack_ground()
		if on_done.is_valid():
			on_done.call(self)
		queue_free()


## You didn't see it coming, so see where it was: that is how you learn its size (CL13).
func _crack_ground() -> void:
	var z: AbilityZone
	match shape:
		Shape.CONE:
			z = AbilityZone.cone(radius, angle_degrees)
		Shape.LINE:
			z = AbilityZone.line(radius, width * 0.5)
		_:
			z = AbilityZone.circle(radius, AbilityZone.Anchor.SELF)
	ZoneMark.stamp(get_parent(), z, &"stone", ZoneMark.CRACK_COLOR, &"", global_position, -global_basis.z, ZoneMark.tuning().crack_seconds, ZoneMark.Mode.CRACKED)


## True if a world position is inside the shape (height ignored).
func contains(point: Vector3) -> bool:
	var local := global_transform.affine_inverse() * point
	local.y = 0.0
	match shape:
		Shape.CIRCLE:
			return local.length() <= radius
		Shape.CONE:
			if local.length() > radius:
				return false
			if local.length() < 0.5:
				return true
			var ang := rad_to_deg(Vector3.FORWARD.angle_to(local.normalized()))
			return ang <= angle_degrees * 0.5
		Shape.LINE:
			return local.z <= 0.0 and local.z >= -radius and absf(local.x) <= width * 0.5
	return false


func cancel() -> void:
	on_done = Callable()
	queue_free()

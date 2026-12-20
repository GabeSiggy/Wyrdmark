class_name Telegraph
extends Node3D
## A red ground warning for an enemy attack. It fills up, then calls `on_done(self)`
## so the attacker can check who is still standing inside.

enum Shape { CIRCLE, CONE, LINE }

var shape: Shape = Shape.CIRCLE
var radius: float = 3.0
var angle_degrees: float = 90.0
var width: float = 2.0
var duration: float = 1.5
var on_done: Callable
var color: Color = Color(1.0, 0.2, 0.1)
## Optional node to follow (for example the boss turning with a cleave).
var follow: Node3D = null

var _elapsed: float = 0.0
var _fill: MeshInstance3D
var _outline: MeshInstance3D
var _fill_mat: StandardMaterial3D


static func circle(parent: Node, at: Vector3, p_radius: float, seconds: float, done: Callable, p_color: Color = Color(1.0, 0.2, 0.1)) -> Telegraph:
	var t := Telegraph.new()
	t.shape = Shape.CIRCLE
	t.radius = p_radius
	t.duration = seconds
	t.on_done = done
	t.color = p_color
	parent.add_child(t)
	t.global_position = Vector3(at.x, at.y, at.z)
	Net.mirror_telegraph(t)
	return t


static func cone(parent: Node, at: Vector3, forward: Vector3, p_radius: float, p_angle: float, seconds: float, done: Callable) -> Telegraph:
	var t := Telegraph.new()
	t.shape = Shape.CONE
	t.radius = p_radius
	t.angle_degrees = p_angle
	t.duration = seconds
	t.on_done = done
	parent.add_child(t)
	t.global_position = at
	t.face(forward)
	Net.mirror_telegraph(t)
	return t


static func line(parent: Node, at: Vector3, forward: Vector3, length: float, p_width: float, seconds: float, done: Callable, p_color: Color = Color(1.0, 0.2, 0.1)) -> Telegraph:
	var t := Telegraph.new()
	t.color = p_color
	t.shape = Shape.LINE
	t.radius = length
	t.width = p_width
	t.duration = seconds
	t.on_done = done
	parent.add_child(t)
	t.global_position = at
	t.face(forward)
	Net.mirror_telegraph(t)
	return t


func face(forward: Vector3) -> void:
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() < 0.01:
		return
	global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func _ready() -> void:
	_outline = MeshInstance3D.new()
	_outline.mesh = _make_mesh()
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.albedo_color = Color(color, 0.18)
	omat.cull_mode = BaseMaterial3D.CULL_DISABLED
	omat.no_depth_test = false
	_outline.material_override = omat
	_outline.position.y = 0.06
	add_child(_outline)
	_fill = MeshInstance3D.new()
	_fill.mesh = _outline.mesh
	_fill_mat = omat.duplicate()
	_fill_mat.albedo_color = Color(color, 0.45)
	_fill.material_override = _fill_mat
	_fill.position.y = 0.08
	_fill.scale = Vector3(0.01, 1, 0.01)
	add_child(_fill)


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
	if shape == Shape.LINE:
		_fill.scale = Vector3(1, 1, maxf(t, 0.01))
	else:
		_fill.scale = Vector3(maxf(t, 0.01), 1, maxf(t, 0.01))
	if _elapsed >= duration:
		set_process(false)
		if on_done.is_valid():
			on_done.call(self)
		queue_free()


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

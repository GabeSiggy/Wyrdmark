class_name WaterZone
extends Node3D
## A rectangle of water. Anything standing in it for 2s becomes Soaked (dungeon spec D5).
## `level` is the water surface height; raise it to flood the area (tide stages, D7).

@export var size: Vector3 = Vector3(10, 0, 10)
@export var level: float = 0.3
@export var soak_seconds: float = 2.0
@export var soak_duration: float = 15.0

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _target_level: float


func _ready() -> void:
	add_to_group(&"water")
	_target_level = level
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 1.0, size.z)
	_mesh.mesh = box
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.15, 0.4, 0.65, 0.55)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.metallic = 0.3
	_mat.roughness = 0.1
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_update_mesh()


## Smoothly raise or lower the water.
func set_level(new_level: float, seconds: float = 2.0) -> void:
	_target_level = new_level
	var tw := create_tween()
	tw.tween_property(self, "level", new_level, seconds)


func _update_mesh() -> void:
	# The box spans from 1m below the floor up to the surface.
	var bottom := global_position.y - 1.0 if is_inside_tree() else -1.0
	var height := maxf(level - (bottom - global_position.y), 0.01)
	_mesh.scale = Vector3(1, height, 1)
	_mesh.position.y = (bottom - global_position.y) + height * 0.5
	_mesh.visible = level > -0.95


func contains(p: Vector3) -> bool:
	var local := p - global_position
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 and local.y < level - 0.05


func _process(_delta: float) -> void:
	_update_mesh()


## True if a position is standing in any water. Used by the player and enemies.
static func any_contains(tree: SceneTree, p: Vector3) -> bool:
	for n in tree.get_nodes_in_group(&"water"):
		var w := n as WaterZone
		if w != null and w.contains(p):
			return true
	return false

class_name WaterZone
extends Node3D
## A rectangle of water. Anything standing in it for 2s becomes Soaked (dungeon spec D5).
## `level` is the water surface height; raise it to flood the area (tide stages, D7).

@export var size: Vector3 = Vector3(10, 0, 10)
@export var level: float = 0.3
## How far down it reaches. In a level with floors above each other, the floor below stays dry.
@export var depth: float = 12.0
@export var soak_seconds: float = 2.0
@export var soak_duration: float = 15.0
## Looks only (environment-art spec E4): the water's two colours.
@export var deep_color: Color = Color(0.05, 0.17, 0.24)
@export var shallow_color: Color = Color(0.17, 0.42, 0.48)
## How much white foam and how much wave: 1 is the sea, near 0 a still pool.
@export var foam: float = 1.0
@export var ripple: float = 1.0

var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _target_level: float
var _rise_seconds: float = 2.0


## Puts water in the level. `level_` is the surface height above `center`.
static func place(parent: Node, center: Vector3, size_: Vector3, level_: float) -> WaterZone:
	var w := WaterZone.new()
	w.size = size_
	w.level = level_
	w.position = center
	parent.add_child(w)
	return w


func _ready() -> void:
	add_to_group(&"water")
	Net.things.register(self, &"water")
	_target_level = level
	_mesh = MeshInstance3D.new()
	_mesh.mesh = Scenery.water_mesh(Vector2(size.x, size.z))
	_mat = Scenery.water_material(Vector2(size.x, size.z), deep_color, shallow_color, foam, 0.62, ripple)
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_update_mesh()


## Smoothly raise or lower the water.
func set_level(new_level: float, seconds: float = 2.0) -> void:
	_target_level = new_level
	_rise_seconds = seconds
	var tw := create_tween()
	tw.tween_property(self, "level", new_level, seconds)


func _update_mesh() -> void:
	_mesh.position.y = level
	# Hidden while it is below the floor, so dry rooms don't pay for it.
	_mesh.visible = level > 0.01
	# The rim dips almost to the floor, so the water laps instead of ending in a glass wall.
	_mat.set_shader_parameter("rim_drop", maxf(level - 0.03, 0.0))


func contains(p: Vector3) -> bool:
	var local := to_local(p)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 and local.y < level - 0.05 and local.y > level - depth


func _process(_delta: float) -> void:
	_update_mesh()


## True if a position is standing in any water. Used by the player and enemies.
static func any_contains(tree: SceneTree, p: Vector3) -> bool:
	for n in tree.get_nodes_in_group(&"water"):
		var w := n as WaterZone
		if w != null and w.contains(p):
			return true
	return false


## Where a warning drawn at `p` can be seen: on the water, if `p` lies well under it (Wispmire OM1).
static func on_top(tree: SceneTree, p: Vector3) -> Vector3:
	for n in tree.get_nodes_in_group(&"water"):
		var w := n as WaterZone
		if w != null and w.contains(p) and w.global_position.y + w.level - p.y > 0.3:
			return Vector3(p.x, w.global_position.y + w.level, p.z)
	return p


## Friends' water rises and falls with the host's.
func net_info() -> Dictionary:
	return {"level": _target_level, "seconds": _rise_seconds}


func apply_net_info(info: Dictionary) -> void:
	if not is_equal_approx(_target_level, info["level"]):
		set_level(info["level"], info["seconds"])

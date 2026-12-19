class_name ClearPatch
extends Node3D
## A circle where fog does not limit sight (Wispmire spec W2): standing stones, lit braziers,
## the true wisp and carried lanterns. `radius` 0 uses bog.tres `clear_patch_radius`.
## Turn `active` off to snuff it (Old Lanthorn's Mire Ring sinks stones later).

@export var radius: float = 0.0
@export var active: bool = true
## Draw a faint ring on the ground so players can see where the clear air ends.
@export var draw_ring: bool = true


func _ready() -> void:
	add_to_group(&"clear_patches")
	if draw_ring:
		var r := effective_radius()
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = r - 0.08
		torus.outer_radius = r
		ring.mesh = torus
		ring.scale = Vector3(1, 0.1, 1)
		ring.position.y = 0.15
		ring.material_override = Greybox.material(Color(1.0, 0.85, 0.5), 1.2)
		add_child(ring)


func effective_radius() -> float:
	if radius > 0.0:
		return radius
	var bog := BogController.active(get_tree()) if is_inside_tree() else null
	return bog.tuning.clear_patch_radius if bog != null else 6.0


func contains(p: Vector3) -> bool:
	if not active:
		return false
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= effective_radius()

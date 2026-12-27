class_name TideWater
extends WaterZone
## The sea on a sloping beach (specs/salt-court/brannoc.md, BR5). Its edge moves up and down the sand
## with its height, so the foam is always at the waterline. `level` is the surface seen from the room.

## The z where the sand has a given height.
var sand_z: Callable


static func on(parent: Node3D, size_: Vector2, level_: float, z_at_height: Callable) -> TideWater:
	var w := TideWater.new()
	w.size = Vector3(size_.x, 0, size_.y)
	w.level = level_
	w.sand_z = z_at_height
	parent.add_child(w)
	return w


func _update_mesh() -> void:
	position.z = float(sand_z.call(level)) + 1.4 - size.z * 0.5
	_mesh.position.y = level
	_mat.set_shader_parameter("rim_drop", 0.12)

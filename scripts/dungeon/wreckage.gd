class_name Wreckage
extends StaticBody3D
## A pile of wrecked hull planks. Stand behind it to block one Harpoon Volley (dungeon spec D8).

signal broken(pile: Wreckage)

const RADIUS := 1.6


func _ready() -> void:
	add_to_group(&"wreckage")
	collision_layer = EnemyBase.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 1.8, 1.4)
	shape.shape = box
	shape.position.y = 0.9
	add_child(shape)
	for i in 4:
		var plank := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(2.8, 0.35, 0.5)
		plank.mesh = m
		plank.material_override = Greybox.material(Color(0.45, 0.32, 0.2).darkened(i * 0.08))
		plank.position = Vector3(randf_range(-0.2, 0.2), 0.25 + i * 0.42, randf_range(-0.3, 0.3))
		plank.rotation_degrees = Vector3(randf_range(-8, 8), randf_range(-25, 25), randf_range(-10, 10))
		add_child(plank)


## True if this pile sits between `from` and `to` (so it blocks a volley fired from `from`).
func blocks(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var c := Vector2(global_position.x, global_position.z)
	var closest := Geometry2D.get_closest_point_to_segment(c, a, b)
	if closest.distance_to(c) > RADIUS:
		return false
	# The player must be close behind it, not far away.
	return c.distance_to(b) <= 5.0 and c.distance_to(a) < a.distance_to(b)


func break_apart(float_away: bool = false) -> void:
	remove_from_group(&"wreckage")
	collision_layer = 0
	broken.emit(self)
	var tw := create_tween()
	if float_away:
		tw.tween_property(self, "position", position + Vector3(0, 0.3, -14), 4.0)
	else:
		Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.6, 0.45, 0.3), 2.0)
		tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.4)
	tw.tween_callback(queue_free)

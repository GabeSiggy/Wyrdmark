class_name Wreckage
extends StaticBody3D
## A pile of wrecked hull planks. Stand behind it to block one Harpoon Volley (dungeon spec D8).

signal broken(pile: Wreckage)

## How it is breaking, for friends' copies: 0 whole, 1 smashed, 2 floating away.
var _breaking: int = 0

const RADIUS := 1.6


func _ready() -> void:
	add_to_group(&"wreckage")
	Net.things.register(self, &"wreckage")
	collision_layer = EnemyBase.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 1.8, 1.4)
	shape.shape = box
	shape.position.y = 0.9
	add_child(shape)
	var s := Sculpt.new(randi() % 1000)
	for i in 5:
		s.box(Vector3(2.9, 0.34, 0.16), Vector3(s.rng.randf_range(-0.2, 0.2), 0.25 + i * 0.36, s.rng.randf_range(-0.25, 0.25)), s.vary(Props.WOOD.darkened(0.1), 0.16), Vector3(s.rng.randf_range(-10, 10), s.rng.randf_range(-16, 16), s.rng.randf_range(-9, 9)))
	for x: float in [-0.9, 0.1, 1.0]:
		s.tube([Vector3(x, -0.1, 0.5), Vector3(x + 0.05, 0.9, 0.3), Vector3(x + 0.1, 1.9 + s.rng.randf() * 0.4, -0.15)], 0.11, 0.06, Props.DARK_WOOD, 5)
	Props.barrel(s, Vector3(-1.05, 0, -0.45), 0.85)
	Props.crate(s, Vector3(0.95, 0, -0.4), 0.8, 24)
	Props.shield(s, Vector3(0.35, 0.95, 0.5), 0.42, Color(0.45, 0.2, 0.17), Props.BONE, Vector3(-12, 8, 0))
	s.commit(self)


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
	if _breaking > 0:
		return
	_breaking = 2 if float_away else 1
	remove_from_group(&"wreckage")
	collision_layer = 0
	broken.emit(self)
	var tw := create_tween()
	if float_away:
		tw.tween_property(self, "position", position + Vector3(0, 0.3, -14), 4.0)
	else:
		Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.6, 0.45, 0.3), 2.0)
		tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.4)
	# The host's copy goes last, so every friend sees theirs break first.
	tw.tween_interval(0.3 if Net.is_host() else 0.0)
	tw.tween_callback(queue_free)


func net_info() -> Dictionary:
	return {"breaking": _breaking, "turn": rotation.y}


func apply_net_info(info: Dictionary) -> void:
	rotation.y = info["turn"]
	if info["breaking"] > 0:
		break_apart(info["breaking"] == 2)

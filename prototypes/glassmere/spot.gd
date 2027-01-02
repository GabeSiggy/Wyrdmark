class_name GlassmereSpot
extends Interactable
## A glowing place where you press the use key: stand-ins until the real thing exists.

var what: Callable
## Empty while it can't be used.
var is_ready: Callable = func() -> bool: return true


static func make(parent: Node3D, at: Vector3, text: String, color: Color, done: Callable) -> GlassmereSpot:
	var s := GlassmereSpot.new()
	s.prompt = text
	s.what = done
	parent.add_child(s)
	s.position = at
	var glass := Sculpt.new(77)
	glass.layer = Sculpt.Layer.GLOW
	glass.lathe([Vector2(0.17, -0.28), Vector2(0.02, 0.0), Vector2(0.17, 0.28)], Vector3(0, 1.15, 0), color * 1.6, 10)
	glass.commit(s)
	Scenery.halo(s, Vector3(0, 1.15, 0), color, 1.5, 0.7)
	Scenery.lamp(s, Vector3(0, 1.6, 0), color, 1.6, 7.0, 0.2)
	return s


func current_prompt(_player: Player) -> String:
	return prompt if is_ready.call() else ""


func interact(p: Player) -> void:
	if is_ready.call() and flat_distance(p.global_position) <= use_radius and absf(p.global_position.y - global_position.y) < 4.0:
		what.call(p)

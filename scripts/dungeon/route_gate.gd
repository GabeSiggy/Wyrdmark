class_name RouteGate
extends Node3D
## Something that blocks the route until enough of its locks are done (dungeon spec D43, D44):
## the war camp's gate, the longship's gangplank, the seals on Morrigh's door.
## The gate stays open for the rest of the run, also after a wipe.

signal opened

var gate_id: StringName
var needed: int = 1
## Shown while it is shut, for example "%d of %d captives freed".
var count_text: String = "%d of %d done"
var open_text: String = "The way is open!"
var switches: Array[RouteSwitch] = []
var is_open: bool = false
## The part you see. On opening it slides by `slide` and turns by `swing` degrees.
var door: Node3D
var slide: Vector3 = Vector3.ZERO
var swing: Vector3 = Vector3.ZERO
var _wall: StaticBody3D


func block_with(size: Vector3, center: Vector3) -> void:
	_wall = Scenery.block(self, size, center)


func add_switch(s: RouteSwitch) -> void:
	switches.append(s)
	s.finished.connect(_on_switch.bind(s))


func done_count() -> int:
	return switches.filter(func(s: RouteSwitch) -> bool: return s.is_done).size()


func _on_switch(s: RouteSwitch) -> void:
	if is_open:
		return
	if done_count() >= needed:
		open()
	else:
		Game.announce(count_text % [done_count(), needed], Color(1.0, 0.86, 0.5))
	Fx.disc(get_parent(), s.global_position, 2.5, Color(1.0, 0.86, 0.5), 0.6)


func open() -> void:
	if is_open:
		return
	is_open = true
	Game.announce(open_text, Color(0.6, 1.0, 0.7))
	if _wall != null:
		_wall.queue_free()
		_wall = null
	if door != null:
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(door, "position", door.position + slide, 1.4)
		tw.tween_property(door, "rotation_degrees", door.rotation_degrees + swing, 1.4)
	opened.emit()


# ---------------------------------------------------------------- online co-op

func net_state() -> Array:
	var out: Array = [is_open]
	for s in switches:
		out.append(s.is_done)
	return out


func apply_net_state(state: Array) -> void:
	for i in mini(switches.size(), state.size() - 1):
		if state[i + 1]:
			switches[i].finish()
	if not state.is_empty() and state[0]:
		open()

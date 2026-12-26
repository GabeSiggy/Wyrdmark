class_name RouteSwitch
extends Node3D
## One lock of a RouteGate: a captive's cage, a ship's bell or a seal (dungeon spec D43). Kill the
## guards, then any living party member stands next to it for a moment. There is no key to press, so
## the host can check it for everyone.

signal finished

## What the label calls it, and what you are doing to it: "Free the captive".
var title: String = "Lock"
var guards: Array[Pack] = []
## True: one dead guard pack is enough (the ship's bell has a pack on either side of the deck).
var any_guard: bool = false
var seconds: float = 2.0
var radius: float = 3.0
var is_done: bool = false
var progress: float = 0.0
var _label: Label3D


func _ready() -> void:
	_label = Greybox.label(self, title, Vector3(0, 3.4, 0), 40, Color(1.0, 0.86, 0.5))


func guarded() -> bool:
	if guards.is_empty():
		return false
	var dead := func(p: Pack) -> bool: return p.is_cleared
	return not (guards.any(dead) if any_guard else guards.all(dead))


func _process(delta: float) -> void:
	if is_done:
		return
	if guarded():
		progress = 0.0
		_label.text = title + "\n(defeat the guards first)"
		return
	var near := not Party.within(get_tree(), global_position, radius).is_empty()
	progress = progress + delta if near else maxf(progress - delta, 0.0)
	_label.text = title + ("\n%d%%" % int(clampf(progress / seconds, 0.0, 1.0) * 100.0) if near else "\n(stand here)")
	# Only the host decides; friends hear about it in the run state.
	if progress >= seconds and Net.is_authority():
		finish()


func finish() -> void:
	if is_done:
		return
	is_done = true
	_label.visible = false
	finished.emit()

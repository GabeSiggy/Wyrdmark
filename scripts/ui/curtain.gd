class_name Curtain
extends CanvasLayer
## Covers a change of scene: the picture fills with light (or dark), the next scene loads behind it, and
## then it clears. It hangs on the window itself, so it lives through the change (title-screen spec T7).

## It clears by itself if the next scene never comes.
const PATIENCE := 12.0

var _rect := ColorRect.new()
var _from: Node


## Closes over `seconds`, calls `then`, and opens again once another scene is up and has been drawn.
static func cover(tree: SceneTree, color: Color, seconds: float, then: Callable, open_seconds: float = 0.9) -> Curtain:
	var c := Curtain.new()
	c.layer = 90
	c._rect.color = Color(color, 0.0)
	tree.root.add_child(c)
	c._run(seconds, then, open_seconds)
	return c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_rect)


func _run(seconds: float, then: Callable, open_seconds: float) -> void:
	_from = get_tree().current_scene
	var tw := create_tween()
	tw.tween_property(_rect, "color:a", 1.0, maxf(seconds, 0.001)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	then.call()
	var waited := 0.0
	while waited < PATIENCE and (get_tree().current_scene == null or get_tree().current_scene == _from):
		await get_tree().process_frame
		waited += get_process_delta_time()
	# The first frames of a new place are slow: let them pass unseen.
	for i in 4:
		await get_tree().process_frame
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tw = create_tween()
	tw.tween_property(_rect, "color", Color(_rect.color.darkened(0.6), 0.0), open_seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)

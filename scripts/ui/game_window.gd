class_name GameWindow
extends PanelContainer
## Base for the click-through windows (loadout screen, carving bench, recipe book).
## Opening one shows the mouse; closing hands the mouse back to the camera.

signal closed

## How many windows are open. The player skips camera steering while this is above 0.
static var open_count: int = 0


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.1, 0.94)
	sb.border_color = Color(0.55, 0.65, 0.8, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	if visible:
		return
	visible = true
	open_count += 1
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player._cancel_primary()
	MousePointer.show(get_viewport())
	_on_open()


func close() -> void:
	if not visible:
		return
	visible = false
	open_count = maxi(open_count - 1, 0)
	_on_close()
	closed.emit()
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null and p.has_method(&"_update_mouse_mode"):
		p.call(&"_update_mouse_mode")


func _exit_tree() -> void:
	if visible:
		open_count = maxi(open_count - 1, 0)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _on_open() -> void:
	pass


func _on_close() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	# Esc, or B on a controller: a controller can't walk away from an open window.
	var pad := event as InputEventJoypadButton
	var back := pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B
	if visible and (back or event.is_action_pressed(&"clear_target")):
		close()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- small builders

static func label(text: String, font_size: int = 15, color: Color = Color(0.92, 0.93, 0.96)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


static func rich(min_width: float = 300.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(min_width, 0)
	r.add_theme_font_size_override("normal_font_size", 14)
	return r


static func button(text: String, on_press: Callable, min_width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(min_width, 30)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(on_press)
	return b


## Empties a container now, so new children don't share a frame with the old ones.
static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## Shows a window of its own on top of the level, or closes it if it is already up (then: null).
static func pop_up(tree: SceneTree, w: GameWindow, size: Vector2) -> GameWindow:
	var group := StringName("popup_" + (w.get_script() as Script).get_global_name())
	var old := tree.get_first_node_in_group(group) as GameWindow
	if old != null:
		w.free()
		old.close()
		return null
	var layer := CanvasLayer.new()
	layer.layer = 20
	tree.current_scene.add_child(layer)
	w.add_to_group(group)
	layer.add_child(w)
	centre(w, size)
	w.closed.connect(layer.queue_free)
	w.open()
	return w


static func centre(c: Control, size: Vector2) -> void:
	c.custom_minimum_size = size
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -size.x / 2.0
	c.offset_right = size.x / 2.0
	c.offset_top = -size.y / 2.0
	c.offset_bottom = size.y / 2.0
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH

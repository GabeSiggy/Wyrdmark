class_name HubWindow
extends CanvasLayer
## A simple click-through window for hub stations (vendors, the workshop, the weekly board).
## Rows are text with an optional button. Esc, the Close button or walking away closes it.

signal closed

var station: Node3D = null
var _panel: PanelContainer
var _title: Label
var _list: VBoxContainer
var _status: RichTextLabel
var _scroll: ScrollContainer


func _ready() -> void:
	layer = 20
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.12, 0.94)
	sb.border_color = Color(0.75, 0.6, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(640, 0)
	# Centre the window on screen whatever its size.
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	centre.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var close := Button.new()
	close.text = "Close (Esc)"
	close.pressed.connect(close_window)
	top.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(620, 420)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	_status = RichTextLabel.new()
	_status.bbcode_enabled = true
	_status.fit_content = true
	_status.custom_minimum_size = Vector2(620, 24)
	v.add_child(_status)
	visible = false


func open(title: String, from_station: Node3D) -> void:
	station = from_station
	_title.text = title
	_status.text = ""
	if visible:
		return
	visible = true
	# Let menus release the cursor without changing the player's steering choice.
	GameWindow.open_count += 1
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p != null:
		p._cancel_primary()
		p._update_mouse_mode()


func close_window() -> void:
	if visible:
		visible = false
		station = null
		GameWindow.open_count = maxi(0, GameWindow.open_count - 1)
		closed.emit()
		var p := get_tree().get_first_node_in_group(&"player") as Player
		if p != null:
			p._update_mouse_mode()


func _exit_tree() -> void:
	if visible:
		GameWindow.open_count = maxi(0, GameWindow.open_count - 1)


func clear() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()


func heading(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	_list.add_child(l)


## A line of BBCode text, with a button on the right when button_text isn't empty.
func row(bbcode: String, button_text: String = "", action: Callable = Callable(), enabled: bool = true) -> Button:
	var h := HBoxContainer.new()
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.text = bbcode
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	var b: Button = null
	if button_text != "":
		b = Button.new()
		b.text = button_text
		b.disabled = not enabled
		b.custom_minimum_size = Vector2(110, 0)
		if action.is_valid():
			b.pressed.connect(action)
		h.add_child(b)
	_list.add_child(h)
	return b


func status(bbcode: String) -> void:
	_status.text = bbcode


## Shows a result dictionary from Shop or Workshop: green for done, red for refused.
func show_result(r: Dictionary) -> void:
	var color := "#8f8" if r.get("ok", false) else ("#fd6" if r.get("confirm", false) else "#f88")
	status("[color=%s]%s[/color]" % [color, r.get("message", "")])


func _process(_delta: float) -> void:
	if not visible or station == null or not is_instance_valid(station):
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or p.is_dead:
		close_window()
		return
	var d := Vector2(p.global_position.x - station.global_position.x, p.global_position.z - station.global_position.z).length()
	if d > 6.0:
		close_window()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"clear_target"):
		close_window()
		get_viewport().set_input_as_handled()
		return
	# Ability keys and E do nothing while a window is open, so a click-miss can't cast a spell.
	if event is InputEventKey:
		for a: StringName in ClassCombat.SLOT_ACTIONS:
			if event.is_action(a):
				get_viewport().set_input_as_handled()
				return
		if event.is_action(&"interact"):
			get_viewport().set_input_as_handled()

class_name AbilityTile
extends Button
## One clickable ability on the ability screen: a key on the bar, or a card in the list
## (ability-screen spec U8 to U14). It only draws and reports; LoadoutScreen decides what happens.

signal right_clicked
signal dropped(file: String)

## Ability file shown here ("" for an empty key).
var file: String = ""
## A card in the list shows its name; a key on the bar shows its key name.
var is_key: bool = false
var icon_size: float = 64.0

var _icon := AbilityIcon.new()
var _frame := Panel.new()
var _frame_style := StyleBoxFlat.new()
var _badge := Label.new()
var _badge_style := StyleBoxFlat.new()
var _name := Label.new()
var _rune := Label.new()
var _rune_style := StyleBoxFlat.new()


static func make_key(px: float) -> AbilityTile:
	var t := AbilityTile.new()
	t.is_key = true
	t.icon_size = px
	t._build(Vector2(px, px))
	return t


static func make_card(px: float, tile_size: Vector2) -> AbilityTile:
	var t := AbilityTile.new()
	t.icon_size = px
	t._build(tile_size)
	return t


func _build(tile_size: Vector2) -> void:
	custom_minimum_size = tile_size
	size = tile_size
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(_grow.bind(1.1))
	mouse_exited.connect(_grow.bind(1.0))
	focus_entered.connect(_grow.bind(1.1))
	focus_exited.connect(_grow.bind(1.0))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.09)
	hover.set_corner_radius_all(6)
	for state in ["normal", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color.WHITE
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(8)
	focus.set_expand_margin_all(5 if is_key else 0)
	add_theme_stylebox_override("focus", focus)
	add_theme_stylebox_override("hover", hover)
	var at := Vector2((tile_size.x - icon_size) / 2.0, 0.0 if is_key else 5.0)
	_icon.position = at
	_icon.size = Vector2(icon_size, icon_size)
	_icon.pivot_offset = _icon.size / 2.0
	_frame_style.bg_color = Color(0.045, 0.06, 0.085) if is_key else Color.TRANSPARENT
	_frame_style.set_corner_radius_all(8)
	_frame.add_theme_stylebox_override("panel", _frame_style)
	_frame.position = at - Vector2(4, 4)
	_frame.size = Vector2(icon_size + 8, icon_size + 8)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	add_child(_icon)
	_badge_style.bg_color = Color(0.03, 0.04, 0.06, 0.92)
	_badge_style.set_corner_radius_all(4)
	_badge_style.content_margin_left = 5
	_badge_style.content_margin_right = 5
	_badge.add_theme_stylebox_override("normal", _badge_style)
	_badge.add_theme_font_size_override("font_size", 13 if icon_size > 50 else 11)
	_badge.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_badge.position = at + Vector2(-2, -2)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)
	# A small rune circle on builders, like the ones on the Rune Slate.
	_rune_style.set_corner_radius_all(11)
	_rune_style.set_border_width_all(1)
	_rune_style.border_color = Color(1, 1, 1, 0.6)
	_rune.add_theme_stylebox_override("normal", _rune_style)
	_rune.add_theme_font_size_override("font_size", 12)
	_rune.add_theme_color_override("font_outline_color", Color.BLACK)
	_rune.add_theme_constant_override("outline_size", 4)
	_rune.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rune.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rune.size = Vector2(22, 22)
	_rune.position = at + Vector2(icon_size - 18, icon_size - 20)
	_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rune.visible = false
	add_child(_rune)
	_name.add_theme_font_size_override("font_size", 14)
	_name.position = Vector2(0, icon_size + 7)
	_name.size = Vector2(tile_size.x, tile_size.y - icon_size - 7)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.max_lines_visible = 2
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.visible = not is_key
	add_child(_name)


## `badge` is the key name. `selected` is the gold ring; `bad` is the red one.
func show_ability(f: String, a: AbilityData, badge: String, selected: bool = false, bad: bool = false) -> void:
	file = f
	_icon.ability = a
	_badge.text = badge
	_badge.visible = badge != ""
	_badge.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_badge.reset_size()
	if _badge.size.x > icon_size:
		_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR
		_badge.size.x = icon_size
	_name.text = a.display_name if a != null else ""
	var on_bar := not is_key and badge != ""
	_name.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6) if on_bar else Color(0.88, 0.9, 0.95))
	var ring := Color(1.0, 0.85, 0.35)
	if bad:
		ring = Color(1.0, 0.35, 0.3)
	elif not selected:
		ring = Color(0.45, 0.52, 0.65, 0.7) if is_key and a == null else (Color(0.3, 0.36, 0.46) if is_key else Color.TRANSPARENT)
	_frame_style.border_color = ring
	_frame_style.set_border_width_all(3 if selected or bad else 2)


var _tween: Tween


func _grow(to: float) -> void:
	# A card that is being taken away still loses its focus.
	if not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_icon, "scale", Vector2.ONE * to, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The stamp when an ability lands on this key: the icon drops in and a ring of its colour spreads.
func stamp() -> void:
	if _icon.ability == null:
		return
	_grow(1.0)
	_icon.scale = Vector2.ONE * 1.45
	_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_icon, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ring := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = AbilityIcon.tint(_icon.ability)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	ring.add_theme_stylebox_override("panel", sb)
	ring.position = _frame.position
	ring.size = _frame.size
	ring.pivot_offset = ring.size / 2.0
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ring)
	var t := ring.create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector2.ONE * 1.5, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(ring, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(ring.queue_free)


func show_rune(letter: String, color: Color) -> void:
	_rune.text = letter
	_rune_style.bg_color = color
	_rune.visible = letter != ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		right_clicked.emit()
		accept_event()


func _get_drag_data(_at: Vector2) -> Variant:
	if file == "":
		return null
	var ghost := AbilityIcon.new()
	ghost.ability = _icon.ability
	ghost.size = Vector2(icon_size, icon_size)
	ghost.position = -ghost.size / 2.0
	ghost.modulate.a = 0.85
	var holder := Control.new()
	holder.add_child(ghost)
	set_drag_preview(holder)
	return {"ability_file": file}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return is_key and data is Dictionary and (data as Dictionary).has("ability_file")


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(String((data as Dictionary)["ability_file"]))

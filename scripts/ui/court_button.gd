class_name CourtButton
extends Button
## A button of the title and character screens: words, and a line under them that grows out from the
## middle and ends in thorns when you point at it. The `grand` one (Enter Hawmoor) has a frame.

var accent := CourtStyle.GOLD:
	set(v):
		accent = v
		queue_redraw()
var grand: bool = false
var _warm: float = 0.0
var _beat: float = 0.0


static func make(words: String, size_px: int, on_press: Callable, p_grand: bool = false) -> CourtButton:
	var b := CourtButton.new()
	b.text = words
	b.grand = p_grand
	b.add_theme_font_override(&"font", CourtStyle.letters())
	b.add_theme_font_size_override(&"font_size", size_px)
	b.custom_minimum_size.y = size_px * (2.4 if p_grand else 1.8)
	b.pressed.connect(on_press)
	if p_grand:
		# Its plate is drawn over the button's own words, so _draw writes them again on top.
		for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color", &"font_outline_color"]:
			b.add_theme_color_override(state, Color.TRANSPARENT)
	return b


func _init() -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 14
		empty.content_margin_right = 14
		add_theme_stylebox_override(state, empty)
	add_theme_color_override(&"font_color", Color(0.86, 0.80, 0.68))
	add_theme_color_override(&"font_hover_color", Color(1, 0.95, 0.82))
	add_theme_color_override(&"font_focus_color", Color(1, 0.95, 0.82))
	add_theme_color_override(&"font_pressed_color", Color(1, 0.98, 0.92))
	add_theme_color_override(&"font_hover_pressed_color", Color(1, 0.98, 0.92))
	add_theme_color_override(&"font_disabled_color", Color(0.5, 0.52, 0.56, 0.7))
	add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.55))
	add_theme_constant_override(&"outline_size", 6)


func _process(delta: float) -> void:
	_beat += delta
	var want := 1.0 if not disabled and (is_hovered() or has_focus() or (toggle_mode and button_pressed)) else 0.0
	if not is_equal_approx(want, _warm):
		_warm = move_toward(_warm, want, delta * 5.0)
		queue_redraw()
	elif grand:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if grand:
		var beat := 0.75 + 0.25 * sin(_beat * 2.2)
		# A dark leaf-shaped plate with a gold edge, brighter when you point at it.
		var tip := h * 0.5
		var plate := PackedVector2Array([Vector2(tip, 2), Vector2(w - tip, 2), Vector2(w, h * 0.5), Vector2(w - tip, h - 2), Vector2(tip, h - 2), Vector2(0, h * 0.5)])
		var night := Color(CourtStyle.NIGHT.lerp(accent, 0.10 + 0.16 * _warm), 0.78)
		var heart := Color(CourtStyle.NIGHT.lerp(accent, 0.28 + 0.22 * _warm), 0.85)
		draw_polygon(plate, [night, night, night, heart, heart, night])
		plate.append(plate[0])
		for k in 3:
			draw_polyline(plate, Color(accent, (0.05 + 0.10 * _warm) * beat), 14.0 - k * 4.0, true)
		draw_polyline(plate, Color(CourtStyle.GOLD, 0.65 + 0.35 * _warm), 1.5, true)
		for side: float in [-1.0, 1.0]:
			var at := Vector2(w * 0.5 + side * w * 0.5, h * 0.5)
			thorn_line(self, at, at + Vector2(side * 90.0, 0), Color(CourtStyle.GOLD, 0.5 + 0.4 * _warm), 1.5)
		var font := CourtStyle.letters()
		var px := get_theme_font_size(&"font_size")
		var from := Vector2(0, h * 0.5 + px * 0.24)
		var tone := Color(0.55, 0.56, 0.58) if disabled else Color(0.95, 0.86, 0.66).lerp(Color(1, 0.98, 0.9), _warm)
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 8, Color(0, 0, 0, 0.6))
		draw_string(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, tone)
		return
	if _warm > 0.0:
		var middle := Vector2(w * 0.5, h - 4)
		var reach := w * 0.5 * smoothstep(0.0, 1.0, _warm)
		for side: float in [-1.0, 1.0]:
			thorn_line(self, middle, middle + Vector2(side * reach, 0), Color(accent, 0.9 * _warm), 1.5)


## A line that thins out toward `to`, with two thorns on it.
static func thorn_line(on: CanvasItem, from: Vector2, to: Vector2, color: Color, thick: float) -> void:
	var d := to - from
	var n := Vector2(-d.y, d.x).normalized()
	on.draw_polygon(PackedVector2Array([from - n * thick * 0.5, from + n * thick * 0.5, to]), [color, color, Color(color, 0.0)])
	for t: float in [0.38, 0.66]:
		var at := from + d * t
		var along := d.normalized()
		var up := n * (1.0 if t < 0.5 else -1.0)
		on.draw_polygon(PackedVector2Array([at - along * 2.5, at + along * 2.5, at + up * 7.0 + along * 5.0]), [Color(color, color.a * (1.0 - t))])

class_name TownCompass
extends Control
## The thin compass at the top of the screen in town (specs/town-compass). It shows whenever the
## level has CompassMarkers and the setting is on.

const POINTS := {0: "N", 90: "E", 180: "S", 270: "W"}

var tuning: CompassTuning = load("res://data/ui/compass.tres")
var player: Player
## The place named under the strip now, or "" (tests read it).
var named: String = ""
## Icon names drawn last frame, nearest first (tests read it).
var shown: Array[StringName] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	visible = player != null and Settings.data.show_compass and get_tree().get_first_node_in_group(&"compass_markers") != null
	# The big floating names say the same thing, so only one of the two shows (TC8).
	get_tree().set_group(&"area_names", &"visible", not visible)
	if visible:
		var room := get_viewport_rect().size
		size = Vector2(minf(tuning.width, room.x * 0.4), 80)
		position = Vector2((room.x - size.x) / 2.0, tuning.top)
		queue_redraw()


## Everything on the strip now, nearest first: {"icon", "name", "color", "metres", "degrees"}.
func places(look: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var me := player.global_position
	for n in get_tree().get_nodes_in_group(&"compass_markers"):
		var m := n as CompassMarker
		var d := _metres(me, m.global_position)
		if CompassMath.in_range(d, m.from_metres, m.to_metres):
			out.append({"icon": m.icon, "name": m.shown_name(), "color": tuning.color, "metres": d,
				"degrees": CompassMath.offset(look, me, m.global_position)})
	for p in Party.members(get_tree()):
		if p is RemotePlayer:
			out.append({"icon": &"party_member", "name": (p as RemotePlayer).display_name, "color": Game.base_class_look(p.class_id)["ui"],
				"metres": _metres(me, p.global_position), "degrees": CompassMath.offset(look, me, p.global_position)})
	out = out.filter(func(e: Dictionary) -> bool: return absf(e["degrees"]) < tuning.half_view)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["metres"] < b["metres"])
	return out


static func _metres(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## One piece of the shadow: from x `from` to `to`, with a colour for each corner, clockwise from the top left.
func _shade_piece(from: float, to: float, band: Array, colors: Array[Color]) -> void:
	draw_polygon(PackedVector2Array([Vector2(from, band[0]), Vector2(to, band[0]), Vector2(to, band[1]), Vector2(from, band[1])]), PackedColorArray(colors))


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if player == null or cam == null:
		return
	var look := CompassMath.heading(-cam.global_basis.z)
	var mid := size.x / 2.0
	var per_degree := mid / tuning.half_view
	var font := get_theme_default_font()
	var line_y := 42.0
	# A soft shadow, so it reads on pale blossom and bright sky. No frame.
	for band: Array in [[0.0, 12.0, 0.0, 1.0], [12.0, size.y - 24.0, 1.0, 1.0], [size.y - 24.0, size.y + 12.0, 1.0, 0.0]]:
		var top_shade := Color(tuning.shade, tuning.shade.a * band[2])
		var low_shade := Color(tuning.shade, tuning.shade.a * band[3])
		var none := Color(tuning.shade, 0.0)
		# Full strength behind the icons, fading only over the outer part where they fade too.
		var inner := mid * (1.0 - tuning.edge_fade)
		_shade_piece(mid - inner, mid + inner, band, [top_shade, top_shade, low_shade, low_shade])
		_shade_piece(0.0, mid - inner, band, [none, top_shade, low_shade, none])
		_shade_piece(mid + inner, size.x, band, [top_shade, none, none, low_shade])
	# The line fades out at both ends.
	var clear := Color(tuning.line_color, 0.0)
	draw_polyline_colors(PackedVector2Array([Vector2(0, line_y), Vector2(mid * 0.5, line_y), Vector2(mid * 1.5, line_y), Vector2(size.x, line_y)]),
		PackedColorArray([clear, tuning.line_color, tuning.line_color, clear]), 1.5, true)
	draw_line(Vector2(mid, line_y - 4), Vector2(mid, line_y + 4), tuning.color, 2.0, true)
	for deg in range(0, 360, 15):
		var off := CompassMath.turn(look, deg)
		var a := CompassMath.alpha(off, tuning.half_view, tuning.edge_fade)
		if a <= 0.0:
			continue
		var x := mid + off * per_degree
		if POINTS.has(deg):
			_text(font, POINTS[deg], Vector2(x, line_y + 22), 18, Color(tuning.color, a * 0.8))
		else:
			draw_line(Vector2(x, line_y), Vector2(x, line_y + 4), Color(tuning.line_color, tuning.line_color.a * a), 1.0, true)
	var list := places(look)
	var xs: Array[float] = []
	shown.clear()
	for e in list:
		xs.append(mid + float(e["degrees"]) * per_degree)
		shown.append(e["icon"])
	var hidden := CompassMath.covered(xs, tuning.icon_size)
	# Farthest first, so the nearest is drawn on top.
	for i in range(list.size() - 1, -1, -1):
		var e := list[i]
		var a := CompassMath.alpha(e["degrees"], tuning.half_view, tuning.edge_fade) * (tuning.covered_alpha if hidden[i] else 1.0)
		var near := 1.0 - clampf(inverse_lerp(tuning.near_metres, tuning.far_metres, e["metres"]), 0.0, 1.0)
		var side := lerpf(tuning.icon_size, tuning.icon_size_near, near)
		var box := Rect2(xs[i] - side / 2.0, line_y - 4.0 - side, side, side)
		UiIcon.draw_on(self, e["icon"], Rect2(box.position + Vector2(1, 1.5), box.size), Color(0, 0, 0, a * 0.7))
		UiIcon.draw_on(self, e["icon"], box, Color(e["color"], a))
	named = ""
	for i in list.size():
		if not hidden[i] and absf(list[i]["degrees"]) <= tuning.name_degrees:
			named = list[i]["name"]
			_text(font, "%s   %d m" % [named, int(list[i]["metres"])], Vector2(mid, line_y + 44), 20, tuning.color)
			break


func _text(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from := at - Vector2(w / 2.0, 0)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, color.a * 0.8))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

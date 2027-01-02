class_name ReiverMeter
extends Control
## Hits in a row and the Crown above the bar of Stephen's Reiver, with his changed shots beside
## them (specs/stephens-reiver SR3, SR4). With two guns: how long the rage lasts.

const PIP := 15.0
const BLUE := Color("5a9dff")
const EMPTY := Color(0.04, 0.06, 0.1, 0.8)
const TRICK_COLORS: Dictionary[StringName, Color] = {&"thorns": Color("6f9a3f"), &"bogfire": Color("6dffa0"), &"iron": Color("d3dcea")}

var combat: StephensReiverCombat
var _words := Label.new()
var _seen: int = 0
var _pop: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_font_size_override(&"font_size", 13)
	_words.add_theme_color_override(&"font_color", Color(0.85, 0.9, 1.0))
	_words.add_theme_color_override(&"font_outline_color", Color(0.02, 0.03, 0.06, 0.9))
	_words.add_theme_constant_override(&"outline_size", 5)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.size = Vector2(400, 20)
	_words.position = Vector2(-200, -26)
	add_child(_words)


func _process(delta: float) -> void:
	if combat == null or not is_instance_valid(combat) or combat.row == null:
		return
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	if combat.row.hits != _seen:
		_pop = 1.0 if combat.row.hits > _seen else 0.0
		_seen = combat.row.hits
	_words.text = ""
	if StephensReiverCombat.two_guns():
		_words.text = "ENRAGED  %.1f" % combat.player.auras.remaining(&"enraged") if combat.enraged() else ""
	elif combat.crowned != null:
		_words.text = "CROWNED  %d" % ceili(combat.crowned.auras.remaining(&"crowned")) if is_instance_valid(combat.crowned) else ""
	elif _seen > 1:
		_words.text = "%d in a row" % _seen
	queue_redraw()


func _draw() -> void:
	if combat == null or not is_instance_valid(combat) or combat.row == null:
		return
	if StephensReiverCombat.two_guns():
		if combat.enraged():
			var share := combat.player.auras.remaining(&"enraged") / combat.rt.rage_longest
			draw_rect(Rect2(-90, 12, 180, 8), EMPTY)
			draw_rect(Rect2(-90, 12, 180 * share, 8), BLUE)
		return
	var n := combat.rt.crown_hits
	var step := PIP * 2.0 + 8.0
	var left := -(n - 1) * 0.5 * step
	for i in n:
		var at := Vector2(left + i * step, 17)
		var lit := i < combat.row.to_crown()
		var zoom := 1.0 + (0.3 * _pop if i == combat.row.to_crown() - 1 else 0.0)
		if i == n - 1:
			_crown(at, combat.crowned != null, zoom)
			continue
		draw_circle(at, PIP * 0.8 * zoom, BLUE if lit else EMPTY, true, -1.0, true)
		draw_arc(at, PIP * 0.8 * zoom, 0.0, TAU, 24, Color(0.6, 0.7, 0.88), 2.0, true)
	for i in combat.tricks.size():
		draw_circle(Vector2(-left + step + i * 20.0, 17), 7.0, TRICK_COLORS[combat.tricks[i]], true, -1.0, true)


func _crown(at: Vector2, lit: bool, zoom: float) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(-15, 11), Vector2(-17, -8), Vector2(-7, 1), Vector2(0, -13), Vector2(7, 1), Vector2(17, -8), Vector2(15, 11)]:
		points.append(at + p * zoom)
	draw_colored_polygon(points, BLUE if lit else EMPTY)
	points.append(points[0])
	draw_polyline(points, Color(0.6, 0.7, 0.88), 2.0, true)

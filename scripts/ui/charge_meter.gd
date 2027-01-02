class_name ChargeMeter
extends Control
## The charges on the enemy you aim at, above the action bar, where the three vow slots are for
## others (specs/four-spells FS7). Drops are water, bolts are lightning. Small ones circle you.

const PIP := 34.0
const WATER := Color("3f8dff")
const BOLT := Color("ffd84a")

var combat: StormChargesCombat
var _words := Label.new()
var _seen: int = 0
var _pop: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_font_size_override(&"font_size", 13)
	_words.add_theme_color_override(&"font_color", Color(0.85, 0.88, 1.0))
	_words.add_theme_color_override(&"font_outline_color", Color(0.02, 0.03, 0.06, 0.9))
	_words.add_theme_constant_override(&"outline_size", 5)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.size = Vector2(400, 20)
	_words.position = Vector2(-200, -26)
	add_child(_words)


func _process(delta: float) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	var c := _aimed()
	if c.total() > _seen:
		_pop = 1.0
	_seen = c.total()
	_words.text = "READY: 6 charges" if c.is_full() else ""
	if combat.orbit.total() > 0 and not c.is_full():
		_words.text = "%d around you" % combat.orbit.total()
	queue_redraw()


func _aimed() -> StormCharges:
	var t := combat.player.targeting.resolve_enemy()
	return combat.charges_on(t) if t != null else StormCharges.new(combat.ct.limit)


func _draw() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var c := _aimed()
	var step := PIP + 6.0
	for i in c.limit:
		var at := Vector2((i - (c.limit - 1) * 0.5) * step, PIP * 0.5)
		draw_circle(at, PIP * 0.5, Color(0.04, 0.06, 0.1, 0.8), true, -1.0, true)
		draw_arc(at, PIP * 0.5, 0.0, TAU, 32, Color.WHITE if c.is_full() else Color(0.45, 0.52, 0.66), 2.0, true)
		if i < c.total():
			_pip(at, i < c.water, 1.0 + (0.35 * _pop if i == c.total() - 1 else 0.0))
	for i in combat.orbit.total():
		_pip(Vector2(c.limit * step * 0.5 + 16.0 + i * 18.0, PIP * 0.5), i < combat.orbit.water, 0.55)


func _pip(at: Vector2, water: bool, zoom: float) -> void:
	var points: PackedVector2Array
	if water:
		for i in 17:
			var a := lerpf(-0.18 * PI, 1.18 * PI, i / 16.0)
			points.append(at + (Vector2(cos(a), sin(a)) * 8.0 + Vector2(0, 3)) * zoom)
		points.append(at + Vector2(0, -12) * zoom)
	else:
		for p: Vector2 in [Vector2(3, -12), Vector2(-7, 2), Vector2(-1, 2), Vector2(-4, 12), Vector2(7, -3), Vector2(1, -3)]:
			points.append(at + p * zoom)
	draw_colored_polygon(points, WATER if water else BOLT)
	points.append(points[0])
	draw_polyline(points, Color(1, 1, 1, 0.75), 1.2, true)

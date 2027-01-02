class_name SaplingMeter
extends Control
## The Seer's saplings above the action bar, the oldest on the left because it acts first
## (specs/four-spells FS14). Each kind has its own picture. A ring shows how long one stays, and a
## small mark under it that it sits on somebody.

const PIP := 34.0
const DARK := Color(0.04, 0.06, 0.05, 0.82)

var combat: SaplingsSeerCombat
var _words := Label.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_font_size_override(&"font_size", 16)
	_words.add_theme_color_override(&"font_color", Color(0.9, 1.0, 0.85))
	_words.add_theme_color_override(&"font_outline_color", Color(0.02, 0.05, 0.03, 0.9))
	_words.add_theme_constant_override(&"outline_size", 5)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.size = Vector2(400, 20)
	_words.position = Vector2(-200, -24)
	add_child(_words)


func _process(_delta: float) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	if is_instance_valid(combat.treant) and combat.treant.left > 0.0:
		_words.text = "OATHTREE  %d" % ceili(combat.treant.left)
	elif combat.grove.list.size() >= combat.gt.treant_cost and combat.slot_of(&"walking_grove") >= 0:
		_words.text = "READY: Oathtree"
	else:
		_words.text = ""
	queue_redraw()


func _draw() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var list := combat.grove.list
	var n := combat.grove.limit
	for i in n:
		var at := Vector2((i - (n - 1) * 0.5) * (PIP + 6.0), PIP * 0.5)
		draw_circle(at, PIP * 0.5, DARK, true, -1.0, true)
		if i >= list.size():
			draw_arc(at, PIP * 0.5, 0.0, TAU, 32, Color(0.4, 0.48, 0.42, 0.6), 1.5, true)
			continue
		var s := list[i]
		var c := SaplingsSeerCombat.KIND_COLORS[s.kind]
		var share := 1.0 if s.own else clampf(s.left / combat.gt.seconds, 0.0, 1.0)
		draw_arc(at, PIP * 0.5, -PI * 0.5, -PI * 0.5 + TAU * share, 32, c, 2.5 if s.power <= 1.0 else 4.5, true)
		_tree(at, s.kind, c)
		if s.host != null:
			draw_circle(at + Vector2(0, PIP * 0.5 + 6.0), 3.0, Color(1.0, 0.45, 0.35) if s.host is EnemyBase else Color(0.5, 1.0, 0.6), true, -1.0, true)


func _tree(at: Vector2, kind: StringName, c: Color) -> void:
	draw_line(at + Vector2(0, 11), at + Vector2(0, 1), c.darkened(0.35), 3.0, true)
	match kind:
		Saplings.BIRCH:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -12), at + Vector2(7, 0), at + Vector2(4, 5), at + Vector2(-4, 5), at + Vector2(-7, 0)]), c)
		Saplings.ROWAN:
			for p: Vector2 in [Vector2(0, -8), Vector2(-6, -3), Vector2(6, -3), Vector2(-3, 2), Vector2(3, 2)]:
				draw_circle(at + p, 3.6, c, true, -1.0, true)
		Saplings.HAWTHORN:
			for k in 7:
				draw_line(at + Vector2(0, -2), at + Vector2(0, -2) + Vector2.from_angle(PI + PI * k / 6.0) * 11.0, c, 2.2, true)
		Saplings.WILLOW:
			for k in 5:
				var x := (k - 2) * 4.0
				draw_polyline(PackedVector2Array([at + Vector2(0, -8), at + Vector2(x * 1.1, -7), at + Vector2(x * 1.3, 6.0 - absf(x) * 0.3)]), c, 2.0, true)

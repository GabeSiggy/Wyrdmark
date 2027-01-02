class_name StoneSight
extends Control
## What Stephen's Reiver sees: a cross where a shot landed, blue for a weak spot, and the rim of the
## holed stone while he aims through it (specs/stephens-reiver SR2).

const STONE := Color(0.055, 0.06, 0.065)
const BLUE := Color(0.4, 0.7, 1.0)
const MARK_SECONDS := 0.22

var combat: StephensReiverCombat:
	set(v):
		if v != combat and v != null:
			v.shot.connect(_on_shot)
		combat = v
var _mark: float = 0.0
var _weak := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _on_shot(landed: bool, weak: bool) -> void:
	_mark = MARK_SECONDS if landed else 0.0
	_weak = weak


func _process(delta: float) -> void:
	if combat != null and is_instance_valid(combat) and (_mark > 0.0 or combat.sight > 0.0 or visible):
		_mark = maxf(0.0, _mark - delta)
		queue_redraw()


func _draw() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var mid := size * 0.5
	var open := combat.sight
	if open > 0.01:
		var r := size.y * lerpf(1.1, 0.43, open)
		# An uneven hole: a wide dark ring with a chipped inner edge.
		var edge := PackedVector2Array()
		var out := PackedVector2Array()
		for i in 65:
			var a := TAU * i / 64
			var chip := 1.0 + 0.018 * sin(a * 3.0 + 0.7) + 0.011 * sin(a * 7.0)
			edge.append(mid + Vector2(cos(a), sin(a)) * r * chip)
			out.append(mid + Vector2(cos(a), sin(a)) * size.length())
		for i in 64:
			draw_colored_polygon(PackedVector2Array([edge[i], edge[i + 1], out[i + 1], out[i]]), Color(STONE, 0.86 * open))
		draw_polyline(edge, Color(0.3, 0.32, 0.33, open), 14.0, true)
		draw_polyline(edge, Color(BLUE, 0.55 * open), 2.5, true)
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			draw_line(mid + way * 16.0, mid + way * 46.0, Color(BLUE, 0.6 * open), 1.5, true)
	if _mark > 0.0:
		var c := BLUE if _weak else Color.WHITE
		c.a = _mark / MARK_SECONDS
		var long := 15.0 if _weak else 10.0
		for way: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(mid + way * 7.0, mid + way * long, c, 3.0 if _weak else 2.0, true)

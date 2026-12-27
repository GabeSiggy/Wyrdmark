class_name BalanceMeter
extends Control
## The trial Knight's scale above the action bar (balance-knight spec BK5): a beam that tilts, a pan
## for each side, and a ruler that shows the exact step. A stand-in until there is final art.

const WIDTH := 300.0
const HEIGHT := 96.0
const INK := Color(0.9, 0.86, 0.72)
const TILT := 0.24
const ARM := 78.0

var combat: BalanceKnightCombat
## The drawn position glides after the real one.
var _shown: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size


func _process(delta: float) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	_shown = lerpf(_shown, combat.scale.position, 1.0 - exp(-10.0 * delta))
	queue_redraw()


func _draw() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var bone := combat.rune_color(&"bone")
	var blood := combat.rune_color(&"blood")
	var side := combat.scale.side()
	var reach := float(combat.bt.reach)
	var mid := WIDTH * 0.5
	draw_style_box(_plate(), Rect2(0, 0, WIDTH, HEIGHT))
	# The beam and its pans.
	var pivot := Vector2(mid, 24)
	var arm := Vector2.from_angle(_shown / reach * TILT) * ARM
	draw_line(pivot, Vector2(mid, 58), INK, 3.0, true)
	draw_line(pivot - arm, pivot + arm, INK, 3.0, true)
	draw_circle(pivot, 4.0, INK)
	_pan(pivot - arm, bone, side == &"bone")
	_pan(pivot + arm, blood, side == &"blood")
	# The ruler: 10 steps each way, with taller marks where a side begins.
	var y := 80.0
	var step := (WIDTH - 40.0) / (reach * 2.0)
	var lean := combat.bt.lean_from * step
	draw_rect(Rect2(20, y - 4, mid - lean - 20, 8), Color(bone, 0.75 if side == &"bone" else 0.3))
	draw_rect(Rect2(mid - lean, y - 4, lean * 2.0, 8), Color(INK, 0.75 if side == &"grave" else 0.12))
	draw_rect(Rect2(mid + lean, y - 4, mid - lean - 20, 8), Color(blood, 0.9 if side == &"blood" else 0.35))
	for i in range(-combat.bt.reach, combat.bt.reach + 1):
		var tall := 7.0 if i == 0 or absi(i) == combat.bt.lean_from else 3.0
		draw_line(Vector2(mid + i * step, y - tall), Vector2(mid + i * step, y + tall), Color(INK, 0.7), 1.0)
	var x := mid + _shown * step
	draw_colored_polygon(PackedVector2Array([Vector2(x, y + 2), Vector2(x - 6, y + 13), Vector2(x + 6, y + 13)]), Color.WHITE)
	# Words, so the side never depends on colour alone.
	var font := get_theme_default_font()
	draw_string(font, Vector2(8, 16), "BONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(bone, 1.0 if side == &"bone" else 0.6))
	draw_string(font, Vector2(WIDTH - 58, 16), "BLOOD", HORIZONTAL_ALIGNMENT_RIGHT, 50, 12, Color(blood.lightened(0.35), 1.0 if side == &"blood" else 0.6))


func _pan(at: Vector2, color: Color, on: bool) -> void:
	var low := at + Vector2(0, 18)
	draw_line(at, low + Vector2(-14, 0), Color(INK, 0.6), 1.0, true)
	draw_line(at, low + Vector2(14, 0), Color(INK, 0.6), 1.0, true)
	var bowl := PackedVector2Array()
	for i in 9:
		bowl.append(low + Vector2.from_angle(PI * i / 8.0) * Vector2(16, 8))
	draw_colored_polygon(bowl, Color(color, 1.0 if on else 0.45))
	if on:
		draw_line(low + Vector2(-17, 0), low + Vector2(17, 0), color.lightened(0.4), 2.0, true)


func _plate() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.085, 0.1, 0.82)
	sb.border_color = Color(0.5, 0.45, 0.35, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	return sb

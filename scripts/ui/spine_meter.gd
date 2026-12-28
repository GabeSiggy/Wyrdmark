class_name SpineMeter
extends Control
## The trial Knight's scale above the action bar (balance-knight spec BK5): a backbone with ten
## vertebrae on each side of the middle one. Towards Grave rotting flesh grows on it and flies come,
## towards Blood it gets bloody and drips. The words under it say the side and the exact step.

const SIZE := Vector2(540, 135)
const SHADER := preload("res://assets/ui/spine/spine.gdshader")
## Loaded when needed: the very first import can't preload pictures.
const ART := "res://assets/ui/spine/%s.png"
const DROP_COLOR := Color(0.42, 0.01, 0.02)
const FLY_COLOR := Color(0.03, 0.035, 0.03, 0.9)
## Drops per second at the far end of Blood, and how far they fall before they are gone.
const DROPS_PER_SECOND := 3.2
const FALL := 46.0
const FLIES := 4

var combat: BalanceKnightCombat
## The drawn steps glide after the real ones: (Grave, Blood).
var _shown := Vector2.ZERO
var _awake: float = 0.0
var _writhe: float = 0.0
var _was: int = 0
var _time: float = 0.0
## [place, seconds hanging, seconds falling, size]
var _drops: Array[Array] = []
var _material := ShaderMaterial.new()
var _front := Control.new()
var _words := Label.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	var spine := TextureRect.new()
	spine.texture = load(ART % "bare")
	spine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spine.size = SIZE
	spine.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = SHADER
	_material.set_shader_parameter(&"blood_tex", load(ART % "blood"))
	_material.set_shader_parameter(&"grave_tex", load(ART % "grave"))
	spine.material = _material
	add_child(spine)
	_front.size = SIZE
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_words.size = Vector2(160, 20)
	_words.position = Vector2(SIZE.x * 0.5 - 80, SIZE.y - 34)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_font_size_override(&"font_size", 14)
	_words.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.03, 0.9))
	_words.add_theme_constant_override(&"outline_size", 5)
	add_child(_words)


func _process(delta: float) -> void:
	if combat == null or not is_instance_valid(combat) or not is_visible_in_tree():
		return
	_time += delta
	_shown = _shown.lerp(combat.shown_steps(), 1.0 - exp(-7.0 * delta))
	if combat.scale.position != _was:
		_was = combat.scale.position
		_writhe = 1.0
	_writhe = move_toward(_writhe, 0.0, delta * 1.8)
	var up := combat.player.in_combat() or combat.shown_steps() != Vector2.ZERO
	_awake = move_toward(_awake, 1.0 if up else 0.0, delta * 2.0)
	_material.set_shader_parameter(&"grave", _shown.x)
	_material.set_shader_parameter(&"blood", _shown.y)
	_material.set_shader_parameter(&"writhe", _writhe * _writhe)
	_material.set_shader_parameter(&"awake", _awake)
	_words.text = combat.scale_title()
	var side := combat.scale.side()
	_words.add_theme_color_override(&"font_color", Color(0.8, 0.77, 0.68) if side == &"level" else combat.rune_color(side).lightened(0.6))
	_words.modulate.a = _awake
	_drip(delta)
	_front.queue_redraw()


## Where the underside of a vertebra is. Matches place() in tools/blender/spine_meter.py.
static func underside(vertebra: float) -> Vector2:
	var n := absf(vertebra)
	var unit := SIZE.x / 21.6
	return SIZE * 0.5 + Vector2(signf(vertebra) * (1.1 * n - 0.0135 * n * n), 1.05 + 0.0095 * n * n - 0.012 * n) * unit


func _drip(delta: float) -> void:
	var reach := float(combat.bt.reach)
	if _shown.y > 1.0 and randf() < delta * DROPS_PER_SECOND * _shown.y / reach:
		_drops.append([underside(randf_range(0.0, _shown.y)) + Vector2(randf_range(-6, 6), randf_range(0, 14)), 0.0, 0.0, randf_range(1.5, 2.6)])
	for d in _drops:
		if d[1] < 0.9:
			d[1] += delta
		else:
			d[2] += delta
	_drops = _drops.filter(func(d: Array) -> bool: return 260.0 * d[2] * d[2] < FALL)


func _draw_front() -> void:
	for d in _drops:
		var grown := minf(d[1] / 0.9, 1.0)
		var fallen: float = 260.0 * d[2] * d[2]
		var at: Vector2 = d[0] + Vector2(0, grown * 5.0 + fallen)
		var r: float = d[3] * grown
		var c := Color(DROP_COLOR, 1.0 - fallen / FALL)
		var tail := 5.0 * grown + minf(fallen * 0.35, 9.0)
		_front.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.8, -r * 0.3), at + Vector2(0, -tail - r), at + Vector2(r * 0.8, -r * 0.3)]), c)
		_front.draw_circle(at, r, c, true, -1.0, true)
		_front.draw_circle(at + Vector2(-r * 0.3, -r * 0.3), r * 0.3, Color(1, 0.75, 0.7, c.a * 0.7), true, -1.0, true)
	# Flies on the rot: they sit, then hop to another spot.
	var flies := clampf((_shown.x - 5.0) / 5.0, 0.0, 1.0) * FLIES
	for i in FLIES:
		var a := clampf(flies - i, 0.0, 1.0)
		if a <= 0.0:
			continue
		var beat := _time * (0.32 + 0.07 * i) + i * 1.7
		var from := _perch(i, floorf(beat))
		var to := _perch(i, floorf(beat) + 1.0)
		var hop := smoothstep(0.72, 1.0, fposmod(beat, 1.0))
		var air := sin(hop * PI)
		var at := from.lerp(to, hop) + Vector2(sin(_time * 31.0 + i) * 4.0, cos(_time * 27.0 + i * 2.0) * 4.0 - 16.0) * air
		_front.draw_circle(at, 1.7, Color(FLY_COLOR, FLY_COLOR.a * a), true, -1.0, true)
		_front.draw_circle(at + Vector2(1.6, -0.4), 1.1, Color(FLY_COLOR, FLY_COLOR.a * a), true, -1.0, true)
		_front.draw_line(at + Vector2(-0.4, -0.8), at + Vector2(-2.6, -2.2 - 1.6 * air), Color(0.75, 0.8, 0.8, 0.5 * a), 1.0, true)


func _perch(fly: int, turn: float) -> Vector2:
	var r := fposmod(sin(fly * 12.9 + turn * 78.2) * 43758.5, 1.0)
	var h := fposmod(sin(fly * 39.3 + turn * 11.1) * 24634.6, 1.0)
	return underside(-1.0 - r * maxf(_shown.x - 1.0, 0.0)) - Vector2(0, 6.0 + h * 34.0)

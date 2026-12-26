class_name AbilityIcon
extends Control
## An ability's icon (ability-screen spec U19, U23). The outline says what kind of ability it is,
## the edge colour says its school, and the picture says which one it is.
## Pictures live in data/ui/ability_art.tres.

const GOLD := Color(1.0, 0.84, 0.42)
## Rune strokes for abilities with no picture yet, right of a stave from y -1 (top) to 1 (bottom).
const RUNES := {
	"A": [[0, -1, .6, -.5], [0, -.5, .6, 0]],
	"B": [[0, -1, .5, -.5, 0, 0, .5, .5, 0, 1]],
	"C": [[.6, -.6, 0, 0, .6, .6]],
	"D": [[0, -.5, .55, 0, 0, .5]],
	"E": [[0, -1, .35, -.6, .7, -1, .7, 1]],
	"F": [[0, -.5, .6, -1], [0, -.05, .6, -.55]],
	"G": [[0, -.6, .6, .1], [.6, -.6, 0, .1]],
	"H": [[0, -.3, .6, .3], [.6, -1, .6, 1]],
	"I": [[0, -1, .35, -1], [0, 1, .35, 1]],
	"J": [[0, -.5, .45, -.2, 0, .1], [.45, -.2, .45, .6]],
	"L": [[0, -1, .5, -.7, .5, -.35]],
	"M": [[0, -1, .7, -.3], [.7, -1, 0, -.3], [.7, -1, .7, 1]],
	"N": [[0, -.15, .55, .35]],
	"O": [[0, -1, .5, -.4, 0, .2, .6, 1]],
	"P": [[0, -1, .35, -.6, .6, -1], [0, 1, .35, .6, .6, 1]],
	"R": [[0, -1, .55, -.55, 0, -.1, .6, 1]],
	"S": [[.1, -.9, .55, -.4, .1, 0, .55, .6]],
	"T": [[0, -1, .6, -.45]],
	"U": [[0, -1, .6, -.5, .6, 1]],
	"W": [[0, -1, .5, -.6, 0, -.2]],
	"Z": [[0, -.1, .6, -.9]],
}
## Letters without a rune of their own borrow a close one.
const SAME_AS := {"K": "C", "Q": "C", "V": "W", "X": "Z", "Y": "I"}

var ability: AbilityData:
	set(a):
		if a != ability:
			ability = a
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pictures are shown much smaller than they are, so they need their smaller copies.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## The bright colour of an ability's school, for names and borders that match its icon.
static func tint(a: AbilityData) -> Color:
	return _school_colors(a)[1]


static func _school_colors(a: AbilityData) -> Array[Color]:
	var art := AbilityArt.shared()
	var school: String = (art.abilities.get(String(a.id), {}) as Dictionary).get("tint", String(a.school))
	var pair: Array = art.schools.get(school, art.schools["none"])
	return [Color(String(pair[0])), Color(String(pair[1]))]


func _draw() -> void:
	if ability == null:
		return
	var art := AbilityArt.shared()
	var job := String(Loadout.job_of(ability))
	var colors := _school_colors(ability)
	var plate := colors[0]
	var bright := colors[1]
	# Frame
	var outline := PackedVector2Array()
	for p: Array in art.frames[job]:
		outline.append(_at(Vector2(p[0], p[1])))
	var edge := GOLD if job == "ultimate" else bright
	var picture := art.picture(ability.id)
	if picture != null:
		_draw_picture(outline, picture, float(art.picture_fit.get(job, 1.0)))
	else:
		_draw_plate(outline, plate, bright)
	outline.append(outline[0])
	# A wide soft line under the sharp one makes the edge glow.
	draw_polyline(outline, Color(edge, 0.16), _px(11.0), true)
	draw_polyline(outline, edge, _px(5.0 if job in ["spender", "ultimate"] else 3.0), true)
	if picture != null:
		return
	# No picture yet: the drawing
	var zoom: float = art.glyph_scale[job]
	var nudge: Array = art.glyph_offset.get(job, [0, 0])
	var move := Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2(50, 50) + Vector2(nudge[0], nudge[1])) * Transform2D(0.0, Vector2(-50, -50))
	var glyph := String((art.abilities.get(String(ability.id), {}) as Dictionary).get("glyph", ""))
	if art.glyphs.has(glyph):
		# A dark copy just below lifts the picture off the plate.
		var shadow := plate.darkened(0.65)
		var lower := move.translated_local(Vector2(0, 5))
		for step: Array in art.glyphs[glyph]:
			if not String(step[0]).begins_with("cut"):
				_draw_step(step, lower, zoom, shadow, shadow)
		for step: Array in art.glyphs[glyph]:
			_draw_step(step, move, zoom, plate, bright)
	else:
		_draw_name_rune(move, zoom, bright)


## The painted picture, cut to the outline.
func _draw_picture(outline: PackedVector2Array, picture: Texture2D, fit: float) -> void:
	var uv := PackedVector2Array()
	for p in outline:
		uv.append((p / size - Vector2(0.5, 0.5)) * fit + Vector2(0.5, 0.5))
	draw_colored_polygon(outline, Color.WHITE, uv, picture)


## The plate: lit in the middle in the school's colour, dark towards the bottom.
func _draw_plate(outline: PackedVector2Array, plate: Color, bright: Color) -> void:
	var middle := _at(Vector2(50, 42))
	var core := plate.lerp(bright, 0.3)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		draw_primitive(PackedVector2Array([middle, a, b]), PackedColorArray([core, _rim(plate, a), _rim(plate, b)]), PackedVector2Array())


func _rim(plate: Color, at: Vector2) -> Color:
	return plate.lightened(0.05).lerp(plate.darkened(0.55), at.y / maxf(size.y, 1.0))


func _px(units: float) -> float:
	return units * size.x / 100.0


func _at(p: Vector2) -> Vector2:
	return p * size / 100.0


func _points(list: Array, move: Transform2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in list:
		out.append(_at(move * Vector2(p[0], p[1])))
	return out


func _draw_step(step: Array, move: Transform2D, zoom: float, plate: Color, bright: Color) -> void:
	var what := String(step[0])
	var col := plate if what.begins_with("cut") else bright
	match what.trim_prefix("cut"):
		"poly":
			var pts := _points(step[1], move)
			draw_colored_polygon(pts, col)
		"line":
			var pts := _points(step[1], move)
			var w := _px(step[2] * zoom)
			draw_polyline(pts, col, w, true)
			for p in pts:
				draw_circle(p, w * 0.5, col, true, -1.0, true)
		"dot":
			draw_circle(_at(move * Vector2(step[1], step[2])), _px(step[3] * zoom), col, true, -1.0, true)
		"ring":
			draw_circle(_at(move * Vector2(step[1], step[2])), _px(step[3] * zoom), col, false, _px(step[4] * zoom), true)
		"arc":
			draw_arc(_at(move * Vector2(step[1], step[2])), _px(step[3] * zoom), deg_to_rad(step[4]), deg_to_rad(step[5]), 24, col, _px(step[6] * zoom), true)


## Two letters of the name as old runes sharing one stave (a bind rune).
func _draw_name_rune(move: Transform2D, zoom: float, bright: Color) -> void:
	var words := String(ability.id).to_upper().split("_", false)
	var first := words[0][0]
	var last := words[words.size() - 1]
	var second := last[0] if words.size() > 1 else last[last.length() - 1]
	var strokes: Array = [[0, -1, 0, 1]]
	var sides: Array = [1.0]
	for side in 2:
		var letter: String = [first, second][side]
		for s: Array in RUNES.get(SAME_AS.get(letter, letter), RUNES["I"]):
			strokes.append(s)
			sides.append(1.0 if side == 0 else -1.0)
	for n in strokes.size():
		var pts := PackedVector2Array()
		for i in range(0, (strokes[n] as Array).size(), 2):
			pts.append(_at(move * (Vector2(strokes[n][i] * sides[n], strokes[n][i + 1]) * 42.0 + Vector2(50, 50))))
		draw_polyline(pts, bright, _px(7.0 * zoom), true)

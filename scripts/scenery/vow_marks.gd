class_name VowMarks
extends RefCounted
## The letters of the world as line strokes: vow marks (hollow-courts spec HC6, HC7) and Ogham,
## the old Irish tree alphabet. A mark is a stem with a crown (moon, open ring, spiral or antler)
## and tally notches. The shapes live in one file, which the Blender scripts can read too.

const PATH := "res://data/vow_marks.json"

## Every mark as a list of strokes [x1, y1, x2, y2], about 1 high, x from -0.35 to 0.35.
static var all: Array = _read()


static func _read() -> Array:
	var out: Array = []
	for mark: Dictionary in ((load(PATH) as JSON).data as Dictionary)["marks"]:
		var strokes: Array = []
		for line: Array in mark["lines"]:
			for i in line.size() - 1:
				strokes.append([line[i][0], line[i][1], line[i + 1][0], line[i + 1][1]])
		out.append(strokes)
	return out


## Draws a mark on a flat face looking along +z, its foot at `at`.
static func mark(s: Sculpt, index: int, at: Vector3, height: float, color: Color, thick: float = 0.09) -> void:
	for stroke: Array in all[index % all.size()]:
		_stroke(s, at, Vector2(stroke[0], stroke[1]) * height, Vector2(stroke[2], stroke[3]) * height, thick * height, color)


## A line of marks from left to right.
static func row(s: Sculpt, first: int, count: int, at: Vector3, height: float, gap: float, color: Color) -> void:
	for i in count:
		mark(s, first + i * 5, at + Vector3((i - (count - 1) * 0.5) * gap, 0, 0), height, color)


## An Ogham inscription climbing a stone: a stem with groups of notches.
static func ogham(s: Sculpt, at: Vector3, height: float, color: Color, width: float = 0.3) -> void:
	_stroke(s, at, Vector2.ZERO, Vector2(0, height), 0.035, color)
	var y := height * 0.06
	while y < height * 0.92:
		var side := s.rng.randi_range(0, 2)
		for i in s.rng.randi_range(1, 4):
			if y > height * 0.95:
				break
			var a := Vector2(-width if side != 1 else 0.0, y)
			var b := Vector2(width if side != 0 else 0.0, y + (0.08 if side == 2 else 0.0))
			_stroke(s, at, a, b, 0.035, color)
			y += 0.075
		y += 0.13


static func _stroke(s: Sculpt, at: Vector3, a: Vector2, b: Vector2, thick: float, color: Color) -> void:
	var d := (b - a).normalized() * thick * 0.5
	var n := Vector2(-d.y, d.x)
	var pts: Array[Vector2] = [a - d + n, a - d - n, b + d - n, b + d + n]
	s.quad(at + Vector3(pts[0].x, pts[0].y, 0), at + Vector3(pts[1].x, pts[1].y, 0), at + Vector3(pts[2].x, pts[2].y, 0), at + Vector3(pts[3].x, pts[3].y, 0), color)

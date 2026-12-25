class_name RuneShapes
extends RefCounted
## Carved letters as line strokes: Elder Futhark runes (Norse) and Ogham (Celtic).
## Each rune is a list of [x1, y1, x2, y2] in a box 1 high, x from -0.5 to 0.5.
## Sowilo, tiwaz and othala are left out on purpose: modern hate groups use them as symbols.

const FUTHARK: Array = [
	[[-0.25, 0, -0.25, 1], [-0.25, 0.5, 0.3, 0.75], [-0.25, 0.75, 0.3, 1.0]],  # fehu, wealth
	[[-0.3, 0, -0.3, 1], [-0.3, 1, 0.3, 0.7], [0.3, 0.7, 0.3, 0]],  # uruz, strength
	[[-0.2, 0, -0.2, 1], [-0.2, 0.8, 0.25, 0.55], [0.25, 0.55, -0.2, 0.3]],  # thurisaz, thorn
	[[-0.2, 0, -0.2, 1], [-0.2, 1, 0.25, 0.75], [-0.2, 0.7, 0.25, 0.45]],  # ansuz, breath
	[[-0.25, 0, -0.25, 1], [-0.25, 1, 0.25, 0.78], [0.25, 0.78, -0.25, 0.52], [-0.25, 0.52, 0.3, 0]],  # raidho, journey
	[[0.25, 0.95, -0.2, 0.5], [-0.2, 0.5, 0.25, 0.05]],  # kaunan, torch
	[[-0.35, 0, 0.35, 1], [-0.35, 1, 0.35, 0]],  # gebo, gift
	[[-0.3, 0, -0.3, 1], [0.3, 0, 0.3, 1], [-0.3, 0.65, 0.3, 0.35]],  # hagalaz, hail
	[[0, 0, 0, 1], [-0.28, 0.65, 0.28, 0.4]],  # naudiz, need
	[[-0.1, 0, -0.1, 1], [-0.1, 1, 0.3, 0.7]],  # laguz, water
	[[-0.32, 0, -0.32, 1], [0.32, 0, 0.32, 1], [-0.32, 1, 0.32, 0.55], [0.32, 1, -0.32, 0.55]],  # mannaz, people
	[[-0.32, 0, -0.32, 1], [0.32, 0, 0.32, 1], [-0.32, 1, 0.32, 0], [0.32, 1, -0.32, 0]],  # dagaz, dawn
]


## Draws a rune on a flat face looking along +z, its foot at `at`.
static func rune(s: Sculpt, index: int, at: Vector3, height: float, color: Color, thick: float = 0.12) -> void:
	for stroke: Array in FUTHARK[index % FUTHARK.size()]:
		_stroke(s, at, Vector2(stroke[0], stroke[1]) * height, Vector2(stroke[2], stroke[3]) * height, thick * height, color)


## A line of runes from left to right.
static func row(s: Sculpt, first: int, count: int, at: Vector3, height: float, gap: float, color: Color) -> void:
	for i in count:
		rune(s, first + i * 5, at + Vector3((i - (count - 1) * 0.5) * gap, 0, 0), height, color)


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

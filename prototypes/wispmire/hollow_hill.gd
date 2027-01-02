class_name HollowHill
extends Node3D
## The queen's hill. At the start only the hawthorn on its top stands out of the black water. Each dead
## boss lifts it a step. With three lights burning it stands up and its four doors open (OM8).
## In the queen's last phase its roof breaks away (W14).

const SUNK := -20.5
const STEP := 2.2
const DOOR := 3.6
## Height and distance from the middle, from the foot to the top: outside and inside.
const OUTSIDE: Array[Vector2] = [Vector2(45, -5), Vector2(42.5, 1), Vector2(39, 7), Vector2(33, 12), Vector2(24, 16.5), Vector2(12, 19.5), Vector2(0.2, 20.5)]
const INSIDE: Array[Vector2] = [Vector2(29, -5), Vector2(28.5, 1), Vector2(26.5, 7), Vector2(22, 11.5), Vector2(15, 14.5), Vector2(7, 16), Vector2(0.2, 16.4)]

var risen: bool = false
var foot: Node3D
var crown: Node3D
var gates: Array[StaticBody3D] = []
var water: MeshInstance3D
## What stands in the court. Hidden while the hill is under water.
var inside: Node3D
var _move: Tween


func _ready() -> void:
	foot = Node3D.new()
	crown = Node3D.new()
	add_child(foot)
	add_child(crown)
	inside = Node3D.new()
	get_parent().add_child.call_deferred(inside)
	Scenery.lamp(inside, Vector3(0, 11, 0), Color(0.62, 0.66, 1.0), 6.0, 42.0, 0.0)
	inside.hide()
	var turf := Color(0.3, 0.36, 0.2, 2.0 + Sculpt.Stuff.LAND)
	var earth := Color(0.27, 0.24, 0.24, 2.0 + Sculpt.Stuff.ROCK)
	for top: bool in [false, true]:
		var s := Sculpt.new(61)
		_shell(s, OUTSIDE, turf, false, top)
		_shell(s, INSIDE, earth, true, top)
		if top:
			s.stuff = Sculpt.Stuff.BARK
			Props.gnarled_tree(s, Vector3(0, 19.6, 0), 13.0, WispmireScenery.BARK.lightened(0.3), Color(0.9, 0.84, 0.88), 1.3)
		else:
			_doorways(s)
		s.commit(crown if top else foot, 0.3)
	position.y = SUNK
	# Solid from the start: nobody gets near it before it stands.
	for i in 40:
		var a := TAU * (i + 0.5) / 40
		if _in_door(a, 35.0, 3.4):
			continue
		Scenery.block(get_parent(), Vector3(6.2, 14, 13), Vector3(sin(a), 0, cos(a)) * 35.5 + Vector3(0, 3, 0), rad_to_deg(a))


## Closes the four doors. After the walk map is read, so enemies can follow you in once they open.
func shut() -> void:
	for i in 4:
		var a := TAU * i / 4
		gates.append(Scenery.block(get_parent(), Vector3(17, 8, 1), Vector3(sin(a), 0, cos(a)) * 58.0 + Vector3(0, 2, 0), rad_to_deg(a)))


static func _in_door(a: float, r: float, half: float) -> bool:
	var off := absf(angle_difference(roundf(a / (PI * 0.5)) * PI * 0.5, a))
	return r * sin(off) < half


func _shell(s: Sculpt, line: Array[Vector2], color: Color, inward: bool, top: bool) -> void:
	const AROUND := 96
	for k in range(3 if top else 0, line.size() - 1 if top else 3):
		for i in AROUND:
			var a0 := TAU * i / AROUND
			var a1 := TAU * (i + 1) / AROUND
			if line[k].y < 5.0 and _in_door((a0 + a1) * 0.5, line[k].x, DOOR):
				continue
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for c: Vector2 in [Vector2(a0, k), Vector2(a1, k), Vector2(a1, k + 1), Vector2(a0, k + 1)]:
				var q := line[int(c.y)]
				var bump := 1.0 + 0.025 * sin(c.x * 9.0 + q.y) + 0.02 * sin(c.x * 23.0)
				p.append(Vector3(sin(c.x) * q.x * bump, q.y, cos(c.x) * q.x * bump))
				var slope := (line[mini(int(c.y) + 1, line.size() - 1)] - line[maxi(int(c.y) - 1, 0)]).normalized()
				var away := Vector3(sin(c.x) * slope.y, -slope.x, cos(c.x) * slope.y)
				n.append(-away if inward else away)
			var t := s.vary(color, 0.05)
			if inward:
				s.smooth_tri([p[0], p[2], p[1]], [n[0], n[2], n[1]], [t, t, t])
				s.smooth_tri([p[0], p[3], p[2]], [n[0], n[3], n[2]], [t, t, t])
			else:
				s.smooth_tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], [t, t, t])
				s.smooth_tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], [t, t, t])


## Four passages through the hill: stones on both sides, a slab on top, lights between.
func _doorways(s: Sculpt) -> void:
	for i in 4:
		s.begin(Vector3.ZERO, 90.0 * i)
		for z in range(28, 45, 2):
			for side: float in [-1.0, 1.0]:
				s.stuff = Sculpt.Stuff.STONE
				s.box(Vector3(0.9, 7.6, 1.95), Vector3(side * 3.6, 0.8, z), s.vary(WispmireScenery.STONE, 0.1), Vector3(0, s.rng.randf_range(-3, 3), side * 3.0))
			s.box(Vector3(8.0, 0.9, 2.1), Vector3(0, 4.9, z), s.vary(WispmireScenery.STONE, 0.1), Vector3(0, s.rng.randf_range(-2, 2), 0))
		Props.standing_stone(s, Vector3(-4.6, -3, 46), 11.0, 2.2, WispmireScenery.STONE, "ogham", WispmireScenery.FAE)
		Props.standing_stone(s, Vector3(4.6, -3, 46), 10.0, 2.2, WispmireScenery.STONE, "ogham", WispmireScenery.FAE)
		s.box(Vector3(12, 1.5, 2.2), Vector3(0, 6.6, 45.6), WispmireScenery.STONE, Vector3(0, 0, 2))
		for z: float in [31.0, 40.0]:
			Props._lantern_body(s, Vector3(2.6, 2.4, z), WispmireScenery.FAE, 1.3)
		s.end()


func lift(lights: int) -> void:
	var goal := 0.0 if lights >= Marsh.NUMBERS.lights_needed else SUNK + STEP * lights
	if lights >= Marsh.NUMBERS.lights_needed and not risen:
		risen = true
		inside.show()
		_fresh().tween_property(self, "position:y", 0.0, 9.0).set_trans(Tween.TRANS_SINE)
		_move.parallel().tween_property(water, "position:y", -7.0, 9.0)
		_move.tween_callback(_open)
	elif not risen:
		_fresh().tween_property(self, "position:y", goal, 4.0).set_trans(Tween.TRANS_SINE)


func _fresh() -> Tween:
	if _move != null:
		_move.kill()
	_move = create_tween()
	return _move


func open_now() -> void:
	_fresh().kill()
	inside.show()
	risen = true
	position.y = 0.0
	water.position.y = -7.0
	_open()


func _open() -> void:
	water.hide()
	for g in gates:
		g.queue_free()
	gates.clear()


func set_broken(broken: bool) -> void:
	if crown.visible == broken:
		crown.visible = not broken
		if broken:
			Fx.spray(get_parent(), Vector3(0, 9, 0), WispmireScenery.PEAT, 60, 12.0, true)

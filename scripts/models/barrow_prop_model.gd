class_name BarrowPropModel
extends CharacterModel
## Things in Saltgrave's boss rooms that you can hit but that never fight back: the Soul Urn, the
## hands reaching out of a grave and the knot of Brannoc's harpoon chain. Drawn with Sculpt.

const SPIRIT := Color(0.45, 1.0, 0.85)

var _kind: StringName = &""
var _moving: Array[Node3D] = []


func build(d: EnemyData) -> BarrowPropModel:
	_kind = d.id
	body_material = CharacterModel.mat(d.body_color)
	match d.id:
		&"soul_urn":
			_urn(d.body_color)
		&"grave_hands":
			_hands(d.body_color)
		&"water_wall":
			_water_wall(d)
		_:
			_chain_knot(d.body_color)
	return self


func _urn(color: Color) -> void:
	var s := Sculpt.new(31)
	s.lathe([Vector2(0.3, 0.0), Vector2(0.52, 0.35), Vector2(0.58, 0.7), Vector2(0.4, 1.05), Vector2(0.26, 1.2), Vector2(0.36, 1.34)], Vector3.ZERO, color.darkened(0.25), 10)
	s.layer = Sculpt.Layer.GLOW
	for i in 5:
		s.begin(Vector3.ZERO, i * 72.0)
		VowMarks.mark(s, 2 + i, Vector3(0, 0.62, 0.6), 0.36, SPIRIT)
		s.end()
	s.commit(self, 0.0, 1.6)
	# The spirit struggling to get out.
	var ghost := Node3D.new()
	add_child(ghost)
	var g := Sculpt.new(32)
	g.layer = Sculpt.Layer.GLOW
	g.ball(Vector3(0.2, 0.24, 0.2), Vector3(0, 1.75, 0), SPIRIT, 0.1)
	g.tube([Vector3(0, 1.3, 0), Vector3(0.1, 1.48, 0.05), Vector3(0, 1.7, 0)], 0.1, 0.18, SPIRIT.darkened(0.2), 6)
	g.commit(ghost, 0.0, 1.4, false)
	_moving.append(ghost)


## Dahan's wall of water: a curved sheet, wider than it is tall.
func _water_wall(d: EnemyData) -> void:
	var m := CharacterModel.see_through(d.body_color, 0.55, 0.5)
	for i in 5:
		var a := deg_to_rad((i - 2) * 26.0)
		part(null, CharacterModel.ball(1.5, d.body_height, 16), Vector3(sin(a) * 3.4, d.body_height * 0.5, 3.2 - cos(a) * 3.4), m, Vector3(0, -rad_to_deg(a), 0), Vector3(1, 1, 0.35))


func _hands(color: Color) -> void:
	for i in 4:
		var hand := Node3D.new()
		hand.position = Vector3(-0.42 + i * 0.28, -0.1, -0.5 + (i % 2) * 0.9)
		add_child(hand)
		var s := Sculpt.new(40 + i)
		var c := s.vary(color, 0.12)
		s.tube([Vector3(0, 0, 0), Vector3(0.04, 0.5, 0.03), Vector3(0, 0.95, 0)], 0.075, 0.055, c, 5)
		s.box(Vector3(0.24, 0.2, 0.09), Vector3(0, 1.04, 0), c)
		for f in 5:
			var x := -0.12 + f * 0.06
			s.tube([Vector3(x, 1.1, 0), Vector3(x * 1.7, 1.32, 0.05), Vector3(x * 1.9, 1.42, 0.17)], 0.03, 0.018, c, 4)
		s.commit(hand)
		_moving.append(hand)


func _chain_knot(color: Color) -> void:
	var s := Sculpt.new(50)
	for turn: float in [0.0, 60.0, 120.0]:
		s.begin(Vector3(0, 1.0, 0), turn, 1.0, Vector2(turn * 0.5, 30.0))
		var ring: Array = []
		for k in 13:
			var a := TAU * k / 12.0
			ring.append(Vector3(cos(a) * 0.4, sin(a) * 0.4, 0))
		s.tube(ring, 0.1, 0.1, color, 5)
		s.end()
	s.commit(self)
	var glow := Sculpt.new(51)
	glow.layer = Sculpt.Layer.GLOW
	glow.ball(Vector3(0.17, 0.17, 0.17), Vector3(0, 1.0, 0), Color(1.0, 0.45, 0.2), 0.2)
	glow.commit(self, 0.0, 2.0, false)


func _process(_delta: float) -> void:
	var t := Game.time
	for i in _moving.size():
		var n := _moving[i]
		if _kind == &"soul_urn":
			n.position = Vector3(sin(t * 5.0) * 0.1, sin(t * 3.0) * 0.12, cos(t * 4.0) * 0.1)
			n.rotation.y = t * 2.0
		else:
			n.rotation = Vector3(sin(t * 3.1 + i * 1.7) * 0.3, sin(t * 1.3 + i) * 0.6, cos(t * 2.3 + i * 2.1) * 0.25)


func melee_swing() -> void:
	pass


func cancel_tells() -> void:
	pass


func play_tell(_id: StringName, _info: Dictionary = {}) -> bool:
	return false

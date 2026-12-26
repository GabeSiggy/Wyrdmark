class_name DummyModel
extends CharacterModel
## A straw practice dummy: a stuffed sack on a post with outstretched arms, a pot helm and a
## painted target. Yard furniture, so it is part of the environment pass (environment-art spec E12).


func build(body_color: Color) -> DummyModel:
	body_material = CharacterModel.mat(body_color)
	walk_swing_degrees = 0.0
	# Everything that never changes colour is one mesh.
	var s := Sculpt.new(int(body_color.r * 100.0))
	s.cyl(0.13, 0.1, 1.9, Vector3.ZERO, Props.DARK_WOOD, 7)
	for t: float in [0.0, 90.0]:
		s.box(Vector3(1.0, 0.12, 0.16), Vector3(0, 0.06, 0), Props.DARK_WOOD, Vector3(0, t + 45.0, 0))
	s.cyl(0.06, 0.06, 1.6, Vector3(-0.8, 1.38, 0), Props.WOOD, 6, Vector3(0, 0, -90))
	var straw := Color(0.82, 0.68, 0.36)
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var a := TAU * i / 7.0
			s.tube([Vector3(side * 0.72, 1.38, 0), Vector3(side * 0.98, 1.38 + sin(a) * 0.12, cos(a) * 0.12)], 0.035, 0.01, straw, 3)
		s.cyl(0.13, 0.13, 0.06, Vector3(side * 0.7, 1.38, 0), Props.ROPE, 7, Vector3(0, 0, -90))
	for i in 11:
		var a := TAU * i / 11.0
		s.tube([Vector3(cos(a) * 0.2, 0.62, sin(a) * 0.2), Vector3(cos(a) * 0.32, 0.36, sin(a) * 0.32)], 0.05, 0.01, straw, 3)
	for y: float in [0.72, 1.12]:
		s.cyl(0.31, 0.31, 0.06, Vector3(0, y, 0), Props.ROPE, 9)
	# Pot helm with a nose guard, facing -Z like every model.
	s.lathe([Vector2(0.24, 0), Vector2(0.23, 0.12), Vector2(0.13, 0.28), Vector2(0.0, 0.34)], Vector3(0, 1.8, 0), Props.IRON.lightened(0.1), 9)
	s.box(Vector3(0.06, 0.22, 0.05), Vector3(0, 1.74, -0.22), Props.IRON.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.07, 0.03, 0.03), Vector3(side * 0.09, 1.74, -0.2), Color(0.12, 0.09, 0.07), Vector3(0, 0, side * 40.0))
	# Painted target on the chest.
	for ring: Array in [[0.2, Color(0.85, 0.8, 0.68)], [0.13, Color(0.68, 0.22, 0.17)], [0.06, Color(0.85, 0.8, 0.68)]]:
		s.cyl(ring[0], ring[0], 0.02, Vector3(0, 1.17, -0.27 - (0.2 - ring[0]) * 0.12), ring[1], 11, Vector3(-90, 0, 0))
	s.commit(self)
	part(null, CharacterModel.ball(0.34, 0.95, 9), Vector3(0, 1.08, 0), body_material, Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
	part(null, CharacterModel.ball(0.2, 0.42, 9), Vector3(0, 1.72, 0), body_material)
	for side: float in [-1.0, 1.0]:
		part(null, CharacterModel.rod(0.13, 0.1, 0.42, 7), Vector3(side * 0.48, 1.38, 0), body_material, Vector3(0, 0, 90 * side))
	return self

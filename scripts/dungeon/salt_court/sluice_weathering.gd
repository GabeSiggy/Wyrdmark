extends RefCounted
## Four wall-local frames. +Z always points into the room.
var s := Sculpt.new(2812)
const VOID := Color(0.055, 0.081, 0.073)
const LIMESTONE := Color(0.64, 0.61, 0.46)

func build(room: Node3D) -> void:
	var growth := Node3D.new()
	growth.name = "SluiceWeathering"
	room.add_child(growth)
	for node in room.find_children("*", "MeshInstance3D", true, false):
		var wall := node as MeshInstance3D
		var mat := wall.material_override as ShaderMaterial
		if not mat or mat.shader != Sculpt.WALL:
			continue
		var pos := room.to_local(wall.global_position)
		var fault := Vector4(-8, 18, 0.28, 16) if pos.z < 0 else Vector4(7, 18, 0.52, 16)
		if absf(pos.x) > 21.9:
			fault = Vector4(6, 18, -0.48, 17) if pos.x < 0 else Vector4(-10, 17, 0.52, 14)
		wall.set_instance_shader_parameter(&"sluice_fault", fault)
	s.floor_dark = 0
	s.worn_edges = false
	for side: float in [-1.0, 1.0]:
		s.pen = Transform3D(Basis.IDENTITY, Vector3(side * 12, 0, -18))
		_outfall()
		_shore(-8, 8)
		s.pen = Transform3D(Basis(Vector3.UP, PI), Vector3(side * 13, 0, 18))
		_shore(-8, 8)
		_kelp(Vector3(side * 7.9, 8, 0.19), 2.8)
		s.pen = Transform3D(Basis(Vector3.UP, -side * PI/2), Vector3(side * 22, 0, 0))
		_shore(-16, 16)
		for z: float in [-14.0, 0.0, 7.0]:
			_kelp(Vector3(z, 12.9, 0.6), s.rng.randf_range(2.1, 5.6))
	# Gallery fascia, below the guard and off the walking surface.
	s.pen = Transform3D(Basis(Vector3.UP, -PI/2), Vector3(7.5, 0, 0))
	for z: float in [-14.1, -7.4, 2.9]:
		_kelp(Vector3(z, 2.49, 0.04), 1.6)
		_colony(Vector3(z, 1.22, 0.03))
	_drain()
	_piers()
	s.commit(growth, 0.86, 1.8, false)

func _shore(left: float, right: float) -> void:
	var u := left
	while u < right:
		_colony(Vector3(u, s.rng.randf_range(0.86, 1.41), 0.12))
		u += s.rng.randf_range(1.4, 4.8)

func _outfall() -> void:
	for i in 9:
		var x := (i - 4) * 0.49
		var y := 9.0 - sqrt(2.54 * 2.54 - x * x)
		var lip := Vector3(x, y + 0.1, 1.75)
		if i % 3 == 0:
			_colony(lip)
		if s.rng.randf() < 0.78:
			_kelp(lip, s.rng.randf_range(1.3, 4.6))

## Folded, tapering blades in irregular fans. Two faces so the curl reads from below.
func _kelp(root: Vector3, length: float) -> void:
	for blade in 7:
		var phase := s.rng.randf() * TAU
		var foot := root + Vector3(s.rng.randf_range(-0.43, 0.43), 0, 0)
		var drop := length * s.rng.randf_range(0.37, 1.0)
		var tint := Color(0.09, 0.24, 0.18).lerp(Color(0.32, 0.37, 0.13), s.rng.randf())
		var a := foot
		var b := foot
		for j in range(1, 10):
			var t := j / 9.0
			var bend := phase + t * 6.0
			var mid := foot + Vector3(0.18 * sin(bend) + t * 0.31 * cos(phase), -drop * t, 0.19 + 0.13 * cos(bend))
			var w := Vector3(cos(bend), 0.15, sin(bend)) * (0.018 + 0.105 * sin(PI * t))
			s.quad(a, mid - w, mid + w, b, tint)
			s.quad(b, mid + w, mid - w, a, tint.darkened(0.15))
			a = mid - w
			b = mid + w

## Truncated shell cones with a pale rim and recessed dark mouth.
func _colony(root: Vector3) -> void:
	for i in 11:
		var center := root + Vector3(s.rng.randfn(0, 0.37), s.rng.randfn(0, 0.16), 0)
		var r := s.rng.randf_range(0.047, 0.17)
		var lip := center + Vector3(0, r * 0.4, r * 1.12)
		var tint := LIMESTONE.darkened(s.rng.randf_range(0, 0.45))
		for j in 6:
			var a := Vector3.RIGHT.rotated(Vector3.BACK, j * TAU / 6) * r
			var b := Vector3.RIGHT.rotated(Vector3.BACK, (j + 1) * TAU / 6) * r
			s.quad(center + a, center + b, lip + b*0.62, lip + a*0.62, tint)
			s.quad(lip + a*0.62, lip + b*0.62, lip + b*0.39, lip + a*0.39, LIMESTONE)
			s.tri(lip + a*0.39, lip + b*0.39, lip + Vector3.FORWARD*r*0.24, VOID)

## The isolated test room has no adjoining dungeon to hide the horizon.
## Keep the full eight metre opening clear and recess the grille beyond the seal.
func _drain() -> void:
	s.pen = Transform3D.IDENTITY
	var stone := LayoutKit.STONE.darkened(0.32)
	s.box(Vector3(10, 0.5, 12), Vector3(0, -0.26, 24), stone)
	s.box(Vector3(10, 0.5, 12), Vector3(0, 8.25, 24), stone)
	s.box(Vector3(10, 10, 1), Vector3(0, 4, 30), VOID)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(1, 9, 12), Vector3(side * 4.6, 4, 24), stone)
	for z: float in [17.85, 21.5, 25.5]:
		for side: float in [-1.0, 1.0]:
			for row in 5:
				s.box(Vector3(0.94, 1.58, 1), Vector3(side * 4.5, 0.8 + 1.6 * row, z), LayoutKit.STONE)
		# Shallow segmental arch above the entrance, fading into the roof further in.
		for i in range(-6, 7):
			var angle := i * 0.12
			var center := Vector3(6.25 * sin(angle), (3.86 if z < 18 else 1.32) + 6.25 * cos(angle), z)
			s.box(Vector3(0.74, 1.32 if i == 0 else 1.0, 1.06), center, LayoutKit.STONE, Vector3(0, 0, -rad_to_deg(angle)))
	for i in range(-7, 8):
		s.box(Vector3(0.17, 8, 0.2), Vector3(i * 0.54, 4, 26), SluiceHalf.IRON)
	for y: float in [1.5, 5.6]:
		s.box(Vector3(8, 0.22, 0.23), Vector3(0, y, 25.82), SluiceHalf.RUST)
	s.layer = Sculpt.Layer.GLOW
	s.box(Vector3(8.2, 8, 0.12), Vector3(0, 4, 28), Color(0.095, 0.20, 0.22))
	s.layer = Sculpt.Layer.SOLID

## The original column spacing carries the roof. Vary the history of each support.
func _piers() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-17, -3.5, 10, 17]:
			s.pen = Transform3D(Basis(Vector3.UP, -side * PI/2), Vector3(side * 21.4, 0, z))
			if absf(z) == 17:
				# Squared, stepped corner footings, taller on the intake wall.
				var courses := 5 if z < 0 else 3
				for row in courses:
					var span := 2.45 - row * 0.19
					s.box(Vector3(span, 0.85, span), Vector3(0, 0.45 + 0.9 * row, 0), LayoutKit.STONE.darkened(row * 0.055))
			if (side < 0 and z == -3.5) or (side > 0 and z == 10):
				# Split shafts held together by old copper straps and vertical splints.
				var offset := 1.8 if side > 0 else 0.0
				for x: float in [-0.49, 0.49]:
					s.box(Vector3(0.19, 6, 0.26), Vector3(x, 6.5 + offset, 0.67), SluiceHalf.IRON)
				for y: float in [3.7, 4.4, 8.9]:
					s.cyl(0.99, 0.99, 0.34, Vector3(0, y + offset, 0), SluiceHalf.RUST, 8)
					for x: float in [-0.49, 0.49]:
						s.box(Vector3(0.16, 0.16, 0.22), Vector3(x, y + offset + 0.17, 0.85), LIMESTONE.darkened(0.3))
			elif z != 17:
				var y := s.rng.randf_range(7.5, 12.5)
				s.cyl(1.12, 1.04, 0.48, Vector3(0, y, 0), LayoutKit.STONE, 8)
				_kelp(Vector3(-0.35, y + 0.12, 0.99), s.rng.randf_range(2.8, 5.8))
				_kelp(Vector3(0.38, y + 0.08, 0.99), s.rng.randf_range(1.4, 3.7))

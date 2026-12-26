extends Node3D
## The bell wall continues around the lip and up inside the casting.

const PROFILE := [
	Vector2(0.04, 3.82), Vector2(0.81, 3.82), Vector2(1.03, 3.75),
	Vector2(1.18, 3.55), Vector2(1.21, 3.39), Vector2(1.28, 3.35),
	Vector2(1.27, 3.29), Vector2(1.22, 3.26), Vector2(1.26, 2.93),
	Vector2(1.31, 2.91), Vector2(1.31, 2.84), Vector2(1.27, 2.82),
	Vector2(1.35, 2.06), Vector2(1.48, 1.36), Vector2(1.6, 0.95),
	Vector2(1.68, 0.93), Vector2(1.7, 0.87), Vector2(1.65, 0.84),
	Vector2(1.79, 0.53), Vector2(1.87, 0.51), Vector2(1.89, 0.44),
	Vector2(1.84, 0.42), Vector2(2.03, 0.24), Vector2(2.16, 0.18),
	Vector2(2.17, 0.06), Vector2(2.12, 0.0), Vector2(1.93, 0.0),
	Vector2(1.88, 0.21), Vector2(1.54, 0.65), Vector2(1.31, 1.33),
	Vector2(1.13, 2.47), Vector2(1.04, 3.34), Vector2(0.89, 3.54),
	Vector2(0.04, 3.54)
]
const STEPS := 168


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := 0
	var profile := PackedVector2Array()
	for segment: int in PROFILE.size() - 1:
		var a: Vector2 = PROFILE[segment]
		var b: Vector2 = PROFILE[segment + 1]
		var count := ceili(a.distance_to(b) * 14)
		for step: int in count:
			profile.append(a.lerp(b, float(step) / count))
			_ring(st, row, profile[-1])
			row += 1
	_ring(st, row, PROFILE.back())
	profile.append(PROFILE.back())
	# Duplicate the seam vertices so the torn faces keep hard normals.
	var cut := Geometry2D.triangulate_polygon(profile)
	for side: int in [-1, 1]:
		var start := (row + 1) * (STEPS + 1) + (profile.size() if side == 1 else 0)
		for point: Vector2 in profile:
			var a := _fracture(point.y, side)
			st.set_uv(Vector2(a / TAU, point.y))
			st.set_color(Color(point.x / 3.0, 1, 0))
			st.add_vertex(Vector3(cos(a) * point.x, point.y, sin(a) * point.x))
		for k: int in cut.size():
			st.add_index(start + cut[k if side == 1 else cut.size() - k - 1])
	st.generate_normals(true)
	var casting := MeshInstance3D.new()
	casting.mesh = st.commit()
	var bronze := ShaderMaterial.new()
	bronze.shader = preload("res://assets/sleeper/bronze.gdshader")
	bronze.set_shader_parameter("patina", preload("res://assets/scans/bronze/color.jpg"))
	bronze.set_shader_parameter("grain", preload("res://assets/scenery/grain.png"))
	casting.material_override = bronze
	add_child(casting)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("513925")
	iron.roughness = 0.52
	iron.metallic = 0.72
	for i: int in 10:
		var link := MeshInstance3D.new()
		var loop := TorusMesh.new()
		loop.inner_radius = 0.19
		loop.outer_radius = 0.34
		link.mesh = loop
		link.material_override = iron
		add_child(link)
		link.position = Vector3(0.43 * i, 3.98 + sin(i * 0.52) * 0.26, -0.38 * i + 0.012 * i * i)
		link.rotation = Vector3(PI * 0.5 if i % 2 == 0 else 0.0, 0.64 - 0.035 * i, 0.1)
		link.scale.x = 1.26


func _fracture(y: float, side: int) -> float:
	var crack := 1.07 + 0.13 * sin(y * 3.3) + 0.044 * sin(y * 9) + 0.019 * cos(y * 26)
	var gap := 0.003 + 0.055 * pow(1.0 - y / 3.82, 2) + 0.08 * exp(-y * 8)
	return crack + gap * side


func _ring(st: SurfaceTool, row: int, profile: Vector2) -> void:
	var y := profile.y
	var left := _fracture(y, 1)
	var right := _fracture(y, -1) + TAU
	for i: int in STEPS + 1:
		var a := lerpf(left, right, float(i) / STEPS)
		var k := row * (STEPS + 1) + i
		st.set_uv(Vector2(a / TAU, y))
		st.set_color(Color(profile.x / 3.0, 0, minf(i, STEPS - i) / 12.0))
		st.add_vertex(Vector3(cos(a) * profile.x, y, sin(a) * profile.x))
		if row and i:
			for index: int in [k - STEPS - 2, k - 1, k, k, k - STEPS - 1, k - STEPS - 2]:
				st.add_index(index)

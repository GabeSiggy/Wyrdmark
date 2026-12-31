extends Node3D
## A shore in the shape of a sleeping whale. Local +Z faces the beach.

const STONE := preload("res://assets/sleeper/basalt.gdshader")
const MIST := preload("res://assets/sleeper/spray.gdshader")
const GRAIN := preload("res://assets/scenery/grain.png")
var distant := false
var noise := FastNoiseLite.new()


func _ready() -> void:
	noise.seed = 173
	noise.frequency = 0.08
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length_steps := 164 if distant else 420
	var ring_steps := 44 if distant else 104
	for i: int in length_steps + 1:
		var x := lerpf(-144.0, 110.0, float(i) / length_steps)
		for j: int in ring_steps + 1:
			var angle := TAU * j / ring_steps
			var p := _coast(x, angle)
			surface.set_uv(Vector2(x, p.y))
			surface.add_vertex(p)
			if j and i:
				var k := i * (ring_steps + 1) + j
				for index: int in [k - ring_steps - 2, k - 1, k, k, k - ring_steps - 1, k - ring_steps - 2]:
					surface.add_index(index)
	surface.generate_normals()
	var island := MeshInstance3D.new()
	island.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter("rock", preload("res://assets/scans/rock/color.jpg"))
	mat.set_shader_parameter("grass", preload("res://assets/scans/grass/color.jpg"))
	mat.set_shader_parameter("grain", GRAIN)
	island.material_override = mat
	add_child(island)
	_fin(mat)
	_eye()
	_mist(Vector3(53, _height(53) + 10, 1), Vector2(49, 39), true)
	for i: int in 5:
		_mist(Vector3(-102 + 44 * i, 4, 41 + i % 2 * 4), Vector2(82, 21), false)


func _height(x: float) -> float:
	var back := 24.0 + 7.0 * sin((x + 35.0) * 0.022) + 3.0 * sin((x - 44.0) * 0.064)
	var head := 37.0 - 0.0026 * pow(x - 55.0, 2)
	return lerpf(back, head, smoothstep(5, 46, x)) * smoothstep(-144, -6, x) * sqrt(1.0 - pow(smoothstep(98, 110, x), 2))


func _coast(x: float, a: float) -> Vector3:
	var h := _height(x)
	var y := h * 0.44 - 2.0 + (h * 0.56 + 2.0) * cos(a)
	var width := (h + 5.0) * (1.0 - 0.33 * smoothstep(60, 110, x))
	var z := width * sin(a)
	var p := Vector3(x, y, z)
	var distance := Vector2((x - 46) * 0.59, y - 21 - 0.085 * (x - 46)).length()
	var rough := smoothstep(3, 16, distance)
	var slope := smoothstep(0.55, 0.96, absf(sin(a)))
	var fracture := noise.get_noise_3d(x * 4.0, y * 0.36, z)
	var relief := noise.get_noise_3dv(p) * 2.3 + noise.get_noise_3dv(p * 4) * 0.75
	var jaw := 19.0 + 0.145 * (x - 46) + sin(x * 0.1)
	var throat := smoothstep(35, 65, x) * (1.0 - smoothstep(jaw - 4, jaw, y))
	var folds := pow(0.5 + 0.5 * cos(2.55 * (x - y * 0.38 + 0.009 * y * y)), 3)
	var depth := rough * (relief + 2.5 * fracture * slope) - throat * folds * 2.5
	depth -= 2.0 * exp(-pow((y - jaw) / 0.95, 2)) * smoothstep(43, 60, x)
	depth -= 2.2 * exp(-distance * distance / 12.0) - 1.85 * exp(-pow((distance - 3.45) / 1.3, 2))
	return p + Vector3(0, cos(a), sin(a)) * depth * smoothstep(0, 12, h)


## The near flipper forms a sloping spur of the island.
func _fin(material: ShaderMaterial) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 101:
		var t := float(i) / 100.0
		var center := Vector3(39 - 79 * t, 16 - 21 * t, 30 + 26 * t)
		var r := 2.6 + 10.0 * sin(PI * pow(t, 0.58))
		for j: int in 45:
			var a := TAU * j / 44
			var spoke := Vector3(0.42 * sin(a), cos(a) * 0.62, sin(a))
			var p := center + spoke * r
			st.add_vertex(p + spoke * noise.get_noise_3dv(p * 3.0) * 1.65)
			if i and j:
				var k := i * 45 + j
				for index: int in [k - 46, k, k - 1, k, k - 46, k - 45]:
					st.add_index(index)
	st.generate_normals()
	var fin := MeshInstance3D.new()
	fin.mesh = st.commit()
	fin.material_override = material
	add_child(fin)


func _eye() -> void:
	var eye := MeshInstance3D.new()
	var lens := SphereMesh.new()
	lens.radius = 1.0
	lens.height = 2.0
	eye.mesh = lens
	eye.position = Vector3(46, 21, 38.05)
	eye.scale = Vector3(3.25, 1.95, 2.44)
	eye.rotation.z = 0.12
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://assets/sleeper/eye.gdshader")
	glass.set_shader_parameter("rock", preload("res://assets/scans/rock/color.jpg"))
	eye.material_override = glass
	add_child(eye)


func _mist(at: Vector3, size: Vector2, breath: bool) -> void:
	var mist := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = size
	mist.mesh = plane
	mist.position = at
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = MIST
	mat.set_shader_parameter("grain", GRAIN)
	mat.set_shader_parameter("breath", breath)
	mat.set_shader_parameter("offset", at.x)
	mist.material_override = mat
	add_child(mist)

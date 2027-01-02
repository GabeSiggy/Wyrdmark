extends SceneTree
## Second step of tools/glassmere_queen.py: turns its build files into meshes with plainer versions for
## further away.   godot --headless --path . -s tools/glassmere_queen.gd


func _init() -> void:
	for part: String in ["body", "head"]:
		var maker := ImporterMesh.new()
		for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tools/out/glassmere_queen/%s.json" % part)):
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = _vectors(d.points)
			arrays[Mesh.ARRAY_NORMAL] = _vectors(d.normals)
			var colors := PackedColorArray()
			for v in _vectors(d.colors):
				colors.append(Color(v.x, v.y, v.z))
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(d.faces)
			maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _look(d.kind), d.kind)
		maker.generate_lods(60.0, 25.0, [])
		var out := "res://assets/models/glassmere/queen_%s.res" % part
		print(out, " ", error_string(ResourceSaver.save(maker.get_mesh(), out, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _look(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	m.normal_enabled = true
	if kind == "cloth":
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		m.normal_texture = load("res://assets/scans/linen/normal.jpg")
		m.normal_scale = 1.2
		m.uv1_scale = Vector3.ONE * 0.9
	else:
		m.roughness = 0.55
		m.normal_texture = load("res://assets/scans/rock/normal.jpg")
		m.normal_scale = 0.3
		m.uv1_scale = Vector3.ONE * 0.5
	return m


func _vectors(list: Array) -> PackedVector3Array:
	var found := PackedVector3Array()
	for i in range(0, list.size(), 3):
		found.append(Vector3(list[i], list[i + 1], list[i + 2]))
	return found

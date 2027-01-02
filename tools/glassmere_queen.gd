extends SceneTree
## Second step of tools/glassmere_queen.py: turns its build files into meshes with plainer versions for
## further away. The body comes in three pieces, so that she can bend and reach (QueenModel).   godot --headless --path . -s tools/glassmere_queen.gd


func _init() -> void:
	for part: String in ["robe", "torso", "arm", "head"]:
		var maker := ImporterMesh.new()
		for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tools/out/glassmere_queen/%s.json" % ("head" if part == "head" else "body"))):
			var points := _vectors(d.points)
			var normals := _vectors(d.normals)
			var faces := PackedInt32Array()
			for i in range(0, d.faces.size(), 3):
				var middle := (points[d.faces[i]] + points[d.faces[i + 1]] + points[d.faces[i + 2]]) / 3.0
				if part == "head" or _piece(middle, d.kind, points.size() == 4500) == part:
					faces.append_array([d.faces[i], d.faces[i + 1], d.faces[i + 2]])
			if faces.is_empty():
				continue
			if part == "arm":
				var back := QueenModel.ARM_REST.affine_inverse()
				for i in points.size():
					points[i] = back * points[i]
					normals[i] = back.basis * normals[i]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			var colors := PackedColorArray()
			for v in _vectors(d.colors):
				colors.append(Color(v.x, v.y, v.z))
			# Only the corners this piece uses.
			var old := PackedInt32Array()
			var slot := PackedInt32Array()
			slot.resize(points.size())
			slot.fill(-1)
			for i in faces.size():
				if slot[faces[i]] < 0:
					slot[faces[i]] = old.size()
					old.append(faces[i])
				faces[i] = slot[faces[i]]
			var kept_points := PackedVector3Array()
			var kept_normals := PackedVector3Array()
			var kept_colors := PackedColorArray()
			for i in old:
				kept_points.append(points[i])
				kept_normals.append(normals[i])
				kept_colors.append(colors[i])
			arrays[Mesh.ARRAY_VERTEX] = kept_points
			arrays[Mesh.ARRAY_NORMAL] = kept_normals
			arrays[Mesh.ARRAY_COLOR] = kept_colors
			arrays[Mesh.ARRAY_INDEX] = faces
			maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _look(d.kind), d.kind)
		maker.generate_lods(60.0, 25.0, [])
		var out := "res://assets/models/glassmere/queen_%s.res" % part
		print(out, " ", error_string(ResourceSaver.save(maker.get_mesh(), out, ResourceSaver.FLAG_COMPRESS)))
	quit()


## Which piece a bit of her belongs to. Her raised arm and its sleeve are on the low side of x.
func _piece(at: Vector3, kind: String, sleeve: bool) -> String:
	if sleeve:
		return "arm" if at.x < 0.0 else "torso"
	if at.x < -0.95 and at.y > 9.9:
		return "arm"
	return "torso" if at.y > 9.2 or (kind == "skin" and at.x > 1.5) else "robe"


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

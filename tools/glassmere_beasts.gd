extends SceneTree
## Second step of tools/glassmere_beasts.py: turns its build files into meshes with plainer versions for
## further away.   godot --headless --path . -s tools/glassmere_beasts.gd


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/models/glassmere")
	for file in DirAccess.get_files_at("res://tools/out/glassmere_beasts"):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/out/glassmere_beasts/" + file))
		var points := _vectors(d.points)
		var normals := _vectors(d.normals)
		var flow := _vectors(d.flow)
		var colors := PackedColorArray()
		for i in points.size():
			colors.append(Color(d.colors[i * 3], d.colors[i * 3 + 1], d.colors[i * 3 + 2]))
		# The way the hair lies, as the tangent.
		var tangents := PackedFloat32Array()
		for i in points.size():
			var t := (flow[i] - normals[i] * flow[i].dot(normals[i])).normalized()
			if t.length() < 0.5:
				t = normals[i].cross(Vector3.RIGHT).normalized()
			tangents.append_array([t.x, t.y, t.z, 1.0])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = PackedInt32Array(d.links)
		arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.weights)
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(d.faces)
		var maker := ImporterMesh.new()
		maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		maker.generate_lods(60.0, 25.0, [])
		var mesh := maker.get_mesh()
		mesh.set_meta(&"bones", d.bones)
		mesh.set_meta(&"eyes", d.eyes)
		mesh.set_meta(&"eye", d.eye)
		mesh.set_meta(&"crown", d.crown)
		var out := "res://assets/models/glassmere/%s.res" % file.get_basename()
		print(out, " ", error_string(ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _vectors(list: Array) -> PackedVector3Array:
	var found := PackedVector3Array()
	for i in range(0, list.size(), 3):
		found.append(Vector3(list[i], list[i + 1], list[i + 2]))
	return found

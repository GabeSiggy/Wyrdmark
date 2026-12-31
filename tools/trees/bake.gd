extends SceneTree

func chunk(f: FileAccess) -> PackedByteArray:
	return f.get_buffer(f.get_32())

func _init() -> void:
	var palette := {"ash":"bb772e", "aspen":"cf9e3e", "oak":"61702b", "wood":"354627",
		"pine":"335533", "birch":"be913c", "alder":"486035", "willow":"586533"}
	for species in palette:
		var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join(species + ".bin"), FileAccess.READ)
		var mesh := ArrayMesh.new()
		for layer in 2:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var points := chunk(f).to_vector3_array()
			var normals := chunk(f).to_vector3_array()
			var uv := chunk(f).to_vector2_array()
			var colors := PackedColorArray()
			var wind := PackedVector2Array()
			for i in points.size():
				if layer == 0:
					colors.append(Color("534234"))
					uv[i] = Vector2.ZERO
					wind.append(Vector2.ZERO)
				else:
					var tip := uv[i].y
					var card := i >> 2
					var color := Color(palette[species]).lightened(.07 * sin(card * 31.2))
					color.a = tip * .6
					colors.append(color)
					wind.append(Vector2(0, tip))
					uv[i] = (Vector2(card % 4, 0 if species == "pine" else 1) + Vector2(uv[i].x, 1-tip)*.98 + Vector2.ONE*.01)*.25
					normals[i] = Vector3(points[i].x, 7, points[i].z).normalized()
			a[Mesh.ARRAY_VERTEX] = points
			a[Mesh.ARRAY_NORMAL] = normals
			a[Mesh.ARRAY_TEX_UV] = uv
			a[Mesh.ARRAY_TEX_UV2] = wind
			a[Mesh.ARRAY_COLOR] = colors
			a[Mesh.ARRAY_INDEX] = chunk(f).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var result := ResourceSaver.save(mesh, "res://assets/hawmoor_trees/" + species + ".res", ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			quit(1)
			return
		print(species, mesh.get_aabb())
	quit()

extends SceneTree
## Writes the Salt Court's walkable floors, packs and bosses to a file, for salt_court_map.py to draw.
var n: int = 0


func _process(_d: float) -> bool:
	n += 1
	if n == 3: change_scene_to_file("res://scenes/salt_court.tscn")
	if n == 40:
		var m := (get_first_node_in_group("walk_map") as NavigationRegion3D).navigation_mesh
		var v := m.get_vertices()
		var polys := []
		for i in m.get_polygon_count():
			var q := []
			for k in m.get_polygon(i): q.append([snappedf(v[k].x, .01), snappedf(v[k].y, .01), snappedf(v[k].z, .01)])
			polys.append(q)
		var packs := []
		for p in get_nodes_in_group("packs"): packs.append([p.pack_name, p.global_position.x, p.global_position.y, p.global_position.z])
		var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
		f.store_string(JSON.stringify({"polys": polys, "packs": packs}))
		print("map: ", polys.size(), " floors, ", packs.size(), " packs")
		quit()
	return false

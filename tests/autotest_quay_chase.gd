extends Node
## Follow the actual player on the live Salt Court navigation mesh.
func _ready() -> void:
	await get_tree().create_timer(0.55).timeout
	var city := get_tree().current_scene
	var p: Player = city.player
	Game.debug_god_mode = true
	for foe in get_tree().get_nodes_in_group(&"enemies"):
		foe.process_mode = Node.PROCESS_MODE_DISABLED
		foe.collision_layer = 0
	for group in get_tree().get_nodes_in_group(&"packs"):
		group.set_process(false)
	var points: Array[Vector3] = city.routes[0]["points"]
	# Senan's own door stays closed. Start the pursuit on the last drain tile.
	var e := Enemy.from_data(preload("res://data/enemies/ebbwalker_raider.tres"))
	city.add_child(e)
	e.global_position = points[-2]+Vector3.UP*0.2
	e.spawn_position = e.global_position
	p.global_position = points[0]+Vector3.UP*0.2
	await get_tree().physics_frame
	e.engage()
	for i in 14400:
		await get_tree().physics_frame
		if e.global_position.distance_to(p.global_position) < e.data.attack_range+0.1:
			print("PASS pursuit ",i/60.0," s")
			get_tree().quit()
			return
		if i%1200 == 0:
			print("CHASE ",e.global_position)
	printerr("FAIL pursuit stopped at ",e.global_position)
	get_tree().quit(1)

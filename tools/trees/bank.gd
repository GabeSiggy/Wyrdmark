extends Node
const Trees = preload("res://scripts/scenery/hawmoor_trees.gd")

func _ready():
	call_deferred("bake")

func bake():
	var vp := SubViewport.new()
	vp.size = Vector2i(4096,1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 56
	camera.position = Vector3(0,27,90)
	vp.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-58,0)
	sun.light_energy = 1.15
	vp.add_child(sun)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.66,.73,.79)
	env.ambient_light_energy = .95
	camera.environment = env
	for layer in 3:
		var row := Node3D.new()
		vp.add_child(row)
		var rng := RandomNumberGenerator.new()
		rng.seed = 864+layer
		for i in 49:
			var x := -97+i*4.0
			var h := (rng.randf_range(11,20)+layer*10)*(1+.23*sin(i*.47+layer))
			h *= smoothstep(108,82,absf(x))*.7+.3
			Trees.plant(row,Vector3(x,0,rng.randf_range(-9,9)),h,2 if i%3 else 3,rng.randf()*TAU)
		for j in 5: await RenderingServer.frame_post_draw
		var pic := vp.get_texture().get_image()
		pic.fix_alpha_edges()
		var err := pic.save_png("res://assets/hawmoor_trees/bank%d.png" % layer)
		print("Bank ",layer," ",err)
		row.queue_free()
		await get_tree().process_frame
	get_tree().quit()

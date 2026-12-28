extends SceneTree
## Run with Godot --script res://tools/trees/lanthorn.gd, then reimport.
func _initialize():
	call_deferred("bake")

func bake():
	var vp := SubViewport.new()
	vp.size = Vector2i(512,1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.9
	camera.position = Vector3(0,1.8,-6)
	camera.rotation.y = PI
	vp.add_child(camera)
	var model = load("res://assets/models/wispmire/old_lanthorn.glb").instantiate()
	vp.add_child(model)
	var anim = model.find_children("*","AnimationPlayer",true,false)[0]
	var mesh = model.find_children("*","MeshInstance3D",true,false)[0]
	for i in mesh.mesh.get_surface_count():
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color.WHITE if mesh.mesh.surface_get_material(i).resource_name == "Eyes" else Color(.14,.14,.14)
		mesh.set_surface_override_material(i,mat)
	for i in 3:
		model.rotation_degrees.y = [-28,0,29][i]
		anim.play(["idle","idle","run"][i])
		anim.seek(anim.current_animation_length * [.83,.25,.6][i],true)
		anim.pause()
		for frame in 5: await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.fix_alpha_edges()
		img.resize(256,512,Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/hawmoor_trees/lanthorn%d.png" % i)
	quit()

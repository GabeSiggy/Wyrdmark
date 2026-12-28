extends Node

func press(w, code: Key) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	w._input(key)

func run(w) -> void:
	if not "/checks/" in w.folder:
		get_tree().quit(3)
		return
	var before = w.revision()
	var dest := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--crossings-out="):
			dest = arg.trim_prefix("--crossings-out=")
	if w.forge.world == 0:
		w.ui.hide()
		w.zones.hide()
		for key in [KEY_F2,KEY_F3]:
			press(w,key)
			var expected := Vector3(-98,1.8,-4) if key==KEY_F2 else Vector3(14,1.8,26)
			for i in 12: await RenderingServer.frame_post_draw
			if not w.cam.position.is_equal_approx(expected):
				get_tree().quit(4)
				return
			if dest: get_viewport().get_texture().get_image().save_jpg(dest+("whale.jpg" if key==KEY_F2 else "marsh.jpg"),.95)
			w.forge.walking = true
			w.forge.tick()
			w.forge.walking = false
			if w.cam.position.distance_to(expected) > .2:
				get_tree().quit(5)
				return
	else:
		press(w,KEY_F4)
		if w.autumn.mode != 1:
			get_tree().quit(10)
			return
		press(w,KEY_F6)
		var view = w.overlook
		view.caption.hide()
		view.set_process(false)
		view.leaves.set_process(false)
		view.leaves.clock = 0.
		view.leaves.cycle = 0.
		var held: Transform3D
		for i in 240:
			view.seek(2.5*smoothstep(0,239,i))
			view.leaves._process(1./24)
			var pose = view.leaves.multimesh.get_instance_transform(12)
			if i == 122: held = pose
			if (i == 167 and not held.is_equal_approx(pose)) or (i == 195 and held.is_equal_approx(pose)):
				get_tree().quit(6)
				return
			if dest:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dest+"leaf%03d.jpg"%i,.95)
		for i in 4: press(w,KEY_F4)
		if view.leaves.mode != 0: get_tree().quit(7); return
		press(w,KEY_ESCAPE)
	if w.revision() != before:
		get_tree().quit(8)
		return
	print("PASS: Forge crossings ",w.forge.world)
	get_tree().quit()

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
	if "--study" in OS.get_cmdline_user_args():
		w.set_process(false)
		for j in 3:
			press(w,[KEY_F9,KEY_F10,KEY_F11][j])
			var full := "--movie" in OS.get_cmdline_user_args()
			for i in (336 if full else 7):
				w.study.frame(i/24. if full else [0.,2.,4.5,6.42,8.5,10.,12.5][i])
				await RenderingServer.frame_post_draw
				if dest: get_viewport().get_texture().get_image().save_jpg(dest+"shot%d-%03d.jpg"%[j,i],.95)
			press(w,KEY_ESCAPE)
			if w.study or not w.cam.current: get_tree().quit(25); return
		print("PASS entrance previews")
		get_tree().quit()
		return
	if w.forge.world == 0:
		w.ui.hide()
		w.zones.hide()
		press(w,KEY_F1)
		await RenderingServer.frame_post_draw
		for i in 4:
			w.cam.position = [Vector3(36,1.8,-10),Vector3(34,1.8,-20),Vector3(32,1.8,-25),Vector3(32,1.8,-29)][i]
			w.cam.look_at(Vector3(32,3.5,-34))
			for frame in 5: await RenderingServer.frame_post_draw
			if dest: get_viewport().get_texture().get_image().save_jpg(dest+"trail%d.jpg"%i,.95)
		var home = w.cam.transform
		if not w.overlook or w.reveal_time < 0.:
			get_tree().quit(16)
			return
		press(w,KEY_ESCAPE)
		w.check_entrance()
		if w.overlook or w.cam.transform != home:
			get_tree().quit(17)
			return
		# Repeat in this disposable check only, to exercise the timed exit while walking.
		get_tree().remove_meta("glassmere_seen")
		w.forge.walking = true
		w.forge.tick()
		home = w.cam.transform
		w.check_entrance()
		if not w.overlook: get_tree().quit(18); return
		if dest and "--record-reveal" in OS.get_cmdline_user_args():
			for frame in 336:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dest+"reveal%03d.jpg"%frame,.95)
			# Allow the next tick to cross the 14 s boundary on a fixed-rate clock.
			for settle in 2: await RenderingServer.frame_post_draw
		else:
			w._process(14.1)
		if w.overlook or not w.forge.walking or not w.cam.transform.is_equal_approx(home):
			print("Restore failed: ",w.reveal_time," ",w.cam.transform," vs ",home)
			get_tree().quit(19)
			return
		w.forge.walking = false
		w.northeast.animate(7.)
		for frame in 5: await RenderingServer.frame_post_draw
		if not w.northeast.inner.is_visible_in_tree():
			get_tree().quit(20)
			return
		if dest: get_viewport().get_texture().get_image().save_jpg(dest+"after.jpg",.95)
		press(w,KEY_F6)
		if not w.overlook:
			get_tree().quit(14)
			return
		press(w,KEY_ESCAPE)
		if w.cam.transform != home: get_tree().quit(15); return
		w.ui.hide()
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
		for i in 336:
			view.sky_time = i/24.
			view.animate_rings()
			var eye := Vector3.UP*1.72
			if not (view.ring.position-eye).normalized().is_equal_approx((view.far_ring.position-eye).normalized()):
				get_tree().quit(11)
				return
			view.seek(2.5*smoothstep(110,335,i))
			view.leaves._process(1./24)
			var pose = view.leaves.multimesh.get_instance_transform(12)
			if i == 122: held = pose
			if (i == 167 and not held.is_equal_approx(pose)) or (i == 195 and held.is_equal_approx(pose)):
				get_tree().quit(6)
				return
			if dest:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dest+"leaf%03d.jpg"%i,.95)
		press(w,KEY_G)
		press(w,KEY_G)
		if view.motion != 2 or absf(view.far_ring.rotation.z) > .001:
			get_tree().quit(12)
			return
		press(w,KEY_G)
		press(w,KEY_R)
		if view.ring.position.y > -60:
			get_tree().quit(13)
			return
		for i in 4: press(w,KEY_F4)
		if view.leaves.mode != 0: get_tree().quit(7); return
		press(w,KEY_ESCAPE)
	if w.revision() != before:
		get_tree().quit(8)
		return
	print("PASS: Forge crossings ",w.forge.world)
	get_tree().quit()

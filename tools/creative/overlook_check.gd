extends Node
## Uses Workshop's disposable testing folder. No frame readback in the measured pass.
func run(w) -> void:
	if w.forge.world != 1 or not "/checks/" in w.folder:
		get_tree().quit(3)
		return
	while w.icons.size()<w.library.size(): await get_tree().process_frame
	var before = w.revision()
	var pose = w.cam.transform
	var count = w.layout.items.size()
	print("LEVEL editor ",inventory(w))
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F6
	w._input(key)
	var view = w.overlook
	view.set_process(false)
	var eye := Vector3.UP*1.72
	if view.mode != 4 or not (view.ring.position-eye).normalized().is_equal_approx((view.far_ring.position-eye).normalized()):
		get_tree().quit(9)
		return
	view.control(KEY_3)
	view.control(KEY_Q)
	if view.mode != 3 or not view.far_ring.visible or view.turn != -29:
		get_tree().quit(7)
		return
	view.control(KEY_1)
	if view.far_ring.visible or not view.ring.rotation.is_zero_approx():
		get_tree().quit(8)
		return
	view.control(KEY_SPACE)
	view.control(KEY_UP)
	view.control(KEY_RIGHT)
	view.control(KEY_M)
	if view.playing or view.size_m!=90 or view.distance_m!=220 or view.mist.visible:
		get_tree().quit(5)
		return
	view.control(KEY_M)
	print("LEVEL editor with gallery and valley ",inventory(w))
	print("LEVEL additions only ",inventory(view))
	print("LEVEL valley including ring ",inventory(view.valley))
	view.caption.hide()
	print("SKY ",RenderingServer.get_video_adapter_name()," ",get_viewport().size," ",view.camera.fov," ",w.folder)
	var capture := "--film-overlook" in OS.get_cmdline_user_args()
	var quick := "--quick-overlook" in OS.get_cmdline_user_args()
	var dir: String = w.folder+"film/"
	if capture or quick: DirAccess.make_dir_recursive_absolute(dir)
	for mood in [1,2]:
		w.forge.weather(mood)
		var modes := [3] if "--both-only" in OS.get_cmdline_user_args() else [0,1,2,3,4]
		if "--portal-only" in OS.get_cmdline_user_args(): modes = [4]
		for setting in modes:
			view.select(setting)
			for i in (8 if quick else 45):
				view.seek(3.5)
				await RenderingServer.frame_post_draw
			var prefix := dir+"%d-%d-" % [mood,setting]
			if quick or capture:
				for i in (3 if quick else 216):
					view.seek([.3,3.2,6.35][i] if quick else i/24.0)
					await RenderingServer.frame_post_draw
					if get_viewport().get_texture().get_image().save_jpg(prefix+"%03d.jpg"%i,.93)!=OK:
						get_tree().quit(6)
						return
			else:
				var times := []
				var draws := []
				var prim := []
				var previous := Time.get_ticks_usec()
				for i in 270:
					view.seek(i/30.0)
					await RenderingServer.frame_post_draw
					var now := Time.get_ticks_usec()
					times.append((now-previous)*.001)
					previous = now
					draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
					prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
				times.sort()
				draws.sort()
				prim.sort()
				print("METRIC mood/mode ",mood,"/",setting," frame ms ",times[135]," p95 ",times[256]," draws ",draws[135]," prim ",prim[135]," video bytes ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	key.keycode = KEY_ESCAPE
	w._input(key)
	await get_tree().process_frame
	var reload = w.Layout.new()
	reload.field = true
	reload.zones.clear()
	if w.revision()!=before or before.is_empty() or w.cam.transform!=pose or not w.cam.current or not reload.load_items(w.autosave,w.library) or reload.items.size()!=count:
		push_error("Overlook restore failed")
		get_tree().quit(4)
		return
	print("PASS overlook restore, revision and reload ",count)
	get_tree().quit()

# Count scene geometry including hidden pieces, excluding UI and thumbnail viewports.
func inventory(root: Node) -> Vector3i:
	var total := Vector3i.ZERO
	if root is SubViewport or root is CanvasLayer: return total
	var mesh: Mesh
	var copies := 1
	if root is MeshInstance3D:
		mesh = root.mesh
	elif root is MultiMeshInstance3D and root.multimesh:
		mesh = root.multimesh.mesh
		copies = root.multimesh.instance_count
	elif root is Light3D:
		total.z += 1
	if mesh:
		total.y += 1
		total.x += copies * int(mesh.get_faces().size()/3)
	for child in root.get_children():
		total += inventory(child)
	return total

extends Node
## Exercise real view changes and the camera handoff used by local tours.
var failures := 0


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		failures += 1


func shot(id: String) -> void:
	if "--glove-photos" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var who: StringName = get_tree().current_scene.player.class_id
		get_viewport().get_texture().get_image().save_png("res://.godot/%s-%s.png" % [who,id])
		return
	if not OS.get_cmdline_user_args().has("--eye-photos") or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../eye-%s.png" % id)


func toggle(key: Key = KEY_X) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout


func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var scene := get_tree().current_scene
	var p: Player = scene.player
	if "--gesture-library" in OS.get_cmdline_user_args():
		_check_library(p)
	var zoom := p.framing.cine_zoom
	var cam := p.camera
	var orbit_near := p._orbit_near if p.first_person else cam.near
	if OS.get_cmdline_user_args().has("--first-person"):
		check(p.first_person, "launch directly into first person")
	else:
		await shot("before")
		p.camera_pitch = -0.23
		p.framing.settling_pitch = false
		await toggle()
		check(absf(p.camera_pitch + 0.23) < 0.001, "switch keeps pitch")
	check(p.first_person and cam.current and not p.model.visible, "local first person")
	check(cam.global_position.distance_to(p.global_position + Vector3.UP * Player.EYE_HEIGHT) < 0.01, "eye stays centered")
	p._zoom_by(5.0)
	check(p.framing.cine_zoom == zoom, "preserve orbit distance")
	var start := p.global_position
	Input.action_press(&"move_forward")
	await get_tree().create_timer(0.3).timeout
	Input.action_release(&"move_forward")
	check(p.global_position.distance_to(start) > 1.0, "walk at eye height")
	await get_tree().create_timer(0.2).timeout
	check(cam.global_position.distance_to(p.global_position + Vector3.UP * Player.EYE_HEIGHT) < 0.01, "no camera drift after stopping")
	var forward := -cam.global_basis.z
	check(cam.project_ray_normal(get_viewport().get_visible_rect().size * 0.5).dot(forward) > 0.9999, "center ray follows eye direction")
	# The switch now retains the approach angle. Test the same absolute sightline.
	p._pitch_by(1.2 - p.camera_pitch)
	await get_tree().create_timer(0.1).timeout
	check(p.camera_pitch > 1.0 and cam.global_basis.z.y < -0.8, "look up at giants")
	p.camera_pitch = -0.08
	Settings.eye_fov = 75.0
	await get_tree().create_timer(0.2).timeout
	check(is_equal_approx(cam.fov, 75.0), "separate first-person FOV")
	var arm := p.eye_weapon.arm
	check(arm != null, "articulated glove on every class")
	if arm:
		check(arm.socket.get_child_count() == 1 and arm.digits.size() == 15, "weapon on articulated glove")
		var expected := {&"barrow_knight":"view", &"stormcaller":"storm", &"ogham_seer":"seer",
			&"wreck_captain":"captain", &"grief_binder":"binder"}
		check(arm.get_child(0).scene_file_path == "res://assets/models/%s_arm.glb" % expected[p.class_id], "class glove")
		check(arm.socket.global_position.distance_to(p.eye_weapon.grip.global_position) < 0.001, "socket stays on grip")
		check(arm.wrist.distance_to(Vector3(.104,0,0)) < 0.0001 and not arm.digits.has(-1), "original hand rig")
		if p.eye_weapon.storm:
			check(p.eye_weapon.free_arm.style == arm.style, "casting hand matches")
	await shot("after")
	var profile: Dictionary = p.basic.CONFIG.get_meta(p.class_id)
	# Spark starts on confirmed damage. A world pose alone cannot trigger it.
	if p.eye_weapon.storm:
		p.global_position = Vector3(-22,0.05,0)
		p.camera_yaw = 0
		p.camera_pitch = -0.055
		await get_tree().create_timer(0.25).timeout
		check(p.targeting.aimed_enemy()!=null,"Spark practice target")
		_spark_input(true)
	else:
		p.model.play_action(profile.moves[0])
	var moment := 0.2
	if p.eye_weapon.knight:
		moment = p.basic.contact_fractions[0] * float(profile.interval)
	await get_tree().create_timer(moment).timeout
	if p.eye_weapon.storm:
		_spark_input(false)
		check(p.eye_weapon.storm.spark_age<0.25,"Spark reacts to a confirmed attack")
	check(p.eye_weapon.grip.position.z < -0.55, "attack follows world action")
	await shot("swing")
	Settings.open_menu()
	check(Settings.is_menu_open() and p.first_person, "menu keeps perspective")
	Settings.close_menu()
	var tour := Camera3D.new()
	scene.add_child(tour)
	tour.make_current()
	await get_tree().create_timer(0.1).timeout
	check(p.model.visible and tour.current, "tour sees full body")
	cam.make_current()
	tour.queue_free()
	p._rebuild_model()
	await get_tree().create_timer(0.2).timeout
	check(not p.model.visible and cam.current and p.eye_weapon.actor == p.model, "restore after tour and wardrobe")
	await toggle()
	check(not p.first_person and p.model.visible and cam.get_parent() == p.spring and cam.current, "third person restored")
	check(is_equal_approx(cam.near, orbit_near), "restore third-person clipping distance")
	if OS.get_cmdline_user_args().has("--first-person"):
		await toggle()
		await toggle(KEY_F6)
		await toggle(KEY_6)
		await get_tree().create_timer(1.0).timeout
		var trial := get_tree().current_scene
		check(trial != null and trial.scene_file_path == "res://scenes/salt_court_trial.tscn", "enter Sluice via practice menu")
		if trial != null and trial.scene_file_path == "res://scenes/salt_court_trial.tscn":
			var hero: Player = trial.player
			check(hero.first_person and hero.camera.current and not hero.model.visible, "first person survives level load")
			await shot("gallery")
			var offset: Vector3 = trial.room.boss.global_position - hero.global_position
			hero.camera_yaw = atan2(-offset.x, -offset.z)
			hero.camera_pitch = 0.12
			await get_tree().create_timer(0.3).timeout
			await shot("keeper")
	print("Eye view failures: ", failures)
	get_tree().quit(1 if failures else 0)


func _spark_input(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * 0.5
	event.global_position = event.position
	Input.parse_input_event(event)


func _check_library(p: Player) -> void:
	var gesture := p.eye_weapon.gesture
	var probe := Node3D.new()
	var families := {}
	var count := 0
	var active := 0
	var passive := 0
	for folder in DirAccess.get_directories_at("res://data/abilities"):
		var path := "res://data/abilities/"+folder
		for file in DirAccess.get_files_at(path):
			if not file.ends_with(".tres"):
				continue
			var a := load(path+"/"+file) as AbilityData
			if not a:
				continue
			count += 1
			gesture.release(a)
			if a.slot_kind == "passive":
				passive += 1
				check(not gesture.released,"passive "+file)
				continue
			if folder in ["barrow_knight","ogham_seer","wreck_captain","stormcaller"]:
				check(preload("res://scripts/player/cast_flourish.gd").PATTERNS.has(a.id),"release pattern "+file)
			if a.id in [&"powder_run",&"chain_shot",&"dead_reckoning"]:
				probe.transform = Transform3D.IDENTITY
				gesture.pose(probe,p.combat,1.0,0.125)
				check(not gesture.released and probe.transform.is_equal_approx(Transform3D.IDENTITY),"steady rapier "+file)
				continue
			if a.id in [&"lightning_bolt",&"drench"]:
				check(not gesture.released,"dedicated "+file)
				continue
			active += 1
			families[gesture.motion] = true
			probe.transform = Transform3D.IDENTITY
			gesture.pose(probe,p.combat,1.0,0.125)
			check(probe.position.is_finite() and probe.position.length()>0.01,"stroke "+file)
			probe.transform = Transform3D.IDENTITY
			gesture.pose(probe,p.combat,1.0,0.9)
			check(probe.transform.is_equal_approx(Transform3D.IDENTITY) and not gesture.released,"settle "+file)
	print("LIBRARY ",count," gesture ",active," passive ",passive," families ",families.size())
	check(count>=124 and families.size()==6,"all five class libraries")
	probe.free()

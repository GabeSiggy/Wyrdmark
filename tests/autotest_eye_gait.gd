extends "res://tests/autotest_action.gd"
## FP7. Matched yard runs, both captured before frame post-draw at fixed 60 Hz.
var take := ""
var frame := 0
var peak := 0.0
var roll := 0.0
var min_dot := 1.0
var landed := false
var hand := 0.0
var film := false


func _process(_dt: float) -> void:
	if take.is_empty():
		return
	peak = maxf(peak,p.camera.position.length())
	roll = maxf(roll,absf(p.camera.rotation.z))
	hand = maxf(hand,p.eye_weapon.position.length())
	min_dot = minf(min_dot,p.camera.global_basis.z.dot(p.pivot.global_basis.z))
	landed = landed or (p.gait.landing > 0.05 and p.gait.land_age < 0.26)
	if film:
		var n := frame
		frame += 1
		if n%2 == 0:
			var file := "res://../fp7-%s/%04d.jpg" % [take,n/2]
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(file,0.96)


func run() -> void:
	await wait(1.0)
	p = Net.local_player()
	film = "--gait-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if film:
		get_tree().current_scene.hud._help.hide()
	var original := Vector2(Settings.data.eye_bob,Settings.data.eye_sway)
	var cfg := ConfigFile.new()
	Settings.data.write_to(cfg)
	var copy := SettingsData.from_defaults(Settings.tuning)
	copy.eye_bob = 0
	copy.eye_sway = 0
	copy.read_from(cfg,Settings.tuning)
	check(Vector2(copy.eye_bob,copy.eye_sway) == original,"gait preferences round trip")
	await course("still",0,0)
	check(peak == 0 and roll == 0 and hand == 0,"zero controls disable movement")
	await course("natural",0.65,0.55)
	print("GAIT peak ",peak," roll degrees ",rad_to_deg(roll)," hand ",hand," aim ",min_dot)
	check(peak > 0.003 and peak < 0.01,"bounded footfalls")
	check(roll > 0.001 and roll < 0.012 and hand > 0,"strafe and weapon follow")
	check(min_dot > 0.99999,"center aim unchanged")
	check(landed,"jump landing absorbed")
	check(p.camera.position.length() < 0.0001 and absf(p.camera.rotation.z) < 0.0001,"settled after cast")
	Settings.data.eye_bob = 0
	Settings.data.eye_sway = 1
	for i in 8:
		p.camera_yaw += 0.025
		await get_tree().process_frame
	check(p.camera.position.y == 0 and absf(p.eye_weapon.position.x) > 0.0001,"turn sway without bob")
	Settings.data.eye_bob = 1
	Settings.data.eye_sway = 0
	Input.action_press(&"move_right")
	var vertical := 0.0
	for i in 24:
		await get_tree().process_frame
		vertical = maxf(vertical,absf(p.camera.position.y))
	Input.action_release(&"move_right")
	check(vertical > 0.002 and p.camera.position.x == 0 and p.camera.rotation.z == 0,"bob without sway")
	p._set_perspective(false)
	check(p.camera.rotation.z == 0 and p.eye_weapon.position == Vector3.ZERO,"reset on leaving first person")
	Settings.data.eye_bob = original.x
	Settings.data.eye_sway = original.y
	print("Gait failures ",failed)
	get_tree().quit(1 if failed else 0)


func course(label: String, bob: float, sway: float) -> void:
	Settings.data.eye_bob = bob
	Settings.data.eye_sway = sway
	p.global_position = Vector3(-22,0.05,17)
	p.camera_yaw = 0
	p.camera_pitch = -0.105
	p.gait.reset(p)
	await wait(0.6)
	if film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../fp7-"+label))
	take = label
	frame = 0
	await wait(0.3)
	Input.action_press(&"move_forward")
	await wait(1.15)
	Input.action_press(&"jump")
	await wait(0.08)
	Input.action_release(&"jump")
	await wait(1.38)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_left")
	await wait(0.45)
	Input.action_release(&"move_left")
	Input.action_press(&"move_right")
	await wait(0.45)
	Input.action_release(&"move_right")
	await wait(0.5)
	var target := p.targeting.aimed_enemy()
	check(target != null and target.display_name == "Lone Dummy","reticle on dummy")
	check(p.combat.try_use(p.combat.slot_of(&"lightning_bolt")),"cast from rest")
	await wait(2.85)
	take = ""

extends "res://tests/autotest_action.gd"

var filming := false
var frame := 0


func _process(_delta: float) -> void:
	if not filming:
		return
	var index := frame
	frame += 1
	if index % 2 == 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://.godot/staff-film/%04d.jpg" % (index / 2),0.96)


func run() -> void:
	await wait(1)
	p = Net.local_player()
	p.global_position = Vector3(-22,0.05,0)
	p.camera_yaw = 0
	p.camera_pitch = -0.055
	await wait(0.5)
	filming = "--blade-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if filming:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/staff-film"))
		get_tree().current_scene.hud._help.hide()
	await wait(0.55)
	var rest := p.eye_weapon.grip.position
	var grip := p.eye_weapon.grip
	var crown := Vector3.UP*0.72
	var before := p.camera.unproject_position(grip.to_global(crown))
	if p.class_id in [&"ogham_seer",&"grief_binder"]:
		hold(true)
		await wait(0.14)
		check(grip.position.y>rest.y+0.12,"relic rises during ranged attack")
		check(before.distance_to(p.camera.unproject_position(grip.to_global(crown)))>get_viewport().get_visible_rect().size.y*0.08,"relic crown moves with hand")
		await wait(1.48)
		hold(false)
		check(p.basic.beats==3,"three ranged attacks")
		await wait(0.85)
		check(grip.position.is_equal_approx(rest),"relic settles after release")
		filming = false
		print("Relic failures ",failed)
		get_tree().quit(1 if failed else 0)
		return
	var motion := p.eye_weapon.storm
	check(not motion.focus.is_empty() and motion.focus[0] != motion.sources[0],"independent first-person staff glow")
	var slot := p.combat.slot_of(&"lightning_bolt")
	check(p.combat.try_use(slot),"start charge")
	await wait(1.1)
	check(motion.lift > 0.3 and p.eye_weapon.grip.position.y > rest.y,"lift staff")
	var travel := before.distance_to(p.camera.unproject_position(grip.to_global(crown)))/get_viewport().get_visible_rect().size.y
	print("Crown travel in screen heights ",travel)
	check(travel > 0.10 and p.eye_weapon.free_arm.visible,"crown sweeps and left hand gathers")
	p.combat.interrupt_own_cast("practice")
	await wait(0.35)
	check(motion.elapsed == 1 and p.eye_weapon.grip.position.is_equal_approx(rest),"cancel without throw")
	check(not p.eye_weapon.free_arm.visible,"free hand rests on cancel")
	await wait(0.8)
	check(p.combat.try_use(slot),"cast again")
	await wait(p.combat.cast_total - 0.2)
	var screen := get_viewport().get_visible_rect().size
	var drawn := p.camera.unproject_position(grip.to_global(crown))
	check(drawn.x > screen.x,"staff clears right edge before release")
	await wait(0.32)
	check(motion.elapsed < 0.3 and p.eye_weapon.grip.position.z < rest.z - 0.15,"extend on release")
	var projected := p.camera.unproject_position(grip.to_global(crown))
	check(projected.x > screen.x*0.56 and projected.x < screen.x,"crown clears aim on release")
	await wait(1.1)
	check(p.eye_weapon.grip.position.is_equal_approx(rest),"return to rest")
	var initial_side := motion.side
	hold(true)
	await wait(0.12)
	check(motion.thrust>0.65 and grip.position.z<rest.z-0.10,"Spark drives forward during the arc")
	var spark := p.camera.unproject_position(grip.to_global(crown))
	print("Spark lateral travel in screen widths ",absf(spark.x-before.x)/screen.x)
	check(absf(grip.position.x-rest.x)<0.06 and absf(spark.x-before.x)<screen.x*0.15,"Spark stays near the shoulder line")
	await wait(0.11)
	check(motion.side == -initial_side and not p.eye_weapon.free_arm.visible,"opening Spark sweep")
	await wait(0.62)
	check(motion.side == initial_side,"opposite Spark sweep")
	await wait(0.8)
	hold(false)
	check(motion.finisher,"third Spark has a heavier release")
	await wait(0.8)
	check(p.combat.try_use(p.combat.slot_of(&"drench")),"cast Drench")
	await wait(0.22)
	check(p.eye_weapon.free_arm.visible and grip.position.is_equal_approx(rest),"independent Drench hand")
	await wait(1.0)
	filming = false
	print("Storm cast failures ",failed)
	get_tree().quit(1 if failed else 0)

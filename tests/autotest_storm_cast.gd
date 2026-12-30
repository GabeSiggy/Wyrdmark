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
		get_viewport().get_texture().get_image().save_jpg("res://../fp5-storm/%04d.jpg" % (index / 2),0.96)


func run() -> void:
	await wait(1)
	p = Net.local_player()
	p.global_position = Vector3(-22,0.05,0)
	p.camera_yaw = 0
	p.camera_pitch = -0.055
	await wait(0.5)
	var motion := p.eye_weapon.storm
	var slot := p.combat.slot_of(&"lightning_bolt")
	filming = "--blade-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if filming:
		get_tree().current_scene.hud._help.hide()
	await wait(0.55)
	var rest := p.eye_weapon.grip.position
	var grip := p.eye_weapon.grip
	var crown := Vector3.UP*0.74
	var before := p.camera.unproject_position(grip.to_global(crown))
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
	await wait(p.combat.cast_total + 0.12)
	check(motion.elapsed < 0.3 and p.eye_weapon.grip.position.z < rest.z - 0.15,"extend on release")
	await wait(1.1)
	check(p.eye_weapon.grip.position.is_equal_approx(rest),"return to rest")
	filming = false
	print("Storm cast failures ",failed)
	get_tree().quit(1 if failed else 0)

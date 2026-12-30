extends "res://tests/autotest_action.gd"
## Real input through the existing action harness. --blade-film is optional.
var contacts: Array[float] = []
var poses: Array[StringName] = []
var filming := false
var frame := 0


func _process(_delta: float) -> void:
	if not filming:
		return
	var index := frame
	frame += 1
	if index % 2 != 0:
		return
	await RenderingServer.frame_post_draw
	var folder := "m3-knight" if "--m3" in OS.get_cmdline_user_args() else "knight-frames"
	get_viewport().get_texture().get_image().save_jpg("res://../%s/%04d.jpg" % [folder,index / 2],0.96)


func run() -> void:
	await wait(0.8)
	p = get_tree().get_first_node_in_group(&"player") as Player
	p.global_position = Vector3(-22,0.1,-0.4)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.135
	await wait(0.45)
	var profile: Dictionary = p.basic.CONFIG.get_meta(p.class_id)
	check(p.first_person and p.eye_weapon.knight != null,"Knight equipped")
	p.combat.dealt_damage.connect(func(hit: HitInfo, _enemy: EnemyBase):
		contacts.append(p.model.weapon.since_swing)
		poses.append(p.model.current_pose)
		print("CONTACT ",p.model.current_pose, " at ",p.model.weapon.since_swing, " damage ",hit.amount))
	filming = "--blade-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if filming:
		get_tree().current_scene.hud._help.hide()
	await wait(0.65)
	Input.action_press(&"move_forward")
	await wait(1.07)
	Input.action_release(&"move_forward")
	await wait(0.38)
	var target := p.targeting.aimed_enemy()
	check(target != null and target.display_name == "Lone Dummy","walk into reach of lone dummy")
	hold(true)
	await wait(0.15)
	check(contacts.is_empty(),"no damage during windup")
	await wait(0.17)
	check(p.eye_weapon.knight.recoil > 0,"resistance on confirmed hit")
	await wait(1.61)
	hold(false)
	await wait(0.42)
	check(contacts.size() == 3,"one contact per swing")
	for i in mini(3,contacts.size()):
		var expected: float = p.basic.contact_fractions[i] * float(profile.interval)
		check(poses[i] == StringName(profile.moves[i]),"correct action %d" % i)
		check(contacts[i] >= expected and contacts[i] < expected + 0.035,"contact window %d" % i)
	await wait(0.3)
	hold(true)
	await wait(0.06)
	hold(false)
	await wait(0.64)
	check(contacts.size() == 4,"tap completes exactly one committed swing")
	hold(true)
	await wait(1.93)
	hold(false)
	await wait(0.55)
	check(contacts.size() == 7, "second three-beat chain")
	filming = false
	await wait(0.1)
	hold(true)
	await wait(0.08)
	p.camera_yaw = 1.5
	hold(false)
	await wait(0.32)
	check(p.eye_weapon.knight.recoil == 0,"no kick on a miss")
	await wait(0.38)
	check(contacts.size() == 7,"turning away before contact misses")
	p.camera_yaw = 0.0
	await wait(0.12)
	hold(true)
	await wait(0.08)
	p.basic.stop()
	hold(false)
	await wait(0.4)
	check(contacts.size() == 7,"focus cancellation discards contact")
	print("Knight check failures ",failed)
	get_tree().quit(1 if failed else 0)

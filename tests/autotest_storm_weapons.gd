extends "res://tests/autotest_storm_tempo.gd"
## Fixed input policy, same enemies. No forced hits or health edits.
var family := "wand"
var held := false
var spent := 0

func begin() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--family="):
			family = arg.trim_prefix("--family=")
	if "--software-capture" in OS.get_cmdline_user_args():
		Net.local_player().camera.far = 60.0
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale = 0.58
		get_viewport().positional_shadow_atlas_size = 0
		for light in get_tree().current_scene.find_children("*","Light3D",true,false):
			light.shadow_enabled = false
			if light is OmniLight3D and light.global_position.distance_to(Vector3(-15,-13,40)) > 45:
				light.visible = false
	await super.begin()
	var kit := (p.combat as StormcallerCombat).kit
	if not kit or kit.weapon_id != family or p.eye_weapon.family != family:
		printerr("FAIL equipment ", family)
		get_tree().quit(1)


func fire(down: bool) -> void:
	if down == held:
		return
	held = down
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * 0.5
	event.global_position = event.position
	Input.parse_input_event(event)


func _process(delta: float) -> void:
	frame += 1
	var t := Game.time-start
	var target: EnemyBase
	for foe in pair.members():
		if is_instance_valid(foe) and not foe.is_dead:
			target = foe
			break
	var c := p.combat as StormcallerCombat
	var kit := c.kit
	var at := p.global_position
	var to := (target.center() if target else Vector3(-34,-12.8,25)) - p.camera.global_position
	if at.x > -9:
		to = Vector3(-1,-0.06,-0.17)
	var walk := target != null and (at.x > -12 or (family != "wand" and to.length() > 2.45))
	if walk:
		Input.action_press("move_forward")
	else:
		Input.action_release("move_forward")
	p.camera_yaw = lerp_angle(p.camera_yaw,atan2(-to.x,-to.z),minf(1,delta*10))
	p.camera_pitch = lerpf(p.camera_pitch,asin(to.normalized().y),minf(1,delta*10))
	var aim := target != null and p.targeting.aimed_enemy() == target
	if aim and at.x < -11 and opening < 0 and c.try_use(c.slot_of(&"drench")):
		opening = t
	if opening >= 0 and target:
		fire(family != "hammer" or to.length() < 4.6)
		if aim and c.cooldowns.gcd_remaining <= 0 and family != "hammer" and kit.style.ready(kit, family):
			var skill := &"lightning_bolt" if family == "wand" else &"static_arc"
			if c.try_use(c.slot_of(skill)):
				spent += 1
		if family == "hammer" and aim and not target.is_soaked() and c.cooldowns.gcd_remaining <= 0 and kit.style.contact < 0:
			c.try_use(c.slot_of(&"drench"))
	elif not target and finish < 0:
		fire(false)
		finish = t
		print("CLEAR ",family," ",finish-opening," hp ",p.health," beats ",p.basic.beats," spent ",spent)
	if frame%15 == 0:
		print("STEP ",t," ",at," dist ",to.length()," aim ",aim," hp ",p.health)
	if (finish >= 0 and t > finish+1.1) or t>24 or p.is_dead:
		var passed := opening >= 0 and finish >= 0 and p.basic.beats > 0 and (family=="hammer" or spent>0)
		print("PASS " if passed else "FAIL ",family)
		get_tree().quit(0 if passed else 1)

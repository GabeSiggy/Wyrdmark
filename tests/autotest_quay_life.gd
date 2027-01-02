extends Node
## Five matched player-height studies, a timed walk and real combat.
const SHOTS := [
	[Vector3(3,1.68,207),Vector3(-4.4,1.68,204.9),Vector3(-5.8,1.02,201.9)],
	[Vector3(-8,1.68,202),Vector3(-9,2.4,197.5),Vector3(-9,2,195)],
	[Vector3(7,-21.82,147),Vector3(6,-21.82,134.7),Vector3(4.74,-22.33,131.65)],
	[Vector3(-6,-21.82,85),Vector3(-7,-21.82,74),Vector3(-11,-22,71)],
	[Vector3(10,-21.82,35),Vector3(15.55,-21.82,35.38),Vector3(17,-22.14,33)]]
var args := OS.get_cmdline_user_args()
var city: Node3D
var p: Player
var out := "/tmp/life"
var cam: Camera3D

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	for a in args:
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(0.55).timeout
	city = get_tree().current_scene
	p = city.player
	for pack: Pack in get_tree().get_nodes_in_group("packs"):
		if pack.position.distance_to(Vector3(-7,-23.5,63)) < 32:
			print("PACK ",pack.pack_name," ",pack.position," ",pack.core)
	if "--preview" in args:
		get_window().size = Vector2i(960,540)
		get_viewport().scaling_3d_scale = 0.9 if "--walk-life" in args else 1.0
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().positional_shadow_atlas_size = 0
		for light in city.find_children("*","Light3D",true,false):
			light.shadow_enabled = false
	if "--fight" in args:
		await fight()
	elif "--views" in args or "--walk-life" in args:
		await views()
	else:
		await verify()
	get_tree().quit(1 if failures else 0)

func views() -> void:
	city.hud.hide()
	p.hide()
	p.process_mode = Node.PROCESS_MODE_DISABLED
	for foe in get_tree().get_nodes_in_group(&"enemies"):
		foe.process_mode = Node.PROCESS_MODE_DISABLED
		foe.hide()
	cam = Camera3D.new()
	city.add_child(cam)
	cam.fov = 70
	cam.far = 58 if "--preview" in args else 600
	cam.make_current()
	var walking := "--walk-life" in args
	var count := 120 if walking else 1
	for i in SHOTS.size():
		var shot: Array = SHOTS[i]
		for j in count:
			var f := float(j)/count if walking else 0.68
			var pos: Vector3 = shot[0].lerp(shot[1],smoothstep(0.0,0.88,f))
			if i == 1:
				pos.y = 1.68+0.72*smoothstep(201,199,pos.z)
			p.global_position = pos-Vector3.UP*1.68
			var aim: Vector3 = shot[2]
			if walking and i==0:
				var approach := smoothstep(0.14,0.69,f)
				pos = shot[0].lerp(Vector3(-5.24,1.68,203.68),approach)
				aim = Vector3(-6.02,1.4,201.47)
			if walking and i==1:
				aim.y -= 0.52*smoothstep(0.76,1,f)
			cam.look_at_from_position(pos,aim)
			if j == 0 and (not walking or i == 0):
				for wait in 5:
					await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			if walking:
				if "--frames" not in args:
					continue
				get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [out,i*count+j],0.96)
			else:
				for wait in 4:
					await RenderingServer.frame_post_draw
				print("VIEW ",i+1," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
				get_viewport().get_texture().get_image().save_png("%s/%d.png" % [out,i+1])
		if not walking:
			RenderingServer.render_loop_enabled = false
		print("STATION ",i+1)

func fight() -> void:
	var watch: Pack = city.get_node("QuayShift").patrol
	p.global_position = Vector3(-6.9,-23.35,84)
	p.camera_yaw = 0
	p.camera_pitch = -0.05
	p.camera.far = 60
	p.combat.dealt_damage.connect(func(hit: HitInfo, foe: EnemyBase) -> void:
		print("HIT ",hit.ability_name," ",foe.display_name," ",foe.health))
	for j in 4:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var attack := InputEventMouseButton.new()
	attack.button_index = MOUSE_BUTTON_LEFT
	attack.position = get_viewport().get_visible_rect().size*0.5
	attack.global_position = attack.position
	var start := Game.time
	var next := 0.0
	var end := 23.0
	var frame := 0
	while Game.time-start < end:
		var t := Game.time-start
		var target: EnemyBase
		for foe in watch.members():
			if is_instance_valid(foe) and not foe.is_dead and (not target or foe.health < target.health):
				target = foe
		if p.is_dead or not target:
			end = minf(t+1.5,end)
			Input.action_release("move_back")
			Input.action_release("move_forward")
		else:
			var to := target.center()-p.camera.global_position
			p.camera_yaw = lerp_angle(p.camera_yaw,atan2(-to.x,-to.z),0.42)
			p.camera_pitch = lerpf(p.camera_pitch,asin(to.normalized().y),0.45)
			if t<1.6 and to.length()>10 or (t>5 and to.length()>8 and p.global_position.z>70 and p.combat.casting==null):
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			if to.length()<4.0 and p.global_position.z<85 and p.combat.casting==null:
				Input.action_press("move_back")
			else:
				Input.action_release("move_back")
			if t>1.1 and t>=next and p.combat.casting==null and p.combat.cooldowns.gcd_remaining<=0:
				var skills := [&"maelstrom",&"call_the_thunderhead",&"lightning_bolt",&"static_arc"]
				if not target.is_soaked():
					skills.push_front(&"drench")
				if t<2.0 or p.health<4500:
					skills.push_front(&"tide_barrier")
				if to.length()<5:
					skills.push_front(&"tidal_surge")
				for id: StringName in skills:
					if p.combat.cooldowns.remaining(id)<=0 and p.combat.try_use(p.combat.slot_of(id)):
						print("CAST ",t," ",id)
						next = t+0.34
						break
		# Sidestep between casts inside the parapets.
		Input.action_release("move_left")
		Input.action_release("move_right")
		if target and not p.is_dead and p.combat.casting==null and t>2:
			if fmod(t,5.0)<2.5 and p.global_position.x>-8.1:
				Input.action_press("move_left")
			elif fmod(t,5.0)>=2.5 and p.global_position.x< -5.9:
				Input.action_press("move_right")
		if attack.pressed != (target!=null and t>1.6 and not p.is_dead):
			attack.pressed = not attack.pressed
			Input.parse_input_event(attack.duplicate())
		if frame%15==0:
			print("COMBAT ",t," ",p.health," ",p.global_position)
		frame+=1
		await get_tree().process_frame
	print("END ",watch.is_cleared," hp ",p.health)

var failures := 0

func check(ok: bool,label: String) -> void:
	print("ok " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func verify() -> void:
	var shift = city.get_node_or_null("QuayShift")
	check(shift != null,"the quay is staffed")
	if shift == null:
		return
	var watch: Pack = shift.patrol
	check(watch!=null and watch.members().size()==2,"existing two guards")
	if not watch:
		return
	var at := watch.global_position
	var hand: AnimationPlayer = shift.workers[0].get_meta("motion")
	var pose := hand.current_animation_position
	await get_tree().create_timer(0.8).timeout
	check(hand.current_animation_position != pose,"work continues")
	check(watch.global_position.distance_to(at)>1.0,"bridge patrol moves")
	check(shift.find_children("*","CollisionObject3D",true,false).is_empty(),"no new physical blockers or combat targets")
	check(shift.workers.size()==8 and shift.wildlife.animals.size()==13,"eight workers and three animal groups")
	for i in 15:
		shift.wildlife.tick(Vector3(-2,1,203),1.0,0.1)
	check(shift.wildlife.alarm[0]>0.95,"gulls take flight")
	for i in 75:
		shift.wildlife.tick(Vector3.ZERO,2.0,0.1)
	check(shift.wildlife.alarm[0]<0.01,"gulls return")
	p.global_position = Vector3(-7,-23.4,73)
	watch.members()[0].engage()
	at = watch.global_position
	await get_tree().create_timer(0.45).timeout
	check(watch.is_engaged() and at.distance_to(watch.global_position)<0.01,"pursuit replaces patrol")
	if shift.vigil:
		await _check_vigil(shift)

func _check_vigil(shift: Node3D) -> void:
	var eye := Camera3D.new()
	city.add_child(eye)
	eye.global_position = Vector3(-3.27,1.68,203.34)
	eye.make_current()
	await get_tree().create_timer(1.25).timeout
	var first = shift.workers[0].get_meta("look")
	var second = shift.workers[1].get_meta("look")
	check(first.weight>0.99 and first.weight==second.weight,"the net crew share a cue")
	check(not (-1 in first.joints) and not (-1 in second.joints),"head, chest and neck exist on each rig")
	check(absf(first.yaw)>0.04 and absf(second.yaw)>0.04,"both skeletons turn")
	var stopped: float = shift.vigil.work
	await get_tree().create_timer(0.4).timeout
	check(is_equal_approx(shift.vigil.work,stopped),"the unfinished work pauses")
	await get_tree().create_timer(3.4).timeout
	check(first.weight==0 and second.weight==0 and shift.vigil.work>stopped,"both return to work")
	check(shift.vigil.rest>0,"remaining close does not restart the stare")

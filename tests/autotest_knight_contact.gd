extends "res://tests/autotest_action.gd"
## Real input through the existing action harness. --blade-film is optional.
var contacts: Array[float] = []
var poses: Array[StringName] = []
var filming := false
var frame := 0
var clearance := 1.0
var hand_error := 0.0
var samples := 0
var guard_resets := 0
var wide := "--wide-cuts" in OS.get_cmdline_user_args()
var below_lens := 0
var wrist_angle := 0.0
var elbow_intrusions := 0
var previous_palm := {}
var peak_roll := 0.0
var gap_min := 10.0
var sides := [0,0,0]
var hand_times := [-1.0,-1.0,-1.0]
var head_times := [-1.0,-1.0,-1.0]
var depth_min := INF
var depth_max := -INF
var face_samples := 0
var errors: Array[float] = []
var spans: Array[float] = []
var contact_frame := -1
var edge_film := false
var trace := "--contact-trace" in OS.get_cmdline_user_args()
var previous := PackedVector3Array()
var struck: EnemyBase
var observations := 0
var blocked_samples := 0


func _trace(blade: Node3D) -> void:
	# Undo viewmodel compression. Trace the active face on the hammer.
	var lens := p.camera.global_position
	var space := p.get_world_3d().direct_space_state
	var tip := 1.17
	match p.eye_weapon.heavy:
		"hammer": tip = 1.065
		"moon": tip = 1.19
		"thorn": tip = 1.465
		"axe": tip = 1.155
		"sword","glaive": tip = 1.36
	var points := PackedVector3Array()
	var gap := INF
	var obstacle := {}
	var active := p.model.weapon.since_swing < 0.55
	for i in 13:
		var local := Vector3.UP*lerpf(0.16,tip,i/12.0)
		if wide and p.eye_weapon.heavy=="hammer":
			var motion := p.eye_weapon.knight
			local = motion.Armory.hammer_face(motion.move)
			if i>0:
				local += Vector3(0,0.1*cos(TAU*i/12.0),0.078*sin(TAU*i/12.0))
		var point := lens+(blade.to_global(local)-lens)/p.eye_weapon.scale.x
		points.append(point)
		if previous.size()!=13 or not active:
			continue
		var start := previous[i]
		if obstacle.is_empty() and not start.is_equal_approx(point):
			obstacle = space.intersect_ray(PhysicsRayQueryParameters3D.create(start,point,EnemyBase.LAYER_WORLD))
		if contact_frame>=0 and is_instance_valid(struck):
			var foot := struck.global_position
			var pair := Geometry3D.get_closest_points_between_segments(start,point,foot,foot+Vector3.UP*struck.body_height)
			gap = minf(gap,pair[0].distance_to(pair[1])-struck.body_radius)
	previous = points
	if not obstacle.is_empty():
		blocked_samples += 1
		if blocked_samples==1:
			print("SWEEP obstruction tick ",Engine.get_physics_frames()," point ",obstacle.position)
	if contact_frame>=0 and is_finite(gap):
		observations += 1
		var ray := PhysicsRayQueryParameters3D.create(lens,lens-p.camera.global_basis.z*lens.distance_to(struck.center()),EnemyBase.LAYER_WORLD)
		print("TRACE tick ",contact_frame," sample ",Engine.get_physics_frames()," target ",struck.display_name," gap_m ",snappedf(gap,0.001)," eye_block ",space.intersect_ray(ray).get("position")," sweep_block ",obstacle.get("position"))


func _process(_delta: float) -> void:
	if "--lab-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		_lab_frame()
	if p != null and p.eye_weapon != null and p.eye_weapon.arm != null:
		var rig := p.eye_weapon.arm
		if wide and p.model.weapon.since_swing < 0.55:
			var motion := p.eye_weapon.knight
			var head := p.eye_weapon.grip.transform*Vector3.UP*0.94
			var i := motion.move
			var along := Vector3.UP if i==2 else Vector3.RIGHT
			var sign_x := -1.0 if i==1 else 1.0
			var hand := p.eye_weapon.grip.position
			var age := p.model.weapon.since_swing
			if p.eye_weapon.heavy in ["hammer","sword","thorn"]:
				var support_arm := p.eye_weapon.free_arm
				var closest := Geometry3D.get_closest_points_between_segments(rig.transform*rig.wrist,rig.transform*rig.elbow,support_arm.transform*support_arm.wrist,support_arm.transform*support_arm.elbow)
				gap_min = minf(gap_min,closest[0].distance_to(closest[1]))
				for limb in [rig,support_arm]:
					var palm: Vector3 = limb.global_basis.x.normalized()
					if previous_palm.has(limb) and age>0.04:
						peak_roll = maxf(peak_roll,rad_to_deg(palm.angle_to(previous_palm[limb])))
					previous_palm[limb] = palm
					wrist_angle = maxf(wrist_angle,Vector3.RIGHT.angle_to(limb.elbow-limb.wrist))
					var screen := p.camera.unproject_position(limb.to_global(limb.elbow))/get_viewport().get_visible_rect().size
					# The support arm naturally crosses the camera during an overhead.
					var crossing_allowed: bool = i==2 and limb==support_arm
					if not crossing_allowed and screen.x>0.15 and screen.x<0.85 and screen.y>0.0 and screen.y<0.85:
						elbow_intrusions += 1
						print("Elbow at ",screen," move ",i," age ",age)
				if i==2 and age>=0.50:
					var item := rig.socket.get_child(0) as Node3D
					var bottom := get_viewport().get_visible_rect().size.y
					for point in [item.to_global(Vector3.DOWN*0.367),item.to_global(Vector3.UP*0.94),rig.to_global(rig.wrist),support_arm.to_global(support_arm.wrist)]:
						check(p.camera.unproject_position(point).y>bottom,"overhead clears bottom of frame")
					below_lens += 1
			if absf(head.dot(along))>0.72:
				sides[i] |= 1 if head.dot(along)<0 else 2
			if age>0.12 and age<0.47:
				depth_min = minf(depth_min,hand.z)
				depth_max = maxf(depth_max,hand.z)
				if hand_times[i]<0 and hand.dot(along)*sign_x<=0:
					hand_times[i] = age
				if head_times[i]<0 and head.dot(along)*sign_x<=0:
					head_times[i] = age
		if trace:
			_trace(rig.socket.get_child(0) as Node3D)
		if not p.eye_weapon.heavy.is_empty():
			var support := p.eye_weapon.free_arm
			var socket := support.bones.find_bone("Socket")
			var offset := support.bones.get_bone_global_pose(socket)*support.bones.get_bone_global_rest(socket).affine_inverse()
			hand_error = maxf(hand_error,(support.transform*offset.origin).distance_to(Vector3.DOWN*0.214))
		if contact_frame >= 0:
			var blade := rig.socket.get_child(0) as Node3D
			if wide and p.eye_weapon.heavy=="hammer":
				var motion := p.eye_weapon.knight
				var index := motion.move
				var face := motion.Armory.hammer_face(index)
				var center := Vector3.UP*face.y
				var normal := (p.camera.global_basis.inverse()*(blade.to_global(face)-blade.to_global(center))).normalized()
				var wanted: Vector3 = [Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN][index]
				print("FACE ",index," normal ",normal," tick ",contact_frame)
				check(normal.dot(wanted)>0.05 and normal.z<0,"leading cap toward target")
				if index==2:
					check(absf(normal.x)<0.08 and normal.y < -0.80,"vertical head on overhead")
				if face_samples<3:
					check(normal.dot(wanted)>0.45,"clear side on central dummy")
				face_samples += 1
			var base := p.camera.unproject_position(blade.to_global(Vector3.UP*0.16))
			var tip := p.camera.unproject_position(blade.to_global(Vector3.UP*1.17))
			var size := get_viewport().get_visible_rect().size
			var center := size*0.5
			var nearest := Geometry2D.get_closest_point_to_segment(center,base,tip)
			var error := nearest.distance_to(center)*720.0/size.y
			errors.append(error)
			spans.append(base.distance_to(tip)*720.0/size.y)
			print("BLADE damage frame ",contact_frame," sample ",Engine.get_physics_frames()," error at 720p ",error," span ",base.distance_to(tip)*720.0/size.y)
			contact_frame = -1
		# Sample the cuff envelope against the shaft and pommel in grip space.
		for i in 17:
			var t := i/16.0
			var at := rig.wrist.lerp(rig.elbow,t)
			var radius := 0.056+0.038*t
			var heavy := not p.eye_weapon.heavy.is_empty()
			var shaft := Vector3(0,clampf(at.y,-0.337 if heavy else -0.128,0.114),0)
			clearance = minf(clearance,at.distance_to(shaft)-radius-0.028)
			var pommel := Vector3(0,-0.367 if heavy else -0.151,0)
			clearance = minf(clearance,at.distance_to(pommel)-radius-0.043)
			if heavy:
				var left := p.eye_weapon.free_arm
				var lower := left.transform*left.wrist.lerp(left.elbow,t)
				var handle := Vector3.UP*clampf(lower.y,-0.337,0.114)
				clearance = minf(clearance,lower.distance_to(handle)-radius-0.028)
				clearance = minf(clearance,lower.distance_to(pommel)-radius-0.043)
		samples += 1
		if contacts.size() in [1,2] and p.eye_weapon.grip.position.distance_to(p.eye_weapon.knight.REST) < 0.015:
			guard_resets += 1
	if not filming:
		return
	var index := frame
	frame += 1
	if index % 2 != 0:
		return
	await RenderingServer.frame_post_draw
	var folder := "fp5-knight" if "--m3" in OS.get_cmdline_user_args() else "knight-frames"
	if "--melee-before" in OS.get_cmdline_user_args():
		folder = "fp8-before"
	elif "--melee-after" in OS.get_cmdline_user_args():
		folder = "fp8-edges" if edge_film else "fp8-after"
	get_viewport().get_texture().get_image().save_jpg("res://../%s/%04d.jpg" % [folder,index / 2],0.96)


func _lab_frame() -> void:
	frame += 1
	if frame%2 != 0:
		return
	var index := frame/2
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://.godot/fp16/%04d.jpg" % index,0.95)


func run() -> void:
	if "--lab-film" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/fp16"))
		get_tree().current_scene.hud._help.hide()
	seed(82041)
	process_priority = 80
	await wait(0.8)
	p = get_tree().get_first_node_in_group(&"player") as Player
	p.global_position = Vector3(-22,0.1,-0.4)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.135
	await wait(0.45)
	var profile: Dictionary = p.basic.CONFIG.get_meta(p.class_id)
	check(p.first_person and p.eye_weapon.knight != null,"Knight equipped")
	if p.eye_weapon.Relics.selection()>=0:
		var id := p.eye_weapon.Relics.selection()
		var equipped := p.eye_weapon.arm.socket.get_child(0) as MeshInstance3D
		check(equipped.mesh.resource_name==p.eye_weapon.Relics.NAMES[id],"equipped "+equipped.mesh.resource_name)
	p.combat.dealt_damage.connect(func(hit: HitInfo, _enemy: EnemyBase):
		struck = _enemy
		contact_frame = Engine.get_physics_frames()
		contacts.append(p.model.weapon.since_swing)
		poses.append(p.model.current_pose)
		print("CONTACT ",p.model.current_pose, " at ",p.model.weapon.since_swing, " damage ",hit.amount," target ",_enemy.display_name))
	filming = "--blade-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if filming:
		get_tree().current_scene.hud._help.hide()
	await wait(0.65)
	var idle_grip := p.eye_weapon.grip.transform
	Input.action_press(&"move_forward")
	await wait(1.07)
	var walking_grip := p.eye_weapon.grip.transform
	Input.action_release(&"move_forward")
	await wait(0.38)
	if wide:
		check(walking_grip.origin.z>idle_grip.origin.z+0.025,"walking draws grip closer")
		check(walking_grip.basis.y.x>idle_grip.basis.y.x+0.10,"weapon angles toward right shoulder")
		check(p.eye_weapon.grip.position.distance_to(idle_grip.origin)<0.015,"carry settles after stopping")
	var target := p.targeting.aimed_enemy()
	check(target != null and target.display_name == "Lone Dummy","walk into reach of lone dummy")
	var baseline := p.global_position
	if "--trace-close" in OS.get_cmdline_user_args():
		p.global_position += (target.global_position-baseline).slide(Vector3.UP).normalized()*0.85
		await wait(0.2)
	hold(true)
	await wait(0.15)
	check(contacts.is_empty(),"no damage during windup")
	await wait(0.17)
	check(p.eye_weapon.knight.recoil > 0,"resistance on confirmed hit")
	await wait(1.61)
	hold(false)
	await wait(0.42)
	check(contacts.size() == 3,"one contact per swing")
	if "--trace-close" in OS.get_cmdline_user_args():
		p.global_position = baseline
		await wait(0.2)
	if wide:
		check(sides==[3,3,3],"two lateral cuts and a full overhead")
		if p.eye_weapon.heavy=="hammer":
			check(face_samples==3,"checked all three hammer faces")
		if p.eye_weapon.heavy in ["hammer","sword","thorn"]:
			print("ELBOW intrusions ",elbow_intrusions)
			print("FOREARM gap ",gap_min," roll ",peak_roll)
			check(gap_min>0.19,"forearm centerlines clear both cuffs")
			check(peak_roll<55.0,"no sudden palm flip during a 60 Hz swing")
			check(elbow_intrusions==0,"only the support elbow may cross during overheads")
			print("RECOVERY clear frames ",below_lens," max wrist degrees ",rad_to_deg(wrist_angle))
			check(below_lens>=2 and wrist_angle<deg_to_rad(38),"both wrists stay aligned through drop")
		print("PULL hands ",hand_times," heads ",head_times," depth ",depth_max-depth_min)
		check(depth_max-depth_min<0.06,"grip stays within six cm of depth")
		for i in 3:
			check(hand_times[i]>0 and head_times[i]-hand_times[i]>=0.03,"grip leads head %d" % i)
	else:
		check(errors.size() == 3 and errors.max() < 8.0,"blade crosses reticle at damage")
		check(spans.size() == 3 and spans.min() > 180.0,"blade stays readable through contact")
	print("Minimum grip space clearance ",clearance," samples ",samples)
	check(samples > 10 and clearance > 0,"shaft and pommel clear cuff")
	if not p.eye_weapon.heavy.is_empty():
		print("SUPPORT drift ",hand_error)
		check(hand_error < 0.003,"lower hand follows the shaft")
	check(guard_resets == 0,"no neutral reset between cuts")
	for i in mini(3,contacts.size()):
		var expected: float = p.basic.contact_fractions[i] * float(profile.interval)
		check(poses[i] == StringName(profile.moves[i]),"correct action %d" % i)
		if wide:
			check(absf(contacts[i]-expected)<0.095,"sweep window %d" % i)
		else:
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
	await _edges(target)
	if wide:
		await _pair()
	# Let short-lived hit effects release their scene resources before shutdown.
	await wait(2.0)
	print("Knight check failures ",failed)
	get_tree().quit(1 if failed else 0)


func _pair() -> void:
	p.basic.stop()
	p.global_position = Vector3(-10,0.05,-4)
	p.camera_pitch = -0.19
	p.camera_yaw = 0
	var yard := get_tree().current_scene
	var right: EnemyBase = yard._dummy(Vector3(-8.65,0,-5.94),"Right")
	var left: EnemyBase = yard._dummy(Vector3(-11.35,0,-5.94),"Left")
	var order := []
	p.combat.dealt_damage.connect(func(_hit: HitInfo, enemy: EnemyBase):
		order.append(enemy.display_name))
	await wait(0.8)
	check(p.targeting.aimed_enemy()!=right and p.targeting.aimed_enemy()!=left,"start between two enemies")
	hold(true)
	await wait(1.23)
	hold(false)
	await wait(0.55)
	print("SWEEP ORDER ",order)
	check(order==["Right","Left","Left","Right"],"one hit per target in both directions")


func _edges(target: EnemyBase) -> void:
	if "--melee-after" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../fp8-edges"))
		edge_film = true
		frame = 0
		filming = true
	await wait(0.5)
	var before := contacts.size()
	var distance := p.camera.global_position.distance_to(target.center())
	var edge := deg_to_rad(p.targeting.RETICLE_ANGLE+1.5)+atan2(target.body_radius+0.3,distance)
	hold(true)
	await wait(0.08)
	hold(false)
	check(p.model.weapon.since_swing < 0.15,"near miss swing has begun")
	p.camera_yaw = edge
	await wait(0.35)
	if wide:
		check(p.targeting.aimed_enemy()!=target and contacts.size()==before+1,"off-centre enemy caught by sweep")
		before = contacts.size()
	else:
		check(p.targeting.aimed_enemy() != target and contacts.size() == before,"near miss after commitment")
	p.camera_yaw = 0
	var scene := get_tree().current_scene
	var wall := Scenery.block(scene,Vector3(4,1.68,0.2),Vector3(-22,-3,-8.65))
	await wait(0.55)
	hold(true)
	await wait(0.08)
	hold(false)
	check(p.model.weapon.since_swing < 0.15,"swing started before parapet rose")
	wall.global_position.y = 0.84
	await wait(0.27)
	var origin := p.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin,origin-p.camera.global_basis.z*distance,EnemyBase.LAYER_WORLD)
	var block := p.get_world_3d().direct_space_state.intersect_ray(ray)
	print("COVER frame ",Engine.get_physics_frames()," origin ",origin," ray ",-p.camera.global_basis.z," first obstruction ",block.get("position"))
	check(not block.is_empty() and contacts.size() == before,"rising parapet stops committed hit")
	wall.queue_free()
	var stairs := LayoutKit.new(scene)
	stairs.stairs(Vector3(-22,0,-4.5),Vector3(-22,0.65,-7.4),3.0)
	stairs.deck(Vector3(-22,0.65,-7.95),Vector2(3,1.1))
	stairs.commit()
	p.global_position = Vector3(-22,0.76,-7.4)
	await wait(0.52)
	p.camera_pitch = asin((target.center()-p.camera.global_position).normalized().y)
	await wait(0.22)
	check(p.is_on_floor() and p.global_position.y > 0.58 and p.targeting.aimed_enemy() == target,"stable at stair seam")
	hold(true)
	await wait(0.08)
	hold(false)
	await wait(0.67)
	check(contacts.size() == before+1,"one downhill hit from stair seam")
	if trace:
		print("TRACE total ",observations," obstructed frames ",blocked_samples)
		check(observations==contacts.size(),"one trace per confirmed hit")
	filming = false

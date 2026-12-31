extends "res://tests/autotest_channel_keeper.gd"
## LK18. Aim at the Brute after first exposure and use analog movement toward the wheel.
func counter_test() -> bool:
	return true

func reversal() -> void:
	b._start_wet=1
	b.fill_hall()
	var wet:=b.halves[1]
	var dir:=wet.wheel_place()-wet.plate_place()
	place(wet.plate_place(),atan2(-dir.x,-dir.z))
	b.global_position=Vector3(4,0,-10)
	b.velocity=Vector3.ZERO
	b.timers[&"key"]=60.0
	b.timers[&"plug"]=4.55
	b.set_process(true)
	var arrived:=false
	var shots:=0
	var landed:=0
	var leave:=320 if "--hold" in OS.get_cmdline_user_args() else 268
	var seen:=-1
	var dead:=false
	for i in 650:
		var big:=b.brute
		if is_instance_valid(big) and not big.is_dead and b.own_medicine==0:
			var ray:=PhysicsRayQueryParameters3D.create(p.camera.global_position,big.center(),EnemyBase.LAYER_WORLD)
			if seen<0 and p.camera.is_position_in_frustum(big.center()) and p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				seen=i
				print("CENTER ",i)
			if seen>=0:
				face(big.center())
				if i>=seen+18 and p.combat.cooldowns.gcd_remaining<=0:
					var hp:=big.health
					if p.combat.try_use(p.combat.slot_of(&"powder_run")):
						shots+=1
						if big.health<hp: landed+=1
						print("SHOT ",i," damage ",hp-big.health," warded ",b.guarded.size()," hp ",p.health)
						dead=big.is_dead
		if not arrived and i>=leave:
			var step:=(wet.wheel_place()-p.global_position).slide(Vector3.UP)
			arrived=step.length()<1.45
			if arrived: print("WHEEL ",i)
			steer(Vector3.ZERO if arrived else step.normalized())
		if b.own_medicine==1:
			print("WASH ",i," count ",b.rig.carriers.size()," hp ",p.health)
			break
		await get_tree().physics_frame
	steer(Vector3.ZERO)
	verify(dead and shots==3 and landed==3 and arrived and b.own_medicine==1,"three hits and reversal")

func steer(direction:Vector3) -> void:
	var input:=direction.rotated(Vector3.UP,-p.camera_yaw)
	var axes:=[input.x,-input.x,input.z,-input.z]
	var actions:=[&"move_right",&"move_left",&"move_back",&"move_forward"]
	for i in 4:
		if axes[i]>0: Input.action_press(actions[i],axes[i])
		else: Input.action_release(actions[i])

func face(point:Vector3) -> void:
	var aim:=point-p.camera.global_position
	p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-aim.x,-aim.z),.16)
	p.camera_pitch=lerpf(p.camera_pitch,atan2(aim.y,aim.slide(Vector3.UP).length()),.16)

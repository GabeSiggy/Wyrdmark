extends "res://tests/autotest_channel_keeper.gd"
## LK18. A moving target changes the destination before the east Brute reaches the plate.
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
	var survivors:=0
	var nearest_raft:Node3D
	var first_contact:=false
	var visible_ticks:=0
	var clear_last:=false
	Game.log_line.connect(func(line:String):
		if "hits you" in line: print("SOURCE ",line)
	)
	var closest:=INF
	var ticks_seen:=0
	for i in 650:
		var big:=b.brute
		if is_instance_valid(big) and b.own_medicine==0:
			survivors=b._living_adds().size()
			ticks_seen+=1
			if arrived:
				face(big.center())
			var ray:=PhysicsRayQueryParameters3D.create(p.camera.global_position,big.center(),EnemyBase.LAYER_WORLD)
			var clear_now:=p.camera.is_position_in_frustum(big.center()) and p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
			if clear_now!=clear_last: print("CENTER ",i," clear ",clear_now)
			clear_last=clear_now
			if not first_contact and p.health<p.max_health:
				first_contact=true
				print("HIT ",i," center clear ",clear_now," prior clear ticks ",visible_ticks)
			if not first_contact and clear_now: visible_ticks+=1
			closest=minf(closest,b._flat(big.global_position,p.global_position))
			if i%60==0: print("CHASE ",i," ",big.global_position," player ",p.global_position," Senan ",b.global_position)
		if i==268: Input.action_press(&"move_forward")
		if not arrived and b._flat(p.global_position,wet.wheel_place())<1.45:
			arrived=true
			Input.action_release(&"move_forward")
			print("WHEEL ",i)
		if b.own_medicine==1:
			print("WASH ",i," count ",b.rig.carriers.size())
			break
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	print("EAST active ticks ",ticks_seen," nearest horizontal ",closest," hp ",p.health)
	# Occupied outlets skip a release. Check the actual survivors, not the cap.
	verify(ticks_seen>0 and arrived and b.own_medicine==1,"east drain")
	verify(survivors>=2 and b.rig.carriers.size()==survivors and b._living_adds().is_empty(),"all survivors swept")
	print("PRIORITY in horizontal reach ",closest<=Boss.BRUTE.attack_range)
	if "--keeper-north" in OS.get_cmdline_user_args() and "--keeper-nav" in OS.get_cmdline_user_args():
		verify(closest<=Boss.BRUTE.attack_range,"intercept before reversal")
	var clear:=true
	var east_seen:=false
	for i in 100:
		for raft:Node3D in b.rig.carriers:
			var point:=b.get_parent_node_3d().to_local(raft.global_position)
			if point.x>14.5:
				east_seen=true
				nearest_raft=raft
			if point.x>7.5 and point.x<14.5 and point.z>-15 and point.z<12:
				clear=false
		if is_instance_valid(nearest_raft) and i<72:
			face(nearest_raft.global_position+Vector3.UP*.55)
		await get_tree().physics_frame
	if "--keeper-north" in OS.get_cmdline_user_args(): verify(east_seen,"outer wash")
	verify(clear and b.rig.carriers.is_empty(),"wash centers clear of deck and stairs")

func face(point:Vector3) -> void:
	var aim:=point-p.camera.global_position
	p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-aim.x,-aim.z),.16)
	p.camera_pitch=lerpf(p.camera_pitch,atan2(aim.y,aim.slide(Vector3.UP).length()),.16)

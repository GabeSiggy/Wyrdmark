extends "res://tests/autotest_channel_keeper.gd"
## LK17. Same plate, enemy, timer and travel. Only the trigger changes.
func counter_test() -> bool:
	return true

func reversal() -> void:
	var shoot:="--focus" in OS.get_cmdline_user_args()
	b.fill_hall()
	var wet:=b.halves[0]
	var dir:=wet.wheel_place()-wet.plate_place()
	var route:=atan2(-dir.x,-dir.z)-PI*.5
	place(wet.plate_place(),route)
	p.camera_pitch=0
	b.global_position=Vector3(-8,0,-10)
	b.velocity=Vector3.ZERO
	b.timers[&"key"]=60.0
	b.timers[&"plug"]=4.55
	b.set_process(true)
	var peak:=0
	var broken:=0
	var shots:=0
	var bodies:=0
	var arrived:=false
	var after:=0
	var hit:=false
	var down:=false
	for i in 910:
		var big:=b.brute
		if is_instance_valid(big) and i<258:
			var aim:=big.center()-p.camera.global_position
			p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-aim.x,-aim.z),.18)
			p.camera_pitch=lerpf(p.camera_pitch,atan2(aim.y,aim.slide(Vector3.UP).length()),.18)
			if shoot and i>=70 and p.combat.cooldowns.gcd_remaining<=0:
				var hp:=big.health
				if p.combat.try_use(p.combat.slot_of(&"powder_run")):
					shots+=1
					print("SHOT ",i," range ",aim.length()," dealt ",hp-big.health," left ",big.health)
		elif i<268:
			p.camera_yaw=lerp_angle(p.camera_yaw,route,.55)
			p.camera_pitch=lerpf(p.camera_pitch,0,.32)
		var protected_count:=0
		var stopped:=0
		for e in b._living_adds():
			if e.data!=Boss.THRALL: continue
			if e.auras.has(&"warded"): protected_count+=1
			if e.auras.has(&"stunned") and not e.auras.has(&"warded"): stopped+=1
		peak=maxi(peak,protected_count)
		broken=maxi(broken,stopped)
		if i%60==0: print("BRUTE ",i," ",big.global_position if big else Vector3.ZERO," shields ",protected_count," stagger ",stopped," captain ",p.global_position," hp ",p.health)
		if i==268: Input.action_press(&"move_left")
		if not arrived and b._flat(p.global_position,wet.wheel_place())<1.45:
			arrived=true
			Input.action_release(&"move_left")
			print("WHEEL ",i," ",p.global_position)
		if b.own_medicine==1:
			after+=1
			if after==1:
				bodies=b.rig.carriers.size()
				print("WASH ",i," count ",bodies)
			down=down or b.rig.kneel>.99
			if after>=58 and not hit:
				if b._flat(p.global_position,b.global_position)>4.9:
					Input.action_press(&"move_forward")
				else:
					Input.action_release(&"move_forward")
					var hp:=b.health
					hit=p.combat.try_use(p.combat.slot_of(&"press_gang")) and b.health<hp
					if hit: print("COUNTER remaining ",b.stunned_left)
			if after>=325: break
		if arrived:
			var look:=b.global_position-p.global_position
			p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-look.x,-look.z),.14)
			p.camera_pitch=lerpf(p.camera_pitch,.06 if after<54 else .25,.09)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"move_left")
	verify(peak==2,"two warded")
	verify((shots>0 and broken==2) if shoot else (shots==0 and broken==0),"priority choice")
	verify(arrived and b.own_medicine==1 and bodies==(2 if shoot else 3),"survivors swept")
	verify(down and b.rig.kneel==0 and b.rig.carriers.is_empty(),"recovered")
	verify(hit,"counter")

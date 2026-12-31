extends "res://tests/autotest_channel_keeper.gd"
## LK15. Strafe from the plate to the wheel while watching the channel.
func counter_test() -> bool:
	return true

func reversal() -> void:
	b.fill_hall()
	# Solo visual comparison only. Override the count, leaving solo combat and wheel rules intact.
	var packed_preview:="--packed-preview" in OS.get_cmdline_user_args()
	var caps:Array=b.THRALL.get_meta("caps")
	if packed_preview: b.THRALL.set_meta("caps",[6,6,6,6,6])
	var wet:=b.halves[0]
	var dir:=wet.wheel_place()-wet.plate_place()
	place(wet.plate_place(),atan2(-dir.x,-dir.z)-PI*.5)
	p.camera_pitch=0
	b.global_position=Vector3(-8,0,-10)
	b.velocity=Vector3.ZERO
	b.timers[&"key"]=60.0
	b.timers[&"plug"]=4.55
	b.set_process(true)
	var first:=-1
	var second:=-1
	var arrived:=false
	var bodies:=0
	var start:=0.0
	var hit:=false
	var after:=0
	var down:=false
	for i in 810:
		if i==165: Input.action_press(&"move_left")
		var adds:=b._living_adds().filter(func(e:Enemy)->bool: return e.data==Boss.THRALL)
		if adds.size()>=1 and first<0: first=i
		if adds.size()>=(6 if packed_preview else 2) and second<0: second=i
		if not arrived and b._flat(p.global_position,wet.wheel_place())<1.45:
			arrived=true
			Input.action_release(&"move_left")
			print("WHEEL ",i," ",p.global_position)
		if i%60==0: print("PACK ",i," ",p.global_position," ",adds.map(func(e:Enemy):return e.global_position)," ",b.global_position," health ",p.health)
		if b.own_medicine==1:
			after+=1
			if after==1:
				bodies=b.rig.carriers.size()
				for raft in b.rig.carriers: start+=absf(raft.global_position.x)
				print("WASH ",i," count ",bodies," total distance ",start)
			if after==64:
				var swept:=start
				for raft in b.rig.carriers: swept-=absf(raft.global_position.x)
				verify(b.rig.carriers.size()==bodies and swept>start*.5,"carried toward grate")
			down=down or b.rig.kneel>.99
			if not adds.is_empty(): verify(false,"no add during stun")
			if after>=78 and not hit:
				if b._flat(p.global_position,b.global_position)>4.9:
					Input.action_press(&"move_forward")
				else:
					Input.action_release(&"move_forward")
					var hp:=b.health
					hit=p.combat.try_use(p.combat.slot_of(&"press_gang")) and b.health<hp
					print("COUNTER ",hit," remaining ",b.stunned_left," distance ",p.global_position.distance_to(b.global_position))
			if after>=324: break
		if arrived:
			var look:=b.global_position-p.global_position
			p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-look.x,-look.z)-.12*clampf(1-after/80.0,0,1),.14)
			p.camera_pitch=lerpf(p.camera_pitch,.04 if after<62 else .25,.09)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"move_left")
	verify(first>0 and second>first and second<273,"staggered groups")
	verify(arrived and b.own_medicine==1 and bodies==(6 if packed_preview else 2)+int(not "--no-brute" in OS.get_cmdline_user_args()),"all swept")
	verify(down and b.rig.kneel==0 and b.rig.carriers.is_empty(),"recovered")
	verify(hit,"melee counter")
	b.THRALL.set_meta("caps",caps)

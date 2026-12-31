extends "res://tests/autotest_channel_keeper.gd"
## LK19B. A real FP8 Knight closes during the drain and attacks by held input.
var poses:Array[StringName]=[]
var confirmed:=0
var damage_tick:=-1
var samples:=0
var under_knee:=0

func counter_test() -> bool:
	return true

func _button(pressed:bool) -> void:
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=pressed
	click.position=get_viewport().get_visible_rect().size*.5
	click.global_position=click.position
	Input.parse_input_event(click)

func _hit(hit:HitInfo,target:EnemyBase) -> void:
	if target!=b or hit.amount<=0: return
	poses.append(p.model.current_pose)
	confirmed+=1
	if b.stunned_left>0 and b.rig.kneel>.99: under_knee+=1
	damage_tick=Engine.get_physics_frames()
	print("STRIKE ",damage_tick," pose ",p.model.current_pose," amount ",hit.amount," distance ",b._flat(p.global_position,b.global_position)," knee ",b.rig.kneel," remaining ",b.stunned_left)

func _process(_dt:float) -> void:
	if damage_tick<0: return
	var blade:=p.eye_weapon.arm.socket.get_child(0) as Node3D
	var base:=p.camera.unproject_position(blade.to_global(Vector3.UP*.16))
	var tip:=p.camera.unproject_position(blade.to_global(Vector3.UP*1.17))
	var center:=get_viewport().get_visible_rect().size*.5
	var nearest:=Geometry2D.get_closest_point_to_segment(center,base,tip)
	print("BLADE ",damage_tick," sample ",Engine.get_physics_frames()," miss720 ",nearest.distance_to(center)*360/center.y," span720 ",base.distance_to(tip)*360/center.y)
	samples+=1
	damage_tick=-1

func reversal() -> void:
	verify(p.class_id==&"barrow_knight" and p.first_person and p.basic._can_rehearse(p),"FP8 contact enabled")
	if failures>0: return
	b.fill_hall()
	place(Vector3(-9,0,-3),0)
	b.global_position=Vector3(-9,0,-10)
	b.velocity=Vector3.ZERO
	b.timers[&"key"]=60.0
	b.timers[&"plug"]=60.0
	b.set_process(true)
	p.combat.dealt_damage.connect(_hit)
	await ticks(25)
	# Stage the success event. The separate wheel harness verifies how to earn it.
	b._caught_himself()
	print("KNEEL ",Engine.get_physics_frames())
	var holding:=false
	var stopped:=false
	for i in 350:
		var aim:=b.global_position+Vector3.UP*(2.1 if "--low-aim" in OS.get_cmdline_user_args() else 3.3)-p.camera.global_position
		p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-aim.x,-aim.z),.17)
		p.camera_pitch=lerpf(p.camera_pitch,atan2(aim.y,aim.slide(Vector3.UP).length()),.17)
		if i==24: Input.action_press(&"move_forward")
		if i>=24 and not holding and b._flat(p.global_position,b.global_position)<4.7:
			Input.action_release(&"move_forward")
			holding=true
			_button(true)
		if holding and not stopped and confirmed>=3:
			_button(false)
			stopped=true
		await get_tree().physics_frame
	_button(false)
	Input.action_release(&"move_forward")
	verify(confirmed==3 and under_knee==3 and samples==3,"three confirmed hits during full kneel")
	verify(b.rig.kneel==0 and b.stunned_left<=0,"guard restored")

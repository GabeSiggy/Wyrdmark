extends Node
## LK13. Compare the same three controlled starts with normal player physics.
const Boss=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
var b:Boss
var p:Player
var failures:=0

func _ready() -> void:
	seed(91027)
	run.call_deferred()

func ticks(n:int) -> void:
	for i in n: await get_tree().physics_frame

func verify(ok:bool,label:String) -> void:
	print("CHECK ",label," ",ok)
	if not ok: failures+=1

func place(at:Vector3,yaw:float) -> void:
	p.global_position=at+Vector3.UP*.02
	p.health=p.max_health
	p.velocity=Vector3.ZERO
	p.external_velocity=Vector3.ZERO
	p._air_lock=Vector3.ZERO
	p.camera_yaw=yaw
	p.camera_pitch=.12
	p.framing.settling_pitch=false

func run() -> void:
	await ticks(30)
	var scene:=get_tree().current_scene
	b=scene.room.boss
	p=scene.player
	verify(b.is_engaged and Engine.physics_ticks_per_second==60,"trial")
	if "--first-person" in OS.get_cmdline_user_args():
		verify(p.get("first_person")==true and p.camera.current and p.get("eye_weapon")!=null,"FP1")
	print("VIEW channel ",b.channel," fov ",p.camera.fov)
	b.set_process(false)
	b.cancel_cast()
	if not counter_test():
		await strike(false)
		await strike(true)
	await reversal()
	print("END errors ",failures)
	get_tree().quit(failures)

func strike(side:bool) -> void:
	seed(91027)
	place(Vector3(10 if side else 8.2,2.6,-9),PI*.5)
	await ticks(30)
	b.global_position=Vector3(0,-.000521,-9)
	b.velocity=Vector3.ZERO
	b.sweep_next=side
	var before:=p.health
	b._sluice_key(p)
	print("START slice ",side," tick ",Engine.get_physics_frames()," at ",p.global_position)
	for i in 255:
		if i==103 and not side: Input.action_press(&"move_left")
		if i==127 and not side: Input.action_release(&"move_left")
		await get_tree().physics_frame
	print("CAST blocked ",b.blocked," contact ",b.contact," lost ",before-p.health," end ",p.global_position)
	if side:
		verify(not b.blocked and b.struck.size()==1 and p.health<before,"single slice")
	else:
		verify(p.health==before and b.blocked!=b.channel,"rail sidestep")
		if b.channel: verify(b.contact.distance_to(Vector3(8.2,2.6,-9))<.02,"aim fixed")
	if b.channel:
		before=p.health
		b._grate_hit([])
		verify(p.health==before,"gallery clear")

func counter_test() -> bool:
	return "--counter-shot" in OS.get_cmdline_user_args() or "--counter-melee" in OS.get_cmdline_user_args()

func reversal() -> void:
	seed(91027)
	b.fill_hall()
	var wet:=b.halves[0]
	var direction:=wet.wheel_place()-wet.plate_place()
	var yaw:=atan2(-direction.x,-direction.z)
	place(wet.plate_place(),yaw)
	p.camera_pitch=0
	b.global_position=Vector3(-8,0,-10)
	b.velocity=Vector3.ZERO
	b.timers[&"key"]=60.0
	b.timers[&"plug"]=60.0
	b.set_process(true)
	await ticks(26)
	verify(wet.plate_down>0,"plate")
	print("PLATE ",p.global_position," toward ",wet.wheel_place()," tick ",Engine.get_physics_frames())
	Input.action_press(&"move_forward")
	var arrived:=-1
	var saw_crest:=false
	var counter:=0
	var landed:=false
	var close:="--counter-melee" in OS.get_cmdline_user_args()
	for i in (590 if counter_test() else 470):
		if i==75: b._pull_the_plug()
		if arrived<0 and b._flat(p.global_position,wet.wheel_place())<1.45:
			arrived=i
			Input.action_release(&"move_forward")
		if arrived>=0:
			p.camera_yaw=lerp_angle(yaw,-PI*.5,smoothstep(0,48,i-arrived))
			p.camera_pitch=.15*smoothstep(0,48,i-arrived)
		if b.channel and b.tide.banks[0].visible: saw_crest=true
		# A solo Captain can fire from the wheel or follow the current.
		# Aim at the same boss. Let the real combat code resolve both attacks.
		if counter_test() and b.own_medicine==1:
			counter+=1
			var dist:=b._flat(p.global_position,b.global_position)
			var dir:=b.global_position-p.global_position
			p.camera_yaw=atan2(-dir.x,-dir.z)
			p.camera_pitch=atan2(b.center().y-p.camera.global_position.y,dist)
			if close and dist>4.9:
				Input.action_press(&"move_forward")
			elif counter>=4:
				Input.action_release(&"move_forward")
				var id:=&"press_gang" if close else &"powder_run"
				var hp:=b.health
				var result:=p.combat.try_use(p.combat.slot_of(id))
				landed=result and b.health<hp
				print("COUNTER ",id," tick ",counter," distance ",dist," damage ",hp-b.health," stun left ",b.stunned_left)
				break
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	print("WHEEL ",arrived," pos ",p.global_position," boss ",b.global_position," reversals ",b.own_medicine)
	if counter_test(): verify(landed,"counter hit")
	verify(arrived>=0 and b.own_medicine==1 and b.stunned_left>0,"own medicine")
	if b.channel: verify(saw_crest and not b.tide.banks[0].visible,"current stops")

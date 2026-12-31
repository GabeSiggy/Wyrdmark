extends Node
## LK11 physics only. Drive actual move actions and let Player move_and_slide.
const Boss=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
var b:Boss
var p:Player
var tick:=0
var hit:=-1
var air_hits:=0
var air_check:=false
var obstacle:=false
var path:="entry"
var slice:=false
var action:StringName=&"move_left"
var base:=Vector3(10,2.6,-9)
var foot:=Vector3(0,0,-9)
var overlap:=false
var start_at:=0
var stop_at:=999
var still:=false
var hold_ticks:=24

func _ready() -> void:
	seed(91027)
	for a in OS.get_cmdline_user_args():
		if a=="--slice": slice=true
		if a=="--air": overlap=true
		if a=="--still": still=true
		if a=="--continuous": hold_ticks=999
		if a.begins_with("--place="): path=a.trim_prefix("--place=")
		if a.begins_with("--from-tick="): start_at=int(a.trim_prefix("--from-tick="))
		if a.begins_with("--to-tick="): stop_at=int(a.trim_prefix("--to-tick="))
	action=&"move_back" if slice else &"move_left"
	match path:
		"rail": base.x=8.2
		"wall": base.z=-14.1; foot.z=base.z
		"corner": base=Vector3(8.2,2.6,-14.1); foot.z=base.z
		"landing": base.z=3; foot.z=3
		"stairs": base=Vector3(10,2,6); foot.z=6
		"floor3": base=Vector3(0,0,-5.9)
		"floor8": base=Vector3(0,0,-1)
		"outer": base.x=13.7; foot.x=3.7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--walk="): action=StringName(a.trim_prefix("--walk="))
	run.call_deferred()

func on_damage(_amount:float) -> void:
	if air_check: air_hits+=1
	elif hit<0: hit=tick

func run() -> void:
	for i in 30: await get_tree().physics_frame
	var scene:=get_tree().current_scene
	b=scene.room.boss
	p=scene.player
	if not b.is_engaged or Engine.physics_ticks_per_second!=60:
		get_tree().quit(2)
		return
	b.set_process(false)
	b.cancel_cast()
	p.damaged.connect(on_damage)
	await trial(-1)
	var deadline:=hit
	print("CONTROL ",path," slice request ",slice," actual gallery ",b.rig.gallery," lateral ",b.rig.lateral," hit ",hit," blocked ",obstacle," contact ",b.contact," air ",air_hits)
	if still or deadline<0:
		get_tree().quit()
		return
	var last:=-1
	var count:=0
	var gaps:=0
	for i in range(start_at,mini(deadline,stop_at+1)):
		await trial(i)
		if obstacle:
			print("UNSTABLE BLOCK ",i)
			get_tree().quit(4)
			return
		if hit<0 and i<deadline:
			if last>=0 and last!=i-1: gaps+=1
			count+=1
			last=i
	print("RESULT ",path," ",action," slice ",slice," control ",deadline," last ",last," count ",count," gaps ",gaps)
	get_tree().quit()

func trial(start:int) -> void:
	seed(91027)
	p.global_position=base+Vector3.UP*.02
	p.health=p.max_health
	p.velocity=Vector3.ZERO
	p.external_velocity=Vector3.ZERO
	p._air_lock=Vector3.ZERO
	p.camera_yaw=PI*.5 if base.x>0 else 0.0
	b.global_position=foot
	b.velocity=Vector3.ZERO
	b.external_velocity=Vector3.ZERO
	b.recovery=0
	b.rig.recovery=0
	for i in 12: await get_tree().physics_frame
	b.global_position=foot-Vector3.UP*.000521
	b.velocity=Vector3.ZERO
	b.sweep_next=slice
	b._air_tick=0
	for h in b.halves: h.air=b.f("air_safe_seconds") if overlap else 0.0
	hit=-1
	air_hits=0
	tick=0
	var at:=p.global_position
	if path!="stairs" and (not p.is_on_floor() or at.distance_to(base)>.01):
		push_error("Start drift %s vs %s"%[at,base])
		get_tree().quit(5)
		return
	b._sluice_key(p)
	if b.elapsed<0:
		obstacle=true
		print("REFUSED ",at)
		return
	if start<0: print("SETUP ",at," boss ",b.global_position," speed ",p.SPEED*p.slow_multiplier()," floor ",p.is_on_floor())
	while b.elapsed>=0 and tick<200:
		if tick==start: Input.action_press(action)
		if start>=0 and tick==start+hold_ticks: Input.action_release(action)
		if overlap:
			air_check=true
			b._tick_air(1./60.)
			b._tick_water(1./60.)
			air_check=false
		await get_tree().physics_frame
		tick+=1
	Input.action_release(action)
	obstacle=b.blocked or tick>=200
	print("TRY ",start," end ",tick-1," hit ",hit," air ",air_hits," from ",at," moved ",p.global_position-at)

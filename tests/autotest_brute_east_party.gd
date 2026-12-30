extends "res://tests/autotest_kneel_party.gd"
## LK18. One guest holds the east plate. The host makes the wheel run.
var started:=false
var arrived:=false
var seen:=false
var swept:=0
var outer:=false
var clipped:=false
var map_ok:=true

func _process(dt:float) -> void:
	if not prepared:
		wave=1
		super._process(dt)
		if not prepared: return
	var scene:=get_tree().current_scene
	var boss:=scene.room.boss as Boss
	var wet:=boss.halves[1]
	var me:Player=scene.player
	if not started:
		started=true
		time=0
		me.global_position=wet.plate_place()+Vector3.UP*.05
		if Net.is_host():
			me.global_position.x+=1.4
			boss._start_wet=1
			boss.fill_hall()
			boss.global_position=Vector3(4,0,-10)
			boss.timers[&"plug"]=4.55
			var dir:=wet.wheel_place()-me.global_position
			me.camera_yaw=atan2(-dir.x,-dir.z)
			me.camera_pitch=0
	time+=dt
	if Net.is_host() and not arrived and time>=4.45:
		Input.action_press(&"move_forward")
		if boss._flat(me.global_position,wet.wheel_place())<1.5:
			arrived=true
			Input.action_release(&"move_forward")
			print("WHEEL ",time," ",me.global_position)
	map_ok=map_ok and (WalkMap.of(self)!=null)==Net.is_host()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Enemy and e.data==Boss.BRUTE: seen=true
	swept=maxi(swept,boss.rig.carriers.size())
	for raft:Node3D in boss.rig.carriers:
		var point:Vector3=scene.room.to_local(raft.global_position)
		if point.x>14.5: outer=true
		if point.x>7.5 and point.x<14.5 and point.z>-15 and point.z<12: clipped=true
	max_phase=maxf(max_phase,boss.rig.kneel)
	if time>14+float(Net.is_host()):
		Input.action_release(&"move_forward")
		print("PEER host ",Net.is_host()," map selection ",map_ok," Brute ",seen," swept ",swept," east ",outer," clipped ",clipped," kneel ",max_phase)
		var ok:=map_ok and (arrived or not Net.is_host()) and seen and swept>=2 and outer and not clipped and max_phase==1
		get_tree().quit(0 if ok else 4)

extends "res://tests/autotest_kneel_party.gd"
## Retain LK14's staged starts and per-player melee assertions. Wait for the
## timed pull instead of manually forcing one before the wave can arrive.
var peak:=0
var riding:=0
var armed:=false
var checked:=false

func _process(dt:float) -> void:
	if not armed: wave=1
	super._process(dt)
	if not prepared: return
	var scene:=get_tree().current_scene
	if not scene or scene.scene_file_path!=TRIAL: return
	var boss:=scene.room.boss as Boss
	if not armed:
		armed=true
		exit_after+=5
		if Net.is_host():
			scene.player.global_position=Vector3(-13,0.05,-5)
			boss.fill_hall()
			boss.timers[&"plug"]=4.55
	if Net.is_host() and wave==1 and boss.cast_name=="Pull the Plug" and boss.is_casting():
		scene.player.global_position=boss.halves[0].wheel_place()+Vector3.UP*.05
		wave=2
		print("PULL ",boss.global_position," plate ",boss.halves[0].plate_down," wet ",boss.halves[0].is_wet)
	var live:=0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Enemy and e.data==Boss.THRALL and not e.is_dead: live+=1
	peak=maxi(peak,live)
	riding=maxi(riding,boss.rig.carriers.size())
	if not checked and time>14:
		checked=true
		print("SWARM peak ",peak," carried ",riding," remaining ",live," host ",Net.is_host())
		if peak!=count+1 or riding!=peak or live!=0 or not boss.rig.carriers.is_empty():
			print("FAIL replicated wash")
			get_tree().quit(4)

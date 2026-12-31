extends "res://tests/autotest_keeper_guest.gd"
## LK19B. Reuse the two-peer trip and record the same local pose at each end.
var sampled:=[false,false]

func _process(dt:float) -> void:
	if not prepared:
		super._process(dt)
		if not prepared: return
		time=0
	var scene:=get_tree().current_scene
	var boss:=scene.room.boss as Boss
	var me:Player=scene.player
	if time==0 and not Net.is_host():
		me.global_position=Vector3(8.45,2.62,-10.2)
	time+=dt
	if Net.is_host() and ((wave==0 and time>2) or (wave==1 and time>7)):
		me.global_position=Vector3(8.2 if wave==0 else 10.0,2.62,-9)
		me.velocity=Vector3.ZERO
		me.external_velocity=Vector3.ZERO
		boss.global_position=Vector3(0,0,-9)
		boss.sweep_next=wave==1
		boss._sluice_key(me)
		wave+=1
	var rig:=boss.rig
	var kind:=int(rig.lateral)
	if rig.gallery and rig.held and rig.progress>.5 and not sampled[kind]:
		sampled[kind]=true
		var phase:=.75 if rig.lateral else .96
		var pose:=rig.path(phase)
		print("POSE ",kind," phase ",phase," grip ",pose.origin," tip ",pose*Boss.Keeper.BIT)
		if rig.lateral:
			if not is_equal_approx(rig.north_space,9.0): get_tree().quit(4)
		elif absf(rig.contact_pitch+1.13666)>.001 or absf(rig.contact_yaw)>.001:
			get_tree().quit(4)
	if time>(14.0 if Net.is_host() else 13.0):
		print("DONE samples ",sampled," local damage count ",local_hit," guard ",rig.recovery)
		get_tree().quit(0 if not sampled.has(false) and local_hit==2 and not rig.held and rig.recovery<=0 else 3)

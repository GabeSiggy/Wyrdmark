extends Node
## LK14. Two or five Captains. Stage the plate and wheel, then run in with movement
## inputs. Count distinct hits at the host while Senan is actually on his knees.
const TRIAL:="res://scenes/salt_court_trial.tscn"
const Boss=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
var count:=5 if "--five" in OS.get_cmdline_user_args() else 2
var entered:=false
var age:=0.0
var time:=0.0
var max_phase:=0.0
var wave:=0
var tried:=false
var hits:Dictionary={}
var melee:=false
var prepared:=false
var exit_after:=16.0

func _ready() -> void:
	seed(91027)

func _process(dt:float) -> void:
	age+=dt
	if age>100:
		print("FAIL peer timeout ",Net.visit()," roster ",Net.roster.size())
		get_tree().quit(2)
		return
	var scene:=get_tree().current_scene
	if not scene: return
	if not entered and scene.scene_file_path==Game.TRAINING_YARD and Net.roster.size()==count:
		if Net.is_host():
			if Net._peers_here(Net.visit()).size()!=count-1: return
			Game.change_level(TRIAL,0,&"party_sluice")
		entered=true
		return
	if scene.scene_file_path!=TRIAL or not scene.room.trial: return
	var boss:=scene.room.boss as Boss
	var me:Player=scene.player
	if not prepared:
		if Net._peers_here(Net.visit()).size()!=count-1: return
		prepared=true
		if Net.is_host():
			boss.damaged.connect(_record_hit)
			boss.engage()
			boss.cancel_cast()
			boss.global_position=Vector3(-9,0,-5)
			boss.timers[&"key"]=60.0
			boss.timers[&"plug"]=60.0
		else:
			var marks:=[boss.halves[0].plate_place(),Vector3(-14,0,-6),Vector3(-11,0,1),Vector3(-9,0,-12)]
			# Stagger peer exits so the host can broadcast each roster change.
			exit_after=10.5+Net.party_index()
			me.global_position=marks[Net.party_index()-1]+Vector3.UP*.05
	time+=dt
	if Net.is_host() and time>2 and wave==0:
		boss._pull_the_plug()
		me.global_position=boss.halves[0].wheel_place()+Vector3.UP*.05
		wave=1
		print("HOST pull ",boss.global_position," plate ",boss.halves[0].plate_down)
	var phase:=boss.rig.kneel
	if phase>0 and max_phase==0:
		print("START ",time," ",me.global_position)
	if phase>0 and not tried:
		var dir:=boss.global_position-me.global_position
		me.camera_yaw=atan2(-dir.x,-dir.z)
		me.camera_pitch=.2
		if dir.slide(Vector3.UP).length()>4.9:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
			if phase<1 or boss.rig.down_left>boss.rig.down_time*.72: return
			melee=me.combat.try_use(me.combat.slot_of(&"press_gang"))
			tried=true
			print("SWING ",melee," at ",time," distance ",dir.length()," knees ",phase," left ",boss.rig.down_left)
	if phase==0: Input.action_release(&"move_forward")
	if phase==1 and max_phase<1: print("DOWN ",time," ",boss.rig.trunk.position.y)
	max_phase=maxf(max_phase,phase)
	if time>exit_after:
		print("OBSERVED sources ",hits.size()," host ",Net.is_host()," max kneel ",max_phase," final ",phase," reversals ",boss.own_medicine)
		var confirmed:=not Net.is_host() or (hits.size()==count and boss.own_medicine==1)
		get_tree().quit(0 if confirmed and melee and max_phase==1 and phase==0 else 3)

func _record_hit(target:EnemyBase,hit:HitInfo) -> void:
	var boss:=target as Boss
	print("CONTACT ",hit.ability_id," remote ",hit.source is RemotePlayer," damage ",hit.amount," remaining ",boss.stunned_left," knees ",boss.rig.kneel)
	if hit.ability_id==&"press_gang" and hit.amount>0 and boss.stunned_left>0 and boss.rig.kneel==1:
		if hit.source: hits[hit.source.get_instance_id()]=true

extends Node
## Test the trial via the same Game.change_level as the Yard. No network hooks.
const TRIAL:="res://scenes/salt_court_trial.tscn"
const Boss=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
var entered:=false
var age:=0.0
var time:=0.0
var last:=""
var max_phase:=0.0
var local_hit:=0
var wave:=0
var prepared:=false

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
	if not entered and scene.scene_file_path==Game.TRAINING_YARD and Net.roster.size()==2:
		if Net.is_host():
			if Net._peers_here(Net.visit()).size()!=1: return
			Game.change_level(TRIAL,0,&"party_sluice")
		entered=true
		return
	if scene.scene_file_path!=TRIAL or not scene.room.trial: return
	var boss:=scene.room.boss as Boss
	var me:Player=scene.player
	if not prepared:
		if Net._peers_here(Net.visit()).size()!=1: return
		prepared=true
		me.damaged.connect(_hurt)
		if Net.is_host():
			boss.engage()
			boss.set_process(false)
			boss.cancel_cast()
		else:
			me.global_position=Vector3(8.45,2.62,-9)
	time+=dt
	if Net.is_host() and ((wave==0 and time>=2) or (wave==1 and time>=7)):
		me.global_position=Vector3(10,2.62,-9)
		me.velocity=Vector3.ZERO
		me.external_velocity=Vector3.ZERO
		boss.global_position=Vector3(0,0,-9)
		boss.sweep_next=wave==1
		boss._sluice_key(me)
		print("HOST attack ",wave," target ",boss.committed," party ",boss.party().size())
		wave+=1
	var state:="%s/%s/%s"%[boss.rig.held,boss.rig.gallery,boss.rig.lateral]
	if state!=last:
		print("VIEW ",time," ",state," progress ",boss.rig.progress," local ",me.global_position)
		last=state
	max_phase=maxf(max_phase,boss.rig.progress)
	if time> (15.0 if Net.is_host() else 13.0):
		print("OBSERVED ",Net.is_host()," max_phase ",max_phase," damage events ",local_hit)
		get_tree().quit(0 if max_phase>.9 else 3)

func _hurt(amount:float) -> void:
	local_hit+=1
	print("HURT ",time," ",amount)

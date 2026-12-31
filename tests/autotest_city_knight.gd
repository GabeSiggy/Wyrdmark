extends Node
## Solo campaign recording driver. Use a disposable profile. See specs/lockkeeper/knight-city.md.
## The optional admin door command is logged. No boss health or room geometry edits.
const Bot=preload("res://tests/class_bot.gd")
var p:Player
var run:SaltCourtRun
var map:WalkMap
var ticks:=0
var route:=PackedVector3Array()
var index:=0
var old_goal:=Vector3.INF
var moving:=false
var pressed:=false
var safe:=false
var target:EnemyBase
# Shingle landmarks on the lower floor from prototypes/saltgrave_layouts/layout.gd.
var via:Array[Vector3]=[
	Vector3(7,-23.5,84), Vector3(-7,-23.5,84), Vector3(-7,-23.5,35),
	Vector3(56,-23.5,35), Vector3(56,-23.5,-21), Vector3(161,-23.5,-21)]
var recent:=Vector3.INF
var chapter:=""
var args:=OS.get_cmdline_user_args()
var lower:=args.has("--lower-drain")
var doors:=0
var marks:={}
var clip:=""
var frames:=0

func mark(name_id:String)->void:
	if marks.has(name_id) or (chapter!="" and name_id!=chapter):return
	marks[name_id]=ticks
	print("MARK ",name_id," tick ",ticks," pos ",p.global_position," FOV ",p.camera.fov)
	if chapter!="" and args.has("--tour-film"):
		# Reduce distant geometry for software-rendered chapter samples only.
		p.camera.far=58.0
	clip=name_id
	frames=0

func _process(_delta:float)->void:
	if clip=="" or not "--tour-film" in args:return
	if frames>=60:
		clip=""
		return
	RenderingServer.force_draw(false,1.0/15.0)
	var image:=get_viewport().get_texture().get_image()
	if image==null or image.save_jpg("/tmp/footage/%s-%04d.jpg"%[clip,frames],.94)!=OK:
		push_error("Capture failed")
		get_tree().quit(4)
	frames+=1

func _ready()->void:
	seed(91027)
	begin.call_deferred()

func begin()->void:
	await get_tree().create_timer(.6).timeout
	run=get_tree().current_scene.run
	p=Net.local_player()
	for arg in args:
		if arg.begins_with("--chapter="):
			chapter=arg.trim_prefix("--chapter=")
	if lower and (not args.has("--start=shingle") or args.has("--doors") or args.has("--tour-rescue") or chapter!=""):
		push_error("Use --lower-drain with --start=shingle and no door shortcuts")
		get_tree().quit(1)
		return
	if chapter!="" and (not args.has("--doors") or not SaltCourtRun.ORDER.has(StringName(chapter))):
		push_error("Use --doors and a valid chapter")
		get_tree().quit(1)
		return
	if not p.first_person or p.class_id!=&"barrow_knight" or Net.is_client() or Net.is_host():
		push_error("Use solo first-person Barrow Knight")
		get_tree().quit(1)
		return
	map=WalkMap.of(p)
	safe="--tour-safe" in OS.get_cmdline_user_args()
	Game.debug_god_mode=safe
	if "--tour-boost" in OS.get_cmdline_user_args():Game.cycle_debug_damage()
	print("START ",p.class_id," fp ",p.first_person," seed ",Game.level_seed," multiplier ",Game.debug_damage_multiplier," protected ",safe," pos ",p.global_position)
	for id in SaltCourtRun.ORDER:
		print("GOAL ",id," door ",run.entries[id]," boss ",run.by_id[id].arena_center," path ",map.path(p.global_position,run.entries[id]).size())
	for id in SaltCourtRun.ORDER:
		if chapter!="" and str(id)!=chapter:continue
		var b:=run.by_id[id]
		print("NEXT ",id," ",ticks)
		var at_door:=false
		var start:=ticks
		var anchor:=p.global_position
		var last:=ticks
		var jumped:=false
		target=null
		old_goal=Vector3.INF
		if "--doors" in args:
			run.go_to_boss(b)
			jumped=true
			doors+=1
			print("DOOR ",id," ",ticks)
			await get_tree().create_timer(.6).timeout
		while not b.is_dead and ticks-start<43200:
			if chapter!="" and marks.has(chapter) and ticks-int(marks[chapter])>=252:
				print("EXCERPT ",chapter," tick ",ticks," frames ",frames)
				get_tree().quit(0 if frames==60 or not args.has("--tour-film") else 5)
				return
			if p.is_dead:
				print("DEATH ",id," ",ticks," ",p.global_position)
				get_tree().quit(2)
				return
			if ticks==24 and not "--doors" in args:mark("shore")
			if id==&"senan" and p.global_position.z<150 and p.global_position.z>144:mark("cove")
			if id==&"morrigh" and ticks-start==120:mark("drains")
			if id==&"hrafnkel" and b.is_engaged and b.health<.08*b.max_health:mark("finale")
			if b.is_engaged and b.fight_time()>.9:mark(str(id))
			if ticks-last>=240:
				var stalled:=not is_instance_valid(target) and p.global_position.distance_to(anchor)<.5
				if not jumped and not b.is_engaged and (stalled or ticks-start>12600) and "--tour-rescue" in args:
					print("BLOCKED ",id," tick ",ticks," at ",p.global_position," velocity ",p.velocity," yaw ",p.camera_yaw)
					mark("threshold_"+str(id))
				anchor=p.global_position
				last=ticks
			if marks.has("threshold_"+str(id)) and not jumped and ticks-int(marks["threshold_"+str(id)])>260:
				print("DOOR ",id," ",ticks)
				motion(false)
				button(false)
				run.go_to_boss(b)
				doors+=1
				jumped=true
				old_goal=Vector3.INF
				await get_tree().create_timer(.6).timeout
			if ticks%12==0:
				target=pick(b)
			if not at_door and p.global_position.distance_to(run.entries[id])<3: at_door=true
			var goal:Vector3=b.arena_center if at_door else run.entries[id]
			if lower and id==&"senan" and not at_door and not via.is_empty():
				if p.global_position.distance_to(via[0])<2.75:
					print("VIA ",via.pop_front()," tick ",ticks)
					if via.size()==1:mark("long_drain")
				if not via.is_empty():goal=via[0]
			if lower and ticks%90==0:
				if moving and p.global_position.distance_to(recent)<.38 and not b.is_engaged:
					print("JUMP ",ticks," ",p.global_position)
					Input.action_press(&"jump")
				recent=p.global_position
			if lower and ticks%90==7:Input.action_release(&"jump")
			if is_instance_valid(target) and not target.is_dead:
				goal=target.global_position
				var dist:=goal.distance_to(p.global_position)
				if dist<5.0 and p.targeting.can_see(target):
					motion(false)
					look(target.center())
					button(true)
					if ticks%6==0:
						p.targeting.set_target(target)
						Bot._knight(p,p.combat,target,true)
				else:
					button(false)
					drive(goal)
			else:
				button(false)
				drive(goal)
			if ticks%300==0:print("WALK ",ticks," ",id," p ",p.global_position," hp ",int(p.health)," route ",index,"/",route.size()," dest ",goal," enemy ",target.display_name if is_instance_valid(target) else "-"," boss ",int(b.health))
			await get_tree().physics_frame
			ticks+=1
		print("BOSS ",id," killed ",b.is_dead," tick ",ticks," hp ",p.health)
		if not b.is_dead:
			get_tree().quit(3)
			return
		button(false)
		motion(false)
	if chapter!="":
		print("DONE chapter ",chapter," tick ",ticks)
		get_tree().quit(0 if marks.has(chapter) else 5)
		return
	if lower:Input.action_release(&"jump")
	print("DONE seven ",ticks," flood ",run.flooded," door assists ",doors)
	await get_tree().create_timer(4.1).timeout
	get_tree().quit()

func pick(b:BossBase)->EnemyBase:
	var best:EnemyBase
	var distance:=INF
	for e:EnemyBase in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(e) or e.is_dead or not e.can_tab_to(): continue
		var d:=p.global_position.distance_to(e.global_position)
		if e.is_boss:
			if e!=b and not e.is_engaged:continue
			if not e.is_engaged and d>14:continue
		elif not e.in_combat and not (e is Singer and b.is_engaged) and d>7:continue
		if d>38 or absf(e.global_position.y-p.global_position.y)>8:continue
		if d<distance:
			distance=d
			best=e
	return best

func motion(on:bool)->void:
	if moving==on:return
	moving=on
	if on:Input.action_press(&"move_forward")
	else:Input.action_release(&"move_forward")

func button(on:bool)->void:
	if pressed==on:return
	pressed=on
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=on
	click.position=get_viewport().get_visible_rect().size*.5
	click.global_position=click.position
	Input.parse_input_event(click)

func look(at:Vector3)->void:
	var d:=at-p.camera.global_position
	p.camera_yaw=lerp_angle(p.camera_yaw,atan2(-d.x,-d.z),.25)
	p.camera_pitch=lerpf(p.camera_pitch,clampf(atan2(d.y,d.slide(Vector3.UP).length()),-.6,.56),.13)

func drive(goal:Vector3)->void:
	if p.global_position.z < -59 and p.global_position.z > -72 and absf(p.global_position.x)<7 and goal.z < -74 and goal.y > -6:
		var side:=Vector3(4.8,p.global_position.y,-71 if p.global_position.x>3.6 else -62)
		look(side+Vector3.UP*1.55)
		motion(true)
		return
	if old_goal.distance_to(goal)>1.5 or ticks%90==0:
		old_goal=goal
		route=map.path(p.global_position,goal)
		index=1
	while index<route.size() and p.global_position.distance_to(route[index])<.7:index+=1
	var aim:=route[index] if index<route.size() else goal
	look(aim+Vector3.UP*1.55)
	motion(true)

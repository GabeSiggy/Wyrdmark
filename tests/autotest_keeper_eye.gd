extends Node
## LK11. Observer for the unchanged LK9 scene. Use normal 60 Hz physics.
const Boss = preload("res://scripts/bosses/salt_court/lockkeeper.gd")
const SEED := 91027
var p: Player
var b: Boss
var proxy: Camera3D
var mode := "third"
var origin := 0
var hit := -1
var mark := ""
var hazard:=false
var bites:=0
var cue := -1

func _ready() -> void:
	seed(SEED)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="): mode = arg.trim_prefix("--view=")
	run.call_deferred()

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func damage(_amount: float) -> void:
	if hazard:
		bites+=1
	elif hit < 0: hit = Engine.get_physics_frames()-origin

func sound(node: Node) -> void:
	if node is AudioStreamPlayer3D and node.stream and node.stream.resource_path.ends_with("boss_windup.wav"):
		cue = Engine.get_physics_frames()-origin

func run() -> void:
	await ticks(30)
	var scene:=get_tree().current_scene
	p = scene.player
	b = scene.room.boss
	if not b.is_engaged or Engine.physics_ticks_per_second != 60:
		get_tree().quit(2)
		return
	p.damaged.connect(damage)
	get_tree().node_added.connect(sound)
	if mode=="live":
		await observe_live()
		return
	b.set_process(false)
	b.cancel_cast()
	if mode in ["fp1","fp1pitch"]:
		if p.get("first_person")!=true or not p.camera.current or p.get("eye_weapon")==null:
			push_error("FP1 build and --first-person required")
			get_tree().quit(3)
			return
	elif mode!="third":
		proxy=Camera3D.new()
		proxy.fov=70
		p.add_child(proxy)
		proxy.position=Vector3.UP*1.65
		p.model.hide()
		proxy.make_current()
	# Place each take independently. The player's own body and spring are live.
	await take("slam",Vector3(10,2.6,-9),false)
	await take("slice",Vector3(10,2.6,-9),true)
	await take("rail",Vector3(8.2,2.6,-9),false)
	await take("floor3",Vector3(0,0,-5.9),false)
	await take("floor8",Vector3(0,0,-1),false)
	# Visual obstruction only. Real peer observation is in keeper_peers.
	var ally:=ClassModel.new().build(&"stormcaller",Game.class_look(&"stormcaller"))
	scene.add_child(ally)
	ally.global_position=Vector3(8.45,2.6,-9)
	ally.rotation.y=PI*.5
	await take("cross",Vector3(10,2.6,-9),false,114)
	await take("retreat",Vector3(10,2.6,-9),true,137)
	get_tree().quit()

func take(label:String, at:Vector3, lateral:bool, walk_at:=-1) -> void:
	mark=label
	seed(SEED)
	p.global_position=at+Vector3.UP*.02
	p.health=p.max_health
	p.external_velocity=Vector3.ZERO
	p._air_lock=Vector3.ZERO
	p.velocity=Vector3.ZERO
	p.camera_yaw=PI*.5 if at.x>0 else 0.0
	p.camera_pitch=0 if mode!="third" else .045
	p.framing.settling_pitch=false
	await ticks(30)
	# Reset the starting mark between takes after free AI footwork. Never move it during a strike.
	b.global_position=Vector3(0,-.000521,-9)
	b.velocity=Vector3.ZERO
	b.external_velocity=Vector3.ZERO
	var camera:=get_viewport().get_camera_3d()
	print("START ",mark," tick ",Engine.get_physics_frames()," pos ",p.global_position," boss ",b.global_position," view ",mode," fov ",camera.fov," camera ",camera.global_position," floor ",p.is_on_floor())
	hit=-1
	cue=-1
	origin=Engine.get_physics_frames()
	b.sweep_next=lateral
	b._sluice_key(p)
	var release:=-1
	var finish:=-1
	var rest:=-1
	var first:=-1
	var old_pose:=b.rig.trunk.transform
	var action:=&"move_back" if lateral else &"move_left"
	bites=0
	b._air_tick=0
	for h in b.halves: h.air=b.f("air_safe_seconds")
	for i in 258:
		if walk_at>=0:
			if i==walk_at: Input.action_press(action)
			if i==walk_at+24: Input.action_release(action)
			if b.elapsed>=0:
				hazard=true
				b._tick_air(1./60.)
				b._tick_water(1./60.)
				hazard=false
		if mode in ["pitch","fp1pitch"] and i>=12 and i<42:
			var event:=InputEventMouseMotion.new()
			event.relative=Vector2(0,-.01/Settings.mouse_turn_per_pixel())
			p._pitch_by_mouse(event)
		if proxy: proxy.rotation.x=p.camera_pitch
		await get_tree().physics_frame
		if first<0 and not b.rig.trunk.transform.is_equal_approx(old_pose): first=i
		if release<0 and b.rig.progress>=(b.rig.DRAW if b.rig.gallery else .76): release=i
		if finish<0 and b.elapsed<0: finish=i
		if finish>=0 and rest<0 and b.rig.recovery<=0: rest=i
	print("CLOCK ",mark," pose ",first," sound_node ",cue," release ",release," hit ",hit," end ",finish," rest ",rest," blocked ",b.blocked," contact ",b.contact," pitch ",p.camera_pitch," air ",bites," endpos ",p.global_position)

# Untouched AI. Observe from the real third-person spawn without steering.
func observe_live() -> void:
	var old:=""
	var actions:=0
	var held:=false
	for i in 2100:
		var state:="%s/%s/%s/%s"%[b.cast_name,b.rig.held,b.rig.lateral,b.rig.recovery>0]
		if old!=state:
			print("LIVE ",Engine.get_physics_frames()," ",state," range ",b._flat(p.global_position,b.global_position)," hp ",p.health," key ",b.rig.progress," fov ",p.camera.fov)
			if b.rig.held and not held: actions+=1
			held=b.rig.held
			old=state
		if b.rig.lateral and b.rig.progress>=1.0 and not b.rig.held:
			await ticks(78)
			break
		await get_tree().physics_frame
	print("LIVE done ",actions," casts at ",Engine.get_physics_frames())
	get_tree().quit()

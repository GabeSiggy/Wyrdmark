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
var cue := -1

func _ready() -> void:
	seed(SEED)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="): mode = arg.trim_prefix("--view=")
	run.call_deferred()

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func damage(_amount: float) -> void:
	if hit < 0: hit = Engine.get_physics_frames()-origin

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
	b.set_process(false)
	b.cancel_cast()
	if mode!="third":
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
	get_tree().quit()

func take(label:String, at:Vector3, lateral:bool) -> void:
	mark=label
	seed(SEED)
	p.global_position=at+Vector3.UP*.02
	p.health=p.max_health
	p.external_velocity=Vector3.ZERO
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
	for i in 258:
		if mode=="pitch" and i>=12 and i<42:
			var event:=InputEventMouseMotion.new()
			event.relative=Vector2(0,-.01/Settings.mouse_turn_per_pixel())
			p._pitch_by_mouse(event)
		if proxy: proxy.rotation.x=p.camera_pitch
		await get_tree().physics_frame
		if first<0 and not b.rig.trunk.transform.is_equal_approx(old_pose): first=i
		if release<0 and b.rig.progress>=(b.rig.DRAW if b.rig.gallery else .76): release=i
		if finish<0 and b.elapsed<0: finish=i
		if finish>=0 and rest<0 and b.rig.recovery<=0: rest=i
	print("CLOCK ",mark," pose ",first," sound_node ",cue," release ",release," hit ",hit," end ",finish," rest ",rest," blocked ",b.blocked," contact ",b.contact," pitch ",p.camera_pitch)

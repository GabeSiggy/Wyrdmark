extends Node
## One staged start per take, then actual Knight movement and first-person look.
const TAKES := {
	"market":[-77.,98.,1.,1.],
	"shelter":[-67.,98.,1.,-1.],
	"ferry":[-64.,98.,1.,1.],
	"vigil":[-57.,98.,1.,-1.],
	"archive":[-106.,-56.,1.,-1.],
	"return":[-43.,98.,-1.,-1.],
}
var args:=OS.get_cmdline_user_args()
var p:Player

func _ready()->void:
	seed(91027)
	begin.call_deferred()

func begin()->void:
	await get_tree().create_timer(.7).timeout
	var city:=get_tree().current_scene
	p=Net.local_player()
	var street:=city.get_node_or_null("StreetLife")
	if not street or street.errors or street.placed!=84 or not p.first_person or p.class_id!=&"barrow_knight" or Net.is_client() or Net.is_host():
		get_tree().quit(2)
		return
	city.hud.visible=false
	Game.debug_god_mode=true
	# A patrol can pull the Knight out of the shot. Leave the campaign and its collisions alone.
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.process_mode=Node.PROCESS_MODE_DISABLED
		if enemy is Node3D:enemy.hide()
	if args.has("--explore-streets"):
		p.global_position=Vector3(-77,-13.93,98)
		p.camera_yaw=-PI*.5
		p.camera_pitch=-.12
		return
	var choice:=""
	for arg:String in args:
		if arg.begins_with("--take="):choice=arg.trim_prefix("--take=")
	if args.has("--street-film") and not choice in TAKES:
		get_tree().quit(3)
		return
	for key:String in TAKES:
		if choice!="" and key!=choice:continue
		if not await walk(key):
			get_tree().quit(4)
			return
	print("STREET PASS")
	get_tree().quit()

func walk(key:String)->bool:
	var a:Array=TAKES[key]
	var start:=Vector3(a[0],-13.93,a[1])
	var east:=float(a[2])
	var look:=float(a[3])
	var straight:=-PI*.5*east
	p.global_position=start
	p.velocity=Vector3.ZERO
	p.camera_yaw=straight
	p.camera_pitch=-.09
	await get_tree().create_timer(.4).timeout
	print("TAKE ",key," seed ",Game.level_seed," fov ",p.camera.fov," start ",p.global_position)
	for i in 75:
		if i==0:Input.action_press(&"move_forward")
		if i==17:Input.action_release(&"move_forward")
		if i==61:Input.action_press(&"move_forward")
		var turn:=smoothstep(15.,37.,i)*(1.-smoothstep(48.,62.,i))
		p.camera_yaw=straight+east*look*(1.03 if key in ["ferry","vigil","shelter"] else 1.39)*turn
		p.camera_pitch=-.09-turn*(.31 if key in ["ferry","vigil","archive","return"] else .13)
		await get_tree().process_frame
		if absf(p.global_position.y+14.)>.28 or absf(p.global_position.z-start.z)>.5:
			printerr("Walk left lane ",key," ",i," ",p.global_position)
			return false
		if i%15==0:print("STEP ",i," ",p.global_position," ",p.camera.global_position," yaw ",p.camera_yaw)
		if args.has("--street-film"):
			RenderingServer.force_draw(false,1./15.)
			var img:=get_viewport().get_texture().get_image()
			if img==null or img.save_jpg("/tmp/footage/%s-%04d.jpg"%[key,i],.95)!=OK:return false
	Input.action_release(&"move_forward")
	print("END ",key," ",p.global_position)
	return (p.global_position.x-start.x)*east>12.

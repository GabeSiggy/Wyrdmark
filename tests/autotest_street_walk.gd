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
	var choice:=""
	for arg:String in args:
		if arg.begins_with("--take="):choice=arg.trim_prefix("--take=")
	if choice!="" and not choice in TAKES:
		get_tree().quit(3)
		return
	if street.upper.rain!=4 or street.upper.lines!=2 or street.upper.wall_ids.size()!=13 or street.upper.paving_ids.size()!=10:
		get_tree().quit(6)
		return
	if not check_clearance(street):
		get_tree().quit(5)
		return
	if args.has("--explore-streets"):
		var start:Array=TAKES["market" if choice=="" else choice]
		p.global_position=Vector3(start[0],-13.93,start[1])
		p.camera_yaw=-PI*.5*float(start[2])
		p.camera_pitch=-.12
		print("EXPLORE ",p.global_position)
		return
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
		var target:float={"market":.38,"ferry":.50,"shelter":.22,"vigil":-.60,"archive":.52,"return":.42}[key]
		p.camera_pitch=lerpf(.14 if key!="vigil" else -.23,target,turn)
		if key=="market":
			p.camera_yaw=straight+1.02*turn
			p.camera_pitch=lerpf(.22,-.27,smoothstep(32.,53.,i))*turn+.16*(1.-turn)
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

## Check only new decorations. Existing street architecture belongs to the campaign.
func check_clearance(street:Node)->bool:
	var boxes:Array[AABB]=[]
	var half_width:=INF
	var space:=p.get_world_3d().direct_space_state
	var supported:=0
	for front in street.get_children():
		var mid:float=98. if front.position.z>0 else -56.
		for prop in front.get_children():
			if not prop is MeshInstance3D:continue
			var b:AABB=prop.global_transform*prop.get_aabb()
			half_width=minf(half_width,maxf(b.position.z-mid,mid-b.end.z))
			for old in boxes:
				if old.intersects(b):
					printerr("Overlapping street prop ",prop.name," ",b)
					return false
			boxes.append(b)
			if absf(b.position.y+14.)<.001:
				var c:=b.get_center()
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(c+Vector3.UP*.29,c-Vector3.UP*1.6,1))
				if hit.is_empty() or absf(hit.position.y+14.)>.04:
					printerr("Unsupported street prop ",prop.name," ",c)
					return false
				supported+=1
	print("CLEAR ",half_width*2.," m, floor checks ",supported)
	return boxes.size()==84 and supported==52 and half_width>=1.5

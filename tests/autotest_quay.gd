extends Node
## Matched views, a one-minute eye-height camera walk and a hardware pass.
const VIEWS := [
	[Vector3(0,1.68,208),Vector3(5,2.0,193)],
	[Vector3(7,-21.82,143),Vector3(7,-21.5,113)],
	[Vector3(-6,-21.82,85),Vector3(-15,-24,65)],
	[Vector3(13,-21.82,35),Vector3(37,-21.3,35)],
	[Vector3(125,-21.82,-21),Vector3(151,-21.4,-21)]]
var out := "/tmp/quay"
var args := OS.get_cmdline_user_args()
var cam := Camera3D.new()
var fast := "--preview" in args

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	for a in args:
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(0.5).timeout
	var city := get_tree().current_scene
	city.hud.hide()
	city.player.hide()
	city.player.process_mode = Node.PROCESS_MODE_DISABLED
	for foe in get_tree().get_nodes_in_group(&"enemies"):
		foe.set_physics_process(false)
		foe.set_process(false)
	city.add_child(cam)
	cam.fov = 76
	cam.far = 76 if fast else 600
	cam.make_current()
	if fast:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().positional_shadow_atlas_size = 0
		for light in city.find_children("*","Light3D",true,false):
			light.shadow_enabled = false
	if "--film" in args:
		await film(city.routes[0]["points"])
	else:
		await stills()
	get_tree().quit()


func stills() -> void:
	var bench := "--bench" in args
	print("GPU ",RenderingServer.get_video_adapter_name()," ",get_window().size)
	for i in VIEWS.size():
		cam.look_at_from_position(VIEWS[i][0],VIEWS[i][1])
		for j in 5:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for j in (100 if bench else 4):
			await RenderingServer.frame_post_draw
		var then := Time.get_ticks_usec()
		var n := 300 if bench else 1
		var draws := 0
		var triangles := 0
		for j in n:
			await RenderingServer.frame_post_draw
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			triangles += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var elapsed := Time.get_ticks_usec()-then
		print("QUAY ",i+1," draws ",draws/n," primitives ",triangles/n," fps ",1e6*n/elapsed if bench else 0)
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [out,i+1])
		RenderingServer.render_loop_enabled = false


func film(points: Array[Vector3]) -> void:
	var path := Curve3D.new()
	for i in points.size():
		# The ramp starts three metres beyond the navigation turn.
		if i == 2:
			path.add_point(Vector3(7,0,202))
		path.add_point(points[i])
	var length := path.get_baked_length()
	var frames := 600
	if fast:
		get_window().size = Vector2i(960,540)
		get_viewport().scaling_3d_scale = 0.84
		cam.far = 60
	RenderingServer.render_loop_enabled = true
	for i in frames:
		var d := length * float(i) / frames
		var pos := path.sample_baked(d)
		var eye := pos + Vector3.UP*(1.68+0.025*sin(d*3.5))
		var lead := path.sample_baked(minf(d+6.0,length))-path.sample_baked(maxf(0,d-1.0))
		if d > length-6.0:
			lead = Vector3.RIGHT*6
		# Glance towards the salvaged hull without leaving the causeway.
		if pos.z > 55 and pos.z < 83 and pos.x < -4:
			lead.x -= 5.8*sin(PI*(pos.z-55)/28)
		cam.look_at_from_position(eye,eye+lead.normalized()*6.0-Vector3.UP*0.32)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [out,i],0.95)
		if i%60 == 0:
			print("WALK ",i," ",pos)

extends Node3D
## Fixed composition, same two sockets and meshes as the playable Captain.
const Kit := preload("res://scripts/player/relic_armory.gd")
const Arm := preload("res://scripts/player/view_arm.gd")
const LIGHTS := ["Low sun", "Overcast", "Fire", "Wisp"]
var lens := Camera3D.new()
var sun := DirectionalLight3D.new()
var local := OmniLight3D.new()
var preset := 0

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Lighting comparison requires a rendering window")
		get_tree().quit(1)
		return
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	add_child(lens)
	lens.fov = 42
	lens.environment = Environment.new()
	var env := lens.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("151e25")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("768fa7")
	sky.sky_horizon_color = Color("ddd9c8")
	sky.ground_bottom_color = Color("1c1b1c")
	sky.ground_horizon_color = Color("695c50")
	env.sky.sky_material = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = .055
	env.ssao_intensity = 2.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 2.2
	local.shadow_enabled = true
	add_child(sun)
	add_child(local)
	local.omni_range = 1.0
	for left in [false,true]:
		var grip := Node3D.new()
		add_child(grip)
		grip.position = Vector3(-.31,-.095,-.74) if left else Vector3(.23,-.102,-.74)
		grip.basis = Basis.from_euler(Vector3(.26,-.94,.09))*Basis.from_scale(Vector3(-1,1,1)) if left else Basis.from_euler(Vector3(-.45,.2,.51))
		var hand := Arm.new()
		hand.style = &"wreck_captain"
		grip.add_child(hand)
		var part := MeshInstance3D.new()
		part.mesh = Kit.new().forge(Kit.BOSS_IDS[&"senan"],left)
		grip.add_child(part)
		hand.equip(part)
		for piece in hand.find_children("*","MeshInstance3D",true,false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var inv := grip.transform.affine_inverse()
		var side := -1 if left else 1
		hand.solve(inv*Vector3(.52*side,-.47,-.24),inv*Vector3(.51*side,-.45,0))
	_set_light(0)
	if "--plates" in OS.get_cmdline_user_args():
		for i in 4:
			_set_light(i)
			var samples := []
			for frame in 52:
				await RenderingServer.frame_post_draw
				if frame>=20:
					samples.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			samples.sort()
			print("median GPU ms ",samples[16]," draws ",get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if get_viewport().get_texture().get_image().save_png("res://.godot/captain-%d.png"%i)!=OK:
				get_tree().quit(1)
				return
		get_tree().quit()

func _set_light(which: int) -> void:
	preset = posmod(which,4)
	var env := lens.environment
	env.ambient_light_color = Color("b3c9eb")
	env.ambient_light_energy = [.41,.94,.13,.15][preset]
	env.background_energy_multiplier = [1.0,1.1,.21,.24][preset]
	sun.rotation_degrees = Vector3(-22,-56,0)
	sun.light_color = Color("ffce8b")
	sun.light_energy = 1.95 if preset==0 else 0.0
	local.visible = preset>=2
	local.light_color = Color("ff872b") if preset==2 else Color("72ffd5")
	local.position = Vector3(.46,-.24,-.39) if preset==2 else Vector3(-.39,.21,-.44)
	local.light_energy = .65
	print(LIGHTS[preset])

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			_set_light(preset+(1 if event.keycode==KEY_RIGHT else -1))
		elif event.keycode==KEY_ESCAPE:
			get_tree().quit()

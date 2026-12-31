extends Node3D
## Reproducible Godot plates using the exact meshes equipped in first person.
const Vault := preload("res://scripts/player/relic_armory.gd")
var pieces: Array[MeshInstance3D] = []
var labels: Array[Label] = []
var title: Label
var index := 0
var spin := false
var failures := 0


func _label(y: int, size: int, ink: Color, x := 0, width := 1600) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(x,y)
	label.size.x = width
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",ink)
	add_child(label)
	return label


func _light(degrees: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = degrees
	light.light_color = tint
	light.light_energy = energy
	add_child(light)


func _ready() -> void:
	get_tree().root.content_scale_factor = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 3.28
	lens.position.z = 5
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("101522")
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("b7c6e3")
	lens.environment.ambient_light_energy = 0.64
	lens.environment.glow_enabled = true
	add_child(lens)
	lens.make_current()
	_light(Vector3(-38,-35,0),Color("ffe5b5"),2.1)
	_light(Vector3(17,62,0),Color("aaccee"),1.2)
	_light(Vector3(-30,155,0),Color("b9e4ff"),3.1)
	title = _label(27,34,Color("e3c68b"))
	_label(852,15,Color("94a2b7"),0).text = "W Y R D M A R K       /       R E L I C   A R M O R Y"
	for j in 5:
		var piece := MeshInstance3D.new()
		add_child(piece)
		pieces.append(piece)
		labels.append(_label(770,22,Color("efdfbb"),j*304+40,304))
		_label(806,14,Color("9db0c6"),j*304+40,304).text = ["GREATSWORD","AXE","HAMMER","POLEARM","STAFF"][j]
	var args := OS.get_cmdline_user_args()
	if "--relic-plates" in args or DisplayServer.get_name()=="headless":
		for i in 3:
			_display(i)
			if DisplayServer.get_name()!="headless":
				for j in 10:
					await RenderingServer.frame_post_draw
				var path := "res://.godot/relic-%d.png" % i
				if get_viewport().get_texture().get_image().save_png(path)!=OK:
					failures += 1
		print("RELICS 15   failures ",failures)
		get_tree().quit(1 if failures else 0)
	else:
		_display(0)
		_label(79,16,Color("adbacc")).text = "Left / Right   change court       Space   rotate       Esc   return"


func _display(which: int) -> void:
	index = posmod(which,3)
	title.text = "%02d   /   %s" % [index+1,Vault.SETS[index].to_upper()]
	for j in 5:
		var id := index*5+j
		var piece := pieces[j]
		var mesh := Vault.new().forge(id)
		piece.mesh = mesh
		var bounds := mesh.get_aabb()
		var center := bounds.get_center()
		var triangles := 0
		for k in mesh.get_surface_count():
			triangles += mesh.surface_get_array_len(k)/3
		print(id+1," ",mesh.resource_name,"  triangles ",triangles," size ",bounds.size)
		if not bounds.is_finite() or bounds.size.y<1.3 or bounds.size.z<0.04 or triangles<500:
			failures += 1
		piece.rotation_degrees = Vector3(-6,-16,0)
		piece.scale = Vector3.ONE*minf(2.32/bounds.size.y,1.04/bounds.size.x)
		piece.position = Vector3((j-2)*1.108,0.04,0)-piece.basis*center
		labels[j].text = "%02d   %s" % [id+1,mesh.resource_name]


func _process(delta: float) -> void:
	if spin:
		for piece in pieces:
			var at := piece.to_global(piece.mesh.get_aabb().get_center())
			piece.rotate_y(delta*0.75)
			piece.global_position += at-piece.to_global(piece.mesh.get_aabb().get_center())


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_SPACE: spin = not spin
			KEY_LEFT: _display(index-1)
			KEY_RIGHT: _display(index+1)

extends Node3D
## Reproducible Godot plates using the exact meshes equipped in first person.
const Vault := preload("res://scripts/player/relic_armory.gd")
const Basics := preload("res://scripts/player/armory.gd")
const STUDIES := [["sword","axe","hammer","glaive"],["moon","thorn"],["staff","crook","rapier","pistol"]]
var pieces: Array[MeshInstance3D] = []
var labels: Array[Label] = []
var kinds: Array[Label] = []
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
		kinds.append(_label(806,14,Color("9db0c6"),j*304+40,304))
	var args := OS.get_cmdline_user_args()
	if "--relic-plates" in args or DisplayServer.get_name()=="headless":
		if DisplayServer.get_name()!="headless":
			await get_tree().process_frame
			get_tree().root.content_scale_factor = 1.0
		var pages := range(7,10) if "--legends-only" in args else range(10+STUDIES.size())
		for i in pages:
			_display(i)
			if DisplayServer.get_name()!="headless":
				for view in (2 if "--both-sides" in args else 1):
					if view==1: _turn(PI)
					for j in 10:
						await RenderingServer.frame_post_draw
					var path := "res://.godot/relic-%s%d.png" % ["back-" if view else "",i]
					if get_viewport().get_texture().get_image().save_png(path)!=OK:
						failures += 1
		print("RELICS ",Vault.NAMES.size(),"   pages ",pages.size(),"   failures ",failures)
		get_tree().quit(1 if failures else 0)
	else:
		_display(0)
		_label(79,16,Color("adbacc")).text = "Left / Right   change court       Space   rotate       Esc   return"


func _display(which: int) -> void:
	index = posmod(which,(10+STUDIES.size()))
	if index>=10:
		_studies(index-10)
		return
	if index>=7:
		_legends(index-7)
		return
	var page := index-3
	title.text = "%02d   /   %s" % [index+1,Vault.SETS[index].to_upper() if page<0 else ["WRECK CAPTAIN","MATCHING FLINTLOCKS","OGHAM SEER","WISPMIRE   /   OLD LANTHORN"][page]]
	var count := 1 if page==3 else (5 if page<0 else 3)
	for j in 5:
		var piece := pieces[j]
		piece.visible = j<count
		labels[j].visible = piece.visible
		kinds[j].visible = piece.visible
		if not piece.visible:
			continue
		var id := index*5+j if page<0 else (18 if page==2 else 15)+j
		if page==3:
			id = Vault.LANTHORN
		var mesh := Vault.new().forge(id,page==1)
		if id==Vault.BOSS_IDS[&"senan"] and Vault.Finish.selected()!=Vault.Finish.Pass.ORIGINAL:
			var slots := []
			for k in mesh.get_surface_count()-1:
				var mat := mesh.surface_get_material(k) as ShaderMaterial
				if mat:
					slots.append(mat.get_shader_parameter("slot"))
			for slot in [Vault.Finish.WRAP,Vault.Finish.CORD,Vault.Finish.ENAMEL,Vault.Finish.BRASS,Vault.Finish.STOCK if page==1 else Vault.Finish.HONED]:
				if slot not in slots:
					push_error("Locksplitter missing material ",slot)
					failures += 1
		piece.mesh = mesh
		var bounds := mesh.get_aabb()
		var center := bounds.get_center()
		var triangles := 0
		for k in mesh.get_surface_count():
			triangles += mesh.surface_get_array_len(k)/3
		print(id+1," ",mesh.resource_name,"  triangles ",triangles," size ",bounds.size)
		if not bounds.is_finite() or bounds.size.y<(0.2 if page==1 else 1.3) or bounds.size.z<0.04 or triangles<500:
			failures += 1
		piece.rotation_degrees = Vector3(-6,-16,0)
		piece.scale = Vector3.ONE*minf(2.32/bounds.size.y,1.04/bounds.size.x)
		if page==1:
			piece.rotation_degrees = Vector3(-18,67,29)
			piece.scale = Vector3.ONE*3.6
		var x := (j-(count-1)*0.5)*(1.108 if count==5 else 1.78)
		piece.position = Vector3(x,0.04,0)-piece.basis*center
		labels[j].position.x = 648+x*900/3.28
		kinds[j].position.x = labels[j].position.x
		kinds[j].text = ["GREATSWORD","AXE","HAMMER","POLEARM","STAFF"][j] if page<0 else ("STORMCALLER  /  SEER" if page==3 else Vault.SETS[j].to_upper())
		labels[j].text = "%s   %s" % [char(65+id) if page<0 else ("7/8" if page==3 else str(id-14)),mesh.resource_name]


func _process(delta: float) -> void:
	if spin:
		_turn(delta*.75)


func _turn(angle: float) -> void:
	for piece in pieces:
		if not piece.visible: continue
		var at := piece.to_global(piece.mesh.get_aabb().get_center())
		piece.rotate_y(angle)
		piece.global_position += at-piece.to_global(piece.mesh.get_aabb().get_center())


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_SPACE: spin = not spin
			KEY_LEFT: _display(index-1)
			KEY_RIGHT: _display(index+1)

func _studies(page: int) -> void:
	var designs: Array = STUDIES[page]
	title.text = "%02d   /   %s"%[page+11,["HEAVY WEAPONS","KNIGHT STUDIES","CASTERS AND CAPTAIN"][page]]
	for j in pieces.size():
		var piece := pieces[j]
		piece.visible = j<designs.size()
		labels[j].visible = piece.visible
		kinds[j].visible = piece.visible
		if not piece.visible: continue
		var id: String = designs[j]
		var kit := Basics.new()
		match id:
			"staff": piece.mesh = kit.staff()
			"crook": piece.mesh = kit.relic(false)
			"rapier": piece.mesh = kit.rapier()
			"pistol": piece.mesh = kit.pistol()
			_: piece.mesh = kit.heavy(id)
		var bounds := piece.mesh.get_aabb()
		if not bounds.is_finite() or bounds.size.y<.2 or bounds.size.z<.01:
			failures += 1
		var x := (j-(designs.size()-1)*.5)*1.39
		piece.rotation_degrees = Vector3(-18,67,29) if id=="pistol" else Vector3(-6,-16,0)
		piece.scale = Vector3.ONE*(3. if id=="pistol" else minf(2.32/bounds.size.y,1.27/bounds.size.x))
		piece.position = Vector3(x,.04,0)-piece.basis*bounds.get_center()
		labels[j].position.x = 648+x*900/3.28
		kinds[j].position.x = labels[j].position.x
		labels[j].text = id.capitalize()
		kinds[j].text = "FIRST PERSON"


func _legends(page: int) -> void:
	var ids: Array = [[22,23,24],[25,26],[27,28,27]][page]
	title.text = "%02d   /   %s"%[page+8,["BONE AND FIRE","TIDE AND CROWN","WRECK CAPTAIN"][page]]
	for j in pieces.size():
		var part := pieces[j]
		part.visible = j<ids.size()
		labels[j].visible = part.visible
		kinds[j].visible = part.visible
		if not part.visible: continue
		var id: int = ids[j]
		var gun := page==2 and j==2
		part.mesh = Vault.new().forge(id,gun)
		var bounds := part.mesh.get_aabb()
		if not bounds.is_finite() or bounds.size.z<.035 or bounds.size.y<(.18 if gun else 1.25):
			failures += 1
		part.rotation_degrees = Vector3(-16,78,34) if gun else Vector3(-5,-14,0)
		part.scale = Vector3.ONE*(4.1 if gun else minf(2.25/bounds.size.y,1.66/bounds.size.x))
		var x := (j-(ids.size()-1)*.5)*1.83
		part.position = Vector3(x,.04,0)-part.basis*bounds.get_center()
		labels[j].position.x = 648+x*900/3.28
		kinds[j].position.x = labels[j].position.x
		labels[j].text = "Ghost Pistol" if gun else Vault.NAMES[id]
		kinds[j].text = "OFFHAND" if gun else ["GREATSWORD","AXE","","GLAIVE","","SABRE"][Vault.family_of(id)]

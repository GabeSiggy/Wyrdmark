extends Node3D
## Slowed isolated review of the same meshes as EyeWeapon. No ability is fired here.
const Accent := preload("res://scripts/player/cast_flourish.gd")
const HEROES := [&"wreck_captain",&"stormcaller",&"ogham_seer",&"barrow_knight"]
var seen := {}
var errors := 0
var layer := CanvasLayer.new()

func _label(words: String, pos: Vector2, width: float, size: int, color: Color) -> void:
	var label := Label.new()
	layer.add_child(label)
	label.text = words
	label.position = pos
	label.size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.6
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("10161d")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(layer)
	var output := "res://.godot/cast-atlas"
	DirAccess.make_dir_recursive_absolute(output)
	var frame := 0
	for hero in HEROES:
		var rig := Node3D.new()
		add_child(rig)
		var path := "res://data/abilities/"+String(hero)
		var effects: Array[Accent] = []
		_label(String(hero).capitalize().to_upper()+"     /     RELEASE STUDY",Vector2(0,26),1920,32,Color("ebc384"))
		for file in DirAccess.get_files_at(path):
			if not file.ends_with(".tres"): continue
			var ability := load(path+"/"+file) as AbilityData
			if not ability or ability.slot_kind=="passive": continue
			if not Accent.PATTERNS.has(ability.id) or seen.has(ability.id):
				errors += 1
				push_error("Missing or duplicate release "+file)
				continue
			seen[ability.id] = true
			var i := effects.size()
			var cols := 4 if hero==&"wreck_captain" else 5
			var cell := Vector2(1920.0/cols,960.0/cols)
			var at := Vector2((i%cols+.5)*cell.x,91+(floori(i/float(cols))+.4)*cell.y)
			var source := OmniLight3D.new()
			source.light_energy = 0
			rig.add_child(source)
			source.position = camera.project_position(at,2)
			var fx := Accent.new()
			rig.add_child(fx)
			fx.start(source,hero,ability.id)
			fx.scale = Vector3.ONE*1.38
			effects.append(fx)
			_label(ability.display_name,at+Vector2(-cell.x*.5,66),cell.x,21,Color("d7dee7"))
		for tick in 90:
			for fx in effects:
				fx.phase = (tick%45)/45.0
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if tick==14:
				for fx in effects:
					if fx.strokes.get_surface_count()==0 or not fx.strokes.get_aabb().has_surface():
						errors += 1
						push_error("Empty release "+String(fx.spell))
			get_viewport().get_texture().get_image().save_jpg(output+"/%04d.jpg"%frame,.96)
			frame += 1
		rig.queue_free()
		for label in layer.get_children(): label.queue_free()
	print("Active spells rendered ",seen.size()," profiles ",Accent.PATTERNS.size())
	get_tree().quit(0 if errors==0 and seen.size()==Accent.PATTERNS.size() else 1)

extends Node3D
## Standalone art tool. The scenery is rebuilt for display, never instantiated as a playable hub.
const Town = preload("res://scripts/levels/runewick.gd")
const Layout = preload("layout.gd")
const GOLD := Color("edc68e")
const TEAL := Color("94e2cd")
const RED := Color("ff967e")
const DIR := "user://creative/"
var forge:=preload("forge.gd").new()
var layout := Layout.new()
var ground:=preload("ground.gd").new()
var land_tools:=preload("landscape.gd").new()
var cam := Camera3D.new()
const Palette = preload("palette.gd")
var category := OptionButton.new()
var groups := {}
var velocity := Vector3.ZERO
var library: Dictionary = {}
var icons: Dictionary = {}
var prototypes: Dictionary = {}
var depot:=Node3D.new()
var catalog := ItemList.new()
var filter := LineEdit.new()
var msg := Label.new()
var info := Label.new()
var status := Label.new()
var ui := CanvasLayer.new()
var studio := preload("studio.gd").new()
var lighting := preload("light_panel.gd").new()
var zones := Node3D.new()
var actors: Array[MeshInstance3D] = []
var ghost: MeshInstance3D
var asset := ""
var moving := -1
var spin := 0.0
var lift := 0.0
var size_factor := 1.0
var assembly:=preload("assembly.gd").new()
var snap := true
var looking := false
var allowed := false
var dirty := false
var last_revision := ""
var folder := DIR
var autosave := DIR+"current.cfg"
var forge_test:="--verify-forge" in OS.get_cmdline_user_args()
const Overlook = preload("overlook.gd")
var overlook: Overlook
const Northeast = preload("glassmere_path.gd")
var northeast: Northeast
const Arrival = preload("arrival.gd")
var study: Arrival
func stop_study() -> void:
	study.restore()
	remove_child(study)
	study.queue_free()
	study = null
	cam.current = true
	ui.visible = restore_ui
	zones.visible = restore_zones

func start_study(index: int) -> void:
	restore_ui = ui.visible
	restore_zones = zones.visible
	ui.hide()
	zones.hide()
	velocity = Vector3.ZERO
	study = preload("arrival.gd").new()
	add_child(study)
	study.begin(index)

var reveal_time := -1.0
var restore_ui := true
var restore_zones := true
const Autumn = preload("autumn.gd")
var autumn: Autumn
var overlook_check := "--verify-overlook" in OS.get_cmdline_user_args()
const Practice = preload("combat_preview.gd")
var practice: Practice
var combat_test := "--verify-combat" in OS.get_cmdline_user_args()
var crossing_check := "--verify-crossings" in OS.get_cmdline_user_args()
var widow_check := "--check-widow" in OS.get_cmdline_user_args()
var dressing_test := "--verify-dressings" in OS.get_cmdline_user_args()
var build_test:="--verify-court" in OS.get_cmdline_user_args()
var arena_edit_test:=build_test or "--verify-arena-edit" in OS.get_cmdline_user_args()
var testing := arena_edit_test or dressing_test or combat_test or widow_check or crossing_check or overlook_check or "--verify-builder" in OS.get_cmdline_user_args() or forge_test
var test_cursor:=Vector2(990,530)
var preview_only := false
var area_version := ""
var until_check := 0.0
var original_pointer := Vector2.ZERO
var file_list := OptionButton.new()
var copy_name := LineEdit.new()

func _ready() -> void:
	get_tree().auto_accept_quit = false
	print("Workshop home ",OS.get_user_data_dir())
	if not SaveFile.is_test_run() or (not arena_edit_test and not dressing_test and not combat_test and ProjectSettings.get_setting("application/config/name") != "WyrdmarkWorkshop"):
		push_error("Use the dedicated Workshop launcher and profile.")
		get_tree().quit(2)
		return
	if testing:
		folder = DIR + "checks/" + stamp() + "/"
		if forge_test:
			folder=get_tree().get_meta("forge_checks",folder)
			get_tree().set_meta("forge_checks",folder)
		autosave = folder+"current.cfg"
	add_child(forge)
	forge.prepare(self)
	DirAccess.make_dir_recursive_absolute(folder)
	Game.set_process_unhandled_input(false)
	if forge.world>0: ground.build_field(self)
	else: ground.build(self,Town.HOUSES)
	for id in ([] if forge.world>0 else [&"salt_court",&"wispmire"]):
		var gate := DungeonGate.new()
		gate.dungeon_id = id
		gate.destination = id
		gate.place = "Wispmire" if id==&"wispmire" else Portal.CITY
		gate.title = ""
		gate.position = RunewickScenery.FERRY if id==&"wispmire" else RunewickScenery.BELL
		if id == &"wispmire": gate.rotation.y = PI
		add_child(gate)
		for tag in gate.find_children("*","Label3D",true,false): tag.hide()
	if forge.world == 0:
		northeast = Northeast.new()
		add_child(northeast)
	if forge.world == 1:
		autumn = Autumn.new()
		autumn.position = Vector3(0,0,-5)
		add_child(autumn)
	add_child(cam)
	cam.current = true
	cam.far = 1500
	home()
	add_child(zones)
	refresh_zones()
	for set_name in DirAccess.get_directories_at("res://assets/scans/models"):
		if not ResourceLoader.exists("res://data/scenery/models/"+set_name+".tres"):
			continue
		var meshes := Sculpt.parts(set_name)
		for i in meshes.size():
			var key := set_name.capitalize()
			if meshes.size()>1:
				key += " %02d" % (i+1)
			library[key] = [set_name,meshes[i]]
	for key in library:
		groups[key]="Scans"
	var sets := Palette.GROUPS.duplicate()
	sets["Effects"]=Palette.FX
	sets["Glassmere"]=preload("kit.gd").keys()
	for group in sets:
		for key in sets[group]:
			assert(not library.has(key),key)
			library[key]=null
			groups[key]=group
	depot.hide()
	add_child(depot)
	build_ui()
	ui.add_child(land_tools)
	land_tools.setup(self)
	forge.setup()
	make_icons()
	if "--verify-builder" in OS.get_cmdline_user_args():
		verify()
		return
	if FileAccess.file_exists(autosave) or FileAccess.file_exists(autosave+".bak"):
		if not layout.load_items(autosave,library):
			autosave = folder+"copy_recovered_"+stamp()+".cfg"
			notify("Couldn't load current draft. Saving separately.",RED)
	elif forge.world in [1,2,4]:
		if forge.world==4:
			preload("prop_gallery.gd").seed_draft(self)
		else:
			preload("starter.gd").new().seed(self,forge.world==1)
		if not layout.write(autosave): dirty=true
		if not FileAccess.file_exists(folder+"copy_Starter.cfg"):
			layout.write(folder+"copy_Starter.cfg")
			refresh()
	if forge.world == 1 and not FileAccess.file_exists(folder + "copy_Twin Courts.cfg"):
		var active_layout := layout
		layout = Layout.new()
		layout.field = active_layout.field
		layout.zones = active_layout.zones.duplicate()
		preload("starter.gd").new().seed(self, true)
		if layout.write(folder + "copy_Twin Courts.cfg"):
			refresh()
		else:
			notify("Could not save Twin Courts.", RED)
		layout = active_layout
		ground.update_ground(layout.land, true)
	last_revision = revision()
	redraw()
	if forge.world==1:
		notify("F6  Glassmere overlook    F4  Leaves    F12  Widow trial", GOLD)
		category.select(category.item_count-2)
		populate("")
	elif forge.world==4:
		notify("Prop Gallery   /   Middle click to sample   /   F5 walk   /   Home reset view",TEAL)
	elif forge.world == 0:
		notify("F1  Glassmere trail    F2  Whale pass    F3  Wispmire jetty", GOLD)
	if build_test:
		var film:=preload("court_check.gd").new()
		add_child(film)
		film.run.call_deferred(self)
	elif arena_edit_test:
		var check:=preload("arena_edit_check.gd").new()
		add_child(check)
		check.run.call_deferred(self)
	elif dressing_test:
		var runner := preload("dressing_check.gd").new()
		add_child(runner)
		runner.run.call_deferred(self)
	elif combat_test:
		var check := preload("combat_check.gd").new()
		add_child(check)
		check.run.call_deferred(self)
	elif widow_check:
		check_widow_launch.call_deferred()
	elif crossing_check:
		var runner := preload("crossings_check.gd").new()
		add_child(runner)
		runner.run.call_deferred(self)
	elif forge_test: verify_forge()
	elif overlook_check:
		var runner := preload("overlook_check.gd").new()
		add_child(runner)
		runner.run.call_deferred(self)

func check_widow_launch() -> void:
	if forge.world != 1 or not "/checks/" in folder:
		get_tree().quit(25)
		return
	if get_tree().has_meta("widow_return"):
		print("PASS: Widow trial returned to Glassmere Forge")
		get_tree().quit()
		return
	var key := InputEventKey.new()
	key.keycode = KEY_F12
	key.pressed = true
	_input(key)

func refresh_zones() -> void:
	var path := folder+"work-areas.json"
	var source := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "{}"
	if source==area_version and (forge.world>0 or zones.get_child_count()>0):
		return
	area_version=source
	if not layout.set_work_areas(source):
		notify("Check work-areas.json  /  Placement paused",RED)
		return
	for old in zones.get_children():
		old.queue_free()
	for key: String in layout.zones:
		var r: Rect2 = layout.zones[key]
		var mid := r.get_center()
		var color := Color("f5ac55") if key != "Quay arrival" else Color("6ac3dc")
		if not Layout.ZONES.has(key):
			color = Color("ed887b")
		for edge in [r.position.x,r.end.x]:
			fence(Vector3(edge,.95,mid.y), Vector3(.05,1.9,r.size.y), color)
		for edge in [r.position.y,r.end.y]:
			fence(Vector3(mid.x,.95,edge), Vector3(r.size.x,1.9,.05), color)
		var title := Label3D.new()
		title.text = key.to_upper()+("  /  RESERVED" if Layout.ZONES.has(key) else "  /  ACTIVE")
		title.position = Vector3(mid.x,2.9,r.end.y)
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		title.modulate = color
		title.font_size = 48
		title.pixel_size = .009
		title.no_depth_test = true
		title.outline_size = 10
		zones.add_child(title)

func home() -> void:
	velocity=Vector3.ZERO
	if forge.world>0:
		cam.position=Vector3(1.5,4.2,14)
		cam.look_at(Vector3(0,2,-8))
		return
	cam.position = Vector3(7,5.4,10)
	cam.look_at(Vector3(6,.5,0))

func fence(at: Vector3, dims: Vector3, tint: Color) -> void:
	for top in [false,true]:
		var wall := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(dims.x,.065,dims.z) if top else dims
		wall.mesh = box
		wall.position = at+Vector3.UP*.95 if top else at
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(tint,.95 if top else .22)
		wall.material_override = mat
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zones.add_child(wall)

func label(parent: Node, value: String, tint: Color, px: int) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color",tint)
	l.add_theme_font_size_override("font_size",px)
	parent.add_child(l)
	return l

func button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)

func build_ui() -> void:
	add_child(ui)
	ui.add_child(lighting)
	lighting.setup(self,folder)
	ui.add_child(studio)
	studio.setup(self,cam,folder)
	lighting.body.visibility_changed.connect(func(): studio.visible=not lighting.body.visible)
	var plate := ColorRect.new()
	forge.plate=plate
	plate.color = Color("0d1a20f7")
	plate.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	plate.offset_right = 322
	ui.add_child(plate)
	var col := VBoxContainer.new()
	plate.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,18)
	col.add_theme_constant_override("separation",6)
	label(col,"W Y R D M A R K    /    ART TOOLS",GOLD,14)
	label(col,forge.MAPS[forge.world],Color.WHITE,25)
	category.focus_mode=Control.FOCUS_NONE
	category.add_item("All scenery  (%d)" % library.size())
	category.add_item("Scans")
	for group in Palette.GROUPS:
		category.add_item(group)
	category.add_item("Effects")
	category.add_item("Glassmere")
	category.item_selected.connect(func(_i: int): populate(filter.text))
	col.add_child(category)
	label(col,"PRIVATE DRAFT    •    "+("Editable layout" if forge.world>0 else "Scenery locked"),TEAL,14)
	filter.clear_button_enabled = true
	filter.placeholder_text = "Search  ·  %d pieces" % library.size()
	col.add_child(filter)
	filter.text_changed.connect(populate)
	filter.text_submitted.connect(func(_s: String): filter.release_focus())
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.max_columns = 2
	catalog.fixed_column_width = 124
	catalog.same_column_width = true
	catalog.icon_mode = ItemList.ICON_MODE_TOP
	catalog.fixed_icon_size = Vector2i(105,75)
	catalog.add_theme_font_size_override("font_size",15)
	catalog.focus_mode = Control.FOCUS_NONE
	catalog.add_theme_constant_override("v_separation",7)
	catalog.item_selected.connect(func(i: int): choose(catalog.get_item_text(i)))
	col.add_child(catalog)
	populate("")
	col.add_child(info)
	info.add_theme_color_override("font_color",GOLD)
	var actions := HBoxContainer.new()
	col.add_child(actions)
	button(actions,"Undo",history.bind(true))
	button(actions,"Redo",history.bind(false))
	button(actions,"Save copy",snapshot)
	copy_name.placeholder_text = "Optional name for next copy"
	copy_name.max_length = 30
	copy_name.text_submitted.connect(func(_s: String): snapshot())
	col.add_child(copy_name)
	label(col,"SAVED COPIES",GOLD,13)
	file_list.fit_to_longest_item = false
	file_list.clip_text = true
	file_list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	file_list.custom_minimum_size.x = 220
	file_list.focus_mode = Control.FOCUS_NONE
	col.add_child(file_list)
	refresh()
	var files := HBoxContainer.new()
	col.add_child(files)
	button(files,"Restore",restore)
	button(files,"Open folder",func(): OS.shell_open(ProjectSettings.globalize_path(folder)))
	label(col,"RMB + mouse   Look    •    WASD   Fly\nSpace / E   Up    •    Q   Down\nShift   Fast    •    Alt   Slow\nR   Rotate    •    Wheel   Scale\nF / V   Raise / lower    •    G   Snap\nEsc   Select mode    •    H   Preview\nHome   Reset view    •    T   Gates",Color("bfccd1"),16)
	col.add_child(status)
	status.add_theme_color_override("font_color",TEAL)
	var ribbon := PanelContainer.new()
	ui.add_child(ribbon)
	ribbon.position = Vector2(345,24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0d1a20ed")
	style.set_content_margin_all(12)
	ribbon.add_theme_stylebox_override("panel",style)
	ribbon.add_child(msg)
	notify("Pick a piece, or click a placed prop to move it.",TEAL)

func make_icons() -> void:
	# Render one library item per frame, using the same material as the placement tool.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(168,120)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var lens := Camera3D.new()
	viewport.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.environment = Environment.new()
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color.WHITE
	lens.environment.ambient_light_energy = .8
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.rotation_degrees = Vector3(-45,-25,0)
	sun.light_energy = 1.6
	var queue:=library.keys()
	if build_test:
		queue=preload("kit.gd").keys()+Palette.GROUPS["Arena"]+Palette.GROUPS["Plants"]
	for key: String in queue:
		var obj := spawn(key,viewport)
		var box := footprint(obj)
		obj.position = -box.get_center()
		var span := maxf(.01,box.size.length())
		lens.size = span*1.05
		lens.position = Vector3(.7,.52,1)*(span+1)
		lens.look_at(Vector3.ZERO)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var tex: Texture2D = Palette.symbol(key) if key in Palette.FX else ImageTexture.create_from_image(viewport.get_texture().get_image())
		obj.free()
		icons[key] = tex
		for i in catalog.item_count:
			if catalog.get_item_text(i)==key:
				catalog.set_item_icon(i,tex)
	forge.update_bar()
	viewport.queue_free()

func populate(query: String) -> void:
	catalog.clear()
	for key: String in library:
		if category.get_item_text(category.selected)=="Favorites":
			if key not in forge.favorites: continue
		elif category.selected>0 and groups[key]!=category.get_item_text(category.selected):
			continue
		if query.is_empty() or key.containsn(query) or str(groups[key]).containsn(query):
			catalog.add_item(key,icons.get(key))

func notify(text: String, color: Color) -> void:
	msg.text = text
	msg.add_theme_color_override("font_color",color)

func spawn(key: String, parent: Node) -> MeshInstance3D:
	var obj: MeshInstance3D
	if groups[key] in ["Trees","Plants","Stones","Ground clutter","Wall hangings"] or key.contains(" / ") or key in ["Leaf drift","Still leaves","Crown pier","Thorn arch"]:
		if not prototypes.has(key):
			prototypes[key]=Palette.build(key,depot)
		obj=prototypes[key].duplicate() as MeshInstance3D
		parent.add_child(obj)
	elif library[key]==null:
		obj=Palette.build(key,parent)
	else:
		obj=MeshInstance3D.new()
		obj.mesh=library[key][1]
		obj.material_override=Sculpt.model_material(library[key][0],.05)
		parent.add_child(obj)
	if not obj.has_meta("bounds"):
		obj.set_meta("bounds",Palette.measure(obj))
	return obj

func footprint(obj: MeshInstance3D) -> AABB:
	return obj.get_meta("bounds")

func make(key: String) -> MeshInstance3D:
	return spawn(key,self)

func redraw() -> void:
	forge.clear()
	ground.update_ground(layout.land)
	for obj in actors:
		obj.queue_free()
	actors.clear()
	for row: Array in layout.items:
		var obj := make(row[0])
		obj.transform = row[1]
		actors.append(obj)
	status.text = "%d props    •    %s" % [actors.size(),"Unsaved" if dirty else "Local draft"]

func cancel() -> void:
	assembly.reset(self)
	depth_index=0
	forge.clear()
	land_tools.finish(true)
	land_tools.reset()
	studio.clear_extras()
	if land_tools.mode.selected==0:land_tools.hint.text="Hold F/V for height   •   R turns   •   Click a placed piece for handles"
	if ghost:
		ghost.queue_free()
		ghost = null
	if moving >= 0:
		actors[moving].show()
	moving = -1
	asset = ""
	catalog.deselect_all()
	notify("Click a prop to move it  /  Pick a piece to place",TEAL)

func choose(key: String, picking:=false) -> void:
	if forge.expanded: forge.toggle_library()
	if not picking:
		if land_tools.tool()=="Paint scenery":
			if groups[key] not in ["Trees","Plants","Stones"] and not (groups[key]=="Scans" and (key.begins_with("Boulder") or key.begins_with("Crag") or key.begins_with("Fern"))):
				cancel()
				notify("Choose Trees, Plants, Stones or a scanned boulder to paint",GOLD)
				return
		elif land_tools.mode.selected!=0:
			land_tools.change_tool(0)
	filter.release_focus()
	copy_name.release_focus()
	cancel()
	asset = key
	ghost = make(asset)
	ghost.transparency = .26
	ghost.hide()
	size_factor = 1.0
	lift = 0.0
	spin = 0.0

func aim() -> void:
	studio.hide_extras()
	if not ghost or land_tools.locked or land_tools.mode.selected>=2:
		return
	allowed = false
	ghost.hide()
	var cursor := test_cursor if testing else get_viewport().get_mouse_position()
	if looking or preview_only or studio.capturing or forge.expanded or (not testing and get_viewport().gui_get_hovered_control()!=null) or land_tools.panel.get_global_rect().has_point(cursor) or cursor.x < 324 or lighting.get_global_rect().has_point(cursor) or (studio.visible and studio.get_global_rect().has_point(cursor)):
		return
	var ray:=cam.project_ray_normal(cursor)
	var point: Variant = ground.trace(cam.global_position,ray)
	if asset in Palette.GROUPS["Wall hangings"] and land_tools.mode.selected==0 and not studio.stamp_mode.button_pressed:
		var mount:Variant=Palette.Dressings.mount(self,cam.global_position,ray,point)
		if mount is Transform3D:
			var local_basis:=land_tools.basis()
			var orient:Basis=mount.basis.orthonormalized()
			var box:=footprint(ghost)
			var back:=box.get_center()
			back.z=box.position.z
			var hit:Vector3=mount*back
			var turned:=Transform3D(local_basis,Vector3.ZERO)*box
			var contact:=turned.get_center()
			contact.z=turned.position.z
			ghost.global_transform=Transform3D(orient*local_basis,hit-orient*contact+Vector3.UP*lift)
			var issue:=layout.conflict(ghost.transform*footprint(ghost))
			allowed=issue.is_empty()
			ghost.show()
			Palette.fade(ghost,.22 if allowed else .78)
			notify("Click to hang   /   Esc to cancel" if allowed else "Blocked   /   "+issue, TEAL if allowed else RED)
			return
		if mount is bool:
			notify("Too large for this wall. Reduce the size.",GOLD)
			return
	var top:Variant=null
	if land_tools.stack.button_pressed and not studio.stamp_mode.button_pressed:
		for obj in actors:
			if not obj.visible: continue
			var box:=obj.transform*footprint(obj)
			var hit:Variant=Plane(Vector3.UP,box.end.y).intersects_ray(cam.global_position,ray)
			if hit!=null and (point==null or hit.y>point.y) and Rect2(box.position.x,box.position.z,box.size.x,box.size.z).has_point(Vector2(hit.x,hit.z)):
				point=hit
				top=box.end.y
	if point == null:
		notify("Aim at the ground",GOLD)
		return
	var center: Vector3 = point
	if snap:
		center = center.snapped(Vector3.ONE*assembly.step)
	center.y=ground.height(center.x,center.z) if top==null else float(top)
	var basis3 := land_tools.basis()
	var bounds := Transform3D(basis3,Vector3.ZERO)*footprint(ghost)
	ghost.transform = Transform3D(basis3,center+Vector3(0,lift-bounds.position.y,0)-Vector3(bounds.get_center().x,0,bounds.get_center().z))
	assembly.joint=Vector3.INF
	if assembly.seams.button_pressed and not studio.stamp_mode.button_pressed:
		ghost.transform=assembly.join(self,ghost.transform)
	ghost.show()
	var issue := layout.conflict(ghost.transform*footprint(ghost))
	var brush := studio.stamp_mode.button_pressed and moving<0
	if brush:
		var blocked := studio.scatter(asset,center,lift,basis3)
		if not blocked.is_empty(): issue=blocked
	allowed = issue.is_empty()
	if allowed:
		if brush:
			notify("Scatter %d   /   N shuffle   /   One undo per patch" % int(studio.count.value),TEAL)
		else:
			notify("Click to confirm   /   C duplicate   /   Del remove   /   Esc cancel" if moving>=0 else "Click to place   /   Esc to select", TEAL)
	else:
		notify("Blocked   /   "+issue,RED)
	Palette.fade(ghost,.22 if allowed else .78)

func check_entrance() -> void:
	if not northeast or overlook or get_tree().has_meta("glassmere_seen"): return
	if ghost or forge.expanded or (preview_only and not forge.walking) or filter.has_focus() or copy_name.has_focus(): return
	var p := cam.position-Northeast.ARCH
	if absf(p.x)>3.8 or p.z<0 or p.z>6. or p.y>5.: return
	get_tree().set_meta("glassmere_seen",true)
	if looking and not forge.walking: release_mouse()
	toggle_overlook(true)

func toggle_overlook(reveal := false) -> void:
	if overlook:
		cam.current = true
		remove_child(overlook)
		overlook.queue_free()
		overlook = null
		if northeast:
			northeast.show()
			northeast.age = maxf(northeast.age,6.)
		reveal_time = -1.
		ui.visible = restore_ui
		zones.visible = restore_zones
	elif reveal or (forge.world in [0,1] and not (forge.walking or forge.expanded or preview_only or looking or ghost)):
		restore_ui = ui.visible
		restore_zones = zones.visible
		zones.hide()
		velocity = Vector3.ZERO
		ui.hide()
		if northeast: northeast.hide()
		overlook = Overlook.new()
		add_child(overlook)
		if reveal:
			reveal_time = 0.
			overlook.set_process(false)
			overlook.caption.text = "GLASSMERE      Esc   Skip"

func _process(dt: float) -> void:
	if practice: return
	if study:
		if study.time+dt >= 14.: stop_study()
		else: study.frame(study.time+dt)
		return
	if overlook:
		if reveal_time >= 0.:
			reveal_time += dt
			overlook.sky_time = reveal_time
			overlook.animate_rings()
			overlook.seek(2.5*smoothstep(4.6,13.8,reveal_time))
			if reveal_time >= 14.: toggle_overlook()
		return
	until_check -= dt
	if until_check<=0:
		refresh_zones()
		until_check=1.0
	if not filter.has_focus() and not copy_name.has_focus() and not Input.is_key_pressed(KEY_CTRL) and not forge.expanded:
		var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		move = Basis(Vector3.UP,cam.rotation.y)*move if forge.walking else cam.basis*move
		if not forge.walking: move.y += float(Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE))-float(Input.is_key_pressed(KEY_Q))
		var boost := 3.0 if Input.is_key_pressed(KEY_SHIFT) else (.25 if Input.is_key_pressed(KEY_ALT) else 1.0)
		var target := move.limit_length(1.0)*(3.8 if forge.walking else float(studio.speed.value))*boost
		velocity=velocity.lerp(target,1.0-exp(-dt*(25 if move.is_zero_approx() else 15)))
		cam.position+=velocity*minf(dt,.05)
	else:
		velocity=Vector3.ZERO
	cam.position = cam.position.clamp(Vector3(-112 if forge.world==0 else -60,.5,-54),Vector3(60,55,45))
	forge.tick()
	check_entrance()
	if overlook: return
	land_tools.tick(dt,get_viewport().get_mouse_position())
	aim()
	studio.update_view(ghost,preview_only)
	info.text = "%s  •  %s\nScale %.2f   Height %.2f m" % [asset if ghost else "Select mode",str(assembly.step)+" m" if snap else "Free",size_factor,ghost.position.y if ghost and land_tools.locked else lift]

# A large canopy AABB often contains the camera. Keep bounds for cycling and
# refine foliage against its actual woody mesh before ranking a click.
var pick_meshes:={}
func wood_distance(obj:MeshInstance3D,origin:Vector3,ray:Vector3)->float:
	var mesh:=obj.mesh
	if not mesh:return INF
	if not pick_meshes.has(mesh):
		var tree:=mesh.generate_triangle_mesh()
		if not tree:return INF
		pick_meshes[mesh]=tree
	var tri:TriangleMesh=pick_meshes[mesh]
	var hit:=tri.intersect_ray(obj.to_local(origin),(obj.global_basis.inverse()*ray).normalized())
	if hit.is_empty():return INF
	return origin.distance_squared_to(obj.to_global(hit.position))

var hit_cursor:=Vector2.INF
var depth_index:=0
var hit_count:=0
var hit_camera:=Transform3D.IDENTITY

func hit_index(cycle:=0) -> int:
	var cursor:=test_cursor if dressing_test or arena_edit_test else get_viewport().get_mouse_position()
	if cursor.distance_to(hit_cursor)>4. or not hit_camera.is_equal_approx(cam.global_transform):
		depth_index=0
		hit_camera=cam.global_transform
		hit_cursor=cursor
	var origin:=cam.global_position
	var ray:=cam.project_ray_normal(cursor)
	var hits:=[]
	for i in actors.size():
		var obj:=actors[i]
		if not obj.visible:continue
		var hit:Variant=footprint(obj).intersects_ray(obj.to_local(origin),obj.global_basis.inverse()*ray)
		if hit==null:continue
		var distance:=origin.distance_squared_to(obj.to_global(hit))
		if groups[layout.items[i][0]] in ["Trees","Plants"]:
			var wood:=wood_distance(obj,origin,ray)
			distance=wood if is_finite(wood) else distance+1.e8
		hits.append([distance,i])
	hit_count=hits.size()
	if hits.is_empty():
		depth_index=0
		return -1
	hits.sort_custom(func(a,b):return a[0]<b[0])
	depth_index=posmod(depth_index+cycle,hits.size())
	return hits[depth_index][1]

func pick() -> void:
	var idx:=hit_index()
	if idx<0: return
	choose(layout.items[idx][0],true)
	moving = idx
	var selected := actors[idx]
	selected.hide()
	size_factor = selected.basis.get_scale().x
	spin = selected.basis.get_euler().y
	land_tools.tilt=selected.basis.get_euler()
	var box:=selected.transform*footprint(selected)
	lift=box.position.y-ground.height(box.get_center().x,box.get_center().z)
	if land_tools.mode.selected<=1:
		land_tools.locked=true
		land_tools.hint.text="Arrows + F/V move   •   X Y Z turn   •   M follows cursor   •   Alt fine"
		ghost.transform=selected.transform
		ghost.show()
		land_tools.check_position()

func commit_edit(remove: bool=false) -> void:
	if not assembly.indices.is_empty():
		if not remove:assembly.apply(self)
		return
	refresh_zones()
	if land_tools.locked: land_tools.check_position()
	aim()
	if not ghost or (remove and moving<0) or (not remove and not allowed):
		return
	var rows := layout.items.duplicate()
	if remove:
		rows.remove_at(moving)
	elif moving>=0:
		rows[moving]=[asset,ghost.transform]
	else:
		rows.append([asset,ghost.transform])
		for piece in studio.extras:
			if piece.visible: rows.append([asset,piece.transform])
		if studio.stamp_mode.button_pressed: studio.shuffle()
	if moving>=0:
		cancel()
	layout.change(rows)
	persist()

func revision() -> String:
	return FileAccess.get_sha256(autosave) if FileAccess.file_exists(autosave) else ""

func persist() -> void:
	# Preserve both drafts if a second window or an external edit changed this file.
	if revision()!=last_revision:
		autosave = folder+"copy_conflict_"+stamp()+".cfg"
	dirty = not layout.write(autosave)
	if not dirty:
		last_revision = revision()
		if autosave.contains("_conflict_"):
			refresh()
	redraw()
	if dirty:
		status.text = "SAVE FAILED  •  Try Ctrl+S"
		status.add_theme_color_override("font_color",RED)
	else:
		status.text = "%d props    •    Saved locally" % actors.size()
		status.add_theme_color_override("font_color",TEAL)
		if autosave.contains("_recovered_"):
			status.text = "Saved to a recovery copy"
		if autosave.contains("_conflict_"):
			status.text = "Other edit detected • Saved apart"
			status.add_theme_color_override("font_color",GOLD)

func history(back: bool) -> void:
	cancel()
	if layout.step(back):
		persist()

func stamp() -> String:
	return Time.get_datetime_string_from_system().replace(":","-")+"_"+str(Time.get_ticks_msec())

func refresh() -> void:
	file_list.clear()
	var files := DirAccess.get_files_at(folder)
	files.sort()
	files.reverse()
	for f in files:
		if f.begins_with("copy_") and f.ends_with(".cfg"):
			var caption := f.get_basename().trim_prefix("copy_")
			if caption.length()>=19 and caption[4]=="-":
				var note := caption.split("_",true,2)
				var clock := caption.substr(5,5)+" "+caption.substr(11,8).replace("-",":")
				caption = (note[2]+"  /  " if note.size()>2 else "")+clock
			file_list.add_item(caption)
			file_list.set_item_metadata(file_list.item_count-1,f)
			file_list.set_item_tooltip(file_list.item_count-1,f)

func snapshot() -> void:
	cancel()
	copy_name.release_focus()
	var slug := ""
	for ch in copy_name.text.strip_edges():
		if ch.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789-_":
			slug += ch
		elif ch == " ":
			slug += "-"
	var path := folder+"copy_"+stamp()+("_"+slug if not slug.is_empty() else "")+".cfg"
	if not FileAccess.file_exists(path) and layout.write(path):
		refresh()
		copy_name.clear()
		notify("Saved a separate copy  /  "+path.get_file(),TEAL)
	else:
		notify("Could not save copy",RED)

func restore() -> void:
	if file_list.selected<0:
		notify("Save a copy first",GOLD)
		return
	var doc := Layout.new()
	if not doc.load_items(folder+str(file_list.get_item_metadata(file_list.selected)),library):
		notify("Invalid or missing copy",RED)
		return
	cancel()
	layout.change(doc.items,doc.land)
	persist()
	notify("Restored copy  /  Undo to go back",TEAL)

func release_mouse() -> void:
	if looking:
		looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(original_pointer)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():
		land_tools.finish()
		land_tools.edit.reset()
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if forge.walking: forge.walk()
		release_mouse()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if dirty:
			persist()
		if not dirty:
			get_tree().quit()

func _input(event: InputEvent) -> void:
	if study:
		get_viewport().set_input_as_handled()
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE: stop_study()
		return
	if practice:
		if event is InputEventKey and event.pressed and event.keycode == KEY_F9:
			get_viewport().set_input_as_handled()
			practice.finish(self)
			practice.free()
			practice = null
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F7, KEY_F8] and not overlook and forge.world != 0 and not event.shift_pressed and not filter.has_focus() and not copy_name.has_focus():
		get_viewport().set_input_as_handled()
		if land_tools.drawing or forge.world == 0 or forge.walking or forge.expanded or preview_only or ghost or moving >= 0 or looking or land_tools.locked:
			notify("Use a dungeon map and finish edits before practice.", RED)
			return
		velocity = Vector3.ZERO
		practice = Practice.new()
		add_child(practice)
		practice.begin(self, &"wreck_captain" if event.keycode == KEY_F7 else &"grief_binder")
		return
	if overlook:
		get_viewport().set_input_as_handled()
		if reveal_time >= 0.:
			if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
				toggle_overlook()
			return
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			overlook.look(event.relative)
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ESCAPE, KEY_F6]:
				toggle_overlook()
			else:
				overlook.control(event.keycode)
		return
	if event is InputEventKey and event.pressed and not event.echo and not filter.has_focus() and not copy_name.has_focus():
		if forge.world == 0 and event.keycode in [KEY_F9,KEY_F10,KEY_F11] and not (ghost or looking or forge.walking or forge.expanded):
			get_viewport().set_input_as_handled()
			start_study(event.keycode-KEY_F9)
			return
		if forge.world == 1 and event.keycode == KEY_F12:
			get_viewport().set_input_as_handled()
			if looking or forge.walking or forge.expanded or preview_only or ghost:
				notify("Return to build mode and put down held pieces first.",GOLD)
				return
			if dirty: persist()
			if dirty:
				notify("Could not save the draft. Remaining in Forge.",RED)
				return
			get_tree().set_meta("workshop_map",1)
			get_tree().change_scene_to_file("res://tools/creative/widow/widow.tscn")
			return
		if forge.world == 1 and event.keycode == KEY_F4 and not event.alt_pressed:
			notify("Leaves   "+autumn.toggle(),GOLD)
			get_viewport().set_input_as_handled()
			return
		if forge.world == 0 and event.keycode in [KEY_F1,KEY_F2,KEY_F3] and not (ghost or looking or forge.walking or forge.expanded):
			velocity = Vector3.ZERO
			if event.keycode == KEY_F1:
				cam.position = Vector3(36,1.8,-10)
				cam.look_at(Vector3(32,4,-34))
				northeast.age = 0.
				notify("Follow the leaves    F6  Glassmere overlook", GOLD)
			elif event.keycode == KEY_F2:
				cam.position = Vector3(-98,1.8,-4)
				cam.look_at(Vector3(-400,33,0))
			else:
				cam.position = Vector3(14,1.8,26)
				cam.look_at(Vector3(14,21,205))
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6 and forge.world in [0,1] and not filter.has_focus() and not copy_name.has_focus():
		get_viewport().set_input_as_handled()
		toggle_overlook()
		return
	if land_tools.drawing and event is InputEventKey and event.keycode!=KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and land_tools.edit.key(self,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and forge.key_input(event):
		get_viewport().set_input_as_handled()
		return
	if forge.walking and event is InputEventMouseButton: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		land_tools.finish()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
		release_mouse()
	if event is InputEventMouseMotion and looking:
		cam.rotation.y -= event.relative.x*.003
		cam.rotation.x = clampf(cam.rotation.x-event.relative.y*.003,-1.54,1.54)
	if event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed:
		land_tools.finish(true)
		filter.release_focus()
		copy_name.release_focus()
		release_mouse()
		land_tools.change_tool(0)
		preview_only=false
		ui.show()
		zones.show()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.position.x>324:
		copy_name.release_focus()
		filter.release_focus()

func _unhandled_input(event: InputEvent) -> void:
	if practice: return
	if forge.walking or forge.expanded: return
	if land_tools.drawing:return
	if event is InputEventMouseButton and event.pressed and (preview_only or event.position.x>324):
		if event.button_index==MOUSE_BUTTON_RIGHT:
			looking = true
			original_pointer = event.position
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if looking or preview_only:
			return
		if not ghost and event.alt_pressed and land_tools.mode.selected<2 and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			hit_index(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		if assembly.indices.is_empty() and forge.click(event): return
		if event.button_index==MOUSE_BUTTON_LEFT:
			if land_tools.locked or land_tools.mode.selected!=0:
				land_tools.press(event.position)
			elif ghost:
				commit_edit()
			else:
				pick()
		elif ghost and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			size_factor=clampf(size_factor*(1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.1),.08,8)
			if land_tools.locked: ghost.basis=land_tools.basis()
	if not event is InputEventKey or not event.pressed or event.echo or filter.has_focus() or copy_name.has_focus():
		return
	if event.keycode == KEY_F7:
		var path := ProjectSettings.globalize_path("res://tools/creative/trials/index.html")
		if OS.shell_open(path) != OK:
			msg.text = "Open tools/creative/trials/index.html in your browser."
		return
	if event.keycode==KEY_F8:
		studio.photo()
		return
	if event.keycode==KEY_H:
		preview_only=not preview_only
		ui.visible=not preview_only
		zones.visible=not preview_only
		if moving>=0:
			actors[moving].visible=preview_only
	if preview_only:
		return
	match event.keycode:
		KEY_HOME: studio.reset_view()
		KEY_P:
			if lighting.body.visible:
				lighting.toggle()
				if not studio.body.visible: studio.toggle()
			else:
				studio.toggle()
		KEY_N: studio.shuffle()
		KEY_1: studio.bookmark("A",event.ctrl_pressed)
		KEY_2: studio.bookmark("B",event.ctrl_pressed)
		KEY_L: lighting.toggle()
		KEY_B: lighting.compare.button_pressed = not lighting.compare.button_pressed
		KEY_T:
			cam.position=Vector3(1,12,-7)
			cam.look_at(Vector3(1,1,-27))
		KEY_G: snap=not snap
		KEY_I: assembly.sample(self,hit_index())
		KEY_DELETE: commit_edit(true)
		KEY_C:
			if moving>=0:
				if land_tools.locked:
					land_tools.locked=false
					land_tools.mode.select(0)
					land_tools.stack.show()
				actors[moving].show()
				moving=-1
		KEY_Z:
			if event.ctrl_pressed: history(not event.shift_pressed)
		KEY_Y:
			if event.ctrl_pressed: history(false)
		KEY_S:
			if event.ctrl_pressed: snapshot()

func verify_forge() -> void:
	while icons.size()<library.size(): await get_tree().process_frame
	for j in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(folder+"Forge.jpg",.95)
	print("FORGE ",forge.world," ",library.size()," ",actors.size()," ",folder)
	var stage:int=get_tree().get_meta("forge_stage",0)
	if stage==0:
		if not check_kit():
			print("FAIL kit")
			get_tree().quit(61)
			return
		forge.toggle_library()
		for j in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(folder+"Inventory.jpg",.95)
		forge.toggle_library()
		forge.walk()
		for j in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(folder+"Walk.jpg",.95)
		forge.walk()
		get_tree().set_meta("forge_stage",1)
		forge.switch_to(3)
	elif stage==1:
		if not actors.is_empty() or forge.presets.item_count==0 or "Thorn arch" not in forge.favorites:
			print("FAIL blank or saved library")
			get_tree().quit(62)
			return
		forge.load_group()
		forge.drop(Vector3.ZERO)
		if actors.size()!=2:
			get_tree().quit(63)
			return
		forge.begin_path()
		for p in [Vector3.ZERO,Vector3(3,0,5),Vector3(9,0,3)]: forge.path_point(p)
		if layout.land.is_empty():
			get_tree().quit(64)
			return
		forge.brush.select(1)
		land_tools.change_tool(7)
		choose("Copper birch")
		land_tools.seed_rng.seed=85
		land_tools.brush=Vector3(5,0,-5)
		land_tools.press(Vector2.ZERO)
		land_tools.stamp(Vector3(9,0,-7))
		land_tools.finish()
		if actors.size()<=2:
			get_tree().quit(65)
			return
		cancel()
		forge.weather(3)
		await get_tree().process_frame
		forge.weather(4)
		get_tree().set_meta("forge_stage",2)
		forge.switch_to(2)
	elif stage==2:
		if actors.size()<50:
			get_tree().quit(66)
			return
		get_tree().set_meta("forge_stage",3)
		forge.switch_to(1)
	else:
		if actors.size()!=get_tree().get_meta("starter_size"):
			get_tree().quit(67)
			return
		print("PASS: Glassmere, blank, pass, reload, material swap, favorites, hotbar, prefab, path, biome, weather, walk")
		get_tree().quit()

func check_kit() -> bool:
	if actors.size()<100 or not FileAccess.file_exists(folder+"copy_Starter.cfg"): return false
	get_tree().set_meta("starter_size",actors.size())
	choose("Thorn arch")
	forge.favorite()
	forge.slot(0,true)
	cancel()
	forge.slot(0,false)
	if asset!="Thorn arch": return false
	cancel()
	forge.mark(0)
	forge.mark(1)
	forge.save_group()
	forge.reskin("Timber")
	if layout.items[0][0]!="Floor / Timber": return false
	history(true)
	if layout.items[0][0]!="Floor / Stone": return false
	forge.mark(0)
	forge.mark(1)
	forge.carry(false)
	forge.drop(Vector3(0,0,10))
	if actors.size()!=get_tree().get_meta("starter_size")+2: return false
	history(true)
	return true

func verify() -> void:
	autosave=folder+"current.cfg"
	var blocked := AABB(Vector3(4,5,-24),Vector3(3,1,2))
	if layout.conflict(blocked)=="" or layout.conflict(AABB(Vector3(7,0,3),Vector3.ONE))!="":
		get_tree().quit(11)
		return
	var area_check := Layout.new()
	var safe_box := AABB(Vector3(7,0,3),Vector3.ONE)
	if not area_check.set_work_areas('{"Art":[6,2,4,4]}') or area_check.conflict(safe_box)=="":
		get_tree().quit(21)
		return
	if area_check.set_work_areas('{"Bogus":[1]}') or area_check.conflict(safe_box)=="":
		get_tree().quit(22)
		return
	if not area_check.set_work_areas("{}") or area_check.conflict(safe_box)!="":
		get_tree().quit(23)
		return
	for key: String in library:
		var obj := make(key)
		if not footprint(obj).has_surface() or (library[key]!=null and not obj.material_override):
			print('Empty piece ',key)
			get_tree().quit(12)
			return
		obj.queue_free()
	if library.is_empty():
		get_tree().quit(24)
		return
	while icons.size()<library.size():
		await get_tree().process_frame
	if not await verify_palette():
		get_tree().quit(40)
		return
	if not await verify_landscape():
		print("FAIL landscape")
		get_tree().quit(41)
		return
	if not verify_stack():
		print("FAIL stack")
		get_tree().quit(42)
		return
	var sample: String = library.keys()[0]
	for key: String in library:
		if key.begins_with("Barrel"):
			sample=key
			break
	choose(sample)
	await get_tree().process_frame
	commit_edit()
	if actors.size()!=1:
		print("PLACEMENT FAILED ",msg.text," ",get_viewport().get_mouse_position())
		get_tree().quit(13)
		return
	cancel()
	history(true)
	if actors.size()!=0:
		get_tree().quit(14)
		return
	history(false)
	var loaded := Layout.new()
	if not loaded.load_items(autosave,library) or loaded.items.size()!=1:
		get_tree().quit(15)
		return
	var first_pose := actors[0].transform
	choose(sample)
	moving=0
	actors[0].hide()
	commit_edit(true)
	if not actors.is_empty():
		get_tree().quit(16)
		return
	history(true)
	if actors.size()!=1 or not first_pose.is_equal_approx(actors[0].transform):
		get_tree().quit(17)
		return
	copy_name.text = "Market Row"
	snapshot()
	if file_list.item_count!=1 or not str(file_list.get_item_metadata(0)).ends_with("_Market-Row.cfg"):
		get_tree().quit(18)
		return
	layout.change([])
	persist()
	restore()
	if actors.size()!=1:
		get_tree().quit(19)
		return
	var another := Layout.new()
	another.write(autosave)
	persist()
	var untouched := Layout.new()
	if not autosave.contains("copy_conflict_") or not untouched.load_items(folder+"current.cfg",library) or not untouched.items.is_empty():
		get_tree().quit(20)
		return
	autosave = folder+"example.cfg"
	last_revision = ""
	persist()
	refresh()
	notify("Click a prop to move it  /  Pick a piece to place",TEAL)
	print("PASS: extra areas, delete, undo, placement, protected edge, history, reload, restore, conflict, ",library.size()," meshes")
	lighting.toggle()
	lighting.preset("Marsh fog")
	lighting.sliders["Exposure"].value = 108
	var adjusted := lighting.env.tonemap_exposure
	lighting.operation("Save")
	lighting.compare.button_pressed = true
	if not is_equal_approx(lighting.original.tonemap_exposure,lighting.env.tonemap_exposure):
		get_tree().quit(26)
		return
	lighting.operation("Reset")
	lighting.operation("Load")
	if not is_equal_approx(lighting.env.tonemap_exposure,adjusted) or not lighting.note.text.begins_with("Loaded"):
		print("Failed to reload ",lighting.note.text)
		get_tree().quit(27)
		return
	print("PASS: look, adjust, compare, reset, save and load")
	# Camera and scatter tests use the disposable test folder.
	lighting.toggle()
	lighting.preset("Amber hour")
	studio.lens.value=49
	var before_pose:=cam.transform
	studio.bookmark("A",true)
	studio.eye()
	studio.bookmark("A",false)
	if not cam.transform.is_equal_approx(before_pose) or cam.fov!=49:
		get_tree().quit(31)
		return
	studio.grid.button_pressed=true
	studio.ruler.button_pressed=true
	studio.stamp_mode.button_pressed=true
	for key: String in library:
		if key.begins_with("Fern"):
			choose(key)
			break
	if not ghost:
		get_tree().quit(32)
		return
	for j in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIR+"design.jpg",.96)
	aim()
	if not allowed or studio.extras.size()!=4:
		get_tree().quit(33)
		return
	var at:Vector3=studio.extras[0].position
	var lockfile:=FileAccess.open(folder+"work-areas.json",FileAccess.WRITE)
	lockfile.store_string(JSON.stringify({"Edge":[at.x-.05,at.z-.05,.1,.1]}))
	lockfile.close()
	commit_edit()
	if allowed or actors.size()!=1:
		get_tree().quit(34)
		return
	lockfile=FileAccess.open(folder+"work-areas.json",FileAccess.WRITE)
	lockfile.store_string("{}")
	lockfile.close()
	commit_edit()
	if actors.size()!=6:
		get_tree().quit(35)
		return
	cancel()
	await get_tree().process_frame
	await studio.photo()
	if not FileAccess.file_exists(studio.last_file) or not ui.visible:
		get_tree().quit(36)
		return
	history(true)
	if actors.size()!=1:
		get_tree().quit(37)
		return
	studio.stamp_mode.button_pressed=false
	studio.grid.button_pressed=false
	studio.ruler.button_pressed=false
	studio.reset_view()
	lighting.toggle()
	lighting.preset("Marsh fog")
	print("PASS: camera recall, scatter edge rejection, batch placement, photo, undo")

	for view in ["rain","mist","amber","start","zones","active"]:
		if view=="rain":
			lighting.preset("After rain")
		if view=="mist":
			lighting.preset("Marsh fog")
		if view=="amber":
			lighting.preset("Amber hour")
		if view=="start":
			lighting.preset("Original")
			lighting.toggle()
		if view=="active":
			var f := FileAccess.open(folder+"work-areas.json", FileAccess.WRITE)
			f.store_string('{"North lane":[-5,-19,10,4]}')
			f.close()
			refresh_zones()
			if layout.conflict(AABB(Vector3(1,0,-18),Vector3.ONE))=="":
				get_tree().quit(25)
				return
		if view=="zones":
			cam.position=Vector3(1,12,-7)
			cam.look_at(Vector3(1,1,-27))
		for j in 18:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(DIR+"workshop-"+view+".jpg",.95)
	get_tree().quit()

func verify_stack() -> bool:
	var old:=ConfigFile.new()
	old.set_value("hawmoor","version",1)
	old.set_value("hawmoor","props",[["Crate",Transform3D(Basis.IDENTITY,Vector3(6,0,0))]])
	if old.save(folder+"legacy.cfg")!=OK or not layout.load_items(folder+"legacy.cfg",library): return false
	redraw()
	var box:=actors[0].transform*footprint(actors[0])
	test_cursor=cam.unproject_position(Vector3(box.get_center().x,box.end.y,box.get_center().z))
	land_tools.stack.button_pressed=true
	choose("Wild daisies")
	aim()
	if not allowed or not is_equal_approx((ghost.transform*footprint(ghost)).position.y,box.end.y): return false
	land_tools.stack.button_pressed=false
	test_cursor=Vector2(990,530)
	cancel()
	layout=Layout.new()
	redraw()
	print("PASS: old draft and stack")
	return true

func verify_landscape() -> bool:
	var tools:=land_tools
	tools.view_field()
	tools.change_tool(2)
	var at:=Vector3(35,0,1)
	var point:=cam.unproject_position(at)
	tools.tick(.1,point)
	if tools.brush==null:
		print("No brush ",get_viewport().gui_get_hovered_control())
		return false
	tools.press(point)
	for i in 6: tools.stamp(at)
	tools.finish()
	var peak:=ground.height(at.x,at.z)
	if ground.grass.is_empty() or not ground.flower_mesh or ground.flower_mesh.get_surface_count()==0: return false
	if peak<1 or not ground.surface.visible: return false
	history(true)
	if not layout.land.is_empty(): return false
	history(false)
	if ground.height(35,1)!=peak: return false
	var scratch:=layout.land.duplicate()
	if ground.dab(layout,scratch,Vector3(0,0,-29),3,.4,"Raise"): return false
	if ground.dab(layout,scratch,Vector3.ZERO,3,.4,"Path"): return false
	for action in ["Lower","Smooth","Path","Restore"]:
		if not ground.dab(layout,scratch,at,3,.5,action): return false
	tools.change_tool(5)
	tools.brush=Vector3(32,0,2)
	tools.press(point)
	for j in 7: tools.stamp(Vector3(32,0,j-2))
	tools.finish()
	tools.change_tool(7)
	tools.seed_rng.seed=714
	choose("Heather")
	tools.brush=at
	tools.press(point)
	tools.stamp(at+Vector3.RIGHT*2)
	tools.finish()
	if actors.size()<2 or actors[0].mesh!=actors[1].mesh: return false
	var total:=actors.size()
	for obj in actors:
		var box:=obj.transform*footprint(obj)
		if absf(box.position.y-ground.height(box.get_center().x,box.get_center().z))>.01: return false
	history(true)
	if actors.size()!=0: return false
	history(false)
	if actors.size()!=total: return false
	var doc:=Layout.new()
	if not doc.load_items(autosave,library) or absf(doc.land[Vector2i(35,1)].x-peak)>.001: return false
	tools.change_tool(1)
	choose("Heather",true)
	moving=0
	actors[0].hide()
	ghost.transform=actors[0].transform
	ghost.show()
	tools.locked=true
	var old:=ghost.position
	tools.rotate_piece(2,1)
	for j in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(folder+"Handles.jpg",.95)
	if tools.handles.size()!=3: return false
	var middle:=cam.unproject_position(ghost.to_global(footprint(ghost).get_center()))
	var grab:Vector2=middle+tools.handles[1].normalized()*70
	tools.press(grab)
	tools.tick(.1,grab+tools.handles[1])
	if tools.axis!=1 or absf(ghost.position.y-old.y-1)>.01: return false
	tools.finish()
	tools.apply()
	if moving!=-1 or absf(actors[0].position.y-old.y-1)>.01: return false
	history(true)
	tools.change_tool(7)
	choose("Copper birch")
	tools.strength.value=1
	tools.brush=Vector3(37,0,-3)
	tools.press(point)
	tools.finish()
	for j in 10: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(folder+"Landscape.jpg",.95)
	lighting.preset("After rain")
	var soil:=Sculpt.solid_material(Sculpt.Stuff.LAND,0)
	if not lighting.env.ssr_enabled or not is_equal_approx(soil.get_shader_parameter("wet"),.9): return false
	lighting.compare.button_pressed=true
	if not is_zero_approx(soil.get_shader_parameter("wet")): return false
	lighting.preset("Original")
	print("PASS: shared geometry, wet ground, screen reflections and compare")
	tools.strength.value=4
	tools.change_tool(0)
	layout=Layout.new()
	redraw()
	home()
	print("PASS: terrain, protected roads, paint, stroke undo, reload, rotate and drag")
	return true

func verify_palette() -> bool:
	for typing in [true,false]:
		if typing:
			filter.grab_focus()
		else:
			filter.release_focus()
		var height := cam.position.y
		for down in [true,false]:
			var event := InputEventKey.new()
			event.keycode=KEY_SPACE
			event.pressed=down
			Input.parse_input_event(event)
			for frame in 6:
				await get_tree().process_frame
		if (cam.position.y>height)==typing:
			print("Flight failed, typing ",typing)
			return false
	filter.clear()
	home()
	var rows: Array = []
	for pair in [["Round house",-1,0],["Copper birch",4,2],["Tall pine",2,0],["Heather",5,4],["Brazier",7,4],["Ghost lights",6,3],["Low mist",6,2]]:
		var piece:=make(pair[0])
		var box:=footprint(piece)
		var at:=Vector3(pair[1]-box.get_center().x,-box.position.y,pair[2]-box.get_center().z)
		if not layout.conflict(Transform3D(Basis.IDENTITY,at)*box).is_empty():
			return false
		rows.append([pair[0],Transform3D(Basis.IDENTITY,at)])
		piece.free()
	var mix:=Layout.new()
	mix.items=rows
	var opened:=Layout.new()
	if not mix.write(folder+"mix.cfg") or not opened.load_items(folder+"mix.cfg",library) or opened.items.size()!=rows.size():
		return false
	layout.items=opened.items
	redraw()
	for i in range(1,category.item_count-1):
		category.select(i)
		populate("")
		if catalog.item_count==0:
			return false
		for j in catalog.item_count:
			if groups[catalog.get_item_text(j)]!=category.get_item_text(i):
				return false
		if category.get_item_text(i) in ["Buildings","Effects","Trees","Plants"]:
			for frame in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder+category.get_item_text(i)+".jpg",.95)
	category.select(0)
	populate("")
	layout.items=[]
	redraw()
	print("PASS: categories, mixed draft, Space ascends except when typing")
	return true

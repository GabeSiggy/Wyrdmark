extends Node
## Workspace controls. Saved groups use the same closed placement format as drafts.
const MAPS:=["Hawmoor","Glassmere","Autumn Pass","Blank Meadow","Prop Gallery"]
const IDS:=["town","glassmere","pass","blank","dressings"]
const BIOMES:={
	"Autumn":["Copper birch","Leaf drift","Dry grass","Gold birch","Heather"],
	"Woodland":["Tall pine","Young pine","Hedge","Grass","Wild daisies"],
	"Thicket":["Heather","Grass","Gold meadow","Gorse","White heath"]}
var w
var world:=0
var plate:ColorRect
var expanded:=false
var bar:=HBoxContainer.new()
var maps:=OptionButton.new()
var presets:=OptionButton.new()
var climate:=OptionButton.new()
var brush:=OptionButton.new()
var slots:=["Wall / Stone","Floor / Stone","Steps / Stone","Thorn arch","Crown pier","Copper birch","Leaf drift","Votive bowl","Still leaves"]
var favorites:=[]
var settings:=""
var prefabs:=""
var selected:=[]
var carried:=[]
var relocate:=false
var angle:=0.0
var curve:=[]
var walking:=false
var last_view:=Transform3D.IDENTITY
var climate_fx:Node3D
var foot:=Label.new()
var panel:=PanelContainer.new()
var paths:=false

func prepare(host:Node) -> void:
	w=host
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--forge="):
			world=maxi(0,IDS.find(arg.trim_prefix("--forge=")))
	world=w.get_tree().get_meta("workshop_map",world)
	var root:String=w.folder
	settings=root+"forge.cfg"
	prefabs=root+"assemblies/"
	DirAccess.make_dir_recursive_absolute(prefabs)
	if world>0:
		w.folder=root+IDS[world]+"/"
		w.autosave=w.folder+"current.cfg"
		w.layout.field=true
		w.layout.zones.clear()

func setup() -> void:
	var cfg:=ConfigFile.new()
	if FileAccess.file_exists(settings) and cfg.load(settings)==OK:
		var saved:Variant=cfg.get_value("library","slots",[])
		if saved is Array and saved.size()==9:
			for i in 9:
				if w.library.has(saved[i]): slots[i]=saved[i]
		for key in cfg.get_value("library","favorites",[]):
			if w.library.has(key): favorites.append(key)
	for title in MAPS: maps.add_item(title)
	maps.select(world)
	maps.focus_mode=Control.FOCUS_NONE
	maps.item_selected.connect(switch_to)
	maps.tooltip_text="Each map has separate drafts. Switch after confirming your last placement."
	w.category.add_item("Favorites")
	if w.studio.body.visible: w.studio.toggle()
	w.ui.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left=-335
	panel.offset_right=-20
	panel.offset_top=153
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("0d1a20f4")
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel",style)
	var col:=VBoxContainer.new()
	panel.add_child(col)
	col.add_child(maps)
	var row:=HBoxContainer.new()
	col.add_child(row)
	w.button(row,"Walk   F5",walk)
	w.button(row,"Library   Tab",toggle_library)
	if world > 0:
		w.label(col,"F7 Captain   F8 Binder   F9 Build",w.TEAL,13)
	w.label(col,"LANDSCAPE",w.GOLD,13)
	for option in ["Single species","Autumn","Woodland","Thicket"]: brush.add_item(option)
	brush.focus_mode=Control.FOCUS_NONE
	brush.item_selected.connect(func(i:int):
		if i>0:
			w.land_tools.change_tool(7)
			w.choose(BIOMES[brush.get_item_text(i)][0]))
	col.add_child(brush)
	for option in ["Original sky","Autumn haze","Winter fog","Rainfall","Night"]: climate.add_item(option)
	climate.focus_mode=Control.FOCUS_NONE
	climate.item_selected.connect(weather)
	col.add_child(climate)
	w.button(col,"Draw curved path",begin_path)
	w.label(col,"CTRL + CLICK    /    J move   Shift+J copy",w.GOLD,13)
	row=HBoxContainer.new()
	col.add_child(row)
	w.button(row,"Move",w.assembly.begin.bind(w,false))
	w.button(row,"Copy",w.assembly.begin.bind(w,true))
	w.button(row,"Save group",save_group)
	row=HBoxContainer.new()
	col.add_child(row)
	for finish in ["Stone","Timber","Bronze"]:
		w.button(row,finish,reskin.bind(finish))
	presets.focus_mode=Control.FOCUS_NONE
	presets.fit_to_longest_item=false
	col.add_child(presets)
	refresh_groups()
	w.button(col,"Place saved group",load_group)
	w.label(col,"I or middle click   Sample pose\nShift + 1–9   Assign slot\nCtrl+F   Favorite held piece\nEsc   Cancel   /   Ctrl+Z   Undo",Color("c5d1d0"),14)
	col.add_child(foot)
	foot.add_theme_color_override("font_color",w.TEAL)
	foot.text="Private draft"
	w.ui.add_child(bar)
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left=-281
	bar.offset_top=83
	for i in 9:
		var b:=Button.new()
		b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size=Vector2(59,56)
		b.expand_icon=true
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(slot.bind(i,false))
		bar.add_child(b)
		var digit:=Label.new()
		digit.text=str(i+1)
		digit.position=Vector2(4,0)
		digit.add_theme_font_size_override("font_size",13)
		digit.add_theme_color_override("font_color",w.GOLD)
		b.add_child(digit)
	update_bar()
	if world in [1,2]: weather(1)

func update_bar() -> void:
	for i in bar.get_child_count():
		var b:=bar.get_child(i) as Button
		b.icon=w.icons.get(slots[i])
		b.tooltip_text="%d   %s" % [i+1,slots[i]]

func switch_to(i:int) -> void:
	if i==world: return
	maps.select(world)
	if w.dirty or w.ghost or w.land_tools.drawing or carried.size()>0:
		w.notify("Finish placement or press Esc before changing maps",w.GOLD)
		return
	w.release_mouse()
	w.get_tree().set_meta("workshop_map",i)
	w.get_tree().call_deferred("reload_current_scene")

func toggle_library() -> void:
	expanded=not expanded
	plate.offset_right=minf(1140,w.get_viewport().get_visible_rect().size.x-370) if expanded else 322
	plate.z_index=5 if expanded else 0
	w.catalog.max_columns=6 if expanded else 2
	w.catalog.fixed_column_width=160 if expanded else 124
	w.catalog.fixed_icon_size=Vector2i(144,99) if expanded else Vector2i(105,75)
	plate.move_to_front()
	if expanded: w.filter.grab_focus()
	else: w.filter.release_focus()

func store_settings() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("library","slots",slots)
	cfg.set_value("library","favorites",favorites)
	if not SaveFile.write(cfg,settings): w.notify("Could not save library settings",w.RED)

func slot(i:int,assign:bool) -> void:
	if assign:
		if not w.library.has(w.asset):
			w.notify("Hold a piece first",w.GOLD)
			return
		slots[i]=w.asset
		store_settings()
		update_bar()
	else:
		w.land_tools.change_tool(0)
		w.choose(slots[i])

func favorite() -> void:
	if not w.library.has(w.asset): return
	if w.asset in favorites: favorites.erase(w.asset)
	else: favorites.append(w.asset)
	store_settings()
	w.populate(w.filter.text)
	foot.text="%d favorites" % favorites.size()

func begin_path() -> void:
	w.land_tools.change_tool(0)
	paths=true
	w.notify("Click start, bend and end for a dirt path",w.TEAL)

func path_point(p:Vector3) -> void:
	curve.append(p)
	if curve.size()<3:
		w.notify("Click the bend" if curve.size()==1 else "Click the end",w.GOLD)
		return
	var next:Dictionary=w.layout.land.duplicate()
	w.refresh_zones()
	for i in 65:
		var t:=i/64.0
		var point:Vector3=curve[0].lerp(curve[1],t).lerp(curve[1].lerp(curve[2],t),t)
		w.ground.dab(w.layout,next,point,2.3,.9,"Path")
	w.layout.change(w.layout.items,next)
	w.persist()
	clear()

func weather(i:int) -> void:
	climate.select(i)
	if climate_fx: climate_fx.queue_free()
	climate_fx=null
	w.lighting.preset(["Original","Amber hour","Marsh fog","After rain","Clear dusk"][i])
	var mood:=Scenery.mood(["runewick","runewick","cairnmoor","cairnmoor_squall","wispmire"][i])
	Scenery.apply_sky(w.lighting.env.sky.sky_material,mood)
	w.lighting.sun.rotation_degrees=Vector3(mood.sun_angle.x,mood.sun_angle.y,0)
	if i==4:
		w.lighting.adjust(18,"Sun strength")
		w.lighting.adjust(42,"Sky fill")
	if i==3:
		climate_fx=Node3D.new()
		w.add_child(climate_fx)
		Scenery.drips(climate_fx,Vector3.UP*5,Vector3(24,14,24),1800)

func walk() -> void:
	if walking:
		walking=false
		w.cam.transform=last_view
		w.preview_only=false
		w.ui.show()
		w.zones.show()
		w.release_mouse()
		return
	w.land_tools.change_tool(0)
	last_view=w.cam.transform
	walking=true
	w.preview_only=true
	w.ui.hide()
	w.zones.hide()
	w.cam.rotation.x=0
	w.original_pointer=w.get_viewport().get_mouse_position()
	w.looking=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func tick() -> void:
	panel.visible=w.land_tools.mode.selected!=8 and not w.lighting.body.visible and not w.studio.body.visible
	if climate_fx: climate_fx.position=w.cam.position
	if walking:
		var p:Vector3=w.cam.position
		var point := Vector2(p.x,p.z)
		var nearest := point.clamp(Vector2(-43,-36),Vector2(43,18))
		if world == 0:
			# Pick the closest walkable region so a side step never teleports to town.
			var quay := point.clamp(Vector2(-42,18),Vector2(42,25))
			var jetty := point.clamp(Vector2(12.6,24),Vector2(15.4,32))
			for q in [quay,jetty]:
				if point.distance_squared_to(q) < point.distance_squared_to(nearest): nearest = q
			var path := RunewickScenery.Roads.ROUTE
			for i in range(1,path.size()):
				var a: Vector3 = path[i-1]
				var b: Vector3 = path[i]
				var center := Geometry2D.get_closest_point_to_segment(point,Vector2(a.x,a.z),Vector2(b.x,b.z))
				var trail := center+(point-center).limit_length(2.6)
				if point.distance_squared_to(trail) < point.distance_squared_to(nearest): nearest = trail
		p.x = nearest.x
		p.z = nearest.y
		p.y=w.ground.height(p.x,p.z)+1.7
		for i in w.actors.size():
			var key:String=w.layout.items[i][0]
			if not key.get_slice(" / ",0) in ["Floor","Bridge","Steps"]: continue
			var obj:MeshInstance3D=w.actors[i]
			var b:AABB=obj.transform*w.footprint(obj)
			if Rect2(b.position.x,b.position.z,b.size.x,b.size.z).has_point(Vector2(p.x,p.z)):
				var top:=b.end.y
				if key.begins_with("Steps"):
					top=b.position.y+b.size.y*clampf((2-obj.to_local(p).z)/4,0,1)
				p.y=maxf(p.y,top+1.7)
		w.cam.position=p

func clear() -> void:
	for i:int in selected:
		if i<w.actors.size(): w.Palette.fade(w.actors[i],0)
	selected.clear()
	carried.clear()
	angle=0
	paths=false
	curve.clear()
	foot.text="Private draft"

func mark(i:int) -> void:
	if i<0: return
	if i in selected:
		selected.erase(i)
		w.Palette.fade(w.actors[i],0)
	else:
		selected.append(i)
		w.Palette.fade(w.actors[i],.55)
	foot.text="%d selected" % selected.size()

func carry(move:bool) -> void:
	if selected.is_empty(): return
	carried.clear()
	for i:int in selected: carried.append(w.layout.items[i])
	relocate=move
	w.notify("Click ground to set group   /   R turns   /   Esc cancels",w.GOLD)

func save_group() -> void:
	if selected.is_empty(): return
	var doc:=preload("layout.gd").new()
	for i:int in selected: doc.items.append(w.layout.items[i])
	var title:String=w.copy_name.text.strip_edges().validate_filename().left(24)
	var name:String=("Group" if title.is_empty() else title)+"_"+w.stamp()+".cfg"
	if doc.write(prefabs+name):
		refresh_groups()
		presets.select(presets.get_item_index(0))
		for i in presets.item_count:
			if presets.get_item_metadata(i)==name: presets.select(i)
		w.notify("Saved group   /   "+name,w.TEAL)
	else: w.notify("Group could not be saved",w.RED)

func refresh_groups() -> void:
	presets.clear()
	for f in DirAccess.get_files_at(prefabs):
		if f.ends_with(".cfg"):
			presets.add_item(f.get_basename())
			presets.set_item_metadata(presets.item_count-1,f)

func load_group() -> void:
	if presets.selected<0: return
	var doc:=preload("layout.gd").new()
	if not doc.load_items(prefabs+str(presets.get_item_metadata(presets.selected)),w.library) or doc.items.is_empty():
		w.notify("Invalid group",w.RED)
		return
	w.land_tools.change_tool(0)
	carried=doc.items
	relocate=false
	w.notify("Click ground to place saved group   /   R turns",w.TEAL)

func safe(key:String,t:Transform3D) -> bool:
	var obj:MeshInstance3D=w.make(key)
	var problem:String=w.layout.conflict(t*w.footprint(obj))
	obj.free()
	if problem!="": w.notify(problem,w.RED)
	return problem==""

func drop(p:Vector3) -> void:
	w.refresh_zones()
	var rows:=[]
	for i in w.layout.items.size():
		if not relocate or i not in selected: rows.append(w.layout.items[i])
	var origin:Vector3=carried[0][1].origin
	var rot:=Basis(Vector3.UP,angle)
	var base:Vector3=p.snapped(Vector3(w.assembly.step,0,w.assembly.step)) if w.snap else p
	base.y=w.ground.height(base.x,base.z)
	for row:Array in carried:
		var old:Transform3D=row[1]
		var t:=Transform3D(rot*old.basis,base+rot*(old.origin-origin))
		t.origin.y+=origin.y-w.ground.height(origin.x,origin.z)
		if not safe(row[0],t): return
		rows.append([row[0],t])
	clear()
	w.layout.change(rows)
	w.persist()

func reskin(finish:String) -> void:
	var rows:Array=w.layout.items.duplicate()
	var count:=0
	w.refresh_zones()
	for i:int in selected:
		var part:String=rows[i][0].get_slice(" / ",0)
		if part in preload("kit.gd").TYPES:
			var key:String=part+" / "+finish
			if not safe(key,rows[i][1]): return
			rows[i]=[key,rows[i][1]]
			count+=1
	if count==0:
		w.notify("Ctrl+click a modular wall, pier, floor, bridge or steps",w.GOLD)
		return
	clear()
	w.layout.change(rows)
	w.persist()

func key_input(e:InputEventKey) -> bool:
	if e.keycode==KEY_TAB and not walking and not w.preview_only:
		toggle_library()
		return true
	if e.keycode==KEY_ESCAPE and expanded:
		toggle_library()
		return true
	if w.filter.has_focus() or w.copy_name.has_focus(): return false
	if e.alt_pressed and e.keycode in [KEY_1,KEY_2]:
		w.studio.bookmark("A" if e.keycode==KEY_1 else "B",false)
		return true
	if e.keycode==KEY_F5 or (walking and e.keycode==KEY_ESCAPE):
		walk()
		return true
	if walking: return true
	if w.preview_only: return false
	if e.keycode>=KEY_1 and e.keycode<=KEY_9 and not e.ctrl_pressed and not e.alt_pressed:
		slot(e.keycode-KEY_1,e.shift_pressed)
		return true
	if e.keycode==KEY_J and not selected.is_empty():
		w.assembly.begin(w,e.shift_pressed)
		return true
	if e.keycode==KEY_R and not carried.is_empty():
		angle+=PI/12
		w.notify("Group turn   %d°" % roundi(rad_to_deg(angle)),w.TEAL)
		return true
	if e.keycode==KEY_F and e.ctrl_pressed:
		favorite()
		return true
	if e.keycode==KEY_DELETE and not selected.is_empty():
		var rows:=[]
		for i in w.layout.items.size():
			if i not in selected: rows.append(w.layout.items[i])
		clear()
		w.layout.change(rows)
		w.persist()
		return true
	return false

func click(e:InputEventMouseButton) -> bool:
	if e.button_index==MOUSE_BUTTON_MIDDLE:
		var i:int=w.hit_index()
		if i>=0:
			w.assembly.sample(w,i)
		return true
	if e.button_index!=MOUSE_BUTTON_LEFT: return false
	if paths or carried.size()>0:
		var p:Variant=w.ground.trace(w.cam.position,w.cam.project_ray_normal(e.position))
		if p!=null:
			if paths: path_point(p)
			else: drop(p)
		return true
	if e.ctrl_pressed and w.land_tools.mode.selected<2:
		if w.ghost or w.land_tools.mode.selected!=0: w.land_tools.change_tool(0)
		mark(w.hit_index())
		return true
	return false

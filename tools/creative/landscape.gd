extends Control
## Draw handles in screen space so a long camera move never makes them tiny.
const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const COLORS := [Color("ff826e"),Color("90edb5"),Color("89c8ff")]
var w
var mix:=preload("undergrowth.gd").new()
var mode:=OptionButton.new()
var panel:=PanelContainer.new()
var radius:=HSlider.new()
var strength:=HSlider.new()
var stack:=CheckBox.new()
var hint:=Label.new()
var brush:Variant
var zone_revision:=""
var drawing:=false
var edits:={}
var rows:=[]
var changed:=false
var last:=Vector3.INF
var delay:=0.0
var axis:=-1
var start:=Vector2.ZERO
var anchor:=Vector3.ZERO
var handles:=[]
var tilt:=Vector3.ZERO
var locked:=false
var edit:=preload("manipulator.gd").new()
var seed_rng:=RandomNumberGenerator.new()
var samples:=[]
var plant_boxes:={}
var previous:={}
var rotations:HBoxContainer
var settings:HBoxContainer

func tool() -> String:
	return mode.get_item_text(mode.selected)

func setup(host:Node) -> void:
	w=host
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left=-285
	panel.offset_right=285
	panel.offset_top=-130
	panel.offset_bottom=-16
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("0d1a20f5")
	style.set_content_margin_all(11)
	panel.add_theme_stylebox_override("panel",style)
	var body:=VBoxContainer.new()
	panel.add_child(body)
	var head:=HBoxContainer.new()
	body.add_child(head)
	for text in ["Place","Move XYZ","Raise","Lower","Smooth","Path","Restore","Paint scenery","Foliage mix"]:
		mode.add_item(text)
	mode.focus_mode=Control.FOCUS_NONE
	mode.custom_minimum_size.x=156
	head.add_child(mode)
	w.button(head,"Landscape view",view_field)
	stack.text="Stack"
	stack.focus_mode=Control.FOCUS_NONE
	stack.tooltip_text="Rest on the top of a draft object's bounding box."
	head.add_child(stack)
	for box:CheckBox in [w.assembly.seams,w.assembly.guides]:
		box.text="Join" if box==w.assembly.seams else "Grid"
		box.tooltip_text="Connect nearby edges of kit floors, bridges, walls and steps" if box==w.assembly.seams else "Show the grid under the active piece. G toggles snapping."
		box.focus_mode=Control.FOCUS_NONE
		head.add_child(box)
	var spacing:=OptionButton.new()
	var steps:=[.1,.25,.5,1.,2.,4.]
	for n in steps:spacing.add_item(str(n)+" m")
	spacing.select(2)
	spacing.focus_mode=Control.FOCUS_NONE
	spacing.item_selected.connect(func(i):w.assembly.step=steps[i];w.snap=true)
	head.add_child(spacing)
	w.assembly.guides.toggled.connect(func(on):if on:w.snap=true)
	rotations=HBoxContainer.new()
	body.add_child(rotations)
	for i in 3:
		for direction in [-1,1]:
			w.button(rotations,["X","Y","Z"][i]+(" −" if direction<0 else " +"),rotate_piece.bind(i,direction))
	w.button(rotations,"Apply",apply)
	settings=HBoxContainer.new()
	body.add_child(settings)
	slider(radius,"Radius",1,8,3)
	slider(strength,"Strength",1,10,4)
	hint.add_theme_font_size_override("font_size",14)
	hint.add_theme_color_override("font_color",Color("94e2cd"))
	body.add_child(hint)
	mix.setup(w)
	mode.item_selected.connect(change_tool)
	change_tool(0)

func slider(bar:HSlider,title:String,minimum:float,maximum:float,value:float) -> void:
	var text:=Label.new()
	text.custom_minimum_size.x=112
	settings.add_child(text)
	bar.min_value=minimum
	bar.max_value=maximum
	bar.step=.5
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.focus_mode=Control.FOCUS_NONE
	settings.add_child(bar)
	bar.value_changed.connect(func(n:float): text.text=title+"  "+str(n)+(" m" if bar==radius else ""))
	bar.value=value

func view_field() -> void:
	finish()
	w.velocity=Vector3.ZERO
	w.cam.position=Vector3(34,10,10)
	w.cam.look_at(Vector3(34,0,1))

func change_tool(i:int) -> void:
	finish()
	w.cancel()
	mode.select(i)
	if mix.box.visible or i==8:
		mix.box.visible=i==8
		w.forge.panel.visible=i!=8
	if i==8:w.forge.brush.select(0)
	settings.visible=i>=2
	rotations.visible=i<2
	stack.visible=i==0
	if i!=0: w.studio.stamp_mode.button_pressed=false
	hint.text=["Hold F/V for height   •   R turns   •   Click a placed piece for handles","Drag arrows or ring   •   Hold arrows + F/V   •   R turns   •   Enter applies","Drag on open ground. Streets and work zones stay fixed.","Drag on open ground. Streets and work zones stay fixed.","Drag over a slope to soften it.","Drag to blend a dirt path into grass.","Brush back to the original ground.","Pick a plant, tree or rock, then drag. Strength controls density.","Drag to paint the mix   •   Zero excludes a plant   •   Ctrl+Z undoes a stroke"][i]

func rotate_piece(i:int,direction:int) -> void:
	if not w.ghost: return
	var step:=deg_to_rad(1 if Input.is_key_pressed(KEY_SHIFT) else 15)*direction
	if i==1: w.spin+=step
	else: tilt[i]+=step
	if locked:
		w.ghost.basis=basis()
		check_position()

func basis() -> Basis:
	return Basis.from_euler(Vector3(tilt.x,w.spin,tilt.z)).scaled(Vector3.ONE*w.size_factor)

func apply() -> void:
	if locked and (w.moving>=0 or not w.assembly.indices.is_empty()):
		w.commit_edit()
	elif tool()=="Place":
		w.notify("Click in the world to place. Use Move XYZ for handles.",w.GOLD)

func check_position() -> void:
	if not w.ghost: return
	var issue:String=w.assembly.issue(w) if not w.assembly.indices.is_empty() else w.layout.conflict(w.ghost.transform*w.footprint(w.ghost))
	w.allowed=issue.is_empty()
	w.Palette.fade(w.ghost,.12 if w.allowed else .76)
	w.notify("Drag arrows or gold ring   •   Enter applies   •   Esc cancels" if w.allowed else issue,w.TEAL if w.allowed else w.RED)

func reset() -> void:
	edit.reset()
	axis=-1
	tilt=Vector3.ZERO
	locked=false
	handles.clear()

func tick(dt:float,cursor:Vector2) -> void:
	brush=null
	edit.tick(w,dt,cursor)
	queue_redraw()
	if w.preview_only or w.studio.capturing or w.looking: return
	if locked:
		if axis>=0:
			var v:Vector2=handles[axis]
			var offset:float=(cursor-start).dot(v)/maxf(1,v.length_squared())
			if w.snap: offset=snappedf(offset,w.assembly.step)
			w.ghost.position=anchor+AXES[axis]*offset
		check_position()
		return
	if mode.selected<2 or panel.get_global_rect().has_point(cursor) or w.get_viewport().gui_get_hovered_control()!=null: return
	brush=w.ground.trace(w.cam.global_position,w.cam.project_ray_normal(cursor))
	if brush==null: return
	delay-=dt
	if drawing and delay<=0:
		stamp(brush)
		delay=.085

func press(cursor:Vector2) -> void:
	if locked:
		var middle:Vector2=w.cam.unproject_position(w.ghost.to_global(w.footprint(w.ghost).get_center()))
		if edit.grab(w,cursor,middle):return
		var best:=20.0
		for i in handles.size():
			if handles[i].length()<3.:continue
			var end:Vector2=middle+handles[i].normalized()*84
			var distance:=cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor,middle,end))
			if distance<best:
				best=distance
				axis=i
				start=cursor
				anchor=w.ghost.position
		return
	if mode.selected==1:
		w.pick()
		return
	if mode.selected<2 or brush==null: return
	zone_revision=w.area_version
	drawing=true
	previous=w.layout.land
	edits=previous.duplicate()
	rows=w.layout.items.duplicate()
	last=Vector3.INF
	changed=false
	samples.clear()
	stamp(brush)
	delay=.085

func stamp(at:Vector3) -> void:
	if mode.selected>=7:
		if (mode.selected==7 and not w.ghost) or last.distance_to(at)<radius.value*.32: return
		last=at
		if mode.selected==8 and mix.erase.button_pressed:
			mix.clear_patch(self,at)
			return
		plant(at)
		return
	if w.ground.dab(w.layout,edits,at,radius.value,strength.value*.06,tool()):
		w.ground.update_ground(edits,true)
		changed=true
		w.notify(tool()+"   •   Release to save   •   Ctrl+Z to undo",w.TEAL)
	else:
		w.notify("No change here. Try open ground away from roads and fences.",w.GOLD)

func plant(at:Vector3) -> void:
	var spread:=radius.value
	for i in ceili(strength.value):
		var key:String=w.asset
		var picker:OptionButton=w.forge.brush
		if mode.selected==8:
			key=mix.pick(seed_rng)
			if key=="":
				w.notify("Raise a foliage slider to paint",w.GOLD)
				return
		elif picker.selected>0:
			var pool:Array=w.forge.BIOMES[picker.get_item_text(picker.selected)]
			key=pool[seed_rng.randi_range(0,pool.size()-1)]
		if not plant_boxes.has(key):
			var probe:MeshInstance3D=w.make(key)
			plant_boxes[key]=w.footprint(probe)
			probe.free()
		var box:AABB=plant_boxes[key]
		var p:=at+Vector3.RIGHT.rotated(Vector3.UP,seed_rng.randf()*TAU)*sqrt(seed_rng.randf())*spread
		var scale_factor:float=(1. if mode.selected==8 else w.size_factor)*seed_rng.randf_range(.78,1.22)
		var gap:=clampf(maxf(box.size.x,box.size.z)*scale_factor*.52,.24,4)
		var close:=false
		for other:Vector3 in samples:
			if other.distance_squared_to(p)<gap*gap:
				close=true
				break
		if close or w.ground.street(p.x,p.z)<.45: continue
		var rot:=Basis(Vector3.UP,seed_rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
		var b:=Transform3D(rot,Vector3.ZERO)*box
		p.y=w.ground.height(p.x,p.z)
		var t:=Transform3D(rot,p-Vector3(b.get_center().x,b.position.y,b.get_center().z))
		if w.layout.conflict(t*box)!="": continue
		rows.append([key,t])
		var obj:MeshInstance3D=w.make(key)
		obj.transform=t
		w.actors.append(obj)
		samples.append(p)
		changed=true
	w.notify("Painted %d   •   Release to save this stroke" % samples.size(),w.TEAL)

func follow_surface() -> void:
	# Preserve hand-placed architecture and props. Re-seat vegetation at release.
	for i in rows.size():
		if w.groups[rows[i][0]] not in ["Trees","Plants"]: continue
		var obj:MeshInstance3D=w.actors[i]
		var b:AABB=obj.transform*w.footprint(obj)
		var p:=b.get_center()
		var k:=Vector2i(floori(p.x),floori(p.z))
		var u:=p.x-k.x
		var v:=p.z-k.y
		var mid:Vector2i=k+Vector2i.RIGHT if u>v else k+Vector2i.DOWN
		var before:float=previous.get(k,Vector2.ZERO).x*(1-maxf(u,v))+previous.get(mid,Vector2.ZERO).x*absf(u-v)+previous.get(k+Vector2i.ONE,Vector2.ZERO).x*minf(u,v)
		var t:=obj.transform
		t.origin.y+=w.ground.height(p.x,p.z)-w.ground.local_base(p.x,p.z)-before
		if w.layout.conflict(b).is_empty(): rows[i]=[rows[i][0],t]

func finish(abort:=false) -> void:
	axis=-1
	edit.turning=false
	edit.sliding=false
	if not drawing: return
	drawing=false
	if changed:
		w.refresh_zones()
		if abort or w.layout.area_error or zone_revision!=w.area_version:
			w.ground.update_ground(w.layout.land,true)
			w.redraw()
			w.notify("Stroke cancelled. Check work areas.",w.GOLD)
		else:
			if mode.selected<7:
				follow_surface()
			w.layout.change(rows,edits)
			w.persist()
			w.notify("Stroke saved   •   Ctrl+Z to undo",w.TEAL)
	changed=false

func _draw() -> void:
	if w==null or w.preview_only or w.studio.capturing: return
	w.assembly.draw(self,w)
	edit.draw(self,w)
	if locked and w.ghost:
		var center:Vector3=w.ghost.to_global(w.footprint(w.ghost).get_center())
		if w.cam.is_position_behind(center): return
		var middle:Vector2=w.cam.unproject_position(center)
		if axis<0:
			handles.clear()
			for dir:Vector3 in AXES:
				handles.append(w.cam.unproject_position(center+dir)-middle)
		for i in handles.size():
			if handles[i].length()<3.:continue
			var v:Vector2=handles[i].normalized()
			var end:=middle+v*84
			var side:=v.orthogonal()*7
			draw_line(middle,end,COLORS[i],4,true)
			draw_colored_polygon(PackedVector2Array([end+v*10,end-v*6+side,end-v*6-side]),COLORS[i])
			draw_string(ThemeDB.fallback_font,end+v*18,["X","Y","Z"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,17,COLORS[i])
		draw_circle(middle,13.,Color("112a32"))
		draw_arc(middle,13.,0,TAU,32,w.TEAL,2.,true)
		draw_string(ThemeDB.fallback_font,middle+Vector2(-8,4),"XZ",HORIZONTAL_ALIGNMENT_LEFT,-1,12,w.TEAL)
	if brush!=null:
		var line:=PackedVector2Array()
		for i in 65:
			var p:Vector3=brush+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/64)*radius.value
			p.y=w.ground.height(p.x,p.z)+.08
			if w.cam.is_position_behind(p): return
			line.append(w.cam.unproject_position(p))
		draw_polyline(line,Color("ffe1a5"),2,true)

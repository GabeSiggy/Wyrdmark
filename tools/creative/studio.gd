extends PanelContainer
## Local camera views, non-exported composition guides and a deterministic prop brush.
const GOLD := Color("edc68e")
const MINT := Color("94e2cd")
var host: Node3D
var cam: Camera3D
var folder: String
var body := VBoxContainer.new()
var heading := Button.new()
var lens := HSlider.new()
var speed := HSlider.new()
var count := HSlider.new()
var radius := HSlider.new()
var variation := HSlider.new()
var stamp_mode := CheckButton.new()
var ruler := CheckButton.new()
var grid := CheckButton.new()
var guides := Control.new()
var marker := Node3D.new()
var readout := Label.new()
var status := Label.new()
var roll := 130
var offsets: Array[Vector4] = []
var extras: Array[MeshInstance3D] = []
var capturing := false
var last_file := ""
var start_fov: float

func setup(world: Node3D, camera: Camera3D, path: String) -> void:
	host=world
	cam=camera
	folder=path
	start_fov=cam.fov
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal=Control.GROW_DIRECTION_BEGIN
	offset_left=-335
	offset_right=-20
	offset_top=86
	var box := StyleBoxFlat.new()
	box.bg_color=Color("0d1a20f7")
	box.set_content_margin_all(14)
	add_theme_stylebox_override("panel",box)
	var column:=VBoxContainer.new()
	add_child(column)
	heading.focus_mode=Control.FOCUS_NONE
	heading.pressed.connect(toggle)
	heading.add_theme_color_override("font_color",GOLD)
	column.add_child(heading)
	column.add_child(body)
	body.add_theme_constant_override("separation",6)
	host.label(body,"CAMERA",MINT,14)
	control(lens,"Field of view",25,95,1,start_fov,"°")
	control(speed,"Flight speed",1,18,1,6," m/s")
	var row:=line()
	host.button(row,"Eye level",eye)
	host.button(row,"Reset view",reset_view)
	row=line()
	check(grid,row,"Thirds")
	check(ruler,row,"1.8 m guide")
	host.label(body,"CAMERA BOOKMARKS",MINT,14)
	for i in 2:
		row=line()
		var letter: String=["A","B"][i]
		host.button(row,"Save "+letter,bookmark.bind(letter,true))
		host.button(row,"View "+letter,bookmark.bind(letter,false))
	host.button(body,"Clean photo    /    F8",photo)
	host.label(body,"SCATTER BRUSH",MINT,14)
	row=line()
	check(stamp_mode,row,"Scatter")
	host.button(row,"Shuffle   N",shuffle)
	control(count,"Pieces",2,16,1,5,"")
	control(radius,"Radius",.5,6,.25,2," m")
	control(variation,"Size variation",0,45,5,20,"%")
	for slider: HSlider in [count,radius,variation]:
		slider.value_changed.connect(func(_v: float): pattern())
	pattern()
	body.add_child(readout)
	readout.add_theme_font_size_override("font_size",15)
	readout.add_theme_color_override("font_color",GOLD)
	body.add_child(status)
	status.add_theme_color_override("font_color",MINT)
	status.add_theme_font_size_override("font_size",14)
	lens.tooltip_text="Lower angles frame distant details. Higher angles include more of the town."
	speed.tooltip_text="Try 2 m/s beside a stall and 12 m/s above the rooftops."
	grid.tooltip_text="Try framing a landmark where two guide lines cross."
	ruler.tooltip_text="Six 30 cm bands. Hold a prop over the ground to see its dimensions."
	count.tooltip_text="How many copies one click places, including the centre piece."
	radius.tooltip_text="Maximum distance from the centre in metres. Increase it if pieces overlap."
	variation.tooltip_text="Changes the outer pieces only. The centre keeps your chosen size."
	stamp_mode.tooltip_text="Place a patch with one click. Undo the whole patch with Ctrl+Z."
	status.text="Pick a prop to preview your brush."
	heading.text="DESIGN TOOLS    /    P    −"
	guides.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(guides)
	host.ui.move_child(guides,0)
	guides.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guides.draw.connect(draw_grid)
	grid.toggled.connect(func(_on:bool): guides.queue_redraw())
	host.add_child(marker)
	for i in 6:
		var tick:=MeshInstance3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3(.09,.30,.09)
		tick.mesh=shape
		tick.position.y=.15+.30*i
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=MINT if i%2 else Color("263540")
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		tick.material_override=mat
		tick.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(tick)
	var tag:=Label3D.new()
	tag.text="1.8 m"
	tag.position.y=1.97
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size=.0028
	marker.add_child(tag)
	marker.hide()

func line() -> HBoxContainer:
	var row:=HBoxContainer.new()
	body.add_child(row)
	return row

func check(btn: CheckButton,row: HBoxContainer,title:String) -> void:
	btn.text=title
	btn.focus_mode=Control.FOCUS_NONE
	btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size",14)
	row.add_child(btn)

func control(slider:HSlider,title:String,lo:float,hi:float,interval:float,initial:float,suffix:String) -> void:
	var row:=line()
	var caption:Label=host.label(row,title,Color.WHITE,15)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var number:Label=host.label(row,"",MINT,15)
	slider.min_value=lo
	slider.max_value=hi
	slider.step=interval
	slider.focus_mode=Control.FOCUS_NONE
	slider.value_changed.connect(func(v:float):
		number.text=str(v).trim_suffix(".0")+suffix
		if slider==lens: cam.fov=v)
	slider.value=initial
	number.text=str(initial).trim_suffix(".0")+suffix
	body.add_child(slider)

func toggle() -> void:
	body.visible=not body.visible
	heading.text="DESIGN TOOLS    /    P    "+("−" if body.visible else "+")
	reset_size()

func eye() -> void:
	cam.position.y=1.7
	cam.rotation.x=0
	lens.value=70
	status.text="Eye level on flat ground, free flight."

func reset_view() -> void:
	host.home()
	lens.value=start_fov
	speed.value=6
	status.text="Camera reset."

func bookmark(letter:String,save:bool) -> void:
	var path:=folder+"camera_"+letter+".cfg"
	if save:
		var cfg:=ConfigFile.new()
		cfg.set_value("camera","pose",cam.transform)
		cfg.set_value("camera","fov",lens.value)
		status.text="Saved view "+letter if SaveFile.write(cfg,path) else "Save failed"
	else:
		var cfg:=SaveFile.read(path)
		var pose:Variant=cfg.get_value("camera","pose",null)
		var fov:Variant=cfg.get_value("camera","fov",null)
		if not pose is Transform3D or not pose.is_finite() or not fov is float or not is_finite(fov):
			status.text="No valid view in "+letter
			return
		cam.transform=pose
		lens.value=fov
		status.text="Viewing "+letter

func draw_grid() -> void:
	if grid.button_pressed:
		var span:=guides.size
		for v in [1.0/3,2.0/3]:
			guides.draw_line(Vector2(v*span.x,0),Vector2(v*span.x,span.y),Color(1,1,1,.50),1.5)
			guides.draw_line(Vector2(0,v*span.y),Vector2(span.x,v*span.y),Color(1,1,1,.50),1.5)

func update_view(obj:MeshInstance3D,preview:bool) -> void:
	var p:=cam.position
	readout.text="X %.1f    Z %.1f    Height %.1f m" % [p.x,p.z,p.y]
	marker.visible=ruler.button_pressed and not preview and not capturing
	if not marker.visible: return
	if obj and obj.visible:
		var b:=obj.transform*(host.footprint(obj) as AABB)
		marker.position=Vector3(b.end.x+.25,0,b.get_center().z)
		readout.text="W %.2f    H %.2f    D %.2f m" % [b.size.x,b.size.y,b.size.z]
	else:
		var ahead:=-cam.basis.z
		ahead.y=0
		marker.position=Vector3(p.x,0,p.z)+ahead.normalized()*5

func photo() -> void:
	if capturing: return
	capturing=true
	host.ui.hide()
	host.zones.hide()
	marker.hide()
	hide_extras()
	if host.ghost: host.ghost.hide()
	if host.moving>=0: host.actors[host.moving].show()
	await RenderingServer.frame_post_draw
	var path:String=folder+"Hawmoor_"+host.stamp()+".png"
	var err:=get_viewport().get_texture().get_image().save_png(path)
	last_file=path if err==OK else ""
	host.ui.visible=not host.preview_only
	host.zones.visible=not host.preview_only
	if host.moving>=0: host.actors[host.moving].visible=host.preview_only
	capturing=false
	status.text="Photo saved  /  Open folder" if err==OK else "Photo failed"

func shuffle() -> void:
	roll+=1
	pattern()

func pattern() -> void:
	offsets.clear()
	var random:=RandomNumberGenerator.new()
	random.seed=roll
	var phase:=random.randf()*TAU
	for i in range(1,int(count.value)):
		var theta:=phase+i*2.39996+random.randf_range(-.26,.26)
		var r:=radius.value*sqrt(i/(count.value-1))*random.randf_range(.83,1)
		offsets.append(Vector4(cos(theta)*r,sin(theta)*r,random.randf()*TAU,1+random.randf_range(-1,1)*variation.value*.01))

func hide_extras() -> void:
	for piece in extras: piece.hide()

func clear_extras() -> void:
	for piece in extras: piece.queue_free()
	extras.clear()

func scatter(key:String,center:Vector3,lift:float,base:Basis) -> String:
	var issue:=""
	for i in offsets.size():
		if i>=extras.size():
			extras.append(host.make(key))
		var piece:=extras[i]
		var v:=offsets[i]
		var rot:=base.rotated(Vector3.UP,v.z).scaled(Vector3.ONE*v.w)
		var bounds:=Transform3D(rot,Vector3.ZERO)*(host.footprint(piece) as AABB)
		var mid:=bounds.get_center()
		piece.transform=Transform3D(rot,center+Vector3(v.x-mid.x,lift-bounds.position.y,v.y-mid.z))
		piece.position.y+=float(host.ground.height(center.x+v.x,center.z+v.y))-center.y
		var blocked:String=host.layout.conflict(piece.transform*(host.footprint(piece) as AABB))
		if not blocked.is_empty(): issue=blocked
		preload("palette.gd").fade(piece,.24 if blocked.is_empty() else .82)
		piece.show()
	return issue

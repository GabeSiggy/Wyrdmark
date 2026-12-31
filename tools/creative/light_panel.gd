extends PanelContainer
## Alters only the workshop's live scene. Slots are separate from prop documents.
const GOLD := Color("edc68e")
const TEAL := Color("94e2cd")
const RANGES := {
	"Sun strength":[0,220,100],
	"Warmth":[-100,100,0],
	"Shadow softness":[0,250,100],
	"Sky fill":[0,200,100],
	"Contact shade":[0,400,100],
	"Distance mist":[0,400,100],
	"Light shafts":[0,300,100],
	"Exposure":[35,200,100],
	"Contrast":[65,140,100],
	"Saturation":[0,170,100],
	"Glow":[0,200,100],
	"Ground wetness":[0,100,0],
	"Screen reflections":[0,100,0],
}
const LOOKS := {
	"Original":{},
	"After rain":{"Sun strength":38,"Warmth":-57,"Sky fill":67,"Light shafts":145,"Distance mist":160,"Exposure":106,"Glow":145,"Contrast":108,"Saturation":87,"Ground wetness":90,"Screen reflections":80},
	"Amber hour":{"Warmth":36,"Sun strength":125,"Sky fill":80,"Shadow softness":155,"Light shafts":140,"Glow":75,"Saturation":92},
	"Marsh fog":{"Sun strength":53,"Warmth":-86,"Distance mist":320,"Light shafts":180,"Saturation":65,"Exposure":115,"Contrast":95},
	"Clear dusk":{"Sun strength":65,"Warmth":-38,"Distance mist":45,"Glow":55,"Sky fill":120,"Saturation":88,"Contrast":106,"Light shafts":0},
}
var sun: DirectionalLight3D
var env: Environment
var original: Environment
var energy: float
var color: Color
var softness: float
var sliders := {}
var numbers := {}
var values := {}
var path := ""
var changed := false
var compare := Button.new()
var body := VBoxContainer.new()
var heading := Button.new()
var slot := OptionButton.new()
var note := Label.new()
var presets := OptionButton.new()

func setup(world: Node, folder: String) -> void:
	sun=world.find_child("Sun",true,false) as DirectionalLight3D
	env=world.get_viewport().world_3d.environment
	original=env.duplicate() as Environment
	energy=sun.light_energy
	color=sun.light_color
	softness=sun.light_angular_distance
	path=folder
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal=Control.GROW_DIRECTION_BEGIN
	offset_left=-335
	offset_right=-20
	offset_top=18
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
	body.add_theme_constant_override("separation",3)
	presets.focus_mode=Control.FOCUS_NONE
	for key: String in LOOKS:
		presets.add_item(key)
	presets.item_selected.connect(func(i:int): preset(presets.get_item_text(i)))
	body.add_child(presets)
	for key: String in RANGES:
		var row:=HBoxContainer.new()
		body.add_child(row)
		var label:=Label.new()
		label.text=key
		label.add_theme_font_size_override("font_size",15)
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var number:=Label.new()
		number.add_theme_color_override("font_color",TEAL)
		row.add_child(number)
		numbers[key]=number
		var slider:=HSlider.new()
		slider.min_value=RANGES[key][0]
		slider.max_value=RANGES[key][1]
		slider.step=1
		slider.focus_mode=Control.FOCUS_NONE
		slider.value_changed.connect(adjust.bind(key))
		body.add_child(slider)
		sliders[key]=slider
	compare.toggle_mode=true
	compare.focus_mode=Control.FOCUS_NONE
	compare.toggled.connect(func(_v:bool): apply())
	body.add_child(compare)
	var actions:=HBoxContainer.new()
	body.add_child(actions)
	slot.focus_mode=Control.FOCUS_NONE
	for i in 3:
		slot.add_item("Slot "+str(i+1))
	actions.add_child(slot)
	for op in ["Save","Load","Reset"]:
		var btn:=Button.new()
		btn.text=op
		btn.focus_mode=Control.FOCUS_NONE
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.pressed.connect(operation.bind(op))
		actions.add_child(btn)
	body.add_child(note)
	note.add_theme_font_size_override("font_size",14)
	note.add_theme_color_override("font_color",TEAL)
	preset("Original")
	toggle()

func toggle() -> void:
	body.visible=not body.visible
	heading.text="LIGHT & AIR     /     L    "+("−" if body.visible else "+")
	reset_size()

func preset(key:String) -> void:
	set_values(LOOKS[key])
	presets.select(LOOKS.keys().find(key))
	note.text="Local preview   /   Save to keep"

func set_values(data:Dictionary) -> void:
	values.clear()
	changed=false
	for key: String in RANGES:
		var n:float=data.get(key,RANGES[key][2])
		values[key]=n
		sliders[key].set_value_no_signal(n)
		numbers[key].text=str(roundi(n))+"%"
		changed=changed or n!=RANGES[key][2]
	compare.set_pressed_no_signal(false)
	apply()

func adjust(n:float,key:String) -> void:
	var next:=values.duplicate()
	next[key]=n
	set_values(next)
	presets.select(-1)
	presets.text="Custom"
	note.text="Unsaved   /   Pick a slot and save"

func apply() -> void:
	compare.text="B   /   Return to edit" if compare.button_pressed else "B   /   Compare original"
	var base:=not changed or compare.button_pressed
	sun.light_energy=energy
	sun.light_color=color
	sun.light_angular_distance=softness
	for field in ["ambient_light_energy","ssao_enabled","ssao_intensity","fog_density","volumetric_fog_enabled","volumetric_fog_density","tonemap_exposure","adjustment_contrast","adjustment_saturation","glow_intensity","ssr_enabled","ssr_max_steps"]:
		env.set(field,original.get(field))
	# These materials live in the dedicated Workshop process. Leave source resources untouched on disk.
	var wet:float=0 if base else values["Ground wetness"]*.01
	Sculpt.solid_material(Sculpt.Stuff.LAND,0).set_shader_parameter("wet",wet)
	Sculpt.solid_material(Sculpt.Stuff.COBBLES,.25).set_shader_parameter("wet",.25+.75*wet)
	if base:
		return
	if values["Screen reflections"]>0:
		env.ssr_enabled=true
		env.ssr_max_steps=roundi(lerpf(16,128,values["Screen reflections"]*.01))
	sun.light_energy=energy*values["Sun strength"]*.01
	var warmth:float=values["Warmth"]*.01
	sun.light_color=color.lerp(Color("ff9645") if warmth>0 else Color("93caff"),absf(warmth))
	sun.light_angular_distance=softness*values["Shadow softness"]*.01
	env.ambient_light_energy=original.ambient_light_energy*values["Sky fill"]*.01
	if values["Contact shade"]!=100:
		env.ssao_enabled=values["Contact shade"]>0
		env.ssao_intensity=minf(16,original.ssao_intensity*values["Contact shade"]*.01)
	env.fog_density=original.fog_density*values["Distance mist"]*.01
	if values["Light shafts"]!=100:
		env.volumetric_fog_enabled=values["Light shafts"]>0
		env.volumetric_fog_density=maxf(.008,original.volumetric_fog_density)*values["Light shafts"]*.01
	env.tonemap_exposure=original.tonemap_exposure*values["Exposure"]*.01
	env.adjustment_contrast=original.adjustment_contrast*values["Contrast"]*.01
	env.adjustment_saturation=original.adjustment_saturation*values["Saturation"]*.01
	env.glow_intensity=original.glow_intensity*values["Glow"]*.01

func operation(op:String) -> void:
	var file:=path+"light_"+str(slot.selected+1)+".cfg"
	if op=="Reset":
		preset("Original")
	elif op=="Save":
		var cfg:=ConfigFile.new()
		cfg.set_value("look","controls",values)
		note.text="Saved   /   "+file.get_file() if SaveFile.write(cfg,file) else "Save failed"
	else:
		var data:Variant=SaveFile.read(file).get_value("look","controls",{})
		if data is Dictionary and not data.is_empty():
			for key in ["Ground wetness","Screen reflections"]:
				if not data.has(key): data[key]=0.0
		for key: String in RANGES:
			if not data is Dictionary or not data.get(key) is float or not is_finite(data[key]) or data[key]<RANGES[key][0] or data[key]>RANGES[key][1]:
				note.text="Empty or invalid slot"
				return
		set_values(data)
		presets.select(-1)
		presets.text="Custom"
		note.text="Loaded   /   "+file.get_file()

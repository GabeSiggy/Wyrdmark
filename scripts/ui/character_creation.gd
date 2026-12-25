extends Node3D
## The character creation screen (cosmetics spec K1 to K6). Also the Mirror's look editor.
## Left: name, class and look choices. Right: a turntable preview that rebuilds on every change.
## Drag with the mouse, or hold Q / E, to turn the preview.

const ROWS: Array[Array] = [
	["build", "Build", "builds"], ["height", "Height", "heights"], ["skin", "Skin tone", "skin_tones"],
	["markings", "Face markings", "markings"], ["hair_style", "Hair", "hair_styles"],
	["hair_color", "Hair colour", "hair_colors"], ["beard", "Beard", "beards"],
]

var look: CharacterLook
var player_class: StringName = &"stormcaller"
var preview: ClassModel
var turntable: Node3D
var options: CreationOptions

var _name_edit: LineEdit
var _name_error: Label
var _begin: Button
var _class_buttons: Dictionary = {}
var _value_labels: Dictionary = {}
var _swatches: Dictionary = {}
## True once the player picked a look, so that changing class stops choosing one for them.
var _touched: bool = false
var _dragging: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	options = Cosmetics.options
	look = CharacterLook.from_save(Cosmetics.look.to_save())
	player_class = Game.player_class
	if not Cosmetics.edit_mode and not Cosmetics.has_character:
		look.randomize_body(options, _rng)
		look.start_as(player_class)
	else:
		_touched = true
	look.clamp_to(options)
	_build_stage()
	_build_ui()
	_rebuild()
	_refresh_ui()


func _build_stage() -> void:
	Greybox.environment(self, Color(0.16, 0.2, 0.3), Color(0.5, 0.52, 0.55), 0.01, 1.1)
	Greybox.pillar(self, 2.2, 0.2, Vector3(0, -0.2, 0), Color(0.38, 0.4, 0.42))
	for x in [-3.2, 3.2]:
		Greybox.pillar(self, 0.45, 3.2, Vector3(x, 0, -2.5), Color(0.42, 0.44, 0.47))
		var rune := BoxMesh.new()
		rune.size = Vector3(0.1, 0.7, 0.05)
		Greybox.prop(self, rune, Vector3(x, 2.0, -2.05), Color(0.4, 0.9, 1.0), 3.0)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(-0.9, 1.35, 5.2)
	cam.look_at(Vector3(-0.9, 1.0, 0))
	cam.current = true
	turntable = Node3D.new()
	add_child(turntable)
	turntable.position = Vector3(0.0, 0.0, 0.0)
	turntable.rotation_degrees.y = 200.0


func _rebuild() -> void:
	if preview != null:
		preview.queue_free()
	var m := look.model_look(player_class, Game.base_class_look(player_class), options, Cosmetics.catalog)
	preview = ClassModel.new().build(player_class, m)
	turntable.add_child(preview)


# ------------------------------------------------------------ UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(380, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.1, 0.85)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	panel.add_child(box)
	box.add_child(_label("The Mirror" if Cosmetics.edit_mode else "Create your character", 24, Color(1, 0.88, 0.55)))
	box.add_child(_label("Name", 15))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Type a name"
	_name_edit.max_length = options.name_max_length + 4
	_name_edit.text = look.char_name
	_name_edit.text_changed.connect(func(t: String) -> void:
		look.char_name = t
		_refresh_ui())
	box.add_child(_name_edit)
	_name_error = _label("", 13, Color(1, 0.5, 0.45))
	box.add_child(_name_error)
	box.add_child(_label("Class" + ("  (change it at the class stones)" if Cosmetics.edit_mode else ""), 15))
	var classes := HBoxContainer.new()
	box.add_child(classes)
	for c: StringName in ClassData.IDS:
		var b := Button.new()
		b.text = Game.class_title(c)
		b.toggle_mode = true
		b.disabled = Cosmetics.edit_mode
		b.pressed.connect(set_class.bind(c))
		classes.add_child(b)
		_class_buttons[c] = b
	box.add_child(HSeparator.new())
	for row in ROWS:
		box.add_child(_choice_row(row[0], row[1], row[2]))
	box.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 8)
	box.add_child(buttons)
	var rnd := Button.new()
	rnd.text = "Random"
	rnd.pressed.connect(randomize_look)
	buttons.add_child(rnd)
	if Cosmetics.edit_mode:
		var cancel := Button.new()
		cancel.text = "Cancel"
		cancel.pressed.connect(Cosmetics.cancel_edit)
		buttons.add_child(cancel)
	_begin = Button.new()
	_begin.text = "Save" if Cosmetics.edit_mode else "Begin"
	_begin.pressed.connect(begin)
	buttons.add_child(_begin)
	box.add_child(_label("Drag or hold Q / E to turn. Everything here is free to change later at the Mirror.", 12, Color(0.65, 0.7, 0.75)))


func _choice_row(field: String, title: String, list_name: String) -> Control:
	var row := HBoxContainer.new()
	var t := _label(title, 15)
	t.custom_minimum_size.x = 120
	row.add_child(t)
	var prev := Button.new()
	prev.text = "<"
	prev.pressed.connect(step.bind(field, -1))
	row.add_child(prev)
	var val := _label("", 15, Color(1, 1, 1))
	val.custom_minimum_size.x = 150
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if options.get(list_name) is PackedColorArray:
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(150, 22)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		_swatches[field] = sw
	else:
		row.add_child(val)
	_value_labels[field] = val
	var next := Button.new()
	next.text = ">"
	next.pressed.connect(step.bind(field, 1))
	row.add_child(next)
	return row


func _label(text: String, size: int, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _refresh_ui() -> void:
	for c in _class_buttons:
		_class_buttons[c].button_pressed = c == player_class
	for row in ROWS:
		var idx := int(look.get(row[0]))
		var list = options.get(row[2])
		if _swatches.has(row[0]):
			_swatches[row[0]].color = look.skin_tones(player_class, options)[idx] if row[0] == "skin" else list[idx]
		else:
			_value_labels[row[0]].text = list[idx]
	var problem := CharacterLook.name_problem(look.char_name, options.name_min_length, options.name_max_length)
	_name_error.text = problem
	_begin.disabled = problem != ""


# ------------------------------------------------------------ actions (also used by the autotest)

## Moves one look choice forward or back through its list (K3).
func step(field: String, by: int) -> void:
	var n: int = options.counts()[field]
	_touched = true
	look.set(field, posmod(int(look.get(field)) + by, n))
	_rebuild()
	_refresh_ui()


func set_choice(field: String, index: int) -> void:
	_touched = true
	look.set(field, index)
	look.clamp_to(options)
	_rebuild()
	_refresh_ui()


func set_class(c: StringName) -> void:
	if Cosmetics.edit_mode:
		return
	player_class = c
	if not _touched:
		look.start_as(c)
	_rebuild()
	_refresh_ui()


func set_char_name(n: String) -> void:
	_name_edit.text = n
	look.char_name = n
	_refresh_ui()


## K4: rolls every look choice; name and class stay.
func randomize_look() -> void:
	_touched = true
	look.randomize_body(options, _rng)
	_rebuild()
	_refresh_ui()


## K5 / K6: save and enter the world (or go back from the Mirror).
func begin() -> void:
	if CharacterLook.name_problem(look.char_name, options.name_min_length, options.name_max_length) != "":
		return
	Cosmetics.finish_creation(look, player_class)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		turntable.rotation.y += event.relative.x * 0.01


func _process(delta: float) -> void:
	if _name_edit != null and _name_edit.has_focus():
		return
	if Input.is_key_pressed(KEY_Q):
		turntable.rotation.y -= delta * 2.0
	if Input.is_key_pressed(KEY_E):
		turntable.rotation.y += delta * 2.0

extends Node3D
## The character creation screen (cosmetics spec K1 to K6). Also the Mirror's look editor.
## Left: name, class and look choices. Right: a turntable preview that rebuilds on every change.

const ROWS: Array[Array] = [
	["build", "Build", "builds"], ["height", "Height", "heights"], ["skin", "Skin tone", "skin_tones"],
	["markings", "Face markings", "markings"], ["hair_style", "Hair", "hair_styles"],
	["hair_color", "Hair colour", "hair_colors"], ["beard", "Beard", "beards"],
]

var look: CharacterLook
var player_class: StringName = &"stormcaller"
var stage: CharacterStage
var preview: ClassModel:
	get:
		return stage.preview
var options: CreationOptions

var _name_edit: LineEdit
var _name_error: Label
var _begin: CourtButton
var _ui: Control
var _class_name: Label
var _class_line: Label
var _leaving: bool = false
var _class_buttons: Dictionary = {}
var _value_labels: Dictionary = {}
var _swatches: Dictionary = {}
## True once the player picked a look, so that changing class stops choosing one for them.
var _touched: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	MousePointer.show(get_viewport())
	options = Cosmetics.options
	if Cosmetics.edit_mode:
		look = CharacterLook.from_save(Cosmetics.look.to_save())
		player_class = Game.player_class
		_touched = true
	else:
		look = CharacterLook.new()
		look.randomize_body(options, _rng)
		look.start_as(player_class)
	look.clamp_to(options)
	stage = CharacterStage.new()
	add_child(stage)
	_build_ui()
	if not Cosmetics.edit_mode:
		TitleMusic.begin(get_tree())
	_rebuild()
	_refresh_ui()


func _rebuild() -> void:
	stage.show_character(player_class, look)


# ------------------------------------------------------------ UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var side := Control.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = 660
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(side)
	var dark := CourtStyle.shade(Vector2(0, 0), Vector2(1, 0), 0.88)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	side.add_child(dark)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 44
	box.offset_top = 40
	box.offset_right = -150
	box.offset_bottom = -30
	box.add_theme_constant_override(&"separation", 7)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(box)
	box.add_child(CourtStyle.heading("The Mirror" if Cosmetics.edit_mode else "Swear your vow", 47))
	var classes := HBoxContainer.new()
	classes.add_theme_constant_override(&"separation", 4)
	box.add_child(classes)
	for c: StringName in ClassData.IDS:
		var b := VowBadge.new().setup(c)
		b.disabled = Cosmetics.edit_mode
		b.pressed.connect(set_class.bind(c))
		classes.add_child(b)
		_class_buttons[c] = b
	_class_name = CourtStyle.heading("", 34)
	box.add_child(_class_name)
	_class_line = CourtStyle.plain("", 16, CourtStyle.PALE)
	box.add_child(_class_line)
	_space(box, 10)
	for row in ROWS:
		box.add_child(_choice_row(row[0], row[1], row[2]))
	_space(box, 10)
	box.add_child(CourtStyle.heading("Name", 24, CourtStyle.DIM))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Type a name"
	_name_edit.max_length = options.name_max_length + 4
	_name_edit.text = look.char_name
	_name_edit.add_theme_font_override(&"font", CourtStyle.letters())
	_name_edit.add_theme_font_size_override(&"font_size", 34)
	_name_edit.add_theme_color_override(&"font_color", CourtStyle.GOLD)
	_name_edit.add_theme_color_override(&"font_placeholder_color", Color(CourtStyle.DIM, 0.6))
	var line := StyleBoxFlat.new()
	line.bg_color = Color(CourtStyle.NIGHT, 0.55)
	line.border_color = Color(CourtStyle.GOLD, 0.6)
	line.border_width_bottom = 2
	line.content_margin_left = 10
	line.content_margin_top = 2
	line.content_margin_bottom = 4
	_name_edit.add_theme_stylebox_override(&"normal", line)
	_name_edit.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	_name_edit.text_changed.connect(func(t: String) -> void:
		look.char_name = t
		_refresh_ui())
	box.add_child(_name_edit)
	_name_error = CourtStyle.plain("", 15, CourtStyle.RED)
	box.add_child(_name_error)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var hint := CourtStyle.plain("Drag or hold Q / E to turn. Everything here is free to change later at the Mirror.", 14, CourtStyle.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 8)
	box.add_child(buttons)
	buttons.add_child(CourtButton.make("Random", 27, randomize_look))
	if Cosmetics.edit_mode:
		buttons.add_child(CourtButton.make("Cancel", 27, Cosmetics.cancel_edit))
	elif Game.store != null and not Game.store.ids().is_empty():
		# CH3: with other characters saved you can change your mind.
		buttons.add_child(CourtButton.make("Back", 27, _go_back))
	_begin = CourtButton.make("Save" if Cosmetics.edit_mode else "Begin", 32, begin, true)
	_begin.custom_minimum_size.x = 430
	_begin.anchor_left = 0.635
	_begin.anchor_right = 0.635
	_begin.anchor_top = 1.0
	_begin.anchor_bottom = 1.0
	_begin.offset_left = -215
	_begin.offset_right = 215
	_begin.offset_top = -112
	_begin.offset_bottom = -34
	_ui.add_child(_begin)


func _space(box: Control, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	box.add_child(gap)


func _choice_row(field: String, title: String, list_name: String) -> Control:
	var row := HBoxContainer.new()
	var t := CourtStyle.plain(title, 18, CourtStyle.DIM)
	t.custom_minimum_size.x = 140
	row.add_child(t)
	row.add_child(_arrow("<", field, -1))
	var val := CourtStyle.plain("", 18, CourtStyle.PALE)
	val.custom_minimum_size.x = 190
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if options.get(list_name) is PackedColorArray:
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(190, 18)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		_swatches[field] = sw
	else:
		row.add_child(val)
	_value_labels[field] = val
	row.add_child(_arrow(">", field, 1))
	return row


func _arrow(sign_text: String, field: String, by: int) -> CourtButton:
	var b := CourtButton.make(sign_text, 20, step.bind(field, by))
	b.custom_minimum_size = Vector2(44, 34)
	return b


func _refresh_ui() -> void:
	for c in _class_buttons:
		_class_buttons[c].set_pressed_no_signal(c == player_class)
	var mood := StageMood.of(player_class)
	_class_name.text = Game.class_title(player_class)
	_class_name.add_theme_color_override(&"font_color", mood.accent.lerp(CourtStyle.PALE, 0.25))
	_class_line.text = "Change it at Hawmoor's class stones" if Cosmetics.edit_mode else "%s  •  %s" % [ClassData.ROLE_TITLES[ClassData.of(player_class).role], mood.price]
	_begin.accent = mood.accent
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
	if Cosmetics.edit_mode or _leaving:
		return
	if c != player_class:
		TitleMusic.cue(get_tree(), "title_choose", -14.0)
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


func _go_back() -> void:
	if not _leaving:
		_leaving = true
		Curtain.cover(get_tree(), CourtStyle.NIGHT, 0.3, get_tree().change_scene_to_file.bind(Game.CHARACTER_SELECT), 0.5)


## K5 / K6: save and enter the world (or go back from the Mirror).
func begin() -> void:
	if _leaving or CharacterLook.name_problem(look.char_name, options.name_min_length, options.name_max_length) != "":
		return
	if Cosmetics.edit_mode:
		Cosmetics.finish_creation(look, player_class)
		return
	_leaving = true
	CourtStyle.appear(_ui, false, 0.35)
	CharacterSelect.walk_in(stage, Cosmetics.finish_creation.bind(look, player_class))

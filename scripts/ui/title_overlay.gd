class_name TitleOverlay
extends Control
## The words over the lake before the flight: the WYRDMARK title, and one line that says what to do
## (title-screen spec T2, T3).

signal begun

const LOGO := "res://assets/ui/title/wyrdmark.png"
const PARTS := "res://assets/ui/title/wyrdmark_parts.png"
const LINE := "Every vow has a price"

## Nothing answers before this is true, so a key held since the desktop doesn't skip the title.
var awake: bool = false

var _logo: TextureRect
var _ink: ShaderMaterial
var _line: Label
var _prompt: Label
var _corner: HBoxContainer
var _burn: Tween
var _beat: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo = TextureRect.new()
	_logo.texture = load(LOGO)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://assets/stage/title_logo.gdshader")
	_ink.set_shader_parameter("parts", load(PARTS))
	_ink.set_shader_parameter("grain", load(Scenery.GRAIN))
	_ink.set_shader_parameter("shown", 0.0)
	_logo.material = _ink
	_place(_logo, 0.03, 0.27, 0.57, 0.66)
	add_child(_logo)
	_line = CourtStyle.heading(LINE, 36, Color(0.86, 0.84, 0.78))
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_line, 0.03, 0.655, 0.57, 0.71)
	add_child(_line)
	_prompt = CourtStyle.heading(prompt_text(), 31, CourtStyle.GOLD)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_prompt, 0.03, 0.80, 0.57, 0.86)
	add_child(_prompt)
	_corner = HBoxContainer.new()
	_corner.add_theme_constant_override(&"separation", 10)
	_corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_corner.offset_right = -26
	_corner.offset_bottom = -18
	for b: CourtButton in [CourtButton.make("Settings", 23, Settings.open_menu), CourtButton.make("Quit game", 23, Net.quit_game)]:
		# The keyboard means "begin" here, so these two are for the mouse.
		b.focus_mode = Control.FOCUS_NONE
		_corner.add_child(b)
	add_child(_corner)
	for c: Control in [_line, _prompt, _corner]:
		c.modulate.a = 0.0


static func prompt_text() -> String:
	return "Press any button to cross the water" if not Input.get_connected_joypads().is_empty() else "Press any key to cross the water"


func _place(c: Control, left: float, top: float, right: float, bottom: float) -> void:
	c.anchor_left = left
	c.anchor_top = top
	c.anchor_right = right
	c.anchor_bottom = bottom


## The title burns itself into the air.
func show_title(slowly: bool = true) -> void:
	visible = true
	modulate.a = 1.0
	_ink.set_shader_parameter("flare", 0.0)
	var k := 1.0 if slowly else 0.35
	_burn = create_tween()
	_burn.tween_interval(0.9 * k)
	_burn.tween_method(func(t: float) -> void: _ink.set_shader_parameter("shown", t), 0.0, 1.0, 2.6 * k)
	CourtStyle.appear(_line, true, 1.2, 2.6 * k)
	CourtStyle.appear(_prompt, true, 1.0, 3.4 * k)
	CourtStyle.appear(_corner, true, 1.0, 3.4 * k)
	await get_tree().create_timer(0.5).timeout
	awake = true


func begin() -> void:
	if not awake:
		return
	awake = false
	_burn.kill()
	create_tween().tween_method(func(t: float) -> void:
		_ink.set_shader_parameter("flare", sin(t * PI) * 1.2)
		_ink.set_shader_parameter("shown", 1.0 - smoothstep(0.45, 1.0, t)), 0.0, 1.0, 1.3)
	for c: Control in [_line, _prompt, _corner]:
		CourtStyle.appear(c, false, 0.4)
	begun.emit()


func _process(delta: float) -> void:
	_beat += delta
	if awake and _prompt.modulate.a >= 0.99:
		_prompt.self_modulate.a = 0.72 + 0.28 * sin(_beat * 2.4)


func _unhandled_input(event: InputEvent) -> void:
	if not awake or not visible or Settings.menu != null and Settings.menu.visible:
		return
	var key := event as InputEventKey
	if (key != null and key.pressed and not key.echo and key.keycode != KEY_ESCAPE) \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventJoypadButton and event.pressed):
		get_viewport().set_input_as_handled()
		begin()

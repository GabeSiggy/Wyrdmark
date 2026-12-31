class_name SettingsMenu
extends CanvasLayer
## The settings menu (settings spec S1, S4 to S15), built in code like the HUD.
## Esc (with nothing to clear) or Start opens it. Tabs: General, Camera, Controls, Controller,
## Accessibility, Tutorial. Every change applies at once and is saved.

const FONT_SIZE := 17
const RUN_LOST := "Progress in this run is lost. Loot in your bag is safe."

var _root: Control
var _tabs: TabContainer
var _message: Label
var _key_buttons: Dictionary = {}
var _pad_buttons: Dictionary = {}
var _tutorial_status: Label
var _swatches: Array[ColorRect] = []
var _swatch_labels: Array[Label] = []
## While waiting for a key: the action and "key" or "pad".
var _capture_action: StringName = &""
var _capture_kind: String = ""
var _first_focus: Control = null
var _hub_button: Button
## The first click on "Exit to hub" only asks; the second one goes (S25).
var _hub_confirming: bool = false
var _character_button: Button
var _abilities_button: Button
var _admin_button: Button
var _character_confirming: bool = false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func open() -> void:
	_hub_confirming = false
	_character_confirming = false
	_refresh_hub_button()
	_refresh()
	visible = true
	_message.text = "Esc or Start closes this menu."
	if _first_focus != null:
		_first_focus.grab_focus.call_deferred()


func close() -> void:
	_capture_action = &""
	visible = false


# ---------------------------------------------------------------- building

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	_root.theme = theme
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.11, 0.97)
	sb.border_color = Color(0.45, 0.6, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(820, 600)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = "Menu"
	title.add_theme_font_size_override("font_size", 28)
	col.add_child(title)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_tabs)
	_build_general()
	_build_camera()
	_build_controls()
	_build_controller()
	_build_accessibility()
	_build_tutorial()
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD
	_message.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	col.add_child(_message)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	col.add_child(buttons)
	var resume := _button("Resume", func() -> void: Settings.close_menu())
	buttons.add_child(resume)
	_hub_button = _button("Exit to hub", _on_hub_pressed)
	buttons.add_child(_hub_button)
	_abilities_button = _button("Abilities", _on_abilities_pressed)
	buttons.add_child(_abilities_button)
	_character_button = _button("Change character", _on_character_pressed)
	buttons.add_child(_character_button)
	_admin_button = _button("Admin panel", _on_admin_pressed)
	buttons.add_child(_admin_button)
	var quit := _button("Quit game", Net.quit_game)
	buttons.add_child(quit)


# ---------------------------------------------------------------- exit to hub (S24 to S26)

## Hidden in Runewick itself and on screens without a character (character creation).
func _refresh_hub_button() -> void:
	var has_player := get_tree().get_first_node_in_group(&"player") != null
	_hub_button.visible = has_player and Net.current_scene_path() != Game.RUNEWICK
	_character_button.visible = has_player
	_abilities_button.visible = has_player
	_admin_button.visible = has_player
	_character_button.text = "Click again to leave" if _character_confirming else "Change character"
	if _hub_confirming:
		_hub_button.text = "Click again to leave"
	else:
		_hub_button.text = "Leave party, exit to hub" if Net.is_client() else "Exit to hub"


func _on_admin_pressed() -> void:
	Settings.close_menu()
	AdminPanel.show_in(get_tree())


## The way in for a controller, which has no button of its own for the ability screen.
func _on_abilities_pressed() -> void:
	Settings.close_menu()
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null and hud.loadout_screen != null:
		hud.loadout_screen.open()


## What the player gives up by leaving, or "" when there is nothing to warn about.
func _hub_warning() -> String:
	if Net.is_client():
		return "This leaves the party and takes you to Hawmoor on your own. Click again to go."
	var parts: Array[String] = []
	if Net.is_host():
		parts.append("Your whole party goes to Hawmoor with you.")
	if not Net.in_town():
		parts.append(RUN_LOST)
	if parts.is_empty():
		return ""
	return " ".join(parts) + " Click again to go."


func _on_hub_pressed() -> void:
	var warning := _hub_warning()
	if warning != "" and not _hub_confirming:
		_hub_confirming = true
		_character_confirming = false
		_message.text = warning
		_refresh_hub_button()
		return
	# Close first: this unpauses the game, so the hub doesn't load frozen.
	Settings.close_menu()
	Game.exit_to_hub()


## Back to the character select screen (specs/character-select CH6).
func _on_character_pressed() -> void:
	if Net.is_online():
		_message.text = "Leave the party first (%s), then change character." % Settings.key_for(&"toggle_party")
		return
	if not Net.in_town() and not _character_confirming:
		_character_confirming = true
		_hub_confirming = false
		_message.text = RUN_LOST + " Click again to go."
		_refresh_hub_button()
		return
	Settings.close_menu()
	Game.go_to_character_select()


func _page(name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	return box


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 36)
	b.pressed.connect(on_press)
	return b


func _row(parent: Control, label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(300, 0)
	row.add_child(l)
	return row


## A slider with its value shown beside it. `fmt` turns the value into text.
func _slider(parent: Control, label_text: String, lo: float, hi: float, step: float, getter: Callable, setter: Callable, fmt: Callable) -> HSlider:
	var row := _row(parent, label_text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(300, 28)
	s.value = getter.call()
	row.add_child(s)
	var v := Label.new()
	v.text = fmt.call(s.value)
	row.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		setter.call(x)
		v.text = fmt.call(x)
		Settings.apply(true))
	s.set_meta(&"getter", getter)
	s.set_meta(&"value_label", v)
	s.set_meta(&"fmt", fmt)
	if _first_focus == null:
		_first_focus = s
	return s


func _check(parent: Control, label_text: String, getter: Callable, setter: Callable) -> CheckButton:
	var row := _row(parent, label_text)
	var c := CheckButton.new()
	c.button_pressed = getter.call()
	row.add_child(c)
	c.toggled.connect(func(on: bool) -> void:
		setter.call(on)
		Settings.apply(true))
	c.set_meta(&"getter", getter)
	return c


func _options(parent: Control, label_text: String, names: Array[String], getter: Callable, setter: Callable) -> OptionButton:
	var row := _row(parent, label_text)
	var o := OptionButton.new()
	for n in names:
		o.add_item(n)
	o.selected = getter.call()
	o.custom_minimum_size = Vector2(240, 32)
	row.add_child(o)
	o.item_selected.connect(func(i: int) -> void:
		setter.call(i)
		Settings.apply(true)
		_refresh_swatches())
	o.set_meta(&"getter", getter)
	return o


func _pct(x: float) -> String:
	return "%d%%" % int(round(x * 100.0))


func _build_general() -> void:
	var t := Settings.tuning
	var d := Settings.data
	var page := _page("General")
	_slider(page, "UI scale", t.ui_scale_min, t.ui_scale_max, t.ui_scale_step, func() -> float: return d.ui_scale, func(x: float) -> void: d.ui_scale = x, _pct)
	_slider(page, "Mouse sensitivity", t.mouse_sensitivity_min, t.mouse_sensitivity_max, 0.05, func() -> float: return d.mouse_sensitivity, func(x: float) -> void: d.mouse_sensitivity = x, _pct)
	_slider(page, "Sound volume", 0.0, 1.0, 0.05, func() -> float: return d.sound_volume, func(x: float) -> void: d.sound_volume = x, _pct)
	_check(page, "Invert mouse up and down", func() -> bool: return d.invert_mouse_y, func(on: bool) -> void: d.invert_mouse_y = on)
	_check(page, "Fullscreen", func() -> bool: return d.fullscreen, func(on: bool) -> void: d.fullscreen = on)
	_check(page, "V-Sync (smoother, caps frame rate to the screen)", func() -> bool: return d.vsync, func(on: bool) -> void: d.vsync = on)
	_options(page, "Graphics quality (lower is faster)", Graphics.titles(), func() -> int: return d.graphics, func(i: int) -> void: d.graphics = i)
	_check(page, "Extra scenery: grass, mist, light beams and soft shading (turn off on a slow laptop)", func() -> bool: return d.extra_scenery, func(on: bool) -> void: d.extra_scenery = on)
	_check(page, "Show frame rate (FPS) in the corner", func() -> bool: return d.show_fps, func(on: bool) -> void: d.show_fps = on)
	_check(page, "Show the compass in town", func() -> bool: return d.show_compass, func(on: bool) -> void: d.show_compass = on)
	_check(page, "Show the controls panel (%s) when a level starts" % Settings.key_for(&"toggle_help"), func() -> bool: return d.show_help_on_start, func(on: bool) -> void: d.show_help_on_start = on)
	_check(page, "Hold an ability's key to see its zone, let go to use it", func() -> bool: return d.hold_to_aim, func(on: bool) -> void: d.hold_to_aim = on)
	_options(page, "Spell hits", SettingsData.HIT_LOOK_NAMES, func() -> int: return d.hit_look, func(i: int) -> void: d.hit_look = i)


func _build_camera() -> void:
	var t := Settings.tuning
	var d := Settings.data
	var page := _page("Camera")
	_check(page, "First person (this session)  [%s]" % Settings.key_for(&"toggle_perspective"), func() -> bool: return Settings.first_person, func(on: bool) -> void: Settings.first_person = on)
	_slider(page, "First-person vertical FOV", t.fov_min, t.fov_max, 1.0, func() -> float: return Settings.eye_fov, func(x: float) -> void: Settings.eye_fov = x, func(x: float) -> String: return "%d°" % int(x))
	_slider(page, "First-person head bob and landing", 0, 1, 0.05, func() -> float: return d.eye_bob, func(x: float) -> void: d.eye_bob = x, _pct)
	_slider(page, "First-person sway", 0, 1, 0.05, func() -> float: return d.eye_sway, func(x: float) -> void: d.eye_sway = x, _pct)
	_slider(page, "Third-person field of view", t.fov_min, t.fov_max, 1.0, func() -> float: return d.fov, func(x: float) -> void: d.fov = x, func(x: float) -> String: return "%d°" % int(x))
	_check(page, "After looking around, drift back behind me while I walk", func() -> bool: return d.recenter_camera, func(on: bool) -> void: d.recenter_camera = on)
	_slider(page, "Drift speed", t.recenter_speed_min, t.recenter_speed_max, 5.0, func() -> float: return d.recenter_speed, func(x: float) -> void: d.recenter_speed = x, func(x: float) -> String: return "%d° a second" % int(x))
	_check(page, "Cinematic action camera (%s)" % Settings.key_for(&"toggle_action_camera"), func() -> bool: return d.cinematic_action_camera, func(on: bool) -> void: d.cinematic_action_camera = on)
	var help := Label.new()
	help.text = "Hold left click to attack. First person uses a steady eye-level view without shake. Your view and first-person FOV reset on restart. Cinematic zoom and shoulder offset apply only in third person."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	page.add_child(help)


func _build_controls() -> void:
	var page := _page("Controls")
	var help := Label.new()
	help.text = "Click a key, then press the new key or controller button. Esc cancels. If another action already uses it, the two swap."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	page.add_child(help)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	for h: String in ["Action", "Keyboard", "Controller"]:
		var l := Label.new()
		l.text = h
		l.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
		grid.add_child(l)
	for row: Array in InputSetup.REBINDABLE:
		var action: StringName = row[0]
		var l := Label.new()
		l.text = row[1]
		l.custom_minimum_size = Vector2(280, 0)
		grid.add_child(l)
		var kb := _button("", func() -> void: _start_capture(action, "key"))
		kb.custom_minimum_size = Vector2(200, 32)
		grid.add_child(kb)
		_key_buttons[action] = kb
		var pb := _button("", func() -> void: _start_capture(action, "pad"))
		pb.custom_minimum_size = Vector2(200, 32)
		grid.add_child(pb)
		_pad_buttons[action] = pb
	page.add_child(_button("Reset controls", func() -> void:
		Settings.reset_controls()
		_message.text = "Controls are back to the defaults."
		_refresh()))


func _build_controller() -> void:
	var t := Settings.tuning
	var d := Settings.data
	var page := _page("Controller")
	var help := Label.new()
	help.text = "Left stick moves, right stick looks. A jumps, X Y RB LB RT LT are bar slots 1 to 6, D-pad up/right/left are slots 7/9/10, B dashes, D-pad down interacts, R3 targets, Start opens this menu. Change any of them on the Controls tab."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	page.add_child(help)
	_slider(page, "Look speed", t.pad_look_speed_min, t.pad_look_speed_max, 0.05, func() -> float: return d.pad_look_speed, func(x: float) -> void: d.pad_look_speed = x, _pct)
	_check(page, "Invert look up and down", func() -> bool: return d.invert_pad_y, func(on: bool) -> void: d.invert_pad_y = on)
	_slider(page, "Stick deadzone (ignore small pushes)", t.deadzone_min, t.deadzone_max, 0.01, func() -> float: return d.deadzone, func(x: float) -> void: d.deadzone = x, _pct)


func _build_accessibility() -> void:
	var t := Settings.tuning
	var d := Settings.data
	var page := _page("Accessibility")
	_options(page, "Telegraph colours", t.palette_names, func() -> int: return d.telegraph_palette, func(i: int) -> void: d.telegraph_palette = i)
	_check(page, "Symbols in telegraphs ( !  < >  v  ~ )", func() -> bool: return d.telegraph_symbols, func(on: bool) -> void: d.telegraph_symbols = on)
	_options(page, "Tooltip text size", t.tooltip_size_names, func() -> int: return d.tooltip_size, func(i: int) -> void: d.tooltip_size = i)
	var preview := Label.new()
	preview.text = "Telegraph preview:"
	page.add_child(preview)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	var meanings := ["get out", "move away from others", "it's on you: move", "the level (waves)"]
	for k in t.kind_names.size():
		var box := VBoxContainer.new()
		row.add_child(box)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(150, 44)
		box.add_child(sw)
		var sym := Label.new()
		sym.set_anchors_preset(Control.PRESET_FULL_RECT)
		sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sym.add_theme_font_size_override("font_size", 24)
		sym.add_theme_color_override("font_color", Color.BLACK)
		sw.add_child(sym)
		var name_label := Label.new()
		name_label.text = "%s: %s" % [t.kind_names[k], meanings[k] if k < meanings.size() else ""]
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		name_label.custom_minimum_size = Vector2(150, 0)
		name_label.add_theme_font_size_override("font_size", 14)
		box.add_child(name_label)
		_swatches.append(sw)
		_swatch_labels.append(sym)


func _build_tutorial() -> void:
	var page := _page("Tutorial")
	_tutorial_status = Label.new()
	_tutorial_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	page.add_child(_tutorial_status)
	page.add_child(_button("Start the tutorial again", func() -> void:
		Settings.restart_tutorial()
		_refresh()
		_message.text = "The tutorial starts again in the Training Yard."))
	page.add_child(_button("Skip the tutorial", func() -> void:
		Settings.skip_tutorial()
		_refresh()
		_message.text = "Tutorial skipped. You can start it again here any time."))


# ---------------------------------------------------------------- refresh

func _refresh() -> void:
	for action: StringName in _key_buttons:
		var keys: Array = Settings.data.bindings[action]["keys"]
		(_key_buttons[action] as Button).text = InputSetup.key_list_name(keys) if not keys.is_empty() else "-"
		(_pad_buttons[action] as Button).text = InputSetup.pad_name(Settings.data.bindings[action]["pad"])
	if _capture_action != &"":
		var b: Button = (_key_buttons if _capture_kind == "key" else _pad_buttons)[_capture_action]
		b.text = "Press a key..." if _capture_kind == "key" else "Press a button..."
	match Settings.data.tutorial_state:
		&"done":
			_tutorial_status.text = "You finished the tutorial."
		&"skipped":
			_tutorial_status.text = "You skipped the tutorial."
		_:
			_tutorial_status.text = "The tutorial runs in the Training Yard: about 5 minutes on moving, targeting, your rotation, dodging and interrupts."
	_refresh_swatches()
	_refresh_controls(_root)


## Puts sliders and toggles back in step with the data (after Reset or a load).
func _refresh_controls(n: Node) -> void:
	for c in n.get_children():
		if c.has_meta(&"getter"):
			var g: Callable = c.get_meta(&"getter")
			if c is HSlider:
				(c as HSlider).set_value_no_signal(g.call())
				var fmt: Callable = c.get_meta(&"fmt")
				(c.get_meta(&"value_label") as Label).text = fmt.call((c as HSlider).value)
			elif c is CheckButton:
				(c as CheckButton).set_pressed_no_signal(g.call())
			elif c is OptionButton:
				(c as OptionButton).selected = g.call()
		_refresh_controls(c)


func _refresh_swatches() -> void:
	for k in _swatches.size():
		_swatches[k].color = Settings.telegraph_color(k)
		var sym := Settings.telegraph_symbol(k)
		_swatch_labels[k].text = sym


# ---------------------------------------------------------------- capturing a key (S4 to S6)

func _start_capture(action: StringName, kind: String) -> void:
	_capture_action = action
	_capture_kind = kind
	_message.text = "Press the new %s for %s. Esc cancels." % ["key" if kind == "key" else "controller button", InputSetup.display_name(action)]
	_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _capture_action != &"":
		_capture(event)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		Settings.close_menu()


func _capture(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := event as InputEventKey
		var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
		get_viewport().set_input_as_handled()
		if code == KEY_ESCAPE:
			_message.text = "Cancelled."
		elif _capture_kind == "key":
			_message.text = Settings.bind_key(_capture_action, code)["message"]
		else:
			return
		_capture_action = &""
		_refresh()
	elif _capture_kind == "pad":
		var pad := InputSetup.pad_from_event(event)
		if pad.is_empty():
			return
		get_viewport().set_input_as_handled()
		_message.text = Settings.bind_pad(_capture_action, pad)["message"]
		_capture_action = &""
		_refresh()
	elif event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

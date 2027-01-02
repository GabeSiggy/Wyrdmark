extends Node

## Local comparison mode. Survives level changes without changing a saved profile.
var first_person := OS.get_cmdline_user_args().has("--first-person")
var eye_fov := 80.0
## Autoload "Settings" (loads after Game): the player's settings, the settings menu, and which
## device (keyboard or controller) they used last. Settings and onboarding spec S1 to S15.
## Values live in SettingsData; ranges and palettes in res://data/ui/settings_tuning.tres.

signal changed
signal menu_opened
signal menu_closed
## The tutorial was skipped or restarted from the menu.
signal tutorial_changed
## Keyboard and mouse vs controller: bar labels and tutorial text follow the last one used.
signal device_changed(using_pad: bool)

const SAVE_PATH := "user://wyrdmark_settings.cfg"
## Autotests use their own file so they never touch your real settings.
const AUTOTEST_SAVE_PATH := "user://wyrdmark_settings_autotest.cfg"

var tuning: SettingsTuning
var data: SettingsData
var using_pad: bool = false
var menu: SettingsMenu = null
var _frame_rate: FrameRateLabel = null
var _paused_by_menu: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tuning = load("res://data/ui/settings_tuning.tres") as SettingsTuning
	data = SettingsData.from_defaults(tuning)
	load_settings()
	apply()


func save_path() -> String:
	return AUTOTEST_SAVE_PATH if SaveFile.is_test_run() else SAVE_PATH


func load_settings() -> void:
	if SaveFile.is_test_run():
		# Autotests start from the defaults, without the tutorial unless they test it.
		if not ("--autotest=tutorial" in OS.get_cmdline_user_args()):
			data.tutorial_state = &"skipped"
		return
	data.read_from(SaveFile.read(SAVE_PATH), tuning)


func save() -> void:
	var cfg := ConfigFile.new()
	data.write_to(cfg)
	SaveFile.write(cfg, save_path())


## Applies every setting to the running game, saves, and tells listeners (HUD, telegraphs, player).
func apply(save_too: bool = false) -> void:
	data.clamp_all(tuning)
	InputSetup.apply(data.bindings, data.deadzone)
	var root := get_tree().root
	root.content_scale_factor = data.ui_scale * tuning.ui_base_scale
	AudioServer.set_bus_mute(0, data.sound_volume <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(data.sound_volume, 0.001)))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if data.fullscreen != is_full:
			DisplayServer.window_set_mode(want)
		var vs := DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != vs:
			DisplayServer.window_set_vsync_mode(vs)
	Graphics.apply(get_tree())
	get_tree().set_group(&"scenery_extra", &"visible", data.extra_scenery)
	if data.show_fps and _frame_rate == null:
		_frame_rate = FrameRateLabel.new()
		add_child(_frame_rate)
	elif not data.show_fps and _frame_rate != null:
		_frame_rate.queue_free()
		_frame_rate = null
	if save_too:
		save()
	changed.emit()


# ---------------------------------------------------------------- values other scripts read

## Camera turn per pixel of mouse movement (S11).
func mouse_turn_per_pixel() -> float:
	return tuning.mouse_radians_per_pixel * data.mouse_sensitivity


## Camera turn per second with the right stick fully pushed (S10).
func pad_turn_per_second() -> float:
	return tuning.pad_look_radians_per_second * data.pad_look_speed


func tooltip_font_size() -> int:
	return tuning.tooltip_font_sizes[clampi(data.tooltip_size, 0, tuning.tooltip_font_sizes.size() - 1)]


## The colour for a telegraph kind in the chosen palette (S13).
func telegraph_color(kind: int) -> Color:
	var pal := tuning.palette(data.telegraph_palette)
	return pal[clampi(kind, 0, pal.size() - 1)]


func telegraph_symbol(kind: int) -> String:
	if not data.telegraph_symbols:
		return ""
	return tuning.kind_symbols[clampi(kind, 0, tuning.kind_symbols.size() - 1)]


## The key (or controller button, if that's what you used last) for an action.
func key_for(action: StringName) -> String:
	return InputSetup.label(action, using_pad)


## The same, short enough for the corner of an icon: "D-pad left" becomes "Left".
func key_badge(action: StringName) -> String:
	var text := key_for(action)
	return text.trim_prefix("D-pad ").capitalize() if text.begins_with("D-pad ") else text


# ---------------------------------------------------------------- rebinding (S4 to S7)

func bind_key(action: StringName, keycode: int) -> Dictionary:
	var r := InputSetup.bind_key(data.bindings, action, keycode)
	if r["ok"]:
		apply(true)
	return r


func bind_pad(action: StringName, pad: Dictionary) -> Dictionary:
	var r := InputSetup.bind_pad(data.bindings, action, pad)
	if r["ok"]:
		apply(true)
	return r


func reset_controls() -> void:
	data.bindings = InputSetup.defaults()
	apply(true)


# ---------------------------------------------------------------- tutorial (S16)

func tutorial_active() -> bool:
	return data.tutorial_state == &""


func skip_tutorial() -> void:
	data.tutorial_state = &"skipped"
	save()
	tutorial_changed.emit()


func finish_tutorial() -> void:
	data.tutorial_state = &"done"
	save()


func restart_tutorial() -> void:
	data.tutorial_state = &""
	save()
	tutorial_changed.emit()


# ---------------------------------------------------------------- menu (S1)

func is_menu_open() -> bool:
	return menu != null and is_instance_valid(menu) and menu.visible


func open_menu() -> void:
	if is_menu_open():
		return
	if menu == null or not is_instance_valid(menu):
		menu = SettingsMenu.new()
		add_child(menu)
	menu.open()
	MousePointer.show(get_viewport())
	# Solo pauses; a group game keeps running (A151).
	if Game.party_size <= 1 and not Net.is_online() and not get_tree().paused:
		get_tree().paused = true
		_paused_by_menu = true
	menu_opened.emit()


func close_menu() -> void:
	if not is_menu_open():
		return
	menu.close()
	if _paused_by_menu:
		get_tree().paused = false
		_paused_by_menu = false
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null and p.has_method(&"_update_mouse_mode"):
		p.call(&"_update_mouse_mode")
	menu_closed.emit()


func toggle_menu() -> void:
	if is_menu_open():
		close_menu()
	else:
		open_menu()


func _input(event: InputEvent) -> void:
	# Remember the last device used, so labels can show "RB" instead of "3".
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	var kbm := event is InputEventKey or event is InputEventMouseButton
	if (pad and not using_pad) or (kbm and using_pad):
		using_pad = pad
		device_changed.emit(using_pad)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_menu"):
		toggle_menu()
		get_viewport().set_input_as_handled()

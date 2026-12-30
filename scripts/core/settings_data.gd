class_name SettingsData
extends RefCounted
## The player's settings as plain values, with clamping and save/load (settings spec S2, S3).
## No scene nodes here, so it is unit tested. The Settings autoload applies these to the game.

var ui_scale: float = 1.0
var mouse_sensitivity: float = 1.0
var invert_mouse_y: bool = false
var fov: float = 70.0
## After a free look, drift back behind the character while walking (S31).
var recenter_camera: bool = true
## Degrees per second.
var recenter_speed: float = 60.0
## The action camera (V) uses the low, close over-the-shoulder view (action camera spec AC2).
var cinematic_action_camera: bool = true
var eye_bob := 0.65
var eye_sway := 0.55
## Loudness of every sound: 0 is silent, 1 is full (S27).
var sound_volume: float = 1.0
var fullscreen: bool = false
var vsync: bool = true
## Grass, smoke, mist and birds (environment-art spec E6). Off helps a slow laptop.
var extra_scenery: bool = true
## S32: 0 Low, 1 Medium, 2 High.
var graphics: int = Graphics.HIGH
## S29: frames per second in the corner.
var show_fps: bool = false
var show_help_on_start: bool = true
## Hold an ability's key to see its zone, let go to use it (combat look spec CL4).
var hold_to_aim: bool = true
## HitLook.Style: 0 today, 1 one flash, 2 own marks (CL20).
var hit_look: int = 0
const HIT_LOOK_NAMES: Array[String] = ["Today", "One flash (B)", "Own marks (C)"]
## The strip at the top of the screen in town (town-compass spec TC7).
var show_compass: bool = true
var pad_look_speed: float = 1.0
var invert_pad_y: bool = false
var deadzone: float = 0.2
## Index into SettingsTuning.tooltip_font_sizes.
var tooltip_size: int = 1
## 0 Standard, 1 Colour-blind safe, 2 High contrast.
var telegraph_palette: int = 0
var telegraph_symbols: bool = true
## &"" (not started), &"done" or &"skipped".
var tutorial_state: StringName = &""
## See InputSetup: action -> {"keys": [...], "pad": {...}}.
var bindings: Dictionary = {}


static func from_defaults(t: SettingsTuning) -> SettingsData:
	var s := SettingsData.new()
	s.reset_general(t)
	s.bindings = InputSetup.defaults()
	return s


## Everything but bindings and the tutorial back to the defaults.
func reset_general(t: SettingsTuning) -> void:
	ui_scale = t.ui_scale_default
	mouse_sensitivity = t.mouse_sensitivity_default
	invert_mouse_y = false
	fov = t.fov_default
	recenter_camera = true
	cinematic_action_camera = true
	eye_bob = 0.65
	eye_sway = 0.55
	recenter_speed = t.recenter_speed_default
	sound_volume = 1.0
	fullscreen = false
	vsync = true
	extra_scenery = true
	graphics = Graphics.first_guess()
	show_fps = false
	show_help_on_start = true
	hold_to_aim = true
	hit_look = 0
	show_compass = true
	pad_look_speed = t.pad_look_speed_default
	invert_pad_y = false
	deadzone = t.deadzone_default
	tooltip_size = t.tooltip_size_default
	telegraph_palette = 0
	telegraph_symbols = true


## Keeps every number inside its allowed range (S3).
func clamp_all(t: SettingsTuning) -> void:
	ui_scale = clampf(ui_scale, t.ui_scale_min, t.ui_scale_max)
	mouse_sensitivity = clampf(mouse_sensitivity, t.mouse_sensitivity_min, t.mouse_sensitivity_max)
	fov = clampf(fov, t.fov_min, t.fov_max)
	eye_bob = clampf(eye_bob, 0.0, 1.0)
	eye_sway = clampf(eye_sway, 0.0, 1.0)
	recenter_speed = clampf(recenter_speed, t.recenter_speed_min, t.recenter_speed_max)
	sound_volume = clampf(sound_volume, 0.0, 1.0)
	pad_look_speed = clampf(pad_look_speed, t.pad_look_speed_min, t.pad_look_speed_max)
	deadzone = clampf(deadzone, t.deadzone_min, t.deadzone_max)
	tooltip_size = clampi(tooltip_size, 0, t.tooltip_font_sizes.size() - 1)
	hit_look = clampi(hit_look, 0, HIT_LOOK_NAMES.size() - 1)


	graphics = clampi(graphics, 0, Graphics.FILES.size() - 1)
	telegraph_palette = clampi(telegraph_palette, 0, t.palette_names.size() - 1)


func write_to(cfg: ConfigFile) -> void:
	cfg.set_value("display", "ui_scale", ui_scale)
	cfg.set_value("display", "fov", fov)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync", vsync)
	cfg.set_value("display", "extra_scenery", extra_scenery)
	cfg.set_value("display", "graphics", graphics)
	cfg.set_value("display", "show_fps", show_fps)
	cfg.set_value("display", "show_help_on_start", show_help_on_start)
	cfg.set_value("combat", "hold_to_aim", hold_to_aim)
	cfg.set_value("combat", "hit_look", hit_look)
	cfg.set_value("display", "show_compass", show_compass)
	cfg.set_value("camera", "recenter", recenter_camera)
	cfg.set_value("camera", "cinematic_action", cinematic_action_camera)
	cfg.set_value("camera", "eye_bob", eye_bob)
	cfg.set_value("camera", "eye_sway", eye_sway)
	cfg.set_value("camera", "recenter_speed", recenter_speed)
	cfg.set_value("sound", "volume", sound_volume)
	cfg.set_value("mouse", "sensitivity", mouse_sensitivity)
	cfg.set_value("mouse", "invert_y", invert_mouse_y)
	cfg.set_value("controller", "look_speed", pad_look_speed)
	cfg.set_value("controller", "invert_y", invert_pad_y)
	cfg.set_value("controller", "deadzone", deadzone)
	cfg.set_value("accessibility", "tooltip_size", tooltip_size)
	cfg.set_value("accessibility", "telegraph_palette", telegraph_palette)
	cfg.set_value("accessibility", "telegraph_symbols", telegraph_symbols)
	cfg.set_value("tutorial", "state", String(tutorial_state))
	cfg.set_value("controls", "bindings", InputSetup.to_save(bindings))


func read_from(cfg: ConfigFile, t: SettingsTuning) -> void:
	ui_scale = float(cfg.get_value("display", "ui_scale", ui_scale))
	fov = float(cfg.get_value("display", "fov", fov))
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	vsync = bool(cfg.get_value("display", "vsync", vsync))
	extra_scenery = bool(cfg.get_value("display", "extra_scenery", extra_scenery))
	graphics = int(cfg.get_value("display", "graphics", graphics))
	show_fps = bool(cfg.get_value("display", "show_fps", show_fps))
	show_help_on_start = bool(cfg.get_value("display", "show_help_on_start", show_help_on_start))
	hold_to_aim = bool(cfg.get_value("combat", "hold_to_aim", hold_to_aim))
	hit_look = int(cfg.get_value("combat", "hit_look", hit_look))
	show_compass = bool(cfg.get_value("display", "show_compass", show_compass))
	cinematic_action_camera = bool(cfg.get_value("camera", "cinematic_action", cinematic_action_camera))
	eye_bob = float(cfg.get_value("camera", "eye_bob", eye_bob))
	eye_sway = float(cfg.get_value("camera", "eye_sway", eye_sway))
	recenter_camera = bool(cfg.get_value("camera", "recenter", recenter_camera))
	recenter_speed = float(cfg.get_value("camera", "recenter_speed", recenter_speed))
	sound_volume = float(cfg.get_value("sound", "volume", sound_volume))
	mouse_sensitivity = float(cfg.get_value("mouse", "sensitivity", mouse_sensitivity))
	invert_mouse_y = bool(cfg.get_value("mouse", "invert_y", invert_mouse_y))
	pad_look_speed = float(cfg.get_value("controller", "look_speed", pad_look_speed))
	invert_pad_y = bool(cfg.get_value("controller", "invert_y", invert_pad_y))
	deadzone = float(cfg.get_value("controller", "deadzone", deadzone))
	tooltip_size = int(cfg.get_value("accessibility", "tooltip_size", tooltip_size))
	telegraph_palette = int(cfg.get_value("accessibility", "telegraph_palette", telegraph_palette))
	telegraph_symbols = bool(cfg.get_value("accessibility", "telegraph_symbols", telegraph_symbols))
	var ts := String(cfg.get_value("tutorial", "state", ""))
	tutorial_state = StringName(ts) if ts in ["", "done", "skipped"] else &""
	var saved = cfg.get_value("controls", "bindings", {})
	bindings = InputSetup.from_save(saved if saved is Dictionary else {})
	clamp_all(t)

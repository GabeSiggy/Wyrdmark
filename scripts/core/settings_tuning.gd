class_name SettingsTuning
extends Resource
## Ranges, defaults and colours for the settings menu (res://data/ui/settings_tuning.tres).
## Settings and onboarding spec S3, S8, S10, S11, S13, S14 and S20.

@export_group("UI scale (S8)")
## The size "100%" really is. Gabriel (2026-12-24): everything was too big, so the whole UI is
## drawn at this size and the player's slider multiplies it. Applies to old saves too.
@export var ui_base_scale: float = 0.8
@export var ui_scale_default: float = 1.0
@export var ui_scale_min: float = 0.75
@export var ui_scale_max: float = 1.3
@export var ui_scale_step: float = 0.05

@export_group("Mouse (S11)")
## Radians of turn per pixel of mouse movement, at 100% sensitivity.
@export var mouse_radians_per_pixel: float = 0.005
@export var mouse_sensitivity_default: float = 1.0
@export var mouse_sensitivity_min: float = 0.2
@export var mouse_sensitivity_max: float = 3.0
## Free look (S28 to S30): how far you drag with left held before the pointer hides, in pixels.
@export var free_look_drag_pixels: float = 6.0
## How fast the camera drifts back behind you while you walk after a free look, in degrees per
## second (S31). WoW's own speed is 180.
@export var recenter_speed_default: float = 60.0
@export var recenter_speed_min: float = 15.0
@export var recenter_speed_max: float = 240.0
@export var fov_default: float = 70.0
@export var fov_min: float = 55.0
@export var fov_max: float = 100.0

@export_group("Controller (S9, S10)")
## Radians per second of camera turn with the right stick pushed all the way, at 100% look speed.
@export var pad_look_radians_per_second: float = 3.0
@export var pad_look_speed_default: float = 1.0
@export var pad_look_speed_min: float = 0.3
@export var pad_look_speed_max: float = 3.0
@export var deadzone_default: float = 0.2
@export var deadzone_min: float = 0.05
@export var deadzone_max: float = 0.5

@export_group("Tooltips (S12)")
@export var tooltip_size_names: Array[String] = ["Small", "Normal", "Large"]
@export var tooltip_font_sizes: Array[int] = [13, 16, 20]
@export var tooltip_size_default: int = 1

@export_group("Telegraphs (S13 to S15)")
## Palette order: Standard, Colour-blind safe, High contrast.
@export var palette_names: Array[String] = ["Standard", "Colour-blind safe", "High contrast"]
## One colour per telegraph kind, in Telegraph.Kind order: Danger, Spread, Mark, Hazard.
@export var palette_standard: Array[Color] = [Color(1.0, 0.2, 0.1), Color(1.0, 0.9, 0.3), Color(0.9, 0.9, 1.0), Color(0.3, 0.6, 1.0)]
## Okabe-Ito colours: vermilion, yellow, reddish purple, blue.
@export var palette_colour_blind: Array[Color] = [Color(0.835, 0.369, 0.0), Color(0.941, 0.894, 0.259), Color(0.8, 0.475, 0.655), Color(0.0, 0.447, 0.698)]
## Magenta, yellow, white, cyan: as far apart as screen colours get.
@export var palette_high_contrast: Array[Color] = [Color(1.0, 0.0, 0.85), Color(1.0, 0.95, 0.0), Color(1.0, 1.0, 1.0), Color(0.0, 0.95, 1.0)]
## Ground symbols per kind (S15).
@export var kind_symbols: Array[String] = ["!", "< >", "v", "~"]
@export var kind_names: Array[String] = ["Danger", "Spread", "Mark", "Hazard"]
## Edge thickness in metres, and how see-through the edge is (0 clear, 1 solid).
@export var edge_width: float = 0.18
@export var edge_alpha: float = 0.95
## The fill gets this much alpha (outline) and this much as it fills up.
@export var area_alpha: float = 0.18
@export var fill_alpha: float = 0.45


func palette(index: int) -> Array[Color]:
	match index:
		1:
			return palette_colour_blind
		2:
			return palette_high_contrast
	return palette_standard

class_name SceneryMood
extends Resource
## One place's light and air: sky colours, sun, fog and glow. The files are in data/scenery/.
## Change a colour there and start the game to see it; no code needed (environment-art spec E3).

@export_group("Sky")
@export var sky_top := Color(0.1, 0.14, 0.3)
@export var sky_middle := Color(0.4, 0.35, 0.45)
@export var sky_horizon := Color(0.9, 0.6, 0.45)
@export var sky_below := Color(0.1, 0.12, 0.15)
@export var cloud_light := Color(0.95, 0.7, 0.6)
@export var cloud_dark := Color(0.3, 0.28, 0.4)
@export_range(0.0, 1.0) var cloud_cover: float = 0.5
@export_range(0.0, 1.0) var stars: float = 0.0

@export_group("Sun or moon")
@export var sun_color := Color(1.0, 0.9, 0.75)
@export var sun_energy: float = 1.2
## Degrees: x is how high (more negative = higher), y is the compass direction.
@export var sun_angle := Vector2(-35, -40)
@export var sun_glow: float = 1.0

## Cloud shadows drifting over the ground: 0 = none, 1 = strong. Leave at 0 underground.
@export_range(0.0, 1.0) var cloud_shadows: float = 0.0

@export_group("Air")
@export var ambient_color := Color(0.5, 0.55, 0.7)
@export var ambient_energy: float = 0.6
@export var fog_color := Color(0.6, 0.6, 0.65)
@export var fog_density: float = 0.004
## How much the fog hides the sky (0 to 1).
@export var fog_on_sky: float = 0.15

## Air that shows beams of light and glows round fires: 0.005 is a clear day, 0.03 a dusty tomb.
@export var haze: float = 0.01
@export var haze_color := Color(0.78, 0.83, 0.9)

@export_group("Picture")
@export var exposure: float = 1.0
@export var saturation: float = 1.08
@export var contrast: float = 1.04


## A mood `t` of the way from `a` to `b` (0 to 1).
static func blend(a: SceneryMood, b: SceneryMood, t: float) -> SceneryMood:
	var out := SceneryMood.new()
	for p in out.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["usage"] & PROPERTY_USAGE_STORAGE:
			out.set(p["name"], lerp(a.get(p["name"]), b.get(p["name"]), t))
	return out

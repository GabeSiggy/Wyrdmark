class_name MoodPath
extends Node
## Blends the air (fog, tint, brightness) from one mood to the next as the camera walks along -Z,
## so each part of a dungeon has its own feeling without a loading screen (environment-art spec E5).

## How many metres before and after a border the change is spread over.
const BLEND := 9.0

var environment: Environment
## Each stop is [z where it starts, SceneryMood], in walking order (z going down).
var stops: Array = []
var _last_z: float = INF


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or environment == null or stops.is_empty():
		return
	var z := cam.global_position.z
	if absf(z - _last_z) < 0.05:
		return
	_last_z = z
	var i := 0
	while i < stops.size() - 1 and z < float(stops[i + 1][0]) + BLEND:
		i += 1
	if i == 0:
		Scenery.apply_air(environment, stops[0][1])
		return
	var t := clampf((float(stops[i][0]) + BLEND - z) / (BLEND * 2.0), 0.0, 1.0)
	_blend(stops[i - 1][1], stops[i][1], t)


func _blend(a: SceneryMood, b: SceneryMood, t: float) -> void:
	environment.ambient_light_color = a.ambient_color.lerp(b.ambient_color, t)
	environment.ambient_light_energy = lerpf(a.ambient_energy, b.ambient_energy, t)
	environment.fog_light_color = a.fog_color.lerp(b.fog_color, t)
	environment.fog_density = lerpf(a.fog_density, b.fog_density, t)
	environment.fog_sky_affect = lerpf(a.fog_on_sky, b.fog_on_sky, t)
	environment.tonemap_exposure = lerpf(a.exposure, b.exposure, t)
	environment.adjustment_saturation = lerpf(a.saturation, b.saturation, t)
	environment.adjustment_contrast = lerpf(a.contrast, b.contrast, t)

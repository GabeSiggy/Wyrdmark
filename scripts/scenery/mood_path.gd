class_name MoodPath
extends Node
## Blends the sky, light and air from one mood to the next as the camera walks along -Z, so each
## part of a dungeon has its own feeling without a loading screen (environment-art spec E5).
## Everything in a mood file blends except the sun's direction: that comes from the first mood,
## because shadows that swing round while you walk look wrong.

## How many metres before and after a border the change is spread over.
const BLEND := 9.0
## The sky is redrawn after this much of a change (0 to 1), not every frame, to stay cheap.
const SKY_STEP := 0.04

var environment: Environment
var sun: DirectionalLight3D
## Each stop is [z where it starts, SceneryMood], in walking order (z going down).
var stops: Array = []
## Places beside the route with a mood of their own: each is [Rect2 on the ground (x, z), SceneryMood].
var rooms: Array = []
## Off where something else decides how thick the fog is (the bog's sight rules).
var owns_fog_thickness: bool = true
var _last_at: Vector2 = Vector2.INF
var _last_sky: float = -1.0


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or environment == null or stops.is_empty():
		return
	var z := cam.global_position.z
	var at := Vector2(cam.global_position.x, z)
	if at.distance_to(_last_at) < 0.05:
		return
	_last_at = at
	var i := 0
	while i < stops.size() - 1 and z < float(stops[i + 1][0]) + BLEND:
		i += 1
	var t := 1.0
	if i > 0:
		t = clampf((float(stops[i][0]) + BLEND - z) / (BLEND * 2.0), 0.0, 1.0)
	var here: SceneryMood = stops[i][1]
	var m := here if t >= 1.0 else SceneryMood.blend(stops[i - 1][1], here, t)
	var along := i + t
	for r: Array in rooms:
		# Metres inside the room's edge: blends in over the first few.
		var area: Rect2 = r[0]
		var deep := minf(minf(at.x - area.position.x, area.end.x - at.x), minf(at.y - area.position.y, area.end.y - at.y))
		if deep > 0.0:
			var k := clampf(deep / (BLEND * 0.7), 0.0, 1.0)
			m = SceneryMood.blend(m, r[1], k)
			along += 100.0 * k
	var thickness := environment.fog_density
	Scenery.apply_air(environment, m)
	if not owns_fog_thickness:
		environment.fog_density = thickness
	if sun != null:
		sun.light_color = m.sun_color
		sun.light_energy = m.sun_energy
	if absf(along - _last_sky) >= SKY_STEP or (t >= 1.0 and along != _last_sky):
		_last_sky = along
		Scenery.apply_sky(environment.sky.sky_material, m)

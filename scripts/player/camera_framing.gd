class_name CameraFraming
extends RefCounted
## Blends the camera between the normal view and the cinematic action camera
## (specs/action-camera/spec.md AC1 to AC5). Pure numbers, no scene nodes, so it is unit tested.

var tuning: CameraTuning
## 0 = normal view, 1 = cinematic.
var blend: float = 0.0
## The cinematic view has its own zoom, so your normal zoom is untouched (AC3).
var cine_zoom: float
## Easing the pitch to its resting angle after switching on. Moving the mouse up or down ends it.
var settling_pitch: bool = false


func _init(t: CameraTuning) -> void:
	tuning = t
	cine_zoom = t.cine_distance


func update(delta: float, cinematic: bool) -> void:
	blend = lerpf(blend, 1.0 if cinematic else 0.0, _step(delta, tuning.cine_blend_seconds))
	if absf(blend - (1.0 if cinematic else 0.0)) < 0.002:
		blend = 1.0 if cinematic else 0.0


## How much of the remaining way to cover this frame, for a glide that takes about `seconds`.
static func _step(delta: float, seconds: float) -> float:
	return 1.0 if seconds <= 0.0 else 1.0 - exp(-delta / seconds)


func zoom_by(metres: float) -> void:
	cine_zoom = clampf(cine_zoom + metres, tuning.cine_distance_min, tuning.cine_distance_max)


func pivot_height() -> float:
	return lerpf(tuning.pivot_height, tuning.cine_pivot_height, blend)


func shoulder() -> float:
	return lerpf(tuning.shoulder_offset, tuning.cine_shoulder_offset, blend)


func fov(normal_fov: float) -> float:
	return lerpf(normal_fov, tuning.cine_fov, blend)


func tilt() -> float:
	return deg_to_rad(tuning.cine_tilt_up_degrees) * blend


func pitch_toward_rest(pitch: float, delta: float) -> float:
	var rest := -deg_to_rad(tuning.cine_rest_pitch_degrees)
	if absf(pitch - rest) < 0.002:
		settling_pitch = false
		return rest
	return lerpf(pitch, rest, _step(delta, tuning.cine_blend_seconds))


## Keep the reticle over the actual lateral position. Soften small terrain steps
## without letting a jump or landing pull the character far from the sightline.
func follow(from: Vector3, to: Vector3, delta: float, airborne := false) -> Vector3:
	if blend <= 0.0 or from.distance_to(to) > tuning.follow_snap_distance:
		return to
	var seconds := tuning.cine_follow_seconds * blend
	var limit := tuning.max_vertical_lag
	if airborne:
		seconds *= 0.55
	var y := lerpf(from.y, to.y, _step(delta, seconds))
	return Vector3(to.x, clampf(y, to.y - limit, to.y + limit), to.z)


## One frame of drifting back behind the character: at most `degrees_per_second`, softer at the end.
static func recenter(offset: float, degrees_per_second: float, ease_rate: float, delta: float) -> float:
	var speed := minf(deg_to_rad(degrees_per_second), absf(offset) * ease_rate)
	return move_toward(offset, 0.0, speed * delta)

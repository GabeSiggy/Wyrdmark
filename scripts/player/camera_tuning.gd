class_name CameraTuning
extends Resource
## Numbers for the player's camera (specs/action-camera/spec.md). Lives in
## res://data/tuning/camera_tuning.tres. Where each number comes from: docs/camera-research.md.

@export_group("Normal camera")
## Height of the point the camera turns around, above the feet, in metres.
@export var pivot_height: float = 1.7
## How far the camera sits to the character's right, in metres.
@export var shoulder_offset: float = 0.6

@export_group("Cinematic action camera (AC1)")
@export var cine_pivot_height: float = 1.5
@export var cine_shoulder_offset: float = 1.0
@export var cine_distance: float = 4.5
@export var cine_distance_min: float = 3.0
@export var cine_distance_max: float = 8.0
## Vertical field of view, in degrees.
@export var cine_fov: float = 50.0
## Where the camera settles when you switch it on: this many degrees above the character, looking down.
@export var cine_rest_pitch_degrees: float = 10.0
## The view then tilts back up this much, so you see more of what's ahead than of the floor.
@export var cine_tilt_up_degrees: float = 4.0
## How long the camera takes to catch up with you, in seconds (0 = glued to you).
@export var cine_follow_seconds: float = 0.055
@export var max_vertical_lag: float = 0.14
## How quickly the framing changes when you switch, in seconds.
@export var cine_blend_seconds: float = 0.25
## Further than this from the character (a teleport), the camera jumps instead of gliding, in metres.
@export var follow_snap_distance: float = 5.0

@export_group("Recentering after a free look (settings spec S30)")
## The drift slows down over the last part: it never turns faster than this many times the angle
## that is left, per second.
@export var recenter_ease: float = 3.0
## Aimed abilities need the crosshair in front of you, so they bring the camera back this fast.
@export var aim_recenter_degrees_per_second: float = 540.0

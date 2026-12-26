class_name CompassTuning
extends Resource
## How the town compass looks (data/ui/compass.tres, town-compass spec).

## The strip shows this many degrees to each side of straight ahead.
@export var half_view: float = 75.0
@export var width: float = 720.0
@export var top: float = 10.0
## How far the target frame moves down to make room (TC6).
@export var target_frame_shift: float = 88.0
@export var icon_size: float = 30.0
## Icons grow towards this size when you stand next to the place.
@export var icon_size_near: float = 38.0
@export var near_metres: float = 6.0
@export var far_metres: float = 45.0
## Within this many degrees of straight ahead, a place's name shows (TC3).
@export var name_degrees: float = 7.0
## The outer share of the strip over which icons fade away.
@export var edge_fade: float = 0.25
## How strongly an icon shows when a nearer one covers part of it (TC4).
@export var covered_alpha: float = 0.3
@export var color: Color = Color(0.93, 0.9, 0.82)
@export var shade: Color = Color(0.02, 0.03, 0.06, 0.72)
@export var line_color: Color = Color(0.93, 0.9, 0.82, 0.45)

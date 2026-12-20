class_name AirMotion
extends RefCounted
## Pure rule for moving through the air (game feel spec G1).
## WoW-style: the sideways speed you have when you leave the ground is kept until you land.
## `control` 0 means no steering in the air at all; 1 means full steering like on the ground.


## Horizontal velocity while airborne. `locked` is the velocity you had at take-off,
## `wish` is what your keys ask for now.
static func horizontal(locked: Vector3, wish: Vector3, control: float) -> Vector3:
	var c := clampf(control, 0.0, 1.0)
	var out := locked.lerp(wish, c)
	out.y = 0.0
	return out

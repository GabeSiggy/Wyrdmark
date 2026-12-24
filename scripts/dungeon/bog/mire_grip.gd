class_name MireGrip
extends RefCounted
## Mire Grip (Wispmire spec W5): stand still on peat for a while and you start sinking.
## You stay slowed until you have moved far enough. Pure logic: the player feeds it each frame.

var still_seconds: float = 0.0
var gripped: bool = false
var moved_while_gripped: float = 0.0


## `moved` is how far the player travelled this frame, in metres (flat).
## Returns true while the player is gripped (slowed).
func update(delta: float, on_peat: bool, moved: float, t: BogTuning) -> bool:
	if gripped:
		moved_while_gripped += moved
		if moved_while_gripped >= t.mire_grip_free_distance:
			gripped = false
			moved_while_gripped = 0.0
			still_seconds = 0.0
		return gripped
	if on_peat and moved < 0.01:
		still_seconds += delta
		if still_seconds >= t.mire_grip_still_seconds:
			gripped = true
			moved_while_gripped = 0.0
	else:
		still_seconds = 0.0
	return gripped


func reset() -> void:
	still_seconds = 0.0
	gripped = false
	moved_while_gripped = 0.0

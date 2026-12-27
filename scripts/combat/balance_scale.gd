class_name BalanceScale
extends RuneSlate
## The trial Knight's balance scale (specs/balance-knight). It takes the place of the three vow slots:
## a Bone vow tips it one way, a Blood vow the other. No scene nodes, so it can be unit tested.
## `runes` holds 0 to 3 marks for how far it leans, which is what the sword and friends' screens show.

## A Grave vow has no side. One that didn't come from an attack (a Hungry Glyph) is worth Grit instead (BK9).
signal free_grave

## Below 0 = Bone, above 0 = Blood.
var position: int = 0
var reach: int = 10
var lean_from: int = 4
var steps_per_vow: int = 2
var steps_back_per_vow: int = 4


func setup(t: BalanceKnightTuning) -> void:
	reach = t.reach
	lean_from = t.lean_from
	steps_per_vow = t.steps_per_vow
	steps_back_per_vow = t.steps_back_per_vow


func carve(rune: StringName) -> void:
	match rune:
		&"bone":
			_tip(-1)
		&"blood":
			_tip(1)
		&"grave":
			free_grave.emit()


## A vow against the way the scale leans moves it further (BK2).
func _tip(direction: int) -> void:
	move_to(position + direction * (steps_back_per_vow if position * direction < 0 else steps_per_vow))


## The same step on the other side (BK6).
func flip() -> void:
	move_to(-position)


func move_to(step: int) -> void:
	var to := clampi(step, -reach, reach)
	if to == position:
		return
	position = to
	runes.clear()
	runes.resize(_marks())
	runes.fill(&"bone" if position < 0 else &"blood")
	changed.emit()


## One mark for any lean, two when it counts as a side, three at the far end.
func _marks() -> int:
	var steps := absi(position)
	if steps == 0:
		return 0
	return 3 if steps >= reach else (2 if steps >= lean_from else 1)


func bone_steps() -> int:
	return maxi(-position, 0)


func blood_steps() -> int:
	return maxi(position, 0)


## "bone", "blood", or "grave" for level.
func side() -> StringName:
	if absi(position) < lean_from:
		return &"grave"
	return &"bone" if position < 0 else &"blood"


## A scale can always be read, so a spender is never refused for an empty Tally.
func is_empty() -> bool:
	return false


func pattern(_weave_needs_one_of_each: bool = false) -> StringName:
	return &"triad"


func most_common() -> StringName:
	return side()


## Reading the scale doesn't move it (BK4).
func spend() -> Array[StringName]:
	return [side()]


func clear() -> void:
	move_to(0)

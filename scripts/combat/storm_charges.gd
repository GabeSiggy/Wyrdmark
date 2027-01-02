class_name StormCharges
extends RefCounted
## The water and lightning charges one Stormcaller has on one enemy, or circling themselves
## (specs/four-spells FS7 to FS12). Pure rules, no scene nodes, so they can be unit tested.

const WATER := &"water"
const LIGHTNING := &"lightning"

## The most of both kinds together.
var limit: int
var water: int = 0
var lightning: int = 0
## Seconds until they are gone. Every new charge starts it again.
var left: float = 0.0


func _init(most: int = 6) -> void:
	limit = most


func total() -> int:
	return water + lightning


func is_full() -> bool:
	return total() >= limit


func count(kind: StringName) -> int:
	return water if kind == WATER else lightning


## Adds charges and returns how many didn't fit.
func add(kind: StringName, n: int, seconds: float) -> int:
	var fits := clampi(n, 0, limit - total())
	if kind == WATER:
		water += fits
	else:
		lightning += fits
	left = seconds
	return n - fits


## Takes everything. `leave_half` keeps half of each kind, rounded down (Maelstrom), but still
## gives you the full number to spend.
func take(leave_half: bool = false) -> StormCharges:
	var out := StormCharges.new(limit)
	out.water = water
	out.lightning = lightning
	water = water / 2 if leave_half else 0
	lightning = lightning / 2 if leave_half else 0
	return out


## Takes one charge, from the kind there is most of. Returns its kind, or &"" when there is none.
func take_one() -> StringName:
	if total() == 0:
		return &""
	if water > lightning:
		water -= 1
		return WATER
	lightning -= 1
	return LIGHTNING


## Throws away the most common kind until `most` are left: what comes back after a kill.
func trim(most: int) -> void:
	while total() > maxi(most, 0):
		take_one()


## Counts down. Returns true in the moment they run out.
func tick(delta: float) -> bool:
	if total() == 0:
		return false
	left -= delta
	if left > 0.0:
		return false
	water = 0
	lightning = 0
	return true

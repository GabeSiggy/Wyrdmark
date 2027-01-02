class_name ShotRow
extends RefCounted
## Stephen's Reiver: hits in a row, his Fury and the Crown (specs/stephens-reiver SR2 to SR5).
## Pure rules, no scene nodes, so they can be unit tested. Numbers: data/tuning/reiver.tres.

var t: ReiverTuning
var fury: float = 0.0
## Shots that hit something, without a miss between them.
var hits: int = 0
## Seconds since something was hit.
var quiet: float = 0.0


func _init(tuning: ReiverTuning) -> void:
	t = tuning


## What the next hit would give, before passives.
func gain(weak: bool) -> float:
	return t.fury_per_hit + t.fury_per_row * mini(hits, t.row_best) + (t.fury_weak_spot if weak else 0.0)


## A shot hit. Returns true when this one earns the Crown.
func hit(weak: bool, multiplier: float = 1.0) -> bool:
	add(gain(weak) * multiplier)
	hits += 1
	return hits % t.crown_hits == 0


func miss() -> void:
	hits = 0


func add(amount: float) -> void:
	fury = clampf(fury + amount, 0.0, t.fury_max)
	if amount > 0.0:
		quiet = 0.0


func spend_all() -> float:
	var all := fury
	fury = 0.0
	return all


## Fury drains when nothing was hit for a while, so waiting at the back never pays (SR3).
func tick(delta: float) -> void:
	quiet += delta
	if quiet > t.quiet_seconds:
		fury = maxf(0.0, fury - t.drain_per_second * delta)


## Steps towards the next Crown, for the picture above the bar.
func to_crown() -> int:
	return hits % t.crown_hits


## Heartseeker: all the Fury, and harder from further away (SR6).
func heartseeker(spent: float, metres: float, weak: bool, crowned: bool) -> float:
	var damage := t.heart_base + t.heart_per_fury * spent
	damage *= 1.0 + t.heart_far_bonus * clampf(metres / t.heart_far, 0.0, 1.0)
	if weak:
		damage *= t.weak_multiplier
	return damage * (t.crown_multiplier if crowned else 1.0)

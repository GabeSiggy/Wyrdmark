class_name ThreatTable
extends RefCounted
## One enemy's threat table (group roles spec G1 to G6): who has hurt it, or healed someone it
## is fighting, and how much threat each has. The enemy attacks the highest, but only switches
## when someone beats the current target by switch_margin, and a taunt forces the target for
## a few seconds. Pure logic with no scene nodes, so tests/run_tests.gd can check it.
## Keys are party members (any Object); pass a validity check to pick() to skip the dead.

## Someone must beat the current target's threat by this share to take over. Set from GroupRolesTuning.
var switch_margin: float = 0.1

var _threat: Dictionary = {}
var current: Object = null
var _forced: Object = null
var _forced_left: float = 0.0


func add(who: Object, amount: float) -> void:
	if who == null or amount <= 0.0:
		return
	_threat[who] = float(_threat.get(who, 0.0)) + amount


## Puts someone on the table with a little threat if they aren't on it yet (pulls, G4).
func touch(who: Object, amount: float = 1.0) -> void:
	if who != null and not _threat.has(who):
		_threat[who] = amount


func threat_of(who: Object) -> float:
	return float(_threat.get(who, 0.0))


func has(who: Object) -> bool:
	return _threat.has(who)


func is_empty() -> bool:
	return _threat.is_empty()


func size() -> int:
	return _threat.size()


func top_threat() -> float:
	var best := 0.0
	for amount: float in _threat.values():
		best = maxf(best, amount)
	return best


## Share of the top threat this member holds (0 to 1), for the HUD threat warning.
func share(who: Object) -> float:
	var top := top_threat()
	return threat_of(who) / top if top > 0.0 else 0.0


## Taunt (G6): the taunter goes to bonus above the top threat and is forced as the target.
func taunt(who: Object, seconds: float, bonus: float = 0.1) -> void:
	if who == null:
		return
	_threat[who] = maxf(threat_of(who), top_threat() * (1.0 + bonus))
	_forced = who
	_forced_left = seconds
	current = who


func is_forced() -> bool:
	return _forced != null and _forced_left > 0.0


func forced_seconds_left() -> float:
	return _forced_left if _forced != null else 0.0


func remove(who: Object) -> void:
	_threat.erase(who)
	if current == who:
		current = null
	if _forced == who:
		_forced = null
		_forced_left = 0.0


func clear() -> void:
	_threat.clear()
	current = null
	_forced = null
	_forced_left = 0.0


func tick(delta: float) -> void:
	if _forced_left > 0.0:
		_forced_left = maxf(_forced_left - delta, 0.0)
		if _forced_left <= 0.0:
			_forced = null


## Drops members whose character no longer exists, such as a friend who left the party.
## A freed object can't go in a typed variable, so these stay untyped.
func _forget_gone() -> void:
	for who: Variant in _threat.keys():
		if not is_instance_valid(who):
			_threat.erase(who)
	if not is_instance_valid(current):
		current = null
	if not is_instance_valid(_forced):
		_forced = null
		_forced_left = 0.0


## Picks who to attack (G3, G5, G6). is_valid(who) -> bool drops the dead and the gone;
## invalid members are removed from the table. Returns null when nobody is left.
func pick(is_valid: Callable = Callable()) -> Object:
	_forget_gone()
	for who: Object in _threat.keys():
		if is_valid.is_valid() and not is_valid.call(who):
			remove(who)
	if is_forced() and _threat.has(_forced):
		current = _forced
		return current
	var best: Object = null
	var best_threat := -1.0
	for who: Object in _threat:
		if _threat[who] > best_threat:
			best_threat = _threat[who]
			best = who
	if best == null:
		current = null
		return null
	if current != null and _threat.has(current) and best != current:
		if best_threat <= threat_of(current) * (1.0 + switch_margin):
			return current
	current = best
	return current

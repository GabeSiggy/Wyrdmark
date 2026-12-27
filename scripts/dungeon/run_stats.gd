class_name RunStats
extends RefCounted
## One player's numbers for one dungeon run (results-screen spec RS3, RS7). No scene nodes, so it
## is unit tested. RunRecorder fills it, PartyAwards compares it with the others'.

## Every number that is counted.
const KEYS: Array[StringName] = [&"best_hit", &"damage", &"healing", &"taken", &"deaths", &"interrupts",
	&"jumps", &"metres", &"wet_seconds", &"rest_seconds"]
## Far above anything a run can reach. Numbers from another machine are cut to this.
const LIMIT := 1e12
const NAME_LIMIT := 40

var values: Dictionary = {}
## The ability that made the biggest hit.
var best_hit_name: String = ""


func _init() -> void:
	for key in KEYS:
		values[key] = 0.0


func of(key: StringName) -> float:
	return values.get(key, 0.0)


func add(key: StringName, amount: float = 1.0) -> void:
	values[key] = of(key) + maxf(amount, 0.0)


func hit(amount: float, ability_name: String) -> void:
	add(&"damage", amount)
	if amount > of(&"best_hit"):
		values[&"best_hit"] = amount
		best_hit_name = ability_name


## A killing blow can carry a silly number, so it counts as full health at most.
func took(amount: float, max_health: float) -> void:
	add(&"taken", minf(amount, max_health))


func to_net() -> Dictionary:
	var out: Dictionary = {"best_hit_name": best_hit_name}
	for key in KEYS:
		out[String(key)] = of(key)
	return out


## Numbers from another machine: only the ones we know, none negative, endless or not a number.
static func from_net(data: Dictionary) -> RunStats:
	var s := RunStats.new()
	for key in KEYS:
		var v: Variant = data.get(String(key), 0.0)
		if (v is float or v is int) and is_finite(float(v)):
			s.values[key] = clampf(float(v), 0.0, LIMIT)
	s.best_hit_name = str(data.get("best_hit_name", "")).left(NAME_LIMIT)
	return s

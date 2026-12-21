class_name TutorialTracker
extends RefCounted
## Pure step logic for the tutorial (settings spec S16, S17): which step is showing, what finishes it,
## and the text with keys and ability names filled in. No scene nodes, so it is unit tested.

signal step_changed(index: int)
signal finished

var steps: Array[Dictionary] = []
## -1 before start; steps.size() once finished.
var index: int = -1
var step_time: float = 0.0
var active: bool = false


func _init(p_steps: Array[Dictionary] = []) -> void:
	steps = p_steps


func start() -> void:
	active = not steps.is_empty()
	index = 0 if active else -1
	step_time = 0.0
	if active:
		step_changed.emit(index)


func stop() -> void:
	active = false


func is_finished() -> bool:
	return index >= steps.size() and not steps.is_empty()


func current() -> Dictionary:
	if not active or index < 0 or index >= steps.size():
		return {}
	return steps[index]


func goal() -> String:
	return String(current().get("goal", ""))


## Something happened (a goal id such as "jump" or "slot:0"). Returns true if it finished the step.
func notify(what: String) -> bool:
	if not active or what != goal():
		return false
	advance()
	return true


func advance() -> void:
	if not active:
		return
	index += 1
	step_time = 0.0
	if index >= steps.size():
		active = false
		finished.emit()
	else:
		step_changed.emit(index)


## Timed "read this" steps finish by themselves. Returns true if this tick finished one.
func tick(delta: float) -> bool:
	if not active:
		return false
	step_time += delta
	var secs := float(current().get("seconds", 0.0))
	if secs > 0.0 and step_time >= secs:
		advance()
		return true
	return false


func progress_text() -> String:
	return "Step %d of %d" % [mini(index + 1, steps.size()), steps.size()]


## Replaces {token} pieces using lookup(token) -> String. Unknown tokens are left as they are.
static func fill(text: String, lookup: Callable) -> String:
	var out := ""
	var i := 0
	while i < text.length():
		var open := text.find("{", i)
		if open == -1:
			out += text.substr(i)
			break
		var close := text.find("}", open)
		if close == -1:
			out += text.substr(i)
			break
		out += text.substr(i, open - i)
		var token := text.substr(open + 1, close - open - 1)
		var value: String = lookup.call(token)
		out += value if value != "" else "{" + token + "}"
		i = close + 1
	return out

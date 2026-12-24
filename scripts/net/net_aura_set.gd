class_name NetAuraSet
extends AuraSet
## An aura list for a copy of something another machine owns (a friend's character, or an
## enemy copy on a client). apply() and remove() still change the copy at once, so local checks
## such as "is it Soaked?" work straight away, and are also sent to the owner (spec N13, N14).
## Snapshots from the owner replace the list, but keep auras applied here in the last
## PENDING_SECONDS so a reply in flight doesn't flicker them off.

const PENDING_SECONDS := 0.6

## Called as forward.call(&"apply", [id, seconds, value]) or forward.call(&"remove", [id]).
var forward: Callable
var _pending: Dictionary = {}
var _quiet: bool = false


func _init(p_forward: Callable = Callable()) -> void:
	forward = p_forward


func apply(id: StringName, seconds: float, value: float = 0.0) -> void:
	super.apply(id, seconds, value)
	_pending[id] = Time.get_ticks_msec() / 1000.0
	if forward.is_valid():
		forward.call(&"apply", [id, seconds, value])


## Changes the copy only (the owner is told some other way, for example apply_soaked).
func apply_local(id: StringName, seconds: float, value: float = 0.0) -> void:
	super.apply(id, seconds, value)
	_pending[id] = Time.get_ticks_msec() / 1000.0


func remove(id: StringName) -> void:
	super.remove(id)
	_pending.erase(id)
	if forward.is_valid() and not _quiet:
		forward.call(&"remove", [id])


## Auras running out on the copy are not news to the owner, so nothing is sent.
func tick(delta: float) -> Array[StringName]:
	_quiet = true
	var expired := super.tick(delta)
	_quiet = false
	return expired


## Replaces the list with the owner's: an array of [id, seconds_left, value] triples.
func load_snapshot(list: Array) -> void:
	var keep: Dictionary = {}
	for id: StringName in _pending:
		if Time.get_ticks_msec() / 1000.0 - float(_pending[id]) < PENDING_SECONDS and has(id):
			keep[id] = [remaining(id), value(id)]
	clear()
	for entry: Array in list:
		super.apply(StringName(entry[0]), float(entry[1]), float(entry[2]))
	for id: StringName in keep:
		if not has(id):
			super.apply(id, keep[id][0], keep[id][1])


## The list as [id, seconds_left, value] triples, for sending.
static func to_snapshot(a: AuraSet) -> Array:
	var out: Array = []
	for id: StringName in a.ids():
		out.append([String(id), a.remaining(id), a.value(id)])
	return out

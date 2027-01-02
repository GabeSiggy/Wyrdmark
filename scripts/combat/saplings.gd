class_name Saplings
extends RefCounted
## The saplings that walk with the Ogham Seer in the four-spell trial (specs/four-spells FS14 to FS18).
## Pure rules, no scene work, so they can be unit tested. Numbers: data/tuning/saplings.tres.
## The list is in the order they grew: the first one is the oldest, and spenders use it first.

const BIRCH := &"birch"
const ROWAN := &"rowan"
const HAWTHORN := &"hawthorn"
const WILLOW := &"willow"
const KINDS: Array[StringName] = [BIRCH, ROWAN, HAWTHORN, WILLOW]
## The three that always come back. A Willow is something you plan.
const OWN: Array[StringName] = [BIRCH, ROWAN, HAWTHORN]


class Sapling:
	extends RefCounted
	var kind: StringName
	## One of your three: it doesn't run out.
	var own: bool = false
	var left: float = 0.0
	## Graft makes one twice as strong.
	var power: float = 1.0
	## The friend or enemy it sits on. Null while it walks with you.
	var host: Node3D


var list: Array[Sapling] = []
var limit: int
var seconds: float
var return_seconds: float
var _next: float = 0.0


func _init(p_limit: int = 5, p_seconds: float = 15.0, p_return: float = 4.0) -> void:
	limit = p_limit
	seconds = p_seconds
	return_seconds = p_return


## All three of yours at once (a new fight, after death).
func refill() -> void:
	list.clear()
	_next = 0.0
	for k in OWN:
		_add(k, true, null)


func grow(kind: StringName, host: Node3D = null) -> Sapling:
	while list.size() >= limit:
		_drop_one()
	return _add(kind, false, host)


func _add(kind: StringName, own: bool, host: Node3D) -> Sapling:
	var s := Sapling.new()
	s.kind = kind
	s.own = own
	s.left = INF if own else seconds
	s.host = host
	list.append(s)
	return s


## A sixth pushes out the oldest. Your own three go last, or growing things would cost you them.
func _drop_one() -> void:
	for s in list:
		if not s.own:
			list.erase(s)
			return
	list.pop_front()


func missing() -> Array[StringName]:
	return OWN.filter(func(k: StringName) -> bool: return not list.any(func(s: Sapling) -> bool: return s.own and s.kind == k))


## Others run out. Yours come back one at a time, in any order.
func tick(delta: float, faster: float = 1.0) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].left -= delta
		if list[i].left <= 0.0:
			list.remove_at(i)
	var gone := missing()
	if gone.is_empty() or list.size() >= limit:
		_next = 0.0
		return
	_next += delta * faster
	if _next >= return_seconds:
		_next = 0.0
		_add(gone.pick_random(), true, null)


## Takes up to `n` that fit, the oldest first.
func take(n: int, fits: Callable = Callable()) -> Array[Sapling]:
	var out: Array[Sapling] = []
	for s in list:
		if out.size() < n and (not fits.is_valid() or fits.call(s)):
			out.append(s)
	for s in out:
		list.erase(s)
	return out


func count(kind: StringName) -> int:
	return list.filter(func(s: Sapling) -> bool: return s.kind == kind).size()


func on(host: Node3D, kind: StringName) -> Sapling:
	for s in list:
		if s.host == host and s.kind == kind:
			return s
	return null


## Graft: the two oldest become one, twice as strong, of the oldest one's kind.
func graft() -> Sapling:
	if list.size() < 2:
		return null
	var two := take(2)
	var s := Sapling.new()
	s.kind = two[0].kind
	s.host = two[0].host
	s.left = seconds
	s.power = two[0].power + two[1].power
	list.push_front(s)
	return s


## Whoever it sat on is gone: it walks with you again.
func let_go() -> void:
	for s in list:
		if s.host != null and (not is_instance_valid(s.host) or s.host.get(&"is_dead") == true):
			s.host = null

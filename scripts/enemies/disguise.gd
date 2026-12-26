class_name Disguise
extends Node3D
## A party member's shape over an enemy (Wispmire spec: Glamour, Changelings, Síofra's copies). Which
## member it is travels as a number inside a buff on the enemy, so every machine draws the same friend.

## Buffs that put a shape on. The buff's value is the member's number.
const GLAMOURED := &"glamoured"
const WEARING := &"wearing"
const FLICKERING := &"flickering"

var _host: BogEnemy
var _shape: ClassModel
var _who: Player
var _was_shown: bool = false


func _init(host: BogEnemy) -> void:
	_host = host


## Everyone numbers the party the same way: by network id.
static func members_in_order(tree: SceneTree) -> Array[Player]:
	var all := Party.members(tree)
	all.sort_custom(func(a: Player, b: Player) -> bool: return a.peer_id < b.peer_id)
	return all


static func number_of(who: Player) -> int:
	return members_in_order(who.get_tree()).find(who)


static func by_number(tree: SceneTree, n: int) -> Player:
	var all := members_in_order(tree)
	return all[n] if n >= 0 and n < all.size() else null


static func name_of(who: Player) -> String:
	return (who as RemotePlayer).display_name if who is RemotePlayer else Cosmetics.look.char_name


func worn() -> Player:
	return _who if _shape != null else null


func _process(_delta: float) -> void:
	var on := _host.auras
	var id := WEARING if on.has(WEARING) else GLAMOURED
	var who := by_number(get_tree(), int(on.value(id))) if on.has(id) and not _host.is_dead else null
	if who != _who or (who != null and _shape == null):
		_wear(who)
	if _shape == null and who == null:
		if _host.model != null and _was_shown:
			_host.model.visible = true
			_host.set_shown_name(_host.display_name)
		_was_shown = false
		return
	_was_shown = true
	var shown := _shape != null and not on.has(FLICKERING)
	if _shape != null:
		_shape.visible = shown
	if _host.model != null:
		_host.model.visible = not shown
	_host.set_shown_name(_host.display_name if not shown else (name_of(_who) if id == GLAMOURED else "%s's %s" % [name_of(_who), _host.display_name]))


func _wear(who: Player) -> void:
	_who = who
	if _shape != null:
		_shape.queue_free()
		_shape = null
	Fx.spray(_host.get_parent(), _host.center(), WispmireScenery.FAE, 20, 4.0)
	if who == null:
		return
	_shape = ClassModel.new().build(who.party_class_id(), who.model_look())
	_shape.host = _host
	add_child(_shape)


## The copy makes the same gesture the player would.
func act(a: AbilityData) -> void:
	if _shape != null and a != null:
		_shape.use_ability(a)

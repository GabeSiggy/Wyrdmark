class_name Interactable
extends Node3D
## Something the player can touch (walk into) or use with F.

@export var prompt: String = ""
@export var use_radius: float = 3.0
@export var touch_radius: float = 1.4

var player_inside: bool = false
## True for things that change the shared world (graves, runes on the floor, Ogham stones). The host
## watches every party member touch them, and does it for a friend who presses the interact key
## (online co-op spec N27). A friend's own machine only shows them.
var host_only: bool = false
## Host only: which party members (network ids) are touching it.
var _inside: Dictionary = {}


func _ready() -> void:
	add_to_group(&"interactables")


func _process(_delta: float) -> void:
	# queue_free() only takes effect when the frame ends. Until then nobody may touch it any more (D54).
	if is_queued_for_deletion():
		return
	if host_only:
		if Net.is_authority():
			_watch_party()
		return
	var p := get_player()
	if p == null or p.is_dead:
		return
	var d := flat_distance(p.global_position)
	var inside := d <= touch_radius
	if inside and not player_inside:
		player_inside = true
		on_touch(p)
	elif not inside and player_inside:
		player_inside = false
		on_leave(p)


func _watch_party() -> void:
	for p in Party.alive(get_tree()):
		var was: bool = _inside.get(p.peer_id, false)
		var now := flat_distance(p.global_position) <= touch_radius
		_inside[p.peer_id] = now
		if now and not was:
			on_touch(p)
			if is_queued_for_deletion():
				return
		elif was and not now:
			on_leave(p)


## The interact key was pressed here.
func use(p: Player) -> void:
	if host_only and not Net.is_authority():
		Net.things.send_use(self)
	else:
		interact(p)


func get_player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func flat_distance(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## Text for the "E:" prompt, or "" when it can't be used now.
func current_prompt(_player: Player) -> String:
	return prompt


func on_touch(_player: Player) -> void:
	pass


func on_leave(_player: Player) -> void:
	pass


func interact(_player: Player) -> void:
	pass

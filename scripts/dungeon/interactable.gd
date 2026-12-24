class_name Interactable
extends Node3D
## Something the player can touch (walk into) or use with F.

@export var prompt: String = ""
@export var use_radius: float = 3.0
@export var touch_radius: float = 1.4

var player_inside: bool = false
## True for things that change the shared world (graves, rune pickups, Ogham stones). Online they
## only work on the host for now (online co-op spec, task N-T8); on a friend's machine they do nothing.
var host_only: bool = false


func _ready() -> void:
	add_to_group(&"interactables")


func _process(_delta: float) -> void:
	if host_only and not Net.is_authority():
		if is_in_group(&"interactables"):
			remove_from_group(&"interactables")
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

class_name QueensHand
extends OrchardTarget
## Queen Aerona's hand while it lies on the lake bed (specs/glassmere/queen.md QA7). Hitting it hurts her.

## How much more she takes there. 0.2 is a fifth.
var more: float = 0.0


func _build_body() -> void:
	super._build_body()
	body_radius = 2.0
	_show_health()


func _show_health() -> void:
	max_health = keeper.max_health
	health = keeper.health


func _physics_process(_delta: float) -> void:
	_show_health()


func can_tab_to() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	return me != null and me.global_position.distance_to(global_position) < 9.0


func take_hit(hit: HitInfo) -> void:
	hit.amount *= 1.0 + more
	keeper.take_hit(hit)

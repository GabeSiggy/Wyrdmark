extends Node
## Walks every route of the Salt Court with the real character (SC1). Use --part=1/3 to split it.
##   godot --headless --fixed-fps 60 --path . res://scenes/salt_court.tscn -- --autotest=salt_walk --part=1/3


func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().current_scene.call(&"_walk_all")

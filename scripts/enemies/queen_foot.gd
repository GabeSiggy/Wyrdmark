class_name QueenFoot
extends EnemyBase
## What you can reach of a queen sixty metres tall (the flip trial, LF30). It never moves.

func _init() -> void:
	var d := load("res://data/enemies/queen_foot.tres") as EnemyData
	display_name = d.display_name
	max_health = ForestLife.load_default().final_health
	body_height = d.body_height
	body_radius = d.body_radius


func _build_body() -> void:
	super._build_body()
	# The queen herself is the picture.
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false


func _physics_process(_delta: float) -> void:
	pass


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass

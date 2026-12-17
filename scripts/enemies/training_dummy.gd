class_name TrainingDummy
extends EnemyBase
## A target dummy that never really dies: it refills when emptied and walks back to its post.


func _init() -> void:
	display_name = "Training Dummy"
	max_health = 1000000.0
	body_color = Color(0.62, 0.47, 0.3)
	body_height = 2.0
	body_radius = 0.45


func _ready() -> void:
	super._ready()
	# A post under the dummy.
	var post := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.18
	cyl.height = 0.6
	post.mesh = cyl
	post.position.y = 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.25, 0.15)
	post.material_override = mat
	add_child(post)


func _die() -> void:
	# Dummies refill instead of dying.
	health = max_health
	Fx.burst(get_parent(), center(), Color(1, 1, 1), 1.0)


func desired_velocity() -> Vector3:
	# Walk slowly back to the post after being pulled around.
	var to := spawn_position - global_position
	to.y = 0.0
	if to.length() < 0.2:
		return Vector3.ZERO
	return to.normalized() * minf(1.5, to.length())

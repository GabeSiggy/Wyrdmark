class_name TrainingDummy
extends EnemyBase
## A target dummy that never really dies: it refills when emptied and walks back to its post.
## A sparring dummy (hit_back_damage above 0) swings back at a player standing close who has
## hit it recently, so tanks can practise turning damage into Grit.

## Damage per swing; 0 = a plain dummy that never hits back.
var hit_back_damage: float = 0.0
var hit_back_seconds: float = 2.0
var hit_back_range: float = 6.0
var _swing_timer: float = 2.0
var _last_hit_time: float = -100.0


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


func _on_damaged(_hit: HitInfo) -> void:
	_last_hit_time = Game.time


func _process(delta: float) -> void:
	super._process(delta)
	if hit_back_damage <= 0.0 or Game.time - _last_hit_time > 5.0:
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or p.is_dead or p.global_position.distance_to(global_position) > hit_back_range:
		return
	_swing_timer -= delta
	if _swing_timer <= 0.0:
		_swing_timer = hit_back_seconds
		face_toward(p.global_position)
		Fx.cone(get_parent(), global_position, forward(), 60.0, 2.5, Color(1.0, 0.5, 0.3), 0.25)
		p.take_damage(hit_back_damage, &"physical", display_name)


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

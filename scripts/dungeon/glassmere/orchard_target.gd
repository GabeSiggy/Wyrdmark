class_name OrchardTarget
extends EnemyBase
## Something in the orchard you can aim at and cut: a marked branch or a grafted vine (orchardist.md LO5, LO6).

signal cut

var keeper: LastOrchardist
var _shown: Node3D


static func make(p_keeper: LastOrchardist, title: String, hardness: float, at: Vector3, shown: Node3D) -> OrchardTarget:
	var t := OrchardTarget.new()
	t.keeper = p_keeper
	t.display_name = title
	t.max_health = hardness * Game.enemy_health_scale()
	t.body_height = 3.2
	t.body_radius = 0.7
	t.position = at
	t._shown = shown
	return t


func _build_body() -> void:
	# You can walk under it: it is only there for your aim.
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	shape.shape = ball
	shape.position.y = 1.9
	add_child(shape)
	add_child(_shown)
	_build_name_label()


func can_take_arcs() -> bool:
	return false


## The Orchardist in front of it comes first.
func can_tab_to() -> bool:
	return not keeper.is_in_aim()


func _physics_process(_delta: float) -> void:
	pass


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


## Gone without being cut.
func wither() -> void:
	if not is_dead:
		is_dead = true
		collision_layer = 0
		set_targeted(false)
		set_reticle_hover(false)
		died.emit(self)
		queue_free()


func _die() -> void:
	Fx.spray(get_parent(), center(), Color("8d4a1e"), 24, 6.0, true, 0.7)
	Fx.sound(get_parent(), "orchard_snip", center(), 0.0)
	cut.emit()
	wither()

class_name OrchardTarget
extends EnemyBase
## Something in a Glassmere fight you can aim at and break: a marked branch or a grafted vine in the
## orchard (orchardist.md LO5, LO6), a vent of the Hollow Kiln (kiln.md HK6), the
## Widow's silk (widow.md WU3, WU6).

signal cut

## The boss it belongs to. It knows whether you aim at it: is_in_aim().
var keeper: BossBase
var sound: String = "orchard_snip"
## The side it can be seen from, if the boss stands right behind it. Zero: every side.
var front := Vector3.ZERO
var chips := Color("8d4a1e")
var _shown: Node3D


static func make(p_keeper: BossBase, title: String, hardness: float, at: Vector3, shown: Node3D) -> OrchardTarget:
	var t := OrchardTarget.new()
	t.fill(p_keeper, title, hardness, at, shown)
	return t


func fill(p_keeper: BossBase, title: String, hardness: float, at: Vector3, shown: Node3D) -> void:
	keeper = p_keeper
	display_name = title
	max_health = hardness * Game.enemy_health_scale()
	body_height = 3.2
	body_radius = 0.7
	position = at
	_shown = shown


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


## Its name and bar over it. A picture of its own can be enough.
func show_name(on: bool) -> void:
	_name_label.visible = on


func can_take_arcs() -> bool:
	return false


## The Orchardist in front of it comes first.
func can_tab_to() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if front != Vector3.ZERO and me != null and (me.global_position - global_position).dot(front) < 0.0:
		return false
	return not keeper.call(&"is_in_aim")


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
	Fx.spray(get_parent(), center(), chips, 24, 6.0, true, 0.7)
	Fx.sound(get_parent(), sound, center(), 0.0)
	cut.emit()
	wither()

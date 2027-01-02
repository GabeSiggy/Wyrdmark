class_name TrainingAlly
extends Node3D
## A friendly practice target for healers in the Training Yard: a sparring partner who keeps
## getting hit by an invisible opponent. Heal them with Pebble Shot, Dust Scatter, Ogham Stones
## and Grove Circle; if they fall, Return from the Mound brings them back.
## It stands in for party members until multiplayer exists.

@export var display_name: String = "Sparring Partner"
@export var max_health: float = 10000.0
## Damage taken each hit, as a share of max health, and seconds between hits. [Guess]
@export var hit_fraction: float = 0.08
@export var hit_seconds: float = 1.5

var health: float = 10000.0
var is_dead: bool = false
var auras := AuraSet.new()
var body_radius: float = 0.45
var _hit_timer: float = 2.0
var _label: Label3D
var _figure: TraderFigure


func _ready() -> void:
	add_to_group(&"allies")
	health = max_health * 0.5
	_figure = TraderFigure.new().build(Color(0.3, 0.6, 0.35), Color(0.62, 0.42, 0.2))
	_figure.rotation_degrees.y = 180
	add_child(_figure)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.85
	ring.mesh = torus
	ring.scale = Vector3(1, 0.2, 1)
	ring.position.y = 0.06
	ring.material_override = Greybox.material(Color(0.4, 1.0, 0.5), 1.5)
	add_child(ring)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 36
	_label.outline_size = 8
	_label.pixel_size = 0.006
	_label.position.y = 2.4
	_label.modulate = Color(0.7, 1.0, 0.7)
	add_child(_label)
	add_child(preload("res://scripts/ui/overhead_effects.gd").new(_label))


func center() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)


func _process(delta: float) -> void:
	auras.tick(delta)
	if not is_dead:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			_hit_timer = hit_seconds
			take_damage(max_health * hit_fraction)
	# Falls over when defeated, so healers see who needs raising.
	_figure.rotation_degrees.x = 84.0 if is_dead else 0.0
	_label.text = "%s\n%s" % [display_name, "DEAD (Return from the Mound)" if is_dead else "%d / %d" % [int(health), int(max_health)]]
	(_figure.body_material as StandardMaterial3D).albedo_color = Color(0.25, 0.25, 0.25) if is_dead else Color(0.3, 0.6, 0.35).lerp(Color(0.8, 0.2, 0.2), 1.0 - health / max_health)


func take_damage(amount: float) -> void:
	if is_dead:
		return
	for ward: StringName in [&"rowan_ward", &"rune_shield"]:
		if auras.has(ward):
			var shield := auras.value(ward)
			var absorbed := minf(shield, amount)
			amount -= absorbed
			if shield - absorbed <= 0.0:
				auras.remove(ward)
			else:
				auras.set_value(ward, shield - absorbed)
	health -= amount
	if amount >= 1.0:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "-" + str(int(amount)), Color(1.0, 0.4, 0.35))
	if health <= 0.0:
		health = 0.0
		is_dead = true
		rotation.z = deg_to_rad(80)
		Game.log_text("%s has fallen." % display_name)


## Heals and returns how much health was restored.
func receive_heal(amount: float, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := health
	health = minf(max_health, health + amount)
	if show_text:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "+" + str(int(amount)), Color(0.4, 1.0, 0.4))
	return health - before


func revive(fraction: float) -> void:
	is_dead = false
	health = max_health * fraction
	rotation.z = 0.0
	_hit_timer = 3.0

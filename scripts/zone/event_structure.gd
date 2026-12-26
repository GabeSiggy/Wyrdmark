class_name EventStructure
extends Node3D
## Something an event asks players to defend, such as the Shieling hut (zone spec Z11).
## It is not an enemy, so players can't target it. Event enemies that reach it hit it.

signal destroyed

@export var display_name: String = "Hut"
@export var ring_radius: float = 6.0
var max_health: float = 10000.0
var health: float = 10000.0
var _label: Label3D
## What it looks like whole, and burnt down.
var _whole: Node3D
var _burnt: Node3D


func _ready() -> void:
	add_to_group(&"event_structures")
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 8
	_label.pixel_size = 0.006
	_label.position.y = 5.2
	add_child(_label)
	_update_label()


func set_roofs(whole: Node3D, burnt: Node3D) -> void:
	_whole = whole
	_burnt = burnt
	_show_burnt(false)


func _show_burnt(on: bool) -> void:
	if _whole != null:
		_whole.visible = not on
		_burnt.visible = on


func reset_health(amount: float) -> void:
	max_health = maxf(amount, 1.0)
	health = max_health
	_show_burnt(false)
	_update_label()


## Co-op: a friend's copy follows the host's hut.
func set_health(amount: float) -> void:
	if amount < health:
		take_damage(health - amount)


func take_damage(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	Fx.floating_text(get_parent(), global_position + Vector3(0, 3.5, 0), str(int(amount)), Color(1.0, 0.55, 0.3))
	if health <= 0.0:
		_show_burnt(true)
		destroyed.emit()
	_update_label()


func _update_label() -> void:
	if _label != null:
		_label.text = "%s  %d / %d" % [display_name, int(health), int(max_health)]

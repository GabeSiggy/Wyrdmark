class_name CharacterStage
extends Node3D
## The hawthorn gate with your character turning in it (character-select CH10), shared by the creation screen (cosmetics K3) and the
## select screen (character-select CH1). Drag with the mouse, or hold Q / E, to turn it.

var preview: ClassModel
var turntable: Node3D
var _dragging: bool = false


func _ready() -> void:
	HawthornGate.build(self)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(-0.9, 1.35, 5.2)
	cam.look_at(Vector3(-0.9, 1.0, 0))
	cam.current = true
	turntable = Node3D.new()
	add_child(turntable)
	turntable.rotation_degrees.y = 200.0


func show_character(player_class: StringName, look: CharacterLook) -> void:
	if preview != null:
		preview.queue_free()
	var m := look.model_look(player_class, Game.base_class_look(player_class), Cosmetics.options, Cosmetics.catalog)
	preview = ClassModel.new().build(player_class, m)
	turntable.add_child(preview)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		turntable.rotation.y += event.relative.x * 0.01


func _process(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if Input.is_key_pressed(KEY_Q):
		turntable.rotation.y -= delta * 2.0
	if Input.is_key_pressed(KEY_E):
		turntable.rotation.y += delta * 2.0

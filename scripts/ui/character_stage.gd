class_name CharacterStage
extends Node3D
## The 3D turntable that shows one character, shared by the creation screen (cosmetics K3) and the
## select screen (character-select CH1). Drag with the mouse, or hold Q / E, to turn it.

var preview: ClassModel
var turntable: Node3D
var _dragging: bool = false


func _ready() -> void:
	Greybox.environment(self, Color(0.16, 0.2, 0.3), Color(0.5, 0.52, 0.55), 0.01, 1.1)
	Greybox.pillar(self, 2.2, 0.2, Vector3(0, -0.2, 0), Color(0.38, 0.4, 0.42))
	for x: float in [-3.2, 3.2]:
		Greybox.pillar(self, 0.45, 3.2, Vector3(x, 0, -2.5), Color(0.42, 0.44, 0.47))
		var rune := BoxMesh.new()
		rune.size = Vector3(0.1, 0.7, 0.05)
		Greybox.prop(self, rune, Vector3(x, 2.0, -2.05), Color(0.4, 0.9, 1.0), 3.0)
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
